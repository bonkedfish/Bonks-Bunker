# CopperfieldsPit - D-218 under Copperfields: the sand pit fenced with sleepers and rope, ringed by bar stools and a grandstand of pews; Copperhead's barber chair
# under everybody's tab, the fighters' corner, casks and the strongroom. Drawn in a frame whose y 0 is the basement floor (ceiling 3.0).
# Depends on: BarMesh, seating.gd, fittings.gd, camp.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Camp := preload("res://tools/landmarks/bars/camp.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const OX := Color(0.34, 0.07, 0.05)
const G := 0.12


static func build(r: BarMesh) -> void:
	_pit(r)
	_corner(r)
	_throne(r)
	_store(r)


static func _fence(r: BarMesh, a: Vector3, b: Vector3) -> void:
	var L := a.distance_to(b)
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	r.push(a, yaw)
	for z: float in ([0.0, L] if L < 2.6 else [0.0, L * 0.5, L]):
		r.vary(Color(0.42, 0.33, 0.27), 0.12)
		r.soft(Vector3(0, 0.66, z), Vector3(0.20, 1.32, 0.22), 0.025, "barnwood", 0, r.rng.randf_range(-2, 2))
		r.plain()
		r.box(Vector3(-0.108, 1.12, z - 0.118), Vector3(0.108, 1.18, z + 0.118), "iron")
	for y: float in [0.16, 0.46]:  # sleepers
		r.vary(Color(0.46, 0.36, 0.29), 0.14)
		r.soft(Vector3(0, y, L * 0.5), Vector3(0.15, 0.27, L - 0.1), 0.025, "barnwood")
	for y: float in [0.76, 0.98, 1.20]:  # ship's rope
		r.vary(Color(0.72, 0.58, 0.40), 0.1)
		r.tube(r.swag(Vector3(0, y, 0), Vector3(0, y, L), 0.03, 8), 0.026, "cloth", 7)
	r.plain()
	r.solid(Vector3(0, 0.62, L * 0.5), Vector3(0.18, 1.24, L))
	r.pop()


static func _pit(r: BarMesh) -> void:
	r.level([-5.45, -6.45, 1.45, 0.45], 0.012, "sand")
	for m: Array in [[-2.6, -3.6, 1.8, 2, 30.0], [-0.6, -1.4, 1.3, 2, 130.0], [-3.9, -1.2, 1.0, 2, 250.0], [-1.4, -5.2, 1.5, 13, 40.0], [-3.4, -4.4, 1.5, 13, 260.0], [-2.0, -2.6, 3.4, 14, 10.0]]:
		r.mark(Vector3(m[0], 0.014, m[1]), Vector3.UP, m[2], m[2], m[3], m[4])
	for q: Array in [[-5.5, -6.5, -5.5, 0.5], [-5.5, 0.5, -2.9, 0.5], [-1.1, 0.5, 1.5, 0.5], [1.5, 0.5, 1.5, -1.9], [1.5, -4.1, 1.5, -6.5], [1.5, -6.5, 0.1, -6.5], [-4.1, -6.5, -5.5, -6.5]]:
		_fence(r, Vector3(q[0], 0, q[1]), Vector3(q[2], 0, q[3]))
	for i in 9:  # ringside: every stool from upstairs that lost its bar
		var st := [[-6.35, -3.9], [-6.4, -3.0], [-6.3, -1.9], [-6.4, -0.8], [2.35, -6.0], [2.4, -5.0], [2.3, -1.2], [2.45, -0.2], [0.8, -7.3]][i] as Array
		Seat.stool(r, Vector3(st[0], 0, st[1]), "round" if i % 3 else "iron", OX if i % 2 else Color(0.08, 0.08, 0.09), i == 4)
	# light: a square of pipe on chains, a bulb every hand's breadth, four copper bells
	for q: Array in [[-3.8, -4.8, -0.2, -4.8], [-0.2, -4.8, -0.2, -1.2], [-0.2, -1.2, -3.8, -1.2], [-3.8, -1.2, -3.8, -4.8]]:
		var a := Vector3(q[0], 2.62, q[1])
		var b := Vector3(q[2], 2.62, q[3])
		r.pipe(a, b, 0.032, "iron", 8)
		r.pipe(a, a + Vector3.UP * 0.4, 0.012, "iron", 5)
		r.bulbs(r.line(a - Vector3.UP * 0.06, b - Vector3.UP * 0.06, 0.24), 0.03, 0.0, Color(1.0, 0.5, 0.2))
	for q: Vector2 in [Vector2(-3.8, -4.8), Vector2(-0.2, -4.8), Vector2(-0.2, -1.2), Vector2(-3.8, -1.2)]:
		F.lamp(r, Vector3(q.x * 0.8 - 0.4, 2.22, q.y * 0.8 - 0.6), 2.62, "bell", Color(1.0, 0.45, 0.2), "copper", 0.10)
	F.neon_text(r, "THE PIT", "monoton", 1.0, Vector3(-1.4, 1.95, -10.82), 0, Color(1.0, 0.15, 0.07), 1.0, 0.45, 0.06)
	# grandstand: three rows of planks and church pews
	for i in 3:
		var z := 2.45 + i * 0.86
		var h := 0.40 + i * 0.40
		r.solid(Vector3(-2.0, h * 0.5, z + 0.43), Vector3(7.0, h, 0.86))
		for j in 4:
			r.vary(Color(0.72, 0.55, 0.42), 0.18)
			r.soft(Vector3(-2.0 + r.rng.randf_range(-0.05, 0.05), h - 0.02, z + 0.11 + j * 0.215), Vector3(7.0, 0.04, 0.20), 0.007, "barnwood")
		for j in 9:
			r.vary(Color(0.5, 0.4, 0.32), 0.15)
			r.box(Vector3(-5.45 + j * 0.86, 0, z + 0.02), Vector3(-5.36 + j * 0.86, h - 0.04, z + 0.12), "barnwood")
		r.tint(0.10, 0.08, 0.07)
		r.box(Vector3(-5.45, 0, z + 0.14), Vector3(1.45, h - 0.05, z + 0.17), "paint")
	r.plain()
	for q: Array in [[-3.9, 2.95, 0.40], [0.0, 3.8, 0.80], [-2.9, 4.62, 1.20], [0.2, 4.62, 1.20]]:
		r.push(Vector3(q[0], q[2], q[1]), 0)
		r.tint(0.68, 0.5, 0.38)
		r.soft(Vector3(0, 0.40, 0), Vector3(2.3, 0.045, 0.40), 0.012, "walnut")
		r.soft(Vector3(0, 0.70, 0.22), Vector3(2.3, 0.50, 0.04), 0.012, "walnut", 0, 8)
		for s: float in [-1.12, 1.12]:
			r.soft(Vector3(s, 0.45, 0.03), Vector3(0.06, 0.90, 0.50), 0.015, "walnut")
		r.plain()
		r.pop()
	r.prop("pp_cooler", Vector3(-1.4, 0.80, 3.75), 190)
	r.prop("Megaphone_01", Vector3(-0.9, 0.42, 2.8), 40)
	F.leftovers(r, Vector3(-5.0, 0, 2.6), Vector3(1.2, 0, 2.6), 0.41, 8, 0.05)
	F.leftovers(r, Vector3(-5.0, 0, 3.5), Vector3(1.2, 0, 3.5), 0.81, 7, 0.05)
	# the bell: a still's lid and a wheel brace
	r.push(Vector3(2.75, 0, 1.35))
	r.pipe(Vector3(0, 0, 0), Vector3(0, 1.9, 0), 0.03, "iron", 8)
	r.pipe(Vector3(0, 1.88, 0), Vector3(-0.5, 1.88, 0), 0.025, "iron", 8)
	r.turned(Vector3(-0.42, 1.40, 0), [[0.30, 0.0], [0.29, 0.03], [0.24, 0.20], [0.12, 0.34], [0.04, 0.40], [0.02, 0.48]], "copper", 22)
	r.turned(Vector3.ZERO, [[0.30, 0.0], [0.28, 0.03], [0.05, 0.05]], "iron", 16)
	r.pop()
	r.put_sign("Bell", {"text": "NOT A WEAPON", "style": "paper", "size": 7, "visible_m": 14.0}, Vector3(2.33, 1.5, 1.05), 180, 0, 4)
	for q: Array in [[3.5, -8.3], [3.6, 2.5], [3.6, 6.9], [-6.9, 1.3], [-6.7, 7.6]]:  # piers
		r.push(Vector3(q[0], 0, q[1]))
		r.tint(0.72, 0.56, 0.48)
		for w: Array in [["x", -0.3, -1.0], ["x", 0.3, 1.0], ["z", -0.3, -1.0], ["z", 0.3, 1.0]]:
			r.wface(w, -0.3, 0.3, 0.0, 3.0, 0.0, "brick")
		r.tint(0.4, 0.33, 0.28)
		r.soft(Vector3(0, 2.86, 0), Vector3(0.86, 0.26, 0.86), 0.03, "barnwood")
		r.plain()
		r.box(Vector3(-0.33, 0, -0.33), Vector3(0.33, 0.14, 0.33), "concrete")
		r.solid(Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6))
		r.pop()
	r.art(Vector3(3.5, 1.7, -8.62), Vector3.FORWARD, 0.42, 0, 3)
	r.art(Vector3(3.17, 1.7, -8.3), Vector3.LEFT, 0.42, 4, -2)
	r.art(Vector3(3.6, 1.65, 2.18), Vector3.FORWARD, 0.42, 2, -4)
	r.art(Vector3(-6.57, 1.7, 1.3), Vector3.RIGHT, 0.42, 1, 2)
	for q: Array in [[-4.6, 0], [2.0, 1], [4.6, 0]]:
		r.art(Vector3(q[0], 1.5, -10.81), Vector3.BACK, 0.62, q[1], r.rng.randf_range(-4, 4))
	r.mark(Vector3(1.9, 0.006, -8.8), Vector3.UP, 1.8, 1.8, 14, 70)


# The fighters' corner along the west wall.
static func _corner(r: BarMesh) -> void:
	for i in 3:
		Seat.bunk(r, Vector3(11.0, 0, -9.3 + i * 3.05), 0, [Color(0.42, 0.14, 0.1), Color(0.2, 0.28, 0.3), Color(0.44, 0.36, 0.2)][i], 2 if i != 1 else 1)
		r.art(Vector3(11.80, 1.9 + 0.4 * (i % 2), -9.2 + i * 3.05), Vector3.LEFT, 0.42, [2, 5, 4][i], r.rng.randf_range(-6, 6))
	r.prop("pp_punching_bag", Vector3(6.7, 0.9, -8.9), 0)
	r.pipe(Vector3(6.7, 2.68, -8.9), Vector3(6.7, 3.0, -8.9), 0.012, "iron", 5)
	r.put_sign("Bag", {"text": "GARY", "style": "spray", "size": 12, "color": [0.9, 0.86, 0.75]}, Vector3(6.7, 1.9, -9.12), 180)
	r.prop("pp_boxing_gloves", Vector3(9.4, 0.5, -9.2), 30, 1.6)
	# the recovery slab
	F.pool_table(r, Vector3(7.0, 0, -2.4), 6, Color(0.10, 0.24, 0.17), Color(0.5, 0.4, 0.32), false)
	r.push(Vector3(7.0, 0.77, -2.4), 6)
	r.vary(Color(0.78, 0.74, 0.64), 0.04)
	r.soft(Vector3(0, 0.02, 0.1), Vector3(1.0, 0.03, 1.7), 0.012, "cloth", 4)
	r.plain()
	r.mark(Vector3(0.05, 0.038, 0.2), Vector3.UP, 0.8, 1.0, 2, 40)
	r.pop()
	r.prop("pp_first_aid", Vector3(6.6, 0.80, -3.2), 20, 1.3)
	r.gun("knife_combat", Vector3(7.35, 0.81, -1.9), 60, 0, 90)
	F.leftovers(r, Vector3(7.3, 0, -3.3), Vector3(7.4, 0, -2.6), 0.79, 2, 0.05)
	F.lamp(r, Vector3(7.0, 2.0, -2.4), 3.0, "bell", Color(1.0, 0.7, 0.4), "tin", 0.08)
	r.put_sign("Slab", {"text": "RECOVERY ROOM\n(if applicable)", "style": "spray", "size": 14, "color": [0.88, 0.84, 0.74]}, Vector3(11.80, 1.95, -0.6), -90)
	Camp.drum(r, Vector3(6.2, 0, 2.3))
	r.tube(PackedVector3Array([Vector3(6.2, 1.9, 2.3), Vector3(6.2, 3.0, 2.3)]), 0.12, "tin", 12)
	r.turned(Vector3(6.2, 1.55, 2.3), [[0.55, 0.0], [0.13, 0.36]], "tin", 18)
	r.turned(Vector3(6.2, 1.55, 2.3), [[0.54, 0.0], [0.12, 0.36]], "iron", 18, true)
	Seat.chair(r, Vector3(7.2, 0, 2.9), -60, "metal", Color(0.8, 0.8, 0.8))
	Seat.chair(r, Vector3(5.4, 0, 3.3), 150, "ladder")
	Seat.crate(r, Vector3(5.6, 0, 7.2), Vector3(1.0, 0.85, 0.85), 14, Color(0.8, 0.62, 0.45), true)
	Seat.crate(r, Vector3(6.6, 0, 7.4), Vector3(0.7, 0.6, 0.7), -18, Color(0.7, 0.56, 0.42), true, true)
	Seat.crate(r, Vector3(5.6, 0.87, 7.2), Vector3(0.62, 0.42, 0.5), -8, Color(0.78, 0.62, 0.46), false, true)
	F.mess(r, Vector3(6.0, 0, 0.4), 2.2, 10)
	F.mess(r, Vector3(9.0, 0, 7.0), 1.8, 8)
	r.mark(Vector3(8.6, 0.006, 5.2), Vector3.UP, 1.4, 1.4, 13, 200)


# Copperhead's box: a barber chair on a rug, horseshoe bench, the wall with everybody's tab.
static func _throne(r: BarMesh) -> void:
	r.vary(Color(0.62, 0.16, 0.10), 0.0)
	r.level([-11.2, 4.3, -7.4, 8.9], 0.01, "rug")
	r.tint(0.75, 0.55, 0.25)
	for e: Array in [[-11.2, 4.3, -7.4, 4.42], [-11.2, 8.78, -7.4, 8.9], [-11.2, 4.3, -11.08, 8.9], [-7.52, 4.3, -7.4, 8.9]]:
		r.level(e, 0.013, "rug")
	r.plain()
	r.push(Vector3(-10.0, 0, 6.6), -90)  # looks to the pit
	r.turned(Vector3.ZERO, [[0.36, 0.0], [0.36, 0.05], [0.12, 0.10], [0.09, 0.42]], "steel", 22)
	r.col = OX
	r.soft(Vector3(0, 0.52, 0), Vector3(0.62, 0.18, 0.60), 0.06, "leather")
	r.soft(Vector3(0, 0.98, 0.33), Vector3(0.58, 0.82, 0.16), 0.06, "leather", 0, 12)
	r.soft(Vector3(0, 1.50, 0.45), Vector3(0.34, 0.20, 0.12), 0.05, "leather", 0, 12)
	r.plain()
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * 0.34, 0.50, 0.28), Vector3(s * 0.38, 0.76, 0.22), Vector3(s * 0.38, 0.80, -0.24), Vector3(s * 0.34, 0.52, -0.28)]), 0.026, "steel", 8)
		r.col = OX
		r.soft(Vector3(s * 0.38, 0.82, 0.0), Vector3(0.09, 0.05, 0.42), 0.02, "leather")
		r.plain()
	r.soft(Vector3(0, 0.16, -0.62), Vector3(0.46, 0.03, 0.24), 0.01, "steel", 0, -18)
	r.pipe(Vector3(0, 0.40, -0.2), Vector3(0, 0.18, -0.56), 0.024, "steel", 8)
	var coil := PackedVector3Array()  # a copper snake wound round the back of the chair
	for i in 46:
		var t := i / 45.0
		var a := t * TAU * 2.6
		coil.append(Vector3(cos(a) * 0.36, 0.45 + t * 1.42, 0.30 + sin(a) * 0.20))
	coil.append(Vector3(0.22, 1.98, 0.12))
	coil.append(Vector3(0.12, 2.0, -0.04))
	r.tube(coil, 0.034, "copper", 9)
	r.soft(Vector3(0.09, 2.0, -0.12), Vector3(0.12, 0.07, 0.19), 0.03, "copper", 10, -10)
	r.col = Color(1.0, 0.5, 0.1)
	for s: float in [-0.035, 0.035]:
		F.ball(r, Vector3(0.09 + s, 2.03, -0.18), 0.012, "embers")
	r.plain()
	r.solid(Vector3(0, 0.6, 0.1), Vector3(0.8, 1.2, 0.8))
	r.pop()
	Seat.sofa(r, Vector3(-9.3, 0, 8.35), 0, 2.1, OX)
	Seat.table(r, Vector3(-8.6, 0, 5.4), 0.36, 0.6, Color(1, 0.95, 0.9), -999.0, "copper")
	F.leftovers(r, Vector3(-8.75, 0, 5.4), Vector3(-8.45, 0, 5.4), 0.605, 3, 0.08)
	r.gun("smg_9mm", Vector3(-8.5, 0.64, 5.55), 30, 0, 90)
	for q: Array in [[4.9, 2.0], [6.5, 2.05], [8.1, 2.0], [5.7, 1.0], [7.4, 1.05], [9.0, 1.1]]:
		r.mark(Vector3(-11.82, q[1], q[0]), Vector3.RIGHT, 1.55, 1.05, 7, r.rng.randf_range(-5, 5))
	r.put_sign("Tab", {"text": "EVERYBODY'S TAB", "style": "spray", "size": 34, "color": [0.93, 0.56, 0.28], "visible_m": 40.0}, Vector3(-11.80, 2.66, 6.6), 90)
	F.lamp(r, Vector3(-9.6, 2.1, 6.6), 3.0, "bell", Color(1.0, 0.5, 0.22), "copper", 0.10)
	for i in 4:
		F.keg(r, Vector3(-11.45, 0, 0.2 + i * 0.95), Color(0.95, 0.62, 0.42) if i % 2 else Color(0.75, 0.75, 0.76))
	F.keg(r, Vector3(-11.45, 0.61, 1.6), Color(0.8, 0.8, 0.8), false)
	r.pipe(Vector3(-11.6, 2.55, -4.7), Vector3(-11.6, 2.55, 10.6), 0.05, "copper", 10)
	r.pipe(Vector3(-11.6, 2.55, 0.6), Vector3(-11.6, 0.6, 0.6), 0.035, "copper", 10)


# Casks along the back wall, and the strongroom.
static func _store(r: BarMesh) -> void:
	for i in 7:
		var x := -9.9 + i * 0.98
		Seat.barrel(r, Vector3(x, 0.10, 10.15), 1.05, 0.45, Color(0.72, 0.52, 0.38), 0)
		if i < 6:
			Seat.barrel(r, Vector3(x + 0.49, 0.88, 10.15), 1.05, 0.45, Color(0.66, 0.5, 0.38), 0, false)
	for z: float in [9.75, 10.5]:
		r.tint(0.5, 0.4, 0.32)
		r.box(Vector3(-10.4, 0, z - 0.06), Vector3(-3.5, 0.11, z + 0.06), "barnwood")
	r.plain()
	r.solid(Vector3(-6.95, 0.9, 10.2), Vector3(6.9, 1.8, 1.0))
	for q: Array in [[-8.92, "2 YEARS"], [-6.96, "2 YEARS (TUES)"], [-5.0, "PETE"]]:
		r.put_sign("Cask_%d" % int(absf(q[0]) * 10), {"text": q[1], "style": "stencil", "size": 8, "color": [0.86, 0.8, 0.66], "visible_m": 14.0}, Vector3(q[0], 0.55, 9.60), 180)
	# strongroom
	Seat.plank_table(r, Vector3(-8.7, 0, -5.75), 0, 1.6, 0.75)
	for i in 22:
		r.col = [Color(0.8, 0.5, 0.2), Color(0.7, 0.12, 0.08), Color(0.8, 0.76, 0.66), Color(0.2, 0.4, 0.55)][i % 4]
		r.turned(Vector3(-9.3 + (i % 8) * 0.13 + r.rng.randf_range(-0.02, 0.02), 0.765, -5.95 + (i / 8) * 0.15), [[0.022, 0.0], [0.022, 0.012 + 0.012 * (i % 5)], [0.0, 0.013 + 0.012 * (i % 5)]], "brass", 9)
	r.plain()
	F.lamp(r, Vector3(-8.7, 1.75, -5.8), 3.0, "bell", Color(1.0, 0.6, 0.3), "tin", 0.08)
	r.prop("pp_safe", Vector3(-7.0, 0, -10.2), 180)
	r.solid(Vector3(-7.0, 0.45, -10.2), Vector3(0.9, 0.9, 0.9))
	Seat.crate(r, Vector3(-11.2, 0, -6.2), Vector3(0.9, 0.7, 0.9), 5, Color(0.8, 0.62, 0.45), true)
	Seat.crate(r, Vector3(-11.25, 0.72, -6.2), Vector3(0.6, 0.45, 0.6), 24, Color(0.72, 0.58, 0.44))
	r.put_sign("Strong", {"text": "TOUCH THE BOX,\nJOIN THE CARD", "style": "spray", "size": 15}, Vector3(-9.8, 1.9, -10.81), 0)
	r.art(Vector3(-6.12, 1.7, -6.2), Vector3.LEFT, 0.5, 5, 3)
	r.mark(Vector3(-8.6, 0.006, -8.2), Vector3.UP, 1.6, 1.6, 14, 20)
	r.put_sign("StrongDoor", {"text": "KEEP OUT\n(this means Pete)", "style": "scrawl_plank", "size": 11}, Vector3(-5.86, 2.6, -8.0), 90)
