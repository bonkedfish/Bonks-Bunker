# BuildCountryClub - landmark builder for the golf course of the Kearney Country Club (D-079; run this scene directly, no internet needed). Reads data/landmarks/country_club.json,
# writes world/landmarks/country_club.scn (placed by data/map/landmarks.json). The club's houses are places (D-227, build_places). Log: tests/_look/country_club_build.txt.
# Depends on: DataLoader, LandmarkKit, country_club.gd.
extends Node

const DATA_PATH := "res://data/landmarks/country_club.json"
const CountryClub := preload("res://tools/landmarks/country_club.gd")


func _ready() -> void:
	var d := DataLoader.load_json(DATA_PATH)
	var k := LandmarkKit.new("CountryClub", {})
	CountryClub.build(k, d)
	var msg := k.save(str(d.out_path))
	print(msg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/country_club_build.txt", FileAccess.WRITE)
	f.store_string(msg)
	f.close()
	get_tree().quit()
