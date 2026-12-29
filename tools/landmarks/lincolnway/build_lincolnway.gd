# BuildLincolnway - D-227 landmark builder: West Lincolnway Park (grounds, stand) and the old futsal lot downtown (run build_lincolnway.tscn directly, no internet).
# Reads data/landmarks/lincolnway/sites.json (written by tools/places/lincolnway_plan.py), writes world/landmarks/<site>.scn with the places' builder and materials.
# After "--": --only=lincolnway_park,... builds some. The futsal arena has its own scene (build_futsal_court.tscn). Afterwards: the map cells under them.
# Log: tests/_look/lincolnway_build.txt. Depends on: DataLoader, LandmarkKit, places/place_building.gd, places/park.gd, places/duster.gd.
extends Node

const DATA := "res://data/landmarks/lincolnway/sites.json"
const Building := preload("res://tools/landmarks/places/place_building.gd")


func _ready() -> void:
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	var lines := PackedStringArray()
	var sites: Dictionary = DataLoader.load_json(DATA).get("sites", {})
	for id: String in sites:
		if not only.is_empty() and not id in only:
			continue
		var path := "res://world/landmarks/%s.scn" % id
		var k := LandmarkKit.new(id.to_pascal_case(), {})
		var msg := Building.build(k, id, sites[id])
		var solids := k.body.get_child_count()
		k.save(path)
		lines.append("SITE %s: %s, %d solids, %.2f MB" % [id, msg, solids, FileAccess.get_file_as_bytes(path).size() / 1048576.0])
		print(lines[-1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/lincolnway_build.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	get_tree().quit()
