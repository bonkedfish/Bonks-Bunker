# PlaceHotelHalls - D-226 the shared parts of a hotel: stairs with two flights and a landing, dead lifts, reception, bar and coffee counter, breakfast buffet, banquet tables, stage, camp cots
# and the desks where people were sorted, laundry machines, boiler, gym machines, housekeeping and luggage carts, balustrades, sofas round a rug, room numbers and signs on walls.
# Front = -z, wall at +z, y 0 = floor. Depends on: PlaceMesh, kitchen.gd, dining.gd, hotel_rooms.gd (bones), bars/{fittings, seating}.gd.
extends RefCounted

const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const Dining := preload("res://tools/landmarks/places/dining.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"stairs_in": _stairs(r, o)
		"stair_top": _stair_top(r, o)
		"lift": _lift(r, o)
		"h_reception": _reception(r, o)
		"bar_back": _bar_back(r, o)
		"bar_front": _bar_front(r, o)
		"buffet_bar": _buffet(r, o)
		"waffle": _waffle(r)
		"banquet": _banquet(r, o)
		"stage_low": _stage(r, o)
		"cots": _cots(r, o)
		"sort_desk": _sort_desk(r, o)
		"h_washer": _washer(r, o)
		"h_boiler": _boiler(r, o)
		"h_treadmill": _treadmill(r, o)
		"gym_bike": _bike(r)
		"weights": _weights(r)
		"hk_cart": _hk_cart(r, o)
		"luggage_cart": _luggage(r, o)
		"rail_glass": _rail_glass(r, o)
		"box":
			r.c3(o.get("color", [0.5, 0.48, 0.42]), 0.02)
			r.box(Vector3(-float(o.w) * 0.5, float(o.get("y0", 0.0)), -float(o.d) * 0.5), Vector3(float(o.w) * 0.5, float(o.y1), float(o.d) * 0.5), str(o.get("mat", "plaster")))
			if bool(o.get("solid", false)):
				r.solid(Vector3(0, (float(o.get("y0", 0.0)) + float(o.y1)) * 0.5, 0), Vector3(o.w, float(o.y1) - float(o.get("y0", 0.0)), o.d))
		"clad_post": _post(r, o)
		"rug":
			r.c3(o.get("color", [0.8, 0.75, 0.66]))
			r.level([-float(o.w) * 0.5, -float(o.d) * 0.5, float(o.w) * 0.5, float(o.d) * 0.5], 0.008, str(o.get("mat", "carpet_swirl")))
		"plate": _plate(r, o)
		"hpic": hpic(r, str(o.print), Vector3(0, float(o.get("y", 1.6)), -0.004), float(o.get("w", 0.8)), float(o.get("roll", r.rng.randf_range(-1.5, 1.5))), str(o.get("framed", "")), o.get("wood", [0.24, 0.17, 0.11]))
		"sign_hang": _sign_hang(r, o)
		"sofa_l": _sofa_l(r, o)
		"low_table": _low_table(r, o)
		"high_table": _high_table(r, o)
		"pendant": _pendant(r, o)
		"ring_lamp": _ring_lamp(r, o)
		"curtain_ward": _curtain(r, o)
		"crates_mil": _crates(r, o)
		"fire_door": _fire_door(r, o)
		"tank_water": _tank(r, o)
		"decon": _decon(r)
		"suit_mask": _suit(r, o)
		"exit_sign": _exit(r)
		"chairs_stack": _chair_stack(r, o)
		"divider": _divider(r, o)
		"bag_heap": _bag_heap(r, o)
		"hotel_word": r.word(str(o.text), str(o.get("font", "oswald")), float(o.size), Vector3(0, float(o.y), -0.004), 180.0, Color(o.ink[0], o.ink[1], o.ink[2]), float(o.get("lit", -1.0)), float(o.get("depth", 0.02)), float(o.get("halo", 0.0)))
		_: return false
	r.plain()
	return true


static func _ramp(r: PlaceMesh, a: Vector3, b: Vector3, w: float) -> void:  # from a up to b (frame), along z
	var L := (b - a).length()
	var dir := (b - a).normalized()
	var x := Vector3.UP.cross(dir).normalized()
	var bs := Basis(x, dir.cross(x), dir)
	r.k.box_xf(r.frame * Transform3D(bs, (a + b) * 0.5 - bs.y * 0.1), Vector3(w, 0.2, L), "", true)


# The frame stands at the corridor wall, middle of the shaft; the shaft is w wide and d deep (towards +z). Up on the +x side... first flight away from the corridor, second back.
static func _stairs(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w) - 0.2; var d := float(o.d); var H := float(o.rise); var half := H * 0.5
	var m := -1.0 if bool(o.get("mir", false)) else 1.0
	var fw := w * 0.5 - 0.05
	var z0 := 1.70
	var run := half * 1.80
	var n := roundi(half / 0.175)
	var c: Array = o.get("color", [0.50, 0.48, 0.44])
	for f in 2:
		var x := m * (fw * 0.5 + 0.05) * (1.0 if f == 0 else -1.0)
		var base := 0.0 if f == 0 else half
		for i in n:
			var za := z0 + run * i / n if f == 0 else z0 + run - run * i / n
			var zb := z0 + run * (i + 1) / n if f == 0 else z0 + run - run * (i + 1) / n
			var y := base + half * (i + 1) / n
			r.c3(c, 0.05)
			r.box(Vector3(x - fw * 0.5, y - 0.20, minf(za, zb) - 0.005), Vector3(x + fw * 0.5, y, maxf(za, zb) + 0.005), "concrete")
			r.tint(0.09)
			var nose := za
			r.box(Vector3(x - fw * 0.5 + 0.05, y - 0.002, nose - 0.02 if f == 0 else nose - 0.045), Vector3(x + fw * 0.5 - 0.05, y + 0.005, nose + 0.045 if f == 0 else nose + 0.02), "rubber")
		# the underside, a sloped plate, and steel strings
		var p0 := Vector3(x, base - 0.16, z0 if f == 0 else z0 + run)
		var p1 := Vector3(x, base + half - 0.16, z0 + run if f == 0 else z0)
		for s: float in [-1.0, 1.0]:
			r.c3([0.24, 0.24, 0.25])
			var mid := (p0 + p1) * 0.5 + Vector3(s * fw * 0.5, 0.06, 0)
			var dir := (p1 - p0).normalized()
			r.push(mid, 0, -rad_to_deg(asin(dir.y)) * (1.0 if dir.z > 0 else -1.0))
			r.box(Vector3(-0.025, -0.15, -(p1 - p0).length() * 0.5), Vector3(0.025, 0.15, (p1 - p0).length() * 0.5), "paint")
			r.pop()
		_ramp(r, Vector3(x, base, z0 if f == 0 else z0 + run), Vector3(x, base + half, z0 + run if f == 0 else z0), fw)
		# rails: one on the wall, one in the middle
		for s: float in [m * (0.05 if f == 0 else -0.05), m * (w * 0.5 - 0.07) * (1.0 if f == 0 else -1.0)]:
			var a := Vector3(s, base + 0.92, z0 if f == 0 else z0 + run)
			var b := Vector3(s, base + half + 0.92, z0 + run if f == 0 else z0)
			r.c3(o.get("rail", [0.42, 0.10, 0.07]))
			r.pipe(a, b, 0.022, "paint", 7)
			if absf(s) < 0.2:
				for i in 11:
					var q := a.lerp(b, (i + 0.5) / 11.0)
					r.pipe(q - Vector3.UP * 0.92, q, 0.008, "paint", 4)
	# the landing half way, to the end of the shaft
	var za2 := z0 + run
	r.c3(c, 0.04)
	r.box(Vector3(-w * 0.5, half - 0.2, za2), Vector3(w * 0.5, half, d - 0.1), "concrete")
	r.solid(Vector3(0, half - 0.1, (za2 + d - 0.1) * 0.5), Vector3(w, 0.2, d - 0.1 - za2))
	r.solid(Vector3(0, half * 0.5 + 0.5 + half * 0.5, z0 + run * 0.5), Vector3(0.06, 1.0, run * 0.5))
	# edge of the slab this shaft was cut into, seen from below
	r.c3([0.44, 0.42, 0.38])
	r.box(Vector3(-w * 0.5, H - 0.31, z0 - 0.02), Vector3(w * 0.5, H - 0.002, z0 + 0.0), "concrete")
	r.c3([0.30, 0.09, 0.07])
	r.word(str(o.get("no", 1)), "oswald", 0.62, Vector3(-m * w * 0.25, half + 1.65, d - 0.16), 180.0, Color(0.42, 0.10, 0.07), -1.0, 0.01)
	F.mess(r, Vector3(0, half + 0.004, d - 1.2), 1.0, 10)
	if float(o.get("junk", 0)) > 0.0:
		for i in 3:
			r.push(Vector3(-0.9 + i * 0.8, half, d - 0.6), r.rng.randf_range(-20, 20))
			Seat.crate(r, Vector3.ZERO, Vector3(0.6, 0.5, 0.5), 0.0, Color(0.55, 0.42, 0.29), true)
			r.pop()


static func _stair_top(r: PlaceMesh, o: Dictionary) -> void:  # rail at the edge where the last flight arrives (its down side stays open)
	var w := float(o.w) - 0.2
	r.c3([0.42, 0.10, 0.07])
	F.mess(r, Vector3(0, 0.004, 0.9), 0.7, 6)
	w = w


# n lift doors side by side in the wall at +z, 1.1 wide each, steel frames; st = [shut | ajar | open (a dark shaft)] ...
static func _lift(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 2)); var states: Array = o.get("st", ["shut", "ajar"])
	for i in n:
		r.push(Vector3((i - (n - 1) * 0.5) * 1.9, 0, 0))
		r.tint(0.52, 0.50, 0.46)
		for q: Array in [[-0.68, 0.0, -0.55, 2.28], [0.55, 0.0, 0.68, 2.28], [-0.68, 2.15, 0.68, 2.28]]:
			r.box(Vector3(q[0], q[1], -0.05), Vector3(q[2], q[3], 0.0), "steel")
		var st := str(states[i % states.size()])
		var gap: float = {"shut": 0.004, "ajar": 0.13, "open": 0.55}.get(st, 0.004)
		r.tint(0.012)
		r.box(Vector3(-0.55, 0.0, -0.008), Vector3(0.55, 2.15, -0.002), "black")
		for s: float in [-1.0, 1.0]:
			if gap < 0.5:
				r.vary(Color(0.60, 0.58, 0.54), 0.04)
				r.box(Vector3(s * gap if s > 0 else -0.55, 0.0, -0.025), Vector3(0.55 if s > 0 else s * gap, 2.15, -0.01), "steel")
		if st != "open" and r.rng.randf() < 0.6:
			r.mark(Vector3(0, 1.1, -0.028), Vector3(0, 0, -1), 0.9, 0.9, [8, 4, 15][r.rng.randi() % 3])
		r.tint(0.5)
		r.box(Vector3(0.80, 0.98, -0.015), Vector3(0.92, 1.22, 0.0), "steel")
		r.turned(Vector3(0.86, 1.10, -0.018), [[0.0, -0.001], [0.018, 0.0], [0.018, 0.004], [0.0, 0.004]], "chrome", 9)
		r.word(str(o.get("floor", "1")), "oswald", 0.10, Vector3(0, 2.38, -0.01), 180.0, Color(0.7, 0.2, 0.1), -1.0, 0.01)
		r.pop()
	if o.has("note"):
		r.push(Vector3(0, 1.45, -0.03), 0, 0, -3)
		r.vary(Color(0.72, 0.69, 0.60), 0.02)
		r.bx(Vector3.ZERO, Vector3(0.42, 0.30, 0.002), "cloth")
		r.fit = 0.38
		var y := 0.07
		for t in str(o.note).split("|"):
			r.word(t, "marker", 0.07, Vector3(0, y, -0.003), 180.0, Color(0.10, 0.09, 0.09), -1.0, 0.003)
			y -= 0.09
		r.fit = 0.0
		r.pop()


# The desk: w long, slatted front, stone top, a lower shelf behind, two screens, key-card machine, bell; back = wall panel with the name behind it, `back` metres away.
static func _reception(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 5.0)); var wood: Array = o.get("wood", [0.34, 0.23, 0.15])
	var pods := int(o.get("pods", 1)); var pw := (w - 0.9 * (pods - 1)) / pods
	for p in pods:
		r.push(Vector3(-w * 0.5 + pw * 0.5 + p * (pw + 0.9), 0, 0))
		var n := roundi(pw / 0.12)
		r.tint(0.07)
		r.box(Vector3(-pw * 0.5, 0, -0.28), Vector3(pw * 0.5, 1.02, 0.02), "paint")
		for i in n:
			r.c3(wood, 0.07)
			r.box(Vector3(-pw * 0.5 + pw * i / n + 0.006, 0.09, -0.31), Vector3(-pw * 0.5 + pw * (i + 1) / n - 0.006, 1.02, -0.28), "wood")
		r.c3(o.get("top", [0.62, 0.60, 0.55]), 0.02)
		r.soft(Vector3(0, 1.055, -0.14), Vector3(pw + 0.08, 0.06, 0.46), 0.012, "stone")
		r.c3(wood)
		r.box(Vector3(-pw * 0.5, 0.0, 0.02), Vector3(-pw * 0.5 + 0.04, 0.74, 0.62), "wood")
		r.box(Vector3(pw * 0.5 - 0.04, 0.0, 0.02), Vector3(pw * 0.5, 0.74, 0.62), "wood")
		r.box(Vector3(-pw * 0.5, 0.72, 0.0), Vector3(pw * 0.5, 0.76, 0.64), "wood")
		r.push(Vector3(-pw * 0.2, 0.76, 0.34), 180)
		Kitchen.monitor(r, Vector3.ZERO, true)
		r.pop()
		r.tint(0.13)
		r.soft(Vector3(pw * 0.2, 0.80, 0.32), Vector3(0.2, 0.09, 0.26), 0.015, "plastic")
		r.tint(0.7)
		r.turned(Vector3(pw * 0.28, 1.085, -0.16), [[0.05, 0.0], [0.05, 0.01], [0.044, 0.02], [0.02, 0.042], [0.0, 0.05]], "chrome", 12)
		for i in 5:
			r.vary(Color(0.30, 0.36, 0.42), 0.2)
			r.bx(Vector3(pw * 0.05 + r.rng.randf_range(-0.25, 0.25), 1.088 + 0.002 * i, -0.14 + r.rng.randf_range(-0.08, 0.08)), Vector3(0.086, 0.001, 0.054), "plastic", r.rng.randf() * 360)
		r.solid(Vector3(0, 0.53, -0.13), Vector3(pw, 1.08, 0.34))
		r.solid(Vector3(0, 0.38, 0.32), Vector3(pw, 0.76, 0.6))
		r.pop()


# Shelves of bottles behind a bar on the wall at +z: w wide; mirror, three glass shelves, a base cupboard with sinks.
static func _bar_back(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 4.0)); var wood: Array = o.get("wood", [0.24, 0.16, 0.11])
	r.c3(wood, 0.04)
	r.box(Vector3(-w * 0.5, 0, -0.55), Vector3(w * 0.5, 0.88, 0), "wood")
	r.c3([0.20, 0.20, 0.20])
	r.soft(Vector3(0, 0.90, -0.28), Vector3(w + 0.04, 0.05, 0.60), 0.01, "stone")
	r.plain()
	r.box(Vector3(-w * 0.5 + 0.1, 1.05, -0.02), Vector3(w * 0.5 - 0.1, 2.45, -0.005), "mirror")
	for y: float in [1.30, 1.68, 2.06]:
		r.c3(wood, 0.04)
		r.box(Vector3(-w * 0.5 + 0.08, y - 0.03, -0.26), Vector3(w * 0.5 - 0.08, y, -0.02), "wood")
		F.bottle_row(r, Vector3(-w * 0.5 + 0.2, y, -0.14), Vector3(w * 0.5 - 0.2, y, -0.14), float(o.get("full", 0.45)))
	for x: float in [-w * 0.5 + 0.04, w * 0.5 - 0.04, 0.0]:
		r.c3(wood)
		r.box(Vector3(x - 0.05, 0.9, -0.30), Vector3(x + 0.05, 2.55, 0), "wood")
	r.box(Vector3(-w * 0.5, 2.5, -0.34), Vector3(w * 0.5, 2.62, 0), "wood")
	r.solid(Vector3(0, 0.45, -0.28), Vector3(w, 0.9, 0.56))


static func _bar_front(r: PlaceMesh, o: Dictionary) -> void:  # the bar itself, guests at -z, with stools
	var w := float(o.get("w", 5.0)); var wood: Array = o.get("wood", [0.24, 0.16, 0.11])
	r.c3(o.get("face", [0.80, 0.77, 0.72]))
	r.wface(["x", -0.22, -1.0], -w * 0.5, w * 0.5, 0.0, 1.0, 0.0, str(o.get("mat", "ledgestone")))
	r.c3(wood)
	r.box(Vector3(-w * 0.5, 0, -0.22), Vector3(w * 0.5, 1.0, 0.3), "wood")
	r.c3(o.get("top", [0.30, 0.29, 0.28]), 0.02)
	r.soft(Vector3(0, 1.06, -0.06), Vector3(w + 0.1, 0.07, 0.78), 0.015, "stone")
	r.plain()
	r.pipe(Vector3(-w * 0.5, 0.2, -0.36), Vector3(w * 0.5, 0.2, -0.36), 0.022, "chrome", 7)
	F.leftovers(r, Vector3(-w * 0.45, 0, -0.1), Vector3(w * 0.45, 0, -0.1), 1.095, int(w * 2.0))
	r.push(Vector3(w * 0.15, 1.095, 0.12))
	F.taps(r, Vector3.ZERO, 0.0, 4, "brass")
	r.pop()
	r.solid(Vector3(0, 0.55, -0.04), Vector3(w, 1.1, 0.72))
	var n := int(w / 0.75)
	for i in n:
		if r.rng.randf() < 0.85:
			Seat.stool(r, Vector3(-w * 0.5 + (i + 0.5) * w / n + r.rng.randf_range(-0.08, 0.08), 0, -0.78), str(o.get("kind", "back")), Color(0.34, 0.14, 0.09), r.rng.randf() < 0.18)


# Hotel breakfast along a wall: w long, tiled back, cereal tubes, juice machine, chafing dishes, baskets.
static func _buffet(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 4.5)); var wood: Array = o.get("wood", [0.36, 0.25, 0.16])
	var n := maxi(3, roundi(w / 0.6))
	for i in n:
		r.c3(wood, 0.06)
		r.soft(Vector3(-w * 0.5 + w * (i + 0.5) / n, 0.45, -0.61), Vector3(w / n - 0.012, 0.76, 0.02), 0.005, "wood")
		r.plain()
		r.pipe(Vector3(-w * 0.5 + w * (i + 0.8) / n, 0.66, -0.64), Vector3(-w * 0.5 + w * (i + 0.8) / n, 0.78, -0.64), 0.006, "chrome", 5)
	r.c3(wood, 0.03)
	r.box(Vector3(-w * 0.5, 0.06, -0.6), Vector3(w * 0.5, 0.88, 0), "wood")
	r.c3(o.get("top", [0.52, 0.50, 0.46]))
	r.soft(Vector3(0, 0.90, -0.31), Vector3(w + 0.04, 0.045, 0.66), 0.012, "stone")
	var x := -w * 0.5 + 0.35
	for i in 3:  # cereal
		r.tint(0.10)
		r.box(Vector3(x - 0.09, 0.92, -0.32), Vector3(x + 0.09, 1.08, -0.12), "plastic")
		r.vary([Color(0.62, 0.48, 0.22), Color(0.50, 0.24, 0.16), Color(0.32, 0.34, 0.16)][i], 0.05)
		r.turned(Vector3(x, 1.08, -0.22), [[0.05, 0.0], [0.09, 0.05], [0.09, 0.09 + 0.16 * r.rng.randf()], [0.0, 0.1]], "cloth", 12)
		r.plain()
		r.turned(Vector3(x, 1.08, -0.22), [[0.05, 0.0], [0.095, 0.05], [0.095, 0.40], [0.0, 0.42]], "glass", 14)
		x += 0.24
	x += 0.15
	for i in maxi(1, int((w - 2.6) / 0.75)):  # chafing dishes
		r.tint(0.66)
		r.box(Vector3(x - 0.26, 0.92, -0.50), Vector3(x + 0.26, 1.06, -0.12), "steel")
		if r.rng.randf() < 0.5:
			r.push(Vector3(x, 1.06, -0.12), 0, -60)
			r.soft(Vector3(0, 0.05, -0.19), Vector3(0.52, 0.10, 0.38), 0.04, "steel")
			r.pop()
			r.vary(Color(0.20, 0.17, 0.10), 0.3)
			r.box(Vector3(x - 0.23, 1.04, -0.47), Vector3(x + 0.23, 1.065, -0.15), "cloth")
		else:
			r.soft(Vector3(x, 1.11, -0.31), Vector3(0.52, 0.12, 0.38), 0.05, "steel")
		x += 0.75
	r.push(Vector3(w * 0.5 - 0.75, 0.925, -0.3))
	r.tint(0.13)
	r.soft(Vector3(0, 0.30, 0), Vector3(0.44, 0.60, 0.42), 0.02, "plastic")
	for i in 3:
		r.c3([[0.72, 0.38, 0.06], [0.52, 0.10, 0.10], [0.62, 0.56, 0.20]][i])
		r.box(Vector3(-0.17 + i * 0.12, 0.30, -0.216), Vector3(-0.07 + i * 0.12, 0.46, -0.21), "plastic")
	r.pop()
	r.push(Vector3(w * 0.5 - 0.25, 0.925, -0.3))
	_waffle(r)
	r.pop()
	F.leftovers(r, Vector3(-w * 0.45, 0, -0.5), Vector3(w * 0.4, 0, -0.5), 0.925, int(w * 2))
	r.solid(Vector3(0, 0.45, -0.31), Vector3(w, 0.9, 0.64))


static func _waffle(r: PlaceMesh) -> void:
	r.tint(0.08)
	r.box(Vector3(-0.14, 0, -0.14), Vector3(0.14, 0.05, 0.14), "plastic")
	r.box(Vector3(-0.03, 0.05, 0.05), Vector3(0.03, 0.2, 0.11), "plastic")
	r.tint(0.5)
	r.turned(Vector3(0, 0.14, 0), [[0.0, 0.0], [0.12, 0.0], [0.125, 0.03], [0.0, 0.03]], "steel", 18)
	r.push(Vector3(0, 0.18, 0.12), 0, -50)
	r.turned(Vector3(0, 0, -0.12), [[0.0, 0.0], [0.12, 0.0], [0.125, 0.03], [0.0, 0.03]], "steel", 18)
	r.pop()


# A round table for eight with a cloth to the floor; party = plates, glasses, a centrepiece; chairs with covers.
static func _banquet(r: PlaceMesh, o: Dictionary) -> void:
	var rad := float(o.get("rad", 0.85)); var c: Array = o.get("cloth", [0.66, 0.63, 0.55])
	if bool(o.get("folded", false)):
		r.push(Vector3(0, 0.0, 0), 0, 82)
		r.tint(0.42, 0.33, 0.22)
		r.turned(Vector3(0, -0.02, 0.0), [[0.0, 0.0], [rad, 0.0], [rad, 0.03], [0.0, 0.03]], "plank", 26)
		r.pop()
		return
	r.c3(c, 0.03)
	r.turned(Vector3.ZERO, [[rad + 0.06, 0.03], [rad + 0.10, 0.25], [rad + 0.03, 0.72], [rad, 0.755], [0.0, 0.757]], "cloth", 26)
	r.solid(Vector3(0, 0.38, 0), Vector3(rad * 1.7, 0.76, rad * 1.7))
	if bool(o.get("party", true)):
		for i in 8:
			if r.rng.randf() < 0.2:
				continue
			var a := TAU * i / 8.0
			var p := Vector3(sin(a), 0, cos(a)) * (rad - 0.2) + Vector3.UP * 0.757
			r.tint(0.72, 0.70, 0.64)
			r.turned(p, [[0.07, 0.0], [0.125, 0.014], [0.12, 0.016], [0.07, 0.005], [0.0, 0.005]], "plastic", 16)
			r.vary(Color(0.22, 0.17, 0.09), 0.3)
			F.blob(r, p + Vector3.UP * 0.012, Vector3(0.05, 0.012, 0.04), "cloth")
			r.plain()
			r.turned(p + Vector3(sin(a + 1.4), 0, cos(a + 1.4)) * 0.17, [[0.03, 0.0], [0.004, 0.006], [0.004, 0.08], [0.034, 0.12], [0.03, 0.19], [0.0, 0.19]], "glass", 9)
		r.tint(0.5, 0.44, 0.3)
		r.turned(Vector3(0, 0.757, 0), [[0.05, 0.0], [0.07, 0.10], [0.04, 0.2], [0.0, 0.2]], "chrome", 12)
		for i in 9:
			var a := i * 2.4
			r.vary(Color(0.34, 0.24, 0.14), 0.2)
			r.pipe(Vector3(0, 0.94, 0), Vector3(sin(a) * 0.17, 1.12 + 0.05 * (i % 3), cos(a) * 0.17), 0.004, "cloth", 3)
			F.blob(r, Vector3(sin(a) * 0.17, 1.12 + 0.05 * (i % 3), cos(a) * 0.17), Vector3(0.035, 0.03, 0.035), "cloth")
	for i in int(o.get("n", 8)):
		if r.rng.randf() < float(o.get("missing", 0.1)):
			continue
		var a := TAU * i / float(o.get("n", 8)) + r.rng.randf_range(-0.08, 0.08)
		var out := rad + 0.38 + (r.rng.randf_range(0.0, 0.5) if r.rng.randf() < 0.3 else 0.0)
		r.push(Vector3(sin(a), 0, cos(a)) * out, rad_to_deg(a) + r.rng.randf_range(-12, 12))
		Dining.chair(r, {"kind": "vinyl", "color": o.get("color", [0.42, 0.34, 0.22]), "fallen": r.rng.randf() < float(o.get("down", 0.1))})
		r.pop()


static func _stage(r: PlaceMesh, o: Dictionary) -> void:  # w x d platform 0.5 high with skirt, two steps at the +x end; back edge at +z
	var w := float(o.get("w", 7.0)); var d := float(o.get("d", 3.0)); var h := 0.5
	r.c3([0.20, 0.18, 0.17])
	r.level([-w * 0.5, -d, w * 0.5, 0], h, "carpet")
	for f: Array in [["x", -d, -1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -d, 0.0], ["z", w * 0.5, 1.0, -d, 0.0]]:
		var n := int((float(f[4]) - float(f[3])) / 0.16)
		for i in n:
			r.vary(Color(0.10, 0.10, 0.11), 0.25)
			r.wbox([f[0], f[1], f[2]], lerpf(f[3], f[4], float(i) / n), lerpf(f[3], f[4], float(i + 1) / n), 0.0, h - 0.01, -0.03, 0.012 * float(i % 2), "cloth")
	r.solid(Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, d))
	r.push(Vector3(w * 0.5, 0, -d * 0.5))
	r.tint(0.16)
	r.box(Vector3(0, 0, -0.6), Vector3(0.6, 0.17, 0.6), "carpet")
	r.box(Vector3(0, 0, -0.6), Vector3(0.3, 0.34, 0.6), "carpet")
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.BACK, -atan2(h, 1.0)), Vector3(0.5, h * 0.5 - 0.09, 0)), Vector3(1.12, 0.16, 1.2), "", true)
	r.pop()


# Camp beds, nx by nz of them, 1.35 x 2.5 m apart; some made, some turned over, some with a bag under.
static func _cots(r: PlaceMesh, o: Dictionary) -> void:
	var nx := int(o.get("nx", 4)); var nz := int(o.get("nz", 2)); var gx := float(o.get("gx", 1.45)); var gz := float(o.get("gz", 2.7))
	for i in nx:
		for j in nz:
			if r.rng.randf() < float(o.get("missing", 0.1)):
				continue
			var down := r.rng.randf() < 0.12
			r.push(Vector3((i - (nx - 1) * 0.5) * gx + r.rng.randf_range(-0.1, 0.1), 0.0, (j - (nz - 1) * 0.5) * gz), r.rng.randf_range(-7, 7) + (40.0 if down else 0.0))
			if down:
				r.push(Vector3(0, 0.36, 0), 0, 0, 88)
				r.push(Vector3(0, -0.4, 0))
			r.tint(0.40, 0.40, 0.38)
			for s: float in [-1.0, 1.0]:
				r.pipe(Vector3(s * 0.34, 0.42, -0.95), Vector3(s * 0.34, 0.42, 0.95), 0.015, "steel", 6)
				for z: float in [-0.8, 0.0, 0.8]:
					r.pipe(Vector3(s * 0.34, 0.42, z), Vector3(-s * 0.30, 0.0, z), 0.011, "steel", 5)
			r.vary(Color(0.29, 0.31, 0.21), 0.08)
			r.soft(Vector3(0, 0.415, 0), Vector3(0.70, 0.035, 1.92), 0.015, "cloth")
			if not down:
				if r.rng.randf() < 0.7:
					r.vary([Color(0.36, 0.38, 0.40), Color(0.42, 0.36, 0.26), Color(0.26, 0.32, 0.28)][r.rng.randi() % 3], 0.12)
					r.drape([-0.36, -0.96, 0.37, 0.25 if r.rng.randf() < 0.6 else -0.3], 0.445, [0.16, 0.22, 0.1, 0.0], "cloth", 0.03)
				r.vary(Color(0.66, 0.63, 0.55), 0.06)
				r.soft(Vector3(0, 0.49, 0.74), Vector3(0.48, 0.11, 0.3), 0.05, "cloth", r.rng.randf_range(-12, 12))
				if r.rng.randf() < 0.3:
					r.vary(Color(0.30, 0.24, 0.18), 0.3)
					r.soft(Vector3(0.05, 0.12, -0.5), Vector3(0.36, 0.24, 0.5), 0.06, "cloth", 10)
				r.solid(Vector3(0, 0.24, 0), Vector3(0.74, 0.5, 1.95))
			else:
				r.pop()
				r.pop()
			r.pop()


# A folding table where people were counted: lists, a lamp, a stamp, a sign standing on it; the chair behind it at +z.
static func _sort_desk(r: PlaceMesh, o: Dictionary) -> void:
	r.tint(0.55, 0.53, 0.47)
	r.soft(Vector3(0, 0.73, 0), Vector3(1.83, 0.04, 0.76), 0.012, "plastic")
	for x: float in [-0.75, 0.75]:
		r.tint(0.35)
		r.tube(PackedVector3Array([Vector3(x, 0.71, -0.3), Vector3(x, 0.02, -0.33), Vector3(x, 0.02, 0.33), Vector3(x, 0.71, 0.3)]), 0.014, "steel", 6)
	r.push(Vector3(-0.35, 0.752, 0))
	load("res://tools/landmarks/places/hotel_rooms.gd")._papers(r, {"n": 9, "rad": 0.25})
	r.pop()
	for i in 3:
		r.vary(Color(0.36, 0.33, 0.28), 0.1)
		r.soft(Vector3(0.35 + 0.09 * i, 0.90, 0.14), Vector3(0.075, 0.30, 0.27), 0.006, "plastic", 0, 0, 0.0 if i < 2 else 8.0)
	r.push(Vector3(0.62, 0.75, -0.1), 30)
	Kitchen.monitor(r, Vector3.ZERO, false) if bool(o.get("pc", false)) else null
	r.pop()
	r.solid(Vector3(0, 0.37, 0), Vector3(1.83, 0.75, 0.74))
	if o.has("text"):
		r.push(Vector3(-0.1, 0.76, -0.34), 0, 10)
		r.tint(0.74, 0.72, 0.64)
		r.box(Vector3(-0.42, 0.0, -0.004), Vector3(0.42, 0.26, 0.004), "plastic")
		r.fit = 0.78
		r.word(str(o.text), "oswald", 0.13, Vector3(0, 0.13, -0.006), 180.0, Color(0.06, 0.06, 0.06), -1.0, 0.004)
		r.fit = 0.0
		r.pop()
	r.push(Vector3(0.1, 0, 0.7), r.rng.randf_range(-20, 20))
	Dining.chair(r, {"kind": "vinyl", "color": [0.20, 0.20, 0.21], "fallen": r.rng.randf() < 0.3})
	r.pop()


static func _washer(r: PlaceMesh, o: Dictionary) -> void:  # n drum machines side by side; dryer = a pair of doors over each other
	var n := int(o.get("n", 3)); var s := float(o.get("size", 0.85)); var dry := bool(o.get("dryer", false)); var h := 1.95 if dry else 1.25
	for i in n:
		var x := (i - (n - 1) * 0.5) * (s + 0.05)
		r.tint(0.60, 0.59, 0.56)
		r.soft(Vector3(x, h * 0.5, -s * 0.5), Vector3(s, h, s), 0.02, "steel")
		for y: float in ([0.55, 1.42] if dry else [0.62]):
			r.push(Vector3(x, y, -s - 0.01), 0, -90)
			r.tint(0.45)
			r.turned(Vector3.ZERO, [[0.0, 0.0], [0.30, 0.0], [0.30, 0.04], [0.23, 0.05], [0.0, 0.03]], "steel", 22)
			r.tint(0.05)
			r.turned(Vector3(0, 0.045, 0), [[0.22, 0.0], [0.15, 0.02], [0.0, 0.025]], "glass_dark", 18)
			r.pop()
		r.tint(0.14)
		r.box(Vector3(x - s * 0.4, h - 0.2, -s - 0.012), Vector3(x + s * 0.4, h - 0.06, -s), "plastic")
	r.solid(Vector3(0, h * 0.5, -s * 0.5), Vector3(n * (s + 0.05), h, s))


static func _boiler(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.34, 0.40, 0.42])
	r.c3(c, 0.04)
	r.turned(Vector3(0, 0.15, 0), [[0.0, 0.0], [0.62, 0.02], [0.65, 0.12], [0.65, 1.75], [0.55, 1.92], [0.2, 2.0], [0.0, 2.0]], "paint", 22)
	for a: float in [0.4, 2.5, 4.6]:
		r.tint(0.2)
		r.box(Vector3(sin(a) * 0.5 - 0.05, 0, cos(a) * 0.5 - 0.05), Vector3(sin(a) * 0.5 + 0.05, 0.2, cos(a) * 0.5 + 0.05), "iron")
	r.tint(0.45, 0.24, 0.14)
	r.tube(PackedVector3Array([Vector3(0, 2.1, 0), Vector3(0, 2.6, 0), Vector3(0.3, 2.9, 0), Vector3(1.6, 2.9, 0)]), 0.07, "rust", 9)
	r.tint(0.5)
	r.tube(PackedVector3Array([Vector3(0.6, 0.5, 0), Vector3(0.95, 0.5, 0), Vector3(0.95, 2.7, 0)]), 0.045, "steel", 8)
	r.push(Vector3(0, 1.3, -0.66), 0, -90)
	r.tint(0.7)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.09, 0.0], [0.09, 0.03], [0.0, 0.03]], "chrome", 16)
	r.pop()
	r.ring(Vector3(0.95, 1.2, -0.10), 0.09, 0.012, "paint", 14, Basis(Vector3.RIGHT, PI * 0.5), 6)
	r.solid(Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 1.2))


static func _treadmill(r: PlaceMesh, _o: Dictionary) -> void:  # runs towards +z
	r.tint(0.09)
	r.soft(Vector3(0, 0.12, 0), Vector3(0.82, 0.16, 1.85), 0.03, "plastic")
	r.tint(0.05)
	r.box(Vector3(-0.27, 0.19, -0.9), Vector3(0.27, 0.205, 0.68), "rubber")
	r.tint(0.34)
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * 0.38, 0.15, 0.7), Vector3(s * 0.38, 0.75, 0.78), Vector3(s * 0.36, 1.25, 0.86)]), 0.032, "paint", 7)
		r.tube(PackedVector3Array([Vector3(s * 0.37, 1.02, 0.82), Vector3(s * 0.37, 1.0, 0.35)]), 0.025, "rubber", 7)
	r.tint(0.08)
	r.soft(Vector3(0, 1.30, 0.84), Vector3(0.80, 0.36, 0.10), 0.03, "plastic", 0, 22)
	r.solid(Vector3(0, 0.1, 0), Vector3(0.82, 0.2, 1.85))
	r.solid(Vector3(0, 0.75, 0.82), Vector3(0.82, 1.4, 0.16))


static func _bike(r: PlaceMesh) -> void:
	r.tint(0.12)
	for z: float in [-0.5, 0.5]:
		r.box(Vector3(-0.28, 0, z - 0.04), Vector3(0.28, 0.07, z + 0.04), "paint")
	r.box(Vector3(-0.04, 0.05, -0.5), Vector3(0.04, 0.13, 0.5), "paint")
	r.push(Vector3(0, 0.42, 0.28), 0, 0, 90)
	r.tint(0.3)
	r.turned(Vector3(0, -0.04, 0), [[0.0, 0.0], [0.26, 0.0], [0.27, 0.03], [0.26, 0.08], [0.0, 0.08]], "steel", 20)
	r.pop()
	r.tint(0.5, 0.10, 0.07)
	r.tube(PackedVector3Array([Vector3(0, 0.1, -0.3), Vector3(0, 0.5, -0.2), Vector3(0, 0.95, -0.32)]), 0.035, "paint", 7)
	r.tube(PackedVector3Array([Vector3(0, 0.1, 0.3), Vector3(0, 0.8, 0.36), Vector3(0, 1.1, 0.30)]), 0.035, "paint", 7)
	r.tint(0.07)
	r.soft(Vector3(0, 1.0, -0.32), Vector3(0.2, 0.09, 0.28), 0.03, "vinyl")
	r.tube(PackedVector3Array([Vector3(-0.24, 1.18, 0.10), Vector3(-0.2, 1.14, 0.3), Vector3(0.2, 1.14, 0.3), Vector3(0.24, 1.18, 0.10)]), 0.018, "rubber", 6)
	r.solid(Vector3(0, 0.5, 0), Vector3(0.4, 1.0, 1.0))


static func _weights(r: PlaceMesh) -> void:
	r.tint(0.14)
	for y: float in [0.35, 0.72, 1.05]:
		r.push(Vector3(0, y, -0.2 - (1.05 - y) * 0.25), 0, 18)
		r.box(Vector3(-0.95, -0.02, -0.12), Vector3(0.95, 0.0, 0.12), "paint")
		for i in 8:
			if r.rng.randf() < 0.25:
				continue
			var x := -0.82 + i * 0.235
			var q := 0.035 + 0.006 * i
			r.tint(0.06)
			for s: float in [-1.0, 1.0]:
				r.push(Vector3(x, 0.06, s * 0.09), 0, 90)
				r.turned(Vector3(0, -0.03, 0), [[0.0, 0.0], [q + 0.02, 0.0], [q + 0.02, 0.06], [0.0, 0.06]], "rubber", 8)
				r.pop()
			r.plain()
			r.pipe(Vector3(x, 0.06, -0.07), Vector3(x, 0.06, 0.07), 0.013, "chrome", 6)
		r.pop()
	for x: float in [-0.92, 0.92]:
		r.tint(0.14)
		r.pipe(Vector3(x, 0, -0.35), Vector3(x, 1.12, -0.12), 0.03, "paint", 6)
	r.solid(Vector3(0, 0.55, -0.25), Vector3(2.0, 1.1, 0.5))


static func _hk_cart(r: PlaceMesh, o: Dictionary) -> void:  # the maid's cart: shelves of towels, a bag at one end, bottles on top
	r.push(Vector3.ZERO, 0, 0, float(o.get("tilt", 0.0)))
	r.c3(o.get("color", [0.42, 0.40, 0.36]), 0.05)
	for y: float in [0.18, 0.62, 1.05]:
		r.box(Vector3(-0.55, y, -0.24), Vector3(0.5, y + 0.03, 0.24), "plastic")
	r.box(Vector3(-0.57, 0.15, -0.25), Vector3(-0.54, 1.1, 0.25), "plastic")
	r.box(Vector3(0.49, 0.15, -0.25), Vector3(0.52, 1.1, 0.25), "plastic")
	for y: float in [0.21, 0.65]:
		for i in 5:
			for j in 3:
				if r.rng.randf() < 0.3:
					break
				r.vary(Color(0.72, 0.70, 0.64), 0.06)
				r.soft(Vector3(-0.44 + i * 0.2, y + 0.04 + j * 0.075, 0), Vector3(0.18, 0.07, 0.36), 0.028, "cloth")
	for i in 7:
		r.vary([Color(0.7, 0.68, 0.6), Color(0.24, 0.42, 0.52), Color(0.62, 0.52, 0.2)][i % 3], 0.1)
		r.turned(Vector3(-0.46 + i * 0.12, 1.08, r.rng.randf_range(-0.12, 0.12)), [[0.034, 0.0], [0.036, 0.13], [0.014, 0.16], [0.02, 0.2], [0.0, 0.2]], "plastic", 9)
	r.c3([0.30, 0.34, 0.40])
	r.turned(Vector3(0.74, 0.22, 0), [[0.17, 0.0], [0.24, 0.2], [0.22, 0.78], [0.19, 0.80], [0.18, 0.55], [0.0, 0.5]], "cloth", 14)
	r.pipe(Vector3(0.5, 1.02, -0.2), Vector3(0.96, 1.02, -0.2), 0.012, "steel", 5)
	r.pipe(Vector3(0.5, 1.02, 0.2), Vector3(0.96, 1.02, 0.2), 0.012, "steel", 5)
	for x: float in [-0.45, 0.42]:
		for z: float in [-0.2, 0.2]:
			r.tint(0.06)
			r.push(Vector3(x, 0.07, z), 0, 0, 90)
			r.turned(Vector3(0, -0.02, 0), [[0.0, 0.0], [0.07, 0.0], [0.07, 0.04], [0.0, 0.04]], "rubber", 12)
			r.pop()
	r.pop()
	r.solid(Vector3(0.12, 0.6, 0.04), Vector3(1.4, 1.2, 0.42))


static func _luggage(r: PlaceMesh, o: Dictionary) -> void:  # brass bird-cage trolley, with bags if full
	r.push(Vector3.ZERO, 0, 0, float(o.get("tilt", 0.0)))
	r.tint(0.34, 0.09, 0.08)
	r.soft(Vector3(0, 0.22, 0), Vector3(1.10, 0.08, 0.62), 0.02, "carpet")
	r.tint(0.66, 0.50, 0.22)
	for z: float in [-0.29, 0.29]:
		r.tube(PackedVector3Array([Vector3(-0.52, 0.22, z), Vector3(-0.52, 1.35, z), Vector3(-0.30, 1.75, z * 0.6), Vector3(0, 1.88, 0), Vector3(0.30, 1.75, z * 0.6), Vector3(0.52, 1.35, z), Vector3(0.52, 0.22, z)]), 0.018, "chrome", 7)
	r.pipe(Vector3(-0.52, 1.0, -0.29), Vector3(-0.52, 1.0, 0.29), 0.016, "chrome", 6)
	r.pipe(Vector3(-0.3, 1.74, 0), Vector3(0.3, 1.74, 0), 0.014, "chrome", 6)
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.22, 0.22]:
			r.tint(0.06)
			F.ball(r, Vector3(x, 0.09, z), 0.07, "rubber")
	if bool(o.get("full", true)):
		for q: Array in [[-0.28, 0.28, 0.5, [0.24, 0.17, 0.12]], [0.22, 0.24, 0.42, [0.20, 0.26, 0.34]], [-0.05, 0.62, 0.3, [0.42, 0.14, 0.12]]]:
			r.c3(q[3], 0.1)
			r.soft(Vector3(q[0], float(q[1]) + float(q[2]) * 0.5, 0), Vector3(0.46, q[2], 0.42), 0.04, "vinyl", r.rng.randf_range(-12, 12))
	r.pop()
	r.solid(Vector3(0, 0.6, 0), Vector3(1.1, 1.2, 0.62))


static func _rail_glass(r: PlaceMesh, o: Dictionary) -> void:  # glass balustrade along x, w long
	var w := float(o.w); var n := maxi(1, roundi(w / 1.4))
	for i in n:
		var a := -w * 0.5 + w * i / n + 0.03
		var b := -w * 0.5 + w * (i + 1) / n - 0.03
		if r.rng.randf() < 0.12:
			continue
		r.plain()
		r.quad(Vector3(b, 0.06, 0), Vector3(a, 0.06, 0), Vector3(a, 1.0, 0), Vector3(b, 1.0, 0), "glass")
		r.quad(Vector3(a, 0.06, 0.01), Vector3(b, 0.06, 0.01), Vector3(b, 1.0, 0.01), Vector3(a, 1.0, 0.01), "glass")
	for i in n + 1:
		r.tint(0.45)
		r.box(Vector3(-w * 0.5 + w * i / n - 0.02, 0, -0.02), Vector3(-w * 0.5 + w * i / n + 0.02, 1.02, 0.03), "steel")
	r.c3(o.get("wood", [0.30, 0.21, 0.14]))
	r.soft(Vector3(0, 1.05, 0.005), Vector3(w + 0.04, 0.06, 0.09), 0.02, "wood")
	r.solid(Vector3(0, 0.55, 0), Vector3(w, 1.1, 0.1))


static func _post(r: PlaceMesh, o: Dictionary) -> void:  # inside column, clad: w wide, up to h; base = stone to 1.1
	var w := float(o.get("w", 0.6)); var h := float(o.get("h", 3.6))
	var c: Array = o.get("color", [0.62, 0.59, 0.52])
	for f: Array in [["x", -w * 0.5, -1.0], ["x", w * 0.5, 1.0], ["z", -w * 0.5, -1.0], ["z", w * 0.5, 1.0]]:
		r.c3(o.get("stone", [0.80, 0.77, 0.72]))
		r.wface([f[0], float(f[1]) + float(f[2]) * 0.05, f[2]], -w * 0.5 - 0.05, w * 0.5 + 0.05, 0.0, float(o.get("base", 1.1)), 0.0, "ledgestone")
		r.c3(c)
		r.wface(f, -w * 0.5, w * 0.5, float(o.get("base", 1.1)), h, 0.0, str(o.get("mat", "plaster")))
	r.c3([0.56, 0.53, 0.47])
	r.soft(Vector3(0, float(o.get("base", 1.1)) + 0.03, 0), Vector3(w + 0.2, 0.07, w + 0.2), 0.012, "stone")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w + 0.1, h, w + 0.1))


static func _plate(r: PlaceMesh, o: Dictionary) -> void:  # a sign on the wall at +z: text in rows split by |, w wide
	var rows := str(o.text).split("|"); var w := float(o.get("w", 0.5)); var s := float(o.get("size", 0.07)); var y := float(o.get("y", 1.6)); var h := rows.size() * s * 1.7 + s * 0.8
	r.c3(o.get("face", [0.13, 0.14, 0.15]))
	r.soft(Vector3(0, y, -0.01), Vector3(w, h, 0.02), 0.004, "plastic")
	r.fit = w * 0.88
	for i in rows.size():
		var ink: Array = o.get("ink", [0.80, 0.77, 0.68])
		r.word(rows[i], str(o.get("font", "oswald")), s, Vector3(0, y + (rows.size() - 1) * s * 0.85 - i * s * 1.7, -0.022), 180.0, Color(ink[0], ink[1], ink[2]), float(o.get("lit", -1.0)), 0.004, 0.0)
	r.fit = 0.0


static func _sign_hang(r: PlaceMesh, o: Dictionary) -> void:  # a board hung under the ceiling at y, read from both sides
	var w := float(o.get("w", 1.6)); var h := float(o.get("h", 0.34)); var y := float(o.get("y", 2.5))
	r.c3(o.get("face", [0.13, 0.14, 0.15]))
	r.push(Vector3(0, y, 0), 0, 0, float(o.get("tilt", 0.0)))
	r.soft(Vector3.ZERO, Vector3(w, h, 0.05), 0.008, "plastic")
	var ink: Array = o.get("ink", [0.80, 0.77, 0.68])
	r.fit = w * 0.9
	for s: float in [0.0, 180.0]:
		r.word(str(o.text), "oswald", h * 0.5, Vector3(0, 0, 0.028 * (1.0 if s == 0.0 else -1.0)), s, Color(ink[0], ink[1], ink[2]), -1.0, 0.004, 0.0)
	r.fit = 0.0
	for x: float in [-w * 0.4, w * 0.4]:
		r.pipe(Vector3(x, h * 0.5, 0), Vector3(x, float(o.get("ceil", 3.5)) - y, 0), 0.005, "iron", 3)
	r.pop()


static func _sofa_l(r: PlaceMesh, o: Dictionary) -> void:  # low modern sofa w wide, open end; back at +z
	var w := float(o.get("w", 2.2)); var c: Array = o.get("color", [0.34, 0.36, 0.38])
	r.c3([0.2, 0.15, 0.1])
	r.box(Vector3(-w * 0.5 + 0.05, 0.0, -0.36), Vector3(w * 0.5 - 0.05, 0.14, 0.36), "wood")
	var n := maxi(1, roundi(w / 0.75))
	for i in n:
		r.c3(c, 0.06)
		var x := -w * 0.5 + w * (i + 0.5) / n
		if r.rng.randf() > 0.08:
			r.soft(Vector3(x, 0.32, -0.04), Vector3(w / n - 0.015, 0.2, 0.74), 0.06, "cloth", 0, -2)
		r.soft(Vector3(x, 0.60, 0.30), Vector3(w / n - 0.015, 0.46, 0.2), 0.08, "cloth", 0, 10)
	r.c3(c, 0.04)
	r.soft(Vector3(0, 0.40, 0.43), Vector3(w, 0.66, 0.1), 0.04, "cloth")
	r.soft(Vector3(-w * 0.5 - 0.06, 0.36, 0.03), Vector3(0.15, 0.46, 0.86), 0.05, "cloth")
	if r.rng.randf() < 0.6:
		r.c3(o.get("cushion", [0.55, 0.36, 0.12]), 0.1)
		r.soft(Vector3(w * 0.3, 0.55, 0.12), Vector3(0.42, 0.16, 0.42), 0.07, "cloth", 20, 60)
	r.solid(Vector3(0, 0.3, 0.05), Vector3(w + 0.1, 0.62, 0.86))


static func _low_table(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.1)); var d := float(o.get("d", 0.6))
	r.c3(o.get("wood", [0.30, 0.21, 0.14]), 0.04)
	r.soft(Vector3(0, 0.40, 0), Vector3(w, 0.05, d), 0.012, "wood")
	r.tint(0.10)
	for x: float in [-w * 0.42, w * 0.42]:
		r.tube(PackedVector3Array([Vector3(x, 0.38, -d * 0.4), Vector3(x, 0.01, -d * 0.4), Vector3(x, 0.01, d * 0.4), Vector3(x, 0.38, d * 0.4)]), 0.012, "iron", 5)
	for i in 3:
		r.vary([Color(0.50, 0.30, 0.2), Color(0.26, 0.34, 0.42), Color(0.55, 0.50, 0.3)][i], 0.1)
		r.bx(Vector3(r.rng.randf_range(-w, w) * 0.3, 0.43 + 0.004 * i, r.rng.randf_range(-d, d) * 0.2), Vector3(0.21, 0.006, 0.28), "plastic", r.rng.randf() * 360)
	r.solid(Vector3(0, 0.21, 0), Vector3(w, 0.43, d))


static func _high_table(r: PlaceMesh, o: Dictionary) -> void:  # communal table with stools: w long
	var w := float(o.get("w", 2.6))
	r.c3(o.get("wood", [0.36, 0.25, 0.16]), 0.04)
	r.soft(Vector3(0, 1.03, 0), Vector3(w, 0.07, 0.85), 0.012, "wood")
	r.tint(0.09)
	for x: float in [-w * 0.42, w * 0.42]:
		for z: float in [-0.32, 0.32]:
			r.box(Vector3(x - 0.03, 0, z - 0.03), Vector3(x + 0.03, 1.0, z + 0.03), "iron")
		r.box(Vector3(x - 0.02, 0.2, -0.32), Vector3(x + 0.02, 0.24, 0.32), "iron")
	F.leftovers(r, Vector3(-w * 0.4, 0, 0), Vector3(w * 0.4, 0, 0), 1.065, int(w * 2.5))
	r.solid(Vector3(0, 0.53, 0), Vector3(w, 1.06, 0.8))
	for s: float in [-1.0, 1.0]:
		for i in int(w / 0.7):
			if r.rng.randf() < 0.85:
				Seat.stool(r, Vector3(-w * 0.5 + (i + 0.5) * w / int(w / 0.7), 0, s * 0.72), "back", Color(0.30, 0.31, 0.32), r.rng.randf() < 0.15)


static func _pendant(r: PlaceMesh, o: Dictionary) -> void:  # n drum shades on cords along x at y, ceiling at ceil
	for i in int(o.get("n", 3)):
		var x := (i - (int(o.get("n", 3)) - 1) * 0.5) * float(o.get("gap", 1.4)); var y := float(o.get("y", 2.2)); var q := float(o.get("rad", 0.2))
		r.tint(0.08)
		r.pipe(Vector3(x, y + q, 0), Vector3(x, float(o.get("ceil", 3.6)), 0), 0.006, "iron", 4)
		r.c3(o.get("color", [0.10, 0.10, 0.10]), 0.05)
		r.turned(Vector3(x, y, 0), [[q, 0.0], [q * 0.92, q * 1.1], [0.03, q * 1.2], [0.0, q * 1.2]], "paint", 18)
		r.tint(0.6, 0.45, 0.2)
		r.turned(Vector3(x, y + 0.004, 0), [[0.0, q * 1.1], [q * 0.9, q * 1.04], [q * 0.97, 0.0]], "chrome", 18, true)
		if r.rng.randf() < float(o.get("lit", 0.4)):
			r.plain()
			F.ball(r, Vector3(x, y + 0.1, 0), 0.05, "lamp")


static func _ring_lamp(r: PlaceMesh, o: Dictionary) -> void:  # three big rings hung askew in a tall lobby; the lowest at y
	var y := float(o.get("y", 4.4)); var ceil_y := float(o.get("ceil", 7.0))
	for q: Array in [[1.15, 0.0, 6.0, -0.3], [0.8, 0.55, -9.0, 0.35], [0.5, 1.05, 14.0, -0.1]]:
		r.push(Vector3(q[3], y + float(q[1]), 0.0), 0, float(q[2]), float(q[2]) * 0.6)
		r.tint(0.45, 0.33, 0.16)
		r.ring(Vector3.ZERO, float(q[0]), 0.045, "chrome", 40, Basis(), 6)
		r.plain()
		for i in 5:
			if r.rng.randf() < 0.5:
				var a := TAU * i / 5.0
				r.bx(Vector3(sin(a) * float(q[0]), -0.05, cos(a) * float(q[0])), Vector3(0.36, 0.012, 0.04), "lamp", rad_to_deg(a))
		for i in 3:
			var a := TAU * i / 3.0
			r.tint(0.1)
			r.pipe(Vector3(sin(a) * float(q[0]), 0, cos(a) * float(q[0])), Vector3(0, ceil_y - y - float(q[1]), 0), 0.004, "iron", 3)
		r.pop()


static func _curtain(r: PlaceMesh, o: Dictionary) -> void:  # sheets on a line between cots: w long along x, h high
	var w := float(o.w); var h := float(o.get("h", 1.9))
	r.tint(0.3)
	r.pipe(Vector3(-w * 0.5, h, 0), Vector3(w * 0.5, h, 0), 0.006, "iron", 4)
	for x: float in [-w * 0.5, w * 0.5]:
		r.pipe(Vector3(x, 0, 0), Vector3(x, h + 0.05, 0), 0.018, "steel", 6)
	var n := int(w / 0.13)
	for i in n:
		if (i / 14) % 4 == 3 and r.rng.randf() < 0.9:
			continue
		var a := -w * 0.5 + w * i / n
		var b := -w * 0.5 + w * (i + 1) / n
		r.vary([Color(0.62, 0.60, 0.54), Color(0.44, 0.52, 0.54), Color(0.60, 0.55, 0.42)][(i / 14) % 3], 0.05)
		r.face([Vector3(a, 0.22 + 0.05 * sin(i * 0.6), 0.05 * float(i % 2)), Vector3(b, 0.22 + 0.05 * sin((i + 1) * 0.6), 0.05 * float((i + 1) % 2)), Vector3(b, h, 0), Vector3(a, h, 0)], "cloth", true)


static func _crates(r: PlaceMesh, o: Dictionary) -> void:  # the government's boxes: olive, white stencils, an eagle nobody drew here
	var words: Array = o.get("words", ["PROPERTY OF NOBODY", "SITE 3", "RATIONS", "BLANKETS 40"])
	var i := 0
	for q: Array in o.get("at", [[0, 0, 0], [1.05, 0, 0.1], [0.5, 0.62, 0.05]]):
		r.push(Vector3(q[0], q[1], q[2]), r.rng.randf_range(-6, 6))
		r.vary(Color(0.28, 0.31, 0.20), 0.08)
		r.soft(Vector3(0, 0.30, 0), Vector3(1.0, 0.6, 0.62), 0.015, "paint")
		r.tint(0.20, 0.22, 0.14)
		for x: float in [-0.44, 0.44]:
			r.box(Vector3(x - 0.04, 0, -0.325), Vector3(x + 0.04, 0.61, 0.325), "paint")
		r.fit = 0.74
		r.word(str(words[i % words.size()]), "stencil", 0.13, Vector3(0, 0.33, -0.316), 180.0, Color(0.70, 0.68, 0.58), -1.0, 0.003)
		r.fit = 0.0
		if bool(o.get("slim", false)):  # back against a wall: the box stays inside the strip the walk map leaves free along it
			r.solid(Vector3(0, 0.3, 0.16), Vector3(1.0, 0.61, 0.32))
		else:
			r.solid(Vector3(0, 0.3, 0), Vector3(1.0, 0.61, 0.64))
		r.pop()
		i += 1


static func _fire_door(r: PlaceMesh, o: Dictionary) -> void:  # shut double doors with bars and chain, in the wall at +z
	var w := float(o.get("w", 1.8)); var c: Array = o.get("color", [0.42, 0.40, 0.36])
	r.c3([c[0] * 0.7, c[1] * 0.7, c[2] * 0.7])
	for q: Array in [[-w * 0.5 - 0.08, 0, -w * 0.5, 2.23], [w * 0.5, 0, w * 0.5 + 0.08, 2.23], [-w * 0.5, 2.15, w * 0.5, 2.23]]:
		r.box(Vector3(q[0], q[1], -0.05), Vector3(q[2], q[3], 0.0), "paint")
	for s: float in [-1.0, 1.0]:
		r.c3(c, 0.05)
		r.box(Vector3(0.006 if s > 0 else -w * 0.5, 0.01, -0.03), Vector3(w * 0.5 if s > 0 else -0.006, 2.15, 0.0), "paint")
		r.tint(0.04)
		r.box(Vector3(s * w * 0.25 - 0.1, 1.3, -0.034), Vector3(s * w * 0.25 + 0.1, 1.85, -0.03), "glass_dark")
		r.tint(0.55)
		r.box(Vector3(s * w * 0.25 - w * 0.2, 0.95, -0.10), Vector3(s * w * 0.25 + w * 0.2, 1.03, -0.05), "steel")
	if bool(o.get("chain", true)):
		for i in 9:
			r.tint(0.36, 0.30, 0.26)
			r.ring(Vector3(-0.2 + i * 0.05, 0.93 - 0.06 * sin(PI * i / 8.0), -0.115), 0.022, 0.006, "rust", 9, Basis(Vector3.RIGHT if i % 2 else Vector3.UP, PI * 0.5), 5)


static func _tank(r: PlaceMesh, o: Dictionary) -> void:  # a water bladder / tote in a cage, WATER 4 L EACH
	r.vary(Color(0.52, 0.55, 0.52), 0.05)
	r.soft(Vector3(0, 0.66, 0), Vector3(0.96, 0.98, 1.1), 0.08, "plastic")
	r.tint(0.5)
	for y: float in [0.2, 0.5, 0.8, 1.12]:
		for s: float in [-1.0, 1.0]:
			r.pipe(Vector3(-0.51, y, s * 0.58), Vector3(0.51, y, s * 0.58), 0.012, "steel", 5)
			r.pipe(Vector3(s * 0.51, y, -0.58), Vector3(s * 0.51, y, 0.58), 0.012, "steel", 5)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			r.pipe(Vector3(-0.51 + i * 0.204, 0.16, s * 0.58), Vector3(-0.51 + i * 0.204, 1.15, s * 0.58), 0.009, "steel", 4)
	r.c3([0.42, 0.33, 0.22])
	r.box(Vector3(-0.52, 0, -0.6), Vector3(0.52, 0.13, 0.6), "plank")
	r.fit = 0.8
	r.word(str(o.get("text", "WATER 4 L A HEAD")), "stencil", 0.14, Vector3(0, 0.66, -0.56), 180.0, Color(0.10, 0.12, 0.2), -1.0, 0.003)
	r.fit = 0.0
	r.solid(Vector3(0, 0.6, 0), Vector3(1.05, 1.2, 1.2))


static func _decon(r: PlaceMesh) -> void:  # a shower frame of pipes over a paddling pool: strip, scrub, next
	r.tint(0.24, 0.40, 0.55)
	r.ring(Vector3(0, 0.12, 0), 0.95, 0.11, "vinyl", 28, Basis(), 8)
	r.c3([0.13, 0.15, 0.10])
	r.turned(Vector3(0, 0.06, 0), [[0.0, 0.0], [0.9, 0.0]], "glass_wet", 24)
	r.tint(0.6)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.7, 0.7]:
			r.pipe(Vector3(x, 0, z), Vector3(x, 2.25, z), 0.02, "steel", 6)
		r.pipe(Vector3(x, 2.25, -0.7), Vector3(x, 2.25, 0.7), 0.02, "steel", 6)
	for z: float in [-0.7, 0.0, 0.7]:
		r.pipe(Vector3(-1.0, 2.25, z), Vector3(1.0, 2.25, z), 0.02, "steel", 6)
	for x: float in [-0.5, 0.0, 0.5]:
		r.turned(Vector3(x, 2.13, 0), [[0.0, 0.0], [0.06, 0.0], [0.02, 0.06], [0.015, 0.12]], "chrome", 10)
	for i in 10:
		r.vary(Color(0.55, 0.62, 0.62), 0.03)
		var a := -1.0 + 0.2 * i
		r.face([Vector3(a, 0.25, 0.72 + 0.03 * (i % 2)), Vector3(a + 0.2, 0.25, 0.72 + 0.03 * ((i + 1) % 2)), Vector3(a + 0.2, 2.22, 0.7), Vector3(a, 2.22, 0.7)], "cloth", true)


static func _suit(r: PlaceMesh, o: Dictionary) -> void:  # a clean white overall and a gas mask on a hook in the wall at +z
	r.vary(Color(0.70, 0.69, 0.64), 0.03)
	r.push(Vector3(0, 0, -0.10))
	r.soft(Vector3(0, 1.28, 0), Vector3(0.46, 0.62, 0.14), 0.06, "cloth")
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * 0.2, 1.52, 0), Vector3(s * 0.30, 1.2, -0.02), Vector3(s * 0.29, 0.86, 0.0)]), 0.06, "cloth", 8)
		r.tube(PackedVector3Array([Vector3(s * 0.11, 1.0, 0), Vector3(s * 0.13, 0.6, -0.02), Vector3(s * 0.12, 0.2, 0.0)]), 0.085, "cloth", 8)
	if bool(o.get("mask", true)):
		r.tint(0.08)
		F.blob(r, Vector3(0, 1.74, -0.02), Vector3(0.10, 0.13, 0.09), "rubber")
		r.tint(0.30)
		for s: float in [-1.0, 1.0]:
			r.push(Vector3(s * 0.045, 1.77, -0.105), 0, -90)
			r.turned(Vector3.ZERO, [[0.0, 0.0], [0.035, 0.0], [0.035, 0.012], [0.0, 0.010]], "glass_dark", 12)
			r.pop()
		r.push(Vector3(0, 1.67, -0.12), 0, -70)
		r.turned(Vector3.ZERO, [[0.0, 0.0], [0.045, 0.0], [0.05, 0.05], [0.0, 0.05]], "steel", 12)
		r.pop()
	r.pop()


static func _exit(r: PlaceMesh) -> void:
	r.tint(0.7, 0.68, 0.6)
	r.soft(Vector3(0, 2.42, -0.03), Vector3(0.34, 0.2, 0.05), 0.01, "plastic")
	r.word("EXIT", "oswald", 0.12, Vector3(0, 2.42, -0.058), 180.0, Color(0.85, 0.10, 0.06), 0.0 if r.rng.randf() < 0.5 else -1.0, 0.004, 0.0)


static func _chair_stack(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 6)):
		r.push(Vector3(0, i * 0.115, -i * 0.012), r.rng.randf_range(-2, 2))
		for s: float in [-1.0, 1.0]:
			r.tint(0.3)
			r.tube(PackedVector3Array([Vector3(s * 0.20, 0, -0.20), Vector3(s * 0.19, 0.44, -0.18), Vector3(s * 0.19, 0.45, 0.18), Vector3(s * 0.19, 0.88, 0.24)]), 0.011, "steel", 5)
		r.c3(o.get("color", [0.42, 0.34, 0.22]), 0.08)
		r.soft(Vector3(0, 0.475, 0), Vector3(0.44, 0.06, 0.42), 0.025, "vinyl")
		r.soft(Vector3(0, 0.76, 0.225), Vector3(0.42, 0.28, 0.05), 0.02, "vinyl", 0, 7)
		r.pop()
	r.solid(Vector3(0, 0.7, 0), Vector3(0.46, 1.4, 0.5))


static func _divider(r: PlaceMesh, o: Dictionary) -> void:  # folding wall of panels along x, w long, h high, some folded back
	var w := float(o.w); var h := float(o.get("h", 3.2)); var n := maxi(2, roundi(w / 1.2))
	for i in n:
		if o.has("gap") and i in o.gap:
			continue
		r.push(Vector3(-w * 0.5 + w * (i + 0.5) / n, 0, 0), 0.0)
		r.c3(o.get("color", [0.50, 0.46, 0.38]), 0.05)
		r.box(Vector3(-w / n * 0.5 + 0.01, 0.02, -0.05), Vector3(w / n * 0.5 - 0.01, h, 0.05), "weave")
		r.tint(0.5)
		r.box(Vector3(-w / n * 0.5, 0.0, -0.055), Vector3(-w / n * 0.5 + 0.02, h, 0.055), "alum")
		r.solid(Vector3(0, h * 0.5, 0), Vector3(w / n, h, 0.12))
		r.pop()


static var _prints := {}


# A picture of assets/places/hotel_prints.png, w wide, middle at c on a wall at +z; framed = material of a frame.
static func hpic(r: PlaceMesh, name: String, c: Vector3, w: float, roll := 0.0, framed := "", wood := [0.24, 0.17, 0.11]) -> void:
	if _prints.is_empty():
		_prints = DataLoader.load_json("res://data/landmarks/hotel_prints.json").prints
	if not _prints.has(name):
		push_error("hotels: no print '%s'" % name)
		return
	var q: Array = _prints[name]
	var h := w / float(q[4])
	r.push(c, 0, 0, roll)
	if framed != "":
		r.c3(wood)
		r.box(Vector3(-w * 0.5 - 0.04, -h * 0.5 - 0.04, -0.03), Vector3(w * 0.5 + 0.04, h * 0.5 + 0.04, 0.004), framed)
	r.col = Color.WHITE
	var z := -0.034 if framed != "" else -0.004
	r.quad(Vector3(w * 0.5, -h * 0.5, z), Vector3(-w * 0.5, -h * 0.5, z), Vector3(-w * 0.5, h * 0.5, z), Vector3(w * 0.5, h * 0.5, z), "hprints", Rect2(q[0], q[1], q[2], q[3]))
	r.pop()


# Luggage nobody came back for: cases heaped within rad, h high, tags on some.
static func _bag_heap(r: PlaceMesh, o: Dictionary) -> void:
	var rad := float(o.get("rad", 1.8)); var h := float(o.get("h", 1.3)); var flat := float(o.get("flat", 1.0))
	var c := [[0.30, 0.20, 0.13], [0.18, 0.23, 0.32], [0.38, 0.12, 0.11], [0.12, 0.12, 0.13], [0.26, 0.30, 0.22], [0.44, 0.36, 0.22], [0.34, 0.20, 0.30]]
	var layers := maxi(1, roundi(h / 0.27))
	var i := 0
	for l in layers:  # layer on layer, each smaller and lying on the one below: nothing hangs in the air
		var R := rad * (1.0 - 0.85 * float(l) / layers)
		var m := maxi(1, int(R * R * 6.4))
		for q in m:
			var t := sqrt((q + 0.5) / m)
			var a := q * 2.4 + l * 0.9
			if l < layers - 1 and t < 0.5 and layers > 2:
				continue  # inside the heap
			i += 1
			var s := Vector3(r.rng.randf_range(0.5, 0.82), r.rng.randf_range(0.27, 0.34), r.rng.randf_range(0.36, 0.54))
			var lean := minf(l, 1.0) * 6.0
			r.push(Vector3(sin(a) * R * t, l * 0.245 + s.y * 0.5 - 0.01, cos(a) * R * t * flat), r.rng.randf() * 360, r.rng.randf_range(-lean, lean), r.rng.randf_range(-lean, lean))
			r.c3(c[r.rng.randi() % c.size()], 0.15)
			r.soft(Vector3.ZERO, s, 0.045, "vinyl")
			r.tint(0.08)
			r.tube(PackedVector3Array([Vector3(-0.08, 0, -s.z * 0.5 - 0.005), Vector3(-0.06, 0, -s.z * 0.5 - 0.05), Vector3(0.06, 0, -s.z * 0.5 - 0.05), Vector3(0.08, 0, -s.z * 0.5 - 0.005)]), 0.01, "plastic", 5)
			if i % 3 == 0:
				r.c3([[0.72, 0.58, 0.10], [0.70, 0.68, 0.62]][i % 2])
				r.bx(Vector3(0.12, s.y * 0.2, -s.z * 0.5 - 0.02), Vector3(0.05, 0.11, 0.003), "plastic", 0, 0, 20)
			r.pop()
	r.solid(Vector3(0, h * 0.4, 0), Vector3(rad * 1.3, h * 0.8, rad * 1.3 * flat))
	r.solid(Vector3(0, 0.14, 0), Vector3(rad * 1.9, 0.28, rad * 1.9 * flat))
