# GilliesLoft - D-218 over Gillies: the lads' loft with road cases for beds under a wall of gig bills, the green room with its lit mirrors, the store where
# instruments go to die. Drawn in a frame whose y 0 is the upper floor (ceiling 3.3). Depends on: BarMesh, seating.gd, fittings.gd, stage_gear.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Gear := preload("res://tools/landmarks/bars/stage_gear.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const G := 0.12
const TAN := Color(0.46, 0.27, 0.13)
const NIGHT := Color(0.12, 0.17, 0.30)
const BURST := Color(0.95, 0.42, 0.10)
const PEN := Vector3(-1.0, 0, -3.2)


static func build(r: BarMesh) -> void:
	_loft(r)
	_green(r)
	_store(r)


static func _loft(r: BarMesh) -> void:
	for x: float in [-8.75, -4.25, 4.25, 8.75]:
		F.sandbags(r, [Vector3(x - 1.3, 0, -12.35), Vector3(x + 1.3, 0, -12.35)], 5)
	Gear.cab(r, Vector3(-6.5, 0, -12.2), Vector3(0.9, 1.1, 0.6), 180, "cones")
	Gear.cab(r, Vector3(-1.2, 0, -12.2), Vector3(0.9, 1.1, 0.6), 176, "grille")
	Gear.cab(r, Vector3(0.0, 0, -12.2), Vector3(0.9, 1.1, 0.6), 184, "cones")
	Gear.cab(r, Vector3(1.2, 0, -12.2), Vector3(0.9, 0.9, 0.6), 180, "grille", Color(0.42, 0.16, 0.08))
	r.gun("rifle_hunting", Vector3(4.4, 0.99, -12.3), 4, 0, 0)
	# road-case bunks in a row
	for i in 4:
		var x := 3.0 + i * 2.05
		r.push(Vector3(x, 0, -3.0), 0)
		r.vary([Color(0.12, 0.12, 0.13), Color(0.18, 0.24, 0.40), Color(0.44, 0.12, 0.09), Color(0.12, 0.12, 0.13)][i], 0.08)
		r.box(Vector3(-0.52, 0.10, -1.02), Vector3(0.52, 0.44, 1.02), "paint")
		r.push(Vector3(0, 0.44, 1.02), 0, 0)  # the lid stands open behind the pillow
		r.soft(Vector3(0, 0.36, 0.06), Vector3(1.04, 0.72, 0.10), 0.01, "paint", 0, 8)
		r.pop()
		r.plain()
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			r.box(Vector3(e.x * 0.525 - 0.02, 0.09, e.y * 1.025 - 0.02), Vector3(e.x * 0.525 + 0.02, 0.46, e.y * 1.025 + 0.02), "steel")
			F.ball(r, Vector3(e.x * 0.45, 0.05, e.y * 0.92), 0.05, "rubber")
		for y: float in [0.10, 0.43]:
			r.box(Vector3(-0.53, y - 0.012, -1.03), Vector3(0.53, y + 0.018, -1.015), "steel")
		r.tint(0.66, 0.62, 0.52)
		r.soft(Vector3(0, 0.48, 0), Vector3(0.94, 0.15, 1.92), 0.055, "cloth")
		r.vary(Color(0.78, 0.74, 0.64), 0.1)
		r.soft(Vector3(0.05, 0.60, 0.72), Vector3(0.54, 0.12, 0.34), 0.055, "cloth", r.rng.randf_range(-12, 12))
		r.vary([Color(0.50, 0.16, 0.10), Color(0.50, 0.40, 0.20), Color(0.20, 0.28, 0.36), Color(0.36, 0.38, 0.24)][i], 0.1)
		r.soft(Vector3(0, 0.56, -0.28), Vector3(1.0, 0.08, 1.2), 0.035, "cloth", r.rng.randf_range(-4, 4))
		r.plain()
		r.solid(Vector3(0, 0.3, 0), Vector3(1.05, 0.6, 2.05))
		r.put_sign("Case%d" % i, {"text": ["KEYS", "FRAGILE\n(Doug)", "TUBA", "DRUMS"][i], "style": "stencil", "size": 11, "color": [0.88, 0.85, 0.74], "visible_m": 16.0}, Vector3(0, 0.27, -1.035), 180)
		r.pop()
	Gear.hammock(r, Vector3(-8.6, 1.7, -10.4), Vector3(-5.6, 1.7, -8.6), Color(0.52, 0.30, 0.16))
	for q: Array in [[-8.6, -10.4], [-5.6, -8.6]]:
		r.soft(Vector3(q[0], 1.65, q[1]), Vector3(0.16, 3.3, 0.16), 0.02, "barnwood")
		r.solid(Vector3(q[0], 1.65, q[1]), Vector3(0.16, 3.3, 0.16))
	# cards on a bass drum
	r.push(Vector3(0.0, 0, -6.4))
	Gear.drum(r, Vector3(0, 0.12, 0), 0.52, 0.56, Color(0.95, 0.60, 0.26))
	r.solid_round(Vector3.ZERO, 0.52, 0.7)
	for i in 11:
		r.vary(Color(0.86, 0.82, 0.72), 0.08)
		r.bx(Vector3(r.rng.randf_range(-0.32, 0.32), 0.682 + i * 0.0008, r.rng.randf_range(-0.32, 0.32)), Vector3(0.06, 0.001, 0.09), "paint", r.rng.randf() * 360)
	for i in 8:
		r.col = [Color(0.8, 0.5, 0.2), Color(0.7, 0.12, 0.08), Color(0.2, 0.4, 0.55)][i % 3]
		r.turned(Vector3(-0.1 + (i % 4) * 0.055, 0.68, 0.1 + (i / 4) * 0.06), [[0.02, 0.0], [0.02, 0.01 + 0.008 * i], [0.0, 0.011 + 0.008 * i]], "brass", 9)
	r.plain()
	Small.bottle(r, Vector3(0.25, 0.68, 0.2), Color(0.62, 0.26, 0.05))
	r.pop()
	Seat.stool(r, Vector3(-0.9, 0, -6.6), "saddle", TAN)
	Seat.stool(r, Vector3(0.7, 0, -7.2), "saddle", TAN)
	Seat.stool(r, Vector3(0.5, 0, -5.4), "crate", Color(0.7, 0.55, 0.42))
	F.lamp(r, Vector3(0.0, 1.9, -6.4), 3.3, "bell", Color(1.0, 0.6, 0.28), "tin", 0.09)
	# cover in the middle of the loft
	for q: Array in [[-6.4, -2.4, 12], [-5.4, -2.2, -8], [-5.9, -2.3, 3]]:
		Seat.crate(r, Vector3(q[0], 0.77 if q[2] == 3 else 0.0, q[1]), Vector3(0.95, 0.75, 0.85) if q[2] != 3 else Vector3(0.7, 0.45, 0.6), q[2], Color(0.8, 0.62, 0.45), q[2] != 3)
	Gear.cab(r, Vector3(-3.0, 0, 1.6), Vector3(0.9, 1.1, 0.6), 200, "cones")
	Seat.barrel(r, Vector3(1.4, 0, 0.8), 0.92, 0.33)
	# gig bills from the floor to the rafters
	for i in 13:
		for row in 3:
			if r.rng.randf() < 0.86:
				r.art(Vector3(11.31 - 0.002 * row, 0.62 + row * 0.92 + r.rng.randf_range(-0.08, 0.08), -11.6 + i * 1.18 + r.rng.randf_range(-0.12, 0.12)), Vector3.LEFT, r.rng.randf_range(0.50, 0.66), [18, 19, 20, 18, 21, 22][r.rng.randi() % 6], r.rng.randf_range(-7, 7))
	for i in 5:
		r.art(Vector3(-0.9 + i * 0.95 + (2.2 if i > 2 else 0.0), 1.7 + r.rng.randf_range(-0.2, 0.2), 3.89), Vector3.FORWARD, 0.6, [19, 20, 18, 22, 19][i], r.rng.randf_range(-6, 6))
	r.put_sign("Quiet", {"text": "QUIET\nbuffalo sleeping", "style": "spray", "size": 22, "color": [0.92, 0.84, 0.66]}, Vector3(-7.6, 2.0, 3.88), 180)
	F.string_lights(r, Vector3(-8.8, 3.0, -11.5), Vector3(10.6, 3.0, -9.4), 0.35, 22)
	F.string_lights(r, Vector3(10.6, 3.0, -1.0), Vector3(-8.6, 3.0, 2.8), 0.35, 22)
	r.mark(Vector3(3.8, 0.005, -7.6), Vector3.UP, 1.5, 1.5, 13, 90)
	r.mark(Vector3(-3.4, 0.005, -4.6), Vector3.UP, 1.9, 1.9, 14, 40)
	r.mark(Vector3(6.4, 0.005, 1.4), Vector3.UP, 1.4, 1.4, 0)
	r.turned(Vector3(6.4, 0, 1.4), [[0.14, 0.0], [0.17, 0.28], [0.16, 0.28], [0.13, 0.03], [0.0, 0.03]], "tin", 14)
	F.mess(r, Vector3(-1.0, 0, -9.0), 2.4, 12)
	F.mess(r, Vector3(6.0, 0, -6.4), 2.2, 10)


# The green room: mirrors with bulbs round them, costumes, a chaise that has seen encores.
static func _green(r: BarMesh) -> void:
	r.push(Vector3(-11.32, 0, 8.6), 90)  # along the west wall; -z looks... out of the wall is -z after the turn
	r.pop()
	for i in 3:
		var z := 6.0 + i * 1.9
		var x := -11.32
		r.tint(0.72, 0.60, 0.46)
		r.soft(Vector3(x + 0.03, 1.55, z), Vector3(0.05, 1.10, 1.24), 0.012, "walnut")
		r.plain()
		r.wquad(["z", x + 0.06, 1.0], z - 0.50, z + 0.50, 1.10, 2.0, 0.0, "mirror")
		var pts := PackedVector3Array()
		for j in 6:
			pts.append(Vector3(x + 0.08, 1.06 + j * 0.196, z - 0.56))
			pts.append(Vector3(x + 0.08, 1.06 + j * 0.196, z + 0.56))
		for j in range(1, 6):
			pts.append(Vector3(x + 0.08, 2.04, z - 0.56 + j * 0.187))
		r.bulbs(pts, 0.036, 2.0 if i == 1 else 0.0, Color(1.0, 0.78, 0.48))
		Seat.stool(r, Vector3(x + 1.05, 0, z + 0.1), "round", Color(0.50, 0.10, 0.16), i == 2)
	r.mark(Vector3(-11.255, 1.55, 7.9), Vector3.RIGHT, 0.9, 0.9, 6)
	r.tint(0.62, 0.20, 0.22)
	r.soft(Vector3(-11.05, 0.80, 7.9), Vector3(0.52, 0.05, 5.6), 0.012, "paint")
	for z: float in [5.2, 7.0, 8.8, 10.6]:
		r.soft(Vector3(-11.05, 0.39, z), Vector3(0.46, 0.78, 0.05), 0.01, "paint")
	r.plain()
	r.solid(Vector3(-11.05, 0.42, 7.9), Vector3(0.52, 0.84, 5.6))
	for i in 16:  # powder, paint, wigs' heads
		r.vary([Color(0.75, 0.2, 0.25), Color(0.85, 0.78, 0.6), Color(0.2, 0.3, 0.45), Color(0.1, 0.1, 0.1)][i % 4], 0.1)
		r.turned(Vector3(-11.05 + r.rng.randf_range(-0.15, 0.15), 0.825, 5.4 + i * 0.32), [[0.025, 0.0], [0.028, 0.05 + 0.02 * (i % 3)], [0.0, 0.06 + 0.02 * (i % 3)]], "paint", 9)
	r.plain()
	Seat.sofa(r, Vector3(-6.0, 0, 12.2), 0, 2.4, Color(0.42, 0.07, 0.09))
	Seat.table(r, Vector3(-6.0, 0, 10.6), 0.44, 0.5, Color(0.75, 0.58, 0.44))
	F.leftovers(r, Vector3(-6.2, 0, 10.6), Vector3(-5.8, 0, 10.6), 0.505, 4, 0.14)
	r.col = Color(0.50, 0.16, 0.14)
	r.level([-8.6, 8.2, -3.6, 11.4], 0.008, "rug")
	r.tint(0.72, 0.56, 0.30)
	for e: Array in [[-8.6, 8.2, -3.6, 8.34], [-8.6, 11.26, -3.6, 11.4], [-8.6, 8.2, -8.46, 11.4], [-3.74, 8.2, -3.6, 11.4]]:
		r.level(e, 0.011, "rug")
	r.plain()
	# costume rail
	for x: float in [-3.0, -0.5]:
		r.pipe(Vector3(x, 0, 8.2), Vector3(x, 1.75, 8.2), 0.018, "steel", 8)
		r.pipe(Vector3(x, 0.03, 7.9), Vector3(x, 0.03, 8.5), 0.018, "steel", 6)
	r.pipe(Vector3(-3.0, 1.75, 8.2), Vector3(-0.5, 1.75, 8.2), 0.018, "steel", 8)
	r.solid(Vector3(-1.75, 0.9, 8.2), Vector3(2.5, 1.8, 0.45))
	for i in 11:
		r.push(Vector3(-2.8 + i * 0.21, 1.70, 8.2), 90)
		Small.coat(r, Vector3.ZERO, 0, [Color(0.55, 0.10, 0.12), Color(0.16, 0.24, 0.46), Color(0.70, 0.58, 0.30), Color(0.62, 0.60, 0.54), Color(0.30, 0.10, 0.32)][i % 5])
		r.pop()
	for i in 4:
		F.boot(r, Vector3(-2.6 + i * 0.5, 0.03, 8.15), 175 + 12 * i, Color(0.5, 0.2, 0.14) if i % 2 else Color(0.62, 0.55, 0.44))
	Gear.guitar(r, Vector3(-9.6, 0.02, 12.45), 14, Color(0.95, 0.66, 0.34), true)
	F.neon_text(r, "you're on", "pacifico", 0.42, Vector3(-3.0, 2.35, 12.78), 180, Color(1.0, 0.22, 0.42), 1.0, 0.35)
	r.art(Vector3(-0.11, 1.75, 10.2), Vector3.LEFT, 0.62, 23, 0, "brass")
	r.art(Vector3(-0.11, 1.75, 11.2), Vector3.LEFT, 0.62, 23, 0, "brass")
	r.art(Vector3(-0.11, 1.7, 6.0), Vector3.LEFT, 0.6, 21, -3)
	r.art(Vector3(-7.2, 1.8, 4.11), Vector3.BACK, 0.62, 18, 2)
	F.lamp(r, Vector3(-6.0, 2.3, 9.8), 3.3, "bell", Color(1.0, 0.55, 0.35), "brass", 0.07)
	r.mark(Vector3(-4.2, 0.012, 6.6), Vector3.UP, 1.4, 1.4, 13, 180)
	F.mess(r, Vector3(-4.6, 0, 6.8), 1.6, 8)


# Where instruments go to die.
static func _store(r: BarMesh) -> void:
	for i in 5:
		Gear.guitar(r, Vector3(1.0 + i * 0.52, 0.02, 12.55), r.rng.randf_range(-12, 12), [Color(0.95, 0.60, 0.26), Color(0.55, 0.12, 0.10), Color(0.90, 0.80, 0.55), Color(0.20, 0.34, 0.36), Color(0.95, 0.66, 0.34)][i], i % 2 == 0, 10, r.rng.randf_range(-7, 7))
	for q: Array in [[5.0, 12.2, 0.95, 0.9], [6.0, 12.25, 0.9, 1.1], [7.0, 12.2, 0.95, 0.9], [5.5, 12.25, 0.9, 0.75], [6.5, 12.25, 0.9, 0.7]]:
		var up := 0.9 if float(q[3]) < 0.8 else 0.0
		Gear.cab(r, Vector3(q[0], up + (0.2 if up > 0 and q[0] > 6 else 0.0), q[1]), Vector3(q[2], q[3], 0.6), r.rng.randf_range(-4, 4), "cones" if int(float(q[0]) * 2) % 2 else "grille", Color(0.10, 0.09, 0.09), up == 0.0)
	r.prop("pp_piano", Vector3(1.2, 0, 7.0), 90)
	r.solid(Vector3(1.0, 0.6, 7.0), Vector3(1.0, 1.2, 1.5))
	r.put_sign("Piano", {"text": "OUT OF ORDER\nand tune", "style": "paper", "size": 9, "visible_m": 14.0}, Vector3(0.12, 1.75, 7.0), 90, 0, -4)
	for i in 3:
		Gear.drum(r, Vector3(9.9, 0.02 + i * 0.36, 11.9), 0.34 - 0.04 * i, 0.34, [Color(0.46, 0.10, 0.07), Color(0.20, 0.30, 0.42), Color(0.75, 0.62, 0.40)][i])
	r.solid_round(Vector3(9.9, 0, 11.9), 0.36, 1.1)
	Gear.cymbal(r, Vector3(9.0, 0, 12.3), 1.1, 0.24, 20)
	Seat.crate(r, Vector3(4.0, 0, 9.3), Vector3(1.0, 0.8, 0.85), 20, Color(0.8, 0.62, 0.45), true)
	Seat.crate(r, Vector3(4.05, 0.82, 9.3), Vector3(0.7, 0.45, 0.6), -4, Color(0.72, 0.58, 0.44), false, true)
	Seat.crate(r, Vector3(8.4, 0, 5.3), Vector3(0.95, 0.75, 0.85), -12, Color(0.8, 0.62, 0.45), true)
	r.put_sign("Shirts", {"text": "4,000 SHIRTS\nALL MEDIUM", "style": "stencil", "size": 12, "color": [0.12, 0.10, 0.08], "visible_m": 16.0}, Vector3(4.0, 0.42, 8.80), 200)
	for i in 3:
		F.keg(r, Vector3(10.7, 0, 5.0 + i * 0.6), Color(0.8, 0.8, 0.8))
	r.push(Vector3(8.0, 0, 9.0), 30)  # a tuba, or most of one
	r.tube(PackedVector3Array([Vector3(0.0, 0.10, 0), Vector3(0.20, 0.12, 0), Vector3(0.30, 0.30, 0), Vector3(0.24, 0.70, 0), Vector3(0.05, 0.80, 0), Vector3(-0.10, 0.62, 0), Vector3(-0.08, 0.30, 0)]), 0.055, "brass", 10)
	r.push(Vector3(-0.08, 0.30, 0))
	r.turned(Vector3.ZERO, [[0.06, 0.0], [0.09, 0.35], [0.15, 0.60], [0.27, 0.76], [0.28, 0.77], [0.14, 0.60], [0.0, 0.40]], "brass", 24)
	r.pop()
	r.pop()
	r.art(Vector3(5.0, 1.7, 12.80), Vector3.FORWARD, 0.6, 19, 2)
	r.art(Vector3(0.11, 1.75, 9.6), Vector3.RIGHT, 0.6, 20, -3)
	r.art(Vector3(11.30, 1.8, 7.0), Vector3.LEFT, 0.6, 22, 2)
	F.lamp(r, Vector3(5.6, 2.35, 8.6), 3.3, "cage")
	r.mark(Vector3(6.0, 0.005, 6.4), Vector3.UP, 1.6, 1.6, 14, 20)
	r.mark(Vector3(5.2, 0.005, 5.4), Vector3.UP, 1.3, 1.3, 13, 185)
	F.mess(r, Vector3(6.2, 0, 7.8), 1.8, 8)
