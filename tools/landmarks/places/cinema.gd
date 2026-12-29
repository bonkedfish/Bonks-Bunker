# PlaceCinema - D-224 the picture houses: rows of tip-up seats (on a flat floor or on a sloping one), the screen with its tears, drapes, projector, film cans, popcorn machine,
# lit film posters, rope posts, the glass ticket booth, a dead arcade game, a chandelier, and for the old front on Central Avenue: marquee, blade sign, windows, pilasters, cornice.
# Every piece: front = -z, y 0 = floor. Depends on: PlaceMesh, clinic.gd (_cloth), goods.gd.
extends RefCounted

const Clinic := preload("res://tools/landmarks/places/clinic.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"seat_rows": _rows(r, o)
		"screen_wall": _screen(r, o)
		"drapes": _drapes(r, o)
		"projector": _projector(r)
		"film_cans": _cans(r, o)
		"popcorn": _popcorn(r)
		"poster_box": _poster(r, o)
		"ropes": _ropes(r, o)
		"ticket_booth": _booth(r, o)
		"arcade": _arcade(r, o)
		"chandelier": _chandelier(r, o)
		"speaker_box": _speaker(r, o)
		"stage": _stage(r, o)
		"stair_flight": _flight(r, o)
		"rail_line": _rail(r, o)
		"marquee": _marquee(r, o)
		"blade_sign": _blade(r, o)
		"facade_window": _window(r, o)
		"pilaster": _pilaster(r, o)
		"cornice": _cornice(r, o)
		_: return false
	r.plain()
	return true


static func _seat(r: PlaceMesh, p: Vector3, c: Color, up: bool, pitch := 0.0) -> void:
	r.push(p, 0, pitch)
	r.vary(c, 0.16)
	r.soft(Vector3(0, 0.76, 0.16), Vector3(0.48, 0.56, 0.09), 0.035, "cloth", 0, 10)
	if up:
		r.soft(Vector3(0, 0.60, 0.05), Vector3(0.44, 0.42, 0.09), 0.03, "cloth", 0, 6)
	else:
		r.soft(Vector3(0, 0.44, -0.10), Vector3(0.44, 0.10, 0.44), 0.035, "cloth", 0, 4)
	r.pop()


# rows x n seats (pitch w 0.55, d 0.98) looking to -z, first row at the frame. rise = height gained per row (the floor slopes with it: a carpeted ramp of `floor_w`, with
# `lead` metres of slope in front). gone = share of seats torn out. cut = number of seats left out in the middle for an aisle.
static func _rows(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.n); var rows := int(o.rows)
	var rise := float(o.get("rise", 0.0)); var dz := float(o.get("step", 0.98))
	var col: Array = o.get("color", [0.34, 0.06, 0.07])
	var c := Color(col[0], col[1], col[2])
	var cut := int(o.get("cut", 0))
	var w := n * 0.55
	if rise > 0.0:
		var fw := float(o.get("floor_w", w + 2.4))
		var L := rows * dz + float(o.get("back", 1.6))
		var h := rise * L / dz
		r.c3(o.get("carpet", [0.20, 0.09, 0.10]))
		var z0 := -0.7
		r.face([Vector3(-fw * 0.5, h, z0 + L), Vector3(fw * 0.5, h, z0 + L), Vector3(fw * 0.5, 0.004, z0), Vector3(-fw * 0.5, 0.004, z0)], "carpet")
		r.tint(0.5)
		for i in rows:  # a strip of light trim along the steps of the aisle
			r.bx(Vector3(-fw * 0.5 + 0.5, rise * (i + 0.7) + 0.012, i * dz), Vector3(0.9, 0.006, 0.03), "alum")
			r.bx(Vector3(fw * 0.5 - 0.5, rise * (i + 0.7) + 0.012, i * dz), Vector3(0.9, 0.006, 0.03), "alum")
		var ln := Vector2(L, h).length()
		var b := Basis(Vector3.RIGHT, -atan2(h, L))
		r.k.box_xf(r.frame * Transform3D(b, Vector3(0, h * 0.5, z0 + L * 0.5) - b * Vector3(0, 0.1, 0)), Vector3(fw, 0.2, ln), "", true)
	for j in rows:
		var y := rise * (j + 0.7) if rise > 0.0 else 0.0
		var z := j * dz
		var runs: Array = [[0, n]] if cut == 0 else [[0, (n - cut) / 2], [(n + cut) / 2, n]]
		for run: Array in runs:
			for i in range(run[0], run[1] + 1):  # arm rests
				var x := -w * 0.5 + i * 0.55
				r.tint(0.10)
				r.box(Vector3(x - 0.02, y, z - 0.05), Vector3(x + 0.02, y + 0.58, z + 0.12), "paint")
				r.c3([0.28, 0.18, 0.11], 0.1)
				r.soft(Vector3(x, y + 0.61, z - 0.03), Vector3(0.055, 0.035, 0.36), 0.012, "wood")
			for i in range(run[0], run[1]):
				if r.rng.randf() < float(o.get("gone", 0.06)):
					continue
				_seat(r, Vector3(-w * 0.5 + (i + 0.5) * 0.55, y, z), c, r.rng.randf() < 0.7, -12.0 if r.rng.randf() < 0.05 else 0.0)
			var a := -w * 0.5 + float(run[0]) * 0.55
			var e := -w * 0.5 + float(run[1]) * 0.55
			r.solid(Vector3((a + e) * 0.5, y + 0.45, z + 0.08), Vector3(e - a, 0.9, 0.34))


# The screen on a wall at +z: w x h, lower edge at y; black edges, a tear, stains. lit = it still glows.
static func _screen(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.h); var y := float(o.get("y", 0.9))
	r.tint(0.012)
	r.box(Vector3(-w * 0.5 - 0.5, y - 0.4, -0.06), Vector3(w * 0.5 + 0.5, y + h + 0.35, -0.04), "cloth")
	r.tint(0.80, 0.79, 0.74)
	var tear := w * r.rng.randf_range(-0.2, 0.25)
	var q := Vector3(tear, y + h, -0.08)
	# the cloth in two parts, a black gash between them
	r.face([Vector3(w * 0.5, y, -0.08), Vector3(tear + 0.34, y, -0.08), Vector3(tear + 0.10, y + h * 0.55, -0.08), q, Vector3(w * 0.5, y + h, -0.08)], "plaster")
	r.face([Vector3(tear - 0.26, y, -0.08), Vector3(-w * 0.5, y, -0.08), Vector3(-w * 0.5, y + h, -0.08), q, Vector3(tear - 0.02, y + h * 0.55, -0.08)], "plaster")
	r.tint(0.7, 0.69, 0.64)
	r.face([Vector3(tear + 0.34, y, -0.09), Vector3(tear + 0.05, y + 0.1, -0.35), Vector3(tear + 0.16, y + h * 0.4, -0.12)], "plaster", true)
	r.mark(Vector3(-w * 0.26, y + h * 0.62, -0.085), Vector3(0, 0, -1), w * 0.24, h * 0.5, int(o.get("mark", 15)))
	r.mark(Vector3(w * 0.32, y + h * 0.4, -0.085), Vector3(0, 0, -1), w * 0.2, h * 0.7, 13)


static func _drapes(r: PlaceMesh, o: Dictionary) -> void:  # heavy folds from x -w/2 to w/2, h high
	var c: Array = o.get("color", [0.32, 0.05, 0.06])
	var w := float(o.w); var h := float(o.h)
	r.tint(0.5, 0.38, 0.16)
	r.pipe(Vector3(-w * 0.5, h, 0), Vector3(w * 0.5, h, 0), 0.03, "chrome", 7)
	Clinic._cloth(r, Vector3(-w * 0.5, h, 0), Vector3(w * 0.5, h, 0), h - 0.05, Color(c[0], c[1], c[2]))


# The old projector: lamp house, two reels, lens to -z.
static func _projector(r: PlaceMesh) -> void:
	r.tint(0.13, 0.15, 0.14)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.34, 0.0], [0.30, 0.08], [0.12, 0.14], [0.11, 0.92], [0.0, 0.92]], "paint", 14)
	r.vary(Color(0.24, 0.30, 0.28), 0.05)
	r.soft(Vector3(0, 1.18, 0.34), Vector3(0.46, 0.56, 0.72), 0.04, "paint")
	r.soft(Vector3(0, 1.20, -0.20), Vector3(0.24, 0.46, 0.36), 0.03, "paint")
	r.tint(0.10)
	r.pipe(Vector3(0, 1.22, -0.38), Vector3(0, 1.22, -0.66), 0.062, "chrome", 12)
	r.box(Vector3(-0.05, 1.17, -0.665), Vector3(0.05, 1.27, -0.66), "glass_dark")
	r.pipe(Vector3(0, 1.46, 0.45), Vector3(0, 2.2, 0.45), 0.10, "alum", 10)
	for q: Array in [[Vector3(0, 1.86, -0.20), 0.30], [Vector3(0, 0.72, -0.34), 0.30]]:
		r.tint(1)
		r.push(q[0], 0, 0, 90)
		r.turned(Vector3(0, -0.03, 0), [[0.0, 0.0], [q[1], 0.0], [q[1], 0.006], [0.0, 0.006]], "alum", 18)
		r.turned(Vector3(0, 0.03, 0), [[0.0, 0.0], [q[1], 0.0], [q[1], 0.006], [0.0, 0.006]], "alum", 18)
		r.tint(0.07, 0.05, 0.05)
		r.turned(Vector3(0, -0.022, 0), [[0.22, 0.0], [0.22, 0.05]], "plastic", 16)
		r.pop()
	r.tint(0.09, 0.06, 0.05)
	r.tube(PackedVector3Array([Vector3(0, 1.62, -0.36), Vector3(0, 1.42, -0.34), Vector3(0, 1.0, -0.36), Vector3(0, 0.9, -0.56)]), 0.010, "plastic", 4)
	r.solid(Vector3(0, 0.75, 0.1), Vector3(0.5, 1.5, 1.2))


static func _cans(r: PlaceMesh, o: Dictionary) -> void:  # stacks of film cans, one open with its film all over the floor
	for i in int(o.get("n", 3)):
		var x := i * 0.44
		for l in r.rng.randi_range(2, 7):
			r.tint(0.5 + r.rng.randf() * 0.3)
			r.turned(Vector3(x + r.rng.randf_range(-0.02, 0.02), l * 0.05, r.rng.randf_range(-0.02, 0.02)), [[0.0, 0.0], [0.19, 0.0], [0.19, 0.044], [0.17, 0.048], [0.0, 0.044]], "alum", 16)
	var pts := PackedVector3Array()
	for i in 34:
		var a := i * 0.7
		pts.append(Vector3(-0.5 + cos(a) * (0.12 + i * 0.012), 0.02 + 0.03 * (i % 3), -0.3 + sin(a * 1.13) * (0.10 + i * 0.011)))
	r.tint(0.08, 0.05, 0.04)
	r.tube(pts, 0.007, "plastic", 3)


static func _popcorn(r: PlaceMesh) -> void:  # stands on a counter or its own cart (0.8 m)
	r.c3([0.50, 0.08, 0.06])
	r.soft(Vector3(0, 0.44, 0), Vector3(0.78, 0.88, 0.6), 0.02, "paint")
	r.box(Vector3(-0.36, 0.88, -0.28), Vector3(0.36, 0.94, 0.28), "paint")
	r.box(Vector3(-0.38, 1.56, -0.30), Vector3(0.38, 1.78, 0.30), "paint")
	r.word("POPCORN", "oswald", 0.14, Vector3(0, 1.67, -0.302), 180, Color(0.92, 0.80, 0.42), -1.0, 0.01, 0.0)
	r.tint(1)
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.27, 0.27]:
			r.pipe(Vector3(x, 0.94, z), Vector3(x, 1.56, z), 0.012, "chrome", 5)
	r.turned(Vector3(0.05, 1.26, 0), [[0.0, 0.0], [0.13, 0.02], [0.14, 0.15], [0.0, 0.16]], "steel", 12)
	r.vary(Color(0.66, 0.56, 0.34), 0.1)
	r.soft(Vector3(0, 0.99, 0.04), Vector3(0.66, 0.12, 0.46), 0.05, "carpet")
	for i in 26:
		r.vary(Color(0.78, 0.68, 0.42), 0.2)
		r.bx(Vector3(r.rng.randf_range(-0.6, 0.6), 0.012, r.rng.randf_range(-0.9, -0.32)), Vector3(0.022, 0.018, 0.02), "paint", r.rng.randf() * 90)
	r.plain()
	r.quad(Vector3(0.35, 0.94, -0.28), Vector3(-0.35, 0.94, -0.28), Vector3(-0.35, 1.56, -0.28), Vector3(0.35, 1.56, -0.28), "glass")
	r.solid(Vector3(0, 0.89, 0), Vector3(0.78, 1.78, 0.6))


# A film poster in its case on a wall at +z; lit = the tubes behind it still work.
static func _poster(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 0.9)); var y := float(o.get("y", 1.6))
	var fc: Array = o.get("frame", [0.46, 0.36, 0.18])
	r.c3(fc)
	r.soft(Vector3(0, y, -0.04), Vector3(w + 0.16, w * 1.5 + 0.18, 0.07), 0.014, "alum")
	r.tint(0.03)
	r.box(Vector3(-w * 0.5 - 0.02, y - w * 0.75 - 0.02, -0.078), Vector3(w * 0.5 + 0.02, y + w * 0.75 + 0.02, -0.076), "paint")
	r.pic(str(o.get("print", "film_cow")), Vector3(0, y, -0.081), Vector3(0, 0, -1), w, 0, "", bool(o.get("lit", false)))


static func _ropes(r: PlaceMesh, o: Dictionary) -> void:  # n posts along x with sagging red ropes, one post down
	var n := int(o.get("n", 4)); var s := float(o.get("step", 1.5))
	var down := r.rng.randi() % n
	for i in n:
		r.tint(0.66, 0.54, 0.26)
		if i == down:
			r.push(Vector3(i * s + 0.3, 0.05, 0.1), 40, 0, 88)
		else:
			r.push(Vector3(i * s, 0, 0))
		r.turned(Vector3.ZERO, [[0.0, 0.0], [0.16, 0.0], [0.15, 0.03], [0.03, 0.05], [0.024, 0.92], [0.045, 0.96], [0.0, 1.0]], "chrome", 10)
		r.pop()
		if i > 0:
			var a := Vector3((i - 1) * s, 0.88 if i - 1 != down else 0.06, 0.0)
			var b := Vector3(i * s, 0.88 if i != down else 0.06, 0.0)
			var pts := PackedVector3Array()
			for k in 7:
				var t := k / 6.0
				pts.append(a.lerp(b, t) - Vector3.UP * maxf(0.0, 0.26 * 4.0 * t * (1.0 - t)) * (1.0 if minf(a.y, b.y) > 0.5 else 0.1))
			r.vary(Color(0.36, 0.05, 0.05), 0.1)
			r.tube(pts, 0.018, "cloth", 6)


# The glass booth in front of an old cinema's doors.
static func _booth(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.36, 0.07, 0.07])
	r.c3(c)
	r.soft(Vector3(0, 0.52, 0), Vector3(1.7, 1.04, 1.3), 0.03, str(o.get("mat", "wood")))
	r.tint(0.66, 0.54, 0.26)
	r.box(Vector3(-0.92, 1.02, -0.72), Vector3(0.92, 1.08, 0.72), "chrome")
	r.box(Vector3(-0.90, 2.28, -0.70), Vector3(0.90, 2.56, 0.70), "chrome")
	for x: float in [-0.83, 0.0, 0.83]:
		for z: float in [-0.63, 0.63]:
			if x != 0.0 or z < 0.0:
				r.box(Vector3(x - 0.025, 1.08, z - 0.025), Vector3(x + 0.025, 2.28, z + 0.025), "chrome")
	r.plain()
	r.quad(Vector3(0.83, 1.08, -0.63), Vector3(0.0, 1.08, -0.63), Vector3(0.0, 2.28, -0.63), Vector3(0.83, 2.28, -0.63), "glass")
	r.quad(Vector3(-0.83, 1.08, -0.63), Vector3(-0.83, 1.08, 0.63), Vector3(-0.83, 2.28, 0.63), Vector3(-0.83, 2.28, -0.63), "glass")
	r.word("TICKETS", "oswald", 0.18, Vector3(0, 2.42, -0.702), 180, Color(0.30, 0.05, 0.04), -1.0, 0.01, 0.0)
	r.pic("price_2", Vector3(0.42, 1.26, -0.64), Vector3(0, 0, -1), 0.26)
	r.solid(Vector3(0, 1.28, 0), Vector3(1.8, 2.56, 1.4))


static func _arcade(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.12, 0.16, 0.34])
	r.c3(c)
	for s: float in [-0.33, 0.33]:
		var x0 := s - 0.02
		var x1 := s + 0.02
		var p := [Vector2(0.0, -0.40), Vector2(0.95, -0.40), Vector2(1.05, -0.48), Vector2(1.12, -0.30), Vector2(1.62, -0.14), Vector2(1.72, -0.34), Vector2(1.92, -0.34), Vector2(1.92, 0.36), Vector2(0.0, 0.36)]
		for x: float in [x0, x1]:
			var pts: Array = []
			for q: Vector2 in p:
				pts.append(Vector3(x, q.x, q.y))
			for i in range(1, pts.size() - 1):
				r.face([pts[0], pts[i], pts[i + 1]], "plastic", true)
	r.box(Vector3(-0.31, 0.0, -0.36), Vector3(0.31, 0.94, 0.34), "plastic")
	r.tint(0.06)
	r.push(Vector3(0, 1.38, -0.18), 0, 18)
	r.box(Vector3(-0.31, -0.27, 0.0), Vector3(0.31, 0.27, 0.03), "plastic")
	r.box(Vector3(-0.24, -0.20, -0.006), Vector3(0.24, 0.20, 0.0), "screen" if bool(o.get("on", false)) else "glass_dark")
	r.pop()
	r.tint(0.12)
	r.push(Vector3(0, 1.02, -0.34), 0, -12)
	r.soft(Vector3.ZERO, Vector3(0.62, 0.04, 0.24), 0.01, "plastic")
	r.pipe(Vector3(-0.16, 0.0, 0), Vector3(-0.16, 0.10, 0), 0.008, "chrome", 5)
	r.c3([0.6, 0.08, 0.06])
	r.turned(Vector3(-0.16, 0.10, 0), [[0.0, 0.0], [0.022, 0.012], [0.022, 0.03], [0.0, 0.042]], "plastic", 8)
	for i in 3:
		r.turned(Vector3(0.04 + i * 0.08, 0.02, 0.0), [[0.02, 0.0], [0.02, 0.014], [0.0, 0.014]], "plastic", 8)
	r.pop()
	r.word(str(o.get("text", "GRAVEL RACER")), "oswald", 0.10, Vector3(0, 1.82, -0.342), 180, Color(0.92, 0.70, 0.20), 2.0 if bool(o.get("on", false)) else -1.0, 0.004, 0.0)
	r.box(Vector3(-0.31, 1.70, -0.34), Vector3(0.31, 1.92, 0.34), "plastic")
	r.solid(Vector3(0, 0.95, 0), Vector3(0.72, 1.9, 0.78))


static func _chandelier(r: PlaceMesh, o: Dictionary) -> void:  # hangs from y; tilt: one chain has let go
	var y := float(o.get("y", 4.6)); var top := float(o.get("ceil", 6.4))
	r.tint(0.66, 0.54, 0.26)
	r.pipe(Vector3(0, y, 0), Vector3(0, top, 0), 0.012, "chrome", 5)
	r.push(Vector3(0, y, 0), 12, float(o.get("tilt", 9.0)))
	r.turned(Vector3.ZERO, [[0.0, -0.42], [0.06, -0.36], [0.05, -0.1], [0.12, 0.0], [0.05, 0.12], [0.0, 0.12]], "chrome", 12)
	for i in 10:
		var a := TAU * i / 10.0
		var d := Vector3(sin(a), 0, cos(a))
		r.tint(0.66, 0.54, 0.26)
		r.tube(PackedVector3Array([d * 0.08, d * 0.34 - Vector3.UP * 0.14, d * 0.62, d * 0.66 + Vector3.UP * 0.08]), 0.010, "chrome", 5)
		r.tint(0.8)
		r.turned(d * 0.66 + Vector3.UP * 0.08, [[0.0, 0.0], [0.045, 0.02], [0.05, 0.09], [0.03, 0.15]], "bulbs" if i % 3 == 0 else "glass", 7)
		for k in 3:
			r.tint(0.8)
			r.bx(d * (0.30 + k * 0.14) - Vector3.UP * (0.20 + 0.03 * k), Vector3(0.012, 0.10, 0.012), "glass", rad_to_deg(a))
	r.pop()


static func _speaker(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 2.6))
	r.tint(0.05)
	r.soft(Vector3(0, y, -0.14), Vector3(0.44, 0.62, 0.26), 0.02, "plastic", 0, -8)
	r.tint(0.10)
	r.soft(Vector3(0, y, -0.29), Vector3(0.36, 0.52, 0.02), 0.008, "cloth", 0, -8)


static func _stage(r: PlaceMesh, o: Dictionary) -> void:  # w x d boards at h, a rounded edge with dead footlights; steps at both ends
	var w := float(o.w); var d := float(o.d); var h := float(o.get("h", 0.7))
	r.tint(0.34, 0.22, 0.14)
	r.box(Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, h, d * 0.5), "plank")
	r.tint(0.26, 0.14, 0.09)
	r.soft(Vector3(0, h - 0.03, -d * 0.5), Vector3(w + 0.04, 0.10, 0.14), 0.04, "wood")
	for i in int(w / 0.8):
		r.tint(0.6)
		r.turned(Vector3(-w * 0.5 + 0.4 + i * 0.8, h + 0.02, -d * 0.5 + 0.02), [[0.0, 0.0], [0.05, 0.0], [0.05, 0.05], [0.0, 0.09]], "bulbs" if r.rng.randf() < 0.12 else "plastic", 7)
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	for s: float in [-1.0, 1.0]:
		for i in 4:
			r.tint(0.36, 0.24, 0.15)
			r.box(Vector3(s * (w * 0.5 - 0.9) - 0.5, 0, -d * 0.5 - 0.3 * (4 - i)), Vector3(s * (w * 0.5 - 0.9) + 0.5, h * (i + 1) / 5.0, -d * 0.5 - 0.3 * (3 - i)), "plank")
		r.k.ramp(r.frame * Vector3(s * (w * 0.5 - 0.9), 0.0, -d * 0.5 - 1.5), r.frame * Vector3(s * (w * 0.5 - 0.9), h, -d * 0.5), 1.0, 0.1, "")


# A straight flight inside: climbs along +x from the frame, `run` long, `y` high, `w` wide, carpeted, solid below, a rail on the side(s) "sides" (+1 = +z).
static func _flight(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 3.48)); var run := float(o.get("run", 5.6)); var w := float(o.get("w", 1.5))
	var n := roundi(y / 0.174)
	for i in n:
		r.c3(o.get("wood", [0.32, 0.19, 0.12]), 0.05)
		r.box(Vector3(run * i / n, 0, -w * 0.5), Vector3(run * (i + 1) / n, y * (i + 1) / n - 0.012, w * 0.5), "wood")
		r.c3(o.get("carpet", [0.34, 0.09, 0.10]), 0.05)
		r.box(Vector3(run * i / n - 0.012, y * (i + 1) / n - 0.012, -w * 0.38), Vector3(run * (i + 1) / n, y * (i + 1) / n, w * 0.38), "carpet")
		r.box(Vector3(run * i / n - 0.012, y * i / n, -w * 0.38), Vector3(run * i / n, y * (i + 1) / n, w * 0.38), "carpet")
	for s: Variant in o.get("sides", [1.0]):
		var z := float(s) * (w * 0.5 - 0.04)
		r.c3(o.get("wood", [0.32, 0.19, 0.12]))
		r.pipe(Vector3(0, 0.96, z), Vector3(run, y + 0.96, z), 0.034, "wood", 8)
		for i in n:
			r.tint(1)
			r.pipe(Vector3(run * (i + 0.5) / n, y * (i + 1) / n, z), Vector3(run * (i + 0.5) / n, y * (i + 0.5) / n + 0.94, z), 0.009, "iron", 4)
	var L := Vector2(run, y).length()
	var b := Basis(Vector3.BACK, atan2(y, run))
	r.k.box_xf(r.frame * Transform3D(b, Vector3(run * 0.5, y * 0.5, 0) - b * Vector3(0, 0.1, 0)), Vector3(L, 0.2, w), "", true)


static func _rail(r: PlaceMesh, o: Dictionary) -> void:  # a balustrade along x, w long: solid front (balcony) or iron bars
	var w := float(o.w); var h := float(o.get("h", 1.0))
	if bool(o.get("panel", false)):
		r.c3(o.get("color", [0.42, 0.26, 0.15]))
		r.soft(Vector3(0, h * 0.5 - 0.2, 0), Vector3(w, h + 0.3, 0.12), 0.03, "plaster")
		r.tint(0.60, 0.48, 0.24)
		for i in int(w / 1.1):
			r.soft(Vector3(-w * 0.5 + 0.55 + i * 1.1, h * 0.5 - 0.18, 0.075), Vector3(0.8, h * 0.6, 0.03), 0.012, "chrome")
		r.c3([0.30, 0.17, 0.11])
		r.soft(Vector3(0, h, 0), Vector3(w, 0.08, 0.2), 0.03, "wood")
	else:
		for i in int(w / 0.14) + 1:
			r.pipe(Vector3(-w * 0.5 + i * 0.14, 0, 0), Vector3(-w * 0.5 + i * 0.14, h, 0), 0.009, "iron", 4)
		r.c3([0.32, 0.19, 0.12])
		r.soft(Vector3(0, h, 0), Vector3(w, 0.06, 0.09), 0.02, "wood")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.12))


# --- the front of an old theatre (zone "out") --------------------------------------------------------------------------

# A canopy hung over the pavement: w x d at y, letters on its three faces, bulbs under it. lines = [first, second] (front), side = text on the ends.
static func _marquee(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var y := float(o.get("y", 3.5)); var h := float(o.get("h", 1.3))
	var c: Array = o.get("color", [0.40, 0.08, 0.07])
	r.c3(c)
	r.box(Vector3(-w * 0.5, y, -d), Vector3(w * 0.5, y + 0.16, 0), "paint")
	r.box(Vector3(-w * 0.5, y + h - 0.16, -d), Vector3(w * 0.5, y + h, 0), "paint")
	r.tint(0.14)
	r.box(Vector3(-w * 0.5 + 0.06, y + 0.16, -d + 0.06), Vector3(w * 0.5 - 0.06, y + h - 0.16, 0), "paint")
	r.tint(0.80, 0.78, 0.68)
	r.box(Vector3(-w * 0.5 + 0.1, y + 0.2, -d + 0.03), Vector3(w * 0.5 - 0.1, y + h - 0.2, -d + 0.06), "plastic")
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(minf(s * (w * 0.5 - 0.06), s * (w * 0.5 - 0.03)), y + 0.2, -d + 0.1), Vector3(maxf(s * (w * 0.5 - 0.06), s * (w * 0.5 - 0.03)), y + h - 0.2, -0.1), "plastic")
	var lines: Array = o.get("lines", [])
	r.fit = w * 0.9
	for i in lines.size():
		var lh := (h - 0.5) / lines.size()
		r.word(str(lines[i]), "bebas" if ResourceLoader.exists("res://assets/fonts/bebas.ttf") else "oswald", lh * 0.72, Vector3(0, y + h - 0.25 - lh * (i + 0.5), -d + 0.028), 180, Color(0.08, 0.08, 0.08), -1.0, 0.02, 0.0)
	r.fit = d * 0.88
	for s: float in [-1.0, 1.0]:
		r.word(str(o.get("side", "NOW")), "oswald", (h - 0.5) * 0.6, Vector3(s * (w * 0.5 - 0.028), y + h * 0.5, -d * 0.5), 90.0 * s, Color(0.08, 0.08, 0.08), -1.0, 0.02, 0.0)
	r.fit = 0.0
	for i in int(w / 0.5):
		for j in int(d / 0.5):
			var on := r.rng.randf() < 0.22
			r.tint(0.7)
			r.turned(Vector3(-w * 0.5 + 0.3 + i * 0.5, y - 0.05, -d + 0.3 + j * 0.5), [[0.0, 0.0], [0.035, 0.015], [0.03, 0.05]], "bulbs" if on else "plastic", 6)
	for x: float in [-w * 0.34, w * 0.34]:
		r.pipe(Vector3(x, y + h, -d + 0.2), Vector3(x, y + h + 2.2, 0.0), 0.025, "iron", 6)
	r.solid(Vector3(0, y + h * 0.5, -d * 0.5), Vector3(w, h, d))


# A tall blade sign standing out from the front, a letter under the other, readable from both sides along the street.
static func _blade(r: PlaceMesh, o: Dictionary) -> void:
	var text := str(o.text); var y := float(o.y); var s := float(o.get("size", 1.1)); var d := float(o.get("d", 1.5))
	var h := text.length() * s * 1.12 + 0.6
	r.c3(o.get("color", [0.40, 0.08, 0.07]))
	r.soft(Vector3(0, y + h * 0.5, -0.35 - d * 0.5), Vector3(0.42, h, d), 0.05, "paint")
	r.c3([0.70, 0.56, 0.22])
	for z: float in [-0.35, -0.35 - d]:
		r.box(Vector3(-0.23, y, z - 0.05), Vector3(0.23, y + h, z + 0.05), "paint")
	for yy: float in [y + 0.8, y + h - 0.8]:
		r.pipe(Vector3(0, yy, -0.4), Vector3(0, yy, 0), 0.05, "iron", 6)
	var ink: Array = o.get("ink", [1.0, 0.42, 0.14])
	for i in text.length():
		var yy := y + h - 0.3 - s * 1.12 * (i + 0.5)
		for e: float in [-1.0, 1.0]:
			r.word(text[i], str(o.get("font", "oswald")), s, Vector3(e * 0.215, yy, -0.35 - d * 0.5), 90.0 * e, Color(ink[0], ink[1], ink[2]), float([0, 0, 1, 0, 2, 0][i % 6]), 0.06, 0.10)
	for i in int(h / 0.32):
		r.tint(0.7)
		r.turned(Vector3(0, y + 0.16 + i * 0.32, -0.42 - d), [[0.0, 0.0], [0.04, 0.02], [0.035, 0.06], [0.0, 0.08]], "bulbs" if r.rng.randf() < 0.3 else "plastic", 6)


# A window of the front: w x h, foot at y; stone sill and head, panes dark, some gone. arch = round head.
static func _window(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.4)); var h := float(o.get("h", 2.2)); var y := float(o.y)
	r.c3(o.get("trim", [0.66, 0.62, 0.52]))
	r.box(Vector3(-w * 0.5 - 0.18, y - 0.2, -0.14), Vector3(w * 0.5 + 0.18, y, 0.0), "stone")
	r.box(Vector3(-w * 0.5 - 0.14, y + h, -0.10), Vector3(w * 0.5 + 0.14, y + h + 0.3, 0.0), "stone")
	if bool(o.get("key", true)):
		r.box(Vector3(-0.13, y + h - 0.02, -0.14), Vector3(0.13, y + h + 0.38, 0.0), "stone")
	r.tint(0.04)
	r.box(Vector3(-w * 0.5, y, -0.012), Vector3(w * 0.5, y + h, -0.004), "paint")
	r.c3([0.42, 0.40, 0.35])
	for x: float in [-w * 0.5, w * 0.5 - 0.07]:
		r.box(Vector3(x, y, -0.07), Vector3(x + 0.07, y + h, -0.01), "wood")
	for yy: float in [y, y + h * 0.5 - 0.03, y + h - 0.07]:
		r.box(Vector3(-w * 0.5, yy, -0.07), Vector3(w * 0.5, yy + 0.07, -0.01), "wood")
	r.box(Vector3(-0.025, y, -0.06), Vector3(0.025, y + h, -0.01), "wood")
	for i in 4:
		if r.rng.randf() < 0.65:
			var x0 := -w * 0.5 if i % 2 == 0 else 0.0
			var y0 := y + (h * 0.5 if i > 1 else 0.0)
			r.plain()
			r.quad(Vector3(x0 + w * 0.5, y0, -0.03), Vector3(x0, y0, -0.03), Vector3(x0, y0 + h * 0.5, -0.03), Vector3(x0 + w * 0.5, y0 + h * 0.5, -0.03), "glass_dark")
	if bool(o.get("boards", false)):
		for i in 4:
			r.vary(Color(0.46, 0.36, 0.25), 0.2)
			r.bx(Vector3(0, y + h * (0.2 + i * 0.2), -0.09), Vector3(w + 0.16, 0.2, 0.03), "plank", 0, 0, r.rng.randf_range(-5, 5))


static func _pilaster(r: PlaceMesh, o: Dictionary) -> void:  # a flat column on the front, y0..y1
	var w := float(o.get("w", 0.7)); var y0 := float(o.y0); var y1 := float(o.y1)
	var m := str(o.get("mat", "stone"))
	r.c3(o.get("color", [0.70, 0.66, 0.56]))
	r.box(Vector3(-w * 0.5, y0, -0.20), Vector3(w * 0.5, y1, 0.0), m)
	r.box(Vector3(-w * 0.5 - 0.08, y0, -0.28), Vector3(w * 0.5 + 0.08, y0 + 0.5, 0.0), "stone")
	r.box(Vector3(-w * 0.5 - 0.10, y1 - 0.45, -0.30), Vector3(w * 0.5 + 0.10, y1, 0.0), "stone")
	r.box(Vector3(-w * 0.5 - 0.05, y1 - 0.62, -0.25), Vector3(w * 0.5 + 0.05, y1 - 0.52, 0.0), "stone")


static func _cornice(r: PlaceMesh, o: Dictionary) -> void:  # stepped stone band along x, w long, foot at y, with brackets
	var w := float(o.w); var y := float(o.y)
	r.c3(o.get("color", [0.70, 0.66, 0.56]))
	r.box(Vector3(-w * 0.5, y, -0.22), Vector3(w * 0.5, y + 0.28, 0.1), "stone")
	r.box(Vector3(-w * 0.5, y + 0.28, -0.42), Vector3(w * 0.5, y + 0.52, 0.1), "stone")
	r.box(Vector3(-w * 0.5, y + 0.52, -0.58), Vector3(w * 0.5, y + 0.68, 0.1), "stone")
	for i in int(w / 0.7):
		r.box(Vector3(-w * 0.5 + 0.25 + i * 0.7, y + 0.02, -0.38), Vector3(-w * 0.5 + 0.43 + i * 0.7, y + 0.30, -0.2), "stone")
