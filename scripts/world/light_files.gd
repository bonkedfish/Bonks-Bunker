# LightFiles - D-221: finds the light version of a map cell or landmark made by tools/map_import/make_light_files (cells: ground, colliders, spawn
# markers, loot boxes, no pictures; landmarks: everything but their meshes, which LandmarkLooks fills in when somebody comes near).
# In the editor a light file made from an older version of its original is not used (sizes in index.json), so a rebuilt place never shows an old
# shape: run the tool again. An exported game trusts the index. Depends on: DataLoader.
class_name LightFiles
extends RefCounted

const CELLS := "res://world/generated/cells_light"
const LANDMARKS := "res://world/generated/landmark_shells"

static var _index: Dictionary = {}  # dir -> {file name -> bytes of the original}
static var stale := 0               # originals newer than their light file


# "" = there is none to use.
static func path_for(full: String, dir: String) -> String:
	if not _index.has(dir):
		var p := dir + "/index.json"
		_index[dir] = DataLoader.load_json(p) if FileAccess.file_exists(p) else {}
		print("LightFiles: %d in %s" % [_index[dir].size(), dir])
	var file := full.get_file()
	var known: Dictionary = _index[dir]
	if full == "" or not known.has(file):
		return ""
	if OS.has_feature("editor") and int(known[file]) != size_of(full):
		stale += 1
		if stale <= 3:
			push_warning("LightFiles: %s was rebuilt; run tools/map_import/make_light_files.tscn again" % file)
		return ""
	return dir + "/" + file


static func size_of(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f else 0


static func forget() -> void:
	_index.clear()
