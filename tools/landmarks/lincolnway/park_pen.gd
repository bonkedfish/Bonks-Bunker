# ParkPen - D-227 the few shapes West Lincolnway Park and its futsal arena need besides the places' pen (PlaceMesh): pictures and worn lines from one sheet with clear
# edges (assets/lincolnway/arena.png), wire and rope netting with dents and patches, weeds, tyres, timber, bleachers.
# Frame of a side: x along it, +z out of the pitch, y up. Tool time only. Depends on: PlaceMesh, data/landmarks/lincolnway/prints.json.
extends RefCounted

const F := preload("res://tools/landmarks/bars/fittings.gd")
const PRINTS := "res://data/landmarks/lincolnway/prints.json"
const RUST := Color(0.52, 0.32, 0.20)
const TIMBER := Color(0.58, 0.46, 0.33)

static var _rects := {}


static func rect_of(name: String) -> Array:
	if _rects.is_empty():
		_rects = DataLoader.load_json(PRINTS).prints
	assert(_rects.has(name), "lincolnway: no picture '%s'" % name)
	return _rects[name]


# A picture w wide with its middle at c, facing n; part = [u0, u1] of its length.
static func sheet(r: PlaceMesh, name: String, c: Vector3, n: Vector3, w: float, roll := 0.0, h := 0.0, part := [0.0, 1.0]) -> void:
	var q := rect_of(name)
	if h <= 0.0:
		h = w / float(q[4])
	var x := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
	var keep := r.frame
	r.frame = keep * Transform3D(Basis(x, n.cross(x), n) * Basis(Vector3.BACK, deg_to_rad(roll)), c)
	var kc := r.col
	r.col = Color.WHITE
	var u := Rect2(float(q[0]) + float(q[2]) * float(part[0]), q[1], float(q[2]) * (float(part[1]) - float(part[0])), q[3])
	r.quad(Vector3(-w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, h * 0.5, 0), Vector3(-w * 0.5, h * 0.5, 0), "arena", u)
	r.col = kc
	r.frame = keep


# A painted line on the ground from a to b (w = with its frayed edges), as pieces of 3 m of the worn strips; pick < 0 = any.
static func strip(r: PlaceMesh, a: Vector3, b: Vector3, w: float, pick := -1, name := "line_") -> void:
	var L := a.distance_to(b)
	var n := maxi(1, roundi(L / 3.0))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var d := (b - a).normalized()
		var u0 := r.rng.randf() * (1.0 - minf(1.0, L / n / 3.0))
		r.push(p, rad_to_deg(atan2(-d.z, d.x)))
		sheet(r, name + str(pick if pick >= 0 else r.rng.randi_range(0, 2)), Vector3.ZERO, Vector3.UP, L / n, 0.0, w, [u0, u0 + minf(1.0, L / n / 3.0)])
		r.pop()


# A line on a circle: many short quads that share one run of the strip.
static func arc(r: PlaceMesh, c: Vector3, rad: float, a0: float, a1: float, w: float) -> void:
	var L := absf(a1 - a0) * rad
	var n := maxi(8, roundi(L / 0.35))
	var s := r.st("arena")
	r.plain()
	for i in n:
		var q := rect_of("line_%d" % ((i / 8) % 3))
		var v := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		var p := []
		for j in 2:
			var t := lerpf(a0, a1, float(i + j) / n)
			var d := Vector3(cos(t), 0, sin(t))
			p.append(c + d * (rad - w * 0.5))
			p.append(c + d * (rad + w * 0.5))
			var u := float(q[0]) + float(q[2]) * float(i % 8 + j) / 8.0
			v[j * 2] = Vector2(u, q[1])
			v[j * 2 + 1] = Vector2(u, float(q[1]) + float(q[3]))
		for j: int in [0, 1, 3, 0, 3, 2] if a1 > a0 else [0, 3, 1, 0, 2, 3]:
			r.vert(s, p[j], Vector3.UP, v[j])
		r.tris += 2


# Netting between two posts, x0..x1 and y0..y1 in the side's plane z. dents = [[x, y, depth, radius]]; sag = how far its top hangs between the posts; diag = chain link.
static func netting(r: PlaceMesh, x0: float, x1: float, y0: float, y1: float, z: float, tint: Color, diag := false, dents := [], sag := 0.0) -> void:
	var nx := maxi(1, ceili((x1 - x0) / 0.5))
	var ny := maxi(1, ceili((y1 - y0) / 0.55))
	var pt := []
	for i in nx + 1:
		for j in ny + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			var p := Vector3(lerpf(x0, x1, u), lerpf(y0, y1, v) - sag * 4.0 * u * (1.0 - u) * v * v, z)
			for d: Array in dents:
				p.z += float(d[2]) * exp(-Vector2(p.x - float(d[0]), p.y - float(d[1])).length_squared() / (float(d[3]) * float(d[3])))
			pt.append(p)
	var s := r.st("net")
	r.col = tint
	r.uv2 = Vector2(1.0 if diag else 0.0, 0.0)
	for i in nx:
		for j in ny:
			var a: int = i * (ny + 1) + j
			var b := a + ny + 1
			for q: int in [a, b + 1, b, a, a + 1, b + 1]:
				r.vert(s, pt[q], Vector3.BACK, Vector2.ZERO)
			r.tris += 2
	r.uv2 = Vector2.ZERO
	r.plain()


# A level net x0..z1 that hangs down between its cables (every cable_m along z).
static func roof(r: PlaceMesh, q: Array, y: float, cable_m: float, sag: float, tint: Color) -> void:
	var W := float(q[2]) - float(q[0])
	var L := float(q[3]) - float(q[1])
	var nz := roundi(L / cable_m) * 4
	var nx := roundi(W / 2.0)
	var s := r.st("net")
	r.col = tint
	r.uv2 = Vector2.ZERO
	var at := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx
		var v := float(j) / 4.0
		var f := v - floorf(v)
		return Vector3(float(q[0]) + W * u, y - sag * 4.0 * f * (1.0 - f) * sin(PI * u) - 0.10 * sin(PI * u), float(q[1]) + L * j / nz)
	for i in nx:
		for j in nz:
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				r.vert(s, at.call(e[0], e[1]), Vector3.UP, Vector2.ZERO)
			r.tris += 2
	r.plain()


# Weeds and dead stalks: crossed quads that the flower shader cuts blades and heads out of.
static func weeds(r: PlaceMesh, c: Vector3, rad: Vector2, n: int, high := Vector2(0.18, 0.55)) -> void:
	var s := r.st("weeds")
	for i in n:
		var a := r.rng.randf() * TAU
		var t := sqrt(r.rng.randf())
		var p := c + Vector3(cos(a) * rad.x * t, 0, sin(a) * rad.y * t)
		var h := r.rng.randf_range(high.x, high.y)
		var w := h * r.rng.randf_range(0.9, 1.4)
		r.col = [Color(0.085, 0.10, 0.025), Color(0.12, 0.11, 0.035), Color(0.155, 0.12, 0.05), Color(0.07, 0.09, 0.022), Color(0.19, 0.145, 0.035)][r.rng.randi_range(0, 4)] * r.rng.randf_range(0.8, 1.1)
		r.col.a = 1.0
		var yaw := r.rng.randf() * PI
		for k in 2:
			var e := Vector3(cos(yaw + k * PI * 0.5), 0, sin(yaw + k * PI * 0.5)) * w * 0.5
			r.uv2 = Vector2(r.rng.randf() * 100.0, 0.0)
			for q: Array in [[p - e, Vector2(0, 0)], [p + e + Vector3.UP * h, Vector2(1, 1)], [p + e, Vector2(1, 0)], [p - e, Vector2(0, 0)], [p - e + Vector3.UP * h, Vector2(0, 1)], [p + e + Vector3.UP * h, Vector2(1, 1)]]:
				r.vert(s, q[0], Vector3.UP, q[1])
			r.tris += 2
	r.uv2 = Vector2.ZERO
	r.plain()


# A tyre lying at p (its middle), or standing when `up`.
static func tyre(r: PlaceMesh, p: Vector3, rad := 0.33, yaw := 0.0, up := false, tilt := 0.0) -> void:
	r.push(p, yaw, 90.0 if up else tilt)
	r.vary(Color(0.55, 0.53, 0.50), 0.25)
	var w := rad * 0.62
	r.turned(Vector3(0, -w * 0.5, 0), [[rad * 0.58, 0.0], [rad * 0.86, 0.0], [rad, w * 0.2], [rad, w * 0.8], [rad * 0.86, w], [rad * 0.58, w], [rad * 0.58, 0.0]], "tyre", 14)
	r.plain()
	r.pop()


static func tyres(r: PlaceMesh, p: Vector3, n: int, rad := 0.33, solid := true) -> void:
	for i in n:
		tyre(r, p + Vector3(r.rng.randf_range(-0.04, 0.04), rad * 0.31 + i * rad * 0.63, r.rng.randf_range(-0.04, 0.04)), rad, r.rng.randf() * 360)
	if solid:
		r.solid_round(p, rad, n * rad * 0.63)


# A plank / beam from a to b, h high and t thick.
static func beam(r: PlaceMesh, a: Vector3, b: Vector3, h := 0.10, t := 0.10, c := TIMBER, mat := "plank") -> void:
	var d := b - a
	var L := d.length()
	r.vary(c, 0.12)
	var fl := Vector2(d.x, d.z).length()
	r.push((a + b) * 0.5, rad_to_deg(atan2(-d.z, d.x)), 0.0, rad_to_deg(atan2(d.y, fl)))
	r.soft(Vector3.ZERO, Vector3(L, h, t), minf(h, t) * 0.12, mat)
	r.pop()
	r.plain()


# Rows of seats: planks on frames, rows go up towards +z. from the frame's x 0 to w.
static func bleacher(r: PlaceMesh, w: float, rows: int, lost := 0.12, wood := true, c := TIMBER) -> void:
	var n := maxi(1, roundi(w / 1.9))
	for i in n + 1:
		var x := 0.12 + (w - 0.24) * i / n
		beam(r, Vector3(x, 0.03, 0.0), Vector3(x, 0.03, rows * 0.62), 0.06, 0.06, RUST, "rust")
		beam(r, Vector3(x, 0.36, 0.1), Vector3(x, 0.36 + (rows - 1) * 0.30, 0.1 + (rows - 1) * 0.62), 0.05, 0.05, RUST, "rust")
		for k in rows:
			beam(r, Vector3(x, 0.0, 0.18 + k * 0.62), Vector3(x, 0.40 + k * 0.30, 0.18 + k * 0.62), 0.05, 0.05, RUST, "rust")
	for k in rows:
		var y := 0.42 + k * 0.30
		for j in 2:
			for i in maxi(1, roundi(w / 3.8)):
				if r.rng.randf() < lost:
					continue
				var m := maxi(1, roundi(w / 3.8))
				var a := w * i / m + 0.01
				var b := w * (i + 1) / m - 0.01
				beam(r, Vector3(a, y + r.rng.randf_range(-0.01, 0.01), 0.10 + k * 0.62 + j * 0.15), Vector3(b, y + r.rng.randf_range(-0.012, 0.012), 0.10 + k * 0.62 + j * 0.15), 0.045, 0.135, c, "plank" if wood else "alum")
		if k > 0:  # foot boards
			beam(r, Vector3(0.01, y - 0.30, k * 0.62 - 0.18), Vector3(w - 0.01, y - 0.30, k * 0.62 - 0.18), 0.04, 0.22, c * 0.9, "plank" if wood else "alum")
		r.solid(Vector3(w * 0.5, y * 0.5, 0.18 + k * 0.62), Vector3(w, y, 0.62))


# A lamp head on a pole's arm, looking down and in (-z); lit: 0 steady, 1 buzzes, 2 half dead, -1 dead.
static func flood(r: PlaceMesh, p: Vector3, lit: float, pitch := 38.0, yaw := 0.0, roll := 0.0) -> void:
	r.push(p, yaw, -pitch, roll)
	r.vary(Color(0.42, 0.40, 0.37), 0.08)
	r.soft(Vector3(0, 0, 0.05), Vector3(0.62, 0.46, 0.20), 0.03, "paint")
	r.soft(Vector3(0, 0, 0.22), Vector3(0.30, 0.26, 0.16), 0.03, "paint")
	r.box(Vector3(-0.35, 0.22, -0.16), Vector3(0.35, 0.25, 0.10), "paint")
	r.push(Vector3(0, 0, -0.056), 180)
	if lit >= 0.0:
		r.col = Color(1.0, 0.94, 0.80)
		r.uv2 = Vector2(lit, r.rng.randf() * 6.0)
		r.quad(Vector3(-0.27, -0.19, 0), Vector3(0.27, -0.19, 0), Vector3(0.27, 0.19, 0), Vector3(-0.27, 0.19, 0), "neon", Rect2(0, 0, 1, 1))
		r.uv2 = Vector2.ZERO
	else:
		r.tint(0.10)
		r.quad(Vector3(-0.27, -0.19, 0), Vector3(0.27, -0.19, 0), Vector3(0.27, 0.19, 0), Vector3(-0.27, 0.19, 0), "paint")
	r.pop()
	r.plain()
	r.pop()


# A cable that hangs from a to b.
static func cable(r: PlaceMesh, a: Vector3, b: Vector3, sag := 0.5, rad := 0.012) -> void:
	r.tint(0.09, 0.085, 0.08)
	r.tube(r.swag(a, b, sag, 10), rad, "rubber", 4)
	r.plain()


# A picnic table 1.8 m long (x).
static func picnic(r: PlaceMesh, p: Vector3, yaw: float, c := TIMBER, tipped := false) -> void:
	r.push(p + (Vector3(0, 0.72, 0) if tipped else Vector3.ZERO), yaw, 92.0 if tipped else 0.0)
	for i in 5:
		beam(r, Vector3(-0.92, 0.74, -0.30 + i * 0.15), Vector3(0.92, 0.74, -0.30 + i * 0.15), 0.04, 0.14, c)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			beam(r, Vector3(-0.92, 0.44, s * (0.62 + i * 0.15)), Vector3(0.92, 0.44, s * (0.62 + i * 0.15)), 0.04, 0.14, c)
		beam(r, Vector3(s * 0.66, 0.40, -0.80), Vector3(s * 0.66, 0.40, 0.80), 0.09, 0.045, c * 0.9)
		beam(r, Vector3(s * 0.66, 0.0, -0.62), Vector3(s * 0.66, 0.72, -0.18), 0.09, 0.045, c * 0.9)
		beam(r, Vector3(s * 0.66, 0.0, 0.62), Vector3(s * 0.66, 0.72, 0.18), 0.09, 0.045, c * 0.9)
	r.solid(Vector3(0, 0.38, 0), Vector3(1.84, 0.76, 1.7))
	r.pop()
