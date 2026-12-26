# HouseOutside - D-218: the front and sides of Bonk's parents' ranch house: framed windows (three boarded from inside), panelled garage doors, tapered porch columns on
# capped stone, corner boards, soffits, fascia, gutters with downpipes, ridge caps, gable vent, house number, porch swing, fence posts. Coordinates = bonk_house.tscn.
# Depends on: LandmarkKit, WornTrim, WornFurniture, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
# [x, z, width, wall runs along x?]; sill 0.95, head 2.05
const WINDOWS := [[-6.675, -9.9, 2.0, true], [3.025, -9.9, 1.8, true], [6.125, -7.7, 1.8, false], [6.125, -4.2, 1.6, false], [0.325, 9.9, 2.0, true], [-7.675, 9.9, 2.0, true], [-10.475, -2.0, 2.0, false], [-10.475, 3.6, 2.0, false], [-10.475, 7.6, 2.0, false]]


static func build(k: LandmarkKit) -> void:
	for i in WINDOWS.size():
		var w: Array = WINDOWS[i]
		var xf := Transform3D(Basis() if w[3] else Basis(Vector3.UP, PI * 0.5), Vector3(w[0], 0.95, w[1]))
		WornTrim.window(k, xf, w[2], 1.1, 0.2, "trim", 4, 2, "glass", [[], [2], [], [5], [0, 1], [], [], [7], []][i])
		if i in [1, 5, 8]:
			var inside := -1.0 if (w[3] and float(w[1]) > 0.0) else 1.0
			if not w[3]:
				inside = 1.0
			WornTrim.boards(k, xf * Transform3D(Basis(Vector3.UP, 0.0 if inside > 0.0 else PI), Vector3(0, 0.03, 0.13 * inside)), w[2], 1.0, 4, "wood", i + 20)
	# front door, open; its frame; storm door swung out
	WornTrim.door_frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(6.125, 0.06, -2.0)), 1.4, 2.14, 0.2, "trim", 0.11)
	WornTrim.door_leaf(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(6.0, 0.06, -2.68)), 1.30, 2.08, 96.0, "door_red", "brass", "panel")
	WornTrim.door_frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-10.475, 0.06, -5.7)), 1.4, 2.14, 0.2, "trim", 0.10)
	# garage doors: five sections with raised panels, a row of lights, hinges, handle
	for g: Array in [[3.5, 5.2, 8], [8.3, 2.4, 4]]:
		for s in 5:
			var y := 0.23 + s * 0.455
			WornTrim.bx(k, Transform3D(Basis(), Vector3(10.52, y, g[0])), Vector3(0.05, 0.445, float(g[1]) - 0.02), "garage_white")
			for i in int(g[2]):
				var z: float = float(g[0]) - float(g[1]) * 0.5 + float(g[1]) * (i + 0.5) / float(g[2])
				var pw := float(g[1]) / float(g[2]) - 0.12
				if s == 3:
					WornTrim.bx(k, Transform3D(Basis(), Vector3(10.545, y, z)), Vector3(0.02, 0.27, pw), "pane")
				else:
					for x: float in [10.55, 10.49]:
						WornTrim.bx(k, Transform3D(Basis(), Vector3(x, y, z)), Vector3(0.02, 0.29, pw), "garage_white")
						WornTrim.bx(k, Transform3D(Basis(), Vector3(x + (0.012 if x > 10.52 else -0.012), y, z)), Vector3(0.02, 0.21, pw - 0.08), "garage_white")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(10.565, 0.62, g[0])), Vector3(0.03, 0.05, 0.24), "iron")
		for e: float in [-1.0, 1.0]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(10.64, 1.15, float(g[0]) + e * (float(g[1]) * 0.5 + 0.05))), Vector3(0.05, 2.36, 0.11), "trim")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(10.645, 2.36, g[0])), Vector3(0.06, 0.13, float(g[1]) + 0.3), "trim")
	# porch: tapered columns on stone piers with caps, beam, boarded ceiling, steps of light
	for z: float in [-7.0, -1.3]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(8.475, 0.67, z)), Vector3(0.52, 1.17, 0.52), "fieldstone")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(8.475, 1.28, z)), Vector3(0.62, 0.07, 0.62), "cap_stone")
		for i in 4:
			var y0 := 1.315 + i * 0.36
			WornTrim.bx(k, Transform3D(Basis(), Vector3(8.475, y0 + 0.18, z)), Vector3(0.34 - i * 0.025, 0.362, 0.34 - i * 0.025), "trim")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(8.475, 1.36, z)), Vector3(0.42, 0.09, 0.42), "trim")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(8.475, 2.76, z)), Vector3(0.38, 0.09, 0.38), "trim")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(8.475, 2.72, -4.15)), Vector3(0.18, 0.20, 7.4), "trim")
	# corner boards, water table, soffit and gutters along both eaves
	for c: Array in [[6.24, -10.02], [-10.59, -10.02], [-10.59, 10.02], [10.64, 10.02]]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(c[0], 1.4, c[1])), Vector3(0.12, 2.8, 0.12), "trim")
	for e: Array in [[-2.175, -10.03, 16.9, 0.0], [0.05, 10.03, 21.3, 0.0], [-10.6, 0.0, 20.1, PI * 0.5]]:
		WornTrim.bx(k, Transform3D(Basis(Vector3.UP, e[3]), Vector3(e[0], 0.12, e[1])), Vector3(e[2], 0.24, 0.05), "cap_stone")
	for x: float in [-10.78, 6.42]:   # eaves run north - south, the ridge at x -2.175
		var z1 := 10.5 if x < 0.0 else -0.35
		WornTrim.bx(k, Transform3D(Basis(), Vector3(x, 2.86, (z1 - 10.5) * 0.5)), Vector3(0.52, 0.03, z1 + 10.5), "trim")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(x + signf(x) * 0.22, 2.90, (z1 - 10.5) * 0.5)), Vector3(0.03, 0.18, z1 + 10.5), "trim")
	for s: float in [-1.0, 1.0]:   # rakes of the gables
		_rake(k, Vector3(-10.98, 2.93, s * 10.54), Vector3(-2.175, 6.32, s * 10.54))
		_rake(k, Vector3(6.63, 2.93, s * 10.54), Vector3(-2.175, 6.32, s * 10.54))
		_rake(k, Vector3(10.62, 2.93, 5.0 + s * 5.3), Vector3(10.62, 5.42, 5.0))
	for i in 7:
		WornTrim.bx(k, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(10.665, 3.75 + i * 0.075, 5.0)), Vector3(0.05, 0.012, 0.62 - i * 0.02), "trim")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(10.645, 3.98, 5.0)), Vector3(0.03, 0.72, 0.80), "trim")
	for x: float in [6.35, -10.75]:
		WornTrim.pipe(k, PackedVector3Array([Vector3(x, 2.8, -10.2), Vector3(x, 2.5, -10.08), Vector3(x, 0.35, -10.08), Vector3(x + signf(x) * 0.25, 0.12, -10.3)]), 0.04, "trim", 8)
	for i in 43:   # ridge caps
		WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(-2.175, 6.335, -10.3 + i * 0.49)), Vector3(0.34, 0.03, 0.52), "shingle")
	# 810, porch lamp, mat, swing, mail, a wagon
	for i in 3:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(6.24, 1.72 - i * 0.17, -3.05)), Vector3(0.02, 0.13, [0.09, 0.03, 0.09][i]), "brass")
	Smooth.lathe(k, Transform3D(Basis(), Vector3(6.36, 1.95, -0.95)), [[0.0, -0.14], [0.07, -0.12], [0.09, 0.08], [0.11, 0.10], [0.03, 0.18], [0.0, 0.20]], "iron", 8)
	WornDress.ball(k, Transform3D(Basis(), Vector3(6.36, 1.93, -0.95)), 0.045, "bulb", 5)
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.05), Vector3(6.75, 0.09, -2.0)), Vector3(0.6, 0.02, 1.0), "mat", [])
	for q in 5:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(7.45 + q * 0.11, 0.55, -5.2)), Vector3(0.095, 0.03, 1.5), "wood")
		WornTrim.bx(k, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(7.36 - q * 0.02, 0.68 + q * 0.11, -5.2)), Vector3(0.025, 0.09, 1.5), "wood")
	for e: float in [-5.92, -4.48]:
		Smooth.tube(k, Vector3(7.42, 0.6, e), Vector3(7.65, 2.82, e), 0.008, "iron", 4)
		Smooth.tube(k, Vector3(7.95, 0.55, e), Vector3(7.65, 2.82, e), 0.008, "iron", 4)
	Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.4), Vector3(7.62, 0.66, -5.7)), Vector3(0.38, 0.16, 0.38), 0.07, "quilt")
	# fence: posts with caps, top rail
	for f: Array in [[-33.675, -13.0, 5.325, -13.0], [-33.675, -13.0, -33.675, 13.2], [-33.675, 13.2, 3.725, 13.2]]:
		var a := Vector3(f[0], 0, f[1])
		var b := Vector3(f[2], 0, f[3])
		var n := int(a.distance_to(b) / 2.4)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			WornTrim.bx(k, Transform3D(Basis(), p + Vector3(0, 0.97, 0)), Vector3(0.13, 1.94, 0.13), "vinyl")
			WornTrim.bx(k, Transform3D(Basis(), p + Vector3(0, 1.96, 0)), Vector3(0.17, 0.05, 0.17), "vinyl")
		for y: float in [0.18, 1.78]:
			WornTrim.bx(k, Transform3D(Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x)), (a + b) * 0.5 + Vector3(0, y, 0)), Vector3(a.distance_to(b), 0.14, 0.11), "vinyl")


static func _rake(k: LandmarkKit, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP).normalized()
	WornTrim.bx(k, Transform3D(Basis(side, side.cross(-d).normalized(), -d), (a + b) * 0.5), Vector3(0.05, 0.20, a.distance_to(b)), "trim")
