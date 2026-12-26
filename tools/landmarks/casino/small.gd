# CasinoSmall - D-216 the little things that say people were here a minute ago: glasses with a finger of something left, bottles, coasters,
# ashtrays with butts, nut bowls, slot tickets, chips and caps on the floor, stanchions with sagging ropes, coats over chairs, framed pictures,
# tip jars. All into the merged room meshes. Depends on: CasinoRoomMesh.
extends RefCounted


static func glass(r: CasinoRoomMesh, p: Vector3, kind := 0, fill := 0.5) -> void:
	r.col = Color(0.46, 0.42, 0.38)
	if kind == 0:      # tumbler
		r.lathe(p, PackedVector2Array([Vector2(0.030, 0.0), Vector2(0.036, 0.09), Vector2(0.032, 0.09), Vector2(0.028, 0.012)]), 8, "bottles")
		r.col = Color(0.62, 0.24, 0.03)
		r.lathe(p, PackedVector2Array([Vector2(0.0305, 0.006), Vector2(0.034, 0.01 + 0.07 * fill), Vector2(0.001, 0.01 + 0.07 * fill)]), 8, "bottles")
	elif kind == 1:    # beer
		r.col = Color(0.80, 0.42, 0.05)
		r.lathe(p, PackedVector2Array([Vector2(0.032, 0.0), Vector2(0.040, 0.02 + 0.12 * fill), Vector2(0.001, 0.021 + 0.12 * fill)]), 8, "bottles")
		r.col = Color(0.92, 0.88, 0.78)
		r.lathe(p + Vector3.UP * (0.02 + 0.12 * fill), PackedVector2Array([Vector2(0.040, 0.0), Vector2(0.041, 0.012), Vector2(0.001, 0.016)]), 8, "paint")
		r.col = Color(0.46, 0.42, 0.38)
		r.lathe(p, PackedVector2Array([Vector2(0.041, 0.03 + 0.12 * fill), Vector2(0.043, 0.155), Vector2(0.039, 0.155)]), 8, "bottles")
	else:              # stemmed, with something red
		r.lathe(p, PackedVector2Array([Vector2(0.034, 0.0), Vector2(0.034, 0.004), Vector2(0.005, 0.01), Vector2(0.005, 0.09), Vector2(0.045, 0.145)]), 8, "bottles")
		r.col = Color(0.75, 0.05, 0.08)
		r.lathe(p + Vector3.UP * 0.092, PackedVector2Array([Vector2(0.008, 0.0), Vector2(0.036, 0.042), Vector2(0.001, 0.043)]), 8, "bottles")
	r.col = Color.WHITE


static func coaster(r: CasinoRoomMesh, p: Vector3, c := Color(0.55, 0.10, 0.08)) -> void:
	r.col = c
	r.lathe(p, PackedVector2Array([Vector2(0.048, 0.0), Vector2(0.048, 0.003), Vector2(0.001, 0.003)]), 10, "paint")
	r.col = Color.WHITE


static func bottle(r: CasinoRoomMesh, p: Vector3, c: Color, h := 0.29, rad := 0.037) -> void:
	r.col = c
	r.lathe(p, PackedVector2Array([Vector2(rad, 0.0), Vector2(rad, h * 0.58), Vector2(rad * 0.75, h * 0.68), Vector2(rad * 0.36, h * 0.76), Vector2(rad * 0.36, h * 0.95)]), 8, "bottles")
	r.col = Color(0.8, 0.72, 0.5) if int(h * 1000.0) % 2 == 0 else Color(0.55, 0.12, 0.08)
	r.lathe(p + Vector3.UP * h * 0.18, PackedVector2Array([Vector2(rad + 0.001, 0.0), Vector2(rad + 0.001, h * 0.28)]), 8, "paint")
	r.col = Color(0.12, 0.1, 0.08)
	r.lathe(p + Vector3.UP * h * 0.94, PackedVector2Array([Vector2(rad * 0.42, 0.0), Vector2(rad * 0.42, h * 0.06), Vector2(0.001, h * 0.06)]), 6, "paint")
	r.col = Color.WHITE


static func ashtray(r: CasinoRoomMesh, p: Vector3, rng: RandomNumberGenerator) -> void:
	r.col = Color(0.16, 0.09, 0.05)
	r.lathe(p, PackedVector2Array([Vector2(0.060, 0.0), Vector2(0.066, 0.028), Vector2(0.054, 0.028), Vector2(0.046, 0.008), Vector2(0.001, 0.008)]), 10, "black")
	for i in 4:
		var a := rng.randf() * TAU
		r.col = Color(0.85, 0.80, 0.70) if i > 1 else Color(0.75, 0.42, 0.18)
		r.tbox(p + Vector3(sin(a) * 0.026, 0.016, cos(a) * 0.026), Vector3(0.007, 0.007, 0.034), "paint", a + 0.4, 0.2)
	r.col = Color.WHITE


static func nuts(r: CasinoRoomMesh, p: Vector3, rng: RandomNumberGenerator) -> void:
	r.col = Color(0.75, 0.74, 0.70)
	r.lathe(p, PackedVector2Array([Vector2(0.035, 0.0), Vector2(0.072, 0.042), Vector2(0.066, 0.042), Vector2(0.030, 0.012)]), 10, "steel")
	for i in 14:
		var a := rng.randf() * TAU
		var q := rng.randf() * 0.052
		r.col = Color(0.55, 0.34, 0.14) * rng.randf_range(0.8, 1.15)
		r.tbox(p + Vector3(sin(a) * q, 0.036 + rng.randf() * 0.008, cos(a) * q), Vector3(0.012, 0.010, 0.018), "paint", a)
	r.col = Color.WHITE


static func floor_bits(r: CasinoRoomMesh, x: float, y: float, z: float, rad: float, n: int, rng: RandomNumberGenerator) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var q := sqrt(rng.randf()) * rad
		var p := Vector3(x + sin(a) * q, y + 0.006, z + cos(a) * q)
		var k := rng.randf()
		if k < 0.62:   # a losing ticket
			r.col = Color(0.86, 0.82, 0.72) * rng.randf_range(0.7, 1.0)
			r.tbox(p, Vector3(0.055, 0.002, 0.13), "paint", rng.randf() * TAU, rng.randf_range(-0.05, 0.05))
		elif k < 0.8:  # a dropped chip
			r.col = [Color(0.7, 0.08, 0.08), Color(0.85, 0.83, 0.78), Color(0.08, 0.4, 0.2)][i % 3]
			r.lathe(p, PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.02, 0.0035), Vector2(0.001, 0.0035)]), 8, "paint")
		else:          # a napkin
			r.col = Color(0.8, 0.78, 0.74)
			r.tbox(p + Vector3.UP * 0.006, Vector3(0.09, 0.012, 0.07), "paint", rng.randf() * TAU, 0.1, 0.12)
	r.col = Color.WHITE


# Posts at pts with a velvet rope between; lean: how far the ropes are pushed sideways (where people lean on them).
static func ropes(r: CasinoRoomMesh, k: LandmarkKit, pts: Array, y: float, lean := 0.0, solid := true) -> void:
	for p: Vector2 in pts:
		var b := Vector3(p.x, y, p.y)
		r.lathe(b, PackedVector2Array([Vector2(0.17, 0), Vector2(0.17, 0.02), Vector2(0.05, 0.05), Vector2(0.024, 0.08), Vector2(0.024, 0.92), Vector2(0.045, 0.93), Vector2(0.045, 0.96), Vector2(0.03, 0.98), Vector2(0.036, 1.01), Vector2(0.001, 1.04)]), 12, "brass")
	for i in pts.size() - 1:
		var a := Vector3(pts[i].x, y + 0.90, pts[i].y)
		var c := Vector3(pts[i + 1].x, y + 0.90, pts[i + 1].y)
		var side := (c - a).cross(Vector3.UP).normalized() * lean
		var pv := r.swag(a, c, 0.16 + 0.02 * i, 10)
		for j in pv.size():
			pv[j] += side * sin(PI * j / 10.0)
		r.tube(pv, 0.022, "velvet", 7)
		if solid and k:
			var d := c - a
			k.box(Vector3((a.x + c.x) * 0.5, y + 0.5, (a.z + c.z) * 0.5), Vector3(0.10, 1.0, d.length()), "", atan2(d.x, d.z))


# A framed picture on a wall: c = centre, n = the wall's normal, cell = [index, columns] of the posters texture, or mat quad.
static func framed(r: CasinoRoomMesh, c: Vector3, n: Vector3, w: float, h: float, mat: String, uv: Rect2) -> void:
	var x := Vector3.UP.cross(n)
	var keep := r.frame
	r.frame = keep * Transform3D(Basis(x, Vector3.UP, n), c)
	r.quad(Vector3(-w * 0.5, -h * 0.5, 0.012), Vector3(w * 0.5, -h * 0.5, 0.012), Vector3(w * 0.5, h * 0.5, 0.012), Vector3(-w * 0.5, h * 0.5, 0.012), mat, uv)
	for e: Array in [[-w * 0.5 - 0.05, -h * 0.5 - 0.05, w * 0.5 + 0.05, -h * 0.5], [-w * 0.5 - 0.05, h * 0.5, w * 0.5 + 0.05, h * 0.5 + 0.05], [-w * 0.5 - 0.05, -h * 0.5, -w * 0.5, h * 0.5], [w * 0.5, -h * 0.5, w * 0.5 + 0.05, h * 0.5]]:
		r.box(Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.045), "gold_leaf")
	r.frame = keep


# A coat hung over a chair back: p = middle of the back's top edge, yaw = the way the chair faces.
static func coat(r: CasinoRoomMesh, p: Vector3, yaw: float, c: Color) -> void:
	var keep := r.frame
	r.frame = keep * Transform3D(Basis(Vector3.UP, yaw), p)
	r.col = c
	for z: float in [-0.05, 0.05]:
		var x0 := -0.25
		for i in 6:
			var x1 := x0 + 0.5 / 6.0
			var dz0 := sin(i * 2.1) * 0.018
			var dz1 := sin((i + 1) * 2.1) * 0.018
			var L := 0.52 if z < 0.0 else 0.30
			var q := [Vector3(x0 * 1.12, -L - 0.02 * (i % 2), z * 1.6 + dz0), Vector3(x1 * 1.12, -L - 0.02 * ((i + 1) % 2), z * 1.6 + dz1), Vector3(x1, 0.02, z * 0.4), Vector3(x0, 0.02, z * 0.4)]
			if z > 0.0:
				r.quad(q[0], q[1], q[2], q[3], "cloth")
			else:
				r.quad(q[1], q[0], q[3], q[2], "cloth")
			x0 = x1
	r.tbox(Vector3(-0.27, -0.24, 0.0), Vector3(0.09, 0.44, 0.09), "cloth", 0, 0.1, 0.12)
	r.tbox(Vector3(0.27, -0.24, 0.0), Vector3(0.09, 0.44, 0.09), "cloth", 0, 0.1, -0.12)
	r.col = Color.WHITE
	r.frame = keep


static func jar(r: CasinoRoomMesh, p: Vector3, rng: RandomNumberGenerator, full := 0.6) -> void:  # a jar of caps
	r.col = Color(0.40, 0.42, 0.40)
	r.lathe(p, PackedVector2Array([Vector2(0.062, full * 0.19), Vector2(0.062, 0.17), Vector2(0.05, 0.20), Vector2(0.052, 0.215)]), 10, "bottles")
	r.col = Color(0.62, 0.40, 0.14)
	r.lathe(p, PackedVector2Array([Vector2(0.058, 0.0), Vector2(0.060, full * 0.19), Vector2(0.001, full * 0.19 + 0.012)]), 10, "brass")
	for i in 5:
		var a := rng.randf() * TAU
		r.col = [Color(0.8, 0.2, 0.12), Color(0.85, 0.7, 0.3), Color(0.3, 0.5, 0.7)][i % 3]
		r.tbox(p + Vector3(sin(a) * 0.03, full * 0.19 + 0.012, cos(a) * 0.03), Vector3(0.026, 0.006, 0.026), "brass", a, 0.3)
	r.col = Color.WHITE
