# BarStageGear - D-218 what the last band left behind: guitars, speaker cabinets (some gutted and slept in), amp heads, a drum kit, stage lamps on a truss,
# hammocks. Drawn in the frame they are pushed to (front = -z, y 0 = the floor they stand on). Depends on: BarMesh, fittings.gd.
extends RefCounted

const F := preload("res://tools/landmarks/bars/fittings.gd")


# An outline (x, y) as a slab `t` thick round z 0, faces in `mat`, edge in `edge`.
static func slab(r: BarMesh, pts: PackedVector2Array, t: float, mat: String, edge: String) -> void:
	var tri := Geometry2D.triangulate_polygon(pts)
	for s: float in [-1.0, 1.0]:
		var st := r.st(mat)
		var n := Vector3(0, 0, s)
		for i in range(0, tri.size(), 3):
			var q := []
			for j in 3:
				q.append(Vector3(pts[tri[i + j]].x, pts[tri[i + j]].y, s * t * 0.5))
			r._poly(st, q, [n, n, n], mat)
	var se := r.st(edge)
	var c := Vector2.ZERO
	for p in pts:
		c += p / pts.size()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n2 := Vector2(b.y - a.y, a.x - b.x).normalized()
		if n2.dot((a + b) * 0.5 - c) < 0.0:
			n2 = -n2
		var n := Vector3(n2.x, n2.y, 0)
		r._poly(se, [Vector3(a.x, a.y, -t * 0.5), Vector3(b.x, b.y, -t * 0.5), Vector3(b.x, b.y, t * 0.5), Vector3(a.x, a.y, t * 0.5)], [n, n, n, n], edge)


# A guitar standing on its end pin at p, leaning back by `lean` degrees, strings to -z. Body half-widths up the body give its shape.
static func guitar(r: BarMesh, p: Vector3, yaw: float, c: Color, acoustic := false, lean := 12.0, roll := 0.0) -> void:
	r.push(p, yaw, lean, roll)
	var half := [[0.0, 0.02], [0.02, 0.11], [0.08, 0.175], [0.16, 0.185], [0.23, 0.145], [0.28, 0.122], [0.34, 0.135], [0.40, 0.14], [0.45, 0.10], [0.465, 0.03]]
	var pts := PackedVector2Array()
	var sc := 1.12 if acoustic else 0.94
	for h: Array in half:
		pts.append(Vector2(float(h[1]) * sc, float(h[0]) * sc))
	for i in range(half.size() - 1, -1, -1):
		var cut := 0.045 if not acoustic and i > 6 else 0.0
		pts.append(Vector2(-(float(half[i][1]) - cut) * sc, (float(half[i][0]) - cut) * sc))
	var t := 0.10 if acoustic else 0.045
	r.col = c * 0.55
	slab(r, pts, t, "top", "top")
	r.col = c
	var inner := PackedVector2Array()
	for q in pts:
		inner.append((q - Vector2(0, 0.22 * sc)) * 0.84 + Vector2(0, 0.22 * sc))
	r.push(Vector3(0, 0, -t * 0.5 - 0.0015))
	slab(r, inner, 0.002, "top", "top")
	r.pop()
	r.tint(0.03, 0.028, 0.025)
	if acoustic:
		r.push(Vector3(0, 0.29, -t * 0.5 - 0.003), 0, -90)
		r.turned(Vector3.ZERO, [[0.052, 0.0], [0.0, 0.001]], "paint", 16)
		r.pop()
	else:
		for y: float in [0.17, 0.26]:
			r.box(Vector3(-0.045, y, -t * 0.5 - 0.012), Vector3(0.045, y + 0.035, -t * 0.5), "paint")
	r.box(Vector3(-0.04, 0.10, -t * 0.5 - 0.012), Vector3(0.04, 0.12, -t * 0.5), "paint")
	r.tint(0.34, 0.22, 0.14)
	r.soft(Vector3(0, 0.75, -t * 0.5 + 0.005), Vector3(0.048, 0.66, 0.030), 0.008, "walnut")
	r.tint(0.14, 0.09, 0.07)
	r.box(Vector3(-0.024, 0.40, -t * 0.5 - 0.016), Vector3(0.024, 1.07, -t * 0.5 - 0.010), "walnut")
	r.col = c * 0.7
	r.soft(Vector3(0, 1.15, -t * 0.5 + 0.008), Vector3(0.075, 0.17, 0.018), 0.006, "top", 0, -8)
	r.plain()
	for s: float in [-1.0, 1.0]:
		for i in 3:
			r.pipe(Vector3(s * 0.036, 1.10 + i * 0.045, -t * 0.5 + 0.01), Vector3(s * 0.062, 1.10 + i * 0.045, -t * 0.5 + 0.01), 0.006, "steel", 5)
	for i in 4:
		r.pipe(Vector3(-0.015 + i * 0.010, 0.11, -t * 0.5 - 0.020), Vector3(-0.015 + i * 0.010, 1.08, -t * 0.5 - 0.018), 0.0012, "steel", 3)
	r.pop()


# Loudspeaker cabinet: kind "grille" (cloth front), "cones" (bare), "bed" (gutted, blankets inside, boots out).
static func cab(r: BarMesh, p: Vector3, size: Vector3, yaw: float, kind := "grille", c := Color(0.10, 0.09, 0.09), solid := true) -> void:
	r.push(p, yaw)
	var h := size * 0.5
	r.vary(c, 0.12)
	var e := 0.03
	for q: Array in [[Vector3(-h.x, 0, -h.z), Vector3(-h.x + e, size.y, h.z)], [Vector3(h.x - e, 0, -h.z), Vector3(h.x, size.y, h.z)], [Vector3(-h.x, 0, -h.z), Vector3(h.x, e, h.z)], [Vector3(-h.x, size.y - e, -h.z), Vector3(h.x, size.y, h.z)], [Vector3(-h.x, 0, h.z - e), Vector3(h.x, size.y, h.z)]]:
		r.box(q[0], q[1], "leather")
	r.plain()
	for x: float in [-1.0, 1.0]:  # corners
		for y: float in [0.0, size.y]:
			r.soft(Vector3(x * (h.x - 0.02), clampf(y, 0.02, size.y - 0.02), -h.z + 0.015), Vector3(0.05, 0.05, 0.04), 0.012, "steel")
	if kind == "bed":
		r.tint(0.05, 0.04, 0.04)
		r.box(Vector3(-h.x + e, e, h.z - e - 0.01), Vector3(h.x - e, size.y - e, h.z - e), "paint")
		r.vary(Color(0.55, 0.48, 0.36), 0.1)
		r.soft(Vector3(0, e + 0.07, 0.0), Vector3(size.x - 0.1, 0.13, size.z - 0.12), 0.05, "cloth")
		r.vary([Color(0.45, 0.13, 0.10), Color(0.18, 0.24, 0.36), Color(0.44, 0.36, 0.18)][r.rng.randi() % 3], 0.1)
		r.soft(Vector3(0.12, e + 0.20, -0.02), Vector3(size.x * 0.62, 0.16, size.z - 0.10), 0.07, "cloth", 4, 0, -3)
		r.tint(0.70, 0.66, 0.56)
		r.soft(Vector3(-h.x + 0.28, e + 0.20, 0.02), Vector3(0.30, 0.14, 0.42), 0.06, "cloth", 8)
		r.plain()
	else:
		r.box(Vector3(-h.x + e, e, -h.z + 0.04), Vector3(h.x - e, size.y - e, -h.z + 0.055), "grille")
		if kind == "cones":
			var rad := minf(size.x, size.y) * 0.21
			for x: float in [-0.25, 0.25]:
				for y: float in [0.27, 0.73]:
					r.push(Vector3(x * size.x, y * size.y, -h.z + 0.04), 0, -90)
					r.turned(Vector3.ZERO, [[rad * 1.12, 0.0], [rad * 1.12, 0.015], [rad, 0.018], [rad * 0.92, 0.006], [rad * 0.35, -0.035], [rad * 0.33, -0.02], [0.0, 0.0]], "rubber", 18)
					r.pop()
		else:
			r.tint(0.7, 0.66, 0.56)
			r.box(Vector3(-h.x + e, e + 0.02, -h.z + 0.036), Vector3(h.x - e, e + 0.03, -h.z + 0.041), "paint")
			r.box(Vector3(-h.x + e, size.y - e - 0.03, -h.z + 0.036), Vector3(h.x - e, size.y - e - 0.02, -h.z + 0.041), "paint")
			r.plain()
	if solid:
		r.solid(Vector3(0, h.y, 0), size)
	r.pop()


static func head(r: BarMesh, p: Vector3, yaw: float, c := Color(0.10, 0.09, 0.09), on := true) -> void:
	r.push(p, yaw)
	r.col = c
	r.soft(Vector3(0, 0.13, 0), Vector3(0.66, 0.26, 0.26), 0.015, "leather")
	r.tint(0.75, 0.62, 0.36)
	r.box(Vector3(-0.29, 0.05, -0.136), Vector3(0.29, 0.12, -0.128), "brass")
	r.plain()
	for i in 7:
		r.push(Vector3(-0.23 + i * 0.065, 0.085, -0.136), 0, -90)
		r.turned(Vector3.ZERO, [[0.016, 0.0], [0.013, 0.018], [0.0, 0.019]], "black", 8)
		r.pop()
	if on:
		r.bulbs(PackedVector3Array([Vector3(0.25, 0.085, -0.142)]), 0.012, 2.0, Color(1.0, 0.12, 0.05))
	r.pop()


static func drum(r: BarMesh, p: Vector3, rad: float, h: float, c: Color, pitch := 0.0, yaw := 0.0) -> void:
	r.push(p, yaw, pitch)
	r.vary(c, 0.05)
	r.turned(Vector3.ZERO, [[rad, 0.0], [rad, h]], "top", 24)
	r.plain()
	for y: float in [0.0, h - 0.025]:
		r.turned(Vector3(0, y, 0), [[rad, 0.0], [rad + 0.014, 0.0], [rad + 0.014, 0.025], [rad, 0.025]], "steel", 24)
	r.vary(Color(0.80, 0.76, 0.66), 0.05)
	r.turned(Vector3(0, h - 0.008, 0), [[rad, 0.0], [0.0, 0.002]], "paint", 22)
	r.turned(Vector3(0, 0.008, 0), [[0.001, 0.0], [rad, 0.0]], "paint", 22)
	r.plain()
	for i in 6:
		var a := TAU * i / 6.0
		r.pipe(Vector3(cos(a) * (rad + 0.008), 0.02, sin(a) * (rad + 0.008)), Vector3(cos(a) * (rad + 0.008), h - 0.02, sin(a) * (rad + 0.008)), 0.006, "steel", 5)
	r.pop()


static func cymbal(r: BarMesh, p: Vector3, h: float, rad: float, tilt := 8.0) -> void:
	r.pipe(p, p + Vector3.UP * h, 0.010, "steel", 6)
	for i in 3:
		var a := TAU * i / 3.0
		r.pipe(p + Vector3.UP * 0.28, p + Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24), 0.008, "steel", 5)
	r.push(p + Vector3.UP * h, r.rng.randf() * 360, tilt)
	r.turned(Vector3.ZERO, [[rad, -0.012], [rad * 0.25, 0.012], [rad * 0.16, 0.035], [0.0, 0.040]], "brass", 24)
	r.turned(Vector3(0, -0.004, 0), [[0.0, 0.030], [rad * 0.25, 0.008], [rad, -0.012]], "brass", 24)
	r.pop()


static func kit(r: BarMesh, p: Vector3, yaw: float, c: Color) -> void:
	r.push(p, yaw)
	drum(r, Vector3(0, 0.30, 0.24), 0.29, 0.46, c, -90)
	r.tint(0.10, 0.09, 0.08)
	r.push(Vector3(0, 0.30, -0.226), 0, -90)
	r.turned(Vector3.ZERO, [[0.20, 0.0], [0.0, 0.001]], "paint", 20)
	r.pop()
	r.plain()
	r.put_sign("Kick", {"text": "MILO", "style": "western", "size": 10, "mount": "painted", "color": [0.86, 0.64, 0.24], "visible_m": 20.0}, Vector3(0, 0.30, -0.232), 180)
	drum(r, Vector3(-0.20, 0.68, 0.02), 0.15, 0.20, c, -14)
	drum(r, Vector3(0.20, 0.68, 0.02), 0.16, 0.22, c, -14)
	drum(r, Vector3(-0.62, 0.0, 0.55), 0.20, 0.40, c, 0)
	drum(r, Vector3(0.52, 0.52, 0.50), 0.18, 0.13, Color(0.7, 0.68, 0.62), 0)
	for i in 3:
		var a := TAU * i / 3.0
		r.pipe(Vector3(0.52, 0.52, 0.50), Vector3(0.52 + cos(a) * 0.2, 0, 0.50 + sin(a) * 0.2), 0.009, "steel", 5)
	cymbal(r, Vector3(-0.72, 0, 0.02), 1.12, 0.24)
	cymbal(r, Vector3(0.70, 0, -0.02), 1.22, 0.26, -12)
	cymbal(r, Vector3(0.86, 0, 0.52), 0.86, 0.18, 0)
	r.solid(Vector3(0, 0.4, 0.2), Vector3(1.4, 0.8, 0.9))
	r.pop()


# Lighting truss a -> b with par cans every step, colours in turn.
static func truss(r: BarMesh, a: Vector3, b: Vector3, colors: Array, aim := 38.0) -> void:
	var d := b - a
	var L := d.length()
	r.push(a, rad_to_deg(atan2(d.x, d.z)))
	for o: Vector2 in [Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0, 0.2)]:
		r.pipe(Vector3(o.x, o.y, 0), Vector3(o.x, o.y, L), 0.018, "steel", 6)
	var n := roundi(L / 0.4)
	for i in n:
		var z0 := L * i / n
		var z1 := L * (i + 1) / n
		r.pipe(Vector3(-0.12, 0, z0), Vector3(0.0, 0.2, z1), 0.008, "steel", 4)
		r.pipe(Vector3(0.12, 0, z0), Vector3(0.0, 0.2, z1), 0.008, "steel", 4)
		r.pipe(Vector3(-0.12, 0, z0), Vector3(0.12, 0, z1), 0.008, "steel", 4)
	r.pop()
	for i in colors.size():
		var p := a.lerp(b, (i + 0.5) / colors.size())
		r.pipe(p, p - Vector3.UP * 0.14, 0.012, "iron", 5)
		r.push(p - Vector3.UP * 0.24, 0, aim)  # tips the lamp towards +z, the stage
		r.turned(Vector3.ZERO, [[0.10, -0.16], [0.095, 0.05], [0.05, 0.14], [0.0, 0.15]], "iron", 12)
		r.col = colors[i]
		r.uv2 = Vector2(1 if i == 2 else 0, i)
		r.turned(Vector3(0, -0.13, 0), [[0.001, 0.0], [0.09, 0.0]], "neon", 12)
		r.plain()
		r.pop()


# A hammock between two points, sagging, with somebody's blanket in it.
static func hammock(r: BarMesh, a: Vector3, b: Vector3, c: Color) -> void:
	var d := (b - a).normalized()
	var side := Vector3(d.z, 0, -d.x)
	var n := 12
	r.vary(c, 0.08)
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		for j in 6:
			var u0 := -1.0 + j / 3.0
			var u1 := -1.0 + (j + 1) / 3.0
			var f := func(t: float, u: float) -> Vector3:
				var w := 0.42 * sin(PI * clampf(t * 1.1 - 0.05, 0.0, 1.0)) + 0.03
				return a.lerp(b, t) - Vector3.UP * (0.62 * 4.0 * t * (1.0 - t) - 0.20 * u * u * sin(PI * t)) + side * u * w
			var q := [f.call(t0, u0), f.call(t0, u1), f.call(t1, u1), f.call(t1, u0)]
			r.quad(q[0], q[1], q[2], q[3], "cloth")
			r.quad(q[1], q[0], q[3], q[2], "cloth")
	r.plain()
