# PlaceClinic - D-224 the hospital: ward beds with rails and curtains, drip stands, trolleys, wheelchairs, the nurses' station, X-ray viewers, examination table, theatre lamp and
# table, machines on wheels, drug cart, oxygen bottles, waiting-room chairs, cold drawers and the steel table next to them, body bags, a cot row.
# mass = a closed wing or tower of the same house (zone "out"): brick, ribbon windows floor by floor, roof edge; you cannot go in.
# Every piece: front = -z, y 0 = floor. Depends on: PlaceMesh, kitchen.gd (monitor, chair), goods.gd.
extends RefCounted

const Goods := preload("res://tools/landmarks/places/goods.gd")
const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"ward_bed": _ward_bed(r, o)
		"drip": _drip(r)
		"gurney": _gurney(r, o)
		"wheelchair": _wheelchair(r, o)
		"nurse_station": _station(r, o)
		"xray_view": _xray(r, o)
		"exam_table": _exam(r)
		"op_table": _op(r, o)
		"med_machine": _machine(r, o)
		"med_cart": _med_cart(r, o)
		"oxygen": _oxygen(r, o)
		"wait_chairs": _wait(r, o)
		"cold_drawers": _drawers(r, o)
		"body_bag": _bag(r, o)
		"screen_fold": _screen(r)
		"wash_basin": _basin(r)
		"scanner": _scanner(r)
		"mass": _mass(r, o)
		_: return false
	r.plain()
	return true


static func _wheel(r: PlaceMesh, p: Vector3, rad := 0.05) -> void:
	r.tint(0.10)
	r.push(p, r.rng.randf() * 180.0, 0, 90)
	r.turned(Vector3(0, -0.014, 0), [[0.0, 0.0], [rad, 0.004], [rad, 0.024], [0.0, 0.028]], "rubber", 9)
	r.pop()


# A bed with cranked back and side rails; head at +z. curtain: its rail and a cloth half drawn (top = height of the ceiling). state: made | slept | bare.
static func _ward_bed(r: PlaceMesh, o: Dictionary) -> void:
	var st := str(o.get("state", ["made", "slept", "slept", "bare"][r.rng.randi() % 4]))
	var up := float(o.get("crank", r.rng.randf_range(0, 38)))
	r.tint(0.66, 0.66, 0.60)
	for x: float in [-0.43, 0.43]:
		r.pipe(Vector3(x, 0.42, -0.98), Vector3(x, 0.42, 0.98), 0.018, "paint", 6)
		for z: float in [-0.9, 0.9]:
			r.pipe(Vector3(x, 0.10, z), Vector3(x, 0.42, z), 0.016, "chrome", 6)
			_wheel(r, Vector3(x, 0.055, z))
	r.box(Vector3(-0.44, 0.40, -0.98), Vector3(0.44, 0.44, 0.98), "paint")
	r.c3([0.52, 0.38, 0.26])
	r.soft(Vector3(0, 0.72, 1.02), Vector3(0.92, 0.62, 0.04), 0.018, "wood")
	r.soft(Vector3(0, 0.58, -1.02), Vector3(0.92, 0.40, 0.04), 0.018, "wood")
	r.vary(Color(0.58, 0.64, 0.62), 0.06)
	r.soft(Vector3(0, 0.51, -0.36), Vector3(0.86, 0.14, 1.24), 0.05, "cloth")
	r.push(Vector3(0, 0.46, 0.24), 0, -up)
	r.soft(Vector3(0, 0.05, 0.36), Vector3(0.86, 0.14, 0.76), 0.05, "cloth")
	if st != "bare":
		r.vary(Color(0.78, 0.77, 0.70), 0.05)
		r.soft(Vector3(r.rng.randf_range(-0.05, 0.05), 0.17, 0.46), Vector3(0.6, 0.13, 0.36), 0.055, "cloth", r.rng.randf_range(-10, 10))
	r.pop()
	if st == "made" or st == "slept":
		r.vary(Color(0.50, 0.62, 0.60), 0.10)
		if st == "made":
			r.drape([-0.45, -0.97, 0.45, 0.10], 0.60, [0.24, 0.24, 0.0, 0.0])
		else:
			r.drape([-0.44, -0.98, 0.46, -0.28], 0.60, [0.12, 0.30, 0.0, 0.0], "cloth", 0.028)
			var pts := PackedVector3Array()
			for k in 8:
				pts.append(Vector3(lerpf(-0.46, 0.50, k / 7.0), 0.625 - (0.07 if k in [0, 7] else 0.0), -0.27 + 0.05 * sin(k * 1.4)))
			r.tube(pts, 0.05, "cloth", 8)
	if r.rng.randf() < 0.35:
		r.mark(Vector3(0.05, 0.592 if st != "bare" else 0.585, -0.35), Vector3.UP, 0.6, 0.6, 2, r.rng.randf() * 360)
	for s: float in [-1.0, 1.0]:  # rails, one of them down
		var y := 0.0 if r.rng.randf() < 0.7 else -0.24
		r.tint(1)
		r.tube(PackedVector3Array([Vector3(s * 0.48, 0.44 + y, -0.3), Vector3(s * 0.48, 0.80 + y, -0.26), Vector3(s * 0.48, 0.80 + y, 0.46), Vector3(s * 0.48, 0.44 + y, 0.5)]), 0.012, "chrome", 6)
		r.pipe(Vector3(s * 0.48, 0.62 + y, -0.28), Vector3(s * 0.48, 0.62 + y, 0.48), 0.008, "chrome", 5)
	r.solid(Vector3(0, 0.36, 0), Vector3(0.96, 0.72, 2.06))
	if bool(o.get("curtain", false)):
		var top := float(o.get("top", 2.9))
		r.tint(1)
		r.tube(PackedVector3Array([Vector3(-1.1, 2.2, 1.1), Vector3(-1.1, 2.2, -1.2), Vector3(-1.0, 2.2, -1.3), Vector3(1.0, 2.2, -1.3)]), 0.012, "chrome", 6)
		for p: Vector3 in [Vector3(-1.1, 2.2, -1.2), Vector3(1.0, 2.2, -1.3)]:
			r.pipe(p, Vector3(p.x, top, p.z), 0.007, "chrome", 5)
		var L := r.rng.randf_range(0.5, 1.9)
		_cloth(r, Vector3(-1.1, 2.18, 1.1), Vector3(-1.1, 2.18, 1.1 - L), 1.75, Color(0.46, 0.58, 0.54))


# A hanging cloth from a to b, h long, in folds; its hem is torn.
static func _cloth(r: PlaceMesh, a: Vector3, b: Vector3, h: float, c: Color) -> void:
	var n := maxi(3, int(a.distance_to(b) / 0.10))
	var side := (b - a).normalized().cross(Vector3.UP)
	r.vary(c, 0.08)
	var last := a
	var lh := h
	for i in range(1, n + 1):
		var p: Vector3 = a.lerp(b, float(i) / n) + side * (0.045 if i % 2 == 0 else -0.045)
		var hh := h * (r.rng.randf_range(0.6, 0.85) if r.rng.randf() < 0.12 else r.rng.randf_range(0.97, 1.0))
		r.face([last - Vector3.UP * lh, p - Vector3.UP * hh, p, last], "cloth", true)
		last = p
		lh = hh


static func _drip(r: PlaceMesh) -> void:
	r.tint(1)
	for i in 5:
		var a := TAU * i / 5.0
		r.pipe(Vector3(0, 0.10, 0), Vector3(sin(a) * 0.28, 0.06, cos(a) * 0.28), 0.012, "chrome", 5)
		_wheel(r, Vector3(sin(a) * 0.28, 0.035, cos(a) * 0.28), 0.032)
	r.tint(1)
	r.pipe(Vector3(0, 0.08, 0), Vector3(0, 1.95, 0), 0.012, "chrome", 7)
	r.pipe(Vector3(-0.14, 1.92, 0), Vector3(0.14, 1.92, 0), 0.007, "chrome", 5)
	for x: float in [-0.14, 0.14]:
		if r.rng.randf() < 0.7:
			r.col = [Color(0.62, 0.66, 0.60), Color(0.42, 0.10, 0.07), Color(0.62, 0.54, 0.22)][r.rng.randi() % 3]
			r.soft(Vector3(x, 1.76, 0), Vector3(0.11, 0.2, 0.03), 0.014, "plastic", r.rng.randf_range(-20, 20))
			r.tint(0.7)
			r.tube(PackedVector3Array([Vector3(x, 1.66, 0), Vector3(x + 0.05, 1.3, 0.05), Vector3(x * 1.8, 0.9, 0.16), Vector3(x * 2.4, 0.4, 0.2)]), 0.003, "plastic", 3)
	r.tint(0.58, 0.60, 0.56)
	r.soft(Vector3(0, 1.2, -0.06), Vector3(0.14, 0.2, 0.12), 0.02, "plastic")


# A trolley bed; load "" | "sheet" (somebody under a sheet) | "bag".
static func _gurney(r: PlaceMesh, o: Dictionary) -> void:
	var tilt := float(o.get("tilt", 0.0))
	r.push(Vector3(0, 0.29 if tilt != 0.0 else 0.0, 0), 0, 0, tilt)
	r.tint(1)
	for x: float in [-0.28, 0.28]:
		r.pipe(Vector3(x, 0.74, -0.95), Vector3(x, 0.74, 0.95), 0.016, "chrome", 6)
		r.pipe(Vector3(x, 0.16, -0.75), Vector3(x, 0.72, 0.6), 0.012, "chrome", 6)
		r.pipe(Vector3(x, 0.16, 0.75), Vector3(x, 0.72, -0.6), 0.012, "chrome", 6)
		r.pipe(Vector3(x, 0.92, -0.4), Vector3(x, 0.92, 0.6), 0.010, "chrome", 6)
		for z: float in [-0.4, 0.1, 0.6]:
			r.pipe(Vector3(x, 0.74, z), Vector3(x, 0.92, z), 0.008, "chrome", 5)
		for z: float in [-0.75, 0.75]:
			_wheel(r, Vector3(x, 0.08, z), 0.075)
			r.tint(1)
	r.vary(Color(0.12, 0.14, 0.17), 0.1)
	r.soft(Vector3(0, 0.79, 0), Vector3(0.58, 0.09, 1.9), 0.035, "vinyl")
	match str(o.get("load", "")):
		"sheet":
			r.vary(Color(0.78, 0.76, 0.68), 0.04)
			r.push(Vector3(0, 0.83, 0))
			r.loft(_body(1.12, 1.0))
			r.pop()
			r.mark(Vector3(0.03, 1.062, 0.3), Vector3.UP, 0.22, 0.26, 2)
		"bag": _bag(r, {"y": 0.83})
	r.pop()
	r.solid(Vector3(0, 0.45, 0), Vector3(0.66, 0.9, 1.94))


static func _wheelchair(r: PlaceMesh, o: Dictionary) -> void:
	var over := float(o.get("tilt", 0.0))
	r.push(Vector3(0, 0.32 if over != 0.0 else 0.0, 0), 0, 0, over)
	for s: float in [-1.0, 1.0]:
		r.tint(0.12)
		r.push(Vector3(s * 0.31, 0.30, 0.12), 0, 0, 90)
		r.turned(Vector3(0, -0.012, 0), [[0.27, 0.0], [0.30, 0.0], [0.30, 0.024], [0.27, 0.024], [0.27, 0.0]], "rubber", 18)
		r.pop()
		r.tint(1)
		for i in 6:
			var a := PI * i / 6.0
			r.pipe(Vector3(s * 0.31, 0.30 + sin(a) * 0.27, 0.12 + cos(a) * 0.27), Vector3(s * 0.31, 0.30 - sin(a) * 0.27, 0.12 - cos(a) * 0.27), 0.003, "chrome", 3)
		_wheel(r, Vector3(s * 0.26, 0.08, -0.36), 0.08)
		r.tint(1)
		r.tube(PackedVector3Array([Vector3(s * 0.25, 0.14, -0.40), Vector3(s * 0.25, 0.48, -0.26), Vector3(s * 0.25, 0.48, 0.22), Vector3(s * 0.25, 0.94, 0.28), Vector3(s * 0.25, 0.95, 0.40)]), 0.012, "chrome", 6)
		r.pipe(Vector3(s * 0.25, 0.70, 0.24), Vector3(s * 0.25, 0.70, -0.14), 0.010, "chrome", 5)
		r.tint(0.10)
		r.soft(Vector3(s * 0.25, 0.72, 0.02), Vector3(0.05, 0.03, 0.26), 0.012, "vinyl")
		r.soft(Vector3(s * 0.14, 0.10, -0.52), Vector3(0.16, 0.015, 0.14), 0.006, "plastic", 0, 14)
	r.vary(Color(0.10, 0.16, 0.24), 0.1)
	r.soft(Vector3(0, 0.49, -0.02), Vector3(0.48, 0.04, 0.44), 0.016, "vinyl")
	r.soft(Vector3(0, 0.74, 0.27), Vector3(0.48, 0.42, 0.03), 0.012, "vinyl", 0, 6)
	r.pop()
	r.solid(Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.8))


# The desk of a ward: a long counter with a raised front, monitors, folders, chairs. Guests at -z.
static func _station(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 4.4))
	var c: Array = o.get("color", [0.44, 0.31, 0.21])
	r.c3(c)
	r.box(Vector3(-w * 0.5, 0.1, -0.40), Vector3(w * 0.5, 1.06, -0.30), "wood")
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(s * w * 0.5 - 0.04, 0.0, -0.40), Vector3(s * w * 0.5 + 0.04, 1.06, 0.44), "wood")
	for i in roundi(w / 1.1):
		r.c3(c, 0.10)
		var n := roundi(w / 1.1)
		r.soft(Vector3(-w * 0.5 + w * (i + 0.5) / n, 0.56, -0.41), Vector3(w / n - 0.06, 0.8, 0.02), 0.008, "wood")
	r.tint(0.62, 0.66, 0.62)
	r.soft(Vector3(0, 1.08, -0.32), Vector3(w + 0.1, 0.04, 0.34), 0.014, "plastic")
	r.soft(Vector3(0, 0.74, 0.06), Vector3(w - 0.08, 0.035, 0.72), 0.012, "plastic")
	r.solid(Vector3(0, 0.54, 0), Vector3(w + 0.08, 1.08, 0.86))
	for i in maxi(1, int(w / 1.7)):
		Kitchen.monitor(r, Vector3(-w * 0.5 + 0.9 + i * 1.7, 0.76, -0.02), i % 2 == 1)
		Kitchen.chair(r, Vector3(-w * 0.5 + 1.0 + i * 1.7, 0, 0.95), r.rng.randf_range(-60, 60))
	for i in int(w * 2.4):
		r.vary([Color(0.78, 0.76, 0.68), Color(0.70, 0.56, 0.34), Color(0.40, 0.52, 0.56)][r.rng.randi() % 3], 0.1)
		r.bx(Vector3(r.rng.randf_range(-w * 0.46, w * 0.46), 1.102 if i % 3 == 0 else 0.762, -0.32 if i % 3 == 0 else r.rng.randf_range(-0.1, 0.3)), Vector3(0.22, 0.006 + r.rng.randf() * 0.02, 0.30), "paint", r.rng.randf() * 90)


# A light box on the wall with two films, one of them lit.
static func _xray(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 1.62))
	r.tint(0.62, 0.62, 0.58)
	r.soft(Vector3(0, y, -0.05), Vector3(0.98, 0.62, 0.09), 0.012, "steel")
	for i in 2:
		var x := -0.235 + i * 0.47
		r.pic("xray_a" if i == 0 else "xray_b", Vector3(x, y, -0.098), Vector3(0, 0, -1), 0.43, r.rng.randf_range(-3, 3), "", i == int(o.get("lit", 0)))


static func _exam(r: PlaceMesh) -> void:
	r.tint(0.66, 0.66, 0.60)
	r.box(Vector3(-0.30, 0.06, -0.80), Vector3(0.30, 0.66, 0.80), "steel")
	for i in 3:
		r.tint(0.72, 0.72, 0.68)
		r.soft(Vector3(0.302, 0.36, -0.52 + i * 0.52), Vector3(0.02, 0.5, 0.48), 0.008, "steel")
	r.vary(Color(0.20, 0.34, 0.36), 0.08)
	r.soft(Vector3(0, 0.72, -0.22), Vector3(0.68, 0.12, 1.30), 0.045, "vinyl")
	r.soft(Vector3(0, 0.86, 0.62), Vector3(0.68, 0.12, 0.62), 0.045, "vinyl", 0, -32)
	r.tint(0.78, 0.76, 0.68)
	r.bx(Vector3(0.02, 0.785, -0.25), Vector3(0.44, 0.004, 1.2), "paint", 2)
	r.solid(Vector3(0, 0.4, 0), Vector3(0.68, 0.8, 1.7))


# Operating table under its lamp (top = ceiling).
static func _op(r: PlaceMesh, o: Dictionary) -> void:
	var top := float(o.get("top", 3.1))
	r.tint(0.72)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.36, 0.0], [0.34, 0.06], [0.12, 0.12], [0.11, 0.78], [0.0, 0.78]], "steel", 16)
	r.box(Vector3(-0.27, 0.78, -1.0), Vector3(0.27, 0.84, 1.0), "steel")
	for z: Array in [[-0.62, 0.72], [0.12, 0.70], [0.74, 0.46]]:
		r.vary(Color(0.09, 0.10, 0.11), 0.1)
		r.soft(Vector3(0, 0.885, z[0]), Vector3(0.54, 0.08, z[1]), 0.03, "vinyl")
	r.mark(Vector3(0, 0.93, 0.1), Vector3.UP, 0.5, 0.9, 2)
	r.solid(Vector3(0, 0.45, 0), Vector3(0.56, 0.9, 2.0))
	r.tint(0.7)
	r.tube(PackedVector3Array([Vector3(0.5, top, 0.2), Vector3(0.5, top - 0.35, 0.2), Vector3(0.05, 2.30, 0.05), Vector3(0.0, 2.16, 0.0)]), 0.028, "chrome", 8)
	r.push(Vector3(0, 2.05, 0), 20, 16)
	r.tint(0.76, 0.76, 0.72)
	r.turned(Vector3.ZERO, [[0.0, 0.12], [0.18, 0.11], [0.40, 0.03], [0.42, -0.02], [0.39, -0.02]], "steel", 20)
	for i in 6:
		var a := TAU * i / 6.0
		r.tint(0.10)
		r.turned(Vector3(sin(a) * 0.25, -0.03, cos(a) * 0.25), [[0.0, 0.0], [0.085, 0.0], [0.085, 0.05]], "lamp" if i < 2 else "glass_dark", 10)
	r.tint(0.1, 0.1, 0.1)
	r.turned(Vector3(0, -0.02, 0), [[0.0, 0.0], [0.39, 0.0]], "paint", 18)
	r.pop()


# A machine on a stand with a round or flat screen; kind "heart" | "breath" | "scan".
static func _machine(r: PlaceMesh, o: Dictionary) -> void:
	var kind := str(o.get("kind", "heart"))
	r.vary(Color(0.66, 0.67, 0.60), 0.06)
	r.soft(Vector3(0, 0.12, 0), Vector3(0.5, 0.06, 0.5), 0.02, "plastic")
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			_wheel(r, Vector3(x, 0.045, z), 0.04)
	r.vary(Color(0.66, 0.67, 0.60), 0.06)
	if kind == "heart":
		r.pipe(Vector3(0, 0.14, 0), Vector3(0, 1.1, 0), 0.03, "chrome", 8)
		r.soft(Vector3(0, 0.62, 0), Vector3(0.42, 0.16, 0.36), 0.02, "plastic")
	else:
		r.soft(Vector3(0, 0.62, 0), Vector3(0.46, 0.94, 0.44), 0.03, "plastic")
	r.vary(Color(0.60, 0.62, 0.55), 0.06)
	r.soft(Vector3(0, 1.28, 0), Vector3(0.46, 0.36, 0.30), 0.03, "plastic", 0, 6)
	r.push(Vector3(0, 1.28, 0), 0, 6)
	r.box(Vector3(-0.19, -0.10, -0.153), Vector3(0.09, 0.13, -0.150), "screen" if bool(o.get("on", false)) else "glass_dark")
	for i in 4:
		r.c3([[0.6, 0.1, 0.08], [0.7, 0.6, 0.2], [0.2, 0.2, 0.2], [0.2, 0.44, 0.24]][i])
		r.bx(Vector3(0.155, 0.10 - i * 0.055, -0.155), Vector3(0.03, 0.03, 0.02), "plastic")
	r.pop()
	r.tint(0.13)
	for i in 3:
		r.tube(PackedVector3Array([Vector3(0.12 - i * 0.1, 1.12, -0.16), Vector3(0.24 - i * 0.12, 0.7, -0.30), Vector3(0.3 - i * 0.2, 0.3, -0.34), Vector3(0.36 - i * 0.24, 0.02, -0.5 - i * 0.1)]), 0.007, "rubber", 4)
	if kind == "breath":
		r.tint(0.5, 0.6, 0.62)
		r.turned(Vector3(0, 1.48, 0), [[0.0, 0.0], [0.10, 0.0], [0.10, 0.22], [0.06, 0.26], [0.0, 0.26]], "glass", 12)
		r.tint(0.12)
		for i in 5:
			r.turned(Vector3(0, 1.49 + i * 0.035, 0), [[0.05, 0.0], [0.08, 0.016], [0.05, 0.032]], "rubber", 10)
	r.solid(Vector3(0, 0.7, 0), Vector3(0.5, 1.4, 0.46))


# Steel or red chest on wheels with drawers, one open.
static func _med_cart(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.56, 0.12, 0.09])
	r.c3(c)
	r.soft(Vector3(0, 0.55, 0), Vector3(0.66, 0.82, 0.48), 0.02, "paint")
	for i in 5:
		r.c3(c, 0.12)
		r.soft(Vector3(0, 0.24 + i * 0.15, -0.245 - (0.2 if i == 3 else 0.0)), Vector3(0.6, 0.135, 0.02), 0.006, "paint")
		if i == 3:
			r.tint(0.3)
			r.box(Vector3(-0.28, 0.63, -0.44), Vector3(0.28, 0.65, -0.24), "steel")
			Goods.row(r, Vector3(-0.27, 0.65, -0.34), 0.54, 0.08, 0.16, "drugs", 0.7)
		r.tint(1)
		r.pipe(Vector3(-0.1, 0.24 + i * 0.15, -0.27 - (0.2 if i == 3 else 0.0)), Vector3(0.1, 0.24 + i * 0.15, -0.27 - (0.2 if i == 3 else 0.0)), 0.006, "chrome", 5)
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.18, 0.18]:
			_wheel(r, Vector3(x, 0.07, z), 0.065)
	r.tint(0.7)
	r.soft(Vector3(0, 0.98, 0), Vector3(0.7, 0.03, 0.52), 0.012, "steel")
	Goods.row(r, Vector3(-0.3, 0.995, 0.05), 0.6, 0.2, 0.2, "drugs", 0.5)
	r.solid(Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 0.5))


static func _oxygen(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 3)):
		var x := i * 0.27
		r.vary(Color(0.12, 0.34, 0.20), 0.12)
		r.turned(Vector3(x, 0, 0), [[0.0, 0.0], [0.11, 0.0], [0.115, 0.03], [0.115, 1.10], [0.09, 1.22], [0.035, 1.28], [0.035, 1.33], [0.0, 1.33]], "paint", 12)
		r.tint(1)
		r.turned(Vector3(x, 1.33, 0), [[0.0, 0.0], [0.03, 0.0], [0.03, 0.05], [0.055, 0.05], [0.055, 0.08], [0.0, 0.08]], "chrome", 8)
	var n := int(o.get("n", 3))
	r.tint(0.5)
	r.pipe(Vector3(-0.15, 0.8, -0.13), Vector3((n - 1) * 0.27 + 0.15, 0.8, -0.13), 0.006, "iron", 4)
	r.solid(Vector3((n - 1) * 0.135, 0.7, 0), Vector3(n * 0.27, 1.4, 0.26))


# n seats on a beam against a wall (+z).
static func _wait(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 4))
	var c: Array = o.get("color", [0.22, 0.38, 0.42])
	var w := n * 0.58
	r.tint(0.2)
	r.pipe(Vector3(-w * 0.5, 0.36, 0), Vector3(w * 0.5, 0.36, 0), 0.03, "iron", 6)
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * (w * 0.5 - 0.2), 0.01, -0.28), Vector3(s * (w * 0.5 - 0.2), 0.34, 0.0), Vector3(s * (w * 0.5 - 0.2), 0.01, 0.24)]), 0.018, "iron", 6)
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * 0.58
		if r.rng.randf() < 0.12:
			continue
		r.c3(c, 0.14)
		r.soft(Vector3(x, 0.43, -0.04), Vector3(0.50, 0.06, 0.46), 0.026, "vinyl")
		r.soft(Vector3(x, 0.72, 0.20), Vector3(0.50, 0.44, 0.05), 0.022, "vinyl", 0, 9)
	r.solid(Vector3(0, 0.25, 0), Vector3(w, 0.5, 0.5))


# The wall of cold drawers: cols x rows, one pulled out.
static func _drawers(r: PlaceMesh, o: Dictionary) -> void:
	var cols := int(o.get("cols", 4)); var rows := int(o.get("rows", 3))
	var w := cols * 0.80 + 0.12; var h := rows * 0.66 + 0.24
	r.tint(0.62)
	r.box(Vector3(-w * 0.5, 0, -0.10), Vector3(w * 0.5, h, 0.0), "steel")
	var pick := r.rng.randi() % (cols * rows)
	for i in cols:
		for j in rows:
			var c := Vector3(-w * 0.5 + 0.46 + i * 0.80, 0.42 + j * 0.66, -0.115)
			var open: bool = i * rows + j == pick or (o.has("open") and int(o.open) == i * rows + j)
			r.tint(0.72 + r.rng.randf() * 0.06)
			if open:
				r.push(c + Vector3(-0.36, 0, 0), 118)
				r.soft(Vector3(0.36, 0, 0), Vector3(0.72, 0.60, 0.05), 0.014, "steel")
				r.pop()
				r.tint(0.03)
				r.bx(c + Vector3(0, 0, 0.012), Vector3(0.70, 0.58, 0.01), "paint")
				if j < 2:
					r.tint(0.66)
					r.box(c + Vector3(-0.30, -0.20, -1.55), c + Vector3(0.30, -0.16, 0.0), "steel")
					r.push(c + Vector3(0, -0.16, -0.78))
					_bag(r, {"y": 0.0})
					r.pop()
					r.solid(c + Vector3(0, -0.1, -0.78), Vector3(0.62, 0.4, 1.55))
			else:
				r.soft(c, Vector3(0.74, 0.60, 0.05), 0.014, "steel")
				r.tint(1)
				r.pipe(c + Vector3(0.22, 0.12, -0.05), c + Vector3(0.22, -0.12, -0.05), 0.011, "chrome", 6)
				r.tint(0.78, 0.75, 0.66)
				r.bx(c + Vector3(-0.12, 0.16, -0.028), Vector3(0.18, 0.09, 0.003), "paint")
	r.solid(Vector3(0, h * 0.5, -0.06), Vector3(w, h, 0.16))


static func _bag(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 0.0))
	r.vary(Color(0.07, 0.075, 0.08), 0.15)
	r.push(Vector3(0, y, 0))
	r.loft(_body(1.05, 0.92), "vinyl")
	r.tint(0.5)
	r.tube(PackedVector3Array([Vector3(0.01, 0.07, 0.96), Vector3(0.02, 0.172, 0.79), Vector3(0.03, 0.20, 0.42), Vector3(0.0, 0.185, 0.0), Vector3(0.01, 0.155, -0.45), Vector3(0.0, 0.12, -0.80)]), 0.006, "chrome", 4)
	r.pop()


static func _body(wide: float, high: float) -> Array:  # the rings of somebody lying on their back, head at +z
	var out: Array = []
	for q: Array in [[-0.98, 0.02, 0.01], [-0.95, 0.12, 0.15], [-0.86, 0.15, 0.16], [-0.70, 0.15, 0.115], [-0.45, 0.18, 0.165], [-0.25, 0.20, 0.165], [0.0, 0.22, 0.20], [0.20, 0.23, 0.195], [0.42, 0.27, 0.22], [0.56, 0.26, 0.19], [0.65, 0.15, 0.13], [0.72, 0.12, 0.165], [0.82, 0.12, 0.185], [0.92, 0.08, 0.12], [0.97, 0.02, 0.01]]:
		out.append([q[0], float(q[1]) * wide, float(q[2]) * high])
	return out


static func _screen(r: PlaceMesh) -> void:  # a folding screen on wheels, three leaves
	var x := -0.9
	for i in 3:
		var yaw := 24.0 if i % 2 == 0 else -24.0
		r.push(Vector3(x, 0, 0), yaw)
		r.tint(1)
		for q: Array in [[Vector3(0, 0.08, 0), Vector3(0, 1.7, 0)], [Vector3(0.62, 0.08, 0), Vector3(0.62, 1.7, 0)], [Vector3(0, 1.7, 0), Vector3(0.62, 1.7, 0)], [Vector3(0, 0.3, 0), Vector3(0.62, 0.3, 0)]]:
			r.pipe(q[0], q[1], 0.011, "chrome", 6)
		_cloth(r, Vector3(0.02, 1.68, 0), Vector3(0.60, 1.68, 0), 1.36, Color(0.52, 0.62, 0.56))
		r.pop()
		x += 0.62 * cos(deg_to_rad(yaw))
	r.solid(Vector3(-0.05, 0.85, 0), Vector3(1.7, 1.7, 0.12))


static func _basin(r: PlaceMesh) -> void:  # on a wall at +z
	r.tint(0.78, 0.77, 0.72)
	r.soft(Vector3(0, 0.84, -0.22), Vector3(0.56, 0.16, 0.42), 0.05, "plastic")
	r.tint(0.35, 0.34, 0.30)
	r.soft(Vector3(0, 0.915, -0.23), Vector3(0.42, 0.02, 0.28), 0.009, "plastic")
	r.tint(1)
	r.tube(PackedVector3Array([Vector3(0, 0.92, -0.05), Vector3(0, 1.14, -0.06), Vector3(0, 1.16, -0.16), Vector3(0, 1.10, -0.20)]), 0.012, "chrome", 6)
	r.pipe(Vector3(0, 0.76, -0.2), Vector3(0, 0.3, -0.04), 0.02, "chrome", 6)
	r.box(Vector3(-0.28, 1.3, -0.012), Vector3(0.28, 1.9, -0.004), "mirror")
	r.solid(Vector3(0, 0.6, -0.2), Vector3(0.56, 0.7, 0.4))


# The big ring and its sliding table (long axis z, table towards -z).
static func _scanner(r: PlaceMesh) -> void:
	r.vary(Color(0.70, 0.69, 0.62), 0.04)
	var n := 20
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p: Array = []
		for q: Array in [[a0, 0.40, -0.40], [a1, 0.40, -0.40], [a1, 1.02, -0.42], [a0, 1.02, -0.42]]:
			p.append(Vector3(cos(q[0]) * q[1], 1.05 + sin(q[0]) * q[1], q[2]))
		r.face([p[0], p[3], p[2], p[1]], "plastic")
		r.face([p[0] + Vector3(0, 0, 0.8), p[1] + Vector3(0, 0, 0.8), p[2] + Vector3(0, 0, 0.84), p[3] + Vector3(0, 0, 0.84)], "plastic")
		r.face([p[2], p[3], p[3] + Vector3(0, 0, 0.84), p[2] + Vector3(0, 0, 0.84)], "plastic", true)
		r.face([p[0], p[1], p[1] + Vector3(0, 0, 0.8), p[0] + Vector3(0, 0, 0.8)], "plastic", true)
	r.tint(0.30, 0.44, 0.48)
	r.soft(Vector3(0, 0.03, 0), Vector3(1.9, 0.06, 1.1), 0.02, "plastic")
	r.tint(0.62, 0.62, 0.58)
	r.soft(Vector3(0, 0.38, -1.5), Vector3(0.5, 0.74, 1.5), 0.04, "plastic")
	r.vary(Color(0.14, 0.18, 0.22), 0.1)
	r.soft(Vector3(0, 0.80, -1.1), Vector3(0.46, 0.08, 2.3), 0.03, "vinyl")
	r.solid(Vector3(0, 0.45, -1.3), Vector3(0.6, 0.9, 1.9))
	for s: float in [-0.75, 0.75]:
		r.solid(Vector3(s, 1.0, 0), Vector3(0.6, 2.0, 0.86))
	r.solid(Vector3(0, 1.8, 0), Vector3(1.0, 0.5, 0.86))


# rect, y1 = its height, floors, skin [material, colour], band = colour of the strips between the windows, first = foot of the first ribbon.
static func _mass(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var y1 := float(o.y1); var n := int(o.floors)
	var skin: Array = o.get("skin", ["brick", [0.58, 0.44, 0.34]])
	var fh := (y1 - 0.9) / n
	var c := Vector3((float(q[0]) + float(q[2])) * 0.5, 0, (float(q[1]) + float(q[3])) * 0.5)
	r.solid(c + Vector3.UP * y1 * 0.5, Vector3(float(q[2]) - float(q[0]), y1, float(q[3]) - float(q[1])))
	for f: Array in [["x", float(q[1]), -1.0, q[0], q[2]], ["x", float(q[3]), 1.0, q[0], q[2]], ["z", float(q[0]), -1.0, q[1], q[3]], ["z", float(q[2]), 1.0, q[1], q[3]]]:
		var a := float(f[3]); var b := float(f[4])
		var holes: Array = []
		for i in n:
			holes.append([a + 1.4, b - 1.4, i * fh + 1.15, i * fh + 2.75])
		r.c3(skin[1])
		r.wface(f, a, b, -0.6, y1, 0.0, str(skin[0]), holes)
		for h: Array in holes:
			r.tint(0.05)
			r.wquad(f, h[0], h[1], h[2], h[3], -0.30, "paint")
			r.c3(o.get("band", [0.62, 0.58, 0.48]), 0.03)
			r.wbox(f, float(h[0]), float(h[1]), float(h[2]) - 0.14, float(h[2]), -0.3, 0.10, "stone")
			r.wbox(f, float(h[0]), float(h[1]), float(h[3]), float(h[3]) + 0.14, -0.3, 0.05, "stone")
			var m := maxi(2, int((float(h[1]) - float(h[0])) / 1.9))
			for i in m + 1:
				var s := lerpf(h[0], h[1], float(i) / m)
				r.tint(0.34, 0.33, 0.30)
				r.wbox(f, s - 0.04, s + 0.04, h[2], h[3], -0.2, -0.06, "alum")
				if i == m:
					break
				var e := lerpf(h[0], h[1], float(i + 1) / m)
				var roll := r.rng.randf()
				if roll < 0.72:
					r.plain()
					r.wquad(f, s, e, h[2], h[3], -0.13, "glass_dark")
				elif roll < 0.84:  # a drawn blind behind it
					r.vary(Color(0.46, 0.44, 0.36), 0.15)
					r.wquad(f, s, e, float(h[2]) + r.rng.randf_range(0.1, 0.9), h[3], -0.22, "cloth")
				if roll > 0.95:
					for k in 3:
						r.vary(Color(0.44, 0.34, 0.24), 0.2)
						r.wbox(f, s, e, float(h[2]) + 0.15 + k * 0.5, float(h[2]) + 0.42 + k * 0.5, -0.06, -0.02, "plank")
		r.tint(0.36, 0.35, 0.33)
		r.wbox(f, a - 0.05, b + 0.05, y1 - 0.02, y1 + 0.1, -0.3, 0.08, "alum")
	r.tint(0.30, 0.29, 0.28)
	r.level([float(q[0]), float(q[1]), float(q[2]), float(q[3])], y1 - 0.02, "asphalt")
