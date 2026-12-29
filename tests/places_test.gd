# PlacesTest - D-224: every place of data/landmarks/places/*.json. The scene loads; loot tables, enemies and key items exist, ids are unique, every locked door has a key somebody can
# find; a 1.6 m body walks (0.2 m grid, steps up to 0.3 m, ramps) from the street through the front door: it must reach every room, every loot spot (arm's length), every spawn, all with
# the doors open; nobody spawns inside furniture; shells stay small (meshes, triangles, MB). Writes tests/_look/places_test.txt and "N failure(s)".
# Args: --only=id,id; --probe=x,y,z;x,y,z: names what stands in the way there (with --only=one id). Depends on: LandmarkKit scenes, PlaceDoor, place_doors.gd.
extends Node3D

const DIR := "res://data/landmarks/places/"
const GRID := 0.2
const MAX_MESHES := 150
const MAX_TALL := 190   # cars and grounds of a hotel with it
const MAX_MB := 6.0
var fails := 0
var lines := PackedStringArray()
var probe := PackedStringArray()
var _from := Vector3.ZERO


func _ready() -> void:
	await get_tree().physics_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
		if a.begins_with("--probe="):
			probe = a.trim_prefix("--probe=").split(";")
	var tables: Dictionary = _keys("res://data/loot/loot_tables.json", "tables")
	var enemies: Dictionary = _keys("res://data/enemies/enemies.json", "enemies")
	var items: Dictionary = _keys("res://data/items/items.json", "items")
	var ids := {}
	var gives := {}       # key item -> tables that hold it
	for t: String in tables:
		var txt := JSON.stringify(tables[t])
		for i: String in ["key_armoury", "key_pharmacy", "key_projection", "key_isolation", "key_site3", "key_crowne", "key_kcc_dues"]:
			if txt.contains('"%s"' % i):
				gives[i] = (gives.get(i, []) as Array) + [t]
	var used := {}        # loot tables that stand somewhere
	var locks: Array = []
	var mb := 0.0
	for f in DirAccess.get_files_at(DIR):
		var d: Dictionary = DataLoader.load_json(DIR + f).places
		for id: String in d:
			for l: Array in d[id].get("loot", []):
				used[str(l[2])] = true
				_ok(tables.has(str(l[2])), "%s: loot table %s" % [id, l[2]])
				var cid := "%s_%s" % [id, l[0]]
				_ok(not ids.has(cid), "%s twice" % cid)
				ids[cid] = true
			for s: Array in d[id].get("spawns", []):
				_ok(enemies.has(str(s[1])), "%s: enemy %s" % [id, s[1]])
			for q: Array in d[id].get("doors", []):
				var k := str((q[5] as Dictionary).get("key", ""))
				if k != "":
					_ok(items.has(k), "%s: key item %s" % [id, k])
					locks.append([id, k])
			if only != "" and not only.split(",").has(id):
				continue
			var path := "res://world/landmarks/places/%s.scn" % id
			_ok(ResourceLoader.exists(path), "%s: scene" % id)
			if ResourceLoader.exists(path):
				mb += FileAccess.get_file_as_bytes(path).size() / 1048576.0
				await _place(id, d[id], path)
	for q: Array in locks:
		var found := false
		for t: String in gives.get(q[1], []):
			found = found or used.has(t)
		_ok(found, "%s: nobody can find the %s" % q)
	lines.append("%.1f MB of place scenes" % mb)
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/places_test.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	get_tree().quit(0 if fails == 0 else 1)


func _keys(path: String, inner: String) -> Dictionary:
	var d: Dictionary = DataLoader.load_json(path)
	return d.get(inner, d)


func _ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
		lines.append("FAIL " + what)


func _place(id: String, d: Dictionary, path: String) -> void:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	add_child(n)
	for i in 3:
		await get_tree().physics_frame
	var meshes := 0
	var tris := 0
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		if m.mesh is ArrayMesh:
			var am: ArrayMesh = m.mesh
			for i in am.get_surface_count():
				var c: int = am.surface_get_array_index_len(i)
				tris += (c if c > 0 else am.surface_get_array_len(i)) / 3
	var big := (d.get("chunks", []) as Array).size()   # a house in parts: each has its own meshes and is seen alone
	_ok(meshes <= (MAX_TALL if d.has("levels") else MAX_MESHES + 60 * big), "%s: %d meshes" % [id, meshes])
	_ok(FileAccess.get_file_as_bytes(path).size() < (MAX_MB + 1.5 * big) * 1048576.0, "%s: file too big" % id)
	if d.has("d") and not d.has("levels"):  # (houses of many storeys: tests/hotels_test.tscn)
		await _walk(id, d, meshes, tris)  # (D-226: houses with "rects" say themselves where the street is: "start")
	n.queue_free()
	await get_tree().physics_frame


func _walk(id: String, d: Dictionary, meshes: int, tris: int) -> void:
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.25     # stands 0.32 m over the floor: what is lower is stepped over
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	var door := 0.0
	for h: Array in d.get("walls", {}).get("n", []):
		if str(h[4]) in ["door", "slide"]:
			door = (float(h[0]) + float(h[1])) * 0.5
	for t in probe:
		var v := t.split_floats(",")
		q.transform = Transform3D(Basis(), Vector3(v[0], v[1] + 0.945, v[2]))
		for h: Dictionary in space.intersect_shape(q, 8):
			var b: CollisionObject3D = h.collider
			var o := b.shape_owner_get_owner(b.shape_find_owner(h.shape)) as CollisionShape3D
			lines.append("  at %s: %s %s size %s at %s" % [t, b.name, o.name, (o.shape as BoxShape3D).size if o.shape is BoxShape3D else o.shape, o.global_position])
	# the ground outside: a plate, so that the lot and the walks are walkable too
	var hw := float(d.w) * 0.5 + (8.0 if not d.has("rects") else 2.0)
	var hd := float(d.d) * 0.5 + 8.0
	var area := Rect2(-hw, -hd - 28.0, hw * 2.0, hd * 2.0 + 28.0)
	if d.has("area"):  # D-227 N: a park walks its whole block
		area = Rect2(d.area[0], d.area[1], float(d.area[2]) - float(d.area[0]), float(d.area[3]) - float(d.area[1]))
	var start := Vector3(door, 0.0, -float(d.d) * 0.5 - 2.4) if not d.has("start") else Vector3(d.start[0], 0.0, d.start[1])
	var seen := {}
	var floors: Array = []  # reached spots
	var todo: Array = [start]
	_from = start
	seen[_cell(start)] = true
	var at := 0
	while at < todo.size() and todo.size() < (300000 if not d.has("rects") and not d.has("area") else 900000):
		var p: Vector3 = todo[at]
		at += 1
		floors.append(p)
		for s: Vector2 in [Vector2(GRID, 0), Vector2(-GRID, 0), Vector2(0, GRID), Vector2(0, -GRID)]:
			var c := Vector3(p.x + s.x, p.y, p.z + s.y)
			if not area.has_point(Vector2(c.x, c.z)):
				continue
			ray.from = c + Vector3.UP * 1.0
			ray.to = c - Vector3.UP * 0.7
			var hit := space.intersect_ray(ray)
			var y := float(hit.position.y) if hit else (0.0 if p.y < 0.4 else -9.0)
			if absf(y - p.y) > 0.34:
				continue
			c.y = y
			if seen.has(_cell(c)):
				continue
			seen[_cell(c)] = true
			q.transform = Transform3D(Basis(), c + Vector3.UP * (0.32 + 0.625))
			if space.intersect_shape(q, 1).is_empty():
				todo.append(c)
	if not probe.is_empty():
		for i in 24:
			ray.from = Vector3(door, 1.12, start.z + i * 0.2)
			ray.to = ray.from - Vector3.UP * 1.7
			var hit := space.intersect_ray(ray)
			lines.append("  at z %.1f: ray %s, reached %s" % [ray.from.z, hit.get("position", "-"), _near(floors, Vector3(door, 0.1, ray.from.z), 0.15)])
	var lost := PackedStringArray()
	for l: Array in d.get("loot", []):
		var o: Dictionary = l[7] if l.size() > 7 else {}
		var y := 0.0 if o.get("out", false) else (3.6 if int(o.get("lv", 0)) == 1 else 0.12)
		if not _near(floors, Vector3(l[3], y, l[4]), 0.75 + maxf(float(l[5][0]), float(l[5][2])) * 0.5):
			lost.append("loot %s" % l[0])
	for s: Array in d.get("spawns", []):
		var y := _spawn_y(s, 0.12)
		if _far_out(s, d):
			continue
		var inside: bool = absf(float(s[2])) < float(d.w) * 0.5 and absf(float(s[3])) < float(d.d) * 0.5
		if not _near(floors, Vector3(s[2], y if inside else 0.05, s[3]), 0.35):
			lost.append("spawn %s" % s[0])
	for w: Array in d.get("reach", []):   # D-226 spots a plan promises (the roof, a yard)
		if not _near(floors, Vector3(w[0], w[1], w[2]), 0.8):
			lost.append("spot %s" % [w])
	for r: Array in d.rooms:
		var o: Dictionary = r[5] if r.size() > 5 else {}
		var y := 3.6 if int(o.get("lv", 0)) == 1 else 0.12
		var c := 0
		for p: Vector3 in floors:
			if absf(p.y - y) < 1.0 and p.x > float(r[0]) and p.x < float(r[2]) and p.z > float(r[1]) and p.z < float(r[3]):
				c += 1
		if c < 6:
			lost.append("room %s at %.0f %.0f lv %d" % [r[4], (float(r[0]) + float(r[2])) * 0.5, (float(r[1]) + float(r[3])) * 0.5, int(o.get("lv", 0))])
	var stuck: PackedStringArray = await _paths(id, d, start)
	if not stuck.is_empty() and d.has("dug"):   # D-227 a cellar stair may lie badly on the walk map's grid: half a step aside must do (the built cells: tests/club_ways)
		var again: PackedStringArray = await _paths(id, d, start, 0.125)
		stuck = PackedStringArray(Array(stuck).filter(func(a: String) -> bool: return Array(again).any(func(b: String) -> bool: return a.get_slice(" ", 0) == b.get_slice(" ", 0))))
	_ok(stuck.is_empty(), "%s: no path for zombies to: %s" % [id, ", ".join(stuck)])
	_ok(lost.is_empty(), "%s cannot reach: %s" % [id, ", ".join(lost)])
	lines.append("%s %s: %d meshes, %d k triangles, %d spots reached" % ["ok  " if lost.is_empty() else "    ", id, meshes, tris / 1000, floors.size()])


# The navmesh as the cell builder bakes it (same template), with a plate for the ground: every spawn must have a way to the front door.
func _paths(id: String, d: Dictionary, door: Vector3, aside := 0.0) -> PackedStringArray:
	var t := NavigationMesh.new()
	t.cell_size = 0.25
	t.cell_height = 0.25
	t.agent_height = 1.75
	t.agent_radius = 0.5
	t.agent_max_climb = 0.25
	t.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	t.geometry_collision_mask = 1
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(t, src, get_child(get_child_count() - 1))
	var w := float(d.w) * 0.5 + 12.0
	var e := float(d.d) * 0.5 + 12.0
	if d.has("dug"):   # D-227 a cellar: the map's ground is cut out there (its landmark's ground_holes)
		_plate_round(src, w, e, d.dug)
		if aside > 0.0:
			var q := Vector3(-ceilf(w) - 1.0 - aside, 0, -ceilf(e) - 31.0 - aside)
			src.add_faces(PackedVector3Array([q, q + Vector3(0.3, 0, 0), q + Vector3(0.3, 0, 0.3)]), Transform3D.IDENTITY)
	elif d.has("area"):
		var g: Array = d.area
		src.add_faces(PackedVector3Array([Vector3(g[0], 0, g[1]), Vector3(g[2], 0, g[1]), Vector3(g[2], 0, g[3]), Vector3(g[0], 0, g[1]), Vector3(g[2], 0, g[3]), Vector3(g[0], 0, g[3])]), Transform3D.IDENTITY)
	else:
		src.add_faces(PackedVector3Array([Vector3(-w, 0, -e - 30.0), Vector3(w, 0, -e - 30.0), Vector3(w, 0, e), Vector3(-w, 0, -e - 30.0), Vector3(w, 0, e), Vector3(-w, 0, e)]), Transform3D.IDENTITY)
	NavigationServer3D.bake_from_source_geometry_data(t, src)
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, 0.25)
	NavigationServer3D.map_set_cell_height(map, 0.25)
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.map_set_active(map, true)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, t)
	for i in 90:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point(map, door).distance_to(door) < 3.0:
			break
	var out := PackedStringArray()
	if t.get_polygon_count() < 4:
		out.append("empty navmesh")
	for s: Array in d.get("spawns", []):
		if _far_out(s, d):
			continue
		var at := Vector3(s[2], _spawn_y(s, 0.15), s[3])
		var path := NavigationServer3D.map_get_path(map, at, door, true)
		if path.is_empty() or path[-1].distance_to(door) > 1.5 or path[0].distance_to(at) > 1.5:
			out.append("%s (gets to %s)" % [s[0], path[-1].snapped(Vector3.ONE * 0.1) if not path.is_empty() else "nowhere"])
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
	if out.is_empty():
		lines.append("ok   %s: %d ways out for zombies" % [id, d.get("spawns", []).size()])
	return out


# The plate in squares of a metre, without those that lie in a hole.
func _plate_round(src: NavigationMeshSourceGeometryData3D, w: float, e: float, dug: Array) -> void:
	var f := PackedVector3Array()
	for x in range(floori(-w), ceili(w)):
		for z in range(floori(-e - 30.0), ceili(e)):
			var free := true
			for q: Array in dug:
				free = free and not (x + 1.0 > float(q[0]) and x < float(q[2]) and z + 1.0 > float(q[1]) and z < float(q[3]))
			if free:
				f.append_array([Vector3(x, 0, z), Vector3(x + 1, 0, z), Vector3(x + 1, 0, z + 1), Vector3(x, 0, z), Vector3(x + 1, 0, z + 1), Vector3(x, 0, z + 1)])
	src.add_faces(f, Transform3D.IDENTITY)


# The height of a spawn: its storey's floor, or its own (D-227 a cellar: [name, enemy, x, z, yaw, storey, {y}]).
func _spawn_y(s: Array, ground: float) -> float:
	if s.size() > 6 and (s[6] as Dictionary).has("y"):
		return float(s[6].y)
	return 3.65 if s.size() > 5 and int(s[5]) == 1 else ground


# D-227 somebody who stands out on the map's own ground (a gate, a court): not on this test's plate.
func _far_out(s: Array, d: Dictionary) -> bool:
	return s.size() > 6 and (s[6] as Dictionary).has("y") and (absf(float(s[2])) > float(d.w) * 0.5 + 2.0 or absf(float(s[3])) > float(d.d) * 0.5 + 6.0)


func _cell(p: Vector3) -> Vector3i:
	return Vector3i(roundi((p.x - _from.x) / GRID), roundi(p.y / 0.5), roundi((p.z - _from.z) / GRID))


func _near(floors: Array, at: Vector3, r: float) -> bool:
	for p: Vector3 in floors:
		if absf(p.y - at.y) < 0.9 and Vector2(p.x - at.x, p.z - at.z).length() < r:
			return true
	return false
