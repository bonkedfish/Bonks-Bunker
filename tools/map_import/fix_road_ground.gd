# FixRoadGround — D-134: runs build_cells in its terrain_only mode over the built world: every saved cell gets its
# visible ground mesh rebuilt sunk under roads, curbs, sidewalks and paths (streets.json "terrain_sink") so grass
# ground never pokes through the road; the collider and everything else stay as saved. New builds do this already.
# Run tools/map_import/build_grass_masks.tscn after it. Result: tests/_look/fix_road_ground.txt.
# Depends on: build_cells.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")


func _ready() -> void:
	BuildCells.terrain_only = true
	var builder := Node.new()
	builder.set_script(BuildCells)
	add_child(builder)
