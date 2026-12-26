# ArchwayExhibits - D-218: the four rooms of the span under a timber roof. 1 "Night on the Platte": the wagon under a painted prairie night. 2 Buffalo and the Pony Express
# station where Evan smokes jerky. 3 The 1950s diner with its broken window over the interstate. 4 The gift shop, managed by a raccoon.
# Depends on: LandmarkKit, WornTrim, WornFurniture, museum_figures.gd, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const Fig := preload("res://tools/landmarks/archway/museum_figures.gd")
const X := 9.5   # inside of the long walls


static func build(k: LandmarkKit, sp: Dictionary, rng: RandomNumberGenerator) -> void:
	var y := float(sp.deck_y)
	var top := y + float(sp.room_h_m)
	_frame(k, y, top, sp)
	_walls(k, y, top, sp)
	_night(k, y, top, rng)
	_buffalo(k, y, top, rng)
	_diner(k, y, top, rng)
	_shop(k, y, top, rng)


# Posts, tie beams with braces, wainscot of upright boards, lamps on a rail.
static func _frame(k: LandmarkKit, y: float, top: float, sp: Dictionary) -> void:
	var ov: Array = sp.overlook_z
	for i in 17:
		var z := -40.0 + i * 5.0
		var skip := i in [0, 16]
		for s: float in [-1.0, 1.0]:
			if skip or (s > 0.0 and z > float(ov[0]) - 0.1 and z < float(ov[1]) + 0.1 and z != 10.0 and z != 15.0 and z != 5.0):
				continue
			WornTrim.bx(k, Transform3D(Basis(), Vector3(s * (X - 0.12), (y + top) * 0.5, z)), Vector3(0.26, top - y, 0.26), "timber")
			WornTrim.bx(k, Transform3D(Basis(), Vector3(s * (X - 0.14), y + 0.16, z)), Vector3(0.34, 0.32, 0.34), "timber")
			var a := Vector3(s * (X - 0.2), top - 1.9, z)
			var b := Vector3(s * (X - 1.6), top - 0.55, z)
			_brace(k, a, b, 0.16, "timber")
		if not skip and not i in [4, 8, 12]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(0, top - 0.42, z)), Vector3(X * 2.0, 0.30, 0.24), "timber")
			for s: float in [-1.0, 1.0]:
				WornTrim.bx(k, Transform3D(Basis(), Vector3(s * 3.4, top - 0.42, z)), Vector3(0.14, 0.34, 0.26), "iron")
	for x: float in [-5.2, 0.0, 5.2]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(x, top - 0.13, 0)), Vector3(0.18, 0.22, 80.0), "timber")
	for s: float in [-1.0, 1.0]:
		WornTrim.pipe(k, PackedVector3Array([Vector3(s * 4.2, top - 0.72, -39.5), Vector3(s * 4.2, top - 0.72, 39.5)]), 0.022, "iron", 6)
	# skirting, rail along the long walls
	for q: Array in [[-X, -40.0, 40.0], [X, -40.0, 4.0], [X, 16.0, 40.0]]:
		var a := Vector2(q[0], q[1])
		var b := Vector2(q[0], q[2])
		if float(q[0]) > 0.0:
			var t := a
			a = b
			b = t
		WornTrim.profile(k, a, b, y, WornTrim.SKIRT, "timber", 1.6)
		WornTrim.profile(k, a, b, y + 1.15, WornTrim.RAIL, "timber", 1.5)
	# spots on the rails: hoods that point at the exhibits
	for i in 14:
		var z := -37.0 + i * 5.6
		for s: float in [-1.0, 1.0]:
			var c := Transform3D(Basis(Vector3.BACK, s * 0.7) * Basis(Vector3.RIGHT, 0.3 * sin(i * 2.0)), Vector3(s * 4.2, top - 0.86, z))
			Smooth.lathe(k, c, [[0.085, -0.20], [0.085, -0.18], [0.075, -0.02], [0.05, 0.05], [0.0, 0.06]], "iron", 10)
			Smooth.lathe(k, c, [[0.0, -0.17], [0.07, -0.17]], "lamp_glow" if (i * 3 + int(s)) % 4 != 0 else "iron", 10)


static func _brace(k: LandmarkKit, a: Vector3, b: Vector3, t: float, mat: String) -> void:
	var x := (b - a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	WornTrim.bx(k, Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5), Vector3(a.distance_to(b), t, t), mat)


# A sign board on a slanted stand.
static func _label(k: LandmarkKit, p: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	Smooth.lathe(k, xf, [[0.16, 0.0], [0.16, 0.02], [0.03, 0.05], [0.025, 0.9], [0.0, 0.9]], "iron", 10)
	WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.95, 0.02)), Vector3(0.62, 0.02, 0.42), "timber")
	WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.962, 0.028)), Vector3(0.54, 0.01, 0.34), "paper")


# Room 1: z -40 .. -20
static func _night(k: LandmarkKit, y: float, top: float, rng: RandomNumberGenerator) -> void:
	k.block(Vector3(-X, y + 1.25, -39.6), Vector3(-X + 0.03, top - 0.1, -20.2), "mural_night", false)
	k.block(Vector3(X - 0.03, y + 1.25, -39.6), Vector3(X, top - 0.1, -20.2), "mural_night", false)
	for s: float in [-1.0, 1.0]:   # hills cut from plywood in three layers, stars above them
		for layer in 3:
			var x := s * (X - 0.05 - layer * 0.05)
			var last := y + 1.6
			for i in 13:
				var z0 := -39.6 + i * 1.5
				var h := y + 1.75 + (2 - layer) * 0.55 + 0.5 * sin(i * 0.9 + layer * 2.0 + s) + 0.25 * sin(i * 2.1 + layer)
				k.quad(Vector3(x, y + 1.2, z0), Vector3(x, last, z0), Vector3(x, h, z0 + 1.5), Vector3(x, y + 1.2, z0 + 1.5), ["hill_far", "hill_mid", "hill_near"][layer])
				last = h
		for i in 40:
			var p := Vector3(s * (X - 0.045), y + rng.randf_range(3.4, 5.9), rng.randf_range(-39.4, -20.4))
			k.disc(p, rng.randf_range(0.012, 0.04), "star", 5, Vector3(-s, 0, 0))
		k.disc(Vector3(s * (X - 0.045), y + 4.9, -33.0 if s < 0.0 else -26.0), 0.55 if s < 0.0 else 0.0, "star", 28, Vector3(-s, 0, 0))
	# the stage: earth and grass inside a kerb of logs
	k.box_xf(Transform3D(Basis(), Vector3(1.0, y + 0.125, -31.0)), Vector3(10.0, 0.25, 10.0), "", true)
	k.block(Vector3(-3.95, y, -35.95), Vector3(5.95, y + 0.24, -26.05), "earth", false)
	for q: Array in [[-4.0, -36.0, 6.0, -36.0], [6.0, -36.0, 6.0, -26.0], [6.0, -26.0, -4.0, -26.0], [-4.0, -26.0, -4.0, -36.0]]:
		Smooth.tube(k, Vector3(q[0], y + 0.15, q[1]), Vector3(q[2], y + 0.15, q[3]), 0.15, "log", 10)
	for i in 46:
		var p := Vector3(rng.randf_range(-3.6, 5.6), y + 0.24, rng.randf_range(-35.6, -26.4))
		if absf(p.x - 1.0) > 1.3 or absf(p.z + 31.5) > 4.2:
			k.flowers(p, 0.35, 5, [Color(0.55, 0.46, 0.25), Color(0.46, 0.42, 0.22), Color(0.62, 0.52, 0.32)], rng, "grass_blades", Vector2(0.25, 0.6))
	for i in 16:
		var p := Vector3(rng.randf_range(-3.6, 5.6), y + 0.26, rng.randf_range(-35.6, -26.4))
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Vector3(0.24, 0.14, 0.18) * rng.randf_range(0.5, 1.4), 0.05, "stone")
	Fig.wagon(k, Transform3D(Basis(Vector3.UP, 0.06), Vector3(1.0, y + 0.24, -30.6)), "wagon_wood", "iron", "canvas")
	for i in 2:
		Fig.beast(k, Transform3D(Basis(Vector3.UP, 0.10 - 0.2 * i), Vector3(0.25 + i * 1.5, y + 0.24, -34.0)).scaled_local(Vector3.ONE * 0.92), 0.0, "ox_hide", "ox_hide", "horn")
	# a dead campfire with a kettle, spilled barrels and trunks
	for i in 7:
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, i), Vector3(-2.3 + cos(i * 0.9) * 0.42, y + 0.30, -28.0 + sin(i * 0.9) * 0.42)), Vector3(0.22, 0.17, 0.18), 0.06, "stone")
	for i in 3:
		Smooth.tube(k, Vector3(-2.3 + cos(i * 2.1) * 0.5, y + 0.25, -28.0 + sin(i * 2.1) * 0.5), Vector3(-2.3, y + 1.35, -28.0), 0.018, "wagon_wood", 6)
	Smooth.lathe(k, Transform3D(Basis(), Vector3(-2.3, y + 0.62, -28.0)), [[0.0, 0.0], [0.13, 0.01], [0.16, 0.10], [0.13, 0.20], [0.05, 0.24], [0.0, 0.27]], "iron", 14)
	for q: Array in [[4.6, -28.0, 0.0], [5.1, -28.7, 0.4], [4.3, -34.6, 0.0]]:
		_keg(k, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], y + 0.24, q[1])))
	WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, 0.3), Vector3(3.6, y + 0.24, -27.3)), Vector3(0.8, 0.5, 0.55), "wagon_wood")
	WornTrim.ropes(k, PackedVector3Array([Vector3(-4.8, y, -37.0), Vector3(-4.8, y, -34.0), Vector3(-4.8, y, -31.0)]), "bronze", "rope")
	WornTrim.ropes(k, PackedVector3Array([Vector3(-1.5, y, -37.0), Vector3(1.5, y, -37.0), Vector3(4.5, y, -37.0)]), "bronze", "rope")
	_label(k, Vector3(-4.9, y, -29.0), -PI * 0.5)
	_label(k, Vector3(6.9, y, -31.0), PI * 0.5)
	_case(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(8.6, y, -31.5)), rng)
	_case(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-8.6, y, -30.0)), rng)
	WornFurniture.papers(k, Vector3(-6.0, y, -27), 3.0, 14, "paper", 2)


static func _keg(k: LandmarkKit, xf: Transform3D, h := 0.62, solid := true) -> void:
	var r := h * 0.36
	Smooth.lathe(k, xf, [[0.0, 0.02], [r * 0.82, 0.02], [r * 0.82, 0.0], [r * 0.86, 0.0], [r * 0.97, h * 0.25], [r, h * 0.5], [r * 0.97, h * 0.75], [r * 0.86, h], [r * 0.82, h], [r * 0.82, h - 0.02], [0.0, h - 0.02]], "wagon_wood", 16)
	for v: float in [0.12, 0.30, 0.70, 0.88]:
		var q := r * (0.90 + 0.10 * sin(PI * v))
		Smooth.lathe(k, xf, [[q + 0.002, h * v - 0.016], [q + 0.006, h * v], [q + 0.002, h * v + 0.016]], "iron", 16)
	if solid:
		k.box_xf(xf * Transform3D(Basis(), Vector3(0, h * 0.5, 0)), Vector3(r * 1.8, h, r * 1.8), "", true)


# Glass museum case on a cabinet; arrowheads, buttons and a pistol nobody could open.
static func _case(k: LandmarkKit, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	WornFurniture.cabinet(k, xf, Vector3(1.7, 0.82, 0.62), 2, 1, "timber", "iron", false)
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.62, 0)), Vector3(1.7, 1.24, 0.62), "", true)
	k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.835, 0)), Vector3(1.6, 0.02, 0.52), "felt_blue", [])
	k._draw_box(xf * Transform3D(Basis(), Vector3(0, 1.03, 0)), Vector3(1.62, 0.40, 0.54), "glass", ["bottom"])
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k._draw_box(xf * Transform3D(Basis(), Vector3(s * 0.82, 1.03, z * 0.28)), Vector3(0.025, 0.42, 0.025), "bronze", [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 1.24, s * 0.28)), Vector3(1.66, 0.025, 0.025), "bronze", [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(s * 0.82, 1.24, 0)), Vector3(0.025, 0.025, 0.58), "bronze", [])
	for i in 14:
		var p := Vector3(rng.randf_range(-0.7, 0.7), 0.85, rng.randf_range(-0.2, 0.2))
		k._draw_box(xf * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Vector3(rng.randf_range(0.03, 0.14), 0.014, 0.035), ["stone", "bronze", "paper", "iron"][i % 4], [])


# Room 2: z -20 .. 0
static func _buffalo(k: LandmarkKit, y: float, top: float, rng: RandomNumberGenerator) -> void:
	k.box_xf(Transform3D(Basis(), Vector3(0, y + 0.125, -14.0)), Vector3(7.0, 0.25, 6.0), "", true)
	k.block(Vector3(-3.45, y, -16.95), Vector3(3.45, y + 0.24, -11.05), "earth", false)
	for q: Array in [[-3.5, -17.0, 3.5, -17.0], [3.5, -17.0, 3.5, -11.0], [3.5, -11.0, -3.5, -11.0], [-3.5, -11.0, -3.5, -17.0]]:
		Smooth.tube(k, Vector3(q[0], y + 0.15, q[1]), Vector3(q[2], y + 0.15, q[3]), 0.15, "log", 10)
	Fig.beast(k, Transform3D(Basis(Vector3.UP, 0.35), Vector3(-1.4, y + 0.24, -14.0)).scaled_local(Vector3.ONE * 1.18), 1.0, "hide", "mane", "horn")
	Fig.beast(k, Transform3D(Basis(Vector3.UP, -0.5), Vector3(1.6, y + 0.24, -13.2)).scaled_local(Vector3.ONE * 1.02), 1.0, "hide", "mane", "horn")
	for i in 30:
		k.flowers(Vector3(rng.randf_range(-3.2, 3.2), y + 0.24, rng.randf_range(-16.7, -11.3)), 0.3, 5, [Color(0.55, 0.46, 0.25), Color(0.62, 0.52, 0.32)], rng, "grass_blades", Vector2(0.2, 0.5))
	WornTrim.ropes(k, PackedVector3Array([Vector3(-3.9, y, -17.8), Vector3(-1.3, y, -17.9), Vector3(1.3, y, -17.9), Vector3(3.9, y, -17.8)]), "bronze", "rope")
	_label(k, Vector3(4.4, y, -14.0), PI * 0.5)
	# Pony Express station: a porch roof of shakes over the counter, pigeonholes, saddle, mail sacks
	WornFurniture.counter(k, Transform3D(Basis(), Vector3(-8.0, y, -10.4)), 3.0, 1.1, 1.0, "wagon_wood", "timber", "timber", 1.0)
	for sx: float in [-9.2, -6.6]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(sx, y + 1.45, -9.2)), Vector3(0.14, 2.9, 0.14), "timber")
	for i in 7:
		WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(-7.9, y + 3.18 - i * 0.10, -11.4 + i * 0.42)), Vector3(3.5, 0.03, 0.47), "wagon_wood")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(-7.9, y + 2.72, -8.98)), Vector3(3.5, 0.42, 0.05), "timber")
	WornFurniture.shelves(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-9.28, y, -11.4)), Vector3(1.4, 2.2, 0.34), 6, "wagon_wood", "wood", {"books": ["paper", "canvas", "paper"]}, 0.8, 12, false)
	for i in 6:
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, i * 1.1) * Basis(Vector3.RIGHT, 0.3 * sin(i)), Vector3(-8.7 + (i % 3) * 0.62, y + 0.20 + (i / 3) * 0.3, -5.9 - (i / 3) * 0.1)), Vector3(0.62, 0.38, 0.46), 0.15, "sack")
	# Evan's smoker: a barrel on legs with door, chimney and rack of jerky
	var c := Vector3(5.0, y, -7.5)
	WornFurniture.barrel(k, Transform3D(Basis(), c), "rust", 0.45, 1.2)
	WornTrim.bx(k, Transform3D(Basis(), c + Vector3(-0.44, 0.45, 0)), Vector3(0.05, 0.42, 0.42), "iron")
	k.disc(c + Vector3(-0.47, 0.45, 0), 0.12, "ember", 10, Vector3.LEFT)
	Smooth.tube(k, c + Vector3(0, 1.15, 0), c + Vector3(0, 6.1, 0), 0.08, "iron", 12)
	for i in 2:
		Smooth.tube(k, Vector3(7.8, y + 1.3 + i * 0.5, -8.9), Vector3(7.8, y + 1.3 + i * 0.5, -6.1), 0.014, "iron", 6)
		for j in 9:
			var h := 0.24 + 0.05 * sin(j * 2.3 + i)
			Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.4 * sin(j * 3.0)), Vector3(7.8, y + 1.29 + i * 0.5 - h * 0.5, -8.7 + j * 0.3)), Vector3(0.022, h, 0.085), 0.01, "jerky")
	for z: float in [-8.9, -6.1]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(7.8, y + 1.0, z)), Vector3(0.09, 2.0, 0.09), "timber")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(7.8, y + 0.04, z)), Vector3(0.7, 0.08, 0.10), "timber")
	for i in 11:
		k._draw_box(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(6.2 + 0.25 * (i % 4), y + 0.07 + 0.11 * (i / 4), -5.2)), Vector3(0.11, 0.10, 0.52), "log", [])
	WornFurniture.stool(k, Transform3D(Basis(), Vector3(4.0, y, -6.3)), "wagon_wood", "iron", 0.5)
	for i in 5:   # portraits of riders
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-X + 0.02, y + 2.4 + 0.12 * (i % 2), -17.6 + i * 1.15)), 0.62, 0.82, "timber", "photo_%d" % (i % 2))
	_case(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-8.7, y, -17.0)), rng)
	WornFurniture.papers(k, Vector3(-5.0, y, -7), 2.5, 22, "paper", 6)
	WornFurniture.rubble(k, Vector3(8.6, y, -13.0), 0.7, 16, 0.2, ["ceiling_boards", "wall_1"], 5)


# Room 3: z 0 .. 20, the window broken open z 4 .. 16 on the east side
static func _diner(k: LandmarkKit, y: float, top: float, rng: RandomNumberGenerator) -> void:
	k.block(Vector3(-X, y, 0.16), Vector3(X, y + 0.02, 19.84), "checker", false)
	k.block(Vector3(-X, y + 0.02, 0.2), Vector3(-X + 0.03, y + 2.6, 19.8), "diner_tile", false)
	WornTrim.bx(k, Transform3D(Basis(), Vector3(-X + 0.05, y + 2.64, 10)), Vector3(0.08, 0.10, 19.6), "chrome")
	# counter with ribbed steel front, round corners, stools, shelves of glasses behind it
	k.box_xf(Transform3D(Basis(), Vector3(-8.75, y + 0.55, 10.0)), Vector3(1.5, 1.1, 12.0), "", true)
	k.block(Vector3(-9.4, y + 0.12, 4.05), Vector3(-8.12, y + 1.06, 15.95), "diner_red", false)
	k.block(Vector3(-9.4, y, 4.1), Vector3(-8.2, y + 0.12, 15.9), "iron", false)
	for i in 59:
		Smooth.tube(k, Vector3(-8.10, y + 0.14, 4.2 + i * 0.2), Vector3(-8.10, y + 0.96, 4.2 + i * 0.2), 0.055, "chrome", 6)
	Smooth.soft_box(k, Transform3D(Basis(), Vector3(-8.72, y + 1.10, 10.0)), Vector3(1.66, 0.06, 12.2), 0.028, "counter_top")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(-7.885, y + 1.10, 10.0)), Vector3(0.02, 0.045, 12.1), "chrome")
	for i in 6:
		WornFurniture.stool(k, Transform3D(Basis(), Vector3(-7.2, y, 5.0 + i * 2.0)), "diner_red", "chrome", 0.78)
	WornFurniture.stool(k, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-5.6, y + 0.19, 12.6)), "diner_red", "chrome", 0.78, false)
	for i in 3:
		k.box(Vector3(-X + 0.24, y + 1.55 + i * 0.36, 10.0), Vector3(0.36, 0.025, 11.0), "chrome", 0.0, false)
		for j in 26:
			if rng.randf() < 0.7:
				var p := Vector3(-X + 0.22 + rng.randf_range(-0.06, 0.06), y + 1.565 + i * 0.36, 4.8 + j * 0.41)
				if rng.randf() < 0.6:
					Smooth.lathe(k, Transform3D(Basis(), p), [[0.0, 0.0], [0.035, 0.0], [0.028, 0.02], [0.036, 0.10], [0.048, 0.15]], "glass_clear", 10)
				else:
					Smooth.lathe(k, Transform3D(Basis(), p), [[0.0, 0.0], [0.05, 0.0], [0.09, 0.035], [0.093, 0.04]], "counter_top", 12)
	for q: Array in [[5.4, 0.34], [12.8, 0.30]]:   # malt mixer, coffee urn
		Smooth.lathe(k, Transform3D(Basis(), Vector3(-8.9, y + 1.13, q[0])), [[0.0, 0.0], [0.17, 0.0], [0.17, 0.04], [0.14, 0.06], [0.14, q[1]], [0.10, float(q[1]) + 0.07], [0.02, float(q[1]) + 0.09], [0.0, float(q[1]) + 0.13]], "chrome", 16)
	for i in 5:
		Smooth.lathe(k, Transform3D(Basis(), Vector3(-8.35, y + 1.13, 5.6 + i * 2.1)), [[0.0, 0.0], [0.04, 0.0], [0.03, 0.06], [0.036, 0.11], [0.02, 0.13], [0.0, 0.13]], ["diner_red", "mustard"][i % 2], 10)
	# booths by the window
	for i in 3:
		var bz := 5.0 + i * 4.0
		WornFurniture.booth(k, Transform3D(Basis(), Vector3(7.95, y, bz - 1.15)), 2.8, "diner_red", "chrome", 1.12)
		WornFurniture.booth(k, Transform3D(Basis(Vector3.UP, PI), Vector3(7.95, y, bz + 1.15)), 2.8, "diner_red", "chrome", 1.12)
		WornFurniture.table(k, Transform3D(Basis(), Vector3(8.0, y, bz)), Vector3(2.5, 0.76, 1.0), "counter_top", "chrome", "pedestal")
		for e: float in [-1.0, 1.0]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(8.0, y + 0.74, bz + e * 0.505)), Vector3(2.5, 0.04, 0.012), "chrome")
		WornFurniture.papers(k, Vector3(7.6, y + 0.765, bz), 0.4, 2, "paper", i + 40)
		Smooth.lathe(k, Transform3D(Basis(), Vector3(8.6, y + 0.762, bz + 0.2)), [[0.0, 0.0], [0.09, 0.0], [0.12, 0.02], [0.122, 0.025]], "counter_top", 14)
		WornTrim.pendant(k, Transform3D(Basis(), Vector3(7.8, y + 5.5, bz)), 3.3, 0.26, "diner_red", "lamp_glow" if i != 1 else "chrome")
	# jukebox: arched body, glowing tubes, grille
	var j := Transform3D(Basis(Vector3.UP, PI), Vector3(-2.4, y, 19.2))
	k.box_xf(j * Transform3D(Basis(), Vector3(0, 0.85, 0)), Vector3(1.1, 1.7, 0.8), "", true)
	WornTrim.bx(k, j * Transform3D(Basis(), Vector3(0, 0.55, 0)), Vector3(1.0, 1.1, 0.66), "wagon_wood")
	for i in 12:
		var a0 := PI * i / 12.0
		var a1 := PI * (i + 1) / 12.0
		var p0 := Vector3(-cos(a0) * 0.5, 1.1 + sin(a0) * 0.55, 0)
		var p1 := Vector3(-cos(a1) * 0.5, 1.1 + sin(a1) * 0.55, 0)
		k.quad(j * (p0 + Vector3(0, 0, -0.33)), j * (p1 + Vector3(0, 0, -0.33)), j * (p1 + Vector3(0, 0, 0.33)), j * (p0 + Vector3(0, 0, 0.33)), "wagon_wood")
		k.tri(j * Vector3(0, 1.1, 0.32), j * (p1 + Vector3(0, 0, 0.32)), j * (p0 + Vector3(0, 0, 0.32)), "chrome")
		Smooth.tube(k, j * (p0 * Vector3(0.86, 1, 1) + Vector3(0, -0.02, 0.35)), j * (p1 * Vector3(0.86, 1, 1) + Vector3(0, -0.02, 0.35)), 0.035, "juke_glow", 8)
	for s: float in [-1.0, 1.0]:
		Smooth.tube(k, j * Vector3(s * 0.43, 0.10, 0.35), j * Vector3(s * 0.43, 1.10, 0.35), 0.035, "juke_glow", 8)
	for i in 9:
		WornTrim.bx(k, j * Transform3D(Basis(), Vector3(-0.28 + i * 0.07, 0.50, 0.345)), Vector3(0.03, 0.7, 0.03), "chrome")
	WornTrim.bx(k, j * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.98, 0.37)), Vector3(0.7, 0.18, 0.05), "paper")
	# the broken window: frame, teeth of glass, boards, rain-stained floor and rubble
	var w := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X + 0.2, y + 1.2, 10.0))
	for i in 7:
		var z := 4.0 + i * 2.0
		WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, 0.03 * sin(i * 3.0)), Vector3(X + 0.2, y + 3.1, z)), Vector3(0.12, 3.8, 0.12), "timber")
	WornTrim.bx(k, w * Transform3D(Basis(), Vector3(0, 0.0, 0)), Vector3(12.2, 0.10, 0.55), "timber")
	WornTrim.bx(k, w * Transform3D(Basis(), Vector3(0, 3.8, 0)), Vector3(12.2, 0.16, 0.3), "timber")
	for i in 26:
		var z := 7.6 + rng.randf() * 8.2
		var h := rng.randf_range(0.10, 0.5)
		k.tri(Vector3(X + 0.2, y + 1.22, z - 0.16), Vector3(X + 0.2, y + 1.22, z + 0.16), Vector3(X + 0.2, y + 1.22 + h, z + rng.randf_range(-0.2, 0.2)), "glass")
	WornFurniture.rubble(k, Vector3(9.0, y, 17.4), 0.6, 14, 0.22, ["wall_2", "timber"], 7)
	for i in 30:
		k._draw_box(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(5.0, 9.3), y + 0.026, rng.randf_range(4.2, 15.8))), Vector3(rng.randf_range(0.02, 0.10), 0.006, 0.04), "glass_clear", [])
	for i in 4:
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, PI), Vector3(0.6 + i * 1.1 - 5.5, y + 2.2, 19.82)), 0.7, 0.9, "chrome", "photo_%d" % (i % 2))


# Room 4: z 20 .. 40
static func _shop(k: LandmarkKit, y: float, top: float, rng: RandomNumberGenerator) -> void:
	k.box_xf(Transform3D(Basis(), Vector3(0, y + 0.45, 28.0)), Vector3(3.0, 0.9, 4.0), "", true)
	WornTrim.bx(k, Transform3D(Basis(), Vector3(0, y + 0.88, 28.0)), Vector3(3.0, 0.05, 4.0), "wagon_wood")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(0, y + 0.30, 28.0)), Vector3(2.6, 0.04, 3.6), "wagon_wood")
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 0.0, 1.0]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(s * 1.36, y + 0.44, 28.0 + e * 1.84)), Vector3(0.10, 0.88, 0.10), "timber")
	Fig.raccoon(k, Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.4, y + 0.905, 27.3)), "fur", "iron")
	for i in 26:   # mugs, snow globes, wooden toys, spilled caps
		var p := Vector3(rng.randf_range(-1.35, 1.35), y + 0.905, rng.randf_range(26.2, 29.8))
		if p.distance_to(Vector3(0.4, y + 0.9, 27.3)) < 0.5:
			continue
		match i % 4:
			0: Smooth.lathe(k, Transform3D(Basis(), p), [[0.0, 0.0], [0.042, 0.0], [0.045, 0.09], [0.04, 0.095], [0.036, 0.02], [0.0, 0.015]], ["diner_red", "felt_blue", "mustard"][i % 3], 12)
			1:
				Smooth.lathe(k, Transform3D(Basis(), p), [[0.0, 0.0], [0.055, 0.0], [0.05, 0.03], [0.04, 0.035]], "wagon_wood", 12)
				Fig.egg(k, Transform3D(Basis(), p), Vector3(0, 0.075, 0), Vector3(0.05, 0.05, 0.05), "glass_clear")
			2: WornFurniture.carton(k, Transform3D(Basis(Vector3.UP, rng.randf() * 3.0), p), Vector3(0.16, 0.10, 0.12), ["paper", "mustard", "felt_blue"][i % 3])
			3: Fig.egg(k, Transform3D(Basis(), p), Vector3(0, 0.035, 0), Vector3(0.09, 0.055, 0.10), ["diner_red", "felt_blue", "canvas"][i % 3])
	# free-standing racks, a postcard spinner, shirts on a rail, a cutout cowboy with no face
	for q: Array in [[-4.9, 24.6, 0.0], [4.9, 32.0, 0.1], [-4.6, 34.6, -0.1]]:
		WornFurniture.shelves(k, Transform3D(Basis(Vector3.UP, PI * 0.5 + float(q[2])), Vector3(q[0], y, q[1])), Vector3(2.4, 1.45, 0.46), 4, "wagon_wood", "steel", {"boxes": ["paper", "mustard", "felt_blue", "diner_red"], "books": ["book", "paper", "felt_blue"], "cans": ["iron", "bronze"]}, 0.45, int(float(q[1]) * 10.0))
	var sp := Transform3D(Basis(), Vector3(4.2, y, 24.0))
	Smooth.lathe(k, sp, [[0.24, 0.0], [0.24, 0.02], [0.03, 0.05], [0.02, 1.75], [0.0, 1.76]], "iron", 12)
	for i in 24:
		var a := TAU * (i % 6) / 6.0
		if (i * 7) % 5 != 0:
			k._draw_box(sp * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 0.2, 0.72 + (i / 6) * 0.26, cos(a) * 0.2)), Vector3(0.16, 0.20, 0.008), ["paper", "mural_night", "photo_0", "mustard"][i % 4], [])
	Smooth.tube(k, Vector3(-3.2, y + 1.5, 38.4), Vector3(-0.8, y + 1.5, 38.4), 0.015, "iron", 6)
	for e: float in [-3.2, -0.8]:
		Smooth.tube(k, Vector3(e, y, 38.4), Vector3(e, y + 1.5, 38.4), 0.015, "iron", 6)
	for i in 9:
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.25 * sin(i * 2.0)), Vector3(-3.0 + i * 0.25, y + 1.12, 38.4)), Vector3(0.44, 0.66, 0.045), 0.02, ["diner_red", "felt_blue", "canvas", "mustard"][i % 4])
	WornFurniture.counter(k, Transform3D(Basis(Vector3.UP, PI), Vector3(2.4, y, 36.0)), 2.6, 1.0, 0.7, "wagon_wood", "timber", "timber", 0.9)
	for i in 6:
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(X - 0.02, y + 2.9 + 0.2 * (i % 2), 22.6 + i * 2.7)), 0.95, 0.7, "timber", "photo_%d" % (i % 2))
	WornFurniture.papers(k, Vector3(0, y, 32.5), 4.0, 34, "paper", 13)
	WornFurniture.fallen_chair(k, Transform3D(Basis(Vector3.UP, 0.8), Vector3(5.8, y, 36.8)), "wagon_wood", "timber")


# Skins between the posts: ochre plaster and big trail pictures in room 2, mint boards in the diner, cream boards and posters in the shop.
static func _walls(k: LandmarkKit, y: float, top: float, sp: Dictionary) -> void:
	var ov: Array = sp.overlook_z
	for q: Array in [[-19.8, -0.2, "skin_buffalo", "skin_dado_b"], [0.2, 19.8, "skin_diner", ""], [20.2, 39.8, "skin_shop", "skin_dado_s"]]:
		for s: float in [-1.0, 1.0]:
			for i in 4:
				var z0 := float(q[0]) + i * 4.9
				var z1 := z0 + 4.9
				if s > 0.0 and z1 > float(ov[0]) + 0.2 and z0 < float(ov[1]) - 0.2:
					k.block(Vector3(X - 0.012, y, z0), Vector3(X, y + 1.18, z1), str(q[2]), false)
					continue
				var x := s * X
				var lo := y + (2.7 if s < 0.0 and str(q[3]) == "" else 1.2)
				k.block(Vector3(minf(x, x - s * 0.012), lo, z0), Vector3(maxf(x, x - s * 0.012), top - 0.02, z1), str(q[2]), false)
				if str(q[3]) != "":
					k.block(Vector3(minf(x, x - s * 0.012), y, z0), Vector3(maxf(x, x - s * 0.012), y + 1.15, z1), str(q[3]), false)
	for q: Array in [[-40.0, 1.0, "skin_tower", "skin_dado_b"], [40.0, -1.0, "skin_shop", "skin_dado_s"]]:   # the brick of the towers' span-side walls, papered over on both faces
		for s: float in [-1.0, 1.0]:
			for f: float in [0.0, -0.5]:
				var z := float(q[0]) + float(q[1]) * (0.012 if f == 0.0 else -0.512)
				k.block(Vector3(minf(s * 6.02, s * 9.95), y + 1.2, z - 0.006), Vector3(maxf(s * 6.02, s * 9.95), top - 0.02, z + 0.006), str(q[2]), false)
				k.block(Vector3(minf(s * 6.02, s * 9.95), y, z - 0.006), Vector3(maxf(s * 6.02, s * 9.95), y + 1.2, z + 0.006), str(q[3]), false)
	for i in 4:   # posters and enamel signs on the shop and diner walls
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(X - 0.02, y + 2.6, 17.0 + i * 0.95 if i < 3 else 1.6)), 0.8, 1.15, "timber", ["photo_0", "mustard", "felt_blue", "diner_red"][i])
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-X + 0.02, y + 3.1, 22.4 + i * 4.8)), 1.9, 1.25, "timber", ["mural_map", "photo_1", "mural_night", "photo_0"][i])
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(X - 0.02, y + 3.0, -17.6 + i * 4.9)), 2.6, 1.7, "timber", ["photo_0", "mural_map", "photo_1", "photo_0"][i])
	for q: Array in [[0.0, 4.6, "diner_red", 3.4], [0.0, 24.0, "wagon_wood", 4.2], [-2.0, -5.0, "wagon_wood", 3.6]]:   # hanging boards
		WornTrim.bx(k, Transform3D(Basis(Vector3.BACK, 0.02), Vector3(q[0], top - 1.75, q[1])), Vector3(q[3], 0.62, 0.06), str(q[2]))
		for e: float in [-0.42, 0.42]:
			Smooth.tube(k, Vector3(float(q[0]) + e * float(q[3]), top - 1.45, q[1]), Vector3(float(q[0]) + e * float(q[3]), top - 0.3, q[1]), 0.012, "iron", 4)
