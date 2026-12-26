# Purpose: download the art files listed in res://tools/assets/fetch_list.json (url -> project path) straight into
# the project, so third-party textures / models arrive without hand-copying from a browser's Downloads folder.
# Short-lived signed links (Sketchfab) go in the git-ignored res://tests/_look/fetch_now.json, removed after use.
# Skips files already present (with the listed size, when one is given). Log: res://tests/_look/fetch_assets.txt.
# Depends on: HTTPRequest (engine only). Run: res://tools/assets/fetch_assets.tscn
extends Node

var _log := PackedStringArray()


func _ready() -> void:
	var items: Array = []
	for list: String in ["res://tools/assets/fetch_list.json", "res://tests/_look/fetch_now.json"]:
		var f := FileAccess.open(list, FileAccess.READ)
		if f:
			items.append_array(JSON.parse_string(f.get_as_text()))
			f.close()
	if FileAccess.file_exists("res://tests/_look/fetch_now.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("res://tests/_look/fetch_now.json"))
	var ok := 0
	for it: Dictionary in items:
		var path := str(it.path)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		if FileAccess.file_exists(path) and (int(it.get("size", -1)) < 0
				or FileAccess.get_file_as_bytes(path).size() == int(it.size)):
			_log.append("have %s" % path)
			ok += 1
			continue
		var req := HTTPRequest.new()
		req.download_file = ProjectSettings.globalize_path(path)
		req.timeout = 300.0
		add_child(req)
		req.request(str(it.url))
		var res: Array = await req.request_completed
		req.queue_free()
		var size := FileAccess.get_file_as_bytes(path).size() if FileAccess.file_exists(path) else 0
		var good: bool = res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200 and size > 0
		_log.append("%s %s  (http %d, %d bytes)" % ["got " if good else "FAIL", path, res[1], size])
		if good:
			ok += 1
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_log.insert(0, "fetched %d / %d" % [ok, items.size()])
	var o := FileAccess.open("res://tests/_look/fetch_assets.txt", FileAccess.WRITE)
	o.store_string("\n".join(_log))
	o.close()
	get_tree().quit()
