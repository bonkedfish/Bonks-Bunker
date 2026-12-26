# BunkerRooms - D-218: Bonk's bunker, dug by his father and lived in by him: cage lamps, pipes and cable trays, steel door frames, a hatch with a wheel, stencilled stripes,
# rugs over concrete, the calendar of five years in tally marks, stores and a wall of postcards. Looks only. Coordinates = bonk_bunker.tscn (floor -4, ceiling -1).
# Depends on: LandmarkKit, WornTrim, WornFurniture, WornDress, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const F := -4.0
const C := -1.0


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# steel door frames with rivets in the four inner openings (x of the wall, z of the door)
	for q: Array in [[1.0, 3.0], [1.0, -3.0], [-3.0, 0.0]]:
		var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(q[0], F, q[1]))
		WornTrim.door_frame(k, xf, 1.4, 2.2, 0.2, "bunker_steel", 0.12)
		for i in 9:
			for s: float in [-1.0, 1.0]:
				for e: float in [-1.0, 1.0]:
					WornDress.ball(k, xf * Transform3D(Basis(), Vector3(s * 0.745, 0.14 + i * 0.25, e * 0.125)), 0.013, "steel", 3)
	# ribs under the ceiling, pipes along them, a tray of cables, duct from the generator
	for i in 6:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(-6.2 + i * 1.55 if i < 5 else 1.3, C - 0.07, 0)), Vector3(0.14, 0.14, 10.0), "bunker_steel")
	WornTrim.pipe(k, PackedVector3Array([Vector3(0.75, C - 0.22, -4.8), Vector3(0.75, C - 0.22, 4.8)]), 0.045, "pipe_red", 8)
	WornTrim.pipe(k, PackedVector3Array([Vector3(0.60, C - 0.20, -4.8), Vector3(0.60, C - 0.20, 4.0), Vector3(-2.7, C - 0.20, 4.0), Vector3(-2.7, F + 1.0, 4.0)]), 0.028, "steel", 7)
	WornTrim.pipe(k, PackedVector3Array([Vector3(-6.85, C - 0.24, -4.7), Vector3(-6.85, C - 0.24, 4.7)]), 0.06, "steel", 8)
	for i in 5:
		var pts := PackedVector3Array()
		for j in 12:
			pts.append(Vector3(-2.72 + i * 0.022, C - 0.16 - 0.03 * absf(sin(j * 1.3)) - 0.006 * i, -4.6 + j * 0.8))
		for j in 11:
			Smooth.tube(k, pts[j], pts[j + 1], 0.009, ["iron", "pipe_red", "iron", "quilt", "iron"][i], 4)
	WornTrim.duct(k, Vector3(1.3, C - 0.24, -4.3), Vector3(6.9, C - 0.24, -4.3), 0.42, 0.34, "steel")
	WornTrim.duct(k, Vector3(5.6, C - 0.24, -4.3), Vector3(5.6, C - 0.24, -1.2), 0.32, 0.26, "steel")
	# cage lamps where the lights are
	for l: Array in [[-1.0, 0.0], [-5.0, 0.0], [4.0, 3.0], [4.0, -3.0], [-1.0, 3.2], [-1.0, -3.2]]:
		var c := Transform3D(Basis(), Vector3(l[0], C - 0.02, l[1]))
		Smooth.lathe(k, c, [[0.0, -0.09], [0.09, -0.08], [0.11, -0.02], [0.13, 0.0]], "bunker_steel", 14)
		Smooth.lathe(k, c, [[0.0, -0.25], [0.05, -0.23], [0.07, -0.17], [0.06, -0.09]], "bulb", 12)
		for i in 8:
			var a := TAU * i / 8.0
			Smooth.tube(k, c * Vector3(cos(a) * 0.09, -0.08, sin(a) * 0.09), c * Vector3(cos(a) * 0.095, -0.22, sin(a) * 0.095), 0.004, "iron", 3)
			Smooth.tube(k, c * Vector3(cos(a) * 0.095, -0.22, sin(a) * 0.095), c * Vector3(0, -0.29, 0), 0.004, "iron", 3)
	# hazard stripes at the foot of the stairs, step nosings, handrail; hatch with wheel, ribs and hinge
	for i in 16:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(6.99 - i * 0.375, -0.245 - i * 0.25, 0)), Vector3(0.04, 0.022, 1.58), "steel")
	for i in 9:
		k._draw_box(Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.62, F + 0.004, -0.72 + i * 0.18)), Vector3(0.30, 0.004, 0.075), "stripe" if i % 2 else "iron", [])
	for s: float in [-0.74, 0.74]:
		Smooth.tube(k, Vector3(6.9, 0.55, s), Vector3(1.2, -3.2, s), 0.022, "pipe_red", 8)
	var h := Transform3D(Basis(Vector3.BACK, -0.35), Vector3(0.6, 1.05, 0))
	WornTrim.bx(k, h, Vector3(0.08, 1.8, 1.6), "bunker_steel")
	for i in 3:
		WornTrim.bx(k, h * Transform3D(Basis(), Vector3(-0.055, -0.6 + i * 0.6, 0)), Vector3(0.05, 0.09, 1.5), "bunker_steel")
	for e: float in [-1.0, 1.0]:
		WornTrim.bx(k, h * Transform3D(Basis(), Vector3(-0.055, 0, e * 0.72)), Vector3(0.05, 1.7, 0.09), "bunker_steel")
		Smooth.tube(k, h * Vector3(0.0, -0.92, e * 0.5 - 0.12), h * Vector3(0.0, -0.92, e * 0.5 + 0.12), 0.035, "steel", 10)
	for side: float in [-0.13, 0.12]:
		for i in 16:
			var a0 := TAU * i / 16.0
			var a1 := TAU * (i + 1) / 16.0
			Smooth.tube(k, h * Vector3(side, cos(a0) * 0.21, sin(a0) * 0.21), h * Vector3(side, cos(a1) * 0.21, sin(a1) * 0.21), 0.016, "pipe_red", 6)
		for i in 3:
			var a := TAU * i / 3.0
			Smooth.tube(k, h * Vector3(side, 0, 0), h * Vector3(side, cos(a) * 0.21, sin(a) * 0.21), 0.012, "pipe_red", 6)
	# main room: rugs, the tally wall, postcards, a shelf of tins, dartboard, fairy lights
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.05), Vector3(-1.1, F + 0.008, 0.2)), Vector3(2.6, 0.014, 3.6), "rug", [])
	k._draw_box(Transform3D(Basis(Vector3.UP, -0.1), Vector3(-5.0, F + 0.008, 0.0)), Vector3(1.7, 0.014, 2.6), "quilt", [])
	for row in 7:
		for g in 13:
			if row * 13 + g > 84:
				continue
			var x := -2.6 + g * 0.24
			var y := -1.75 - row * 0.17
			for i in 4:
				k._draw_box(Transform3D(Basis(Vector3.BACK, 0.06 * sin(i * 3.0 + g)), Vector3(x + i * 0.03, y, -4.992)), Vector3(0.007, 0.10, 0.004), "chalk", [])
			k._draw_box(Transform3D(Basis(Vector3.BACK, 1.05), Vector3(x + 0.045, y, -4.99)), Vector3(0.007, 0.15, 0.004), "chalk", [])
	for i in 26:
		k._draw_box(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), Vector3(-2.4 + (i % 9) * 0.34 + rng.randf() * 0.06, -1.75 - (i / 9) * 0.32, 4.99)), Vector3(0.24, 0.17, 0.005), ["photo", "map", "paper", "label_red", "label_green"][i % 5], [])
	WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.89, -2.2, 2.6)), 1.9, 1.2, "wood_dark", "map")
	Smooth.lathe(k, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(-2.89, -2.15, -2.6)), [[0.24, 0.0], [0.24, 0.03], [0.20, 0.035], [0.20, 0.03], [0.10, 0.03], [0.10, 0.035], [0.02, 0.035], [0.0, 0.04]], "label_red", 22)
	for y: float in [-2.35, -1.95]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(0.80, y, -4.2)), Vector3(0.20, 0.025, 1.3), "wood")
		for i in 11:
			Smooth.lathe(k, Transform3D(Basis(), Vector3(0.80, y + 0.013, -4.78 + i * 0.115)), [[0.0, 0.0], [0.037, 0.0], [0.038, 0.105], [0.034, 0.108], [0.0, 0.104]], ["steel", "label_red", "label_green", "brass"][rng.randi() % 4], 9)
	var last := Vector3(-2.75, C - 0.30, -4.85)
	for i in range(1, 22):
		var t := i / 21.0
		var p := Vector3(lerpf(-2.75, 0.7, t), C - 0.30 - 0.18 * absf(sin(t * PI * 3.0)), -4.88)
		Smooth.tube(k, last, p, 0.004, "iron", 3)
		WornDress.ball(k, Transform3D(Basis(), p - Vector3(0, 0.03, 0)), 0.018, "bulb" if i % 5 else "pipe_red", 4)
		last = p
	# bunk room: lockers' worth of blankets, curtains at the bunks, lamp glow; storage: jugs, sacks; generator: gauges, cables on hooks
	for s: float in [-1.0, 1.0]:
		Smooth.sweep(k, Transform3D(Basis(), Vector3(-5.9, -3.95, s * 2.45)), PackedVector2Array([Vector2(-0.95, 0), Vector2(-0.35, 0)]), [[0.03, 0.0], [0.0, 1.2], [0.0, 2.75]], "curtain", 0.05, 0.13, 0.05)
		Smooth.tube(k, Vector3(-6.95, -1.2, s * 2.45), Vector3(-4.6, -1.2, s * 2.45), 0.012, "steel", 6)
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-6.99, -2.1, s * 1.2)), 0.6, 0.8, "wood_dark", "photo")
	for i in 11:
		Smooth.lathe(k, Transform3D(Basis(), Vector3(2.0 + i * 0.28, F, 4.80 - 0.04 * (i % 2))), [[0.0, 0.0], [0.11, 0.0], [0.125, 0.03], [0.125, 0.24], [0.05, 0.33], [0.035, 0.36], [0.035, 0.39], [0.0, 0.39]], "jug", 10)
	for i in 5:
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.2 * i), Vector3(1.55, F + 0.10 + (i / 3) * 0.18, 1.35 + (i % 3) * 0.42)), Vector3(0.5, 0.19, 0.38), 0.07, "sack")
	k._draw_box(Transform3D(Basis(), Vector3(4.0, -2.2, -4.985)), Vector3(1.5, 0.9, 0.03), "bunker_steel", [])
	for i in 6:
		var g := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(3.5 + (i % 3) * 0.5, -2.0 - (i / 3) * 0.42, -4.97))
		Smooth.lathe(k, g, [[0.13, 0.0], [0.13, 0.03], [0.115, 0.032], [0.115, 0.02], [0.0, 0.02]], "steel", 18)
		k.disc(g * Vector3(0, 0.022, 0), 0.112, "plate", 18, Vector3.BACK)
		k._draw_box(Transform3D(Basis(Vector3.BACK, sin(i * 5.0) * 2.0), g * Vector3(0, 0.026, 0)), Vector3(0.012, 0.16, 0.003), "pipe_red", [])
	for i in 3:
		for j in 5:
			Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.03 * j), Vector3(2.0 + i * 0.5, -2.2, -1.17 - j * 0.02)), [[0.17, -0.01], [0.19, 0.0], [0.17, 0.01], [0.15, 0.0], [0.17, -0.01]], ["iron", "pipe_red", "iron"][i], 14)
	k.disc(Vector3(4.4, F + 0.004, -2.6), 0.55, "oil", 18)
	WornFurniture.papers(k, Vector3(-0.8, F, -3.6), 0.8, 9, "paper", 50)
	WornTrim.indoor(k, d.indoor_bunker)
	for l: Array in d.lamps_bunker:
		WornTrim.lamp(k, Vector3(l[0], l[1], l[2]), Color(l[3], l[4], l[5]), l[6], l[7])
