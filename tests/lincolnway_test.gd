# LincolnwayTest - D-227 West Lincolnway Park without the map: the futsal arena keeps the walls the ball bounces off, nothing of the arena is left on the old lot, everything drawn has
# a material and few meshes, spawn markers / loot / notes are where they belong, old saves wake at the new gate, the arena stands on no street and no ball diamond.
# Run headless; last line "N failure(s)", also in tests/_look/lincolnway_test.txt. Depends on: world/landmarks/{futsal_court, lincolnway_park, lincolnway_stand, old_futsal_lot}.scn.
extends Node3D

const SITES := ["futsal_court", "lincolnway_park", "lincolnway_stand", "old_futsal_lot"]

var _bad := 0
var _log := PackedStringArray()


func _ready() -> void:
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var ids := {}
	for i in SITES.size():
		var id: String = SITES[i]
		check(lms.has(id), "%s is on the map" % id)
		var n := (load(str(lms[id].scene)) as PackedScene).instantiate() as Node3D
		n.name = id
		n.position = Vector3(i * 1000.0, 0, 0)  # far apart
		add_child(n)
		var meshes := 0
		var tris := 0
		var bare := []
		var mats := {}
		for mi: MeshInstance3D in n.find_children("Mesh_*", "MeshInstance3D", true, false):
			meshes += 1
			for s in mi.mesh.get_surface_count():
				tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
			mats[mi.material_override] = true
			if mi.material_override == null:
				bare.append(str(mi.name))
		check(bare.is_empty(), "%s: every mesh has its material %s" % [id, bare])
		check(meshes <= {"futsal_court": 40, "lincolnway_park": 110, "lincolnway_stand": 60, "old_futsal_lot": 45}[id], "%s: %d meshes, %d triangles, %d materials" % [id, meshes, tris, mats.size()])
		var lights := n.find_children("*", "Light3D", true, false)
		check(lights.all(func(l: Light3D) -> bool: return not l.shadow_enabled), "%s: %d lamps, none with shadows" % [id, lights.size()])
		for c: Node in n.find_children("*", "StaticBody3D", true, false):
			if "container_id" in c:
				check(not ids.has(c.container_id) and not LootTables_has(str(c.loot_table)).is_empty(), "box %s has loot (%s)" % [c.container_id, c.loot_table])
				ids[c.container_id] = true
		for m: Node in n.find_children("*", "Marker3D", true, false):
			if m.has_meta("enemy"):
				check(not EnemyDB.get_enemy(str(m.get_meta("enemy"))).is_empty() and not ids.has(m.name), "marker %s: %s%s" % [m.name, m.get_meta("enemy"), ", at night" if m.has_meta("when") else ""], true)
				ids[m.name] = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	_arena()
	_score_board()
	_lot()
	_map(lms, proj)
	_saves()
	_notes()
	_log.append("%d failure(s)" % _bad)
	print(_log[-1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/lincolnway_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
	get_tree().quit(1 if _bad > 0 else 0)


func check(ok: bool, what: String, quiet := false) -> void:
	if not ok:
		_bad += 1
	if ok and quiet:
		return
	_log.append(("ok    " if ok else "FAIL  ") + what)
	print(_log[-1])


func LootTables_has(id: String) -> Dictionary:
	var d := DataLoader.load_json("res://data/loot/loot_tables.json")
	var t: Dictionary = d.get("tables", d)
	return t.get(id, {}) if t.get(id, {}) is Dictionary else {"list": t[id]}


func ray(at: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(at.to_global(from), at.to_global(to), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return at.to_local(hit.position) if hit else Vector3.INF


# The court of data/sports/futsal.json: boards, nets, gates, goal mouths exactly where FutsalBall bounces.
func _arena() -> void:
	var a := get_node("futsal_court") as Node3D
	var c: Dictionary = FutsalRules.tuning().court
	var hw := float(c.width) * 0.5
	var hl := float(c.length) * 0.5
	var ty := 0.18
	var worst := 0.0
	for z in range(-19, 20):
		for s: float in [-1.0, 1.0]:
			var gate := float(c.gate_z[0 if s < 0.0 else 1])
			var open := absf(z - gate) < float(c.gate_w) * 0.5 + 0.1
			for y: float in [0.6, 3.0]:
				var h := ray(a, Vector3(0, y, z), Vector3(s * (hw + 1.4), y, z))
				if open and y < 1.0:
					check(h == Vector3.INF, "the gate %s is open" % ("red" if s > 0.0 else "blue"), z % 2 != 0)
				elif not open:
					worst = maxf(worst, absf(absf(h.x) - (hw if y < 1.0 else hw + 0.095)) if h != Vector3.INF else 9.0)
	for x in range(-11, 12):
		if absf(x) < float(c.goal_w) * 0.5 + 0.3:
			continue
		for s: float in [-1.0, 1.0]:
			var h := ray(a, Vector3(x, 0.6, 0), Vector3(x, 0.6, s * (hl + 1.4)))
			worst = maxf(worst, absf(absf(h.z) - hl) if h != Vector3.INF else 9.0)
	check(worst < 0.06, "boards and nets stand where the ball bounces (%.3f m off at most)" % worst)
	for s: float in [-1.0, 1.0]:
		var h := ray(a, Vector3(0, 0.8, 0), Vector3(0, 0.8, s * (hl + 3.0)))
		check(absf(absf(h.z) - (hl + float(c.goal_d))) < 0.05, "the goal is %.1f m deep" % (absf(h.z) - hl))
	var low := 0.0
	for x in range(-11, 12):
		for z in range(-19, 20):
			var h := ray(a, Vector3(x, 2.0, z), Vector3(x, -1.0, z))
			low = maxf(low, absf(h.y - ty))
	check(low < 0.01, "the pitch is flat (%.3f m)" % low)
	check(a.get_node_or_null("FutsalMatch") is FutsalMatch, "the match is there")
	var boxes := 0  # nothing solid where the match camera goes (1.25 m outside the boards, above them)
	for z in range(-19, 20):
		for s: float in [-1.0, 1.0]:
			if ray(a, Vector3(s * (hw + 0.3), 3.0, z), Vector3(s * (hw + 1.2), 3.0, z)) != Vector3.INF:
				boxes += 1
	check(boxes <= 4, "the camera has room outside the nets (%d things)" % boxes)


# Whatever the score board says fits on it (5.4 x 1.84 m, drawn by arena_yard.gd).
func _score_board() -> void:
	var m := get_node("futsal_court/FutsalMatch") as FutsalMatch
	var st := FutsalRules.new_state(m.t)
	var wide := 0.0
	var high := 0.0
	for q: Array in [[false, 0, 0, 240.0, false, -1], [true, 0, 0, 240.0, false, -1], [true, 10, 14, 59.0, false, -1], [true, 3, 3, 0.0, true, -1], [true, 2, 3, 0.0, false, 1]]:
		st.score = [q[1], q[2]]
		st.clock = q[3]
		st.golden = q[4]
		st.last_team = q[5]
		st.phase = "play"
		m.pitch.show_boards(st, q[0])
		for l: Label3D in m.pitch.find_children("*", "Label3D", false, false):
			for line in l.text.split("\n"):
				wide = maxf(wide, l.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size)
			high = maxf(high, l.font.get_height(l.font_size) * l.pixel_size * l.text.split("\n").size())
	check(wide > 2.0 and wide <= 4.75 and high <= 1.85, "every text fits the score board (%.2f m wide, %.2f m high at most)" % [wide, high])


func _lot() -> void:
	var l := get_node("old_futsal_lot") as Node3D
	var hits := 0
	for x in range(-18, 19, 2):
		for z in range(-8, 9, 2):
			var h := ray(l, Vector3(x, 6.0, z), Vector3(x, -1.0, z))
			hits += 1 if h != Vector3.INF and absf(h.y - 0.035) < 0.01 else 0
	check(hits > 140, "the old lot is open asphalt (%d of 171 points)" % hits)
	check(l.find_children("FutsalMatch*", "", true, false).is_empty(), "no match on the old lot")


func _map(lms: Dictionary, proj: MapProjection) -> void:
	var at := proj.to_local(float(lms.futsal_court.lat), float(lms.futsal_court.lon))
	var old := proj.to_local(float(lms.old_futsal_lot.lat), float(lms.old_futsal_lot.lon))
	check(at.distance_to(Vector2(-1519.0, -1668.5)) < 0.5 and old.distance_to(Vector2(1995.1, -1584.7)) < 0.5, "arena at %s, old lot at %s" % [at, old])
	var src := DataLoader.load_json(str(DataLoader.load_json("res://data/map/import_config.json").source_path)) if FileAccess.file_exists("res://data/map/source/kearney_landmarks.osm.json") else {}
	var worst := INF
	for e: Dictionary in src.get("elements", []):
		var t: Dictionary = e.get("tags", {})
		if not (t.has("highway") or t.get("leisure", "") == "pitch") or not e.has("geometry"):
			continue
		var pts := PackedVector2Array()
		for g: Dictionary in e.geometry:
			pts.append(proj.to_local(float(g.lat), float(g.lon)))
		if pts[0].distance_to(at) > 600.0 and pts[-1].distance_to(at) > 600.0:
			continue
		for i in pts.size() - 1:
			for q: Vector2 in [Vector2(-24, -14), Vector2(24, -14), Vector2(24, 14), Vector2(-24, 14), Vector2.ZERO]:
				worst = minf(worst, (at + q).distance_to(Geometry2D.get_closest_point_to_segment(at + q, pts[i], pts[i + 1])))
	check(worst > 9.0, "the arena is %.1f m from the next street, trail or ball diamond" % worst)
	var names: Array = MapPlaces.list().map(func(p: Dictionary) -> String: return str(p.id))
	check(names.has("futsal_court") and names.has("lincolnway_park") and names.size() == (MapPlaces.data().places as Dictionary).size(), "both are named places, and no other place lost its landmark (%d)" % names.size())


func _saves() -> void:
	var gate := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1519.0, 8.46, -1668.5))
	var where := func(id: String) -> Variant: return gate if id == "futsal_court" else null
	var w := {"players": {"in": {"position": [1995.0, 0.2, -1590.0]}, "street": {"position": [1960.0, 0.2, -1590.0]}}, "bonk": {"position": [2010.0, 0.2, -1580.0]},
		"companions": {"wren": {"position": [2017.0, 0.3, -1584.0]}}, "drops": [["scrap_metal", 1, 1990.0, 0.1, -1584.0], ["scrap_metal", 1, 0.0, 0.0, 0.0]]}
	var n := MovedPlaces.apply(w, where)
	var g := Vector3(w.players["in"].position[0], w.players["in"].position[1], w.players["in"].position[2])
	check(n == 4 and g.distance_to(gate * Vector3(15.4, 0.2, 6.0)) < 2.5, "an old save's people wake at the new gate (%d moved, %s)" % [n, g])
	check(float(w.players.street.position[0]) == 1960.0 and float(w.drops[1][2]) == 0.0, "who stood elsewhere stays there")
	w.players["in"].position = [1995.0, 0.2, -1590.0]
	check(MovedPlaces.apply(w, where) == 0 and float(w.players["in"].position[0]) == 1995.0, "only once: the old lot can be visited again")


func _notes() -> void:
	var n := 0
	for id: String in PlaceNote.notes():
		var d: Dictionary = PlaceNote.notes()[id]
		if str(d.get("place", "")) in SITES:
			n += 1
			check(str(d.text).length() <= 900 and d.has("at"), "note %s: %d letters" % [id, str(d.text).length()], true)
	check(n >= 9, "%d notes to read" % n)
