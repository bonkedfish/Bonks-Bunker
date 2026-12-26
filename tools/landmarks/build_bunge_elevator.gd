# BuildBungeElevator — landmark builder for the Bunge grain elevator (D-219; run this scene directly, no
# internet). Reads data/landmarks/bunge_elevator.json, writes world/landmarks/bunge_elevator.scn (placed by
# data/map/landmarks.json). Re-run after editing the data, then re-run build_cells (terrain pad + navmesh).
# Log: tests/_look/bunge_elevator_build.txt. Depends on: DataLoader, LandmarkKit, bunge_elevator.gd.
extends Node

const DATA_PATH := "res://data/landmarks/bunge_elevator.json"
const Elevator := preload("res://tools/landmarks/bunge_elevator.gd")


func _ready() -> void:
	var d := DataLoader.load_json(DATA_PATH)
	var k := LandmarkKit.new("BungeElevator", d.materials)
	Elevator.build(k, d)
	var msg := k.save(str(d.out_path))
	print(msg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/bunge_elevator_build.txt", FileAccess.WRITE)
	f.store_string(msg)
	f.close()
	get_tree().quit()
