# HotelsTest - D-226: the houses of many storeys (data/landmarks/places/hotel_*.json, "levels"). A 1.6 m body walks (0.2 m grid, steps up to 0.34 m, the stairs' ramps) from the street
# through the front door, joined houses together: it must reach every room, chest, note and enemy on every storey; every enemy has a way out on the navmesh; the storey files exist;
# loot tables, enemies and key cards exist; the quest's flags have notes. Writes tests/_look/hotels_test.txt and "N failure(s)".
# Args: --only=id (first of a group); --probe=x,y,z (what stands there). Depends on: LandmarkKit scenes, PlaceNote, PlaceFloors.
extends Node3D

const FILES := ["hotel_crowne", "hotel_campus", "hotel_atrium", "hotel_roadside"]
const JOINED := {"crowne_plaza": ["crowne_plaza_west", "crowne_waterpark", "crowne_conference"], "fairfield": ["younes_center"]}
const GRID := 0.2
const MAX_MESHES := 190
var fails := 0
var lines := PackedStringArray()
var _from := Vector3.ZERO
var _spots := {}   # 1 m cell -> spots reached


func _ready() -> void:
	await get_tree().physics_frame
	var only := ""
	var probe := ""
	for a in OS.get_cmdline_user_args():
		only = a.trim_prefix("--only=") if a.begins_with("--only=") else only
		probe = a.trim_prefix("--probe=") if a.begins_with("--probe=") else probe
	var all := {}
	for f: String in FILES:
		all.merge(DataLoader.load_json("res://data/landmarks/places/%s.json" % f).places)
	if only == "":
		_data(all)
	var part_of := {}
	for k: String in JOINED:
		for q: String in JOINED[k]:
			part_of[q] = k
	for id: String in all:
		_ok(ResourceLoader.exists("res://world/landmarks/places/%s.scn" % id), "%s: scene" % id)
		if part_of.has(id) or bool(all[id].get("closed", false)) or all[id].has("ground_only") or only != "" and only != id:
			continue
		await _group(id, [id] + JOINED.get(id, []), all, probe)
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/hotels_test.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	get_tree().quit(0 if fails == 0 else 1)


func _ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
		lines.append("FAIL " + what)


func _data(all: Dictionary) -> void:
	var t: Dictionary = DataLoader.load_json("res://data/loot/loot_tables.json")
	var tables: Dictionary = t.get("tables", t)
	var e: Dictionary = DataLoader.load_json("res://data/enemies/enemies.json")
	var enemies: Dictionary = e.get("enemies", e)
	var i: Dictionary = DataLoader.load_json("res://data/items/items.json")
	var items: Dictionary = i.get("items", i)
	var used := {}
	var locks := {}
	var ids := {}
	for id: String in all:
		var d: Dictionary = all[id]
		for l: Array in d.get("loot", []):
			used[str(l[2])] = true
			_ok(tables.has(str(l[2])), "%s: loot table %s" % [id, l[2]])
			_ok(not ids.has("%s_%s" % [id, l[0]]), "%s_%s twice" % [id, l[0]])
			ids["%s_%s" % [id, l[0]]] = true
		for s: Array in d.get("spawns", []):
			_ok(enemies.has(str(s[1])), "%s: enemy %s" % [id, s[1]])
			_ok(not ids.has("s_%s_%s" % [id, s[0]]), "%s spawn %s twice" % [id, s[0]])
			ids["s_%s_%s" % [id, s[0]]] = true
		for q: Array in d.get("doors", []):
			_ok(not ids.has("d_%s_%s" % [id, q[0]]), "%s door %s twice" % [id, q[0]])
			ids["d_%s_%s" % [id, q[0]]] = true
			var k := str((q[5] as Dictionary).get("key", ""))
			if k != "":
				locks[k] = id
		if d.has("levels") and not bool(d.get("closed", false)):
			for n in d.levels.size():
				_ok(ResourceLoader.exists("res://world/landmarks/places/floors/%s_%d.scn" % [id, n]), "%s: file of storey %d" % [id, n])
	for k: String in locks:
		_ok(items.has(k), "key item %s" % k)
		var found := false
		for tb: String in used:
			found = found or tables.has(tb) and JSON.stringify(tables[tb]).contains('"%s"' % k)
		_ok(found, "%s: nobody can find the %s" % [locks[k], k])
	for tb: String in tables:
		if tb.begins_with("hotel_"):
			for en: Dictionary in tables[tb].entries:
				_ok(str(en.item) == "" or items.has(str(en.item)), "%s: item %s" % [tb, en.item])
	var flags := {}
	for n: String in PlaceNote.notes():
		var note: Dictionary = PlaceNote.notes()[n]
		if note.has("flag"):
			flags[str(note.flag)] = true
		if all.has(str(note.place)):
			_ok(str(note.text).length() < 900 and str(note.title) != "", "note %s" % n)
	var q: Dictionary = DataLoader.load_json("res://data/quests/quests.json")
	var quest: Dictionary = q.get("quests", q).get("sq_checkout", {})
	_ok(not quest.is_empty(), "quest sq_checkout")
	_ok(flags.has(str(quest.get("start", ""))), "nobody starts sq_checkout")
	for o: Dictionary in quest.get("objectives", []):
		_ok(flags.has(str(o.flag)) or str(o.flag) == "boss_night_manager_dead", "flag %s" % o.flag)
		_ok(all.has(str(o.at.landmark)), "quest spot %s" % o.at.landmark)


func _group(id: String, parts: Array, all: Dictionary, probe: String) -> void:
	var t0 := Time.get_ticks_msec()
	var home := Transform3D(Basis(Vector3.UP, deg_to_rad(float(all[id].rot))), Vector3(all[id].at[0], 0.0, all[id].at[1]))
	var root := Node3D.new()
	add_child(root)
	var xf := {}
	var meshes := 0
	for p: String in parts:
		var n: Node3D = (load("res://world/landmarks/places/%s.scn" % p) as PackedScene).instantiate()
		xf[p] = home.affine_inverse() * Transform3D(Basis(Vector3.UP, deg_to_rad(float(all[p].rot))), Vector3(all[p].at[0], 0.0, all[p].at[1]))
		n.transform = xf[p]
		root.add_child(n)
		var c := n.find_children("*", "MeshInstance3D", true, false).size()
		_ok(c <= MAX_MESHES, "%s: %d meshes" % [p, c])
		meshes = maxi(meshes, c)
	for i in 3:
		await get_tree().physics_frame
	await _floors(id, root.get_child(0), all[id])
	var start := Vector3.INF
	for w: Array in all[id].outer.map(func(o: Dictionary) -> Array: return [o]):
		for h: Array in w[0].holes:
			if start == Vector3.INF and str(h[4]) == "door":
				var m := (float(h[0]) + float(h[1])) * 0.5
				var out := float(w[0].at) + float(w[0].dir) * 2.6
				start = Vector3(m, 0.0, out) if str(w[0].axis) == "x" else Vector3(out, 0.0, m)
	_ok(start != Vector3.INF, "%s: no front door" % id)
	var n_spots := _fill(start, probe)
	var lost := PackedStringArray()
	for p: String in parts:
		var d: Dictionary = all[p]
		var lv_y := func(lv: int) -> float: return float(d.levels[mini(lv, d.levels.size() - 1)])
		for l: Array in d.get("loot", []):
			var o: Dictionary = l[7] if l.size() > 7 else {}
			if not _near(xf[p] * Vector3(l[3], 0.0 if o.get("out", false) else lv_y.call(int(o.get("lv", 0))), l[4]), 0.8 + maxf(float(l[5][0]), float(l[5][2])) * 0.5):
				lost.append("%s loot %s" % [p, l[0]])
		for s: Array in d.get("spawns", []):
			var inside: bool = float(s[2]) > float(d.box[0]) and float(s[2]) < float(d.box[2]) and float(s[3]) > float(d.box[1]) and float(s[3]) < float(d.box[3])
			if not _near(xf[p] * Vector3(s[2], lv_y.call(int(s[5]) if s.size() > 5 else 0) if inside else 0.05, s[3]), 0.4):
				lost.append("%s spawn %s" % [p, s[0]])
		for r: Array in d.rooms:
			var o: Dictionary = r[5] if r.size() > 5 else {}
			var c := 0
			var y: float = lv_y.call(int(o.get("lv", 0)))
			for i in 5:
				for j in 5:
					c += int(_near(xf[p] * Vector3(lerpf(r[0], r[2], 0.1 + 0.2 * i), y, lerpf(r[1], r[3], 0.1 + 0.2 * j)), 0.35))
			if c < 1:
				lost.append("%s room %s at %.1f %.1f lv %d" % [p, r[4], (float(r[0]) + float(r[2])) * 0.5, (float(r[1]) + float(r[3])) * 0.5, int(o.get("lv", 0))])
		for q: String in PlaceNote.notes():
			var note: Dictionary = PlaceNote.notes()[q]
			if str(note.place) == p:
				var at := Vector3(note.at[0], note.at[1], note.at[2])
				if not _near(xf[p] * Vector3(at.x, at.y - 1.0, at.z), 1.7, 1.4):
					lost.append("note %s" % q)
	_ok(lost.is_empty(), "%s cannot reach %d: %s" % [id, lost.size(), ", ".join(lost)])
	var stuck: PackedStringArray = await _paths(root, parts, xf, all, start)
	_ok(stuck.is_empty(), "%s: no way out for %d: %s" % [id, stuck.size(), ", ".join(stuck)])
	lines.append("%s %s: up to %d meshes, %d k spots, %.0f s" % ["ok  " if lost.is_empty() and stuck.is_empty() else "    ", id, meshes, n_spots / 1000, (Time.get_ticks_msec() - t0) / 1000.0])
	root.queue_free()
	await get_tree().physics_frame


# PlaceFloors: a camera going up the storeys sees its own, never more than two, and the next one is there before it arrives.
func _floors(id: String, house: Node3D, d: Dictionary) -> void:
	var f := house.get_node_or_null("Floors") as PlaceFloors
	_ok(f != null, "%s: no storeys" % id)
	if f == null:
		return
	var cam := Camera3D.new()
	house.add_child(cam)
	cam.make_current()
	var worst := 0.0
	for lv in d.levels.size():
		cam.position = Vector3(float(d.box[0]) + 2.5, float(d.levels[lv]) + 1.62, 0.0)
		var t := Time.get_ticks_msec()
		while not f.settled_at(cam.global_position) and Time.get_ticks_msec() - t < 8000:
			var a := Time.get_ticks_usec()
			await get_tree().process_frame
			worst = maxf(worst, (Time.get_ticks_usec() - a) / 1000.0)
		await get_tree().create_timer(0.4).timeout  # PlaceFloors looks every 0.12 s, whatever the frame rate
		_ok(f.settled_at(cam.global_position), "%s: storey %d never comes" % [id, lv])
		var shown := PackedInt32Array()
		for n in d.levels.size():
			var own := f.get_node_or_null("Storey_%d" % n) as Node3D
			if own and own.visible:
				shown.append(n)
			var g := house.get_node_or_null("Lv_%d" % n) as Node3D
			_ok(g == null or g.visible == (own != null and own.visible), "%s: lamps of storey %d without the storey" % [id, n])
		_ok(lv in Array(shown) and shown.size() <= 2, "%s: on storey %d these are drawn: %s" % [id, lv, shown])
	cam.queue_free()
	lines.append("     %s: longest frame while a storey comes %.0f ms (headless)" % [id, worst])


func _fill(start: Vector3, probe: String) -> int:
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.25     # stands 0.32 m over the floor: what is lower is stepped over
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	for one: String in probe.split(";", false):
		var v := one.split_floats(",")
		q.transform = Transform3D(Basis(), Vector3(v[0], v[1] + 0.945, v[2]))
		for h: Dictionary in space.intersect_shape(q, 12):
			var b: CollisionObject3D = h.collider
			var o := b.shape_owner_get_owner(b.shape_find_owner(h.shape)) as CollisionShape3D
			lines.append("  at %s: %s size %s at %s" % [one, b.name, (o.shape as BoxShape3D).size if o.shape is BoxShape3D else o.shape, o.global_position])
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	var seen := {}
	var todo := PackedVector3Array([start])
	_spots.clear()
	_from = start
	seen[_cell(start)] = true
	var at := 0
	while at < todo.size() and todo.size() < 1500000:
		var p := todo[at]
		at += 1
		var k := Vector3i(floori(p.x), roundi(p.y / 1.6), floori(p.z))
		if not _spots.has(k):
			_spots[k] = []
		(_spots[k] as Array).append(p)
		for s: Vector2 in [Vector2(GRID, 0), Vector2(-GRID, 0), Vector2(0, GRID), Vector2(0, -GRID)]:
			var c := Vector3(p.x + s.x, p.y, p.z + s.y)
			if p.y < 0.05 and (absf(c.x - start.x) > 26.0 or absf(c.z - start.z) > 14.0):
				continue  # not round the whole town
			ray.from = c + Vector3.UP * 1.0
			ray.to = c - Vector3.UP * 0.7
			var hit := space.intersect_ray(ray)
			var y := float(hit.position.y) if hit else (0.0 if p.y < 0.4 else -9.0)
			if absf(y - p.y) > 0.34:
				continue
			c.y = y
			var id := _cell(c)
			if seen.has(id):
				continue
			seen[id] = true
			q.transform = Transform3D(Basis(), c + Vector3.UP * (0.32 + 0.625))
			if space.intersect_shape(q, 1).is_empty():
				todo.append(c)
	if probe != "":
		for i in 60:
			ray.from = Vector3(start.x, 1.12, start.z + i * GRID)
			ray.to = ray.from - Vector3.UP * 1.7
			lines.append("  way in %.1f: ray %s, reached %s" % [ray.from.z, space.intersect_ray(ray).get("position", "-"), _near(Vector3(start.x, 0.1, ray.from.z), 0.15)])
	return todo.size()


# The navmesh as the cell builder bakes it, with a plate for the ground: every enemy must have a way to the front door.
func _paths(root: Node3D, parts: Array, xf: Dictionary, all: Dictionary, door: Vector3) -> PackedStringArray:
	var t := NavigationMesh.new()
	t.cell_size = 0.25
	t.cell_height = 0.25
	t.agent_height = 1.75
	t.agent_radius = 0.5
	t.agent_max_climb = 0.25
	t.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	t.geometry_collision_mask = 1
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(t, src, root)
	src.add_faces(PackedVector3Array([Vector3(-160, 0, -160), Vector3(160, 0, -160), Vector3(160, 0, 160), Vector3(-160, 0, -160), Vector3(160, 0, 160), Vector3(-160, 0, 160)]), Transform3D.IDENTITY)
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
	for p: String in parts:
		var d: Dictionary = all[p]
		var shut := {}  # a storey behind locked stairs: its people stay there
		for q: Array in d.get("doors", []):
			if (q[5] as Dictionary).has("key") and str(q[0]).begins_with("stair"):
				shut[int(q[5].get("lv", 0))] = true
		for s: Array in d.get("spawns", []):
			if s.size() > 5 and shut.has(int(s[5])):
				continue
			var at: Vector3 = xf[p] * Vector3(s[2], float(d.levels[int(s[5]) if s.size() > 5 else 0]) + 0.05, s[3])
			var path := NavigationServer3D.map_get_path(map, at, door, true)
			if path.is_empty() or path[-1].distance_to(door) > 1.6 or path[0].distance_to(at) > 1.6:
				out.append("%s %s (gets to %s)" % [p, s[0], path[-1].snapped(Vector3.ONE * 0.1) if not path.is_empty() else "nowhere"])
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
	return out


func _cell(p: Vector3) -> Vector3i:
	return Vector3i(roundi((p.x - _from.x) / GRID), roundi(p.y / 0.5), roundi((p.z - _from.z) / GRID))


func _near(at: Vector3, r: float, up := 0.9) -> bool:
	var n := ceili(r)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			for k in range(-1, 2):
				var key := Vector3i(floori(at.x) + i, roundi(at.y / 1.6) + k, floori(at.z) + j)
				if _spots.has(key):
					for p: Vector3 in _spots[key]:
						if absf(p.y - at.y) < up and Vector2(p.x - at.x, p.z - at.z).length() < r:
							return true
	return false
