# PlacePolice - D-224 the police station: cell furniture, the bullpen's double desks, lockers, gun racks (most of them empty), the radio desk, evidence boxes, the fingerprint
# desk, briefing chairs and lectern, a bench with handcuffs, the height chart, a board with strings on it, riot shields in a barricade, a shooting target.
# Every piece: front = -z, y 0 = floor. Depends on: PlaceMesh, kitchen.gd (monitor, chair, cup), goods.gd, bars/{fittings, seating}.gd.
extends RefCounted

const Goods := preload("res://tools/landmarks/places/goods.gd")
const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"cell_bunk": _bunk(r)
		"cell_toilet": _pot(r)
		"desk_pair": _desks(r, o)
		"lockers": _lockers(r, o)
		"gun_rack": _guns(r, o)
		"gun_table": _gun_table(r, o)
		"radio_desk": _radio(r)
		"evidence": _evidence(r, o)
		"prints_desk": _prints(r)
		"briefing": _briefing(r, o)
		"lectern": _lectern(r, o)
		"cuff_bench": _cuffs(r, o)
		"height_chart": _height(r)
		"case_board": _board(r)
		"shield": _shield(r)
		"shield_wall": _shields(r, o)
		"file_row": _files(r, o)
		"target": _target(r, o)
		_: return false
	r.plain()
	return true


static func _bunk(r: PlaceMesh) -> void:  # welded to the wall at +z
	for y: float in [0.46, 1.36]:
		r.tint(0.7)
		r.box(Vector3(-0.95, y - 0.04, -0.72), Vector3(0.95, y, 0.0), "iron")
		r.box(Vector3(-0.95, y - 0.10, -0.74), Vector3(0.95, y + 0.02, -0.70), "iron")
		for x: float in [-0.93, 0.93]:
			r.pipe(Vector3(x, y, -0.70), Vector3(x, y + 0.5, -0.01), 0.008, "iron", 4)
		if r.rng.randf() < 0.8:
			r.vary(Color(0.34, 0.38, 0.36), 0.12)
			r.soft(Vector3(r.rng.randf_range(-0.03, 0.03), y + 0.05, -0.36), Vector3(1.84, 0.09, 0.64), 0.04, "cloth", r.rng.randf_range(-3, 3))
			r.vary(Color(0.50, 0.48, 0.42), 0.1)
			r.soft(Vector3(0.2, y + 0.11, -0.36), Vector3(1.0, 0.04, 0.70), 0.018, "cloth", r.rng.randf_range(-12, 12))
	r.solid(Vector3(0, 0.23, -0.36), Vector3(1.9, 0.46, 0.72))
	r.solid(Vector3(0, 1.34, -0.36), Vector3(1.9, 0.12, 0.72))


static func _pot(r: PlaceMesh) -> void:  # steel basin and toilet in one, on the wall at +z
	r.tint(0.72)
	r.soft(Vector3(0, 0.50, -0.14), Vector3(0.42, 1.0, 0.28), 0.03, "steel")
	r.turned(Vector3(0, 0.12, -0.42), [[0.0, 0.0], [0.13, 0.02], [0.20, 0.24], [0.21, 0.30], [0.15, 0.30], [0.10, 0.18], [0.0, 0.16]], "steel", 14)
	r.tint(0.12, 0.10, 0.07)
	r.turned(Vector3(0, 0.30, -0.42), [[0.0, 0.0], [0.135, 0.0]], "paint", 12)
	r.tint(0.3)
	r.soft(Vector3(0, 1.0, -0.15), Vector3(0.30, 0.02, 0.18), 0.008, "chrome")
	r.solid(Vector3(0, 0.5, -0.24), Vector3(0.42, 1.0, 0.5))


# Two desks front to front (long axis x), a low screen between: monitors, trays, coffee, chairs.
static func _desks(r: PlaceMesh, o: Dictionary) -> void:
	for s: float in [0.0, 180.0]:
		r.push(Vector3.ZERO, s)
		r.push(Vector3(0, 0, -0.38))
		Kitchen._manager(r, {"w": 1.6, "color": o.get("color", [0.40, 0.38, 0.34])})
		r.pop()
		r.vary(Color(0.32, 0.30, 0.27), 0.2)
		r.soft(Vector3(0.62, 0.79, -0.3), Vector3(0.26, 0.06, 0.34), 0.012, "plastic")
		Kitchen.cup(r, Vector3(-0.5, 0.75, -0.2))
		r.pop()
	r.vary(Color(0.26, 0.34, 0.40), 0.05)
	r.soft(Vector3(0, 0.98, 0), Vector3(1.6, 0.44, 0.04), 0.014, "cloth")
	if r.rng.randf() < 0.6:
		r.pic(["wanted_0", "wanted_1", "wanted_2", "poster_missing"][r.rng.randi() % 4], Vector3(-0.4, 1.0, -0.026), Vector3(0, 0, -1), 0.24, r.rng.randf_range(-6, 6))


# n tall lockers against a wall (+z); some doors hang open.
static func _lockers(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 5))
	var c: Array = o.get("color", [0.24, 0.32, 0.38])
	var w := n * 0.38
	r.c3([c[0] * 0.6, c[1] * 0.6, c[2] * 0.6])
	r.box(Vector3(-w * 0.5, 0.0, -0.02), Vector3(w * 0.5, 1.9, 0.0), "paint")
	r.box(Vector3(-w * 0.5, 0.0, -0.46), Vector3(w * 0.5, 0.08, 0.0), "paint")
	r.box(Vector3(-w * 0.5, 1.86, -0.46), Vector3(w * 0.5, 1.9, 0.0), "paint")
	for i in n + 1:
		r.box(Vector3(-w * 0.5 + i * 0.38 - 0.008, 0.08, -0.46), Vector3(-w * 0.5 + i * 0.38 + 0.008, 1.86, 0.0), "paint")
	for i in n:
		var x := -w * 0.5 + i * 0.38
		var open := r.rng.randf() < 0.3
		r.c3(c, 0.1)
		r.push(Vector3(x + 0.01, 0, -0.465), -r.rng.randf_range(60, 115) if open else 0.0)
		r.soft(Vector3(0.18, 0.97, -0.008), Vector3(0.355, 1.76, 0.02), 0.006, "paint")
		r.tint(0.05)
		for k in 4:
			r.bx(Vector3(0.18, 1.58 + k * 0.05, -0.019), Vector3(0.18, 0.012, 0.003), "paint")
		r.tint(1)
		r.bx(Vector3(0.31, 1.0, -0.025), Vector3(0.02, 0.12, 0.02), "chrome")
		r.pop()
		if open:
			r.c3([0.2, 0.2, 0.2])
			r.box(Vector3(x + 0.01, 1.5, -0.44), Vector3(x + 0.37, 1.515, -0.02), "paint")
			r.vary(Color(0.12, 0.16, 0.24), 0.2)
			r.soft(Vector3(x + 0.19, 1.05, -0.2), Vector3(0.10, 0.8, 0.3), 0.04, "cloth", 0, 0, 3)
			F.boot(r, Vector3(x + 0.13, 0.08, -0.25), 180)
	r.solid(Vector3(0, 0.95, -0.23), Vector3(w, 1.9, 0.46))


# Long guns in a wall rack, w wide. guns = share that is left (0..1).
static func _guns(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4))
	var left := float(o.get("guns", 0.25))
	r.tint(0.20, 0.22, 0.22)
	r.box(Vector3(-w * 0.5, 0.25, -0.03), Vector3(w * 0.5, 1.95, 0.0), "paint")
	r.box(Vector3(-w * 0.5, 0.25, -0.30), Vector3(w * 0.5, 0.33, 0.0), "paint")
	r.box(Vector3(-w * 0.5, 1.12, -0.14), Vector3(w * 0.5, 1.18, 0.0), "paint")
	r.c3([0.6, 0.12, 0.08])
	r.box(Vector3(-w * 0.5, 1.88, -0.032), Vector3(w * 0.5, 1.95, -0.03), "paint")
	var n := int(w / 0.17)
	for i in n:
		var x := -w * 0.5 + 0.1 + i * 0.17
		r.tint(0.08)
		r.box(Vector3(x - 0.035, 1.12, -0.19), Vector3(x - 0.02, 1.18, -0.12), "rubber")
		r.box(Vector3(x + 0.02, 1.12, -0.19), Vector3(x + 0.035, 1.18, -0.12), "rubber")
		if r.rng.randf() < left:  # a plain long gun in the rack
			r.vary(Color(0.09, 0.09, 0.10), 0.2)
			r.pipe(Vector3(x, 0.92, -0.15), Vector3(x, 1.46, -0.10), 0.012, "steel", 6)
			r.bx(Vector3(x, 0.84, -0.165), Vector3(0.035, 0.30, 0.055), "plastic", 0, 5)
			r.vary(Color(0.24, 0.15, 0.09) if i % 2 == 0 else Color(0.09, 0.09, 0.09), 0.2)
			r.soft(Vector3(x, 0.53, -0.21), Vector3(0.04, 0.38, 0.11), 0.016, "wood", 0, 9)
	r.solid(Vector3(0, 1.1, -0.08), Vector3(w, 1.7, 0.18))


# A steel bench with cleaning mat, parts, magazines and shells.
static func _gun_table(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.0))
	r.steel_unit(Vector3.ZERO, Vector3(w, 0.92, 0.7), roundi(w / 0.6), Color(0.30, 0.33, 0.30))
	r.tint(0.10, 0.16, 0.12)
	r.box(Vector3(-0.5, 0.92, -0.25), Vector3(0.4, 0.928, 0.2), "rubber")
	for i in 5:
		r.vary(Color(0.10, 0.10, 0.11), 0.2)
		r.pipe(Vector3(-0.4 + i * 0.16, 0.945, -0.15), Vector3(-0.36 + i * 0.16, 0.945, 0.1), 0.012, "steel", 6)
	for i in 6:
		r.vary(Color(0.14, 0.14, 0.14), 0.2)
		r.bx(Vector3(r.rng.randf_range(0.45, w * 0.46), 0.935, r.rng.randf_range(-0.25, 0.2)), Vector3(0.03, 0.025, 0.12), "steel", r.rng.randf() * 180)
	for i in 14:
		r.tint(0.72, 0.52, 0.22)
		r.bx(Vector3(r.rng.randf_range(-w * 0.46, -0.52), 0.927, r.rng.randf_range(-0.28, 0.24)), Vector3(0.012, 0.012, 0.05), "chrome", r.rng.randf() * 180)


# The dispatcher's console: a bent desk, screens, a map, the microphone.
static func _radio(r: PlaceMesh) -> void:
	for s: float in [-1.0, 0.0, 1.0]:
		r.push(Vector3(s * 1.15, 0, -absf(s) * 0.42), s * 34)
		r.tint(0.36, 0.35, 0.32)
		r.soft(Vector3(0, 0.73, 0), Vector3(1.22, 0.05, 0.8), 0.014, "plastic")
		r.box(Vector3(-0.56, 0, 0.02), Vector3(0.56, 0.7, 0.36), "plastic")
		r.tint(0.18, 0.19, 0.19)
		r.soft(Vector3(0, 1.02, 0.26), Vector3(1.16, 0.56, 0.22), 0.03, "plastic", 0, -10)
		r.push(Vector3(0, 1.02, 0.15), 0, -10)
		r.box(Vector3(-0.48, -0.16, -0.012), Vector3(-0.02, 0.2, 0.0), "screen" if s == 0.0 else "glass_dark")
		for i in 12:
			r.vary([Color(0.6, 0.1, 0.07), Color(0.7, 0.6, 0.2), Color(0.5, 0.5, 0.46), Color(0.2, 0.42, 0.24)][i % 4], 0.2)
			r.bx(Vector3(0.10 + (i % 4) * 0.1, 0.14 - (i / 4) * 0.11, -0.012), Vector3(0.055, 0.05, 0.02), "plastic")
		r.pop()
		r.solid(Vector3(0, 0.6, 0.06), Vector3(1.22, 1.2, 0.76))
		r.pop()
	r.tint(0.1)
	r.turned(Vector3(0.3, 0.755, -0.15), [[0.0, 0.0], [0.07, 0.0], [0.06, 0.02], [0.0, 0.025]], "plastic", 10)
	r.tube(PackedVector3Array([Vector3(0.3, 0.77, -0.15), Vector3(0.3, 0.95, -0.12), Vector3(0.28, 1.05, -0.2)]), 0.006, "chrome", 5)
	r.soft(Vector3(0.28, 1.06, -0.22), Vector3(0.04, 0.04, 0.09), 0.018, "rubber")
	Kitchen.chair(r, Vector3(0.1, 0, -0.95), 170)


# Shelves of numbered boxes; w wide.
static func _evidence(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4))
	r.tint(0.42, 0.43, 0.42)
	for x: float in [-w * 0.5, 0.0, w * 0.5]:
		for z: float in [-0.44, -0.02]:
			r.box(Vector3(x - 0.02, 0, z - 0.02), Vector3(x + 0.02, 2.2, z + 0.02), "steel")
	for l in 4:
		var y := 0.12 + l * 0.54
		r.tint(0.42, 0.43, 0.42)
		r.box(Vector3(-w * 0.5, y - 0.03, -0.46), Vector3(w * 0.5, y, 0.0), "steel")
		var x := -w * 0.5 + 0.04
		while x < w * 0.5 - 0.34:
			if r.rng.randf() < 0.72:
				var hh := r.rng.randf_range(0.24, 0.32)
				Goods.carton(r, Vector3(x + 0.17, y, -0.22), Vector3(0.32, hh, 0.40), r.rng.randf_range(-6, 6), r.rng.randf() < 0.2)
				r.tint(0.80, 0.78, 0.70)
				r.bx(Vector3(x + 0.17, y + hh * 0.5, -0.425), Vector3(0.16, 0.09, 0.004), "paint", r.rng.randf_range(-4, 4))
			x += 0.36
	r.solid(Vector3(0, 1.1, -0.23), Vector3(w, 2.2, 0.46))


static func _prints(r: PlaceMesh) -> void:  # stand with ink pad, cards and a camera on a post
	r.steel_unit(Vector3.ZERO, Vector3(1.3, 1.02, 0.6), 2, Color(0.44, 0.44, 0.40))
	r.tint(0.05, 0.05, 0.08)
	r.soft(Vector3(-0.3, 1.03, -0.1), Vector3(0.3, 0.02, 0.18), 0.006, "plastic")
	for i in 5:
		r.vary(Color(0.80, 0.78, 0.70), 0.05)
		r.bx(Vector3(0.25 + r.rng.randf_range(-0.15, 0.15), 1.022 + i * 0.001, r.rng.randf_range(-0.2, 0.05)), Vector3(0.2, 0.001, 0.2), "paint", r.rng.randf_range(-40, 40))
	r.tint(1)
	r.pipe(Vector3(0.5, 1.02, 0.1), Vector3(0.5, 1.6, 0.1), 0.014, "chrome", 6)
	r.tint(0.12)
	r.soft(Vector3(0.5, 1.64, 0.06), Vector3(0.16, 0.11, 0.12), 0.015, "plastic")
	r.push(Vector3(0.5, 1.64, 0.0), 0, -90)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.036, 0.0], [0.036, 0.07], [0.028, 0.07], [0.0, 0.05]], "plastic", 10)
	r.pop()


# rows x n folding chairs looking to -z, some fallen.
static func _briefing(r: PlaceMesh, o: Dictionary) -> void:
	for j in int(o.get("rows", 3)):
		for i in int(o.get("n", 5)):
			if r.rng.randf() < 0.12:
				continue
			Seat.chair(r, Vector3((i - (int(o.get("n", 5)) - 1) * 0.5) * 0.72 + r.rng.randf_range(-0.05, 0.05), 0, j * 0.95), r.rng.randf_range(-12, 12), "vinyl", Color(0.16, 0.20, 0.26), r.rng.randf() < 0.16)


static func _lectern(r: PlaceMesh, o: Dictionary) -> void:
	r.tint(0.40, 0.27, 0.17)
	r.soft(Vector3(0, 0.55, 0), Vector3(0.6, 1.1, 0.44), 0.02, "wood")
	r.soft(Vector3(0, 1.13, 0.02), Vector3(0.68, 0.04, 0.52), 0.014, "wood", 0, -14)
	r.tint(0.80, 0.78, 0.70)
	r.bx(Vector3(0.02, 1.165, 0.0), Vector3(0.21, 0.004, 0.29), "paint", 8, -14)
	r.word(str(o.get("text", "KPD")), "oswald", 0.2, Vector3(0, 0.72, -0.226), 180, Color(0.72, 0.60, 0.26), -1.0, 0.02, 0.0)
	r.solid(Vector3(0, 0.58, 0), Vector3(0.62, 1.16, 0.46))


static func _cuffs(r: PlaceMesh, o: Dictionary) -> void:  # a bench with a rail and somebody's handcuffs
	var w := float(o.get("w", 2.2))
	r.tint(0.40, 0.28, 0.18)
	r.soft(Vector3(0, 0.44, -0.22), Vector3(w, 0.05, 0.40), 0.014, "wood")
	for s: float in [-1.0, 1.0]:
		r.tint(0.3)
		r.box(Vector3(s * (w * 0.5 - 0.15) - 0.03, 0, -0.38), Vector3(s * (w * 0.5 - 0.15) + 0.03, 0.42, -0.06), "iron")
	r.tint(1)
	r.pipe(Vector3(-w * 0.5, 0.72, -0.10), Vector3(w * 0.5, 0.72, -0.10), 0.018, "chrome", 7)
	for x: float in [-w * 0.28, w * 0.2]:
		for y: float in [0.68, 0.56]:
			var pts := PackedVector3Array()
			for i in 11:
				var a := TAU * i / 10.0
				pts.append(Vector3(x + cos(a) * 0.045, y + sin(a) * 0.045, -0.11))
			r.tube(pts, 0.006, "chrome", 4)
	r.solid(Vector3(0, 0.23, -0.22), Vector3(w, 0.46, 0.42))


static func _height(r: PlaceMesh) -> void:  # lines on the wall at +z, 1.0 to 2.1 m
	r.tint(0.74, 0.72, 0.64)
	r.box(Vector3(-0.8, 0.95, -0.012), Vector3(0.8, 2.15, -0.004), "paint")
	for i in 12:
		r.tint(0.10)
		var y := 1.0 + i * 0.1
		r.box(Vector3(-0.78, y - 0.004, -0.016), Vector3(0.78 if i % 2 == 0 else 0.5, y + 0.004, -0.0125), "paint")
		if i % 2 == 0:
			r.word("%d" % (100 + i * 10), "oswald", 0.07, Vector3(0.66, y + 0.05, -0.0125), 180, Color(0.1, 0.1, 0.1), -1.0, 0.002, 0.0)


# The case board: photos, notes, red string between them.
static func _board(r: PlaceMesh) -> void:
	r.tint(0.46, 0.33, 0.21)
	r.soft(Vector3(0, 1.5, -0.03), Vector3(2.4, 1.3, 0.05), 0.012, "wood")
	r.tint(0.56, 0.40, 0.25)
	r.box(Vector3(-1.14, 0.91, -0.062), Vector3(1.14, 2.09, -0.056), "carpet")
	var pins: Array = []
	for i in 11:
		var p := Vector3(-0.98 + (i % 4) * 0.62 + r.rng.randf_range(-0.12, 0.12), 1.90 - (i / 4) * 0.36 + r.rng.randf_range(-0.06, 0.06), -0.066)
		if i % 3 == 0:
			r.pic(["wanted_0", "wanted_1", "wanted_2", "poster_missing"][(i / 3) % 4], p, Vector3(0, 0, -1), 0.20, r.rng.randf_range(-8, 8))
		else:
			r.vary([Color(0.80, 0.78, 0.70), Color(0.78, 0.70, 0.36), Color(0.56, 0.64, 0.66)][i % 3], 0.05)
			r.bx(p, Vector3(0.17, 0.13, 0.002), "paint", 0, 0, r.rng.randf_range(-12, 12))
		pins.append(p + Vector3(0, 0.05, -0.008))
	r.tint(0.62, 0.06, 0.05)
	for i in pins.size() - 1:
		r.pipe(pins[i], pins[(i * 4 + 3) % pins.size()], 0.0025, "plastic", 3)
	r.pic("map_town", Vector3(0.72, 1.15, -0.066), Vector3(0, 0, -1), 0.62, -2)


static func _shield(r: PlaceMesh) -> void:
	r.tint(0.10)
	r.soft(Vector3(0, 0.56, 0), Vector3(0.56, 1.1, 0.02), 0.009, "plastic")
	r.box(Vector3(-0.20, 0.78, -0.013), Vector3(0.20, 0.96, -0.011), "glass_dark")
	r.word("POLICE", "oswald", 0.13, Vector3(0, 0.58, -0.012), 180, Color(0.80, 0.78, 0.70), -1.0, 0.004, 0.0)


# Shields and a desk on its side: the last line of defence of the records office. w long.
static func _shields(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.0))
	r.tint(0.40, 0.37, 0.32)
	r.soft(Vector3(-w * 0.25, 0.38, 0), Vector3(w * 0.5, 0.74, 0.05), 0.01, "wood", 4, 8)
	r.soft(Vector3(w * 0.27, 0.38, 0.05), Vector3(w * 0.46, 0.74, 0.05), 0.01, "wood", -6, 8)
	for i in int(w / 0.62):
		r.push(Vector3(-w * 0.5 + 0.34 + i * 0.62, 0, -0.16 + r.rng.randf_range(-0.03, 0.03)), r.rng.randf_range(-7, 7), 10, r.rng.randf_range(-5, 5))
		_shield(r)
		r.pop()
	r.mark(Vector3(-w * 0.1, 0.5, -0.24), Vector3(0, 0, -1), 0.5, 0.5, 2)
	r.solid(Vector3(0, 0.55, -0.05), Vector3(w, 1.1, 0.34))


static func _files(r: PlaceMesh, o: Dictionary) -> void:  # n filing cabinets against a wall (+z)
	var n := int(o.get("n", 4))
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.47
		var c := [Color(0.40, 0.40, 0.34), Color(0.30, 0.34, 0.32), Color(0.46, 0.42, 0.34)][r.rng.randi() % 3] as Color
		r.vary(c, 0.08)
		r.soft(Vector3(x, 0.66, -0.31), Vector3(0.45, 1.32, 0.60), 0.012, "paint")
		for k in 4:
			var out := 0.32 if r.rng.randf() < 0.14 else 0.0
			r.vary(c, 0.14)
			r.soft(Vector3(x, 0.18 + k * 0.32, -0.615 - out), Vector3(0.41, 0.30, 0.02), 0.006, "paint")
			r.tint(1)
			r.pipe(Vector3(x - 0.06, 0.22 + k * 0.32, -0.64 - out), Vector3(x + 0.06, 0.22 + k * 0.32, -0.64 - out), 0.007, "chrome", 5)
			if out > 0.0:
				r.vary(c, 0.1)
				r.box(Vector3(x - 0.19, 0.06 + k * 0.32, -0.61 - out), Vector3(x + 0.19, 0.16 + k * 0.32, -0.6), "paint")
				for q in 8:
					r.vary(Color(0.72, 0.58, 0.36), 0.12)
					r.bx(Vector3(x, 0.24 + k * 0.32, -0.60 - out + q * 0.038), Vector3(0.34, 0.24, 0.006), "paint", 0, r.rng.randf_range(-6, 10))
	r.solid(Vector3(0, 0.66, -0.31), Vector3(n * 0.47, 1.32, 0.62))


static func _target(r: PlaceMesh, o: Dictionary) -> void:  # a paper man on a stand, full of holes
	r.tint(0.40, 0.30, 0.20)
	for x: float in [-0.26, 0.26]:
		r.box(Vector3(x - 0.02, 0, -0.02), Vector3(x + 0.02, 1.8, 0.02), "wood")
		r.box(Vector3(x - 0.03, 0, -0.3), Vector3(x + 0.03, 0.05, 0.3), "wood")
	r.tint(0.80, 0.78, 0.70)
	r.box(Vector3(-0.25, 0.8, -0.028), Vector3(0.25, 1.78, -0.022), "paint")
	r.tint(0.08)
	F.blob(r, Vector3(0, 1.58, -0.028), Vector3(0.075, 0.10, 0.004), "paint")
	r.soft(Vector3(0, 1.18, -0.030), Vector3(0.36, 0.56, 0.005), 0.002, "paint")
	for i in int(o.get("holes", 9)):
		r.tint(0.80, 0.78, 0.70)
		r.turned(Vector3(r.rng.randf_range(-0.12, 0.12), r.rng.randf_range(0.95, 1.6), -0.035), [[0.0, -0.010], [0.010, 0.0], [0.0, 0.010]], "paint", 5)
