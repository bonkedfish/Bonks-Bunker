# BuildFutsalCourt — landmark builder for the downtown futsal cage (D-198; run this scene directly, no internet).
# Reads data/landmarks/futsal_court.json (+ the court size in data/sports/futsal.json), writes
# world/landmarks/futsal_court.scn (placed by data/map/landmarks.json "futsal_court"). Re-run after editing either,
# then re-run build_cells for the terrain pad. Log: tests/_look/futsal_court_build.txt.
# Depends on: DataLoader, LandmarkKit, futsal_court.gd.
extends Node

const DATA_PATH := "res://data/landmarks/futsal_court.json"
const Court := preload("res://tools/landmarks/futsal_court.gd")


func _ready() -> void:
	var d := DataLoader.load_json(DATA_PATH)
	var k := LandmarkKit.new("FutsalCourt", d.materials)
	Court.build(k, d)
	var msg := k.save(str(d.out_path))
	print(msg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/futsal_court_build.txt", FileAccess.WRITE)
	f.store_string(msg)
	f.close()
	get_tree().quit()
