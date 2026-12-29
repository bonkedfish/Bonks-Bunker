# TextureCap - D-221: loads the project's big photo textures no larger than the graphics tier wants (graphics.json "texture_max": longest side in
# pixels, 0 = as they are), so a PC on the low tier holds a quarter of the texture memory and reads a quarter of the file. Godot has no such switch:
# this loader stands in front of its own, reads the imported .ctex file and skips the largest mipmaps in it. Everything it doesn't
# know (small, UI, not GPU-compressed, without mipmaps) goes to Godot's own loader untouched. Runs on loading threads: it only reads files.
# Textures already in memory keep their size until they are loaded again, so a change of tier shows fully after a restart.
# Depends on: nothing. Installed by Graphics (autoload) before anything else is loaded.
class_name TextureCap
extends ResourceFormatLoader

# Image formats made of 4 x 4 blocks -> bytes in a block.
const BLOCK := {
	Image.FORMAT_DXT1: 8, Image.FORMAT_DXT3: 16, Image.FORMAT_DXT5: 16, Image.FORMAT_RGTC_R: 8, Image.FORMAT_RGTC_RG: 16,
	Image.FORMAT_BPTC_RGBA: 16, Image.FORMAT_BPTC_RGBF: 16, Image.FORMAT_BPTC_RGBFU: 16, Image.FORMAT_ETC2_R11: 8, Image.FORMAT_ETC2_RG11: 16,
	Image.FORMAT_ETC2_RGB8: 8, Image.FORMAT_ETC2_RGBA8: 16, Image.FORMAT_ETC2_RGB8A1: 8, Image.FORMAT_ASTC_4x4: 16, Image.FORMAT_DXT5_RA_AS_RG: 16,
}
const HEADER := 52  # bytes before the picture

static var limit := 0
static var shrunk := 0       # textures loaded smaller so far
static var saved_mb := 0.0   # video memory not used because of it
static var _one: TextureCap


static func install(max_side: int) -> void:
	limit = max_side
	if max_side > 0 and _one == null:  # not in the way of the other tiers
		_one = TextureCap.new()
		ResourceLoader.add_resource_format_loader(_one, true)


static func uninstall() -> void:
	if _one:
		ResourceLoader.remove_resource_format_loader(_one)
		_one = null


func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["ctex"])


func _handles_type(type: StringName) -> bool:
	return type == &"CompressedTexture2D" or type == &"Texture2D"


func _get_resource_type(path: String) -> String:
	return "CompressedTexture2D" if path.get_extension() == "ctex" else ""


func _load(path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	var tex := read(path, limit) if limit > 0 else null
	return tex if tex else ERR_SKIP  # Godot's own loader takes it


# The texture in a .ctex file with its longest side at most max_side; null = nothing to shrink here.
static func read(path: String, max_side: int) -> ImageTexture:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < HEADER or f.get_buffer(4).get_string_from_ascii() != "GST2":
		return null
	f.seek(36)
	var kind := f.get_32()  # 0 = raw GPU data
	var w := f.get_16()
	var h := f.get_16()
	var mips := f.get_32()
	var format := f.get_32()
	if kind != 0 or mips < 1 or maxi(w, h) <= max_side or not BLOCK.has(format):
		return null
	var skip := 0
	var drop := 0
	while maxi(w >> drop, h >> drop) > max_side:
		skip += _mip_bytes(w >> drop, h >> drop, BLOCK[format])
		drop += 1
	f.seek(HEADER + skip)
	var data := f.get_buffer(f.get_length() - HEADER - skip)
	var img := Image.create_from_data(w >> drop, h >> drop, true, format, data)
	if img == null or img.is_empty():
		return null
	shrunk += 1
	saved_mb += skip / 1048576.0
	return ImageTexture.create_from_image(img)


static func _mip_bytes(w: int, h: int, block: int) -> int:
	return maxi(1, ceili(w / 4.0)) * maxi(1, ceili(h / 4.0)) * block
