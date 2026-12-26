# BuildCasino - landmark builder for the Golden Loper Casino (D-200; run this scene directly, no internet).
# Reads data/landmarks/casino.json, writes world/landmarks/casino.scn (placed by data/map/landmarks.json "casino").
# Re-run after editing it, then rebuild the cells it sits in (tools/map_import/rebuild_casino.tscn) for the terrain
# pad. Log: tests/_look/casino_build.txt. Depends on: DataLoader, LandmarkKit, casino.gd.
extends Node

const DATA_PATH := "res://data/landmarks/casino.json"
const Casino := preload("res://tools/landmarks/casino.gd")


func _ready() -> void:
	var d := DataLoader.load_json(DATA_PATH)
	var k := LandmarkKit.new("Casino", d.materials)
	var r: Dictionary = Casino.build(k, d)
	var msg := k.save(str(d.out_path)) + " | %d game nodes, %d lights" % [int(r.tables), int(r.lights)]
	print(msg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/casino_build.txt", FileAccess.WRITE)
	f.store_string(msg)
	f.close()
	get_tree().quit()
