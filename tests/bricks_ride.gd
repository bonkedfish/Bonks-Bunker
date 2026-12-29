# BricksRide - D-227: the brick streets as wheels and feet find them, on tests/_look/bricks_ground.scn (tests/bricks_ground.tscn makes it) with the ten open houses set on it.
# Wheels: along Central, 1st Avenue and the side streets in three lines each, no step over 4 cm on 25 cm of way and no bump over 5 cm out of the line of the next metre; feet: from the middle of
# the street through every front door, no rise over 0.30 m on 20 cm (what a player steps up; ramps count as they are). Also: nothing of the street places floats or sinks more than 12 cm.
# "N failure(s)". Depends on: that scene, world/landmarks/places/*.scn, data/map/main_street.json, data/landmarks/places/*.json.
extends Node3D

const LINES := {"Central": [[1843.9, -1412.0], [1847.4, -1554.4], [1849.3, -1671.4], [1852.5, -1785.6], [1853.5, -1857.5], [1854.4, -1914.7], [1855.6, -1960.0]],
	"1st Avenue": [[1727.9, -1400.0], [1729.3, -1475.8], [1730.5, -1557.0], [1732.1, -1672.4], [1733.7, -1787.5], [1734.9, -1859.2], [1737.0, -1955.0]],
	"21st": [[1640.0, -1559.0], [1730.5, -1557.0], [1847.4, -1554.4], [1963.7, -1553.1], [1985.0, -1552.8]],
	"22nd": [[1674.8, -1673.7], [1732.1, -1672.4], [1849.3, -1671.4], [1965.5, -1669.6], [1985.0, -1669.2]],
	"23rd": [[1677.9, -1788.7], [1733.7, -1787.5], [1852.5, -1785.6]]}
var fails := 0
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	add_child((load("res://tests/_look/bricks_ground.scn") as PackedScene).instantiate())
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = get_world_3d().direct_space_state
	for n: String in LINES:
		_ride(n, LINES[n])
	var open: Dictionary = DataLoader.load_json("res://data/landmarks/places/bricks_open.json").places
	for id: String in open:
		var p: Dictionary = open[id]
		var s: Node3D = load("res://world/landmarks/places/%s.scn" % id).instantiate()
		s.position = Vector3(p.at[0], p.terrain_y, p.at[1])
		s.rotation.y = deg_to_rad(float(p.rot))
		add_child(s)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_door(id, p, s)
		s.free()
	_things()
	print("RIDE: %d failure(s)" % fails)
	get_tree().quit()


func _ok(yes: bool, what: String) -> void:
	print(("RIDE ok   " if yes else "RIDE FAIL ") + what)
	fails += 0 if yes else 1


func _top(x: float, z: float, from := 6.0) -> float:
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, -8, z), 1 | 16))
	return h.position.y if h else NAN


func _ride(n: String, pts: Array) -> void:
	var step := 0.0
	var bump := 0.0
	var at := ""
	var holes := 0
	for off: float in [-2.2, 0.0, 2.2]:
		var ys := PackedFloat32Array()
		var where := PackedVector2Array()
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var d := (b - a).normalized()
			for k in int(a.distance_to(b) / 0.25):
				var p := a + d * k * 0.25 + d.orthogonal() * off
				var y := _top(p.x, p.y)
				if is_nan(y):
					holes += 1
					continue
				ys.append(y)
				where.append(p)
		for i in range(1, ys.size()):
			if absf(ys[i] - ys[i - 1]) > step:
				step = absf(ys[i] - ys[i - 1])
				at = str(where[i])
			if i >= 4 and i + 4 < ys.size():
				bump = maxf(bump, absf(ys[i] - (ys[i - 4] + ys[i + 4]) * 0.5))
	_ok(step < 0.04 and bump < 0.05 and holes == 0, "%s: step %.3f at %s, bump %.3f, %d holes" % [n, step, at, bump, holes])


func _door(id: String, p: Dictionary, s: Node3D) -> void:
	for h: Array in p.walls.n:
		if str(h[4]) != "front_way":
			continue
		var x := (float(h[0]) + float(h[1])) * 0.5
		var z := -float(p.d) * 0.5
		var was := NAN
		var worst := 0.0
		var at := ""
		var y_in := 0.0
		for k in 66:  # from 11 m before the front to 2 m inside, below the lintel
			var q := s.to_global(Vector3(x, 0, z - 11.0 + k * 0.2))
			var y := _top(q.x, q.z, (was if not is_nan(was) else float(p.terrain_y) + 0.5) + 1.7)
			if is_nan(y):
				worst = 9.0
				at = "no ground at %.1f" % (-11.0 + k * 0.2)
				break
			if not is_nan(was) and y - was > worst:
				worst = y - was
				at = "%.1f m before the front" % (11.0 - k * 0.2)
			was = y
			y_in = y
		_ok(worst <= 0.30 and absf(y_in - float(p.terrain_y) - 0.12) < 0.1, "%s: highest step to the door %.2f (%s), floor %.2f" % [id, worst, at, y_in])


func _things() -> void:  # the feet of lamps, benches, trees ... against the ground they stand on
	var all: Dictionary = DataLoader.load_json("res://data/landmarks/places/bricks.json").places
	var bad := PackedStringArray()
	var n := 0
	for id: String in all:
		if not all[id].get("street", false):
			continue
		var a := deg_to_rad(float(all[id].rot))
		for t: Array in all[id].out:
			if not str(t[0]) in ["old_lamp", "iron_bench", "grate_tree", "street_bin", "corner_bed", "bicycle_stand", "stall", "drum", "manhole", "newspapers", "street_barricade"]:
				continue
			var x: float = all[id].at[0] + float(t[1]) * cos(a) + float(t[2]) * sin(a)
			var z: float = all[id].at[1] - float(t[1]) * sin(a) + float(t[2]) * cos(a)
			var gap := float(all[id].terrain_y) + float(t[4].up) - _top(x, z)
			n += 1
			if absf(gap) > 0.12 or is_nan(gap):
				bad.append("%s %s (%.1f, %.1f): %.2f" % [id, t[0], x, z, gap])
	_ok(bad.is_empty(), "%d things stand on the street; off: %d %s" % [n, bad.size(), "; ".join(bad.slice(0, 14))])
