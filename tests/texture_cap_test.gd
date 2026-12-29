# TextureCapTest - D-221: every GPU-compressed texture under assets/textures loads through TextureCap at 1024 with the right size, all mipmaps and the
# same picture as Godot's own loader gives at that mipmap; small ones are left alone; also from a loading thread. Headless.
# Log: tests/_look/texture_cap_test.txt ("N failure(s)").
extends Node

var _log := PackedStringArray()
var _bad := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var files := PackedStringArray()
	for d in DirAccess.get_directories_at("res://assets/textures"):
		for f in DirAccess.get_files_at("res://assets/textures/" + d):
			if f.ends_with(".import") and ResourceLoader.exists("res://assets/textures/%s/%s" % [d, f.trim_suffix(".import")]):
				files.append("res://assets/textures/%s/%s" % [d, f.trim_suffix(".import")])
	var full := {}
	TextureCap.install(0)
	var t0 := Time.get_ticks_msec()
	for p in files:
		var t := ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		full[p] = [t.get_width(), t.get_height(), t.get_image()] if t else null
	var t1 := Time.get_ticks_msec()
	TextureCap.install(1024)
	var got := {}
	for p in files:
		ResourceLoader.load_threaded_request(p, "Texture2D")
	for p in files:
		got[p] = ResourceLoader.load_threaded_get(p)
	var t2 := Time.get_ticks_msec()
	var big := 0
	for p: String in files:
		if full[p] == null:
			continue
		var was: Array = full[p]
		var t := got[p] as Texture2D
		var side := maxi(was[0], was[1])
		var img: Image = was[2]
		if side <= 1024 or not img.is_compressed() or not img.has_mipmaps():
			_check(t != null and t.get_width() == was[0], "%s left alone" % p)
			continue
		big += 1
		_check(t is ImageTexture and maxi(t.get_width(), t.get_height()) <= 1024 and maxi(t.get_width(), t.get_height()) > 500, "%s is %s" % [p, t.get_size() if t else "null"])
		if not t is ImageTexture:
			continue
		var small := t.get_image()
		if small == null:
			continue
		_check(small.has_mipmaps() and small.get_format() == img.get_format(), "%s format, mipmaps" % p)
		var n := 1
		while maxi(int(was[0]) >> n, int(was[1]) >> n) > 1024:
			n += 1
		_check(small.get_data() == img.get_data().slice(img.get_mipmap_offset(n)), "%s same picture as mipmap %d" % [p, n])
	_log.append("%d textures, %d made smaller, %.0f MB saved; full %d ms, capped (threads) %d ms" % [files.size(), big, TextureCap.saved_mb, t1 - t0, t2 - t1])
	_check(big > 0, "there was something to shrink")
	_log.append("%d failure(s)" % _bad)
	var f := FileAccess.open("res://tests/_look/texture_cap_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	print("\n".join(_log))
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		_log.append("FAIL " + what)
