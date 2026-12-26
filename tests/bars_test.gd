# BarsTest - D-218 the four raider bars as built: every loot container id and spawn marker is there, nobody spawns in furniture, and a body (0.35 m radius,
# 1.8 m high) can walk from the street through the front door to every spawn, near every container, up or down the stairs and out at the back.
# A flood over a 0.25 m grid with real physics queries; steps higher than 0.2 m stop it. Needs no world, runs headless.
# Writes tests/_look/bars_test.txt, last line "N failure(s)". Depends on: world/landmarks/<bar>.scn, data/landmarks/downtown_bars.json.
extends Node3D

const BARS := ["copperfields", "brix", "the_other_side", "gillies"]
const CELL := 0.25
const STEP := 0.2

var _log := PackedStringArray()
var _fails := 0
var _space: PhysicsDirectSpaceState3D
var _ray := PhysicsRayQueryParameters3D.new()
var _body := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	var data := DataLoader.load_json("res://data/landmarks/downtown_bars.json")
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	_body.shape = cap
	_body.collision_mask = 1
	_ray.collision_mask = 1
	var ground := StaticBody3D.new()  # the street; the bars' basements are holes in it, so it stays outside their walls
	add_child(ground)
	for id: String in BARS:
		await _bar(id, data.bars[id], ground)
	_say("%d failure(s)" % _fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/bars_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _bar(id: String, d: Dictionary, ground: StaticBody3D) -> void:
	var lm := (load("res://world/landmarks/%s.scn" % id) as PackedScene).instantiate() as Node3D
	add_child(lm)
	for c in ground.get_children():
		c.free()
	var hw := float(d.w) * 0.5
	var hd := float(d.d) * 0.5
	for z: float in [-hd - 4.0, hd + 4.0]:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(hw * 2.0 + 6.0, 0.4, 8.0)
		cs.shape = b
		cs.position = Vector3(0, -0.2, z)
		ground.add_child(cs)
	for i in 3:
		await get_tree().physics_frame
	_space = get_world_3d().direct_space_state
	var seen := _flood(Vector3(float(d.front.door[0]), 0.0, -hd - 2.0), hw + 1.0, hd + 2.0)
	_check("%s: %d cells walked" % [id, seen.size()], seen.size() > 2500)
	for l: Dictionary in d.loot:
		var n := lm.get_node_or_null("Loot_" + str(l.id)) as Node3D
		_check("%s: container %s_%s" % [id, id, l.id], n != null and str(n.get("container_id")) == "%s_%s" % [id, l.id])
		if n:
			_check("%s: can reach %s" % [id, l.id], _near(seen, n.position, 1.9, 1.6))
	for s: Array in d.spawns:
		var n := lm.get_node_or_null("%s_%s" % [id, s[0]]) as Node3D
		_check("%s: spawn %s (%s)" % [id, s[0], s[1]], n != null and n.is_in_group("lair_spawns") and str(n.get_meta("enemy")) == str(s[1]))
		if n and absf(n.position.x) < hw and absf(n.position.z) < hd:
			var hit := _blocked(n.position)
			_check("%s: spawn %s is free%s" % [id, s[0], hit], hit == "")
			_check("%s: can reach spawn %s" % [id, s[0]], _near(seen, n.position, 0.6, 0.4))
	_check("%s: out at the back" % id, _near(seen, Vector3(float(d.back_door), 0.0, hd + 1.4), 0.8, 0.4))
	lm.free()


func _near(seen: Dictionary, p: Vector3, r: float, dy: float) -> bool:
	for c: Vector3i in seen:
		var y: float = seen[c]
		if Vector2(c.x * CELL - p.x, c.z * CELL - p.z).length() < r and absf(y - p.y) < dy:
			return true
	return false


# "" when a body fits at p (feet), else what is in the way.
func _blocked(p: Vector3) -> String:
	_body.transform = Transform3D(Basis(), p + Vector3.UP * 0.98)
	var hits := _space.intersect_shape(_body, 1)
	return "" if hits.is_empty() else " - in the way: %s" % str((hits[0].collider as Node).name)


# cell -> height of its floor.
func _flood(start: Vector3, hx: float, hz: float) -> Dictionary:
	var seen := {}
	var todo: Array[Vector3i] = []
	var s := Vector3i(roundi(start.x / CELL), 0, roundi(start.z / CELL))
	seen[s] = 0.0
	todo.append(s)
	while not todo.is_empty():
		var c: Vector3i = todo.pop_back()
		var y: float = seen[c]
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var x := (c.x + o.x) * CELL
			var z := (c.z + o.y) * CELL
			if absf(x) > hx or absf(z) > hz:
				continue
			_ray.from = Vector3(x, y + 0.6, z)
			_ray.to = Vector3(x, y - 0.6, z)
			var h := _space.intersect_ray(_ray)
			if h.is_empty() or absf((h.position as Vector3).y - y) > STEP:
				continue
			var ny: float = (h.position as Vector3).y
			var n := Vector3i(c.x + o.x, roundi(ny * 2.0), c.z + o.y)
			if seen.has(n) or _blocked(Vector3(x, ny, z)) != "":
				continue
			seen[n] = ny
			todo.append(n)
	return seen


func _check(what: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	_say(("ok    " if ok else "FAIL  ") + what)


func _say(t: String) -> void:
	_log.append(t)
	print(t)
