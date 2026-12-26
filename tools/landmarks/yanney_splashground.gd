# YanneySplashground - builds the Yanney Park Splashground into a LandmarkKit. D-219 from photos and the aerial: a pale concrete pad of three joined lobes with
# faded blue circles, the four rainbow arches, two trees of tipping buckets, spray posts and ground jets, a water cannon, benches; dry for five years: silt and
# leaves in the low middle, weeds in the joints, flaked paint, one arch down. Green shelter beside it: yanney_park.gd.
# Origin = pad centre on the ground. Depends on: LandmarkKit, park_shapes.gd, smooth_kit.gd, bed_planter.gd.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")
const Planter := preload("res://tools/landmarks/yanney/bed_planter.gd")


static func build(k: LandmarkKit, d: Dictionary, _palettes: Dictionary, rng: RandomNumberGenerator) -> void:
	var lobes := []
	for q: Array in d.lobes:  # [x, z, rx, rz, turn deg]
		var o := PackedVector2Array()
		for i in 40:
			o.append(Vector2(q[0], q[1]) + Vector2(cos(TAU * i / 40.0) * float(q[2]), sin(TAU * i / 40.0) * float(q[3])).rotated(deg_to_rad(q[4])))
		lobes.append(o)
	var out: PackedVector2Array = lobes[0]
	for i in range(1, lobes.size()):
		out = Geometry2D.merge_polygons(out, lobes[i])[0]
	var y := 0.08
	var solid := PackedVector3Array()
	# slabs of 2.4 m cut to the outline
	var lo := out[0]
	var hi := out[0]
	for p in out:
		lo = lo.min(p)
		hi = hi.max(p)
	var x := lo.x
	while x < hi.x:
		var z := lo.y
		while z < hi.y:
			var cell := PackedVector2Array([Vector2(x, z), Vector2(x + 2.39, z), Vector2(x + 2.39, z + 2.39), Vector2(x, z + 2.39)])
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(cell, out):
				k.piece = rng.randf()
				if piece.size() == 4 and absf((piece[2] - piece[0]).length() - 3.38) < 0.02:
					k.quad(Vector3(x, y, z + 2.39), Vector3(x + 2.39, y, z + 2.39), Vector3(x + 2.39, y, z), Vector3(x, y, z), "path")
				else:
					var idx := Geometry2D.triangulate_polygon(piece)
					for t in range(0, idx.size(), 3):
						k.tri(Vector3(piece[idx[t]].x, y, piece[idx[t]].y), Vector3(piece[idx[t + 1]].x, y, piece[idx[t + 1]].y), Vector3(piece[idx[t + 2]].x, y, piece[idx[t + 2]].y), "path")
				k.piece = -1.0
			z += 2.4
		x += 2.4
	var all := Geometry2D.triangulate_polygon(out)
	for t in all:
		solid.append(Vector3(out[t].x, y, out[t].y))
	for i in out.size():
		var a := out[i]
		var b := out[(i + 1) % out.size()]
		var n := (b - a).orthogonal().normalized() * 0.5
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n, out):
			n = -n
		var q := [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x + n.x, -0.06, b.y + n.y), Vector3(a.x + n.x, -0.06, a.y + n.y)]
		k.quad(q[0], q[1], q[2], q[3], "path_edge")
		k.quad(q[3], q[2], q[1], q[0], "path_edge")
		solid.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	k.trimesh(solid)
	for q: Array in d.circles:  # painted rounds [x, z, r, material]
		k.piece = rng.randf()
		k.disc(Vector3(q[0], y + 0.006, q[1]), float(q[2]), str(q[3]), 28)
		k.piece = -1.0
	_arches(k, d, y)
	for q: Array in d.buckets:
		_bucket_tree(k, Vector3(q[0], y, q[1]), float(q[2]), rng)
	for q: Array in d.posts:  # spray posts [x, z, h, material]
		var p := Vector3(q[0], y, q[1])
		S.Smooth.lathe(k, Transform3D(Basis(), p), [[0.2, 0.0], [0.2, 0.03], [0.11, 0.05], [0.11, float(q[2]) - 0.25], [0.17, float(q[2]) - 0.2], [0.17, float(q[2]) - 0.05], [0.0, float(q[2])]], str(q[3]), 14)
		S.Smooth.lathe(k, Transform3D(Basis(), p), [[0.118, float(q[2]) * 0.5], [0.118, float(q[2]) * 0.5 + 0.14]], "paint_yellow", 14)
		S.Smooth.solid(k, Transform3D(Basis(), p + Vector3.UP * float(q[2]) * 0.5), Vector3(0.25, float(q[2]), 0.25))
	for i in 14:  # ground jets
		var a := TAU * i / 14.0
		var p := Vector3(cos(a) * 4.6 + float(d.circles[0][0]), y, sin(a) * 4.6 + float(d.circles[0][1]))
		S.Smooth.lathe(k, Transform3D(Basis(), p), [[0.09, 0.0], [0.09, 0.012], [0.03, 0.014], [0.0, 0.006]], "steel", 10)
	for q: Array in d.benches:
		S.bench(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[2]))), Vector3(q[0], 0.02, q[1])), "bench_wood", "iron", rng.randi_range(-1, 7))
	S.bin(k, Vector3(d.bin[0], 0.02, d.bin[1]), true)
	var bed := Planter.new(k, func(_x: float, _z: float) -> float: return 0.0, rng)
	for i in 70:  # weeds along the edge and in the joints
		var p := out[rng.randi_range(0, out.size() - 1)] + Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7))
		bed.plant(bed.pick("wild", p.x * 3.0, p.y * 3.0), p.x, p.y, rng.randf_range(0.4, 0.8))
	var at := Vector3(d.sign[0], 1.1, d.sign[1])
	SignMaker.make(k.root, {"text": "SPLASHGROUND\nNo running. No diving.\nNo water.", "pos": [at.x, at.y, at.z], "yaw_deg": d.sign[2], "size": 20, "style": "park_plaque", "visible_m": 45.0}, "Sign_splash", "park_plaque")


# Rainbow: red, yellow, green, blue pipes one inside the other; the red one has come off its foot and leans.
static func _arches(k: LandmarkKit, d: Dictionary, y: float) -> void:
	var a: Dictionary = d.arches
	var cols := ["paint_red", "paint_yellow", "paint_green", "paint_blue"]
	for g: Array in a.at:  # [x, z, yaw, lean of the first]
		for i in 4:
			var r := float(a.r) - i * 0.33
			var lean := deg_to_rad(float(g[3])) if i == 0 else 0.0
			var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(g[2]))) * Basis(Vector3.RIGHT, lean), Vector3(g[0], y, g[1]))
			var prev := Vector3.INF
			for j in 21:
				var t := PI * j / 20.0
				var p := xf * Vector3(cos(t) * r, sin(t) * r * 1.02, i * 0.1)
				if prev != Vector3.INF:
					S.Smooth.tube(k, prev, p, 0.075, cols[i], 10)
				prev = p
			for s: float in [-1.0, 1.0]:
				S.Smooth.lathe(k, Transform3D(Basis(), xf * Vector3(s * r, 0, i * 0.1)), [[0.16, 0.0], [0.16, 0.03], [0.08, 0.04]], "steel", 10)
				S.Smooth.solid(k, xf * Transform3D(Basis(), Vector3(s * r, 0.8, i * 0.1)), Vector3(0.16, 1.6, 0.16))


static func _bucket_tree(k: LandmarkKit, at: Vector3, h: float, rng: RandomNumberGenerator) -> void:
	S.Smooth.lathe(k, Transform3D(Basis(), at), [[0.26, 0.0], [0.26, 0.04], [0.12, 0.06], [0.11, h], [0.17, h + 0.05], [0.0, h + 0.2]], "paint_teal", 14)
	S.Smooth.solid(k, Transform3D(Basis(), at + Vector3.UP * h * 0.5), Vector3(0.24, h, 0.24))
	var cols := ["paint_red", "paint_blue", "paint_yellow", "paint_green"]
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var o := Vector3(cos(a), 0, sin(a))
		var tip := at + Vector3.UP * (h + 0.15) + o * 1.35
		S.Smooth.tube(k, at + Vector3.UP * (h - 0.3), at + Vector3.UP * (h + 0.1) + o * 0.7, 0.05, "paint_teal", 8)
		S.Smooth.tube(k, at + Vector3.UP * (h + 0.1) + o * 0.7, tip, 0.05, "paint_teal", 8)
		if i == 2:
			continue  # this bucket fell: it lies on the pad
		var b := Basis(o.cross(Vector3.UP).normalized(), rng.randf_range(0.0, 1.9))
		S.Smooth.lathe(k, Transform3D(b, tip - Vector3.UP * 0.1), [[0.0, -0.5], [0.2, -0.5], [0.31, 0.04], [0.33, 0.06], [0.29, 0.05], [0.18, -0.46], [0.0, -0.46]], cols[i], 16)
	S.Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, 1.75), at + Vector3(1.4, 0.3, 0.8)), [[0.0, -0.3], [0.2, -0.3], [0.31, 0.24], [0.33, 0.26], [0.29, 0.25], [0.18, -0.26], [0.0, -0.26]], cols[2], 16)
