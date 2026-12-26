# HouseRooms - D-218: the inside of Bonk's parents' house, five years without the parents: papered walls, skirting, doors, a kitchen with cupboards, the sofa nest in front of a
# dead television, the wall of the plan, stores under the windows, a bath full of rainwater jugs, the garage with its pegboard and the car that nearly made it.
# Looks only (no collision). Rooms and openings = bonk_house.tscn. Depends on: LandmarkKit, WornTrim, WornFurniture, WornDress, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const F := 0.06
const C := 2.80
# doorways: [x, z, half width, head, wall along x?, thickness, leaf?]
const DOORS := [[0.325, -2.65, 1.75, 2.4, false, 0.12, ""], [3.425, -4.9, 0.7, 2.2, true, 0.12, "half_glass"], [-2.925, 0.1, 0.75, 2.4, true, 0.12, ""], [-3.675, 2.3, 0.7, 2.2, false, 0.12, "panel"],
	[-2.175, 2.1, 0.7, 2.2, false, 0.12, "panel"], [-2.175, 5.4, 0.7, 2.2, false, 0.12, "panel"], [-2.175, 8.5, 0.7, 2.2, false, 0.12, "panel"], [3.325, 5.4, 0.7, 2.2, false, 0.12, "steel"]]


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 810
	for q: Array in DOORS:
		WornDress.openings.append([Vector2(q[0], q[1]), Vector2(1, 0) if q[4] else Vector2(0, 1), q[2], q[3], 0.0])
		var xf := Transform3D(Basis() if q[4] else Basis(Vector3.UP, PI * 0.5), Vector3(q[0], F, q[1]))
		WornTrim.door_frame(k, xf, float(q[2]) * 2.0, float(q[3]) - F, q[5], "trim", 0.085)
		if str(q[6]) != "":
			WornTrim.door_leaf(k, xf * Transform3D(Basis(), Vector3(-float(q[2]) + 0.02, 0, float(q[5]) * 0.5 + 0.045)), float(q[2]) * 2.0 - 0.05, 2.1, -168.0, "door_cream" if q[6] != "steel" else "door_grey", "brass", str(q[6]))
	for w: Array in preload("res://tools/landmarks/bonk_home/house_outside.gd").WINDOWS:
		WornDress.openings.append([Vector2(w[0], w[1]), Vector2(1, 0) if w[3] else Vector2(0, 1), float(w[2]) * 0.5, 2.05, 0.95])
	for q: Array in [[6.125, -2.0], [-10.475, -5.7]]:
		WornDress.openings.append([Vector2(q[0], q[1]), Vector2(0, 1), 0.7, 2.2, 0.0])
	for r: Dictionary in d.rooms:
		WornDress.finish_room(k, r.rect, F, C, r, r.insets)
	_kitchen(k, rng)
	_living(k, rng)
	_bedrooms(k, rng)
	_bath(k, rng)
	_garage(k, rng)
	WornTrim.indoor(k, d.indoor_house)
	for l: Array in d.lamps:
		WornTrim.lamp(k, Vector3(l[0], l[1], l[2]), Color(l[3], l[4], l[5]), l[6], l[7])


static func _kitchen(k: LandmarkKit, rng: RandomNumberGenerator) -> void:
	# base units under a worktop on the west wall, sink and tap, wall cupboards, tiles between
	var w := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-10.05, F, -3.15))
	WornFurniture.cabinet(k, w, Vector3(3.1, 0.88, 0.62), 5, 1, "cupboard", "brass", false)
	Smooth.soft_box(k, w * Transform3D(Basis(), Vector3(0, 0.90, 0.02)), Vector3(3.14, 0.045, 0.68), 0.018, "worktop")
	k.block(Vector3(-10.37, 0.98, -4.7), Vector3(-10.355, 1.5, -3.0), "splash", false)
	WornTrim.bx(k, w * Transform3D(Basis(), Vector3(-1.0, 0.925, 0.02)), Vector3(0.62, 0.02, 0.44), "steel")
	WornTrim.bx(k, w * Transform3D(Basis(), Vector3(-1.0, 0.934, 0.02)), Vector3(0.50, 0.01, 0.32), "iron")
	Smooth.tube(k, w * Vector3(-1.0, 0.93, -0.22), w * Vector3(-1.0, 1.22, -0.22), 0.014, "steel", 7)
	Smooth.tube(k, w * Vector3(-1.0, 1.22, -0.22), w * Vector3(-1.0, 1.17, 0.02), 0.012, "steel", 7)
	for i in 3:
		var c := w * Transform3D(Basis(), Vector3(0.35 + i * 0.52, 1.42, -0.14))
		WornFurniture.cabinet(k, c, Vector3(0.51, 0.78, 0.34), 1, 1, "cupboard", "brass", false)
	# island: panelled, thick top, stools, supper in progress
	WornFurniture.counter(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-6.575, F, -1.7)), 2.6, 0.92, 1.36, "cupboard", "cupboard", "worktop", 0.86, false)
	for i in 3:
		WornFurniture.stool(k, Transform3D(Basis(), Vector3(-5.55, F, -2.55 + i * 0.85)), "seat_red", "steel", 0.66, false)
	for i in 14:
		var p := Vector3(rng.randf_range(-7.1, -6.05), F + 0.93, rng.randf_range(-2.85, -0.55))
		match i % 4:
			0, 1: Smooth.lathe(k, Transform3D(Basis(Vector3.UP, rng.randf()), p), [[0.0, 0.0], [0.037, 0.0], [0.038, 0.004], [0.038, 0.105], [0.034, 0.108], [0.0, 0.104]], ["steel", "label_red", "label_green"][rng.randi() % 3], 10)
			2: Smooth.lathe(k, Transform3D(Basis(), p), [[0.0, 0.0], [0.05, 0.0], [0.10, 0.026], [0.104, 0.03]], "plate", 14)
			3: WornFurniture.bottle(k, Transform3D(Basis(), p), 0.26, "glass_amber")
	# water jugs and tins stored under the north window
	for i in 9:
		Smooth.lathe(k, Transform3D(Basis(), Vector3(-7.9 + i * 0.29, F, -9.55 + 0.05 * sin(i * 2.0))), [[0.0, 0.0], [0.11, 0.0], [0.125, 0.03], [0.125, 0.24], [0.05, 0.33], [0.035, 0.36], [0.035, 0.39], [0.0, 0.39]], "jug", 10)
	WornTrim.pendant(k, Transform3D(Basis(), Vector3(-6.575, C, -1.7)), 0.95, 0.24, "enamel", "bulb")
	WornTrim.pendant(k, Transform3D(Basis(), Vector3(-7.3, C, -7.9)), 1.0, 0.28, "enamel", "bulb")
	for i in 4:
		var a := PI * 0.5 * i + 0.3
		WornFurniture.chair(k, Transform3D(Basis(Vector3.UP, a + PI), Vector3(-7.275 + sin(a) * 1.12, F, -7.9 + cos(a) * 1.12)), "wood", "wood_dark", "slat", false)
	# the plan: a map of Kearney on the north wall, string and notes
	WornFurniture.frame(k, Transform3D(Basis(), Vector3(-3.6, 1.62, -9.76)), 2.2, 1.35, "wood_dark", "map")
	for i in 14:
		k._draw_box(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), Vector3(-3.6 + rng.randf_range(-1.35, 1.35), 1.62 + rng.randf_range(-0.72, 0.8), -9.725)), Vector3(0.14, 0.18, 0.004), "paper", [])
	for i in 7:
		Smooth.tube(k, Vector3(-3.6 + rng.randf_range(-1, 1), 1.62 + rng.randf_range(-0.6, 0.6), -9.72), Vector3(-3.3, 1.75, -9.72), 0.004, "label_red", 4)


static func _living(k: LandmarkKit, rng: RandomNumberGenerator) -> void:
	WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.72, F, -7.5)), 3.0, "sofa", "wood_dark", 0.8)
	Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.2), Vector3(-2.65, 0.62, -8.4)), Vector3(0.7, 0.10, 0.9), 0.045, "quilt")
	Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-2.7, 0.66, -6.4)), Vector3(0.42, 0.16, 0.42), 0.07, "seat_red")
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.04), Vector3(-1.2, F + 0.008, -7.4)), Vector3(2.0, 0.014, 3.0), "rug", [])
	WornFurniture.table(k, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.08), Vector3(-1.45, F, -7.5)), Vector3(1.15, 0.38, 0.55), "wood", "wood_dark", "square", false, false)
	for i in 6:
		WornFurniture.bottle(k, Transform3D(Basis(), Vector3(-1.5 + 0.08 * sin(i * 2.0), F + 0.38, -7.95 + i * 0.17)), 0.24, ["glass_amber", "glass_green"][i % 2])
	WornFurniture.books(k, Transform3D(Basis(Vector3.UP, 1.4), Vector3(-1.35, F + 0.38, -7.2)), 4, 0.22, ["label_red", "label_green", "wood_dark"], rng)
	# low board under the television with games and cables
	WornFurniture.cabinet(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.02, F, -7.5)), Vector3(1.9, 0.5, 0.42), 4, 1, "wood", "brass", false)
	for i in 4:
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.255, 1.75 + 0.12 * (i % 2), -9.2 + (i if i < 2 else i + 2.2) * 0.62)), 0.42, 0.54, "wood_dark", ["photo", "map", "photo", "paper"][i])
	# lights on a wire, blankets over the window
	var last := Vector3(-10.2, 2.62, -9.6)
	for i in range(1, 27):
		var t := i / 26.0
		var p := Vector3(lerpf(-10.2, 0.1, t), 2.62 - 0.16 * absf(sin(t * PI * 4.0)), -9.62)
		Smooth.tube(k, last, p, 0.004, "iron", 3)
		WornDress.ball(k, Transform3D(Basis(), p - Vector3(0, 0.035, 0)), 0.02, "bulb" if i % 6 else "iron", 4)
		last = p
	Smooth.sweep(k, Transform3D(Basis(), Vector3(-6.675, 0.78, -9.72)), PackedVector2Array([Vector2(-1.15, 0), Vector2(-0.35, 0)]), [[0.03, 0.0], [0.0, 0.7], [0.0, 1.5]], "curtain", 0.05, 0.14, 0.05)
	Smooth.sweep(k, Transform3D(Basis(), Vector3(-6.675, 0.78, -9.72)), PackedVector2Array([Vector2(0.55, 0), Vector2(1.15, 0)]), [[0.03, 0.0], [0.0, 0.7], [0.0, 1.5]], "curtain", 0.05, 0.14, 0.05)
	Smooth.tube(k, Vector3(-7.95, 2.30, -9.70), Vector3(-5.40, 2.30, -9.70), 0.014, "brass", 6)
	# entry: coats, boots, umbrella stand; office: shelves and papers
	WornTrim.bx(k, Transform3D(Basis(), Vector3(2.2, 1.65, 0.02)), Vector3(1.6, 0.10, 0.025), "wood_dark")
	for i in 6:
		Smooth.soft_box(k, Transform3D(Basis(Vector3.BACK, 0.05 * sin(i * 3.0)), Vector3(1.55 + i * 0.26, 1.28, -0.06)), Vector3(0.30, 0.78, 0.13), 0.06, ["quilt", "sofa", "seat_red", "curtain", "label_green", "sofa"][i])
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(1.5 + i * 0.25, F + 0.06, -0.18)), Vector3(0.11, 0.12, 0.29), 0.04, "iron")
	WornFurniture.shelves(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.56, F, -7.6)), Vector3(2.2, 2.1, 0.30), 6, "wood", "wood", {"books": ["label_red", "label_green", "wood_dark", "paper", "quilt"]}, 0.8, 8, false)
	WornFurniture.papers(k, Vector3(3.2, F, -7.4), 1.5, 24, "paper", 12)
	WornFurniture.papers(k, Vector3(-4.8, F, -4.2), 1.8, 10, "paper", 13)
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.02), Vector3(4.2, F + 0.008, -2.1)), Vector3(3.0, 0.014, 1.2), "rug", [])


static func _bedrooms(k: LandmarkKit, rng: RandomNumberGenerator) -> void:
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.05), Vector3(-6.9, F + 0.014, 5.4)), Vector3(2.4, 0.014, 3.2), "rug", [])
	for i in 3:
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-10.35, 1.8, 5.05 + i * 0.55)), 0.42, 0.5, "wood_dark", ["photo", "paper", "photo"][i])
	for z: float in [3.6, 7.6]:
		for e: float in [-1.0, 1.0]:
			Smooth.sweep(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-10.30, 0.70, z)), PackedVector2Array([Vector2(e * 0.85 - 0.22, 0), Vector2(e * 0.85 + 0.22, 0)]), [[0.03, 0.0], [0.0, 0.7], [0.0, 1.55]], "curtain", 0.05, 0.13, 0.05)
		Smooth.tube(k, Vector3(-10.27, 2.27, z - 1.25), Vector3(-10.27, 2.27, z + 1.25), 0.012, "brass", 6)
	for i in 5:   # posters, pennant and a glow-in-the-dark sky in Bonk's old room
		k._draw_box(Transform3D(Basis(Vector3.BACK, 0.04 * sin(i * 4.0)), Vector3(-1.75 + i * 0.95, 1.65 + 0.1 * (i % 2), 6.678)), Vector3(0.62, 0.86, 0.006), ["map", "photo", "label_red", "paper", "label_green"][i], [])
	for i in 24:
		k.disc(Vector3(rng.randf_range(-1.8, 3.0), C - 0.018, rng.randf_range(6.9, 9.6)), rng.randf_range(0.015, 0.035), "glow_star", 5, Vector3.DOWN)
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.1), Vector3(-0.6, F + 0.014, 8.0)), Vector3(1.7, 0.014, 1.3), "rug", [])
	WornFurniture.papers(k, Vector3(-6.0, F, 8.0), 1.4, 9, "paper", 16)
	for i in 5:
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(-5.2 + 0.3 * sin(i * 2.0), F + 0.05, 1.0 + 0.25 * i)), Vector3(0.45, 0.09, 0.36), 0.04, ["quilt", "sofa", "curtain", "seat_red", "plate"][i])


static func _bath(k: LandmarkKit, rng: RandomNumberGenerator) -> void:
	# corner tub with a rolled rim, plank and jugs across it; vanity with basin and mirror
	var t := Vector3(-1.125, F, 1.15)
	for q: Array in [[0.0, -0.78, 1.68, 0.12], [0.0, 0.78, 1.68, 0.12]]:
		Smooth.soft_box(k, Transform3D(Basis(), t + Vector3(q[0], 0.28, q[1])), Vector3(q[2], 0.56, q[3]), 0.05, "enamel")
	for e: float in [-0.78, 0.78]:
		Smooth.soft_box(k, Transform3D(Basis(), t + Vector3(e, 0.28, 0)), Vector3(0.12, 0.56, 1.68), 0.05, "enamel")
	k.block(t + Vector3(-0.75, 0.06, -0.75), t + Vector3(0.75, 0.10, 0.75), "enamel", false)
	k.block(t + Vector3(-0.74, 0.33, -0.74), t + Vector3(0.74, 0.335, 0.74), "water", false)
	WornTrim.bx(k, Transform3D(Basis(Vector3.UP, 0.06), t + Vector3(0.1, 0.58, 0.1)), Vector3(1.75, 0.03, 0.26), "wood")
	for i in 4:
		Smooth.lathe(k, Transform3D(Basis(), t + Vector3(-0.45 + i * 0.3, 0.595, 0.12)), [[0.0, 0.0], [0.10, 0.0], [0.115, 0.03], [0.115, 0.22], [0.045, 0.30], [0.032, 0.36], [0.0, 0.36]], "jug", 10)
	var v := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(2.72, F, 1.05))
	WornFurniture.cabinet(k, v, Vector3(1.5, 0.80, 0.62), 3, 1, "cupboard", "brass", false)
	Smooth.soft_box(k, v * Transform3D(Basis(), Vector3(0, 0.82, 0.02)), Vector3(1.54, 0.05, 0.68), 0.02, "enamel")
	Smooth.lathe(k, v * Transform3D(Basis(), Vector3(0, 0.845, 0.03)), [[0.24, 0.0], [0.25, 0.012], [0.22, 0.012], [0.15, -0.012], [0.0, -0.014]], "enamel", 18)
	WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(3.245, 1.62, 1.05)), 1.3, 0.95, "wood_dark", "mirror")
	for i in 6:
		WornDress.ball(k, Transform3D(Basis(), Vector3(3.21, 2.16, 0.55 + i * 0.2)), 0.035, "bulb" if i != 3 else "plate", 5)
	for q: Array in [[1.25, 0.42]]:   # toilet
		var c := Transform3D(Basis(), Vector3(q[0], F, q[1] + 0.05))
		Smooth.lathe(k, c * Transform3D(Basis.from_scale(Vector3(0.8, 1, 1.15)), Vector3(0, 0, 0.18)), [[0.13, 0.0], [0.11, 0.12], [0.16, 0.26], [0.23, 0.38], [0.24, 0.41], [0.18, 0.41], [0.10, 0.28], [0.0, 0.26]], "enamel", 18)
		Smooth.soft_box(k, c * Transform3D(Basis(), Vector3(0, 0.58, -0.10)), Vector3(0.44, 0.38, 0.18), 0.03, "enamel")
	WornFurniture.papers(k, Vector3(0.6, F, 2.8), 0.6, 5, "paper", 18)


static func _garage(k: LandmarkKit, rng: RandomNumberGenerator) -> void:
	_car(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(7.325, 0.03, 2.55)))
	# workbench with vice, pegboard, tools, jars
	var b := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.12, 0.03, 8.65))
	WornFurniture.table(k, b, Vector3(2.1, 0.92, 0.76), "wood", "wood_dark", "square", false, false)
	WornTrim.bx(k, b * Transform3D(Basis(), Vector3(0, 0.25, 0)), Vector3(1.9, 0.03, 0.62), "wood_dark")
	k._draw_box(b * Transform3D(Basis(), Vector3(0, 1.62, -0.70)), Vector3(2.1, 1.05, 0.02), "pegboard", [])
	for i in 13:
		var x := -0.92 + i * 0.153
		var h := 0.18 + 0.16 * absf(sin(i * 2.3))
		var p := b * Transform3D(Basis(Vector3.BACK, 0.06 * sin(i * 5.0)), Vector3(x, 1.95 - h * 0.5 - 0.35 * (i % 2), -0.67))
		k._draw_box(p, Vector3(0.022, h, 0.018), "steel", [])
		k._draw_box(p * Transform3D(Basis(), Vector3(0, h * 0.5 - 0.02, 0)), Vector3([0.09, 0.05, 0.12][i % 3], 0.035, 0.025), ["steel", "label_red", "wood"][i % 3], [])
	for i in 7:
		Smooth.lathe(k, b * Transform3D(Basis(), Vector3(-0.85 + i * 0.13, 0.92, -0.25)), [[0.0, 0.0], [0.045, 0.0], [0.045, 0.10], [0.04, 0.115], [0.0, 0.115]], ["jug", "label_red", "glass_amber"][i % 3], 9)
	WornTrim.bx(k, b * Transform3D(Basis(), Vector3(0.75, 1.0, 0.25)), Vector3(0.14, 0.15, 0.26), "iron")
	Smooth.tube(k, b * Vector3(0.62, 0.98, 0.42), b * Vector3(0.88, 0.98, 0.42), 0.009, "steel", 6)
	# tyres, bikes hang from the ceiling, oil marks, door rails and opener
	for i in 4:
		Smooth.lathe(k, Transform3D(Basis(Vector3.UP, i), Vector3(9.75, 0.03 + i * 0.20, 6.75)), [[0.19, 0.02], [0.28, 0.0], [0.33, 0.04], [0.33, 0.15], [0.28, 0.19], [0.19, 0.17]], "tyre", 14)
	for g: float in [1.0, 6.0, 7.2, 9.4]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(8.6, 2.52, g)), Vector3(3.6, 0.05, 0.05), "steel")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(7.0, 2.66, 3.5)), Vector3(0.5, 0.2, 0.3), "enamel")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(8.7, 2.66, 3.5)), Vector3(3.4, 0.05, 0.05), "steel")
	for i in 5:
		k.disc(Vector3(6.2 + rng.randf() * 2.6, 0.033 + i * 0.001, 1.8 + rng.randf() * 6.5), rng.randf_range(0.15, 0.4), "oil", 14)
	WornTrim.tube_light(k, Transform3D(Basis(), Vector3(6.9, 2.72, 5.6)), 1.24, "enamel", "bulb", 0.05)
	WornFurniture.carton(k, Transform3D(Basis(Vector3.UP, 0.2), Vector3(3.75, 0.03, 3.6)), Vector3(0.5, 0.4, 0.4), "cardboard")
	WornFurniture.carton(k, Transform3D(Basis(Vector3.UP, -0.1), Vector3(3.75, 0.44, 3.6)), Vector3(0.42, 0.3, 0.36), "cardboard", true)


# A family saloon, bonnet up, front = +z: rounded lower body, cabin with glass, wheels (one flat), lamps, bumpers.
static func _car(k: LandmarkKit, xf: Transform3D) -> void:
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.58, 0)), Vector3(1.80, 0.60, 4.50), 0.16, "car")
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 1.10, -0.35)), Vector3(1.52, 0.58, 2.20), 0.24, "car")
	WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.72), Vector3(0, 1.12, 0.72)), Vector3(1.34, 0.56, 0.03), "pane")
	WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.78), Vector3(0, 1.12, -1.42)), Vector3(1.34, 0.50, 0.03), "pane")
	for s: float in [-1.0, 1.0]:
		for q: Array in [[0.18, 0.86], [-0.82, 0.88]]:
			WornTrim.bx(k, xf * Transform3D(Basis(Vector3.BACK, s * 0.10), Vector3(s * 0.765, 1.13, q[0])), Vector3(0.02, 0.36, q[1]), "pane")
		WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.905, 0.62, 0)), Vector3(0.025, 0.05, 3.9), "steel")
		for z: float in [0.55, -0.40]:
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.905, 0.80, z)), Vector3(0.03, 0.03, 0.16), "steel")
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.902, 0.62, z + 0.32)), Vector3(0.006, 0.54, 0.008), "iron")
		for z: float in [-1.42, 1.42]:
			var flat := 0.06 if s < 0.0 and z > 0.0 else 0.0
			var c := xf * Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * 0.70, 0.31 - flat, z))
			Smooth.lathe(k, c, [[0.18, 0.0], [0.30, 0.0], [0.315, 0.03], [0.315, 0.18], [0.295, 0.21], [0.19, 0.215]], "tyre", 20)
			Smooth.lathe(k, c, [[0.19, 0.19], [0.17, 0.21], [0.09, 0.20], [0.06, 0.22], [0.0, 0.22]], "steel", 16)
		WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.62, 0.68, 2.235)), Vector3(0.36, 0.15, 0.04), "plate")
		WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.66, 0.70, -2.235)), Vector3(0.34, 0.14, 0.04), "label_red")
		Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(s * 0.98, 0.98, 0.72)), Vector3(0.16, 0.12, 0.09), 0.04, "car")
	for i in 5:
		WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.61 + i * 0.035, 2.25)), Vector3(0.82, 0.014, 0.03), "steel")
	for z: float in [-2.24, 2.26]:
		Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.42, z)), Vector3(1.78, 0.17, 0.16), 0.06, "steel")
	WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.80, 1.55)), Vector3(1.4, 0.16, 1.0), "iron")
	WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 1.28, 1.32)), Vector3(1.55, 0.035, 1.25), "car")
	Smooth.tube(k, xf * Vector3(0.5, 0.86, 1.9), xf * Vector3(0.55, 1.35, 1.5), 0.008, "steel", 4)
