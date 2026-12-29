# PlaceBrickExtra - D-227 what fills the downtown rooms after the first look at them: a grand piano, brass on the wall, bleachers of pallets, tyres, a bench press, the betting board, the drugstore's photo
# corner and card racks (standing or toppled), stools knocked over, pictures fallen off the wall, instrument cases. Front of every piece = -z, wall at +z, y 0 = floor. Same materials as the rest of the
# house, so nothing here costs a mesh. Depends on: PlaceMesh, brick_windows.gd (bpic), bars/{seating, fittings}.gd, street.gd (pallets).
extends RefCounted

const Win := preload("res://tools/landmarks/places/brick_windows.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Street := preload("res://tools/landmarks/places/street.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"grand_piano": _grand(r)
		"brass_wall": _brass_wall(r, o)
		"pallet_bleachers": _bleachers(r, o)
		"tyre_stack": _tyres(r, o)
		"bench_press": _press(r)
		"bet_board": _bets(r)
		"photo_corner": _photo(r)
		"card_rack": _cards(r, o)
		"stool_down": _stool(r, o)
		"fallen_frame": _frame(r, o)
		"music_cases": _cases(r, o)
		_: return false
	r.plain()
	return true


static func _grand(r: PlaceMesh) -> void:  # the lid is up, one leg gave way: it kneels
	r.push(Vector3(0, -0.05, 0), 0, -4, 3)
	var black := [0.045, 0.04, 0.045]
	var rim: Array = []  # seen from above: keys at -z, the long straight side at -x
	for q: Array in [[-0.75, -0.55], [0.75, -0.55], [0.75, 0.15], [0.62, 0.45], [0.28, 0.72], [0.10, 1.10], [-0.10, 1.38], [-0.42, 1.50], [-0.68, 1.38], [-0.75, 1.10]]:
		rim.append(Vector2(q[0], q[1]))
	for lid: Array in [[0.72, 0.0], [1.0, 1.0]]:
		var pts: Array = rim.map(func(v: Vector2) -> Vector3: return Vector3(v.x, float(lid[0]) + float(lid[1]) * 0.75 * (v.x + 0.75), v.y))
		r.c3(black)
		r.face(pts, "paint", true)
	r.c3([0.55, 0.42, 0.18])
	r.face(rim.map(func(v: Vector2) -> Vector3: return Vector3(v.x * 0.93, 0.90, 0.45 + (v.y - 0.45) * 0.92)), "paint", true)
	for i in rim.size():
		var a: Vector2 = rim[i]; var b: Vector2 = rim[(i + 1) % rim.size()]
		r.c3(black)
		r.face([Vector3(a.x, 0.72, a.y), Vector3(b.x, 0.72, b.y), Vector3(b.x, 1.0, b.y), Vector3(a.x, 1.0, a.y)], "paint", true)
	r.c3([0.66, 0.62, 0.50])
	r.box(Vector3(-0.66, 0.80, -0.72), Vector3(0.66, 0.83, -0.55), "paint")
	r.c3(black)
	for i in 21:
		if i % 7 != 2 and i % 7 != 6:
			r.box(Vector3(-0.62 + i * 0.0625, 0.83, -0.65), Vector3(-0.59 + i * 0.0625, 0.845, -0.55), "paint")
	r.box(Vector3(-0.75, 0.70, -0.76), Vector3(0.75, 0.80, -0.50), "paint")
	for q: Array in [[-0.62, -0.45], [0.62, -0.45], [-0.45, 1.2]]:
		r.turned(Vector3(q[0], 0.02, q[1]), [[0.03, 0.0], [0.045, 0.1], [0.07, 0.6], [0.08, 0.7]], "paint", 9)
	r.pipe(Vector3(0.6, 0.95, 0.2), Vector3(0.5, 1.72, 0.2), 0.012, "wood", 5)
	r.pop()
	r.c3([0.05, 0.045, 0.05])
	r.soft(Vector3(0.1, 0.46, -1.15), Vector3(0.75, 0.09, 0.34), 0.03, "vinyl", 8)
	for x: float in [-0.22, 0.42]:
		r.box(Vector3(x - 0.02, 0, -1.25), Vector3(x + 0.02, 0.42, -1.05), "wood")
	r.solid(Vector3(0, 0.5, 0.2), Vector3(1.5, 1.0, 1.6))


static func _brass_wall(r: PlaceMesh, o: Dictionary) -> void:  # trumpets, a tuba, a french horn on hooks, some hooks empty
	var w := float(o.get("w", 2.6))
	r.vary(Color(0.32, 0.22, 0.15), 0.05)
	r.box(Vector3(-w * 0.5, 1.0, -0.03), Vector3(w * 0.5, 2.7, 0.0), "wood")
	var n := int(w / 0.62)
	for i in n:
		for k in 2:
			var c := Vector3(-w * 0.5 + (i + 0.5) * w / n, 1.45 + k * 0.78, -0.14)
			r.tint(0.3, 0.3, 0.28)
			r.pipe(c + Vector3(0, 0.22, 0.11), c + Vector3(0, 0.24, -0.02), 0.008, "chrome", 5)
			if r.rng.randf() < 0.22:
				continue
			r.vary(Color(0.74, 0.55, 0.22) if (i + k) % 3 > 0 else Color(0.66, 0.64, 0.58), 0.08)
			var big := (i + k) % 3 == 1
			var ring := PackedVector3Array()
			for t in 15:
				ring.append(c + Vector3(cos(TAU * t / 14.0) * (0.17 if big else 0.05), sin(TAU * t / 14.0) * (0.17 if big else 0.12), 0))
			r.tube(ring, 0.022 if big else 0.012, "chrome", 6)
			r.push(c + Vector3(0.05, -0.02, -0.02), 0, 0, -120 if big else -90)
			r.turned(Vector3.ZERO, [[0.016, -0.18], [0.018, 0.05], [0.04, 0.17], [0.14 if big else 0.062, 0.27], [0.13 if big else 0.056, 0.268], [0.03, 0.16]], "chrome", 12)
			r.pop()


static func _bleachers(r: PlaceMesh, o: Dictionary) -> void:  # three steps of pallets with planks on them, w long, climbing to +z
	var w := float(o.get("w", 3.0))
	for s in 3:
		var h := 0.42 * (s + 1)
		var z := -0.62 + s * 0.62
		for i in int(ceilf(w / 1.2)):
			var x := -w * 0.5 + (i + 0.5) * w / ceilf(w / 1.2)
			for y in int(h / 0.14):
				r.vary(Color(0.50, 0.38, 0.25), 0.18)
				r.box(Vector3(x - 0.56, y * 0.14 + 0.03, z - 0.28), Vector3(x + 0.56, y * 0.14 + 0.05, z + 0.28), "plank")
				for e: float in [-0.5, 0.0, 0.5]:
					r.box(Vector3(x + e - 0.045, y * 0.14 - 0.06, z - 0.27), Vector3(x + e + 0.045, y * 0.14 + 0.03, z + 0.27), "plank", false)
		r.vary(Color(0.40, 0.30, 0.21), 0.12)
		r.box(Vector3(-w * 0.5, h - 0.02, z - 0.30), Vector3(w * 0.5, h + 0.02, z + 0.30), "plank")
		r.solid(Vector3(0, h * 0.5, z), Vector3(w, h, 0.62))
	for i in 5:  # what people left on it
		var s := i % 3
		var p := Vector3(r.rng.randf_range(-w * 0.4, w * 0.4), 0.42 * (s + 1) + 0.02, -0.62 + s * 0.62)
		if i % 2 == 0:
			r.can(p, 0.034, 0.12, i * 3)
		else:
			r.vary(Color(0.36, 0.16, 0.14), 0.3)
			r.soft(p + Vector3.UP * 0.05, Vector3(0.42, 0.09, 0.32), 0.03, "cloth", r.rng.randf() * 90)


static func _tyre(r: PlaceMesh, rad: float) -> void:
	r.tint(0.085)
	r.turned(Vector3.ZERO, [[rad * 0.58, 0.0], [rad * 0.94, 0.01], [rad, 0.05], [rad, 0.17], [rad * 0.94, 0.21], [rad * 0.58, 0.22]], "rubber", 16)
	r.turned(Vector3.ZERO, [[rad * 0.58, 0.22], [rad * 0.52, 0.11], [rad * 0.58, 0.0]], "rubber", 16, true)


static func _tyres(r: PlaceMesh, o: Dictionary) -> void:  # n in a pile, one lying before it with a sledgehammer
	var n := int(o.get("n", 3))
	for i in n:
		r.push(Vector3(r.rng.randf_range(-0.05, 0.05), i * 0.215, r.rng.randf_range(-0.05, 0.05)))
		_tyre(r, 0.40)
		r.pop()
	r.solid_round(Vector3.ZERO, 0.40, n * 0.22)
	if bool(o.get("big", false)):
		r.push(Vector3(1.05, 0, -0.35), 0, 0, 0)
		_tyre(r, 0.62)
		r.pop()
		r.solid_round(Vector3(1.05, 0, -0.35), 0.62, 0.22)
		r.vary(Color(0.50, 0.38, 0.24), 0.1)
		r.pipe(Vector3(0.55, 0.26, -0.75), Vector3(1.3, 0.30, -0.15), 0.017, "wood", 6)
		r.tint(0.2)
		r.bx(Vector3(1.33, 0.31, -0.13), Vector3(0.09, 0.09, 0.2), "iron", 40)


static func _press(r: PlaceMesh) -> void:
	r.tint(0.13)
	r.soft(Vector3(0, 0.45, 0), Vector3(0.30, 0.09, 1.25), 0.025, "vinyl")
	for q: Array in [[0.0, -0.5], [0.0, 0.5]]:
		r.box(Vector3(-0.24, 0, float(q[1]) - 0.03), Vector3(0.24, 0.05, float(q[1]) + 0.03), "iron")
		r.box(Vector3(-0.03, 0.03, float(q[1]) - 0.03), Vector3(0.03, 0.42, float(q[1]) + 0.03), "iron")
	for x: float in [-0.55, 0.55]:
		r.pipe(Vector3(x, 0, 0.55), Vector3(x, 1.08, 0.55), 0.028, "iron", 7)
		r.box(Vector3(x - 0.05, 0.98, 0.44), Vector3(x + 0.05, 1.02, 0.60), "iron")
	r.tint(0.62, 0.60, 0.56)
	r.pipe(Vector3(-0.98, 1.06, 0.50), Vector3(0.98, 1.06, 0.50), 0.014, "chrome", 8, true)
	for e: float in [-1.0, 1.0]:
		r.push(Vector3(e * 0.80, 1.06, 0.50), 0, 0, 90)
		r.tint(0.10)
		r.turned(Vector3(0, -0.05, 0), [[0.0, 0.0], [0.20, 0.0], [0.21, 0.02], [0.20, 0.045], [0.14, 0.05], [0.13, 0.10], [0.0, 0.10]], "iron", 16)
		r.pop()
	r.solid(Vector3(0, 0.27, 0), Vector3(0.6, 0.54, 1.35))
	r.solid(Vector3(0, 0.55, 0.52), Vector3(1.95, 1.1, 0.16))


static func _bets(r: PlaceMesh) -> void:  # tonight's odds in chalk, tickets on nails, a shelf with the cash tin
	r.tint(0.30, 0.20, 0.13)
	r.box(Vector3(-1.05, 1.0, -0.05), Vector3(1.05, 2.5, 0.0), "wood")
	r.tint(0.055, 0.075, 0.065)
	r.box(Vector3(-0.98, 1.07, -0.06), Vector3(0.98, 2.43, -0.045), "paint")
	r.fit = 1.8
	r.word("TONIGHT", "marker", 0.22, Vector3(0, 2.26, -0.066), 180, Color(0.80, 0.78, 0.68), -1.0, 0.003, 0.0)
	var rows := [["YOU", "2 : 1"], ["CORN DOG", "2 : 1"], ["PASTOR PAIN", "5 : 2"], ["BIG ROW", "4 : 1"], ["THE ACCOUNTANT", "dont"]]
	r.fit = 1.1
	for i in rows.size():
		var y := 1.98 - i * 0.19
		var c := Color(0.72, 0.70, 0.60) if i % 2 == 0 else Color(0.74, 0.60, 0.34)
		r.word(rows[i][0], "marker", 0.12, Vector3(0.36, y, -0.066), 180, c, -1.0, 0.003, 0.0)
		r.word(rows[i][1], "marker", 0.12, Vector3(-0.66, y, -0.066), 180, c, -1.0, 0.003, 0.0)
	r.fit = 0.0
	r.vary(Color(0.34, 0.24, 0.16), 0.05)
	r.box(Vector3(-1.05, 0.92, -0.30), Vector3(1.05, 0.96, 0.0), "wood")
	for i in 12:
		r.vary(Color(0.72, 0.66, 0.50), 0.2)
		r.bx(Vector3(-0.9 + i * 0.16, 0.90, -0.31), Vector3(0.07, 0.13, 0.004), "paint", 0, r.rng.randf_range(-12, 4), r.rng.randf_range(-14, 14))
	r.tint(0.24, 0.32, 0.28)
	r.soft(Vector3(0.6, 1.02, -0.16), Vector3(0.30, 0.12, 0.20), 0.015, "paint", 12)


static func _photo(r: PlaceMesh) -> void:  # "one hour photo": a counter, the machine, envelopes nobody fetched, prints on a string
	r.c3([0.62, 0.52, 0.20])
	r.box(Vector3(-1.2, 0, -0.55), Vector3(1.2, 0.95, -0.10), "paint")
	r.tint(0.24)
	r.box(Vector3(-1.24, 0.95, -0.60), Vector3(1.24, 0.99, -0.05), "wood")
	r.solid(Vector3(0, 0.5, -0.32), Vector3(2.45, 1.0, 0.55))
	r.c3([0.70, 0.68, 0.60])
	r.soft(Vector3(-0.65, 1.24, -0.32), Vector3(0.86, 0.50, 0.42), 0.03, "plastic")
	r.tint(0.08)
	r.box(Vector3(-1.0, 1.18, -0.54), Vector3(-0.35, 1.30, -0.525), "paint")
	r.c3([0.70, 0.20, 0.12])
	r.box(Vector3(-1.25, 2.35, -0.10), Vector3(1.25, 2.80, -0.03), "paint")
	r.fit = 2.3
	r.word("ONE HOUR PHOTO", "bebas", 0.30, Vector3(0, 2.57, -0.105), 180, Color(0.92, 0.88, 0.72), -1.0, 0.012, 0.0)
	r.fit = 0.0
	r.tint(0.3)
	r.tube(PackedVector3Array([Vector3(-1.2, 2.05, -0.05), Vector3(0, 1.93, -0.07), Vector3(1.2, 2.05, -0.05)]), 0.004, "rubber", 3)
	for i in 9:
		var x := -1.05 + i * 0.26
		r.vary(Color(0.74, 0.70, 0.60), 0.1)
		r.bx(Vector3(x, 1.88, -0.075), Vector3(0.13, 0.17, 0.004), "paint", 0, 0, r.rng.randf_range(-9, 9))
		r.vary(Color(0.30, 0.34, 0.30) if i % 3 > 0 else Color(0.46, 0.26, 0.18), 0.3)
		r.bx(Vector3(x, 1.89, -0.080), Vector3(0.11, 0.125, 0.004), "paint", 0, 0, 0)
	for i in 14:
		r.vary(Color(0.72, 0.58, 0.20), 0.15)
		r.bx(Vector3(0.12 + 0.07 * (i % 7) * 1.9, 1.07 + 0.03 * (i / 7), -0.30 + 0.16 * (i / 7)), Vector3(0.03, 0.16, 0.13), "paint", r.rng.randf_range(-8, 8), 0, r.rng.randf_range(-20, 8))


static func _cards(r: PlaceMesh, o: Dictionary) -> void:  # a turning rack of greeting cards; down = it lies there and the cards round it
	var down := bool(o.get("down", false))
	r.push(Vector3(0, 0.24 if down else 0.0, 0), 0, -84.0 if down else 0.0)
	r.tint(0.52, 0.50, 0.46)
	r.turned(Vector3.ZERO, [[0.30, 0.0], [0.28, 0.03], [0.03, 0.05], [0.02, 1.72], [0.0, 1.74]], "chrome", 10)
	for k in 4:
		r.push(Vector3.ZERO, 90 * k + 20)
		for y in 5:
			r.tint(0.45)
			r.box(Vector3(-0.20, 0.42 + y * 0.26, -0.26), Vector3(0.20, 0.43 + y * 0.26, -0.18), "chrome", false)
			for i in 3:
				if r.rng.randf() < (0.65 if down else 0.3):
					continue
				r.vary([Color(0.68, 0.30, 0.28), Color(0.72, 0.68, 0.52), Color(0.30, 0.42, 0.46), Color(0.66, 0.56, 0.24)][r.rng.randi() % 4], 0.15)
				r.bx(Vector3(-0.13 + i * 0.13, 0.53 + y * 0.26, -0.22), Vector3(0.115, 0.17, 0.006), "paint", 0, -12)
		r.pop()
	r.pop()
	if down:
		for i in 26:
			r.vary([Color(0.68, 0.30, 0.28), Color(0.72, 0.68, 0.52), Color(0.30, 0.42, 0.46), Color(0.66, 0.56, 0.24)][i % 4], 0.15)
			r.bx(Vector3(r.rng.randfn(0, 0.55), 0.006 + 0.002 * (i % 4), r.rng.randf_range(-1.7, 0.4)), Vector3(0.115, 0.004, 0.17), "paint", r.rng.randf() * 360)
		r.solid(Vector3(0, 0.24, -0.85), Vector3(0.5, 0.48, 1.6))
	else:
		r.solid_round(Vector3.ZERO, 0.28, 1.7)


static func _stool(r: PlaceMesh, o: Dictionary) -> void:
	r.push(Vector3(0, 0.20, 0), 0, -88)
	r.tint(0.55, 0.54, 0.50)
	r.turned(Vector3.ZERO, [[0.20, 0.0], [0.19, 0.03], [0.03, 0.06], [0.03, 0.60]], "chrome", 14)
	r.c3(o.get("color", [0.45, 0.12, 0.10]), 0.05)
	r.turned(Vector3(0, 0.60, 0), [[0.05, 0.0], [0.20, 0.01], [0.21, 0.05], [0.19, 0.09], [0.0, 0.11]], "vinyl", 16)
	r.pop()


static func _frame(r: PlaceMesh, o: Dictionary) -> void:  # a picture off its nail: leaning on the wall behind it (lean) or flat on the floor, broken glass before it
	var w := float(o.get("w", 1.1))
	if bool(o.get("lean", true)):
		Win.bpic(r, str(o.id), Vector3(0, w * 0.42 + 0.02, -0.20), w, float(o.get("roll", 0.0)), "wood", [0.34, 0.24, 0.12], -14.0, w * 0.8)
	else:
		r.push(Vector3(0, 0.03, 0), 0, 88)
		Win.bpic(r, str(o.id), Vector3.ZERO, w, 0.0, "wood", [0.34, 0.24, 0.12], 0.0, w * 0.8)
		r.pop()
	for i in 9:
		r.vary(Color(0.55, 0.60, 0.58), 0.1)
		var p := Vector3(r.rng.randf_range(-w * 0.6, w * 0.6), 0.006, r.rng.randf_range(-0.95, -0.35))
		var s := r.rng.randf_range(0.03, 0.09)
		r.face([p, p + Vector3(s, 0, s * 0.3), p + Vector3(s * 0.2, 0, s)], "plastic", true)


static func _cases(r: PlaceMesh, o: Dictionary) -> void:  # black cases, some open with red plush, empty
	for i in int(o.get("n", 5)):
		var l: float = [1.1, 0.62, 0.95, 0.5, 1.2][i % 5]
		r.push(Vector3(r.rng.randf_range(-0.25, 0.25), 0.075 + 0.15 * (i / 2), (i % 2 - 0.5) * 0.52), r.rng.randf_range(-16, 16))
		r.vary(Color(0.07, 0.065, 0.06) if i % 3 > 0 else Color(0.30, 0.20, 0.13), 0.1)
		r.soft(Vector3.ZERO, Vector3(l, 0.145, 0.38), 0.05, "vinyl")
		r.tint(0.60, 0.55, 0.40)
		for x: float in [-l * 0.3, l * 0.3]:
			r.box(Vector3(x - 0.03, -0.02, -0.196), Vector3(x + 0.03, 0.02, -0.186), "chrome")
		r.pop()
	r.solid(Vector3(0, 0.22, 0), Vector3(1.2, 0.44, 0.95))
