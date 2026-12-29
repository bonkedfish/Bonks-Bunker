# PlaceDuster - D-227 a crop duster that came down in the middle of a soccer pitch: low wing, high cockpit in its cage, hopper in front of the pilot, spray booms, nose dug in,
# left wing torn off and lying beside it, propeller bent. Pieces "duster" (the hull with the right wing), "duster_wing" (the left one), "duster_bits". The nose points to -z.
# Depends on: PlaceMesh, lincolnway/park_pen.gd.
extends RefCounted

const P := preload("res://tools/landmarks/lincolnway/park_pen.gd")
const YELLOW := Color(0.60, 0.46, 0.12)
const WHITE := Color(0.62, 0.60, 0.53)
const DARK := Color(0.12, 0.12, 0.13)


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"duster": _hull(r, o)
		"duster_wing": _torn_wing(r)
		"duster_bits": _bits(r)
		_: return false
	r.plain()
	return true


# A body through rings [z, half width, half height, middle y, square (0 round .. 1 boxy)].
static func _body(r: PlaceMesh, rings: Array, mat := "paint", n := 16) -> void:
	var pt := []
	for q: Array in rings:
		var row := []
		var e := lerpf(1.0, 0.55, float(q[4]) if q.size() > 4 else 0.0)
		for i in n + 1:
			var a := TAU * i / n
			var c := cos(a)
			var s := sin(a)
			row.append(Vector3(signf(c) * pow(absf(c), e) * float(q[1]), float(q[3]) + signf(s) * pow(absf(s), e) * float(q[2]), q[0]))
		pt.append(row)
	var st := r.st(mat)
	var nm := func(j: int, i: int) -> Vector3:
		var u: Vector3 = pt[j][(i + 1) % n] - pt[j][(i - 1 + n) % n]
		var v: Vector3 = pt[mini(j + 1, pt.size() - 1)][i] - pt[maxi(j - 1, 0)][i]
		var m := v.cross(u).normalized()
		return m if m.dot(pt[j][i] - Vector3(0, float(rings[j][3]), float(rings[j][0]))) > 0.0 else -m
	for j in pt.size() - 1:
		for i in n:
			for e: Array in [[j, i], [j + 1, i + 1], [j, i + 1], [j, i], [j + 1, i], [j + 1, i + 1]]:
				r.vert(st, pt[e[0]][e[1]], nm.call(e[0], int(e[1]) % n), Vector2(float(e[1]) * 0.2, float(rings[e[0]][0])))
			r.tris += 2


# A wing from the root (x 0) to the tip (x l): profile thick t, chord c0 -> c1 along z, rising by dih.
static func _wing(r: PlaceMesh, l: float, c0: float, c1: float, t: float, dih: float, col: Color, tip: Color, torn := false) -> void:
	var prof := [[0.0, 0.0], [0.05, 0.55], [0.2, 1.0], [0.45, 0.85], [1.0, 0.04], [0.45, -0.35], [0.12, -0.45], [0.0, 0.0]]
	var n := 8
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		r.vary(tip if i >= n - 1 or i == 4 else col, 0.05)
		for j in prof.size() - 1:
			var f := func(u: float, q: Array) -> Vector3:
				var c := lerpf(c0, c1, u)
				var jag := 0.0
				if torn and u < 0.01:
					jag = 0.35 * sin(float(q[0]) * 17.0)
				return Vector3(l * u + jag, dih * u + float(q[1]) * t * lerpf(1.0, 0.7, u), -c * 0.35 + c * float(q[0]))
			var a: Vector3 = f.call(u0, prof[j])
			var b: Vector3 = f.call(u1, prof[j])
			var c: Vector3 = f.call(u1, prof[j + 1])
			var d: Vector3 = f.call(u0, prof[j + 1])
			r.quad(a, d, c, b, "paint")
	r.vary(tip, 0.04)
	r.soft(Vector3(l + 0.02, dih + t * 0.2, c1 * 0.12), Vector3(0.10, t * 0.7, c1 * 0.9), 0.03, "paint")
	# the boom under it
	r.vary(P.RUST, 0.1)
	r.pipe(Vector3(0.7, dih * 0.1 - 0.30, c0 * 0.62), Vector3(l * 0.86, dih * 0.86 - 0.30, c0 * 0.55), 0.022, "paint", 6)
	for i in 12:
		var x := lerpf(0.8, l * 0.85, i / 11.0)
		r.tint(0.10)
		r.pipe(Vector3(x, dih * x / l - 0.30, c0 * 0.60), Vector3(x, dih * x / l - 0.40, c0 * 0.62), 0.012, "rubber", 5)
	for x: float in [l * 0.25, l * 0.6]:
		r.vary(DARK, 0.1)
		r.pipe(Vector3(x, dih * x / l - 0.02, c0 * 0.45), Vector3(x, dih * x / l - 0.30, c0 * 0.60), 0.014, "iron", 5)


static func _hull(r: PlaceMesh, o: Dictionary) -> void:
	r.push(Vector3(0, float(o.get("sink", 0.30)), 0), 0, float(o.get("nose", -14.0)), float(o.get("roll", 7.0)))
	# nose, hopper, tail cone: yellow with a white belly line
	r.vary(YELLOW, 0.02)
	_body(r, [[-3.2, 0.52, 0.52, 0.55], [-3.0, 0.62, 0.62, 0.55], [-2.2, 0.62, 0.66, 0.58, 0.2], [-1.2, 0.60, 0.78, 0.66, 0.5], [-0.3, 0.58, 0.84, 0.72, 0.6]])
	_body(r, [[-0.3, 0.58, 0.84, 0.72, 0.6], [0.9, 0.54, 0.80, 0.72, 0.6], [2.2, 0.42, 0.56, 0.62, 0.5], [3.8, 0.26, 0.34, 0.62, 0.4], [5.2, 0.11, 0.18, 0.66, 0.2], [5.4, 0.02, 0.05, 0.68]])
	r.vary(WHITE, 0.03)
	for s: float in [-1.0, 1.0]:  # stripe and number
		for q: Array in [[-1.9, 0.632, 1.6, 0.548, 0.62], [1.6, 0.548, 4.0, 0.268, 0.62]]:
			var p := [Vector3(s * float(q[1]), 0.50, q[0]), Vector3(s * float(q[3]), 0.55, q[2]), Vector3(s * float(q[3]), 0.72, q[2]), Vector3(s * float(q[1]), 0.72, q[0])]
			if s > 0.0:
				p = [p[1], p[0], p[3], p[2]]
			r.quad(p[0], p[1], p[2], p[3], "paint")
		r.word("ACRE AIR", "oswald", 0.26, Vector3(s * 0.640, 1.02, -0.55), s * 90, Color(0.13, 0.12, 0.11), -1.0, 0.012)
	# engine: open ring, cylinders behind, exhaust, prop hub
	r.tint(0.10)
	r.push(Vector3(0, 0.55, -3.22), 0, -90)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.50, 0.0], [0.52, 0.03]], "iron", 18)
	r.vary(Color(0.32, 0.31, 0.30), 0.1)
	for i in 9:
		var a := TAU * i / 9.0
		r.soft(Vector3(cos(a) * 0.33, 0.07, sin(a) * 0.33), Vector3(0.17, 0.16, 0.17), 0.03, "steel", -rad_to_deg(a))
	r.turned(Vector3.ZERO, [[0.16, 0.0], [0.15, 0.20], [0.08, 0.34], [0.0, 0.36]], "steel", 12)
	for i in 3:  # blades: two curled back, one in the ground
		r.push(Vector3(0, 0.22, 0), 120.0 * i + 25.0)
		var bend: float = [1.1, 0.5, 1.35][i]
		var at := Vector3(0.10, 0, 0)
		var ang := 0.0
		for q in 5:
			r.vary(DARK if q < 4 else Color(0.55, 0.42, 0.10), 0.06)
			var nx := at + Vector3(cos(ang), -sin(ang), 0) * 0.26
			r.push((at + nx) * 0.5, 0, 0, -rad_to_deg(ang))
			r.soft(Vector3.ZERO, Vector3(0.28, 0.035, 0.18 - 0.015 * q), 0.012, "paint")
			r.pop()
			at = nx
			ang += bend * 0.26
		r.pop()
	r.pop()
	r.vary(P.RUST, 0.1)
	r.pipe(Vector3(0.55, 0.30, -2.6), Vector3(0.70, 0.18, -1.5), 0.07, "rust", 9)
	# cockpit: a cage with glass, high behind the hopper
	r.tint(0.20)
	r.soft(Vector3(0, 1.62, 0.05), Vector3(0.62, 0.10, 0.9), 0.02, "paint")
	for q: Array in [[-0.32, -0.35], [0.32, -0.35], [-0.34, 0.62], [0.34, 0.62]]:
		r.vary(DARK, 0.1)
		r.pipe(Vector3(q[0], 1.42, q[1]), Vector3(float(q[0]) * 0.8, 2.14, float(q[1]) * 0.7 + 0.05), 0.028, "iron", 6)
	r.vary(YELLOW, 0.05)
	r.soft(Vector3(0, 2.17, 0.12), Vector3(0.62, 0.07, 0.78), 0.03, "paint")
	r.plain()
	for q: Array in [[Vector3(0.31, 1.46, -0.33), Vector3(-0.31, 1.46, -0.33), Vector3(-0.25, 2.12, -0.19), Vector3(0.25, 2.12, -0.19)], [Vector3(-0.33, 1.46, -0.33), Vector3(-0.35, 1.46, 0.6), Vector3(-0.28, 2.12, 0.46), Vector3(-0.26, 2.12, -0.19)]]:
		r.quad(q[0], q[1], q[2], q[3], "glass")
		r.quad(q[1], q[0], q[3], q[2], "glass")
	r.vary(Color(0.24, 0.18, 0.13), 0.1)
	r.soft(Vector3(0, 1.62, 0.38), Vector3(0.44, 0.60, 0.12), 0.04, "vinyl", 0, 8)
	r.vary(YELLOW, 0.04)
	_body(r, [[0.62, 0.34, 0.36, 1.45, 0.4], [1.6, 0.22, 0.26, 1.22, 0.3], [2.8, 0.06, 0.08, 0.98]])
	# hopper lid sprung open: what it carried has run out
	r.vary(Color(0.45, 0.44, 0.40), 0.05)
	r.bx(Vector3(0, 1.62, -1.05), Vector3(0.62, 0.05, 0.70), "alum", 0, 38)
	r.tint(0.05)
	r.bx(Vector3(0, 1.48, -0.95), Vector3(0.52, 0.06, 0.62), "paint")
	# right wing, wheel
	r.push(Vector3(0.45, 0.10, -0.7))
	_wing(r, 5.9, 2.0, 1.5, 0.22, 0.45, YELLOW, WHITE)
	r.pop()
	r.vary(DARK, 0.1)
	r.pipe(Vector3(0.55, 0.05, -1.2), Vector3(1.15, -0.62, -1.3), 0.06, "iron", 7)
	P.tyre(r, Vector3(1.25, -0.62, -1.3), 0.36, 90, true)
	# tail
	for s: float in [-1.0, 1.0]:
		r.push(Vector3(s * 0.10, 0.72, 4.55), 0, 0, 0)
		var f := [Vector3(0, 0, -0.55), Vector3(s * 1.95, 0.05, -0.20), Vector3(s * 1.95, 0.05, 0.55), Vector3(0, 0, 0.75)]
		r.vary(YELLOW, 0.04)
		r.face(f if s < 0.0 else [f[3], f[2], f[1], f[0]], "paint", true)
		var g := []
		for v: Vector3 in f:
			g.append(v + Vector3.UP * 0.055)
		r.face(g if s < 0.0 else [g[3], g[2], g[1], g[0]], "paint", true)
		r.pop()
	for s: float in [-0.035, 0.035]:
		var f := [Vector3(s, 0.75, 3.7), Vector3(s, 0.80, 5.45), Vector3(s, 2.12, 5.60), Vector3(s, 2.10, 4.85)]
		r.vary(YELLOW, 0.03)
		r.face(f if s < 0.0 else [f[3], f[2], f[1], f[0]], "paint", true)
	r.word("27", "bebas", 0.55, Vector3(0.05, 1.55, 5.12), 90, Color(0.13, 0.12, 0.11), -1.0, 0.012)
	r.word("27", "bebas", 0.55, Vector3(-0.05, 1.55, 5.12), -90, Color(0.13, 0.12, 0.11), -1.0, 0.012)
	# torn root of the left wing
	for i in 5:
		r.vary(Color(0.50, 0.49, 0.45), 0.15)
		r.bx(Vector3(-0.68 - 0.12 * (i % 3), 0.14 + 0.03 * i, -1.2 + i * 0.36), Vector3(0.40, 0.03, 0.30), "alum", 14.0 * (i - 2), 0, 22.0 * (i - 2) * 0.5)
	for s: float in [-1.0, 1.0]:
		r.mark(Vector3(s * 0.66, 0.62, -2.1), Vector3(s, 0, 0), 1.7, 1.1, 5)
		r.mark(Vector3(s * 0.66, 0.35, -1.2), Vector3(s, 0, 0), 2.0, 0.9, 14)
		r.mark(Vector3(s * 0.63, 0.95, 0.4), Vector3(s, 0, 0), 1.0, 0.7, 3)
		r.mark(Vector3(s * 0.625, 1.22, -0.2), Vector3(s, 0, 0), 0.8, 0.8, 1)
	r.mark(Vector3(0.61, 1.1, 0.5), Vector3(1, 0, 0), 0.5, 0.5, 4)
	r.vary(Color(0.27, 0.20, 0.14), 0.05)
	for i in 14:  # clods on the nose and the wing
		r.bx(Vector3(r.rng.randf_range(-1.0, 1.4), r.rng.randf_range(0.05, 0.35), r.rng.randf_range(-3.9, -2.9)), Vector3(0.35, 0.22, 0.30) * r.rng.randf_range(0.5, 1.2), "soil", r.rng.randf() * 360, 20, 30)
	r.pop()
	for q: Array in [[0.0, 0.9, -1.4, 1.35, 1.9, 4.2], [0.0, 1.0, 2.6, 0.9, 1.3, 4.6], [3.4, 0.75, -0.6, 5.8, 0.4, 2.0]]:
		r.solid(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))


static func _torn_wing(r: PlaceMesh) -> void:
	r.push(Vector3(0, 0.06, 0), 6, 0, -2.5)
	_wing(r, 5.8, 2.0, 1.5, 0.22, 0.30, YELLOW, WHITE, true)
	for i in 4:
		r.vary(Color(0.50, 0.49, 0.45), 0.15)
		r.bx(Vector3(-0.1 - 0.1 * i, 0.03 * i, -0.4 + i * 0.32), Vector3(0.5, 0.03, 0.26), "alum", 18.0 * (i - 1), 0, 12.0 * i)
	r.pop()
	r.solid(Vector3(2.9, 0.22, 0.3), Vector3(5.8, 0.5, 1.9))


static func _bits(r: PlaceMesh) -> void:
	for q: Array in [[0.0, 0.0, 0.7, 0.4], [1.8, -1.2, 0.5, 0.5], [-1.4, -2.6, 0.9, 0.3], [0.9, 2.4, 0.4, 0.4], [-2.4, 1.0, 0.6, 0.35]]:
		r.vary(YELLOW if r.rng.randf() < 0.5 else Color(0.50, 0.49, 0.45), 0.12)
		r.bx(Vector3(q[0], 0.06, q[1]), Vector3(q[2], 0.02, q[3]), "alum", r.rng.randf() * 360, r.rng.randf_range(-14, 14), r.rng.randf_range(-14, 14))
	P.tyre(r, Vector3(-0.8, 0.12, 1.4), 0.36, 20, false, 8)
