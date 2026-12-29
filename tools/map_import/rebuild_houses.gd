# RebuildHouses - D-224: builds every generated house, garage and shop of the saved map cells anew without a map rebuild
# (houses/house_swap.gd says what is swapped and where the old cells are kept). Resumable: just start it again. Needs a window (not --headless).
# Args, all optional: --rows=<first>_<last> --cols=<first>_<last> --dir=<cells folder> --dry (compare only, nothing saved)
# --again or the word "again" in tests/_look/rebuild_houses_in.txt (also cells that are done already, after a change in the house code).
# Afterwards: make_light_files, build_grass_masks, build_world_map. Log: tests/_look/rebuild_houses.txt, last line "DONE ...".
# Depends on: build_cells.gd, houses/house_swap.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")
const HouseSwap := preload("res://tools/map_import/houses/house_swap.gd")


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MINIMIZED
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--rows="):
			BuildCells.only_rows = Vector2i(int(v.get_slice("_", 0)), int(v.get_slice("_", 1)))
		elif a.begins_with("--cols="):
			BuildCells.only_cols = Vector2i(int(v.get_slice("_", 0)), int(v.get_slice("_", 1)))
		elif a.begins_with("--dir="):
			BuildCells.cfg_override = {"cells_dir": v}
			ResourceLoader.set_abort_on_missing_resources(false)
		elif a == "--again":
			HouseSwap.again = true
		elif a == "--dry":
			HouseSwap.dry = true
	if FileAccess.get_file_as_string("res://tests/_look/rebuild_houses_in.txt").contains("again"):  # started without arguments
		HouseSwap.again = true
	BuildCells.houses_only = true
	var builder := Node.new()
	builder.set_script(BuildCells)
	add_child(builder)
