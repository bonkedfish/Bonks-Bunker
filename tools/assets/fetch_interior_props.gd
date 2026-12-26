# FetchInteriorProps — asset import (run this scene directly, on a machine with internet), 12-12.
# Lists Poly Haven's models, keeps those in data/art/interior_props_source.json `categories` and none of `exclude`,
# and downloads each one's glTF at `resolution` with every file it includes (md5-checked) into out_dir/<id>/.
# Models already on disk are skipped, so it can be run again after a failure. Writes out_dir/manifest.json
# (id, name, categories, files) and prints progress. Open the editor once afterwards so Godot imports the glTFs.
# Depends on: DataLoader.
extends Node

const DATA_PATH := "res://data/art/interior_props_source.json"

var _http: HTTPRequest
var _cfg: Dictionary


func _ready() -> void:
	_cfg = DataLoader.load_json(DATA_PATH)
	_http = HTTPRequest.new()
	_http.timeout = 300.0
	add_child(_http)
	var out_dir := str(_cfg.out_dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var listing: Variant = JSON.parse_string((await _download(str(_cfg.assets_url))).get_string_from_utf8())
	if typeof(listing) != TYPE_DICTIONARY:
		_finish("PROPS: could not read the model listing")
		return
	var ids: Array = []
	for id: String in listing:
		var cats: Array = listing[id].get("categories", [])
		var keep := false
		for c: Variant in cats:
			if str(c) in _cfg.exclude:
				keep = false
				break
			if str(c) in _cfg.categories:
				keep = true
		if keep:
			ids.append(id)
	ids.sort()
	print("PROPS: %d models to fetch" % ids.size())
	var mpath := out_dir + "/manifest.json"
	var manifest: Dictionary = {"source": _cfg.source, "license": "CC0 1.0", "models": {}}
	if FileAccess.file_exists(mpath):
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(mpath))
		if typeof(old) == TYPE_DICTIONARY:
			manifest = old
	var total := 0
	var failed := 0
	var n := 0
	for id: String in ids:
		n += 1
		var gltf_path := "%s/%s/%s.gltf" % [out_dir, id, id]
		if manifest.models.has(id) and FileAccess.file_exists(gltf_path):
			continue
		var files: Variant = JSON.parse_string((await _download(str(_cfg.api_files_url) % id)).get_string_from_utf8())
		var entry: Dictionary = {}
		if typeof(files) == TYPE_DICTIONARY:
			entry = files.get("gltf", {}).get(str(_cfg.resolution), {}).get("gltf", {})
		if not entry.has("url"):
			print("PROPS: %s: no %s glTF" % [id, _cfg.resolution])
			failed += 1
			continue
		var parts := {gltf_path.get_file(): entry}
		for rel: String in entry.get("include", {}):
			parts[rel] = entry.include[rel]
		var saved := {}
		var ok := true
		for rel: String in parts:
			if rel.contains("..") or rel.begins_with("/"):
				ok = false
				break
			var e: Dictionary = parts[rel]
			var bytes := await _download(str(e.url))
			if bytes.is_empty() or (e.has("md5") and _md5(bytes) != str(e.md5)):
				print("PROPS: %s %s: download failed or md5 mismatch" % [id, rel])
				ok = false
				break
			var path := "%s/%s/%s" % [out_dir, id, rel]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_buffer(bytes)
			f.close()
			total += bytes.size()
			saved[rel] = bytes.size()
		if not ok:
			failed += 1
			continue
		manifest.models[id] = {"name": str(listing[id].get("name", id)), "categories": listing[id].get("categories", []),
			"page": "https://polyhaven.com/a/" + id, "gltf": gltf_path, "files": saved}
		print("PROPS: %d/%d %s (%.1f MB so far)" % [n, ids.size(), id, total / 1048576.0])
		if n % 10 == 0:
			_save(mpath, manifest)
	_save(mpath, manifest)
	_finish("PROPS: %d models listed, %d in the manifest, %.1f MB downloaded this run, %d problems" % [ids.size(), manifest.models.size(), total / 1048576.0, failed])


func _save(path: String, manifest: Dictionary) -> void:
	var mf := FileAccess.open(path, FileAccess.WRITE)
	mf.store_string(JSON.stringify(manifest, "\t"))
	mf.close()


func _md5(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(bytes)
	return ctx.finish().hex_encode()


func _download(url: String) -> PackedByteArray:
	var err := _http.request(url, PackedStringArray(["User-Agent: " + str(_cfg.user_agent)]))
	if err != OK:
		return PackedByteArray()
	var res: Array = await _http.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		print("PROPS: %s failed (result %d, HTTP %d)" % [url, res[0], res[1]])
		return PackedByteArray()
	return res[3]


func _finish(message: String) -> void:
	print(message)
	var f := FileAccess.open("res://tests/_look/fetch_interior_props.txt", FileAccess.WRITE)
	f.store_string(message)
	f.close()
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()
