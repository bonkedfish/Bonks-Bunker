# ReskinHouses - D-218: gives every generated house and shop in the saved map cells its new look without a map rebuild
# (house_reskin.gd says what is swapped and where the old cells are kept). Resumable: just start it again.
# Args, all optional: --rows=<first>_<last> --cols=<first>_<last> --dir=<cells folder> --dry (compare only, nothing saved)
# --again or the word "again" in tests/_look/reskin_in.txt (also cells that are done already, after a change in the house code).
# Log: tests/_look/reskin_houses.txt, last line "DONE ...". Depends on: build_cells.gd, house_reskin.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")
const HouseReskin := preload("res://tools/map_import/house_reskin.gd")


func _ready() -> void:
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
			HouseReskin.again = true
		elif a == "--dry":
			HouseReskin.dry = true
	if FileAccess.get_file_as_string("res://tests/_look/reskin_in.txt").contains("again"):  # started without arguments
		HouseReskin.again = true
	BuildCells.houses_only = true
	var builder := Node.new()
	builder.set_script(BuildCells)
	add_child(builder)
