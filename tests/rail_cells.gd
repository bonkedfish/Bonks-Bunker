# RailCells - D-227 (same idea as tests/preview_cells.gd): builds some map cells into a folder of their own (never the real one), for looking at them and for tests. Landmarks far away or whose scene this copy lacks are left out.
# Args: --rows=<first>_<last> --cols=<first>_<last> --dir=<res folder>. Depends on: tools/map_import/build_cells.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")


func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.trim_prefix("--").get_slice("=", 0)] = s.get_slice("=", 1)
	BuildCells.only_rows = Vector2i(int(a.rows.get_slice("_", 0)), int(a.rows.get_slice("_", 1)))
	BuildCells.only_cols = Vector2i(int(a.cols.get_slice("_", 0)), int(a.cols.get_slice("_", 1)))
	var all: Dictionary = DataLoader.load_json("res://data/map/landmarks.json")
	all.merge(DataLoader.load_json("res://data/map/pois.json").pois)
	ResourceLoader.set_abort_on_missing_resources(false)
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var part := CellGrid.from_config(cfg).rect_of(Vector2i(BuildCells.only_cols.x, BuildCells.only_rows.x)).merge(CellGrid.from_config(cfg).rect_of(Vector2i(BuildCells.only_cols.y, BuildCells.only_rows.y))).grow(700.0)
	var skip: Array = all.keys().filter(func(k: String) -> bool: return not part.has_point(proj.to_local(float(all[k].lat), float(all[k].lon))) or not _loads(str(all[k].scene)))
	print("left out: ", skip)
	BuildCells.cfg_override = {"cells_dir": a.dir, "build_batch_rows": 1.0, "skip_landmarks": skip}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(a.dir))
	var b := Node.new()
	b.set_script(BuildCells)
	add_child(b)


func _loads(path: String) -> bool:
	var ps := load(path) as PackedScene if ResourceLoader.exists(path) else null
	var n := ps.instantiate() if ps else null
	if n == null:
		return false
	n.free()
	return true
