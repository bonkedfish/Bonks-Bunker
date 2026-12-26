# WornPlacesTest - D-218: the rebuilt places keep working. Per landmark: every loot id, NPC and spawn marker of its data file is there; a body of 0.35 m radius walks (flood fill on
# 0.4 m cells, steps up to 0.35 m on ramps) from outside the door to all of them; every material resolves; mesh, triangle and light counts. The dress scenes of Bonk's
# house and bunker load and bring no collision. Writes tests/_look/worn_places.txt, "N failure(s)". Run headless: res://tests/worn_places_test.tscn.
extends Node3D

const PLACES := {"chillers_hq": [[0, 26]], "archway": [[4, -46, 0.0]], "kenwood": [[-3, 41]], "merryman": [[23, 29], [2, -17.2, 0.15], [-17, 0, 0.18], [-36, 12, 0.15]],
	"big_apple": [[-12.5, -52], [-46, -30, 0.15], [-18, 40, 0.15]]}  # where the walk starts: [x, z, floor?]; several where rooms hang on doors that open in the full game
# Not reached by this walk in the old scenes either (shut off by things of the full game or outside the starts): not counted.
const AS_BEFORE := ["archway_dumpster_west", "archway_dumpster_east", "merryman_green_room_fridge", "big_apple_bar_register", "big_apple_storage", "spawn big_apple_bar"]
var fails := 0
var out := PackedStringArray()


func _ready() -> void:
	for id: String in PLACES:
		await _place(id)
	for id in ["bonk_house", "bonk_bunker"]:
		var n := (load("res://world/landmarks/%s.tscn" % id) as PackedScene).instantiate() as Node3D
		add_child(n)
		await get_tree().process_frame
		var d: Node = null
		for c in n.get_children():
			if c.has_meta("replaces"):
				d = c
		_ok(d != null, "%s has its dress" % id)
		if d:
			_ok(d.find_children("*", "CollisionShape3D", true, false).is_empty(), "%s dress has no collision" % id)
			for base: String in d.get_meta("replaces"):
				_ok(base in ["GarageDoorWindows", "FrontDoor"] or n.find_children(base + "_*", "Node3D", false, false).size() > 0, "%s: %s_* exists" % [id, base])
		n.queue_free()
		await get_tree().process_frame
	out.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/worn_places.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	print("\n".join(out))
	get_tree().quit()


func _ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
		out.append("FAIL " + what)


func _place(id: String) -> void:
	var d := DataLoader.load_json("res://data/landmarks/%s.json" % id)
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	gs.shape = WorldBoundaryShape3D.new()
	ground.add_child(gs)
	if id != "merryman":   # its house is dug in
		add_child(ground)
	else:
		(gs.shape as WorldBoundaryShape3D).plane = Plane(Vector3.UP, -1.5)
		add_child(ground)
		var yard := StaticBody3D.new()
		var ys := CollisionShape3D.new()
		var yb := BoxShape3D.new()
		yb.size = Vector3(80, 0.4, 30)
		ys.shape = yb
		ys.position = Vector3(20, -0.2, 40)
		yard.add_child(ys)
		ground.add_child(yard)
	var lm := (load("res://world/landmarks/%s%s.scn" % ["_base_" if "--base" in OS.get_cmdline_user_args() else "", id]) as PackedScene).instantiate() as Node3D
	add_child(lm)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var meshes := 0
	var tris := 0
	var lights := 0
	for c in lm.get_children():
		if c is MeshInstance3D and str(c.name).begins_with("Mesh_"):
			meshes += 1
			var mm := (c as MeshInstance3D).mesh
			for s in mm.get_surface_count():
				var a := mm.surface_get_arrays(s)
				tris += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			_ok((c as MeshInstance3D).material_override != null, "%s: %s has a material" % [id, c.name])
		elif c is OmniLight3D:
			lights += 1
	# targets
	var spots := {}
	var prefix: String = {"chillers_hq": "chillers"}.get(id, id)
	var have := {}
	for c in lm.get_children():
		if "container_id" in c:
			have[str(c.get("container_id"))] = c
			spots[str(c.get("container_id"))] = (c as Node3D).position
		elif "npc_id" in c:
			spots["npc " + str(c.get("npc_id"))] = (c as Node3D).position
		elif c is Marker3D:
			spots["spawn " + str(c.name)] = (c as Node3D).position
	for l: Dictionary in d.loot:
		_ok(have.has("%s_%s" % [prefix, l.id]), "%s: loot %s_%s is there" % [id, prefix, l.id])
	for s: Array in d.get("spawns", []):
		_ok(spots.has("spawn %s_%s" % [id, s[0]]), "%s: spawn %s is there" % [id, s[0]])
	var reach := {}
	for start: Array in PLACES[id]:
		reach.merge(_flood(Vector3(start[0], (float(start[2]) if start.size() > 2 else 0.2) + 1.0, start[1]), lm))
	var lost := 0
	for k: String in spots:
		var p: Vector3 = spots[k]
		var near := INF
		for c: Vector3i in reach:
			var q := Vector3(c.x * 0.4, float(reach[c]), c.z * 0.4)
			if absf(q.y - p.y) < 1.5:
				near = minf(near, Vector2(q.x - p.x, q.z - p.z).length())
		if near > (2.2 if not k.begins_with("npc") and not k.begins_with("spawn") else 1.2):
			lost += 1
			if absf(p.x) < 80.0 and absf(p.z) < 95.0:
				_ok(k in AS_BEFORE, "%s: %s at %.1v can't be reached (nearest %.1f m)" % [id, k, p, near])
	out.append("%s: %d meshes, %d tris, %d lights, %d spots, %d cells walked, %d spots outside the test area" % [id, meshes, tris, lights, spots.size(), reach.size(), lost])
	lm.queue_free()
	ground.queue_free()
	await get_tree().process_frame


func _flood(from: Vector3, _lm: Node3D) -> Dictionary:
	var sp := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.25
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	var seen := {}
	var c0 := Vector3i(roundi(from.x / 0.4), 0, roundi(from.z / 0.4))
	var todo: Array = [[c0, from.y - 1.0]]
	while not todo.is_empty():
		var t: Array = todo.pop_back()
		var c: Vector3i = t[0]
		var p := Vector3(c.x * 0.4, float(t[1]), c.z * 0.4)
		if absf(p.x) > 85.0 or absf(p.z) > 95.0:
			continue
		ray.from = p + Vector3.UP * 0.55
		ray.to = p - Vector3.UP * 0.8
		var hit := sp.intersect_ray(ray)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.6:
			continue
		var y := float(hit.position.y)
		var key := Vector3i(c.x, roundi(y / 1.5), c.z)
		if seen.has(key):
			continue
		q.transform = Transform3D(Basis(), Vector3(p.x, y + 0.45 + 0.625, p.z))
		if not sp.intersect_shape(q, 1).is_empty():
			continue
		seen[key] = y
		for n: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			todo.append([Vector3i(c.x + n.x, 0, c.z + n.z), y])
	return seen
