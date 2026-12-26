# LandmarkFloorTest - D-214: puts every landmark on its map cells like LandmarkLoader does (with its generated solid floors)
# and lists where it and the ground don't fit together:
#   sink   a floor, path or court you can stand on is drawn 3-20 cm above what a physics ray hits there (feet sink in).
#          Counted: flat pieces at least MIN_SIDE wide, with room for a body over them. Not counted: "not_floor" of
#          data/map/landmark_floors.json, and pieces more than MOST_SINK up (seats, tables, car floors, flower boxes).
#   buried the map's ground or paving stands 3-30 cm over a landmark floor: "inside" = under a roof, "outside" = lots, drives
#   ledge  between the map's ground and the landmark: a step of 10-60 cm without a ramp. For information only: walls' feet,
#          planters and docks are in here too; whether you get in is what landmark_walk_test tries.
# Writes tests/_look/landmark_floors.txt: a line per landmark, its worst spots (map x, z), "N failure(s)" = landmarks with
# more than ALLOWED sinking points; ground inside a building is listed, but comes from the map build, not from the floors. Optional tests/_look/landmark_floor_in.txt: only keys that start so.
# Depends on: LandmarkPlacer, LandmarkFloors (piece finding), GroundTris, data/map/landmark_floors.json.
extends Node3D

const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const Placer := preload("res://tools/map_import/landmark_placer.gd")
const Floors := preload("res://tools/map_import/landmark_floors.gd")
const STEP := 0.75
const MOST := 220.0        # m, bigger landmarks are done round their middle only
const MIN_SIDE := 0.9
const SINK := 0.031
const MOST_SINK := 0.2
const ALLOWED := 3         # points: a ray along an edge now and then


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var only := FileAccess.get_file_as_string("res://tests/_look/landmark_floor_in.txt").strip_edges() \
		if FileAccess.file_exists("res://tests/_look/landmark_floor_in.txt") else ""
	var not_floor: Dictionary = DataLoader.load_json("res://data/map/landmark_floors.json").get("not_floor", {})
	var placer := Placer.new(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells-dir="):
			placer.cells_dir = a.trim_prefix("--cells-dir=")
	var out := PackedStringArray()
	var fails := 0
	for key: String in placer.keys(only):
		var node := placer.place(key)
		placer.add_floors(node, key)
		var r: Array = await _check(node, placer, not_floor.get(key, []))
		node.free()
		var bad: bool = r[0] > ALLOWED
		fails += int(bad)
		out.append("%s %-22s sink %4d points (worst %.2f m), buried inside %3d (%.2f) outside %3d (%.2f), ledge %4d (%.2f)" % [
			"FAIL" if bad else "ok  ", key, r[0], r[1], r[4], r[5], r[6], r[7], r[2], r[3]])
		if bad or r[4] > ALLOWED:
			out.append_array(r[8])
		_save(out, "working")
	out.append("%d failure(s)" % fails)
	print("\n".join(out))
	_save(out, "DONE")
	get_tree().quit()


func _check(lm: Node3D, placer: Placer, skip: Array) -> Array:
	var look := GroundTris.new()
	var box := AABB(lm.global_position, Vector3.ZERO)
	var y0 := lm.global_position.y
	for i in 2:
		await get_tree().process_frame  # its scripts may build more
	for mi: MeshInstance3D in lm.find_children("*", "MeshInstance3D", true, false):
		var nm := str(mi.name).trim_prefix("Mesh_")
		if mi.mesh == null or not mi.is_visible_in_tree() or nm in skip:
			continue
		var b := mi.global_transform * mi.get_aabb()
		if b.position.y > y0 + 2.0 or b.end.y < y0 - 0.6:
			continue
		var faces := {}
		GroundTris._split(faces, mi.global_transform * mi.mesh.get_faces(), "floor")
		for p: PackedVector3Array in Floors._patches(faces.get("floor", PackedVector3Array())):
			if p[0].y > y0 + 1.6 or p[0].y < y0 - 0.6 or Floors._min_side(p) < MIN_SIDE:
				continue
			look.add(p, nm)
			for v in p:
				box = box.expand(v)
	var mid := box.get_center()
	var half := Vector2(minf(box.size.x * 0.5 + 2.0, MOST * 0.5), minf(box.size.z * 0.5 + 2.0, MOST * 0.5))
	placer.add_ground(AABB(Vector3(mid.x - half.x, y0, mid.z - half.y), Vector3(half.x * 2.0, 1.0, half.y * 2.0)))
	for i in 3:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var res := [0, 0.0, 0, 0.0, 0, 0.0, 0, 0.0, PackedStringArray()]
	var spots: Array = []
	var before := {}  # column -> [height, on the landmark, place] of the row before
	var z := mid.z - half.y
	while z <= mid.z + half.y:
		var last: Array = []
		var x := mid.x - half.x
		var col := 0
		while x <= mid.x + half.x:
			var hit := _ray(space, Vector3(x, y0 + 1.6, z), Vector3(x, y0 - 2.0, z))
			var now: Array = []
			if not hit.is_empty() and hit.normal.y > 0.7:
				var on_lm := lm.is_ancestor_of(hit.collider)
				now = [hit.position.y, on_lm, Vector3(x, 0, z)]
				var seen := look.top(x, z, hit.position.y + 0.4)
				if seen[1] >= 0:
					var gap: float = seen[0] - hit.position.y
					if gap > SINK and gap <= MOST_SINK:
						if _all_round(space, look, Vector3(x, hit.position.y, z), y0) \
								and _ray(space, hit.position + Vector3.UP * 0.25, hit.position + Vector3.UP * 1.75).is_empty():
							_note(res, spots, 0, "sink %s" % look.kinds[seen[1]], gap, x, z)
					elif not on_lm and gap < -SINK and gap > -0.3:
						var roof := _ray(space, hit.position + Vector3.UP * 0.3, hit.position + Vector3.UP * 9.0)
						_note(res, spots, 6 if roof.is_empty() else 4, "buried %s under %s%s" % [look.kinds[seen[1]], hit.collider.name, "" if roof.is_empty() else " inside"], -gap, x, z)
				for other: Array in [last, before.get(col, [])]:
					if not other.is_empty() and other[1] != on_lm:
						var d := absf(other[0] - now[0])
						if d > 0.1 and d < 0.6 and not _ramp(space, now[2], other[2], y0):
							_note(res, spots, 2, "", d, x, z)
			last = now
			before[col] = now
			col += 1
			x += STEP
		z += STEP
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(8, spots.size()):
		res[8].append("       %s" % spots[i][1])
	return res


# Not just along an edge: most of the spots 0.2 m around sink too.
func _all_round(space: PhysicsDirectSpaceState3D, look: GroundTris, at: Vector3, y0: float) -> bool:
	var n := 0
	for o: Vector2 in [Vector2(0.2, 0), Vector2(-0.2, 0), Vector2(0, 0.2), Vector2(0, -0.2)]:
		var hit := _ray(space, Vector3(at.x + o.x, y0 + 1.6, at.z + o.y), Vector3(at.x + o.x, y0 - 2.0, at.z + o.y))
		if not hit.is_empty() and look.top(at.x + o.x, at.z + o.y, hit.position.y + 0.4)[0] - hit.position.y > SINK:
			n += 1
	return n >= 3


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func _note(res: Array, spots: Array, at: int, what: String, m: float, x: float, z: float) -> void:
	res[at] += 1
	res[at + 1] = maxf(res[at + 1], m)
	if at == 0 or at == 4:
		spots.append([m, "%s %.2f m at x %.1f z %.1f" % [what, m, x, z]])


# Does the ground climb gently between two points (no jump over 9 cm within 7 cm)?
func _ramp(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, y0: float) -> bool:
	var prev := NAN
	for i in 12:
		var p := a.lerp(b, i / 11.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y0 + 1.6, p.z), Vector3(p.x, y0 - 2.0, p.z), 1))
		if hit.is_empty():
			return false
		if not is_nan(prev) and absf(hit.position.y - prev) > 0.09:
			return false
		prev = hit.position.y
	return true


func _save(out: PackedStringArray, last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/landmark_floors.txt", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n" + last)
	f.close()
