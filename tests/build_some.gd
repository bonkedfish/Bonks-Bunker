# BuildSome - D-227: builds a few map cells beside the real map, for looking at them and for tests: -- --rows=6_7 --cols=8_8 [--dir=res://tests/_look/cells].
# Same as rebuild_rows.tscn with another cells folder and one-row batches. Depends on: build_cells.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")

var _index := ""
var _had := {}


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var dir := "res://tests/_look/cells"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--rows="):
			BuildCells.only_rows = Vector2i(int(v.get_slice("_", 0)), int(v.get_slice("_", 1)))
		elif a.begins_with("--cols="):
			BuildCells.only_cols = Vector2i(int(v.get_slice("_", 0)), int(v.get_slice("_", 1)))
		elif a.begins_with("--dir="):
			dir = v
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var all: Dictionary = DataLoader.load_json("res://data/map/landmarks.json")
	all.merge(DataLoader.load_json("res://data/map/pois.json").pois)
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var grid := CellGrid.from_config(cfg)
	var part := grid.rect_of(Vector2i(BuildCells.only_cols.x, BuildCells.only_rows.x)).merge(grid.rect_of(Vector2i(BuildCells.only_cols.y, BuildCells.only_rows.y))).grow(500.0)
	BuildCells.cfg_override["skip_landmarks"] = all.keys().filter(func(k: String) -> bool:  # far ones, and those this copy cannot load
		return not part.has_point(proj.to_local(float(all[k].lat), float(all[k].lon))) or not _loads(str(all[k].scene)))
	print("left out near here: ", all.keys().filter(func(k: String) -> bool: return part.has_point(proj.to_local(float(all[k].lat), float(all[k].lon))) and (BuildCells.cfg_override.skip_landmarks as Array).has(k)))
	BuildCells.cfg_override["cells_dir"] = dir
	BuildCells.cfg_override["build_batch_rows"] = BuildCells.only_rows.y - BuildCells.only_rows.x + 1
	_index = dir + "/index.json"
	_had = DataLoader.load_json(_index).get("landmarks", {}) if FileAccess.file_exists(_index) else {}
	var b := Node.new()
	b.set_script(BuildCells)
	add_child(b)


# The heights of the landmarks of earlier runs stay in the index.
func _exit_tree() -> void:
	if not FileAccess.file_exists(_index):
		return
	var j := DataLoader.load_json(_index)
	j.landmarks = _had.merged(j.get("landmarks", {}), true)
	var f := FileAccess.open(_index, FileAccess.WRITE)
	f.store_string(JSON.stringify(j, "\t"))
	f.close()


func _loads(path: String) -> bool:
	var ps := load(path) as PackedScene if ResourceLoader.exists(path) else null
	var n := ps.instantiate() if ps else null
	if n == null:
		return false
	n.free()
	return true
