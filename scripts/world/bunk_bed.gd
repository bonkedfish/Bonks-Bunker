# BunkBed — D-205 a bunk bed placed in a hand-built scene (Bonk's bunker): shows BunkBedMesh at this node (floor
# level, length along local x, head at -x). The scene keeps its old box colliders for standing / E spots.
# Group "no_merge" (StaticMeshMerger leaves it alone). Depends on: BunkBedMesh.
extends Node3D

@export var guard_side := 1  # which long side (+z / -z) has the upper bunk's guard rail: the room side


func _ready() -> void:
	add_to_group("no_merge")
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = BunkBedMesh.mesh(guard_side)
	add_child(mi)
