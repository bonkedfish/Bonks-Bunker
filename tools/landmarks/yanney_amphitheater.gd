# YanneyAmphitheater - builds the Ron & Carol Cope Amphitheater (Yanney Park, lakeside) into a LandmarkKit. D-219 from photos on the D-197 measurements (LiDAR, OSM
# way 492818629): six black steel columns, five arched box trusses with diagonals, a curved ribbed roof (blue-grey, stained), a stage with a brick front and
# timber boards, torn black drapes, lighting bars and a speaker stack; red stone pylons and boulders left and right; concrete plaza with two curved seat
# walls and the measured lawn bowl with its loop path. Two shows were on the bill: folding chairs, music stands and a piano shell are still there.
# Built facing -Z (the lawn), turned by `yaw` toward faces_map_xz; origin = canopy centre on the ground. Depends on: LandmarkKit, WornTrim, WornFurniture, park_shapes.gd, SignMaker.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")
const Planter := preload("res://tools/landmarks/yanney/bed_planter.gd")
const Gardens := preload("res://tools/landmarks/yanney_gardens.gd")


static func build(k: LandmarkKit, d: Dictionary, yaw: float, _palettes: Dictionary, rng: RandomNumberGenerator) -> void:
	k.frame = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	_stage(k, d, rng)
	_canopy(k, d, rng)
	_bowl(k, d, rng)
	k.frame = Transform3D.IDENTITY
	var sp: Array = d.sign_local
	var at := Basis(Vector3.UP, yaw) * Vector3(sp[0], sp[1], sp[2])
	SignMaker.make(k.root, {"text": "Ron & Carol Cope\nAmphitheater", "pos": [at.x, at.y, at.z],
		"yaw_deg": rad_to_deg(yaw) + 180.0, "size": 28, "style": "park_plaque", "visible_m": 70.0}, "Sign_Amphitheater", "park_plaque")


static func _stage(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var s: Dictionary = d.stage
	var w := float(s.half_w)
	var z0 := float(s.z0)
	var z1 := float(s.z1)
	var h := float(s.h)
	k.block(Vector3(-w, -0.5, z0), Vector3(w, h - 0.08, z1), "red_stone")
	k.block(Vector3(-w - 0.08, h - 0.2, z0 - 0.08), Vector3(w + 0.08, h - 0.06, z1 + 0.08), "stone", false)
	k.block(Vector3(-w, h - 0.1, z0), Vector3(w, h, z1), "")
	var n := 60  # deck boards front to back, a few sprung or gone
	for i in n:
		var x := lerpf(-w, w, (i + 0.5) / n)
		for j in 3:
			var a := lerpf(z0, z1, j / 3.0)
			var b := lerpf(z0, z1, (j + 1) / 3.0)
			if rng.randf() < 0.025:
				continue
			WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, 0.012 if rng.randf() < 0.05 else 0.0), Vector3(x, h - 0.03, (a + b) * 0.5)), Vector3(w * 2.0 / n - 0.012, 0.06, b - a - 0.01), "stage_board")
	for side: float in [-1.0, 1.0]:  # broad steps left and right of the front, ramps for the feet
		var x := side * 5.2
		for i in 5:
			k.block(Vector3(x - 1.7, -0.3, z0 - 0.36 * (5 - i)), Vector3(x + 1.7, h * (i + 1) / 5.0 - 0.02, z0), "concrete", false)
		k.ramp(Vector3(x, 0.05, z0 - 2.1), Vector3(x, h, z0), 3.4, 0.2, "")
	k.ramp(Vector3(w + 7.0, 0.05, z1 - 1.6), Vector3(w, h, z1 - 1.6), 1.9, 0.25, "concrete")
	S.pickets(k, [Vector3(w + 6.8, 0.07, z1 - 2.5), Vector3(w + 0.1, h, z1 - 2.5)], 0.95, "iron", 0.16)
	var p: Array = d.pylon
	for side: float in [-1.0, 1.0]:  # stepped pylons of red stone with boulders at their feet
		var x := side * (w + 0.9)
		k.box(Vector3(x, float(p[1]) * 0.5, z0 - 0.4), Vector3(p[0], p[1], p[2]), "red_stone")
		k.box(Vector3(x, float(p[1]) + 0.08, z0 - 0.4), Vector3(float(p[0]) + 0.16, 0.16, float(p[2]) + 0.16), "stone")
		k.box(Vector3(x + side * 1.35, 1.1, z0 + 0.1), Vector3(1.3, 2.2, 1.7), "red_stone")
		k.box(Vector3(x + side * 1.35, 2.27, z0 + 0.1), Vector3(1.44, 0.14, 1.84), "stone")
		for i in 7:
			var r := rng.randf_range(0.35, 0.8)
			Gardens.boulder(k, Vector3(x + side * rng.randf_range(1.6, 5.0), r * 0.25, z0 + rng.randf_range(-1.8, 1.4)), r, rng, "rock_red", r > 0.45)
	# what the last show left
	for i in 14:
		var at := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)), Vector3(-6.5 + (i % 7) * 1.5 + rng.randf_range(-0.2, 0.2), h, 1.2 + (i / 7) * 1.5))
		if rng.randf() < 0.35:
			WornFurniture.fallen_chair(k, at, "paint_dark", "iron", "shell")
		else:
			WornFurniture.chair(k, at, "paint_dark", "iron", "shell")
	for i in 5:
		var q := Vector3(-5.6 + i * 2.1 + rng.randf_range(-0.3, 0.3), h, 0.2 + rng.randf_range(-0.2, 0.2))
		S.bar(k, q + Vector3.UP * 0.02, q + Vector3.UP * 1.05, 0.02, "iron")
		for a in 3:
			S.bar(k, q + Vector3.UP * 0.25, q + Vector3(cos(a * TAU / 3) * 0.24, 0.01, sin(a * TAU / 3) * 0.24), 0.015, "iron")
		WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, 0.5), q + Vector3.UP * 1.15), Vector3(0.48, 0.34, 0.012), "iron")
	WornFurniture.papers(k, Vector3(-1.0, h + 0.005, 0.6), 4.0, 26, "paper", 3)
	for sx: float in [-1.0, 1.0]:  # speaker stacks
		for j in 2:
			var o := Vector3(sx * (w - 1.1), h + 0.62 + j * 1.24, z0 + 1.0)
			S.bx(k, o, Vector3(0.95, 1.2, 0.75), "paint_dark", sx * -0.25, true)
			S.Smooth.lathe(k, Transform3D(Basis(Vector3.UP, sx * -0.25) * Basis(Vector3.RIGHT, -PI * 0.5), o + Basis(Vector3.UP, sx * -0.25) * Vector3(0, -0.18, -0.38)), [[0.34, 0.0], [0.3, 0.02], [0.12, -0.05], [0.0, -0.03]], "iron", 18)


static func _arch(x: float, half: float, eave: float, crown: float) -> float:
	var t := clampf(x / half, -1.0, 1.0)
	return eave + (crown - eave) * (1.0 - t * t)


static func _canopy(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var c: Dictionary = d.canopy
	var hw := float(c.half_w)
	var z0 := float(c.z0) - 0.4
	var z1 := float(c.z1) + 0.4
	var e := float(c.eave)
	var cr := float(c.crown)
	var w := hw + 0.4
	for x: float in [-hw, hw]:
		for z: float in c.columns_z:
			S.Smooth.lathe(k, Transform3D(Basis(), Vector3(x, 0, z)), [[0.24, 0.5], [0.24, 0.62], [0.19, 0.66], [0.19, e - 0.3], [0.3, e - 0.2]], "black_steel", 14)
			S.Smooth.solid(k, Transform3D(Basis(), Vector3(x, e * 0.5, z)), Vector3(0.38, e, 0.38))
			k.box(Vector3(x, 0.2, z), Vector3(0.9, 0.7, 0.9), "concrete")
			for s: float in [-1.0, 1.0]:  # raking struts to the eave beam
				S.bar(k, Vector3(x, e - 1.7, z), Vector3(x, e - 0.2, z + s * 1.5), 0.09, "black_steel")
			S.bar(k, Vector3(x, e - 1.7, z), Vector3(x - signf(x) * 1.7, _arch(x - signf(x) * 1.7, w, e, cr) - 0.75, z), 0.1, "black_steel")
	var n := 20
	var faces := PackedVector3Array()
	for i in n:
		var xa := lerpf(-w, w, float(i) / n)
		var xb := lerpf(-w, w, float(i + 1) / n)
		var ya := _arch(xa, w, e, cr)
		var yb := _arch(xb, w, e, cr)
		var m := 5
		for j in m:  # sheets: a few have slipped, two are gone
			if (i == 6 and j == 3) or (i == 15 and j == 1):
				continue
			var za := lerpf(z0, z1, float(j) / m)
			var zb := lerpf(z0, z1, float(j + 1) / m)
			var o := 0.03 if rng.randf() < 0.08 else 0.0
			k.piece = rng.randf()
			k.quad(Vector3(xb, yb + 0.05 + o, za), Vector3(xa, ya + 0.05 + o, za), Vector3(xa, ya + 0.05, zb), Vector3(xb, yb + 0.05, zb), "roof_blue")
			k.quad(Vector3(xa, ya, za), Vector3(xb, yb, za), Vector3(xb, yb, zb), Vector3(xa, ya, zb), "soffit_steel")
			k.piece = -1.0
			for rib in 3:
				var x := lerpf(xa, xb, rib / 3.0)
				var y := _arch(x, w, e, cr) + 0.075 + o
				S.bar(k, Vector3(x, y, za), Vector3(x, y, zb), 0.05, "roof_blue", 0.06)
		faces.append_array([Vector3(xa, ya, z0), Vector3(xa, ya, z1), Vector3(xb, yb, z1), Vector3(xa, ya, z0), Vector3(xb, yb, z1), Vector3(xb, yb, z0)])
	k.trimesh(faces)
	for tz: float in c.truss_z:  # arched trusses: two chords, posts, diagonals
		var deep := 0.95
		for i in n:
			var xa := lerpf(-hw, hw, float(i) / n)
			var xb := lerpf(-hw, hw, float(i + 1) / n)
			var ua := Vector3(xa, _arch(xa, w, e, cr) - 0.13, tz)
			var ub := Vector3(xb, _arch(xb, w, e, cr) - 0.13, tz)
			var la := ua - Vector3.UP * deep * (0.45 + 0.55 * (1.0 - absf(xa) / hw))
			var lb := ub - Vector3.UP * deep * (0.45 + 0.55 * (1.0 - absf(xb) / hw))
			S.bar(k, ua, ub, 0.14, "black_steel", 0.18)
			S.bar(k, la, lb, 0.12, "black_steel", 0.14)
			S.bar(k, ua, la, 0.06, "black_steel")
			S.bar(k, la if i % 2 == 0 else ua, ub if i % 2 == 0 else lb, 0.055, "black_steel")
	for i in 9:  # purlins
		var x := lerpf(-hw, hw, i / 8.0)
		var y := _arch(x, w, e, cr) - 0.08
		S.bar(k, Vector3(x, y, z0), Vector3(x, y, z1), 0.09, "black_steel", 0.14)
	for z: float in [z0 - 0.02, z1 + 0.02]:  # fascia
		for i in n:
			var xa := lerpf(-w, w, float(i) / n)
			var xb := lerpf(-w, w, float(i + 1) / n)
			S.bar(k, Vector3(xa, _arch(xa, w, e, cr) - 0.06, z), Vector3(xb, _arch(xb, w, e, cr) - 0.06, z), 0.05, "black_steel", 0.3)
	# lighting bars, one hangs by a chain
	for q: Array in [[-6.4, 0.0], [-2.0, 0.12]]:
		var z := float(q[0])
		var a := Vector3(-7.0, 5.15, z)
		var b := Vector3(7.0, 5.15 - float(q[1]) * 9.0, z)
		S.Smooth.tube(k, a, b, 0.035, "iron", 6)
		for i in 7:
			var p := a.lerp(b, (i + 0.5) / 7.0)
			S.Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, 0.7 + 0.1 * (i % 3)), p - Vector3.UP * 0.3), [[0.12, 0.0], [0.13, 0.2], [0.08, 0.32], [0.0, 0.34]], "paint_dark", 10)
	# torn drapes across the back and at the sides
	var zb := float(d.stage.z1) - 0.6
	var h := float(d.stage.h)
	for i in 34:
		var x := lerpf(-8.6, 8.6, i / 33.0)
		if i in [9, 10, 17, 22, 23, 24]:
			continue
		var top := 5.35
		var foot := h + (0.06 if rng.randf() < 0.6 else rng.randf_range(0.4, 2.4))
		WornTrim.bx(k, Transform3D(Basis(Vector3.UP, 0.75 if i % 2 == 0 else -0.75), Vector3(x, (top + foot) * 0.5, zb + (0.09 if i % 2 == 0 else -0.09))), Vector3(0.62, top - foot, 0.015), "drape")
	S.Smooth.tube(k, Vector3(-9, 5.4, zb), Vector3(9, 5.4, zb), 0.04, "iron", 6)


static func _bowl(k: LandmarkKit, d: Dictionary, _rng: RandomNumberGenerator) -> void:
	var b: Dictionary = d.bowl
	var c := Vector3(0, 0, float(b.centre_z))
	var half := deg_to_rad(float(b.half_angle_deg))
	var from := -PI * 0.5 - half
	var to := -PI * 0.5 + half
	var prof := PackedVector2Array()
	for p: Array in b.profile:
		prof.append(Vector2(p[0], p[1]))
	var split := float(b.concrete_to_r)
	var solid := PackedVector3Array()
	# paving in rings of slabs, risers of brick with stone copings
	for i in prof.size() - 1:
		var p := prof[i]
		var q := prof[i + 1]
		if q.x > split + 0.01:
			break
		if absf(q.y - p.y) > (q.x - p.x) * 0.6:
			S.seat_wall(k, c + Vector3.UP * p.y, p.x + 0.3, from, to, q.y - p.y, 0.42, "red_stone", "stone")
			S.ring(k, c + Vector3.UP * q.y, p.x + 0.45, q.x, 30, "path", solid, from, to)
		else:
			var m := maxi(1, roundi((q.x - p.x) / 2.6))
			for j in m:
				S.ring(k, c + Vector3.UP * p.y, lerpf(p.x, q.x, float(j) / m), lerpf(p.x, q.x, float(j + 1) / m), 26 + j * 3, "path" if j % 2 == 0 else "path_c", solid, from, to)
	k.trimesh(solid)
	var soft := PackedVector2Array()
	for p: Vector2 in prof:
		if p.x >= split - 0.01:
			soft.append(p)
	k.sweep(c, soft, from, to, 28, "grass", "grass")
	var bed := Planter.new(k, func(_x: float, _z: float) -> float: return 0.0, _rng)
	for i in 420:  # the lawn has gone to grass and seed
		var a := _rng.randf_range(from + 0.03, to - 0.03)
		var r := sqrt(_rng.randf_range(pow(split + 0.6, 2.0), pow(prof[-1].x - 0.4, 2.0)))
		var y := 0.0
		for j in prof.size() - 1:
			if r >= prof[j].x and r <= prof[j + 1].x:
				y = lerpf(prof[j].y, prof[j + 1].y, (r - prof[j].x) / maxf(prof[j + 1].x - prof[j].x, 0.001))
		var p := c + Vector3(cos(a), 0, sin(a)) * r
		bed.plant(bed.pick("wild", p.x, p.z), p.x, p.z, _rng.randf_range(0.35, 0.75), y - 0.02)
	for a: float in [from, to]:
		var dir := Vector3(cos(a), 0, sin(a))
		var wall := PackedVector3Array()
		for i in range(prof.size() - 1):
			var p := prof[i]
			var q := prof[i + 1]
			var v := [c + dir * p.x + Vector3.UP * p.y, c + dir * q.x + Vector3.UP * q.y, c + dir * q.x + Vector3.DOWN * 0.4, c + dir * p.x + Vector3.DOWN * 0.4]
			var m := "red_stone" if q.x <= split + 0.01 else "grass"
			k.quad(v[0], v[1], v[2], v[3], m)
			k.quad(v[0], v[3], v[2], v[1], m)
			wall.append_array(PackedVector3Array([v[0], v[1], v[2], v[0], v[2], v[3]]))
		k.trimesh(wall)
	# the loop path at its measured heights
	var line := PackedVector2Array()
	var hs := {}
	for p: Array in d.ring_path.pts:
		line.append(Vector2(p[0], p[1]))
	var pts: Array = d.ring_path.pts
	var height := func(x: float, z: float) -> float:
		var best := INF
		var y := 0.0
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var e := Vector2(pts[i + 1][0], pts[i + 1][1])
			var q := Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, e)
			var dd := q.distance_squared_to(Vector2(x, z))
			if dd < best:
				best = dd
				y = lerpf(pts[i][2], pts[i + 1][2], q.distance_to(a) / maxf(a.distance_to(e), 0.01))
		var r := Vector2(x - c.x, z - c.z).length()  # never under the lawn it crosses
		for i in prof.size() - 1:
			if r >= prof[i].x and r <= prof[i + 1].x:
				y = maxf(y, lerpf(prof[i].y, prof[i + 1].y, (r - prof[i].x) / maxf(prof[i + 1].x - prof[i].x, 0.001)))
		return y
	S.path(k, line, float(d.ring_path.width), height, "path", "path_edge", 0.07)
	for i: int in [6, 12, 20, 26]:
		var p: Array = pts[i]
		var o := Vector3(float(p[0]) * 1.08, float(p[2]) + 0.02, (float(p[1]) + 30.0) * 1.08 - 30.0)
		S.lamp(k, o, 0.0, [0, 3, 0, 9][i % 4], i == 12)
		S.bench(k, Transform3D(Basis(Vector3.UP, atan2(-o.x, -(o.z + 5.0))), Vector3(o.x + 1.6, o.y, o.z)), "bench_wood", "iron", i % 7)
