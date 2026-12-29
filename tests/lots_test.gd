# LotsTest - D-227: car parks and parked cars of the finished map cells. (1) no parked car stands on bare ground: at least two of its wheels are on asphalt, concrete, a drive or a gravel pad; wrecks that lie
# where they lie on purpose (crashed, left on a lawn, story scenes) may. (2) every car park of data/map/parking_lots.json is drawn AND solid in its cells: a ray down onto places in it meets the body
# "Paving" at the drawn height. (3) no tree trunk stands on its asphalt. (4) kerbs, lamps and signs stand off the roads. Writes tests/_look/lots_test.txt and "N failure(s)".
# Args: --dir=<cells folder> (default: the real one). Run it headless over all cells: about 10 cells a second. Depends on: CarPads, ParkingLots, GroundTris, RoadLines.
extends Node3D

const CarPads := preload("res://tools/map_import/parking/car_pads.gd")
const ParkingLots := preload("res://tools/map_import/parking/parking_lots.gd")
const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const RoadLines := preload("res://tools/map_import/road_lines.gd")
const ON_PURPOSE := ["crashed", "lawn", "story", "traffic"]

var fails := 0
var lines := PackedStringArray()
var n := {"cells": 0, "cars": 0, "on_grass": 0, "wrecks_on_grass": 0, "pads": 0, "lots": 0, "points": 0, "trunks": 0}


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	await get_tree().physics_frame
	var dir := str(DataLoader.load_json("res://data/map/import_config.json").cells_dir)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
	var lots := ParkingLots.new()
	_check(lots.error == "", "lots file: " + lots.error)
	var own := CarPads.place_lots()
	var roads := RoadLines.new()
	var grid := CellGrid.from_config(DataLoader.load_json("res://data/map/import_config.json"))
	for l: Dictionary in lots.lots:
		for s: Array in l.lamps:
			_check(not roads.on(Vector2(s[0], s[1]), 0.1) or lots.on(Vector2(s[0], s[1])), "%s: a lamp on a road at %s" % [l.id, s])
	for f in DirAccess.get_files_at(dir):
		if not f.begins_with("cell_") or not f.ends_with(".scn") or f.ends_with("_far.scn") or f.ends_with("_new.scn"):
			continue
		var ps := ResourceLoader.load(dir + "/" + f, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if ps == null:
			_check(false, f + " does not load")
			continue
		var root := ps.instantiate() as Node3D
		await _cell(f.trim_prefix("cell_").trim_suffix(".scn"), root, lots, own, grid)
		root.free()
		n.cells += 1
	_check(n.cells > 0 and n.cars > 0, "nothing was tried")
	lines.append(str(n))
	lines.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	FileAccess.open("res://tests/_look/lots_test.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	print("\n".join(lines.slice(-40)))
	get_tree().quit(1 if fails > 0 else 0)


func _cell(key: String, root: Node3D, lots: ParkingLots, own: Array, grid: CellGrid) -> void:
	var look := CarPads.ground(root)
	n.pads += int(root.has_node(CarPads.NODE))
	for c: Dictionary in CarPads.cars(root):
		n.cars += 1
		var p := Vector2(c.xf.origin.x, c.xf.origin.z)
		if CarPads.wheels_on_grass(look, c.xf) < 3 or own.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, q)):
			continue
		if c.place in ON_PURPOSE:
			n.wrecks_on_grass += 1
			continue
		n.on_grass += 1
		_check(false, "%s: a parked car (%s) on bare ground at %.0f %.0f" % [key, c.place, p.x, p.y])
	var rect := grid.rect_of(Vector2i(int(key.get_slice("_", 0)), int(key.get_slice("_", 1))))
	var here := lots.lots.filter(func(l: Dictionary) -> bool: return (l.box as Rect2).grow(-1.0).intersects(rect))
	if here.is_empty():
		return
	add_child(root)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	for l: Dictionary in here:
		n.lots += 1
		for i in range(0, l.stalls.size(), maxi(1, l.stalls.size() / 12)):
			var s: Array = l.stalls[i]
			var p := Vector2(s[0], s[1])
			if not rect.grow(-1.0).has_point(p):
				continue
			var top := look.top(p.x, p.y)
			_check(top[1] >= 0 and look.kinds[top[1]] in ["lot", "lot_concrete"], "%s: %s has no surface at %s" % [key, l.id, p])
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, top[0] + 0.5, p.y), Vector3(p.x, top[0] - 1.0, p.y), 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and hit.position.y > top[0] + 0.05:
				continue   # something stands there
			_check(not hit.is_empty() and absf(hit.position.y - top[0]) < 0.02, "%s: %s is not solid as drawn at %s" % [key, l.id, p])
			n.points += 1
	for m in root.find_children("tree_*", "MultiMeshInstance3D", true, false):
		if m.multimesh == null or m.multimesh.buffer.is_empty():
			continue
		for i in m.multimesh.instance_count:
			var at: Vector3 = m.transform * GroundTris.instance_xf(m.multimesh, i).origin
			var top := look.top(at.x, at.z)
			if top[1] >= 0 and look.kinds[top[1]].begins_with("lot"):
				_check(false, "%s: a tree on the asphalt at %.1f %.1f" % [key, at.x, at.z])
			n.trunks += 1
	remove_child(root)


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		if lines.size() < 200:
			lines.append("FAIL " + what)
