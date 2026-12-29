# ClubCells - D-227 B: builds the map cells round the country club into a folder of their own (never the real one), so that roads, pads, lots and trees can be looked at and
# walked on in a copy without the whole map and without the downloaded models (small boxes stand for those).
# Args: --rows=<first>_<last> --cols=<first>_<last> --dir=<folder>. Depends on: tools/map_import/build_cells.gd, VegetationBuilder.stand_ins.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")
const KEEP := ["country_club", "kcc_clubhouse", "kcc_cart_barn", "kcc_pool_house", "kcc_halfway", "kcc_greenkeeper"]


func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.trim_prefix("--").get_slice("=", 0)] = s.get_slice("=", 1)
	BuildCells.only_rows = Vector2i(int(a.rows.get_slice("_", 0)), int(a.rows.get_slice("_", 1)))
	BuildCells.only_cols = Vector2i(int(a.cols.get_slice("_", 0)), int(a.cols.get_slice("_", 1)))
	BuildCells.cfg_override = {"cells_dir": a.dir, "build_batch_rows": 1.0}
	BuildCells.cfg_override["skip_landmarks"] = (DataLoader.load_json("res://data/map/landmarks.json").keys() + DataLoader.load_json("res://data/map/pois.json").pois.keys()).filter(func(k: String) -> bool: return not k in KEEP)
	preload("res://tools/map_import/vegetation_builder.gd").stand_ins = true
	ResourceLoader.set_abort_on_missing_resources(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(a.dir))
	var b := Node.new()
	b.set_script(BuildCells)
	add_child(b)
