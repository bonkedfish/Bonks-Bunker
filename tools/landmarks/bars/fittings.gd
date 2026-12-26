# BarFittings - D-218 the working parts of the raider bars: counters with four different fronts, back bars, taps, pool tables, hanging lamps, washrooms,
# kegs, brooms, boards nailed over windows, sandbags, dummies, boots and hats, cartridges in pint glasses.
# Drawn in the frame they are pushed to (front = -z, y 0 = floor). Depends on: BarMesh, casino/small.gd, casino/shell.gd (glows), seating.gd.
extends RefCounted

const Small := preload("res://tools/landmarks/casino/small.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const GLASS := [Color(0.62, 0.26, 0.05), Color(0.10, 0.30, 0.10), Color(0.72, 0.68, 0.58), Color(0.75, 0.42, 0.08), Color(0.35, 0.05, 0.05), Color(0.12, 0.28, 0.48), Color(0.80, 0.60, 0.20), Color(0.20, 0.10, 0.05)]


# A counter from a to b (floor points); guests stand on `side` (+1: at +x when z grows from a to b). Drawn in a frame with z along it and x to the guests.
# front: copper (riveted sheets), stave (barrel staves), case (glass display of guns), tin (corrugated with a plank rail).
static func counter(r: BarMesh, a: Vector3, b: Vector3, side: float, front: String, c := Color.WHITE, top := "top", top_c := Color.WHITE) -> void:
	var L := a.distance_to(b)
	r.push(a, rad_to_deg(atan2(b.x - a.x, b.z - a.z)))
	r.solid(Vector3(0, 0.55, L * 0.5), Vector3(0.78, 1.1, L))
	if side < 0:  # turn the drawing round instead of mirroring it
		r.push(Vector3(0, 0, L), 180)
	r.tint(0.62, 0.52, 0.45)
	r.box(Vector3(-0.32, 0.0, 0.03), Vector3(0.26, 1.04, L - 0.03), "walnut")
	r.col = Color(0.10, 0.08, 0.07)
	r.box(Vector3(0.24, 0.0, 0.0), Vector3(0.30, 0.12, L), "paint")
	r.col = top_c
	r.soft(Vector3(0.02, 1.075, L * 0.5), Vector3(0.88, 0.07, L + 0.16), 0.022, top)
	r.plain()
	var n := maxi(2, roundi(L / 0.95))
	match front:
		"copper":
			for i in n:
				var z0 := L * i / n
				var z1 := L * (i + 1) / n
				r.vary(c, 0.16)
				r.soft(Vector3(0.295, 0.56, (z0 + z1) * 0.5), Vector3(0.03, 0.86, z1 - z0 - 0.02), 0.010, "copper")
				r.plain()
				r.box(Vector3(0.30, 0.10, z0 - 0.035), Vector3(0.335, 1.03, z0 + 0.035), "copper")
				for j in 7:
					for s: float in [-0.022, 0.022]:
						r.push(Vector3(0.335, 0.17 + j * 0.13, z0 + s), 0, 0, -90)
						r.turned(Vector3.ZERO, [[0.009, 0.0], [0.006, 0.006], [0.0, 0.008]], "brass", 6)
						r.pop()
			r.box(Vector3(0.28, 0.98, 0), Vector3(0.36, 1.035, L), "copper")
		"stave":
			var m := roundi(L / 0.105)
			for i in m:
				r.vary(c, 0.2)
				var z := L * (i + 0.5) / m
				r.tube(PackedVector3Array([Vector3(0.27, 0.10, z), Vector3(0.325, 0.35, z), Vector3(0.345, 0.57, z), Vector3(0.325, 0.80, z), Vector3(0.27, 1.04, z)]), 0.052, "barnwood", 6)
			r.plain()
			for y: float in [0.22, 0.43, 0.72, 0.93]:
				r.box(Vector3(0.33 + (0.05 if y > 0.3 and y < 0.9 else 0.03), y - 0.022, 0.0), Vector3(0.345 + (0.06 if y > 0.3 and y < 0.9 else 0.035), y + 0.022, L), "iron")
		"case":
			r.col = c
			for i in n + 1:
				var z := clampf(L * i / n, 0.03, L - 0.03)
				r.box(Vector3(0.26, 0.0, z - 0.03), Vector3(0.345, 1.04, z + 0.03), "iron")
			r.box(Vector3(0.26, 0.38, 0.0), Vector3(0.34, 0.44, L), "iron")
			r.tint(0.36, 0.05, 0.045)
			r.box(Vector3(0.258, 0.44, 0.0), Vector3(0.262, 1.03, L), "velvet")
			r.plain()
			r.quad(Vector3(0.335, 0.44, L), Vector3(0.335, 0.44, 0.0), Vector3(0.335, 1.03, 0.0), Vector3(0.335, 1.03, L), "glass")
			r.box(Vector3(0.27, 1.022, 0.1), Vector3(0.30, 1.036, L - 0.1), "tube")
			for i in n:
				r.col = c * (0.9 + 0.2 * float(i % 2))
				r.soft(Vector3(0.295, 0.25, L * (i + 0.5) / n), Vector3(0.03, 0.22, L / n - 0.12), 0.01, "paint")
		_:
			r.col = c
			r.quad(Vector3(0.285, 0.10, L), Vector3(0.285, 0.10, 0.0), Vector3(0.285, 1.04, 0.0), Vector3(0.285, 1.04, L), "tin", Rect2(0, 0, L, 0.94))
			for i in n + 1:
				r.vary(Color(0.8, 0.6, 0.42), 0.15)
				r.soft(Vector3(0.305, 0.55, clampf(L * i / n, 0.05, L - 0.05)), Vector3(0.05, 0.98, 0.10), 0.01, "barnwood")
			r.tint(0.72, 0.54, 0.38)
			r.soft(Vector3(0.31, 0.97, L * 0.5), Vector3(0.055, 0.12, L), 0.01, "barnwood")
	r.plain()
	r.pipe(Vector3(0.52, 0.20, 0.15), Vector3(0.52, 0.20, L - 0.15), 0.024, "brass" if front != "case" else "iron", 8, true)
	for i in n + 1:
		var z := lerpf(0.25, L - 0.25, float(i) / n)
		r.pipe(Vector3(0.30, 0.24, z), Vector3(0.52, 0.20, z), 0.012, "iron", 5)
	if side < 0:
		r.pop()
	r.pop()


# Left-behinds along a counter: glasses, ashtrays, bottles, rings. y = its top.
static func leftovers(r: BarMesh, a: Vector3, b: Vector3, y: float, n: int, spread := 0.18) -> void:
	for i in n:
		var p := a.lerp(b, (i + 0.5 + r.rng.randf_range(-0.3, 0.3)) / n) + Vector3(r.rng.randf_range(-spread, spread), y, r.rng.randf_range(-spread, spread) * 0.4)
		var u := r.rng.randf()
		if u < 0.45:
			Small.glass(r, p, r.rng.randi() % 3, r.rng.randf_range(0.05, 0.8))
		elif u < 0.6:
			Small.ashtray(r, p, r.rng)
		elif u < 0.85:
			Small.bottle(r, p, GLASS[r.rng.randi() % GLASS.size()], r.rng.randf_range(0.23, 0.31), 0.033)
		else:
			Small.nuts(r, p, r.rng)


static func bottle_row(r: BarMesh, a: Vector3, b: Vector3, full := 0.7) -> void:
	var L := a.distance_to(b)
	var t := 0.06
	while t < L - 0.05:
		if r.rng.randf() < full:
			Small.bottle(r, a.lerp(b, t / L), GLASS[r.rng.randi() % GLASS.size()], r.rng.randf_range(0.23, 0.33), r.rng.randf_range(0.032, 0.042))
		t += r.rng.randf_range(0.09, 0.17)


static func taps(r: BarMesh, p: Vector3, yaw: float, n: int, mat := "brass", names := []) -> void:
	r.push(p, yaw)
	r.turned(Vector3.ZERO, [[0.07, 0.0], [0.05, 0.04], [0.04, 0.30], [0.055, 0.34]], mat, 12)
	var w := n * 0.13
	r.pipe(Vector3(-w * 0.5, 0.35, 0), Vector3(w * 0.5, 0.35, 0), 0.042, mat, 10, true)
	for i in n:
		var x := -w * 0.5 + 0.13 * (i + 0.5)
		r.tube(PackedVector3Array([Vector3(x, 0.35, 0), Vector3(x, 0.34, -0.09), Vector3(x, 0.25, -0.10)]), 0.011, mat, 6)
		r.col = [Color(0.6, 0.08, 0.06), Color(0.85, 0.66, 0.2), Color(0.1, 0.32, 0.18), Color(0.8, 0.78, 0.7), Color(0.12, 0.16, 0.36)][i % 5]
		r.turned(Vector3(x, 0.38, -0.02), [[0.010, 0.0], [0.020, 0.09], [0.024, 0.18], [0.0, 0.195]], "paint", 8)
		r.plain()
		if i < names.size():
			r.put_sign("Tap_%d_%d" % [r.k.root.get_child_count(), i], {"text": names[i], "style": "stencil", "size": 4, "color": [0.95, 0.92, 0.8], "visible_m": 9.0}, Vector3(x, 0.48, -0.048), 180)
	r.pop()


static func pool_table(r: BarMesh, p: Vector3, yaw: float, felt: Color, wood: Color, balls := true, solid := true) -> void:
	r.push(p, yaw)
	r.col = wood
	r.soft(Vector3(0, 0.62, 0), Vector3(1.42, 0.24, 2.54), 0.03, "walnut")
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.66, 0.79, 0), Vector3(0.15, 0.07, 2.56), 0.02, "walnut")
		r.soft(Vector3(0, 0.79, s * 1.22), Vector3(1.44, 0.07, 0.15), 0.02, "walnut")
		for z: float in [-0.95, 0.95]:
			r.turned(Vector3(s * 0.5, 0, z), [[0.07, 0.0], [0.085, 0.03], [0.05, 0.10], [0.085, 0.30], [0.10, 0.42], [0.075, 0.50]], "walnut", 12)
	r.col = felt
	r.box(Vector3(-0.60, 0.74, -1.16), Vector3(0.60, 0.762, 1.16), "cloth")
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.585, 0.782, 0), Vector3(0.05, 0.045, 2.2), 0.015, "cloth")
		r.soft(Vector3(0, 0.782, s * 1.145), Vector3(1.06, 0.045, 0.05), 0.015, "cloth")
	r.plain()
	for q: Vector2 in [Vector2(-0.6, -1.16), Vector2(0.6, -1.16), Vector2(-0.62, 0), Vector2(0.62, 0), Vector2(-0.6, 1.16), Vector2(0.6, 1.16)]:
		r.turned(Vector3(q.x, 0.79, q.y), [[0.066, 0.0], [0.066, 0.038], [0.045, 0.042], [0.045, 0.036]], "brass", 12)
		r.turned(Vector3(q.x, 0.79, q.y), [[0.052, 0.0], [0.052, 0.040], [0.0, 0.040]], "black", 10)
	if balls:
		for i in 9:
			r.col = [Color(0.8, 0.6, 0.1), Color(0.1, 0.16, 0.5), Color(0.62, 0.06, 0.05), Color(0.3, 0.08, 0.36), Color(0.8, 0.32, 0.06), Color(0.06, 0.34, 0.16), Color(0.35, 0.06, 0.05), Color(0.03, 0.03, 0.03), Color(0.86, 0.82, 0.7)][i]
			ball(r, Vector3(r.rng.randf_range(-0.5, 0.5), 0.79, r.rng.randf_range(-1.0, 1.0)), 0.028)
	r.plain()
	if solid:
		r.solid(Vector3(0, 0.41, 0), Vector3(1.42, 0.82, 2.54))
	r.pop()


static func ball(r: BarMesh, c: Vector3, rad: float, mat := "bottles") -> void:
	r.turned(c, [[0.0, -rad], [rad * 0.7, -rad * 0.7], [rad, 0.0], [rad * 0.7, rad * 0.7], [0.0, rad]], mat, 10)


# An egg shape by its half sizes, turned (degrees): heads, humps, bellies.
static func blob(r: BarMesh, c: Vector3, half: Vector3, mat: String, pitch := 0.0, yaw := 0.0) -> void:
	var keep := r.frame
	r.frame = keep * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0)).scaled_local(half), c)
	var prof := []
	for i in 11:
		var a := PI * i / 10.0 - PI * 0.5
		prof.append([cos(a), sin(a)])
	r.turned(Vector3.ZERO, prof, mat, 18)
	r.frame = keep


static func cue(r: BarMesh, a: Vector3, b: Vector3) -> void:
	r.tint(0.85, 0.66, 0.42)
	r.tube(PackedVector3Array([a, a.lerp(b, 0.4)]), 0.014, "walnut", 6)
	r.tube(PackedVector3Array([a.lerp(b, 0.4), b]), 0.008, "oak", 6)
	r.plain()


# Hanging lamp at p (the shade's rim), cord up to `top`. kind: bell (metal shade), pool (long green box), bare, cage, lantern. c = its light.
static func lamp(r: BarMesh, p: Vector3, top: float, kind: String, c := Color(1.0, 0.6, 0.28), mat := "iron", haze := 0.07) -> void:
	r.pipe(Vector3(p.x, p.y + 0.1, p.z), Vector3(p.x, top, p.z), 0.006, "black", 4)
	match kind:
		"bell":
			r.turned(p, [[0.22, 0.0], [0.20, 0.05], [0.09, 0.14], [0.05, 0.19], [0.03, 0.26]], mat, 18)
			r.turned(p, [[0.215, 0.0], [0.09, 0.12], [0.0, 0.14]], "lamp", 14, true)
		"bare", "cage":
			r.turned(p, [[0.022, 0.05], [0.022, 0.14], [0.012, 0.16]], "black", 8)
			r.turned(p, [[0.0, -0.06], [0.036, -0.03], [0.042, 0.0], [0.022, 0.055]], "lamp", 10)
			if kind == "cage":
				for i in 6:
					var a := TAU * i / 6.0
					r.tube(PackedVector3Array([p + Vector3(sin(a) * 0.03, 0.08, cos(a) * 0.03), p + Vector3(sin(a) * 0.08, 0.0, cos(a) * 0.08), p + Vector3(sin(a) * 0.02, -0.12, cos(a) * 0.02)]), 0.004, "iron", 4)
				r.ring(p, 0.08, 0.004, "iron", 12, Basis(), 4)
		"lantern":
			r.turned(p, [[0.09, -0.16], [0.09, -0.12], [0.07, -0.11]], "iron", 12)
			r.turned(p, [[0.065, -0.11], [0.08, -0.03], [0.055, 0.05]], "lamp_soft", 12)
			r.turned(p, [[0.06, 0.05], [0.07, 0.06], [0.03, 0.11], [0.0, 0.12]], "iron", 12)
	if haze > 0.0 and kind == "bell":
		Glow.cone(r, p, 0.2, 0.75, 1.7, Color(c.r, c.g, c.b, haze))
	r.plain()


static func wall_lamp(r: BarMesh, c: Vector3, n: Vector3, glow: Color, mat := "brass") -> void:
	var x := Vector3.UP.cross(n)
	var keep := r.frame
	r.frame = keep * Transform3D(Basis(x, Vector3.UP, n), c)
	r.box(Vector3(-0.05, -0.12, 0.0), Vector3(0.05, 0.12, 0.02), mat)
	r.tube(PackedVector3Array([Vector3(0, -0.05, 0.02), Vector3(0, -0.07, 0.10), Vector3(0, 0.0, 0.13)]), 0.010, mat, 6)
	r.turned(Vector3(0, 0.0, 0.13), [[0.05, 0.0], [0.09, 0.14]], mat, 12)
	r.turned(Vector3(0, 0.02, 0.13), [[0.045, 0.0], [0.075, 0.10], [0.0, 0.12]], "lamp", 10)
	r.col = glow
	r.uv2 = Vector2.ZERO
	r.quad(Vector3(-0.8, -0.75, 0.012), Vector3(0.8, -0.75, 0.012), Vector3(0.8, 1.35, 0.012), Vector3(-0.8, 1.35, 0.012), "glow", Rect2(0, 0, 1, 1))
	r.plain()
	r.frame = keep


# A sagging string of bulbs.
static func string_lights(r: BarMesh, a: Vector3, b: Vector3, sag: float, n: int, c := Color(1.0, 0.66, 0.28), rad := 0.028) -> void:
	r.tube(r.swag(a, b, sag, 14), 0.005, "black", 4)
	var at := PackedVector3Array()
	for q in r.swag(a, b, sag, n):
		at.append(q - Vector3.UP * 0.04)
	r.bulbs(at, rad, 0.0, c)


static func neon_text(r: BarMesh, text: String, font: String, h: float, c: Vector3, yaw: float, col: Color, buzz := 1.0, halo := 0.3, back := 0.05) -> float:
	r.push(c, yaw)
	r.col = Color.WHITE
	r.col = Color(col.r, col.g, col.b, 1.0)
	r.uv2 = Vector2(buzz, r.rng.randf() * 6.0)
	var w := r.letters(text, font, h, 0.03, Transform3D(Basis(), Vector3(0, 0, back)), "neon", "black")
	r.plain()
	Glow.halo(r, Vector3(0, 0, 0.012), Vector3.RIGHT, w * 1.35 + h, h * 3.0, Color(col.r, col.g, col.b, halo))
	r.pop()
	return w


static func toilet_stalls(r: BarMesh, p: Vector3, yaw: float, n: int, c: Color, one_out := -1) -> void:
	r.push(p, yaw)
	for i in n + 1:
		r.vary(c, 0.05)
		if i > 0 or n > 0:
			r.soft(Vector3(i * 1.08, 1.12, 0.05), Vector3(0.03, 1.80, 1.45), 0.008, "paint")
		r.solid(Vector3(i * 1.08, 1.0, 0.05), Vector3(0.05, 2.0, 1.45))
		r.pipe(Vector3(i * 1.08, 0, -0.66), Vector3(i * 1.08, 0.24, -0.66), 0.014, "steel", 6)
	r.pipe(Vector3(0, 2.04, -0.66), Vector3(n * 1.08, 2.04, -0.66), 0.02, "steel", 6, true)
	for i in n:
		var x := i * 1.08 + 0.54
		if i == one_out:
			r.tint(0.8, 0.62, 0.45)
			for s: float in [-28.0, 24.0]:
				r.soft(Vector3(x, 1.1, -0.70), Vector3(1.05, 0.13, 0.025), 0.006, "barnwood", 0, 0, s)
		else:
			r.vary(c, 0.07)
			var open := r.rng.randf_range(20, 75)
			r.push(Vector3(x - 0.45, 1.12, -0.67), open)
			r.soft(Vector3(0.36, 0, 0), Vector3(0.72, 1.6, 0.025), 0.007, "paint")
			r.pop()
		toilet(r, Vector3(x, 0, 0.40))
	r.plain()
	r.pop()


static func toilet(r: BarMesh, p: Vector3) -> void:
	r.push(p)
	r.vary(Color(0.8, 0.78, 0.70), 0.06)
	r.turned(Vector3(0, 0, -0.05), [[0.11, 0.0], [0.09, 0.12], [0.13, 0.24], [0.185, 0.36], [0.19, 0.39], [0.13, 0.39], [0.10, 0.28], [0.0, 0.26]], "paint", 16)
	r.soft(Vector3(0, 0.58, 0.20), Vector3(0.40, 0.36, 0.17), 0.025, "paint")
	r.soft(Vector3(0, 0.775, 0.20), Vector3(0.43, 0.035, 0.20), 0.012, "paint")
	r.tint(0.3, 0.2, 0.13)
	r.turned(Vector3(0, 0.395, -0.05), [[0.12, 0.0], [0.195, 0.0], [0.195, 0.018], [0.12, 0.018]], "walnut", 16)
	r.plain()
	r.solid(Vector3(0, 0.38, 0.05), Vector3(0.4, 0.76, 0.55))
	r.pop()


static func sinks(r: BarMesh, p: Vector3, yaw: float, n: int, c := Color(0.78, 0.76, 0.68)) -> void:
	r.push(p, yaw)
	for i in n:
		var x := i * 0.8
		r.vary(c, 0.05)
		r.soft(Vector3(x, 0.82, -0.02), Vector3(0.52, 0.16, 0.42), 0.04, "paint")
		r.turned(Vector3(x, 0.9, -0.04), [[0.18, 0.004], [0.15, -0.04], [0.02, -0.07]], "steel", 14, true)
		r.plain()
		r.pipe(Vector3(x, 0.0, 0.10), Vector3(x, 0.75, 0.06), 0.025, "steel", 8)
		r.tube(PackedVector3Array([Vector3(x, 0.90, 0.14), Vector3(x, 1.03, 0.14), Vector3(x, 1.06, 0.04), Vector3(x, 1.02, 0.0)]), 0.012, "steel", 6)
		r.soft(Vector3(x, 1.52, 0.17), Vector3(0.50, 0.70, 0.02), 0.008, "walnut")
		r.quad(Vector3(x + 0.22, 1.2, 0.155), Vector3(x - 0.22, 1.2, 0.155), Vector3(x - 0.22, 1.84, 0.155), Vector3(x + 0.22, 1.84, 0.155), "mirror")
		r.solid(Vector3(x, 0.45, 0), Vector3(0.5, 0.9, 0.4))
	r.pop()


static func keg(r: BarMesh, p: Vector3, c := Color(0.8, 0.8, 0.8), solid := true) -> void:
	r.push(p, r.rng.randf() * 360)
	r.vary(c, 0.14)
	r.turned(Vector3.ZERO, [[0.185, 0.0], [0.20, 0.015], [0.19, 0.05], [0.205, 0.09], [0.205, 0.19], [0.215, 0.20], [0.215, 0.215], [0.205, 0.225], [0.205, 0.36], [0.215, 0.37], [0.215, 0.385], [0.205, 0.395], [0.205, 0.50], [0.18, 0.54], [0.18, 0.60], [0.165, 0.60], [0.16, 0.545], [0.0, 0.55]], "steel", 18)
	r.plain()
	r.turned(Vector3(0, 0.55, 0), [[0.03, 0.0], [0.03, 0.03], [0.0, 0.035]], "brass", 8)
	r.pop()
	if solid:
		r.solid_round(p, 0.21, 0.6)


# Planks nailed across a window's inside, between s0 and s1 on wall face w.
static func boards(r: BarMesh, w: Array, s0: float, s1: float, y0: float, y1: float, n: int) -> void:
	var n3 := BarMesh.wall_pt(w[0], 0, w[2], 0, 0, 1.0)
	var yaw := rad_to_deg(atan2(n3.x, n3.z))
	for i in n:
		r.vary(Color(0.82, 0.62, 0.44), 0.2)
		var y := lerpf(y0, y1, (i + 0.5) / n) + r.rng.randf_range(-0.07, 0.07)
		var c := BarMesh.wall_pt(w[0], w[1], w[2], (s0 + s1) * 0.5 + r.rng.randf_range(-0.1, 0.1), y, 0.05 + 0.028 * (i % 2))
		r.soft(c, Vector3(s1 - s0 + r.rng.randf_range(0.1, 0.5), r.rng.randf_range(0.13, 0.2), 0.026), 0.006, "barnwood", yaw, 0, r.rng.randf_range(-7, 7))
	r.plain()


# A wall of sandbags along points (floor), `rows` high.
static func sandbags(r: BarMesh, pts: Array, rows: int, c := Color(0.62, 0.53, 0.38)) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var L := a.distance_to(b)
		var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
		var n := maxi(1, roundi(L / 0.50))
		for row in rows:
			for j in n - (row % 2 if n > 2 else 0):
				var q := a.lerp(b, (j + 0.5 + 0.5 * (row % 2)) / n)
				r.vary(c, 0.14)
				r.soft(q + Vector3(r.rng.randf_range(-0.03, 0.03), 0.085 + row * 0.155, r.rng.randf_range(-0.03, 0.03)), Vector3(0.33, 0.185, L / n + 0.03), 0.075, "cloth", yaw + r.rng.randf_range(-6, 6), 0, r.rng.randf_range(-4, 4))
		var m := (a + b) * 0.5
		r.solid(m + Vector3(0, rows * 0.155 * 0.5 + 0.01, 0), Vector3(0.36, rows * 0.155 + 0.03, L), yaw)
	r.plain()


# A shop dummy: pose "stand" or "sit" (hips at y 0.75 on a stool). c = its clothes.
static func dummy(r: BarMesh, p: Vector3, yaw: float, pose := "stand", c := Color(0.35, 0.2, 0.14), hat := true) -> void:
	r.push(p, yaw)
	var hip := 0.95 if pose == "stand" else 0.86
	var skin := Color(0.72, 0.62, 0.50)
	r.col = c
	r.turned(Vector3(0, hip, 0), [[0.12, -0.06], [0.165, 0.0], [0.13, 0.16], [0.155, 0.32], [0.18, 0.42], [0.13, 0.50], [0.055, 0.54]], "cloth", 14)
	r.col = skin
	r.turned(Vector3(0, hip + 0.52, 0), [[0.05, 0.0], [0.045, 0.07], [0.075, 0.12], [0.098, 0.20], [0.092, 0.28], [0.05, 0.345], [0.0, 0.355]], "paint", 14)
	for s: float in [-1.0, 1.0]:
		r.col = c * 0.6
		if pose == "stand":
			r.tube(PackedVector3Array([Vector3(s * 0.09, hip, 0), Vector3(s * 0.10, 0.48, -0.01), Vector3(s * 0.10, 0.06, 0)]), 0.062, "cloth", 9)
			r.soft(Vector3(s * 0.10, 0.045, -0.05), Vector3(0.09, 0.09, 0.26), 0.035, "leather")
		else:
			r.tube(PackedVector3Array([Vector3(s * 0.09, hip, 0), Vector3(s * 0.11, hip - 0.03, -0.40), Vector3(s * 0.11, hip - 0.45, -0.38)]), 0.062, "cloth", 9)
			r.soft(Vector3(s * 0.11, hip - 0.49, -0.43), Vector3(0.09, 0.09, 0.26), 0.035, "leather")
		r.col = c
		var el := Vector3(s * 0.26, hip + 0.20, -0.02 if pose == "stand" else -0.14)
		r.tube(PackedVector3Array([Vector3(s * 0.18, hip + 0.42, 0), el]), 0.045, "cloth", 8)
		r.col = skin
		r.tube(PackedVector3Array([el, Vector3(s * (0.27 if pose == "stand" else 0.18), hip + (-0.02 if pose == "stand" else 0.22), -0.05 if pose == "stand" else -0.36)]), 0.032, "paint", 8)
	if hat:
		put_hat(r, Vector3(0, hip + 0.80, 0), 0.0, Color(0.32, 0.2, 0.12))
	r.plain()
	r.pop()


static func put_hat(r: BarMesh, p: Vector3, yaw := 0.0, c := Color(0.55, 0.38, 0.22), pitch := 0.0) -> void:
	r.push(p, yaw, pitch)
	r.vary(c, 0.15)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.19, 0.03], [0.215, 0.05], [0.19, 0.04], [0.10, 0.012], [0.102, 0.07], [0.088, 0.125], [0.05, 0.135], [0.0, 0.112]], "cloth", 16)
	r.tint(0.1, 0.07, 0.05)
	r.turned(Vector3(0, 0.014, 0), [[0.106, 0.0], [0.108, 0.022], [0.10, 0.022]], "leather", 14)
	r.plain()
	r.pop()


static func boot(r: BarMesh, p: Vector3, yaw: float, c := Color(0.32, 0.2, 0.12), pitch := 0.0) -> void:
	r.push(p, yaw, pitch)
	r.vary(c, 0.25)
	r.soft(Vector3(0, 0.045, -0.06), Vector3(0.092, 0.085, 0.27), 0.036, "leather")
	r.turned(Vector3(0, 0.05, 0.035), [[0.048, 0.0], [0.045, 0.06], [0.056, 0.20], [0.058, 0.27], [0.050, 0.27], [0.046, 0.16]], "leather", 10)
	r.tint(0.05, 0.045, 0.04)
	r.soft(Vector3(0, 0.0, -0.06), Vector3(0.098, 0.022, 0.28), 0.01, "leather")
	r.soft(Vector3(0, -0.008, 0.045), Vector3(0.08, 0.04, 0.07), 0.01, "leather")
	r.plain()
	r.pop()


# A pint glass full of cartridges.
static func ammo_pint(r: BarMesh, p: Vector3, c := Color(0.86, 0.6, 0.26)) -> void:
	r.col = Color(0.36, 0.38, 0.36)
	r.turned(p, [[0.032, 0.0], [0.043, 0.15], [0.040, 0.15]], "bottles", 10)
	r.col = Color(c.r * 0.7, c.g * 0.6, c.b * 0.6)
	r.turned(p, [[0.030, 0.004], [0.040, 0.12], [0.0, 0.125]], "brass", 8)
	for i in 5:
		var a := r.rng.randf() * TAU
		r.col = c
		r.push(p + Vector3(sin(a) * 0.02, 0.125, cos(a) * 0.02), rad_to_deg(a), r.rng.randf_range(10, 60))
		r.turned(Vector3.ZERO, [[0.006, 0.0], [0.006, 0.026], [0.003, 0.036], [0.0, 0.038]], "brass", 6)
		r.pop()
	r.plain()


static func ammo_box(r: BarMesh, p: Vector3, yaw: float, c := Color(0.30, 0.34, 0.22), solid := false) -> void:
	r.push(p, yaw)
	r.vary(c, 0.1)
	r.soft(Vector3(0, 0.10, 0), Vector3(0.30, 0.18, 0.16), 0.012, "paint")
	r.soft(Vector3(0, 0.20, 0), Vector3(0.315, 0.035, 0.175), 0.01, "paint")
	r.plain()
	r.tube(PackedVector3Array([Vector3(-0.06, 0.215, 0), Vector3(-0.05, 0.245, 0), Vector3(0.05, 0.245, 0), Vector3(0.06, 0.215, 0)]), 0.007, "iron", 5)
	r.pop()
	if solid:
		r.solid(p + Vector3(0, 0.11, 0), Vector3(0.3, 0.22, 0.17), yaw)


# Trodden mess: papers, caps, glass, planks' splinters.
static func mess(r: BarMesh, c: Vector3, rad: float, n: int) -> void:
	Small.floor_bits(r, c.x, c.y, c.z, rad, n, r.rng)
	for i in n / 2:
		var a := r.rng.randf() * TAU
		var q := c + Vector3(sin(a), 0, cos(a)) * sqrt(r.rng.randf()) * rad
		var u := r.rng.randf()
		if u < 0.5:
			r.col = GLASS[r.rng.randi() % 3]
			r.bx(q + Vector3(0, 0.006, 0), Vector3(r.rng.randf_range(0.02, 0.06), 0.006, r.rng.randf_range(0.02, 0.05)), "bottles", r.rng.randf() * 360, 0, 6)
		elif u < 0.8:
			r.vary(Color(0.7, 0.54, 0.4), 0.2)
			r.bx(q + Vector3(0, 0.012, 0), Vector3(r.rng.randf_range(0.02, 0.07), 0.014, r.rng.randf_range(0.12, 0.4)), "barnwood", r.rng.randf() * 360)
		else:
			r.push(q + Vector3(0, 0.035, 0), r.rng.randf() * 360, 90)
			Small.bottle(r, Vector3.ZERO, GLASS[r.rng.randi() % 4], 0.27, 0.034)
			r.pop()
	r.plain()
