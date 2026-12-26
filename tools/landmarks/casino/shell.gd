# CasinoShell - D-216 the hall itself: floor (patterned carpet with worn lanes, a polished walk from the door round the centrepiece), four walls
# (walnut wainscot, brass rail, our wallpaper, pilasters with sconces, the stampede: a neon herd that runs round the room), tin ceiling with
# beams and the lit dome over the centre, columns, string lights the survivors hung. Depends on: CasinoRoomMesh.
extends RefCounted

const IX := 14.8
const IZ := 19.8
const RAIL := 1.10
const FRIEZE := 3.92


static func build(r: CasinoRoomMesh, d: Dictionary) -> void:
	_floor(r, d)
	_walls(r, d)
	_ceiling(r, d)
	for c: Array in d.columns:
		column(r, Vector3(c[0], d.floor_y, c[1]), float(d.ceiling))
	_strings(r, d)


static func _floor(r: CasinoRoomMesh, d: Dictionary) -> void:
	var fy := float(d.floor_y)
	var lanes := []
	for k: String in d.walk_routes:
		var pts: Array = d.walk_routes[k]
		for i in pts.size() - 1:
			lanes.append([Vector2(pts[i][0], pts[i][1]), Vector2(pts[i + 1][0], pts[i + 1][1])])
	lanes.append([Vector2(-9, 15.4), Vector2(-9, 12.5)])
	var shade := func(x: float, z: float) -> Color:
		var m := 9.0
		for l: Array in lanes:
			m = minf(m, Geometry2D.get_closest_point_to_segment(Vector2(x, z), l[0], l[1]).distance_to(Vector2(x, z)))
		var edge := minf(IX - absf(x), IZ - absf(z))
		return Color(clampf(1.3 - m * 0.75, 0.12, 1.0), 0, clampf(1.0 - edge * 0.9, 0.0, 1.0))
	var s := r.st("carpet")
	var nx := 30
	var nz := 40
	for i in nx:
		for j in nz:
			var x0 := lerpf(-IX, IX, float(i) / nx)
			var x1 := lerpf(-IX, IX, float(i + 1) / nx)
			var z0 := lerpf(-IZ, IZ, float(j) / nz)
			var z1 := lerpf(-IZ, IZ, float(j + 1) / nz)
			var p := [Vector3(x0, fy, z1), Vector3(x1, fy, z1), Vector3(x1, fy, z0), Vector3(x0, fy, z0)]
			for k: int in [0, 2, 1, 0, 3, 2]:
				r.col = shade.call(p[k].x, p[k].z)
				r.vert(s, p[k], Vector3.UP, Vector2(p[k].x, p[k].z))
	r.col = Color.WHITE
	# The walk: door -> the ring round the centrepiece, brass edges.
	var c: Array = d.centre.at
	var y := fy + 0.004
	var R := 5.0
	var zc := float(c[1])
	r.flat(-1.7, -IZ, 1.7, zc - sqrt(R * R - 1.7 * 1.7), y, "path")
	r.flat(-1.7, zc - 4.72, 1.7, zc - 4.2, y - 0.001, "path")
	for x: float in [-1.7, 1.7]:
		r.box(Vector3(x - 0.03, fy, -IZ), Vector3(x + 0.03, fy + 0.012, zc - sqrt(R * R - 1.7 * 1.7)), "brass", false)
	var ps := r.st("path")
	for i in 64:
		var a0 := TAU * i / 64.0
		var a1 := TAU * (i + 1) / 64.0
		var q := [Vector2(sin(a0), cos(a0)), Vector2(sin(a1), cos(a1))]
		var v := [Vector3(q[0].x * 2.0, y, q[0].y * 2.0 + zc), Vector3(q[0].x * R, y, q[0].y * R + zc), Vector3(q[1].x * R, y, q[1].y * R + zc), Vector3(q[1].x * 2.0, y, q[1].y * 2.0 + zc)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			r.vert(ps, v[k], Vector3.UP, Vector2(v[k].x, v[k].z))
	r.lathe(Vector3(0, fy, zc), PackedVector2Array([Vector2(R + 0.03, 0), Vector2(R + 0.03, 0.012), Vector2(R - 0.03, 0.012), Vector2(R - 0.03, 0)]), 64, "brass")


# Runs a wall's pieces in a frame: x along the wall (left to right seen from the room), y up, z = into the room.
static func wall_frames(fy: float) -> Array:
	return [["n", Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(-IX, fy, -IZ)), IX * 2.0],
		["e", Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(IX, fy, -IZ)), IZ * 2.0],
		["s", Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(IX, fy, IZ)), IX * 2.0],
		["w", Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(-IX, fy, IZ)), IZ * 2.0]]


static func _walls(r: CasinoRoomMesh, d: Dictionary) -> void:
	var fy := float(d.floor_y)
	var top := float(d.ceiling) - fy
	var hole := float(d.door[1]) * 0.5
	var door_h := float(d.door[2]) - fy
	var lap := 0
	for w: Array in wall_frames(fy):
		lap += int(floor(float(w[2]) / 1.5))
	var n0 := 0
	for w: Array in wall_frames(fy):
		var L: float = w[2]
		r.frame = w[1]
		var runs := [[0.0, L]]
		if w[0] == "n":
			runs = [[0.0, L * 0.5 - hole - 0.12], [L * 0.5 + hole + 0.12, L]]
			r.quad(Vector3(L * 0.5 - hole - 0.12, door_h, 0), Vector3(L * 0.5 + hole + 0.12, door_h, 0), Vector3(L * 0.5 + hole + 0.12, FRIEZE - 0.2, 0), Vector3(L * 0.5 - hole - 0.12, FRIEZE - 0.2, 0), "wallpaper")
		for run: Array in runs:
			_dado(r, run[0], run[1])
			var p := [Vector3(run[0], RAIL, 0), Vector3(run[1], RAIL, 0), Vector3(run[1], FRIEZE - 0.2, 0), Vector3(run[0], FRIEZE - 0.2, 0)]
			var s := r.st("wallpaper")
			for k: int in [0, 2, 1, 0, 3, 2]:  # one running UV along the wall so the pattern never jumps
				r.vert(s, p[k], Vector3.BACK, Vector2(p[k].x, -p[k].y))
		# Cornice, the frieze, the crown.
		r.box(Vector3(0, FRIEZE - 0.22, 0), Vector3(L, FRIEZE - 0.02, 0.10), "walnut")
		r.box(Vector3(0, FRIEZE - 0.03, 0), Vector3(L, FRIEZE + 0.02, 0.14), "brass")
		r.quad(Vector3(0, FRIEZE, 0.02), Vector3(L, FRIEZE, 0.02), Vector3(L, top, 0.02), Vector3(0, top, 0.02), "dark")
		r.box(Vector3(0, FRIEZE + 1.14, 0), Vector3(L, FRIEZE + 1.18, 0.16), "brass")
		r.box(Vector3(0, FRIEZE + 1.18, 0), Vector3(L, top, 0.22), "walnut")
		var n := int(floor(L / 1.5))
		var st := L / n
		for i in n:
			r.uv2 = Vector2(n0 + i, lap)
			var x := st * i
			r.quad(Vector3(x + st * 0.5 - 0.74, FRIEZE + 0.02, 0.05), Vector3(x + st * 0.5 + 0.74, FRIEZE + 0.02, 0.05), Vector3(x + st * 0.5 + 0.74, FRIEZE + 1.13, 0.05),
				Vector3(x + st * 0.5 - 0.74, FRIEZE + 1.13, 0.05), "stampede", Rect2(((n0 + i) % 8) / 8.0 + 0.001, 0, 0.123, 1))
		r.uv2 = Vector2.ZERO
		n0 += n
		# Pilasters with a sconce each.
		var np := 7 if L < 35.0 else 9
		for i in np:
			var x := L * i / (np - 1)
			if (w[0] == "n" and absf(x - L * 0.5) < 1.0) or i == 0 or i == np - 1:
				continue
			pilaster(r, x)
	r.frame = Transform3D.IDENTITY


static func _dado(r: CasinoRoomMesh, x0: float, x1: float) -> void:
	r.quad(Vector3(x0, 0, 0.03), Vector3(x1, 0, 0.03), Vector3(x1, RAIL, 0.03), Vector3(x0, RAIL, 0.03), "walnut")
	r.box(Vector3(x0, 0, 0), Vector3(x1, 0.16, 0.055), "walnut")
	r.box(Vector3(x0, RAIL - 0.09, 0), Vector3(x1, RAIL, 0.075), "walnut")
	r.box(Vector3(x0, RAIL, 0), Vector3(x1, RAIL + 0.025, 0.085), "brass")
	var n := maxi(1, roundi((x1 - x0) / 1.23))
	var st := (x1 - x0) / n
	for i in n:
		var a := x0 + st * i + 0.12
		var b := x0 + st * (i + 1) - 0.12
		for e: Array in [[a, 0.27, b, 0.31], [a, 0.88, b, 0.92], [a, 0.27, a + 0.04, 0.92], [b - 0.04, 0.27, b, 0.92]]:
			r.box(Vector3(e[0], e[1], 0.03), Vector3(e[2], e[3], 0.055), "walnut", false)
		r.quad(Vector3(a + 0.10, 0.37, 0.045), Vector3(b - 0.10, 0.37, 0.045), Vector3(b - 0.10, 0.82, 0.045), Vector3(a + 0.10, 0.82, 0.045), "walnut")


static func pilaster(r: CasinoRoomMesh, x: float) -> void:
	r.box(Vector3(x - 0.24, 0, 0), Vector3(x + 0.24, FRIEZE - 0.02, 0.13), "walnut")
	r.box(Vector3(x - 0.29, 0, 0), Vector3(x + 0.29, 0.22, 0.17), "walnut")
	r.box(Vector3(x - 0.27, FRIEZE - 0.34, 0), Vector3(x + 0.27, FRIEZE - 0.29, 0.155), "brass")
	r.box(Vector3(x - 0.27, FRIEZE - 0.26, 0), Vector3(x + 0.27, FRIEZE - 0.23, 0.15), "brass")
	for dx: float in [-0.13, 0.0, 0.13]:
		r.box(Vector3(x + dx - 0.018, 0.35, 0.13), Vector3(x + dx + 0.018, FRIEZE - 0.42, 0.145), "brass", false)
	sconce(r, x, 2.35)


# A horn-shaped brass sconce at (x, y) of the current wall frame, its light thrown up and down.
static func sconce(r: CasinoRoomMesh, x: float, y: float) -> void:
	r.lathe(Vector3(x, y - 0.18, 0.20), PackedVector2Array([Vector2(0.015, 0), Vector2(0.05, 0.08), Vector2(0.075, 0.2), Vector2(0.12, 0.34)]), 10, "brass")
	r.lathe(Vector3(x, y + 0.14, 0.20), PackedVector2Array([Vector2(0.11, 0), Vector2(0.09, 0.05), Vector2(0.001, 0.09)]), 10, "lamp")
	r.box(Vector3(x - 0.05, y - 0.16, 0.13), Vector3(x + 0.05, y + 0.05, 0.17), "brass")
	glow_quad(r, Vector3(x, y + 0.68, 0.235), 2.6, 2.1, Color(1.0, 0.36, 0.09, 0.40))


static func glow_quad(r: CasinoRoomMesh, c: Vector3, w: float, h: float, color: Color, flip := false) -> void:
	r.col = color
	r.uv2 = Vector2.ZERO
	r.quad(c + Vector3(-w * 0.5, -h * 0.5, 0), c + Vector3(w * 0.5, -h * 0.5, 0), c + Vector3(w * 0.5, h * 0.5, 0), c + Vector3(-w * 0.5, h * 0.5, 0), "glow", Rect2(0, 1, 1, -1) if flip else Rect2(0, 0, 1, 1))
	r.col = Color.WHITE


# A soft halo standing up (behind neon): centre c, x axis u, w x h metres. There is no bloom in the game, so neon brings its own.
static func halo(r: CasinoRoomMesh, c: Vector3, u: Vector3, w: float, h: float, color: Color, mat := "glow") -> void:
	r.col = color
	r.uv2 = Vector2(2, 0)
	var x := u.normalized() * w * 0.5
	var y := Vector3.UP * h * 0.5
	r.quad(c - x - y, c + x - y, c + x + y, c - x + y, mat, Rect2(0, 0, 1, 1))
	r.col = Color.WHITE
	r.uv2 = Vector2.ZERO


static func pool(r: CasinoRoomMesh, x: float, y: float, z: float, rad: float, color: Color, mat := "glow") -> void:
	r.col = color
	r.uv2 = Vector2(2, 0)
	r.quad(Vector3(x - rad, y, z + rad), Vector3(x + rad, y, z + rad), Vector3(x + rad, y, z - rad), Vector3(x - rad, y, z - rad), mat, Rect2(0, 0, 1, 1))
	r.col = Color.WHITE
	r.uv2 = Vector2.ZERO


# A dusty cone of light hanging from `from`, r0 -> r1 over h metres.
static func cone(r: CasinoRoomMesh, from: Vector3, r0: float, r1: float, h: float, color: Color, mat := "glow") -> void:
	var s := r.st(mat)
	r.col = color
	r.uv2 = Vector2(1, 0)
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var p := [from + d0 * r1 - Vector3.UP * h, from + d1 * r1 - Vector3.UP * h, from + d1 * r0, from + d0 * r0]
		var n := [d0, d1, d1, d0]
		var u := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			r.vert(s, p[k], n[k], u[k])
	r.col = Color.WHITE
	r.uv2 = Vector2.ZERO


static func puff(r: CasinoRoomMesh, at: Vector3, size: float, color: Color) -> void:
	var s := r.st("glow")
	r.col = color
	r.uv2 = Vector2(3, size)
	for k: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
		r.vert(s, at, Vector3.UP, k)
	r.col = Color.WHITE
	r.uv2 = Vector2.ZERO


static func column(r: CasinoRoomMesh, at: Vector3, top: float) -> void:
	var h := top - at.y
	r.lathe(at, PackedVector2Array([Vector2(0.50, 0), Vector2(0.50, 0.12), Vector2(0.44, 0.16), Vector2(0.44, 0.95), Vector2(0.48, 0.99), Vector2(0.48, 1.05), Vector2(0.38, 1.08)]), 16, "walnut")
	r.lathe(at, PackedVector2Array([Vector2(0.38, 1.08), Vector2(0.36, 1.12), Vector2(0.35, h - 1.2)]), 20, "mirror")
	for i in 10:
		var a := TAU * i / 10.0
		r.box(at + Vector3(sin(a) * 0.365 - 0.012, 1.08, cos(a) * 0.365 - 0.012), at + Vector3(sin(a) * 0.365 + 0.012, h - 1.2, cos(a) * 0.365 + 0.012), "brass", false)
	# the head opens like a sheaf of wheat, a ring of bulbs under it
	r.lathe(at + Vector3.UP * (h - 1.2), PackedVector2Array([Vector2(0.40, 0), Vector2(0.42, 0.08), Vector2(0.38, 0.12), Vector2(0.42, 0.5), Vector2(0.62, 0.9), Vector2(1.05, 1.2)]), 24, "gold_leaf")
	r.bulbs(r.circle(at + Vector3.UP * (h - 1.16), 0.45, 12), 0.032, 1.0)
	for i in 24:
		var a := TAU * i / 24.0
		var dr := Vector3(sin(a), 0, cos(a))
		r.tube(PackedVector3Array([at + dr * 0.40 + Vector3.UP * (h - 1.05), at + dr * 0.45 + Vector3.UP * (h - 0.68), at + dr * 0.68 + Vector3.UP * (h - 0.28), at + dr * 1.08 + Vector3.UP * (h - 0.02)]), 0.016, "brass", 4)


static func _ceiling(r: CasinoRoomMesh, d: Dictionary) -> void:
	var y := float(d.ceiling)
	var c := Vector3(d.centre.at[0], y, d.centre.at[1])
	var R := float(d.centre.dome_r)
	var q := R + 0.4
	r.flat(-IX, -IZ, IX, c.z - q, y, "tin", true)
	r.flat(-IX, c.z + q, IX, IZ, y, "tin", true)
	r.flat(-IX, c.z - q, c.x - q, c.z + q, y, "tin", true)
	r.flat(c.x + q, c.z - q, IX, c.z + q, y, "tin", true)
	var s := r.st("tin")
	var seg := 64
	for i in seg:
		var v := []
		for k in 2:
			var a := TAU * (i + k) / seg
			var dr := Vector3(sin(a), 0, cos(a))
			v.append(c + dr * R)
			v.append(c + dr * (q / maxf(absf(dr.x), absf(dr.z))))
		for k: int in [0, 1, 3, 0, 3, 2]:
			r.vert(s, v[k], Vector3.DOWN, Vector2(v[k].x, v[k].z))
	# Beams: a grid that stops at the dome.
	for x: float in [-9.8, -5.6, 5.6, 9.8]:
		_beam(r, Vector3(x, y, -IZ), Vector3(x, y, IZ))
	for z: float in [-14.7, -10.15, 1.15, 6.2, 11.4, 15.8]:
		_beam(r, Vector3(-IX, y, z), Vector3(IX, y, z))
	# The dome: a drum with a cove, then the sky.
	r.lathe(c, PackedVector2Array([Vector2(R + 0.25, -0.02), Vector2(R + 0.22, -0.16), Vector2(R, -0.2), Vector2(R - 0.12, -0.12), Vector2(R - 0.10, 0.10)]), seg, "gold_leaf", 0.0, TAU, true)
	r.lathe(c, PackedVector2Array([Vector2(R + 0.25, -0.16), Vector2(R + 0.25, 0.0)]), seg, "walnut")
	r.lathe(c, PackedVector2Array([Vector2(R + 0.0, 0.10), Vector2(R + 0.0, 0.42)]), seg, "lamp_soft", 0.0, TAU, true)
	r.bulbs(r.circle(c + Vector3.DOWN * 0.19, R + 0.12, 96), 0.045, 1.0)
	r.bulbs(r.circle(c + Vector3.DOWN * 0.10, R - 0.13, 72), 0.032, 2.0, Color(1.0, 0.8, 0.5))
	var ds := r.st("dome")
	var rings := 10
	for i in rings:
		for k in seg:
			var v := []
			for e: Vector2 in [Vector2(i, k), Vector2(i, k + 1), Vector2(i + 1, k + 1), Vector2(i + 1, k)]:
				var t := e.x / rings * PI * 0.5
				var a := TAU * e.y / seg
				v.append(Vector3(sin(a) * cos(t), 0.42 + sin(t) * 0.95, cos(a) * cos(t)))
			for j: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = v[j]
				r.vert(ds, c + Vector3(p.x * R, p.y, p.z * R), Vector3.DOWN, Vector2(0.5 - p.x * 0.5, 0.5 + p.z * 0.5))


static func _beam(r: CasinoRoomMesh, a: Vector3, b: Vector3) -> void:
	var along_z := absf(b.z - a.z) > absf(b.x - a.x)
	var c := -4.5
	var R := 5.45
	var parts := [[a, b]]
	if along_z and absf(a.x) < R:
		var e := sqrt(R * R - a.x * a.x)
		parts = [[a, Vector3(a.x, a.y, c - e)], [Vector3(a.x, a.y, c + e), b]]
	elif not along_z and absf(a.z - c) < R:
		var e := sqrt(R * R - (a.z - c) * (a.z - c))
		parts = [[a, Vector3(-e, a.y, a.z)], [Vector3(e, a.y, a.z), b]]
	for p: Array in parts:
		var lo: Vector3 = p[0]
		var hi: Vector3 = p[1]
		var g := Vector3(0.11, 0, 0) if along_z else Vector3(0, 0, 0.11)
		r.box(lo - g - Vector3.UP * (0.22 if along_z else 0.21), hi + g, "walnut")
		r.box(lo - g * 0.45 - Vector3.UP * (0.24 if along_z else 0.23), hi + g * 0.45 - Vector3.UP * 0.2, "brass")


# What the survivors added: coloured string lights from column to column and beam to beam, some of them out.
static func _strings(r: CasinoRoomMesh, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 30
	var y := float(d.ceiling) - 0.35
	var hang := [[Vector3(-5.6, y - 0.7, -10.0), Vector3(-14.7, y - 0.1, -15.5)], [Vector3(-5.6, y - 0.7, -10.0), Vector3(-14.7, y - 0.1, -8.6)],
		[Vector3(5.6, y - 0.7, -10.0), Vector3(12.0, y - 0.3, -9.0)], [Vector3(5.6, y - 0.7, -10.0), Vector3(1.5, y - 0.1, -19.6)], [Vector3(-5.6, y - 0.7, -10.0), Vector3(-1.5, y - 0.1, -19.6)],
		[Vector3(-5.6, y - 0.7, 1.0), Vector3(-14.7, y - 0.1, -1.6)], [Vector3(-5.6, y - 0.7, 1.0), Vector3(-14.7, y - 0.1, 5.2)], [Vector3(5.6, y - 0.7, 1.0), Vector3(12.0, y - 0.3, 2.6)],
		[Vector3(-14.7, y - 0.1, 12.6), Vector3(-5.6, y - 0.1, 13.2)], [Vector3(5.6, y - 0.7, 1.0), Vector3(7.4, y - 0.8, 9.6)]]
	var cols := [Color(1.0, 0.62, 0.22), Color(1.0, 0.30, 0.16), Color(0.25, 0.85, 0.5), Color(1.0, 0.62, 0.22), Color(0.3, 0.55, 1.0)]
	for h: Array in hang:
		var L := (h[0] as Vector3).distance_to(h[1])
		var pts := r.swag(h[0], h[1], 0.45 + L * 0.035, int(L / 0.42))
		r.tube(pts, 0.008, "black", 4)
		for i in pts.size():
			var dead := rng.randf() < 0.14
			r.bulbs(PackedVector3Array([pts[i] - Vector3.UP * 0.045]), 0.036, 3.0 if dead else 0.0, cols[i % cols.size()])
