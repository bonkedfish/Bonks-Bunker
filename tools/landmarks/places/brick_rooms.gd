# PlaceBrickRooms - D-227 what stands inside the downtown houses one can enter: the library (bookcases with printed spines, card catalogue, book cart, frog seats, reading lamps), the music shop (guitar
# wall, amplifiers, keyboards, brass in cases, sheet music), the fight gym (ring with ropes, mats, heavy bags, the board of the ladder), the drugstore (marble soda fountain, apothecary drawers, telephone booth,
# scale), the donut shop (glass case, sugar table), the coffee roaster (drum roaster, sacks, bean bins), the brewery (copper kettles, casks), the radio station (desk, microphones, tape machine, racks),
# the museum (paintings, plinths, a crane of wire, benches) and columns outside. Every piece: front = -z, wall at +z, y 0 = floor. "print" = a picture of brick_prints.png.
# Depends on: PlaceMesh, brick_windows.gd (bpic), goods.gd, bars/{fittings, seating, stage_gear}.gd.
extends RefCounted

const Win := preload("res://tools/landmarks/places/brick_windows.gd")
const Goods := preload("res://tools/landmarks/places/goods.gd")
const Fit := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Gear := preload("res://tools/landmarks/bars/stage_gear.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"print": Win.bpic(r, str(o.id), Vector3(0, float(o.get("y", 1.6)), 0), float(o.get("w", 0.6)), float(o.get("roll", r.rng.randf_range(-1.5, 1.5))), str(o.get("frame", "")), o.get("wood", [0.24, 0.17, 0.11]))
		"bookcase": _bookcase(r, o)
		"card_catalogue": _catalogue(r)
		"book_cart": _book_cart(r)
		"book_pile": _book_pile(r, o)
		"frog": _frog(r, o)
		"read_table": _read_table(r, o)
		"wood_desk": _desk(r, o)
		"guitar_wall": _guitar_wall(r, o)
		"guitars": _guitars(r, o)
		"amps": _amps(r, o)
		"keyboard": _keyboard(r, o)
		"kit": Gear.kit(r, Vector3.ZERO, 0.0, Color(o.color[0], o.color[1], o.color[2]) if o.has("color") else Color(0.40, 0.08, 0.07))
		"brass_case": _brass_case(r, o)
		"horn": _horn(r, str(o.get("kind", "trumpet")))
		"sheet_rack": _sheet_rack(r, o)
		"upright": _upright(r, o)
		"fight_ring": _ring(r, o)
		"mats": _mats(r, o)
		"heavy_bag": _bag(r, o)
		"speed_bag": _speed(r)
		"ladder_board": _ladder_board(r)
		"glove_rail": _gloves(r, o)
		"soda_fountain": _fountain(r, o)
		"back_bar": _back_bar(r, o)
		"apothecary": _apothecary(r, o)
		"phone_booth": _booth(r)
		"coin_scale": _scale(r)
		"glass_case": _glass_case(r, o)
		"sugar_table": _sugar(r)
		"roaster": _roaster(r)
		"bean_sacks": _sacks(r, o)
		"bean_bins": _bins(r, o)
		"kettle": _kettle(r, o)
		"casks": _casks(r, o)
		"air_desk": _radio_desk(r)
		"mic_arm": _mic(r)
		"tape_deck": _tape(r)
		"rack19": _rack(r, o)
		"foam": _foam(r, o)
		"on_air": _on_air(r, o)
		"canvas": _canvas(r, o)
		"plinth": _plinth(r, o)
		"wire_crane": _wire_crane(r)
		"art_crate": _art_crate(r, o)
		"mus_bench": _mus_bench(r, o)
		"columns": _columns(r, o)
		"steps": _steps(r, o)
		"pediment": _pediment(r, o)
		"soldier": _soldier(r)
		"counter_top": _counter(r, o)
		"tin": _tin(r, o)
		_: return false
	return true


static func _c(o: Dictionary, key: String, otherwise: Array) -> Array:
	return o.get(key, otherwise)


# --- library -------------------------------------------------------------------------------------------------------------

# w long, h high, lv shelves; two = books on both sides; full 0..1; end = print on its end panel. The rows of spines are pictures, some books are real and stick out.
static func _bookcase(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.7)); var h := float(o.get("h", 2.1)); var two := bool(o.get("two", false))
	var d := 0.60 if two else 0.32
	var wood := _c(o, "wood", [0.34, 0.23, 0.15])
	var lv := int(o.get("lv", 6 if h > 1.8 else 3))
	var full := float(o.get("full", 0.75))
	var z0 := -d * 0.5 if two else -d
	r.c3(wood, 0.04)
	for e: float in [-w * 0.5 - 0.015, w * 0.5 - 0.015]:
		r.box(Vector3(e, 0, z0), Vector3(e + 0.03, h, z0 + d), "wood")
	r.box(Vector3(-w * 0.5, h - 0.03, z0), Vector3(w * 0.5, h, z0 + d), "wood")
	r.box(Vector3(-w * 0.5, 0, z0 + 0.03), Vector3(w * 0.5, 0.09, z0 + d - 0.03), "wood")
	r.c3([float(wood[0]) * 0.5, float(wood[1]) * 0.5, float(wood[2]) * 0.5])
	r.box(Vector3(-w * 0.5, 0.09, -0.012 if two else -0.02), Vector3(w * 0.5, h, 0.012 if two else 0.0), "wood")
	var step := (h - 0.12) / lv
	var bays := maxi(1, roundi(w / 1.0))
	for side: float in ([1.0, -1.0] if two else [1.0]):
		r.push(Vector3.ZERO, 0.0 if side > 0.0 else 180.0)
		for l in lv:
			var y := 0.09 + l * step
			r.c3(wood, 0.06)
			r.box(Vector3(-w * 0.5, y - 0.02, z0), Vector3(w * 0.5, y, 0.0), "wood")
			for i in bays:
				var x0 := -w * 0.5 + w * i / bays + 0.02; var x1 := -w * 0.5 + w * (i + 1) / bays - 0.02
				if i > 0:
					r.c3(wood, 0.04)
					r.box(Vector3(x0 - 0.035, y, z0 + 0.01), Vector3(x0 - 0.005, y + step, 0.0), "wood")
				if r.rng.randf() > full:
					if r.rng.randf() < 0.5:  # a few that lie
						for k in r.rng.randi_range(1, 4):
							_book(r, Vector3(lerpf(x0, x1, 0.4) + r.rng.randf_range(-0.1, 0.1), y + k * 0.035 - 0.017, z0 + 0.14), r.rng.randf_range(-20, 20))
					continue
				var bh := minf(step - 0.03, (x1 - x0) / 4.05)
				Win.bpic(r, "spines_%d" % (r.rng.randi() % 7), Vector3((x0 + x1) * 0.5, y + bh * 0.5, z0 + 0.035), x1 - x0, 0.0, "", [0, 0, 0], 0.0, bh)
				r.tint(0.40, 0.35, 0.27)
				r.box(Vector3(x0, y, z0 + 0.04), Vector3(x1, y + bh * 0.80, -0.02), "cloth")
		r.pop()
	if o.has("end"):
		r.push(Vector3(-w * 0.5 - 0.02, 1.55, z0 + d * 0.5), 90)
		Win.bpic(r, str(o.end), Vector3(0, 0, 0), minf(d * 0.8, 0.44))
		r.pop()
	if bool(o.get("solid", true)):
		r.solid(Vector3(0, h * 0.5, z0 + d * 0.5), Vector3(w, h, d))


static func _book(r: PlaceMesh, p: Vector3, yaw: float) -> void:
	var c: Array = [[0.36, 0.11, 0.09], [0.13, 0.20, 0.30], [0.16, 0.27, 0.19], [0.46, 0.35, 0.16], [0.22, 0.16, 0.13], [0.55, 0.50, 0.40]][r.rng.randi() % 6]
	var s := Vector3(r.rng.randf_range(0.14, 0.18), r.rng.randf_range(0.024, 0.045), r.rng.randf_range(0.20, 0.25))
	r.c3(c, 0.1)
	r.bx(p, s, "cloth", yaw)
	r.tint(0.62, 0.57, 0.46)
	r.bx(p + Vector3(0.0, 0.0, 0.0), Vector3(s.x + 0.002, s.y * 0.7, s.z * 0.96), "cloth", yaw)


static func _book_pile(r: PlaceMesh, o: Dictionary) -> void:  # n books fallen within rad
	var rad := float(o.get("rad", 0.7))
	for i in int(o.get("n", 16)):
		var a := r.rng.randf() * TAU; var k := sqrt(r.rng.randf()) * rad
		_book(r, Vector3(cos(a) * k, 0.02 + 0.05 * (1.0 - k / rad) * r.rng.randi_range(0, 4), sin(a) * k), r.rng.randf() * 360)


static func _catalogue(r: PlaceMesh) -> void:
	r.c3([0.42, 0.28, 0.17])
	r.box(Vector3(-0.75, 0.35, -0.42), Vector3(0.75, 1.32, 0.0), "wood")
	for x: float in [-0.70, 0.62]:
		for z: float in [-0.38, -0.10]:
			r.box(Vector3(x, 0, z), Vector3(x + 0.08, 0.35, z + 0.08), "wood")
	for i in 6:
		for j in 6:
			var out := 0.22 if r.rng.randf() < 0.07 else 0.0
			r.c3([0.46, 0.31, 0.19], 0.08)
			r.box(Vector3(-0.73 + i * 0.245, 0.38 + j * 0.155, -0.435 - out), Vector3(-0.50 + i * 0.245, 0.52 + j * 0.155, -0.42), "wood")
			r.tint(0.55, 0.44, 0.22)
			r.box(Vector3(-0.66 + i * 0.245, 0.43 + j * 0.155, -0.445 - out), Vector3(-0.57 + i * 0.245, 0.48 + j * 0.155, -0.435 - out), "chrome")
	r.solid(Vector3(0, 0.66, -0.21), Vector3(1.5, 1.32, 0.42))
	r.plain()


static func _book_cart(r: PlaceMesh) -> void:
	r.c3([0.30, 0.36, 0.38])
	for e: float in [-0.46, 0.44]:
		r.box(Vector3(e, 0.12, -0.2), Vector3(e + 0.02, 1.05, 0.2), "paint")
	for i in 3:
		r.c3([0.30, 0.36, 0.38])
		r.box(Vector3(-0.45, 0.16 + i * 0.32, -0.2), Vector3(0.45, 0.18 + i * 0.32, 0.2), "paint")
		if r.rng.randf() < 0.8:
			Win.bpic(r, "spines_%d" % (r.rng.randi() % 7), Vector3(0, 0.29 + i * 0.32, -0.10), 0.86, 0.0, "", [0, 0, 0], 0.0, 0.21)
			r.tint(0.4, 0.35, 0.28)
			r.box(Vector3(-0.43, 0.18 + i * 0.32, -0.095), Vector3(0.43, 0.36 + i * 0.32, 0.09), "cloth")
	r.tint(0.1)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.15, 0.15]:
			r.pipe(Vector3(x - 0.012, 0.06, z), Vector3(x + 0.012, 0.06, z), 0.06, "rubber", 10, true)
	r.solid(Vector3(0, 0.55, 0), Vector3(0.92, 1.1, 0.42))


static func _frog(r: PlaceMesh, o: Dictionary) -> void:  # a seat for children: a round green frog
	var c := _c(o, "color", [0.24, 0.40, 0.16])
	r.c3(c, 0.06)
	r.turned(Vector3.ZERO, [[0.24, 0.0], [0.33, 0.06], [0.34, 0.20], [0.28, 0.32], [0.10, 0.36], [0.0, 0.36]], "vinyl", 16)
	for x: float in [-0.13, 0.13]:
		r.c3(c)
		Fit.ball(r, Vector3(x, 0.38, -0.17), 0.085, "vinyl")
		r.tint(0.85, 0.82, 0.70)
		Fit.ball(r, Vector3(x, 0.40, -0.235), 0.045, "plastic")
		r.tint(0.04)
		Fit.ball(r, Vector3(x, 0.40, -0.275), 0.018, "plastic")
	r.solid(Vector3(0, 0.18, 0), Vector3(0.56, 0.36, 0.56))
	r.plain()


static func _read_table(r: PlaceMesh, o: Dictionary) -> void:  # an oak table with green lamps, w long, chairs round it
	var w := float(o.get("w", 2.4)); var d := float(o.get("d", 1.1))
	r.c3([0.42, 0.28, 0.17])
	r.soft(Vector3(0, 0.74, 0), Vector3(w, 0.045, d), 0.012, "wood")
	r.box(Vector3(-w * 0.5 + 0.08, 0.62, -d * 0.5 + 0.08), Vector3(w * 0.5 - 0.08, 0.72, d * 0.5 - 0.08), "wood")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			r.c3([0.38, 0.25, 0.15], 0.05)
			r.soft(Vector3(x * (w * 0.5 - 0.12), 0.31, z * (d * 0.5 - 0.12)), Vector3(0.09, 0.62, 0.09), 0.015, "wood")
	for i in maxi(1, int(w / 1.3)):  # banker's lamps
		var x := -w * 0.5 + w * (i + 0.5) / maxi(1, int(w / 1.3))
		r.tint(0.6, 0.48, 0.24)
		r.turned(Vector3(x, 0.765, 0), [[0.09, 0.0], [0.08, 0.02], [0.014, 0.03], [0.012, 0.30], [0.0, 0.31]], "chrome", 12)
		r.tint(0.05, 0.20, 0.10)
		r.push(Vector3(x, 1.07, 0), 0, 0, 90)
		r.turned(Vector3(0, -0.16, 0), [[0.03, 0.0], [0.075, 0.01], [0.075, 0.31], [0.03, 0.32]], "plastic", 12)
		r.pop()
	for i in int(w * 2.0):
		if r.rng.randf() < 0.6:
			_book(r, Vector3(r.rng.randf_range(-w * 0.42, w * 0.42), 0.785, r.rng.randf_range(-d * 0.35, d * 0.35)), r.rng.randf() * 360)
	r.solid(Vector3(0, 0.38, 0), Vector3(w, 0.76, d))
	for s: float in [-1.0, 1.0]:
		for i in int(o.get("chairs", maxi(1, int(w / 0.8)))):
			var n := int(o.get("chairs", maxi(1, int(w / 0.8))))
			if r.rng.randf() < 0.85:
				Seat.chair(r, Vector3(-w * 0.5 + w * (i + 0.5) / n, 0, s * (d * 0.5 + 0.28)), (180.0 if s < 0.0 else 0.0) + r.rng.randf_range(-22, 22), "bent", Color(0.42, 0.29, 0.19), r.rng.randf() < 0.12)
	r.plain()


static func _desk(r: PlaceMesh, o: Dictionary) -> void:  # a long panelled desk, w long; round = a second wing at its left end going back
	var w := float(o.get("w", 3.2)); var h := float(o.get("h", 1.06)); var c := _c(o, "color", [0.40, 0.27, 0.17])
	r.c3(c, 0.03)
	r.box(Vector3(-w * 0.5, 0, -0.30), Vector3(w * 0.5, h - 0.04, 0.28), "wood")
	for i in maxi(1, roundi(w / 0.7)):
		var n := maxi(1, roundi(w / 0.7))
		r.c3([float(c[0]) * 1.12, float(c[1]) * 1.1, float(c[2]) * 1.08], 0.05)
		r.soft(Vector3(-w * 0.5 + w * (i + 0.5) / n, h * 0.5, -0.31), Vector3(w / n - 0.12, h - 0.34, 0.03), 0.01, "wood")
	r.c3(_c(o, "top", [0.30, 0.20, 0.13]))
	r.soft(Vector3(0, h - 0.015, -0.02), Vector3(w + 0.08, 0.05, 0.70), 0.012, str(o.get("top_mat", "wood")))
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.62))
	r.plain()


# --- music ------------------------------------------------------------------------------------------------------------------

static func _guitar_wall(r: PlaceMesh, o: Dictionary) -> void:  # slotted boards with guitars hung in rows
	var w := float(o.get("w", 6.0)); var h := float(o.get("h", 2.6)); var full := float(o.get("full", 0.55))
	r.c3(_c(o, "color", [0.44, 0.33, 0.22]))
	r.box(Vector3(-w * 0.5, 0.5, -0.03), Vector3(w * 0.5, 0.5 + h, 0.0), "wood")
	r.tint(0.12)
	for i in int(h / 0.15):
		r.wquad(["x", 0.0, -1.0], -w * 0.5, w * 0.5, 0.56 + i * 0.15, 0.575 + i * 0.15, 0.031, "paint")
	var cols := [Color(0.46, 0.10, 0.07), Color(0.52, 0.31, 0.12), Color(0.07, 0.07, 0.08), Color(0.10, 0.22, 0.34), Color(0.60, 0.52, 0.34), Color(0.16, 0.30, 0.20)]
	for j in (2 if h > 2.4 else 1):
		for i in int(w / 0.46):
			var x := -w * 0.5 + 0.28 + i * 0.46
			var y := 0.62 + j * 1.28
			if r.rng.randf() < full:
				Gear.guitar(r, Vector3(x, y, -0.13), 0.0, cols[r.rng.randi() % 6], r.rng.randf() < 0.4, 0.0, r.rng.randf_range(-3, 3))
			else:  # an empty hook, sometimes a paler shape where it hung
				r.tint(0.2)
				r.pipe(Vector3(x, y + 1.06, -0.03), Vector3(x, y + 1.08, -0.13), 0.006, "iron", 4)
	r.plain()


static func _guitars(r: PlaceMesh, o: Dictionary) -> void:  # on stands, in a row along x
	var cols := [Color(0.46, 0.10, 0.07), Color(0.52, 0.31, 0.12), Color(0.07, 0.07, 0.08), Color(0.10, 0.22, 0.34)]
	for i in int(o.get("n", 4)):
		var x := (i - (int(o.get("n", 4)) - 1) * 0.5) * 0.55
		r.tint(0.08)
		for e: float in [-0.12, 0.12]:
			r.pipe(Vector3(x + e, 0.0, -0.16), Vector3(x, 0.34, 0.06), 0.009, "iron", 4)
		r.pipe(Vector3(x, 0.0, 0.22), Vector3(x, 0.72, 0.05), 0.009, "iron", 4)
		if r.rng.randf() < float(o.get("full", 0.8)):
			Gear.guitar(r, Vector3(x, 0.13, -0.05), r.rng.randf_range(-4, 4), cols[r.rng.randi() % 4], r.rng.randf() < 0.5, 12.0)
	r.plain()


static func _amps(r: PlaceMesh, o: Dictionary) -> void:  # amplifiers and speakers stacked along x, w long
	var x := -float(o.get("w", 3.0)) * 0.5
	while x < float(o.get("w", 3.0)) * 0.5 - 0.4:
		var s := Vector3(r.rng.randf_range(0.5, 0.75), r.rng.randf_range(0.45, 0.8), 0.32)
		Gear.cab(r, Vector3(x + s.x * 0.5, 0, 0), s, r.rng.randf_range(-3, 3), "cones" if r.rng.randf() < 0.2 else "grille")
		if r.rng.randf() < 0.6:
			if r.rng.randf() < 0.5:
				Gear.head(r, Vector3(x + s.x * 0.5, s.y, 0), r.rng.randf_range(-5, 5), Color(0.10, 0.09, 0.09), false)
			else:
				Gear.cab(r, Vector3(x + s.x * 0.5, s.y, 0), Vector3(s.x * 0.9, 0.42, 0.28), r.rng.randf_range(-5, 5), "grille", Color(0.24, 0.16, 0.10), false)
		x += s.x + r.rng.randf_range(0.05, 0.2)


static func _keyboard(r: PlaceMesh, o: Dictionary) -> void:  # on an X stand; keys are a picture
	var w := float(o.get("w", 1.25))
	r.tint(0.09)
	r.soft(Vector3(0, 0.84, 0), Vector3(w + 0.08, 0.10, 0.34), 0.02, "plastic")
	r.push(Vector3(0, 0.892, -0.085), 0, -90)
	Win.bpic(r, "piano_keys", Vector3.ZERO, w, 0.0, "", [0, 0, 0], 0.0, 0.15)
	r.pop()
	for i in 9:
		r.vary([Color(0.6, 0.6, 0.58), Color(0.5, 0.12, 0.08), Color(0.3, 0.34, 0.4)][i % 3], 0.2)
		r.box(Vector3(-w * 0.4 + i * 0.07, 0.89, 0.06), Vector3(-w * 0.4 + i * 0.07 + 0.03, 0.90, 0.09), "plastic")
	r.tint(0.12)
	for z: float in [-0.12, 0.12]:
		r.pipe(Vector3(-0.42, 0.02, z), Vector3(0.38, 0.79, z), 0.015, "iron", 6)
		r.pipe(Vector3(0.42, 0.02, z), Vector3(-0.38, 0.79, z), 0.015, "iron", 6)
	r.solid(Vector3(0, 0.45, 0), Vector3(w, 0.9, 0.34))
	r.plain()


# Brass at its place, bell to -z, about y 0 .. 0.2: trumpet | trombone | sax.
static func _horn(r: PlaceMesh, kind: String) -> void:
	r.tint(0.78, 0.58, 0.24)
	var bell := [[0.012, 0.0], [0.014, 0.16], [0.020, 0.26], [0.034, 0.32], [0.062, 0.36]]
	match kind:
		"trombone":
			r.push(Vector3(0.10, 0.12, 0.30), 0, -90)
			r.turned(Vector3.ZERO, [[0.012, 0.0], [0.016, 0.30], [0.03, 0.46], [0.06, 0.54], [0.10, 0.58]], "chrome", 14)
			r.pop()
			for x: float in [-0.10, 0.02]:
				r.pipe(Vector3(x, 0.12, -0.75), Vector3(x, 0.12, 0.35), 0.009, "chrome", 6)
			r.tube(PackedVector3Array([Vector3(-0.10, 0.12, -0.75), Vector3(-0.08, 0.12, -0.80), Vector3(0.0, 0.12, -0.80), Vector3(0.02, 0.12, -0.75)]), 0.009, "chrome", 6)
		"sax":
			var p := PackedVector3Array()
			for i in 12:
				var t := float(i) / 11.0
				p.append(Vector3(0.0, 0.08 + 0.55 * (1.0 - t), 0.0) if t < 0.75 else Vector3(0, 0.08 + 0.55 * 0.25 - 0.10 * sin((t - 0.75) * 4.0 * PI * 0.5) , -0.14 * (t - 0.75) * 4.0))
			r.tube(p, 0.024, "chrome", 8)
			r.push(Vector3(0, 0.12, -0.15), 0, -18)
			r.turned(Vector3.ZERO, [[0.028, 0.0], [0.034, 0.10], [0.05, 0.20], [0.085, 0.28]], "chrome", 14)
			r.pop()
			r.tube(PackedVector3Array([Vector3(0, 0.63, 0), Vector3(0, 0.68, 0.02), Vector3(0, 0.68, 0.10)]), 0.010, "chrome", 6)
		_:
			r.push(Vector3(0.0, 0.10, 0.10), 0, -90)
			r.turned(Vector3.ZERO, bell, "chrome", 14)
			r.pop()
			r.tube(PackedVector3Array([Vector3(0, 0.10, 0.10), Vector3(0, 0.10, 0.18), Vector3(0, 0.06, 0.20), Vector3(0, 0.04, 0.16), Vector3(0, 0.04, -0.08), Vector3(0, 0.07, -0.10), Vector3(0, 0.10, -0.08)]), 0.007, "chrome", 6)
			r.pipe(Vector3(0, 0.12, 0.16), Vector3(0, 0.12, 0.34), 0.006, "chrome", 6)
			for i in 3:
				r.pipe(Vector3(0, 0.02, -0.03 + i * 0.03), Vector3(0, 0.15, -0.03 + i * 0.03), 0.011, "chrome", 7)
	r.plain()


static func _glass_box(r: PlaceMesh, w: float, h0: float, h1: float, d: float, wood: Array, shelves: int) -> void:
	r.c3(wood, 0.03)
	r.box(Vector3(-w * 0.5, 0.0, -d * 0.5), Vector3(w * 0.5, h0, d * 0.5), "wood")
	r.box(Vector3(-w * 0.5, h1 - 0.04, -d * 0.5), Vector3(w * 0.5, h1, -d * 0.5 + 0.04), "wood")
	r.box(Vector3(-w * 0.5, h1 - 0.04, d * 0.5 - 0.04), Vector3(w * 0.5, h1, d * 0.5), "wood")
	for x: float in [-w * 0.5, w * 0.5 - 0.04]:
		r.box(Vector3(x, h1 - 0.04, -d * 0.5), Vector3(x + 0.04, h1, d * 0.5), "wood")
		for z: float in [-d * 0.5, d * 0.5 - 0.04]:
			r.box(Vector3(x, h0, z), Vector3(x + 0.04, h1, z + 0.04), "wood")
	r.plain()
	r.wquad(["x", -d * 0.5, -1.0], -w * 0.5, w * 0.5, h0, h1, -0.01, "glass")
	for e: Array in [["z", -w * 0.5, -1.0], ["z", w * 0.5, 1.0]]:
		r.wquad(e, -d * 0.5, d * 0.5, h0, h1, -0.01, "glass")
	r.quad(Vector3(w * 0.5, h1 - 0.01, -d * 0.5), Vector3(-w * 0.5, h1 - 0.01, -d * 0.5), Vector3(-w * 0.5, h1 - 0.01, d * 0.5), Vector3(w * 0.5, h1 - 0.01, d * 0.5), "glass")
	for i in shelves:
		var y := lerpf(h0, h1, float(i + 1) / (shelves + 1))
		r.box(Vector3(-w * 0.5 + 0.03, y - 0.006, -d * 0.5 + 0.05), Vector3(w * 0.5 - 0.03, y + 0.002, d * 0.5 - 0.04), "glass")
	r.solid(Vector3(0, h1 * 0.5, 0), Vector3(w, h1, d))


static func _brass_case(r: PlaceMesh, o: Dictionary) -> void:  # a glass counter of horns, w long
	var w := float(o.get("w", 2.4))
	_glass_box(r, w, 0.30, 1.05, 0.62, [0.30, 0.20, 0.13], 1)
	var kinds: Array = o.get("kinds", ["trumpet", "trombone", "trumpet"])
	for l in 2:
		for i in int(w / 0.55):
			if r.rng.randf() < 0.7:
				r.push(Vector3(-w * 0.5 + 0.3 + i * 0.55, 0.31 + l * 0.37, 0.05), 90.0 + r.rng.randf_range(-12, 12))
				_horn(r, "trumpet" if l == 1 else str(kinds[i % kinds.size()]) if str(kinds[i % kinds.size()]) != "sax" else "trumpet")
				r.pop()
	r.c3([0.28, 0.08, 0.10])
	r.box(Vector3(-w * 0.5 + 0.04, 0.30, -0.27), Vector3(w * 0.5 - 0.04, 0.308, 0.27), "cloth")
	r.plain()


static func _sheet_rack(r: PlaceMesh, o: Dictionary) -> void:  # sloped shelves of music against a wall
	var w := float(o.get("w", 2.4))
	r.c3([0.36, 0.25, 0.16])
	r.box(Vector3(-w * 0.5, 0, -0.45), Vector3(w * 0.5, 0.55, 0.0), "wood")
	for l in 4:
		r.c3([0.36, 0.25, 0.16], 0.04)
		var y := 0.58 + l * 0.36; var z := -0.40 + l * 0.10
		r.push(Vector3(0, y, z), 0, 22)
		r.box(Vector3(-w * 0.5, 0, 0.0), Vector3(w * 0.5, 0.33, 0.015), "wood")
		r.box(Vector3(-w * 0.5, 0, -0.05), Vector3(w * 0.5, 0.025, 0.0), "wood")
		for i in int(w / 0.25):
			if r.rng.randf() < 0.75:
				var k := r.rng.randi() % 5
				Win.bpic(r, ["sheet_0", "sheet_1", "record_2", "cover_0", "sheet_0"][k], Vector3(-w * 0.5 + 0.14 + i * 0.25, 0.165, -0.006), 0.215, r.rng.randf_range(-4, 4), "", [0, 0, 0], 0.0, 0.28)
		r.pop()
	r.solid(Vector3(0, 0.95, -0.22), Vector3(w, 1.9, 0.45))


static func _upright(r: PlaceMesh, o: Dictionary) -> void:  # an upright piano, its lid open
	var c := _c(o, "color", [0.20, 0.11, 0.07])
	r.c3(c)
	r.box(Vector3(-0.75, 0.0, -0.30), Vector3(0.75, 1.22, 0.0), "wood")
	r.soft(Vector3(0, 1.24, -0.16), Vector3(1.56, 0.04, 0.38), 0.012, "wood")
	r.box(Vector3(-0.75, 0.60, -0.62), Vector3(0.75, 0.70, -0.28), "wood")
	for x: float in [-0.75, 0.68]:
		r.box(Vector3(x, 0.0, -0.60), Vector3(x + 0.07, 0.86, -0.28), "wood")
	r.push(Vector3(0, 0.725, -0.47), 0, -90)
	Win.bpic(r, "piano_keys", Vector3.ZERO, 1.34, 0.0, "", [0, 0, 0], 0.0, 0.16)
	r.pop()
	r.c3([float(c[0]) * 1.4, float(c[1]) * 1.4, float(c[2]) * 1.4])
	for x: float in [-0.36, 0.36]:
		r.soft(Vector3(x, 1.0, -0.31), Vector3(0.6, 0.30, 0.02), 0.008, "wood")
	Win.bpic(r, "sheet_1", Vector3(-0.1, 0.99, -0.34), 0.21, -4.0, "", [0, 0, 0], 8.0)
	r.tint(0.6, 0.5, 0.25)
	for x: float in [-0.06, 0.06]:
		r.box(Vector3(x - 0.02, 0.06, -0.40), Vector3(x + 0.02, 0.08, -0.28), "chrome")
	r.solid(Vector3(0, 0.62, -0.16), Vector3(1.5, 1.24, 0.34))
	r.solid(Vector3(0, 0.42, -0.45), Vector3(1.5, 0.84, 0.30))
	r.plain()


# --- fights -------------------------------------------------------------------------------------------------------------------

# A boxing ring: s wide, floor at h, four posts, three ropes, a step in one corner. solids: floor and ropes (the ropes are open at the steps).
static func _ring(r: PlaceMesh, o: Dictionary) -> void:
	var s := float(o.get("s", 6.0)); var h := float(o.get("h", 0.62))
	r.tint(0.16, 0.16, 0.18)
	r.box(Vector3(-s * 0.5 - 0.5, 0, -s * 0.5 - 0.5), Vector3(s * 0.5 + 0.5, h - 0.05, s * 0.5 + 0.5), "cloth")
	r.c3([0.60, 0.56, 0.47])
	r.soft(Vector3(0, h - 0.025, 0), Vector3(s + 1.0, 0.05, s + 1.0), 0.015, "cloth")
	for i in 9:
		r.mark(Vector3(r.rng.randf_range(-s * 0.4, s * 0.4), h + 0.002, r.rng.randf_range(-s * 0.4, s * 0.4)), Vector3.UP, r.rng.randf_range(0.5, 1.3), r.rng.randf_range(0.5, 1.3), [2, 3, 2, 14][i % 4], r.rng.randf() * 360)
	r.solid(Vector3(0, h * 0.5, 0), Vector3(s + 1.0, h, s + 1.0))
	var pc := [Color(0.46, 0.08, 0.07), Color(0.12, 0.17, 0.34), Color(0.62, 0.60, 0.54), Color(0.62, 0.60, 0.54)]
	var cs := [Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1)]
	for i in 4:
		var p: Vector3 = cs[i] * (s * 0.5 + 0.08)
		r.tint(0.32)
		r.pipe(p + Vector3(0, h, 0), p + Vector3(0, h + 1.38, 0), 0.05, "iron", 10, true)
		r.col = pc[i]
		r.push(p * 0.965 + Vector3(0, h + 0.80, 0), [225.0, 45.0, 135.0, -45.0][i])
		r.soft(Vector3.ZERO, Vector3(0.24, 1.05, 0.12), 0.05, "vinyl")
		r.pop()
		r.solid(p + Vector3(0, h + 0.7, 0), Vector3(0.14, 1.4, 0.14))
	for l in 3:
		var y := h + 0.46 + l * 0.38
		r.col = [Color(0.55, 0.52, 0.45), Color(0.48, 0.10, 0.08), Color(0.55, 0.52, 0.45)][l]
		for q: Array in [[Vector3(-1, 0, -1), Vector3(1, 0, -1)], [Vector3(1, 0, -1), Vector3(1, 0, 1)], [Vector3(1, 0, 1), Vector3(-1, 0, 1)], [Vector3(-1, 0, 1), Vector3(-1, 0, -1)]]:
			var a: Vector3 = q[0] * s * 0.5 + Vector3.UP * y; var b: Vector3 = q[1] * s * 0.5 + Vector3.UP * y
			var m := (a + b) * 0.5 + Vector3.DOWN * r.rng.randf_range(0.02, 0.07)
			r.tube(PackedVector3Array([a, a.lerp(m, 0.5), m, m.lerp(b, 0.5), b]), 0.019, "vinyl", 7)
	for q: Array in [[Vector3(0, 0, 1), 0.0], [Vector3(1, 0, 0), 90.0], [Vector3(-1, 0, 0), 90.0]]:  # the side to -z has the steps and is open
		r.solid((q[0] as Vector3) * s * 0.5 + Vector3(0, h + 0.65, 0), Vector3(s, 1.3, 0.06), q[1])
	for e: float in [-1.0, 1.0]:
		r.solid(Vector3(e * (s * 0.25 + 0.4), h + 0.65, -s * 0.5), Vector3(s * 0.5 - 0.8, 1.3, 0.06))
	for i in 3:  # steps up in the middle of that side
		r.c3([0.36, 0.26, 0.17], 0.08)
		r.box(Vector3(-0.7, 0, -s * 0.5 - 0.5 - 0.32 * (3 - i)), Vector3(0.7, h * (i + 1) / 4.0, -s * 0.5 - 0.5 - 0.32 * (2 - i)), "plank")
	r.k.ramp(r.frame * Vector3(0, 0.0, -s * 0.5 - 1.75), r.frame * Vector3(0, h, -s * 0.5 - 0.45), 1.5, 0.1, "")
	r.plain()


static func _mats(r: PlaceMesh, o: Dictionary) -> void:  # puzzle mats over rect w x d
	var w := float(o.w); var d := float(o.d)
	var a := _c(o, "a", [0.16, 0.18, 0.22]); var b := _c(o, "b", [0.36, 0.10, 0.09])
	for i in int(w):
		for j in int(d):
			if r.rng.randf() < 0.05:
				continue
			r.c3(a if (i + j) % 2 == 0 else b, 0.08)
			r.quad(Vector3(-w * 0.5 + i + 0.995, 0.012, -d * 0.5 + j + 0.005), Vector3(-w * 0.5 + i + 0.005, 0.012, -d * 0.5 + j + 0.005), Vector3(-w * 0.5 + i + 0.005, 0.012, -d * 0.5 + j + 0.995), Vector3(-w * 0.5 + i + 0.995, 0.012, -d * 0.5 + j + 0.995), "vinyl")
	r.plain()


static func _bag(r: PlaceMesh, o: Dictionary) -> void:  # hung from the ceiling
	var top := float(o.get("ceil", 3.8)); var h := float(o.get("h", 1.15)); var y := float(o.get("y", 0.75))
	r.c3(_c(o, "color", [0.17, 0.10, 0.08]), 0.1)
	r.turned(Vector3(0, y, 0), [[0.0, 0.0], [0.14, 0.01], [0.17, 0.05], [0.175, h * 0.5], [0.165, h - 0.05], [0.12, h], [0.0, h]], "vinyl", 16)
	r.tint(0.45, 0.42, 0.36)
	r.turned(Vector3(0, y + h * 0.42, 0), [[0.178, 0.0], [0.18, 0.16]], "cloth", 16)
	r.tint(0.5)
	for i in 4:
		var a := TAU * i / 4.0
		r.pipe(Vector3(cos(a) * 0.14, y + h, sin(a) * 0.14), Vector3(0, y + h + 0.35, 0), 0.006, "iron", 4)
	r.pipe(Vector3(0, y + h + 0.35, 0), Vector3(0, top, 0), 0.008, "iron", 4)
	r.solid_round(Vector3(0, y, 0), 0.17, h)
	r.plain()


static func _speed(r: PlaceMesh) -> void:
	r.c3([0.42, 0.30, 0.19])
	r.push(Vector3(0, 1.95, -0.42))
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.32, 0.0], [0.32, 0.04], [0.0, 0.04]], "wood", 18)
	r.c3([0.30, 0.09, 0.07])
	r.turned(Vector3(0, -0.34, 0), [[0.0, 0.0], [0.06, 0.02], [0.095, 0.10], [0.07, 0.20], [0.02, 0.30], [0.01, 0.34]], "vinyl", 12)
	r.pop()
	r.tint(0.3)
	for x: float in [-0.25, 0.25]:
		r.pipe(Vector3(x, 1.97, -0.42), Vector3(x, 1.97, 0), 0.02, "iron", 6)
		r.pipe(Vector3(x, 1.97, -0.40), Vector3(x, 1.55, 0), 0.014, "iron", 6)


static func _ladder_board(r: PlaceMesh) -> void:  # the board with the names of the ladder; the names are painted
	r.c3([0.30, 0.21, 0.14])
	r.box(Vector3(-1.0, 0.75, -0.05), Vector3(1.0, 2.75, 0.0), "wood")
	r.tint(0.07, 0.085, 0.08)
	r.box(Vector3(-0.93, 0.82, -0.06), Vector3(0.93, 2.68, -0.05), "paint")
	r.fit = 1.7
	var chalk := Color(0.78, 0.76, 0.68)
	r.word("THE LADDER", "bebas", 0.22, Vector3(0, 2.52, -0.063), 180, Color(0.74, 0.56, 0.22), -1.0, 0.004, 0.0)
	for i in 6:
		r.word(["6  THE ACCOUNTANT", "5  BIG ROW", "4  THE TWINS' MOTHER", "3  PASTOR PAIN", "2  CORN DOG", "1  NEW GUY"][i], "marker", 0.135, Vector3(0, 2.26 - i * 0.235, -0.063), 180, chalk if i > 0 else Color(0.72, 0.18, 0.12), -1.0, 0.004, 0.0)
	r.fit = 0.0
	r.plain()


static func _gloves(r: PlaceMesh, o: Dictionary) -> void:  # pairs on hooks along a wall
	var w := float(o.get("w", 3.0))
	r.c3([0.32, 0.23, 0.15])
	r.box(Vector3(-w * 0.5, 1.72, -0.03), Vector3(w * 0.5, 1.84, 0.0), "wood")
	for i in int(w / 0.42):
		if r.rng.randf() < 0.25:
			continue
		var x := -w * 0.5 + 0.22 + i * 0.42
		r.vary([Color(0.42, 0.08, 0.07), Color(0.10, 0.15, 0.32), Color(0.09, 0.09, 0.10), Color(0.52, 0.46, 0.34)][r.rng.randi() % 4], 0.1)
		for e: float in [-0.075, 0.075]:
			r.push(Vector3(x + e, 1.45, -0.10), 0, 0, e * 80.0)
			r.soft(Vector3(0, -0.02, 0), Vector3(0.14, 0.22, 0.13), 0.05, "vinyl")
			r.soft(Vector3(0, 0.12, 0), Vector3(0.10, 0.10, 0.10), 0.03, "vinyl")
			r.pop()
	r.plain()


# --- drugstore, donuts, coffee, beer -----------------------------------------------------------------------------------------------

static func _counter(r: PlaceMesh, o: Dictionary) -> void:  # a counter with a stone top: w long, face [material, colour], top colour, kick
	var w := float(o.w); var d := float(o.get("d", 0.62)); var h := float(o.get("h", 1.02))
	var face: Array = o.get("face", ["walltile", [0.72, 0.70, 0.62]])
	r.tint(0.08)
	r.box(Vector3(-w * 0.5 + 0.03, 0, -d * 0.5 + 0.06), Vector3(w * 0.5 - 0.03, 0.10, d * 0.5), "paint")
	r.c3(face[1], 0.02)
	r.box(Vector3(-w * 0.5, 0.10, -d * 0.5), Vector3(w * 0.5, h - 0.04, d * 0.5), str(face[0]))
	r.c3(_c(o, "top", [0.70, 0.68, 0.62]))
	r.soft(Vector3(0, h - 0.015, -0.04), Vector3(w + 0.06, 0.05, d + 0.14), 0.014, str(o.get("top_mat", "stone")))
	r.tint(0.7)
	r.box(Vector3(-w * 0.5, h - 0.10, -d * 0.5 - 0.012), Vector3(w * 0.5, h - 0.06, -d * 0.5), "chrome")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	r.plain()


static func _fountain(r: PlaceMesh, o: Dictionary) -> void:  # marble counter of a soda fountain: goosenecks, syrup pumps, stools
	var w := float(o.get("w", 5.2))
	_counter(r, {"w": w, "d": 0.70, "h": 1.0, "face": ["walltile", [0.74, 0.72, 0.64]], "top": [0.72, 0.69, 0.62]})
	r.tint(0.72, 0.70, 0.66)
	r.pipe(Vector3(-w * 0.5, 0.22, -0.52), Vector3(w * 0.5, 0.22, -0.52), 0.022, "chrome", 8)
	for i in 3:
		var x := -w * 0.28 + i * w * 0.28
		r.tint(0.8)
		r.turned(Vector3(x, 1.01, 0.16), [[0.10, 0.0], [0.09, 0.03], [0.05, 0.05], [0.05, 0.26], [0.07, 0.30], [0.0, 0.34]], "chrome", 14)
		for e: float in [-1.0, 1.0]:
			r.tube(PackedVector3Array([Vector3(x, 1.28, 0.16), Vector3(x + e * 0.03, 1.40, 0.12), Vector3(x + e * 0.05, 1.42, 0.02), Vector3(x + e * 0.055, 1.34, -0.04)]), 0.012, "chrome", 6)
	for i in 6:  # syrups
		var x := w * 0.20 + i * 0.13
		r.tint(0.75)
		r.turned(Vector3(x, 1.01, 0.22), [[0.045, 0.0], [0.045, 0.16], [0.02, 0.18], [0.012, 0.28], [0.03, 0.30], [0.0, 0.32]], "chrome", 8)
	for i in 5:
		r.plain()
		r.turned(Vector3(-w * 0.45 + r.rng.randf() * w * 0.7, 1.01, -0.14 + r.rng.randf() * 0.2), [[0.032, 0.0], [0.012, 0.01], [0.012, 0.03], [0.042, 0.17], [0.045, 0.19]], "glass", 8)
	for i in int(w / 0.72):
		var x := -w * 0.5 + 0.4 + i * 0.72
		Seat.stool(r, Vector3(x, 0, -0.86), "round", Color(0.46, 0.09, 0.08), r.rng.randf() < 0.1)
	r.plain()


static func _back_bar(r: PlaceMesh, o: Dictionary) -> void:  # carved wood with a mirror and shelves of glasses or bottles, w long
	var w := float(o.get("w", 5.0)); var c := _c(o, "color", [0.28, 0.17, 0.10]); var h := float(o.get("h", 2.75))
	r.c3(c, 0.03)
	r.box(Vector3(-w * 0.5, 0, -0.50), Vector3(w * 0.5, 0.95, 0.0), "wood")
	r.soft(Vector3(0, 0.97, -0.25), Vector3(w + 0.06, 0.05, 0.56), 0.012, str(o.get("top_mat", "stone")))
	var n := maxi(3, roundi(w / 0.6))
	for i in n:
		r.c3([float(c[0]) * 1.2, float(c[1]) * 1.2, float(c[2]) * 1.15], 0.06)
		r.soft(Vector3(-w * 0.5 + w * (i + 0.5) / n, 0.47, -0.51), Vector3(w / n - 0.05, 0.78, 0.02), 0.008, "wood")
	var m := maxi(2, roundi(w / 1.8))
	for i in m:
		var x0 := -w * 0.5 + w * i / m; var x1 := -w * 0.5 + w * (i + 1) / m
		r.plain()
		r.wquad(["x", -0.02, -1.0], x0 + 0.1, x1 - 0.1, 1.05, h - 0.35, 0.0, "mirror")
		for l in 2:
			r.c3(c, 0.04)
			r.box(Vector3(x0 + 0.10, 1.40 + l * 0.42, -0.24), Vector3(x1 - 0.10, 1.425 + l * 0.42, -0.02), "wood")
			if str(o.get("fill", "bottles")) == "bottles":
				Fit.bottle_row(r, Vector3(x0 + 0.15, 1.425 + l * 0.42, -0.13), Vector3(x1 - 0.15, 1.425 + l * 0.42, -0.13), 0.6)
			else:
				for k in int((x1 - x0 - 0.3) / 0.11):
					if r.rng.randf() < 0.6:
						r.plain()
						r.turned(Vector3(x0 + 0.18 + k * 0.11, 1.425 + l * 0.42, -0.13), [[0.034, 0.0], [0.012, 0.01], [0.012, 0.03], [0.042, 0.15], [0.045, 0.17]], "glass", 7)
	for i in m + 1:  # half columns
		var x := -w * 0.5 + w * i / m
		r.c3(c, 0.04)
		r.turned(Vector3(x, 1.0, -0.12), [[0.09, 0.0], [0.09, 0.06], [0.06, 0.09], [0.055, h - 1.5], [0.08, h - 1.44], [0.10, h - 1.35]], "wood", 12)
	r.c3(c)
	r.box(Vector3(-w * 0.5 - 0.08, h - 0.35, -0.30), Vector3(w * 0.5 + 0.08, h - 0.18, 0.0), "wood")
	r.box(Vector3(-w * 0.5 - 0.14, h - 0.18, -0.38), Vector3(w * 0.5 + 0.14, h - 0.10, 0.0), "wood")
	r.solid(Vector3(0, 0.5, -0.25), Vector3(w, 1.0, 0.5))
	r.plain()


static func _apothecary(r: PlaceMesh, o: Dictionary) -> void:  # small drawers with labels, jars over them
	var w := float(o.get("w", 3.0))
	r.c3([0.34, 0.21, 0.13])
	r.box(Vector3(-w * 0.5, 0, -0.42), Vector3(w * 0.5, 1.35, 0), "wood")
	for i in int(w / 0.24):
		for j in 7:
			var out := 0.14 if r.rng.randf() < 0.08 else 0.0
			r.c3([0.42, 0.27, 0.16], 0.10)
			r.box(Vector3(-w * 0.5 + 0.015 + i * 0.24, 0.10 + j * 0.175, -0.435 - out), Vector3(-w * 0.5 + 0.225 + i * 0.24, 0.26 + j * 0.175, -0.42), "wood")
			r.tint(0.70, 0.66, 0.55)
			r.box(Vector3(-w * 0.5 + 0.06 + i * 0.24, 0.17 + j * 0.175, -0.439 - out), Vector3(-w * 0.5 + 0.18 + i * 0.24, 0.215 + j * 0.175, -0.435 - out), "plastic")
	for l in 3:
		r.c3([0.34, 0.21, 0.13], 0.03)
		r.box(Vector3(-w * 0.5, 1.72 + l * 0.36, -0.24), Vector3(w * 0.5, 1.745 + l * 0.36, 0), "wood")
		for i in int(w / 0.19):
			if r.rng.randf() < 0.66:
				r.vary([Color(0.24, 0.10, 0.04), Color(0.52, 0.54, 0.50), Color(0.08, 0.20, 0.34)][r.rng.randi() % 3], 0.15)
				r.turned(Vector3(-w * 0.5 + 0.12 + i * 0.19, (1.36 if l == 0 else 1.745 + (l - 1) * 0.36), -0.12), [[0.06, 0.0], [0.062, 0.16], [0.03, 0.20], [0.03, 0.22], [0.04, 0.23], [0.02, 0.29], [0.0, 0.30]], "bottles", 9)
	r.solid(Vector3(0, 1.2, -0.21), Vector3(w, 2.4, 0.42))
	r.plain()


static func _booth(r: PlaceMesh) -> void:  # telephone booth of wood and glass
	r.c3([0.30, 0.18, 0.11])
	for x: float in [-0.45, 0.39]:
		for z: float in [-0.45, 0.39]:
			r.box(Vector3(x, 0, z), Vector3(x + 0.06, 2.2, z + 0.06), "wood")
	r.box(Vector3(-0.48, 2.2, -0.48), Vector3(0.48, 2.36, 0.48), "wood")
	r.box(Vector3(-0.45, 0, 0.40), Vector3(0.45, 2.2, 0.45), "wood")
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(minf(s * 0.45, s * 0.42), 0, -0.45), Vector3(maxf(s * 0.45, s * 0.42), 0.9, 0.45), "wood")
		r.plain()
		r.wquad(["z", s * 0.44, s], -0.4, 0.4, 0.9, 2.2, 0.0, "glass")
		r.wquad(["z", s * 0.44, -s], -0.4, 0.4, 0.9, 2.2, 0.0, "glass")
		r.c3([0.30, 0.18, 0.11])
	r.fit = 0.8
	r.word("TELEPHONE", "oswald", 0.09, Vector3(0, 2.28, -0.485), 180, Color(0.80, 0.70, 0.44), -1.0, 0.01, 0.0)
	r.fit = 0.0
	r.tint(0.06)
	r.soft(Vector3(0.0, 1.35, 0.32), Vector3(0.24, 0.42, 0.14), 0.02, "plastic")
	r.pipe(Vector3(0.0, 1.15, 0.26), Vector3(-0.12, 0.72, 0.10), 0.008, "chrome", 5)
	r.soft(Vector3(-0.12, 0.66, 0.10), Vector3(0.05, 0.22, 0.06), 0.02, "plastic")
	r.solid(Vector3(0, 1.1, 0.42), Vector3(0.9, 2.2, 0.06))
	for s: float in [-1.0, 1.0]:
		r.solid(Vector3(s * 0.43, 1.1, 0), Vector3(0.05, 2.2, 0.9))
	r.plain()


static func _scale(r: PlaceMesh) -> void:  # your weight and fortune for a penny
	r.tint(0.66, 0.64, 0.58)
	r.soft(Vector3(0, 0.06, -0.1), Vector3(0.42, 0.12, 0.6), 0.02, "iron")
	r.c3([0.62, 0.60, 0.52])
	r.box(Vector3(-0.09, 0.1, 0.1), Vector3(0.09, 1.35, 0.22), "plastic")
	r.push(Vector3(0, 1.55, 0.10), 0, -90)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.23, 0.0], [0.24, 0.04], [0.24, 0.10], [0.0, 0.12]], "plastic", 20)
	r.pop()
	r.tint(0.10)
	r.box(Vector3(-0.004, 1.55, -0.025), Vector3(0.004, 1.72, -0.021), "iron")
	r.fit = 0.36
	r.word("WEIGHT & FATE 1¢", "oswald", 0.045, Vector3(0, 1.45, -0.024), 180, Color(0.3, 0.08, 0.06), -1.0, 0.004, 0.0)
	r.fit = 0.0
	r.solid(Vector3(0, 0.8, 0.05), Vector3(0.42, 1.6, 0.4))
	r.plain()


static func _glass_case(r: PlaceMesh, o: Dictionary) -> void:  # w long, trays of donuts (old), pastries or what "fill" says
	var w := float(o.get("w", 2.4)); var fill := str(o.get("fill", "donuts"))
	_glass_box(r, w, 0.35, 1.25, 0.66, _c(o, "wood", [0.62, 0.60, 0.54]), 2)
	for l in 3:
		var y := 0.36 + l * 0.30
		if fill != "donuts":
			Goods.row(r, Vector3(-w * 0.5 + 0.08, y, 0.0), w - 0.16, 0.26, 0.45, fill, float(o.get("full", 0.55)))
			continue
		for t in int(w / 0.5):
			r.tint(0.6)
			r.box(Vector3(-w * 0.5 + 0.06 + t * 0.5, y, -0.26), Vector3(-w * 0.5 + 0.50 + t * 0.5, y + 0.012, 0.26), "alum")
			for i in 4:
				for j in 5:
					if r.rng.randf() < float(o.get("full", 0.5)):
						_donut(r, Vector3(-w * 0.5 + 0.12 + t * 0.5 + i * 0.105, y + 0.032, -0.21 + j * 0.105))
	r.plain()


static func _donut(r: PlaceMesh, c: Vector3) -> void:
	var k := r.rng.randi() % 5
	r.vary([Color(0.34, 0.20, 0.10), Color(0.42, 0.16, 0.17), Color(0.17, 0.10, 0.07), Color(0.60, 0.52, 0.38), Color(0.22, 0.26, 0.15)][k], 0.15)
	r.turned(c, [[0.014, 0.0], [0.030, -0.018], [0.044, -0.010], [0.047, 0.004], [0.036, 0.018], [0.020, 0.014], [0.014, 0.0]], "carpet" if k == 4 else "plastic", 10)


static func _sugar(r: PlaceMesh) -> void:  # the baker's table: flour, rolling pin, cutter, a tray
	r.steel_unit(Vector3.ZERO, Vector3(1.9, 0.9, 0.75), 3)
	r.tint(0.80, 0.77, 0.68)
	r.mark(Vector3(-0.3, 0.905, 0), Vector3.UP, 1.1, 0.6, 10)
	r.c3([0.50, 0.36, 0.22])
	r.pipe(Vector3(-0.55, 0.94, -0.1), Vector3(-0.10, 0.94, 0.08), 0.035, "wood", 10, true)
	for i in 8:
		_donut(r, Vector3(0.25 + (i % 4) * 0.13, 0.935, -0.12 + (i / 4) * 0.14))
	r.plain()


static func _roaster(r: PlaceMesh) -> void:  # a drum roaster as tall as a man: drum, hopper, cooling pan with its arm, chimney pipe
	r.c3([0.34, 0.09, 0.07])
	r.soft(Vector3(0, 0.55, 0.15), Vector3(0.95, 1.1, 1.2), 0.03, "paint")
	r.push(Vector3(0, 1.30, -0.50), 0, 90)
	r.c3([0.16, 0.15, 0.15])
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.48, 0.0], [0.50, 0.05], [0.50, 1.20], [0.46, 1.28], [0.0, 1.28]], "iron", 22)
	r.pop()
	r.tint(0.70, 0.55, 0.28)
	r.push(Vector3(0, 1.30, -0.51), 0, -90)
	r.turned(Vector3.ZERO, [[0.44, 0.0], [0.46, 0.03], [0.40, 0.05], [0.16, 0.05], [0.16, 0.09], [0.0, 0.09]], "chrome", 20)
	r.pop()
	r.tint(0.72)
	r.turned(Vector3(0, 1.80, 0.10), [[0.07, 0.0], [0.09, 0.12], [0.34, 0.45], [0.36, 0.48]], "chrome", 16)
	r.tint(0.6)
	r.pipe(Vector3(0.0, 1.75, 0.60), Vector3(0.0, 3.7, 0.60), 0.09, "chrome", 12)
	r.tint(0.68)
	r.turned(Vector3(0, 0.0, -1.10), [[0.10, 0.0], [0.10, 0.55], [0.52, 0.62], [0.55, 0.82], [0.52, 0.82], [0.50, 0.66], [0.0, 0.66]], "chrome", 24)
	r.c3([0.11, 0.065, 0.04])
	r.turned(Vector3(0, 0.66, -1.10), [[0.50, 0.0], [0.42, 0.05], [0.2, 0.075], [0.0, 0.06]], "carpet", 18)
	r.tint(0.7)
	r.bx(Vector3(0, 0.78, -1.10), Vector3(0.95, 0.03, 0.05), "chrome", 35)
	r.pipe(Vector3(0, 0.66, -1.10), Vector3(0, 0.95, -1.10), 0.03, "chrome", 8, true)
	r.solid(Vector3(0, 0.95, 0.10), Vector3(1.0, 1.9, 1.3))
	r.solid(Vector3(0, 0.4, -1.1), Vector3(0.95, 0.8, 0.95))
	r.plain()


static func _sacks(r: PlaceMesh, o: Dictionary) -> void:  # jute sacks of green coffee, n of them in a heap
	var n := int(o.get("n", 7))
	for i in n:
		var row := i / 3
		r.push(Vector3((i % 3 - 1) * 0.62 + r.rng.randf_range(-0.05, 0.05), row * 0.24, r.rng.randf_range(-0.05, 0.05)), r.rng.randf_range(-9, 9))
		r.vary(Color(0.42, 0.33, 0.21), 0.10)
		r.loft([[-0.42, 0.05, 0.05], [-0.36, 0.24, 0.17], [-0.12, 0.29, 0.25], [0.14, 0.29, 0.25], [0.36, 0.24, 0.17], [0.42, 0.05, 0.05]], "cloth")
		r.pop()
	r.solid(Vector3(0, 0.12 * (1 + (n - 1) / 3), 0), Vector3(1.8, 0.24 * (1 + (n - 1) / 3), 0.8))
	r.plain()


static func _bins(r: PlaceMesh, o: Dictionary) -> void:  # glass-fronted bins of beans on a wall
	var w := float(o.get("w", 2.4))
	r.c3([0.32, 0.21, 0.13])
	r.box(Vector3(-w * 0.5, 0.95, -0.34), Vector3(w * 0.5, 2.0, 0), "wood")
	for i in int(w / 0.3):
		for j in 2:
			var x := -w * 0.5 + 0.15 + i * 0.3; var y := 1.0 + j * 0.5
			var f := r.rng.randf_range(0.0, 0.34)
			r.vary([Color(0.10, 0.06, 0.035), Color(0.17, 0.10, 0.06), Color(0.30, 0.27, 0.17)][r.rng.randi() % 3], 0.1)
			r.box(Vector3(x - 0.12, y, -0.355), Vector3(x + 0.12, y + 0.04 + f, -0.34), "carpet")
			r.plain()
			r.wquad(["x", -0.36, -1.0], x - 0.12, x + 0.12, y, y + 0.42, 0.0, "glass")
			r.tint(0.6)
			r.box(Vector3(x - 0.05, y - 0.02, -0.40), Vector3(x + 0.05, y + 0.02, -0.355), "chrome")
	r.plain()


static func _kettle(r: PlaceMesh, o: Dictionary) -> void:  # brewing vessel: rad, h; kind copper (dome and chimney) | steel (cone below, on legs)
	var rad := float(o.get("rad", 0.8)); var h := float(o.get("h", 2.0))
	if str(o.get("kind", "steel")) == "copper":
		r.tint(0.58, 0.29, 0.15)
		r.turned(Vector3.ZERO, [[rad * 0.8, 0.0], [rad, 0.12], [rad, h * 0.52], [rad * 1.04, h * 0.54], [rad * 0.9, h * 0.70], [rad * 0.45, h * 0.86], [rad * 0.20, h * 0.94], [rad * 0.17, h * 1.55]], "chrome", 28)
		r.tint(0.68, 0.54, 0.28)
		r.turned(Vector3(0, h * 0.50, 0), [[rad * 1.02, 0.0], [rad * 1.05, 0.02], [rad * 1.05, 0.07], [rad * 1.02, 0.09]], "chrome", 28)
		r.push(Vector3(0, h * 0.72, -rad * 0.74), 0, -52)
		r.turned(Vector3.ZERO, [[0.24, 0.0], [0.25, 0.04], [0.0, 0.08]], "chrome", 16)
		r.pop()
	else:
		r.tint(0.72, 0.72, 0.71)
		r.turned(Vector3(0, 0.45, 0), [[0.05, 0.0], [rad, h * 0.24], [rad, h * 0.84], [rad * 0.86, h * 0.95], [0.12, h * 1.0], [0.12, h * 1.04], [0.0, h * 1.04]], "steel", 26)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			r.pipe(Vector3(cos(a) * rad * 0.8, 0, sin(a) * rad * 0.8), Vector3(cos(a) * rad * 0.86, 0.45 + h * 0.28, sin(a) * rad * 0.86), 0.03, "steel", 7)
		r.tint(0.6)
		r.push(Vector3(0, 0.45 + h * 0.5, -rad), 0, -90)
		r.turned(Vector3.ZERO, [[0.06, 0.0], [0.065, 0.03], [0.0, 0.04]], "chrome", 12)
		r.pop()
		r.pipe(Vector3(0, 0.45, 0), Vector3(0, 0.30, -rad * 0.9), 0.025, "chrome", 7)
	r.solid_round(Vector3.ZERO, rad, h + 0.4)
	r.plain()


static func _casks(r: PlaceMesh, o: Dictionary) -> void:  # a rack of lying barrels, n wide, two high
	var n := int(o.get("n", 3))
	for l in 2:
		for i in n - l:
			Seat.barrel(r, Vector3((i - (n - l - 1) * 0.5) * 0.74, 0.36 + l * 0.62, 0), 0.92, 0.33, Color(0.60, 0.42, 0.27), 0.0, false, 30)
	r.solid(Vector3(0, 0.6, 0), Vector3(n * 0.74, 1.2, 0.95))


# --- radio -------------------------------------------------------------------------------------------------------------------------------

static func _radio_desk(r: PlaceMesh) -> void:  # the desk on the air: faders, meters that still glow, two turntables, a microphone on its arm
	r.c3([0.30, 0.21, 0.14])
	r.soft(Vector3(0, 0.74, 0), Vector3(2.8, 0.05, 0.95), 0.012, "wood")
	for x: float in [-1.3, 1.25]:
		r.box(Vector3(x, 0, -0.42), Vector3(x + 0.05, 0.72, 0.42), "wood")
	r.push(Vector3(0, 0.78, 0.02), 0, 0)
	r.tint(0.17, 0.18, 0.19)
	r.box(Vector3(-0.62, 0, -0.32), Vector3(0.62, 0.06, 0.28), "paint")
	r.box(Vector3(-0.62, 0.06, 0.20), Vector3(0.62, 0.26, 0.28), "paint")
	for i in 10:
		var x := -0.54 + i * 0.12
		r.tint(0.03)
		r.box(Vector3(x - 0.004, 0.06, -0.26), Vector3(x + 0.004, 0.064, -0.04), "paint")
		r.vary([Color(0.7, 0.68, 0.62), Color(0.55, 0.1, 0.07)][int(i % 4 == 3)], 0.05)
		var z := r.rng.randf_range(-0.24, -0.06)
		r.box(Vector3(x - 0.015, 0.06, z - 0.02), Vector3(x + 0.015, 0.085, z + 0.02), "plastic")
		for k in 3:
			r.vary([Color(0.6, 0.6, 0.58), Color(0.2, 0.3, 0.4), Color(0.5, 0.4, 0.15)][k], 0.1)
			r.turned(Vector3(x, 0.06, 0.02 + k * 0.05), [[0.014, 0.0], [0.012, 0.02], [0.0, 0.02]], "plastic", 7)
	for x: float in [-0.32, 0.0, 0.32]:  # meters
		r.tint(0.95, 0.74, 0.42)
		r.box(Vector3(x - 0.11, 0.10, 0.194), Vector3(x + 0.11, 0.22, 0.20), "lamp" if x == 0.0 else "plastic")
	r.pop()
	for e: float in [-1.0, 1.0]:
		r.tint(0.12)
		r.soft(Vector3(e * 1.0, 0.82, 0.0), Vector3(0.46, 0.10, 0.40), 0.015, "plastic")
		r.tint(0.03)
		r.turned(Vector3(e * 1.0 - 0.03, 0.875, 0.0), [[0.0, 0.0], [0.15, 0.0], [0.15, 0.012], [0.0, 0.012]], "plastic", 22)
		r.c3([0.55, 0.16, 0.10])
		r.turned(Vector3(e * 1.0 - 0.03, 0.888, 0.0), [[0.05, 0.0], [0.0, 0.001]], "cloth", 12)
		r.tint(0.7)
		r.pipe(Vector3(e * 1.0 + 0.18, 0.90, 0.13), Vector3(e * 1.0 + 0.06, 0.90, -0.05), 0.006, "chrome", 5)
	r.solid(Vector3(0, 0.45, 0), Vector3(2.8, 0.9, 0.95))
	r.plain()


static func _mic(r: PlaceMesh) -> void:  # a big old microphone on a jointed arm, standing on a desk (y 0 = desk top)
	r.tint(0.3)
	r.turned(Vector3.ZERO, [[0.06, 0.0], [0.05, 0.03], [0.0, 0.03]], "iron", 12)
	r.pipe(Vector3(0, 0.02, 0), Vector3(0.05, 0.50, 0.12), 0.012, "iron", 6)
	r.pipe(Vector3(0.05, 0.50, 0.12), Vector3(0.0, 0.42, -0.30), 0.010, "iron", 6)
	r.tint(0.68, 0.66, 0.60)
	r.turned(Vector3(0.0, 0.24, -0.32), [[0.0, 0.0], [0.045, 0.01], [0.052, 0.05], [0.052, 0.12], [0.04, 0.17], [0.0, 0.18]], "chrome", 14)
	r.tint(0.2)
	for i in 5:
		r.turned(Vector3(0.0, 0.26 + i * 0.028, -0.32), [[0.0535, 0.0], [0.0535, 0.010]], "iron", 14)
	r.plain()


static func _tape(r: PlaceMesh) -> void:  # reel-to-reel machine in its console
	r.tint(0.34, 0.36, 0.37)
	r.soft(Vector3(0, 0.62, 0), Vector3(0.72, 1.24, 0.55), 0.02, "paint")
	r.push(Vector3(0, 1.27, -0.03), 0, 0)
	r.tint(0.66)
	r.box(Vector3(-0.34, -0.02, -0.24), Vector3(0.34, 0.0, 0.26), "alum")
	for e: float in [-0.17, 0.17]:
		r.c3([0.16, 0.10, 0.07])
		r.turned(Vector3(e, 0.0, 0.08), [[0.0, 0.0], [0.11, 0.0], [0.11, 0.015], [0.0, 0.015]], "plastic", 20)
		r.tint(0.7)
		r.turned(Vector3(e, 0.016, 0.08), [[0.145, 0.0], [0.145, 0.003], [0.0, 0.004]], "glass", 20)
		r.turned(Vector3(e, 0.0, 0.08), [[0.03, 0.02], [0.025, 0.035], [0.0, 0.035]], "chrome", 10)
	r.tint(0.15)
	r.box(Vector3(-0.12, 0.0, -0.18), Vector3(0.12, 0.06, -0.08), "plastic")
	r.pop()
	r.solid(Vector3(0, 0.62, 0), Vector3(0.72, 1.24, 0.55))
	r.plain()


static func _rack(r: PlaceMesh, o: Dictionary) -> void:  # a transmitter rack: panels, meters, some lamps still on
	var h := float(o.get("h", 2.0))
	r.tint(0.24, 0.26, 0.27)
	r.box(Vector3(-0.30, 0, -0.30), Vector3(0.30, h, 0.30), "paint")
	var y := 0.1
	while y < h - 0.2:
		var ph: float = [0.09, 0.13, 0.18, 0.27][r.rng.randi() % 4]
		r.vary(Color(0.32, 0.34, 0.35), 0.25)
		r.box(Vector3(-0.27, y, -0.315), Vector3(0.27, y + ph - 0.008, -0.30), "paint")
		if ph > 0.12:
			for i in 3:
				r.tint(0.8, 0.76, 0.62)
				r.box(Vector3(-0.22 + i * 0.16, y + 0.03, -0.32), Vector3(-0.12 + i * 0.16, y + ph - 0.05, -0.315), "plastic")
		for i in 4:
			var on := r.rng.randf() < 0.3
			r.col = Color(1.0, 0.45, 0.2) if on else Color(0.25, 0.08, 0.06)
			r.box(Vector3(0.05 + i * 0.05, y + ph * 0.5 - 0.006, -0.32), Vector3(0.062 + i * 0.05, y + ph * 0.5 + 0.006, -0.315), "lamp" if on else "plastic")
		y += ph
	r.solid(Vector3(0, h * 0.5, 0), Vector3(0.6, h, 0.6))
	r.plain()


static func _foam(r: PlaceMesh, o: Dictionary) -> void:  # sound tiles on a wall, w x h from y
	var w := float(o.w); var h := float(o.get("h", 1.8)); var y := float(o.get("y", 0.9))
	for i in int(w / 0.5):
		for j in int(h / 0.5):
			if r.rng.randf() < 0.08:
				continue
			r.vary(Color(0.15, 0.15, 0.17) if (i + j) % 2 == 0 else Color(0.25, 0.10, 0.09), 0.1)
			for k in 5:
				var x := -w * 0.5 + i * 0.5 + k * 0.1; var yy := y + j * 0.5
				if (i + j) % 2 == 0:
					r.bx(Vector3(x + 0.05, yy + 0.245, -0.03), Vector3(0.07, 0.48, 0.07), "cloth", 45)
				else:
					r.bx(Vector3(-w * 0.5 + i * 0.5 + 0.245, yy + k * 0.1 + 0.05, -0.03), Vector3(0.48, 0.07, 0.07), "cloth", 0, 45)
	r.plain()


static func _on_air(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 2.5))
	r.tint(0.10)
	r.box(Vector3(-0.30, y - 0.13, -0.12), Vector3(0.30, y + 0.13, 0), "paint")
	Win.bpic(r, "on_air", Vector3(0, y, -0.122), 0.54)
	r.tint(1.0, 0.25, 0.15)
	r.box(Vector3(-0.28, y - 0.125, -0.119), Vector3(0.28, y - 0.115, -0.116), "lamp")
	r.plain()


# --- museum ----------------------------------------------------------------------------------------------------------------------------------

static func _canvas(r: PlaceMesh, o: Dictionary) -> void:  # a painting: art 0..5, w wide, y middle; gold | wood frame; slashed; gone = only the paler patch and its label
	var w := float(o.get("w", 1.5)); var y := float(o.get("y", 1.65)); var h := w / 1.4286
	if bool(o.get("gone", false)):
		r.tint(0.84, 0.82, 0.76)
		r.wquad(["x", 0.0, -1.0], -w * 0.5, w * 0.5, y - h * 0.5, y + h * 0.5, 0.002, "wall_clean")
		r.tint(0.2)
		for x: float in [-w * 0.3, w * 0.3]:
			r.pipe(Vector3(x, y + h * 0.4, -0.05), Vector3(x, y + h * 0.4, 0), 0.006, "iron", 4)
	else:
		var gold := str(o.get("frame", "gold")) == "gold"
		r.c3([0.50, 0.38, 0.17] if gold else [0.17, 0.12, 0.09])
		var roll := float(o.get("roll", r.rng.randf_range(-1.2, 1.2)))
		r.push(Vector3(0, y, 0), 0, 0, roll)
		for q: Array in [[0.0, 0.05, 0.10], [0.05, 0.075, 0.07], [0.09, 0.03, 0.05]]:
			var e := float(q[0]); var t := float(q[1]); var dz := float(q[2])
			for s: float in [-1.0, 1.0]:
				r.box(Vector3(-w * 0.5 - 0.12 + e, minf(s * (h * 0.5 + 0.12 - e), s * (h * 0.5 + 0.12 - e - t)), -dz), Vector3(w * 0.5 + 0.12 - e, maxf(s * (h * 0.5 + 0.12 - e), s * (h * 0.5 + 0.12 - e - t)), 0), "wood")
				r.box(Vector3(minf(s * (w * 0.5 + 0.12 - e), s * (w * 0.5 + 0.12 - e - t)), -h * 0.5 - 0.12 + e, -dz), Vector3(maxf(s * (w * 0.5 + 0.12 - e), s * (w * 0.5 + 0.12 - e - t)), h * 0.5 + 0.12 - e, 0), "wood")
		Win.bpic(r, "art_%d" % int(o.get("art", 0)), Vector3(0, 0, -0.025), w, 0.0)
		if bool(o.get("slashed", false)):
			r.tint(0.03)
			for i in 3:
				r.push(Vector3(-w * 0.2 + i * w * 0.18, 0, -0.031), 0, 0, 24 + i * 6)
				r.quad(Vector3(0.012, -h * 0.3, 0), Vector3(-0.012, -h * 0.3, 0), Vector3(-0.004, h * 0.3, 0), Vector3(0.004, h * 0.3, 0), "black")
				r.pop()
		r.pop()
	r.tint(0.80, 0.78, 0.70)
	r.box(Vector3(w * 0.5 + 0.22, 1.25, -0.008), Vector3(w * 0.5 + 0.40, 1.37, 0), "plastic")
	r.plain()


static func _plinth(r: PlaceMesh, o: Dictionary) -> void:  # a white box with a thing on it: head | knot | plough | none
	var h := float(o.get("h", 1.05))
	r.tint(0.74, 0.73, 0.68)
	r.box(Vector3(-0.26, 0, -0.26), Vector3(0.26, h, 0.26), "wall_clean")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(0.52, h, 0.52))
	match str(o.get("top", "head")):
		"head":
			r.tint(0.30, 0.22, 0.14)
			r.turned(Vector3(0, h, 0), [[0.10, 0.0], [0.09, 0.04], [0.05, 0.08], [0.06, 0.14], [0.10, 0.20], [0.115, 0.29], [0.10, 0.38], [0.05, 0.43], [0.0, 0.44]], "iron", 16)
			r.soft(Vector3(0, h + 0.26, -0.115), Vector3(0.03, 0.08, 0.05), 0.012, "iron")
			for x: float in [-0.12, 0.12]:
				r.soft(Vector3(x, h + 0.27, 0), Vector3(0.02, 0.07, 0.05), 0.008, "iron")
		"knot":
			var p := PackedVector3Array()
			for i in 41:
				var t := TAU * i / 40.0
				p.append(Vector3((0.17 + 0.07 * cos(3 * t)) * cos(2 * t), h + 0.28 + 0.13 * sin(3 * t), (0.17 + 0.07 * cos(3 * t)) * sin(2 * t)))
			r.tint(0.62, 0.32, 0.16)
			r.tube(p, 0.035, "chrome", 9)
		"plough":
			r.tint(0.7)
			for i in 6:
				r.bx(Vector3(-0.15 + i * 0.06, h + 0.06 + i * 0.055, 0.02 * i), Vector3(0.05, 0.30, 0.04), "rust", i * 24.0, 0, 30 - i * 14.0)
	r.plain()


static func _wire_crane(r: PlaceMesh) -> void:  # a sandhill crane of fence wire and spoons, 2.3 m, hung from the ceiling or standing
	r.tint(0.55, 0.50, 0.44)
	for i in 9:
		var t := i / 8.0
		var ring := PackedVector3Array()
		var rr := 0.26 * sin(PI * (0.12 + 0.8 * t))
		for k in 13:
			var a := TAU * k / 12.0
			ring.append(Vector3(cos(a) * rr, 1.15 + sin(a) * rr * 0.9, -0.40 + t * 0.95))
		r.tube(ring, 0.006, "rust", 4)
	for k in 8:
		var a := TAU * k / 8.0
		var line := PackedVector3Array()
		for i in 9:
			var t := i / 8.0
			var rr := 0.26 * sin(PI * (0.12 + 0.8 * t))
			line.append(Vector3(cos(a) * rr, 1.15 + sin(a) * rr * 0.9, -0.40 + t * 0.95))
		r.tube(line, 0.006, "rust", 4)
	r.tube(PackedVector3Array([Vector3(0, 1.25, -0.38), Vector3(0, 1.45, -0.62), Vector3(0, 1.72, -0.60), Vector3(0, 1.95, -0.48), Vector3(0, 2.12, -0.56)]), 0.028, "rust", 7)
	r.soft(Vector3(0, 2.14, -0.62), Vector3(0.07, 0.08, 0.14), 0.02, "rust")
	r.c3([0.50, 0.12, 0.08])
	r.soft(Vector3(0, 2.18, -0.62), Vector3(0.05, 0.02, 0.10), 0.008, "paint")
	r.tint(0.4)
	r.pipe(Vector3(0, 2.13, -0.68), Vector3(0, 2.08, -0.95), 0.011, "rust", 5)
	for x: float in [-0.09, 0.09]:
		r.pipe(Vector3(x, 0.95, 0.05), Vector3(x, 0.50, 0.0), 0.012, "rust", 5)
		r.pipe(Vector3(x, 0.50, 0.0), Vector3(x, 0.03, 0.06), 0.010, "rust", 5)
	for s: float in [-1.0, 1.0]:
		for i in 9:
			r.vary(Color(0.62, 0.60, 0.56), 0.15)
			r.bx(Vector3(s * (0.24 + 0.02 * i), 1.22 - i * 0.02, -0.25 + i * 0.12), Vector3(0.012, 0.09, 0.30), "steel", s * 8.0, -14)
	r.tint(0.25)
	r.turned(Vector3.ZERO, [[0.5, 0.0], [0.5, 0.05], [0.0, 0.05]], "iron", 24)
	r.solid(Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.9))
	r.plain()


static func _art_crate(r: PlaceMesh, o: Dictionary) -> void:  # paintings packed for a journey nobody made
	var w := float(o.get("w", 1.7))
	r.c3([0.50, 0.38, 0.24], 0.05)
	r.box(Vector3(-w * 0.5, 0.05, -0.20), Vector3(w * 0.5, 1.25, 0.16), "plank")
	for x: float in [-w * 0.5, w * 0.5 - 0.09]:
		r.c3([0.42, 0.31, 0.19], 0.05)
		r.box(Vector3(x, 0.0, -0.235), Vector3(x + 0.09, 1.30, 0.19), "plank")
	for y: float in [0.10, 1.12]:
		r.box(Vector3(-w * 0.5, y, -0.23), Vector3(w * 0.5, y + 0.09, -0.20), "plank")
	r.fit = w * 0.7
	r.word(str(o.get("text", "THIS SIDE UP")), "stencil", 0.14, Vector3(0, 0.72, -0.203), 180, Color(0.12, 0.10, 0.09), -1.0, 0.004, 0.0)
	r.fit = 0.0
	r.solid(Vector3(0, 0.65, -0.02), Vector3(w, 1.3, 0.42))
	r.plain()


static func _mus_bench(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.8))
	r.c3([0.13, 0.12, 0.12])
	r.soft(Vector3(0, 0.42, 0), Vector3(w, 0.12, 0.55), 0.03, "vinyl")
	r.tint(0.6)
	for x: float in [-w * 0.5 + 0.12, w * 0.5 - 0.17]:
		r.box(Vector3(x, 0, -0.2), Vector3(x + 0.05, 0.36, 0.2), "alum")
	r.solid(Vector3(0, 0.24, 0), Vector3(w, 0.48, 0.55))
	r.plain()


# --- a temple front (outside) ----------------------------------------------------------------------------------------------------------------------

static func _columns(r: PlaceMesh, o: Dictionary) -> void:  # n round columns along x over w, h high, on bases, with Ionic heads
	var n := int(o.n); var w := float(o.w); var h := float(o.h); var rad := float(o.get("rad", 0.46)); var c := _c(o, "color", [0.72, 0.68, 0.58])
	for i in n:
		var x := -w * 0.5 + w * i / maxi(1, n - 1)
		r.c3(c, 0.02)
		r.box(Vector3(x - rad * 1.45, 0, -rad * 1.45), Vector3(x + rad * 1.45, 0.24, rad * 1.45), "stone")
		r.turned(Vector3(x, 0.24, 0), [[rad * 1.35, 0.0], [rad * 1.38, 0.09], [rad * 1.15, 0.16], [rad * 1.2, 0.26], [rad, 0.36], [rad * 1.0, h * 0.4], [rad * 0.86, h - 0.80], [rad * 0.94, h - 0.76], [rad * 0.94, h - 0.70]], "stone", 24)
		r.zone = "d" if r.zone == "out" else r.zone
		for k in 20:  # flutes
			var a := TAU * k / 20.0
			r.c3([float(c[0]) * 0.72, float(c[1]) * 0.71, float(c[2]) * 0.69])
			var p0 := Vector3(x + cos(a) * rad * 1.002, 0.72, sin(a) * rad * 1.002); var p1 := Vector3(x + cos(a) * rad * 0.866, h - 0.62, sin(a) * rad * 0.866)
			var t := Vector3(-sin(a), 0, cos(a)) * 0.026
			r.quad(p0 + t, p0 - t, p1 - t, p1 + t, "stone")
			r.quad(p0 - t, p0 + t, p1 + t, p1 - t, "stone")
		r.zone = "out" if r.zone == "d" else r.zone
		r.c3(c, 0.02)
		for e: float in [-1.0, 1.0]:  # volutes
			r.push(Vector3(x + e * rad * 0.98, h - 0.36, -rad * 0.98), 0, 90)
			r.turned(Vector3.ZERO, [[0.0, 0.0], [0.17, 0.0], [0.17, rad * 1.96], [0.0, rad * 1.96]], "stone", 14)
			r.pop()
		r.box(Vector3(x - rad * 1.02, h - 0.34, -rad), Vector3(x + rad * 1.02, h - 0.16, rad), "stone")
		r.box(Vector3(x - rad * 1.25, h - 0.16, -rad * 1.25), Vector3(x + rad * 1.25, h, rad * 1.25), "stone")
		r.solid_round(Vector3(x, 0, 0), rad, h)
	r.plain()


static func _steps(r: PlaceMesh, o: Dictionary) -> void:  # n steps along x, climbing to +z, w wide; a ramp for feet; cheeks at both ends
	var w := float(o.w); var n := int(o.n); var rise := float(o.get("rise", 0.15)); var run := float(o.get("run", 0.36)); var c := _c(o, "color", [0.66, 0.63, 0.55])
	for i in n:
		r.c3(c, 0.05)
		r.box(Vector3(-w * 0.5, -0.4, i * run), Vector3(w * 0.5, rise * (i + 1), n * run), "stone")
	r.k.ramp(r.frame * Vector3(0, 0.0, -0.15), r.frame * Vector3(0, rise * n, n * run - 0.05), w, 0.3, "")
	for e: float in ([-1.0, 1.0] if bool(o.get("cheeks", true)) else []):
		r.c3(c, 0.02)
		r.box(Vector3(e * (w * 0.5 + 0.35) - 0.35, -0.4, -0.2), Vector3(e * (w * 0.5 + 0.35) + 0.35, rise * n + 0.10, n * run), "stone")
		r.solid(Vector3(e * (w * 0.5 + 0.35), rise * n * 0.5 - 0.1, n * run * 0.5 - 0.1), Vector3(0.7, rise * n + 0.4, n * run + 0.2))
		r.tint(0.13, 0.14, 0.13)
		r.pipe(Vector3(e * (w * 0.5 + 0.35), rise * n + 0.1, 0.25), Vector3(e * (w * 0.5 + 0.35), rise * n + 2.1, 0.25), 0.05, "iron", 10)
		r.tint(0.72, 0.70, 0.62)
		r.turned(Vector3(e * (w * 0.5 + 0.35), rise * n + 2.1, 0.25), [[0.08, 0.0], [0.16, 0.08], [0.19, 0.20], [0.14, 0.34], [0.0, 0.40]], "plastic", 14)
	r.plain()


static func _pediment(r: PlaceMesh, o: Dictionary) -> void:  # entablature w wide with letters, dentils, a balustrade over it; y = its foot; d = how far it stands out
	var w := float(o.w); var y := float(o.y); var d := float(o.get("d", 1.2)); var c := _c(o, "color", [0.72, 0.68, 0.58])
	r.c3(c, 0.02)
	r.box(Vector3(-w * 0.5, y, -d), Vector3(w * 0.5, y + 0.55, 0.0), "stone")
	r.box(Vector3(-w * 0.5 - 0.06, y + 0.55, -d - 0.06), Vector3(w * 0.5 + 0.06, y + 0.68, 0.0), "stone")
	r.box(Vector3(-w * 0.5, y + 0.68, -d), Vector3(w * 0.5, y + 1.30, 0.0), "stone")
	r.fit = w * 0.82
	r.word(str(o.get("text", "")), "oswald", 0.42, Vector3(0, y + 0.99, -d - 0.004), 180, Color(0.24, 0.21, 0.17), -1.0, 0.02, 0.0)
	r.fit = 0.0
	for i in int(w / 0.34):
		r.c3(c, 0.04)
		r.box(Vector3(-w * 0.5 + 0.08 + i * 0.34, y + 1.30, -d - 0.20), Vector3(-w * 0.5 + 0.25 + i * 0.34, y + 1.46, -d), "stone")
	r.c3(c, 0.02)
	r.box(Vector3(-w * 0.5 - 0.30, y + 1.46, -d - 0.32), Vector3(w * 0.5 + 0.30, y + 1.60, 0.0), "stone")
	r.box(Vector3(-w * 0.5 - 0.44, y + 1.60, -d - 0.46), Vector3(w * 0.5 + 0.44, y + 1.78, 0.0), "stone")
	r.box(Vector3(-w * 0.5, y + 1.78, -d + 0.05), Vector3(w * 0.5, y + 1.98, -d + 0.45), "stone")
	r.box(Vector3(-w * 0.5, y + 2.62, -d + 0.05), Vector3(w * 0.5, y + 2.78, -d + 0.45), "stone")
	for i in int(w / 0.42):
		r.c3(c, 0.05)
		r.turned(Vector3(-w * 0.5 + 0.24 + i * 0.42, y + 1.98, -d + 0.25), [[0.10, 0.0], [0.07, 0.06], [0.13, 0.24], [0.06, 0.46], [0.10, 0.64]], "stone", 9)
	r.solid(Vector3(0, y + 0.9, -d * 0.5), Vector3(w, 1.8, d))
	r.plain()


static func _soldier(r: PlaceMesh) -> void:  # the granite memorial of 1910: a tall shaft on steps
	r.tint(0.52, 0.51, 0.49)
	for i in 3:
		r.box(Vector3(-1.9 + i * 0.35, i * 0.28, -1.9 + i * 0.35), Vector3(1.9 - i * 0.35, (i + 1) * 0.28, 1.9 - i * 0.35), "stone")
	r.box(Vector3(-0.85, 0.84, -0.85), Vector3(0.85, 2.7, 0.85), "stone")
	r.box(Vector3(-1.0, 2.7, -1.0), Vector3(1.0, 2.95, 1.0), "stone")
	r.turned(Vector3(0, 2.95, 0), [[0.62, 0.0], [0.60, 0.2], [0.46, 0.35], [0.36, 4.6], [0.50, 4.75], [0.50, 5.0], [0.0, 5.0]], "stone", 20)
	r.tint(0.40, 0.40, 0.38)  # a man with his rifle, seen from below
	r.push(Vector3(0, 7.95, 0))
	for x: float in [-0.12, 0.12]:
		r.turned(Vector3(x, 0, 0), [[0.09, 0.0], [0.08, 0.4], [0.11, 0.85]], "stone", 9)
	r.turned(Vector3(0, 0.75, 0), [[0.24, 0.0], [0.20, 0.25], [0.26, 0.55], [0.22, 0.70], [0.08, 0.76]], "stone", 12)
	r.turned(Vector3(0, 1.50, 0), [[0.07, 0.0], [0.11, 0.08], [0.11, 0.20], [0.17, 0.22], [0.12, 0.26], [0.10, 0.33], [0.0, 0.35]], "stone", 12)
	r.pipe(Vector3(0.05, 0.0, -0.28), Vector3(0.05, 1.45, -0.24), 0.03, "stone", 7)
	for x: float in [-0.25, 0.25]:
		r.pipe(Vector3(x, 1.38, 0), Vector3(0.05, 1.12, -0.25), 0.055, "stone", 7)
	r.pop()
	r.fit = 1.5
	r.word("1861 - 1865", "oswald", 0.24, Vector3(0, 2.2, -0.856), 180, Color(0.2, 0.2, 0.19), -1.0, 0.01, 0.0)
	r.word("AND SINCE, 'WHY'", "marker", 0.18, Vector3(0, 1.5, -0.856), 180, Color(0.44, 0.10, 0.08), -1.0, 0.004, 0.0)
	r.fit = 0.0
	r.solid(Vector3(0, 0.42, 0), Vector3(3.2, 0.84, 3.2))
	r.solid(Vector3(0, 4.0, 0), Vector3(1.6, 8.0, 1.6))
	r.plain()


static func _tin(r: PlaceMesh, o: Dictionary) -> void:  # a pressed-tin ceiling under the plain one: w x d at y (underside); squares with a frame and a boss, some hang or are gone
	var w := float(o.w); var d := float(o.d); var y := float(o.y); var s := 0.62
	var c := _c(o, "color", [0.62, 0.58, 0.48])
	var nx := int(w / s); var nz := int(d / s)
	for i in nx:
		for j in nz:
			if r.rng.randf() < float(o.get("gone", 0.03)):
				continue
			var p := Vector3(-nx * s * 0.5 + (i + 0.5) * s, y, -nz * s * 0.5 + (j + 0.5) * s)
			var a := s * 0.5; var b := s * 0.36; var e := s * 0.14
			r.c3(c, 0.06)
			for k in 4:  # the sloping frame
				r.push(p, 90.0 * k)
				r.quad(Vector3(-a, 0, -a), Vector3(a, 0, -a), Vector3(b, 0.035, -b), Vector3(-b, 0.035, -b), "paint")
				r.quad(Vector3(-b, 0.035, -b), Vector3(b, 0.035, -b), Vector3(e, 0.012, -e), Vector3(-e, 0.012, -e), "paint")
				r.pop()
			r.quad(p + Vector3(-e, 0.012, -e), p + Vector3(e, 0.012, -e), p + Vector3(e, 0.012, e), p + Vector3(-e, 0.012, e), "paint")
	r.plain()
