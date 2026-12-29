# PlaceHotelRooms - D-226 what stands in the guest rooms of a newer hotel, and what the people left who came after the guests. Furniture: hbed (padded wall panel, white linen, a runner),
# hcase (drawers, fridge, desk, flat television), ptac, hdrapes, lounge, floor_lamp, kitchenette (long-stay hotels), towel_swans. Stories: barricade, skeleton, candles, tally, garden,
# still, nest, flood, burnt, cake, balloons, arch, dress, chess, tv_shrine, pill_bottles, papers, trap_cans, water_jugs, pinned_map, bath_fish, crib, wall_hole.
# Front = -z, wall at +z, y 0 = floor. Depends on: PlaceMesh, kitchen.gd, dining.gd (chair), bars/{fittings, seating}.gd.
extends RefCounted

const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const Dining := preload("res://tools/landmarks/places/dining.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const BONE := [0.68, 0.61, 0.46]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"hbed": _bed(r, o)
		"hcase": _case(r, o)
		"ptac": _ptac(r, o)
		"hdrapes": _drapes(r, o)
		"lounge": _lounge(r, o)
		"floor_lamp": _floor_lamp(r, o)
		"kitchenette": _kitchenette(r, o)
		"mattress": _mattress(r, o)
		"towel_swans": _swans(r, o)
		"barricade": _barricade(r, o)
		"skeleton": _skeleton(r, o)
		"candles": _candles(r, o)
		"tally": _tally(r, o)
		"garden": _garden(r, o)
		"still": _still(r)
		"nest": _nest(r, o)
		"flood": _flood(r, o)
		"burnt": _burnt(r, o)
		"cake": _cake(r)
		"balloons": _balloons(r, o)
		"wed_arch": _arch(r)
		"dress": _dress(r)
		"chess": _chess(r)
		"tv_shrine": _tv_shrine(r)
		"bottles_on": _bottles(r, o)
		"papers": _papers(r, o)
		"trap_cans": _cans(r, o)
		"water_jugs": _jugs(r, o)
		"pinned": _pinned(r, o)
		"wall_hole": _hole(r, o)
		"crib": _crib(r)
		"wall_panel": _panel(r, o)
		"mirror": _mirror(r, o)
		"tent_sheet": _sheet_tent(r, o)
		"door_down": _door_down(r, o)
		"service_cart": _service(r)
		"tray_out": _tray(r)
		"cards_on": _cards(r)
		"bands": _bands(r, o)
		_: return false
	r.plain()
	return true


# --- furniture --------------------------------------------------------------------------------------------------------

# Head at the wall (+z). w 1.52 queen | 1.95 king; state made | slept | bare | flipped | soaked; panel = the padded wall behind it (width; 0 none); cloth = colour of runner and panel.
static func _bed(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.52)); var L := 2.03
	var c: Array = o.get("cloth", [0.30, 0.34, 0.38])
	var wood: Array = o.get("wood", [0.30, 0.21, 0.14])
	var st := str(o.get("state", "slept"))
	var pw := float(o.get("panel", w + 0.5))
	if pw > 0.0:
		var n := maxi(2, roundi(pw / 0.55))
		for i in n:
			r.c3(o.get("pad", [c[0] * 0.8 + 0.1, c[1] * 0.8 + 0.09, c[2] * 0.8 + 0.07]), 0.05)
			for j in 2:
				r.soft(Vector3(-pw * 0.5 + pw * (i + 0.5) / n, 0.66 + j * 0.42, L * 0.5 + 0.075), Vector3(pw / n - 0.012, 0.41, 0.07), 0.025, "vinyl")
		r.c3(wood, 0.04)
		r.box(Vector3(-pw * 0.5 - 0.03, 0.42, L * 0.5 + 0.04), Vector3(pw * 0.5 + 0.03, 0.455, L * 0.5 + 0.12), "wood")
		r.box(Vector3(-pw * 0.5 - 0.03, 1.29, L * 0.5 + 0.04), Vector3(pw * 0.5 + 0.03, 1.33, L * 0.5 + 0.13), "wood")
	r.c3([wood[0] * 0.8, wood[1] * 0.8, wood[2] * 0.8], 0.05)
	r.box(Vector3(-w * 0.5 + 0.03, 0.0, -L * 0.5 + 0.05), Vector3(w * 0.5 - 0.03, 0.22, L * 0.5), "wood")
	r.solid(Vector3(0, 0.3, 0), Vector3(w, 0.6, L))
	var sheet := [0.72, 0.70, 0.63] if st != "soaked" else [0.44, 0.40, 0.28]
	r.c3([0.62, 0.59, 0.52], 0.05)
	r.soft(Vector3(0, 0.31, 0), Vector3(w, 0.2, L), 0.04, "cloth")
	if st in ["bare", "flipped"]:
		if st == "bare":
			r.soft(Vector3(0.10, 0.52, 0.04), Vector3(w, 0.25, L), 0.07, "cloth", r.rng.randf_range(3, 11))
			r.mark(Vector3(0.05, 0.648, 0.1), Vector3.UP, 0.9, 0.9, [2, 0, 14][r.rng.randi() % 3], r.rng.randf() * 360)
		else:
			r.push(Vector3(-w * 0.5 - 0.25, 0.0, 0.0), 0, 0, -72)
			r.soft(Vector3(-0.72, 0.16, 0), Vector3(w, 0.25, L), 0.07, "cloth")
			r.pop()
		return
	r.c3(sheet, 0.03)
	r.soft(Vector3(0, 0.53, 0), Vector3(w, 0.26, L), 0.07, "cloth")
	for row in 2:
		for s: float in ([-0.27, 0.27] if w < 1.8 else [-0.31, 0.31]):
			if st != "made" and r.rng.randf() < 0.25:
				continue
			var j := 0.0 if st == "made" else 1.0
			r.c3(sheet, 0.05)
			r.soft(Vector3(s * w * 0.82 + r.rng.randf_range(-0.05, 0.05) * j, 0.72 + 0.03 * row, L * 0.5 - 0.20 - 0.17 * row), Vector3(0.66, 0.17, 0.42), 0.07, "cloth", r.rng.randf_range(-14, 14) * j, -28 + 8 * row)
	if st == "made":
		r.c3([0.76, 0.74, 0.68], 0.02)
		r.drape([-w * 0.5 - 0.02, -L * 0.5 - 0.02, w * 0.5 + 0.02, L * 0.5 - 0.62], 0.675, [0.30, 0.30, 0.30, 0.0], "cloth", 0.012)
		r.c3(c, 0.04)
		r.drape([-w * 0.5 - 0.035, -L * 0.5 + 0.10, w * 0.5 + 0.035, -L * 0.5 + 0.66], 0.692, [0.34, 0.34, 0.0, 0.0], "cloth", 0.010)
	else:
		var turn := r.rng.randf_range(-9, 9)
		r.c3(sheet, 0.05)
		r.push(Vector3.ZERO, turn)
		r.drape([-w * 0.5 + 0.02, -L * 0.5 - 0.02, w * 0.5 + 0.04, 0.06], 0.69, [0.22, 0.52, 0.34, 0.0], "cloth", 0.034)
		r.pop()
		var pts := PackedVector3Array()
		for k in 9:
			var x := lerpf(-w * 0.5 - 0.06, w * 0.5 + 0.08, k / 8.0)
			pts.append(Vector3(x, 0.70 - (0.12 if k in [0, 8] else 0.0) + 0.02 * sin(k * 2.1), 0.08 + 0.05 * sin(k * 1.3) - x * tan(deg_to_rad(turn))))
		r.tube(pts, 0.07, "cloth", 9)
		r.c3(c, 0.06)  # the runner slid off
		r.push(Vector3(w * 0.5 + 0.12, 0.02, -L * 0.36), 20)
		r.drape([-0.05, -0.3, 0.42, 0.3], 0.05, [0.0, 0.0, 0.0, 0.0], "cloth", 0.03)
		r.pop()
		if st == "soaked":
			r.mark(Vector3(0, 0.70, -0.3), Vector3.UP, 1.2, 1.2, 0, r.rng.randf() * 360)


# One long unit w wide along a wall: drawers, a gap with the little fridge, the desk with its chair; the television hangs over the drawers. open = fridge open.
static func _case(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.1)); var wood: Array = o.get("wood", [0.30, 0.21, 0.14]); var d := 0.56
	var a := -w * 0.5; var dr := w * 0.40; var fr := 0.56
	r.c3(wood, 0.04)
	r.box(Vector3(a, 0.05, -d), Vector3(a + dr, 0.74, -0.02), "wood")
	r.box(Vector3(a + dr + fr, 0.0, -d), Vector3(a + dr + fr + 0.04, 0.74, -0.02), "wood")
	r.box(Vector3(w * 0.5 - 0.04, 0.0, -d), Vector3(w * 0.5, 0.74, -0.02), "wood")
	r.c3(o.get("top", [0.56, 0.53, 0.47]), 0.03)
	r.soft(Vector3(0, 0.76, -d * 0.5 - 0.01), Vector3(w + 0.03, 0.04, d + 0.03), 0.01, "stone")
	for i in 2:
		for j in 2:
			var out := 0.0 if r.rng.randf() > 0.25 else 0.18
			r.c3([wood[0] * 1.12, wood[1] * 1.12, wood[2] * 1.12], 0.06)
			r.soft(Vector3(a + dr * (0.25 + 0.5 * i), 0.24 + 0.32 * j, -d - 0.01 - out * 0.5), Vector3(dr * 0.5 - 0.02, 0.30, 0.022 + out), 0.005, "wood")
			r.plain()
			r.pipe(Vector3(a + dr * (0.25 + 0.5 * i) - 0.08, 0.36 + 0.32 * j, -d - 0.045 - out), Vector3(a + dr * (0.25 + 0.5 * i) + 0.08, 0.36 + 0.32 * j, -d - 0.045 - out), 0.007, "chrome", 5)
	# fridge
	var fx := a + dr + fr * 0.5
	r.tint(0.10)
	r.box(Vector3(fx - 0.25, 0.03, -d + 0.04), Vector3(fx + 0.25, 0.70, -0.04), "paint")
	if r.rng.randf() < 0.5:
		r.push(Vector3(fx - 0.25, 0.03, -d + 0.03), r.rng.randf_range(50, 105))
		r.tint(0.13)
		r.soft(Vector3(0.25, 0.33, -0.02), Vector3(0.5, 0.66, 0.05), 0.01, "paint")
		r.pop()
		r.tint(0.6, 0.62, 0.6)
		r.box(Vector3(fx - 0.21, 0.08, -d + 0.03), Vector3(fx + 0.21, 0.66, -d + 0.045), "plastic")
	else:
		r.tint(0.13)
		r.soft(Vector3(fx, 0.36, -d + 0.015), Vector3(0.5, 0.66, 0.05), 0.01, "paint")
	# what stands on it
	r.push(Vector3(w * 0.5 - 0.22, 0.78, -0.2))
	r.tint(0.45, 0.42, 0.36)
	r.turned(Vector3.ZERO, [[0.08, 0.0], [0.08, 0.02], [0.025, 0.05], [0.02, 0.30], [0.0, 0.30]], "chrome", 12)
	r.tint(0.70, 0.66, 0.54)
	r.turned(Vector3(0, 0.26, 0), [[0.14, 0.0], [0.12, 0.20], [0.115, 0.20], [0.135, 0.0]], "cloth", 14)
	r.pop()
	if r.rng.randf() < 0.7:
		r.tint(0.08)
		r.soft(Vector3(fx, 0.89, -0.2), Vector3(0.17, 0.22, 0.2), 0.02, "plastic")
		for i in 2:
			r.tint(0.7)
			r.turned(Vector3(fx + 0.17 + i * 0.09, 0.78, -0.24), [[0.03, 0.0], [0.038, 0.09], [0.034, 0.09], [0.028, 0.01], [0.0, 0.01]], "plastic", 9)
	Kitchen.litter_bit(r, Vector3(a + dr + fr + 0.4, 0.78, -0.35))
	# television over the drawers, straight, crooked or gone (two screws)
	var tv := str(o.get("tv", ["on", "on", "crooked", "gone", "floor"][r.rng.randi() % 5]))
	var tx := a + dr * 0.55
	if tv == "gone":
		r.tint(0.25)
		r.box(Vector3(tx - 0.2, 1.25, -0.03), Vector3(tx + 0.2, 1.65, -0.005), "iron")
	else:
		if tv == "floor":
			r.push(Vector3(tx, 0.31, -d - 0.32), r.rng.randf_range(-12, 12), 16)
		else:
			r.push(Vector3(tx, 1.45, -0.055), 0, 0, 0.0 if tv == "on" else r.rng.randf_range(6, 15))
		r.tint(0.04)
		r.soft(Vector3.ZERO, Vector3(1.12, 0.65, 0.05), 0.012, "plastic")
		r.box(Vector3(-0.53, -0.30, -0.030), Vector3(0.53, 0.30, -0.026), "glass_dark")
		if tv != "on" or r.rng.randf() < 0.35:
			r.mark(Vector3(0.1, 0.02, -0.032), Vector3(0, 0, -1), 0.5, 0.5, 6)
		r.pop()
	r.solid(Vector3(0, 0.38, -d * 0.5), Vector3(w, 0.78, d))
	if bool(o.get("chair", true)):
		var ch := Vector3(a + dr + fr + (w - dr - fr) * 0.5, 0, -d - 0.32)
		r.push(ch + Vector3(r.rng.randf_range(-0.15, 0.25), 0, -r.rng.randf_range(0, 0.3)), 180.0 + r.rng.randf_range(-40, 40))
		Dining.chair(r, {"kind": "vinyl", "color": o.get("cloth", [0.30, 0.34, 0.38]), "fallen": r.rng.randf() < 0.25, "loose": true})
		r.pop()


static func _ptac(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.70, 0.68, 0.60]), 0.03)
	r.soft(Vector3(0, 0.33, -0.17), Vector3(1.08, 0.42, 0.34), 0.03, "plastic")
	r.tint(0.24, 0.23, 0.20)
	for i in 14:
		r.box(Vector3(-0.48 + i * 0.05, 0.54, -0.30), Vector3(-0.455 + i * 0.05, 0.548, -0.16), "plastic")
	r.tint(0.30)
	r.box(Vector3(0.28, 0.538, -0.31), Vector3(0.48, 0.545, -0.14), "plastic")
	r.tint(0.18)
	for i in 5:
		r.box(Vector3(-0.50, 0.17 + i * 0.03, -0.345), Vector3(0.50, 0.18 + i * 0.03, -0.338), "plastic")
	r.solid(Vector3(0, 0.3, -0.17), Vector3(1.08, 0.6, 0.34))


# Drapes at a window w wide in the wall at +z: heavy ones to the floor at both ends, a rail; shut = share that is closed; torn = one hangs by three hooks.
static func _drapes(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.1)) + 0.5; var top := float(o.get("top", 2.55)); var c: Array = o.get("cur", [0.36, 0.33, 0.30])
	r.c3(o.get("wood", [0.30, 0.21, 0.14]))
	r.box(Vector3(-w * 0.5 - 0.06, top, -0.20), Vector3(w * 0.5 + 0.06, top + 0.13, 0.0), "wood")
	var shut := float(o.get("shut", 0.3))
	var torn := bool(o.get("torn", r.rng.randf() < 0.2))
	for s: float in [-1.0, 1.0]:
		var L := maxf(0.34, w * 0.5 * clampf(shut * r.rng.randf_range(0.75, 1.25), 0.0, 1.0))
		var n := maxi(4, int(L / 0.075))
		for i in n:
			var u := s * (w * 0.5 - L * i / n)
			var v := s * (w * 0.5 - L * (i + 1) / n)
			var z0 := -0.07 - 0.07 * float(i % 2)
			var z1 := -0.07 - 0.07 * float((i + 1) % 2)
			var t := top
			if torn and s > 0.0:
				t = top - 0.42 * float(i) / n
			r.c3(c, 0.09)
			r.face([Vector3(u, 0.05, z0), Vector3(v, 0.05, z1), Vector3(v, t, z1), Vector3(u, t, z0)], "cloth", true)


static func _lounge(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.42, 0.36, 0.26])
	r.c3(c, 0.05)
	r.soft(Vector3(0, 0.36, -0.02), Vector3(0.62, 0.17, 0.60), 0.06, "cloth")
	r.soft(Vector3(0, 0.66, 0.27), Vector3(0.66, 0.66, 0.15), 0.07, "cloth", 0, 14)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.35, 0.44, 0.02), Vector3(0.09, 0.30, 0.62), 0.04, "cloth")
		for z: float in [-0.25, 0.25]:
			r.c3([0.24, 0.17, 0.11])
			r.pipe(Vector3(s * 0.30, 0.0, z * 1.15), Vector3(s * 0.27, 0.29, z), 0.018, "wood", 6)
	r.solid(Vector3(0, 0.35, 0.03), Vector3(0.78, 0.7, 0.7))
	if bool(o.get("foot", false)):
		r.c3(c, 0.05)
		r.soft(Vector3(0.05, 0.30, -0.85), Vector3(0.56, 0.2, 0.44), 0.06, "cloth", 14)
		r.solid(Vector3(0.05, 0.2, -0.85), Vector3(0.56, 0.4, 0.44))


static func _floor_lamp(r: PlaceMesh, o: Dictionary) -> void:
	r.push(Vector3.ZERO, 0, 0, float(o.get("tilt", 0.0)))
	r.tint(0.40, 0.38, 0.34)
	r.turned(Vector3.ZERO, [[0.15, 0.0], [0.15, 0.02], [0.02, 0.035], [0.013, 1.45], [0.0, 1.45]], "chrome", 14)
	r.tint(0.68, 0.62, 0.48)
	r.turned(Vector3(0, 1.36, 0), [[0.21, 0.0], [0.18, 0.27], [0.175, 0.27], [0.205, 0.0]], "cloth", 18)
	if bool(o.get("lit", false)):
		r.turned(Vector3(0, 1.42, 0), [[0.0, 0.0], [0.035, 0.04], [0.025, 0.1], [0.0, 0.11]], "lamp", 8)
	r.pop()


# Galley along a wall, w about 2.4: base units, sink, two rings, microwave, upper cupboards, a tall fridge at the +x end; used = crusted pots and cans.
static func _kitchenette(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.5)); var c: Array = o.get("wood", [0.40, 0.28, 0.18]); var cw := w - 0.72
	var a := -w * 0.5
	r.c3(c, 0.04)
	r.box(Vector3(a, 0.08, -0.58), Vector3(a + cw, 0.88, 0.0), "wood")
	r.c3(o.get("top", [0.30, 0.29, 0.27]))
	r.soft(Vector3(a + cw * 0.5, 0.90, -0.30), Vector3(cw + 0.02, 0.045, 0.64), 0.01, "stone")
	r.tint(0.62, 0.60, 0.53)
	r.box(Vector3(a, 0.925, -0.02), Vector3(a + cw, 1.42, -0.002), "walltile")
	var n := maxi(2, roundi(cw / 0.55))
	for i in n:
		var x := a + cw * (i + 0.5) / n
		for up in 2:
			r.c3([c[0] * 1.1, c[1] * 1.1, c[2] * 1.1], 0.05)
			if up == 1:
				r.box(Vector3(x - cw / n * 0.5, 1.42, -0.33), Vector3(x + cw / n * 0.5, 2.12, 0.0), "wood")
			var y := 0.48 if up == 0 else 1.77
			var z := -0.59 if up == 0 else -0.34
			if r.rng.randf() < 0.22:
				r.push(Vector3(x - cw / n * 0.5 + 0.01, y, z), r.rng.randf_range(40, 100))
				r.soft(Vector3(cw / n * 0.5, 0, 0), Vector3(cw / n - 0.02, 0.68, 0.02), 0.005, "wood")
				r.pop()
				r.tint(0.05, 0.04, 0.035)
				r.box(Vector3(x - cw / n * 0.46, y - 0.31, z - 0.002), Vector3(x + cw / n * 0.46, y + 0.31, z + 0.004), "paint")
			else:
				r.soft(Vector3(x, y, z), Vector3(cw / n - 0.015, 0.68, 0.02), 0.005, "wood")
				r.plain()
				r.pipe(Vector3(x + cw / n * 0.34, y + (0.12 if up == 0 else -0.12), z - 0.03), Vector3(x + cw / n * 0.34, y + (0.28 if up == 0 else -0.28), z - 0.03), 0.006, "chrome", 5)
	r.tint(0.62)
	r.box(Vector3(a + 0.12, 0.918, -0.50), Vector3(a + 0.62, 0.928, -0.12), "steel")
	r.tint(0.12)
	r.box(Vector3(a + 0.16, 0.926, -0.46), Vector3(a + 0.58, 0.931, -0.16), "steel")
	r.plain()
	r.tube(PackedVector3Array([Vector3(a + 0.37, 0.92, -0.08), Vector3(a + 0.37, 1.18, -0.08), Vector3(a + 0.37, 1.20, -0.2), Vector3(a + 0.37, 1.12, -0.24)]), 0.012, "chrome", 7)
	r.tint(0.05)
	r.box(Vector3(a + cw - 0.62, 0.922, -0.54), Vector3(a + cw - 0.1, 0.934, -0.1), "glass_dark")
	for q: Vector2 in [Vector2(-0.48, -0.4), Vector2(-0.24, -0.24)]:
		r.ring(Vector3(a + cw + q.x, 0.937, q.y), 0.085, 0.006, "iron", 16, Basis(), 4)
	if bool(o.get("used", true)):
		r.tint(0.30)
		r.turned(Vector3(a + cw - 0.48, 0.94, -0.4), [[0.10, 0.0], [0.11, 0.13], [0.10, 0.13], [0.095, 0.02], [0.0, 0.02]], "steel", 14)
		for i in 5:
			r.can(Vector3(a + 0.72 + i * 0.075, 0.925, -0.12 - 0.05 * (i % 2)), 0.036, 0.11, r.rng.randi() % 32, r.rng.randf() * 360)
	r.tint(0.09)
	r.soft(Vector3(a + cw * 0.72, 1.07, -0.2), Vector3(0.46, 0.27, 0.34), 0.015, "plastic") if cw > 2.0 else null
	# fridge
	r.tint(0.70, 0.69, 0.64)
	var fx := w * 0.5 - 0.35
	r.soft(Vector3(fx, 0.86, -0.31), Vector3(0.66, 1.72, 0.62), 0.02, "paint")
	r.tint(0.35)
	r.box(Vector3(fx - 0.33, 1.20, -0.625), Vector3(fx + 0.33, 1.215, -0.615), "paint")
	r.plain()
	r.pipe(Vector3(fx - 0.26, 0.75, -0.66), Vector3(fx - 0.26, 1.12, -0.66), 0.01, "chrome", 5)
	r.pipe(Vector3(fx - 0.26, 1.30, -0.66), Vector3(fx - 0.26, 1.52, -0.66), 0.01, "chrome", 5)
	r.solid(Vector3(a + cw * 0.5, 0.45, -0.3), Vector3(cw, 0.9, 0.6))
	r.solid(Vector3(fx, 0.86, -0.31), Vector3(0.68, 1.72, 0.64))


static func _mattress(r: PlaceMesh, o: Dictionary) -> void:  # on the floor, slept on for years
	r.vary(Color(0.62, 0.58, 0.50), 0.08)
	r.soft(Vector3(0, 0.12, 0), Vector3(float(o.get("w", 1.4)), 0.22, 2.0), 0.07, "cloth")
	r.mark(Vector3(0.1, 0.232, 0.1), Vector3.UP, 0.9, 0.9, [2, 0, 14][r.rng.randi() % 3], r.rng.randf() * 360)
	r.c3(o.get("color", [0.34, 0.38, 0.30]), 0.1)
	r.push(Vector3(0, 0, -0.3), r.rng.randf_range(-15, 15))
	r.drape([-0.62, -0.6, 0.62, 0.5], 0.245, [0.12, 0.2, 0.2, 0.0], "cloth", 0.03)
	r.pop()
	r.vary(Color(0.66, 0.62, 0.55), 0.08)
	r.soft(Vector3(-0.1, 0.30, 0.76), Vector3(0.6, 0.15, 0.38), 0.065, "cloth", 8)
	r.solid(Vector3(0, 0.12, 0), Vector3(1.4, 0.24, 2.0))


static func _panel(r: PlaceMesh, o: Dictionary) -> void:  # wood slats on a wall at +z, w wide, up to h
	var w := float(o.w); var h := float(o.get("h", 2.6)); var n := roundi(w / float(o.get("step", 0.14)))
	for i in n:
		r.c3(o.get("color", [0.40, 0.27, 0.17]), 0.08)
		r.box(Vector3(-w * 0.5 + w * i / n + 0.008, 0.0, -0.035), Vector3(-w * 0.5 + w * (i + 1) / n - 0.008, h, 0.0), "wood")


static func _mirror(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 0.6)); var h := float(o.get("h", 1.4)); var y := float(o.get("y", 1.2))
	r.c3(o.get("wood", [0.30, 0.21, 0.14]))
	r.box(Vector3(-w * 0.5 - 0.04, y - h * 0.5 - 0.04, -0.03), Vector3(w * 0.5 + 0.04, y + h * 0.5 + 0.04, 0.0), "wood")
	r.plain()
	r.box(Vector3(-w * 0.5, y - h * 0.5, -0.036), Vector3(w * 0.5, y + h * 0.5, -0.031), "mirror")
	if bool(o.get("broken", false)):
		r.mark(Vector3(0, y, -0.038), Vector3(0, 0, -1), w * 0.95, w * 0.95, 6)


# --- what is left of people -------------------------------------------------------------------------------------------

static func _bone(r: PlaceMesh, a: Vector3, b: Vector3, rad := 0.016) -> void:
	r.vary(Color(BONE[0], BONE[1], BONE[2]), 0.08)
	r.pipe(a, b, rad, "stone", 6)
	for p: Vector3 in [a, b]:
		F.ball(r, p, rad * 1.7, "stone")


static func _skull(r: PlaceMesh, c: Vector3, yaw: float, pitch := 0.0) -> void:
	r.push(c, yaw, pitch)
	r.vary(Color(BONE[0], BONE[1], BONE[2]), 0.05)
	F.blob(r, Vector3(0, 0.03, 0.01), Vector3(0.075, 0.088, 0.10), "stone")
	r.soft(Vector3(0, -0.055, -0.05), Vector3(0.085, 0.06, 0.075), 0.022, "stone")
	r.tint(0.03)
	for s: float in [-1.0, 1.0]:
		F.blob(r, Vector3(s * 0.031, 0.015, -0.085), Vector3(0.019, 0.018, 0.012), "paint")
	F.blob(r, Vector3(0, -0.018, -0.094), Vector3(0.009, 0.014, 0.008), "paint")
	r.pop()


# pose: "bed" / "floor" (on its back, head at +z), "sit" (back to +z), "desk" (slumped forward over a table 0.76 high). shirt / trousers colours; hat "hard" | "chef" | "crown".
static func _skeleton(r: PlaceMesh, o: Dictionary) -> void:
	var sh: Array = o.get("shirt", [0.36, 0.40, 0.44]); var tr: Array = o.get("trousers", [0.22, 0.22, 0.24])
	var pose := str(o.get("pose", "floor"))
	var hip: Vector3; var neck: Vector3; var head: Vector3; var knees: Array; var feet: Array; var hands: Array
	match pose:
		"sit":
			hip = Vector3(0, 0.10, 0.18); neck = Vector3(0.03, 0.58, 0.32); head = Vector3(0.07, 0.72, 0.26)
			knees = [Vector3(-0.16, 0.34, -0.24), Vector3(0.14, 0.08, -0.30)]; feet = [Vector3(-0.17, 0.03, -0.48), Vector3(0.22, 0.05, -0.72)]; hands = [Vector3(-0.32, 0.04, 0.02), Vector3(0.24, 0.10, -0.16)]
		"chair":
			hip = Vector3(0, 0.52, 0.06); neck = Vector3(0.02, 1.02, 0.17); head = Vector3(0.05, 1.15, 0.10)
			knees = [Vector3(-0.12, 0.52, -0.38), Vector3(0.13, 0.52, -0.38)]; feet = [Vector3(-0.13, 0.06, -0.42), Vector3(0.16, 0.06, -0.36)]; hands = [Vector3(-0.17, 0.58, -0.22), Vector3(0.18, 0.58, -0.24)]
		"desk":
			hip = Vector3(0, 0.52, 0.10); neck = Vector3(0, 0.88, -0.22); head = Vector3(0.04, 0.88, -0.38)
			knees = [Vector3(-0.12, 0.52, -0.34), Vector3(0.13, 0.52, -0.34)]; feet = [Vector3(-0.13, 0.06, -0.3), Vector3(0.16, 0.06, -0.4)]; hands = [Vector3(-0.30, 0.80, -0.55), Vector3(0.28, 0.80, -0.50)]
		_:
			var y := 0.09
			hip = Vector3(0, y, -0.05); neck = Vector3(0.02, y + 0.02, 0.48); head = Vector3(0.05, y + 0.03, 0.66)
			knees = [Vector3(-0.14, y, -0.48), Vector3(0.20, y + 0.04, -0.44)]; feet = [Vector3(-0.16, y, -0.88), Vector3(0.10, y, -0.86)]; hands = [Vector3(-0.38, y - 0.02, 0.08), Vector3(0.14, y + 0.10, 0.18)]
	var up := (neck - hip)
	var fwd := Vector3(0, 1, 0) if pose in ["floor", "bed"] else Vector3(0, 0, -1)
	var side := up.normalized().cross(fwd).normalized()
	# ribs and spine under a rag of a shirt
	r.vary(Color(BONE[0], BONE[1], BONE[2]), 0.05)
	r.tube(PackedVector3Array([hip, hip.lerp(neck, 0.5) - fwd * 0.02, neck, neck.lerp(head, 0.6)]), 0.018, "stone", 6)
	for i in 5:
		var c := hip.lerp(neck, 0.42 + 0.13 * i) + fwd * 0.03
		var rw := 0.125 - 0.012 * absf(i - 1.5)
		r.tube(PackedVector3Array([c + side * 0.02 + fwd * 0.08, c + side * rw + fwd * 0.05, c + side * rw - fwd * 0.03, c - fwd * 0.07, c - side * rw - fwd * 0.03, c - side * rw + fwd * 0.05, c - side * 0.02 + fwd * 0.08]), 0.008, "stone", 5)
	r.c3(sh, 0.1)
	var b := Basis(side, up.normalized(), side.cross(up.normalized()))
	var keep := r.frame
	r.frame = keep * Transform3D(b, hip.lerp(neck, 0.52) - fwd * 0.035)
	r.soft(Vector3.ZERO, Vector3(0.33, up.length() * 0.86, 0.11), 0.045, "cloth")
	r.frame = keep
	r.c3(tr, 0.08)
	F.blob(r, hip, Vector3(0.15, 0.09, 0.12), "cloth")
	for i in 2:
		var s := side * (0.09 if i == 1 else -0.09)
		var hipj := hip + s
		_bone(r, hipj, knees[i], 0.018)
		_bone(r, knees[i], feet[i], 0.015)
		r.c3(tr, 0.08)
		r.tube(PackedVector3Array([hipj, (hipj + knees[i]) * 0.5 + Vector3(0, -0.01, 0), knees[i], knees[i].lerp(feet[i], 0.72)]), 0.046, "cloth", 7)
		r.tint(0.10, 0.085, 0.07)
		var toe: Vector3 = (feet[i] - knees[i]).normalized()
		F.blob(r, feet[i] + Vector3(0, 0.0, -0.05), Vector3(0.042, 0.04, 0.10), "vinyl")
		toe = toe
		var sho := neck + side * (0.17 if i == 1 else -0.17) - up.normalized() * 0.05
		var elb: Vector3 = sho.lerp(hands[i], 0.5) + side * (0.07 if i == 1 else -0.07)
		_bone(r, sho, elb, 0.013)
		_bone(r, elb, hands[i], 0.011)
		r.c3(sh, 0.1)
		r.tube(PackedVector3Array([sho, sho.lerp(elb, 0.6), elb]), 0.042, "cloth", 7)
		r.vary(Color(BONE[0], BONE[1], BONE[2]), 0.08)
		for k in 4:
			r.pipe(hands[i], hands[i] + (hands[i] - elb).normalized() * 0.09 + side * (0.018 * (k - 1.5)), 0.005, "stone", 4)
	_skull(r, head, r.rng.randf_range(-35, 35), -80.0 if pose in ["floor", "bed"] else (-65.0 if pose == "desk" else 22.0))
	match str(o.get("hat", "")):
		"hard":
			r.tint(0.78, 0.62, 0.12)
			r.turned(head + Vector3(0, 0.06, 0), [[0.13, 0.0], [0.11, 0.02], [0.095, 0.08], [0.0, 0.12]], "plastic", 14)
		"chef":
			r.tint(0.74, 0.72, 0.66)
			r.turned(head + Vector3(0, 0.07, 0), [[0.08, 0.0], [0.08, 0.10], [0.12, 0.15], [0.10, 0.22], [0.0, 0.24]], "cloth", 14)
		"crown":
			r.tint(0.74, 0.55, 0.16)
			r.turned(head + Vector3(0, 0.075, 0), [[0.078, 0.0], [0.088, 0.07], [0.080, 0.07], [0.070, 0.0]], "chrome", 9)


static func _swans(r: PlaceMesh, o: Dictionary) -> void:  # towels folded into swans, n in rows of `row`, `gap` apart
	var row := int(o.get("row", 5)); var g := float(o.get("gap", 0.34))
	for i in int(o.get("n", 10)):
		var p := Vector3((i % row - (row - 1) * 0.5) * g + r.rng.randf_range(-0.03, 0.03), 0, (i / row) * g * 1.1 + r.rng.randf_range(-0.03, 0.03))
		r.push(p, r.rng.randf_range(-16, 16), 0, 78.0 if r.rng.randf() < 0.06 else 0.0)
		r.vary(Color(0.74, 0.72, 0.65), 0.06)
		r.loft([[-0.13, 0.03, 0.03], [-0.08, 0.075, 0.075], [0.02, 0.085, 0.085], [0.10, 0.05, 0.09], [0.16, 0.012, 0.12]])
		r.tube(PackedVector3Array([Vector3(0, 0.04, -0.10), Vector3(0, 0.12, -0.15), Vector3(0, 0.20, -0.12), Vector3(0, 0.245, -0.13), Vector3(0, 0.235, -0.18), Vector3(0, 0.205, -0.21)]), 0.02, "cloth", 7)
		r.pop()


static func _barricade(r: PlaceMesh, o: Dictionary) -> void:  # everything the room had, against the door in the wall at +z; w wide; gap = pushed aside enough to squeeze in
	var w := float(o.get("w", 1.6)); var wood: Array = o.get("wood", [0.30, 0.21, 0.14])
	r.c3(wood, 0.06)
	r.push(Vector3(-0.1, 0.0, -0.32), 7)
	r.soft(Vector3(0, 0.40, 0), Vector3(w, 0.78, 0.5), 0.012, "wood")
	for i in 3:
		r.c3([wood[0] * 1.15, wood[1] * 1.15, wood[2] * 1.15], 0.06)
		r.soft(Vector3(0, 0.16 + i * 0.25, -0.255), Vector3(w * 0.94, 0.22, 0.02), 0.005, "wood")
	r.solid(Vector3(0, 0.4, 0), Vector3(w, 0.8, 0.5))
	r.pop()
	r.vary(Color(0.62, 0.58, 0.50), 0.05)
	r.push(Vector3(0.05, 0.80, -0.22), 0, -14)
	r.soft(Vector3(0, 0.66, 0), Vector3(w * 0.95, 1.3, 0.2), 0.06, "cloth")
	r.mark(Vector3(0.2, 0.7, -0.105), Vector3(0, 0, -1), 0.8, 0.8, 2)
	r.pop()
	r.push(Vector3(w * 0.32, 0.78, -0.42), 40, 0, 86)
	Dining.chair(r, {"kind": "bent"})
	r.pop()
	r.push(Vector3(-w * 0.5, 0, -0.85), 60)
	Dining.chair(r, {"kind": "vinyl", "color": [0.30, 0.34, 0.38], "fallen": true})
	r.pop()


static func _candles(r: PlaceMesh, o: Dictionary) -> void:
	var rad := float(o.get("rad", 0.5))
	for i in int(o.get("n", 12)):
		var a := r.rng.randf() * TAU
		var d := rad * sqrt(r.rng.randf()) if not bool(o.get("ring", false)) else rad * r.rng.randf_range(0.93, 1.07)
		if bool(o.get("ring", false)):
			a = TAU * i / int(o.get("n", 12))
		var p := Vector3(sin(a) * d, 0, cos(a) * d)
		var h := r.rng.randf_range(0.03, 0.17); var q := r.rng.randf_range(0.02, 0.036)
		r.vary(Color(0.74, 0.69, 0.55), 0.1)
		r.turned(p, [[q * 1.7, 0.0], [q * 1.3, 0.006], [q, 0.012], [q, h], [q * 0.8, h - 0.004], [0.0, h - 0.008]], "stone", 9)
		if r.rng.randf() < float(o.get("lit", 0.25)):
			r.plain()
			r.turned(p + Vector3.UP * h, [[0.0, 0.0], [0.008, 0.012], [0.005, 0.03], [0.0, 0.042]], "lamp", 6)


static func _tally(r: PlaceMesh, o: Dictionary) -> void:  # days scratched into the wall at +z, n of them in fives
	var n := int(o.get("n", 60)); var y := float(o.get("y", 1.6)); var per := int(o.get("row", 5))
	r.c3(o.get("ink", [0.10, 0.08, 0.07]))
	for g in ceili(n / 5.0):
		var gx := ((g % per) - per * 0.5) * -0.24
		var gy := y - (g / per) * 0.19
		for i in 5:
			if g * 5 + i >= n:
				return
			if i < 4:
				r.bx(Vector3(gx - i * 0.036, gy + r.rng.randf_range(-0.008, 0.008), -0.003), Vector3(0.007, 0.12, 0.004), "paint", 0, 0, r.rng.randf_range(-5, 5))
			else:
				r.bx(Vector3(gx - 0.054, gy, -0.004), Vector3(0.007, 0.19, 0.004), "paint", 0, 0, 62)


static func _garden(r: PlaceMesh, o: Dictionary) -> void:  # buckets, drawers and a suitcase of earth with tomatoes in them, n along x; a tube over them if lit
	var n := int(o.get("n", 5))
	for i in n:
		r.push(Vector3((i - (n - 1) * 0.5) * 0.62, 0, r.rng.randf_range(-0.08, 0.08)), r.rng.randf_range(-10, 10))
		r.c3([[0.62, 0.60, 0.54], [0.30, 0.21, 0.14], [0.20, 0.30, 0.42], [0.45, 0.24, 0.16]][i % 4], 0.08)
		if i % 2 == 0:
			r.turned(Vector3.ZERO, [[0.16, 0.0], [0.19, 0.34], [0.18, 0.34], [0.17, 0.28], [0.0, 0.28]], "plastic", 14)
		else:
			r.soft(Vector3(0, 0.12, 0), Vector3(0.5, 0.24, 0.38), 0.012, "wood")
		r.tint(0.11, 0.08, 0.055)
		r.box(Vector3(-0.15, 0.22, -0.13), Vector3(0.15, 0.285 if i % 2 == 0 else 0.25, 0.13), "carpet")
		r.c3([0.42, 0.32, 0.2])
		r.pipe(Vector3(0, 0.25, 0), Vector3(0.03, 1.25, 0), 0.009, "plank", 5)
		var alive := r.rng.randf() < float(o.get("alive", 0.7))
		for k in 26:
			var a := k * 2.4
			var y := 0.38 + 0.85 * k / 26.0
			var L := r.rng.randf_range(0.10, 0.22) * (1.15 - 0.5 * k / 26.0)
			var d := Vector3(sin(a), 0, cos(a))
			var u := Vector3(cos(a), 0, -sin(a)) * 0.055
			r.vary(Color(0.17, 0.30, 0.10) if alive else Color(0.32, 0.24, 0.12), 0.25)
			var p := Vector3(0.02, y, 0)
			r.face([p, p + d * L * 0.6 + u, p + d * L + Vector3.DOWN * 0.05, p + d * L * 0.6 - u], "cloth", true)
			if alive and k % 6 == 3:
				r.vary(Color(0.62, 0.12, 0.05), 0.2)
				F.ball(r, p + d * L * 0.7 - Vector3(0, 0.05, 0), 0.028, "bottles")
		r.pop()
	if bool(o.get("lit", true)):
		r.tint(0.6)
		r.box(Vector3(-n * 0.3, 1.72, -0.07), Vector3(n * 0.3, 1.78, 0.07), "paint")
		r.plain()
		r.bx(Vector3(0, 1.71, 0), Vector3(n * 0.56, 0.02, 0.05), "tube")
	r.solid(Vector3(0, 0.3, 0), Vector3(n * 0.62, 0.6, 0.4))


static func _still(r: PlaceMesh) -> void:  # copper pot on a camping stove, a coil through a bucket, jars
	r.tint(0.55, 0.30, 0.16)
	r.turned(Vector3(0, 0.22, 0), [[0.20, 0.0], [0.26, 0.10], [0.24, 0.32], [0.10, 0.42], [0.06, 0.55], [0.0, 0.56]], "chrome", 18)
	r.tube(PackedVector3Array([Vector3(0, 0.76, 0), Vector3(0.12, 0.88, 0), Vector3(0.38, 0.86, 0), Vector3(0.55, 0.62, 0.0)]), 0.016, "chrome", 7)
	r.tint(0.2)
	r.turned(Vector3.ZERO, [[0.2, 0.0], [0.2, 0.04], [0.12, 0.06], [0.12, 0.2], [0.18, 0.21], [0.0, 0.21]], "iron", 12)
	r.tint(0.62, 0.60, 0.54)
	r.turned(Vector3(0.58, 0.18, 0), [[0.15, 0.0], [0.18, 0.4], [0.17, 0.4], [0.14, 0.05], [0.0, 0.05]], "plastic", 14)
	r.tint(0.42, 0.30, 0.2)
	r.box(Vector3(0.38, 0.0, -0.2), Vector3(0.78, 0.18, 0.2), "plank")
	for i in 6:
		r.vary(Color(0.74, 0.70, 0.50), 0.1)
		r.turned(Vector3(-0.40 - 0.13 * (i % 3), 0, -0.2 + 0.16 * (i / 3)), [[0.045, 0.0], [0.05, 0.02], [0.05, 0.11], [0.036, 0.13], [0.036, 0.15], [0.0, 0.15]], "bottles", 10)
	r.solid(Vector3(0.15, 0.4, 0), Vector3(1.1, 0.8, 0.5))


static func _nest(r: PlaceMesh, o: Dictionary) -> void:  # where something sleeps: heaped bedding, torn clothes and bones, wet
	var rad := float(o.get("rad", 1.2))
	for i in 26:
		var a := i * 2.4 + r.rng.randf() * 0.4
		var d := rad * (0.55 + 0.45 * r.rng.randf())
		r.vary([Color(0.42, 0.38, 0.30), Color(0.30, 0.26, 0.20), Color(0.34, 0.20, 0.15), Color(0.24, 0.26, 0.24)][i % 4], 0.2)
		r.push(Vector3(sin(a) * d, 0.0, cos(a) * d), rad_to_deg(a) + 90.0 + r.rng.randf_range(-25, 25), r.rng.randf_range(-8, 8))
		var L := r.rng.randf_range(0.35, 0.65)
		r.loft([[-L * 0.5, 0.05, 0.03], [-L * 0.3, 0.15, 0.16], [0.0, 0.18, 0.22 + 0.08 * r.rng.randf()], [L * 0.32, 0.14, 0.13], [L * 0.5, 0.04, 0.03]])
		r.pop()
	r.tint(0.16, 0.12, 0.09)
	r.push(Vector3(0, 0.0, 0), r.rng.randf() * 360)
	r.drape([-rad * 0.6, -rad * 0.6, rad * 0.6, rad * 0.6], 0.07, [0.0, 0.0, 0.0, 0.0], "cloth", 0.05)
	r.pop()
	for i in 14:
		var a := r.rng.randf() * TAU
		var p := Vector3(sin(a), 0, cos(a)) * rad * r.rng.randf_range(0.1, 1.25) + Vector3.UP * 0.12
		var q := Vector3(r.rng.randf_range(-1, 1), r.rng.randf_range(-0.2, 0.4), r.rng.randf_range(-1, 1)).normalized() * r.rng.randf_range(0.10, 0.2)
		_bone(r, p - q, p + q, 0.012)
	_skull(r, Vector3(0.3 * rad, 0.17, -0.5 * rad), r.rng.randf() * 360)
	r.mark(Vector3(0, 0.004, 0), Vector3.UP, rad * 2.9, rad * 2.9, 14, r.rng.randf() * 360)
	r.mark(Vector3(rad * 0.5, 0.005, rad * 0.4), Vector3.UP, rad * 1.7, rad * 1.7, 2, r.rng.randf() * 360)


# Standing water over rect [x0, z0, x1, z1] in the frame, `deep` high, with what floats in it.
static func _flood(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect; var y := float(o.get("deep", 0.07))
	r.c3(o.get("color", [0.14, 0.15, 0.09]))
	r.level(q, y, "glass_wet")
	for i in int((float(q[2]) - float(q[0])) * (float(q[3]) - float(q[1])) * 0.7):
		var p := Vector3(r.rng.randf_range(float(q[0]) + 0.2, float(q[2]) - 0.2), y + 0.004, r.rng.randf_range(float(q[1]) + 0.2, float(q[3]) - 0.2))
		match i % 4:
			0:
				r.vary(Color(0.62, 0.59, 0.48), 0.15)
				r.bx(p, Vector3(0.2, 0.003, 0.28), "cloth", r.rng.randf() * 360)
			1:
				r.vary(Color(0.20, 0.24, 0.10), 0.3)
				r.bx(p, Vector3(r.rng.randf_range(0.1, 0.35), 0.003, r.rng.randf_range(0.1, 0.3)), "cloth", r.rng.randf() * 360)
			2: r.can(p + Vector3(0, -0.03, 0), 0.033, 0.11, r.rng.randi() % 32, r.rng.randf() * 360)
			_:
				r.vary(Color(0.5, 0.42, 0.3), 0.2)
				r.bx(p, Vector3(0.3, 0.02, 0.05), "plank", r.rng.randf() * 360)


static func _burnt(r: PlaceMesh, o: Dictionary) -> void:  # black walls and floor, springs and a frame: rect [x0, z0, x1, z1], h = ceiling
	var q: Array = o.rect; var h := float(o.get("h", 2.7))
	var c := Vector3((float(q[0]) + float(q[2])) * 0.5, 0, (float(q[1]) + float(q[3])) * 0.5)
	var W := float(q[2]) - float(q[0]); var D := float(q[3]) - float(q[1])
	r.tint(0.035, 0.032, 0.03)
	r.level([float(q[0]) + 0.02, float(q[1]) + 0.02, float(q[2]) - 0.02, float(q[3]) - 0.02], 0.006, "concrete")
	r.level([float(q[0]) + 0.02, float(q[1]) + 0.02, float(q[2]) - 0.02, float(q[3]) - 0.02], h - 0.02, "plaster", [], true)
	for f: Array in [["x", q[1], 1.0, q[0], q[2]], ["x", q[3], -1.0, q[0], q[2]], ["z", q[0], 1.0, q[1], q[3]], ["z", q[2], -1.0, q[1], q[3]]]:
		if str(f[0]) + str(f[2]) in o.get("skip", []):
			continue
		var n := maxi(2, int((float(f[4]) - float(f[3])) / 0.5))
		for i in n:  # soot, higher in some places
			var y0 := 0.2 + 1.1 * r.rng.randf()
			r.tint(0.03, 0.028, 0.026)
			r.wquad([f[0], f[1], f[2]], lerpf(f[3], f[4], float(i) / n), lerpf(f[3], f[4], float(i + 1) / n), y0, h - 0.02, 0.094, "plaster")
	for i in 40:
		r.vary(Color(0.05, 0.045, 0.04), 0.4)
		r.bx(c + Vector3(r.rng.randf_range(-W, W) * 0.42, 0.03, r.rng.randf_range(-D, D) * 0.42), Vector3(r.rng.randf_range(0.08, 0.5), r.rng.randf_range(0.03, 0.09), r.rng.randf_range(0.04, 0.1)), "plank", r.rng.randf() * 360, r.rng.randf_range(-12, 12))
	r.push(c + Vector3(W * 0.12, 0, D * 0.1), 8)  # what was the bed
	r.tint(0.14, 0.09, 0.06)
	for x: float in [-0.7, 0.7]:
		r.pipe(Vector3(x, 0.3, -1.0), Vector3(x, 0.3, 1.0), 0.02, "rust", 5)
		for z: float in [-1.0, 1.0]:
			r.pipe(Vector3(x, 0, z), Vector3(x, 0.55, z), 0.02, "rust", 5)
	for i in 9:
		r.pipe(Vector3(-0.7, 0.29 - 0.10 * sin(PI * i / 8.0), -0.95 + i * 0.24), Vector3(0.7, 0.29 - 0.06 * sin(PI * i / 8.0), -0.95 + i * 0.24), 0.009, "rust", 4)
	r.solid(Vector3(0, 0.2, 0), Vector3(1.45, 0.4, 2.1))
	r.pop()


static func _cake(r: PlaceMesh) -> void:
	var y := 0.0
	for q: Array in [[0.26, 0.16], [0.19, 0.14], [0.12, 0.12]]:
		r.vary(Color(0.66, 0.62, 0.52), 0.05)
		r.turned(Vector3(0.0 if y < 0.2 else 0.02, y, 0), [[q[0], 0.0], [q[0], float(q[1]) - 0.02], [float(q[0]) - 0.02, q[1]], [0.0, q[1]]], "stone", 20)
		r.vary(Color(0.26, 0.30, 0.18), 0.2)  # mould
		for i in 5:
			var a := r.rng.randf() * TAU
			F.blob(r, Vector3(sin(a) * float(q[0]) * 0.9, y + float(q[1]) * 0.8, cos(a) * float(q[0]) * 0.9), Vector3(0.03, 0.012, 0.03), "cloth")
		y += float(q[1])
	for s: float in [-0.025, 0.03]:
		r.tint(0.08 if s < 0 else 0.72)
		r.turned(Vector3(s + 0.02, y, 0), [[0.02, 0.0], [0.014, 0.05], [0.01, 0.07], [0.012, 0.09], [0.0, 0.10]], "paint", 8)


static func _balloons(r: PlaceMesh, o: Dictionary) -> void:  # five years flat, on their strings
	for i in int(o.get("n", 7)):
		var a := r.rng.randf() * TAU
		var p := Vector3(sin(a), 0, cos(a)) * r.rng.randf_range(0.2, float(o.get("rad", 1.4))) + Vector3.UP * 0.05
		r.col = Color.from_hsv([0.0, 0.12, 0.55, 0.9][i % 4], 0.45, 0.5)
		r.push(p, r.rng.randf() * 360)
		r.loft([[-0.10, 0.02, 0.02], [-0.03, 0.07, 0.045], [0.05, 0.06, 0.035], [0.11, 0.008, 0.015]], "vinyl")
		r.tint(0.6)
		r.tube(PackedVector3Array([Vector3(0, 0.01, 0.11), Vector3(0.1, 0.005, 0.3), Vector3(-0.05, 0.005, 0.5), Vector3(0.06, 0.005, 0.72)]), 0.0025, "cloth", 3)
		r.pop()


static func _arch(r: PlaceMesh) -> void:
	r.tint(0.72, 0.70, 0.64)
	for z: float in [-0.25, 0.25]:
		var pts := PackedVector3Array()
		for i in 13:
			var a := PI * i / 12.0
			pts.append(Vector3(cos(a) * 1.0, 1.4 + sin(a) * 0.95, z))
		r.tube(PackedVector3Array([Vector3(1.0, 0, z)]) + pts + PackedVector3Array([Vector3(-1.0, 0, z)]), 0.018, "paint", 6)
	for i in 60:
		var a := PI * r.rng.randf()
		var low := r.rng.randf() < 0.35
		var p := Vector3(cos(a), 1.4 + sin(a) * 0.95, r.rng.randf_range(-0.28, 0.28)) if not low else Vector3([-1.0, 1.0][i % 2], r.rng.randf_range(0.4, 1.4), r.rng.randf_range(-0.28, 0.28))
		r.vary([Color(0.40, 0.28, 0.20), Color(0.55, 0.46, 0.36), Color(0.26, 0.24, 0.12)][i % 3], 0.2)
		F.blob(r, p, Vector3(0.06, 0.05, 0.06), "cloth")
	r.solid(Vector3(-1.0, 1.0, 0), Vector3(0.1, 2.0, 0.6))
	r.solid(Vector3(1.0, 1.0, 0), Vector3(0.1, 2.0, 0.6))


static func _dress(r: PlaceMesh) -> void:  # on a hanger on a hook in the wall at +z
	r.vary(Color(0.72, 0.68, 0.58), 0.02)
	r.push(Vector3(0, 0.42, -0.12))
	r.turned(Vector3.ZERO, [[0.36, 0.0], [0.30, 0.25], [0.20, 0.62], [0.115, 0.86], [0.14, 1.10], [0.16, 1.24], [0.09, 1.30], [0.0, 1.30]], "cloth", 22)
	r.pop()
	r.tint(0.5)
	r.tube(PackedVector3Array([Vector3(-0.2, 1.66, -0.12), Vector3(0, 1.76, -0.12), Vector3(0, 1.84, -0.12), Vector3(0, 1.86, -0.02)]), 0.006, "chrome", 5)
	r.tube(PackedVector3Array([Vector3(0.2, 1.66, -0.12), Vector3(0, 1.76, -0.12)]), 0.006, "chrome", 5)


static func _chess(r: PlaceMesh) -> void:
	r.tint(0.30, 0.20, 0.12)
	r.box(Vector3(-0.22, 0, -0.22), Vector3(0.22, 0.02, 0.22), "wood")
	for i in 64:
		if (i / 8 + i % 8) % 2 == 0:
			r.tint(0.62, 0.52, 0.36)
			r.box(Vector3(-0.2 + (i % 8) * 0.05, 0.02, -0.2 + (i / 8) * 0.05), Vector3(-0.15 + (i % 8) * 0.05, 0.022, -0.15 + (i / 8) * 0.05), "wood")
	for i in 15:
		var c := r.rng.randi() % 64
		r.tint(0.10 if i % 2 == 0 else 0.62)
		r.turned(Vector3(-0.175 + (c % 8) * 0.05, 0.022, -0.175 + (c / 8) * 0.05), [[0.016, 0.0], [0.014, 0.01], [0.006, 0.02], [0.007, 0.04], [0.011, 0.05], [0.0, 0.062]], "wood", 8)


static func _tv_shrine(r: PlaceMesh) -> void:  # seven dead televisions stacked like an altar
	var i := 0
	for q: Array in [[-0.62, 0.0, 0.62], [0.05, 0.0, 0.66], [0.68, 0.0, 0.56], [-0.34, 0.52, 0.6], [0.36, 0.54, 0.56], [0.0, 1.03, 0.58]]:
		var w := float(q[2])
		r.push(Vector3(q[0], q[1], -0.28), r.rng.randf_range(-7, 7))
		r.vary(Color(0.14, 0.13, 0.12), 0.3)
		r.soft(Vector3(0, w * 0.4, 0), Vector3(w, w * 0.8, 0.46), 0.03, "plastic")
		if i == int(5):
			r.c3([0.16, 0.2, 0.2])
			r.box(Vector3(-w * 0.4, w * 0.12, -0.238), Vector3(w * 0.28, w * 0.68, -0.23), "tube")
		else:
			r.box(Vector3(-w * 0.4, w * 0.12, -0.238), Vector3(w * 0.28, w * 0.68, -0.23), "glass_dark")
		r.pop()
		i += 1
	r.solid(Vector3(0, 0.5, -0.28), Vector3(1.9, 1.0, 0.5))
	r.solid(Vector3(0, 1.2, -0.28), Vector3(0.8, 0.6, 0.5))


static func _bottles(r: PlaceMesh, o: Dictionary) -> void:  # n bottles / pill jars standing about within rad; kind "wine" | "pills"
	for i in int(o.get("n", 9)):
		var a := r.rng.randf() * TAU
		var p := Vector3(sin(a), 0, cos(a)) * float(o.get("rad", 0.3)) * sqrt(r.rng.randf())
		if str(o.get("kind", "wine")) == "pills":
			r.vary(Color(0.62, 0.30, 0.08), 0.1)
			r.turned(p, [[0.017, 0.0], [0.017, 0.05], [0.0, 0.05]], "bottles", 8)
			r.tint(0.72)
			r.turned(p + Vector3.UP * 0.05, [[0.019, 0.0], [0.019, 0.014], [0.0, 0.014]], "plastic", 8)
		else:
			r.vary([Color(0.06, 0.13, 0.06), Color(0.24, 0.12, 0.04), Color(0.40, 0.42, 0.38)][i % 3], 0.15)
			var down := r.rng.randf() < 0.3
			r.push(p + (Vector3.UP * 0.037 if down else Vector3.ZERO), r.rng.randf() * 360, 90.0 if down else 0.0)
			r.turned(Vector3.ZERO, [[0.036, 0.0], [0.037, 0.17], [0.015, 0.22], [0.014, 0.29], [0.0, 0.29]], "bottles", 10)
			r.pop()


static func _papers(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 24)):
		var a := r.rng.randf() * TAU
		var p := Vector3(sin(a), 0, cos(a)) * float(o.get("rad", 0.8)) * sqrt(r.rng.randf())
		r.vary(Color(0.72, 0.69, 0.60), 0.08)
		r.bx(p + Vector3.UP * (0.004 + 0.0015 * i), Vector3(0.21, 0.001, 0.29), "cloth", r.rng.randf() * 360)


static func _cans(r: PlaceMesh, o: Dictionary) -> void:  # a string across at shin height with cans on it, w wide
	var w := float(o.get("w", 1.8))
	r.tint(0.5)
	r.tube(PackedVector3Array([Vector3(-w * 0.5, 0.32, 0), Vector3(0, 0.27, 0), Vector3(w * 0.5, 0.32, 0)]), 0.003, "cloth", 3)
	for i in 5:
		r.can(Vector3(-w * 0.36 + i * w * 0.18, 0.15 + 0.02 * (i % 2), 0), 0.034, 0.11, r.rng.randi() % 32, r.rng.randf() * 360)


static func _jugs(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 8)):
		r.push(Vector3((i % 4) * 0.2, 0, (i / 4) * 0.2), r.rng.randf_range(-20, 20))
		r.vary(Color(0.55, 0.60, 0.58) if i % 3 else Color(0.40, 0.36, 0.22), 0.06)
		r.turned(Vector3.ZERO, [[0.075, 0.0], [0.08, 0.03], [0.08, 0.17], [0.03, 0.24], [0.022, 0.27], [0.0, 0.27]], "bottles", 10)
		r.tint(0.2, 0.3, 0.6)
		r.turned(Vector3(0, 0.265, 0), [[0.022, 0.0], [0.022, 0.018], [0.0, 0.018]], "plastic", 8)
		r.pop()


static func _pinned(r: PlaceMesh, o: Dictionary) -> void:  # sheets of paper on the wall at +z in a w x h field round y, some joined by red string
	var w := float(o.get("w", 1.6)); var h := float(o.get("h", 1.0)); var y := float(o.get("y", 1.55)); var last := Vector3.ZERO
	for i in int(o.get("n", 14)):
		var p := Vector3(r.rng.randf_range(-w, w) * 0.5, y + r.rng.randf_range(-h, h) * 0.5, -0.006 - 0.0008 * i)
		r.vary([Color(0.72, 0.69, 0.60), Color(0.70, 0.64, 0.40), Color(0.60, 0.62, 0.60)][i % 3], 0.07)
		r.bx(p, Vector3([0.21, 0.29, 0.1][i % 3], [0.29, 0.21, 0.1][i % 3], 0.001), "cloth", 0, 0, r.rng.randf_range(-9, 9))
		r.tint(0.08)
		for k in 4:
			r.bx(p + Vector3(0, 0.09 - 0.05 * k, -0.0012), Vector3(0.13 - 0.02 * (k % 2), 0.005, 0.0004), "paint", 0, 0, 0) if i % 3 != 2 else null
		if bool(o.get("string", true)) and i % 2 == 1:
			r.tint(0.5, 0.05, 0.04)
			r.pipe(p + Vector3(0, 0.08, -0.012), last + Vector3(0, 0.08, -0.012), 0.002, "cloth", 3)
		last = p


static func _hole(r: PlaceMesh, o: Dictionary) -> void:  # broken plaster round a way knocked through a wall (the plan leaves the hole): studs, crumbs. w x h, wall t thick at z 0
	var w := float(o.get("w", 1.5)); var h := float(o.get("h", 1.9)); var t := float(o.get("t", 0.16))
	for i in 34:
		var a := PI * i / 33.0
		var p := Vector3(cos(a) * w * 0.5, sin(a) * h * 0.55 + h * 0.45, 0) if i % 3 else Vector3([-1.0, 1.0][i % 2] * w * 0.5, r.rng.randf() * h * 0.5, 0)
		r.vary(Color(0.60, 0.57, 0.50), 0.1)
		r.bx(p, Vector3(r.rng.randf_range(0.12, 0.30), r.rng.randf_range(0.10, 0.26), t + 0.03), "plaster", 0, 0, r.rng.randf() * 90)
	r.c3([0.50, 0.38, 0.25])
	r.box(Vector3(-0.42, 0, -0.045), Vector3(-0.38, 0.9, 0.045), "plank")
	r.bx(Vector3(-0.40, h - 0.25, 0), Vector3(0.04, 0.5, 0.09), "plank", 0, 0, 6)
	for i in 22:
		r.vary(Color(0.56, 0.53, 0.46), 0.12)
		r.bx(Vector3(r.rng.randf_range(-w, w) * 0.6, 0.02, r.rng.randf_range(-0.8, 0.8)), Vector3(r.rng.randf_range(0.04, 0.2), 0.03, r.rng.randf_range(0.04, 0.16)), "plaster", r.rng.randf() * 360)


static func _crib(r: PlaceMesh) -> void:
	r.tint(0.66, 0.62, 0.54)
	for z: float in [-0.33, 0.33]:
		for i in 11:
			r.pipe(Vector3(-0.6 + i * 0.12, 0.3, z), Vector3(-0.6 + i * 0.12, 0.95, z), 0.008, "paint", 4)
		r.box(Vector3(-0.62, 0.93, z - 0.02), Vector3(0.62, 0.98, z + 0.02), "paint")
		r.box(Vector3(-0.62, 0.28, z - 0.02), Vector3(0.62, 0.33, z + 0.02), "paint")
	for x: float in [-0.62, 0.62]:
		r.soft(Vector3(x, 0.52, 0), Vector3(0.04, 0.95, 0.7), 0.012, "wood")
	r.vary(Color(0.62, 0.60, 0.52), 0.05)
	r.soft(Vector3(0, 0.36, 0), Vector3(1.18, 0.1, 0.62), 0.04, "cloth")
	r.tint(0.36, 0.44, 0.50)
	r.drape([-0.5, -0.28, 0.2, 0.28], 0.42, [0, 0, 0, 0], "cloth", 0.03)
	r.solid(Vector3(0, 0.48, 0), Vector3(1.26, 0.96, 0.72))


static func _sheet_tent(r: PlaceMesh, o: Dictionary) -> void:  # a children's den of sheets over two chairs
	var w := float(o.get("w", 1.8))
	for s: float in [-1.0, 1.0]:
		r.push(Vector3(s * w * 0.5, 0, 0), 90.0 * s)
		Dining.chair(r, {"kind": "bent"})
		r.pop()
	for z: float in [-1.0, 1.0]:
		var n := 9
		for i in n:
			var u := lerpf(-w * 0.55, w * 0.55, float(i) / n)
			var v := lerpf(-w * 0.55, w * 0.55, float(i + 1) / n)
			var su := 0.92 - 0.10 * sin(PI * float(i) / n)
			var sv := 0.92 - 0.10 * sin(PI * float(i + 1) / n)
			r.vary(Color(0.60, 0.52, 0.42) if i % 2 else Color(0.42, 0.48, 0.52), 0.06)
			r.face([Vector3(u, su, 0), Vector3(v, sv, 0), Vector3(v, 0.03, z * 0.75), Vector3(u, 0.03, z * 0.75)], "cloth", true)


static func _door_down(r: PlaceMesh, o: Dictionary) -> void:  # a room door torn off, lying on the carpet
	var c: Array = o.get("color", [0.3, 0.2, 0.14])
	r.push(Vector3(0, 0.05, 0), 0, 0, 3)
	r.c3(c, 0.05)
	r.box(Vector3(-0.47, -0.02, -1.05), Vector3(0.47, 0.022, 1.05), "wood")
	r.plain()
	r.turned(Vector3(0.38, 0.03, 0.05), [[0.026, 0.0], [0.026, 0.01], [0.012, 0.014], [0.012, 0.05], [0.0, 0.05]], "chrome", 9)
	r.mark(Vector3(-0.05, 0.026, -0.3), Vector3.UP, 0.8, 0.8, 8, 40)
	r.mark(Vector3(0.05, 0.027, 0.5), Vector3.UP, 0.7, 0.7, 4, 200)
	r.pop()


static func _tray(r: PlaceMesh) -> void:  # a room-service tray put out by the wall
	r.tint(0.34, 0.30, 0.26)
	r.soft(Vector3(0, 0.012, 0), Vector3(0.52, 0.02, 0.36), 0.006, "plastic")
	r.tint(0.72, 0.70, 0.64)
	r.turned(Vector3(-0.08, 0.022, 0), [[0.07, 0.0], [0.125, 0.014], [0.12, 0.016], [0.07, 0.005], [0.0, 0.005]], "plastic", 16)
	r.vary(Color(0.20, 0.17, 0.09), 0.3)
	F.blob(r, Vector3(-0.08, 0.034, 0.01), Vector3(0.06, 0.014, 0.05), "cloth")
	r.tint(0.5)
	r.turned(Vector3(0.17, 0.022, 0.05), [[0.075, 0.0], [0.07, 0.05], [0.03, 0.08], [0.008, 0.085], [0.012, 0.10], [0.0, 0.10]], "steel", 14)
	r.plain()
	r.turned(Vector3(0.15, 0.022, -0.11), [[0.03, 0.0], [0.035, 0.10], [0.03, 0.10], [0.026, 0.01], [0.0, 0.01]], "glass", 9)


static func _service(r: PlaceMesh) -> void:  # a wheeled table with a cloth, domes and plates
	r.vary(Color(0.66, 0.64, 0.57), 0.04)
	r.drape([-0.45, -0.32, 0.45, 0.32], 0.76, [0.42, 0.42, 0.42, 0.42], "cloth", 0.006)
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.26, 0.26]:
			r.tint(0.4)
			r.pipe(Vector3(x, 0.05, z), Vector3(x, 0.74, z), 0.012, "steel", 5)
	for i in 3:
		r.push(Vector3(-0.26 + i * 0.26, 0.765, r.rng.randf_range(-0.12, 0.12)))
		if r.rng.randf() < 0.5:
			r.tint(0.6)
			r.turned(Vector3.ZERO, [[0.12, 0.0], [0.115, 0.04], [0.08, 0.09], [0.0, 0.115]], "steel", 16)
		else:
			r.tint(0.72, 0.70, 0.64)
			r.turned(Vector3.ZERO, [[0.07, 0.0], [0.125, 0.014], [0.12, 0.016], [0.07, 0.005], [0.0, 0.005]], "plastic", 16)
			_bone(r, Vector3(-0.05, 0.025, 0), Vector3(0.05, 0.03, 0.03), 0.008)
		r.pop()
	r.solid(Vector3(0, 0.38, 0), Vector3(0.9, 0.76, 0.64))


static func _cards(r: PlaceMesh) -> void:  # a hand of poker nobody finished, chips
	for i in 11:
		r.vary(Color(0.72, 0.70, 0.62) if i % 3 else Color(0.42, 0.12, 0.10), 0.05)
		var a := TAU * i / 11.0
		r.bx(Vector3(sin(a) * r.rng.randf_range(0.1, 0.36), 0.002 + 0.0006 * i, cos(a) * r.rng.randf_range(0.1, 0.36)), Vector3(0.063, 0.0008, 0.088), "plastic", r.rng.randf() * 360)
	for i in 7:
		var c: Color = [Color(0.5, 0.08, 0.06), Color(0.08, 0.16, 0.36), Color(0.62, 0.60, 0.52), Color(0.08, 0.26, 0.12)][i % 4]
		var p := Vector3(r.rng.randf_range(-0.3, 0.3), 0, r.rng.randf_range(-0.3, 0.3))
		for j in 1 + r.rng.randi() % 6:
			r.vary(c, 0.08)
			r.turned(p + Vector3(0, 0.0035 * j, 0), [[0.0195, 0.0], [0.0195, 0.0033], [0.0, 0.0033]], "plastic", 10)


static func _bands(r: PlaceMesh, o: Dictionary) -> void:  # plastic wristbands in three colours
	for i in int(o.get("n", 14)):
		r.vary([Color(0.72, 0.58, 0.10), Color(0.20, 0.42, 0.18), Color(0.70, 0.68, 0.62)][i % 3], 0.05)
		r.push(Vector3(r.rng.randf_range(-0.2, 0.2), 0.012, r.rng.randf_range(-0.14, 0.14)), r.rng.randf() * 360, r.rng.randf_range(-70, 70))
		r.ring(Vector3.ZERO, 0.032, 0.004, "plastic", 12, Basis(), 4)
		r.pop()
