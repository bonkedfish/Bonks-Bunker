# Bomber - D-224 C: the aeroplane that dropped the bombs and did not get away: its tail stands on the crater's southern rim (seen from the interstate), the
# middle of the hull lies at the bottom and can be walked through, one wing leans against the wall, engines and the nose lie about. An invented swept-wing
# bomber, no real type, no markings but a number. Each part: +z = forward, built round the frame's origin. Tool time only. Depends on: crater_mesh.gd.
extends RefCounted

const M := "metal"
const SKIN := Color(0.33, 0.345, 0.345)
const BELLY := Color(0.62, 0.62, 0.59)
const INSIDE := Color(0.36, 0.38, 0.24)
const SOOT := Color(0.07, 0.066, 0.062)
const R := 2.05


# Hull between z0 and z1, n ribs; torn ends: teeth of skin of different length. radius(z) -> [rx, ry, y].
static func _hull(k: RefCounted, z0: float, z1: float, shape: Callable, torn0: bool, torn1: bool, holes := Callable()) -> void:
	var rng: RandomNumberGenerator = k.rng
	var m := 28
	var n := maxi(3, ceili((z1 - z0) / 0.85))
	var rows := []
	var rows_in := []
	var jag0 := []
	var jag1 := []
	for j in m:
		jag0.append(rng.randf_range(-0.9, 0.35) if torn0 else 0.0)
		jag1.append(rng.randf_range(-0.35, 0.9) if torn1 else 0.0)
	for i in n + 1:
		var z := lerpf(z0, z1, float(i) / n)
		var s: Array = shape.call(z)
		var ring_ := PackedVector3Array()
		var inner := PackedVector3Array()
		for j in m:
			var a := -TAU * j / m
			var zz: float = z + (jag0[j] if i == 0 else 0.0) + (jag1[j] if i == n else 0.0)
			var bend := 1.0 + (0.09 * sin(j * 2.7) if (i == 0 and torn0) or (i == n and torn1) else 0.0)
			ring_.append(Vector3(cos(a) * float(s[0]) * bend, float(s[2]) + sin(a) * float(s[1]) * bend, zz))
			inner.append(Vector3(cos(a) * (float(s[0]) - 0.05) * bend, float(s[2]) + sin(a) * (float(s[1]) - 0.05) * bend, zz))
		rows.append(ring_)
		rows_in.append(inner)
	k.col = SKIN
	k.loft(rows, M, true, false, func(i: int, j: int) -> bool: return (j >= 4 and j <= 10) or (holes.is_valid() and holes.call(i, j)))
	k.col = BELLY.lerp(SOOT, 0.35)
	k.loft(rows, M, true, false, func(i: int, j: int) -> bool: return j < 4 or j > 10 or (holes.is_valid() and holes.call(i, j)))
	k.col = INSIDE
	rows_in.reverse()
	var last := n - 1
	k.loft(rows_in, M, true, false, func(i: int, j: int) -> bool: return holes.is_valid() and holes.call(last - i, j))
	k.col = INSIDE.darkened(0.25)
	for i in range(0, n + 1, 1):   # ribs
		var z := lerpf(z0, z1, float(i) / n)
		var s: Array = shape.call(z)
		var p := PackedVector3Array()
		for j in 21:
			var a := TAU * j / 20.0
			p.append(Vector3(cos(a) * (float(s[0]) - 0.1), float(s[2]) + sin(a) * (float(s[1]) - 0.1), z))
		k.tube(p, 0.045, M, 4)
	for j in 10:   # stringers, a few of them stick out of the torn ends
		var a := TAU * (j + 0.5) / 10.0
		var p := PackedVector3Array()
		for i in 5:
			var z := lerpf(z0 - (rng.randf_range(0.1, 1.3) if torn0 else 0.0), z1 + (rng.randf_range(0.1, 1.3) if torn1 else 0.0), i / 4.0)
			var s: Array = shape.call(clampf(z, z0, z1))
			var off := 0.0 if z >= z0 and z <= z1 else rng.randf_range(-0.35, 0.35)
			p.append(Vector3(cos(a) * (float(s[0]) - 0.08) + off, float(s[2]) + sin(a) * (float(s[1]) - 0.08) + off, z))
		k.tube(p, 0.03, M, 4)


# A wing or fin: root and tip chord lines [leading, trailing] and thickness; jag = teeth at the outer end.
static func _blade(k: RefCounted, root: Array, tip: Array, up: Vector3, t0: float, t1: float, col: Color, jag := 0.0, steps := 6) -> void:
	var rng: RandomNumberGenerator = k.rng
	var prof := [[0.0, 0.0], [0.05, 0.5], [0.2, 0.95], [0.45, 1.0], [0.75, 0.5], [1.0, 0.03], [0.75, -0.5], [0.45, -1.0], [0.2, -0.95], [0.05, -0.5]]
	var rows := []
	for i in steps + 1:
		var f := float(i) / steps
		var a: Vector3 = (root[0] as Vector3).lerp(tip[0], f)
		var b: Vector3 = (root[1] as Vector3).lerp(tip[1], f)
		var th := lerpf(t0, t1, f) * 0.5
		var out: Vector3 = ((tip[0] as Vector3) - (root[0] as Vector3)).normalized()
		var row := PackedVector3Array()
		for q: Array in prof:
			row.append(a.lerp(b, q[0]) + up * (float(q[1]) * th) + (out * rng.randf_range(-jag, jag * 0.4) if i == steps else Vector3.ZERO))
		rows.append(row)
	k.col = col
	k.loft(rows, M, true, true)
	if jag <= 0.0:
		k.cap(rows[-1], M)
		k.cap(rows[-1], M, true)
	else:   # broken spars
		k.col = INSIDE
		for q: float in [0.25, 0.5, 0.7]:
			var p: Vector3 = (tip[0] as Vector3).lerp(tip[1], q)
			var d: Vector3 = ((tip[0] as Vector3) - (root[0] as Vector3)).normalized()
			k.bar(p - d * 1.5, p + d * rng.randf_range(0.3, 1.4) + up * rng.randf_range(-0.3, 0.3), 0.06, t1 * 0.6, M)


# The tail: 11 m of hull running out into the tail cone, the fin 8.6 m high, one tailplane whole, the other a stump. Origin = the torn front end's middle.
static func tail(k: RefCounted) -> void:
	var L := 11.5
	var shape := func(z: float) -> Array:
		var f := clampf(-z / L, 0.0, 1.0)
		return [lerpf(R, 0.55, pow(f, 1.25)), lerpf(R, 0.75, pow(f, 1.25)), lerpf(0.0, 1.0, f)]
	_hull(k, -L, 0.0, shape, false, true, func(i: int, j: int) -> bool: return i in [6, 7] and j in [24, 25, 26])
	k.col = Color(0.12, 0.125, 0.125)
	k.cap(k.oval(Vector3(0, 1.0, -L), 0.55, 0.75, 16), M, true)
	for x: float in [-0.18, 0.18]:   # the tail gun, two pipes
		k.tube(PackedVector3Array([Vector3(x, 0.95, -L), Vector3(x, 0.93, -L - 1.1)]), 0.045, M, 7)
	_blade(k, [Vector3(0, 1.7, -4.3), Vector3(0, 1.55, -10.9)], [Vector3(0, 10.4, -8.6), Vector3(0, 10.4, -12.0)], Vector3.RIGHT, 0.52, 0.2, SKIN.lightened(0.04), 0.0, 8)
	k.col = SOOT
	k.bar(Vector3(0, 2.2, -9.9), Vector3(0, 10.0, -11.25), 0.3, 0.03, M)       # rudder's gap
	_blade(k, [Vector3(0.5, 1.15, -7.0), Vector3(0.5, 1.15, -11.0)], [Vector3(7.8, 1.5, -10.0), Vector3(7.8, 1.5, -11.9)], Vector3.UP, 0.42, 0.16, SKIN)
	_blade(k, [Vector3(-0.5, 1.15, -7.0), Vector3(-0.5, 1.15, -11.0)], [Vector3(-3.2, 1.0, -8.2), Vector3(-3.0, 0.8, -11.3)], Vector3.UP, 0.42, 0.3, SKIN, 0.7)


# The middle of the hull with the open bomb bay: 13 m, lying nearly level; you walk in at one end and out at the other (a floor inside, hoists, one bomb left).
static func bay(k: RefCounted) -> void:
	var L := 13.0
	var shape := func(_z: float) -> Array: return [R, R, 0.0]
	_hull(k, -L * 0.5, L * 0.5, shape, true, true, func(i: int, j: int) -> bool:
		return (i in [4, 5, 6, 7] and j in [23, 24, 25, 26]) or (i in [10, 11] and j in [0, 1, 27]) or (i in [2] and j in [15, 16]))
	k.col = INSIDE.darkened(0.1)
	k.box(Vector3(-1.35, -1.42, -L * 0.5 + 0.2), Vector3(1.35, -1.34, L * 0.5 - 0.3), M)
	for x: float in [-1.05, 1.05]:
		for z: float in [-4.6, -2.3, 0.0, 2.3, 4.6]:
			k.bar(Vector3(x, -1.34, z), Vector3(x * 0.95, 1.55, z), 0.09, 0.07, M)
	for x: float in [-0.95, 0.95]:
		k.bar(Vector3(x, 1.5, -4.8), Vector3(x, 1.5, 4.8), 0.1, 0.12, M)
	k.col = SOOT.lightened(0.05)
	for z: float in [-4.6, -2.3, 0.0, 2.3, 4.6]:
		k.bar(Vector3(-0.95, 1.52, z), Vector3(0.95, 1.52, z), 0.1, 0.1, M)
		k.tube(PackedVector3Array([Vector3(0.1, 1.5, z), Vector3(0.14, 1.1, z), Vector3(0.05, 0.95, z + 0.1)]), 0.016, M, 4)
	# wing roots
	for s: float in [-1.0, 1.0]:
		_blade(k, [Vector3(s * 1.7, 0.9, 3.2), Vector3(s * 1.7, 0.9, -2.8)], [Vector3(s * (4.4 if s < 0.0 else 3.2), 1.0, 1.7), Vector3(s * (4.0 if s < 0.0 else 3.0), 0.9, -3.4)], Vector3.UP, 0.95, 0.75, SKIN, 0.8, 4)
	# solid: floor, two sides, roof
	k.solid_box(Vector3(-1.4, -1.95, -L * 0.5), Vector3(1.4, -1.34, L * 0.5))
	for s: float in [-1.0, 1.0]:
		k.solid(Transform3D(Basis(Vector3.BACK, s * 0.0), Vector3(s * 1.95, 0.0, -2.9)), Vector3(0.18, 2.4, 7.0))
		k.solid(Transform3D(Basis(Vector3.BACK, s * 0.0), Vector3(s * 1.95, 0.0, 4.4)), Vector3(0.18, 2.4, 3.6))
		k.solid(Transform3D(Basis(Vector3.BACK, s * 0.75), Vector3(s * 1.35, -1.5, 0.0)), Vector3(1.3, 0.14, L))
		k.solid(Transform3D(Basis(Vector3.BACK, -s * 0.75), Vector3(s * 1.4, 1.5, 0.0)), Vector3(1.4, 0.14, L))


# One bomb that never fell, on a cradle: finned, 3.2 m. Origin = its middle.
static func bomb(k: RefCounted) -> void:
	k.col = Color(0.27, 0.285, 0.21)
	var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.12, -1.6), Vector2(0.2, -1.35), Vector2(0.36, -0.7), Vector2(0.42, 0.0), Vector2(0.42, 0.75), Vector2(0.36, 1.2), Vector2(0.2, 1.5), Vector2(0.001, 1.62)]), 20, M)
	k.col = Color(0.62, 0.5, 0.08)
	k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.424, 0.5), Vector2(0.426, 0.62)]), 20, M)
	k.col = Color(0.27, 0.285, 0.21)
	for i in 4:
		var d := Vector3(cos(PI * 0.5 * i + 0.785), 0, sin(PI * 0.5 * i + 0.785))
		k.sheet([[d * 0.13 - Vector3(0, 1.6, 0), d * 0.52 - Vector3(0, 1.62, 0)], [d * 0.22 - Vector3(0, 1.2, 0), d * 0.52 - Vector3(0, 1.4, 0)]], M)
	k.ring(Vector3(0, -1.55, 0), 0.52, 0.02, M, 16)
	k.place(was)


# A wing torn off: 15 m long, 5 m wide, with a stump of its engine pylon. Origin = the middle of the inner end.
static func wing(k: RefCounted) -> void:
	_blade(k, [Vector3(0, 0, 2.6), Vector3(0, 0, -2.6)], [Vector3(14.5, 0.3, -3.6), Vector3(14.5, 0.3, -6.2)], Vector3.UP, 0.85, 0.28, SKIN, 0.0, 10)
	k.col = INSIDE
	for q: float in [-1.6, -0.3, 1.2]:
		k.bar(Vector3(0.6, 0, q), Vector3(-1.1 - absf(q) * 0.4, 0.15 * q, q + 0.2), 0.07, 0.42, M)
	k.col = SKIN
	k.sheet([[Vector3(5.0, -0.3, 0.6), Vector3(5.0, -1.4, 1.7)], [Vector3(5.0, -0.3, -2.0), Vector3(5.0, -1.2, -0.9)]], M)
	k.solid(Transform3D(Basis(Vector3.UP, 0.33), Vector3(7.0, 0.1, -2.4)), Vector3(15.0, 0.6, 4.1))


# An engine pair in its pod: two intakes, bent. Origin = its middle.
static func engine(k: RefCounted, single := false) -> void:
	var xs := [0.0] if single else [-0.62, 0.62]
	for x: float in xs:
		var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0, 0)))
		k.col = SKIN
		k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.34, -1.9), Vector2(0.48, -1.2), Vector2(0.6, -0.2), Vector2(0.62, 0.9), Vector2(0.55, 1.45), Vector2(0.5, 1.5)]), 18, M)
		k.col = SOOT
		k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.5, 1.5), Vector2(0.44, 1.35), Vector2(0.44, 1.05), Vector2(0.14, 1.0), Vector2(0.001, 1.25)]), 18, M)
		k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -1.95), Vector2(0.1, -1.9), Vector2(0.3, -1.6), Vector2(0.34, -1.9)]), 14, M, 0.0, TAU, true)
		k.col = Color(0.42, 0.42, 0.42)
		for i in 14:
			var a := TAU * i / 14.0
			k.bar(Vector3(cos(a) * 0.13, 1.08, sin(a) * 0.13), Vector3(cos(a + 0.12) * 0.43, 1.06, sin(a + 0.12) * 0.43), 0.012, 0.08, M)
		k.place(was)
	k.solid(Transform3D(Basis(), Vector3(0, 0, -0.2)), Vector3(1.1 if single else 2.3, 1.05, 3.3))


# The nose: 6 m with the flight deck's windows, one side crushed. Origin = the torn rear end's middle.
static func nose(k: RefCounted) -> void:
	var L := 7.0
	var shape := func(z: float) -> Array:
		var f := clampf(z / L, 0.0, 1.0)
		var s := sqrt(maxf(1.0 - pow(f, 2.3), 0.02))
		return [R * s, R * s, -0.45 * f * f]
	_hull(k, 0.0, L * 0.985, shape, true, false, func(i: int, j: int) -> bool: return (i in [4] and j in [17, 18, 19, 20, 22, 23, 24, 25]) or (i in [5] and j in [18, 19, 20, 22, 23, 24]))
	k.col = SOOT
	k.lathe(Vector3(0, -0.45, L * 0.98), PackedVector2Array([Vector2(0.3, -0.05), Vector2(0.18, 0.05), Vector2(0.001, 0.07)]), 12, M)
	k.col = INSIDE.darkened(0.3)
	k.box(Vector3(-1.4, -1.1, 0.3), Vector3(1.4, -1.02, 4.8), M)
	k.box(Vector3(-1.1, -1.02, 4.3), Vector3(1.1, -0.1, 4.7), M)
	k.col = Color(0.11, 0.1, 0.09)
	for x: float in [-0.6, 0.6]:
		k.box(Vector3(x - 0.27, -1.02, 2.9), Vector3(x + 0.27, -0.6, 3.4), M)
		k.tbox(Vector3(x, -0.1, 2.85), Vector3(0.52, 1.05, 0.12), M, 0.0, 0.12)
	k.solid_box(Vector3(-1.35, -1.9, 0.1), Vector3(1.35, -1.02, 4.9))
	for s: float in [-1.0, 1.0]:
		k.solid(Transform3D(Basis(Vector3.UP, -s * 0.1), Vector3(s * 1.9, -0.2, 2.4)), Vector3(0.2, 3.0, 4.8))
	k.solid_box(Vector3(-1.6, -2.0, 4.9), Vector3(1.6, 1.3, 6.4))
	k.solid(Transform3D(Basis(), Vector3(0, 1.75, 2.0)), Vector3(2.6, 0.2, 4.2))
