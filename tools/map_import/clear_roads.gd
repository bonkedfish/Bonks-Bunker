# ClearRoads - D-224: no tree and no bush on a carriageway, in the finished cells, without laying the roads again (a minute or two; can be run again
# at any time, a second run finds nothing). Log: tests/_look/clear_roads.txt. Depends on: RoadLines, RoadPlants, RoadRelay (saving a cell safely).
extends Node

const RoadLines := preload("res://tools/map_import/road_lines.gd")
const RoadPlants := preload("res://tools/map_import/road_plants.gd")
const RoadRelay := preload("res://tools/map_import/road_relay.gd")


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var roads := RoadLines.new()
	var saver := RoadRelay.new()
	var dir := str(DataLoader.load_json("res://data/map/import_config.json").cells_dir)
	var log := PackedStringArray()
	var cells := 0
	var plants := 0
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".scn") or f.begins_with("tmp_"):
			continue
		var ps := ResourceLoader.load(dir + "/" + f, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if ps == null:
			log.append("%s: does not load" % f)
			continue
		var root := ps.instantiate() as Node3D
		var gone := RoadPlants.clear(root, roads.on)
		if gone > 0:
			var err: String = saver._save(root, dir + "/" + f)
			log.append("%s: %d plants %s" % [f, gone, err])
			plants += gone if err == "" else 0
		root.free()
		cells += 1
		if cells % 40 == 0:
			_write(log, "working: %d cells" % cells)
			await get_tree().process_frame
	_write(log, "DONE: %d cells, %d plants off the roads" % [cells, plants])
	get_tree().quit()


func _write(log: PackedStringArray, last: String) -> void:
	var f := FileAccess.open("res://tests/_look/clear_roads.txt", FileAccess.WRITE)
	f.store_string("\n".join(log) + "\n" + last + "\n")
	f.close()
