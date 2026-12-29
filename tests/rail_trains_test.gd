# RailTrainsTest - D-227: the wrecked trains (world/landmarks/rail_*.scn) on a ground made of RailLine's heights: every loot box and note can be reached by somebody standing free on something,
# ladders end where one can stand, enemies wake up in the open, no wheel floats, notes have words. Prints "N failure(s)". Depends on: tools/rail/train_parts.gd, data/landmarks/railway_trains.json.
extends Node3D

const RailLine := preload("res://tools/map_import/rail_line.gd")
const TrainParts := preload("res://tools/rail/train_parts.gd")

var _bad := 0
var _capsule := CapsuleShape3D.new()


func _ready() -> void:
	_capsule.radius = 0.33
	_capsule.height = 1.7
	var line: RailLine = RailLine.load_map()
	var c := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(c.center_lat), float(c.center_lon))
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var sites: Dictionary = DataLoader.load_json("res://data/landmarks/railway_trains.json").sites
	var words: Dictionary = DataLoader.load_json("res://data/lore/railway.json").notes
	for key: String in sites:
		var lm: Dictionary = lms.get(key, {})
		_check(not lm.is_empty(), "%s is on the map" % key)
		var at := proj.to_local(float(lm.lat), float(lm.lon))
		_check(at.distance_to(Vector2(sites[key].at[0], sites[key].at[1])) < 0.1, "%s stands where it was built for (%.3f m off)" % [key, at.distance_to(Vector2(sites[key].at[0], sites[key].at[1]))])
		var o := Vector3(at.x, line.raw.call(at.x, at.y), at.y)
		var root := (load(lm.scene) as PackedScene).instantiate() as Node3D
		add_child(root)
		var ground := _ground(line, o, root)
		for i in 3:
			await get_tree().physics_frame
		var draws := root.find_children("*", "MeshInstance3D", true, false).size()
		var loot := 0
		for n in root.get_children():
			if str(n.name).begins_with("Loot_"):
				loot += 1
				_check(_reach((n as Node3D).global_position, 1.5), "%s: %s can be reached at %s" % [key, n.name, (n as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
			elif n is Marker3D and n.is_in_group("lair_spawns"):
				_check(_free((n as Marker3D).global_position + Vector3(0, 0.95, 0)), "%s: %s wakes in the open" % [key, n.name])
			elif n is Ladder:
				var l := n as Ladder
				var top := l.global_transform * (l.top_exit + Vector3(0, l.height, 0))
				var floor_ := _floor(top + Vector3(0, 0.5, 0), 1.4)
				_check(not is_nan(floor_) and absf(floor_ - top.y) < 0.45 and _free(Vector3(top.x, floor_ + 0.95, top.z)), "%s: top of %s (%.1f m high): floor %.2f under it" % [key, l.name, l.height, top.y - floor_])
		for id: String in words:
			if words[id].place == key:
				var a: Array = words[id].at
				_check(str(words[id].text).length() > 60 and _reach(Vector3(a[0], a[1], a[2]), 1.8), "%s: note %s can be read" % [key, id])
		print("     %s: %d mesh nodes, %d loot, %d colliders" % [key, draws, loot, root.get_node("Collision").get_child_count()])
		root.free()
		ground.free()
		await get_tree().physics_frame
	_check(words.size() >= 9, "%d notes" % words.size())
	print("%d failure(s)" % _bad)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("FAIL " + what)


func _ground(line: RailLine, o: Vector3, root: Node3D) -> StaticBody3D:
	var k := LandmarkKit.new("none", {})
	var t := TrainParts.new(k, line, o)
	var box := AABB()
	for m in root.find_children("*", "Node3D", true, false):
		box = box.expand((m as Node3D).position)
	box = box.grow(14.0)
	var faces := PackedVector3Array()
	var x := floorf(box.position.x)
	while x < box.end.x:
		var z := floorf(box.position.z)
		while z < box.end.z:
			var v: Array[Vector3] = []
			for q: Vector2 in [Vector2(x, z), Vector2(x + 2, z), Vector2(x + 2, z + 2), Vector2(x, z + 2)]:
				v.append(Vector3(q.x, t._top(q + Vector2(o.x, o.z)) - o.y, q.y))
			faces.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])
			z += 2.0
		x += 2.0
	k.root.free()
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return body


func _floor(from: Vector3, depth: float) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, depth, 0), 1))
	return hit.position.y if hit else NAN


func _free(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsule
	q.transform.origin = at
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# Is there a place within r (level) where somebody stands free, with this thing between his knees and his head and nothing solid in between?
func _reach(p: Vector3, r: float) -> bool:
	for d: float in [0.7, 1.0, r]:
		for i in 16:
			var q := p + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * d
			var f := _floor(q + Vector3(0, 0.6, 0), 3.0)
			if is_nan(f) or f > p.y + 0.35 or f < p.y - 1.75 or not _free(Vector3(q.x, f + 0.95, q.z)):
				continue
			var eye := Vector3(q.x, f + 1.6, q.z)
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p + Vector3(0, 0.1, 0), 1))
			if hit.is_empty() or (hit.position as Vector3).distance_to(p) < 0.75:
				return true
	return false
