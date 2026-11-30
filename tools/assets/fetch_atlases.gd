# FetchAtlases — asset import (run this scene directly, on a machine with internet) (D-130).
# For each atlas in data/art/atlases.json: downloads the ambientCG zip, checks its size against the data file,
# and saves only the listed maps (colour, opacity, normal) as <out_dir>/<key>/<map>.jpg. Atlases already on disk
# are skipped. Writes <out_dir>/<key>/source.json (id, page, licence, files). Depends on: DataLoader.
extends Node

const DATA_PATH := "res://data/art/atlases.json"

var _http: HTTPRequest
var _cfg: Dictionary


func _ready() -> void:
	_cfg = DataLoader.load_json(DATA_PATH)
	_http = HTTPRequest.new()
	_http.timeout = 300.0
	add_child(_http)
	var out_dir := str(_cfg.out_dir)
	var failed := 0
	for key: String in _cfg.atlases:
		var a: Dictionary = _cfg.atlases[key]
		var dir := "%s/%s" % [out_dir, key]
		if FileAccess.file_exists(dir + "/albedo.jpg") and FileAccess.file_exists(dir + "/opacity.jpg"):
			print("ATLAS: %s already downloaded, skipped" % key)
			continue
		var id := str(a.ambientcg_id)
		var bytes := await _download(str(_cfg.zip_url) % [id, a.zip])
		if bytes.size() != int(a.bytes):
			print("ATLAS: %s (%s): got %d bytes, expected %d, not saved" % [key, id, bytes.size(), int(a.bytes)])
			failed += 1
			continue
		var tmp := "user://atlas_%s.zip" % key
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		f.store_buffer(bytes)
		f.close()
		var zip := ZIPReader.new()
		if zip.open(tmp) != OK:
			print("ATLAS: %s: not a zip" % key)
			failed += 1
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		var saved := {}
		var names := zip.get_files()
		for map: String in a.maps:
			var want := "%s_%s%s" % [id, a.zip, a.maps[map]]
			if not names.has(want):
				print("ATLAS: %s: %s missing (zip has %s)" % [key, want, names])
				failed += 1
				continue
			var data := zip.read_file(want)
			var out := FileAccess.open("%s/%s.jpg" % [dir, map], FileAccess.WRITE)
			out.store_buffer(data)
			out.close()
			saved[map] = want
			print("ATLAS: %s %s %.1f MB" % [key, map, data.size() / 1048576.0])
		zip.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		var src := FileAccess.open(dir + "/source.json", FileAccess.WRITE)
		src.store_string(JSON.stringify({"ambientcg_id": id, "page": "https://ambientcg.com/view?id=" + id,
			"license": "CC0 1.0", "files": saved}, "\t"))
		src.close()
	print("ATLAS: done, %d problems" % failed)
	await get_tree().create_timer(5.0).timeout
	get_tree().quit()


func _download(url: String) -> PackedByteArray:
	var err := _http.request(url, PackedStringArray(["User-Agent: " + str(_cfg.user_agent)]))
	if err != OK:
		print("ATLAS: %s request error %d" % [url, err])
		return PackedByteArray()
	var res: Array = await _http.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		print("ATLAS: %s failed (result %d, HTTP %d)" % [url, res[0], res[1]])
		return PackedByteArray()
	return res[3]
