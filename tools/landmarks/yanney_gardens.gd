# YanneyGardens - builds The Gardens at Yanney Park into a LandmarkKit. D-219: on their real place and plan, traced from the USGS aerial photo
# (data/landmarks/yanney_garden_plan.json, tools/yanney/trace_park.py): curving pale concrete paths, the four rose loops, the lawn, the seven themed gardens as
# dense drifts of flowers, the wide promenade, the round labyrinth plaza with its pergola; five giant red glass poppies, two butterflies; the pavilion on the north side
# (yanney_pavilion.gd). Five years wild: grasses and seed heads between the flowers, dry plants, weeds in the joints. Everything lies on the drawn ground.
# Depends on: LandmarkKit, yanney/{park_shapes,park_ground,bed_planter}.gd, yanney_pavilion.gd, SignMaker.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")
const Ground := preload("res://tools/landmarks/yanney/park_ground.gd")
const Planter := preload("res://tools/landmarks/yanney/bed_planter.gd")
const Pavilion := preload("res://tools/landmarks/yanney_pavilion.gd")
const Smooth := preload("res://tools/landmarks/smooth_kit.gd")

static var _segs := {}  # Vector2i (4 m) -> [[a, b, half width], ...] of the paths


# Returns {"plants": [[kind, x, z], ...], "clear": [[x, z, ...] triangles], both local}.
static func build(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var plan := DataLoader.load_json("res://data/landmarks/yanney_garden_plan.json")
	var g := Ground.new("yanney_gardens")
	var gy := g.y
	var out := {"plants": [], "clear": []}
	k.cell_m = float(d.block_m)
	var bed := Planter.new(k, gy, rng)
	_segs = {}
	for p: Dictionary in plan.paths:
		var pts: Array = p.pts.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
		var line := S.curve(pts, 1.5, bool(p.closed))
		S.path(k, line, float(p.w), gy, "path", "path_edge", 0.07)
		for i in line.size() - 1:
			_note(line[i], line[i + 1], float(p.w) * 0.5)
			_clear_strip(out.clear, line[i], line[i + 1], float(p.w) + 0.6)
	var outline := _poly(plan.outline)
	var lawns: Array = plan.lawns.map(func(l: Array) -> PackedVector2Array: return _poly(l))
	var gardens: Array = plan.gardens
	var pl := Vector2(plan.plaza.at[0], plan.plaza.at[1])
	var borders := []
	for b: Dictionary in plan.borders:
		borders.append([S.curve(b.pts.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])), 3.0), float(b.w) * 0.5])
	# what a point is: "" = path, lawn or outside; else the mix that grows there
	var what := func(x: float, z: float) -> String:
		var p := Vector2(x, z)
		if near_path(p, 0.16) or p.distance_to(pl) < float(plan.plaza.r) + 0.3:
			return ""
		if Geometry2D.is_point_in_polygon(p, outline):
			for l: PackedVector2Array in lawns:
				if Geometry2D.is_point_in_polygon(p, l):
					return ""
			var best := "border"
			var bd := 1.0
			for q: Dictionary in gardens:
				var t := p.distance_to(Vector2(q.at[0], q.at[1])) / float(q.r)
				if t < bd + 0.5:
					bd = t - 0.5
					best = str(q.id)
			return best
		for b: Array in borders:
			var line: PackedVector2Array = b[0]
			for i in line.size() - 1:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) < float(b[1]):
					return "border"
		return ""
	_soil(k, g, what, out.clear)
	bed.fill(Vector2(-80, -45), Vector2(85, 100), float(bed.cfg.density), what)
	_plaza(k, g, pl, float(plan.plaza.r), rng, out.clear)
	for q: Array in d.poppies:
		_poppy(k, Vector3(q[0], gy.call(q[0], q[1]), q[1]), float(q[2]), float(q[3]), rng, int(q[4]))
	for q: Array in d.butterflies:
		_butterfly(k, Vector3(q[0], gy.call(q[0], q[1]), q[1]), float(q[2]), float(q[3]), str(q[4]))
	for q: Dictionary in gardens:  # name plates on posts beside the paths
		var at: Array = d.plates[str(q.id)]
		SignMaker.make(k.root, {"text": str(q.name), "pos": [at[0], float(gy.call(at[0], at[1])) + 0.85, at[1]], "yaw_deg": at[2], "size": 15, "style": "park_plaque",
			"visible_m": 35.0}, "Sign_" + str(q.id), "park_plaque")
	for q: Array in d.planters:
		_planter_box(k, Vector3(q[0], gy.call(q[0], q[1]), q[1]), deg_to_rad(float(q[2])), rng, bed)
	for q: Array in d.lamps:
		S.lamp(k, Vector3(q[0], gy.call(q[0], q[1]), q[1]), rng.randf() * TAU, float(q[2]), bool(q[3]))
	for q: Array in d.benches:
		S.bench(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[2]))), Vector3(q[0], float(gy.call(q[0], q[1])) + 0.05, q[1])), "bench_wood", "iron", rng.randi_range(-1, 7))
	for q: Array in d.rocks:
		var r := float(q[2])
		boulder(k, Vector3(q[0], float(gy.call(q[0], q[1])) + r * 0.2, q[1]), r, rng, "rock", true)
	Pavilion.build(k, d.pavilion, g, rng, bed, out.clear)
	for q: Array in d.trees:
		out.plants.append(q)
	print("YANNEY: %d bedding plants" % bed.count)
	return out


static func _poly(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q: Array in a:
		p.append(Vector2(q[0], q[1]))
	return p


static func _note(a: Vector2, b: Vector2, half: float) -> void:
	for gx in range(floori((minf(a.x, b.x) - 3.0) / 4.0), floori((maxf(a.x, b.x) + 3.0) / 4.0) + 1):
		for gz in range(floori((minf(a.y, b.y) - 3.0) / 4.0), floori((maxf(a.y, b.y) + 3.0) / 4.0) + 1):
			var key := Vector2i(gx, gz)
			if not _segs.has(key):
				_segs[key] = []
			_segs[key].append([a, b, half])


static func near_path(p: Vector2, pad: float) -> bool:
	for s: Array in _segs.get(Vector2i(floori(p.x / 4.0), floori(p.y / 4.0)), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) < float(s[2]) + pad:
			return true
	return false


static func _clear_strip(out: Array, a: Vector2, b: Vector2, w: float) -> void:
	var s := (b - a).normalized().orthogonal() * w * 0.5
	var e := (b - a).normalized() * 0.4
	var q := [a + s - e, b + s + e, b - s + e, a - s - e]
	out.append([q[0].x, q[0].y, q[1].x, q[1].y, q[2].x, q[2].y, q[0].x, q[0].y, q[2].x, q[2].y, q[3].x, q[3].y])


# Mulch under the beds (gravel in the dry garden): 1 m squares on the drawn ground, a little proud of it.
static func _soil(k: LandmarkKit, g: RefCounted, what: Callable, clear: Array) -> void:
	var o: Vector2 = g.origin
	for iz in range(-46, 101):
		for ix in range(-81, 86):
			var x := floorf(o.x + ix) - o.x
			var z := floorf(o.y + iz) - o.y
			var n := 0
			var mix := ""
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 1], [0.5, 0.5]]:
				var m := str(what.call(x + c[0], z + c[1]))
				if m != "":
					n += 1
					mix = m
			if n < 2:
				continue
			var q := []
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				q.append(Vector3(x + c[0], float(g.y(x + c[0], z + c[1])) + 0.035, z + c[1]))
			k.quad(q[0], q[3], q[2], q[1], "gravel" if mix == "xeriscape" else "mulch")
			clear.append([x, z, x + 1, z, x + 1, z + 1, x, z, x + 1, z + 1, x, z + 1])


static func _plaza(k: LandmarkKit, g: RefCounted, c: Vector2, r: float, rng: RandomNumberGenerator, clear: Array) -> void:
	var y := float(g.y(c.x, c.y)) + 0.1
	for a in 24:  # high enough everywhere
		y = maxf(y, float(g.y(c.x + cos(TAU * a / 24.0) * r, c.y + sin(TAU * a / 24.0) * r)) + 0.06)
	var solid := PackedVector3Array()
	var at := Vector3(c.x, y, c.y)
	# the memorial labyrinth: brick lines set flush, each open where the walk turns
	var n := 8
	S.ring(k, at, 0.0, 1.1, 8, "stone", solid)
	for i in n:
		var r0 := 1.1 + (r - 1.1) * i / n
		var r1 := 1.1 + (r - 1.1) * (i + 1) / n
		S.ring(k, at, r0 + 0.15, r1, 18 + i * 5, "path" if i % 2 == 0 else "path_c", solid)
		var gap := deg_to_rad(24.0)
		var from := deg_to_rad(90.0 + (14.0 if i % 2 == 0 else -14.0)) + gap * 0.5
		S.ring(k, at, r0, r0 + 0.15, 40 + i * 8, "brick_pave", solid, from, from + TAU - gap)
		S.ring(k, at, r0, r0 + 0.15, 2, "path", solid, from - gap, from)
	for i in 48:
		var d0 := Vector2(cos(TAU * i / 48.0), sin(TAU * i / 48.0))
		var d1 := Vector2(cos(TAU * (i + 1) / 48.0), sin(TAU * (i + 1) / 48.0))
		var e := r + 1.2
		var p := [at + Vector3(d0.x, 0, d0.y) * r, at + Vector3(d1.x, 0, d1.y) * r, Vector3(c.x + d1.x * e, float(g.y(c.x + d1.x * e, c.y + d1.y * e)) - 0.03, c.y + d1.y * e),
			Vector3(c.x + d0.x * e, float(g.y(c.x + d0.x * e, c.y + d0.y * e)) - 0.03, c.y + d0.y * e)]
		k.quad(p[3], p[2], p[1], p[0], "path_b")
		solid.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
		clear.append([c.x, c.y, p[2].x, p[2].z, p[3].x, p[3].z])
	k.trimesh(solid)
	# pergola on the north-east side, half its slats gone, benches under it
	for i in 5:
		var a := deg_to_rad(-78.0 + 17.0 * i)
		for rr: float in [6.3, 8.6]:
			S.bx(k, at + Vector3(cos(a) * rr, 1.35, sin(a) * rr), Vector3(0.2, 2.7, 0.2), "timber", -a, true)
			S.bx(k, at + Vector3(cos(a) * rr, 0.15, sin(a) * rr), Vector3(0.36, 0.3, 0.36), "stone", -a)
		S.bar(k, at + Vector3(cos(a) * 5.7, 2.92, sin(a) * 5.7), at + Vector3(cos(a) * 9.2, 2.92, sin(a) * 9.2), 0.09, "timber", 0.24)
		if i < 4:
			var b := a + deg_to_rad(17.0)
			for rr: float in [6.3, 8.6]:
				S.bar(k, at + Vector3(cos(a) * rr, 2.76, sin(a) * rr), at + Vector3(cos(b) * rr, 2.76, sin(b) * rr), 0.12, "timber", 0.18)
			for j in 9:
				if rng.randf() < 0.3:
					continue
				var t := lerpf(5.8, 9.1, j / 8.0)
				S.bar(k, at + Vector3(cos(a) * t, 3.07, sin(a) * t), at + Vector3(cos(b) * t, 3.07 - (0.25 if rng.randf() < 0.12 else 0.0), sin(b) * t), 0.05, "timber", 0.07)
			if i % 2 == 0:
				var m := (a + b) * 0.5
				S.bench(k, Transform3D(Basis(Vector3.UP, atan2(-cos(m), -sin(m))), at + Vector3(cos(m) * 7.9, 0, sin(m) * 7.9)), "bench_wood", "iron", rng.randi_range(-1, 7))


# "Luminous": poppy as tall as a house on a bent green stem: cupped red glass petals, dark heart with yellow stamens. lost = petals broken off.
static func _poppy(k: LandmarkKit, base: Vector3, h: float, lean: float, rng: RandomNumberGenerator, lost: int) -> void:
	var dir := Vector3(cos(lean), 0, sin(lean))
	var prev := base - Vector3.UP * 0.2
	for i in range(1, 11):
		var t := i / 10.0
		var p := base + Vector3.UP * h * t + dir * (0.55 * t * t + 0.12 * sin(t * PI * 2.0))
		Smooth.tube(k, prev, p, lerpf(0.095, 0.05, t), "poppy_stem", 8)
		prev = p
	Smooth.lathe(k, Transform3D(Basis(), base), [[0.5, -0.1], [0.5, 0.06], [0.16, 0.1], [0.12, 0.3]], "poppy_stem", 14)
	Smooth.solid(k, Transform3D(Basis(), base + Vector3.UP * h * 0.5), Vector3(0.22, h, 0.22))
	for i in 3:  # long torn leaves low on the stem
		var a := lean + TAU * i / 3.0 + 0.6
		var o := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-o.z, 0, o.x)
		var row := []
		for j in 7:
			var t := j / 6.0
			row.append([base + Vector3.UP * (0.25 + 1.5 * t - 1.0 * t * t * t) + o * 1.15 * t, 0.17 * sin(PI * minf(0.97, t * 0.9 + 0.08))])
		for j in 6:
			for sg: float in [-1.0, 1.0]:
				var q := [row[j][0], row[j][0] + s * sg * float(row[j][1]) + Vector3.UP * 0.05, row[j + 1][0] + s * sg * float(row[j + 1][1]) + Vector3.UP * 0.05, row[j + 1][0]]
				two_sided(k, q, "poppy_stem")
	var n := (dir * 0.75 + Vector3.UP).normalized()
	var u := n.cross(Vector3.UP).normalized()
	var v := n.cross(u)
	Smooth.lathe(k, Transform3D(Basis(u, n, u.cross(n)), prev), [[0.05, -0.1], [0.16, 0.0], [0.2, 0.12], [0.17, 0.24], [0.0, 0.3]], "paint_dark", 12)
	for i in 14:
		var a := TAU * i / 14.0
		var p := prev + n * 0.1 + (u * cos(a) + v * sin(a)) * 0.2
		S.bar(k, p, p + n * 0.26 + (u * cos(a) + v * sin(a)) * 0.12, 0.022, "poppy_yellow")
	for i in 6:
		if i < lost:
			continue
		var inner := i % 2 == 1
		var am := TAU * i / 6.0 + rng.randf_range(-0.08, 0.08)
		var big := h * (0.17 if inner else 0.2)
		var rows := []
		for a in 9:
			var line := []
			var side := (a / 8.0 - 0.5) * 2.0
			for t_ in 7:
				var t := t_ / 6.0
				var ang := am + side * 0.72 * (0.4 + 0.75 * t - 0.35 * t * t)
				var rad := big * sin(minf(t, 1.0) * 1.35) * (1.0 - 0.13 * side * side * t)
				var lift := big * (0.15 + (0.62 if inner else 0.42) * t * t) + 0.035 * sin(a * 2.3 + i) * t
				line.append(prev + n * (lift + 0.02 - 0.1) + (u * cos(ang) + v * sin(ang)) * (rad + 0.08))
			rows.append(line)
		for a in 8:
			for t in 6:
				two_sided(k, [rows[a][t], rows[a + 1][t], rows[a + 1][t + 1], rows[a][t + 1]], "poppy_glass" if t < 5 else "poppy_rim")


static func two_sided(k: LandmarkKit, q: Array, mat: String) -> void:
	var n: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[2] as Vector3) - (q[0] as Vector3)).normalized()
	if n == Vector3.ZERO:
		n = ((q[2] as Vector3) - (q[0] as Vector3)).cross((q[3] as Vector3) - (q[0] as Vector3)).normalized()
	Smooth.quad(k, q, [n, n, n, n], mat)
	Smooth.quad(k, q, [-n, -n, -n, -n], mat)


# Steel butterfly on a curled stem, about 1.6 m across: dark frame, painted cells standing proud on both faces.
static func _butterfly(k: LandmarkKit, base: Vector3, h: float, yaw: float, colour: String) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, -0.5), base + Vector3.UP * h)
	var prev := base - Vector3.UP * 0.2
	for i in range(1, 9):
		var t := i / 8.0
		var p := base + Vector3(sin(t * 5.0) * 0.16, h * t, cos(t * 5.0) * 0.16 - 0.16)
		Smooth.tube(k, prev, p, 0.035, "iron", 6)
		prev = p
	Smooth.solid(k, Transform3D(Basis(), base + Vector3.UP * h * 0.5), Vector3(0.15, h, 0.15))
	S.bar(k, xf * Vector3(0, -0.35, 0), xf * Vector3(0, 0.3, 0), 0.07, "iron")
	for s: float in [-1.0, 1.0]:
		S.bar(k, xf * Vector3(0, 0.3, 0), xf * Vector3(s * 0.2, 0.62, 0.1), 0.012, "iron")
		var fold := Basis(Vector3.UP, s * -0.45)
		for w: Array in [[[[0.04, 0.05], [0.25, 0.5], [0.68, 0.78], [0.9, 0.68], [0.82, 0.3], [0.5, 0.02], [0.05, -0.05]]], [[[0.05, -0.04], [0.48, 0.0], [0.68, -0.22], [0.6, -0.52], [0.36, -0.62], [0.12, -0.35]]]]:
			var pts: Array = w[0]
			var c := Vector2.ZERO
			for q: Array in pts:
				c += Vector2(q[0], q[1]) / pts.size()
			for i in pts.size():
				var a := Vector2(pts[i][0], pts[i][1])
				var b := Vector2(pts[(i + 1) % pts.size()][0], pts[(i + 1) % pts.size()][1])
				var to := func(p: Vector2, z: float) -> Vector3: return xf * (fold * Vector3(p.x * s, p.y, z))
				two_sided(k, [to.call(a, 0.0), to.call(b, 0.0), to.call(c, 0.0), to.call(c, 0.0)], "iron")
				S.bar(k, to.call(a, 0.0), to.call(b, 0.0), 0.03, "iron")
				for z: float in [-0.012, 0.012]:
					var i0 := c.lerp(a, 0.82).lerp((a + b) * 0.5, 0.1)
					var i1 := c.lerp(b, 0.82).lerp((a + b) * 0.5, 0.1)
					var i2 := c.lerp((a + b) * 0.5, 0.2)
					two_sided(k, [to.call(i0, z), to.call(i1, z), to.call(i2, z), to.call(i2, z)], colour)


static func _planter_box(k: LandmarkKit, at: Vector3, yaw: float, rng: RandomNumberGenerator, bed: RefCounted) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	for s: float in [-1.0, 1.0]:
		for j in 2:
			if rng.randf() < 0.12:
				continue
			WornTrim.bx(k, xf * Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.03, 0.03)), Vector3(0, 0.12 + j * 0.22, s * 0.62)), Vector3(2.9, 0.2, 0.05), "timber")
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 1.45, 0.12 + j * 0.22, 0)), Vector3(0.05, 0.2, 1.24), "timber")
		for t: float in [-1.42, 1.42]:
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(t, 0.25, s * 0.6)), Vector3(0.1, 0.55, 0.1), "timber")
	WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.18, 0)), Vector3(2.86, 0.34, 1.2), "mulch", true)
	for i in 5:
		var p := xf * Vector3(rng.randf_range(-1.2, 1.2), 0.34, rng.randf_range(-0.4, 0.4))
		bed.plant(bed.pick("edibles", p.x * 6.0, p.z * 6.0), p.x, p.z, 0.8, p.y)


# Weathered field stone: a lump of a sphere, flattened, with facets.
static func boulder(k: LandmarkKit, c: Vector3, r: float, rng: RandomNumberGenerator, mat: String, solid := false) -> void:
	var sq := Vector3(rng.randf_range(0.85, 1.25), rng.randf_range(0.5, 0.75), rng.randf_range(0.75, 1.05))
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
	var rows := 5 if r > 0.35 else 4
	var cols := 9 if r > 0.35 else 6
	var grid := []
	for i in rows:
		var line := []
		for j in cols:
			var th := PI * (i + 0.35) / (rows - 0.3)
			var ph := TAU * (j + 0.5 * (i % 2)) / cols
			var q := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) * r * rng.randf_range(0.82, 1.12)
			line.append(c + b * (q * sq))
		grid.append(line)
	var top := c + b * Vector3(0, r * sq.y * 0.95, 0)
	k.piece = k._seed(c)
	for j in cols:
		_stone_tri(k, c, top, grid[0][j], grid[0][(j + 1) % cols], mat)
		for i in rows - 1:
			_stone_tri(k, c, grid[i][j], grid[i + 1][j], grid[i + 1][(j + 1) % cols], mat)
			_stone_tri(k, c, grid[i][j], grid[i + 1][(j + 1) % cols], grid[i][(j + 1) % cols], mat)
	k.piece = -1.0
	if solid:
		Smooth.solid(k, Transform3D(b, c), Vector3(r * 1.6 * sq.x, r * 1.8 * sq.y, r * 1.6 * sq.z))


static func _stone_tri(k: LandmarkKit, c: Vector3, a: Vector3, b: Vector3, d: Vector3, mat: String) -> void:
	var n := (b - a).cross(d - a).normalized()
	if n.dot((a + b + d) / 3.0 - c) < 0.0:
		n = -n
	var s := func(p: Vector3) -> Vector3: return (n * 0.55 + (p - c).normalized() * 0.45).normalized()
	Smooth.tri(k, a, b, d, s.call(a), s.call(b), s.call(d), mat)
