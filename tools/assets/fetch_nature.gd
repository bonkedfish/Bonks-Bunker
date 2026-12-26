# FetchNature - D-219: downloads the CC0 plant, bark and leaf sources in data/art/nature_sources.json (ambientCG zips, Poly Haven models and
# textures at 1K) into assets/nature_src/<name>/, git-ignored and .gdignore'd: input for bakes, never shipped as is. Files on disk are skipped.
# Log: tests/_look/fetch_nature.txt, last line DONE. Depends on: DataLoader.
extends Node

const API := "https://api.polyhaven.com/files/"
var _cfg: Dictionary
var _http: HTTPRequest
var _log := PackedStringArray()


func _ready() -> void:
	_cfg = DataLoader.load_json("res://data/art/nature_sources.json")
	_http = HTTPRequest.new()
	_http.timeout = 300.0
	add_child(_http)
	_save(str(_cfg.out_dir) + "/.gdignore", "sources for bakes".to_utf8_buffer())
	for id: String in _cfg.ambientcg:
		await _zip(id, str(_cfg.ambientcg[id]))
	for id: String in _cfg.polyhaven_models:
		var info: Dictionary = await _json(API + id)
		var g: Dictionary = info.get("gltf", {}).get("1k", {}).get("gltf", {})
		if g.is_empty():
			_say("%s: no 1k glTF" % id)
			continue
		var n := await _file(str(g.url), "%s/%s/%s" % [_cfg.out_dir, id, str(g.url).get_file()])
		for inc: String in g.get("include", {}):
			n += await _file(str(g.include[inc].url), "%s/%s/%s" % [_cfg.out_dir, id, inc])
		_say("%s: %.1f MB" % [id, n / 1048576.0])
	for id: String in _cfg.polyhaven_textures:
		var info: Dictionary = await _json(API + id)
		var n := 0
		for m: String in info:
			if m in ["Diffuse", "nor_gl", "Rough", "Alpha", "AO"] and info[m].has("1k") and info[m]["1k"].has("jpg"):
				n += await _file(str(info[m]["1k"].jpg.url), "%s/%s/%s.jpg" % [_cfg.out_dir, id, m.to_lower()])
		_say("%s: %.1f MB" % [id, n / 1048576.0])
	_say("DONE")
	get_tree().quit()


func _zip(id: String, kind: String) -> void:
	var dir := "%s/%s" % [_cfg.out_dir, id]
	if DirAccess.dir_exists_absolute(dir):
		return
	var b := await _get_bytes(str(_cfg.ambientcg_url) % [id, kind])
	if b.size() < 10000:
		_say("%s: FAILED (%d bytes)" % [id, b.size()])
		return
	var tmp := "user://nature.zip"
	_save(tmp, b)
	var z := ZIPReader.new()
	if z.open(tmp) != OK:
		_say("%s: not a zip" % id)
		return
	for f in z.get_files():
		if f.ends_with(".jpg") and not f.contains("NormalDX") and not f.contains("Displacement"):
			_save("%s/%s" % [dir, f.get_file()], z.read_file(f))
	z.close()
	_say("%s: %.1f MB" % [id, b.size() / 1048576.0])


func _file(url: String, path: String) -> int:
	if FileAccess.file_exists(path):
		return 0
	var b := await _get_bytes(url)
	if not b.is_empty():
		_save(path, b)
	return b.size()


func _json(url: String) -> Dictionary:
	var j: Variant = JSON.parse_string((await _get_bytes(url)).get_string_from_utf8())
	return j if j is Dictionary else {}


func _get_bytes(url: String) -> PackedByteArray:
	if _http.request(url, ["User-Agent: " + str(_cfg.user_agent)]) != OK:
		return PackedByteArray()
	var r: Array = await _http.request_completed
	return r[3] if r[1] == 200 else PackedByteArray()


func _save(path: String, b: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


func _say(s: String) -> void:
	_log.append(s)
	var f := FileAccess.open("res://tests/_look/fetch_nature.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
