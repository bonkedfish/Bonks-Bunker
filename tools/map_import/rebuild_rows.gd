# RebuildRows — D-129: re-runs build_cells for a block of cells only (first_row..last_row, first_col..last_col,
# inclusive; last_col -1 = every column), leaving the rest of world/generated/cells as it is - e.g. after changing one landmark's trees or ground paint. Rows are 256 m
# bands from the map's z_min, columns from its x_min (data/map/import_config.json). Run build_grass_masks afterwards, as after a full build.
# D-218: `-- 3 5 20 22` on the command line overrides them (rebuild_landmarks.gd).
# rebuild_cottonmill.tscn = rows 0-2, columns 0-2 (the Cottonmill disc golf course; ~25 cells built instead of 800). Depends on: build_cells.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")

@export var first_row := 0
@export var last_row := 2
@export var first_col := 0
@export var last_col := -1


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() == 4:
		first_row = int(a[0])
		last_row = int(a[1])
		first_col = int(a[2])
		last_col = int(a[3])
	BuildCells.only_rows = Vector2i(first_row, last_row)
	BuildCells.only_cols = Vector2i(first_col, last_col) if last_col >= 0 else Vector2i(-1, -1)
	var builder := Node.new()
	builder.set_script(BuildCells)
	add_child(builder)
