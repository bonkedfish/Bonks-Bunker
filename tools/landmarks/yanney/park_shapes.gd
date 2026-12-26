# ParkShapes - D-219: shapes shared by the Yanney Park landmarks: picket railings, open steel stairs, standing seam roofs, stepped concrete, ring paving,
# curved paths, seat walls, lamp posts, benches, bins. All of it goes into the kit's merged meshes (no draw call of its own). Tool time only.
# Depends on: LandmarkKit, WornTrim (bx), smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func bx(k: LandmarkKit, at: Vector3, size: Vector3, mat: String, yaw := 0.0, solid := false) -> void:
	WornTrim.bx(k, Transform3D(Basis(Vector3.UP, yaw), at), size, mat, solid)


# Square bar from a to b, t thick (h high if given). Looks only.
static func bar(k: LandmarkKit, a: Vector3, b: Vector3, t: float, mat: String, h := 0.0) -> void:
	var d := b - a
	if d.length() < 0.001:
		return
	var n := d.normalized()
	var basis := Basis.looking_at(n, Vector3.UP if absf(n.y) < 0.99 else Vector3.RIGHT)
	WornTrim.bx(k, Transform3D(basis, (a + b) * 0.5), Vector3(t, h if h > 0.0 else t, d.length()), mat)


# Railing with upright pickets along a polyline (feet points). Collision is a thin wall of the same height.
static func pickets(k: LandmarkKit, pts: Array, h: float, mat: String, step := 0.13, solid := true, thin := "") -> void:
	var pm := thin if thin != "" else mat
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var up := Vector3.UP
		bar(k, a + up * h, b + up * h, 0.05, mat)
		bar(k, a + up * 0.1, b + up * 0.1, 0.035, mat)
		var flat := Vector2(b.x - a.x, b.z - a.z).length()
		var yaw := atan2(b.x - a.x, b.z - a.z)
		var posts := maxi(1, ceili(flat / 1.7))
		for j in posts + 1:
			bx(k, a.lerp(b, float(j) / posts) + up * (h * 0.5), Vector3(0.05, h, 0.05), mat, yaw)
		var n := maxi(1, roundi(flat / step))
		for j in range(1, n):
			var p := a.lerp(b, float(j) / n)
			k.box_xf(Transform3D(Basis(up, yaw), p + up * (h * 0.5 + 0.04)), Vector3(0.016, h - 0.1, 0.016), pm, false, ["top", "bottom"])
		if solid:
			var d := b - a
			k.box_xf(Transform3D(Basis(up, yaw) * Basis(Vector3.RIGHT, -atan2(d.y, flat)), (a + b) * 0.5 + up * h * 0.5), Vector3(0.07, h, d.length()), "", true)


# One open steel flight from a (foot, middle) up to b (head, middle): channel stringers, grating treads, ramp collision.
static func flight(k: LandmarkKit, a: Vector3, b: Vector3, w: float, riser: float, tread: String, stringer: String) -> void:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var dir := flat.normalized()
	var side := Vector3(dir.z, 0.0, -dir.x)
	var n := maxi(2, roundi((b.y - a.y) / riser))
	for s: float in [-1.0, 1.0]:
		var o := side * s * (w * 0.5 - 0.03) - Vector3.UP * 0.1
		bar(k, a + o, b + o, 0.05, stringer, 0.26)
	var yaw := atan2(dir.x, dir.z)
	var run := flat.length() / n
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n) - dir * run * 0.5
		p.y = a.y + (b.y - a.y) * i / n
		bx(k, p - Vector3.UP * 0.02, Vector3(w - 0.08, 0.035, run * 0.92), tread, yaw)
		bx(k, p - dir * run * 0.44 - Vector3.UP * 0.035, Vector3(w - 0.08, 0.065, 0.02), stringer, yaw)
	k.ramp(a, b, w, 0.1, "")


# One slope of a standing seam roof: eave a -> b (seen from outside, left to right), ridge c (over b) -> d (over a). c == d for a triangle.
static func seam_slope(k: LandmarkKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: String, under: String, step := 0.42) -> void:
	k.quad(a, b, c, d, mat)
	var n := (b - a).cross(c - a).normalized()
	var o := -n * 0.07
	k.quad(b + o, a + o, d + o, c + o, under)
	bar(k, a + o * 0.5, b + o * 0.5, 0.1, mat, 0.12)
	var along := (b - a).normalized()
	var len := a.distance_to(b)
	var up := n.cross(along).normalized()
	if up.dot(d - a) < 0.0:
		up = -up
	var hd := (d - a).dot(along)
	var hc := (c - a).dot(along)
	var top := (d - a).dot(up)
	var m := maxi(1, roundi(len / step))
	for i in m + 1:
		var x := len * i / m
		var t := 1.0
		if x < hd and hd > 0.001:
			t = x / hd
		elif x > hc and len - hc > 0.001:
			t = (len - x) / (len - hc)
		if t * top < 0.15:
			continue
		bar(k, a + along * x + n * 0.02, a + along * x + up * top * t + n * 0.02, 0.03, mat, 0.05)


# Hipped or pyramid roof over lo..hi with a ridge along its longer side.
static func seam_roof(k: LandmarkKit, lo: Vector2, hi: Vector2, eave: float, rise: float, mat: String, under: String, ridge := -1.0, solid := true) -> void:
	var c := (lo + hi) * 0.5
	var w := hi - lo
	var along_x := w.x >= w.y
	var r := ridge if ridge >= 0.0 else absf(w.x - w.y)
	var r0 := Vector3(c.x - (r * 0.5 if along_x else 0.0), eave + rise, c.y - (0.0 if along_x else r * 0.5))
	var r1 := Vector3(c.x + (r * 0.5 if along_x else 0.0), eave + rise, c.y + (0.0 if along_x else r * 0.5))
	var nw := Vector3(lo.x, eave, lo.y)
	var ne := Vector3(hi.x, eave, lo.y)
	var se := Vector3(hi.x, eave, hi.y)
	var sw := Vector3(lo.x, eave, hi.y)
	if along_x:
		seam_slope(k, ne, nw, r0, r1, mat, under)
		seam_slope(k, sw, se, r1, r0, mat, under)
		seam_slope(k, nw, sw, r0, r0, mat, under)
		seam_slope(k, se, ne, r1, r1, mat, under)
	else:
		seam_slope(k, ne, nw, r0, r0, mat, under)
		seam_slope(k, sw, se, r1, r1, mat, under)
		seam_slope(k, nw, sw, r1, r0, mat, under)
		seam_slope(k, se, ne, r0, r1, mat, under)
	for e: Array in [[nw, r0], [sw, r0 if along_x else r1], [ne, r1 if along_x else r0], [se, r1], [r0, r1]]:
		bar(k, e[0] + Vector3.UP * 0.04, e[1] + Vector3.UP * 0.04, 0.14, mat, 0.06)
	if solid:
		var f := PackedVector3Array()
		var e0 := r0 if along_x else r1
		var e1 := r1 if along_x else r0
		f.append_array([ne, nw, r0, ne, r0, e1, sw, se, r1, sw, r1, e0, nw, sw, e0, nw, e0, r0, se, ne, e1, se, e1, r1])
		k.trimesh(f)


# Concrete steps round three sides of a platform lo..hi (x, z): sides = [north, east, south, west] true where steps go. Collision = one ramp skirt.
static func steps_round(k: LandmarkKit, lo: Vector2, hi: Vector2, h: float, n: int, tread: float, sides: Array, mat: String) -> void:
	var e := [float(sides[0]), float(sides[1]), float(sides[2]), float(sides[3])]
	for i in range(1, n):
		var g := tread * i
		var y := h * (n - i) / n
		k.block(Vector3(lo.x - g * e[3], -0.2, lo.y - g * e[0]), Vector3(hi.x + g * e[1], y, hi.y + g * e[2]), mat, false)
	var o := tread * n
	var a := [Vector3(lo.x, h, lo.y), Vector3(hi.x, h, lo.y), Vector3(hi.x, h, hi.y), Vector3(lo.x, h, hi.y)]
	var b := [Vector3(lo.x - o * e[3], 0, lo.y - o * e[0]), Vector3(hi.x + o * e[1], 0, lo.y - o * e[0]), Vector3(hi.x + o * e[1], 0, hi.y + o * e[2]), Vector3(lo.x - o * e[3], 0, hi.y + o * e[2])]
	var f := PackedVector3Array()
	for i in 4:
		var j := (i + 1) % 4
		f.append_array([a[i], a[j], b[j], a[i], b[j], b[i]])
	k.trimesh(f)


# Flat ring r0..r1 at height y as stones: n segments, every stone its own piece (joints come from the worn material's edges).
static func ring(k: LandmarkKit, c: Vector3, r0: float, r1: float, n: int, mat: String, solid: PackedVector3Array, from := 0.0, to := TAU) -> void:
	for i in n:
		var a0 := lerpf(from, to, float(i) / n)
		var a1 := lerpf(from, to, float(i + 1) / n)
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var q := [c + d0 * r1, c + d1 * r1, c + d1 * r0, c + d0 * r0]
		k.piece = k._seed(q[0])
		if r0 < 0.01:
			k.tri(q[1], q[0], c, mat)
			solid.append_array([q[1], q[0], c])
		else:
			k.quad(q[1], q[0], q[3], q[2], mat)
			solid.append_array([q[1], q[0], q[3], q[1], q[3], q[2]])
	k.piece = -1.0


# Low curved seat wall: brick body with a stone cap, between angles, r = middle of the wall.
static func seat_wall(k: LandmarkKit, c: Vector3, r: float, from: float, to: float, h: float, t: float, body: String, cap: String) -> void:
	var n := maxi(2, ceili((to - from) * r / 1.1))
	for i in n:
		var a0 := lerpf(from, to, float(i) / n)
		var a1 := lerpf(from, to, float(i + 1) / n)
		var p0 := c + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := c + Vector3(cos(a1), 0, sin(a1)) * r
		var yaw := atan2(p1.x - p0.x, p1.z - p0.z)
		var l := p0.distance_to(p1)
		bx(k, (p0 + p1) * 0.5 + Vector3.UP * (h * 0.5 - 0.1), Vector3(t, h + 0.1, l + t * l / r * 0.5), body, yaw, true)
		bx(k, (p0 + p1) * 0.5 + Vector3.UP * (h + 0.045 - 0.05), Vector3(t + 0.12, 0.1, l + 0.01), cap, yaw)


# Points of a smooth curve through pts (Catmull-Rom), about step metres apart.
static func curve(pts: Array, step := 1.6, closed := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in (n if closed else n - 1):
		var p0: Vector2 = pts[(i - 1 + n) % n] if closed or i > 0 else pts[0]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p3: Vector2 = pts[(i + 2) % n] if closed or i < n - 2 else pts[n - 1]
		var m := maxi(1, ceili(p1.distance_to(p2) / step))
		for j in m:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(j) / m))
	out.append(pts[0] if closed else pts[n - 1])
	return out


# Path slabs along a line, w wide at height y(x, z): mitred joints, sloping edges into the ground, solid.
static func path(k: LandmarkKit, line: PackedVector2Array, w: float, y: Callable, mat: String, border := "", lift := 0.06) -> void:
	var f := PackedVector3Array()
	var l := []
	var n := line.size()
	for i in n:
		var a := line[maxi(i - 1, 0)]
		var b := line[mini(i + 1, n - 1)]
		if line[0].distance_to(line[n - 1]) < 0.01:
			a = line[(i - 1 + n - 1) % (n - 1)]
			b = line[(i + 1) % (n - 1)]
		var s := (b - a).normalized().orthogonal()
		var row := []
		for o: float in [-w * 0.5 - 0.3, -w * 0.5, -w * 0.5 + 0.14, w * 0.5 - 0.14, w * 0.5, w * 0.5 + 0.3]:
			var p := line[i] + s * o
			row.append(Vector3(p.x, float(y.call(p.x, p.y)) + (lift if absf(o) < w * 0.5 + 0.1 else -0.05), p.y))
		l.append(row)
	for i in n - 1:
		for j in 5:
			var m := mat if (j == 2 or border == "") else border
			if border == "" and (j == 1 or j == 3):
				continue
			var q0: Vector3 = l[i][j]
			var q1: Vector3 = l[i][j + 1]
			var q2: Vector3 = l[i + 1][j + 1]
			var q3: Vector3 = l[i + 1][j]
			if border == "" and j == 2:
				q0 = l[i][1]; q1 = l[i][4]; q2 = l[i + 1][4]; q3 = l[i + 1][1]
			if (q1 - q0).cross(q2 - q0).y < 0.0:
				var t := q1; q1 = q3; q3 = t
			k.piece = k._seed(q0) if j == 2 else -1.0
			k.quad(q0, q1, q2, q3, m)
			f.append_array([q0, q1, q2, q0, q2, q3])
	k.piece = -1.0
	k.trimesh(f)


# Park lamp: fluted dark post, lantern head with glass and a cap. lean = degrees off upright (some were hit).
static func lamp(k: LandmarkKit, at: Vector3, yaw: float, lean := 0.0, broken := false) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(lean)), at)
	Smooth.lathe(k, xf, [[0.2, -0.1], [0.2, 0.12], [0.13, 0.2], [0.12, 0.62], [0.075, 0.72], [0.06, 3.0], [0.1, 3.06], [0.05, 3.12], [0.05, 3.2], [0.16, 3.26]], "iron", 10)
	if not broken:
		Smooth.lathe(k, xf, [[0.13, 3.27], [0.19, 3.66]], "lamp_glass", 6)
	for i in 6:
		var a := TAU * i / 6.0
		bar(k, xf * Vector3(cos(a) * 0.14, 3.26, sin(a) * 0.14), xf * Vector3(cos(a) * 0.2, 3.68, sin(a) * 0.2), 0.022, "iron")
	Smooth.lathe(k, xf, [[0.26, 3.67], [0.24, 3.72], [0.09, 3.86], [0.03, 3.9], [0.03, 4.0], [0.0, 4.02]], "iron", 6)
	Smooth.solid(k, xf.translated_local(Vector3(0, 1.8, 0)), Vector3(0.22, 3.6, 0.22))


# Slatted park bench with cast ends, 1.8 m; back to -z. missing = number of a slat that is gone.
static func bench(k: LandmarkKit, xf: Transform3D, slat := "bench_wood", metal := "iron", missing := -1) -> void:
	for x: float in [-0.82, 0.0, 0.82]:
		var o := func(y: float, z: float) -> Vector3: return xf * Vector3(x, y, z)
		bar(k, o.call(0.0, 0.24), o.call(0.42, 0.2), 0.05, metal)
		bar(k, o.call(0.0, -0.26), o.call(0.42, -0.2), 0.05, metal)
		bar(k, o.call(0.42, 0.24), o.call(0.4, -0.22), 0.05, metal)
		bar(k, o.call(0.4, -0.2), o.call(0.88, -0.36), 0.05, metal)
		if x != 0.0:
			bar(k, o.call(0.42, 0.22), o.call(0.64, 0.22), 0.04, metal)
			bar(k, o.call(0.64, 0.25), o.call(0.66, -0.27), 0.05, metal)
	var tilt := Basis(Vector3.RIGHT, -0.32)
	for i in 4:
		if i != missing:
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.455, 0.19 - i * 0.115)), Vector3(1.8, 0.035, 0.095), slat)
	for i in 4:
		if i + 4 != missing:
			WornTrim.bx(k, xf * Transform3D(tilt, Vector3(0, 0.53 + i * 0.105, -0.215 - i * 0.035)), Vector3(1.8, 0.085, 0.03), slat)
	Smooth.solid(k, xf * Transform3D(Basis(), Vector3(0, 0.23, 0)), Vector3(1.8, 0.46, 0.5))
	Smooth.solid(k, xf * Transform3D(tilt, Vector3(0, 0.68, -0.28)), Vector3(1.8, 0.46, 0.08))


# Litter bin: slatted drum with a dented lid.
static func bin(k: LandmarkKit, at: Vector3, tipped := false) -> void:
	var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.04) if tipped else Basis(), at + Vector3.UP * (0.3 if tipped else 0.0))
	for i in 16:
		var a := TAU * i / 16.0
		WornTrim.bx(k, xf * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.29, 0.45, sin(a) * 0.29)), Vector3(0.02, 0.74, 0.07), "iron")
	Smooth.lathe(k, xf, [[0.27, 0.05], [0.27, 0.8]], "paint_dark", 12)
	Smooth.lathe(k, xf, [[0.33, 0.8], [0.33, 0.86], [0.2, 0.98], [0.12, 0.99]], "iron", 14)
	if not tipped:
		Smooth.solid(k, xf.translated_local(Vector3(0, 0.45, 0)), Vector3(0.52, 0.9, 0.52))
