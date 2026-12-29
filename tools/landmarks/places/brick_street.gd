# PlaceBrickStreet - D-227 what stands on the brick streets of downtown: cast-iron lamp posts with two globes and a banner, benches, bins, bicycle stands, young trees in iron grates,
# planters on the corners that reach out, manholes, a market stall under a tarp, a hand cart, a barricade of whatever the shops had. Front of every piece = -z (to the carriageway),
# y 0 = the paving it stands on (heights come from tools/places/bricks/street.py). Depends on: PlaceMesh, brick_windows.gd (bpic), bars/{fittings, camp}.gd.
extends RefCounted

const Win := preload("res://tools/landmarks/places/brick_windows.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Street := preload("res://tools/landmarks/places/street.gd")
const IRON := [0.13, 0.17, 0.15]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"old_lamp": _lamp(r, o)
		"iron_bench": _bench(r, o)
		"street_bin": _bin(r)
		"bicycle_stand": _rack(r, o)
		"grate_tree": _tree(r, o)
		"corner_bed": _bed(r, o)
		"manhole": _manhole(r)
		"stall": _stall(r, o)
		"hand_cart": _cart(r, o)
		"street_barricade": _barricade(r, o)
		"leaves": _leaves(r, o)
		"alley_bin": _alley_bin(r, o)
		"roof_ladder": _roof_ladder(r, o)
		"wall_vents": _vents(r, o)
		_: return false
	r.zone = "out"
	r.plain()
	return true


# h = height of the arm; lean = degrees; globes = "both" | "one" | "none"; lit; banner = words on the cloth (or ""), torn.
static func _lamp(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var h := float(o.get("h", 4.1)); var lean := float(o.get("lean", 0.0))
	r.push(Vector3.ZERO, 0, lean, lean * 0.4)
	r.c3(IRON, 0.05)
	r.turned(Vector3.ZERO, [[0.25, 0.0], [0.25, 0.10], [0.20, 0.13], [0.20, 0.30], [0.14, 0.40], [0.15, 0.62], [0.10, 0.72], [0.085, 0.80], [0.065, h - 0.35], [0.09, h - 0.32], [0.09, h - 0.24], [0.05, h - 0.20], [0.045, h]], "paint", 12)
	r.zone = "d"
	for i in 8:  # flutes
		var a := TAU * i / 8.0
		r.pipe(Vector3(sin(a) * 0.082, 0.82, cos(a) * 0.082), Vector3(sin(a) * 0.066, h - 0.38, cos(a) * 0.066), 0.012, "paint", 4)
	r.zone = "out"
	var kind := str(o.get("globes", "both"))
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for i in 7:
			var t := i / 6.0
			pts.append(Vector3(s * 0.46 * sin(t * PI * 0.5), h - 0.28 + 0.20 * (1.0 - cos(t * PI)) * 0.5 - 0.10 * sin(t * PI), 0))
		r.c3(IRON, 0.05)
		r.tube(pts, 0.026, "paint", 6)
		var p := Vector3(s * 0.46, h - 0.08, 0)
		r.turned(p, [[0.03, -0.04], [0.09, 0.0], [0.11, 0.05], [0.10, 0.07]], "paint", 10)
		if kind == "none" or (kind == "one" and s < 0.0):
			for i in 4:  # what is left of the glass
				r.tint(0.62, 0.61, 0.55)
				var a := r.rng.randf() * TAU
				var q := Vector3(sin(a) * 0.10, 0.06, cos(a) * 0.10)
				var e := Vector3(cos(a), 0, -sin(a)) * 0.05
				r.face([p + q - e, p + q + e, p + q * 1.25 + Vector3.UP * r.rng.randf_range(0.05, 0.14)], "plastic", true)
			continue
		var lit := bool(o.get("lit", false))
		r.tint(1.0, 0.78, 0.48) if lit else r.tint(0.72, 0.71, 0.64)
		r.turned(p + Vector3.UP * 0.05, [[0.09, 0.0], [0.17, 0.09], [0.195, 0.19], [0.165, 0.30], [0.08, 0.37], [0.0, 0.385]], "bulbs" if lit else "plastic", 12)
		r.c3(IRON, 0.05)
		r.turned(p + Vector3.UP * 0.42, [[0.05, 0.0], [0.03, 0.03], [0.0, 0.10]], "paint", 7)
	r.c3(IRON, 0.05)
	r.turned(Vector3(0, h, 0), [[0.045, 0.0], [0.07, 0.06], [0.03, 0.14], [0.0, 0.24]], "paint", 8)
	var t := str(o.get("banner", ""))
	if t != "":
		var y1 := h - 0.55; var y0 := y1 - 1.45; var torn := float(o.get("torn", 0.0))
		r.c3(IRON)
		r.pipe(Vector3(0.06, y1, 0), Vector3(0.74, y1, 0), 0.012, "paint", 5)
		if torn < 0.6:
			r.pipe(Vector3(0.06, y0, 0), Vector3(0.74, y0, 0), 0.012, "paint", 5)
		var c: Array = o.get("color", [0.34, 0.11, 0.10])
		var n := 6
		for i in n:  # cloth in strips: the lower ones tear off
			var x0 := 0.10 + 0.60 * i / n; var x1 := 0.10 + 0.60 * (i + 1) / n
			var low := y0 + (r.rng.randf_range(0.0, 1.0) * torn * 1.2)
			r.c3(c, 0.10)
			var z0 := 0.02 * sin(i * 1.3); var z1 := 0.02 * sin((i + 1) * 1.3)
			r.face([Vector3(x0, low, z0 * 3.0), Vector3(x1, low + r.rng.randf_range(-0.06, 0.06) * torn, z1 * 3.0), Vector3(x1, y1, z1), Vector3(x0, y1, z0)], "cloth", true)
		r.fit = 0.52
		for s: float in [1.0, -1.0]:
			var lines := t.split("|")
			for i in lines.size():
				r.word(lines[i], "bebas", 0.17, Vector3(0.40, y1 - 0.30 - i * 0.24, 0.045 * s), 0.0 if s > 0.0 else 180.0, Color(0.78, 0.72, 0.56), -1.0, 0.004, 0.0)
		r.fit = 0.0
	r.solid(Vector3(0, h * 0.5, 0), Vector3(0.34, h, 0.34))
	r.pop()


static func _bench(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var gone := int(o.get("gone", -1))
	for i in 7:
		if i == gone or (gone >= 0 and r.rng.randf() < 0.15):
			continue
		var a := [Vector3(0, 0.44, -0.24), Vector3(0, 0.45, -0.12), Vector3(0, 0.45, 0.0), Vector3(0, 0.45, 0.12), Vector3(0, 0.60, 0.21), Vector3(0, 0.72, 0.25), Vector3(0, 0.84, 0.29)][i] as Vector3
		r.vary(Color(0.36, 0.22, 0.14), 0.22)
		r.soft(a, Vector3(1.72, 0.035, 0.10), 0.01, "plank", 0, 0.0 if i < 4 else 72.0)
	for x: float in [-0.74, 0.74]:
		r.c3(IRON, 0.05)
		r.tube(PackedVector3Array([Vector3(x, 0, -0.27), Vector3(x, 0.24, -0.20), Vector3(x, 0.42, -0.25), Vector3(x, 0.42, 0.14), Vector3(x, 0.90, 0.32)]), 0.024, "paint", 6)
		r.tube(PackedVector3Array([Vector3(x, 0, 0.30), Vector3(x, 0.22, 0.18), Vector3(x, 0.42, 0.14)]), 0.024, "paint", 6)
		r.tube(PackedVector3Array([Vector3(x, 0.42, -0.25), Vector3(x, 0.62, -0.27), Vector3(x, 0.66, -0.10), Vector3(x, 0.64, 0.20)]), 0.020, "paint", 6)
	r.solid(Vector3(0, 0.23, 0), Vector3(1.75, 0.46, 0.58))
	r.solid(Vector3(0, 0.68, 0.26), Vector3(1.75, 0.45, 0.12))


static func _bin(r: PlaceMesh) -> void:
	r.zone = "out"
	r.push(Vector3.ZERO, r.rng.randf() * 360)
	r.tint(0.10)
	r.turned(Vector3(0, 0.03, 0), [[0.22, 0.0], [0.23, 0.80], [0.20, 0.80], [0.19, 0.62], [0.0, 0.62]], "plastic", 10)
	for i in 16:
		var a := TAU * i / 16.0
		r.c3(IRON, 0.05)
		r.bx(Vector3(sin(a) * 0.27, 0.45, cos(a) * 0.27), Vector3(0.065, 0.82, 0.012), "paint", rad_to_deg(a))
	r.turned(Vector3(0, 0.84, 0), [[0.29, 0.0], [0.31, 0.03], [0.29, 0.06], [0.22, 0.07], [0.22, 0.0]], "paint", 14)
	r.pop()
	r.solid_round(Vector3.ZERO, 0.29, 0.9)


static func _wheel(r: PlaceMesh, c: Vector3, rad: float, bent := 0.0) -> void:
	var pts := PackedVector3Array()
	for i in 17:
		var a := TAU * i / 16.0
		pts.append(c + Vector3(cos(a) * rad, sin(a) * rad, sin(a * 2.0) * bent))
	r.tint(0.10)
	r.tube(pts, 0.016, "rubber", 5)
	r.zone = "d"
	r.tint(0.55, 0.42, 0.32)
	for i in 8:
		var a := TAU * i / 8.0
		r.pipe(c, c + Vector3(cos(a), sin(a), 0) * rad, 0.003, "chrome", 3)
	r.zone = "out"


# n hoops along x; bikes = how many rust in them.
static func _rack(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var n := int(o.get("n", 3))
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.8
		var pts := PackedVector3Array()
		for k in 9:
			var a := PI * k / 8.0
			pts.append(Vector3(x, 0.55 + 0.28 * sin(a), -0.28 * cos(a)))
		pts.insert(0, Vector3(x, 0, -0.28)); pts.append(Vector3(x, 0, 0.28))
		r.c3(IRON, 0.05)
		r.tube(pts, 0.024, "paint", 6)
		if i < int(o.get("bikes", 1)):
			r.push(Vector3(x + 0.09, 0, 0), 90, 0, 7)
			_wheel(r, Vector3(-0.52, 0.33, 0), 0.32, 0.03 if i % 2 == 0 else 0.0)
			_wheel(r, Vector3(0.52, 0.33, 0), 0.32)
			r.vary([Color(0.40, 0.16, 0.12), Color(0.18, 0.30, 0.34), Color(0.44, 0.38, 0.22)][i % 3], 0.1)
			for q: Array in [[Vector3(-0.52, 0.33, 0), Vector3(-0.40, 0.92, 0)], [Vector3(-0.44, 0.74, 0), Vector3(0.12, 0.72, 0)], [Vector3(-0.44, 0.68, 0), Vector3(0.02, 0.30, 0)], [Vector3(0.14, 0.86, 0), Vector3(0.02, 0.30, 0)], [Vector3(0.12, 0.72, 0), Vector3(0.52, 0.33, 0)], [Vector3(0.02, 0.30, 0), Vector3(0.52, 0.33, 0)]]:
				r.pipe(q[0], q[1], 0.016, "paint", 6)
			r.tint(0.35, 0.3, 0.26)
			r.pipe(Vector3(-0.38, 0.95, -0.27), Vector3(-0.38, 0.95, 0.27), 0.012, "chrome", 5)
			r.tint(0.12)
			r.soft(Vector3(0.16, 0.90, 0), Vector3(0.26, 0.06, 0.13), 0.025, "vinyl")
			r.pop()
	r.solid(Vector3(0, 0.45, 0), Vector3(n * 0.8, 0.9, 0.62))


# A street tree in an iron grate. h = height; leaves 0..1 (0 = dead); cage = the iron guard still stands.
static func _tree(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var h := float(o.get("h", 5.2)); var green := float(o.get("leaves", 0.6))
	r.tint(0.17, 0.12, 0.08)
	r.box(Vector3(-0.62, -0.05, -0.62), Vector3(0.62, 0.006, 0.62), "carpet", false)
	r.zone = "d"
	r.tint(0.34, 0.24, 0.18)
	for k in 4:
		r.push(Vector3.ZERO, 90 * k)
		r.box(Vector3(-0.66, -0.02, -0.66), Vector3(0.66, 0.018, -0.60), "rust")
		for i in 7:
			var z := -0.55 + i * 0.065
			r.box(Vector3(z, -0.02, z), Vector3(-z, 0.014, z + 0.035), "rust", false)
		r.pop()
	r.zone = "out"
	if bool(o.get("cage", false)):
		r.c3(IRON)
		for y: float in [0.25, 1.35]:
			var ring := PackedVector3Array()
			for i in 13:
				ring.append(Vector3(sin(TAU * i / 12.0) * 0.30, y, cos(TAU * i / 12.0) * 0.30))
			r.tube(ring, 0.012, "paint", 4)
		for i in 10:
			var a := TAU * i / 10.0
			r.pipe(Vector3(sin(a) * 0.30, 0.0, cos(a) * 0.30), Vector3(sin(a) * 0.32, 1.45, cos(a) * 0.32), 0.009, "paint", 4)
	var tips: Array = []
	var lean := Vector3(r.rng.randf_range(-0.05, 0.05), 1.0, r.rng.randf_range(-0.05, 0.05))
	_limb(r, Vector3(0, -0.02, 0), lean.normalized(), h * 0.40, 0.085, 0, tips)
	if green > 0.0:
		for p: Vector3 in tips:
			for i in int(44.0 * green):
				var c := p + Vector3(r.rng.randfn(0, 0.36), r.rng.randfn(0, 0.28), r.rng.randfn(0, 0.36))
				var s := r.rng.randf_range(0.055, 0.105)
				var q := Basis.from_euler(Vector3(r.rng.randf_range(-1.2, 1.2), r.rng.randf() * TAU, r.rng.randf_range(-0.6, 0.6)))
				r.vary(Color(0.24, 0.27, 0.10) if r.rng.randf() < 0.62 else Color(0.46, 0.33, 0.12), 0.3)
				r.face([c + q * Vector3(0, 0, -s), c + q * Vector3(-s * 0.6, 0, 0), c + q * Vector3(0, 0, s), c + q * Vector3(s * 0.6, 0, 0)], "cloth", true)
	r.solid(Vector3(0, 1.4, 0), Vector3(0.22, 2.8, 0.22))


static func _limb(r: PlaceMesh, a: Vector3, dir: Vector3, l: float, rad: float, depth: int, tips: Array) -> void:
	var mid := a + dir * l * 0.5 + Vector3(r.rng.randf_range(-0.05, 0.05), 0, r.rng.randf_range(-0.05, 0.05)) * l
	var b := a + dir * l
	r.vary(Color(0.30, 0.25, 0.20), 0.12)
	r.pipe(a, mid, rad, "wood", 7 if depth == 0 else 5)
	r.pipe(mid, b, rad * 0.86, "wood", 7 if depth == 0 else 4)
	if depth >= 3:
		tips.append(b)
		return
	var n := 3 if depth < 2 else 2
	var turn := r.rng.randf() * TAU
	for i in n:
		var side := Vector3(sin(turn + TAU * i / n), 0, cos(turn + TAU * i / n))
		var d := (dir * r.rng.randf_range(0.7, 1.0) + side * r.rng.randf_range(0.45, 0.8) + Vector3.UP * 0.25).normalized()
		_limb(r, b - dir * 0.03, d, l * r.rng.randf_range(0.58, 0.74), rad * 0.62, depth + 1, tips)


# A limestone bed on a corner that reaches out, w x d; dry stalks and grass, a shrub or two.
static func _bed(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var w := float(o.get("w", 2.8)); var d := float(o.get("d", 1.5)); var h := 0.48
	for q: Array in [[-w * 0.5, -d * 0.5, w * 0.5, -d * 0.5 + 0.22], [-w * 0.5, d * 0.5 - 0.22, w * 0.5, d * 0.5], [-w * 0.5, -d * 0.5 + 0.22, -w * 0.5 + 0.22, d * 0.5 - 0.22], [w * 0.5 - 0.22, -d * 0.5 + 0.22, w * 0.5, d * 0.5 - 0.22]]:
		r.vary(Color(0.46, 0.28, 0.21), 0.06)
		r.box(Vector3(q[0], -0.1, q[1]), Vector3(q[2], h - 0.08, q[3]), "brick", false)
		r.vary(Color(0.64, 0.59, 0.48), 0.06)
		r.soft(Vector3((float(q[0]) + float(q[2])) * 0.5, h - 0.03, (float(q[1]) + float(q[3])) * 0.5), Vector3(float(q[2]) - float(q[0]) + 0.05, 0.10, float(q[3]) - float(q[1]) + 0.05), 0.02, "stone")
	r.tint(0.18, 0.13, 0.09)
	r.box(Vector3(-w * 0.5 + 0.2, 0.3, -d * 0.5 + 0.2), Vector3(w * 0.5 - 0.2, h - 0.10, d * 0.5 - 0.2), "carpet", false)
	for i in int(w * d * 24.0):
		var p := Vector3(r.rng.randf_range(-w * 0.5 + 0.28, w * 0.5 - 0.28), h - 0.11, r.rng.randf_range(-d * 0.5 + 0.28, d * 0.5 - 0.28))
		var tall := r.rng.randf_range(0.18, 0.75) * (1.0 if i % 5 == 0 else 0.6)
		var to := p + Vector3(r.rng.randf_range(-0.22, 0.22), tall, r.rng.randf_range(-0.22, 0.22))
		r.vary(Color(0.45, 0.38, 0.19) if i % 3 > 0 else Color(0.26, 0.29, 0.12), 0.25)
		var e := Vector3(r.rng.randf_range(-1, 1), 0, r.rng.randf_range(-1, 1)).normalized() * 0.018
		r.face([p - e, p + e, to], "cloth", true)
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))


static func _manhole(r: PlaceMesh) -> void:
	r.zone = "out"
	r.tint(0.42, 0.40, 0.37)
	r.turned(Vector3(0, -0.03, 0), [[0.47, 0.0], [0.46, 0.036], [0.36, 0.037]], "concrete", 18)
	r.tint(0.34, 0.26, 0.21)
	r.turned(Vector3(0, -0.03, 0), [[0.36, 0.037], [0.35, 0.041], [0.0, 0.041]], "rust", 18)
	r.zone = "d"
	for i in 5:
		for k in 5:
			if Vector2(i - 2, k - 2).length() < 2.4:
				r.box(Vector3(-0.27 + i * 0.12, 0.010, -0.27 + k * 0.12), Vector3(-0.21 + i * 0.12, 0.016, -0.21 + k * 0.12), "rust", false)


# A market stall: a table of doors on trestles, a tarp on poles (color), goods on it, a hand-written price board. w x 2.2 m, the seller stands at +z.
static func _stall(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var w := float(o.get("w", 2.8)); var c: Array = o.get("color", [0.18, 0.28, 0.36])
	r.vary(Color(0.40, 0.31, 0.22), 0.1)
	r.box(Vector3(-w * 0.5, 0.80, -0.45), Vector3(w * 0.5, 0.845, 0.40), "plank")
	for x: float in [-w * 0.5 + 0.3, w * 0.5 - 0.3]:
		for s: float in [-1.0, 1.0]:
			r.pipe(Vector3(x, 0, s * 0.36), Vector3(x, 0.80, s * 0.08), 0.025, "wood", 5)
	r.solid(Vector3(0, 0.42, 0), Vector3(w, 0.85, 0.85))
	r.tint(0.42, 0.36, 0.28)
	for q: Array in [[-1, -1, 2.35], [1, -1, 2.25], [-1, 1, 1.95], [1, 1, 2.0]]:
		r.pipe(Vector3(q[0] * w * 0.52, 0, q[1] * 1.05), Vector3(q[0] * w * 0.52, q[2], q[1] * 1.05), 0.028, "wood", 6)
	var nx := 6; var nz := 4
	var P := func(i: int, k: int) -> Vector3:
		var u := float(i) / nx; var v := float(k) / nz
		return Vector3(lerpf(-w * 0.56, w * 0.56, u), lerpf(lerpf(2.35, 2.25, u), lerpf(1.95, 2.0, u), v) - 0.16 * sin(u * PI) * sin(v * PI), lerpf(-1.12, 1.12, v))
	for i in nx:
		for k in nz:
			r.c3(c, 0.05)
			r.face([P.call(i, k + 1), P.call(i + 1, k + 1), P.call(i + 1, k), P.call(i, k)], "cloth", true)
	r.zone = "d"
	for i in int(w * 5.0):
		var x := -w * 0.45 + r.rng.randf() * w * 0.9; var z := r.rng.randf_range(-0.36, 0.28)
		match i % 4:
			0: r.can(Vector3(x, 0.845, z), 0.04, 0.11, r.rng.randi() % 24)
			1: r.pack(Vector3(x, 0.845, z), Vector3(0.14, 0.2, 0.06), r.rng.randi() % 24, r.rng.randf() * 60)
			2:
				r.vary(Color(0.5, 0.38, 0.26), 0.3)
				r.soft(Vector3(x, 0.885, z), Vector3(0.22, 0.08, 0.16), 0.02, "cloth", r.rng.randf() * 90)
			3:
				r.vary(Color(0.45, 0.5, 0.46), 0.2)
				r.turned(Vector3(x, 0.845, z), [[0.035, 0.0], [0.035, 0.14], [0.014, 0.18], [0.014, 0.22]], "bottles", 7)
	r.zone = "out"
	r.vary(Color(0.34, 0.26, 0.18), 0.1)
	r.box(Vector3(-0.42, 0.40, -0.50), Vector3(0.42, 0.76, -0.465), "plank")
	r.fit = 0.76
	r.word(str(o.get("text", "FAIR PRICES")), "marker", 0.13, Vector3(0, 0.62, -0.506), 180, Color(0.80, 0.76, 0.64), -1.0, 0.003, 0.0)
	r.word(str(o.get("two", "CAPS OR CANS")), "marker", 0.09, Vector3(0, 0.47, -0.506), 180, Color(0.80, 0.76, 0.64), -1.0, 0.003, 0.0)
	r.fit = 0.0


static func _cart(r: PlaceMesh, o: Dictionary) -> void:  # two bicycle wheels, a box, two handles; loaded with bags
	r.zone = "out"
	for s: float in [-1.0, 1.0]:
		r.push(Vector3(s * 0.52, 0.33, 0), 90)
		_wheel(r, Vector3.ZERO, 0.33)
		r.pop()
	r.push(Vector3(0, 0.33, 0), 0, float(o.get("tip", 9.0)))
	for q: Array in [[Vector3(0, 0.10, 0), Vector3(0.92, 0.04, 1.4)], [Vector3(-0.45, 0.28, 0), Vector3(0.03, 0.34, 1.4)], [Vector3(0.45, 0.28, 0), Vector3(0.03, 0.34, 1.4)], [Vector3(0, 0.28, 0.69), Vector3(0.92, 0.34, 0.03)], [Vector3(0, 0.28, -0.69), Vector3(0.92, 0.34, 0.03)]]:
		r.vary(Color(0.42, 0.32, 0.22), 0.15)
		r.bx(q[0], q[1], "plank")
	for x: float in [-0.40, 0.40]:
		r.pipe(Vector3(x, 0.12, -0.7), Vector3(x, 0.18, -1.6), 0.022, "wood", 6)
	for i in 6:
		r.vary([Color(0.45, 0.38, 0.27), Color(0.24, 0.30, 0.24), Color(0.38, 0.22, 0.18)][i % 3], 0.15)
		F.blob(r, Vector3(-0.22 + 0.44 * (i % 2), 0.40 + 0.10 * (i / 4), -0.45 + 0.45 * (i % 3)), Vector3(0.24, 0.17, 0.25), "cloth", 0, i * 40)
	r.pop()
	r.solid(Vector3(0, 0.5, 0), Vector3(1.1, 0.9, 1.5))


# w m along x: house doors, pallets, tyres, planks, roof iron, a row of sandbags before it, timber props behind, wire on top. text = paint on the front.
static func _barricade(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var w := float(o.w); var x := -w * 0.5; var i := 0
	while x < w * 0.5 - 0.3:
		var u := minf(r.rng.randf_range(1.2, 1.8), w * 0.5 - x); var h := r.rng.randf_range(1.15, 1.75)
		var m := x + u * 0.5; var kind := [4, 3, 1, 2, 0][(i + int(o.get("first", 0))) % 5] as int
		match kind:
			0:
				r.vary([Color(0.44, 0.16, 0.13), Color(0.22, 0.32, 0.36), Color(0.52, 0.48, 0.38)][(i / 4) % 3], 0.1)
				r.bx(Vector3(m, h * 0.5, 0), Vector3(u, h, 0.05), "corrugated", r.rng.randf_range(-5, 5), r.rng.randf_range(-10, -3))
			1:
				for k in 4:
					r.tint(0.09)
					r.turned(Vector3(m + r.rng.randf_range(-0.06, 0.06), k * 0.21, 0.05), [[0.20, 0.0], [0.33, 0.01], [0.35, 0.10], [0.33, 0.20], [0.20, 0.21]], "rubber", 14)
			2:
				for k in 5:
					r.vary(Color(0.40, 0.31, 0.22), 0.25)
					r.bx(Vector3(m, 0.18 + k * 0.27, r.rng.randf_range(-0.04, 0.04)), Vector3(u + 0.3, 0.2, 0.05), "plank", r.rng.randf_range(-3, 3), 0, r.rng.randf_range(-7, 7))
			3:  # pallets on edge, leaning
				for k in 2:
					r.push(Vector3(m - u * 0.25 + k * u * 0.5, 0.02, 0.10 - k * 0.14), r.rng.randf_range(-9, 9), -78.0)
					Street.pallets(r, 1)
					r.pop()
			4:  # house doors nailed to a beam
				var cl := [Color(0.42, 0.18, 0.14), Color(0.62, 0.58, 0.48), Color(0.22, 0.30, 0.30)]
				for k in 2:
					var x0 := m - u * 0.25 + k * u * 0.5
					r.vary(cl[(i + k) % 3], 0.08)
					r.push(Vector3(x0, 0.0, 0.0), r.rng.randf_range(-4, 4), -8, r.rng.randf_range(-3, 3))
					r.box(Vector3(-0.42, 0.0, -0.025), Vector3(0.42, 1.98, 0.025), "paint")
					for y: float in [0.22, 1.08]:
						r.box(Vector3(-0.30, y, -0.04), Vector3(0.30, y + 0.68, -0.022), "paint")
					r.tint(0.6, 0.5, 0.3)
					r.turned(Vector3(0.34, 0.98, -0.07), [[0.0, -0.03], [0.03, 0.0], [0.0, 0.03]], "chrome", 7)
					r.pop()
		r.vary(Color(0.36, 0.28, 0.20), 0.15)
		r.pipe(Vector3(m, h * 0.8, 0.06), Vector3(m + 0.1, 0, 1.0), 0.05, "wood", 6)
		x += u; i += 1
	r.tint(0.45, 0.36, 0.30)
	var pts := PackedVector3Array()
	for k in int(w * 9.0):
		pts.append(Vector3(-w * 0.5 + k / 9.0, 1.62 + 0.16 * sin(k * 1.7), 0.16 * cos(k * 1.7)))
	r.zone = "d"
	r.tube(pts, 0.006, "rust", 3)
	r.zone = "out"
	F.sandbags(r, [Vector3(-w * 0.5, 0, -0.55), Vector3(w * 0.5, 0, -0.55)], 3)
	r.solid(Vector3(0, 0.75, 0.05), Vector3(w, 1.5, 0.6))
	if str(o.get("text", "")) != "":
		r.vary(Color(0.52, 0.45, 0.34), 0.05)
		r.bx(Vector3(0, 0.95, -0.36), Vector3(minf(w * 0.8, 2.4), 0.52, 0.03), "plank", 0, 0, -3)
		r.fit = minf(w * 0.76, 2.2)
		r.word(str(o.text), "marker", 0.30, Vector3(0, 0.95, -0.386), 180, Color(0.42, 0.08, 0.06), -1.0, 0.004, 0.0)
		r.fit = 0.0


static func _leaves(r: PlaceMesh, o: Dictionary) -> void:  # leaves and paper the wind laid down, rad x half of it
	r.zone = "d"
	var rad := float(o.get("rad", 1.4))
	for i in int(o.get("n", 40)):
		var c := Vector3(r.rng.randfn(0, rad * 0.5), 0.012 + r.rng.randf() * 0.02, r.rng.randfn(0, rad * 0.22))
		var paper := i % 9 == 0
		var s := 0.10 if paper else r.rng.randf_range(0.03, 0.06)
		r.vary(Color(0.62, 0.59, 0.50) if paper else (Color(0.42, 0.29, 0.12) if i % 2 == 0 else Color(0.32, 0.19, 0.10)), 0.25)
		var q := Basis.from_euler(Vector3(r.rng.randf_range(-0.25, 0.25), r.rng.randf() * TAU, r.rng.randf_range(-0.25, 0.25)))
		r.face([c + q * Vector3(-s, 0, -s * 0.7), c + q * Vector3(-s, 0, s * 0.7), c + q * Vector3(s, 0, s * 0.7), c + q * Vector3(s, 0, -s * 0.7)], "cloth", true)


static func _alley_bin(r: PlaceMesh, o: Dictionary) -> void:  # a steel skip on wheels against the wall behind it, bags beside it
	r.zone = "out"
	r.c3(o.get("color", [0.16, 0.30, 0.22]), 0.08)
	var lo := [Vector3(-0.88, 0.16, -0.50), Vector3(0.88, 0.16, -0.50), Vector3(0.88, 0.16, 0.50), Vector3(-0.88, 0.16, 0.50)]
	var hi := [Vector3(-0.95, 1.05, -0.62), Vector3(0.95, 1.05, -0.62), Vector3(0.95, 1.28, 0.55), Vector3(-0.95, 1.28, 0.55)]
	for i in 4:
		r.face([lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]], "paint", true)
	for x: float in [-0.99, 0.99]:
		r.box(Vector3(x - 0.05, 0.72, -0.40), Vector3(x + 0.05, 0.84, 0.40), "paint")
	r.tint(0.11)
	for s: float in [-0.48, 0.48]:
		var up := bool(o.get("open", false)) and s < 0.0
		r.bx(Vector3(s, 1.62 if up else 1.20, 0.62 if up else -0.03), Vector3(0.94, 0.04, 1.22), "plastic", 0, 80.0 if up else 11.0)
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.38, 0.38]:
			r.turned(Vector3(x, 0, z), [[0.07, 0.0], [0.07, 0.14], [0.02, 0.16]], "rubber", 7)
	for i in 4:
		r.vary(Color(0.09, 0.09, 0.09) if i % 3 > 0 else Color(0.40, 0.38, 0.32), 0.2)
		F.blob(r, Vector3(1.35 + 0.38 * (i % 2), 0.19 + 0.22 * (i / 3), r.rng.randf_range(-0.35, 0.35)), Vector3(0.27, 0.22, 0.25), "plastic", 0, i * 50)
	r.solid(Vector3(0, 0.62, 0), Vector3(1.95, 1.24, 1.2))


static func _roof_ladder(r: PlaceMesh, o: Dictionary) -> void:  # the look of a Ladder node: rungs, rails that go over the top; the climber at +z
	r.zone = "out"
	var h := float(o.h)
	r.tint(0.40, 0.31, 0.25)
	for x: float in [-0.25, 0.25]:
		r.tube(PackedVector3Array([Vector3(x, 0, 0), Vector3(x, h + 0.85, 0), Vector3(x, h + 0.95, -0.15), Vector3(x, h + 0.80, -0.40), Vector3(x, h + 0.02, -0.42)]), 0.022, "rust", 6)
		for y: float in [0.6, h * 0.5, h - 0.4]:
			r.pipe(Vector3(x, y, 0), Vector3(x, y, -0.13), 0.014, "rust", 5)
	for i in int(h / 0.30):
		r.pipe(Vector3(-0.25, 0.25 + i * 0.30, 0), Vector3(0.25, 0.25 + i * 0.30, 0), 0.014, "rust", 5)


static func _vents(r: PlaceMesh, o: Dictionary) -> void:  # on a blank side wall: iron grilles, a cable, a tie-rod star or two along w
	r.zone = "d"
	var w := float(o.w)
	for i in int(w / 4.5):
		var x := -w * 0.5 + (i + 0.5) * 4.5 + r.rng.randf_range(-0.8, 0.8); var y := r.rng.randf_range(2.3, 3.2)
		if i % 3 == 2:  # the star at the end of an iron rod that holds the wall
			r.tint(0.16, 0.12, 0.10)
			for k in 4:
				r.bx(Vector3(x, y + 0.7, -0.03), Vector3(0.52, 0.07, 0.03), "rust", 0, 0, 45.0 * k)
			continue
		r.tint(0.20, 0.17, 0.15)
		r.box(Vector3(x - 0.28, y, -0.03), Vector3(x + 0.28, y + 0.42, 0.0), "rust")
		for k in 6:
			r.bx(Vector3(x, y + 0.05 + k * 0.065, -0.045), Vector3(0.50, 0.045, 0.01), "rust", 0, 30)
	r.tint(0.12)
	r.tube(PackedVector3Array([Vector3(-w * 0.5, 3.55, -0.03), Vector3(-w * 0.2, 3.42, -0.04), Vector3(w * 0.15, 3.50, -0.03), Vector3(w * 0.5, 3.38, -0.03)]), 0.016, "rubber", 5)
