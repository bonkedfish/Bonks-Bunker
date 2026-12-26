# Gillies - D-218 "Harold's place". A honky-tonk dance hall round a bull pen: Harold, a mechanical buffalo, still turns in a ring of mattresses under strings
# of bulbs. A tin-fronted bar with saddles for stools, a wall of hats whose owners don't need them. The raiders sleep on the stage: in gutted speaker
# cabinets, in hammocks under the lighting truss, round the band's drum kit. Upstairs the lads' loft papered with gig bills, the green room with its lit
# mirrors, the store of dead instruments. Places in the frame of the bar (downtown_bars.json). Depends on: BarMesh, seating.gd, fittings.gd, stage_gear.gd.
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
const Second := preload("res://tools/landmarks/bars/gillies_loft.gd")


static func build(r: BarMesh, _d: Dictionary, _p: Dictionary) -> void:
	r.push(Vector3(0, G, 0))
	_pen(r)
	_bar(r)
	_hall(r)
	_stage(r)
	_wash(r)
	r.pop()
	r.zone = "s"
	r.fy = B.UP
	r.push(Vector3(0, B.UP, 0))
	Second.build(r)
	r.pop()


# --- Harold ------------------------------------------------------------------------------------------------------------

static func _pen(r: BarMesh) -> void:
	r.push(PEN)
	# parquet star round the pen
	for i in 48:
		var a0 := TAU * i / 48.0
		var a1 := TAU * (i + 1) / 48.0
		for q: Array in [[2.35, 3.0, 0], [3.0, 3.9, 1], [3.9, 4.05, 2]]:
			r.vary([Color(1.0, 0.72, 0.48), Color(0.62, 0.40, 0.28), Color(0.34, 0.22, 0.16)][(i + int(q[2])) % 2 if int(q[2]) < 2 else 2], 0.10)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var y := Vector3.UP * 0.005
			var r0 := float(q[0])
			var r1 := float(q[1])
			r.quad(d0 * r0 + y, d1 * r0 + y, d1 * r1 + y, d0 * r1 + y, "herring", Rect2(i * 0.37, 0, r1 * TAU / 48.0, r1 - r0))
	r.plain()
	# mats and a ring of rolled mattresses with a way in at the front
	r.tint(0.24, 0.30, 0.44)
	r.turned(Vector3.ZERO, [[2.05, 0.0], [2.05, 0.024], [0.0, 0.028]], "leather", 40)
	r.plain()
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0 + PI * 1.5
		if i == 0 or i == 13:
			continue
		var c := Vector3(cos(a) * 2.18, 0, sin(a) * 2.18)
		r.vary(Color(0.66, 0.62, 0.52) if i % 3 else Color(0.44, 0.48, 0.54), 0.1)
		r.soft(c + Vector3(0, 0.20, 0), Vector3(0.94, 0.40, 0.36), 0.07, "cloth", -rad_to_deg(a) + 90.0 + r.rng.randf_range(-5, 5))
		r.tint(0.3, 0.22, 0.14)
		for s: float in [-0.25, 0.25]:
			r.push(c + Vector3(0, 0.20, 0), -rad_to_deg(a) + 90.0)
			r.soft(Vector3(s, 0, 0), Vector3(0.04, 0.42, 0.38), 0.012, "leather")
			r.pop()
		r.solid(c + Vector3(0, 0.2, 0), Vector3(0.96, 0.42, 0.34), -rad_to_deg(a) + 90.0)
	r.plain()
	# the machine
	r.turned(Vector3(0, 0.024, 0), [[0.62, 0.0], [0.62, 0.10], [0.50, 0.16], [0.22, 0.20], [0.17, 0.30], [0.17, 0.62], [0.24, 0.68], [0.24, 0.78], [0.0, 0.78]], "iron", 24)
	for i in 10:
		var a := TAU * i / 10.0
		F.ball(r, Vector3(cos(a) * 0.55, 0.19, sin(a) * 0.55), 0.022, "steel")
	r.solid_round(Vector3.ZERO, 0.45, 0.9)
	r.push(Vector3(0, 1.10, 0), 28, -7, 4)  # Harold, mid-buck, head to -z
	var hide := "cloth"
	r.tint(0.74, 0.47, 0.28)
	F.blob(r, Vector3(0, -0.02, 0.34), Vector3(0.29, 0.30, 0.58), hide)
	r.tint(0.60, 0.36, 0.21)
	F.blob(r, Vector3(0, 0.12, -0.26), Vector3(0.36, 0.44, 0.50), hide, -8)
	r.tint(0.46, 0.27, 0.16)
	F.blob(r, Vector3(0, 0.30, -0.42), Vector3(0.27, 0.30, 0.34), hide, 14)
	F.blob(r, Vector3(0, -0.04, -0.86), Vector3(0.23, 0.31, 0.25), hide, -14)
	F.blob(r, Vector3(0, -0.24, -1.05), Vector3(0.14, 0.14, 0.15), hide, -14)
	F.blob(r, Vector3(0, -0.42, -0.88), Vector3(0.11, 0.20, 0.10), hide, 10)
	for i in 14:  # shag
		r.vary(Color(0.42, 0.24, 0.14), 0.2)
		var sa := -1.0 if i % 2 else 1.0
		F.blob(r, Vector3(sa * r.rng.randf_range(0.12, 0.33), r.rng.randf_range(-0.28, 0.12), r.rng.randf_range(-0.72, -0.12)), Vector3(0.07, 0.16, 0.08), hide, r.rng.randf_range(-14, 14))
	r.tint(0.10, 0.08, 0.07)
	r.soft(Vector3(0, -0.27, -1.18), Vector3(0.17, 0.11, 0.05), 0.02, "leather")
	for s: float in [-1.0, 1.0]:
		r.tint(0.82, 0.76, 0.62)
		r.tube(PackedVector3Array([Vector3(s * 0.18, 0.12, -0.88), Vector3(s * 0.32, 0.16, -0.90), Vector3(s * 0.39, 0.30, -0.92)]), 0.035, "paint", 8)
		F.ball(r, Vector3(s * 0.39, 0.32, -0.92), 0.030, "paint")
		r.tint(0.9, 0.86, 0.7)
		F.ball(r, Vector3(s * 0.215, 0.0, -0.98), 0.036)
		r.tint(0.03, 0.02, 0.02)
		F.ball(r, Vector3(s * 0.235, 0.0, -1.005), 0.020)
		r.tint(0.26, 0.16, 0.10)
		for z: float in [-0.42, 0.55]:  # stubby legs tucked under
			r.soft(Vector3(s * 0.21, -0.34, z), Vector3(0.17, 0.30, 0.18), 0.05, hide)
	r.tint(0.30, 0.19, 0.12)
	r.tube(PackedVector3Array([Vector3(0, 0.12, 0.76), Vector3(0.02, 0.02, 0.90), Vector3(0.05, -0.22, 0.92)]), 0.022, "cloth", 6)
	r.soft(Vector3(0.05, -0.30, 0.92), Vector3(0.07, 0.16, 0.07), 0.03, hide)
	r.col = TAN  # saddle and strap
	r.soft(Vector3(0, 0.30, 0.24), Vector3(0.42, 0.12, 0.52), 0.05, "leather")
	r.soft(Vector3(0, 0.40, 0.48), Vector3(0.40, 0.16, 0.07), 0.03, "leather", 0, 16)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.31, 0.06, 0.24), Vector3(0.03, 0.42, 0.34), 0.012, "leather", 0, 0, -s * 4)
		r.ring(Vector3(s * 0.36, -0.20, 0.18), 0.06, 0.010, "steel", 14, Basis(Vector3.BACK, PI * 0.5))
	r.turned(Vector3(0, 0.34, 0.02), [[0.03, 0.0], [0.025, 0.09], [0.05, 0.12], [0.0, 0.14]], "leather", 10)
	r.plain()
	F.put_hat(r, Vector3(0.05, 0.27, -0.84), 12, Color(0.60, 0.44, 0.26), -12)
	r.pop()
	r.solid(Vector3(0, 1.1, 0), Vector3(0.7, 0.8, 1.7), 28)
	r.pop()
	# the operator's box and the scoreboard
	r.push(Vector3(2.3, 0, -5.9), -40)
	r.tint(0.44, 0.12, 0.08)
	r.soft(Vector3(0, 0.52, 0), Vector3(0.7, 1.04, 0.5), 0.02, "paint")
	r.soft(Vector3(0, 1.08, -0.05), Vector3(0.76, 0.05, 0.6), 0.015, "tin", 0, -16)
	r.plain()
	r.solid(Vector3(0, 0.55, 0), Vector3(0.7, 1.1, 0.5))
	r.pipe(Vector3(0.15, 1.10, -0.05), Vector3(0.20, 1.34, -0.09), 0.014, "steel", 6)
	F.ball(r, Vector3(0.20, 1.36, -0.09), 0.035, "leather")
	r.bulbs(PackedVector3Array([Vector3(-0.2, 1.13, -0.1), Vector3(-0.1, 1.13, -0.1)]), 0.022, 2.0, Color(1.0, 0.2, 0.05))
	r.put_sign("Levers", {"text": "SLOW\nHAROLD\nLAWSUIT", "style": "stencil", "size": 6, "color": [0.9, 0.85, 0.7], "visible_m": 12.0}, Vector3(0, 0.62, -0.256), 180)
	r.pop()


# --- bar ------------------------------------------------------------------------------------------------------------------

static func _bar(r: BarMesh) -> void:
	F.counter(r, Vector3(8.2, 0, -9), Vector3(8.2, 0, 4), -1.0, "tin", Color(0.95, 0.92, 0.88), "top", Color(0.95, 0.76, 0.58))
	Seat.stools(r, Vector3(7.05, 0, -8.6), Vector3(7.05, 0, 3.6), 9, "saddle", TAN, [3])
	F.leftovers(r, Vector3(8.05, 0, -8.5), Vector3(8.05, 0, 2.2), 1.112, 16, 0.13)
	F.taps(r, Vector3(8.32, 1.11, -5.6), 90, 4, "brass", ["MILO", "CORN", "HAY", "TUES"])
	Small.jar(r, Vector3(8.1, 1.112, -1.0), r.rng, 0.45)
	r.put_sign("Jar", {"text": "HAROLD'S\nMEDICAL BILLS", "style": "paper", "size": 6, "visible_m": 10.0}, Vector3(7.98, 1.21, -1.0), -90)
	r.push(Vector3(11.32, 0, -2.5), 180)  # from here x runs out of the wall, z the other way: the loot shelf's bay is z 0.5 +- 1.2
	for q: Array in [[-6.6, -0.75], [1.75, 6.6]]:
		var L := float(q[1]) - float(q[0])
		var zc := (float(q[0]) + float(q[1])) * 0.5
		r.tint(0.66, 0.50, 0.38)
		r.box(Vector3(0, 0, q[0]), Vector3(0.50, 0.92, q[1]), "barnwood")
		r.tint(0.85, 0.66, 0.50)
		r.soft(Vector3(0.27, 0.95, zc), Vector3(0.62, 0.06, L + 0.06), 0.015, "top")
		r.plain()
		r.solid(Vector3(0.27, 0.5, zc), Vector3(0.55, 1.0, L))
		var n := roundi(L / 1.15)
		for i in n:  # doors with a cross on them, as on a barn
			var z := float(q[0]) + L * (i + 0.5) / n
			var w := L / n - 0.1
			r.vary(Color(0.46, 0.13, 0.09), 0.08)
			r.soft(Vector3(0.51, 0.47, z), Vector3(0.03, 0.74, w), 0.008, "paint")
			r.vary(Color(0.76, 0.70, 0.58), 0.08)
			for s: float in [-1.0, 1.0]:
				r.bx(Vector3(0.532, 0.47, z), Vector3(0.012, 0.055, Vector2(w, 0.70).length() - 0.04), "paint", 0, s * rad_to_deg(atan2(0.68, w)))
				r.box(Vector3(0.526, 0.47 + s * 0.35 - 0.025, z - w * 0.5), Vector3(0.540, 0.47 + s * 0.35 + 0.025, z + w * 0.5), "paint")
			r.plain()
	for i in 7:
		var z := -6.6 + i * 2.2
		r.vary(Color(0.72, 0.55, 0.42), 0.12)
		r.soft(Vector3(0.18, 1.95, z), Vector3(0.36, 2.0, 0.16), 0.02, "barnwood")
	for s: float in [1.45, 1.90, 2.35]:
		for i in 6:
			var z := -6.6 + (i + 0.5) * 2.2
			if i == 3 and s < 1.5:
				continue
			r.vary(Color(0.76, 0.58, 0.44), 0.1)
			r.box(Vector3(0.02, s - 0.035, z - 1.02), Vector3(0.32, s, z + 1.02), "barnwood")
			r.plain()
			r.box(Vector3(0.322, s - 0.030, z - 1.0), Vector3(0.332, s - 0.012, z + 1.0), "lamp_soft")
			if i == 1 and s > 1.8 and s < 2.0:
				Gear.head(r, Vector3(0.19, s, z), 90)
				continue
			if i == 4 and s > 2.0:
				for j in 3:
					F.put_hat(r, Vector3(0.20, s, z - 0.6 + j * 0.6), 30 * j)
				continue
			F.bottle_row(r, Vector3(0.19, s, z - 0.95), Vector3(0.19, s, z + 0.95), 0.66)
	F.bottle_row(r, Vector3(0.22, 0.98, -6.4), Vector3(0.22, 0.98, -4.6), 0.6)
	r.prop("CashRegister_01", Vector3(0.26, 0.98, -1.6), 90, 0.8)
	r.prop("boombox", Vector3(0.26, 0.98, 3.0), 84, 0.9)
	r.tint(0.60, 0.46, 0.34)
	r.soft(Vector3(0.36, 3.02, 0), Vector3(0.72, 0.12, 13.4), 0.02, "barnwood")
	r.plain()
	r.bulbs(r.line(Vector3(0.70, 2.94, -6.6), Vector3(0.70, 2.94, 6.6), 0.33), 0.030, 0.0, Color(1.0, 0.62, 0.24))
	r.pop()
	r.prop("bull_head", Vector3(11.0, 2.62, -2.9), -90, 2.2)
	F.neon_text(r, "Whiskey (sort of)", "lobster", 0.50, Vector3(10.6, 3.32, -2.5), -90, BURST, 1.0, 0.28)
	for i in 5:
		F.lamp(r, Vector3(8.1, 2.15, -7.9 + i * 2.7), 3.4, "bell", Color(1.0, 0.60, 0.28), "tin", 0.07)
	r.put_sign("Menu", {"text": "EATS\nbeans  1\nbeans (hot)  2\nbeans (for Harold)  0\nbeans", "style": "chalk", "size": 12, "visible_m": 24.0}, Vector3(11.28, 1.9, 5.4), -90)
	r.art(Vector3(11.30, 1.9, 6.8), Vector3.LEFT, 0.62, 22, 2)


# A cable drum for a table.
static func _spool(r: BarMesh, p: Vector3, rad := 0.52) -> void:
	r.push(p, r.rng.randf() * 360)
	r.vary(Color(0.78, 0.60, 0.44), 0.1)
	r.turned(Vector3.ZERO, [[rad * 0.92, 0.0], [rad * 0.92, 0.05], [0.24, 0.05], [0.24, 0.66], [rad, 0.66], [rad, 0.72], [0.0, 0.72]], "barnwood", 24)
	r.plain()
	for i in 4:
		var a := TAU * i / 4.0
		r.turned(Vector3(cos(a) * 0.17, 0.72, sin(a) * 0.17), [[0.022, 0.0], [0.018, 0.012], [0.0, 0.014]], "iron", 6)
	r.pop()
	r.solid_round(p, rad * 0.8, 0.72)


static func _hall(r: BarMesh) -> void:
	# strings of bulbs fan out from over the pen
	var hub := Vector3(PEN.x, 3.28, PEN.z)
	r.ring(hub, 0.34, 0.022, "iron", 20)
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		var e := Vector3(clampf(PEN.x + cos(a) * 11.5, -9.3, 10.2), 3.30, clampf(PEN.z + sin(a) * 11.5, -12.6, 7.2))
		F.string_lights(r, hub + Vector3(cos(a), 0, sin(a)) * 0.34, e, 0.24, 13)
	# tables: cable drums, chairs with slats, two tables over by the door
	for q: Array in [[4.0, -9.2], [4.4, -1.2], [-6.4, 2.4], [-5.8, -9.6], [3.2, 3.2]]:
		var p := Vector3(q[0], 0, q[1])
		_spool(r, p)
		F.leftovers(r, p + Vector3(-0.2, 0, 0), p + Vector3(0.2, 0, 0.1), 0.725, 3, 0.16)
		for i in 3:
			var a := r.rng.randf_range(0, 0.9) + i * TAU / 3.0
			var fallen := i == 1 and int(q[1]) % 2 != 0
			Seat.chair(r, p + Vector3(sin(a), 0, cos(a)) * 0.88, rad_to_deg(a) + r.rng.randf_range(-20, 20), "ladder", Color(0.62, 0.44, 0.30), fallen)
	Seat.table(r, Vector3(-2.0, 0, -9.9), 0.54, 0.74, Color(0.8, 0.62, 0.46), 18)
	Seat.table(r, Vector3(1.9, 0, -10.6), 0.54, 0.74, Color(0.8, 0.62, 0.46), -28)
	Seat.sofa(r, Vector3(-7.4, 0, -12.1), 180, 2.2, TAN)
	Seat.crate(r, Vector3(-5.9, 0, -12.2), Vector3(0.6, 0.5, 0.5), 5, Color(0.75, 0.58, 0.42), true)
	for i in 3:  # bales, for sitting and for hiding
		r.push(Vector3([-5.4, -6.6, 5.4][i], 0, [-0.6, -0.9, 5.9][i]), [20, -12, 70][i])
		r.vary(Color(0.98, 0.78, 0.42), 0.08)
		r.soft(Vector3(0, 0.24, 0), Vector3(1.05, 0.48, 0.52), 0.05, "cloth")
		r.tint(0.36, 0.26, 0.14)
		for s: float in [-0.25, 0.25]:
			r.soft(Vector3(s, 0.24, 0), Vector3(0.018, 0.49, 0.53), 0.008, "cloth")
		r.plain()
		r.solid(Vector3(0, 0.24, 0), Vector3(1.05, 0.48, 0.52))
		r.pop()
	F.sandbags(r, [Vector3(-10.4, 0, -12.1), Vector3(-9.0, 0, -12.1)], 5)
	F.sandbags(r, [Vector3(4.0, 0, -12.1), Vector3(7.0, 0, -12.1)], 5)
	F.boards(r, ["x", -12.82, 1.0], -11.0, -8.6, 1.0, 2.9, 6)
	F.boards(r, ["x", -12.82, 1.0], 8.3, 11.0, 1.0, 2.6, 5)
	for q: Array in [[-6.4, 20], [-3.4, 18], [3.0, 19], [6.6, 18]]:
		r.art(Vector3(q[0], 1.75, -12.90), Vector3.BACK, 0.52, q[1], r.rng.randf_range(-5, 5))
		r.art(Vector3(float(q[0]) + 0.05, 1.75, -13.12), Vector3.FORWARD, 0.52, q[1], r.rng.randf_range(-5, 5))
	# the wall of hats
	r.put_sign("Hats", {"text": "HATS OFF\n(owners, too)", "style": "western", "size": 16, "visible_m": 30.0}, Vector3(-11.28, 3.0, 4.6), 90)
	for row in 3:
		r.vary(Color(0.66, 0.50, 0.36), 0.1)
		r.box(Vector3(-11.32, 1.36 + row * 0.42, 1.7), Vector3(-11.27, 1.46 + row * 0.42, 7.5), "barnwood")
		for i in 12:
			var z := 1.95 + i * 0.48
			r.pipe(Vector3(-11.27, 1.42 + row * 0.42, z), Vector3(-11.12, 1.45 + row * 0.42, z), 0.010, "barnwood", 5)
			if r.rng.randf() < 0.8:
				r.push(Vector3(-11.13, 1.46 + row * 0.42, z), 90, 68)
				F.put_hat(r, Vector3.ZERO, r.rng.randf_range(-10, 10), [Color(0.55, 0.38, 0.22), Color(0.16, 0.13, 0.12), Color(0.70, 0.60, 0.44), Color(0.34, 0.22, 0.14)][r.rng.randi() % 4])
				r.pop()
	r.plain()
	# under the stairs, gold records on the stairs' wall
	for i in 3:
		r.art(Vector3(-11.30, 1.75, -12.0 + i * 1.05), Vector3.RIGHT, 0.46, 23, 0, "walnut")
	Gear.cab(r, Vector3(-10.4, 0, 0.0), Vector3(0.9, 0.9, 0.5), 90, "cones")
	Seat.barrel(r, Vector3(-10.5, 0, -1.3), 0.92, 0.33)
	F.keg(r, Vector3(-10.4, 0, -2.2), Color(0.8, 0.8, 0.8))
	r.put_sign("Merch", {"text": "MERCH\nshirts 4  hats free\n(see wall)", "style": "scrawl_plank", "size": 12}, Vector3(-7.5, 1.55, -2.62), 180, -4)
	for s: float in [-0.7, 0.7]:
		r.pipe(Vector3(-7.5 + s, 0.0, -2.58), Vector3(-7.5 + s, 1.9, -2.58), 0.018, "barnwood", 6)
	for m: Array in [[0.2, -9.0, 1.5, 13, 178.0], [2.8, -3.6, 1.5, 13, 200.0], [-4.6, 4.4, 1.7, 14, 20.0], [5.6, -5.4, 1.5, 14, 80.0], [1.4, 5.6, 1.3, 2, 10.0], [-3.6, -11.2, 1.4, 14, 0.0]]:
		r.mark(Vector3(m[0], 0.009, m[1]), Vector3.UP, m[2], m[2], m[3], m[4])
	r.mark(Vector3(11.30, 2.6, -10.8), Vector3.LEFT, 1.8, 1.6, 1)
	r.mark(Vector3(11.30, 1.8, -11.8), Vector3.LEFT, 1.0, 1.0, 4)
	F.mess(r, Vector3(-4.0, 0, 5.0), 2.4, 12)
	F.mess(r, Vector3(4.6, 0, -5.0), 2.2, 12)


# --- the stage, slept on ------------------------------------------------------------------------------------------------------

static func _stage(r: BarMesh) -> void:
	r.push(Vector3(0, 0, 10.0))
	r.solid(Vector3(0, 0.3, 0), Vector3(10, 0.6, 4.5))
	for i in 26:
		r.vary(Color(0.62, 0.48, 0.38), 0.16)
		r.box(Vector3(-5.0 + i * 10.0 / 26.0 + 0.003, 0.55, -2.28), Vector3(-5.0 + (i + 1) * 10.0 / 26.0 - 0.003, 0.60, 2.25), "floor_barn")
	r.tint(0.9, 0.86, 0.8)
	r.quad(Vector3(5, 0, -2.25), Vector3(-5, 0, -2.25), Vector3(-5, 0.55, -2.25), Vector3(5, 0.55, -2.25), "tin", Rect2(0, 0, 10, 0.55))
	r.quad(Vector3(5, 0, 2.25), Vector3(5, 0, -2.25), Vector3(5, 0.55, -2.25), Vector3(5, 0.55, 2.25), "tin", Rect2(0, 0, 4.5, 0.55))
	r.quad(Vector3(-5, 0, -2.25), Vector3(-5, 0, 2.25), Vector3(-5, 0.55, 2.25), Vector3(-5, 0.55, -2.25), "tin", Rect2(0, 0, 4.5, 0.55))
	r.plain()
	r.bulbs(r.line(Vector3(-4.9, 0.52, -2.31), Vector3(4.9, 0.52, -2.31), 0.36), 0.032, 2.0, Color(1.0, 0.55, 0.2))
	r.k.ramp(r.frame * Vector3(6.2, 0, 1.65), r.frame * Vector3(5.0, 0.6, 1.65), 1.0, 0.2, "")
	for i in 7:
		r.vary(Color(0.7, 0.54, 0.4), 0.15)
		r.push(Vector3(6.2 - (i + 0.5) * 1.2 / 7.0, (i + 0.5) * 0.6 / 7.0 - 0.02, 1.65), 0, 0, -rad_to_deg(atan2(0.6, 1.2)))
		r.soft(Vector3.ZERO, Vector3(0.185, 0.035, 1.0), 0.006, "barnwood")
		r.pop()
	r.plain()
	# back curtain and side legs
	for q: Array in [[-5.1, 5.1, 2.72, 0.0], [-5.6, -4.7, -1.3, 0.0], [4.7, 5.6, -1.3, 0.0]]:
		var n := roundi((float(q[1]) - float(q[0])) / 0.13)
		for i in n:
			r.vary(Color(0.36, 0.045, 0.04), 0.10)
			var x := float(q[0]) + (i + 0.5) * (float(q[1]) - float(q[0])) / n
			r.turned(Vector3(x, 0.02 if q[2] > 0 else 0.0, q[2]), [[0.095, 0.0], [0.080, 0.3], [0.075, 3.6]], "velvet", 7)
	r.tint(0.38, 0.05, 0.04)
	r.box(Vector3(-5.6, 3.05, -2.0), Vector3(5.6, 3.42, -1.9), "velvet")
	r.plain()
	r.push(Vector3(0, 0.60, 0))
	# wall of amplifiers: the bottom row is the bunk room
	for i in 3:
		Gear.cab(r, Vector3(-3.75 + i * 2.12, 0, 1.68), Vector3(2.08, 0.74, 0.92), 0, "bed")
		F.boot(r, Vector3(-3.0 + i * 2.12, 0.06, 1.18), 170 + i * 16)
		F.boot(r, Vector3(-2.86 + i * 2.12, 0.06, 1.16), 190 - i * 9)
	for i in 8:
		Gear.cab(r, Vector3(-4.42 + i * 0.80, 0.74, 1.78), Vector3(0.78, 0.74, 0.60), r.rng.randf_range(-2, 2), "cones" if i % 3 == 1 else "grille", [Color(0.10, 0.09, 0.09), Color(0.42, 0.16, 0.08), Color(0.10, 0.09, 0.09)][i % 3], i % 2 == 0)
	for i in 6:
		if i != 3:
			Gear.cab(r, Vector3(-4.42 + i * 0.80, 1.48, 1.82), Vector3(0.78, 0.60, 0.50), r.rng.randf_range(-4, 4), "grille", Color(0.10, 0.09, 0.09) if i % 2 else Color(0.40, 0.34, 0.22), false)
	for q: Array in [[-1.95, 1.48], [1.2, 1.48], [-4.4, 2.08], [0.4, 1.48]]:
		if float(q[0]) != 0.4:
			Gear.head(r, Vector3(q[0], q[1], 1.72), r.rng.randf_range(-8, 8))
	F.lamp(r, Vector3(1.75, 1.64, 1.6), 1.66, "lantern")
	Gear.kit(r, Vector3(-0.9, 0, 0.35), 8, Color(0.46, 0.10, 0.07))
	Gear.guitar(r, Vector3(-3.4, 0.02, 0.86), 6, Color(0.95, 0.60, 0.26))
	Gear.guitar(r, Vector3(-2.7, 0.02, 0.90), -8, Color(0.30, 0.42, 0.50))
	Gear.guitar(r, Vector3(3.2, 0.02, 1.25), -30, Color(0.95, 0.70, 0.40), true)
	r.push(Vector3(1.1, 0.02, -1.35))  # microphone with a helmet on it
	r.turned(Vector3.ZERO, [[0.15, 0.0], [0.15, 0.02], [0.02, 0.04], [0.012, 0.06], [0.012, 1.42]], "iron", 14)
	r.pipe(Vector3(0, 1.42, 0), Vector3(0, 1.52, -0.12), 0.018, "iron", 8)
	F.ball(r, Vector3(0, 1.55, -0.15), 0.034, "steel")
	r.tint(0.30, 0.33, 0.22)
	r.turned(Vector3(0, 1.50, 0.02), [[0.155, 0.0], [0.145, 0.06], [0.11, 0.13], [0.05, 0.17], [0.0, 0.175]], "paint", 18)
	r.plain()
	r.pop()
	Gear.hammock(r, Vector3(-4.7, 1.75, -0.6), Vector3(-1.9, 1.75, -1.5), Color(0.55, 0.40, 0.22))
	Gear.hammock(r, Vector3(1.7, 1.9, 0.8), Vector3(4.6, 1.85, -0.9), Color(0.26, 0.32, 0.40))
	for q: Array in [[-1.9, -1.5], [1.7, 0.8]]:
		r.pipe(Vector3(q[0], 0, q[1]), Vector3(q[0], 2.8, q[1]), 0.03, "iron", 8)
	for q: Array in [[-4.7, -0.6], [4.6, -0.9]]:
		r.pipe(Vector3(q[0], 0, q[1]), Vector3(q[0], 2.8, q[1]), 0.03, "iron", 8)
	var line := r.swag(Vector3(-4.7, 2.35, -1.75), Vector3(4.7, 2.35, -1.75), 0.14, 20)  # washing
	r.tube(line, 0.005, "black", 4)
	for i in range(1, 20):
		r.vary([Color(0.6, 0.56, 0.46), Color(0.42, 0.12, 0.10), Color(0.24, 0.30, 0.40), Color(0.3, 0.3, 0.28)][i % 4], 0.1)
		var q: Vector3 = line[i]
		if i % 5 == 0:
			r.bx(q + Vector3(0, -0.28, 0), Vector3(0.44, 0.52, 0.015), "cloth", 0, 0, r.rng.randf_range(-4, 4))
		elif i % 5 != 3:
			r.bx(q + Vector3(0, -0.13, 0), Vector3(0.08, 0.24, 0.02), "cloth")
			r.bx(q + Vector3(0.05, -0.24, 0), Vector3(0.16, 0.07, 0.02), "cloth", 0, 0, 6)
	r.plain()
	r.art(Vector3(-2.2, 0.02, -1.6), Vector3.UP, 0.30, 21, 24)
	F.leftovers(r, Vector3(-4.4, 0, -1.8), Vector3(3.6, 0, -1.8), 0.002, 9, 0.2)
	r.mark(Vector3(1.6, 0.006, -0.6), Vector3.UP, 1.5, 1.5, 14, 0)
	r.pop()
	Gear.truss(r, Vector3(-5.2, 2.98, -2.55), Vector3(5.2, 2.98, -2.55), [Color(1.0, 0.2, 0.6), BURST, Color(0.25, 0.4, 1.0), Color(1.0, 0.2, 0.6), BURST, Color(0.25, 0.4, 1.0)])
	F.neon_text(r, "Gillies", "lobster", 1.05, Vector3(0.0, 2.98, 2.50), 180, Color(1.0, 0.16, 0.10), 1.0, 0.45)
	for s: float in [-1.0, 1.0]:  # PA either side
		Gear.cab(r, Vector3(s * 5.42, 0, -2.0), Vector3(0.74, 0.95, 0.7), 0, "cones")
		Gear.cab(r, Vector3(s * 5.42, 0.95, -2.0), Vector3(0.70, 0.80, 0.6), s * 6, "grille", Color(0.10, 0.09, 0.09), false)
	r.pop()
	r.art(Vector3(-11.30, 1.9, 9.2), Vector3.RIGHT, 0.7, 18, -2)
	r.art(Vector3(-11.30, 1.85, 10.2), Vector3.RIGHT, 0.6, 19, 3)
	r.art(Vector3(-7.9, 1.9, 12.80), Vector3.FORWARD, 0.62, 20, 2)
	r.art(Vector3(7.40, 1.85, 11.4), Vector3.LEFT, 0.5, 22, -3)
	Seat.crate(r, Vector3(-10.4, 0, 11.6), Vector3(0.9, 0.75, 0.9), 8, Color(0.8, 0.62, 0.45), true)
	Seat.barrel(r, Vector3(-9.4, 0, 12.0), 0.92, 0.33)
	r.put_sign("Exit", {"text": "BAND EXIT\n(usually running)", "style": "stencil", "size": 11, "color": [0.88, 0.84, 0.70]}, Vector3(-6.2, 2.75, 12.80), 180)


static func _wash(r: BarMesh) -> void:
	F.toilet_stalls(r, Vector3(7.98, 0, 12.05), 0, 3, Color(0.46, 0.14, 0.10), 0)
	F.sinks(r, Vector3(10.7, 0, 8.42), 180, 2)
	r.put_sign("Wash", {"text": "COWS   BULLS   HAROLD", "style": "western", "size": 9, "visible_m": 20.0}, Vector3(7.38, 2.75, 9.2), -90)
	F.lamp(r, Vector3(9.4, 2.9, 10.2), 3.98, "cage")
	r.mark(Vector3(9.4, 0.006, 10.2), Vector3.UP, 1.7, 1.7, 14, 0)
	r.mark(Vector3(11.30, 1.8, 10.2), Vector3.LEFT, 1.1, 1.1, 7)
