# YanneyPark - D-219: what lies between the Yanney landmarks, on the drawn ground: the planted medians of the two promenades with lamps and banners, benches (OSM), the
# pirate ship playground, green steel shelters, the bridge's railings, Kellaway Garden, the three bronze cranes, the beach, boulders
# along the shore, the park's entrance sign. Positions are map metres in data/landmarks/yanney_park.json "park" (OSM, aerial photo, LiDAR).
# Depends on: LandmarkKit, yanney/{park_shapes,park_ground,bed_planter,pirate_ship}.gd, yanney_gardens.gd (boulder), SignMaker.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")
const Ground := preload("res://tools/landmarks/yanney/park_ground.gd")
const Planter := preload("res://tools/landmarks/yanney/bed_planter.gd")
const Gardens := preload("res://tools/landmarks/yanney_gardens.gd")
const Ship := preload("res://tools/landmarks/yanney/pirate_ship.gd")


# Returns the ground kept free of grass: [[x, z, ...] triangles], local.
static func build(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> Array:
	var g := Ground.new("yanney_park")
	var o: Vector2 = g.origin
	var clear := []
	k.cell_m = 200.0
	var bed := Planter.new(k, g.y, rng)
	var at := func(q: Array, lift := 0.0) -> Vector3: return Vector3(float(q[0]) - o.x, float(g.y(float(q[0]) - o.x, float(q[1]) - o.y)) + lift, float(q[1]) - o.y)
	_medians(k, d, g, bed, rng, clear)
	for q: Array in d.lamps:
		S.lamp(k, at.call(q), rng.randf() * TAU, float(q[2]), bool(q[3]))
	for q: Array in d.benches:
		S.bench(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[2]))), at.call(q, 0.03)), "bench_wood", "iron", rng.randi_range(-1, 7))
	for q: Array in d.bins:
		S.bin(k, at.call(q, 0.02), bool(q[2]))
	for l: Dictionary in d.lots:
		_lot(k, l, g, bed, rng, clear)
	for q: Array in d.shelters:  # [x, z, radius, sides, terrace]
		_shelter(k, at.call(q), float(q[2]), int(q[3]), g, rng, clear)
	Ship.build(k, d.ship, at.call(d.ship.at), rng, clear)
	_bridge(k, d.bridge, g)
	for q: Array in d.cranes:
		_crane(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[2]))), at.call(q)), float(q[3]))
	_beach(k, d.beach, g, rng, clear)
	# Kellaway garden: a bed inside the little loop and one round it
	var loop := PackedVector2Array()
	for q: Array in d.kellaway:
		loop.append(Vector2(float(q[0]) - o.x, float(q[1]) - o.y))
	var inner: PackedVector2Array = Geometry2D.offset_polygon(loop, -1.7)[0]
	var outer: PackedVector2Array = Geometry2D.offset_polygon(loop, 4.2)[0]
	var mid: PackedVector2Array = Geometry2D.offset_polygon(loop, 1.5)[0]
	bed.fill(outer[0] - Vector2(45, 45), outer[0] + Vector2(45, 45), 1.1, func(x: float, z: float) -> String:
		var p := Vector2(x, z)
		if Geometry2D.is_point_in_polygon(p, inner):
			return "rose"
		return "lilac" if Geometry2D.is_point_in_polygon(p, outer) and not Geometry2D.is_point_in_polygon(p, mid) else "")
	# stones along the shore
	for q: Array in d.stones:  # [x, z, r] from tools/yanney/measure_trees.py
		var r := float(q[2])
		Gardens.boulder(k, Vector3(float(q[0]) - o.x, maxf(float(g.y(float(q[0]) - o.x, float(q[1]) - o.y)), float(d.water_y) - g.zero - 0.25) + r * 0.12, float(q[1]) - o.y), r, rng, "rock_red" if rng.randf() < 0.3 else "rock", r > 0.5)
	# entrance sign: long brick wall with stone cap
	var e: Vector3 = at.call(d.entrance)
	k.frame = Transform3D(Basis(Vector3.UP, deg_to_rad(float(d.entrance[2]))), e)
	k.block(Vector3(-3.4, -0.4, -0.35), Vector3(3.4, 1.25, 0.35), "brick")
	k.block(Vector3(-3.55, 1.25, -0.45), Vector3(3.55, 1.38, 0.45), "stone", false)
	for s: float in [-1.0, 1.0]:
		k.block(Vector3(s * 3.8 - 0.55, -0.4, -0.55), Vector3(s * 3.8 + 0.55, 1.9, 0.55), "red_stone")
		k.block(Vector3(s * 3.8 - 0.65, 1.9, -0.65), Vector3(s * 3.8 + 0.65, 2.05, 0.65), "stone", false)
	var t := k.frame * Vector3(0, 0.72, 0.4)
	k.frame = Transform3D.IDENTITY
	SignMaker.make(k.root, {"text": "YANNEY HERITAGE PARK", "pos": [t.x, t.y, t.z], "yaw_deg": d.entrance[2], "size": 60, "style": "park_plaque", "visible_m": 90.0}, "Sign_entrance", "park_plaque")
	print("YANNEY: %d plants in the park's beds" % bed.count)
	return clear


# Planted beds in stone kerbs down the middle of the promenades, banner poles between them.
static func _medians(k: LandmarkKit, d: Dictionary, g: RefCounted, bed: RefCounted, rng: RandomNumberGenerator, clear: Array) -> void:
	var o: Vector2 = g.origin
	for m: Dictionary in d.medians:
		var a := Vector2(m.from[0], m.from[1]) - o
		var b := Vector2(m.to[0], m.to[1]) - o
		var dir := (b - a).normalized()
		var s := dir.orthogonal()
		var n := int(m.beds)
		var pitch := a.distance_to(b) / n
		var yaw := atan2(dir.x, dir.y)
		var hl := float(m.bed_m) * 0.5
		var hw := float(m.width) * 0.5
		for i in n:
			var c := a + dir * pitch * (i + 0.5)
			var y := float(g.y(c.x, c.y))
			var corner := func(u: float, v: float) -> Vector3:
				var p := c + dir * u + s * v
				return Vector3(p.x, float(g.y(p.x, p.y)), p.y)
			for e: Array in [[-hl, -hw, hl, -hw], [hl, -hw, hl, hw], [hl, hw, -hl, hw], [-hl, hw, -hl, -hw]]:
				var pa: Vector3 = corner.call(e[0], e[1])
				var pb: Vector3 = corner.call(e[2], e[3])
				var cuts := maxi(1, roundi(pa.distance_to(pb) / 1.2))
				for j in cuts:
					var q0 := pa.lerp(pb, float(j) / cuts)
					var q1 := pa.lerp(pb, float(j + 1) / cuts)
					S.bar(k, q0 + Vector3.UP * 0.1, q1 + Vector3.UP * 0.1, 0.24, "stone", 0.34)
			var q := [corner.call(-hl, -hw), corner.call(hl, -hw), corner.call(hl, hw), corner.call(-hl, hw)]
			for z in q.size():
				q[z] += Vector3.UP * 0.13
			k.quad(q[0], q[1], q[2], q[3], "mulch")
			k.quad(q[3], q[2], q[1], q[0], "mulch")
			k.box(Vector3(c.x, y + 0.0, c.y), Vector3(hw * 2.0 + 0.2, 0.5, hl * 2.0 + 0.2), "", yaw)
			clear.append([q[0].x, q[0].z, q[1].x, q[1].z, q[2].x, q[2].z, q[0].x, q[0].z, q[2].x, q[2].z, q[3].x, q[3].z])
			for j in int(hl * hw * 4.0 * 2.0):
				var p := c + dir * rng.randf_range(-hl + 0.25, hl - 0.25) + s * rng.randf_range(-hw + 0.3, hw - 0.3)
				bed.plant(bed.pick(str(m.mix), p.x, p.y), p.x, p.y, 0.95, float(g.y(p.x, p.y)) + 0.12)
			if i % 2 == 0:  # banner pole
				var p := c + dir * (hl + pitch * 0.5 - hl)
				var f := Vector3(p.x, float(g.y(p.x, p.y)), p.y)
				S.Smooth.lathe(k, Transform3D(Basis(), f), [[0.16, 0.0], [0.16, 0.1], [0.06, 0.2], [0.05, 4.6], [0.09, 4.68], [0.0, 4.78]], "iron", 10)
				S.Smooth.solid(k, Transform3D(Basis(), f + Vector3.UP * 2.3), Vector3(0.14, 4.6, 0.14))
				for sg: float in [-1.0, 1.0]:
					for hy: float in [4.4, 2.75]:
						S.bar(k, f + Vector3.UP * hy, f + Vector3(s.x, 0, s.y) * sg * 0.75 + Vector3.UP * hy, 0.03, "iron")
					if (i + int(sg)) % 4 != 1:
						var w := rng.randf_range(0.95, 1.55)
						WornTrim.bx(k, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)), f + Vector3(s.x, 0, s.y) * sg * 0.41 + Vector3.UP * (4.38 - w * 0.5)), Vector3(0.62, w, 0.012), "banner_blue" if sg > 0.0 else "banner_gold")


# Park shelter: round slab, dark green steel posts, faceted green roof with a lantern top, picnic tables.
static func _shelter(k: LandmarkKit, c: Vector3, r: float, n: int, g: RefCounted, rng: RandomNumberGenerator, clear: Array) -> void:
	for a in 16:
		c.y = maxf(c.y, float(g.y(c.x + cos(TAU * a / 16.0) * r, c.z + sin(TAU * a / 16.0) * r)))
	c.y += 0.08
	var solid := PackedVector3Array()
	S.ring(k, c, 0.0, r * 0.5, n, "path_c", solid)
	S.ring(k, c, r * 0.5, r + 0.3, n * 2, "path", solid)
	var edge := r + 1.2
	for i in n * 2:
		var p := func(a: float, rr: float, yy: float) -> Vector3: return Vector3(c.x + cos(a) * rr, yy, c.z + sin(a) * rr)
		var a0 := TAU * i / (n * 2)
		var a1 := TAU * (i + 1) / (n * 2)
		var q := [p.call(a0, r + 0.3, c.y), p.call(a1, r + 0.3, c.y), p.call(a1, edge, float(g.y(c.x + cos(a1) * edge, c.z + sin(a1) * edge)) - 0.05), p.call(a0, edge, float(g.y(c.x + cos(a0) * edge, c.z + sin(a0) * edge)) - 0.05)]
		k.quad(q[3], q[2], q[1], q[0], "path_edge")
		solid.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
		clear.append([c.x, c.z, q[2].x, q[2].z, q[3].x, q[3].z])
	k.trimesh(solid)
	var h := 2.75
	var rise := r * 0.42
	var ro := r + 0.75
	var top := c + Vector3.UP * (h + rise)
	for i in n:
		var a := TAU * (i + 0.5) / n
		var b := TAU * (i + 1.5) / n
		var d0 := Vector3(cos(a), 0, sin(a))
		var d1 := Vector3(cos(b), 0, sin(b))
		S.Smooth.lathe(k, Transform3D(Basis(), c + d0 * (r - 0.35)), [[0.16, 0.0], [0.16, 0.05], [0.09, 0.08], [0.09, h - 0.1], [0.14, h]], "park_green", 10)
		S.Smooth.solid(k, Transform3D(Basis(), c + d0 * (r - 0.35) + Vector3.UP * h * 0.5), Vector3(0.18, h, 0.18))
		S.bar(k, c + d0 * (r - 0.35) + Vector3.UP * h, c + d1 * (r - 0.35) + Vector3.UP * h, 0.12, "park_green", 0.2)
		S.bar(k, c + d0 * ro + Vector3.UP * (h - 0.16), top - Vector3.UP * 0.12, 0.09, "park_green", 0.14)
		var e0 := c + d0 * ro + Vector3.UP * (h - 0.1)
		var e1 := c + d1 * ro + Vector3.UP * (h - 0.1)
		S.seam_slope(k, e1, e0, top, top, "roof_green", "soffit", 0.42)
		k.trimesh(PackedVector3Array([e1, e0, top]))
	S.Smooth.lathe(k, Transform3D(Basis(), top - Vector3.UP * 0.1), [[0.5, 0.0], [0.42, 0.18], [0.08, 0.42], [0.05, 0.75], [0.0, 0.78]], "roof_green", n)
	var tables := 1 if r < 4.0 else 3
	for i in tables:
		var a := TAU * i / tables + 0.4
		var q := c + Vector3(cos(a), 0, sin(a)) * (0.0 if tables == 1 else r * 0.45)
		picnic(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q), i == 1)


# Picnic table: planks on a steel frame, benches on both sides; over = lying on its side.
static func picnic(k: LandmarkKit, xf: Transform3D, over := false) -> void:
	if over:
		xf = xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.75, 0))
	for i in 5:
		WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.75, -0.3 + i * 0.15)), Vector3(1.9, 0.04, 0.14), "bench_wood")
	for s: float in [-1.0, 1.0]:
		for i in 2:
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.45, s * (0.68 + i * 0.14))), Vector3(1.9, 0.04, 0.13), "bench_wood")
		S.bar(k, xf * Vector3(s * 0.7, 0.42, -0.85), xf * Vector3(s * 0.7, 0.42, 0.85), 0.05, "iron")
		S.bar(k, xf * Vector3(s * 0.7, 0.0, -0.6), xf * Vector3(s * 0.7, 0.73, 0.25), 0.05, "iron")
		S.bar(k, xf * Vector3(s * 0.7, 0.0, 0.6), xf * Vector3(s * 0.7, 0.73, -0.25), 0.05, "iron")
	S.Smooth.solid(k, xf * Transform3D(Basis(), Vector3(0, 0.38, 0)), Vector3(1.9, 0.76, 0.8))


# The footbridge between the two lakes: arched deck of planks on steel beams, picket rails, stone ends.
static func _bridge(k: LandmarkKit, b: Dictionary, g: RefCounted) -> void:
	var o: Vector2 = g.origin
	var a := Vector2(b.from[0], b.from[1]) - o
	var e := Vector2(b.to[0], b.to[1]) - o
	var ya := float(g.y(a.x, a.y)) + 0.08
	var ye := float(g.y(e.x, e.y)) + 0.08
	var w := float(b.width)
	var s := (e - a).normalized().orthogonal()
	var n := int(a.distance_to(e) / 1.5)
	var at := func(t: float, off: float, lift: float) -> Vector3:
		var p := a.lerp(e, t) + s * off
		return Vector3(p.x, lerpf(ya, ye, t) + sin(t * PI) * float(b.arch) + lift, p.y)
	var rails := [[], []]
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		k.ramp(at.call(t0, 0.0, 0.0), at.call(t1, 0.0, 0.0), w, 0.14, "")
		for j in 7:
			var u := lerpf(t0, t1, (j + 0.5) / 7.0)
			var p: Vector3 = at.call(u, 0.0, -0.03)
			WornTrim.bx(k, Transform3D(Basis(Vector3.UP, atan2((e - a).x, (e - a).y)), p), Vector3(w, 0.055, 1.5 / 7.0 - 0.012), "planks")
		for sg: float in [-1.0, 1.0]:
			S.bar(k, at.call(t0, sg * (w * 0.5 - 0.1), -0.25), at.call(t1, sg * (w * 0.5 - 0.1), -0.25), 0.14, "iron", 0.36)
	for i in n + 1:
		rails[0].append(at.call(float(i) / n, -w * 0.5 + 0.05, 0.0))
		rails[1].append(at.call(float(i) / n, w * 0.5 - 0.05, 0.0))
	for r: Array in rails:
		S.pickets(k, r, 1.05, "iron", 0.15, true, "iron_thin")
	for t: float in [0.0, 1.0]:
		for sg: float in [-1.0, 1.0]:
			var p: Vector3 = at.call(t, sg * (w * 0.5 + 0.35), 0.0)
			S.bx(k, p + Vector3.UP * 0.3, Vector3(0.7, 1.8, 0.7), "red_stone", 0.3, true)
			S.bx(k, p + Vector3.UP * 1.25, Vector3(0.84, 0.12, 0.84), "stone", 0.3)


# A bronze sandhill crane, h metres to the head.
static func _crane(k: LandmarkKit, xf: Transform3D, h: float) -> void:
	var m := "bronze"
	k.box(xf.origin + Vector3.UP * 0.12, Vector3(0.9, 0.34, 0.7), "stone", xf.basis.get_euler().y)
	var up := 0.29
	for s: float in [-0.07, 0.07]:
		S.Smooth.tube(k, xf * Vector3(s, up, 0.05), xf * Vector3(s, up + h * 0.24, -0.02), 0.013, m, 6)
		S.Smooth.tube(k, xf * Vector3(s, up + h * 0.24, -0.02), xf * Vector3(s, up + h * 0.48, 0.05), 0.017, m, 6)
	var b := xf * Transform3D(Basis(Vector3.RIGHT, -1.25), Vector3(0, up + h * 0.55, 0.0))
	S.Smooth.lathe(k, b, [[0.0, -h * 0.24], [0.06, -h * 0.2], [0.13, -h * 0.06], [0.14, h * 0.03], [0.09, h * 0.13], [0.045, h * 0.19], [0.0, h * 0.2]], m, 12)
	for i in 5:  # bustle of tail feathers
		S.bar(k, xf * Vector3((i - 2) * 0.035, up + h * 0.56, 0.18), xf * Vector3((i - 2) * 0.06, up + h * 0.36, 0.44), 0.035, m, 0.012)
	var prev := xf * Vector3(0, up + h * 0.6, -h * 0.15)
	for i in range(1, 9):
		var t := i / 8.0
		var p := xf * Vector3(0, up + h * (0.6 + 0.38 * t), -h * 0.15 - 0.1 * sin(t * PI * 1.35) * h)
		S.Smooth.tube(k, prev, p, lerpf(0.045, 0.026, t), m, 8)
		prev = p
	S.Smooth.soft_box(k, Transform3D(xf.basis, prev), Vector3(0.07, 0.075, 0.13), 0.03, m)
	S.Smooth.tube(k, prev + xf.basis * Vector3(0, 0, -0.05), prev + xf.basis * Vector3(0, -0.03, -0.27), 0.012, m, 6)


static func _beach(k: LandmarkKit, b: Dictionary, g: RefCounted, rng: RandomNumberGenerator, clear: Array) -> void:
	var o: Vector2 = g.origin
	var poly := PackedVector2Array()
	for q: Array in b.outline:
		poly.append(Vector2(q[0], q[1]))
	for ix in range(int(b.box[0]), int(b.box[2]), 2):
		for iz in range(int(b.box[1]), int(b.box[3]), 2):
			var n := 0
			for c: Array in [[0, 0], [2, 0], [2, 2], [0, 2]]:
				n += int(Geometry2D.is_point_in_polygon(Vector2(ix + c[0], iz + c[1]), poly))
			if n < 2:
				continue
			var q := []
			for c: Array in [[0, 0], [2, 0], [2, 2], [0, 2]]:
				q.append(Vector3(ix + c[0] - o.x, float(g.y(ix + c[0] - o.x, iz + c[1] - o.y)) + 0.05, iz + c[1] - o.y))
			k.quad(q[0], q[3], q[2], q[1], "sand")
			clear.append([q[0].x, q[0].z, q[1].x, q[1].z, q[2].x, q[2].z, q[0].x, q[0].z, q[2].x, q[2].z, q[3].x, q[3].z])
	var p := Vector3(float(b.chair[0]) - o.x, 0, float(b.chair[1]) - o.y)
	p.y = float(g.y(p.x, p.z)) + 0.05
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(b.chair[2]))), p)  # lifeguard's high chair
	for sx: float in [-0.5, 0.5]:
		S.bar(k, xf * Vector3(sx * 1.5, 0, -0.8), xf * Vector3(sx, 1.9, -0.3), 0.1, "white_board")
		S.bar(k, xf * Vector3(sx * 1.5, 0, 0.8), xf * Vector3(sx, 2.7, 0.35), 0.1, "white_board")
		S.bar(k, xf * Vector3(sx * 1.25, 0.8, -0.6), xf * Vector3(sx * 1.25, 0.8, 0.65), 0.08, "white_board")
	for i in 5:
		S.bar(k, xf * Vector3(-0.72 + i * 0.05, 0.3 + i * 0.36, -0.74 + i * 0.1), xf * Vector3(0.72 - i * 0.05, 0.3 + i * 0.36, -0.74 + i * 0.1), 0.06, "white_board")
	WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 1.88, 0.0)), Vector3(1.1, 0.06, 0.7), "white_board")
	WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 2.35, 0.36)), Vector3(1.1, 0.7, 0.05), "paint_red")
	S.Smooth.solid(k, xf * Transform3D(Basis(), Vector3(0, 1.2, 0)), Vector3(1.4, 2.4, 1.4))
	for i in 6:  # sun loungers and parasols nobody came back for
		var q := Vector3(float(b.loungers[i][0]) - o.x, 0, float(b.loungers[i][1]) - o.y)
		q.y = float(g.y(q.x, q.z)) + 0.05
		var lx := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)), q)
		for j in 6:
			WornTrim.bx(k, lx * Transform3D(Basis(), Vector3(0, 0.3, -0.6 + j * 0.2)), Vector3(0.62, 0.03, 0.17), "white_board")
		for j in 4:
			WornTrim.bx(k, lx * Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 0.38 + j * 0.13, 0.62 + j * 0.13)), Vector3(0.62, 0.03, 0.17), "white_board")
		for sx: float in [-0.3, 0.3]:
			S.bar(k, lx * Vector3(sx, 0.27, -0.7), lx * Vector3(sx, 0.27, 0.6), 0.05, "white_board")
			for z: float in [-0.6, 0.5]:
				S.bar(k, lx * Vector3(sx, 0, z), lx * Vector3(sx, 0.27, z), 0.05, "white_board")
		if i % 2 == 0:
			var fold := Transform3D(Basis(Vector3.UP, i) * Basis(Vector3.RIGHT, 0.12 if i != 2 else 1.4), q + Vector3(1.0, 0.0 if i != 2 else 0.9, 0.2))
			S.Smooth.tube(k, fold * Vector3(0, 0, 0), fold * Vector3(0, 2.3, 0), 0.025, "iron", 8)
			S.Smooth.lathe(k, fold, [[1.25, 1.75], [1.2, 1.82], [0.6, 2.12], [0.0, 2.25]], ["paint_red", "paint_blue", "paint_yellow"][i / 2], 8)
			S.Smooth.lathe(k, fold, [[0.0, 2.22], [0.6, 2.09], [1.2, 1.79]], "drape", 8)


# A car park: worn slabs on the drawn ground, faded stall lines, weeds where the joints opened.
static func _lot(k: LandmarkKit, l: Dictionary, g: RefCounted, bed: RefCounted, rng: RandomNumberGenerator, clear: Array) -> void:
	var o: Vector2 = g.origin
	var poly := PackedVector2Array()
	var mid := Vector2.ZERO
	for q: Array in l.outline:
		poly.append(Vector2(q[0], q[1]))
		mid += Vector2(q[0], q[1]) / l.outline.size()
	var box := Rect2(mid, Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var solid := PackedVector3Array()
	var up := func(p: Vector2, lift: float) -> Vector3: return Vector3(p.x - o.x, float(g.y(p.x - o.x, p.y - o.y)) + lift, p.y - o.y)
	for i in range(floori(box.position.x / 4.0), ceili(box.end.x / 4.0)):
		for j in range(floori(box.position.y / 4.0), ceili(box.end.y / 4.0)):
			var c := Vector2(i, j) * 4.0
			k.piece = rng.randf()
			if Geometry2D.is_point_in_polygon(c, poly) and Geometry2D.is_point_in_polygon(c + Vector2(4, 0), poly) and Geometry2D.is_point_in_polygon(c + Vector2(4, 4), poly) and Geometry2D.is_point_in_polygon(c + Vector2(0, 4), poly):
				var q := [up.call(c, 0.06), up.call(c + Vector2(0, 4), 0.06), up.call(c + Vector2(4, 4), 0.06), up.call(c + Vector2(4, 0), 0.06)]
				k.quad(q[0], q[1], q[2], q[3], "path")
				solid.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
				clear.append([q[0].x, q[0].z, q[1].x, q[1].z, q[2].x, q[2].z, q[0].x, q[0].z, q[2].x, q[2].z, q[3].x, q[3].z])
				continue
			for t: PackedVector2Array in [PackedVector2Array([c, c + Vector2(4, 0), c + Vector2(4, 4)]), PackedVector2Array([c, c + Vector2(4, 4), c + Vector2(0, 4)])]:
				for piece: PackedVector2Array in Geometry2D.intersect_polygons(t, poly):
					var idx := Geometry2D.triangulate_polygon(piece)
					for n in range(0, idx.size(), 3):
						var q := [up.call(piece[idx[n]], 0.06), up.call(piece[idx[n + 1]], 0.06), up.call(piece[idx[n + 2]], 0.06)]
						k.tri(q[0], q[1], q[2], "path")
						solid.append_array(q)
						clear.append([q[0].x, q[0].z, q[1].x, q[1].z, q[2].x, q[2].z])
	k.piece = -1.0
	k.trimesh(solid)
	var dir := Vector2(l.dir[0], l.dir[1]).normalized()
	var s := dir.orthogonal()
	for r: float in l.rows:
		for i in range(-24, 25):
			var a := mid + dir * (i * 2.75) + s * r
			var b := a + s * 5.0
			if rng.randf() < 0.12 or not Geometry2D.is_point_in_polygon(a, poly) or not Geometry2D.is_point_in_polygon(b, poly):
				continue
			for n in 3:
				var p0: Vector3 = up.call(a.lerp(b, n / 3.0) - dir * 0.05, 0.068)
				var p1: Vector3 = up.call(a.lerp(b, (n + 1) / 3.0) - dir * 0.05, 0.068)
				var w := Vector3(dir.x, 0, dir.y) * 0.1
				k.quad(p0, p1, p1 + w, p0 + w, "line_paint")
	for i in int(box.get_area() * 0.012):
		var p := (Vector2(rng.randi_range(0, 60), rng.randi_range(0, 60)) / 60.0 * box.size + box.position)
		p = Vector2(roundf(p.x / 4.0) * 4.0 + rng.randf_range(-0.08, 0.08), p.y) if i % 2 == 0 else Vector2(p.x, roundf(p.y / 4.0) * 4.0 + rng.randf_range(-0.08, 0.08))
		if Geometry2D.is_point_in_polygon(p, poly):
			bed.plant(bed.pick("wild", p.x, p.y), p.x - o.x, p.y - o.y, rng.randf_range(0.3, 0.7))
