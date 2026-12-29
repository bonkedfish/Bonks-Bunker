# ReskinCars - D-225: gives every finished map cell the new cars without a map rebuild: old cars, loose doors, lids, vines and spills out, about half as many new cars in, with
# colliders and trunk loot (a trunk that stays keeps its id). Navmesh untouched. Cells that are done are skipped: just start it again after a stop. Needs no arguments.
# Args, optional: --only=<prefix, e.g. cell_15_> --again (new cars from the same spots; also with the word "again" in tests/_look/reskin_cars_in.txt) --dir=<cells folder>
# --pads (or the word "pads" in tests/_look/reskin_cars_in.txt): D-227 the cars stay as they are; only a gravel track is laid under those parked on bare grass (car_pads.gd), in cells that were not built since.
# The old cells are kept once in <cells>_before_cars/ (put them back to undo; delete it when all is well). Log: tests/_look/reskin_cars.txt, last line "DONE ...".
# Depends on: car_reskin.gd, car_planter.gd, road_lines.gd, data/map/import_config.json.
extends Node

const CarReskin := preload("res://tools/map_import/car_reskin.gd")
const CarPlanter := preload("res://tools/map_import/car_planter.gd")
const RoadLines := preload("res://tools/map_import/road_lines.gd")
const CarPads := preload("res://tools/map_import/parking/car_pads.gd")

var dir := ""
var pads_only := false
var gravel: Material
var log := PackedStringArray()
var n := {"cells": 0, "skipped": 0, "failed": 0, "none": 0}


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	dir = str((JSON.parse_string(FileAccess.get_file_as_string("res://data/map/import_config.json")) as Dictionary).cells_dir)
	var again := FileAccess.get_file_as_string("res://tests/_look/reskin_cars_in.txt").contains("again")
	pads_only = FileAccess.get_file_as_string("res://tests/_look/reskin_cars_in.txt").contains("pads")
	var only := "cell_"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
		elif a == "--again":
			again = true
		elif a == "--pads":
			pads_only = true
	gravel = load(dir + "/materials/street_gravel.tres")
	ResourceLoader.set_abort_on_missing_resources(false)  # the old car models may be gone already
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir + "_before_cars"))
	FileAccess.open(dir + "_before_cars/.gdignore", FileAccess.WRITE).close()
	var roads := RoadLines.new()
	var old := CarReskin.new(roads)
	var fresh := CarPlanter.new(roads)
	var i := 0
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(only) and f.ends_with(".scn") and not f.ends_with("_far.scn") and not f.ends_with("_new.scn"):
			_cell(f, again, old, fresh)
			i += 1
			if i % 10 == 0:
				_write("working: %d cells, %s" % [i, f])
				await get_tree().process_frame
	log.append("taken out: %s" % old.n)
	log.append("put in: %s" % fresh.n)
	log.append("bodies and states: %s" % fresh.bodies)
	var before: int = fresh.n.spots + old.n.tarps_before
	var after: int = fresh.n.cars + old.n.tarps
	_write("DONE in %.0f s: %d cells changed, %d done before, %d without cars, %d failed; cars %d -> %d (%d %%)" % [(Time.get_ticks_msec() - t0) / 1000.0,
		n.cells, n.skipped, n.none, n.failed, before, after, roundi(100.0 * after / maxf(before, 1.0))])
	print(log[log.size() - 1])
	get_tree().quit(1 if n.failed > 0 else 0)


func _cell(f: String, again: bool, old: RefCounted, fresh: RefCounted) -> void:
	var ps := ResourceLoader.load(dir + "/" + f, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var root := ps.instantiate() as Node3D if ps else null
	if root == null:
		n.failed += 1
		log.append("FAIL %s does not load" % f)
		return
	if pads_only:
		var had := root.has_node(CarPads.NODE)
		var laid := 0 if had or gravel == null else CarPads.lay(root, gravel)
		if laid > 0 and _save(root, f):
			n.cells += 1
			log.append("%s: %d pads" % [f, laid])
		elif laid == 0:
			n.skipped += 1
		root.free()
		return
	if int(root.get_meta(CarReskin.META, 0)) == CarReskin.VERSION and not again:
		n.skipped += 1
		root.free()
		return
	var spots: Array = old.gather(root)
	var cars: int = fresh.plant(root, spots) if not spots.is_empty() else 0
	if gravel:
		CarPads.lay(root, gravel)  # D-227
	n.none += int(spots.is_empty())
	root.set_meta(CarReskin.META, CarReskin.VERSION)
	if _save(root, f):
		n.cells += 1
		if not spots.is_empty():
			log.append("%s: %d -> %d" % [f, spots.size(), cars])
	root.free()


# Written beside the old file and loaded back before it takes its place.
func _save(root: Node3D, f: String) -> bool:
	var packed := PackedScene.new()
	var tmp := dir + "/" + f.trim_suffix(".scn") + "_new.scn"
	if packed.pack(root) != OK or ResourceSaver.save(packed, tmp, ResourceSaver.FLAG_COMPRESS) != OK \
			or ResourceLoader.load(tmp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) == null:
		n.failed += 1
		log.append("FAIL saving %s" % f)
		return false
	var a := ProjectSettings.globalize_path(dir + "/" + f)
	var b := ProjectSettings.globalize_path(dir + "_before_cars/" + f)
	if not FileAccess.file_exists(b):  # a second run keeps the first original
		DirAccess.copy_absolute(a, b)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), a) != OK:
		n.failed += 1
		log.append("FAIL replacing %s" % f)
		return false
	return true


func _write(last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	log.append(last)
	var f := FileAccess.open("res://tests/_look/reskin_cars.txt", FileAccess.WRITE)
	f.store_string("\n".join(log) + "\n")
	f.close()
	if last.begins_with("working"):
		log.remove_at(log.size() - 1)
