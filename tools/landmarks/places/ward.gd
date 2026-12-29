# PlaceWard - D-226 what a new hospital has that the old one (clinic.gd) had not: head walls with gas outlets, cubicle curtains, magnet and X-ray stand, control desks, theatre booms, scrub sinks,
# autoclaves, laboratory benches, incubators and cots, treatment recliners, training machines, washing machines, boilers, generator, pipes, pews and altar, lift doors, a round
# reception, plastic sheeting and showers of the quarantine, barricades, the courtyard's tree and its crane, the flock of metal cranes under the lobby's ceiling, slatted walls, letters. Front = -z, y 0 = floor; what stands on a wall has it at +z.
# Depends on: PlaceMesh, clinic.gd (wheels, cloth), kitchen.gd (monitor, chair), goods.gd.
extends RefCounted

const Clinic := preload("res://tools/landmarks/places/clinic.gd")
const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const Goods := preload("res://tools/landmarks/places/goods.gd")
const WHITE := [0.80, 0.80, 0.77]
const MAPLE := [0.66, 0.54, 0.38]
const TEAL := [0.16, 0.40, 0.42]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"headwall": _headwall(r, o)
		"cubicle": _cubicle(r, o)
		"mri": _mri(r)
		"xray_stand": _xray_stand(r, o)
		"console": _console(r, o)
		"boom": _boom(r, o)
		"scrub_sinks": _scrub(r, o)
		"autoclave": _autoclave(r, o)
		"tool_table": _tools(r)
		"lab_bench": _lab(r, o)
		"fume_hood": _hood(r)
		"analyser": _analyser(r, o)
		"incubator": _incubator(r)
		"bassinet": _bassinet(r)
		"recliner": _recliner(r, o)
		"treadmill": _treadmill(r)
		"walk_bars": _bars(r)
		"gym_ball": _ball(r, o)
		"washer": _washer(r, o)
		"linen_cart": _linen(r)
		"boiler": _boiler(r)
		"generator": _generator(r, o)
		"pipe_run": _pipes(r, o)
		"switchboard": _switch(r, o)
		"pew": _pew(r, o)
		"altar": _altar(r)
		"lift_doors": _lift(r, o)
		"reception": _reception(r, o)
		"plastic_wall": _plastic(r, o)
		"decon_shower": _decon(r)
		"haz_drum": _drum(r, o)
		"haz_suit": _suit(r)
		"barricade_beds": _barricade(r, o)
		"tree": _tree(r, o)
		"crane": _crane(r)
		"whiteboard": _board(r, o)
		"wall_unit": _unit(r, o)
		"round_table": _round(r, o)
		"glass_rail": _glass_rail(r, o)
		"tape_floor": _tape(r, o)
		"planter_bed": _planter(r, o)
		"dish_cart": _dish(r)
		"flock": _flock(r, o)
		"plate": _plate(r, o)
		"glass_bay": _glass_bay(r, o)
		"paper_fish": _fish(r, o)
		"blanket_heap": _blankets(r, o)
		"papers": _papers(r, o)
		"slat_wall": _slats(r, o)
		"wall_letters": r.word(str(o.text), "oswald", float(o.size), Vector3(0, float(o.y), -0.02), 180, Color(o.ink[0], o.ink[1], o.ink[2]), float(o.get("lit", -1.0)), 0.05, 0.0)
		_: return false
	r.plain()
	return true


# The panel behind a bed: maple board, a rail of outlets, a lamp bar, the monitor on its arm.
static func _headwall(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.9))
	r.c3(MAPLE, 0.06)
	r.soft(Vector3(0, 1.32, -0.03), Vector3(w, 1.15, 0.05), 0.01, "wood")
	r.c3(WHITE, 0.03)
	r.soft(Vector3(0, 1.42, -0.075), Vector3(w - 0.12, 0.20, 0.05), 0.01, "plastic")
	for i in 6:
		r.c3([[0.12, 0.46, 0.22], [0.82, 0.74, 0.18], [0.78, 0.78, 0.76], [0.16, 0.22, 0.52], [0.70, 0.12, 0.10], [0.3, 0.3, 0.3]][i])
		r.push(Vector3(-w * 0.36 + i * w * 0.144, 1.42, -0.10), 0, -90)
		r.turned(Vector3.ZERO, [[0.032, 0.0], [0.032, 0.014], [0.014, 0.018], [0.0, 0.018]], "plastic", 10)
		r.pop()
	r.tint(0.72)
	r.soft(Vector3(0, 1.80, -0.08), Vector3(w * 0.7, 0.10, 0.12), 0.02, "plastic")
	r.plain()
	r.bx(Vector3(0, 1.745, -0.08), Vector3(w * 0.66, 0.012, 0.09), "tube" if bool(o.get("lit", false)) else "screen")
	var s := float(o.get("side", 1.0)) * (w * 0.5 + 0.02)
	r.tint(0.6)
	r.tube(PackedVector3Array([Vector3(s, 1.62, -0.04), Vector3(s, 1.62, -0.30), Vector3(s * 0.92, 1.66, -0.42)]), 0.018, "alum", 6)
	r.push(Vector3(s * 0.92, 1.76, -0.46), r.rng.randf_range(-24, 24), 8)
	r.tint(0.20)
	r.soft(Vector3.ZERO, Vector3(0.44, 0.32, 0.06), 0.015, "plastic")
	r.plain()
	r.box(Vector3(-0.19, -0.13, -0.034), Vector3(0.19, 0.13, -0.031), "screen" if bool(o.get("on", false)) else "glass_dark")
	r.pop()
	r.tint(0.12)
	r.tube(PackedVector3Array([Vector3(-w * 0.2, 1.38, -0.12), Vector3(-w * 0.24, 0.9, -0.2), Vector3(-w * 0.12, 0.62, -0.24)]), 0.006, "rubber", 4)


# A curtain on its rail round a bay w x d (open to -z, wall at +z); shut 0..1 = how far it is drawn.
static func _cubicle(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.8)) * 0.5; var d := float(o.get("d", 2.9)); var top := float(o.get("top", 3.2))
	r.tint(1)
	r.tube(PackedVector3Array([Vector3(-w, 2.3, 0), Vector3(-w, 2.3, -d + 0.3), Vector3(-w + 0.3, 2.3, -d), Vector3(w - 0.3, 2.3, -d), Vector3(w, 2.3, -d + 0.3), Vector3(w, 2.3, 0)]), 0.013, "alum", 6)
	for p: Vector3 in [Vector3(-w, 2.3, -d + 0.4), Vector3(w, 2.3, -d + 0.4), Vector3(0, 2.3, -d)]:
		r.pipe(p, Vector3(p.x, top, p.z), 0.006, "alum", 4)
	var c: Array = o.get("color", [0.42, 0.60, 0.60])
	var shut := float(o.get("shut", r.rng.randf()))
	var col := Color(c[0], c[1], c[2])
	if str(o.get("sides", "lr")).contains("l"):
		Clinic._cloth(r, Vector3(-w, 2.27, -0.1), Vector3(-w, 2.27, -0.1 - (d - 0.4) * clampf(shut * 1.6, 0.18, 1.0)), 1.86, col)
	if str(o.get("sides", "lr")).contains("r"):
		Clinic._cloth(r, Vector3(w, 2.27, -0.1), Vector3(w, 2.27, -0.1 - (d - 0.4) * clampf(shut * 1.3, 0.12, 1.0)), 1.86, col)
	if shut > 0.55:
		Clinic._cloth(r, Vector3(-w + 0.3, 2.27, -d), Vector3(lerpf(-w + 0.5, w - 0.3, (shut - 0.55) * 1.6), 2.27, -d), 1.86, col)


# A closed magnet: a rounded white block 2.1 m wide with a bore, its table towards -z; everything loose and iron hangs on it.
static func _mri(r: PlaceMesh) -> void:
	r.c3(WHITE, 0.02)
	var n := 28
	var ring := func(rad: float, z: float, i: int, flat := 1.0) -> Vector3:
		var a := TAU * i / n
		return Vector3(cos(a) * rad * (1.12 if rad > 0.6 else 1.0), maxf(1.06 + sin(a) * rad * flat, 0.02), z)
	for i in n:
		var j := i + 1
		for q: Array in [[0.36, -0.98, 0.50, -1.02], [0.50, -1.02, 0.98, -0.86], [0.98, -0.86, 1.06, -0.70], [1.06, -0.70, 1.06, 0.80], [1.06, 0.80, 0.36, 0.95]]:
			r.face([ring.call(q[0], q[1], j), ring.call(q[2], q[3], j), ring.call(q[2], q[3], i), ring.call(q[0], q[1], i)], "plastic")
		r.c3([0.60, 0.61, 0.60])
		r.face([ring.call(0.36, -0.98, i), ring.call(0.36, 0.95, i), ring.call(0.36, 0.95, j), ring.call(0.36, -0.98, j)], "plastic")
		r.c3(WHITE, 0.0)
	r.c3(TEAL)
	r.tube(PackedVector3Array(range(n + 1).map(func(i: int) -> Vector3: return ring.call(0.78, -0.965, i))), 0.012, "plastic", 5)
	r.c3(WHITE)
	r.soft(Vector3(0, 0.36, -2.0), Vector3(0.62, 0.72, 1.7), 0.06, "plastic")
	r.vary(Color(0.20, 0.34, 0.38), 0.05)
	r.soft(Vector3(0, 0.80, -1.6), Vector3(0.50, 0.09, 2.5), 0.035, "vinyl")
	r.c3([0.56, 0.58, 0.58])
	r.soft(Vector3(0, 0.14, -0.05), Vector3(1.7, 0.28, 1.5), 0.03, "plastic")
	r.solid(Vector3(0, 1.05, 0), Vector3(2.3, 2.1, 1.7))
	r.solid(Vector3(0, 0.42, -2.0), Vector3(0.62, 0.84, 1.7))
	# what the magnet caught: a chair, an oxygen bottle, a bucket, a mop, scissors
	Kitchen.chair(r, Vector3(0.55, 1.02, -1.28), 40.0)
	r.push(Vector3(-0.60, 0.75, -1.06), 78, 0, 74)
	r.vary(Color(0.12, 0.34, 0.20), 0.1)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.09, 0.0], [0.09, 0.6], [0.03, 0.7], [0.0, 0.72]], "paint", 12)
	r.pop()
	r.tint(0.6)
	for i in 9:
		var a := r.rng.randf() * TAU
		var p := Vector3(cos(a) * 0.72, 1.06 + sin(a) * 0.62, -1.0)
		r.pipe(p, p + Vector3(r.rng.randf_range(-0.1, 0.1), r.rng.randf_range(-0.1, 0.1), -0.05), 0.006, "chrome", 4)


static func _xray_stand(r: PlaceMesh, o: Dictionary) -> void:  # a table, the tube on its ceiling rails, the plate on the wall (+z)
	var top := float(o.get("top", 3.2))
	r.c3(WHITE, 0.03)
	r.soft(Vector3(0, 0.33, 0), Vector3(0.7, 0.66, 1.0), 0.04, "plastic")
	r.tint(0.13)
	r.soft(Vector3(0, 0.72, 0), Vector3(0.78, 0.07, 2.2), 0.02, "plastic")
	r.solid(Vector3(0, 0.38, 0), Vector3(0.78, 0.76, 2.2))
	r.tint(0.66)
	for x: float in [-0.9, 0.9]:
		r.box(Vector3(x - 0.04, top - 0.10, -1.9), Vector3(x + 0.04, top - 0.02, 1.9), "alum")
	r.box(Vector3(-1.0, top - 0.18, -0.12), Vector3(1.0, top - 0.10, 0.12), "alum")
	for i in 4:
		r.box(Vector3(0.22 - 0.075 + i * 0.012, top - 0.18 - (i + 1) * 0.30, -0.075 + i * 0.012), Vector3(0.22 + 0.075 - i * 0.012, top - 0.18 - i * 0.30, 0.075 - i * 0.012), "alum")
	r.push(Vector3(0.22, top - 1.45, 0), 0, 0, 12)
	r.c3(WHITE, 0.03)
	r.soft(Vector3(0, 0, 0), Vector3(0.5, 0.22, 0.24), 0.05, "plastic")
	r.tint(0.2)
	r.soft(Vector3(0, -0.18, 0), Vector3(0.22, 0.14, 0.22), 0.02, "plastic")
	r.tube(PackedVector3Array([Vector3(-0.22, 0.02, 0.13), Vector3(-0.22, 0.02, 0.26), Vector3(0.22, 0.02, 0.26), Vector3(0.22, 0.02, 0.13)]), 0.012, "chrome", 6)
	r.pop()


static func _console(r: PlaceMesh, o: Dictionary) -> void:  # a control desk, sitting side +z
	var w := float(o.get("w", 2.6))
	r.c3(MAPLE)
	r.soft(Vector3(0, 0.74, 0), Vector3(w, 0.04, 0.76), 0.012, "wood")
	r.c3(WHITE, 0.03)
	for x: float in [-w * 0.5 + 0.03, w * 0.5 - 0.03]:
		r.box(Vector3(x - 0.03, 0, -0.34), Vector3(x + 0.03, 0.72, 0.34), "plastic")
	r.box(Vector3(-w * 0.5, 0.2, -0.36), Vector3(w * 0.5, 0.72, -0.33), "plastic")
	for i in int(w / 0.75):
		Kitchen.monitor(r, Vector3(-w * 0.5 + 0.45 + i * 0.75, 0.76, -0.08), i == int(o.get("lit", -1)))
	for i in maxi(1, int(w / 1.6)):
		Kitchen.chair(r, Vector3(-w * 0.5 + 0.8 + i * 1.6, 0, 0.85), r.rng.randf_range(120, 240))
	r.solid(Vector3(0, 0.38, 0), Vector3(w, 0.76, 0.76))


# The arm over an operating table: a shelf tower on a double joint hanging from the ceiling.
static func _boom(r: PlaceMesh, o: Dictionary) -> void:
	var top := float(o.get("top", 3.0))
	r.c3(WHITE, 0.03)
	r.turned(Vector3(0, top - 0.25, 0), [[0.0, 0.0], [0.16, 0.0], [0.16, 0.25]], "plastic", 14, true)
	r.soft(Vector3(0.42, top - 0.34, 0), Vector3(1.0, 0.13, 0.17), 0.04, "plastic")
	r.push(Vector3(0.86, top - 0.44, 0), 40)
	r.soft(Vector3(0.4, 0, 0), Vector3(0.95, 0.12, 0.15), 0.04, "plastic")
	r.pop()
	r.push(Vector3(1.45, 0, -0.5), 20)
	r.soft(Vector3(0, top - 1.0, 0), Vector3(0.24, 1.1, 0.20), 0.03, "plastic")
	for i in 3:
		r.tint(0.68)
		r.soft(Vector3(0, 1.12 + i * 0.34, -0.22), Vector3(0.5, 0.025, 0.42), 0.008, "steel")
		r.vary(Color(0.24, 0.25, 0.26), 0.2)
		if r.rng.randf() < 0.8:
			r.soft(Vector3(r.rng.randf_range(-0.04, 0.04), 1.21 + i * 0.34, -0.24), Vector3(0.38, 0.15, 0.32), 0.015, "plastic", r.rng.randf_range(-7, 7))
			r.plain()
			r.bx(Vector3(-0.06, 1.21 + i * 0.34, -0.402), Vector3(0.18, 0.08, 0.004), "screen" if i == int(o.get("lit", -1)) else "glass_dark")
	r.tint(0.1)
	for i in 4:
		r.tube(PackedVector3Array([Vector3(-0.06 + i * 0.04, 1.6, 0.1), Vector3(-0.1 + i * 0.06, 1.0, 0.14), Vector3(-0.3 + i * 0.1, 0.55 + i * 0.1, -0.1)]), 0.008, "rubber", 4)
	r.pop()


static func _scrub(r: PlaceMesh, o: Dictionary) -> void:  # steel troughs with knee taps, a mirror, a brush box, wall +z
	var n := int(o.get("n", 2))
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.95
		r.tint(0.72)
		r.soft(Vector3(x, 0.86, -0.26), Vector3(0.88, 0.42, 0.50), 0.05, "steel")
		r.tint(0.30)
		r.soft(Vector3(x, 1.062, -0.28), Vector3(0.74, 0.016, 0.36), 0.007, "steel")
		r.tint(0.74)
		r.box(Vector3(x - 0.44, 1.05, -0.03), Vector3(x + 0.44, 1.5, 0.0), "steel")
		for s: float in [-0.2, 0.2]:
			r.tube(PackedVector3Array([Vector3(x + s, 1.32, -0.02), Vector3(x + s, 1.36, -0.24), Vector3(x + s, 1.24, -0.28)]), 0.014, "chrome", 6)
		r.solid(Vector3(x, 0.7, -0.26), Vector3(0.88, 0.8, 0.5))
	r.plain()
	r.box(Vector3(-n * 0.44, 1.56, -0.02), Vector3(n * 0.44, 2.2, -0.012), "mirror")


static func _autoclave(r: PlaceMesh, o: Dictionary) -> void:
	r.tint(0.70)
	r.soft(Vector3(0, 0.98, -0.42), Vector3(1.1, 1.96, 0.84), 0.02, "steel")
	r.tint(0.10)
	r.bx(Vector3(0, 0.98, -0.845), Vector3(0.70, 0.80, 0.01), "paint")
	var open := bool(o.get("open", false))
	r.push(Vector3(-0.42, 0.98, -0.87), 105.0 if open else 0.0)
	r.tint(0.78)
	r.soft(Vector3(0.42, 0, 0), Vector3(0.84, 0.92, 0.09), 0.03, "steel")
	r.push(Vector3(0.42, 0, -0.06), 0, 90)
	r.tube(PackedVector3Array([Vector3(0.16, 0, 0), Vector3(0.11, 0, 0.11), Vector3(0, 0, 0.16), Vector3(-0.11, 0, 0.11), Vector3(-0.16, 0, 0), Vector3(-0.11, 0, -0.11), Vector3(0, 0, -0.16), Vector3(0.11, 0, -0.11)]), 0.014, "chrome", 6, true)
	r.pop()
	r.pop()
	r.c3([0.20, 0.22, 0.24])
	r.bx(Vector3(0, 1.68, -0.845), Vector3(0.8, 0.22, 0.02), "plastic")
	r.solid(Vector3(0, 0.98, -0.42), Vector3(1.1, 1.96, 0.86))


static func _tools(r: PlaceMesh) -> void:  # a draped steel table on wheels, instruments in a row
	r.tint(0.72)
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.22, 0.22]:
			r.pipe(Vector3(x, 0.08, z), Vector3(x, 0.88, z), 0.012, "chrome", 5)
			Clinic._wheel(r, Vector3(x, 0.045, z), 0.04)
	r.vary(Color(0.24, 0.44, 0.52), 0.06)
	r.drape([-0.48, -0.27, 0.48, 0.27], 0.90, [0.22, 0.22, 0.26, 0.26])
	r.tint(0.8)
	for i in 14:
		var x := -0.42 + i * 0.064
		var L := r.rng.randf_range(0.10, 0.22)
		var y := 0.922
		r.pipe(Vector3(x, y, -L * 0.5), Vector3(x + r.rng.randf_range(-0.02, 0.02), y, L * 0.5), 0.004, "chrome", 4)
		if i % 3 == 0:
			r.pipe(Vector3(x + 0.018, y, -L * 0.5), Vector3(x + 0.004, y, L * 0.5), 0.004, "chrome", 4)
	r.solid(Vector3(0, 0.45, 0), Vector3(0.98, 0.9, 0.56))


# A laboratory bench w long against a wall (+z) or free ("island"): cupboards, black top, shelf with bottles, a microscope, racks of tubes, a small centrifuge.
static func _lab(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.6))
	r.steel_unit(Vector3(0, 0, -0.36), Vector3(w, 0.88, 0.70), maxi(2, roundi(w / 0.6)), Color(0.78, 0.78, 0.74), "paint")
	r.tint(0.07)
	r.soft(Vector3(0, 0.905, -0.36), Vector3(w + 0.03, 0.035, 0.74), 0.01, "plastic")
	r.c3(WHITE, 0.03)
	for y: float in [1.42, 1.78]:
		r.box(Vector3(-w * 0.5, y, -0.30), Vector3(w * 0.5, y + 0.025, -0.02), "plastic")
		for i in int(w * 5.0):
			if r.rng.randf() < 0.55:
				var x := -w * 0.5 + 0.1 + i * 0.2 + r.rng.randf_range(-0.03, 0.03)
				r.col = [Color(0.42, 0.22, 0.08), Color(0.55, 0.60, 0.58), Color(0.16, 0.30, 0.20), Color(0.70, 0.68, 0.60)][r.rng.randi() % 4]
				var h := r.rng.randf_range(0.12, 0.22)
				r.turned(Vector3(x, y + 0.025, -0.16), [[0.0, 0.0], [0.04, 0.0], [0.04, h * 0.7], [0.014, h * 0.85], [0.014, h], [0.0, h]], "bottles", 9)
	var x := -w * 0.36
	r.push(Vector3(x, 0.922, -0.42), r.rng.randf_range(-20, 20))   # microscope
	r.tint(0.72, 0.72, 0.68)
	r.soft(Vector3(0, 0.025, 0), Vector3(0.18, 0.05, 0.24), 0.015, "plastic")
	r.tube(PackedVector3Array([Vector3(0, 0.04, 0.09), Vector3(0, 0.22, 0.10), Vector3(0, 0.32, 0.03)]), 0.026, "plastic", 7)
	r.box(Vector3(-0.07, 0.13, -0.09), Vector3(0.07, 0.145, 0.07), "iron")
	r.pipe(Vector3(0, 0.16, -0.02), Vector3(0, 0.36, -0.02), 0.022, "chrome", 8)
	r.pipe(Vector3(0, 0.34, -0.01), Vector3(0, 0.46, 0.10), 0.018, "iron", 7)
	r.pop()
	for k in 2:
		var tx := -0.1 + k * 0.42
		r.c3([[0.62, 0.30, 0.10], [0.18, 0.36, 0.54]][k])
		r.box(Vector3(tx, 0.922, -0.52), Vector3(tx + 0.28, 0.99, -0.40), "plastic")
		for i in 7:
			for j in 2:
				if r.rng.randf() < 0.7:
					r.col = [Color(0.36, 0.05, 0.05), Color(0.6, 0.6, 0.52), Color(0.60, 0.50, 0.14)][r.rng.randi() % 3]
					r.pipe(Vector3(tx + 0.03 + i * 0.037, 0.93, -0.49 + j * 0.05), Vector3(tx + 0.03 + i * 0.037, 1.04, -0.49 + j * 0.05), 0.008, "bottles", 6)
	if w > 2.6:
		r.push(Vector3(w * 0.36, 0.922, -0.40))
		r.c3(WHITE, 0.03)
		r.turned(Vector3.ZERO, [[0.21, 0.0], [0.23, 0.05], [0.23, 0.20], [0.17, 0.26], [0.0, 0.27]], "plastic", 18)
		r.tint(0.16)
		r.bx(Vector3(0, 0.09, -0.225), Vector3(0.2, 0.07, 0.02), "plastic")
		r.pop()


static func _hood(r: PlaceMesh) -> void:  # fume cupboard at a wall
	r.c3(WHITE, 0.03)
	r.box(Vector3(-0.75, 0, -0.80), Vector3(0.75, 0.88, 0.0), "paint")
	r.box(Vector3(-0.75, 0.88, -0.80), Vector3(-0.62, 2.3, 0.0), "paint")
	r.box(Vector3(0.62, 0.88, -0.80), Vector3(0.75, 2.3, 0.0), "paint")
	r.box(Vector3(-0.75, 1.95, -0.80), Vector3(0.75, 2.3, 0.0), "paint")
	r.tint(0.35, 0.36, 0.34)
	r.box(Vector3(-0.62, 0.9, -0.05), Vector3(0.62, 1.95, 0.0), "steel")
	r.plain()
	r.quad(Vector3(0.62, 1.35, -0.78), Vector3(-0.62, 1.35, -0.78), Vector3(-0.62, 2.0, -0.78), Vector3(0.62, 2.0, -0.78), "glass")
	r.tint(0.55)
	r.pipe(Vector3(0, 2.3, -0.4), Vector3(0, 3.2, -0.4), 0.14, "steel", 12)
	r.tint(0.28, 0.42, 0.20)
	r.turned(Vector3(0.1, 0.9, -0.4), [[0.0, 0.0], [0.11, 0.0], [0.12, 0.06], [0.03, 0.17], [0.03, 0.26], [0.0, 0.26]], "glass", 12)
	r.solid(Vector3(0, 1.15, -0.4), Vector3(1.5, 2.3, 0.8))


static func _analyser(r: PlaceMesh, o: Dictionary) -> void:  # a floor machine of the laboratory, w wide
	var w := float(o.get("w", 1.5))
	r.c3(WHITE, 0.03)
	r.soft(Vector3(0, 0.46, -0.40), Vector3(w, 0.92, 0.78), 0.04, "plastic")
	r.c3(TEAL, 0.05)
	r.box(Vector3(-w * 0.5 + 0.02, 0.92, -0.78), Vector3(w * 0.5 - 0.02, 0.98, -0.02), "plastic")
	r.c3(WHITE, 0.03)
	r.soft(Vector3(-w * 0.12, 1.20, -0.30), Vector3(w * 0.72, 0.46, 0.55), 0.05, "plastic")
	r.plain()
	r.bx(Vector3(-w * 0.12, 1.20, -0.58), Vector3(w * 0.6, 0.30, 0.01), "glass_dark")
	Kitchen.monitor(r, Vector3(w * 0.36, 0.98, -0.42), bool(o.get("on", false)))
	r.solid(Vector3(0, 0.6, -0.4), Vector3(w, 1.2, 0.8))


static func _incubator(r: PlaceMesh) -> void:
	r.c3(WHITE, 0.03)
	r.soft(Vector3(0, 0.52, 0), Vector3(0.9, 0.62, 0.52), 0.03, "plastic")
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.2, 0.2]:
			Clinic._wheel(r, Vector3(x, 0.06, z), 0.06)
	r.vary(Color(0.72, 0.60, 0.62), 0.1)
	r.soft(Vector3(0, 0.87, 0), Vector3(0.72, 0.05, 0.38), 0.02, "cloth")
	r.plain()
	var x := 0.42; var z := 0.24
	for q: Array in [[Vector3(x, 0.84, -z), Vector3(-x, 0.84, -z), Vector3(-x * 0.9, 1.26, -z * 0.7), Vector3(x * 0.9, 1.26, -z * 0.7)], [Vector3(-x, 0.84, z), Vector3(x, 0.84, z), Vector3(x * 0.9, 1.26, z * 0.7), Vector3(-x * 0.9, 1.26, z * 0.7)],
			[Vector3(-x, 0.84, -z), Vector3(-x, 0.84, z), Vector3(-x * 0.9, 1.26, z * 0.7), Vector3(-x * 0.9, 1.26, -z * 0.7)], [Vector3(x, 0.84, z), Vector3(x, 0.84, -z), Vector3(x * 0.9, 1.26, -z * 0.7), Vector3(x * 0.9, 1.26, z * 0.7)],
			[Vector3(x * 0.9, 1.26, -z * 0.7), Vector3(-x * 0.9, 1.26, -z * 0.7), Vector3(-x * 0.9, 1.26, z * 0.7), Vector3(x * 0.9, 1.26, z * 0.7)]]:
		r.quad(q[0], q[1], q[2], q[3], "glass")
	r.tint(0.6)
	for s: float in [-0.2, 0.2]:
		r.push(Vector3(s, 1.02, -0.232), 0, -76)
		r.turned(Vector3.ZERO, [[0.075, 0.0], [0.085, 0.012], [0.075, 0.02]], "plastic", 14)
		r.pop()
	r.solid(Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.52))


static func _bassinet(r: PlaceMesh) -> void:
	r.c3(MAPLE, 0.05)
	r.box(Vector3(-0.24, 0.35, -0.38), Vector3(0.24, 0.80, 0.38), "wood")
	for a: float in [-0.2, 0.2]:
		for b: float in [-0.33, 0.33]:
			r.tint(0.7)
			r.pipe(Vector3(a, 0.06, b), Vector3(a, 0.36, b), 0.012, "chrome", 5)
			Clinic._wheel(r, Vector3(a, 0.045, b), 0.04)
	r.plain()
	for q: Array in [[Vector3(0.26, 0.82, -0.40), Vector3(-0.26, 0.82, -0.40)], [Vector3(-0.26, 0.82, 0.40), Vector3(0.26, 0.82, 0.40)], [Vector3(-0.26, 0.82, -0.40), Vector3(-0.26, 0.82, 0.40)], [Vector3(0.26, 0.82, 0.40), Vector3(0.26, 0.82, -0.40)]]:
		r.quad(q[0], q[1], q[1] + Vector3.UP * 0.22, q[0] + Vector3.UP * 0.22, "glass")
	r.col = [Color(0.72, 0.52, 0.56), Color(0.50, 0.62, 0.72), Color(0.74, 0.70, 0.52)][r.rng.randi() % 3]
	r.drape([-0.22, -0.34, 0.22, 0.20], 0.90, [0.05, 0.05, 0.05, 0.0], "cloth", 0.025)
	r.tint(0.82, 0.80, 0.74)
	r.bx(Vector3(0, 0.95, 0.405), Vector3(0.18, 0.11, 0.004), "paint")
	r.solid(Vector3(0, 0.5, 0), Vector3(0.52, 1.0, 0.8))


static func _recliner(r: PlaceMesh, o: Dictionary) -> void:  # the chair for a long drip
	r.c3(o.get("color", [0.20, 0.36, 0.38]), 0.12)
	r.soft(Vector3(0, 0.26, 0.05), Vector3(0.74, 0.34, 0.8), 0.05, "vinyl")
	r.soft(Vector3(0, 0.47, -0.04), Vector3(0.56, 0.12, 0.66), 0.05, "vinyl")
	r.soft(Vector3(0, 0.86, 0.46), Vector3(0.58, 0.80, 0.14), 0.06, "vinyl", 0, 28)
	r.soft(Vector3(0, 0.36, -0.58), Vector3(0.54, 0.09, 0.46), 0.04, "vinyl", 0, 16)
	for s: float in [-0.34, 0.34]:
		r.soft(Vector3(s, 0.60, 0.02), Vector3(0.10, 0.09, 0.66), 0.035, "vinyl")
	r.solid(Vector3(0, 0.4, 0.05), Vector3(0.78, 0.8, 1.1))


static func _treadmill(r: PlaceMesh) -> void:
	r.tint(0.16)
	r.soft(Vector3(0, 0.13, 0), Vector3(0.78, 0.2, 1.7), 0.04, "plastic")
	r.tint(0.06)
	r.box(Vector3(-0.24, 0.23, -0.8), Vector3(0.24, 0.24, 0.8), "rubber")
	for s: float in [-0.34, 0.34]:
		r.tint(0.5)
		r.tube(PackedVector3Array([Vector3(s, 0.2, -0.72), Vector3(s, 1.15, -0.62), Vector3(s, 1.02, -0.1)]), 0.026, "alum", 7)
	r.tint(0.2)
	r.soft(Vector3(0, 1.24, -0.64), Vector3(0.72, 0.30, 0.09), 0.03, "plastic", 0, 24)
	r.solid(Vector3(0, 0.5, -0.3), Vector3(0.8, 1.0, 1.2))


static func _bars(r: PlaceMesh) -> void:  # to learn walking between
	r.c3(MAPLE, 0.05)
	r.box(Vector3(-0.55, 0, -1.7), Vector3(0.55, 0.05, 1.7), "wood")
	for s: float in [-0.34, 0.34]:
		r.pipe(Vector3(s, 0.92, -1.75), Vector3(s, 0.92, 1.75), 0.022, "wood", 8)
		for z: float in [-1.4, 0.0, 1.4]:
			r.tint(0.7)
			r.pipe(Vector3(s, 0.05, z), Vector3(s, 0.90, z), 0.02, "chrome", 7)
			r.c3(MAPLE, 0.05)
		r.solid(Vector3(s, 0.5, 0), Vector3(0.06, 1.0, 3.5))


static func _ball(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.20, 0.34, 0.60]); var R := float(o.get("r", 0.32)); var flat := float(o.get("flat", 0.85))
	r.c3(c, 0.06)
	r.turned(Vector3.ZERO, range(9).map(func(i: int) -> Array: return [sin(PI * i / 8.0) * R, R * flat * (1.0 - cos(PI * i / 8.0))]), "vinyl", 18)


static func _washer(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 1)):
		var x := i * 1.12
		r.tint(0.70)
		r.soft(Vector3(x, 0.86, -0.5), Vector3(1.05, 1.72, 0.98), 0.03, "steel")
		r.push(Vector3(x, 0.80, -1.0), 0, -90)
		r.tint(0.78)
		r.turned(Vector3.ZERO, [[0.30, 0.0], [0.38, 0.0], [0.38, 0.05], [0.31, 0.07], [0.30, 0.03]], "chrome", 24)
		r.plain()
		r.turned(Vector3(0, 0.02, 0), [[0.0, 0.0], [0.30, 0.0]], "glass_dark", 20, true)
		r.pop()
		r.tint(0.16)
		r.bx(Vector3(x, 1.50, -0.995), Vector3(0.84, 0.22, 0.02), "plastic")
		r.vary(Color(0.66, 0.10, 0.08), 0.1)
		r.bx(Vector3(x + 0.3, 1.50, -1.01), Vector3(0.05, 0.05, 0.02), "plastic")
	var n := int(o.get("n", 1))
	r.solid(Vector3((n - 1) * 0.56, 0.86, -0.5), Vector3(n * 1.12, 1.72, 1.0))


static func _linen(r: PlaceMesh) -> void:
	r.tint(0.66)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.3, 0.3]:
			r.pipe(Vector3(x, 0.1, z), Vector3(x, 1.05, z), 0.014, "chrome", 5)
			Clinic._wheel(r, Vector3(x, 0.06, z), 0.055)
	r.vary(Color(0.24, 0.36, 0.44), 0.1)
	for q: Array in [[Vector3(-0.5, 0.95, -0.3), Vector3(0.5, 0.95, -0.3)], [Vector3(0.5, 0.95, 0.3), Vector3(-0.5, 0.95, 0.3)], [Vector3(0.5, 0.95, -0.3), Vector3(0.5, 0.95, 0.3)], [Vector3(-0.5, 0.95, 0.3), Vector3(-0.5, 0.95, -0.3)]]:
		Clinic._cloth(r, q[0], q[1], 0.75, Color(0.22, 0.34, 0.42))
	for i in 6:
		r.vary(Color(0.74, 0.73, 0.66), 0.1)
		r.soft(Vector3(r.rng.randf_range(-0.3, 0.3), 0.92 + r.rng.randf() * 0.14, r.rng.randf_range(-0.15, 0.15)), Vector3(0.36, 0.16, 0.26), 0.07, "cloth", r.rng.randf() * 180, r.rng.randf_range(-20, 20))
	r.solid(Vector3(0, 0.5, 0), Vector3(1.04, 1.0, 0.64))


static func _boiler(r: PlaceMesh) -> void:
	r.push(Vector3(0, 0.95, 0), 0, 90)
	r.vary(Color(0.20, 0.34, 0.46), 0.06)
	r.turned(Vector3(0, -1.2, 0), [[0.0, 0.0], [0.62, 0.0], [0.66, 0.05], [0.66, 2.3], [0.62, 2.36], [0.0, 2.36]], "paint", 22)
	r.tint(0.5)
	for y: float in [-0.8, 0.2, 0.9]:
		r.turned(Vector3(0, y, 0), [[0.665, 0.0], [0.68, 0.0], [0.68, 0.05], [0.665, 0.05]], "steel", 22)
	r.pop()
	r.tint(0.18)
	for z: float in [-0.8, 0.8]:
		r.box(Vector3(-0.55, 0, z - 0.08), Vector3(0.55, 0.36, z + 0.08), "iron")
	r.push(Vector3(0, 0.95, -1.2), 0, -90)
	r.tint(0.12)
	r.turned(Vector3.ZERO, [[0.34, 0.0], [0.34, 0.06], [0.0, 0.07]], "iron", 18)
	r.pop()
	r.tint(0.6)
	r.pipe(Vector3(0, 1.55, 0.5), Vector3(0, 3.2, 0.5), 0.16, "steel", 12)
	r.solid(Vector3(0, 0.8, 0), Vector3(1.35, 1.6, 2.5))


static func _generator(r: PlaceMesh, o: Dictionary) -> void:  # a diesel set 2.8 m long (x); on = its lamps glow
	r.tint(0.14)
	r.box(Vector3(-1.45, 0.0, -0.5), Vector3(1.45, 0.22, 0.5), "iron")
	r.vary(Color(0.62, 0.48, 0.10), 0.05)
	r.soft(Vector3(-0.35, 0.72, 0), Vector3(1.5, 0.80, 0.66), 0.05, "paint")
	r.push(Vector3(0.95, 0.68, 0), 0, 0, 90)
	r.turned(Vector3(0, -0.45, 0), [[0.0, 0.0], [0.34, 0.0], [0.38, 0.05], [0.38, 0.85], [0.30, 0.92], [0.0, 0.92]], "paint", 20)
	r.pop()
	r.tint(0.10)
	for i in 6:
		r.box(Vector3(-0.98 + i * 0.22, 1.12, -0.22), Vector3(-0.84 + i * 0.22, 1.22, 0.22), "iron")
	r.box(Vector3(-1.32, 0.3, -0.42), Vector3(-1.14, 1.32, 0.42), "iron")
	r.tint(0.5)
	r.tube(PackedVector3Array([Vector3(-0.3, 1.2, 0.2), Vector3(-0.3, 1.7, 0.3), Vector3(-0.3, 3.1, 0.3)]), 0.07, "rust", 9)
	r.c3(WHITE, 0.05)
	r.soft(Vector3(0.95, 1.22, -0.1), Vector3(0.5, 0.36, 0.24), 0.02, "paint")
	for i in 3:
		r.plain()
		r.bx(Vector3(0.8 + i * 0.15, 1.26, -0.226), Vector3(0.08, 0.08, 0.01), "lamp" if bool(o.get("on", false)) and i == 0 else "glass_dark")
	r.solid(Vector3(0, 0.65, 0), Vector3(2.9, 1.3, 1.0))


static func _pipes(r: PlaceMesh, o: Dictionary) -> void:  # pipes along x under the ceiling at a wall (+z), valves, hangers
	var w := float(o.w); var top := float(o.get("top", 3.0))
	var cols := [[0.45, 0.45, 0.43], [0.24, 0.36, 0.50], [0.52, 0.12, 0.09], [0.62, 0.56, 0.40], [0.24, 0.42, 0.26]]
	for i in int(o.get("n", 4)):
		var y := top - 0.15 - (i % 2) * 0.26; var z := -0.16 - i * 0.18
		r.c3(cols[i % 5], 0.08)
		r.pipe(Vector3(-w * 0.5, y, z), Vector3(w * 0.5, y, z), 0.05 + 0.02 * (i % 3), "paint", 9)
		for j in int(w / 2.2):
			var x := -w * 0.5 + 1.1 + j * 2.2
			r.tint(0.3)
			r.turned(Vector3(x, y - 0.09, z), [[0.085, 0.0], [0.085, 0.18]], "iron", 9)
			r.pipe(Vector3(x, y, z), Vector3(x, top + 0.1, z), 0.006, "iron", 4)
	if bool(o.get("drop", true)):
		r.c3(cols[1])
		r.tube(PackedVector3Array([Vector3(w * 0.3, top - 0.3, -0.3), Vector3(w * 0.3, 1.2, -0.3), Vector3(w * 0.3 + 0.3, 1.0, -0.3), Vector3(w * 0.3 + 0.3, 0.0, -0.3)]), 0.05, "paint", 8)
		r.tint(0.6, 0.1, 0.08)
		r.push(Vector3(w * 0.3, 1.5, -0.40), 0, -90)
		r.turned(Vector3.ZERO, [[0.10, 0.0], [0.13, 0.01], [0.10, 0.02]], "iron", 14)
		r.pop()


static func _switch(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 3))
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.82
		r.vary(Color(0.50, 0.52, 0.48), 0.05)
		r.soft(Vector3(x, 1.0, -0.24), Vector3(0.80, 2.0, 0.46), 0.012, "paint")
		r.tint(0.2)
		r.bx(Vector3(x, 1.25, -0.475), Vector3(0.66, 0.9, 0.01), "paint")
		for j in 8:
			r.tint(0.45 if r.rng.randf() < 0.7 else 0.08)
			r.bx(Vector3(x - 0.17 + (j % 2) * 0.34, 0.92 + (j / 2) * 0.2, -0.485), Vector3(0.22, 0.10, 0.02), "plastic")
			r.tint(0.8, 0.8, 0.76)
			r.bx(Vector3(x - 0.17 + (j % 2) * 0.34 + (0.04 if r.rng.randf() < 0.6 else -0.04), 0.92 + (j / 2) * 0.2, -0.50), Vector3(0.05, 0.05, 0.03), "plastic")
	r.solid(Vector3(0, 1.0, -0.24), Vector3(n * 0.82, 2.0, 0.48))


static func _pew(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.2))
	r.c3(MAPLE, 0.08)
	r.soft(Vector3(0, 0.44, 0), Vector3(w, 0.05, 0.42), 0.015, "wood")
	r.soft(Vector3(0, 0.72, 0.22), Vector3(w, 0.44, 0.035), 0.012, "wood", 0, 8)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * w * 0.5, 0.44, 0.04), Vector3(0.05, 0.88, 0.50), 0.018, "wood")
	r.solid(Vector3(0, 0.45, 0.05), Vector3(w, 0.9, 0.5))


static func _altar(r: PlaceMesh) -> void:  # a table, a cloth, candles burnt down; a coloured window behind it that is only a lamp
	r.c3(MAPLE)
	r.soft(Vector3(0, 0.46, 0), Vector3(1.7, 0.92, 0.6), 0.02, "wood")
	r.vary(Color(0.74, 0.72, 0.64), 0.03)
	r.drape([-0.5, -0.32, 0.5, 0.32], 0.94, [0.0, 0.0, 0.4, 0.4])
	for i in 7:
		var x := r.rng.randf_range(-0.7, 0.7)
		var h := r.rng.randf_range(0.03, 0.16)
		r.vary(Color(0.80, 0.76, 0.62), 0.06)
		r.turned(Vector3(x, 0.955, r.rng.randf_range(-0.18, 0.18)), [[0.045, 0.0], [0.03, 0.01], [0.028, h], [0.0, h]], "plastic", 8)
	r.solid(Vector3(0, 0.46, 0), Vector3(1.7, 0.92, 0.6))
	var cols := [Color(0.30, 0.52, 0.80), Color(0.90, 0.72, 0.24), Color(0.36, 0.66, 0.44), Color(0.80, 0.50, 0.24), Color(0.56, 0.78, 0.90)]
	for i in 5:  # wheat field, river, sky in strips
		for j in 6:
			var c: Color = cols[4] if j > 3 else (cols[1] if j < 2 else cols[[0, 2][i % 2]])
			r.col = c * r.rng.randf_range(0.7, 1.1)
			var x := -1.0 + i * 0.4
			r.quad(Vector3(x + 0.385, 1.25 + j * 0.27, 0.78), Vector3(x + 0.015, 1.25 + j * 0.27, 0.78), Vector3(x + 0.015, 1.25 + j * 0.27 + 0.255, 0.78), Vector3(x + 0.385, 1.25 + j * 0.27 + 0.255, 0.78), "neon", Rect2(0, 0, 1, 1))
	r.tint(0.10)
	for i in 6:
		r.box(Vector3(-1.015 + i * 0.4, 1.22, 0.765), Vector3(-0.985 + i * 0.4, 2.9, 0.80), "iron")


# Lift doors in a wall (+z): state shut | jar (a hand's width, dark behind) | open (an empty shaft behind bars of the car's roof).
static func _lift(r: PlaceMesh, o: Dictionary) -> void:
	var w := 1.3; var h := 2.2
	var gap: float = {"shut": 0.004, "jar": 0.14, "open": 0.98}[str(o.get("state", "shut"))]
	r.tint(0.02)
	r.box(Vector3(-w * 0.5, 0, -0.012), Vector3(w * 0.5, h, 0.0), "paint")
	r.tint(0.62)
	for q: Array in [[-w * 0.5 - 0.12, 0.0, -w * 0.5, h + 0.12], [w * 0.5, 0.0, w * 0.5 + 0.12, h + 0.12], [-w * 0.5, h, w * 0.5, h + 0.12]]:
		r.box(Vector3(q[0], q[1], -0.10), Vector3(q[2], q[3], 0.0), "steel")
	for s: float in [-1.0, 1.0]:
		var a := s * gap * 0.5
		var b := s * w * 0.5
		if absf(b - a) > 0.05:
			r.vary(Color(0.72, 0.72, 0.71), 0.04)
			r.soft(Vector3((a + b) * 0.5, h * 0.5, -0.04), Vector3(absf(b - a) - 0.004, h - 0.01, 0.035), 0.006, "steel")
	r.tint(0.68)
	r.soft(Vector3(w * 0.5 + 0.34, 1.15, -0.012), Vector3(0.12, 0.26, 0.02), 0.006, "steel")
	for y: float in [1.10, 1.20]:
		r.tint(0.12)
		r.push(Vector3(w * 0.5 + 0.34, y, -0.024), 0, -90)
		r.turned(Vector3.ZERO, [[0.022, 0.0], [0.020, 0.008], [0.0, 0.010]], "plastic", 10)
		r.pop()
	r.tint(0.08)
	r.bx(Vector3(0, h + 0.30, -0.02), Vector3(0.44, 0.16, 0.03), "plastic")
	r.word(str(o.get("floor", "1")), "bebas", 0.12, Vector3(0, h + 0.30, -0.038), 180, Color(0.9, 0.25, 0.10), 2.0 if bool(o.get("on", false)) else -1.0, 0.004, 0.0)


# A curved desk: white front, maple rail, wave of light panels; guests at -z.
static func _reception(r: PlaceMesh, o: Dictionary) -> void:
	var R := float(o.get("r", 3.4)); var n := 14; var half := deg_to_rad(float(o.get("arc", 100.0))) * 0.5
	for i in n:
		var a := -half + 2.0 * half * (i + 0.5) / n
		var seg := 2.0 * half * R / n
		r.push(Vector3(sin(a) * R, 0, R - cos(a) * R), -rad_to_deg(a))
		r.c3(WHITE, 0.03)
		r.box(Vector3(-seg * 0.5 - 0.01, 0.12, -0.05), Vector3(seg * 0.5 + 0.01, 1.0, 0.05), "plastic")
		if i % 2 == 0:
			r.c3([0.36, 0.56, 0.58], 0.08)
			r.box(Vector3(-seg * 0.5 + 0.02, 0.30, -0.062), Vector3(seg * 0.5 - 0.02, 0.90, -0.05), "plastic")
		r.tint(0.14)
		r.box(Vector3(-seg * 0.5 - 0.01, 0.0, -0.01), Vector3(seg * 0.5 + 0.01, 0.12, 0.05), "paint")
		r.c3(MAPLE, 0.06)
		r.box(Vector3(-seg * 0.5 - 0.02, 1.0, -0.16), Vector3(seg * 0.5 + 0.02, 1.045, 0.16), "wood")
		r.c3(WHITE, 0.03)
		r.box(Vector3(-seg * 0.45 - 0.02, 0.72, 0.05), Vector3(seg * 0.45, 0.75, 0.70), "plastic")
		r.solid(Vector3(0, 0.52, 0.02), Vector3(seg + 0.02, 1.04, 0.32))
		if i % 4 == 2:
			Kitchen.monitor(r, Vector3(0, 0.76, 0.32), i == 2)
			Kitchen.chair(r, Vector3(0, 0, 1.25), r.rng.randf_range(120, 250))
		if r.rng.randf() < 0.7:
			r.vary(Color(0.78, 0.76, 0.68), 0.1)
			r.bx(Vector3(r.rng.randf_range(-0.1, 0.1), 0.757, 0.4), Vector3(0.22, 0.012, 0.3), "paint", r.rng.randf() * 90)
		r.pop()


# Clear sheeting hung from the ceiling along x, w wide, taped, with a slit; fogged and torn.
static func _plastic(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.get("h", 3.0)); var slit := float(o.get("slit", 0.0)); var gap := float(o.get("gap", 1.6))
	var runs: Array = [[-w * 0.5, slit - gap * 0.5], [slit + gap * 0.5, w * 0.5]] if gap > 0.0 else [[-w * 0.5, w * 0.5]]
	for q: Array in runs:
		var n := maxi(2, int((float(q[1]) - float(q[0])) / 0.22))
		var last := Vector3(q[0], h, 0)
		for i in range(1, n + 1):
			var p := Vector3(lerpf(q[0], q[1], float(i) / n), h, sin(i * 1.9) * 0.035)
			r.plain()
			for s: Array in [[last, p], [p, last]]:
				r.quad(s[0] - Vector3.UP * (h - 0.02), s[1] - Vector3.UP * (h - 0.02), s[1], s[0], "glass")
			if i % 5 == 2:
				r.vary(Color(0.62, 0.66, 0.64), 0.1)
				r.box(p - Vector3(0.012, h - 0.02, 0.004), p + Vector3(0.012, 0, 0.004), "cloth")
			last = p
		r.vary(Color(0.72, 0.60, 0.12), 0.05)
		r.box(Vector3(q[0], h - 0.05, -0.05), Vector3(q[1], h, 0.05), "cloth")
		r.box(Vector3(q[0], 0.0, -0.05), Vector3(q[1], 0.008, 0.05), "cloth")
		r.solid(Vector3((float(q[0]) + float(q[1])) * 0.5, h * 0.5, 0), Vector3(float(q[1]) - float(q[0]), h, 0.06))
	if gap > 0.0:
		for s: float in [-1.0, 1.0]:
			r.vary(Color(0.72, 0.60, 0.12), 0.05)
			r.box(Vector3(slit + s * gap * 0.5 - 0.02, 0, -0.03), Vector3(slit + s * gap * 0.5 + 0.02, 2.3, 0.03), "cloth")


static func _decon(r: PlaceMesh) -> void:  # a frame you walk through along z: nozzles, a tray, hoses
	r.tint(0.68)
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.7, 0.7]:
			r.pipe(Vector3(x, 0, z), Vector3(x, 2.35, z), 0.025, "alum", 7)
		r.pipe(Vector3(x, 2.35, -0.7), Vector3(x, 2.35, 0.7), 0.025, "alum", 7)
		r.solid(Vector3(x, 1.1, 0), Vector3(0.08, 2.2, 1.5))
		for y: float in [0.6, 1.2, 1.8]:
			r.tint(0.2)
			r.push(Vector3(x, y, 0), 0, 0, 90.0 * signf(x))
			r.turned(Vector3.ZERO, [[0.045, 0.0], [0.03, 0.05], [0.0, 0.05]], "plastic", 9)
			r.pop()
			r.tint(0.68)
	for z: float in [-0.7, 0.0, 0.7]:
		r.pipe(Vector3(-0.85, 2.35, z), Vector3(0.85, 2.35, z), 0.022, "alum", 7)
	r.vary(Color(0.72, 0.58, 0.10), 0.05)
	r.box(Vector3(-0.85, 0.0, -0.8), Vector3(0.85, 0.035, 0.8), "plastic")
	r.tint(0.15, 0.30, 0.18)
	r.tube(PackedVector3Array([Vector3(0.9, 1.8, 0.1), Vector3(1.05, 0.9, 0.3), Vector3(1.0, 0.04, 0.8), Vector3(1.6, 0.03, 1.1)]), 0.018, "rubber", 6)


static func _drum(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 1)):
		var down := r.rng.randf() < 0.15
		r.push(Vector3((i % 3) * 0.66 + r.rng.randf_range(-0.05, 0.05), 0.29 if down else 0.0, (i / 3) * 0.66), r.rng.randf() * 360, 90 if down else 0)
		r.vary(Color(0.70, 0.58, 0.10), 0.1)
		r.turned(Vector3.ZERO, [[0.0, 0.0], [0.28, 0.0], [0.28, 0.29], [0.295, 0.30], [0.28, 0.31], [0.28, 0.58], [0.295, 0.59], [0.28, 0.60], [0.28, 0.86], [0.0, 0.86]], "paint", 16)
		r.tint(0.05)
		r.bx(Vector3(0, 0.45, -0.283), Vector3(0.2, 0.2, 0.004), "paint", 0, 0, 45)
		r.pop()
		if not down:
			r.solid_round(Vector3((i % 3) * 0.66, 0, (i / 3) * 0.66), 0.28, 0.86)


static func _suit(r: PlaceMesh) -> void:  # a protective suit hanging on a wall hook (+z)
	r.vary(Color(0.74, 0.62, 0.14), 0.06)
	r.push(Vector3(0, 0, -0.10))
	r.soft(Vector3(0, 1.28, 0), Vector3(0.52, 0.74, 0.15), 0.07, "cloth")
	r.soft(Vector3(0, 1.80, -0.01), Vector3(0.28, 0.32, 0.18), 0.08, "cloth")
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.33, 1.20, 0), Vector3(0.15, 0.72, 0.12), 0.055, "cloth", 0, 0, s * 7)
		r.soft(Vector3(s * 0.14, 0.58, 0), Vector3(0.21, 0.78, 0.13), 0.06, "cloth", 0, 0, s * 2)
		r.tint(0.06)
		r.soft(Vector3(s * 0.15, 0.13, -0.05), Vector3(0.15, 0.16, 0.30), 0.05, "rubber")
		r.vary(Color(0.74, 0.62, 0.14), 0.06)
	r.plain()
	r.soft(Vector3(0, 1.80, -0.095), Vector3(0.19, 0.17, 0.03), 0.012, "glass_dark")
	r.pop()


# Beds, chairs and cabinets shoved into a doorway w wide (blocks it): the inside is at +z.
static func _barricade(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4))
	r.push(Vector3(-w * 0.12, 0.02, 0.0), 86, 0, 0)
	Clinic._ward_bed(r, {"state": "bare", "crank": 40})
	r.pop()
	r.push(Vector3(w * 0.1, 0.55, 0.45), 95, 62, 0)
	Clinic._ward_bed(r, {"state": "bare", "crank": 10})
	r.pop()
	r.push(Vector3(w * 0.28, 0.0, -0.75), 24)
	r.vary(Color(0.62, 0.62, 0.56), 0.05)
	r.soft(Vector3(0, 0.62, 0), Vector3(0.9, 1.24, 0.45), 0.02, "paint")
	r.pop()
	Kitchen.chair(r, Vector3(-w * 0.32, 0.98, -0.35), 130)
	Kitchen.chair(r, Vector3(-w * 0.1, 0.0, -0.95), 60)
	r.solid(Vector3(0, 1.0, 0), Vector3(w, 2.0, 1.1))


static func _tree(r: PlaceMesh, o: Dictionary) -> void:  # a thin tree in a yard, h high; dead = bare
	var h := float(o.get("h", 6.5))
	var tips: Array = []
	var grow := func(self_ref: Callable, a: Vector3, dir: Vector3, L: float, rad: float, deep: int) -> void:
		var b := a + dir * L
		r.vary(Color(0.42, 0.40, 0.36), 0.1)
		r.tube(PackedVector3Array([a, a.lerp(b, 0.5) + Vector3(r.rng.randf_range(-0.06, 0.06), 0, r.rng.randf_range(-0.06, 0.06)) * L, b]), rad, "wood", 7 if deep < 2 else 5)
		if deep >= 4:
			tips.append(b)
			return
		for i in 2 if deep == 0 else r.rng.randi_range(2, 3):
			var q := Vector3(r.rng.randf_range(-1, 1), r.rng.randf_range(0.1, 0.9), r.rng.randf_range(-1, 1)).normalized()
			self_ref.call(self_ref, b, (dir * 0.9 + q * 0.75).normalized(), L * r.rng.randf_range(0.6, 0.78), rad * 0.6, deep + 1)
	grow.call(grow, Vector3.ZERO, Vector3(0.03, 1, 0.02).normalized(), h * 0.34, 0.11, 0)
	if not bool(o.get("dead", false)):
		for p: Vector3 in tips:
			for i in 9:
				var c := p + Vector3(r.rng.randf_range(-0.45, 0.45), r.rng.randf_range(-0.4, 0.4), r.rng.randf_range(-0.45, 0.45))
				var s := r.rng.randf_range(0.07, 0.14)
				r.vary(Color(0.34, 0.36, 0.12) if r.rng.randf() < 0.75 else Color(0.46, 0.30, 0.10), 0.25)
				var q := Basis.from_euler(Vector3(r.rng.randf() * TAU, r.rng.randf() * TAU, 0))
				r.face([c + q * Vector3(0, -s, 0), c + q * Vector3(-s * 0.6, 0, 0), c + q * Vector3(0, s, 0), c + q * Vector3(s * 0.6, 0, 0)], "cloth", true)
	r.solid_round(Vector3.ZERO, 0.14, 2.5)


static func _crane(r: PlaceMesh) -> void:  # a bronze sandhill crane, wings half open, on a stone
	r.tint(0.56, 0.52, 0.44)
	r.soft(Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 0.9), 0.08, "stone")
	r.solid(Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 0.9))
	var c := Color(0.24, 0.30, 0.22)
	r.vary(c, 0.05)
	for s: float in [-0.08, 0.08]:
		r.tube(PackedVector3Array([Vector3(s, 0.6, 0.02), Vector3(s, 1.0, -0.03), Vector3(s * 0.8, 1.42, 0.04)]), 0.018, "chrome", 6)
	r.push(Vector3(0, 1.55, 0), 0, 12)
	r.loft([[-0.42, 0.02, 0.02], [-0.32, 0.13, 0.12], [-0.05, 0.19, 0.20], [0.2, 0.15, 0.15], [0.45, 0.06, 0.05], [0.7, 0.01, 0.01]], "chrome")
	r.pop()
	r.tube(PackedVector3Array([Vector3(0, 1.66, -0.32), Vector3(0, 1.95, -0.55), Vector3(0, 2.25, -0.52), Vector3(0, 2.42, -0.60)]), 0.035, "chrome", 8)
	r.turned(Vector3(0, 2.40, -0.62), [[0.0, -0.05], [0.055, -0.02], [0.05, 0.05], [0.0, 0.07]], "chrome", 9)
	r.tube(PackedVector3Array([Vector3(0, 2.43, -0.66), Vector3(0, 2.52, -0.88)]), 0.012, "chrome", 5)
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var a := Vector3(s * 0.12, 1.70, 0.15 - i * 0.045)
			var d := Vector3(s * (0.9 + 0.05 * i), 0.85 - i * 0.05, 0.75 - i * 0.12).normalized()
			var L := 0.95 + 0.05 * i
			var x := Vector3(0, 0, 0.05)
			r.vary(c, 0.12)
			r.face([a - x, a + x, a + d * L + x * 0.6, a + d * (L + 0.08)], "chrome", true)


# A white board on a wall (+z); lines = strokes that look like writing (real words: a sign over it).
static func _board(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.8)); var h := float(o.get("h", 1.1)); var y := float(o.get("y", 1.5))
	r.tint(0.62)
	r.box(Vector3(-w * 0.5 - 0.03, y - h * 0.5 - 0.03, -0.03), Vector3(w * 0.5 + 0.03, y + h * 0.5 + 0.03, 0.0), "alum")
	r.tint(0.80, 0.80, 0.76)
	r.box(Vector3(-w * 0.5, y - h * 0.5, -0.035), Vector3(w * 0.5, y + h * 0.5, -0.03), "plastic")
	for i in int(o.get("lines", 0)):
		r.col = [Color(0.10, 0.14, 0.42), Color(0.5, 0.08, 0.08), Color(0.08, 0.08, 0.08)][r.rng.randi() % 3]
		var yy := y + h * 0.36 - i * h * 0.72 / maxi(1, int(o.lines))
		var x := -w * 0.44
		while x < w * (0.1 + 0.3 * r.rng.randf()):
			var L := r.rng.randf_range(0.03, 0.12)
			r.box(Vector3(x, yy, -0.037), Vector3(x + L, yy + 0.016, -0.0355), "paint", false)
			x += L + 0.025


static func _unit(r: PlaceMesh, o: Dictionary) -> void:  # cupboards, a counter with a sink, cupboards over it (wall +z)
	var w := float(o.get("w", 2.4))
	r.steel_unit(Vector3(0, 0, -0.30), Vector3(w, 0.88, 0.58), maxi(1, roundi(w / 0.55)), Color(o.color[0], o.color[1], o.color[2]) if o.has("color") else Color(0.62, 0.44, 0.27), "wood")
	r.c3(WHITE, 0.03)
	r.soft(Vector3(0, 0.90, -0.30), Vector3(w + 0.03, 0.04, 0.62), 0.012, "plastic")
	r.push(Vector3(0, 1.45, -0.18))
	var n := maxi(1, roundi(w / 0.55))
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		var open := r.rng.randf() < 0.22
		r.c3(o.get("color", MAPLE), 0.06)
		r.box(Vector3(x - w / n * 0.5, 0, -0.15), Vector3(x + w / n * 0.5, 0.70, 0.16), "wood")
		if open:
			r.tint(0.06)
			r.bx(Vector3(x, 0.35, -0.155), Vector3(w / n - 0.06, 0.62, 0.006), "paint")
			Goods.row(r, Vector3(x - w / n * 0.4, 0.05, -0.17), w / n * 0.8, 0.06, 0.16, "drugs", 0.4)
		else:
			r.soft(Vector3(x, 0.35, -0.162), Vector3(w / n - 0.02, 0.67, 0.02), 0.005, "wood")
	r.pop()
	if bool(o.get("sink", true)):
		r.tint(0.45)
		r.soft(Vector3(w * 0.25, 0.915, -0.32), Vector3(0.44, 0.02, 0.34), 0.009, "steel")
		r.tint(1)
		r.tube(PackedVector3Array([Vector3(w * 0.25, 0.92, -0.10), Vector3(w * 0.25, 1.18, -0.10), Vector3(w * 0.25, 1.18, -0.26), Vector3(w * 0.25, 1.12, -0.28)]), 0.012, "chrome", 6)


static func _round(r: PlaceMesh, o: Dictionary) -> void:  # a cafe table and its chairs; down = chairs knocked over
	r.tint(0.3)
	r.turned(Vector3.ZERO, [[0.28, 0.0], [0.27, 0.02], [0.04, 0.05], [0.035, 0.70], [0.0, 0.70]], "iron", 14)
	r.c3(o.get("color", MAPLE), 0.06)
	r.turned(Vector3(0, 0.70, 0), [[0.0, 0.0], [0.44, 0.0], [0.455, 0.018], [0.44, 0.036], [0.0, 0.036]], "wood", 22)
	r.solid_round(Vector3.ZERO, 0.42, 0.74)
	var n := int(o.get("n", 3))
	for i in n:
		var a := TAU * i / n + r.rng.randf_range(-0.3, 0.3)
		Kitchen.chair(r, Vector3(sin(a) * 0.78, 0, cos(a) * 0.78), rad_to_deg(a) + r.rng.randf_range(-25, 25))


static func _glass_rail(r: PlaceMesh, o: Dictionary) -> void:  # a glass balustrade along x, w long, broken = panes gone
	var w := float(o.w); var n := maxi(1, roundi(w / 1.4)); var broken: Array = o.get("broken", [])
	for i in n + 1:
		r.tint(0.62)
		r.box(Vector3(-w * 0.5 + w * i / n - 0.02, -0.25, -0.03), Vector3(-w * 0.5 + w * i / n + 0.02, 1.06, 0.03), "alum")
	for i in n:
		if i in broken or float(i) in broken:
			continue
		var a := -w * 0.5 + w * i / n + 0.05; var b := -w * 0.5 + w * (i + 1) / n - 0.05
		r.plain()
		r.quad(Vector3(b, 0.06, 0), Vector3(a, 0.06, 0), Vector3(a, 1.0, 0), Vector3(b, 1.0, 0), "glass")
		r.quad(Vector3(a, 0.06, 0), Vector3(b, 0.06, 0), Vector3(b, 1.0, 0), Vector3(a, 1.0, 0), "glass")
	r.c3(MAPLE, 0.05)
	r.soft(Vector3(0, 1.08, 0), Vector3(w, 0.05, 0.08), 0.018, "wood")
	r.solid(Vector3(0, 0.55, 0), Vector3(w, 1.1, 0.1))


static func _tape(r: PlaceMesh, o: Dictionary) -> void:  # a line of coloured tape on the floor along x, w long, worn; arrow = a head at its +x end
	var w := float(o.w)
	r.c3(o.get("color", [0.62, 0.14, 0.12]))
	var n := maxi(1, int(w / 0.5))
	for i in n:
		if r.rng.randf() < 0.12:
			continue
		r.box(Vector3(-w * 0.5 + w * i / n, 0.002, -0.05), Vector3(-w * 0.5 + w * (i + 0.97) / n, 0.004, 0.05), "paint", false)


static func _planter(r: PlaceMesh, o: Dictionary) -> void:  # a raised bed: low stone edge, dry earth, grass and dead shrubs; w x d
	var w := float(o.w) * 0.5; var d := float(o.d) * 0.5; var h := float(o.get("h", 0.42))
	for q: Array in [[-w, -d, w, -d + 0.22], [-w, d - 0.22, w, d], [-w, -d + 0.22, -w + 0.22, d - 0.22], [w - 0.22, -d + 0.22, w, d - 0.22]]:
		r.c3(o.get("color", [0.60, 0.55, 0.46]), 0.04)
		r.box(Vector3(q[0], 0, q[1]), Vector3(q[2], h, q[3]), "stone")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w * 2.0, h, d * 2.0))
	r.tint(0.22, 0.17, 0.11)
	r.level([-w + 0.2, -d + 0.2, w - 0.2, d - 0.2], h - 0.05, "carpet")
	for i in int(w * d * 4.0 * 11.0):
		r.vary(Color(0.46, 0.42, 0.18) if r.rng.randf() < 0.6 else Color(0.28, 0.32, 0.11), 0.25)
		var p := Vector3(r.rng.randf_range(-w + 0.3, w - 0.3), h - 0.06, r.rng.randf_range(-d + 0.3, d - 0.3))
		var g := r.rng.randf_range(0.18, 0.62)
		var lean := Vector3(r.rng.randf_range(-0.22, 0.22), g, r.rng.randf_range(-0.22, 0.22))
		var side := Vector3(r.rng.randf_range(-1, 1), 0, r.rng.randf_range(-1, 1)).normalized() * 0.016
		r.face([p - side, p + side, p + lean], "cloth", true)


# A flock of folded-metal cranes on wires, w x d wide, hanging from y "top" down to about "low".
static func _flock(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 18)); var top := float(o.get("top", 6.3)); var low := float(o.get("low", 3.9))
	for i in n:
		var t := (i + 0.5) / n
		var p := Vector3((t - 0.5) * float(o.w), lerpf(low, top - 0.7, 0.5 + 0.5 * sin(t * 7.0)) + r.rng.randf_range(-0.2, 0.2), sin(t * 5.0) * float(o.d) * 0.35 + r.rng.randf_range(-0.8, 0.8))
		r.tint(0.5)
		r.pipe(p, Vector3(p.x, top, p.z), 0.003, "chrome", 3)
		r.push(p, float(o.get("yaw", 60.0)) + r.rng.randf_range(-22, 22), r.rng.randf_range(-6, 14), r.rng.randf_range(-10, 10))
		var up := r.rng.randf_range(0.10, 0.42)
		r.vary(Color(0.90, 0.88, 0.80) if i % 4 else Color(0.62, 0.20, 0.12), 0.06)
		var S := 0.62
		for f: Array in [[Vector3(0, 0, -0.30), Vector3(0.05, 0.02, 0), Vector3(0, 0.05, 0.34)], [Vector3(-0.05, 0.02, 0), Vector3(0, 0, -0.30), Vector3(0, 0.05, 0.34)], [Vector3(0, 0.03, -0.12), Vector3(S, up, 0.05), Vector3(0, 0.03, 0.18)], [Vector3(S, up, 0.05), Vector3(S * 1.75, up * 1.1, 0.26), Vector3(0.1, 0.05, 0.16)],
				[Vector3(-S, up, 0.05), Vector3(0, 0.03, -0.12), Vector3(0, 0.03, 0.18)], [Vector3(-S * 1.75, up * 1.1, 0.26), Vector3(-S, up, 0.05), Vector3(-0.1, 0.05, 0.16)], [Vector3(-0.02, 0.0, -0.28), Vector3(0.02, 0.0, -0.28), Vector3(0, 0.07, -0.74)], [Vector3(-0.03, 0.05, 0.3), Vector3(0.03, 0.05, 0.3), Vector3(0, 0.02, 0.66)]]:
			r.face(f, "plastic", true)
		r.pop()


# A bay of a ward behind glass, w wide along its wall (+z), d deep: metal posts, glass on a solid foot, a way in ("gap" wide, its middle "door" from the bay's middle) with a curtain
# pushed aside, a number over it. broken = share of panes that are gone; sides "l" "r" = which side walls it has (a neighbour brings the other).
static func _glass_bay(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w) * 0.5; var d := float(o.get("d", 4.2)); var h := float(o.get("h", 2.5)); var top := float(o.get("top", 3.0))
	var gap := float(o.get("gap", 1.7)); var at := float(o.get("door", 0.0)); var gone := float(o.get("broken", 0.15))
	var runs: Array = [[["x", -d, -1.0], -w, at - gap * 0.5], [["x", -d, -1.0], at + gap * 0.5, w]]
	if str(o.get("sides", "lr")).contains("l"):
		runs.append([["z", -w, -1.0], -d, 0.0])
	if str(o.get("sides", "lr")).contains("r"):
		runs.append([["z", w, 1.0], -d, 0.0])
	for q: Array in runs:
		var f: Array = q[0]
		var L := float(q[2]) - float(q[1])
		if L < 0.15:
			continue
		var n := maxi(1, roundi(L / 1.25))
		r.c3(WHITE, 0.04)
		r.wbox(f, q[1], q[2], 0.0, 0.92, -0.05, 0.05, "plastic")
		r.c3(TEAL, 0.06)
		r.wbox(f, q[1], q[2], 0.90, 0.98, -0.065, 0.065, "plastic")
		for i in n:
			var a := lerpf(q[1], q[2], float(i) / n) + 0.03; var b := lerpf(q[1], q[2], float(i + 1) / n) - 0.03
			if r.rng.randf() >= gone:
				r.plain()
				r.wquad(f, a, b, 0.98, h, 0.0, "glass")
				r.wquad([f[0], f[1], -float(f[2])], a, b, 0.98, h, 0.0, "glass")
			elif r.rng.randf() < 0.6:
				for e in 5:
					r.tint(0.5, 0.58, 0.58)
					r.bx(BarMesh.wall_pt(f[0], f[1], f[2], lerpf(a, b, r.rng.randf()), 0.006, r.rng.randf_range(-0.5, 0.6)), Vector3(r.rng.randf_range(0.04, 0.14), 0.006, r.rng.randf_range(0.03, 0.1)), "plastic", r.rng.randf() * 180)
		r.tint(0.60)
		for i in n + 1:
			var s := lerpf(q[1], q[2], float(i) / n)
			r.wbox(f, s - 0.03, s + 0.03, 0.0, h, -0.04, 0.04, "alum")
		r.wbox(f, q[1], q[2], h, h + 0.09, -0.05, 0.05, "alum")
		var mid := (float(q[1]) + float(q[2])) * 0.5
		r.solid(BarMesh.wall_pt(f[0], f[1], f[2], mid, h * 0.5, 0.0), Vector3(L, h, 0.1) if str(f[0]) == "x" else Vector3(0.1, h, L))
	r.tint(0.60)
	r.wbox(["x", -d, -1.0], at - gap * 0.5, at + gap * 0.5, h, h + 0.09, -0.05, 0.05, "alum")
	for x: float in [-w, w]:
		r.pipe(Vector3(x, h, -d), Vector3(x, top, -d), 0.012, "alum", 5)
	var c: Array = o.get("color", [0.46, 0.60, 0.50])
	var L2 := r.rng.randf_range(0.3, 0.6)
	Clinic._cloth(r, Vector3(at + gap * 0.5, h - 0.02, -d + 0.12), Vector3(at + gap * 0.5 - L2, h - 0.02, -d + 0.12), h - 0.35, Color(c[0], c[1], c[2]))
	Clinic._cloth(r, Vector3(-w + 0.08, h - 0.05, -d + 0.4), Vector3(-w + 0.08, h - 0.05, -d + 0.4 + r.rng.randf_range(0.8, 2.6)), h - 0.4, Color(c[0], c[1], c[2]))
	if o.has("no"):
		r.push(Vector3(at, 0, -d - 0.055))
		_plate(r, {"text": str(o.no), "size": 0.16, "y": h + 0.045 + 0.2, "color": o.get("sign", [0.10, 0.27, 0.29])})
		r.pop()


# Paper fish on threads under a ceiling, folded out of forms; n of them over w x d.
static func _fish(r: PlaceMesh, o: Dictionary) -> void:
	var top := float(o.get("top", 2.98))
	for i in int(o.get("n", 14)):
		var p := Vector3(r.rng.randf_range(-0.5, 0.5) * float(o.w), top - r.rng.randf_range(0.35, 1.05), r.rng.randf_range(-0.5, 0.5) * float(o.d))
		r.tint(0.7)
		r.pipe(p, Vector3(p.x, top, p.z), 0.0015, "plastic", 3)
		r.vary([Color(0.82, 0.80, 0.72), Color(0.42, 0.60, 0.68), Color(0.78, 0.46, 0.22), Color(0.76, 0.70, 0.36)][i % 4], 0.08)
		r.push(p, r.rng.randf() * 360.0, 0, r.rng.randf_range(-12, 12))
		var s := r.rng.randf_range(0.10, 0.17)
		r.face([Vector3(-s, 0, 0), Vector3(-s * 0.3, -s * 0.42, 0.012), Vector3(s * 0.6, 0, 0), Vector3(-s * 0.3, s * 0.42, 0.012)], "plastic", true)
		r.face([Vector3(s * 0.5, 0, 0), Vector3(s, -s * 0.34, 0), Vector3(s, s * 0.34, 0)], "plastic", true)
		r.pop()


# Somebody's place on the floor: a mat, crumpled blankets, a pillow, a bag, cups.
static func _blankets(r: PlaceMesh, o: Dictionary) -> void:
	var cols := [Color(0.40, 0.42, 0.44), Color(0.24, 0.34, 0.46), Color(0.46, 0.28, 0.20), Color(0.50, 0.48, 0.34)]
	r.vary(Color(0.22, 0.30, 0.34), 0.1)
	r.soft(Vector3(0, 0.03, 0), Vector3(0.72, 0.06, 1.85), 0.02, "cloth", r.rng.randf_range(-3, 3))
	r.vary(cols[r.rng.randi() % 4], 0.12)
	r.drape([-0.40, -0.85, 0.36, r.rng.randf_range(-0.1, 0.4)], 0.13, [0.10, 0.11, 0.10, 0.0], "cloth", 0.045)
	r.vary(Color(0.76, 0.74, 0.66), 0.08)
	r.soft(Vector3(r.rng.randf_range(-0.06, 0.06), 0.12, 0.70), Vector3(0.46, 0.12, 0.30), 0.05, "cloth", r.rng.randf_range(-16, 16))
	if bool(o.get("bag", true)):
		r.vary(cols[r.rng.randi() % 4], 0.2)
		r.soft(Vector3(0.62, 0.15, 0.45), Vector3(0.34, 0.30, 0.50), 0.09, "cloth", r.rng.randf_range(-20, 20))
		r.tint(0.08)
		r.tube(PackedVector3Array([Vector3(0.62, 0.28, 0.28), Vector3(0.62, 0.42, 0.40), Vector3(0.62, 0.42, 0.52), Vector3(0.62, 0.28, 0.62)]), 0.014, "cloth", 5)
	for i in r.rng.randi_range(1, 3):
		r.vary(Color(0.80, 0.78, 0.72), 0.1)
		r.turned(Vector3(-0.55 + r.rng.randf_range(-0.1, 0.1), 0.0, -0.3 + i * 0.28), [[0.0, 0.0], [0.028, 0.0], [0.038, 0.09], [0.034, 0.09], [0.026, 0.01]], "plastic", 9)


static func _papers(r: PlaceMesh, o: Dictionary) -> void:  # forms all over a floor, thick in the middle
	var rad := float(o.get("rad", 2.0))
	for i in int(o.get("n", 40)):
		var a := r.rng.randf() * TAU; var q := pow(r.rng.randf(), 0.75) * rad
		r.vary([Color(0.84, 0.83, 0.76), Color(0.84, 0.83, 0.76), Color(0.80, 0.72, 0.50), Color(0.62, 0.74, 0.78)][r.rng.randi() % 4], 0.08)
		r.bx(Vector3(cos(a) * q, 0.004 + 0.0012 * (i % 9), sin(a) * q), Vector3(0.21, 0.0015, 0.29), "paint", r.rng.randf() * 360.0, 0, 0)


# A plate on a wall (+z): dark teal, white capitals, one word group a line ("\\n" between), size = height of the letters.
static func _plate(r: PlaceMesh, o: Dictionary) -> void:
	var rows := str(o.text).split("\n"); var h := float(o.get("size", 0.06)); var y := float(o.get("y", 1.62))
	var w := 0.0
	for t in rows:
		w = maxf(w, t.length() * h * 0.52)
	var H := h * (1.55 * rows.size() + 0.9)
	r.tint(0.62)
	r.soft(Vector3(0, y, -0.008), Vector3(w + h * 1.6, H, 0.016), 0.004, "alum")
	r.c3(o.get("color", [0.10, 0.27, 0.29]), 0.05)
	r.bx(Vector3(0, y, -0.017), Vector3(w + h * 1.3, H - h * 0.3, 0.006), "plastic")
	r.fit = w + h * 0.6
	for i in rows.size():
		if rows[i] != "":
			r.word(rows[i], "oswald", h, Vector3(0, y + (rows.size() * 0.5 - i - 0.5) * h * 1.55, -0.021), 180, Color(0.90, 0.90, 0.84), -1.0, 0.004, 0.0)
	r.fit = 0.0


static func _slats(r: PlaceMesh, o: Dictionary) -> void:  # upright maple slats on a wall (+z), w wide from y0 to y1, dark felt behind
	var w := float(o.w); var y0 := float(o.get("y0", 0.0)); var y1 := float(o.y1); var n := int(w / 0.16)
	r.tint(0.09, 0.095, 0.10)
	r.box(Vector3(-w * 0.5, y0, -0.012), Vector3(w * 0.5, y1, 0.0), "cloth", false)
	for i in n:
		if r.rng.randf() < 0.03:
			continue
		r.c3(MAPLE, 0.10)
		var x := -w * 0.5 + w * (i + 0.5) / n
		r.box(Vector3(x - 0.045, y0, -0.05), Vector3(x + 0.045, y1, -0.012), "wood", false)


static func _dish(r: PlaceMesh) -> void:  # a tall trolley with meal trays
	r.tint(0.66)
	r.soft(Vector3(0, 0.85, 0), Vector3(0.62, 1.42, 0.78), 0.02, "steel")
	r.tint(0.06)
	r.bx(Vector3(0, 0.88, -0.392), Vector3(0.52, 1.24, 0.006), "paint")
	for i in 7:
		if r.rng.randf() < 0.75:
			r.vary(Color(0.52, 0.42, 0.30), 0.1)
			r.soft(Vector3(0, 0.34 + i * 0.17, -0.36 - r.rng.randf() * 0.12), Vector3(0.5, 0.018, 0.36), 0.006, "plastic")
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.32, 0.32]:
			Clinic._wheel(r, Vector3(x, 0.07, z), 0.065)
	r.solid(Vector3(0, 0.8, 0), Vector3(0.62, 1.6, 0.78))
