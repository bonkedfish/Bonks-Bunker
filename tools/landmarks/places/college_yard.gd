# PlaceCollegeYard - D-227 the grounds of a college where people live: mural {w, h, y0} (cranes over the river, corn, a sun, painted by a class), sun_shade {w, y} (steel louvres over a row of windows),
# watch_post (planks and tin on scaffolding, sandbags, a chair, a lamp: for a flat roof), ladder_up {h} (a wall ladder pulled up at night), patch_fence {w} (doors, pallets, bed frames, tin between posts),
# scarecrow, sheet_sign {w, h, y, text} (a bed sheet hung from the roof), clothes_post, roof_flue {h} (the pipe of the stove below), fire_ring. Front = -z, wall at +z, y 0 = ground. Depends on: PlaceMesh, college_rooms.gd (seat).
extends RefCounted

const Rooms := preload("res://tools/landmarks/places/college_rooms.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"mural": _mural(r, o)
		"sun_shade": _shade(r, o)
		"watch_post": _post(r)
		"ladder_up": _ladder(r, o)
		"patch_fence": _patch_fence(r, o)
		"scarecrow": _scarecrow(r)
		"sheet_sign": _sheet_sign(r, o)
		"clothes_post":
			r.c3([0.42, 0.33, 0.22], 0.08)
			r.pipe(Vector3(0, -0.3, -2.1), Vector3(0, 2.25, -2.1), 0.05, "plank", 7); r.pipe(Vector3(0, -0.3, 2.1), Vector3(0, 2.25, 2.1), 0.05, "plank", 7)
			r.pipe(Vector3(0, 2.18, -2.4), Vector3(0, 2.18, 2.4), 0.035, "plank", 7)
		"roof_flue": _flue(r, o)
		"fire_ring": _ring(r)
		_: return false
	r.plain()
	return true


static func _flat(r: PlaceMesh, pts: Array, z: float, c: Color, by := 0.05) -> void:  # a painted polygon [x, y] on the wall, corners the other way round are turned
	var area := 0.0
	for i in pts.size():
		area += (pts[i] as Vector2).cross(pts[(i + 1) % pts.size()])
	var q := pts.duplicate()
	if area > 0.0:
		q.reverse()
	r.vary(c, by)
	r.face(q.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, z)), "paint")


static func _mural(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.h); var y0 := float(o.get("y0", 0.9)); var a := -w * 0.5
	var sky := [Color(0.62, 0.36, 0.20), Color(0.68, 0.46, 0.24), Color(0.66, 0.54, 0.34), Color(0.46, 0.50, 0.46), Color(0.26, 0.38, 0.46), Color(0.17, 0.28, 0.40)]
	for i in 6:  # evening, in the six colours the paint shop had
		var y := y0 + h * (0.30 + 0.70 * i / 6.0)
		_flat(r, [Vector2(a, y), Vector2(-a, y), Vector2(-a, y + h * 0.7 / 6.0), Vector2(a, y + h * 0.7 / 6.0)], -0.004, sky[i], 0.03)
	var sun := Vector2(-w * 0.12, y0 + h * 0.36)
	for i in 14:  # rays
		var t := PI * (i + 0.25) / 14.0
		var L := h * 0.50
		_flat(r, [sun, sun + Vector2(cos(t), sin(t)) * L, sun + Vector2(cos(t + 0.10), sin(t + 0.10)) * L], -0.007, Color(0.74, 0.56, 0.24))
	var disc: Array = []
	for i in 17:
		disc.append(sun + Vector2(cos(PI * i / 16.0), sin(PI * i / 16.0)) * h * 0.24)
	_flat(r, disc, -0.010, Color(0.80, 0.62, 0.22), 0.0)
	var hills: Array = []  # each strip as thin quads, so that nothing has to be convex
	for i in 24:
		var x0 := a + w * i / 24.0; var x1 := a + w * (i + 1) / 24.0
		var t := func(x: float) -> float: return y0 + h * (0.36 + 0.07 * sin(x * 1.1) + 0.04 * sin(x * 2.7 + 1.0))
		_flat(r, [Vector2(x0, y0 + h * 0.2), Vector2(x1, y0 + h * 0.2), Vector2(x1, t.call(x1)), Vector2(x0, t.call(x0))], -0.013, Color(0.22, 0.27, 0.17), 0.02)
		var b := func(x: float, k: float) -> float: return y0 + h * (0.20 + k + 0.03 * sin(x * 1.7))
		_flat(r, [Vector2(x0, b.call(x0, -0.05)), Vector2(x1, b.call(x1, -0.05)), Vector2(x1, b.call(x1, 0.05)), Vector2(x0, b.call(x0, 0.05))], -0.019, Color(0.36, 0.48, 0.54), 0.05)  # the Platte
		_flat(r, [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, b.call(x1, -0.03)), Vector2(x0, b.call(x0, -0.03))], -0.016, Color(0.40, 0.31, 0.15), 0.03)
	for i in int(w / 0.34):  # corn along the foot, taller to the sides
		var x := a + 0.17 + 0.34 * i; var top := y0 + h * (0.20 + 0.26 * absf(x) / (w * 0.5)) * r.rng.randf_range(0.9, 1.1)
		_flat(r, [Vector2(x - 0.018, y0), Vector2(x + 0.018, y0), Vector2(x + 0.012, top), Vector2(x - 0.012, top)], -0.022, Color(0.25, 0.34, 0.12))
		for k in 4:
			var y := lerpf(y0, top, 0.25 + 0.18 * k); var s := 1.0 if k % 2 else -1.0
			_flat(r, [Vector2(x, y), Vector2(x + s * 0.15, y + 0.11), Vector2(x + s * 0.23, y + 0.03)], -0.024, Color(0.29, 0.40, 0.14), 0.12)
		_flat(r, [Vector2(x - 0.03, top * 0.985), Vector2(x + 0.03, top * 0.985), Vector2(x, top + 0.13)], -0.025, Color(0.74, 0.55, 0.16), 0.08)
	for q: Array in [[-0.36, 0.80, 0.80], [-0.27, 0.70, 0.95], [-0.17, 0.85, 0.85], [0.03, 0.74, 1.25], [0.16, 0.86, 0.90], [0.26, 0.72, 1.05], [0.38, 0.84, 0.85]]:  # sandhill cranes: neck out, legs back
		var p := Vector2(w * q[0], y0 + h * q[1]); var s: float = q[2] * h * 0.24; var up := r.rng.randf_range(0.35, 1.0) * (1.0 if r.rng.randf() < 0.6 else -0.55)
		var ink := Color(0.60, 0.58, 0.54); var dark := Color(0.16, 0.15, 0.15)
		_flat(r, [p + Vector2(-0.42, 0.0) * s, p + Vector2(0.0, -0.13) * s, p + Vector2(0.38, 0.02) * s, p + Vector2(0.0, 0.10) * s], -0.030, ink)
		_flat(r, [p + Vector2(0.34, 0.03) * s, p + Vector2(0.36, -0.01) * s, p + Vector2(1.02, 0.13) * s, p + Vector2(1.0, 0.17) * s], -0.031, ink)
		_flat(r, [p + Vector2(0.98, 0.12) * s, p + Vector2(1.28, 0.13) * s, p + Vector2(1.0, 0.20) * s], -0.033, dark)
		_flat(r, [p + Vector2(0.97, 0.16) * s, p + Vector2(1.06, 0.16) * s, p + Vector2(1.02, 0.205) * s], -0.034, Color(0.62, 0.12, 0.09))
		_flat(r, [p + Vector2(-0.38, 0.02) * s, p + Vector2(-0.38, -0.02) * s, p + Vector2(-1.10, -0.06) * s], -0.031, dark)
		for k: float in [1.0, 0.72]:  # the far wing smaller
			var root := p + Vector2(0.12 if k == 1.0 else 0.0, 0.03) * s
			_flat(r, [root, root + Vector2(-0.34, 0.0) * s, root + Vector2(-0.42, 0.62 * up) * s * k, root + Vector2(0.02, 0.70 * up) * s * k], -0.029 - 0.003 * k, ink)
			_flat(r, [root + Vector2(-0.42, 0.62 * up) * s * k, root + Vector2(0.02, 0.70 * up) * s * k, root + Vector2(-0.34, 1.25 * up) * s * k, root + Vector2(-0.52, 1.10 * up) * s * k], -0.030 - 0.003 * k, dark)
	r.word("EVERYBODY LEARNS SOMETHING", "bebas", h * 0.115, Vector3(w * 0.11, y0 + h * 0.06, -0.034), 180.0, Color(0.86, 0.82, 0.70), -1.0, 0.004)
	for i in int(w * 2.2):  # where the paint gave up
		var p := Vector2(r.rng.randf_range(a, -a), y0 + h * r.rng.randf()); var s := r.rng.randf_range(0.03, 0.13); var bits: Array = []
		for k in 7:
			bits.append(p + Vector2(cos(TAU * k / 7.0) * 1.3, sin(TAU * k / 7.0)) * s * r.rng.randf_range(0.6, 1.1))
		_flat(r, bits, -0.0365, Color(0.21, 0.215, 0.23), 0.1)


static func _shade(r: PlaceMesh, o: Dictionary) -> void:  # w wide, over windows whose head is at y; some louvres hang
	var w := float(o.w); var y := float(o.get("y", 3.0)); var d := 0.95; var n := maxi(2, int(w / 2.3) + 1)
	for i in n:
		var x := -w * 0.5 + w * i / (n - 1)
		r.tint(0.20, 0.20, 0.21)
		r.box(Vector3(x - 0.025, y, -d), Vector3(x + 0.025, y + 0.10, 0), "iron")
		r.pipe(Vector3(x, y + 0.72, -0.01), Vector3(x, y + 0.09, -d + 0.05), 0.012, "iron", 6)
	for i in 7:
		var broken := r.rng.randf() < 0.13
		r.tint(0.27, 0.27, 0.28)
		r.bx(Vector3(0.0 if not broken else w * 0.02, y + (0.05 if not broken else -0.12), -0.14 - 0.125 * i), Vector3(w, 0.012, 0.105), "alum", 0, -32, 0.0 if not broken else 2.2)


static func _post(r: PlaceMesh) -> void:  # 2.4 x 2.0, deck 1.0 over the roof, the watch looks to -z
	for x: float in [-1.15, 1.15]:
		for z: float in [-0.95, 0.95]:
			r.tint(0.36, 0.30, 0.25)
			r.pipe(Vector3(x, 0, z), Vector3(x, 3.05 - 0.12 * z, z), 0.028, "rust", 8)
		r.pipe(Vector3(x, 0.05, -0.95), Vector3(x, 1.0, 0.95), 0.018, "rust", 6)
	r.pipe(Vector3(-1.15, 0.05, 0.95), Vector3(1.15, 1.0, 0.95), 0.018, "rust", 6)
	for i in 10:
		r.c3([0.45, 0.35, 0.24], 0.14)
		r.bx(Vector3(0, 1.0, -0.94 + 0.208 * i), Vector3(2.5 + r.rng.randf_range(-0.05, 0.12), 0.04, 0.19), "plank")
	for i in 3:
		r.tint(0.46, 0.42, 0.37)
		r.bx(Vector3(-0.85 + 0.85 * i, 3.06 + 0.012 * (i % 2), 0), Vector3(0.95, 0.03, 2.5), "corrugated", 0, 7, 0)
	for row in 3:
		for i in 6 - row % 2:
			r.vary(Color(0.46, 0.41, 0.30), 0.12)
			r.soft(Vector3(-1.0 + 0.40 * i + 0.2 * (row % 2), 1.09 + 0.14 * row, -0.86), Vector3(0.42, 0.155, 0.27), 0.06, "cloth", r.rng.randf_range(-6, 6))
	for x: float in [-1.12, 1.12]:
		for i in 3:
			r.c3([0.45, 0.35, 0.24], 0.14)
			r.bx(Vector3(x, 1.25 + 0.28 * i, 0.1), Vector3(0.025, 0.15, 1.75), "plank", 0, r.rng.randf_range(-3, 3))
	r.push(Vector3(0.35, 1.02, 0.25), 8)
	Rooms.seat(r, Vector3.ZERO, 0.0, [0.17, 0.27, 0.38])
	r.pop()
	r.tint(0.12)  # a lamp with a hood, turned to the road
	r.push(Vector3(-0.9, 2.55, -1.05), 0, -25)
	r.turned(Vector3(0, 0, 0), [[0.0, 0.16], [0.06, 0.15], [0.16, 0.0]], "iron", 12)
	r.col = Color(1.0, 0.82, 0.52)
	r.turned(Vector3(0, 0.03, 0), [[0.0, 0.0], [0.11, 0.0]], "lamp", 10)
	r.pop()
	r.tint(0.30, 0.22, 0.17)  # the gong that answers the high school's bell
	r.pipe(Vector3(0.95, 3.0, -1.0), Vector3(0.95, 2.55, -1.0), 0.004, "iron", 4)
	r.turned(Vector3(0.95, 2.10, -1.0), [[0.0, 0.0], [0.09, 0.0], [0.09, 0.42], [0.05, 0.47], [0.0, 0.47]], "rust", 12)
	r.solid(Vector3(0, 0.5, 0), Vector3(2.5, 1.04, 2.0))


static func _ladder(r: PlaceMesh, o: Dictionary) -> void:  # it hangs from the roof's edge, its foot out of reach
	var h := float(o.get("h", 5.6)); var foot := h - 2.7
	for x: float in [-0.22, 0.22]:
		r.tint(0.48)
		r.pipe(Vector3(x, foot, -0.18), Vector3(x, h, -0.18), 0.022, "alum", 7)
	for i in 9:
		r.pipe(Vector3(-0.22, foot + 0.15 + 0.29 * i, -0.18), Vector3(0.22, foot + 0.15 + 0.29 * i, -0.18), 0.014, "alum", 6)
	r.vary(Color(0.48, 0.40, 0.26), 0.05)
	r.tube(PackedVector3Array([Vector3(0.1, foot + 0.15, -0.2), Vector3(0.14, foot + 1.3, -0.24), Vector3(0.1, h + 0.05, -0.12)]), 0.010, "cloth", 5)


static func _patch_fence(r: PlaceMesh, o: Dictionary) -> void:  # from 0 to w along x, about 1.3 high
	var n := maxi(1, roundi(float(o.w) / 2.0)); var gate := int(o.get("gate", -1))
	for i in n + 1:
		r.c3([0.40, 0.32, 0.22], 0.12)
		r.pipe(Vector3(i * 2.0, -0.3, 0), Vector3(i * 2.0 + r.rng.randf_range(-0.03, 0.03), 1.42, r.rng.randf_range(-0.04, 0.04)), 0.045, "plank", 7)
	for i in n:
		if i == gate:
			continue
		var x := i * 2.0 + 1.0; var tilt := r.rng.randf_range(-1.5, 1.5)
		match r.rng.randi() % 5:
			0:  # a classroom door on its side
				r.vary([Color(0.52, 0.38, 0.24), Color(0.17, 0.27, 0.38)][r.rng.randi() % 2], 0.1)
				r.soft(Vector3(x, 0.60, -0.05), Vector3(1.96, 0.92, 0.045), 0.006, "wood", 0, 0, tilt)
				r.tint(0.10)
				r.bx(Vector3(x + 0.55, 0.62, -0.075), Vector3(0.55, 0.16, 0.004), "plastic", 0, 0, tilt)
			1:  # pallets
				for k in 2:
					for s in 6:
						r.c3([0.47, 0.37, 0.25], 0.14)
						r.bx(Vector3(x - 0.49 + 0.98 * k, 0.16 + 0.19 * s, -0.09), Vector3(0.95, 0.10, 0.02), "plank", 0, 0, tilt)
					for s: float in [-0.42, 0.0, 0.42]:
						r.bx(Vector3(x - 0.49 + 0.98 * k + s, 0.62, -0.04), Vector3(0.08, 1.12, 0.08), "plank")
			2:  # tin
				r.tint(0.46, 0.41, 0.36)
				r.bx(Vector3(x, 0.66, -0.05), Vector3(1.98, 1.25, 0.02), "corrugated", 0, 0, tilt)
			3:  # a bed frame and its springs
				r.tint(0.34, 0.28, 0.24)
				for y: float in [0.22, 1.12]:
					r.pipe(Vector3(x - 0.96, y, -0.05), Vector3(x + 0.96, y, -0.05), 0.02, "rust", 6)
				for s in 14:
					r.pipe(Vector3(x - 0.94 + 0.145 * s, 0.22, -0.05), Vector3(x - 0.94 + 0.145 * s, 1.12, -0.05), 0.006, "rust", 4)
			_:  # boards
				for s in 11:
					r.c3([0.44, 0.35, 0.24], 0.16)
					var h := r.rng.randf_range(0.95, 1.32)
					r.bx(Vector3(x - 0.90 + 0.18 * s, 0.06 + h * 0.5, -0.055), Vector3(0.14, h, 0.02), "plank", 0, 0, r.rng.randf_range(-2, 2))
		r.solid(Vector3(x, 0.65, -0.05), Vector3(2.0, 1.3, 0.12))


static func _sheet_sign(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.h); var y := float(o.y)
	r.c3([0.64, 0.61, 0.52], 0.04)
	(load("res://tools/landmarks/places/college_life.gd") as GDScript).cloth(r, 26, 4, func(i: int, j: int) -> Vector3: return Vector3((i / 26.0 - 0.5) * w, y - h * j / 4.0 - 0.05 * absf(sin(i * 0.60)) * (1.0 - j / 5.0), -0.14 - 0.02 * sin(i * 0.9) * j / 4.0))
	r.word(str(o.text), "rock_salt", h * 0.30, Vector3(0, y - h * 0.58, -0.175), 180.0, Color(0.13, 0.16, 0.30), -1.0, 0.004)


static func _scarecrow(r: PlaceMesh) -> void:  # a graduate
	r.c3([0.44, 0.34, 0.22])
	r.pipe(Vector3(0, -0.2, 0), Vector3(0, 1.75, 0), 0.03, "plank", 6)
	r.pipe(Vector3(-0.72, 1.36, 0), Vector3(0.72, 1.40, 0), 0.022, "plank", 6)
	var gown := func(i: int, j: int) -> Vector3:
		var a := TAU * i / 16.0; var v := j / 4.0; var q := lerpf(0.12, 0.36, v) * (1.0 + 0.13 * sin(i * 2.3 + v * 2.0))
		return Vector3(cos(a) * q, 1.46 - 1.08 * v, sin(a) * q * 0.75)
	r.c3([0.10, 0.12, 0.19])
	(load("res://tools/landmarks/places/college_life.gd") as GDScript).cloth(r, 16, 4, gown)
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * 0.12, 1.40, 0), Vector3(s * 0.68, 1.36, 0), Vector3(s * 0.70, 1.08, 0)]), 0.075, "cloth", 9)
	r.c3([0.56, 0.47, 0.32])
	r.turned(Vector3(0, 1.48, 0), [[0.0, 0.0], [0.09, 0.03], [0.13, 0.13], [0.10, 0.25], [0.0, 0.29]], "cloth", 14)
	r.c3([0.10, 0.12, 0.19])
	r.bx(Vector3(0, 1.79, 0), Vector3(0.34, 0.018, 0.34), "cloth", 24, 5, 3)
	r.c3([0.74, 0.58, 0.18])
	r.tube(PackedVector3Array([Vector3(0, 1.80, 0), Vector3(0.15, 1.79, -0.10), Vector3(0.17, 1.60, -0.12)]), 0.008, "cloth", 5)


static func _flue(r: PlaceMesh, o: Dictionary) -> void:  # a pipe through a flat roof, wires hold it
	var h := float(o.get("h", 1.8))
	r.tint(0.30, 0.25, 0.21)
	r.turned(Vector3.ZERO, [[0.22, 0.0], [0.12, 0.12], [0.10, 0.12]], "rust", 14)
	r.pipe(Vector3.ZERO, Vector3(0, h, 0), 0.10, "rust", 14)
	r.turned(Vector3(0, h + 0.10, 0), [[0.21, 0.0], [0.05, 0.13], [0.0, 0.13]], "rust", 14)
	for i in 3:
		var a := TAU * i / 3.0
		r.tint(0.4)
		r.pipe(Vector3(0, h * 0.75, 0), Vector3(cos(a) * 1.3, 0.02, sin(a) * 1.3), 0.005, "steel", 4)
		r.pipe(Vector3(cos(a) * 0.12, h, sin(a) * 0.12), Vector3(cos(a) * 0.14, h + 0.11, sin(a) * 0.14), 0.007, "rust", 4)


static func _ring(r: PlaceMesh) -> void:  # stones, ash, half a log
	for i in 13:
		var a := TAU * i / 13.0
		r.vary(Color(0.40, 0.38, 0.35), 0.15)
		r.soft(Vector3(cos(a) * 0.62, 0.08, sin(a) * 0.62), Vector3(0.27, r.rng.randf_range(0.17, 0.26), 0.22), 0.06, "stone", rad_to_deg(-a) + 90 + r.rng.randf_range(-12, 12))
	r.tint(0.09)
	r.turned(Vector3(0, 0.0, 0), [[0.0, 0.07], [0.35, 0.05], [0.56, 0.015]], "cloth", 14)
	for i in 5:
		r.vary(Color(0.10, 0.085, 0.075), 0.2)
		var a := i * 1.3
		r.pipe(Vector3(cos(a) * 0.40, 0.08, sin(a) * 0.40), Vector3(-cos(a) * 0.12, 0.26, -sin(a) * 0.12), 0.045, "wood", 7)
	r.solid(Vector3(0, 0.1, 0), Vector3(1.3, 0.2, 1.3))
