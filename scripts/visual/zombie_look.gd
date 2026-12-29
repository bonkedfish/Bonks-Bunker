# ZombieLook — D-139 / D-212 per-zombie variation on top of the shared models, presentation only (every peer): dress()
# swaps each skinned surface's material for one shared zombie_skin shader copy made from it (cached per source
# material, so 48 zombies still share a handful of materials) with the look textures baked for that model
# (tools/characters/bake_zombie_look.py; a model without them - the kit fallbacks - keeps its own texture), vary()
# rolls this activation's skin and cloth tone, blood and dust from the replicated style seed into instance uniforms.
# D-214: the dead people (assets/characters/dead, tools/characters/build_dead.py) come with their look textures already
# on them (<id>_albedo + <id>_mask); what each may have or lack (hair, hat, a hand - the shader's `parts` bits) is rolled
# from the same seed, so every peer sees the same person.
# (Blood from hits: BloodFx.) Numbers: data/art/zombie_look.json. Depends on: DataLoader, ZombieGait (rags).
class_name ZombieLook
extends RefCounted

const DATA_PATH := "res://data/art/zombie_look.json"
const LOOK_DIR := "res://assets/characters/mixamo/look/"
const SHADER := preload("res://shaders/zombie_skin.gdshader")
const SHADER_CUT := preload("res://shaders/zombie_skin_cut.gdshader")

static var tuning: Dictionary = {}
static var _mats: Dictionary = {}  # source material -> zombie ShaderMaterial
static var _fresh_to_rotten: Dictionary = {}  # material -> its far-gone twin
static var _rotten_to_fresh: Dictionary = {}  # and back
static var _people: Dictionary = {}  # material of a dead person -> its "parts" entry
static var _plain: ImageTexture  # mask of a model with no baked look: no tint, no occlusion, no blood


static func data() -> Dictionary:
	if tuning.is_empty():
		tuning = DataLoader.load_json(DATA_PATH)
	return tuning


# Converts every skinned mesh under `body`; returns them (keep the list: vary uses it).
static func dress(body: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var rag_m := float(ZombieGait.tuning().get("presence", {}).get("rag_visible_m", 30.0))
	for n: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.is_queued_for_deletion() or _dying(mi, body):
			continue  # the model set_model just replaced (freed at the end of the frame)
		if mi.has_meta("rag"):  # D-140 rags: solid shadows, drawn only up close
			mi.visibility_range_end = rag_m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.skin == null or mi.mesh == null:
			continue  # weapons, gear props
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			if src is BaseMaterial3D:
				mi.set_surface_override_material(s, _material(src))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		out.append(mi)
	return out


# True when `n` or any parent up to `body` is queued for deletion.
static func _dying(n: Node, body: Node) -> bool:
	var p := n.get_parent()
	while p and p != body:
		if p.is_queued_for_deletion():
			return true
		p = p.get_parent()
	return false


# tint (enemies.json, [r, g, b, amount]): a named enemy's own colour - dyes the clothes, a third of it on the skin.
static func vary(meshes: Array[MeshInstance3D], style_seed: int, tint := []) -> void:
	var t := data()
	var rng := RandomNumberGenerator.new()
	rng.seed = style_seed * 7919 + 17
	var light := _roll(rng, t.skin_light)
	var skin: Color = _tone(rng, t.skin_tones) * light
	var cloth: Color = _tone(rng, t.cloth_tones) * _roll(rng, t.cloth_light)
	var blood := Vector3(_roll(rng, t.fed_blood), _roll(rng, t.wound_blood), _roll(rng, t.wet))
	var dust := _roll(rng, t.dust)
	if tint.size() == 4:
		var dye := Color(tint[0], tint[1], tint[2]) * float(t.tint_gain)
		cloth = cloth.lerp(dye, minf(float(tint[3]) * 2.0, 1.0))
		skin = skin.lerp(dye * 0.6, float(tint[3]) * 0.35)
	var rotten := rng.randf() < float(t.rotten.chance)
	var swap := _fresh_to_rotten if rotten else _rotten_to_fresh
	if rotten:
		blood += Vector3(1.0, 1.0, 0.0) * float(t.rotten.blood_less)
	var parts := _parts(rng, meshes)
	for mi in meshes:
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter("parts", parts)
			for s in mi.get_surface_override_material_count():
				var m := mi.get_surface_override_material(s)
				if swap.has(m):
					mi.set_surface_override_material(s, swap[m])
			mi.set_instance_shader_parameter("skin_tint", Vector3(skin.r, skin.g, skin.b))
			mi.set_instance_shader_parameter("cloth_tint", Vector3(cloth.r, cloth.g, cloth.b))
			mi.set_instance_shader_parameter("blood", blood)
			mi.set_instance_shader_parameter("dust", dust)


# D-224 C: how strongly it glows through the skin (0 = not at all). Set again for every activation, as the bodies are shared.
static func glow(meshes: Array[MeshInstance3D], power: float) -> void:
	for mi in meshes:
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter("glow", power)


# D-214 which hair / hat / hands this one has (bits, see zombie_skin.gdshaderinc). A hat goes over the hair; at most
# one hand is gone. Rolled last, so the other rolls stay what they were for a seed.
static func _parts(rng: RandomNumberGenerator, meshes: Array[MeshInstance3D]) -> int:
	var p := {}
	for mi in meshes:
		if is_instance_valid(mi) and mi.get_surface_override_material_count() > 0:
			p = _people.get(mi.get_surface_override_material(0), p)
	if p.is_empty():
		return 15
	var hat := rng.randf() < float(p.get("hat", 0.0))
	var hair := rng.randf() < float(p.get("hair", 1.0)) and not hat
	var lost := rng.randf()
	var r := float(p.get("no_right_hand", 0.0))
	var l := float(p.get("no_left_hand", 0.0))
	return int(hair) | int(hat) << 1 | int(lost >= r) << 2 | int(lost < r or lost >= r + l) << 3


static func _roll(rng: RandomNumberGenerator, r: Array) -> float:
	return rng.randf_range(float(r[0]), float(r[1]))


# A colour between two neighbours of the list (plain multipliers, 1 = the baked colour).
static func _tone(rng: RandomNumberGenerator, list: Array) -> Color:
	var a: Array = list[rng.randi() % list.size()]
	var b: Array = list[rng.randi() % list.size()]
	return Color(a[0], a[1], a[2]).lerp(Color(b[0], b[1], b[2]), rng.randf() * 0.5)


static func _material(src: BaseMaterial3D) -> ShaderMaterial:
	if _mats.has(src):
		return _mats[src]
	var t := data()
	var m := ShaderMaterial.new()
	m.shader = SHADER if src.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED else SHADER_CUT
	var file := src.albedo_texture.resource_path.get_file() if src.albedo_texture else ""
	var baked: Dictionary = t.baked.get(file, {})
	var person := file.get_basename().trim_suffix("_albedo")
	if (t.people as Dictionary).has(person):
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("mask_tex", LookFiles.fetch(src.albedo_texture.resource_path.get_base_dir().path_join(person + "_mask.png")))
		m.set_shader_parameter("dusty", true)
		_people[m] = t.people[person]
	elif not baked.is_empty() and ResourceLoader.exists(LOOK_DIR + str(baked.look) + "_albedo.png"):
		_wear(m, str(baked.look))
	else:
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("albedo_color", src.albedo_color)
		m.set_shader_parameter("mask_tex", _plain_mask())
	if src.normal_enabled and src.normal_texture:
		m.set_shader_parameter("normal_tex", src.normal_texture)
	for k: String in t.surface:
		var v: Variant = t.surface[k]
		m.set_shader_parameter(k, Color(v[0], v[1], v[2]) if v is Array else float(v))
	_mats[src] = m
	if baked.has("rotten") and ResourceLoader.exists(LOOK_DIR + str(baked.rotten) + "_albedo.png"):
		var r := m.duplicate() as ShaderMaterial
		_wear(r, str(baked.rotten))
		r.set_shader_parameter("normal_tex", LookFiles.fetch(LOOK_DIR + str(baked.rotten) + "_normal.png"))
		r.set_shader_parameter("gaunt", float(t.rotten.gaunt_m))
		_fresh_to_rotten[m] = r
		_rotten_to_fresh[r] = m
	return m


# What _material(src) will read (LookFiles).
static func files(src: BaseMaterial3D) -> Array:
	var file := src.albedo_texture.resource_path.get_file() if src.albedo_texture else ""
	var baked: Dictionary = data().baked.get(file, {})
	var person := file.get_basename().trim_suffix("_albedo")
	var out := []
	if (data().people as Dictionary).has(person):
		out.append(src.albedo_texture.resource_path.get_base_dir().path_join(person + "_mask.png"))
	elif not baked.is_empty():
		out.append_array([LOOK_DIR + str(baked.look) + "_albedo.png", LOOK_DIR + str(baked.look) + "_mask.png"])
	if baked.has("rotten"):
		out.append_array([LOOK_DIR + str(baked.rotten) + "_albedo.png", LOOK_DIR + str(baked.rotten) + "_mask.png", LOOK_DIR + str(baked.rotten) + "_normal.png"])
	return out


static func _wear(m: ShaderMaterial, look: String) -> void:
	m.set_shader_parameter("albedo_tex", LookFiles.fetch(LOOK_DIR + look + "_albedo.png"))
	m.set_shader_parameter("mask_tex", LookFiles.fetch(LOOK_DIR + look + "_mask.png"))
	m.set_shader_parameter("dusty", true)


static func _plain_mask() -> ImageTexture:
	if _plain == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.set_pixel(0, 0, Color(0.5, 1.0, 0.0, 0.0))
		_plain = ImageTexture.create_from_image(img)
	return _plain
