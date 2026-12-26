# FixRoadClutter — D-133: runs build_cells in its clutter_only mode over the built world: every saved cell has the
# clutter props (hydrants, trash, debris - not cars) that stand on a carriageway taken out, with their colliders and
# loot spots, without rebuilding anything else. New builds already keep them off the road (build_cells put()).
# Depends on: build_cells.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")


func _ready() -> void:
	BuildCells.clutter_only = true
	var builder := Node.new()
	builder.set_script(BuildCells)
	add_child(builder)
