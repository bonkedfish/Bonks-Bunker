# CraterCells - D-224 C: builds the map cells round the bomb crater into a folder of their own (never the real one), with the crater or as the field was.
# Args: --rows=<first>_<last> --cols=<first>_<last> --dir=<res folder> [--without]. Depends on: tools/map_import/build_cells.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")


func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.trim_prefix("--").get_slice("=", 0)] = s.get_slice("=", 1)
	BuildCells.only_rows = Vector2i(int(a.rows.get_slice("_", 0)), int(a.rows.get_slice("_", 1)))
	BuildCells.only_cols = Vector2i(int(a.cols.get_slice("_", 0)), int(a.cols.get_slice("_", 1)))
	BuildCells.cfg_override = {"cells_dir": a.dir, "build_batch_rows": 1.0}
	var skip: Array = DataLoader.load_json("res://data/map/landmarks.json").keys() + DataLoader.load_json("res://data/map/pois.json").pois.keys()
	for k: String in ["archway"] if a.has("without") else ["archway", "bomb_crater"]:   # the others are far away (and not all of them are in every copy)
		skip.erase(k)
	BuildCells.cfg_override["skip_landmarks"] = skip
	ResourceLoader.set_abort_on_missing_resources(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(a.dir))
	var b := Node.new()
	b.set_script(BuildCells)
	add_child(b)
