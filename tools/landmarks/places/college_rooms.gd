# PlaceCollegeRooms - D-227 what stands in a trade college. Class: class_tables (two-seat tables with chairs), stacked_tables, pc_row, bookcase, reading_table, cork, cable_run.
# Shops: weld_booths (cubicles with strip curtains, table, machine, arm of the extraction), weld_cart (a set of bottles), weld_table, plasma_table, crane_rail (runway crane over a hall),
# machine {kind: drill | grinder | press | saw}, tool_chest, engine_welder, engine_stand, car_lift, tyre_rack. Electrics: trainer (panel of breakers and conduit), arc_mark. Nursing: manikin.
# Chemistry: spill_pool, chem_shelf. People: mural_name. Front = -z, wall at +z, y 0 = floor. Depends on: PlaceMesh, kitchen.gd (monitor, chair), college_front.gd (bottle), goods.gd.
extends RefCounted

const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const Front := preload("res://tools/landmarks/places/college_front.gd")
const BLUE := [0.16, 0.26, 0.38]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"class_tables": _tables(r, o)
		"stacked_tables": _stacked(r, o)
		"class_chair": seat(r, Vector3.ZERO, 0.0, o.get("color", BLUE), bool(o.get("down", false)))
		"pc_row": _pcs(r, o)
		"bookcase": _bookcase(r, o)
		"reading_table": _reading(r, o)
		"cork": _cork(r, o)
		"cable_run": _cables(r, o)
		"weld_booths": _booths(r, o)
		"weld_cart": _cart(r)
		"weld_table": _weld_table(r, o)
		"plasma_table": _plasma(r)
		"crane_rail": _crane(r, o)
		"machine": _machine(r, o)
		"tool_chest": _chest(r, o)
		"engine_welder": _engine_welder(r)
		"engine_stand": _engine(r, o)
		"car_lift": _lift(r, o)
		"tyre_rack": _tyres(r, o)
		"trainer": _trainer(r, o)
		"manikin": _manikin(r, o)
		"spill_pool": _pool(r, o)
		"chem_shelf": _chem_shelf(r, o)
		"banquet_long": _long_table(r, o)
		"supper": _supper(r)
		"chair_rows":
			for i in int(o.get("nx", 6)):
				for j in int(o.get("nz", 5)):
					if r.rng.randf() > 0.06:
						seat(r, Vector3((i - (int(o.nx) - 1) * 0.5) * 0.62 + (0.35 if i >= int(o.nx) / 2 else -0.35), 0, (j - (int(o.nz) - 1) * 0.5) * 1.05), r.rng.randf_range(-7, 7), o.get("color", BLUE), r.rng.randf() < 0.03)
		"clock_wall": _clock(r, o)
		"desk_teacher": _desk(r, o)
		"diplomas":
			for i in 5:
				_frame(r, Vector3((i % 3 - 1) * 0.46, 1.75 - 0.42 * (i / 3), 0), 0.38, 0.30)
		"easel": _easel(r, o)
		"roof_fall": _roof_fall(r, o)
		"seed_table": _seeds(r, o)
		"shop_hatch": _shop(r, o)
		"skeleton_stand": _bones(r)
		"stockpots": _pots(r)
		"studio_light": _studio(r)
		"study_booth": _booth_study(r)
		"wash_line": _line(r, o)
		"steel_rack": _steel_rack(r, o)
		"weld_screen": _screen(r, o)
		"welded_crane": _welded_crane(r)
		"engine_drop": _engine_drop(r)
		"bulb_string": _bulbs(r, o)
		"stove": _stove(r)
		"greens": _greens(r, o)
		"greens_pot":
			r.c3([0.46, 0.24, 0.15], 0.1)
			r.turned(Vector3.ZERO, [[0.0, 0.0], [0.17, 0.0], [0.23, 0.40], [0.25, 0.42], [0.20, 0.40], [0.0, 0.38]], "plastic", 14)
			r.solid(Vector3(0, 0.3, 0), Vector3(0.4, 0.6, 0.4))
			r.push(Vector3(0, 0.38, 0))
			_greens(r, {"w": 0.3, "d": 0.3, "n": 5, "h": 1.0})
			r.pop()
		"mural_name": r.word(str(o.text), str(o.get("font", "rock_salt")), float(o.size), Vector3(0, float(o.y), -0.004), 180.0, Color(o.ink[0], o.ink[1], o.ink[2]), -1.0, 0.004)
		_: return false
	r.plain()
	return true


# --- class ----------------------------------------------------------------------------------------------------------

static func seat(r: PlaceMesh, p: Vector3, yaw: float, c: Array, down := false) -> void:  # a stacking chair, sits towards -z
	r.push(p + (Vector3(0, 0.24, 0) if down else Vector3.ZERO), yaw, 0, 88.0 if down else 0.0)
	r.c3(c, 0.10)
	r.soft(Vector3(0, 0.45, 0), Vector3(0.44, 0.035, 0.42), 0.014, "plastic")
	r.soft(Vector3(0, 0.70, 0.215), Vector3(0.42, 0.30, 0.03), 0.012, "plastic", 0, 9)
	r.tint(0.5)
	for x: float in [-0.19, 0.19]:
		r.tube(PackedVector3Array([Vector3(x, 0.0, -0.22), Vector3(x, 0.44, -0.18), Vector3(x, 0.44, 0.18), Vector3(x, 0.0, 0.24)]), 0.011, "chrome", 6)
		r.pipe(Vector3(x, 0.44, 0.17), Vector3(x, 0.84, 0.25), 0.011, "chrome", 6)
	r.pop()
	if not down:
		r.solid(p + Vector3(0, 0.3, 0), Vector3(0.42, 0.6, 0.42), yaw)


static func table(r: PlaceMesh, w := 1.4, d := 0.6, c: Array = [0.62, 0.50, 0.36]) -> void:
	r.c3(c, 0.08)
	r.soft(Vector3(0, 0.735, 0), Vector3(w, 0.03, d), 0.008, "wood")
	r.tint(0.24)
	r.box(Vector3(-w * 0.5 + 0.08, 0.66, -d * 0.5 + 0.06), Vector3(w * 0.5 - 0.08, 0.715, -d * 0.5 + 0.09), "paint")
	for x: float in [-w * 0.5 + 0.08, w * 0.5 - 0.08]:
		r.pipe(Vector3(x, 0.03, 0), Vector3(x, 0.72, 0), 0.026, "chrome", 8)
		r.box(Vector3(x - 0.025, 0.0, -d * 0.44), Vector3(x + 0.025, 0.035, d * 0.44), "paint")


# nx x nz tables, everybody looks to -z. kept = things on them (books, mugs); wild = share pushed about or down.
static func _tables(r: PlaceMesh, o: Dictionary) -> void:
	var nx := int(o.get("nx", 3)); var nz := int(o.get("nz", 3)); var gx := float(o.get("gx", 2.1)); var gz := float(o.get("gz", 1.7)); var wild := float(o.get("wild", 0.1))
	for i in nx:
		for j in nz:
			if r.rng.randf() < wild * 0.35:
				continue
			var off := r.rng.randf() < wild
			r.push(Vector3((i - (nx - 1) * 0.5) * gx + r.rng.randf_range(-0.04, 0.04), 0, (j - (nz - 1) * 0.5) * gz), r.rng.randf_range(-24, 24) if off else r.rng.randf_range(-1.5, 1.5))
			table(r)
			r.solid(Vector3(0, 0.37, 0), Vector3(1.36, 0.74, 0.56))
			for s: float in [-0.35, 0.35]:
				if r.rng.randf() < 0.9 - wild * 0.4:
					var d := r.rng.randf() < wild * 0.7
					seat(r, Vector3(s + r.rng.randf_range(-0.06, 0.06), 0, 0.52 + r.rng.randf_range(0.0, 0.18) + (0.5 if d else 0.0)), r.rng.randf_range(-12, 12), o.get("color", BLUE), d)
			if r.rng.randf() < float(o.get("kept", 0.5)):
				for e in r.rng.randi_range(1, 3):
					r.vary(Color([0.50, 0.24, 0.14, 0.60][e], [0.16, 0.30, 0.36, 0.52][e], [0.12, 0.44, 0.24, 0.30][e]), 0.25)
					r.bx(Vector3(r.rng.randf_range(-0.55, 0.55), 0.765, r.rng.randf_range(-0.16, 0.14)), Vector3(0.19, 0.028 + 0.01 * e, 0.26), "plastic", r.rng.randf_range(-30, 30))
				r.tint(0.80, 0.77, 0.66)
				r.bx(Vector3(r.rng.randf_range(-0.5, 0.5), 0.753, r.rng.randf_range(-0.1, 0.1)), Vector3(0.21, 0.002, 0.28), "cloth", r.rng.randf_range(-20, 20))
			r.pop()


static func _stacked(r: PlaceMesh, o: Dictionary) -> void:  # n tables on top of each other, chairs on them
	for i in int(o.get("n", 3)):
		r.push(Vector3(r.rng.randf_range(-0.05, 0.05), i * 0.36, r.rng.randf_range(-0.04, 0.04)), r.rng.randf_range(-5, 5))
		table(r)
		r.pop()
	r.solid(Vector3(0, 0.6, 0), Vector3(1.4, 1.2 + 0.1 * int(o.get("n", 3)), 0.62))
	for i in 3:
		r.push(Vector3(1.1, i * 0.13, 0), r.rng.randf_range(-4, 4))
		r.c3(BLUE, 0.1)
		r.soft(Vector3(0, 0.45, 0), Vector3(0.44, 0.035, 0.42), 0.014, "plastic")
		r.soft(Vector3(0, 0.70, 0.215), Vector3(0.42, 0.30, 0.03), 0.012, "plastic", 0, 9)
		r.pop()


static func _pcs(r: PlaceMesh, o: Dictionary) -> void:  # n places at a wall table
	var n := int(o.get("n", 4))
	for i in n:
		r.push(Vector3((i - (n - 1) * 0.5) * 1.25, 0, -0.36))
		table(r, 1.24, 0.7)
		r.solid(Vector3(0, 0.37, 0), Vector3(1.22, 0.74, 0.66))
		if r.rng.randf() < 0.85:
			Kitchen.monitor(r, Vector3(0, 0.755, 0.06), bool(o.get("crt", false)))
		r.tint(0.10)
		r.box(Vector3(0.36, 0.02, -0.12), Vector3(0.54, 0.44, 0.28), "plastic")
		if r.rng.randf() < 0.8:
			seat(r, Vector3(r.rng.randf_range(-0.15, 0.15), 0, -0.62), 180.0 + r.rng.randf_range(-30, 30), o.get("color", BLUE), r.rng.randf() < 0.12)
		r.pop()


static func books(r: PlaceMesh, w: float, y: float, z: float, full: float) -> void:  # a row of backs along x from -w/2, they lean where one is missing
	var x := -w * 0.5 + 0.01
	while x < w * 0.5 - 0.05:
		if r.rng.randf() > full:
			x += r.rng.randf_range(0.06, 0.35)
			continue
		for i in r.rng.randi_range(4, 12):
			var t := r.rng.randf_range(0.018, 0.048); var h := r.rng.randf_range(0.19, 0.29)
			if x + t > w * 0.5 - 0.01:
				return
			r.vary([Color(0.36, 0.10, 0.08), Color(0.10, 0.18, 0.32), Color(0.12, 0.26, 0.18), Color(0.52, 0.44, 0.30), Color(0.20, 0.19, 0.20), Color(0.50, 0.30, 0.10), Color(0.62, 0.60, 0.54)][r.rng.randi() % 7], 0.25)
			r.box(Vector3(x, y, z - 0.09), Vector3(x + t - 0.002, y + h, z + 0.09), "plastic", false)
			x += t


static func _bookcase(r: PlaceMesh, o: Dictionary) -> void:  # w long, both sides (or "one": the wall side), n shelves
	var w := float(o.get("w", 2.4)); var h := float(o.get("h", 1.9)); var one := bool(o.get("one", false)); var d := 0.16 if one else 0.30; var n := int(o.get("n", 5))
	var c: Array = o.get("color", [0.52, 0.39, 0.25])
	r.push(Vector3(0, 0, -d if one else 0.0))  # "one" stands before its wall, not in it
	r.c3(c, 0.05)
	for x: float in [-w * 0.5, 0.0, w * 0.5]:
		r.box(Vector3(x - 0.015, 0, -d), Vector3(x + 0.015, h, d), "wood")
	r.box(Vector3(-w * 0.5 - 0.03, h, -d - 0.02), Vector3(w * 0.5 + 0.03, h + 0.035, d + (0.0 if one else 0.02)), "wood")
	r.box(Vector3(-w * 0.5, 0.0, -d + 0.03), Vector3(w * 0.5, 0.09, d - 0.03), "wood")
	if not one:
		r.box(Vector3(-w * 0.5, 0.09, -0.01), Vector3(w * 0.5, h, 0.01), "wood")
	for i in n:
		var y := 0.10 + (h - 0.12) * i / n
		r.c3(c, 0.05)
		r.box(Vector3(-w * 0.5, y - 0.02, -d), Vector3(w * 0.5, y, d), "wood")
		for z: float in ([0.0] if one else [-0.16, 0.16]):
			for e: float in [-0.25, 0.25]:
				r.push(Vector3(w * e, 0, 0))
				books(r, w * 0.5 - 0.04, y, z, float(o.get("full", 0.7)))
				r.pop()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d * 2.0))
	r.pop()


static func _reading(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.2))
	table(r, w, 1.05, [0.54, 0.40, 0.25])
	r.solid(Vector3(0, 0.37, 0), Vector3(w - 0.1, 0.74, 0.95))
	for s: float in [-1.0, 1.0]:
		for i in int(o.get("n", 2)):
			seat(r, Vector3((i + 0.5 - int(o.get("n", 2)) * 0.5) * 0.9, 0, s * 0.82), 0.0 if s > 0 else 180.0, o.get("color", BLUE))
	for i in 5:
		r.vary(Color(0.42, 0.30, 0.20), 0.4)
		r.bx(Vector3(r.rng.randf_range(-w * 0.4, w * 0.4), 0.77 + 0.03 * (i % 2), r.rng.randf_range(-0.3, 0.3)), Vector3(0.2, 0.03, 0.27), "plastic", r.rng.randf() * 90)


static func _cork(r: PlaceMesh, o: Dictionary) -> void:  # a cork board full of notes on a wall
	var w := float(o.get("w", 1.8)); var h := float(o.get("h", 1.1)); var y := float(o.get("y", 1.55))
	r.c3([0.42, 0.31, 0.20])
	r.box(Vector3(-w * 0.5 - 0.035, y - h * 0.5 - 0.035, -0.03), Vector3(w * 0.5 + 0.035, y + h * 0.5 + 0.035, 0.0), "wood")
	r.c3([0.56, 0.40, 0.25])
	r.box(Vector3(-w * 0.5, y - h * 0.5, -0.034), Vector3(w * 0.5, y + h * 0.5, -0.03), "cloth")
	for i in int(o.get("n", 16)):
		var p := Vector3(r.rng.randf_range(-w * 0.44, w * 0.44), y + r.rng.randf_range(-h * 0.40, h * 0.40), -0.038 - 0.0006 * i)
		r.vary([Color(0.82, 0.79, 0.68), Color(0.80, 0.72, 0.36), Color(0.56, 0.70, 0.72), Color(0.80, 0.56, 0.50)][r.rng.randi() % 4], 0.08)
		var s := Vector3(r.rng.randf_range(0.10, 0.21), r.rng.randf_range(0.10, 0.28), 0.0012)
		r.bx(p, s, "plastic", 0, 0, r.rng.randf_range(-9, 9))
		r.tint(0.22)
		for k in 3:
			r.bx(p + Vector3(0, s.y * (0.25 - 0.2 * k), -0.0014), Vector3(s.x * 0.7, 0.005, 0.0004), "paint")
		r.c3([0.62, 0.12, 0.10])
		r.bx(p + Vector3(0, s.y * 0.42, -0.004), Vector3(0.016, 0.016, 0.01), "plastic")


# Loose cables across a floor through the points "pts" [[x, z], ...]; n strands.
static func _cables(r: PlaceMesh, o: Dictionary) -> void:
	for k in int(o.get("n", 3)):
		r.vary([Color(0.05, 0.05, 0.055), Color(0.52, 0.22, 0.05), Color(0.08, 0.08, 0.085)][k % 3], 0.1)
		var line := PackedVector3Array()
		for i in (o.pts as Array).size() - 1:
			var a := Vector3(o.pts[i][0], 0.018, o.pts[i][1]); var b := Vector3(o.pts[i + 1][0], 0.018, o.pts[i + 1][1])
			var n := maxi(2, int(a.distance_to(b) / 0.7))
			for j in n:
				var side := (b - a).normalized().cross(Vector3.UP)
				line.append(a.lerp(b, float(j) / n) + side * (sin(j * 1.7 + k * 2.1 + i) * 0.16 + (k - 1) * 0.09) + Vector3.UP * 0.012 * (k % 2))
		line.append(Vector3(o.pts[-1][0], 0.02, o.pts[-1][1]))
		r.tube(line, 0.016, "rubber", 6)


# --- shops ----------------------------------------------------------------------------------------------------------

static func strips(r: PlaceMesh, a: float, b: float, z: float, c: Array, y0 := 0.35, y1 := 1.98) -> void:  # a welding curtain of overlapping plastic strips along x, some torn away
	r.tint(0.4)
	r.pipe(Vector3(a, y1 + 0.02, z), Vector3(b, y1 + 0.02, z), 0.014, "steel", 6)
	var n := int((b - a) / 0.19)
	for i in n:
		if r.rng.randf() < 0.14:
			continue
		var s := lerpf(a, b, (i + 0.5) / n); var foot := y0 + (r.rng.randf_range(0.2, 0.9) if r.rng.randf() < 0.12 else 0.0)
		r.c3(c, 0.12)
		var zz := z + 0.012 * (1 if i % 2 == 0 else -1); var sw := r.rng.randf_range(-0.05, 0.05)
		r.face([Vector3(s - 0.11, foot, zz + sw), Vector3(s + 0.11, foot, zz + sw), Vector3(s + 0.11, y1, zz), Vector3(s - 0.11, y1, zz)], "plastic", true)


static func machine_box(r: PlaceMesh, c: Array, on: bool) -> void:  # a welding set on wheels, 0.5 wide, its cables curled over it
	r.c3(c, 0.08)
	r.soft(Vector3(0, 0.46, 0), Vector3(0.44, 0.62, 0.72), 0.03, "paint")
	r.tint(0.08)
	r.box(Vector3(-0.19, 0.48, -0.372), Vector3(0.19, 0.72, -0.36), "plastic")
	for x: float in [-0.11, 0.0, 0.11]:
		r.push(Vector3(x, 0.60, -0.374), 0, 90)
		r.tint(0.6)
		r.turned(Vector3.ZERO, [[0.0, 0.0], [0.026, 0.0], [0.022, 0.02], [0.0, 0.022]], "plastic", 9)
		r.pop()
	r.col = Color(0.9, 0.42, 0.05) if on else Color(0.16, 0.05, 0.04)
	r.bx(Vector3(0.14, 0.69, -0.378), Vector3(0.024, 0.024, 0.008), "lamp" if on else "plastic")
	for z: float in [-0.26, 0.26]:
		for x: float in [-0.21, 0.21]:
			r.push(Vector3(x, 0.08, z), 0, 0, 90)
			r.tint(0.05)
			r.turned(Vector3(0, -0.02, 0), [[0.0, 0.0], [0.08, 0.0], [0.08, 0.04], [0.0, 0.04]], "rubber", 10)
			r.pop()
	r.tint(0.05)
	for k in 3:
		var loop := PackedVector3Array()
		for i in 13:
			var a := TAU * i / 12
			loop.append(Vector3(cos(a) * (0.17 + 0.02 * k), 0.80 + 0.025 * k, sin(a) * (0.22 - 0.02 * k)))
		r.tube(loop, 0.014, "rubber", 5)


# n cubicles side by side at the wall (+z), each 2.1 m wide and 2.1 deep: steel walls, a grate table, a stool, a machine, the arm that sucks the smoke away.
static func _booths(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 6)); var W := 2.1; var D := 2.0
	for i in n + 1:
		var x := (i - n * 0.5) * W
		r.c3([0.30, 0.35, 0.37], 0.05)
		r.box(Vector3(x - 0.02, 0.18, -D), Vector3(x + 0.02, 2.05, -0.02), "paint")
		r.solid(Vector3(x, 1.1, -D * 0.5), Vector3(0.06, 1.9, D))
		for z: float in [-D, -0.05]:
			r.box(Vector3(x - 0.03, 0, z - 0.03), Vector3(x + 0.03, 2.2, z + 0.03), "paint")
	for i in n:
		var broken: bool = float(i) in o.get("broken", []) or i in o.get("broken", [])
		r.push(Vector3((i - (n - 1) * 0.5) * W, 0, 0))
		if not broken:
			strips(r, -W * 0.5 + 0.05, W * 0.5 - (0.05 if r.rng.randf() < 0.5 else 0.7), -D, [[0.50, 0.20, 0.05], [0.10, 0.24, 0.13]][i % 2])
		_weld_table(r, {"small": true})
		r.push(Vector3(0.72, 0, -0.62), 180)
		machine_box(r, [[0.46, 0.12, 0.08], [0.12, 0.22, 0.40], [0.52, 0.40, 0.08]][i % 3], false)
		r.solid(Vector3(0, 0.45, 0), Vector3(0.46, 0.9, 0.74))
		r.pop()
		r.tint(0.46)   # the arm
		r.tube(PackedVector3Array([Vector3(-0.8, 3.1, -0.15), Vector3(-0.8, 2.4, -0.2), Vector3(-0.55, 2.1, -0.45), Vector3(-0.2, 1.75, -0.55)]), 0.075, "steel", 10)
		r.tint(0.32)
		r.push(Vector3(-0.14, 1.70, -0.58), 0, 24, 24)
		r.turned(Vector3(0, -0.14, 0), [[0.20, 0.0], [0.08, 0.16]], "steel", 12, true)
		r.turned(Vector3(0, -0.14, 0), [[0.20, 0.0], [0.08, 0.16]], "steel", 12)
		r.pop()
		r.mark(Vector3(0, 0.004, -1.0), Vector3.UP, 1.6, 1.6, 6, r.rng.randf() * 360)
		r.mark(Vector3(0, 1.5, -0.01), Vector3(0, 0, -1), 1.5, 1.4, 10)
		r.pop()


static func _weld_table(r: PlaceMesh, o: Dictionary) -> void:  # a steel top, slag, a clamp, coupons
	var w := 1.0 if bool(o.get("small", false)) else float(o.get("w", 2.0)); var d := 0.6 if bool(o.get("small", false)) else 1.0; var z := -0.36 if bool(o.get("small", false)) else 0.0
	r.tint(0.30, 0.28, 0.26)
	r.box(Vector3(-w * 0.5, 0.80, z - d * 0.5), Vector3(w * 0.5, 0.86, z + d * 0.5), "rust")
	for x: float in [-w * 0.5 + 0.05, w * 0.5 - 0.05]:
		for q: float in [z - d * 0.5 + 0.05, z + d * 0.5 - 0.05]:
			r.box(Vector3(x - 0.03, 0, q - 0.03), Vector3(x + 0.03, 0.80, q + 0.03), "iron")
	r.solid(Vector3(0, 0.43, z), Vector3(w, 0.86, d))
	for i in int(w * 5):
		r.c3([0.34, 0.32, 0.31], 0.25)
		r.bx(Vector3(r.rng.randf_range(-w * 0.44, w * 0.44), 0.867 + 0.004 * (i % 3), z + r.rng.randf_range(-d * 0.4, d * 0.4)), Vector3(r.rng.randf_range(0.06, 0.2), 0.008, 0.05), "steel", r.rng.randf() * 180)
	r.tint(0.36, 0.22, 0.12)
	r.push(Vector3(w * 0.3, 0.86, z - d * 0.42))
	r.pipe(Vector3(0, -0.12, 0), Vector3(0, 0.12, 0), 0.012, "iron", 6)
	r.box(Vector3(-0.02, 0.10, -0.02), Vector3(0.02, 0.13, 0.12), "iron")
	r.pop()


static func _cart(r: PlaceMesh) -> void:  # two bottles on a trolley, hoses, a torch
	Front.bottle(r, Vector3(-0.14, 0.10, 0), [0.14, 0.34, 0.18], 1.42)
	Front.bottle(r, Vector3(0.14, 0.10, 0), [0.46, 0.13, 0.09], 1.12)
	r.tint(0.30, 0.10, 0.06)
	r.box(Vector3(-0.30, 0.07, -0.16), Vector3(0.30, 0.10, 0.18), "paint")
	for x: float in [-0.28, 0.28]:
		r.pipe(Vector3(x, 0.1, 0.16), Vector3(x, 1.25, 0.24), 0.014, "paint", 6)
		r.push(Vector3(x, 0.12, 0.16), 0, 0, 90)
		r.tint(0.05)
		r.turned(Vector3(0, -0.025, 0), [[0.0, 0.0], [0.12, 0.0], [0.12, 0.05], [0.0, 0.05]], "rubber", 12)
		r.pop()
	for k in 2:
		r.c3([[0.10, 0.30, 0.14], [0.44, 0.08, 0.06]][k], 0.05)
		r.tube(PackedVector3Array([Vector3(-0.14 + 0.28 * k, 1.4 - 0.25 * k, -0.06), Vector3(-0.2 + 0.3 * k, 0.9, -0.2), Vector3(0.1 + 0.1 * k, 0.25, -0.3), Vector3(0.45, 0.05, -0.34 - 0.05 * k), Vector3(0.75, 0.04, -0.1)]), 0.011, "rubber", 5)
	r.solid(Vector3(0, 0.75, 0), Vector3(0.6, 1.5, 0.36))


static func _plasma(r: PlaceMesh) -> void:  # a cutting table 3.2 x 1.8, its bridge stopped halfway through a letter
	r.c3([0.20, 0.28, 0.34])
	r.box(Vector3(-1.6, 0.0, -0.9), Vector3(1.6, 0.72, -0.84), "paint"); r.box(Vector3(-1.6, 0.0, 0.84), Vector3(1.6, 0.72, 0.9), "paint")
	r.box(Vector3(-1.6, 0.0, -0.9), Vector3(-1.54, 0.72, 0.9), "paint"); r.box(Vector3(1.54, 0.0, -0.9), Vector3(1.6, 0.72, 0.9), "paint")
	r.tint(0.05, 0.05, 0.04)
	r.level([-1.54, -0.84, 1.54, 0.84], 0.5, "glass_dark")
	for i in 26:
		r.tint(0.30, 0.19, 0.12)
		r.box(Vector3(-1.5 + i * 0.12, 0.5, -0.84), Vector3(-1.495 + i * 0.12, 0.70 - 0.03 * (i % 3), 0.84), "rust")
	r.c3([0.34, 0.33, 0.33])
	r.bx(Vector3(-0.35, 0.715, 0.05), Vector3(1.9, 0.012, 1.3), "steel", 2)
	r.c3([0.60, 0.46, 0.08])
	r.box(Vector3(0.38, 0.72, -1.0), Vector3(0.62, 0.98, 1.0), "paint")
	for z: float in [-1.0, 1.0]:
		r.box(Vector3(0.34, 0.3, z - 0.06), Vector3(0.66, 0.98, z + 0.06), "paint")
	r.tint(0.12)
	r.box(Vector3(0.24, 0.74, -0.2), Vector3(0.38, 1.12, 0.0), "plastic")
	r.pipe(Vector3(0.30, 0.72, -0.1), Vector3(0.30, 0.78, -0.1), 0.02, "chrome", 7)
	r.solid(Vector3(0, 0.4, 0), Vector3(3.2, 0.8, 1.8))
	r.solid(Vector3(0.5, 0.8, 0), Vector3(0.3, 0.4, 2.0))


# Two rails along x (w long) at the height y, a bridge at "at" (0..1) with its trolley, chain and hook; span = metres between the rails (along z).
static func _crane(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var s := float(o.span) * 0.5; var y := float(o.get("y", 3.5)); var x := lerpf(-w * 0.5, w * 0.5, float(o.get("at", 0.5)))
	for z: float in [-s, s]:
		r.c3([0.50, 0.40, 0.08], 0.06)
		r.box(Vector3(-w * 0.5, y - 0.02, z - 0.09), Vector3(w * 0.5, y + 0.02, z + 0.09), "paint")
		r.box(Vector3(-w * 0.5, y - 0.24, z - 0.012), Vector3(w * 0.5, y, z + 0.012), "paint")
		r.box(Vector3(-w * 0.5, y - 0.26, z - 0.09), Vector3(w * 0.5, y - 0.24, z + 0.09), "paint")
	r.c3([0.50, 0.40, 0.08], 0.06)
	r.box(Vector3(x - 0.13, y + 0.04, -s - 0.2), Vector3(x + 0.13, y + 0.34, s + 0.2), "paint")
	r.tint(0.16)
	for k: float in [-0.3, 0.3]:
		r.box(Vector3(x - 0.17, y + 0.02, s * k - 0.02), Vector3(x + 0.17, y + 0.36, s * k + 0.02), "iron")
	var z0 := s * float(o.get("trolley", 0.2))
	r.c3([0.16, 0.24, 0.34])
	r.soft(Vector3(x, y - 0.12, z0), Vector3(0.36, 0.30, 0.6), 0.05, "paint")
	r.tint(0.26)
	var foot := float(o.get("hook", 2.1))
	for k: float in [-0.035, 0.035]:
		r.pipe(Vector3(x + k, y - 0.25, z0), Vector3(x + k, foot + 0.2, z0), 0.012, "iron", 5)
	r.soft(Vector3(x, foot + 0.12, z0), Vector3(0.16, 0.2, 0.12), 0.03, "iron")
	r.tube(PackedVector3Array([Vector3(x, foot + 0.04, z0), Vector3(x, foot - 0.06, z0), Vector3(x + 0.08, foot - 0.14, z0), Vector3(x + 0.13, foot - 0.05, z0)]), 0.022, "iron", 7)
	r.tint(0.6, 0.42, 0.06)
	r.pipe(Vector3(x + 0.3, y - 0.1, z0 + 0.2), Vector3(x + 0.32, 1.35, z0 + 0.25), 0.008, "rubber", 4)
	r.soft(Vector3(x + 0.32, 1.22, z0 + 0.25), Vector3(0.07, 0.24, 0.06), 0.015, "plastic")


static func _machine(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.28, 0.38, 0.34])
	r.c3(c, 0.06)
	match str(o.get("kind", "drill")):
		"drill":
			r.soft(Vector3(0, 0.05, 0), Vector3(0.6, 0.1, 0.7), 0.02, "paint")
			r.pipe(Vector3(0, 0.1, 0.15), Vector3(0, 1.75, 0.15), 0.06, "chrome", 12)
			r.soft(Vector3(0, 0.95, -0.08), Vector3(0.46, 0.05, 0.46), 0.01, "steel")
			r.c3(c, 0.06)
			r.soft(Vector3(0, 1.68, -0.02), Vector3(0.32, 0.36, 0.72), 0.05, "paint")
			r.tint(0.6)
			r.pipe(Vector3(0, 1.5, -0.2), Vector3(0, 1.22, -0.2), 0.03, "chrome", 8)
			for a in 3:
				r.pipe(Vector3(0.18, 1.6, -0.15), Vector3(0.22, 1.6 + 0.22 * cos(a * 2.1), -0.15 + 0.22 * sin(a * 2.1)), 0.010, "chrome", 5)
			r.solid(Vector3(0, 0.95, 0), Vector3(0.6, 1.9, 0.7))
		"grinder":
			r.pipe(Vector3(0, 0, 0), Vector3(0, 0.95, 0), 0.07, "paint", 10)
			r.soft(Vector3(0, 0.03, 0), Vector3(0.4, 0.06, 0.4), 0.02, "paint")
			r.push(Vector3(0, 1.08, 0), 0, 0, 90)
			r.turned(Vector3(0, -0.14, 0), [[0.0, 0.0], [0.11, 0.0], [0.11, 0.28], [0.0, 0.28]], "paint", 14)
			for s: float in [-0.24, 0.20]:
				r.tint(0.40, 0.38, 0.36)
				r.turned(Vector3(0, s, 0), [[0.0, 0.0], [0.12, 0.0], [0.12, 0.035], [0.0, 0.035]], "stone", 16)
			r.pop()
			r.solid(Vector3(0, 0.6, 0), Vector3(0.5, 1.2, 0.4))
		"press":
			for x: float in [-0.75, 0.75]:
				r.box(Vector3(x - 0.10, 0, -0.35), Vector3(x + 0.10, 2.0, 0.45), "paint")
			r.box(Vector3(-0.85, 1.35, -0.25), Vector3(0.85, 2.05, 0.1), "paint")
			r.box(Vector3(-0.85, 0.0, -0.25), Vector3(0.85, 0.86, 0.1), "paint")
			r.tint(0.45)
			r.box(Vector3(-0.8, 1.16, -0.09), Vector3(0.8, 1.35, -0.05), "steel"); r.box(Vector3(-0.8, 0.86, -0.14), Vector3(0.8, 0.95, 0.0), "steel")
			r.c3([0.30, 0.29, 0.29])
			r.bx(Vector3(0.1, 0.98, -0.3), Vector3(1.0, 0.004, 0.7), "steel", 0, 14)
			r.solid(Vector3(0, 1.0, 0), Vector3(1.75, 2.0, 0.75))
		"saw":
			r.box(Vector3(-0.8, 0, -0.3), Vector3(0.8, 0.7, 0.3), "paint")
			r.push(Vector3(0.1, 0.85, 0), 0, 0, 14)
			r.soft(Vector3(0, 0.24, 0), Vector3(1.5, 0.42, 0.16), 0.05, "paint")
			for x: float in [-0.62, 0.62]:
				r.push(Vector3(x, 0.24, -0.10), 0, 90)
				r.turned(Vector3.ZERO, [[0.0, 0.0], [0.24, 0.0], [0.24, 0.05], [0.0, 0.06]], "paint", 16)
				r.pop()
			r.pop()
			r.tint(0.30, 0.20, 0.14)
			r.box(Vector3(-0.05, 0.72, -0.9), Vector3(0.05, 0.82, 1.1), "rust")
			r.solid(Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 0.6))


static func _chest(r: PlaceMesh, o: Dictionary) -> void:  # a roller cabinet, drawers pulled out
	var c: Array = o.get("color", [0.48, 0.08, 0.06]); var w := float(o.get("w", 0.75)); var y := 0.14
	r.c3(c, 0.05)
	r.box(Vector3(-w * 0.5, 0.12, -0.22), Vector3(w * 0.5, 1.12, 0.24), "paint")
	for i in 6:
		var h: float = [0.22, 0.18, 0.15, 0.13, 0.12, 0.10][i]
		var out := r.rng.randf_range(0.1, 0.3) if r.rng.randf() < float(o.get("open", 0.3)) else 0.0
		r.c3(c, 0.10)
		r.box(Vector3(-w * 0.5 + 0.02, y, -0.24 - out), Vector3(w * 0.5 - 0.02, y + h - 0.012, -0.20 - out), "paint")
		r.tint(0.6)
		r.box(Vector3(-w * 0.5 + 0.04, y + h - 0.035, -0.255 - out), Vector3(w * 0.5 - 0.04, y + h - 0.018, -0.24 - out), "chrome")
		if out > 0.0:
			r.tint(0.10)
			r.box(Vector3(-w * 0.5 + 0.03, y, -0.22 - out), Vector3(w * 0.5 - 0.03, y + 0.02, -0.2), "paint")
		y += h
	r.tint(0.05)
	for x: float in [-w * 0.4, w * 0.4]:
		r.box(Vector3(x - 0.03, 0, -0.15), Vector3(x + 0.03, 0.12, 0.15), "rubber")
	for i in 4:
		r.c3([0.55, 0.55, 0.56], 0.1)
		r.bx(Vector3(r.rng.randf_range(-w * 0.35, w * 0.35), 1.13, r.rng.randf_range(-0.15, 0.15)), Vector3(0.2, 0.014, 0.022), "chrome", r.rng.randf() * 180)
	r.solid(Vector3(0, 0.56, 0), Vector3(w, 1.12, 0.48))


static func _engine_welder(r: PlaceMesh) -> void:  # the diesel set on a trailer that feeds every booth, 2.6 m long (x)
	r.c3([0.52, 0.22, 0.05], 0.03)
	r.soft(Vector3(0.1, 0.92, 0), Vector3(1.9, 0.86, 0.92), 0.05, "paint")
	r.tint(0.10)
	for i in 9:
		r.box(Vector3(-0.5 + i * 0.10, 0.72, -0.468), Vector3(-0.44 + i * 0.10, 1.18, -0.46), "paint")
	r.box(Vector3(0.55, 0.70, -0.47), Vector3(1.0, 1.22, -0.46), "plastic")
	r.col = Color(1.0, 0.45, 0.08)
	r.bx(Vector3(0.64, 1.14, -0.475), Vector3(0.04, 0.04, 0.01), "lamp")
	r.c3([0.18, 0.17, 0.17])
	r.box(Vector3(-1.35, 0.42, -0.40), Vector3(1.1, 0.50, 0.40), "iron")
	r.pipe(Vector3(-1.3, 0.46, 0), Vector3(-2.0, 0.40, 0), 0.04, "iron", 7)
	for s: float in [-0.5, 0.5]:
		r.push(Vector3(0.1, 0.30, s), 0, 90)
		r.tint(0.05)
		r.turned(Vector3(0, -0.09, 0), [[0.0, 0.02], [0.18, 0.02], [0.30, 0.0], [0.30, 0.18], [0.18, 0.16], [0.0, 0.16]], "rubber", 18)
		r.pop()
	r.tint(0.30, 0.22, 0.17)
	r.pipe(Vector3(-0.6, 1.3, 0.2), Vector3(-0.6, 1.75, 0.2), 0.045, "rust", 9)
	r.solid(Vector3(0.1, 0.7, 0), Vector3(2.0, 1.4, 1.1))


static func _engine(r: PlaceMesh, o: Dictionary) -> void:  # a six-cylinder diesel on a stand, half taken apart
	var c: Array = o.get("color", [0.50, 0.38, 0.06])
	r.tint(0.40, 0.10, 0.07)
	for x: float in [-0.55, 0.55]:
		r.box(Vector3(x - 0.04, 0, -0.4), Vector3(x + 0.04, 0.10, 0.4), "paint")
		r.box(Vector3(x - 0.04, 0.1, -0.05), Vector3(x + 0.04, 0.62, 0.05), "paint")
	r.c3(c, 0.05)
	r.soft(Vector3(0, 0.92, 0), Vector3(1.25, 0.56, 0.46), 0.03, "paint")
	r.soft(Vector3(0, 0.58, 0), Vector3(1.0, 0.20, 0.34), 0.05, "paint")
	for i in 6:
		var x := -0.5 + i * 0.2
		r.c3(c, 0.12)
		r.soft(Vector3(x, 1.26, -0.02), Vector3(0.17, 0.12, 0.28), 0.02, "paint")
		r.tint(0.5)
		r.pipe(Vector3(x, 1.24, -0.16), Vector3(x, 1.05, -0.30), 0.012, "chrome", 5)
		r.tint(0.30, 0.20, 0.15)
		r.pipe(Vector3(x, 1.08, 0.20), Vector3(x, 1.02, 0.34), 0.035, "rust", 7)
	r.pipe(Vector3(-0.55, 1.02, 0.34), Vector3(0.55, 1.02, 0.34), 0.05, "rust", 9)
	r.push(Vector3(-0.68, 0.9, 0), 0, 0, 90)
	r.tint(0.24)
	r.turned(Vector3(0, 0, 0), [[0.0, 0.0], [0.25, 0.0], [0.25, 0.05], [0.0, 0.07]], "iron", 20)
	r.pop()
	r.push(Vector3(0.66, 0.95, 0), 0, 0, 90)
	for q: Array in [[0.18, 0.0, 0.0], [0.10, -0.03, 0.24], [0.08, -0.03, -0.2]]:
		r.tint(0.2)
		r.turned(Vector3(q[2], q[1] - 0.06, 0), [[0.0, 0.0], [q[0], 0.0], [q[0], 0.04], [0.0, 0.05]], "iron", 16)
	r.pop()
	r.solid(Vector3(0, 0.7, 0), Vector3(1.35, 1.35, 0.7))
	r.mark(Vector3(0.1, 0.004, -0.1), Vector3.UP, 1.9, 1.9, 14, r.rng.randf() * 360)


static func _lift(r: PlaceMesh, o: Dictionary) -> void:  # two posts and their arms (up = height of the arms)
	var up := float(o.get("up", 0.18))
	for s: float in [-1.0, 1.0]:
		r.c3(o.get("color", [0.14, 0.24, 0.44]), 0.05)
		r.box(Vector3(s * 1.55 - 0.16, 0, -0.18), Vector3(s * 1.55 + 0.16, 3.1, 0.18), "paint")
		r.box(Vector3(s * 1.55 - 0.3, 0, -0.35), Vector3(s * 1.55 + 0.3, 0.03, 0.35), "steel")
		r.solid(Vector3(s * 1.55, 1.55, 0), Vector3(0.34, 3.1, 0.4))
		for a: float in [-1.0, 1.0]:
			r.c3([0.52, 0.40, 0.07], 0.06)
			r.bx(Vector3(s * 1.05, up, a * 0.55), Vector3(1.15, 0.09, 0.12), "paint", s * a * 48)
	r.c3([0.14, 0.24, 0.44])
	r.box(Vector3(-1.7, 3.05, -0.08), Vector3(1.7, 3.2, 0.08), "paint")


static func _tyres(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 5)):
		for j in 2:
			if r.rng.randf() < 0.15:
				continue
			r.push(Vector3(i * 0.27, 0.36 + j * 0.78, 0), 0, 0, 90)
			r.tint(0.05)
			r.turned(Vector3(0, -0.10, 0), [[0.20, 0.02], [0.33, 0.0], [0.35, 0.05], [0.35, 0.17], [0.33, 0.22], [0.20, 0.20], [0.20, 0.02]], "rubber", 18)
			r.pop()
	for y: float in [0.12, 0.90]:
		for z: float in [-0.2, 0.2]:
			r.tint(0.4)
			r.pipe(Vector3(-0.25, y, z), Vector3(int(o.get("n", 5)) * 0.27, y, z), 0.02, "steel", 6)
	r.solid(Vector3(int(o.get("n", 5)) * 0.135 - 0.13, 0.8, 0), Vector3(int(o.get("n", 5)) * 0.27, 1.6, 0.6))


# --- electrics ------------------------------------------------------------------------------------------------------

# A practice wall w wide: a plywood board, breakers, meters, conduit; some boxes burst, their wires out.
static func _trainer(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4))
	r.c3([0.58, 0.44, 0.27], 0.08)
	r.box(Vector3(-w * 0.5, 0.5, -0.05), Vector3(w * 0.5, 2.3, -0.01), "plank")
	var n := int(w / 0.62)
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / n
		r.tint(0.45)
		r.pipe(Vector3(x, 2.3, -0.08), Vector3(x, 1.7, -0.08), 0.013, "steel", 7)
		r.pipe(Vector3(x, 1.25, -0.08), Vector3(x, 0.8, -0.08), 0.013, "steel", 7)
		r.c3([0.44, 0.45, 0.45], 0.1)
		r.box(Vector3(x - 0.17, 1.22, -0.17), Vector3(x + 0.17, 1.72, -0.05), "paint")
		var burst := r.rng.randf() < 0.4
		if burst:
			r.tint(0.05)
			r.box(Vector3(x - 0.14, 1.26, -0.173), Vector3(x + 0.14, 1.68, -0.17), "paint")
			for k in 6:
				r.vary([Color(0.6, 0.08, 0.06), Color(0.08, 0.08, 0.08), Color(0.10, 0.34, 0.16), Color(0.75, 0.72, 0.65)][k % 4], 0.1)
				r.tube(PackedVector3Array([Vector3(x - 0.1 + k * 0.04, 1.6, -0.16), Vector3(x - 0.12 + k * 0.05, 1.42, -0.26 - 0.02 * k), Vector3(x - 0.16 + k * 0.06, 1.15 - 0.05 * (k % 3), -0.22 - 0.03 * k)]), 0.0045, "rubber", 4)
		else:
			for k in 6:
				r.tint(0.08)
				r.bx(Vector3(x + (0.05 if k % 2 == 0 else -0.05), 1.62 - (k / 2) * 0.10, -0.178), Vector3(0.07, 0.035, 0.02), "plastic")
		r.c3([0.30, 0.31, 0.30])
		r.box(Vector3(x - 0.06, 0.66, -0.12), Vector3(x + 0.06, 0.82, -0.05), "steel")
	r.solid(Vector3(0, 1.4, -0.08), Vector3(w, 1.8, 0.2))


# --- nursing --------------------------------------------------------------------------------------------------------

# A practice dummy: pale plastic, seams at the joints, painted-on hair. pose lie (on a bed 0.62 high, head at +z), sit (chair, looks to -z), floor.
static func _manikin(r: PlaceMesh, o: Dictionary) -> void:
	var skin: Array = o.get("skin", [0.70, 0.54, 0.44])
	var pose := str(o.get("pose", "lie"))
	var limb := func(a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		var ax := (b - a).normalized(); var L := a.distance_to(b)
		var keep := r.frame
		var side := ax.cross(Vector3.RIGHT if absf(ax.x) < 0.8 else Vector3.BACK).normalized()
		r.frame = keep * Transform3D(Basis(side, ax, side.cross(ax)), a)
		r.turned(Vector3.ZERO, [[0.0, -ra * 0.5], [ra, 0.0], [ra * 1.04, L * 0.3], [rb, L], [0.0, L + rb * 0.5]], "plastic", 10)
		r.tint(0.16, 0.12, 0.10)
		r.turned(Vector3(0, L * 0.985, 0), [[rb * 1.03, 0.0], [rb * 1.03, 0.008]], "plastic", 10)
		r.frame = keep
		r.c3(skin, 0.03)
	r.push(Vector3(0, 0.66 if pose == "lie" else (0.47 if pose == "sit" else 0.08), 0))
	r.c3(skin, 0.03)
	var hip := Vector3(0, 0.04, -0.12); var up := Vector3(0, 0, 1)
	if pose == "sit":
		hip = Vector3(0, 0.06, 0.05); up = Vector3(0, 1, 0.12).normalized()
	var chest := hip + up * 0.42
	r.push(Vector3.ZERO)
	var f := r.frame
	var fwd := up.cross(Vector3.RIGHT)
	r.frame = f * Transform3D(Basis(Vector3.RIGHT, up, fwd * -1.0 if fwd.dot(Vector3.UP) > 0 and pose != "sit" else fwd), hip)
	r.soft(Vector3(0, 0.02, 0), Vector3(0.32, 0.22, 0.19), 0.07, "plastic")
	r.soft(Vector3(0, 0.33, 0), Vector3(0.40, 0.44, 0.21), 0.08, "plastic")
	r.tint(0.16, 0.12, 0.10)
	r.box(Vector3(-0.17, 0.135, -0.101), Vector3(0.17, 0.141, 0.101), "plastic", false)
	r.frame = f
	r.pop()
	r.c3(skin, 0.03)
	limb.call(chest + up * 0.10, chest + up * 0.22, 0.055, 0.05)
	var head := chest + up * 0.33
	r.soft(head, Vector3(0.155, 0.21 if pose != "sit" else 0.23, 0.23 if pose != "sit" else 0.20), 0.065, "plastic")
	r.c3([0.20, 0.13, 0.09])
	r.soft(head + up * 0.045 + (Vector3(0, 0, 0.03) if pose == "sit" else Vector3(0, -0.035, 0)), Vector3(0.165, 0.19, 0.17), 0.06, "plastic")
	r.c3(skin, 0.03)
	for s: float in [-1.0, 1.0]:
		if pose == "sit":
			var knee := Vector3(s * 0.12, 0.05, -0.42)
			limb.call(hip + Vector3(s * 0.10, 0, 0), knee, 0.075, 0.055); limb.call(knee, knee + Vector3(0, -0.44, 0.02), 0.052, 0.036)
			limb.call(chest + Vector3(s * 0.23, 0.06, 0), hip + Vector3(s * 0.27, 0.16, -0.10), 0.045, 0.036); limb.call(hip + Vector3(s * 0.27, 0.16, -0.10), hip + Vector3(s * 0.16, 0.06, -0.34), 0.034, 0.026)
		else:
			var sp := s * r.rng.randf_range(0.10, 0.16)
			limb.call(hip + Vector3(s * 0.10, 0, 0), hip + Vector3(sp, 0.02, -0.42), 0.075, 0.055); limb.call(hip + Vector3(sp, 0.02, -0.42), hip + Vector3(sp * 1.1, 0.0, -0.84), 0.052, 0.036)
			var out := r.rng.randf_range(0.24, 0.36)
			limb.call(chest + Vector3(s * 0.22, 0.01, 0.04), chest + Vector3(s * (out + 0.02), 0.0, -0.22), 0.045, 0.036)
			if r.rng.randf() < 0.75:
				limb.call(chest + Vector3(s * (out + 0.02), 0.0, -0.22), chest + Vector3(s * out, 0.03, -0.48), 0.034, 0.026)
	r.pop()


# --- chemistry ------------------------------------------------------------------------------------------------------

static func _pool(r: PlaceMesh, o: Dictionary) -> void:  # something spilled that has not dried: rad across, two tones
	var R := float(o.get("rad", 1.1)); var c: Array = o.get("color", [0.34, 0.44, 0.06])
	var ph := r.rng.randf() * TAU
	for k in 2:
		var pts: Array = []
		for i in 22:
			var a := -TAU * i / 22
			var q := R * (1.0 - 0.34 * k) * (1.0 + 0.16 * sin(a * 3.0 + ph) + 0.10 * sin(a * 5.0 - ph * 2.0))
			pts.append(Vector3(cos(a) * q, 0.004 + 0.002 * k, sin(a) * q))
		r.c3([c[0] * (0.7 + 0.5 * k), c[1] * (0.7 + 0.5 * k), c[2]], 0.05)
		r.face(pts, "vinyl")


static func _chem_shelf(r: PlaceMesh, o: Dictionary) -> void:  # w wide steel shelf at a wall, brown and clear bottles, some down
	var w := float(o.get("w", 2.0))
	r.tint(0.5)
	for x: float in [-w * 0.5, w * 0.5]:
		r.box(Vector3(x - 0.02, 0, -0.38), Vector3(x + 0.02, 1.95, -0.02), "steel")
	for i in 4:
		var y := 0.3 + i * 0.5
		r.tint(0.52)
		r.box(Vector3(-w * 0.5, y - 0.02, -0.38), Vector3(w * 0.5, y, -0.02), "steel")
		var x := -w * 0.5 + 0.08
		while x < w * 0.5 - 0.1:
			if r.rng.randf() < float(o.get("full", 0.6)):
				var h := r.rng.randf_range(0.12, 0.27); var q := r.rng.randf_range(0.032, 0.055)
				r.vary([Color(0.28, 0.12, 0.04), Color(0.62, 0.64, 0.60), Color(0.12, 0.22, 0.40), Color(0.66, 0.62, 0.50)][r.rng.randi() % 4], 0.12)
				r.turned(Vector3(x, y, -0.2 + r.rng.randf_range(-0.08, 0.08)), [[0.0, 0.0], [q, 0.0], [q, h * 0.7], [q * 0.4, h * 0.85], [q * 0.4, h], [0.0, h]], "vinyl", 9)
			x += 0.13
	r.solid(Vector3(0, 1.0, -0.2), Vector3(w, 1.95, 0.4))


# --- the held wing's own things -------------------------------------------------------------------------------------

static func _long_table(r: PlaceMesh, o: Dictionary) -> void:  # tables pushed together, w long, n chairs a side
	var w := float(o.get("w", 5.6)); var k := maxi(1, roundi(w / 1.5))
	for i in k:
		r.push(Vector3((i - (k - 1) * 0.5) * w / k, 0, 0), r.rng.randf_range(-1, 1))
		table(r, w / k - 0.02, 0.8)
		r.pop()
	r.solid(Vector3(0, 0.37, 0), Vector3(w, 0.74, 0.76))
	var n := int(o.get("n", 5))
	for s: float in [-1.0, 1.0]:
		for i in n:
			if r.rng.randf() < 0.9:
				seat(r, Vector3((i - (n - 1) * 0.5) * w / n + r.rng.randf_range(-0.08, 0.08), 0, s * (0.68 + r.rng.randf_range(0.0, 0.14))), (0.0 if s > 0 else 180.0) + r.rng.randf_range(-10, 10), BLUE)


static func _supper(r: PlaceMesh) -> void:  # bowls, spoons, mugs, a pot in the middle of a long table (0.75 high)
	for i in 9:
		var p := Vector3(-2.5 + (i / 2) * 1.15 + r.rng.randf_range(-0.1, 0.1), 0.752, 0.24 if i % 2 == 0 else -0.24)
		r.vary(Color(0.70, 0.67, 0.58), 0.12)
		r.turned(p, [[0.04, 0.0], [0.075, 0.05], [0.07, 0.05], [0.03, 0.012], [0.0, 0.012]], "plastic", 12)
		r.vary([Color(0.48, 0.14, 0.10), Color(0.14, 0.26, 0.40), Color(0.60, 0.56, 0.46)][i % 3], 0.1)
		r.turned(p + Vector3(0.15, 0, r.rng.randf_range(-0.05, 0.08)), [[0.0, 0.0], [0.036, 0.0], [0.038, 0.085], [0.032, 0.085], [0.030, 0.01], [0.0, 0.01]], "plastic", 9)
	r.push(Vector3(r.rng.randf_range(-1.0, 1.0), 0.75, 0))
	pot(r, 0.16, 0.2)
	r.pop()


static func pot(r: PlaceMesh, q: float, h: float) -> void:
	r.tint(0.62)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [q, 0.0], [q, h], [q + 0.012, h + 0.008], [q - 0.01, h], [q - 0.01, h * 0.75], [0.0, h * 0.75]], "steel", 16)
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * q, h * 0.8, -0.05), Vector3(s * (q + 0.045), h * 0.82, -0.03), Vector3(s * (q + 0.045), h * 0.82, 0.03), Vector3(s * q, h * 0.8, 0.05)]), 0.008, "chrome", 5)


static func _pots(r: PlaceMesh) -> void:  # on a counter 0.92 high
	for q: Array in [[-1.0, 0.18, 0.30], [-0.5, 0.14, 0.18], [0.75, 0.2, 0.34], [1.2, 0.12, 0.14]]:
		r.push(Vector3(q[0], 0.925, r.rng.randf_range(-0.1, 0.1)))
		pot(r, q[1], q[2])
		r.pop()
	for i in 14:
		r.vary(Color(0.48, 0.34, 0.16) if i % 3 else Color(0.62, 0.30, 0.10), 0.2)
		r.soft(Vector3(r.rng.randf_range(-0.2, 0.5), 0.955, r.rng.randf_range(-0.2, 0.2)), Vector3(0.09, 0.065, 0.065), 0.028, "cloth", r.rng.randf() * 180)


static func _clock(r: PlaceMesh, o: Dictionary) -> void:  # a round school clock stopped at twelve past three
	r.push(Vector3(0, float(o.get("y", 2.3)), -0.02), 0, -90)
	r.tint(0.10)
	r.turned(Vector3(0, -0.02, 0), [[0.0, 0.0], [0.19, 0.0], [0.20, 0.03], [0.18, 0.045], [0.17, 0.03]], "plastic", 24)
	r.tint(0.86, 0.84, 0.76)
	r.turned(Vector3(0, 0.0, 0), [[0.172, 0.006], [0.0, 0.006]], "plastic", 24)
	r.pop()
	var c := Vector3(0, float(o.get("y", 2.3)), -0.032)
	r.tint(0.05)
	for i in 12:
		var a := TAU * i / 12
		r.bx(c + Vector3(sin(a) * 0.145, cos(a) * 0.145, 0), Vector3(0.010, 0.026, 0.002), "paint", 0, 0, -rad_to_deg(a))
	for q: Array in [[96.0, 0.085, 0.012], [72.0, 0.13, 0.008]]:  # clockwise as you look at it
		var a := deg_to_rad(float(q[0]))
		r.bx(c + Vector3(-sin(a) * float(q[1]) * 0.5, cos(a) * float(q[1]) * 0.5, -0.003), Vector3(q[2], q[1], 0.002), "paint", 0, 0, float(q[0]))


static func _frame(r: PlaceMesh, c: Vector3, w: float, h: float) -> void:
	r.c3([0.22, 0.13, 0.08])
	r.box(c + Vector3(-w * 0.5, -h * 0.5, -0.025), c + Vector3(w * 0.5, h * 0.5, 0), "wood")
	r.tint(0.80, 0.76, 0.64)
	r.box(c + Vector3(-w * 0.5 + 0.03, -h * 0.5 + 0.03, -0.028), c + Vector3(w * 0.5 - 0.03, h * 0.5 - 0.03, -0.024), "plastic")
	r.tint(0.18)
	for i in 4:
		r.bx(c + Vector3(0, h * (0.22 - 0.13 * i), -0.0295), Vector3(w * [0.5, 0.34, 0.6, 0.3][i], 0.008 if i else 0.018, 0.0006), "paint")
	r.c3([0.62, 0.46, 0.14])
	r.bx(c + Vector3(w * 0.3, -h * 0.28, -0.0295), Vector3(0.035, 0.035, 0.001), "plastic")


static func _desk(r: PlaceMesh, o: Dictionary) -> void:  # a pedestal desk; whoever sits at it looks to +z ("big" = the dean's)
	var w := 1.9 if bool(o.get("big", false)) else 1.5; var d := 0.85 if bool(o.get("big", false)) else 0.72
	var c: Array = [0.38, 0.23, 0.13] if bool(o.get("big", false)) else [0.60, 0.47, 0.32]
	r.c3(c, 0.03)
	r.soft(Vector3(0, 0.75, 0), Vector3(w, 0.045, d), 0.01, "wood")
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(minf(s * w * 0.48, s * (w * 0.48 - 0.42)), 0.04, -d * 0.44), Vector3(maxf(s * w * 0.48, s * (w * 0.48 - 0.42)), 0.73, d * 0.44), "wood")
		for i in 3:
			r.tint(0.7, 0.62, 0.4)
			r.bx(Vector3(s * (w * 0.48 - 0.21), 0.18 + i * 0.22, -d * 0.44 - 0.01), Vector3(0.12, 0.014, 0.014), "chrome")
	r.c3(c, 0.03)
	r.box(Vector3(-w * 0.44, 0.25, d * 0.40), Vector3(w * 0.44, 0.72, d * 0.43), "wood")
	r.solid(Vector3(0, 0.38, 0), Vector3(w, 0.76, d))
	Kitchen.chair(r, Vector3(0.05, 0, -d * 0.5 - 0.35), 180.0 + r.rng.randf_range(-15, 15), Color(0.20, 0.10, 0.07) if bool(o.get("big", false)) else Color(0.14, 0.14, 0.15))
	for i in 3:
		r.push(Vector3(w * (-0.32 + 0.09 * i), 0.775, d * 0.12), 90)
		books(r, 0.3, 0.0, 0.0, 0.9)
		r.pop()
	for i in 5:
		r.tint(0.80, 0.77, 0.66)
		r.bx(Vector3(r.rng.randf_range(-0.1, w * 0.4), 0.776 + 0.002 * i, r.rng.randf_range(-0.2, 0.15)), Vector3(0.21, 0.002, 0.29), "cloth", r.rng.randf_range(-25, 25))
	r.c3([0.12, 0.26, 0.17])   # a desk lamp
	r.pipe(Vector3(w * 0.36, 0.77, 0.1), Vector3(w * 0.36, 1.10, 0.1), 0.010, "chrome", 6)
	r.push(Vector3(w * 0.36, 1.10, 0.0), 0, -12)
	r.turned(Vector3(0, -0.06, 0), [[0.11, 0.0], [0.05, 0.08], [0.0, 0.09]], "paint", 14)
	r.plain()
	r.turned(Vector3(0, -0.055, 0), [[0.0, 0.0], [0.05, 0.0], [0.03, 0.03]], "lamp", 10)
	r.pop()


static func _easel(r: PlaceMesh, o: Dictionary) -> void:
	r.c3([0.52, 0.38, 0.22], 0.08)
	r.pipe(Vector3(-0.32, 0, 0), Vector3(-0.05, 1.75, 0.22), 0.018, "wood", 5); r.pipe(Vector3(0.32, 0, 0), Vector3(0.05, 1.75, 0.22), 0.018, "wood", 5); r.pipe(Vector3(0, 0, 0.75), Vector3(0, 1.6, 0.22), 0.018, "wood", 5)
	r.bx(Vector3(0, 0.80, 0.07), Vector3(0.7, 0.03, 0.08), "wood")
	r.push(Vector3(0, 1.22, 0.085), 0, -7)
	r.tint(0.80, 0.77, 0.68)
	r.box(Vector3(-0.32, -0.40, 0), Vector3(0.32, 0.40, 0.025), "cloth")
	r.art(Vector3(0, 0, -0.004), Vector3(0, 0, -1), 0.5, int(o.get("cell", 0)) % 8)
	r.pop()
	r.solid(Vector3(0, 0.8, 0.25), Vector3(0.7, 1.6, 0.8))


# The ceiling and what lay on it came down over w x d: bent joists, deck, wet tiles, one end still up.
static func _roof_fall(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w) * 0.5; var d := float(o.d) * 0.5
	for i in 5:
		r.tint(0.42, 0.40, 0.37)
		var x := lerpf(-w, w, (i + 0.5) / 5) + r.rng.randf_range(-0.2, 0.2); var a := Vector3(x, 3.1 - 0.1 * i, -d); var b := Vector3(x + r.rng.randf_range(-0.6, 0.6), 0.12, d * r.rng.randf_range(0.2, 0.8))
		var n := (b - a).normalized().cross(Vector3.RIGHT).normalized() * 0.32
		r.pipe(a, b, 0.03, "iron", 5); r.pipe(a + n, b + n, 0.03, "iron", 5)
		for k in 8:
			r.pipe(a.lerp(b, k / 8.0) + (n if k % 2 else Vector3.ZERO), a.lerp(b, (k + 1) / 8.0) + (Vector3.ZERO if k % 2 else n), 0.010, "iron", 4)
	for i in 6:
		r.c3([0.40, 0.38, 0.35], 0.15)
		r.bx(Vector3(r.rng.randf_range(-w * 0.8, w * 0.8), r.rng.randf_range(0.35, 1.3), r.rng.randf_range(-d * 0.4, d * 0.5)), Vector3(1.6, 0.03, 1.1), "corrugated", r.rng.randf_range(-20, 20), r.rng.randf_range(18, 42), r.rng.randf_range(-14, 14))
	for i in 30:
		r.vary(Color(0.66, 0.63, 0.54), 0.2)
		r.bx(Vector3(r.rng.randf_range(-w, w), 0.03 + 0.1 * r.rng.randf(), r.rng.randf_range(-d, d)), Vector3(r.rng.randf_range(0.2, 0.6), 0.02, r.rng.randf_range(0.2, 0.6)), "plaster", r.rng.randf() * 90, r.rng.randf_range(-12, 12), r.rng.randf_range(-12, 12))
	for i in 16:
		r.c3([0.26, 0.25, 0.24], 0.2)
		r.soft(Vector3(r.rng.randf_range(-w * 0.8, w * 0.8), 0.06, r.rng.randf_range(-d * 0.6, d * 0.8)), Vector3(r.rng.randf_range(0.1, 0.35), 0.12, r.rng.randf_range(0.1, 0.3)), 0.03, "stone", r.rng.randf() * 90)
	r.solid(Vector3(0, 0.7, -d * 0.35), Vector3(w * 1.7, 1.4, d * 1.1))
	r.tint(0.62, 0.70, 0.80)   # the sky through the hole
	r.level([-w * 0.8, -d * 0.9, w * 0.8, d * 0.1], 3.19, "tube", [], true)
	r.tint(0.30, 0.28, 0.25)
	for e in 9:
		r.bx(Vector3(r.rng.randf_range(-w * 0.8, w * 0.8), 3.17, [-d * 0.9, d * 0.1][e % 2]), Vector3(1.2, 0.05, r.rng.randf_range(0.2, 0.5)), "plaster", r.rng.randf_range(-8, 8))


static func _seeds(r: PlaceMesh, o: Dictionary) -> void:  # a table of seed trays under a pink lamp on chains
	var w := float(o.get("w", 2.4))
	table(r, w, 0.95, [0.44, 0.33, 0.22])
	r.solid(Vector3(0, 0.37, 0), Vector3(w, 0.74, 0.9))
	for i in int(w / 0.42):
		for z: float in [-0.22, 0.22]:
			var c := Vector3(-w * 0.5 + 0.24 + i * 0.42, 0.75, z)
			r.tint(0.08)
			r.box(c + Vector3(-0.18, 0, -0.18), c + Vector3(0.18, 0.05, 0.18), "plastic")
			for k in 9:
				var p := c + Vector3((k % 3 - 1) * 0.11, 0.05, (k / 3 - 1) * 0.11)
				if r.rng.randf() < 0.2:
					continue
				for l in 4:
					var a := r.rng.randf() * TAU; var s := r.rng.randf_range(0.03, 0.06)
					r.vary(Color(0.26, 0.44, 0.14), 0.25)
					r.face([p, p + Vector3(cos(a), 0.8, sin(a)) * s * 0.7 + Vector3(-sin(a), 0, cos(a)) * s * 0.3, p + Vector3(cos(a), 1.1, sin(a)) * s, p + Vector3(cos(a), 0.8, sin(a)) * s * 0.7 - Vector3(-sin(a), 0, cos(a)) * s * 0.3], "cloth", true)
	r.tint(0.5)
	r.box(Vector3(-w * 0.45, 1.75, -0.18), Vector3(w * 0.45, 1.80, 0.18), "steel")
	r.col = Color(1.0, 0.45, 0.75)
	r.box(Vector3(-w * 0.43, 1.735, -0.14), Vector3(w * 0.43, 1.75, 0.14), "tube")
	for x: float in [-w * 0.4, w * 0.4]:
		r.tint(0.3)
		r.pipe(Vector3(x, 1.8, 0), Vector3(x, 3.1, 0), 0.006, "iron", 4)


static func _shop(r: PlaceMesh, o: Dictionary) -> void:  # the counter of the college store behind its hatch (the customer stands at +z): what is for sale
	var w := float(o.get("w", 2.6))
	r.c3([0.30, 0.36, 0.42])
	r.steel_unit(Vector3.ZERO, Vector3(w, 0.95, 0.6), 4)
	for i in 5:
		r.push(Vector3(-w * 0.42 + i * w * 0.2, 0.96, 0.05), r.rng.randf_range(-15, 15))
		match i:
			0:
				r.c3([0.12, 0.24, 0.14])
				r.soft(Vector3(0, 0.07, 0), Vector3(0.28, 0.14, 0.16), 0.01, "paint")
			1, 3:
				r.tint(0.10)
				r.pipe(Vector3(-0.12, 0.03, 0), Vector3(0.12, 0.03, 0), 0.025, "iron", 10)
				r.tint(0.45)
				r.soft(Vector3(0.0, 0.03, 0.12), Vector3(0.1, 0.05, 0.05), 0.012, "steel")
			2:
				r.tint(0.80, 0.78, 0.70)
				r.soft(Vector3(0, 0.09, 0), Vector3(0.26, 0.18, 0.14), 0.02, "plastic")
				r.c3([0.62, 0.10, 0.08])
				r.bx(Vector3(0, 0.09, -0.072), Vector3(0.09, 0.03, 0.002), "paint"); r.bx(Vector3(0, 0.09, -0.072), Vector3(0.03, 0.09, 0.002), "paint")
				r.bx(Vector3(0, 0.09, 0.072), Vector3(0.09, 0.03, 0.002), "paint"); r.bx(Vector3(0, 0.09, 0.072), Vector3(0.03, 0.09, 0.002), "paint")
			4:
				for k in 6:
					r.vary(Color(0.34, 0.15, 0.05), 0.15)
					r.turned(Vector3((k % 3) * 0.07 - 0.07, 0, (k / 3) * 0.08), [[0.0, 0.0], [0.026, 0.0], [0.026, 0.07], [0.02, 0.075], [0.02, 0.09], [0.0, 0.09]], "plastic", 8)
		r.pop()
	r.word("COLLEGE STORE", "oswald", 0.2, Vector3(0, 0.6, 0.31), 0.0, Color(0.86, 0.84, 0.76), -1.0, 0.004)


static func _bones(r: PlaceMesh) -> void:  # the biology class's skeleton on its stand, in a graduation cap
	r.tint(0.12)
	for i in 5:
		var a := TAU * i / 5
		r.pipe(Vector3(0, 0.08, 0), Vector3(cos(a) * 0.28, 0.04, sin(a) * 0.28), 0.014, "iron", 5)
	r.pipe(Vector3(0, 0.05, 0.05), Vector3(0, 1.45, 0.05), 0.011, "iron", 6)
	var B := [0.74, 0.70, 0.58]
	r.c3(B, 0.04)
	for i in 14:
		r.soft(Vector3(0, 0.92 + i * 0.036, 0.0), Vector3(0.035, 0.026, 0.035), 0.010, "plastic")
	for i in 9:
		var y := 1.12 + i * 0.036; var q := 0.10 + 0.045 * sin(PI * (i + 1) / 10.0)
		for s: float in [-1.0, 1.0]:
			r.tube(PackedVector3Array([Vector3(0, y + 0.02, 0.02), Vector3(s * q, y + 0.01, 0.0), Vector3(s * q * 0.92, y - 0.02, -0.08), Vector3(s * 0.02, y - 0.035, -0.12)]), 0.006, "plastic", 5)
	r.soft(Vector3(0, 0.90, -0.01), Vector3(0.24, 0.10, 0.12), 0.04, "plastic")
	for s: float in [-1.0, 1.0]:
		r.c3(B, 0.04)
		for q: Array in [[Vector3(s * 0.09, 0.88, 0), Vector3(s * 0.10, 0.48, -0.01), 0.013], [Vector3(s * 0.10, 0.47, -0.01), Vector3(s * 0.10, 0.10, 0.01), 0.011], [Vector3(s * 0.16, 1.43, 0), Vector3(s * 0.21, 1.14, 0.0), 0.011], [Vector3(s * 0.21, 1.13, 0.0), Vector3(s * 0.23, 0.90, -0.05), 0.009], [Vector3(s * 0.02, 1.44, -0.03), Vector3(s * 0.17, 1.44, 0), 0.008]]:
			r.pipe(q[0], q[1], q[2], "plastic", 7)
		r.soft(Vector3(s * 0.10, 0.09, -0.06), Vector3(0.05, 0.03, 0.18), 0.01, "plastic")
		r.soft(Vector3(s * 0.235, 0.84, -0.06), Vector3(0.03, 0.12, 0.05), 0.01, "plastic")
	r.soft(Vector3(0, 1.58, -0.01), Vector3(0.135, 0.16, 0.17), 0.055, "plastic")
	r.soft(Vector3(0, 1.485, -0.045), Vector3(0.09, 0.05, 0.08), 0.015, "plastic")
	r.tint(0.04)
	for s: float in [-0.032, 0.032]:
		r.soft(Vector3(s, 1.575, -0.09), Vector3(0.036, 0.036, 0.02), 0.01, "plastic")
	r.c3([0.09, 0.12, 0.22])
	r.soft(Vector3(0, 1.68, 0.0), Vector3(0.17, 0.07, 0.19), 0.02, "cloth"); r.bx(Vector3(0, 1.725, 0), Vector3(0.27, 0.010, 0.27), "cloth", 40, 4)
	r.solid(Vector3(0, 0.85, 0), Vector3(0.45, 1.7, 0.4))


static func _studio(r: PlaceMesh) -> void:  # a lamp with barn doors on a tripod
	r.tint(0.10)
	for i in 3:
		var a := TAU * i / 3
		r.pipe(Vector3(0, 0.9, 0), Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), 0.012, "iron", 5)
	r.pipe(Vector3(0, 0.6, 0), Vector3(0, 1.95, 0), 0.014, "iron", 6)
	r.push(Vector3(0, 2.0, 0), 0, -18)
	r.soft(Vector3.ZERO, Vector3(0.30, 0.24, 0.22), 0.02, "paint")
	r.plain()
	r.box(Vector3(-0.12, -0.09, -0.118), Vector3(0.12, 0.09, -0.112), "tube")
	r.tint(0.08)
	r.bx(Vector3(-0.21, 0, -0.17), Vector3(0.16, 0.22, 0.006), "paint", 50); r.bx(Vector3(0.21, 0, -0.17), Vector3(0.16, 0.22, 0.006), "paint", -50)
	r.pop()
	r.solid(Vector3(0, 1.0, 0), Vector3(0.4, 2.0, 0.4))


static func _booth_study(r: PlaceMesh) -> void:  # a carrel: three felt walls round a small table, looks to -z
	r.c3([0.28, 0.33, 0.38], 0.05)
	r.box(Vector3(-0.75, 0.4, -0.55), Vector3(0.75, 1.45, -0.50), "cloth")
	for s: float in [-0.75, 0.75]:
		r.box(Vector3(s - 0.025, 0.0, -0.55), Vector3(s + 0.025, 1.45, 0.35), "cloth")
		r.solid(Vector3(s, 0.7, -0.1), Vector3(0.06, 1.4, 0.9))
	r.push(Vector3(0, 0, -0.18))
	table(r, 1.42, 0.62)
	Kitchen.monitor(r, Vector3(0, 0.755, -0.06))
	r.pop()
	r.solid(Vector3(0, 0.6, -0.25), Vector3(1.5, 1.2, 0.66))
	seat(r, Vector3(r.rng.randf_range(-0.1, 0.1), 0, 0.5), r.rng.randf_range(-20, 20), BLUE)


static func _line(r: PlaceMesh, o: Dictionary) -> void:  # washing on a line, w long at 2.05 m
	var w := float(o.w)
	r.tint(0.5)
	r.tube(PackedVector3Array([Vector3(-w * 0.5, 2.15, 0), Vector3(0, 2.02, 0), Vector3(w * 0.5, 2.15, 0)]), 0.004, "rubber", 4)
	var x := -w * 0.42
	while x < w * 0.40:
		var c := r.rng.randf_range(0.28, 0.62); var h := r.rng.randf_range(0.45, 0.95)
		r.vary([Color(0.60, 0.58, 0.50), Color(0.20, 0.28, 0.40), Color(0.44, 0.18, 0.14), Color(0.30, 0.36, 0.24)][r.rng.randi() % 4], 0.15)
		var y := 2.04 + 0.1 * absf(x) / w
		var n := 5
		for i in n:
			var a := x + c * i / n; var b := x + c * (i + 1) / n; var za := 0.03 * sin(i * 1.9); var zb := 0.03 * sin((i + 1) * 1.9)
			r.face([Vector3(a, y - h, za), Vector3(b, y - h, zb), Vector3(b, y, 0), Vector3(a, y, 0)], "cloth", true)
		x += c + r.rng.randf_range(0.05, 0.3)


# --- more of the shops ----------------------------------------------------------------------------------------------

static func _steel_rack(r: PlaceMesh, o: Dictionary) -> void:  # cantilever arms full of bar, pipe and angle, w long
	var w := float(o.get("w", 5.0))
	for i in 4:
		var x := lerpf(-w * 0.5 + 0.2, w * 0.5 - 0.2, i / 3.0)
		r.c3([0.52, 0.24, 0.06], 0.05)
		r.box(Vector3(x - 0.06, 0, -0.08), Vector3(x + 0.06, 2.6, 0.04), "paint")
		for y: float in [0.35, 0.95, 1.55, 2.15]:
			r.box(Vector3(x - 0.04, y, -0.75), Vector3(x + 0.04, y + 0.06, -0.05), "paint")
	for y: float in [0.41, 1.01, 1.61, 2.21]:
		for i in r.rng.randi_range(5, 10):
			var q := r.rng.randf_range(0.018, 0.05); var a := -w * 0.5 + r.rng.randf_range(-0.2, 0.7)
			r.c3([[0.36, 0.24, 0.16], [0.42, 0.42, 0.42], [0.30, 0.22, 0.17]][i % 3], 0.2)
			if i % 3 == 0:
				r.box(Vector3(a, y, -0.70 + i * 0.065), Vector3(a + w * r.rng.randf_range(0.7, 0.98), y + q * 1.6, -0.66 + i * 0.065), "rust")
			else:
				r.pipe(Vector3(a, y + q, -0.68 + i * 0.065), Vector3(a + w * r.rng.randf_range(0.7, 0.98), y + q, -0.68 + i * 0.065), q * 0.7, "rust" if i % 2 else "steel", 7, true)
	r.solid(Vector3(0, 1.2, -0.36), Vector3(w, 2.4, 0.8))


static func _screen(r: PlaceMesh, o: Dictionary) -> void:  # a curtain on a frame with wheels
	var w := float(o.get("w", 2.4))
	r.c3([0.42, 0.34, 0.08], 0.05)
	for x: float in [-w * 0.5, w * 0.5]:
		r.pipe(Vector3(x, 0.05, 0), Vector3(x, 1.95, 0), 0.02, "paint", 7)
		r.pipe(Vector3(x, 0.06, -0.3), Vector3(x, 0.06, 0.3), 0.02, "paint", 7)
	strips(r, -w * 0.5 + 0.03, w * 0.5 - 0.03, 0.0, [0.50, 0.17, 0.04], 0.25, 1.92)
	r.solid(Vector3(0, 1.0, 0), Vector3(w, 1.95, 0.12))


# What the last class was making: a sandhill crane of plate and rebar, 2.6 m high, one wing not finished.
static func _welded_crane(r: PlaceMesh) -> void:
	r.tint(0.34, 0.30, 0.27)
	r.bx(Vector3(0, 0.03, 0), Vector3(1.5, 0.06, 1.2), "rust")
	r.solid(Vector3(0, 0.9, 0), Vector3(1.0, 1.8, 0.9))
	for s: float in [-0.12, 0.12]:
		r.c3([0.42, 0.40, 0.38], 0.1)
		r.tube(PackedVector3Array([Vector3(s, 0.05, 0.05), Vector3(s, 0.62, -0.03), Vector3(s * 0.8, 1.2, 0.06)]), 0.02, "steel", 6)
	for i in 34:  # plates over a ribbed body
		var t := r.rng.randf(); var a := r.rng.randf() * TAU
		var q := 0.27 * sin(PI * clampf(t, 0.08, 0.95))
		r.c3([[0.46, 0.44, 0.42], [0.40, 0.26, 0.16], [0.32, 0.32, 0.34]][i % 3], 0.15)
		r.bx(Vector3(cos(a) * q, 1.42 + sin(a) * q * 0.8 - t * 0.12 + 0.06, -0.55 + t * 1.25), Vector3(0.16, 0.012, 0.22), "steel", rad_to_deg(-a) * 0.2, 12, rad_to_deg(a) + 90.0)
	r.c3([0.46, 0.44, 0.42], 0.1)
	r.tube(PackedVector3Array([Vector3(0, 1.55, -0.5), Vector3(0, 1.95, -0.82), Vector3(0, 2.32, -0.74), Vector3(0, 2.52, -0.86)]), 0.045, "steel", 8)
	r.soft(Vector3(0, 2.54, -0.93), Vector3(0.09, 0.09, 0.17), 0.03, "steel")
	r.pipe(Vector3(0, 2.53, -1.0), Vector3(0, 2.49, -1.26), 0.014, "steel", 5)
	r.c3([0.50, 0.10, 0.05])
	r.soft(Vector3(0, 2.59, -0.91), Vector3(0.07, 0.03, 0.10), 0.01, "paint")
	for s: float in [-1.0, 1.0]:
		var n := 9 if s > 0 else 4
		for i in n:
			var u := i / 8.0
			var root := Vector3(s * 0.22, 1.62, -0.25 + u * 0.45); var tip := root + Vector3(s * (1.25 - u * 0.4), 0.75 - u * 0.75, 0.25 + u * 0.5)
			r.c3([[0.44, 0.42, 0.40], [0.38, 0.25, 0.16]][i % 2], 0.12)
			var side := Vector3(0, 0.0, 0.07)
			r.face([root - side, root + side, tip + side * 0.5, tip - side * 0.5], "steel", true)
			r.pipe(root, tip, 0.010, "rust", 5)
		if s < 0:
			for i in 5:
				r.pipe(Vector3(-0.22, 1.62, 0.0 + i * 0.07), Vector3(-0.9, 1.95 - i * 0.12, 0.25 + i * 0.1), 0.009, "rust", 5)


static func _engine_drop(r: PlaceMesh) -> void:  # an axle and a gearbox under a lift, blocks, a drain pan
	r.tint(0.30, 0.22, 0.17)
	r.pipe(Vector3(-0.8, 0.28, 0.2), Vector3(0.8, 0.28, 0.2), 0.06, "rust", 9)
	r.soft(Vector3(0.05, 0.32, 0.2), Vector3(0.34, 0.34, 0.36), 0.10, "rust")
	for x: float in [-0.5, 0.5]:
		r.c3([0.55, 0.52, 0.46], 0.1)
		r.bx(Vector3(x, 0.11, 0.2), Vector3(0.36, 0.22, 0.2), "block")
	r.tint(0.08)
	r.turned(Vector3(0.1, 0.0, -0.6), [[0.0, 0.01], [0.26, 0.01], [0.30, 0.12], [0.31, 0.12]], "plastic", 16)
	r.solid(Vector3(0, 0.25, 0.2), Vector3(1.7, 0.5, 0.4))


static func _bulbs(r: PlaceMesh, o: Dictionary) -> void:  # a string of bare bulbs across a hall, w long at y; some are dead
	var w := float(o.w); var y := float(o.get("y", 3.0)); var n := int(w / 1.05)
	var pts := PackedVector3Array()
	for i in n + 1:
		var u := float(i) / n
		pts.append(Vector3((u - 0.5) * w, y - 0.55 * sin(PI * fmod(u * 3.0, 1.0)), 0))
	r.tint(0.06)
	r.tube(pts, 0.009, "rubber", 4)
	for i in range(1, n):
		var p: Vector3 = pts[i]
		r.tint(0.10)
		r.turned(p - Vector3.UP * 0.05, [[0.0, 0.05], [0.02, 0.05], [0.022, 0.0], [0.0, 0.0]], "plastic", 7)
		var on := r.rng.randf() < 0.84
		r.col = Color(1.0, 0.72, 0.36) if on else Color(0.25, 0.23, 0.20)
		r.turned(p - Vector3.UP * 0.13, [[0.0, 0.0], [0.028, 0.018], [0.034, 0.045], [0.02, 0.08], [0.0, 0.08]], "lamp" if on else "plastic", 9)


static func _stove(r: PlaceMesh) -> void:  # welded from a gas bottle, a pipe up to the roof, wood beside it (front -z)
	r.tint(0.20, 0.17, 0.15)
	r.push(Vector3(0, 0.62, 0), 0, 90)
	r.turned(Vector3(0, -0.45, 0), [[0.0, 0.0], [0.24, 0.03], [0.30, 0.10], [0.30, 0.80], [0.24, 0.87], [0.0, 0.90]], "rust", 18)
	r.pop()
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.3, 0.3]:
			r.pipe(Vector3(x, 0, z), Vector3(x * 0.8, 0.40, z), 0.022, "iron", 6)
	r.box(Vector3(-0.15, 0.50, -0.475), Vector3(0.15, 0.74, -0.45), "iron")
	r.col = Color(1.0, 0.42, 0.10)
	r.box(Vector3(-0.10, 0.535, -0.485), Vector3(0.10, 0.60, -0.474), "lamp")
	r.tint(0.24, 0.21, 0.19)
	r.pipe(Vector3(0, 0.88, 0.22), Vector3(0, 6.3, 0.22), 0.085, "rust", 12)
	r.box(Vector3(-0.34, 0.90, -0.40), Vector3(0.34, 0.925, 0.10), "iron")
	r.push(Vector3(0.05, 0.925, -0.18))
	pot(r, 0.15, 0.2)
	r.pop()
	for i in 14:
		r.vary(Color(0.42, 0.29, 0.18), 0.2)
		r.push(Vector3(0.75 + 0.13 * (i % 4) + 0.06 * (i / 4 % 2), 0.07 + 0.11 * (i / 4), 0), 0, 90)
		r.turned(Vector3(0, -0.22, 0), [[0.0, 0.0], [0.058, 0.0], [0.058, 0.44], [0.0, 0.44]], "wood", 7)
		r.pop()
	r.solid(Vector3(0, 0.6, 0), Vector3(0.66, 1.2, 0.95)); r.solid(Vector3(0.95, 0.22, 0), Vector3(0.6, 0.44, 0.46))


static func _greens(r: PlaceMesh, o: Dictionary) -> void:  # herbs and tomatoes in a bed w x d
	var w := float(o.w) * 0.5; var d := float(o.d) * 0.5; var h := float(o.get("h", 0.75))
	for i in int(o.get("n", 16)):
		var p := Vector3(r.rng.randf_range(-w, w), 0, r.rng.randf_range(-d, d)); var top := h * r.rng.randf_range(0.5, 1.1)
		r.c3([0.30, 0.34, 0.14], 0.2)
		r.pipe(p, p + Vector3(r.rng.randf_range(-0.06, 0.06), top, r.rng.randf_range(-0.06, 0.06)), 0.007, "cloth", 4)
		for l in 15:
			var a := r.rng.randf() * TAU; var s := r.rng.randf_range(0.07, 0.14); var c := p + Vector3.UP * top * r.rng.randf_range(0.15, 1.0)
			var out := Vector3(cos(a), r.rng.randf_range(-0.1, 0.6), sin(a)).normalized(); var side := Vector3(-sin(a), 0, cos(a)) * s * 0.35
			r.vary(Color(0.22, 0.40, 0.12), 0.3)
			r.face([c, c + out * s * 0.5 + side, c + out * s, c + out * s * 0.5 - side], "cloth", true)
		if i % 3 == 0:
			r.c3([0.62, 0.11, 0.05], 0.1)
			r.turned(p + Vector3(0.05, top * 0.6, 0.03), [[0.0, -0.03], [0.03, -0.01], [0.03, 0.012], [0.0, 0.028]], "plastic", 8)
