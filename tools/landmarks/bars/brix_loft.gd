# BrixLoft - D-218 over Brix: sniper nests at four shot-out windows, the coat check that hangs rifles on numbered hangers, a map table with corks for
# people, decoys in hats, bunks and the stash. Drawn in a frame whose y 0 is the upper floor (ceiling 3.3). Depends on: BarMesh, seating.gd, fittings.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const G := 0.12
const WINE := Color(0.30, 0.06, 0.10)
const MOSS := Color(0.24, 0.30, 0.18)
const OAK := Color(0.62, 0.47, 0.35)


static func build(r: BarMesh) -> void:
	_nests(r)
	_coat_check(r)
	_loft(r)
	_bunks(r)


static func _nests(r: BarMesh) -> void:
	var win := [-7.75, -3.0, 3.0, 7.75]
	for i in 4:
		var x: float = win[i]
		F.sandbags(r, [Vector3(x - 1.35, 0, -10.35), Vector3(x + 1.35, 0, -10.35)], 5)
		# burlap strips hung in the opening
		for j in 7:
			r.vary(Color(0.50, 0.44, 0.28) if j % 2 else Color(0.36, 0.36, 0.22), 0.2)
			var h := r.rng.randf_range(0.35, 1.0)
			r.bx(Vector3(x - 1.2 + j * 0.4 + r.rng.randf_range(-0.08, 0.08), 2.62 - h * 0.5, -10.72 + 0.02 * (j % 2)), Vector3(0.20, h, 0.012), "cloth", r.rng.randf_range(-10, 10), 0, r.rng.randf_range(-3, 3))
		r.plain()
		r.pipe(Vector3(x - 1.4, 2.64, -10.72), Vector3(x + 1.4, 2.64, -10.72), 0.012, "iron", 5)
		r.art(Vector3(x + (1.75 if i < 3 else -1.75), 1.55, -10.81), Vector3.BACK, 0.46, 7, r.rng.randf_range(-3, 3))
		if i % 2 == 0:  # a working nest: rifle on a bag, stool, flask, brass on the floor
			r.push(Vector3(x, 0, -9.75))
			r.gun("rifle_sniper", Vector3(0.1, 0.99, -0.45), 3 - i * 3, 0, 0)
			r.vary(Color(0.55, 0.46, 0.32), 0.1)
			r.soft(Vector3(0.05, 0.86, -0.72), Vector3(0.34, 0.14, 0.24), 0.06, "cloth", 8)
			r.plain()
			Seat.stool(r, Vector3(0.45, 0, 0.45), "crate", Color(0.7, 0.55, 0.42))
			F.ammo_box(r, Vector3(-0.55, 0, 0.15), 60)
			r.turned(Vector3(-0.75, 0, -0.1), [[0.04, 0.0], [0.042, 0.02], [0.042, 0.20], [0.03, 0.23], [0.036, 0.28], [0.0, 0.29]], "steel", 12)
			for j in 9:
				r.tint(0.95, 0.7, 0.32)
				var q := Vector3(r.rng.randf_range(-0.6, 0.9), 0.008, r.rng.randf_range(-0.2, 0.8))
				var an := r.rng.randf() * TAU
				r.pipe(q, q + Vector3(cos(an), 0, sin(an)) * 0.055, 0.007, "brass", 6, true)
			r.plain()
			r.pop()
		else:  # a decoy
			F.dummy(r, Vector3(x + 0.35, 0, -9.95), 170 + i * 10, "stand", [Color(0.36, 0.18, 0.14), Color(0.22, 0.28, 0.34)][i / 2], true)
			r.put_sign("Decoy%d" % i, {"text": ["SHOOT ME", "", "STEVE"][i - 1], "style": "paper", "size": 8, "visible_m": 14.0}, Vector3(x + 0.32, 1.28, -9.76), 0, 0, 4)
	r.mark(Vector3(0.0, 1.8, -10.81), Vector3.BACK, 1.3, 1.3, 4)
	r.mark(Vector3(5.4, 2.4, -10.81), Vector3.BACK, 1.0, 1.0, 4, 90)
	r.mark(Vector3(-0.4, 2.55, -10.81), Vector3.BACK, 1.6, 0.8, 7)


# The coat check between the two doors: a counter, a cage, numbered hangers with coats and rifles.
static func _coat_check(r: BarMesh) -> void:
	r.push(Vector3(-1.0, 0, 1.35))
	r.tint(0.34, 0.12, 0.16)
	r.soft(Vector3(-0.15, 0.50, 0), Vector3(4.0, 1.0, 0.45), 0.015, "paint")
	for i in 5:
		r.vary(Color(0.42, 0.16, 0.20), 0.1)
		r.soft(Vector3(-1.75 + i * 0.8, 0.52, -0.235), Vector3(0.66, 0.76, 0.02), 0.008, "paint")
	r.tint(0.7, 0.56, 0.46)
	r.soft(Vector3(-0.15, 1.03, -0.02), Vector3(4.15, 0.06, 0.62), 0.018, "top")
	r.plain()
	r.solid(Vector3(-0.15, 0.53, 0), Vector3(4.0, 1.06, 0.5))
	for i in 27:  # brass bars with a window
		var x := -2.1 + i * 0.15
		if i > 9 and i < 17:
			r.pipe(Vector3(x, 1.75, 0), Vector3(x, 2.2, 0), 0.008, "brass", 5)
		else:
			r.pipe(Vector3(x, 1.06, 0), Vector3(x, 2.2, 0), 0.008, "brass", 5)
	for y: float in [1.75, 2.2]:
		r.box(Vector3(-2.15, y - 0.02, -0.025), Vector3(1.85, y + 0.02, 0.025), "brass")
	r.tint(0.34, 0.12, 0.16)
	r.soft(Vector3(-0.15, 2.42, 0), Vector3(4.2, 0.40, 0.10), 0.02, "paint")
	for x: float in [-2.2, 1.9]:
		r.soft(Vector3(x, 1.5, 0), Vector3(0.12, 3.0, 0.14), 0.02, "oak")
	r.plain()
	r.prop("CashRegister_01", Vector3(1.2, 1.06, 0), 180, 0.6)
	r.turned(Vector3(-0.35, 1.06, -0.1), [[0.05, 0.0], [0.05, 0.01], [0.02, 0.04], [0.0, 0.06]], "brass", 12)
	F.leftovers(r, Vector3(-1.8, 0, -0.1), Vector3(-0.9, 0, -0.1), 1.065, 2, 0.05)
	r.pop()
	r.put_sign("CoatCheck", {"text": "COAT CHECK", "style": "elegant", "size": 24, "visible_m": 30.0, "mount": "painted"}, Vector3(-1.15, 3.77 - 1.35, 1.285), 180)
	r.art(Vector3(1.55, 1.62, 1.27), Vector3.FORWARD, 0.40, 9, 2)
	# the rack behind it
	r.pipe(Vector3(-3.4, 1.95, 3.45), Vector3(1.4, 1.95, 3.45), 0.02, "brass", 8)
	for x: float in [-3.4, -1.0, 1.4]:
		r.pipe(Vector3(x, 0, 3.45), Vector3(x, 1.95, 3.45), 0.018, "brass", 8)
		r.solid(Vector3(x, 1.0, 3.45), Vector3(0.08, 2.0, 0.08))
	for i in 17:
		var x := -3.15 + i * 0.27
		r.tube(PackedVector3Array([Vector3(x, 1.97, 3.45), Vector3(x, 1.87, 3.45), Vector3(x, 1.78, 3.28), Vector3(x, 1.78, 3.62), Vector3(x, 1.87, 3.45)]), 0.006, "iron", 4)
		r.tint(0.85, 0.78, 0.6)
		r.turned(Vector3(x, 1.90, 3.42), [[0.0, -0.028], [0.026, 0.0], [0.0, 0.028]], "paint", 8)
		if i % 3 != 1:
			r.push(Vector3(x, 1.76, 3.45), 90)
			Small.coat(r, Vector3.ZERO, 0, [Color(0.30, 0.20, 0.13), Color(0.14, 0.17, 0.24), Color(0.36, 0.34, 0.24), Color(0.30, 0.09, 0.10)][i % 4])
			r.pop()
		else:
			r.plain()
			r.gun(["rifle_hunting", "shotgun_pump", "rifle_ar", "rifle_sniper"][(i / 3) % 4], Vector3(x, 0.95, 3.45), 0, 88, 0)
	r.plain()
	r.tint(0.5, 0.38, 0.3)
	for i in 6:
		F.boot(r, Vector3(-3.0 + i * 0.72, 0.03, 3.5), 170 + r.rng.randf_range(-20, 20))
	F.put_hat(r, Vector3(-2.4, 2.12, 3.45), 20)
	r.tint(0.6, 0.46, 0.36)
	r.box(Vector3(-3.5, 2.08, 3.25), Vector3(1.5, 2.11, 3.7), "oak")
	r.plain()
	F.put_hat(r, Vector3(-1.5, 2.12, 3.45), 80, Color(0.2, 0.2, 0.2))
	F.put_hat(r, Vector3(-0.2, 2.12, 3.45), 10, Color(0.6, 0.5, 0.36))
	Seat.crate(r, Vector3(0.7, 2.12, 3.45), Vector3(0.5, 0.3, 0.36), 4)
	F.lamp(r, Vector3(-1.0, 2.35, 2.4), 3.3, "bell", Color(1.0, 0.62, 0.3), "brass", 0.08)


# The map table with corks for people, a sofa, targets, the skylight's bucket.
static func _loft(r: BarMesh) -> void:
	r.push(Vector3(0.2, 0, -4.6), 8)
	Seat.plank_table(r, Vector3.ZERO, 0, 2.6, 1.5, 0.80)
	r.tint(0.84, 0.78, 0.62)
	r.soft(Vector3(0, 0.808, 0), Vector3(2.35, 0.008, 1.3), 0.003, "paint", 2)
	r.tint(0.42, 0.40, 0.38)  # Central Avenue in chalk and bricks, seen from here
	for q: Array in [[0.0, 0.0, 0.16, 1.3], [0.0, -0.25, 2.3, 0.14], [0.0, 0.38, 2.3, 0.14]]:
		r.bx(Vector3(q[0], 0.814, q[1]), Vector3(q[2], 0.004, q[3]), "paint", 2)
	for i in 16:
		var x := -1.0 + (i % 8) * 0.28
		var z: float = [-0.50, 0.08][i / 8]
		if absf(x) < 0.12:
			continue
		r.vary(Color(0.80, 0.50, 0.40), 0.2)
		r.bx(Vector3(x, 0.814 + 0.05, z), Vector3(0.20, 0.07 + 0.05 * (i % 3), 0.18), "brick", 2)
	for i in 14:  # corks: people; the red ones are finished
		r.col = Color(0.72, 0.54, 0.34) if i % 3 else Color(0.62, 0.10, 0.08)
		var p := Vector3(r.rng.randf_range(-1.0, 1.0), 0.815, [-0.25, 0.38][i % 2] + r.rng.randf_range(-0.05, 0.05))
		r.turned(p, [[0.012, 0.0], [0.012, 0.042], [0.0, 0.043]], "paint", 8)
	r.plain()
	Small.bottle(r, Vector3(-0.35, 0.815, -0.25), Color(0.1, 0.3, 0.1), 0.3, 0.038)
	r.pop()
	r.put_sign("Map", {"text": "BOTTLE = COPPERHEAD\nCORK = US\nRED CORK = US, EARLIER", "style": "chalk", "size": 9, "visible_m": 18.0}, Vector3(9.80, 1.75, -9.0), -90)
	F.lamp(r, Vector3(0.2, 1.95, -4.6), 3.3, "bell", Color(1.0, 0.62, 0.3), "tin", 0.10)
	for a: Array in [[-1.6, -4.4, 80], [1.9, -5.0, -95], [0.5, -3.3, 10]]:
		Seat.chair(r, Vector3(a[0], 0, a[1]), a[2], "ladder", Color(0.42, 0.32, 0.25))
	Seat.sofa(r, Vector3(5.2, 0, -3.6), -80, 2.0, WINE)
	Seat.table(r, Vector3(4.0, 0, -2.6), 0.36, 0.55, Color(0.7, 0.56, 0.46))
	F.leftovers(r, Vector3(3.85, 0, -2.6), Vector3(4.15, 0, -2.6), 0.555, 3, 0.1)
	# two men who never go downstairs
	for q: Array in [[-9.1, -5.0, 0, MOSS], [-9.1, -1.6, 0, Color(0.40, 0.30, 0.20)]]:
		Seat.bunk(r, Vector3(q[0], 0, q[1]), q[2], q[3])
	Seat.crate(r, Vector3(-9.3, 0, -3.3), Vector3(0.5, 0.5, 0.45), 4, Color(0.7, 0.55, 0.42), true)
	F.lamp(r, Vector3(-9.3, 0.72, -3.3), 0.75, "lantern")
	r.gun("revolver_44", Vector3(-9.18, 0.53, -3.42), 40, 0, 90)
	Seat.crate(r, Vector3(-6.6, 0, -6.4), Vector3(1.0, 0.85, 0.8), 14, Color(0.8, 0.62, 0.45), true)  # cover in the middle of the floor
	Seat.crate(r, Vector3(-6.5, 0.87, -6.4), Vector3(0.6, 0.4, 0.5), -10, Color(0.72, 0.58, 0.44), false, true)
	Seat.barrel(r, Vector3(-5.6, 0, -6.2), 0.92, 0.33)
	Seat.barrel(r, Vector3(5.6, 0, -7.2), 0.92, 0.33)
	Seat.crate(r, Vector3(4.7, 0, -7.1), Vector3(0.8, 0.7, 0.8), 30, Color(0.76, 0.6, 0.46), true)
	for q: Array in [[-1.6, 8], [-3.3, 8]]:
		pass
	# practice wall
	r.art(Vector3(-9.80, 1.6, -7.6), Vector3.RIGHT, 0.60, 8, -2)
	r.art(Vector3(-9.80, 1.5, -8.5), Vector3.RIGHT, 0.60, 8, 3)
	r.art(Vector3(-9.80, 1.7, 1.4), Vector3.RIGHT, 0.55, 11, 0, "walnut")
	r.art(Vector3(-6.9, 1.6, 3.89), Vector3.FORWARD, 0.5, 8, -4)
	r.mark(Vector3(-9.82, 1.6, -8.0), Vector3.RIGHT, 1.8, 1.8, 4)
	for i in 6:  # bottles in a row, some of them late
		if i != 2 and i != 4:
			Small.bottle(r, Vector3(-9.72, 2.25, -7.0 + i * 0.16), F.GLASS[i % 4], 0.27, 0.035)
	r.tint(0.6, 0.46, 0.36)
	r.box(Vector3(-9.82, 2.21, -7.15), Vector3(-9.6, 2.24, -6.0), "oak")
	r.plain()
	r.turned(Vector3(2.2, 0, -8.0), [[0.14, 0.0], [0.17, 0.28], [0.16, 0.28], [0.13, 0.03], [0.0, 0.03]], "tin", 14)  # under the leak
	r.mark(Vector3(2.2, 0.005, -8.0), Vector3.UP, 1.4, 1.4, 0)
	r.mark(Vector3(-4.0, 0.005, -2.0), Vector3.UP, 1.8, 1.8, 14, 20)
	r.mark(Vector3(6.4, 0.005, 2.0), Vector3.UP, 1.4, 1.4, 13, 160)
	F.mess(r, Vector3(-3.0, 0, -7.6), 2.2, 12)
	F.mess(r, Vector3(5.6, 0, -5.4), 1.8, 8)
	r.mark(Vector3(9.82, 2.2, 2.6), Vector3.LEFT, 1.6, 1.8, 1)


# Bunk room (behind the right door) and the stash room (left door).
static func _bunks(r: BarMesh) -> void:
	for i in 3:
		Seat.bunk(r, Vector3(1.0 + i * 3.6, 0, 8.6 if i != 1 else 8.4), 0 if i != 1 else 90, [WINE * 1.4, Color(0.24, 0.30, 0.34), MOSS * 1.3][i], 2 if i != 1 else 1, "oak")
	Seat.crate(r, Vector3(2.3, 0, 10.3), Vector3(0.6, 0.5, 0.5), -8, Color(0.75, 0.58, 0.44), true)
	F.lamp(r, Vector3(2.3, 0.72, 10.3), 0.75, "lantern")
	Seat.table(r, Vector3(6.6, 0, 9.6), 0.42, 0.72, Color(0.7, 0.56, 0.46))
	Seat.stool(r, Vector3(6.9, 0, 8.8), "crate", Color(0.7, 0.55, 0.42))
	Seat.stool(r, Vector3(5.9, 0, 9.3), "crate", Color(0.7, 0.55, 0.42))
	F.leftovers(r, Vector3(6.4, 0, 9.6), Vector3(6.8, 0, 9.6), 0.725, 3, 0.1)
	r.pipe(Vector3(0.2, 2.35, 10.7), Vector3(9.6, 2.25, 10.7), 0.006, "black", 4)  # washing
	for i in 7:
		r.vary([Color(0.5, 0.46, 0.38), Color(0.34, 0.12, 0.14), Color(0.22, 0.28, 0.34)][i % 3], 0.15)
		r.bx(Vector3(1.0 + i * 1.2, 2.02, 10.7), Vector3(0.5 + 0.12 * (i % 2), 0.55, 0.015), "cloth", 0, 0, r.rng.randf_range(-3, 3))
	r.plain()
	r.art(Vector3(9.80, 1.7, 6.0), Vector3.LEFT, 0.5, 6, 3)
	r.art(Vector3(2.4, 1.8, 4.11), Vector3.BACK, 0.5, 11, -3)
	F.lamp(r, Vector3(4.4, 2.3, 7.2), 3.3, "cage")
	F.mess(r, Vector3(4.0, 0, 5.8), 1.6, 8)
	# stash
	for i in 3:
		Seat.crate(r, Vector3(-9.0 + 0.1 * i, 0.72 * i if i < 2 else 0.0, 6.2 + (0.0 if i < 2 else 1.3)), Vector3(0.95 - 0.2 * i, 0.7, 0.9 - 0.15 * i), 6 - 14 * i, Color(0.8, 0.62, 0.45), i != 1, i == 2)
	Seat.barrel(r, Vector3(-9.2, 0, 9.0), 0.92, 0.33)
	Seat.barrel(r, Vector3(-9.1, 0, 10.0), 0.92, 0.33)
	Seat.plank_table(r, Vector3(-2.0, 0, 7.6), 90, 1.8, 0.8)
	for i in 5:
		F.ammo_box(r, Vector3(-2.0 + 0.1 * (i % 2), 0.77 + (0.22 if i == 4 else 0.0), 6.95 + (i % 4) * 0.34), 80 + i * 7)
	r.gun("rifle_ar", Vector3(-2.0, 0.8, 8.2), 95, 0, 90)
	r.put_sign("Stash", {"text": "ONE FOR YOU\nTWO FOR COPPERHEAD", "style": "spray", "size": 14, "color": [0.92, 0.86, 0.72]}, Vector3(-9.80, 2.2, 7.6), 90)
	F.lamp(r, Vector3(-5.4, 2.4, 7.6), 3.3, "bell", Color(1.0, 0.62, 0.3), "tin", 0.06)
	r.mark(Vector3(-5.4, 0.005, 6.6), Vector3.UP, 1.5, 1.5, 14, 50)
