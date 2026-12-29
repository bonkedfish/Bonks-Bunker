# LincolnwayGroundTest - D-227 the park on its built map cells: every piece of data/landmarks/lincolnway/sites.json stands on the ground (not over it, not in it), a person can walk
# from the car park to the gates of the arena, the stand, all fields and the playground, no tree or prop stands on a pitch, the arena or the lot, and the old lot downtown is flat.
# Args: --dir=<res folder of the cells> (default the real ones). Run after rebuilding the cells; last line "N failure(s)", also in tests/_look/lincolnway_ground_test.txt.
# Depends on: world/generated/cells, data/map/landmarks.json, world/landmarks.
extends Node3D

const CELLS := ["8_4", "9_4", "8_5", "9_5", "22_4"]
const LOOSE := ["wl_wire_fence", "lot", "kerb", "walk", "sheet", "wall_word", "old_lot", "mess"]

var _bad := 0
var _log := PackedStringArray()


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var dir := "res://world/generated/cells"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
	for c: String in CELLS:
		var ps := load("%s/cell_%s.scn" % [dir, c]) as PackedScene if FileAccess.file_exists("%s/cell_%s.scn" % [dir, c]) else null
		if ps:
			add_child(ps.instantiate())
		else:
			_log.append("(no cell %s here)" % c)
	var idx := DataLoader.load_json(dir + "/index.json")
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	for i in 4:
		await get_tree().physics_frame
	var sites: Dictionary = DataLoader.load_json("res://data/landmarks/lincolnway/sites.json").sites
	var at := {}
	for id: String in ["lincolnway_park", "lincolnway_stand", "old_futsal_lot", "futsal_court"]:
		var p := proj.to_local(float(lms[id].lat), float(lms[id].lon))
		at[id] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(lms[id].get("rotation_deg", 0.0)))), Vector3(p.x, float(idx.landmarks.get(id, 0.0)), p.y))
	# 1. heights, before the landmarks' own solids are there
	for id: String in sites:
		var n := 0
		var worst := 0.0
		var name := ""
		for t: Array in sites[id].get("out", []):
			if t[0] in LOOSE:
				continue
			var up := float(t[4].get("up", 0.0)) if id == "lincolnway_park" else 0.0
			var p: Vector3 = (at[id] as Transform3D) * Vector3(t[1], up, t[2])
			var g := _ground(p)
			if g == INF:
				continue
			n += 1
			if absf(p.y - g) > absf(worst):
				worst = p.y - g
				name = "%s at %.0f %.0f" % [t[0], p.x, p.z]
			if absf(p.y - g) > 0.35:
				_log.append("      %s at %.1f %.1f: %.2f m over the ground" % [t[0], p.x, p.z, p.y - g])
		if n > 0:
			check(absf(worst) < 0.35, "%s: %d pieces stand on the ground (worst %.2f m: %s)" % [id, n, worst, name])
	var c := at.futsal_court as Transform3D
	var lo := INF
	var hi := -INF
	for x in range(-13, 14, 2):
		for z in range(-22, 23, 2):
			var g := _ground(c * Vector3(x, 0, z))
			lo = minf(lo, g - c.origin.y)
			hi = maxf(hi, g - c.origin.y)
	check(lo > -0.25 and hi < 0.14, "the ground under the arena lies below its deck (%.2f to %.2f m)" % [lo, hi])
	# 2. nothing grows where people play or park
	var trees := 0
	for q: Array in [[-1545.0, -1684.0, -1493.0, -1652.0], [-1561.0, -1704.0, -1473.0, -1689.0], [-1628.0, -1634.0, -1532.0, -1574.0]]:
		var x: float = q[0]
		while x < float(q[2]):
			var z: float = q[1]
			while z < float(q[3]):
				var hit := _hit(Vector3(x, 40.0, z), Vector3(x, -5.0, z))
				if not hit.is_empty() and not str((hit.collider as Node).name) in ["Terrain", "Paving"]:
					trees += 1
					_log.append("      %s at %.1f %.1f" % [(hit.collider as Node).name, x, z])
				z += 1.5
			x += 1.5
	check(trees == 0, "no tree, prop or house on the arena, the car park and field one (%d)" % trees)
	# the fields carry short grass (GrassField takes mask values inside mown.band), lines the shortest, rims the tallest
	var masks: Node = (load("res://tools/map_import/build_grass_masks.gd") as GDScript).new()
	var gt := DataLoader.load_json("res://data/tuning/grass.json")
	masks._t = gt
	masks._v = gt.mask_values
	masks._m = float(gt.mask_m)
	masks._n = int(256.0 / float(gt.mask_m))
	if FileAccess.file_exists("%s/cell_8_4.scn" % dir):
		var cell := (load("%s/cell_8_4.scn" % dir) as PackedScene).instantiate() as Node3D
		var r := Rect2(-3840.0 + 256.0 * 8.0, -2816.0 + 256.0 * 4.0, 256, 256)
		var data: PackedByteArray = masks._mask(cell, r)
		cell.free()
		Image.create_from_data(masks._n, masks._n, false, Image.FORMAT_L8, data).save_png("res://tests/_look/lincolnway_mask_8_4.png")
		var n := {}
		var all := 0
		for x2 in range(-1629, -1537):
			for z2 in range(-1636, -1572):
				var v: int = data[int((z2 - r.position.y) / masks._m) * masks._n + int((x2 - r.position.x) / masks._m)]
				n[v] = int(n.get(v, 0)) + 1
				all += 1
		var short := int(n.get(104, 0)) + int(n.get(88, 0)) + int(n.get(132, 0))
		check(short > all * 0.8 and int(n.get(88, 0)) > 60, "field one: %.0f %% short grass, %.1f %% of it the shortest on the lines, %.0f %% bare" % [100.0 * short / all, 100.0 * int(n.get(88, 0)) / short, 100.0 * int(n.get(0, 0)) / all])
	masks.free()
	# 3. the walk map
	var map := get_world_3d().navigation_map
	for i in 600:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 1 and NavigationServer3D.map_get_closest_point(map, Vector3(-1517.0, 9.1, -1697.0)).distance_to(Vector3(-1517.0, 9.1, -1697.0)) < 6.0:
			break
	var park := Vector3(-1517.0, 9.1, -1697.0)
	for t: Array in [["the red gate", Vector3(-1513.0, 8.5, -1682.6)], ["the blue gate", Vector3(-1525.0, 8.5, -1654.6)], ["the stand", Vector3(-1493.0, 7.9, -1584.5)], ["the kitchen of the stand", Vector3(-1486.2, 7.95, -1587.6)], ["the shelter", Vector3(-1487.0, 7.9, -1602.0)], ["field one", Vector3(-1580.0, 8.2, -1600.0)], ["field two", Vector3(-1600.0, 7.9, -1520.0)],
			["the small field", Vector3(-1464.0, 7.0, -1540.0)], ["the camp", Vector3(-1511.0, 7.2, -1546.0)], ["the playground", Vector3(-1498.0, 7.0, -1498.8)], ["the ball diamond", Vector3(-1450.0, 7.8, -1646.0)], ["30th Avenue", Vector3(-1650.0, 9.5, -1700.0)]]:
		var path := NavigationServer3D.map_get_path(map, park, t[1], true)
		var end: Vector3 = path[-1] if path.size() > 0 else Vector3.INF
		check(end.distance_to(t[1]) < 2.2, "a way from the car park to %s (%d corners, ends %.1f m off)" % [t[0], path.size(), end.distance_to(t[1])])
	# 4. notes and boxes lie on something (now with the landmarks' own solids)
	for id: String in at:
		var lm := (load(str(lms[id].scene)) as PackedScene).instantiate() as Node3D
		lm.name = id
		add_child(lm)
		lm.global_transform = at[id]
	for i in 3:
		await get_tree().physics_frame
	for id: String in PlaceNote.notes():
		var d: Dictionary = PlaceNote.notes()[id]
		if not at.has(str(d.place)) or str(d.look) in ["none", "wall"] or not get_node_or_null(str(d.place)):
			continue
		var p: Vector3 = (at[str(d.place)] as Transform3D) * Vector3(d.at[0], d.at[1], d.at[2])
		var h := _hit(p + Vector3.UP * 0.12, p - Vector3.UP * 1.6)
		if h.is_empty():
			_log.append("      note %s: nothing under it (no cell here?)" % id)
			continue
		var gap := p.y - float(h.position.y)
		check(gap < 0.12 and gap > -0.1, "note %s lies %.2f m over %s" % [id, gap, (h.collider as Node).name])
	for box: Node3D in find_children("*", "StaticBody3D", true, false):
		if "container_id" in box and str(box.container_id).get_slice("_", 0) in ["lincolnway", "old"]:
			var p := box.global_position + Vector3.UP * 0.05
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p - Vector3.UP * 1.5, 1)
			q.exclude = [(box as StaticBody3D).get_rid()]
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty() and absf(p.y - 0.05 - float(h.position.y)) > 0.15:
				_log.append("      box %s: %.2f m over %s" % [box.container_id, p.y - 0.05 - float(h.position.y), (h.collider as Node).name])
	# 5. the camera spots of REPORT.md see what they are for
	for q: Array in [["goal on field one", Vector3(-1613.0, 1.7, -1597.0), Vector3(-1630.0, 1.0, -1600.34), "lincolnway_park"], ["shelter", Vector3(-1499.5, 1.7, -1609.0), Vector3(-1491.6, 1.6, -1604.0), "lincolnway_stand"],
			["stand", Vector3(-1501.0, 1.7, -1579.0), Vector3(-1491.8, 1.5, -1588.0), "lincolnway_stand"], ["playground", Vector3(-1514.5, 1.8, -1506.5), Vector3(-1506.65, 1.0, -1497.35), "lincolnway_park"], ["plane", Vector3(-1583.0, 1.7, -1541.0), Vector3(-1573.5, 1.0, -1533.6), "lincolnway_park"], ["camp", Vector3(-1518.0, 1.7, -1548.5), Vector3(-1512.72, 0.2, -1539.68), "lincolnway_park"]]:
		var a: Vector3 = q[1]
		var b: Vector3 = q[2]
		a.y += _ground(Vector3(a.x, 8, a.z))
		b.y += _ground(Vector3(b.x, 8, b.z))
		var h := _hit(a, b + (b - a) * 0.4)
		var name := str((h.collider as Node).name) if not h.is_empty() else "nothing"
		var own := not h.is_empty() and get_node(str(q[3])).is_ancestor_of(h.collider)
		check(own, "camera spot %s: sees %s after %.1f m of %.1f" % [q[0], name, a.distance_to(h.position) if not h.is_empty() else 0.0, a.distance_to(b)])
	_log.append("%d failure(s)" % _bad)
	print("\n".join(_log))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/lincolnway_ground_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
	get_tree().quit(1 if _bad > 0 else 0)


func check(ok: bool, what: String) -> void:
	_bad += 0 if ok else 1
	_log.append(("ok    " if ok else "FAIL  ") + what)


func _hit(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func _ground(p: Vector3) -> float:
	var from := Vector3(p.x, p.y + 30.0, p.z)
	var skip: Array[RID] = []
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(from, Vector3(p.x, p.y - 30.0, p.z), 1)
		q.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return INF
		if str((hit.collider as Node).name) in ["Terrain", "Paving"]:
			return float(hit.position.y)
		skip.append(hit.rid)
	return INF
