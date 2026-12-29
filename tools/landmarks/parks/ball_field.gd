# ParkBallField - D-227 a lighted town diamond: backstop, dugouts, bleachers, base bags, fence with a hole, foul poles, scoreboard, light masts. Pieces of the place builder; the frame of "ball_field" stands
# on home plate and looks to second base along -z, base lines run at +-45 degrees. The dirt itself is ground paint (data/landmarks/collins_park_paint.json).
# Depends on: PlaceMesh, park_shapes.gd.
extends RefCounted

const Shapes := preload("res://tools/landmarks/parks/park_shapes.gd")
const STEEL := Color(0.40, 0.39, 0.36)
const GREEN := Color(0.10, 0.20, 0.13)


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"ball_field": _field(r, o)
		"backstop": _backstop(r)
		"dugout": _dugout(r, o)
		"bleachers": _bleachers(r, o)
		"wire_fence": wire_fence(r, o.line, float(o.get("h", 1.2)), o.get("gaps", []), o.get("bent", []))
		"light_mast": _mast(r, o)
		"scoreboard": _scoreboard(r, o)
		"foul_pole":
			r.vary(Color(0.62, 0.50, 0.14), 0.05)
			r.pipe(Vector3(0, -0.3, 0), Vector3(0, 5.5, 0), 0.05, "paint", 9, true)
			r.solid(Vector3(0, 1.5, 0), Vector3(0.12, 3.0, 0.12))
		"chalk_cart": _chalk_cart(r)
		_: return false
	return true


static func _flat(r: PlaceMesh, pts: Array, y: float, c: Color, mat := "stucco") -> void:
	r.vary(c, 0.04)
	var p: Array = pts.map(func(v: Vector2) -> Vector3: return Vector3(v.x, y, v.y))
	r._poly(r.st(mat), p, p.map(func(_v: Vector3) -> Vector3: return Vector3.UP), mat)


# A chalk line with gaps and soft ends, laid by hand.
static func _chalk(r: PlaceMesh, a: Vector2, b: Vector2, w := 0.075, holes := 0.12) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 0.4))
	var side := (b - a).normalized().orthogonal() * w * 0.5
	for i in n:
		if r.rng.randf() < holes:
			continue
		var j := side.normalized() * sin(i * 0.2) * 0.02
		side = side.normalized() * w * r.rng.randf_range(0.38, 0.58)
		var p := a.lerp(b, float(i) / n) + j
		var q := a.lerp(b, float(i + 1) / n) + j
		_flat(r, [p - side, p + side, q + side, q - side], 0.022, Color(0.62, 0.61, 0.57))


static func _field(r: PlaceMesh, o: Dictionary) -> void:
	var base := float(o.get("base_m", 18.3))
	var foul := float(o.get("foul_m", 62.0))
	var e := Vector2(sin(PI / 4), -cos(PI / 4))   # to first
	var w := Vector2(-e.x, e.y)                   # to third
	_chalk(r, e * 1.2, e * foul, 0.08, 0.16)
	_chalk(r, w * 1.2, w * float(o.get("left_m", foul)), 0.08, 0.04)   # fresh, and it stops half way
	for s: float in [-1.0, 1.0]:   # batter's boxes
		var x0 := s * 0.42
		var x1 := s * 1.55
		for l: Array in [[x0, -1.0, x1, -1.0], [x1, -1.0, x1, 0.85], [x0, 0.85, x1, 0.85], [x0, -1.0, x0, 0.85]]:
			_chalk(r, Vector2(l[0], l[1]), Vector2(l[2], l[3]), 0.06, 0.08)
	r.vary(Color(0.66, 0.65, 0.61), 0.03)
	_flat(r, [Vector2(-0.216, -0.216), Vector2(0.216, -0.216), Vector2(0.216, 0.0), Vector2(0, 0.216), Vector2(-0.216, 0.0)], 0.032, Color(0.62, 0.61, 0.57), "rubber")
	for q: Vector2 in [e * base, (e + w) * base, w * base]:
		r.push(Vector3(q.x, 0.0, q.y), 45 + r.rng.randf_range(-6, 6))
		r.vary(Color(0.60, 0.58, 0.52), 0.06)
		r.soft(Vector3(0, 0.035, 0), Vector3(0.38, 0.08, 0.38), 0.03, "cloth")
		r.pop()
	r.vary(Color(0.62, 0.61, 0.57), 0.04)
	r.box(Vector3(-0.31, 0.0, -13.2), Vector3(0.31, 0.04, -13.05), "rubber")
	# somebody's last game: a bat, balls, a glove
	r.vary(Color(0.42, 0.29, 0.16), 0.06)
	r.push(Vector3(1.9, 0.045, 0.6), 34, 90)
	r.turned(Vector3.ZERO, [[0.017, 0.0], [0.013, 0.02], [0.013, 0.3], [0.031, 0.62], [0.033, 0.8], [0.0, 0.83]], "wood", 10)
	r.pop()
	for q: Vector2 in [Vector2(-0.9, -1.4), Vector2(5.0, -9.0), Vector2(-8.4, -22.0), Vector2(3.6, 1.7)]:
		r.vary(Color(0.52, 0.55, 0.30), 0.1)
		r.turned(Vector3(q.x, 0.0, q.y), [[0.0, 0.0], [0.034, 0.012], [0.048, 0.048], [0.034, 0.084], [0.0, 0.096]], "cloth", 10)


static func _posts(r: PlaceMesh, a: Vector3, b: Vector3, h: float, rad: float, step := 3.0, solid_h := 0.0) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / step))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		r.vary(STEEL, 0.1)
		r.pipe(p - Vector3(0, 0.3, 0), p + Vector3(0, h, 0), rad, "alum", 8, true)
	for y: float in ([h - 0.03] if h < 2.0 else [h - 0.03, h * 0.5]):
		r.pipe(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.021, "alum", 6)
	var m := (a + b) * 0.5
	r.solid(m + Vector3(0, (solid_h if solid_h > 0.0 else h) * 0.5, 0), Vector3(a.distance_to(b), solid_h if solid_h > 0.0 else h, 0.06), rad_to_deg(atan2(-(b - a).z, (b - a).x)))


static func _backstop(r: PlaceMesh) -> void:   # five panels round home plate, 6 m high, the upper ones lean in
	var p: Array = [Vector3(-8.6, 0, -3.4), Vector3(-6.3, 0, 2.6), Vector3(-2.4, 0, 5.4), Vector3(2.4, 0, 5.4), Vector3(6.3, 0, 2.6), Vector3(8.6, 0, -3.4)]
	for i in 5:
		var a: Vector3 = p[i]
		var b: Vector3 = p[i + 1]
		var tall := i in [1, 2, 3]
		var h := 4.4 if tall else 2.6
		_posts(r, a, b, h, 0.05, 2.6)
		Shapes.wire(r, a, b, b + Vector3(0, h, 0), a + Vector3(0, h, 0))
		if tall:   # the hood
			var inn := (Vector3(0, 0, -1.0) - (a + b) * 0.5).normalized() * 1.7 + Vector3(0, 1.5, 0)
			inn.y = 1.5
			for q: Vector3 in [a, b]:
				r.vary(STEEL, 0.1)
				r.pipe(q + Vector3(0, h, 0), q + Vector3(0, h, 0) + inn, 0.04, "alum", 7, true)
			r.pipe(a + Vector3(0, h, 0) + inn, b + Vector3(0, h, 0) + inn, 0.03, "alum", 6)
			if i != 3:
				Shapes.wire(r, a + Vector3(0, h, 0), b + Vector3(0, h, 0), b + Vector3(0, h, 0) + inn, a + Vector3(0, h, 0) + inn)
		# boards along the foot, sponsors' colours long gone
		var yaw := rad_to_deg(atan2(-(b - a).z, (b - a).x))
		r.push((a + b) * 0.5, yaw)
		var w := a.distance_to(b)
		for k in 3:
			if r.rng.randf() < 0.1:
				continue
			r.vary(Color(0.36, 0.30, 0.22), 0.14)
			r.box(Vector3(-w * 0.5 + 0.05, 0.06 + k * 0.29, 0.05), Vector3(w * 0.5 - 0.05, 0.33 + k * 0.29, 0.09), "plank")
		r.pop()


static func wire_fence(r: PlaceMesh, line: Array, h: float, gaps: Array, bent: Array) -> void:   # line = [[x, z], ...] in the piece's frame; gaps, bent = numbers of its bays
	var bay := 0
	for i in line.size() - 1:
		var a := Vector3(line[i][0], 0, line[i][1])
		var b := Vector3(line[i + 1][0], 0, line[i + 1][1])
		var n := maxi(1, roundi(a.distance_to(b) / 3.0))
		var yaw := rad_to_deg(atan2(-(b - a).z, (b - a).x))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			r.vary(STEEL, 0.12)
			r.pipe(p - Vector3(0, 0.3, 0), p + Vector3(0, h + 0.05, 0), 0.028, "alum", 7, true)
			if not bay in gaps:
				var lean := Vector3.ZERO
				if bay in bent:   # something heavy went over it
					lean = (q - p).normalized().cross(Vector3.UP) * h * 0.8
				var top := Vector3(0, h * (0.55 if bay in bent else 1.0), 0) + lean
				r.vary(STEEL, 0.12)
				r.pipe(p + top, q + top * (1.0 if not bay in bent else 0.9), 0.02, "alum", 6)
				Shapes.wire(r, p + Vector3(0, 0.03, 0), q + Vector3(0, 0.03, 0), q + top, p + top)
				if not bay in bent:
					r.solid((p + q) * 0.5 + Vector3(0, h * 0.5, 0), Vector3(p.distance_to(q), h, 0.06), yaw)
			bay += 1
		r.vary(STEEL, 0.12)
		r.pipe(b - Vector3(0, 0.3, 0), b + Vector3(0, h + 0.05, 0), 0.028, "alum", 7, true)


static func _dugout(r: PlaceMesh, o: Dictionary) -> void:   # block walls, tin roof, bench, open to -z behind wire; w long
	var w := float(o.get("w", 8.0))
	var d := 2.4
	var c := Color(0.42, 0.44, 0.40)
	r.vary(Color(0.50, 0.48, 0.44), 0.05)
	r.box(Vector3(-w * 0.5 - 0.1, -0.2, -d * 0.5 - 0.3), Vector3(w * 0.5 + 0.1, 0.07, d * 0.5 + 0.1), "concrete")
	r.solid(Vector3(0, -0.05, -0.1), Vector3(w + 0.2, 0.24, d + 0.4))
	r.vary(c, 0.05)
	r.box(Vector3(-w * 0.5, 0.07, d * 0.5 - 0.2), Vector3(w * 0.5, 2.15, d * 0.5), "block")
	r.solid(Vector3(0, 1.1, d * 0.5 - 0.1), Vector3(w, 2.2, 0.2))
	for s: float in [-1.0, 1.0]:
		r.vary(c, 0.05)
		r.box(Vector3(s * (w * 0.5 - 0.1) - 0.1, 0.07, -d * 0.5 + 0.9), Vector3(s * (w * 0.5 - 0.1) + 0.1, 2.15, d * 0.5 - 0.2), "block")
		r.solid(Vector3(s * (w * 0.5 - 0.1), 1.1, 0.35), Vector3(0.2, 2.2, d - 1.1))
	r.vary(GREEN, 0.05)   # a painted band
	r.box(Vector3(-w * 0.5 + 0.2, 1.5, d * 0.5 - 0.206), Vector3(w * 0.5 - 0.2, 1.72, d * 0.5 - 0.19), "paint")
	r.push(Vector3(0, 2.32, -0.1), 0, 6)
	r.vary(Color(0.30, 0.33, 0.30), 0.06)
	r.box(Vector3(-w * 0.5 - 0.25, 0, -d * 0.5 - 0.5), Vector3(w * 0.5 + 0.25, 0.03, d * 0.5 + 0.3), "corrugated")
	for z: float in [-1.4, -0.1, 1.2]:
		r.vary(Color(0.38, 0.30, 0.21), 0.1)
		r.box(Vector3(-w * 0.5 - 0.1, -0.12, z - 0.04), Vector3(w * 0.5 + 0.1, 0.0, z + 0.04), "plank")
	r.pop()
	r.solid(Vector3(0, 2.36, 0), Vector3(w + 0.4, 0.1, d + 0.7))
	for i in 5:
		var x := -w * 0.5 + 0.1 + (w - 0.2) * i / 4.0
		r.vary(STEEL, 0.1)
		r.pipe(Vector3(x, 0, -d * 0.5 - 0.1), Vector3(x, 2.4, -d * 0.5 - 0.1), 0.03, "alum", 7)
		if i in [1, 2]:
			Shapes.wire(r, Vector3(x, 0.1, -d * 0.5 - 0.1), Vector3(x + (w - 0.2) / 4.0, 0.1, -d * 0.5 - 0.1), Vector3(x + (w - 0.2) / 4.0, 1.3, -d * 0.5 - 0.1), Vector3(x, 1.3, -d * 0.5 - 0.1))
			r.pipe(Vector3(x, 1.3, -d * 0.5 - 0.1), Vector3(x + (w - 0.2) / 4.0, 1.3, -d * 0.5 - 0.1), 0.02, "alum", 6)
			r.solid(Vector3(x + (w - 0.2) / 8.0, 0.7, -d * 0.5 - 0.1), Vector3((w - 0.2) / 4.0, 1.3, 0.05))
	for z: float in [0.55, 0.72, 0.89]:   # the bench
		r.vary(Color(0.42, 0.34, 0.23), 0.12)
		r.box(Vector3(-w * 0.5 + 0.35, 0.50, z - 0.07), Vector3(w * 0.5 - 0.35, 0.54, z + 0.07), "plank")
	for x: float in [-w * 0.32, 0.0, w * 0.32]:
		r.vary(Color(0.45, 0.44, 0.41), 0.1)
		r.box(Vector3(x - 0.08, 0.07, 0.5), Vector3(x + 0.08, 0.5, 0.94), "block")
	r.solid(Vector3(0, 0.3, 0.72), Vector3(w - 0.7, 0.5, 0.5))
	for i in 6:   # hooks, two caps left on them
		var x := -w * 0.4 + w * 0.8 * i / 5.0
		r.vary(Color(0.33, 0.26, 0.2), 0.1)
		r.tube(PackedVector3Array([Vector3(x, 1.62, d * 0.5 - 0.21), Vector3(x, 1.58, d * 0.5 - 0.29), Vector3(x, 1.63, d * 0.5 - 0.31)]), 0.007, "iron", 5)
		if i in o.get("caps", [1, 4]):
			r.vary(Color(0.12, 0.17, 0.30), 0.1)
			r.push(Vector3(x, 1.52, d * 0.5 - 0.3), 0, 62)
			r.turned(Vector3.ZERO, [[0.095, 0.0], [0.09, 0.06], [0.05, 0.1], [0.0, 0.105]], "cloth", 12)
			r.pop()
	var t := str(o.get("text", ""))
	if t != "":
		r.word(t, "oswald", 0.2, Vector3(0, 1.93, d * 0.5 - 0.202), 180, Color(0.62, 0.60, 0.54), -1.0, 0.004, 0.0)


static func _bleachers(r: PlaceMesh, o: Dictionary) -> void:   # aluminium planks on angle frames, five rows, looks to -z
	var w := float(o.get("w", 6.0))
	for i in 5:
		var y := 0.42 + i * 0.27
		var z := i * 0.62
		if i != 3 or not bool(o.get("broken", false)):
			r.vary(Color(0.52, 0.52, 0.50), 0.06)
			r.soft(Vector3(0, y, z), Vector3(w, 0.045, 0.26), 0.01, "alum")
		else:
			r.vary(Color(0.5, 0.5, 0.48), 0.06)
			r.soft(Vector3(-w * 0.12, y - 0.12, z + 0.05), Vector3(w * 0.98, 0.045, 0.26), 0.01, "alum", 2, 0, 5)
		if i > 0:
			r.vary(Color(0.44, 0.44, 0.42), 0.06)
			r.soft(Vector3(0, y - 0.27, z - 0.05), Vector3(w, 0.03, 0.24), 0.008, "alum")
	for k in 4:
		var x := -w * 0.45 + w * 0.9 * k / 3.0
		r.vary(Color(0.34, 0.33, 0.31), 0.1)
		r.pipe(Vector3(x, 0.05, -0.1), Vector3(x, 1.46, 2.5), 0.022, "alum", 5)
		r.pipe(Vector3(x, 0.05, -0.1), Vector3(x, 0.05, 2.6), 0.022, "alum", 5)
		for i in 5:
			r.pipe(Vector3(x, 0.05, i * 0.62), Vector3(x, 0.4 + i * 0.27, i * 0.62), 0.02, "alum", 5)
	for q: Array in [[Vector3(-w * 0.5, 1.5, 2.62), Vector3(w * 0.5, 1.5, 2.62)]]:
		for y: float in [0.45, 0.9]:
			r.pipe(q[0] + Vector3(0, y, 0), q[1] + Vector3(0, y, 0), 0.02, "alum", 6)
		for k in 4:
			var x := -w * 0.5 + w * k / 3.0
			r.pipe(Vector3(x, 0.0, 2.62), Vector3(x, 2.4, 2.62), 0.022, "alum", 6)
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, -atan2(1.08, 2.48)), Vector3(0, 0.86, 1.2)), Vector3(w, 0.1, 2.75), "", true)
	r.solid(Vector3(0, 1.2, 2.62), Vector3(w, 2.4, 0.08))


static func _mast(r: PlaceMesh, o: Dictionary) -> void:   # a wooden pole with two rows of floodlights; looks to -z
	var h := float(o.get("h", 13.0))
	r.push(Vector3.ZERO, 0, float(o.get("lean", 0.0)))
	r.vary(Color(0.26, 0.21, 0.15), 0.06)
	r.turned(Vector3(0, -0.4, 0), [[0.17, 0.0], [0.155, h * 0.4], [0.12, h + 0.4], [0.0, h + 0.42]], "plank", 12)
	for k in 2:
		var y := h - 0.5 - k * 0.9
		r.vary(Color(0.30, 0.24, 0.17), 0.08)
		r.box(Vector3(-1.5, y - 0.06, -0.2), Vector3(1.5, y + 0.06, -0.1), "plank")
		for i in 4:
			if r.rng.randf() < 0.16:
				continue
			r.push(Vector3(-1.2 + i * 0.8, y + 0.26, -0.3), r.rng.randf_range(-8, 8), -118 + r.rng.randf_range(-6, 6))
			r.vary(Color(0.36, 0.36, 0.34), 0.1)
			r.turned(Vector3.ZERO, [[0.06, -0.16], [0.1, -0.1], [0.24, 0.12], [0.25, 0.14]], "alum", 12)
			r.tint(0.10, 0.11, 0.11)
			r.turned(Vector3(0, 0.12, 0), [[0.235, 0.0], [0.0, 0.02]], "glass_dark", 12)
			r.pop()
	r.vary(Color(0.36, 0.36, 0.33), 0.08)
	r.box(Vector3(-0.17, 1.3, -0.32), Vector3(0.17, 1.85, -0.14), "paint")
	r.pipe(Vector3(0.05, 1.85, -0.17), Vector3(0.05, h - 1.6, -0.15), 0.018, "alum", 6)
	r.pop()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(0.3, h, 0.3))


static func _scoreboard(r: PlaceMesh, o: Dictionary) -> void:   # looks to -z
	for x: float in [-1.9, 1.9]:
		r.vary(Color(0.32, 0.31, 0.29), 0.06)
		r.box(Vector3(x - 0.08, -0.3, -0.08), Vector3(x + 0.08, 4.3, 0.08), "paint")
		r.solid(Vector3(x, 2.0, 0), Vector3(0.18, 4.0, 0.18))
	r.vary(Color(0.09, 0.17, 0.12), 0.04)
	r.box(Vector3(-2.7, 2.1, -0.22), Vector3(2.7, 4.5, -0.08), "paint")
	r.vary(Color(0.55, 0.53, 0.47), 0.04)
	for q: Array in [[-2.74, 2.06, 2.74, 2.12], [-2.74, 4.48, 2.74, 4.54], [-2.74, 2.06, -2.68, 4.54], [2.68, 2.06, 2.74, 4.54]]:
		r.box(Vector3(q[0], q[1], -0.25), Vector3(q[2], q[3], -0.07), "alum")
	var ink := Color(0.66, 0.64, 0.57)
	r.fit = 5.0
	r.word(str(o.get("title", "COLLINS PARK")), "oswald", 0.3, Vector3(0, 4.2, -0.226), 180, ink, -1.0, 0.004, 0.0)
	r.fit = 0.0
	var rows: Array = o.get("rows", [])
	for i in rows.size():
		var y := 3.5 - i * 0.72
		r.fit = 3.0
		r.word(str(rows[i][0]), "oswald", 0.27, Vector3(0.85, y, -0.226), 180, ink, -1.0, 0.004, 0.0)
		r.fit = 0.0
		r.tint(0.03, 0.035, 0.03)
		r.box(Vector3(-2.35, y - 0.27, -0.235), Vector3(-1.05, y + 0.27, -0.21), "paint")
		r.word(str(rows[i][1]), "bebas", 0.42, Vector3(-1.7, y, -0.238), 180, Color(0.68, 0.54, 0.18), -1.0, 0.004, 0.0)


static func _chalk_cart(r: PlaceMesh) -> void:   # the line marker: hopper on wheels, handle; full
	r.vary(Color(0.45, 0.14, 0.10), 0.05)
	r.push(Vector3(0, 0.42, 0))
	r.face([Vector3(-0.2, 0.22, -0.3), Vector3(0.2, 0.22, -0.3), Vector3(0.05, -0.2, -0.12), Vector3(-0.05, -0.2, -0.12)], "paint", true)
	r.face([Vector3(0.2, 0.22, 0.3), Vector3(-0.2, 0.22, 0.3), Vector3(-0.05, -0.2, 0.12), Vector3(0.05, -0.2, 0.12)], "paint", true)
	r.face([Vector3(-0.2, 0.22, 0.3), Vector3(-0.2, 0.22, -0.3), Vector3(-0.05, -0.2, -0.12), Vector3(-0.05, -0.2, 0.12)], "paint", true)
	r.face([Vector3(0.2, 0.22, -0.3), Vector3(0.2, 0.22, 0.3), Vector3(0.05, -0.2, 0.12), Vector3(0.05, -0.2, -0.12)], "paint", true)
	r.vary(Color(0.72, 0.71, 0.68), 0.03)
	r.level([-0.16, -0.24, 0.16, 0.24], 0.15, "stucco")
	r.pop()
	r.tint(0.06, 0.06, 0.06)
	for q: Array in [[-0.2, -0.3], [0.2, -0.3], [-0.2, 0.32], [0.2, 0.32]]:
		r.push(Vector3(q[0], 0.11, q[1]), 0, 0, 90)
		r.turned(Vector3(0, -0.02, 0), [[0.0, 0.0], [0.11, 0.0], [0.11, 0.04], [0.0, 0.04]], "rubber", 14)
		r.pop()
	r.vary(Color(0.35, 0.34, 0.31), 0.08)
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * 0.2, 0.14, -0.3), Vector3(s * 0.2, 0.18, 0.32), Vector3(s * 0.19, 0.55, 0.52), Vector3(s * 0.18, 0.98, 0.85)]), 0.013, "paint", 6)
	r.pipe(Vector3(-0.18, 0.98, 0.85), Vector3(0.18, 0.98, 0.85), 0.017, "rubber", 7, true)
	r.solid(Vector3(0, 0.32, 0.05), Vector3(0.45, 0.64, 0.7))
