# YanneyPavilion - D-219: the pavilion of the Gardens at Yanney Park, from photos: long and low, two tiers of green standing seam hip roof with a glazed band
# between them, a deep overhang on stone-footed timber posts, glass walls round one hall, a stone hearth. Somebody's wedding was set up inside when the sirens went:
# round tables, a cake, a banner; the rest of the story is on the notice by the door. Part of the landmark yanney_gardens. Enterable, two doors, some panes gone.
# Local frame: front (the gardens) = +z. Depends on: LandmarkKit, WornTrim, WornFurniture, park_shapes.gd, SignMaker, scenes/loot_container.tscn.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")
const LOOT := preload("res://scenes/loot_container.tscn")



static func build(k: LandmarkKit, d: Dictionary, g: RefCounted, rng: RandomNumberGenerator, bed: RefCounted, clear: Array) -> void:
	var c := Vector3(d.at[0], 0.0, d.at[1])
	var yaw := deg_to_rad(float(d.yaw_deg))
	var basis := Basis(Vector3.UP, yaw)
	var hx := float(d.hall[0]) * 0.5   # glass hall
	var hz := float(d.hall[1]) * 0.5
	var ox := hx + float(d.overhang)
	var oz := hz + float(d.overhang)
	var top := -99.0
	var low := 99.0
	for x: float in [-ox, 0.0, ox]:
		for z: float in [-oz, 0.0, oz + 6.0]:
			var p := c + basis * Vector3(x, 0, z)
			top = maxf(top, float(g.y(p.x, p.z)))
			low = minf(low, float(g.y(p.x, p.z)))
	c.y = top + 0.12
	k.frame = Transform3D(basis, c)
	var h := float(d.wall_h)
	var drop := low - c.y - 0.4
	# slab in fields, terrace towards the gardens, one ramped edge all round
	k.block(Vector3(-ox, drop, -oz), Vector3(ox, -0.02, oz + 6.0), "concrete")
	var nx := 12
	var nz := 9
	for i in nx:
		for j in nz:
			var a := Vector3(lerpf(-ox, ox, float(i) / nx), -0.02, lerpf(-oz, oz + 6.0, float(j) / nz))
			var b := Vector3(lerpf(-ox, ox, float(i + 1) / nx), 0.0, lerpf(-oz, oz + 6.0, float(j + 1) / nz))
			k.block(a + Vector3(0.008, 0, 0.008), b - Vector3(0.008, 0, 0.008), "path" if (i + j) % 2 == 0 else "path_c", false)
	k.block(Vector3(-ox, -0.1, -oz), Vector3(ox, 0.0, oz + 6.0), "")
	var ring := [Vector3(-ox, 0, -oz), Vector3(ox, 0, -oz), Vector3(ox, 0, oz + 6.0), Vector3(-ox, 0, oz + 6.0)]
	var f := PackedVector3Array()
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		var out := (b - a).normalized().cross(Vector3.UP) * -1.0
		if out.dot((a + b) * 0.5 - Vector3(0, 0, 3.0)) < 0.0:
			out = -out
		var a2 := a + out * 1.8 + (a - b).normalized() * 1.8
		var b2 := b + out * 1.8 + (b - a).normalized() * 1.8
		for q: Array in [[a2, 0], [b2, 1]]:
			var wp: Vector3 = k.frame * (q[0] as Vector3)
			var y := float(g.y(wp.x, wp.z)) - 0.04 - c.y
			if int(q[1]) == 0:
				a2.y = y
			else:
				b2.y = y
		k.quad(a2, b2, b, a, "path_b")
		k.quad(b2, a2, a, b, "path_b")
		f.append_array([a2, b2, b, a2, b, a])
		var w0: Vector3 = k.frame * a2
		var w1: Vector3 = k.frame * b2
		clear.append([c.x, c.z, w0.x, w0.z, w1.x, w1.z])
	k.trimesh(f)
	_posts_and_roof(k, d, hx, hz, ox, oz, h)
	_walls(k, d, hx, hz, h, rng)
	_party(k, hx, hz, h, rng)
	for i in 46:  # beds have come over the edge of the terrace
		var p := Vector3(rng.randf_range(-ox, ox), 0, oz + 6.0 + rng.randf_range(0.6, 2.6))
		if absf(p.x) < 3.4:
			continue
		var wp: Vector3 = k.frame * p
		k.frame = Transform3D.IDENTITY
		bed.plant(bed.pick("wild", wp.x, wp.z), wp.x, wp.z)
		k.frame = Transform3D(basis, c)
	WornTrim.indoor(k, [{"lo": [-hx + 0.05, 0.02, -hz + 0.05], "hi": [hx - 0.05, h + 1.4, hz - 0.05], "color": [0.62, 0.55, 0.45], "energy": 0.55}])
	var t := k.frame * Vector3(-2.6, 1.55, hz + 0.09)
	SignMaker.make(k.root, {"text": "RESERVED SATURDAY\nHansen + Ortiz Wedding\nRain or shine", "pos": [t.x, t.y, t.z], "yaw_deg": float(d.yaw_deg), "size": 15, "style": "stencil", "visible_m": 25.0},
		"Sign_wedding", "stencil")
	t = k.frame * Vector3(0, h + 0.33, oz + 0.12)
	SignMaker.make(k.root, {"text": "Yanney Pavilion", "pos": [t.x, t.y - 0.32, t.z], "yaw_deg": float(d.yaw_deg), "size": 28, "style": "park_plaque", "visible_m": 70.0}, "Sign_pavilion", "park_plaque")
	for l: Dictionary in d.loot:
		k.place(LOOT, Transform3D(Basis(Vector3.UP, deg_to_rad(float(l.yaw))), Vector3(l.at[0], l.at[1], l.at[2])),
			{"container_id": "yanney_" + str(l.id), "display_name": str(l.name), "loot_table": str(l.table), "size": Vector3(l.size[0], l.size[1], l.size[2])}, "Loot_" + str(l.id))
	k.frame = Transform3D.IDENTITY


static func _posts_and_roof(k: LandmarkKit, d: Dictionary, hx: float, hz: float, ox: float, oz: float, h: float) -> void:
	var px := ox - 0.7
	var pz := oz - 0.7
	var spots := []
	for i in 7:
		var x := lerpf(-px, px, i / 6.0)
		spots.append(Vector2(x, pz))
		spots.append(Vector2(x, -pz))
	for i in range(1, 4):
		spots.append(Vector2(-px, lerpf(-pz, pz, i / 4.0)))
		spots.append(Vector2(px, lerpf(-pz, pz, i / 4.0)))
	for s: Vector2 in spots:
		S.bx(k, Vector3(s.x, 0.45, s.y), Vector3(0.62, 0.9, 0.62), "stone", 0.0, true)
		S.bx(k, Vector3(s.x, 0.94, s.y), Vector3(0.72, 0.08, 0.72), "concrete")
		S.bx(k, Vector3(s.x, (h + 0.98) * 0.5, s.y), Vector3(0.24, h - 0.98, 0.24), "timber", 0.0, true)
	for z: float in [-pz, pz]:
		S.bar(k, Vector3(-ox + 0.2, h - 0.17, z), Vector3(ox - 0.2, h - 0.17, z), 0.2, "timber", 0.34)
	for x: float in [-px, px]:
		S.bar(k, Vector3(x, h - 0.17, -oz + 0.2), Vector3(x, h - 0.17, oz - 0.2), 0.2, "timber", 0.34)
	for i in 25:  # rafters
		var x := lerpf(-ox + 0.3, ox - 0.3, i / 24.0)
		S.bar(k, Vector3(x, h + 0.05, -oz + 0.05), Vector3(x, h + 0.05, oz - 0.05), 0.09, "timber", 0.2)
	k.block(Vector3(-ox, h + 0.15, -oz), Vector3(ox, h + 0.2, oz), "soffit", false)
	k.block(Vector3(-ox, h + 0.1, -oz), Vector3(ox, h + 0.3, oz), "")
	# lower roof: four slopes up to the glazed band
	var ux := hx - 2.6
	var uz := hz - 1.9
	var e := h + 0.2
	var r := float(d.lower_rise)
	var o := [Vector3(ox + 0.25, e, -oz - 0.25), Vector3(-ox - 0.25, e, -oz - 0.25), Vector3(-ox - 0.25, e, oz + 0.25), Vector3(ox + 0.25, e, oz + 0.25)]
	var u := [Vector3(ux, e + r, -uz), Vector3(-ux, e + r, -uz), Vector3(-ux, e + r, uz), Vector3(ux, e + r, uz)]
	for i in 4:
		var j := (i + 1) % 4
		S.seam_slope(k, o[i], o[j], u[j], u[i], "roof_green", "soffit", 0.45)
		S.bar(k, o[i] + Vector3.UP * 0.05, u[i] + Vector3.UP * 0.05, 0.14, "roof_green", 0.06)
		k.trimesh(PackedVector3Array([o[i], o[j], u[j], o[i], u[j], u[i]]))
	var b := e + r + 0.75
	k.block(Vector3(-ux + 0.05, e + r - 0.2, -uz + 0.05), Vector3(ux - 0.05, b, uz - 0.05), "glass_dark", false)
	for i in 13:
		var x := lerpf(-ux, ux, i / 12.0)
		for z: float in [-uz, uz]:
			S.bx(k, Vector3(x, (e + r + b) * 0.5 - 0.1, z), Vector3(0.1, b - e - r + 0.2, 0.1), "iron")
	for i in 6:
		for x: float in [-ux, ux]:
			S.bx(k, Vector3(x, (e + r + b) * 0.5 - 0.1, lerpf(-uz, uz, i / 5.0)), Vector3(0.1, b - e - r + 0.2, 0.1), "iron")
	S.seam_roof(k, Vector2(-ux - 1.2, -uz - 1.2), Vector2(ux + 1.2, uz + 1.2), b, float(d.upper_rise), "roof_green", "soffit", -1.0, true)


static func _walls(k: LandmarkKit, d: Dictionary, hx: float, hz: float, h: float, rng: RandomNumberGenerator) -> void:
	# glass bays between dark mullions on a stone kerb; the bays named in d.doors are open double doors
	var sides := [["s", Vector3(-hx, 0, hz), Vector3(hx, 0, hz)], ["n", Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz)], ["w", Vector3(-hx, 0, -hz), Vector3(-hx, 0, hz)], ["e", Vector3(hx, 0, hz), Vector3(hx, 0, -hz)]]
	for s: Array in sides:
		var a: Vector3 = s[1]
		var b: Vector3 = s[2]
		var len := a.distance_to(b)
		var n := roundi(len / 2.2)
		var yaw := atan2(-(b - a).z, (b - a).x)
		for i in n + 1:
			S.bx(k, a.lerp(b, float(i) / n) + Vector3.UP * h * 0.5, Vector3(0.12, h, 0.14), "iron", yaw, true)
		for i in n:
			var m := a.lerp(b, (i + 0.5) / n)
			var w := len / n - 0.12
			var id := "%s%d" % [s[0], i]
			S.bx(k, m + Vector3.UP * (h - 0.45), Vector3(w, 0.1, 0.12), "iron", yaw)
			S.bx(k, m + Vector3.UP * (h - 0.2), Vector3(w, 0.42, 0.03), "glass", yaw)
			if id in d.doors:
				for t: float in [-1.0, 1.0]:  # leaves folded outwards
					var hinge := Transform3D(Basis(Vector3.UP, yaw), m) * Vector3(t * w * 0.5, 0, 0)
					var leaf := Transform3D(Basis(Vector3.UP, yaw + t * 1.75), hinge) * Transform3D(Basis(), Vector3(-t * 0.5, 1.3, 0))
					WornTrim.bx(k, leaf, Vector3(0.96, 2.5, 0.015), "glass")
					for q: Array in [[Vector3(0, 1.22, 0), Vector3(1.0, 0.1, 0.05)], [Vector3(0, -1.2, 0), Vector3(1.0, 0.16, 0.05)], [Vector3(0.46, 0, 0), Vector3(0.08, 2.5, 0.05)], [Vector3(-0.46, 0, 0), Vector3(0.08, 2.5, 0.05)]]:
						WornTrim.bx(k, leaf * Transform3D(Basis(), q[0]), q[1], "iron")
				continue
			k.box(m + Vector3.UP * 0.27, Vector3(w, 0.54, 0.32), "stone", yaw)
			S.bx(k, m + Vector3.UP * 0.56, Vector3(w, 0.05, 0.4), "concrete", yaw)
			if rng.randf() < float(d.glass_broken):  # gone, a few teeth left in the frame
				for j in 5:
					var x := rng.randf_range(-w * 0.48, w * 0.48)
					var q := Transform3D(Basis(Vector3.UP, yaw), m) * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.7, 0.7)), Vector3(x, 0.62 if j < 3 else h - 0.55, 0))
					WornTrim.bx(k, q, Vector3(rng.randf_range(0.1, 0.3), rng.randf_range(0.12, 0.4), 0.012), "glass")
				S.bx(k, m + Vector3.UP * 0.9, Vector3(w, 0.7, 0.06), "", yaw, true)
			else:
				S.bx(k, m + Vector3.UP * (h + 0.1) * 0.5, Vector3(w, h - 1.05, 0.016), "glass", yaw)
				k.box(m + Vector3.UP * (h + 0.1) * 0.5, Vector3(w, h - 1.05, 0.06), "", yaw)
				S.bx(k, m + Vector3.UP * 1.45, Vector3(w, 0.05, 0.08), "iron", yaw)


# The hall as it was left.
static func _party(k: LandmarkKit, hx: float, hz: float, h: float, rng: RandomNumberGenerator) -> void:
	var at := func(x: float, z: float, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z))
	# hearth of field stone on the west end, chimney breast up to the ceiling
	k.block(Vector3(-hx + 0.4, 0, -1.7), Vector3(-hx + 1.4, h + 0.1, 1.7), "stone")
	k.block(Vector3(-hx + 1.39, 0.35, -0.75), Vector3(-hx + 1.42, 1.35, 0.75), "paint_dark", false)
	k.block(Vector3(-hx + 1.3, 1.5, -1.5), Vector3(-hx + 1.75, 1.62, 1.5), "timber", false)
	k.block(Vector3(-hx + 1.4, 0, -1.5), Vector3(-hx + 2.0, 0.3, 1.5), "stone")
	WornFurniture.counter(k, at.call(hx - 2.0, -1.0, -PI * 0.5), 5.0, 1.1, 0.7, "timber", "timber", "stone")
	WornFurniture.shelves(k, at.call(hx - 0.5, -1.0, -PI * 0.5), Vector3(3.6, 1.9, 0.36), 4, "timber", "wood", {"bottles": ["bottle_green", "bottle_brown"], "boxes": ["paper"]}, 0.45, 77)
	var spots := [[-5.6, -2.3], [-2.4, 2.2], [-1.6, -2.5], [2.2, -2.2], [3.0, 2.3], [-6.2, 2.4]]
	for i in spots.size():
		var x := float(spots[i][0]) + rng.randf_range(-0.2, 0.2)
		var z := float(spots[i][1]) + rng.randf_range(-0.2, 0.2)
		if i == 3:  # pushed over
			var tx := Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.8, z - 0.3))
			WornFurniture.table(k, tx, Vector3(1.6, 0.74, 1.6), "cloth_cream", "iron", "pedestal", true, false)
			S.Smooth.solid(k, tx.translated_local(Vector3(0, 0.6, 0)), Vector3(1.6, 0.3, 1.6))
		else:
			WornFurniture.table(k, at.call(x, z), Vector3(1.6, 0.74, 1.6), "cloth_cream", "iron", "pedestal", true)
			var skirt := PackedVector2Array()
			for j in 25:
				skirt.append(Vector2(cos(-TAU * j / 24.0), sin(-TAU * j / 24.0)) * 0.8)
			S.Smooth.lathe(k, at.call(x, z), [[0.9, 0.12], [0.86, 0.4], [0.81, 0.72], [0.79, 0.745]], "cloth_cream", 26)
			for j in 4:
				S.Smooth.lathe(k, Transform3D(Basis(), Vector3(x + cos(j * 1.57 + i) * 0.52, 0.745, z + sin(j * 1.57 + i) * 0.52)), [[0.07, 0.0], [0.13, 0.018], [0.125, 0.02], [0.0, 0.008]], "plate", 14)
			WornFurniture.bottle(k, Transform3D(Basis(), Vector3(x + 0.1, 0.745, z)), 0.3, "bottle_green")
		var chairs := 5
		for j in chairs:
			var a := TAU * j / chairs + i * 0.7
			var r := rng.randf_range(1.1, 1.5)
			var p: Transform3D = at.call(x + cos(a) * r, z + sin(a) * r, atan2(-cos(a), -sin(a)) + rng.randf_range(-0.35, 0.35))
			if p.origin.x < -hx + 2.3 or absf(p.origin.z) > hz - 0.7 or p.origin.x > hx - 3.0 or (absf(p.origin.x) < 1.4 and p.origin.z > 0.4):
				continue
			if rng.randf() < 0.28:
				WornFurniture.fallen_chair(k, p, "white_board", "white_board", "slat")
			else:
				WornFurniture.chair(k, p, "white_board", "white_board", "slat")
	# the cake, five years old, on its own table by the counter
	WornFurniture.table(k, at.call(hx - 4.3, 3.6), Vector3(1.4, 0.8, 0.8), "cloth_cream", "timber", "trestle")
	for q: Array in [[0.26, 0.8, 0.16], [0.18, 0.96, 0.15], [0.11, 1.11, 0.14]]:
		S.Smooth.lathe(k, Transform3D(Basis(Vector3.BACK, 0.04), Vector3(hx - 4.3, q[1], 3.6)), [[q[0], 0.0], [float(q[0]) * 1.02, float(q[2]) * 0.8], [float(q[0]) * 0.94, q[2]], [0.0, float(q[2]) * 0.97]], "icing", 20)
	# paper lanterns and a sagging string of flags from the rafters
	for i in 9:
		var x := lerpf(-hx + 2.5, hx - 3.0, i / 8.0)
		var z := 1.6 * sin(i * 1.9)
		var y := h - 0.75 - 0.25 * (i % 3)
		S.bar(k, Vector3(x, y + 0.2, z), Vector3(x, h + 0.02, z), 0.008, "iron")
		if i != 4:
			S.Smooth.lathe(k, Transform3D(Basis(), Vector3(x, y - 0.2, z)), [[0.08, 0.0], [0.19, 0.1], [0.21, 0.2], [0.19, 0.3], [0.08, 0.4]], "lantern_paper", 14)
	WornFurniture.papers(k, Vector3(0.5, 0.01, 1.0), 4.5, 22, "paper", 5)
	WornFurniture.rubble(k, Vector3(4.0, 0.0, -3.8), 1.2, 14, 0.12, ["glass", "stone"], 9)
