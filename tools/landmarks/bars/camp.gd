# BarCamp - D-218 the raiders' things in the street round their bars: sandbags, scrap walls, lookout towers, wrecks, fire drums, tents, crates, rubbish.
# Same places and solid shapes as before (data "outdoor"); only what you see is new. Wrecks are the game's own cars (D-225).
# Depends on: BarMesh, seating.gd, fittings.gd, casino/outside.gd (cars).
extends RefCounted

const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Cars := preload("res://tools/landmarks/casino/outside.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const CAR := {"car_0": ["pickup_66.flat", 16, 1, 0, 0.85, 0.31], "car_1": ["sedan_80.burned", 4, 4, 0, 0.9, 0.62], "car_2": ["muscle_70.crash", 14, 4, 1, 0.75, 0.18]}  # car, paint, second paint, mode, wear, seed


static func add(r: BarMesh, f: Dictionary) -> void:
	r.zone = "out"
	r.fy = 0.0
	var p := Vector3(f.pos[0], 0, f.pos[1]) if f.has("pos") else Vector3.ZERO
	var a := Vector3(f.from[0], 0, f.from[1]) if f.has("from") else p
	var b := Vector3(f.to[0], 0, f.to[1]) if f.has("to") else p
	var yaw := float(f.get("yaw", 0.0))
	match str(f.type):
		"sandbags": F.sandbags(r, [a, b], 5)
		"scrap_wall": _scrap(r, a, b)
		"tower": _tower(r, p, float(f.get("h", 4.0)))
		"car_wreck":
			var c: Array = CAR[str(f.get("mat", "car_0"))]
			Cars.car(r.k, [c[0], p.x, p.z, yaw] + c.slice(1))
		"fire_barrel": drum(r, p)
		"tent": _tent(r, p, yaw, Color(0.36, 0.40, 0.26) if str(f.get("mat", "canvas")) == "canvas" else Color(0.55, 0.40, 0.24))
		"crates":
			Seat.crate(r, p, Vector3(0.9, 0.8, 0.8), 12, Color(0.8, 0.62, 0.45), true)
			Seat.crate(r, p + Vector3(1.0, 0, 0.25), Vector3(0.7, 0.6, 0.7), -20, Color(0.7, 0.56, 0.42), true)
			Seat.crate(r, p + Vector3(0.1, 0.82, 0.0), Vector3(0.6, 0.45, 0.5), 38, Color(0.75, 0.6, 0.45))
			F.ammo_box(r, p + Vector3(0.95, 0.62, 0.2), 30)
			Seat.barrel(r, p + Vector3(-0.9, 0, 0.3), 0.88, 0.29)
		"debris":
			var sz: Array = f.size
			for i in int(f.get("n", 10)) / 3:
				F.mess(r, p + Vector3(r.rng.randf_range(-0.5, 0.5) * float(sz[0]), 0.02, r.rng.randf_range(-0.5, 0.5) * float(sz[1])), 0.9, 7)
			for i in int(f.get("n", 10)):
				var q := p + Vector3(r.rng.randf_range(-0.5, 0.5) * float(sz[0]), 0.03, r.rng.randf_range(-0.5, 0.5) * float(sz[1]))
				r.vary(Color(0.85, 0.55, 0.42) if i % 2 == 0 else Color(0.75, 0.72, 0.66), 0.2)
				r.soft(q, Vector3(0.21, 0.07, 0.10) * r.rng.randf_range(0.7, 1.2), 0.012, "concrete", r.rng.randf() * 360, 0, r.rng.randf_range(-15, 15))
	r.plain()


static func drum(r: BarMesh, p: Vector3, lit := true) -> void:
	r.push(p, r.rng.randf() * 360)
	r.vary(Color(0.9, 0.7, 0.55), 0.12)
	r.turned(Vector3.ZERO, [[0.29, 0.0], [0.30, 0.02], [0.29, 0.28], [0.305, 0.30], [0.29, 0.32], [0.29, 0.58], [0.305, 0.60], [0.29, 0.62], [0.30, 0.88], [0.27, 0.88], [0.26, 0.62]], "rust", 18)
	r.plain()
	if lit:
		r.turned(Vector3.ZERO, [[0.27, 0.70], [0.12, 0.77], [0.0, 0.76]], "embers", 12)
		for i in 7:
			var a := TAU * i / 7.0
			for y: float in [0.14, 0.42]:
				r.bx(Vector3(sin(a) * 0.294, y, cos(a) * 0.294), Vector3(0.05, 0.028, 0.012), "embers", rad_to_deg(a))
		for i in 3:
			r.vary(Color(0.4, 0.3, 0.22), 0.2)
			r.soft(Vector3(-0.08 + 0.08 * i, 0.90, 0.02 * i), Vector3(0.05, 0.05, 0.6), 0.008, "barnwood", 40 * i, 38)
	r.solid_round(Vector3.ZERO, 0.3, 0.9)
	r.plain()
	r.pop()
	if lit:
		Glow.pool(r, p.x, p.y + 0.03, p.z, 2.2, Color(1.0, 0.36, 0.10, 0.22))


static func _scrap(r: BarMesh, a: Vector3, b: Vector3) -> void:
	var L := a.distance_to(b)
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	r.push(a, yaw)
	var n := maxi(2, roundi(L / 1.05))
	for i in n:
		var z := L * (i + 0.5) / n
		var h := r.rng.randf_range(2.0, 2.75)
		if i % 4 == 3:  # a car door or a road sign in the row
			r.vary([Color(0.5, 0.14, 0.1), Color(0.2, 0.34, 0.4), Color(0.85, 0.65, 0.12)][i % 3], 0.1)
			r.soft(Vector3(0.03, h * 0.5, z), Vector3(0.05, h * 0.94, 1.0), 0.02, "paint", 0, r.rng.randf_range(-6, 6))
		else:
			r.vary(Color(0.95, 0.66, 0.5) if i % 2 == 0 else Color(0.8, 0.82, 0.8), 0.18)
			r.push(Vector3(0.05 * (i % 2), h * 0.5 - 0.1, z), 0, r.rng.randf_range(-4, 4))
			for s: float in [-1.0, 1.0]:
				var q := [Vector3(s * 0.012, -h * 0.5, s * -0.58), Vector3(s * 0.012, -h * 0.5, s * 0.58), Vector3(s * 0.012, h * 0.5, s * 0.58), Vector3(s * 0.012, h * 0.5, s * -0.58)]
				r.quad(q[1], q[0], q[3], q[2], "tin", Rect2(z, 0, 1.16, h))
			r.pop()
	for i in n + 1:
		r.vary(Color(0.6, 0.46, 0.34), 0.15)
		r.soft(Vector3(-0.10, 1.2, L * i / n), Vector3(0.11, 2.7, 0.11), 0.012, "barnwood", 0, r.rng.randf_range(-3, 3))
		if i < n:
			r.soft(Vector3(-0.20, 0.7, L * (i + 0.5) / n), Vector3(0.05, 0.14, L / n + 0.1), 0.008, "barnwood", 0, r.rng.randf_range(-4, 4))
	r.plain()
	var wire := PackedVector3Array()
	for i in int(L / 0.09):
		var t := i * 0.55
		wire.append(Vector3(cos(t) * 0.17, 2.75 + sin(t) * 0.17, i * 0.09))
	r.tube(wire, 0.005, "iron", 3)
	r.solid(Vector3(0, 1.3, L * 0.5), Vector3(0.3, 2.6, L))
	r.pop()


static func _tower(r: BarMesh, p: Vector3, h: float) -> void:
	r.push(p)
	for c: Vector2 in [Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(1.3, 1.3), Vector2(-1.3, 1.3)]:
		r.vary(Color(0.62, 0.48, 0.36), 0.12)
		r.soft(Vector3(c.x, h * 0.5 + 0.5, c.y), Vector3(0.2, h + 1.6, 0.2), 0.02, "barnwood")
		r.solid(Vector3(c.x, h * 0.5 - 0.5, c.y), Vector3(0.2, h + 1.0, 0.2))
	for s in 4:
		r.push(Vector3.ZERO, s * 90)
		for t: float in [-1.0, 1.0]:
			r.vary(Color(0.7, 0.54, 0.4), 0.15)
			r.soft(Vector3(0, h * 0.5, -1.34 - 0.03 * t), Vector3(Vector2(2.6, h - 0.8).length(), 0.13, 0.045), 0.008, "barnwood", 0, 0, t * rad_to_deg(atan2(h - 0.8, 2.6)))
		for i in 5:  # patchwork parapet
			r.vary([Color(0.9, 0.6, 0.45), Color(0.8, 0.8, 0.78), Color(0.45, 0.16, 0.12)][i % 3], 0.15)
			r.soft(Vector3(-1.2 + 0.6 * i, h + 0.52, -1.46), Vector3(0.62, r.rng.randf_range(0.72, 0.98), 0.03), 0.006, "tin" if i % 3 < 2 else "paint", 0, 0, r.rng.randf_range(-5, 5))
		r.vary(Color(0.7, 0.54, 0.4), 0.15)
		r.soft(Vector3(0, h + 1.0, -1.42), Vector3(3.0, 0.09, 0.09), 0.01, "barnwood")
		r.solid(Vector3(0, h + 0.55, -1.45), Vector3(3.0, 0.9, 0.08))
		r.pop()
	for i in 14:
		r.vary(Color(0.75, 0.58, 0.42), 0.18)
		r.soft(Vector3(-1.4 + 2.8 * i / 13.0, h + 0.06, 0), Vector3(0.20, 0.05, 3.0), 0.006, "barnwood")
	r.solid(Vector3(0, h, 0), Vector3(3.0, 0.2, 3.0))
	r.col = Color(0.8, 0.8, 0.78)  # a lean-to roof
	r.push(Vector3(0, h + 2.35, 0), 0, 7)
	r.quad(Vector3(-1.7, 0, 1.7), Vector3(1.7, 0, 1.7), Vector3(1.7, 0, -1.7), Vector3(-1.7, 0, -1.7), "tin", Rect2(0, 0, 3.4, 3.4))
	r.quad(Vector3(1.7, -0.02, 1.7), Vector3(-1.7, -0.02, 1.7), Vector3(-1.7, -0.02, -1.7), Vector3(1.7, -0.02, -1.7), "tin", Rect2(0, 0, 3.4, 3.4))
	r.pop()
	for c: Vector2 in [Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(1.3, 1.3), Vector2(-1.3, 1.3)]:
		r.pipe(Vector3(c.x, h + 1.0, c.y), Vector3(c.x, h + 2.35 - c.y * 0.12, c.y), 0.035, "barnwood", 6)
	for i in int(h / 0.32):
		r.pipe(Vector3(-0.25, 0.25 + i * 0.32, 1.52), Vector3(0.25, 0.25 + i * 0.32, 1.52), 0.018, "barnwood", 6)
	for s: float in [-0.27, 0.27]:
		r.pipe(Vector3(s, 0, 1.52), Vector3(s, h + 0.9, 1.52), 0.03, "barnwood", 6)
	r.plain()
	F.sandbags(r, [Vector3(-1.1, h + 0.1, -1.2), Vector3(1.1, h + 0.1, -1.2)], 2)
	r.pop()


static func _tent(r: BarMesh, p: Vector3, yaw: float, c: Color) -> void:
	r.push(p, yaw)
	r.vary(c, 0.06)
	var n := 8
	for s: float in [-1.0, 1.0]:
		for i in n:
			var z0 := lerpf(-1.4, 1.4, float(i) / n)
			var z1 := lerpf(-1.4, 1.4, float(i + 1) / n)
			var sag := func(z: float) -> float: return 0.09 * (1.0 - pow(z / 1.4, 2.0))
			for j in 4:
				var t0 := j / 4.0
				var t1 := (j + 1) / 4.0
				var f := func(t: float, z: float) -> Vector3: return Vector3(s * (1.2 * (1.0 - t) - 0.10 * sin(PI * t)), 1.5 * t - float(sag.call(z)) * t, z)
				var q := [f.call(t0, z0), f.call(t0, z1), f.call(t1, z1), f.call(t1, z0)]
				r.quad(q[0], q[1], q[2], q[3], "cloth")
				r.quad(q[1], q[0], q[3], q[2], "cloth")
	r.vary(c * 0.85, 0.05)
	for q: Array in [[Vector3(-1.2, 0, 1.4), Vector3(1.2, 0, 1.4), Vector3(0.02, 1.48, 1.4), Vector3(-0.02, 1.48, 1.4)]]:
		r.quad(q[0], q[1], q[2], q[3], "cloth")
		r.quad(q[1], q[0], q[3], q[2], "cloth")
	r.plain()
	for z: float in [-1.42, 1.42]:
		r.pipe(Vector3(0, 0, z), Vector3(0, 1.52, z), 0.02, "barnwood", 6)
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		r.pipe(Vector3(e.x * 0.7, 0.75, e.y * 1.4), Vector3(e.x * 1.75, 0.02, e.y * 1.75), 0.006, "cloth", 4)
	Seat.bedroll(r, Vector3(0.3, 0.02, 0.1), 180, Color(0.42, 0.34, 0.26))
	r.pop()
