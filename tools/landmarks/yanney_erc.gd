# YanneyErc - builds The Environment Resource Center and the marina on Yanney Park Lake's west shore into a LandmarkKit. D-219 from photos (evening aerial) on the OSM
# footprint: a two-storey lodge of brick below and warm boards above, two tall cross gables towards the lake with timber trusses and big window walls, a wrap-round
# balcony on posts, standing seam roof, stone chimney; the lake deck, a boardwalk on piles to a T-head, a boat rack, swan and paddle boats half under water.
# Solid building (not enterable), balcony and docks walkable. Origin = building centre on the ground; `yaw` turns its long axis (local +x); the lake is at -z.
# Depends on: LandmarkKit, WornTrim, park_shapes.gd, SignMaker.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")


static func build(k: LandmarkKit, d: Dictionary, yaw: float, dock_from: Vector2, dock_to: Vector2, rng: RandomNumberGenerator) -> void:
	var hx := float(d.size[0]) * 0.5
	var hz := float(d.size[1]) * 0.5
	var h := float(d.size[2])
	var f1 := 3.1  # upper floor
	k.frame = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	k.block(Vector3(-hx, -0.5, -hz), Vector3(hx, 0.7, hz), "stone")
	k.block(Vector3(-hx + 0.06, 0.7, -hz + 0.06), Vector3(hx - 0.06, f1, hz - 0.06), "brick")
	k.block(Vector3(-hx + 0.12, f1, -hz + 0.12), Vector3(hx - 0.12, h, hz - 0.12), "lodge_board")
	k.block(Vector3(-hx, 0.68, -hz - 0.05), Vector3(hx, 0.78, hz + 0.05), "concrete", false)
	k.block(Vector3(-hx - 0.02, f1 - 0.16, -hz - 0.02), Vector3(hx + 0.02, f1 + 0.12, hz + 0.02), "timber", false)
	for x: float in [-hx, hx]:
		for z: float in [-hz, hz]:
			S.bx(k, Vector3(x * 0.997, (f1 + h) * 0.5, z * 0.993), Vector3(0.26, h - f1, 0.26), "timber")
	# windows: two rows on every side, a few boarded
	for side: Array in [[0.0, hz, hx, 7], [PI, hz, hx, 0], [PI * 0.5, hx, hz, 3], [-PI * 0.5, hx, hz, 3]]:
		var n := int(side[3])
		for i in n:
			for row: Array in [[0.95, 1.5], [f1 + 0.85, 1.4]]:
				var x := lerpf(-float(side[2]) + 1.6, float(side[2]) - 1.6, (i + 0.5) / n)
				var xf := Transform3D(Basis(Vector3.UP, float(side[0])), Vector3.ZERO) * Transform3D(Basis(), Vector3(x, float(row[0]), float(side[1]) - 0.1))
				if side[0] == 0.0 and i == 3 and row[0] < 1.0:
					continue  # the door
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, float(row[1]) * 0.5, 0.0)), Vector3(1.3, row[1], 0.12), "glass_dark")
				WornTrim.window(k, xf.translated_local(Vector3(0, 0, 0.1)), 1.4, row[1], 0.16, "timber", 2, 2, "glass", [rng.randi_range(0, 3)])
				if rng.randf() < 0.22:
					WornTrim.boards(k, xf.translated_local(Vector3(0, 0, 0.2)), 1.5, row[1], 5, "planks", rng.randi())
	var door := Transform3D(Basis(), Vector3(0, 0.12, hz + 0.0))
	WornTrim.bx(k, door * Transform3D(Basis(), Vector3(0, 1.15, 0)), Vector3(2.0, 2.3, 0.1), "door_steel")
	WornTrim.door_frame(k, door, 2.0, 2.3, 0.16, "timber")
	k.ramp(Vector3(0, 0.0, hz + 1.7), Vector3(0, 0.12, hz + 0.9), 3.0, 0.1, "concrete")
	k.block(Vector3(-1.5, -0.2, hz), Vector3(1.5, 0.12, hz + 0.95), "concrete")
	# main roof with two cross gables towards the lake
	var o := 1.0
	var rise := float(d.roof_rise_m)
	S.seam_slope(k, Vector3(hx + o, h - 0.25, -hz - o), Vector3(-hx - o, h - 0.25, -hz - o), Vector3(-hx - o, h + rise, 0), Vector3(hx + o, h + rise, 0), "roof_metal", "soffit")
	S.seam_slope(k, Vector3(-hx - o, h - 0.25, hz + o), Vector3(hx + o, h - 0.25, hz + o), Vector3(hx + o, h + rise, 0), Vector3(-hx - o, h + rise, 0), "roof_metal", "soffit")
	S.bar(k, Vector3(-hx - o, h + rise + 0.05, 0), Vector3(hx + o, h + rise + 0.05, 0), 0.4, "roof_metal", 0.06)
	k.trimesh(PackedVector3Array([Vector3(hx + o, h - 0.25, -hz - o), Vector3(-hx - o, h - 0.25, -hz - o), Vector3(-hx - o, h + rise, 0), Vector3(hx + o, h - 0.25, -hz - o), Vector3(-hx - o, h + rise, 0), Vector3(hx + o, h + rise, 0),
		Vector3(-hx - o, h - 0.25, hz + o), Vector3(hx + o, h - 0.25, hz + o), Vector3(hx + o, h + rise, 0), Vector3(-hx - o, h - 0.25, hz + o), Vector3(hx + o, h + rise, 0), Vector3(-hx - o, h + rise, 0)]))
	for s: float in [-1.0, 1.0]:  # gable ends
		var x := s * (hx - 0.12)
		var tri := [Vector3(x, h - 0.02, -hz), Vector3(x, h - 0.02, hz), Vector3(x, h + rise - 0.35, 0)]
		k.tri(tri[0], tri[1], tri[2], "lodge_board")
		k.tri(tri[1], tri[0], tri[2], "lodge_board")
		for t: float in [-1.0, 1.0]:
			S.bar(k, Vector3(s * (hx + o - 0.05), h - 0.3, t * (hz + o)), Vector3(s * (hx + o - 0.05), h + rise - 0.05, 0), 0.1, "timber", 0.32)
	for gx: float in [-hx * 0.52, hx * 0.52]:
		var gw := 3.6
		var gz := -hz - 1.6
		var gt := h + rise * 0.86
		k.block(Vector3(gx - gw + 0.3, -0.4, gz + 0.2), Vector3(gx + gw - 0.3, h, -hz + 0.3), "brick")
		S.seam_slope(k, Vector3(gx - gw - 0.5, h - 0.35, 0), Vector3(gx - gw - 0.5, h - 0.35, gz - 0.7), Vector3(gx, gt, gz - 0.7), Vector3(gx, gt, 0), "roof_metal", "soffit")
		S.seam_slope(k, Vector3(gx + gw + 0.5, h - 0.35, gz - 0.7), Vector3(gx + gw + 0.5, h - 0.35, 0), Vector3(gx, gt, 0), Vector3(gx, gt, gz - 0.7), "roof_metal", "soffit")
		k.tri(Vector3(gx + gw - 0.3, h - 0.1, gz + 0.2), Vector3(gx - gw + 0.3, h - 0.1, gz + 0.2), Vector3(gx, gt - 0.35, gz + 0.2), "lodge_board")
		for t: float in [-1.0, 1.0]:  # timber truss in front of the gable
			S.bar(k, Vector3(gx + t * (gw + 0.45), h - 0.42, gz - 0.62), Vector3(gx, gt - 0.1, gz - 0.62), 0.16, "timber", 0.3)
			S.bar(k, Vector3(gx + t * 1.5, h + 0.25, gz - 0.55), Vector3(gx, gt - 1.35, gz - 0.55), 0.12, "timber", 0.16)
		S.bar(k, Vector3(gx - gw, h + 0.12, gz - 0.58), Vector3(gx + gw, h + 0.12, gz - 0.58), 0.14, "timber", 0.26)
		S.bar(k, Vector3(gx, h + 0.1, gz - 0.58), Vector3(gx, gt - 0.3, gz - 0.58), 0.14, "timber")
		# window wall, two storeys
		for row: Array in [[0.5, 2.3], [f1 + 0.35, h - f1 - 0.65]]:
			for i in 3:
				var xf := Transform3D(Basis(Vector3.UP, PI), Vector3(gx + (i - 1) * 2.05, row[0], gz + 0.16))
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, float(row[1]) * 0.5, -0.02)), Vector3(1.8, row[1], 0.08), "glass_dark")
				WornTrim.window(k, xf.translated_local(Vector3(0, 0, 0.07)), 1.9, row[1], 0.16, "timber", 2, 3, "glass", [rng.randi_range(0, 5), rng.randi_range(0, 5)])
	# chimney
	k.block(Vector3(hx - 5.0, h - 1.0, 1.2), Vector3(hx - 3.6, h + rise + 1.1, 2.4), "stone")
	k.block(Vector3(hx - 5.12, h + rise + 1.1, 1.08), Vector3(hx - 3.48, h + rise + 1.26, 2.52), "concrete", false)
	# lake terrace of planks on posts, level with the ground at the house
	var tz := -hz - 7.6
	var n := 40
	for i in n:
		var x := lerpf(-hx + 0.4, hx - 0.4, (i + 0.5) / n)
		if rng.randf() < 0.04:
			continue
		WornTrim.bx(k, Transform3D(Basis(), Vector3(x, 0.27, (tz - hz + 0.3) * 0.5)), Vector3((hx * 2.0 - 0.8) / n - 0.014, 0.06, -hz - tz + 0.3), "planks")
	k.block(Vector3(-hx + 0.4, 0.0, tz), Vector3(hx - 0.4, 0.3, -hz + 0.2), "")
	S.bar(k, Vector3(-hx + 0.4, 0.12, tz + 0.05), Vector3(hx - 0.4, 0.12, tz + 0.05), 0.12, "timber", 0.24)
	for i in 8:
		var x := lerpf(-hx + 0.6, hx - 0.6, i / 7.0)
		S.bx(k, Vector3(x, -1.2, tz + 0.2), Vector3(0.22, 2.8, 0.22), "timber")
	S.pickets(k, [Vector3(-hx + 0.45, 0.3, -hz - 0.4), Vector3(-hx + 0.45, 0.3, tz + 0.08), Vector3(-3.0, 0.3, tz + 0.08)], 1.0, "iron", 0.14)
	S.pickets(k, [Vector3(3.0, 0.3, tz + 0.08), Vector3(hx - 0.45, 0.3, tz + 0.08), Vector3(hx - 0.45, 0.3, -hz - 2.4)], 1.0, "iron", 0.14)
	k.ramp(Vector3(hx + 1.4, 0.0, -hz - 1.3), Vector3(hx - 0.4, 0.3, -hz - 1.3), 2.0, 0.1, "planks")
	k.ramp(Vector3(-hx - 1.4, 0.0, hz * 0.2 - hz), Vector3(-hx + 0.4, 0.3, -hz - 0.2), 0.1, 0.1, "")
	for q: Array in [[-7.0, tz + 3.0, 0.3], [6.4, tz + 2.6, -0.4], [0.5, tz + 2.2, 0.1]]:
		var t := Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.3, q[1]))
		WornFurniture.table(k, t, Vector3(1.0, 0.72, 1.0), "timber", "iron", "pedestal", true)
		for i in 3:
			WornFurniture.chair(k, t * Transform3D(Basis(Vector3.UP, i * 2.1), Basis(Vector3.UP, i * 2.1) * Vector3(0, 0, -0.95)), "timber", "iron", "slat")
	var sg := k.frame * Vector3(0, f1 + 0.05, hz + 0.16)
	k.frame = Transform3D.IDENTITY
	SignMaker.make(k.root, {"text": "Environment Resource Center", "pos": [sg.x, sg.y, sg.z], "yaw_deg": rad_to_deg(yaw), "size": 52, "style": "park_plaque", "visible_m": 60.0}, "Sign_erc", "park_plaque")
	_marina(k, d, dock_from, dock_to, rng)


static func _deck(k: LandmarkKit, a: Vector2, b: Vector2, w: float, y: float, rng: RandomNumberGenerator) -> void:
	var dir := (b - a).normalized()
	var s := dir.orthogonal()
	var len := a.distance_to(b)
	var yaw := atan2(dir.x, dir.y)
	var n := int(len / 0.22)
	for i in n:
		if rng.randf() < 0.03:
			continue
		var p := a + dir * (i + 0.5) * len / n
		WornTrim.bx(k, Transform3D(Basis(Vector3.UP, yaw + (rng.randf_range(-0.05, 0.05) if rng.randf() < 0.1 else 0.0)), Vector3(p.x, y - 0.03, p.y)), Vector3(w, 0.055, len / n - 0.014), "planks")
	var c := (a + b) * 0.5
	k.box(Vector3(c.x, y - 0.1, c.y), Vector3(w, 0.2, len), "", yaw)
	for t: float in [-0.42, 0.42]:
		S.bar(k, Vector3(a.x + s.x * w * t, y - 0.16, a.y + s.y * w * t), Vector3(b.x + s.x * w * t, y - 0.16, b.y + s.y * w * t), 0.1, "timber", 0.2)
	for i in int(len / 3.0) + 1:
		for t: float in [-0.5, 0.5]:
			var p := a + dir * minf(i * 3.0 + 0.2, len - 0.2) + s * w * t
			var top := y + (0.75 if i % 2 == 0 else 0.1)
			S.Smooth.lathe(k, Transform3D(Basis(), Vector3(p.x, -6.0, p.y)), [[0.13, 0.0], [0.13, top + 6.0], [0.0, top + 6.03]], "timber", 9)


static func _marina(k: LandmarkKit, d: Dictionary, from: Vector2, to: Vector2, rng: RandomNumberGenerator) -> void:
	var y := float(d.dock_y)
	var dir := (to - from).normalized()
	var side := dir.orthogonal()
	k.ramp(Vector3(from.x, float(d.shore_y), from.y), Vector3(from.x + dir.x * 6.0, y, from.y + dir.y * 6.0), 2.4, 0.12, "planks")
	_deck(k, from + dir * 6.0, to, 2.4, y, rng)
	var head := float(d.dock_head_m)
	_deck(k, to + dir * 1.5 - side * head * 0.5, to + dir * 1.5 + side * head * 0.5, 3.0, y, rng)
	var water := float(d.water_y)
	var cols := ["paint_red", "paint_yellow", "paint_blue", "white_board", "paint_green"]
	for i in int(d.boats):
		var t := (i + 0.5) / int(d.boats) - 0.5
		var p := to + dir * (4.2 if i % 2 == 0 else -1.4) + side * head * t
		var yaw := atan2(dir.x, dir.y) + rng.randf_range(-0.5, 0.5)
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.15))
		var xf := Transform3D(b, Vector3(p.x, water + rng.randf_range(-0.12, 0.12), p.y))
		if i % 3 == 1:
			hull(k, xf, 4.7, 0.85, 0.36, cols[i % 5])
			for z: float in [-1.2, 1.1]:
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.28, z)), Vector3(0.7, 0.03, 0.25), "timber")
		else:  # paddle boat: two floats, seat shell, wheel box; every third is a swan
			for s: float in [-0.55, 0.55]:
				hull(k, xf * Transform3D(Basis(), Vector3(s, 0, 0)), 2.5, 0.5, 0.4, cols[i % 5])
			S.Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.42, 0.2)), Vector3(1.5, 0.16, 1.5), 0.06, cols[i % 5])
			S.Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.75, 0.85)), Vector3(1.4, 0.6, 0.12), 0.05, "white_board")
			S.Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.5, -0.75)), Vector3(0.6, 0.35, 0.7), 0.1, cols[(i + 1) % 5])
			if i % 3 == 0:
				var prev := xf * Vector3(0, 0.55, -0.95)
				for j in 9:
					var a := j / 8.0
					var q := xf * Vector3(0, 0.55 + 1.25 * a, -0.95 - 0.28 * sin(a * PI * 1.6) + 0.1 * a)
					S.Smooth.tube(k, prev, q, lerpf(0.13, 0.08, a), "white_board", 9)
					prev = q
				S.Smooth.soft_box(k, Transform3D(xf.basis, prev + xf.basis * Vector3(0, 0.04, -0.1)), Vector3(0.18, 0.2, 0.34), 0.08, "white_board")
				WornTrim.bx(k, Transform3D(xf.basis * Basis(Vector3.RIGHT, -0.25), prev + xf.basis * Vector3(0, 0.0, -0.36)), Vector3(0.09, 0.06, 0.2), "paint_orange")


# Open boat: ribs of a rounded section swept to both pointed ends.
static func hull(k: LandmarkKit, xf: Transform3D, len: float, w: float, h: float, mat: String) -> void:
	var rows := []
	for i in 11:
		var t := i / 10.0 * 2.0 - 1.0
		var f := pow(maxf(0.0, 1.0 - pow(absf(t), 2.4)), 0.6)
		var line := []
		for j in 9:
			var a := PI * j / 8.0
			line.append(xf * Vector3(cos(a) * w * 0.5 * maxf(f, 0.03), h * (0.12 * t * t) + h - sin(a) * h * (0.55 + 0.45 * f), t * len * 0.5))
		rows.append(line)
	for i in 10:
		for j in 8:
			var q := [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]]
			var n: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[2] as Vector3) - (q[0] as Vector3)).normalized()
			S.Smooth.quad(k, q, [n, n, n, n], mat)
			S.Smooth.quad(k, q, [-n, -n, -n, -n], mat)
	for s: int in [0, 8]:
		for i in 10:
			S.bar(k, rows[i][s], rows[i + 1][s], 0.035, "timber")
