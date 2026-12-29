# PlaceDining - D-224 the guests' side: moulded fast-food booths, padded diner booths, fixed tables with swing seats, loose tables and chairs, stools, tray station with bin,
# condiment bar, host stand, high chairs, plastic plants, partitions with rails, wall pictures, television, ball pit corner, toilets, sinks, hand dryer, phone, vending machines.
# Every piece: front = -z, y 0 = floor. Depends on: PlaceMesh, bars/{fittings, seating}.gd, casino/small.gd, kitchen.gd (cups, wrappers).
extends RefCounted

const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"booth": _booth(r, o)
		"diner_booth": Seat.booth(r, Vector3.ZERO, 0.0, _col(o, "color", [0.45, 0.12, 0.10]), _col(o, "wood", [0.42, 0.28, 0.18]), "top", float(o.get("w", 1.45)))
		"swing_table": _swing_table(r, o)
		"table": _table(r, o)
		"chair": chair(r, o)
		"stools": _stools(r, o)
		"tray_bin": _tray_bin(r, o)
		"condiments": _condiments(r, o)
		"host": _host(r, o)
		"high_chair": _high_chair(r)
		"plant": _plant(r, o)
		"rail_wall": _rail_wall(r, o)
		"picture": r.pic(str(o.get("print", "painting_field")), Vector3(0, float(o.get("y", 1.65)), 0), Vector3(0, 0, -1), float(o.get("w", 0.9)), float(o.get("roll", r.rng.randf_range(-3, 3))), str(o.get("frame", "wood")))
		"notice": r.pic(str(o.print), Vector3(0, float(o.get("y", 1.6)), 0), Vector3(0, 0, -1), float(o.get("w", 0.4)), float(o.get("roll", r.rng.randf_range(-3, 3))), str(o.get("frame", "")), bool(o.get("lit", false)))
		"art": r.art(Vector3(0, float(o.get("y", 1.6)), 0), Vector3(0, 0, -1), float(o.get("w", 0.5)), int(o.cell), r.rng.randf_range(-3, 3), str(o.get("frame", "")))
		"tv": _tv(r, o)
		"ball_pit": _ball_pit(r, o)
		"stalls": F.toilet_stalls(r, Vector3.ZERO, 0.0, int(o.get("n", 2)), _col(o, "color", [0.40, 0.44, 0.42]), int(o.get("out", -1)))
		"toilet": F.toilet(r, Vector3.ZERO)
		"sinks": F.sinks(r, Vector3.ZERO, 0.0, int(o.get("n", 2)))
		"dryer": _dryer(r)
		"vending": _vending(r, o)
		"mess": F.mess(r, Vector3(0, 0.004, 0), float(o.get("rad", 1.2)), int(o.get("n", 14)))
		"stain": r.mark(Vector3(0, 0.003, 0), Vector3.UP, float(o.get("w", 1.2)), float(o.get("w", 1.2)), int(o.get("cell", 2)), r.rng.randf() * 360)
		"wall_mark": r.mark(Vector3(0, float(o.get("y", 1.4)), 0), Vector3(0, 0, -1), float(o.get("w", 1.0)), float(o.get("h", o.get("w", 1.0))), int(o.get("cell", 6)))
		"lamp": F.lamp(r, Vector3(0, float(o.get("y", 2.0)), 0), float(o.get("ceil", 3.2)), str(o.get("kind", "bell")), Color(1.0, 0.72, 0.42), "iron", 0.05)
		"boards": F.boards(r, ["x", 0.0, -1.0], -float(o.w) * 0.5, float(o.w) * 0.5, float(o.get("y0", 0.9)), float(o.get("y1", 2.5)), int(o.get("n", 5)))
		"bunk": Seat.bunk(r, Vector3.ZERO, 0.0, _col(o, "color", [0.36, 0.30, 0.22]), int(o.get("levels", 1)))
		"bedroll": Seat.bedroll(r, Vector3(0, 0.01, 0), 0.0, _col(o, "color", [0.36, 0.40, 0.26]))
		"sofa": Seat.sofa(r, Vector3.ZERO, 0.0, float(o.get("w", 1.9)), _col(o, "color", [0.40, 0.28, 0.20]), str(o.get("mat", "cloth")))
		"crate": Seat.crate(r, Vector3.ZERO, Vector3(0.7, 0.6, 0.6), 0.0, Color(0.55, 0.42, 0.29), true)
		"ammo": F.ammo_box(r, Vector3.ZERO, 0.0)
		"prop": r.prop(str(o.id), Vector3(0, float(o.get("y", 0.0)), 0), 0.0, float(o.get("scale", 1.0)), float(o.get("vis", 35.0)))
		_: return false
	r.plain()
	return true


static func _col(o: Dictionary, key: String, d: Array) -> Color:
	var c: Array = o.get(key, d)
	return Color(c[0], c[1], c[2])


# A moulded shell bench as a run of w; front -z, back towards +z.
static func _bench(r: PlaceMesh, w: float, c: Color, seat: Color) -> void:
	r.vary(c, 0.06)
	r.soft(Vector3(0, 0.72, 0.27), Vector3(w, 0.92, 0.09), 0.035, "plastic", 0, 7)
	r.soft(Vector3(0, 0.40, 0.0), Vector3(w, 0.07, 0.48), 0.03, "plastic", 0, -3)
	r.tint(0.16)
	for x: float in [-w * 0.32, w * 0.32]:
		r.box(Vector3(x - 0.03, 0, -0.03), Vector3(x + 0.03, 0.38, 0.03), "paint")
		r.box(Vector3(x - 0.04, 0, -0.18), Vector3(x + 0.04, 0.025, 0.18), "paint")
	r.vary(seat, 0.07)
	r.soft(Vector3(0, 0.455, -0.01), Vector3(w - 0.10, 0.06, 0.42), 0.028, "vinyl", 0, -3)
	r.soft(Vector3(0, 0.78, 0.225), Vector3(w - 0.10, 0.50, 0.055), 0.026, "vinyl", 0, 7)
	if r.rng.randf() < 0.45:  # the stuffing looks out
		r.tint(0.72, 0.64, 0.44)
		r.soft(Vector3(r.rng.randf_range(-0.3, 0.3) * w, 0.484, -0.05), Vector3(0.16, 0.02, 0.07), 0.01, "cloth", r.rng.randf() * 90)


static func _top(r: PlaceMesh, w: float, d: float, c: Color, h := 0.74) -> void:
	r.vary(c, 0.05)
	r.soft(Vector3(0, h - 0.02, 0), Vector3(w, 0.04, d), 0.014, "plastic")
	r.tint(0.18)
	r.turned(Vector3.ZERO, [[0.22, 0.0], [0.22, 0.02], [0.05, 0.045], [0.04, h - 0.06], [0.12, h - 0.045]], "iron", 12)
	for i in 1 + r.rng.randi() % 4:
		Kitchen.litter_bit(r, Vector3(r.rng.randf_range(-w * 0.4, w * 0.4), h, r.rng.randf_range(-d * 0.4, d * 0.4)))
	if r.rng.randf() < 0.4:
		r.vary(Color(0.36, 0.20, 0.13), 0.1)
		r.bx(Vector3(r.rng.randf_range(-0.2, 0.2), h + 0.007, 0), Vector3(0.40, 0.012, 0.30), "plastic", r.rng.randf_range(-20, 20))


# n booths side by side along x: two benches and a table each (long axis z, 1.85 m deep), pitch p.
static func _booth(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.15))
	var n := int(o.get("n", 1))
	var c := _col(o, "color", [0.56, 0.20, 0.14])
	var seat := _col(o, "seat", [0.42, 0.13, 0.10])
	var top := _col(o, "top", [0.66, 0.60, 0.50])
	for i in n:
		r.push(Vector3(0, 0, i * 1.95))
		for s: float in [-1.0, 1.0]:
			r.push(Vector3(0, 0, s * 0.66), 0.0 if s > 0 else 180.0)
			_bench(r, w, c, seat)
			r.pop()
			r.solid(Vector3(0, 0.26, s * 0.70), Vector3(w, 0.52, 0.46))
			r.solid(Vector3(0, 0.6, s * 0.93), Vector3(w, 1.18, 0.10))
		_top(r, w - 0.04, 0.70, top)
		r.solid(Vector3(0, 0.37, 0), Vector3(w * 0.9, 0.74, 0.6))
		r.pop()


# Table for two or four with seats on arms bolted to it.
static func _swing_table(r: PlaceMesh, o: Dictionary) -> void:
	var c := _col(o, "color", [0.56, 0.20, 0.14])
	var four := int(o.get("n", 4)) == 4
	var w := 1.15 if four else 0.62
	_top(r, w, 0.66, _col(o, "top", [0.66, 0.60, 0.50]))
	for s: float in [-1.0, 1.0]:
		for x: float in ([-0.29, 0.29] if four else [0.0]):
			r.tint(0.18)
			r.tube(PackedVector3Array([Vector3(0, 0.12, 0), Vector3(x, 0.13, s * 0.45), Vector3(x, 0.24, s * 0.60), Vector3(x, 0.42, s * 0.62)]), 0.022, "iron", 6)
			if r.rng.randf() < 0.07:
				continue
			r.push(Vector3(x, 0, s * 0.62), (0.0 if s > 0 else 180.0) + r.rng.randf_range(-25, 25))
			r.vary(c, 0.08)
			r.soft(Vector3(0, 0.45, 0), Vector3(0.40, 0.045, 0.38), 0.02, "plastic", 0, -3)
			r.soft(Vector3(0, 0.68, 0.19), Vector3(0.38, 0.36, 0.035), 0.016, "plastic", 0, 9)
			r.pop()
	r.solid(Vector3(0, 0.37, 0), Vector3(w, 0.74, 0.62))
	for s: float in [-1.0, 1.0]:
		r.solid(Vector3(0, 0.3, s * 0.64), Vector3(w * 0.85, 0.6, 0.4))


static func chair(r: PlaceMesh, o: Dictionary) -> void:
	var c := _col(o, "color", [0.42, 0.28, 0.18])
	match str(o.get("kind", "vinyl")):
		"vinyl":  # steel frame, padded: diners, waiting rooms, meeting rooms
			var fallen := bool(o.get("fallen", false))
			if fallen:
				r.push(Vector3(0, 0.24, 0), 0, 90)
				r.push(Vector3(0, -0.2, 0))
			for s: float in [-1.0, 1.0]:
				r.tint(0.3)
				r.tube(PackedVector3Array([Vector3(s * 0.20, 0, -0.20), Vector3(s * 0.19, 0.44, -0.18), Vector3(s * 0.19, 0.45, 0.18), Vector3(s * 0.19, 0.88, 0.24)]), 0.012, "steel", 6)
				r.pipe(Vector3(s * 0.19, 0.44, 0.16), Vector3(s * 0.20, 0, 0.22), 0.012, "steel", 6)
			r.vary(c, 0.09)
			r.soft(Vector3(0, 0.475, 0), Vector3(0.44, 0.07, 0.42), 0.03, "vinyl")
			r.soft(Vector3(0, 0.76, 0.225), Vector3(0.42, 0.28, 0.05), 0.022, "vinyl", 0, 7)
			if fallen:
				r.pop()
				r.pop()
			elif not bool(o.get("loose", false)):  # loose: pushed aside in passing (narrow rooms)
				r.solid(Vector3(0, 0.25, 0), Vector3(0.42, 0.5, 0.42))
		var kind:
			Seat.chair(r, Vector3.ZERO, 0.0, kind, c, bool(o.get("fallen", false)))
	r.plain()


# A loose table with chairs round it: size [w, d] or round radius; n chairs, one or two of them fallen.
static func _table(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 4))
	var top := _col(o, "top", [0.50, 0.34, 0.22])
	var round := o.has("rad")
	var w := float(o.get("rad", 0.45)) * 2.0 if round else float(o.get("w", 1.2))
	var d := w if round else float(o.get("d", 0.75))
	if round:
		Seat.table(r, Vector3.ZERO, w * 0.5, 0.74, top)
	else:
		_top(r, w, d, top)
		r.solid(Vector3(0, 0.37, 0), Vector3(w * 0.9, 0.74, d * 0.85))
	for i in n:
		var a := 0.0
		var p := Vector3.ZERO
		if round or n <= 2:
			a = TAU * i / n + 0.4
			p = Vector3(sin(a), 0, cos(a)) * (d * 0.5 + 0.28)
		else:
			var s := 1.0 if i % 2 == 0 else -1.0
			var m := maxi(1, n / 2)
			p = Vector3(lerpf(-w * 0.5, w * 0.5, (i / 2 + 0.5) / m), 0, s * (d * 0.5 + 0.26))
			a = atan2(p.x * 0.0, p.z)
		var down := r.rng.randf() < float(o.get("down", 0.15))
		r.push(p * (1.25 if down else 1.0), rad_to_deg(a) + r.rng.randf_range(-16, 16) + (r.rng.randf_range(-60, 60) if down else 0.0))
		chair(r, {"kind": o.get("chair", "vinyl"), "color": o.get("color", [0.42, 0.13, 0.10]), "fallen": down})
		r.pop()


static func _stools(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.n)
	for i in n:
		Seat.stool(r, Vector3((i - (n - 1) * 0.5) * float(o.get("step", 0.62)), 0, 0), str(o.get("kind", "round")), _col(o, "color", [0.45, 0.12, 0.10]), i == int(o.get("down", -1)))


static func _tray_bin(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.44, 0.30, 0.20]))
	r.soft(Vector3(0, 0.56, 0), Vector3(0.62, 1.12, 0.56), 0.02, str(o.get("mat", "plastic")))
	r.tint(0.03)
	r.box(Vector3(-0.19, 0.80, -0.286), Vector3(0.19, 0.98, -0.276), "paint")
	r.c3(o.get("color", [0.44, 0.30, 0.20]), 0.2)
	r.push(Vector3(0, 0.97, -0.29), 0, 22)
	r.soft(Vector3(0, -0.08, 0), Vector3(0.36, 0.17, 0.014), 0.004, "plastic")
	r.pop()
	r.word("THANK YOU", "oswald", 0.055, Vector3(0, 1.05, -0.283), 180, Color(0.85, 0.82, 0.74), -1.0, 0.006)
	r.push(Vector3(0, 1.13, 0))
	Kitchen._trays(r, {"n": 7})
	r.pop()
	r.solid(Vector3(0, 0.56, 0), Vector3(0.62, 1.12, 0.56))
	F.mess(r, Vector3(0.1, 0.004, -0.6), 0.5, 9)


static func _condiments(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.4))
	r.c3(o.get("color", [0.44, 0.30, 0.20]))
	r.box(Vector3(-w * 0.5, 0.0, -0.28), Vector3(w * 0.5, 0.88, 0.28), "plastic")
	r.tint(0.66, 0.62, 0.54)
	r.soft(Vector3(0, 0.90, 0), Vector3(w + 0.04, 0.045, 0.60), 0.014, "plastic")
	for i in 3:
		var x := -w * 0.32 + i * 0.22
		r.tint(0.7)
		r.turned(Vector3(x, 0.92, 0.08), [[0.075, 0.0], [0.075, 0.16], [0.03, 0.17], [0.02, 0.24], [0.0, 0.24]], "steel", 12)
		r.c3([[0.55, 0.08, 0.05], [0.75, 0.58, 0.10], [0.62, 0.60, 0.50]][i])
		r.soft(Vector3(x, 0.94, -0.10), Vector3(0.10, 0.012, 0.07), 0.004, "paint", r.rng.randf() * 60)
	r.tint(0.18)
	r.soft(Vector3(w * 0.28, 1.04, 0.06), Vector3(0.3, 0.24, 0.24), 0.02, "plastic")
	for i in 8:
		r.vary(Color(0.8, 0.78, 0.7), 0.1)
		r.bx(Vector3(w * 0.28 + r.rng.randf_range(-0.2, 0.2), 0.927 + i * 0.002, -0.16 + r.rng.randf_range(-0.06, 0.06)), Vector3(0.13, 0.002, 0.13), "cloth", r.rng.randf() * 90)
	r.solid(Vector3(0, 0.45, 0), Vector3(w, 0.9, 0.56))


static func _host(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.36, 0.23, 0.15]))
	r.soft(Vector3(0, 0.55, 0), Vector3(0.72, 1.1, 0.5), 0.02, "wood")
	r.push(Vector3(0, 1.13, 0), 0, 14)
	r.soft(Vector3.ZERO, Vector3(0.80, 0.04, 0.58), 0.012, "wood")
	for i in 5:
		r.vary(Color(0.42, 0.14, 0.11), 0.2)
		r.bx(Vector3(r.rng.randf_range(-0.2, 0.2), 0.025 + i * 0.006, r.rng.randf_range(-0.08, 0.08)), Vector3(0.24, 0.005, 0.33), "plastic", r.rng.randf_range(-30, 30))
	r.pop()
	r.pic(str(o.get("print", "sign_seated")), Vector3(0, 0.72, -0.255), Vector3(0, 0, -1), 0.42, r.rng.randf_range(-5, 5))
	r.solid(Vector3(0, 0.57, 0), Vector3(0.74, 1.15, 0.52))


static func _high_chair(r: PlaceMesh) -> void:
	r.tint(0.52, 0.38, 0.24)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			r.pipe(Vector3(x * 0.24, 0, z * 0.24), Vector3(x * 0.17, 0.72, z * 0.16), 0.018, "wood", 6)
		r.soft(Vector3(x * 0.17, 0.66, 0.0), Vector3(0.03, 0.09, 0.38), 0.008, "wood")
	r.soft(Vector3(0, 0.50, 0), Vector3(0.34, 0.03, 0.32), 0.008, "wood")
	r.soft(Vector3(0, 0.68, 0.17), Vector3(0.34, 0.24, 0.02), 0.008, "wood")
	r.pipe(Vector3(-0.17, 0.7, -0.17), Vector3(0.17, 0.7, -0.17), 0.016, "wood", 6)


static func _plant(r: PlaceMesh, o: Dictionary) -> void:  # plastic: it survived everything
	r.c3(o.get("pot", [0.42, 0.24, 0.16]))
	r.turned(Vector3.ZERO, [[0.15, 0.0], [0.20, 0.32], [0.22, 0.34], [0.18, 0.34], [0.17, 0.30], [0.0, 0.30]], "stone", 14)
	for i in 22:
		var a := TAU * i / 22.0 * 2.4
		var h := r.rng.randf_range(0.5, 1.25)
		var L := r.rng.randf_range(0.22, 0.5)
		r.vary(Color(0.20, 0.34, 0.15), 0.3)
		var d := Vector3(sin(a), 0, cos(a))
		var u := Vector3(cos(a), 0, -sin(a)) * 0.045
		var p0 := Vector3(0, 0.3, 0)
		var p1 := d * L * 0.4 + Vector3.UP * (0.3 + h * 0.75)
		var p2 := d * L + Vector3.UP * (0.3 + h * 0.62)
		r.face([p0 - u * 0.2, p0 + u * 0.2, p1 + u, p1 - u], "plastic", true)
		r.face([p1 - u, p1 + u, p2], "plastic", true)
	r.solid(Vector3(0, 0.3, 0), Vector3(0.36, 0.6, 0.36))


# Waist-high divider with a rail and planter on top, w long along x.
static func _rail_wall(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.get("h", 1.1))
	r.c3(o.get("color", [0.44, 0.30, 0.20]))
	r.box(Vector3(-w * 0.5, 0, -0.07), Vector3(w * 0.5, h, 0.07), str(o.get("mat", "wood")))
	r.c3(o.get("cap", [0.32, 0.21, 0.14]))
	r.soft(Vector3(0, h + 0.02, 0), Vector3(w + 0.05, 0.05, 0.20), 0.014, "wood")
	if bool(o.get("glass", false)):
		r.plain()
		r.quad(Vector3(w * 0.5, h + 0.05, 0), Vector3(-w * 0.5, h + 0.05, 0), Vector3(-w * 0.5, h + 0.55, 0), Vector3(w * 0.5, h + 0.55, 0), "glass")
		r.quad(Vector3(-w * 0.5, h + 0.05, 0), Vector3(w * 0.5, h + 0.05, 0), Vector3(w * 0.5, h + 0.55, 0), Vector3(-w * 0.5, h + 0.55, 0), "glass")
	for x: float in [-w * 0.5, w * 0.5]:
		r.c3(o.get("cap", [0.32, 0.21, 0.14]))
		r.box(Vector3(x - 0.05, 0, -0.09), Vector3(x + 0.05, h + 0.1, 0.09), "wood")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.16))


static func _tv(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 2.2)); var w := float(o.get("w", 1.1))
	r.push(Vector3(0, y, -0.14), 0, -9, r.rng.randf_range(-3, 3))
	r.tint(0.05)
	r.soft(Vector3.ZERO, Vector3(w, w * 0.58, 0.06), 0.012, "plastic")
	r.box(Vector3(-w * 0.47, -w * 0.265, -0.034), Vector3(w * 0.47, w * 0.265, -0.03), "glass_dark")
	r.pop()
	r.pipe(Vector3(0, y, -0.12), Vector3(0, y, 0), 0.03, "iron", 6)


# A corner of the play place: net frame, tube slide, a pit of balls nobody has washed.
static func _ball_pit(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.0)); var d := float(o.get("d", 2.6)); var h := float(o.get("h", 2.6))
	var c := [[0.62, 0.12, 0.10], [0.78, 0.62, 0.12], [0.14, 0.30, 0.56], [0.18, 0.42, 0.20]]
	for x: float in [-w * 0.5, w * 0.5]:
		for z: float in [-d * 0.5, d * 0.5]:
			r.c3(c[r.rng.randi() % 4])
			r.pipe(Vector3(x, 0, z), Vector3(x, h, z), 0.06, "plastic", 9)
			r.solid(Vector3(x, h * 0.5, z), Vector3(0.14, h, 0.14))
	for e: Array in [[Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0, -d * 0.5)], [Vector3(-w * 0.5, 0, d * 0.5), Vector3(w * 0.5, 0, d * 0.5)], [Vector3(-w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5, 0, d * 0.5)], [Vector3(w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0, d * 0.5)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		r.c3(c[r.rng.randi() % 4], 0.05)
		var m := (a + b) * 0.5
		var L := a.distance_to(b)
		var yaw := 0.0 if absf(a.x - b.x) > 0.1 else 90.0
		r.soft(m + Vector3.UP * 0.25, Vector3(L, 0.5, 0.12), 0.05, "vinyl", yaw)
		r.solid(m + Vector3.UP * 0.25, Vector3(L, 0.5, 0.14), yaw)
		r.pipe(a + Vector3.UP * (h - 0.05), b + Vector3.UP * (h - 0.05), 0.06, "plastic", 9)
		r.tint(0.10)
		for i in int(L / 0.16):
			var t := (i + 0.5) / float(int(L / 0.16))
			if r.rng.randf() < 0.85:
				r.pipe(a.lerp(b, t) + Vector3.UP * 0.5, a.lerp(b, clampf(t + 0.05, 0, 1)) + Vector3.UP * (h - 0.1), 0.004, "rubber", 3)
	for i in int(w * d * 34):
		r.c3(c[r.rng.randi() % 4], 0.12)
		F.ball(r, Vector3(r.rng.randf_range(-w * 0.46, w * 0.46), 0.10 + 0.22 * r.rng.randf(), r.rng.randf_range(-d * 0.45, d * 0.45)), 0.045, "plastic")
	r.tint(0.13, 0.11, 0.10)
	r.box(Vector3(-w * 0.48, 0.005, -d * 0.47), Vector3(w * 0.48, 0.13, d * 0.47), "carpet")


static func _dryer(r: PlaceMesh) -> void:
	r.tint(0.80, 0.78, 0.72)
	r.soft(Vector3(0, 1.25, -0.09), Vector3(0.28, 0.30, 0.18), 0.05, "paint")
	r.tint(0.6)
	r.turned(Vector3(0, 1.05, -0.12), [[0.03, 0.0], [0.03, 0.06]], "chrome", 9)
	r.pic("sign_wash", Vector3(0.5, 1.55, 0), Vector3(0, 0, -1), 0.36)


static func _vending(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.14, 0.24, 0.48]), 0.05)
	r.soft(Vector3(0, 0.92, 0), Vector3(0.94, 1.84, 0.80), 0.03, "paint")
	r.tint(0.04)
	r.box(Vector3(-0.40, 0.62, -0.408), Vector3(0.22, 1.68, -0.39), "paint")
	for lv in 5:
		var y := 0.68 + lv * 0.2
		r.tint(0.5)
		r.box(Vector3(-0.39, y - 0.01, -0.40), Vector3(0.21, y, -0.25), "steel")
		for i in 5:
			if r.rng.randf() < 0.45:
				r.pack(Vector3(-0.33 + i * 0.12, y, -0.41), Vector3(0.10, 0.15, 0.03), 64 + r.rng.randi() % 32)
	r.plain()
	r.quad(Vector3(0.22, 0.62, -0.445), Vector3(-0.40, 0.62, -0.445), Vector3(-0.40, 1.68, -0.445), Vector3(0.22, 1.68, -0.445), "glass")
	r.tint(0.10)
	r.soft(Vector3(0.345, 1.2, -0.41), Vector3(0.17, 0.5, 0.02), 0.006, "plastic")
	r.box(Vector3(-0.30, 0.22, -0.41), Vector3(0.12, 0.42, -0.40), "plastic")
	r.solid(Vector3(0, 0.92, 0), Vector3(0.94, 1.84, 0.80))
