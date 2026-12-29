# BuildPlaces - D-224 landmark builder for the restaurants, stores, motels, petrol stations, the hospital, the police station and the cinemas (run build_places.tscn directly).
# Reads data/landmarks/places/*.json and writes world/landmarks/places/<id>.scn plus the shared materials (…/places/mats). Arguments after "--":
#   --only=runza,wendys   just those          --mats   write the shared materials again          --new   skip places whose scene is newer than their data (resume)
# Afterwards: tools/places/place_on_map.py (entries in data/map/landmarks.json), then the map cells under them (their walls are in the cells' navmesh).
# Log: tests/_look/places_build.txt. Depends on: DataLoader, LandmarkKit, place_building.gd.
extends Node

const DATA := "res://data/landmarks/places"
const OUT := "res://world/landmarks/places"
const Building := preload("res://tools/landmarks/places/place_building.gd")
const Mats := preload("res://tools/landmarks/places/place_materials.gd")


func _ready() -> void:
	var only: PackedStringArray = []
	var resume := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a == "--mats":
			Mats.fresh = true
		elif a == "--new":
			resume = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var lines := PackedStringArray()
	for f in DirAccess.get_files_at(DATA):
		if not f.ends_with(".json"):
			continue
		var places: Dictionary = DataLoader.load_json(DATA + "/" + f).get("places", {})
		for id: String in places:
			var path := "%s/%s.scn" % [OUT, id]
			if not only.is_empty() and not id in only:
				continue
			if resume and FileAccess.file_exists(path) and FileAccess.get_modified_time(path) > FileAccess.get_modified_time(DATA + "/" + f):
				continue
			var t := Time.get_ticks_msec()
			var k := LandmarkKit.new(id.to_pascal_case(), {})
			var msg := Building.build(k, id, places[id])
			var shapes := k.body.get_child_count()
			k.save(path)
			msg = "%s: %s, %d solids, %.2f MB, %.1f s" % [id, msg, shapes, FileAccess.get_file_as_bytes(path).size() / 1048576.0, (Time.get_ticks_msec() - t) / 1000.0]
			print("PLACE " + msg)
			lines.append(msg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var o := FileAccess.open("res://tests/_look/places_build.txt", FileAccess.WRITE)
	o.store_string("\n".join(lines) + "\n")
	o.close()
	get_tree().quit()
