# PlaceCampFloor - D-226 what a crowd leaves on a hall's floor when it stops moving. All of it is low and has no colliders: it may be added to a hall whose map cells are already baked.
# queue_left {len, step}: a queue whose people went, their bags still hold the places, from z 0 to +len; bedrolls {nx, nz, gx, gz}: blankets on the bare floor in rows, head at +z.
# Depends on: PlaceMesh.
extends RefCounted

const WEAR := [Color(0.34, 0.20, 0.13), Color(0.17, 0.22, 0.31), Color(0.38, 0.13, 0.11), Color(0.13, 0.13, 0.14), Color(0.27, 0.31, 0.22), Color(0.44, 0.37, 0.23), Color(0.36, 0.21, 0.31)]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"queue_left": _queue(r, float(o.get("len", 10.0)), float(o.get("step", 0.95)))
		"bedrolls": _rolls(r, o)
		_: return false
	r.plain()
	return true


static func _queue(r: PlaceMesh, length: float, step: float) -> void:
	for i in int(length / step):
		r.push(Vector3(r.rng.randf_range(-0.14, 0.14), 0.0, (i + 0.5) * step), r.rng.randf_range(-22, 22))
		var c: Color = WEAR[r.rng.randi() % WEAR.size()]
		var tag := true
		match r.rng.randi() % 7:
			0, 1:  # a suitcase stood on its long side
				r.vary(c, 0.12)
				r.soft(Vector3(0, 0.22, 0), Vector3(0.62, 0.43, 0.2), 0.04, "vinyl")
				r.tint(0.09)
				r.tube(PackedVector3Array([Vector3(-0.08, 0.43, 0), Vector3(-0.06, 0.48, 0), Vector3(0.06, 0.48, 0), Vector3(0.08, 0.43, 0)]), 0.011, "plastic", 5)
			2:  # a duffel, a rolled blanket on it
				r.vary(c, 0.12)
				r.soft(Vector3(0, 0.14, 0), Vector3(0.66, 0.28, 0.30), 0.12, "cloth")
				r.vary(Color(0.52, 0.48, 0.40), 0.1)
				r.soft(Vector3(0.02, 0.33, 0), Vector3(0.5, 0.15, 0.16), 0.07, "cloth", r.rng.randf_range(-8, 8))
			3:  # a school bag, leaning
				r.vary(c, 0.2)
				r.soft(Vector3(0, 0.19, 0), Vector3(0.32, 0.4, 0.18), 0.07, "cloth", 0, 14)
				r.soft(Vector3(0, 0.12, -0.12), Vector3(0.22, 0.2, 0.07), 0.03, "cloth", 0, 14)
			4:  # shoes, side by side, waiting
				_shoes(r, Vector3.ZERO, c)
				tag = false
			5:  # a carrier bag with somebody's things
				r.vary(Color(0.60, 0.57, 0.50), 0.08)
				r.soft(Vector3(0, 0.13, 0), Vector3(0.28, 0.25, 0.2), 0.08, "cloth")
				r.vary(c, 0.2)
				r.soft(Vector3(0.02, 0.26, 0), Vector3(0.18, 0.08, 0.13), 0.035, "cloth", 20)
			6:  # a coat folded to sit on, shoes beside it
				r.vary(c, 0.12)
				r.soft(Vector3(0, 0.05, 0), Vector3(0.46, 0.09, 0.38), 0.035, "cloth", 6)
				_shoes(r, Vector3(0.4, 0, 0.02), WEAR[r.rng.randi() % WEAR.size()])
		if tag:  # a number, taped to the floor before it
			r.tint(0.70, 0.68, 0.60)
			r.level([-0.09, -0.32, 0.09, -0.2], 0.006, "paint")
		r.pop()


static func _shoes(r: PlaceMesh, at: Vector3, c: Color) -> void:
	for s: float in [-0.075, 0.075]:
		r.vary(c, 0.05)
		r.soft(at + Vector3(s, 0.045, 0), Vector3(0.095, 0.085, 0.27), 0.03, "vinyl", s * 60.0)
		r.tint(0.05)
		r.soft(at + Vector3(s, 0.086, 0.06), Vector3(0.06, 0.012, 0.1), 0.004, "cloth", s * 60.0)


static func _rolls(r: PlaceMesh, o: Dictionary) -> void:
	var nx := int(o.get("nx", 3)); var nz := int(o.get("nz", 3)); var gx := float(o.get("gx", 1.0)); var gz := float(o.get("gz", 2.3))
	for i in nx:
		for j in nz:
			if r.rng.randf() < float(o.get("missing", 0.12)):
				continue
			r.push(Vector3((i - (nx - 1) * 0.5) * gx + r.rng.randf_range(-0.08, 0.08), 0.0, (j - (nz - 1) * 0.5) * gz + r.rng.randf_range(-0.1, 0.1)), r.rng.randf_range(-9, 9))
			r.vary([Color(0.45, 0.38, 0.27), Color(0.33, 0.35, 0.30), Color(0.40, 0.40, 0.38)][r.rng.randi() % 3], 0.1)
			r.soft(Vector3(0, 0.025, 0), Vector3(0.68, 0.05, 1.86), 0.02, "cloth")  # cardboard and a coat under it
			if r.rng.randf() < 0.18:  # folded up properly, as if somebody meant to come back
				r.vary(WEAR[r.rng.randi() % WEAR.size()], 0.1)
				r.soft(Vector3(0, 0.12, 0.6), Vector3(0.5, 0.14, 0.4), 0.05, "cloth")
			else:
				r.vary(WEAR[r.rng.randi() % WEAR.size()], 0.16)
				r.drape([-0.40, -0.92, 0.41, r.rng.randf_range(0.0, 0.45)], 0.085, [0.05, 0.05, 0.05, 0.0], "cloth", 0.035)
			r.vary(Color(0.64, 0.61, 0.53), 0.08)
			r.soft(Vector3(r.rng.randf_range(-0.05, 0.05), 0.105, 0.74), Vector3(0.44, 0.1, 0.28), 0.045, "cloth", r.rng.randf_range(-14, 14))
			if r.rng.randf() < 0.45:
				_shoes(r, Vector3(0.0, 0.0, -1.08), WEAR[r.rng.randi() % WEAR.size()])
			r.pop()
