# PlaceKitchen - D-224 behind the counter: the order counter with registers, menu boards on their beam, fryer bank, griddle, ovens, hoods, the pass with heat lamps, prep tables,
# three-bowl sink, soda fountain, shake machine, walk-in shelves, ice machine, mop corner, manager's desk and safe corner, buffet, pie case, salsa bar.
# Every piece: front = -z (where the user of it stands), y 0 = floor, middle of its foot at the frame. Depends on: PlaceMesh, casino/small.gd, goods.gd.
extends RefCounted

const Small := preload("res://tools/landmarks/casino/small.gd")
const Goods := preload("res://tools/landmarks/places/goods.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"counter": _counter(r, o)
		"register": register(r)
		"menu": _menu(r, o)
		"fryer": _fryer(r, o)
		"griddle": _griddle(r, o)
		"oven": _oven(r, o)
		"pizza_oven": _pizza_oven(r, o)
		"hood": _hood(r, o)
		"pass": _pass(r, o)
		"prep": _prep(r, o)
		"sink3": _sink3(r)
		"soda": _soda(r, o)
		"shake": _shake(r)
		"coffee": _coffee(r)
		"rack": _rack(r, o)
		"ice": _ice(r)
		"mop": _mop(r)
		"manager": _manager(r, o)
		"buffet": _buffet(r, o)
		"pie_case": _pie_case(r, o)
		"tank": _tank(r, o)
		"roller": _roller(r)
		"roast_slicer": _slicer(r)
		"tray_stack": _trays(r, o)
		"steel_table": r.steel_unit(Vector3.ZERO, Vector3(float(o.get("w", 1.2)), 0.92, float(o.get("d", 0.65))), maxi(1, roundi(float(o.get("w", 1.2)) / 0.6)))
		_: return false
	r.plain()
	return true


# Order counter, w long; guests at -z. front [material, colour], top colour, regs = places of registers along x.
static func _counter(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.get("h", 1.05)); var d := float(o.get("d", 0.75))
	var f: Array = o.get("front", ["plastic", [0.55, 0.18, 0.12]])
	r.c3(f[1])
	r.box(Vector3(-w * 0.5, 0.12, -d * 0.5 + 0.03), Vector3(w * 0.5, h - 0.05, d * 0.5 - 0.02), str(f[0]))
	r.tint(0.10)
	r.box(Vector3(-w * 0.5 + 0.02, 0, -d * 0.5 + 0.08), Vector3(w * 0.5 - 0.02, 0.12, d * 0.5 - 0.04), "paint")
	var n := maxi(1, roundi(w / 1.2))
	for i in n:
		var a := lerpf(-w * 0.5, w * 0.5, float(i) / n) + 0.02
		var b := lerpf(-w * 0.5, w * 0.5, float(i + 1) / n) - 0.02
		r.c3(f[1], 0.08)
		r.soft(Vector3((a + b) * 0.5, h * 0.55, -d * 0.5 + 0.022), Vector3(b - a, h - 0.32, 0.03), 0.01, str(f[0]))
	if o.has("stripe"):
		r.c3(o.stripe)
		r.box(Vector3(-w * 0.5, h - 0.24, -d * 0.5 - 0.002), Vector3(w * 0.5, h - 0.12, -d * 0.5 + 0.03), "plastic")
	r.c3(o.get("top", [0.70, 0.66, 0.58]))
	r.soft(Vector3(0, h - 0.025, 0), Vector3(w + 0.06, 0.05, d + 0.08), 0.015, str(o.get("top_mat", "plastic")))
	r.plain()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	for x: Variant in o.get("regs", []):
		r.push(Vector3(float(x), h, 0.05), r.rng.randf_range(-8, 8))
		register(r)
		r.pop()
	if bool(o.get("tips", true)):
		Small.jar(r, Vector3(w * 0.5 - 0.3, h, -0.18), r.rng, 0.4)
		r.pic("sign_cash", Vector3(-w * 0.5 + 0.32, h + 0.09, -0.28), Vector3(0, 0.3, -1).normalized(), 0.26)
	for i in int(w * 1.2):  # cups, papers, wrappers
		litter_bit(r, Vector3(r.rng.randf_range(-w * 0.45, w * 0.45), h, r.rng.randf_range(-0.25, 0.2)))


static func litter_bit(r: PlaceMesh, p: Vector3) -> void:
	var u := r.rng.randf()
	if u < 0.35:
		cup(r, p, r.rng.randf() < 0.3)
	elif u < 0.6:
		r.vary(Color(0.76, 0.70, 0.58), 0.12)
		r.bx(p + Vector3(0, 0.004, 0), Vector3(0.16, 0.003, 0.13), "paint", r.rng.randf() * 360)
	elif u < 0.8:
		r.vary(Color(0.66, 0.16, 0.12), 0.2)
		r.push(p, r.rng.randf() * 360)
		r.face([Vector3(-0.045, 0, -0.02), Vector3(0.045, 0, -0.02), Vector3(0.055, 0.10, -0.035), Vector3(-0.055, 0.10, -0.035)], "plastic", true)
		r.face([Vector3(0.045, 0, 0.02), Vector3(-0.045, 0, 0.02), Vector3(-0.055, 0.08, 0.035), Vector3(0.055, 0.08, 0.035)], "plastic", true)
		r.pop()
	else:
		r.vary(Color(0.72, 0.52, 0.32), 0.2)
		r.push(p, r.rng.randf() * 360)
		r.turned(Vector3.ZERO, [[0.0, 0.0], [0.05, 0.0], [0.058, 0.018], [0.045, 0.045], [0.0, 0.056]], "paint", 9)
		r.pop()


static func cup(r: PlaceMesh, p: Vector3, down := false) -> void:
	r.push(p + Vector3(0, 0.04 if down else 0.0, 0), r.rng.randf() * 360, 0, 90.0 if down else 0.0)
	r.vary([Color(0.80, 0.77, 0.68), Color(0.62, 0.14, 0.11), Color(0.82, 0.66, 0.20)][r.rng.randi() % 3], 0.08)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.032, 0.0], [0.043, 0.135], [0.046, 0.137]], "plastic", 10)
	r.tint(0.84, 0.83, 0.78)
	r.turned(Vector3(0, 0.135, 0), [[0.047, 0.0], [0.047, 0.008], [0.03, 0.014], [0.0, 0.014]], "plastic", 10)
	r.tint(0.7, 0.12, 0.1)
	r.pipe(Vector3(0.01, 0.14, 0), Vector3(0.03, 0.22, 0.01), 0.004, "plastic", 4)
	r.pop()


static func register(r: PlaceMesh) -> void:
	r.tint(0.16, 0.16, 0.17)
	r.soft(Vector3(0, 0.055, 0.02), Vector3(0.40, 0.11, 0.42), 0.012, "plastic")
	r.push(Vector3(0, 0.11, 0.02), 180, 24)
	r.tint(0.2, 0.2, 0.21)
	r.soft(Vector3(0, 0.15, 0), Vector3(0.36, 0.28, 0.045), 0.012, "plastic")
	r.plain()
	r.box(Vector3(-0.155, 0.04, -0.026), Vector3(0.155, 0.26, -0.022), "glass_dark")
	r.pop()
	r.tint(0.16, 0.16, 0.17)
	r.pipe(Vector3(0.16, 0.1, -0.12), Vector3(0.16, 0.32, -0.12), 0.012, "plastic", 6)
	r.soft(Vector3(0.12, 0.35, -0.12), Vector3(0.2, 0.07, 0.05), 0.01, "plastic")
	r.tint(0.5, 0.5, 0.48)
	r.soft(Vector3(-0.27, 0.05, 0.05), Vector3(0.09, 0.1, 0.16), 0.012, "plastic")


# Boards hung from the ceiling over the counter: names of prints, w each, their middle at y; the beam behind.
static func _menu(r: PlaceMesh, o: Dictionary) -> void:
	var list: Array = o.boards
	var w := float(o.get("w", 1.5))
	var y := float(o.get("y", 2.55))
	var W := (w + 0.06) * list.size()
	r.c3(o.get("color", [0.2, 0.15, 0.13]))
	r.soft(Vector3(0, y, 0.05), Vector3(W + 0.12, w / 1.7778 + 0.14, 0.12), 0.02, "paint")
	for i in list.size():
		r.pic(str(list[i]), Vector3(-W * 0.5 + (w + 0.06) * (i + 0.5), y, -0.012), Vector3(0, 0, -1), w, r.rng.randf_range(-4, -1) if r.rng.randf() < 0.18 else 0.0, "", r.rng.randf() < float(o.get("lit", 0.6)))
	for x: float in [-W * 0.42, W * 0.42]:
		r.pipe(Vector3(x, y + 0.3, 0.05), Vector3(x, float(o.get("ceil", 3.2)), 0.05), 0.012, "iron", 5)


static func _grease(r: PlaceMesh, w: float) -> void:
	r.mark(Vector3(0, 0.03, -0.75), Vector3.UP, w + 0.6, 1.1, 14, r.rng.randf() * 20)


static func _fryer(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 3))
	for i in n:
		r.push(Vector3((i - (n - 1) * 0.5) * 0.42, 0, 0))
		r.vary(Color(0.76, 0.75, 0.73), 0.05)
		r.box(Vector3(-0.2, 0.12, -0.38), Vector3(0.2, 0.80, 0.38), "steel")
		r.box(Vector3(-0.2, 0.80, 0.26), Vector3(0.2, 1.18, 0.38), "steel")
		for e: Array in [[-0.2, -0.38, -0.17, 0.26], [0.17, -0.38, 0.2, 0.26], [-0.17, -0.38, 0.17, -0.33]]:
			r.box(Vector3(e[0], 0.80, e[1]), Vector3(e[2], 0.90, e[3]), "steel")
		r.tint(0.16, 0.10, 0.045)  # old oil
		r.box(Vector3(-0.17, 0.78, -0.33), Vector3(0.17, 0.835, 0.26), "bottles")
		for s: float in [-0.085, 0.085]:
			if r.rng.randf() < 0.8:
				r.tint(0.55)
				var up := 0.10 if r.rng.randf() < 0.5 else 0.0
				for e in 5:
					r.pipe(Vector3(s - 0.07, 0.84 + up + e * 0.03, -0.28), Vector3(s - 0.07, 0.84 + up + e * 0.03, 0.12), 0.003, "chrome", 3)
					r.pipe(Vector3(s + 0.07, 0.84 + up + e * 0.03, -0.28), Vector3(s + 0.07, 0.84 + up + e * 0.03, 0.12), 0.003, "chrome", 3)
					r.pipe(Vector3(s - 0.07, 0.84 + up + e * 0.03, -0.28), Vector3(s + 0.07, 0.84 + up + e * 0.03, -0.28), 0.003, "chrome", 3)
				r.tint(0.08)
				r.pipe(Vector3(s, 0.97 + up, -0.28), Vector3(s, 1.03 + up, -0.56), 0.013, "plastic", 6)
				if r.rng.randf() < 0.6:
					for e in 12:
						r.vary(Color(0.30, 0.18, 0.08), 0.3)
						r.bx(Vector3(s + r.rng.randf_range(-0.05, 0.05), 0.90 + up, r.rng.randf_range(-0.24, 0.08)), Vector3(0.012, 0.012, 0.08), "paint", r.rng.randf() * 180, r.rng.randf_range(-30, 30))
		r.tint(0.1)
		r.soft(Vector3(0, 0.62, -0.385), Vector3(0.34, 0.1, 0.02), 0.006, "plastic")
		r.pop()
	r.plain()
	r.solid(Vector3(0, 0.55, 0), Vector3(n * 0.42, 1.1, 0.78))
	_grease(r, n * 0.42)


static func _griddle(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.6))
	r.steel_unit(Vector3.ZERO, Vector3(w, 0.66, 0.78), maxi(2, roundi(w / 0.6)), Color(0.70, 0.69, 0.67))
	r.tint(0.18, 0.165, 0.15)
	r.box(Vector3(-w * 0.5 + 0.03, 0.66, -0.36), Vector3(w * 0.5 - 0.03, 0.88, 0.36), "iron")
	r.tint(0.30, 0.27, 0.25)
	r.box(Vector3(-w * 0.5 + 0.05, 0.88, -0.32), Vector3(w * 0.5 - 0.05, 0.90, 0.34), "steel")
	r.tint(0.66)
	for e: Array in [[-w * 0.5, 0.34, w * 0.5, 0.38, 1.12], [-w * 0.5, -0.30, -w * 0.5 + 0.03, 0.36, 1.05], [w * 0.5 - 0.03, -0.30, w * 0.5, 0.36, 1.05]]:
		r.box(Vector3(e[0], 0.86, e[1]), Vector3(e[2], e[4], e[3]), "steel")
	for i in roundi(w / 0.3):
		r.push(Vector3(-w * 0.5 + 0.2 + i * 0.3, 0.77, -0.36), 0, -90)
		r.tint(0.08)
		r.turned(Vector3.ZERO, [[0.026, 0.0], [0.026, 0.03], [0.0, 0.034]], "plastic", 9)
		r.pop()
	for i in int(w * 4):  # patties nobody turned
		r.vary(Color(0.075, 0.05, 0.035), 0.3)
		r.turned(Vector3(r.rng.randf_range(-w * 0.42, w * 0.42), 0.90, r.rng.randf_range(-0.24, 0.26)), [[0.05, 0.0], [0.055, 0.008], [0.045, 0.016], [0.0, 0.016]], "paint", 9)
	r.tint(0.6)
	r.bx(Vector3(w * 0.2, 0.915, -0.1), Vector3(0.10, 0.004, 0.12), "chrome", 30)
	r.pipe(Vector3(w * 0.2 + 0.03, 0.92, -0.14), Vector3(w * 0.2 + 0.14, 0.95, -0.36), 0.009, "plastic", 5)
	r.plain()
	r.solid(Vector3(0, 0.5, 0), Vector3(w, 1.0, 0.78))
	_grease(r, w)


static func _oven(r: PlaceMesh, o: Dictionary) -> void:
	for lv in int(o.get("n", 2)):
		r.push(Vector3(0, 0.12 + lv * 0.82, 0))
		r.vary(Color(0.72, 0.71, 0.69), 0.04)
		r.soft(Vector3(0, 0.40, 0), Vector3(0.96, 0.80, 0.86), 0.012, "steel")
		for s: float in [-0.225, 0.225]:
			r.tint(0.62)
			r.soft(Vector3(s, 0.36, -0.44), Vector3(0.42, 0.60, 0.03), 0.008, "steel")
			r.box(Vector3(s - 0.13, 0.22, -0.46), Vector3(s + 0.13, 0.52, -0.452), "glass_dark")
			r.pipe(Vector3(s * 0.15, 0.14, -0.49), Vector3(s * 0.15, 0.58, -0.49), 0.012, "chrome", 6)
		r.tint(0.08)
		r.box(Vector3(-0.44, 0.70, -0.44), Vector3(0.44, 0.78, -0.43), "plastic")
		r.pop()
	r.plain()
	r.solid(Vector3(0, 0.9, 0), Vector3(0.96, 1.8, 0.88))


# Conveyor pizza oven: a long steel tunnel on legs, belts sticking out.
static func _pizza_oven(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.7))
	for lv in 2:
		var y := 0.55 + lv * 0.62
		r.vary(Color(0.72, 0.71, 0.69), 0.04)
		r.soft(Vector3(0, y + 0.24, 0), Vector3(w, 0.5, 1.15), 0.02, "steel")
		r.tint(0.03)
		for s: float in [-1.0, 1.0]:
			r.box(Vector3(s * w * 0.5 - 0.006, y + 0.17, -0.42), Vector3(s * w * 0.5 + 0.006, y + 0.29, 0.42), "paint")
			r.tint(0.45)
			for i in 9:
				r.pipe(Vector3(s * (w * 0.5 + 0.02 + i * 0.05), y + 0.2, -0.40), Vector3(s * (w * 0.5 + 0.02 + i * 0.05), y + 0.2, 0.40), 0.005, "chrome", 3)
			for z: float in [-0.42, 0.42]:
				r.box(Vector3(s * w * 0.5 if s > 0 else -w * 0.5 - 0.46, y + 0.17, z - 0.012), Vector3(w * 0.5 + 0.46 if s > 0 else -w * 0.5, y + 0.22, z + 0.012), "steel")
			r.tint(0.03)
		r.tint(0.1)
		r.box(Vector3(w * 0.5 - 0.5, y + 0.1, -0.585), Vector3(w * 0.5 - 0.1, y + 0.4, -0.575), "plastic")
	r.tint(0.4)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.45, 0.45]:
			r.pipe(Vector3(x * (w * 0.5 - 0.1), 0, z), Vector3(x * (w * 0.5 - 0.1), 0.56, z), 0.03, "steel", 7)
	r.tint(0.10, 0.06, 0.04)  # one that has been in for years
	r.turned(Vector3(-w * 0.5 - 0.22, 0.765, 0), [[0.17, 0.0], [0.18, 0.016], [0.14, 0.012], [0.0, 0.014]], "paint", 14)
	r.plain()
	r.solid(Vector3(0, 0.85, 0), Vector3(w + 0.9, 1.7, 1.15))


# Extractor hood over a line, w wide, its lip at 1.95 m, up to the ceiling.
static func _hood(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.get("d", 1.15)); var top := float(o.get("ceil", 3.2))
	var y := 1.98
	r.tint(0.70, 0.69, 0.67)
	var z0 := -d * 0.62; var z1 := d * 0.38
	r.face([Vector3(w * 0.5, y, z0), Vector3(-w * 0.5, y, z0), Vector3(-w * 0.5, y + 0.45, z0), Vector3(w * 0.5, y + 0.45, z0)], "steel", true)
	r.face([Vector3(w * 0.5, y + 0.45, z0), Vector3(-w * 0.5, y + 0.45, z0), Vector3(-w * 0.5, y + 0.75, z1), Vector3(w * 0.5, y + 0.75, z1)], "steel")
	for s: float in [-1.0, 1.0]:
		r.face([Vector3(s * w * 0.5, y, z0), Vector3(s * w * 0.5, y, z1), Vector3(s * w * 0.5, y + 0.75, z1), Vector3(s * w * 0.5, y + 0.45, z0)], "steel", true)
	r.tint(0.24, 0.20, 0.15)  # greasy filters
	var n := maxi(1, roundi(w / 0.5))
	for i in n:
		var x := lerpf(-w * 0.5, w * 0.5, (i + 0.5) / n)
		r.push(Vector3(x, y + 0.24, z1 - 0.32), 0, -38)
		r.soft(Vector3.ZERO, Vector3(w / n - 0.02, 0.5, 0.03), 0.006, "steel")
		r.tint(0.09, 0.075, 0.06)
		for j in 6:
			r.box(Vector3(-w / n * 0.42 + j * w / n * 0.15, -0.22, -0.02), Vector3(-w / n * 0.42 + j * w / n * 0.15 + 0.02, 0.22, -0.016), "paint")
		r.tint(0.24, 0.20, 0.15)
		r.pop()
	r.tint(0.66)
	r.box(Vector3(-0.3, y + 0.6, -0.1), Vector3(0.3, top, 0.4), "steel")
	r.plain()
	for x: float in [-w * 0.3, w * 0.3]:  # vapour-tight lamps
		r.push(Vector3(x, y + 0.42, z0 + 0.3), 0, 180)
		r.turned(Vector3.ZERO, [[0.05, 0.0], [0.06, 0.08], [0.03, 0.14], [0.0, 0.15]], "lamp" if r.rng.randf() < 0.5 else "bottles", 10)
		r.pop()


# The pass between kitchen and counter: slides for wrapped food under heat lamps.
static func _pass(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w)
	r.steel_unit(Vector3.ZERO, Vector3(w, 0.95, 0.8), maxi(2, roundi(w / 0.7)))
	r.tint(0.72)
	for i in 3:
		r.push(Vector3(0, 1.10 + i * 0.30, 0), 0, 8)
		r.box(Vector3(-w * 0.5, 0, -0.38), Vector3(w * 0.5, 0.012, 0.38), "steel")
		for j in roundi(w / 0.14) + 1:
			r.pipe(Vector3(-w * 0.5 + j * 0.14, 0.03, -0.38), Vector3(-w * 0.5 + j * 0.14, 0.03, 0.38), 0.004, "chrome", 3)
		if i < 2:
			for j in int(w * 4):
				if r.rng.randf() < 0.45:
					r.vary([Color(0.80, 0.68, 0.32), Color(0.70, 0.18, 0.12), Color(0.80, 0.77, 0.68)][r.rng.randi() % 3], 0.1)
					r.soft(Vector3(-w * 0.45 + r.rng.randf() * w * 0.9, 0.055, r.rng.randf_range(-0.3, 0.25)), Vector3(0.11, 0.07, 0.11), 0.03, "paint", r.rng.randf() * 90)
			r.tint(0.72)
		r.pop()
	for x: float in [-w * 0.5, w * 0.5]:
		for z: float in [-0.36, 0.36]:
			r.pipe(Vector3(x, 0.95, z), Vector3(x, 1.95, z), 0.014, "chrome", 6)
	r.tint(0.6, 0.2, 0.1)
	r.box(Vector3(-w * 0.5, 1.93, -0.2), Vector3(w * 0.5, 1.97, 0.2), "paint")
	r.plain()
	r.solid(Vector3(0, 1.45, 0), Vector3(w, 1.0, 0.7))


static func _prep(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.8))
	r.tint(0.76)
	r.soft(Vector3(0, 0.89, 0), Vector3(w, 0.04, 0.76), 0.01, "steel")
	r.box(Vector3(-w * 0.5 + 0.05, 0.22, -0.32), Vector3(w * 0.5 - 0.05, 0.245, 0.32), "steel")
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.33, 0.33]:
			r.pipe(Vector3(x * (w * 0.5 - 0.06), 0, z), Vector3(x * (w * 0.5 - 0.06), 0.88, z), 0.02, "steel", 7)
	if bool(o.get("shelf", true)):
		r.box(Vector3(-w * 0.5, 1.42, 0.08), Vector3(w * 0.5, 1.445, 0.38), "steel")
		for x: float in [-w * 0.45, w * 0.45]:
			r.pipe(Vector3(x, 0.9, 0.34), Vector3(x, 1.44, 0.34), 0.014, "steel", 6)
		Goods.row(r, Vector3(-w * 0.46, 1.445, 0.22), w * 0.92, 0.26, 0.28, "mix", 0.6)
	for i in int(w * 2.2):
		var p := Vector3(r.rng.randf_range(-w * 0.44, w * 0.44), 0.91, r.rng.randf_range(-0.3, 0.2))
		match r.rng.randi() % 5:
			0:  # cutting board and a knife
				r.tint(0.78, 0.74, 0.62)
				r.soft(p + Vector3(0, 0.01, 0), Vector3(0.40, 0.018, 0.27), 0.006, "plastic", r.rng.randf_range(-20, 20))
				r.tint(0.7)
				r.bx(p + Vector3(0.05, 0.024, 0), Vector3(0.22, 0.002, 0.035), "chrome", 25)
			1:  # steel inset pans
				r.tint(0.7)
				r.box(p - Vector3(0.09, 0, 0.13), p + Vector3(0.09, 0.10, 0.13), "steel")
				r.vary(Color(0.24, 0.20, 0.09), 0.4)
				r.box(p + Vector3(-0.08, 0.09, -0.12), p + Vector3(0.08, 0.104, 0.12), "carpet")
			2: litter_bit(r, p)
			3: r.can(p, 0.04, 0.22, r.rng.randi() % 32, r.rng.randf() * 360)
			_: r.pack(p, Vector3(0.16, 0.24, 0.07), r.rng.randi() % 64, r.rng.randf_range(-40, 40))
	Goods.row(r, Vector3(-w * 0.44, 0.245, 0), w * 0.88, 0.5, 0.45, "boxes", 0.5)
	r.plain()
	r.solid(Vector3(0, 0.45, 0), Vector3(w, 0.9, 0.76))


static func _sink3(r: PlaceMesh) -> void:
	r.tint(0.74)
	for i in 3:
		var x := -0.62 + i * 0.62
		for e: Array in [[x - 0.29, -0.30, x + 0.29, -0.27], [x - 0.29, 0.27, x + 0.29, 0.30], [x - 0.29, -0.30, x - 0.26, 0.30], [x + 0.26, -0.30, x + 0.29, 0.30]]:
			r.box(Vector3(e[0], 0.52, e[1]), Vector3(e[2], 0.90, e[3]), "steel")
		r.tint(0.16, 0.17, 0.13)
		r.box(Vector3(x - 0.27, 0.54, -0.28), Vector3(x + 0.27, 0.62 + 0.09 * float(i == 1), 0.28), "bottles")
		r.tint(0.74)
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(s * 0.91 if s > 0 else -1.5, 0.87, -0.30), Vector3(1.5 if s > 0 else -0.91, 0.90, 0.30), "steel")
		r.pipe(Vector3(s * 1.42, 0, -0.2), Vector3(s * 1.42, 0.88, -0.2), 0.02, "steel", 6)
		r.pipe(Vector3(s * 0.31, 0, 0.2), Vector3(s * 0.31, 0.6, 0.2), 0.02, "steel", 6)
		r.tube(PackedVector3Array([Vector3(s * 0.31, 0.9, 0.27), Vector3(s * 0.31, 1.16, 0.27), Vector3(s * 0.31, 1.18, 0.12), Vector3(s * 0.31, 1.10, 0.06)]), 0.013, "chrome", 6)
	r.box(Vector3(-1.5, 0.88, 0.29), Vector3(1.5, 1.15, 0.31), "steel")
	r.plain()
	r.solid(Vector3(0, 0.46, 0), Vector3(3.0, 0.92, 0.6))


# Self-service soda fountain on a cabinet with lids, straws and napkins.
static func _soda(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.2))
	r.c3(o.get("color", [0.34, 0.16, 0.12]))
	r.box(Vector3(-w * 0.5, 0.08, -0.34), Vector3(w * 0.5, 0.86, 0.36), "plastic")
	for i in roundi(w / 0.55):
		r.c3(o.get("color", [0.34, 0.16, 0.12]), 0.12)
		r.soft(Vector3(-w * 0.5 + 0.275 + i * 0.55, 0.45, -0.35), Vector3(0.51, 0.66, 0.02), 0.006, "plastic")
	r.tint(0.60, 0.57, 0.52)
	r.soft(Vector3(0, 0.885, 0), Vector3(w + 0.05, 0.05, 0.78), 0.014, "plastic")
	r.tint(0.12, 0.12, 0.13)
	r.soft(Vector3(0.1, 1.30, 0.12), Vector3(1.05, 0.78, 0.44), 0.03, "plastic")
	r.c3(o.get("brand", [0.62, 0.12, 0.10]))
	r.soft(Vector3(0.1, 1.55, -0.11), Vector3(1.0, 0.24, 0.03), 0.01, "plastic")
	r.tint(0.6)
	r.box(Vector3(-0.42, 0.91, -0.24), Vector3(0.62, 0.94, 0.0), "chrome")
	for i in 7:
		var x := -0.34 + i * 0.146
		r.c3([[0.66, 0.1, 0.08], [0.15, 0.4, 0.2], [0.8, 0.5, 0.1], [0.12, 0.2, 0.5], [0.75, 0.72, 0.2], [0.4, 0.2, 0.45], [0.85, 0.83, 0.8]][i], 0.05)
		r.soft(Vector3(x, 1.36, -0.12), Vector3(0.10, 0.12, 0.03), 0.008, "plastic")
		r.tint(0.08)
		r.pipe(Vector3(x, 1.22, -0.16), Vector3(x, 1.10, -0.15), 0.016, "plastic", 6)
		r.box(Vector3(x - 0.02, 1.02, -0.13), Vector3(x + 0.02, 1.11, -0.12), "plastic")
	for i in 3:
		var p := Vector3(-w * 0.5 + 0.18 + 0.13 * i, 0.91, 0.12)
		r.vary(Color(0.80, 0.77, 0.68), 0.1)
		r.turned(p, [[0.045, 0.0], [0.045, 0.22 + 0.08 * i], [0.0, 0.22 + 0.08 * i]], "plastic", 9)
	for i in 5:
		cup(r, Vector3(r.rng.randf_range(-w * 0.45, w * 0.45), 0.91, r.rng.randf_range(-0.3, -0.18)), r.rng.randf() < 0.5)
	r.plain()
	r.solid(Vector3(0, 0.45, 0), Vector3(w, 0.9, 0.74))
	r.solid(Vector3(0.1, 1.3, 0.12), Vector3(1.05, 0.8, 0.44))


static func _shake(r: PlaceMesh) -> void:
	r.tint(0.74)
	r.soft(Vector3(0, 0.78, 0), Vector3(0.5, 1.5, 0.75), 0.02, "steel")
	r.tint(0.1)
	r.box(Vector3(-0.2, 1.12, -0.385), Vector3(0.2, 1.42, -0.375), "plastic")
	r.pic("sign_closed", Vector3(0, 1.26, -0.386), Vector3(0, 0, -1), 0.3, 6)
	for x: float in [-0.12, 0.0, 0.12]:
		r.tint(0.7)
		r.pipe(Vector3(x, 1.02, -0.36), Vector3(x, 1.02, -0.48), 0.02, "chrome", 7)
		r.pipe(Vector3(x, 1.02, -0.47), Vector3(x, 0.92, -0.47), 0.014, "chrome", 6)
	r.box(Vector3(-0.22, 0.74, -0.52), Vector3(0.22, 0.77, -0.36), "chrome")
	r.plain()
	r.solid(Vector3(0, 0.78, 0), Vector3(0.5, 1.55, 0.75))


static func _coffee(r: PlaceMesh) -> void:
	r.tint(0.16)
	for x: float in [-0.24, 0.24]:
		r.soft(Vector3(x, 0.03, 0), Vector3(0.36, 0.05, 0.40), 0.01, "plastic")
		r.soft(Vector3(x, 0.26, 0.14), Vector3(0.34, 0.46, 0.13), 0.02, "plastic")
		r.soft(Vector3(x, 0.44, -0.02), Vector3(0.34, 0.12, 0.34), 0.02, "steel")
		r.tint(0.14, 0.08, 0.04)
		r.turned(Vector3(x, 0.055, -0.05), [[0.0, 0.0], [0.07, 0.0], [0.085, 0.05], [0.06, 0.12], [0.05, 0.15]], "bottles", 12)
		r.tint(0.16)
	r.plain()


# Wire or steel shelf unit, w x h; fill = goods kind.
static func _rack(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.5)); var h := float(o.get("h", 1.9)); var d := float(o.get("d", 0.5)); var n := int(o.get("n", 4))
	r.tint(0.72)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			r.pipe(Vector3(x * (w * 0.5 - 0.015), 0, z * (d * 0.5 - 0.015)), Vector3(x * (w * 0.5 - 0.015), h, z * (d * 0.5 - 0.015)), 0.014, "chrome", 6)
	for i in n:
		var y := 0.12 + (h - 0.3) * i / maxi(1, n - 1)
		r.tint(0.70)
		r.box(Vector3(-w * 0.5, y - 0.02, -d * 0.5), Vector3(w * 0.5, y, d * 0.5), "steel")
		Goods.row(r, Vector3(-w * 0.5 + 0.05, y, 0), w - 0.1, minf(0.36, (h - 0.3) / maxi(1, n - 1) - 0.08), d - 0.08, str(o.get("fill", "mix")), float(o.get("full", 0.55)))
	r.plain()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))


static func _ice(r: PlaceMesh) -> void:
	r.tint(0.70)
	r.soft(Vector3(0, 0.55, 0), Vector3(0.95, 0.95, 0.82), 0.02, "steel")
	r.soft(Vector3(0, 1.42, 0.04), Vector3(0.90, 0.78, 0.72), 0.02, "steel")
	r.tint(0.28, 0.32, 0.36)
	r.push(Vector3(0, 0.88, -0.36), 0, -28)
	r.soft(Vector3.ZERO, Vector3(0.84, 0.42, 0.035), 0.01, "plastic")
	r.pop()
	r.tint(0.12)
	for i in 7:
		r.box(Vector3(-0.32, 1.2 + i * 0.05, -0.325), Vector3(0.32, 1.225 + i * 0.05, -0.318), "paint")
	r.plain()
	r.solid(Vector3(0, 0.9, 0), Vector3(0.95, 1.8, 0.82))


static func _mop(r: PlaceMesh) -> void:
	r.tint(0.60, 0.58, 0.52)
	for e: Array in [[-0.35, -0.35, 0.35, -0.28], [-0.35, 0.28, 0.35, 0.35], [-0.35, -0.35, -0.28, 0.35], [0.28, -0.35, 0.35, 0.35]]:
		r.box(Vector3(e[0], 0, e[1]), Vector3(e[2], 0.3, e[3]), "stone")
	r.tint(0.10, 0.09, 0.07)
	r.box(Vector3(-0.3, 0.02, -0.3), Vector3(0.3, 0.12, 0.3), "bottles")
	r.push(Vector3(0.75, 0, 0.0), 20)
	r.tint(0.80, 0.62, 0.10)
	r.soft(Vector3(0, 0.27, 0), Vector3(0.36, 0.40, 0.46), 0.03, "plastic")
	r.soft(Vector3(0, 0.52, 0.16), Vector3(0.34, 0.2, 0.14), 0.02, "plastic")
	r.tint(0.55, 0.42, 0.28)
	r.pipe(Vector3(0, 0.3, -0.05), Vector3(0.12, 1.5, 0.32), 0.013, "wood", 6)
	for i in 14:
		r.vary(Color(0.42, 0.38, 0.30), 0.2)
		var a := TAU * i / 14.0
		r.tube(PackedVector3Array([Vector3(0, 0.5, -0.05), Vector3(sin(a) * 0.09, 0.42, -0.05 + cos(a) * 0.09), Vector3(sin(a) * 0.12, 0.24, -0.05 + cos(a) * 0.12)]), 0.010, "cloth", 4)
	r.pop()
	r.pic("sign_wet", Vector3(-0.7, 0.31, -0.1), Vector3(0.1, 0.25, -1).normalized(), 0.3)
	r.solid(Vector3(0.75, 0.3, 0), Vector3(0.4, 0.6, 0.5))


# Manager's corner: desk against the wall (+z), monitor, papers, a board, a swivel chair, coat hook.
static func _manager(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.5))
	r.c3(o.get("color", [0.46, 0.34, 0.24]))
	r.soft(Vector3(0, 0.73, 0), Vector3(w, 0.04, 0.68), 0.008, "wood")
	for s: float in [-1.0, 1.0]:
		r.c3(o.get("color", [0.46, 0.34, 0.24]), 0.06)
		r.box(Vector3(s * (w * 0.5 - 0.21) - 0.2, 0.0, -0.3), Vector3(s * (w * 0.5 - 0.21) + 0.2, 0.71, 0.32), "wood")
		for i in 3:
			r.c3(o.get("color", [0.46, 0.34, 0.24]), 0.1)
			r.soft(Vector3(s * (w * 0.5 - 0.21), 0.14 + i * 0.23, -0.31 - (0.12 if i == 1 and s > 0 else 0.0)), Vector3(0.36, 0.2, 0.025), 0.006, "wood")
			r.plain()
			r.pipe(Vector3(s * (w * 0.5 - 0.21) - 0.05, 0.16 + i * 0.23, -0.34), Vector3(s * (w * 0.5 - 0.21) + 0.05, 0.16 + i * 0.23, -0.34), 0.006, "chrome", 5)
	r.solid(Vector3(0, 0.37, 0), Vector3(w, 0.75, 0.68))
	monitor(r, Vector3(-0.1, 0.75, 0.12))
	for i in 9:
		r.vary(Color(0.78, 0.75, 0.66), 0.1)
		r.bx(Vector3(r.rng.randf_range(-w * 0.42, w * 0.42), 0.752 + i * 0.0015, r.rng.randf_range(-0.28, 0.0)), Vector3(0.21, 0.0015, 0.297), "paint", r.rng.randf() * 90)
	cup(r, Vector3(w * 0.36, 0.75, 0.1))
	chair(r, Vector3(0.15, 0, -0.75), r.rng.randf_range(150, 230))


static func monitor(r: PlaceMesh, p: Vector3, crt := false) -> void:
	r.push(p, r.rng.randf_range(-14, 14))
	if crt:
		r.tint(0.62, 0.59, 0.50)
		r.soft(Vector3(0, 0.2, 0.05), Vector3(0.40, 0.36, 0.38), 0.03, "plastic")
		r.box(Vector3(-0.16, 0.07, -0.146), Vector3(0.16, 0.33, -0.14), "glass_dark")
	else:
		r.tint(0.09)
		r.soft(Vector3(0, 0.01, 0), Vector3(0.24, 0.018, 0.18), 0.005, "plastic")
		r.box(Vector3(-0.03, 0.01, 0.03), Vector3(0.03, 0.2, 0.05), "plastic")
		r.soft(Vector3(0, 0.29, 0), Vector3(0.52, 0.32, 0.035), 0.01, "plastic")
		r.box(Vector3(-0.245, 0.145, -0.021), Vector3(0.245, 0.435, -0.0185), "glass_dark")
	r.tint(0.1)
	r.soft(Vector3(0.02, 0.012, -0.24), Vector3(0.43, 0.02, 0.14), 0.006, "plastic", r.rng.randf_range(-10, 10))
	r.pop()


static func chair(r: PlaceMesh, p: Vector3, yaw: float, c := Color(0.14, 0.14, 0.15)) -> void:  # office swivel chair, looks to -z
	r.push(p, yaw)
	r.tint(0.12)
	for i in 5:
		var a := TAU * i / 5.0
		r.pipe(Vector3(0, 0.10, 0), Vector3(sin(a) * 0.27, 0.07, cos(a) * 0.27), 0.02, "plastic", 5)
		r.turned(Vector3(sin(a) * 0.27, 0, cos(a) * 0.27), [[0.0, 0.0], [0.028, 0.02], [0.028, 0.04], [0.0, 0.06]], "rubber", 7)
	r.pipe(Vector3(0, 0.09, 0), Vector3(0, 0.44, 0), 0.03, "chrome", 8)
	r.vary(c, 0.1)
	r.soft(Vector3(0, 0.48, 0), Vector3(0.48, 0.09, 0.46), 0.04, "cloth")
	r.soft(Vector3(0, 0.80, 0.23), Vector3(0.42, 0.50, 0.07), 0.034, "cloth", 0, 8)
	for s: float in [-0.26, 0.26]:
		r.tint(0.1)
		r.tube(PackedVector3Array([Vector3(s * 0.8, 0.46, 0.05), Vector3(s, 0.5, 0.05), Vector3(s, 0.66, 0.05)]), 0.012, "plastic", 5)
		r.soft(Vector3(s, 0.67, 0.0), Vector3(0.05, 0.03, 0.25), 0.012, "plastic")
	r.plain()
	r.solid(Vector3(0, 0.25, 0), Vector3(0.45, 0.5, 0.45))
	r.pop()


# Buffet island with a sneeze guard and wells; what is in them has been in them.
static func _buffet(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w)
	r.c3(o.get("color", [0.40, 0.27, 0.17]))
	r.box(Vector3(-w * 0.5, 0.0, -0.45), Vector3(w * 0.5, 0.82, 0.45), str(o.get("mat", "plank")))
	r.tint(0.72)
	r.soft(Vector3(0, 0.85, 0), Vector3(w + 0.1, 0.05, 1.1), 0.012, "steel")
	var n := roundi(w / 0.56)
	for i in n:
		var x := lerpf(-w * 0.5, w * 0.5, (i + 0.5) / n)
		r.tint(0.05)
		r.box(Vector3(x - 0.24, 0.84, -0.33), Vector3(x + 0.24, 0.878, 0.33), "paint")
		var pizza: bool = i % 2 == 0 and bool(o.get("pizza", true))
		if pizza:
			r.tint(0.5)
			r.turned(Vector3(x, 0.88, 0), [[0.21, 0.0], [0.22, 0.012], [0.0, 0.008]], "steel", 16)
			for s in 8:
				if r.rng.randf() < 0.55:
					slice(r, Vector3(x, 0.89, 0), s * 45.0)
		else:
			r.vary([Color(0.32, 0.20, 0.08), Color(0.20, 0.22, 0.09), Color(0.36, 0.24, 0.12), Color(0.16, 0.09, 0.06)][r.rng.randi() % 4], 0.2)
			for s in 12:
				r.soft(Vector3(x + r.rng.randf_range(-0.18, 0.18), 0.885, r.rng.randf_range(-0.26, 0.26)), Vector3(0.09, 0.04, 0.06), 0.018, "carpet", r.rng.randf() * 180)
	for x: float in [-w * 0.5 + 0.1, 0.0, w * 0.5 - 0.1]:
		r.pipe(Vector3(x, 0.87, 0), Vector3(x, 1.42, 0), 0.018, "chrome", 7)
	r.box(Vector3(-w * 0.5, 1.42, -0.2), Vector3(w * 0.5, 1.45, 0.2), "chrome")
	r.plain()
	for s: float in [-1.0, 1.0]:
		r.face([Vector3(-w * 0.5, 1.12, s * 0.52), Vector3(w * 0.5, 1.12, s * 0.52), Vector3(w * 0.5, 1.43, s * 0.2), Vector3(-w * 0.5, 1.43, s * 0.2)], "glass", true)
	r.box(Vector3(-w * 0.45, 1.405, -0.04), Vector3(w * 0.45, 1.42, 0.04), "tube" if r.rng.randf() < 0.6 else "plastic")
	r.solid(Vector3(0, 0.44, 0), Vector3(w, 0.88, 1.0))
	r.solid(Vector3(0, 1.2, 0), Vector3(w, 0.5, 0.5))


static func slice(r: PlaceMesh, c: Vector3, yaw: float) -> void:
	r.push(c, yaw)
	r.vary(Color(0.52, 0.34, 0.14), 0.15)
	r.face([Vector3(0, 0.012, 0), Vector3(0.075, 0.012, -0.18), Vector3(-0.075, 0.012, -0.18)], "paint", true)
	r.tint(0.40, 0.24, 0.11)
	r.pipe(Vector3(-0.075, 0.012, -0.18), Vector3(0.075, 0.012, -0.18), 0.014, "paint", 5)
	r.tint(0.26, 0.06, 0.04)
	for q: Vector2 in [Vector2(0.01, -0.09), Vector2(-0.025, -0.14), Vector2(0.03, -0.15)]:
		r.turned(Vector3(q.x, 0.013, q.y), [[0.017, 0.0], [0.015, 0.005], [0.0, 0.005]], "paint", 7)
	r.pop()


# Rotating pie case: glass box on a steel foot, shelves of pie.
static func _pie_case(r: PlaceMesh, _o: Dictionary) -> void:
	r.tint(0.66)
	r.box(Vector3(-0.42, 0, -0.42), Vector3(0.42, 0.55, 0.42), "steel")
	r.box(Vector3(-0.45, 1.72, -0.45), Vector3(0.45, 1.86, 0.45), "steel")
	r.box(Vector3(-0.3, 1.70, -0.3), Vector3(0.3, 1.718, 0.3), "tube")
	for x: float in [-0.43, 0.43]:
		for z: float in [-0.43, 0.43]:
			r.pipe(Vector3(x, 0.55, z), Vector3(x, 1.73, z), 0.014, "chrome", 6)
	for i in 4:
		var y := 0.62 + i * 0.28
		r.tint(0.7)
		r.turned(Vector3(0, y, 0), [[0.36, 0.0], [0.36, 0.008], [0.0, 0.008]], "chrome", 20)
		for k in 2:
			if r.rng.randf() < 0.7:
				r.push(Vector3(-0.16 + 0.32 * k, y + 0.01, r.rng.randf_range(-0.1, 0.1)))
				r.tint(0.6)
				r.turned(Vector3.ZERO, [[0.09, 0.0], [0.125, 0.035], [0.12, 0.035], [0.0, 0.01]], "chrome", 14)
				r.vary([Color(0.46, 0.28, 0.12), Color(0.28, 0.12, 0.10), Color(0.62, 0.56, 0.42)][r.rng.randi() % 3], 0.15)
				r.turned(Vector3.ZERO, [[0.115, 0.03], [0.10, 0.055], [0.05, 0.07], [0.0, 0.068]], "carpet", 14)
				r.pop()
	r.plain()
	for f: Array in [[Vector3(0.43, 0.55, -0.43), Vector3(-0.43, 0.55, -0.43)], [Vector3(-0.43, 0.55, 0.43), Vector3(0.43, 0.55, 0.43)], [Vector3(-0.43, 0.55, -0.43), Vector3(-0.43, 0.55, 0.43)], [Vector3(0.43, 0.55, 0.43), Vector3(0.43, 0.55, -0.43)]]:
		r.quad(f[0], f[1], (f[1] as Vector3) + Vector3.UP * 1.17, (f[0] as Vector3) + Vector3.UP * 1.17, "glass")
	r.solid(Vector3(0, 0.93, 0), Vector3(0.9, 1.86, 0.9))


# Lobster tank on a stand, cracked, a hand of green water left.
static func _tank(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.8))
	r.c3(o.get("color", [0.34, 0.22, 0.15]))
	r.box(Vector3(-w * 0.5, 0, -0.36), Vector3(w * 0.5, 0.85, 0.36), "wood")
	r.box(Vector3(-w * 0.5 - 0.03, 1.62, -0.39), Vector3(w * 0.5 + 0.03, 1.74, 0.39), "wood")
	r.tint(0.14, 0.13, 0.12)
	for x: float in [-w * 0.5, w * 0.5]:
		for z: float in [-0.35, 0.35]:
			r.pipe(Vector3(x, 0.85, z), Vector3(x, 1.62, z), 0.018, "iron", 6)
	r.tint(0.10, 0.16, 0.10)
	r.box(Vector3(-w * 0.5 + 0.02, 0.86, -0.34), Vector3(w * 0.5 - 0.02, 1.06, 0.34), "bottles")
	r.tint(0.3, 0.28, 0.2)
	for i in 20:
		r.turned(Vector3(r.rng.randf_range(-w * 0.45, w * 0.45), 1.055, r.rng.randf_range(-0.3, 0.3)), [[0.03, 0.0], [0.02, 0.02], [0.0, 0.025]], "stone", 6)
	r.tint(0.42, 0.12, 0.07)  # one shell, empty
	r.push(Vector3(0.3, 1.07, 0.05), 40)
	for i in 5:
		r.turned(Vector3(0, 0, -0.10 + i * 0.05), [[0.045 - i * 0.004, 0.0], [0.035 - i * 0.003, 0.03], [0.0, 0.04]], "plastic", 8)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.09, 0.02, -0.2), Vector3(0.05, 0.03, 0.11), 0.013, "plastic", s * -20)
	r.pop()
	r.plain()
	for f: Array in [[Vector3(w * 0.5, 0.85, -0.36), Vector3(-w * 0.5, 0.85, -0.36)], [Vector3(-w * 0.5, 0.85, 0.36), Vector3(w * 0.5, 0.85, 0.36)]]:
		r.quad(f[0], f[1], (f[1] as Vector3) + Vector3.UP * 0.77, (f[0] as Vector3) + Vector3.UP * 0.77, "glass")
	r.mark(Vector3(-w * 0.2, 1.3, -0.365), Vector3(0, 0, -1), 0.7, 0.6, 6)
	r.solid(Vector3(0, 0.87, 0), Vector3(w, 1.74, 0.74))


static func _roller(r: PlaceMesh) -> void:  # hot dogs since 1998 (stands on a counter: y 0 = its top)
	r.tint(0.68)
	r.soft(Vector3(0, 0.09, 0), Vector3(0.62, 0.16, 0.44), 0.012, "steel")
	for i in 7:
		r.tint(0.66)
		r.pipe(Vector3(-0.27, 0.19, -0.18 + i * 0.06), Vector3(0.27, 0.19, -0.18 + i * 0.06), 0.016, "chrome", 7)
		if r.rng.randf() < 0.6:
			r.vary(Color(0.22, 0.09, 0.05), 0.25)
			r.pipe(Vector3(-0.2, 0.215, -0.15 + i * 0.06), Vector3(0.02, 0.215, -0.15 + i * 0.06), 0.013, "paint", 6, true)
	r.plain()
	r.face([Vector3(0.31, 0.2, -0.22), Vector3(-0.31, 0.2, -0.22), Vector3(-0.31, 0.42, -0.02), Vector3(0.31, 0.42, -0.02)], "glass", true)


static func _slicer(r: PlaceMesh) -> void:  # stands on a counter
	r.tint(0.7)
	r.soft(Vector3(0, 0.06, 0), Vector3(0.5, 0.1, 0.4), 0.02, "steel")
	r.push(Vector3(0.05, 0.26, 0.05), 0, 0, 90)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.15, 0.004], [0.0, 0.012]], "chrome", 24)
	r.pop()
	r.soft(Vector3(0.14, 0.24, 0.08), Vector3(0.14, 0.26, 0.2), 0.04, "steel")
	r.tint(0.24, 0.10, 0.07)
	r.push(Vector3(-0.12, 0.17, 0), 90, 90)
	r.turned(Vector3(0, -0.12, 0), [[0.0, 0.0], [0.07, 0.01], [0.085, 0.10], [0.07, 0.22], [0.0, 0.24]], "vinyl", 12)
	r.pop()


static func _trays(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 9)):
		r.c3(o.get("color", [0.36, 0.20, 0.13]), 0.08)
		r.bx(Vector3(r.rng.randf_range(-0.01, 0.01), 0.008 + i * 0.014, 0), Vector3(0.42, 0.012, 0.32), "plastic", r.rng.randf_range(-4, 4))
