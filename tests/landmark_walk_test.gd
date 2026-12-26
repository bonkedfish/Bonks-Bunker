# LandmarkWalkTest - D-214: do bodies get from the street onto and across every landmark's floors, and did the generated
# solid floors (world/generated/landmark_floors) make anything worse? For each landmark, up to WALKS places a body can stand
# on its ground floor are picked; capsules without step-up (a zombie at 3 m/s, a player at 4.5) walk there along the game's
# navmesh from the nearest street spawn markers, once without and once with the generated floors. Doors, props and furniture
# models with their own scenes are only there when their files are. Also: no floor may lift a body into a ceiling.
# FAIL = a place reached without the floors is not reached with them, or head room (1.85 m) is lost. Places not reached
# either way (behind closed doors, counters) are only counted. Writes tests/_look/landmark_walk.txt, "N failure(s)".
# Optional tests/_look/landmark_floor_in.txt as in landmark_floor_test. Depends on: LandmarkPlacer, MovementRules.
extends Node3D

const Placer := preload("res://tools/map_import/landmark_placer.gd")
const DT := 1.0 / 60.0
const WALKS := 16
const LONGEST := 110.0     # s
const MOVERS := {"zombie": 3.0, "player": 4.5}

var _t: Dictionary


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	_t = DataLoader.load_json("res://data/tuning/player_movement.json")
	var only := FileAccess.get_file_as_string("res://tests/_look/landmark_floor_in.txt").strip_edges() \
		if FileAccess.file_exists("res://tests/_look/landmark_floor_in.txt") else ""
	var placer := Placer.new(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells-dir="):
			placer.cells_dir = a.trim_prefix("--cells-dir=")
	var out := PackedStringArray()
	var fails := 0
	for key: String in placer.keys(only):
		var node := placer.place(key)
		var r: Dictionary = await _landmark(node, key, placer)
		node.free()
		var bad: bool = r.worse > 0 or r.low > 0
		fails += int(bad)
		out.append("%s %-20s %2d places; reached without / with the floors: zombie %2d / %2d, player %2d / %2d; worse %d; head room lost %d%s" % [
			"FAIL" if bad else "ok  ", key, r.places, r.zombie[0], r.zombie[1], r.player[0], r.player[1], r.worse, r.low,
			"" if r.floors else "  (no generated floors)"])
		out.append_array(r.spots)
		_save(out, "working")
	out.append("%d failure(s)" % fails)
	print("\n".join(out))
	_save(out, "DONE")
	get_tree().quit()


func _landmark(lm: Node3D, key: String, placer: Placer) -> Dictionary:
	var res := {"places": 0, "zombie": [0, 0], "player": [0, 0], "worse": 0, "low": 0, "floors": false, "blocked": [], "spots": PackedStringArray()}
	for i in 2:
		await get_tree().process_frame
	var y0 := lm.global_position.y
	var box := AABB(lm.global_position, Vector3.ZERO)
	for c: CollisionShape3D in lm.find_children("*", "CollisionShape3D", true, false):
		box = box.expand(c.global_position)
	var floors_path := "%s/%s.scn" % [Placer.FLOORS_DIR, key]
	var floors: Node3D = null
	if ResourceLoader.exists(floors_path):
		floors = (load(floors_path) as PackedScene).instantiate()
		lm.add_child(floors)
		var f: PackedVector3Array = (floors.get_child(0) as CollisionShape3D).shape.get_faces()
		for v in f:
			box = box.expand(lm.global_transform * v)
		res.floors = true
	placer.add_ground(box.grow(45.0), ["Navigation", "ZombieSpawns"])
	var space := get_world_3d().direct_space_state
	var map := get_world_3d().navigation_map
	var marks: Array = []
	for h: Node in placer.cell_nodes("ZombieSpawns"):
		marks.append_array(h.get_children().map(func(m: Node3D) -> Vector3: return m.global_position))
	if marks.is_empty():
		res.spots.append("       no street spawn markers near: its map cells aren't here")
		return res
	for i in 400:  # the navigation map of the new cells is built on a thread
		await get_tree().process_frame
		await get_tree().physics_frame
		if i > 40 and i % 20 == 0 and marks.all(func(m: Vector3) -> bool:
				return NavigationServer3D.map_get_closest_point(map, m).distance_to(m) < 3.0):
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var jobs: Array = []
	var why := {"off": 0, "mesh": 0, "path": 0}
	for i in 1500:
		if jobs.size() >= WALKS:
			break
		var p := Vector3(rng.randf_range(box.position.x, box.end.x), y0 + 1.7, rng.randf_range(box.position.z, box.end.z))
		var hit := _ray(space, p, p + Vector3.DOWN * 3.2)
		if hit.is_empty() or hit.normal.y < 0.8 or not lm.is_ancestor_of(hit.collider):
			why.off += 1
			continue
		var on := NavigationServer3D.map_get_closest_point(map, hit.position)
		if Vector2(on.x - hit.position.x, on.z - hit.position.z).length() > 0.05 or absf(on.y - hit.position.y) > 0.6:
			why.mesh += 1
			continue
		var from: Vector3 = marks[0]
		for m: Vector3 in marks:
			if m.distance_squared_to(on) < from.distance_squared_to(on):
				from = m
		var path := NavigationServer3D.map_get_path(map, from, on, true)
		if path.size() < 2 or path[-1].distance_to(on) > 0.6:
			why.path += 1
			continue
		jobs.append([path, hit.position])
	res.places = jobs.size()
	if jobs.is_empty():
		res.spots.append("       nowhere to try: %d spots not on the landmark, %d not on the navmesh, %d without a way from the street (%d markers)" % [why.off, why.mesh, why.path, marks.size()])
	var got := {}
	for with in 2:
		if floors:
			(floors as StaticBody3D).collision_layer = with
			for i in 2:
				await get_tree().physics_frame
		elif with == 1:
			for m: String in MOVERS:
				res[m][1] = res[m][0]
			break  # nothing changed there
		for m: String in MOVERS:
			for j in jobs.size():
				var end := _walk(m, jobs[j][0])
				var there := Vector2(end.x - jobs[j][1].x, end.z - jobs[j][1].z).length() < 0.8 and absf(end.y - jobs[j][1].y) < 0.6
				res[m][with] += int(there)
				if with == 0:
					got[[m, j]] = there
					if not floors and not there and res.blocked.size() < 3:
						res.blocked.append("       (either way) %s stops at x %.2f y %.2f z %.2f, wanted %s" % [m, end.x, end.y, end.z, (jobs[j][1] as Vector3).snappedf(0.01)])
				if with == 1 and not there and not got[[m, j]] and res.blocked.size() < 3:
					res.blocked.append("       (either way) %s stops at x %.2f y %.2f z %.2f, wanted %s" % [m, end.x, end.y, end.z, (jobs[j][1] as Vector3).snappedf(0.01)])
				elif with == 1 and got[[m, j]] and not there:
					res.worse += 1
					res.spots.append("       %s stopped at x %.2f y %.2f z %.2f on the way to %s" % [m, end.x, end.y, end.z, (jobs[j][1] as Vector3).snappedf(0.01)])
	res.spots.append_array(res.blocked)
	if floors:
		await _head_room(floors, space, res)
	return res


func _walk(m: String, path: PackedVector3Array) -> Vector3:
	var b := CharacterBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 1
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	c.shape = cap
	c.position.y = 0.9
	b.add_child(c)
	add_child(b)
	b.global_position = path[0] + Vector3.UP * 0.05
	var speed: float = MOVERS[m]
	var at := 1
	var best := INF
	var stuck := 0
	for i in int(LONGEST / DT):
		var to := path[at] - b.global_position
		to.y = 0.0
		if to.length() < (0.35 if at == path.size() - 1 else 0.5):
			at += 1
			best = INF
			if at >= path.size():
				break
			continue
		if to.length() < best - 0.02:
			best = to.length()
			stuck = 0
		else:
			stuck += 1
			if stuck > 90:
				break
		var dir := to.normalized()
		if m == "zombie":
			b.velocity = Vector3(dir.x * speed, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 * DT, dir.z * speed)
		else:
			b.velocity = MovementRules.step_velocity(b.velocity, dir, false, false, false, b.is_on_floor(), 9.8, _t, DT)
		b.move_and_slide()
	var end := b.global_position
	b.free()
	return end


# Spots on the generated floors where a standing body fitted before and doesn't any more.
func _head_room(floors: Node3D, space: PhysicsDirectSpaceState3D, res: Dictionary) -> void:
	var f: PackedVector3Array = (floors.get_child(0) as CollisionShape3D).shape.get_faces()
	(floors as StaticBody3D).collision_layer = 0
	await get_tree().physics_frame
	for i in range(0, f.size(), 3):
		var p := floors.global_transform * ((f[i] + f[i + 1] + f[i + 2]) / 3.0)
		var up := _ray(space, p + Vector3.UP * 0.3, p + Vector3.UP * 1.85)
		if up.is_empty():
			continue
		var down := _ray(space, p + Vector3.UP * 0.1, p + Vector3.DOWN * 1.0)
		if not down.is_empty() and up.position.y - down.position.y >= 1.85:
			res.low += 1
			res.spots.append("       head room %.2f m at x %.2f z %.2f" % [up.position.y - p.y, p.x, p.z])


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func _save(out: PackedStringArray, last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/landmark_walk.txt", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n" + last)
	f.close()
