# PirateShip - D-219: the ship of Charlie's Splashground & Playground (Yanney Park): a play ship of brown posts and green panels on faded blue rubber: hull boards,
# three decks to walk on (ramp at the stern), mast with a crow's nest and a torn grey sail, bowsprit with a rope net, two slides, a wheel, a cannon.
# Local frame of the ship: bow at +x. Depends on: LandmarkKit, park_shapes.gd, SignMaker.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")


static func build(k: LandmarkKit, d: Dictionary, at: Vector3, rng: RandomNumberGenerator, clear: Array) -> void:
	var yaw := deg_to_rad(float(d.yaw_deg))
	var keep := k.frame
	at.y += 0.06
	k.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	# rubber oval and the wood chip half beside it
	var solid := PackedVector3Array()
	var rx := float(d.oval[0])
	var rz := float(d.oval[1])
	for band: Array in [[0.0, 0.55, "rubber_pale"], [0.55, 0.62, "rubber_blue"], [0.62, 0.8, "rubber_blue"], [0.8, 1.0, "rubber_blue"]]:
		for i in 36:
			var a0 := TAU * i / 36.0
			var a1 := TAU * (i + 1) / 36.0
			var p := func(a: float, s: float) -> Vector3: return Vector3(cos(a) * rx * s, 0, sin(a) * rz * s)
			var q := [p.call(a0, band[0]), p.call(a0, band[1]), p.call(a1, band[1]), p.call(a1, band[0])]
			k.quad(q[1], q[0], q[3], q[2], band[2]) if float(band[0]) > 0.0 else k.tri(q[1], q[0], q[2], band[2])
			solid.append_array([q[1], q[0], q[3], q[1], q[3], q[2]])
			if float(band[1]) >= 1.0:
				var e0 := Vector3(cos(a0) * (rx + 0.5), -0.12, sin(a0) * (rz + 0.5))
				var e1 := Vector3(cos(a1) * (rx + 0.5), -0.12, sin(a1) * (rz + 0.5))
				k.quad(e0, q[1], q[2], e1, "path_edge")
				k.quad(e1, q[2], q[1], e0, "path_edge")
				solid.append_array([e0, q[1], q[2], e0, q[2], e1])
				var w0 := k.frame * e0
				var w1 := k.frame * e1
				clear.append([at.x, at.z, w0.x, w0.z, w1.x, w1.z])
	k.trimesh(solid)
	var hw := 1.9
	var posts := [-6.4, -4.2, -2.0, 0.4, 2.8, 5.0]
	var decks := [[-6.4, -2.0, 1.55], [-2.0, 2.8, 0.95], [2.8, 5.0, 1.35]]
	for q: Array in decks:
		var n := roundi((float(q[1]) - float(q[0])) / 0.2)
		for i in n:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(lerpf(q[0], q[1], (i + 0.5) / n), float(q[2]) - 0.03, 0)), Vector3(0.185, 0.06, hw * 2.0), "ship_wood")
		k.block(Vector3(q[0], float(q[2]) - 0.15, -hw), Vector3(q[1], q[2], hw), "")
	k.ramp(Vector3(-1.95 + 1.5, 0.95, 0.9), Vector3(-1.95, 1.55, 0.9), 1.5, 0.08, "ship_wood")
	k.ramp(Vector3(2.85 - 1.2, 0.95, -0.8), Vector3(2.85, 1.35, -0.8), 1.5, 0.08, "ship_wood")
	k.ramp(Vector3(-6.4 - 3.9, 0.0, 0), Vector3(-6.4, 1.55, 0), 1.5, 0.08, "ship_wood")  # stern gangway
	for s: float in [-0.75, 0.75]:
		S.pickets(k, [Vector3(-10.0, 0.1, s), Vector3(-6.45, 1.55, s)], 0.85, "park_green", 0.16)
	var deck_at := func(x: float) -> float: return 1.55 if x < -2.0 else (0.95 if x < 2.8 else 1.35)
	for x: float in posts:
		for s: float in [-1.0, 1.0]:
			var tall := 3.4 if x in [-6.4, -2.0] else 2.4
			S.Smooth.lathe(k, Transform3D(Basis(), Vector3(x, 0, s * hw)), [[0.075, 0.0], [0.075, tall], [0.1, tall + 0.03], [0.0, tall + 0.13]], "ship_post", 10)
			S.Smooth.solid(k, Transform3D(Basis(), Vector3(x, tall * 0.5, s * hw)), Vector3(0.15, tall, 0.15))
	for s: float in [-1.0, 1.0]:  # hull boards bulging out, bulwark panels in green
		for i in posts.size() - 1:
			var a := float(posts[i])
			var b := float(posts[i + 1])
			var y := float(deck_at.call((a + b) * 0.5))
			for j in 5:
				var hh := 0.22 + j * 0.2
				if hh > y - 0.05 or (rng.randf() < 0.08):
					continue
				var o := 0.34 * sin((j + 1) / 6.0 * PI)
				S.bar(k, Vector3(a, hh, s * (hw + o)), Vector3(b, hh, s * (hw + o)), 0.05, "ship_wood", 0.185)
			var open := (i == 1 and s > 0.0) or (i == 3 and s < 0.0)  # slides
			if not open:
				k.box(Vector3((a + b) * 0.5, y + 0.45, s * hw), Vector3(b - a - 0.16, 0.78, 0.06), "park_green_panel")
				for hole in 3:  # portholes
					S.Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lerpf(a, b, (hole + 1) / 4.0), y + 0.48, s * hw - 0.04)), [[0.0, 0.0], [0.13, 0.0], [0.15, 0.04], [0.13, 0.08], [0.0, 0.08]], "paint_dark", 12)
	for s: float in [-1.0, 1.0]:  # bow
		for j in 6:
			S.bar(k, Vector3(5.0, 0.25 + j * 0.26, s * hw), Vector3(7.6 + j * 0.08, 0.5 + j * 0.27, 0), 0.05, "ship_wood", 0.24)
		k.trimesh(PackedVector3Array([Vector3(5, 0, s * hw), Vector3(7.8, 0.3, 0), Vector3(7.8, 2.2, 0), Vector3(5, 0, s * hw), Vector3(7.8, 2.2, 0), Vector3(5, 2.0, s * hw)]))
	S.Smooth.tube(k, Vector3(5.2, 1.75, 0), Vector3(10.4, 3.0, 0), 0.1, "ship_post", 10)
	for i in 7:  # net under the bowsprit
		var t := i / 6.0
		S.bar(k, Vector3(7.6, 0.5 + t * 1.5, 0), Vector3(10.2 - t * 0.6, 2.9, 0).lerp(Vector3(7.7, 2.0, 0), 1.0 - t), 0.018, "rope")
	S.Smooth.tube(k, Vector3(0.4, 0, 0), Vector3(0.4, 8.4, 0), 0.12, "ship_post", 12)
	S.Smooth.solid(k, Transform3D(Basis(), Vector3(0.4, 4.2, 0)), Vector3(0.24, 8.4, 0.24))
	S.Smooth.lathe(k, Transform3D(Basis(), Vector3(0.4, 5.9, 0)), [[0.2, 0.0], [0.6, 0.1], [0.66, 0.75], [0.7, 0.78], [0.62, 0.74], [0.56, 0.14], [0.0, 0.1]], "park_green_panel", 14)
	for y: float in [3.0, 5.3, 7.9]:
		var hl := 1.9 if y < 7.0 else 1.2
		S.Smooth.tube(k, Vector3(0.4, y, -hl), Vector3(0.4, y + 0.02, hl), 0.05, "ship_post", 8)
	for s: Array in [[3.05, 5.25, 1.8], [6.75, 7.85, 1.15]]:  # sails: strips, some torn off short
		var m := 9
		for i in m:
			var z0 := lerpf(-float(s[2]), s[2], float(i) / m)
			var z1 := lerpf(-float(s[2]), s[2], float(i + 1) / m)
			var foot := float(s[0]) + (rng.randf_range(0.3, 1.3) if rng.randf() < 0.45 else 0.0)
			var prev := []
			for j in 7:
				var t := j / 6.0
				var y := lerpf(s[1], foot, t)
				var belly := 0.5 * sin(PI * (float(s[1]) - y) / (float(s[1]) - float(s[0])))
				var row := [Vector3(0.45 + belly * (1.0 - pow(absf(z0) / float(s[2]), 2.0) * 0.6), y, z0), Vector3(0.45 + belly * (1.0 - pow(absf(z1) / float(s[2]), 2.0) * 0.6), y, z1)]
				if j > 0:
					var n := (row[0] - prev[0] as Vector3).cross(prev[1] - prev[0]).normalized()
					S.Smooth.quad(k, [prev[0], prev[1], row[1], row[0]], [n, n, n, n], "sail")
					S.Smooth.quad(k, [prev[0], prev[1], row[1], row[0]], [-n, -n, -n, -n], "sail")
				prev = row
	for s: float in [-1.0, 1.0]:  # shrouds
		for i in 3:
			S.bar(k, Vector3(-0.6 + i * 1.0, 1.9, s * hw), Vector3(0.4, 5.8, 0), 0.02, "rope")
		for i in 6:
			var t := (i + 1) / 7.5
			S.bar(k, Vector3(-0.6, 1.9, s * hw).lerp(Vector3(0.4, 5.8, 0), t), Vector3(1.4, 1.9, s * hw).lerp(Vector3(0.4, 5.8, 0), t), 0.015, "rope")
	_slide(k, Transform3D(Basis(Vector3.UP, 0.0), Vector3(-3.1, 1.55, hw)), 1.55, "slide_tan")
	_slide(k, Transform3D(Basis(Vector3.UP, PI), Vector3(1.6, 0.95, -hw)), 0.95, "slide_tan")
	# wheel and cannon
	var w := Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.0), Vector3(-5.3, 2.55, 0))
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		S.bar(k, Vector3(-5.3, 2.55, 0), Vector3(-5.3, 2.55 + sin(a) * 0.5, cos(a) * 0.5), 0.03, "ship_post")
		S.Smooth.tube(k, Vector3(-5.3, 2.55 + sin(a) * 0.38, cos(a) * 0.38), Vector3(-5.3, 2.55 + sin(b) * 0.38, cos(b) * 0.38), 0.03, "ship_post", 6)
	S.bx(k, Vector3(-5.42, 2.0, 0), Vector3(0.14, 0.95, 0.2), "ship_post")
	S.Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.1), Vector3(3.9, 1.75, 0.5)), [[0.0, -0.1], [0.13, -0.05], [0.14, 0.3], [0.1, 1.2], [0.13, 1.22], [0.12, 1.32], [0.07, 1.32], [0.06, 0.9]], "iron", 14)
	k.frame = keep
	var t := Transform3D(Basis(Vector3.UP, yaw), at) * Vector3(-10.6, 1.0, 2.6)
	SignMaker.make(k.root, {"text": "CAPTAIN'S RULES\nAges 5 - 12\nMutiny by appointment", "pos": [t.x, t.y, t.z], "yaw_deg": float(d.yaw_deg) - 90.0, "size": 16, "style": "park_plaque", "visible_m": 35.0}, "Sign_ship", "park_plaque")


static func _slide(k: LandmarkKit, xf: Transform3D, h: float, mat: String) -> void:
	var prev := []
	var pp := Vector3.ZERO
	for i in 11:
		var t := i / 10.0
		var y := -h + 0.18 + (h - 0.18) * (0.5 + 0.5 * cos(PI * minf(1.0, t * 1.08)))
		var z := t * (h * 1.9 + 0.5)
		var row := []
		for q: Array in [[-0.42, 0.32], [-0.36, 0.06], [-0.2, 0.0], [0.2, 0.0], [0.36, 0.06], [0.42, 0.32]]:
			row.append(xf * Vector3(q[0], y + q[1], z))
		if i > 0:
			for j in 5:
				var n := (row[j] - prev[j] as Vector3).cross(prev[j + 1] - prev[j]).normalized()
				S.Smooth.quad(k, [prev[j], prev[j + 1], row[j + 1], row[j]], [n, n, n, n], mat)
				S.Smooth.quad(k, [prev[j], prev[j + 1], row[j + 1], row[j]], [-n, -n, -n, -n], mat)
			k.ramp(xf * Vector3(0, y, z), pp, 0.7, 0.08, "")
		pp = xf * Vector3(0, y, z)
		prev = row
	S.bar(k, xf * Vector3(0, -h, h * 1.9), xf * Vector3(0, -h + 0.2, h * 1.9), 0.09, "ship_post")
