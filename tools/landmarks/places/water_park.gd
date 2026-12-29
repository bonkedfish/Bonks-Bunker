# PlaceWaterPark - D-226 indoor pools of the hotels: raised basins with green water and steps, a lazy river, the slide tower with its stairs, flumes (open, you can go down them) and tubes
# (closed, they leave the hall through the wall and come back), a splash corner, loungers, cabanas, plastic palms, the lifeguard's chair, a hot tub, pool toys, cloudy skylights.
# Basins stand on the floor (rim 0.45 high): the ground under a place is the map's, nothing is dug. Front = -z, y 0 = floor. Depends on: PlaceMesh, bars/fittings.gd.
extends RefCounted

const F := preload("res://tools/landmarks/bars/fittings.gd")
const RIM := 0.45


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"basin": _basin(r, o)
		"slide_tower": _tower(r, o)
		"flume": _flume(r, o)
		"tube": _tube(r, o)
		"splash": _splash(r, o)
		"lounger": _lounger(r, o)
		"cabana": _cabana(r, o)
		"palm": _palm(r, o)
		"guard_chair": _guard(r)
		"hot_tub": _hot_tub(r, o)
		"float": _float(r, o)
		"hoop": _hoop(r)
		"pool_step": _step(r, o)
		"skylight": _skylight(r, o)
		"truss": _truss(r, o)
		"towel_bin": _towels(r)
		"court_roof": _court_roof(r, o)
		"golf_green": _golf(r)
		"ring_buoy":
			r.c3([0.66, 0.18, 0.08])
			r.push(Vector3(0, 1.45, -0.07), 0, 90)
			r.ring(Vector3.ZERO, 0.30, 0.055, "plastic", 22, Basis(), 8)
			r.pop()
		_: return false
	r.plain()
	return true


# A basin round rect [x0, z0, x1, z1] in the frame, rim wide `wide`; isle [x0, z0, x1, z1] in the middle = a ring (lazy river). Water at y; tiles blue, a black line.
static func _basin(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect; var w := float(o.get("wide", 0.45)); var y := float(o.get("y", 0.34))
	_rim(r, q, w, false)
	r.c3([0.20, 0.42, 0.50])
	r.level(q, 0.012, "walltile")
	r.c3(o.get("color", [0.10, 0.16, 0.08]))
	var holes: Array = []
	if o.has("isle"):
		var i: Array = o.isle
		_rim(r, i, w, true)
		holes = [Rect2(i[0], i[1], float(i[2]) - float(i[0]), float(i[3]) - float(i[1]))]
		r.c3([0.52, 0.51, 0.47])
		r.level([float(i[0]) + w, float(i[1]) + w, float(i[2]) - w, float(i[3]) - w], RIM - 0.01, "concrete")
		r.solid(Vector3((float(i[0]) + float(i[2])) * 0.5, RIM * 0.5 - 0.01, (float(i[1]) + float(i[3])) * 0.5), Vector3(float(i[2]) - float(i[0]) - 0.1, RIM - 0.02, float(i[3]) - float(i[1]) - 0.1))
		r.c3(o.get("color", [0.10, 0.16, 0.08]))
	r.level(q, y, "glass_wet", holes)
	var area := (float(q[2]) - float(q[0])) * (float(q[3]) - float(q[1]))
	for i in int(area * 0.8):  # scum, leaves
		var p := Vector3(r.rng.randf_range(float(q[0]) + 0.3, float(q[2]) - 0.3), y + 0.004, r.rng.randf_range(float(q[1]) + 0.3, float(q[3]) - 0.3))
		if holes.any(func(h: Rect2) -> bool: return h.grow(0.2).has_point(Vector2(p.x, p.z))):
			continue
		r.vary(Color(0.20, 0.26, 0.09) if i % 3 else Color(0.36, 0.28, 0.12), 0.3)
		r.bx(p, Vector3(r.rng.randf_range(0.06, 0.4), 0.003, r.rng.randf_range(0.05, 0.3)), "cloth", r.rng.randf() * 360)


static func _rim(r: PlaceMesh, q: Array, w: float, inner: bool) -> void:  # inner = the rim of an island (it lies inside q), else round q
	var s := 0.0 if inner else w
	var x0 := float(q[0]) - s; var x1 := float(q[2]) + s; var z0 := float(q[1]) - s; var z1 := float(q[3]) + s
	for e: Array in [[x0, z0, x1, z0 + w], [x0, z1 - w, x1, z1], [x0, z0 + w, x0 + w, z1 - w], [x1 - w, z0 + w, x1, z1 - w]]:
		r.c3([0.46, 0.60, 0.64], 0.03)
		r.box(Vector3(e[0], 0, e[1]), Vector3(e[2], RIM - 0.05, e[3]), "walltile", false)
		var n := maxi(1, roundi(maxf(float(e[2]) - float(e[0]), float(e[3]) - float(e[1])) / 0.8))
		for i in n:
			var a := Vector3(e[0], RIM - 0.05, e[1]) - Vector3(0.03, 0, 0.03)
			var b := Vector3(e[2], RIM, e[3]) + Vector3(0.03, 0, 0.03)
			if b.x - a.x > b.z - a.z:
				var l := b.x - a.x
				b.x = a.x + l * (i + 1) / n - 0.006
				a.x = a.x + l * i / n
			else:
				var l := b.z - a.z
				b.z = a.z + l * (i + 1) / n - 0.006
				a.z = a.z + l * i / n
			r.vary(Color(0.62, 0.60, 0.54), 0.05)
			r.box(a, b, "stone")
		r.solid(Vector3((float(e[0]) + float(e[2])) * 0.5, RIM * 0.5, (float(e[1]) + float(e[3])) * 0.5), Vector3(float(e[2]) - float(e[0]), RIM, float(e[3]) - float(e[1])))


static func _step(r: PlaceMesh, o: Dictionary) -> void:  # two steps up to a rim at +z, a pair of handrails, w wide
	var w := float(o.get("w", 1.8))
	r.vary(Color(0.58, 0.56, 0.50), 0.05)
	r.box(Vector3(-w * 0.5, 0, -0.66), Vector3(w * 0.5, 0.15, 0), "concrete")
	r.box(Vector3(-w * 0.5, 0, -0.33), Vector3(w * 0.5, 0.30, 0), "concrete")
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, -atan2(RIM, 0.95)), Vector3(0, RIM * 0.5 - 0.06, -0.42)), Vector3(w, 0.14, 1.05), "", true)
	for x: float in [-w * 0.5, w * 0.5]:
		r.plain()
		r.tube(PackedVector3Array([Vector3(x, 0.0, -0.75), Vector3(x, 0.92, -0.72), Vector3(x, 1.15, -0.1), Vector3(x, 1.2, 0.5), Vector3(x, 0.3, 0.72)]), 0.022, "chrome", 8)


# Stairs up in flights round a square, decks at `decks` heights (highest last); steel frame, grated treads; w = side of the deck. The way on is at +x of each deck.
static func _tower(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.2)); var decks: Array = o.get("decks", [3.0, 6.0]); var c: Array = o.get("color", [0.16, 0.36, 0.50])
	var run := float(o.get("run", 5.2)); var sw := 1.5; var top := float(decks[decks.size() - 1])
	var y := 0.0
	for k in decks.size():
		var y1 := float(decks[k])
		var side := -1.0 if k % 2 == 0 else 1.0     # flights run along z beside the decks (at -x), there and back
		var x := -w * 0.5 - sw * 0.5 - 0.05 - (sw + 0.1) * float(k % 2)
		var a := Vector3(x, y, w * 0.5 - run if side < 0.0 else w * 0.5)
		var b := Vector3(x, y1, w * 0.5 if side < 0.0 else w * 0.5 - run)
		var n := roundi((y1 - y) / 0.18)
		for i in n:
			var t0 := a.lerp(b, float(i) / n)
			var t1 := a.lerp(b, float(i + 1) / n)
			r.vary(Color(0.42, 0.42, 0.40), 0.06)
			r.box(Vector3(x - sw * 0.5, t1.y - 0.05, minf(t0.z, t1.z) - 0.02), Vector3(x + sw * 0.5, t1.y, maxf(t0.z, t1.z) + 0.02), "steel")
		for s: float in [-1.0, 1.0]:
			r.c3(c, 0.04)
			var p0 := a + Vector3(s * sw * 0.5, 0, 0)
			var p1 := b + Vector3(s * sw * 0.5, 0, 0)
			r.pipe(p0 + Vector3.DOWN * 0.08, p1 + Vector3.DOWN * 0.08, 0.06, "paint", 6)
			for h: float in [0.55, 1.05]:
				r.pipe(p0 + Vector3.UP * h, p1 + Vector3.UP * h, 0.022, "paint", 6)
			for i in 7:
				var q := p0.lerp(p1, i / 6.0)
				r.pipe(q, q + Vector3.UP * 1.05, 0.018, "paint", 5)
			_side(r, p0, p1)
		var L := a.distance_to(b)
		var dir := (b - a).normalized()
		var bs := Basis(Vector3.UP.cross(dir).normalized(), dir.cross(Vector3.UP.cross(dir).normalized()), dir)
		r.k.box_xf(r.frame * Transform3D(bs, (a + b) * 0.5 - bs.y * 0.1), Vector3(sw, 0.2, L), "", true)
		# the landing at the head of this flight reaches from the deck over both flights
		var lz := w * 0.5 if side < 0.0 else w * 0.5 - run
		var zz := [lz - 0.0, lz + 1.55] if side < 0.0 else [lz - 1.55, lz]
		var lx0 := -w * 0.5 - 2.0 * sw - 0.2
		r.vary(Color(0.44, 0.44, 0.42), 0.04)
		if side < 0.0:
			_plate(r, lx0, float(zz[0]), w * 0.5, float(zz[1]), y1, c)
			_plate(r, -w * 0.5, -w * 0.5, w * 0.5, float(zz[0]), y1, c)
		else:
			_plate(r, lx0, float(zz[0]), w * 0.5, float(zz[1]), y1, c)
			_plate(r, -w * 0.5, float(zz[1]), w * 0.5, w * 0.5, y1, c)
		y = y1
	for x: float in [-w * 0.5, w * 0.5]:
		for z: float in [-w * 0.5, w * 0.5]:
			r.c3(c, 0.04)
			r.pipe(Vector3(x, 0, z), Vector3(x, top + 1.1, z), 0.09, "paint", 9)
			r.solid(Vector3(x, top * 0.5, z), Vector3(0.18, top, 0.18))
	for e: Array in o.get("rails", []):  # [x0, z0, x1, z1, y]
		_rail(r, Vector3(e[0], e[4], e[1]), Vector3(e[2], e[4], e[3]), c)


static func _plate(r: PlaceMesh, x0: float, z0: float, x1: float, z1: float, y: float, c: Array) -> void:
	if z1 - z0 < 0.05:
		return
	r.vary(Color(0.44, 0.44, 0.42), 0.04)
	r.box(Vector3(x0, y - 0.07, z0), Vector3(x1, y, z1), "steel")
	r.c3(c)
	r.box(Vector3(x0, y - 0.22, z0), Vector3(x1, y - 0.07, z0 + 0.08), "paint")
	r.box(Vector3(x0, y - 0.22, z1 - 0.08), Vector3(x1, y - 0.07, z1), "paint")
	r.solid(Vector3((x0 + x1) * 0.5, y - 0.1, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.2, z1 - z0))


static func _side(r: PlaceMesh, a: Vector3, b: Vector3) -> void:  # what keeps you on a flight
	var L := a.distance_to(b)
	var dir := (b - a).normalized()
	var bx := Vector3.UP.cross(dir).normalized()
	r.k.box_xf(r.frame * Transform3D(Basis(bx, dir.cross(bx), dir), (a + b) * 0.5 + Vector3.UP * 0.55), Vector3(0.06, 1.0, L), "", true)


static func _rail(r: PlaceMesh, a: Vector3, b: Vector3, c: Array) -> void:
	r.c3(c, 0.04)
	for h: float in [0.12, 0.58, 1.08]:
		r.pipe(a + Vector3.UP * h, b + Vector3.UP * h, 0.022, "paint", 6)
	var n := maxi(1, roundi(a.distance_to(b) / 0.9))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		r.pipe(q, q + Vector3.UP * 1.08, 0.02, "paint", 5)
	_side(r, a, b)


static func _path(o: Dictionary) -> PackedVector3Array:  # smooth line through pts, about 0.6 m a step
	var c := Curve3D.new()
	var pts: Array = o.pts
	for i in pts.size():
		var p := Vector3(pts[i][0], pts[i][1], pts[i][2])
		var a := Vector3(pts[maxi(i - 1, 0)][0], pts[maxi(i - 1, 0)][1], pts[maxi(i - 1, 0)][2])
		var b := Vector3(pts[mini(i + 1, pts.size() - 1)][0], pts[mini(i + 1, pts.size() - 1)][1], pts[mini(i + 1, pts.size() - 1)][2])
		var t := (b - a) * 0.18
		c.add_point(p, -t, t)
	var L := c.get_baked_length()
	var out := PackedVector3Array()
	var n := int(L / float(o.get("step", 0.6)))
	for i in n + 1:
		out.append(c.sample_baked(L * i / n))
	return out


# An open trough: half a tube of radius rad along pts, on posts; you can walk or slide down it (solid floor and sides).
static func _flume(r: PlaceMesh, o: Dictionary) -> void:
	var p := _path(o)
	_shell(r, p, float(o.get("rad", 0.62)), o.get("color", [0.72, 0.56, 0.10]), PI, bool(o.get("posts", true)), true)


static func _tube(r: PlaceMesh, o: Dictionary) -> void:
	_shell(r, _path(o), float(o.get("rad", 0.55)), o.get("color", [0.10, 0.28, 0.52]), TAU, bool(o.get("posts", true)), false)


static func _shell(r: PlaceMesh, p: PackedVector3Array, rad: float, c: Array, arc: float, posts: bool, solid: bool) -> void:
	var segs := 9 if arc < 4.0 else 14
	var rows: Array = []
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var x := Vector3.UP.cross(t).normalized()
		var u := t.cross(x)
		var ring := PackedVector3Array()
		for k in segs + 1:
			var a := -PI * 0.5 - arc * 0.5 + arc * k / segs
			ring.append(p[i] + (x * cos(a) + u * sin(a)) * rad + (u * rad if arc < 4.0 else Vector3.ZERO))
		rows.append([ring, x, u, t])
	for i in p.size() - 1:
		r.c3(c, 0.05)
		var A: PackedVector3Array = rows[i][0]
		var Bb: PackedVector3Array = rows[i + 1][0]
		for k in segs:
			var q := [A[k], A[k + 1], Bb[k + 1], Bb[k]]
			r.quad(q[0], q[1], q[2], q[3], "plastic")
			r.quad(q[1], q[0], q[3], q[2], "plastic")
		if i % 4 == 0:  # flange
			r.c3([c[0] * 0.7, c[1] * 0.7, c[2] * 0.7])
			r.tube(A if arc < 4.0 else A, 0.035, "plastic", 5)
		var m := (p[i] + p[i + 1]) * 0.5
		if posts and i % 7 == 3 and m.y > 1.2:
			r.tint(0.40, 0.42, 0.44)
			r.pipe(Vector3(m.x, 0, m.z), m + Vector3.DOWN * (0.05 if arc < 4.0 else rad), 0.10, "paint", 9)
			r.solid(Vector3(m.x, m.y * 0.5 - 0.4, m.z), Vector3(0.2, maxf(0.5, m.y - 0.8), 0.2))
		if solid:
			var d := p[i + 1] - p[i]
			var t := d.normalized()
			var x := Vector3.UP.cross(t).normalized()
			var b := Basis(x, t.cross(x), t)
			var L := d.length() + 0.06
			r.k.box_xf(r.frame * Transform3D(b, m + b.y * 0.02), Vector3(rad * 1.1, 0.12, L), "", true)
			for s: float in [-1.0, 1.0]:
				r.k.box_xf(r.frame * Transform3D(b * Basis(Vector3.BACK, s * 0.9), m + b.y * (rad * 0.36) + x * s * rad * 0.78), Vector3(rad * 0.95, 0.1, L), "", true)
				r.k.box_xf(r.frame * Transform3D(b, m + b.y * (rad * 1.05) + x * s * (rad + 0.05)), Vector3(0.1, rad * 0.9, L), "", true)


static func _splash(r: PlaceMesh, o: Dictionary) -> void:  # mushroom fountain, tipping bucket, a small slide
	r.c3([0.66, 0.16, 0.10])
	r.turned(Vector3.ZERO, [[0.22, 0.0], [0.16, 0.1], [0.14, 2.1], [0.0, 2.1]], "plastic", 12)
	r.turned(Vector3(0, 2.0, 0), [[1.15, 0.0], [1.1, 0.12], [0.8, 0.38], [0.35, 0.55], [0.0, 0.58]], "plastic", 22)
	for i in 9:
		var a := i * 2.4
		r.tint(0.72, 0.70, 0.62)
		F.blob(r, Vector3(sin(a) * 0.35 * sqrt(i * 0.9), 2.5 - 0.035 * i, cos(a) * 0.35 * sqrt(i * 0.9)), Vector3(0.14, 0.05, 0.14), "plastic")
	r.solid(Vector3(0, 1.2, 0), Vector3(0.4, 2.4, 0.4))
	r.push(Vector3(2.8, 0, 0.4))
	r.tint(0.16, 0.36, 0.50)
	for x: float in [-0.7, 0.7]:
		r.pipe(Vector3(x, 0, 0), Vector3(x * 0.8, 3.0, 0), 0.07, "paint", 8)
		r.solid(Vector3(x, 1.5, 0), Vector3(0.16, 3.0, 0.16))
	r.push(Vector3(0, 2.75, 0), 0, 35)
	r.c3([0.74, 0.58, 0.12])
	r.turned(Vector3(0, -0.35, 0), [[0.36, 0.0], [0.48, 0.75], [0.45, 0.75], [0.33, 0.04], [0.0, 0.04]], "plastic", 18)
	r.pop()
	r.pop()
	if bool(o.get("slide", true)):
		_flume(r, {"pts": [[-3.2, 1.5, -0.4], [-3.2, 1.3, 0.3], [-3.2, 0.6, 1.4], [-3.2, 0.40, 2.2]], "rad": 0.4, "color": [0.14, 0.46, 0.26], "posts": false})
		r.c3([0.66, 0.16, 0.10])
		for i in 5:
			r.box(Vector3(-3.7, 0, -0.75 - 0.32 * i), Vector3(-2.7, 1.4 - 0.28 * i, -0.43 - 0.32 * i), "plastic")
		r.solid(Vector3(-3.2, 0.7, -0.6), Vector3(1.0, 1.4, 0.34))
		r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, -atan2(1.4, 1.6)), Vector3(-3.2, 0.62, -1.45)), Vector3(1.0, 0.14, 2.1), "", true)


static func _lounger(r: PlaceMesh, o: Dictionary) -> void:  # head at +z
	var down := bool(o.get("down", false))
	if down:
		r.push(Vector3(0, 0.35, 0), 0, 0, 80)
	r.vary(Color(0.66, 0.64, 0.57), 0.05)
	for s: float in [-0.29, 0.29]:
		r.pipe(Vector3(s, 0.33, -0.95), Vector3(s, 0.33, 0.35), 0.02, "plastic", 6)
		r.pipe(Vector3(s, 0.33, 0.35), Vector3(s, 0.80, 0.95), 0.02, "plastic", 6)
		for z: float in [-0.75, 0.25]:
			r.pipe(Vector3(s, 0.33, z), Vector3(s * 1.05, 0.0, z), 0.02, "plastic", 6)
	r.c3(o.get("color", [0.24, 0.42, 0.52]), 0.08)
	for i in 14:
		if r.rng.randf() < 0.08:
			continue
		r.box(Vector3(-0.29, 0.335, -0.94 + i * 0.092), Vector3(0.29, 0.345, -0.87 + i * 0.092), "vinyl")
	r.push(Vector3(0, 0.34, 0.36), 0, -38)
	for i in 8:
		r.box(Vector3(-0.29, 0.0, 0.02 + i * 0.092), Vector3(0.29, 0.01, 0.09 + i * 0.092), "vinyl")
	r.pop()
	if down:
		r.pop()
	else:
		r.solid(Vector3(0, 0.2, -0.1), Vector3(0.62, 0.4, 1.8))


static func _cabana(r: PlaceMesh, o: Dictionary) -> void:  # w x d frame with striped cloth, open to -z
	var w := float(o.get("w", 2.6)); var d := float(o.get("d", 2.4)); var h := 2.3; var c: Array = o.get("color", [0.20, 0.40, 0.52])
	for x: float in [-w * 0.5, w * 0.5]:
		for z: float in [0.0, -d]:
			r.tint(0.66, 0.63, 0.55)
			r.pipe(Vector3(x, 0, z), Vector3(x, h, z), 0.04, "paint", 7)
			r.solid(Vector3(x, h * 0.5, z), Vector3(0.1, h, 0.1))
	var n := 8
	for i in n:
		var a := -w * 0.5 + w * i / n
		var b := -w * 0.5 + w * (i + 1) / n
		r.c3(c if i % 2 else [0.66, 0.64, 0.56], 0.05)
		r.face([Vector3(a, h, 0), Vector3(b, h, 0), Vector3(b, h + 0.35, -d * 0.5), Vector3(a, h + 0.35, -d * 0.5)], "cloth", true)
		r.face([Vector3(a, h, -d), Vector3(b, h, -d), Vector3(b, h + 0.35, -d * 0.5), Vector3(a, h + 0.35, -d * 0.5)], "cloth", true)
		r.face([Vector3(a, 0.05, 0.0), Vector3(b, 0.05, 0.0), Vector3(b, h, 0), Vector3(a, h, 0)], "cloth", true)
		r.face([Vector3(a, h - 0.22, -d), Vector3(b, h - 0.22, -d), Vector3(b, h, -d), Vector3(a, h, -d)], "cloth", true)
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.06))


static func _palm(r: PlaceMesh, o: Dictionary) -> void:  # plastic, the only thing here that never wilted
	var h := float(o.get("h", 3.4)); var lean := float(o.get("lean", 0.25))
	r.c3([0.50, 0.24, 0.16])
	r.turned(Vector3.ZERO, [[0.34, 0.0], [0.42, 0.45], [0.38, 0.45], [0.34, 0.36], [0.0, 0.36]], "stone", 16)
	var pts := PackedVector3Array()
	for i in 8:
		pts.append(Vector3(lean * pow(i / 7.0, 2.0) * h * 0.4, 0.3 + (h - 0.3) * i / 7.0, 0))
	r.c3([0.38, 0.28, 0.18])
	for i in 7:
		r.pipe(pts[i], pts[i + 1], 0.10 - 0.005 * i, "plank", 8)
		r.ring(pts[i + 1], 0.10 - 0.005 * i, 0.012, "plank", 10, Basis(), 4)
	var top: Vector3 = pts[7]
	for i in 11:
		var a := TAU * i / 11.0 + r.rng.randf() * 0.3
		var d := Vector3(sin(a), 0, cos(a))
		var sd := Vector3(cos(a), 0, -sin(a))
		var L := r.rng.randf_range(1.1, 1.6)
		var last := top
		for k in 5:
			var t := (k + 1) / 5.0
			var p := top + d * L * t + Vector3.UP * (0.45 * sin(t * PI * 0.75) - 0.75 * t * t)
			var wd := 0.20 * sin(PI * clampf(t * 0.9 + 0.1, 0, 1)) + 0.02
			r.vary(Color(0.20, 0.32, 0.12), 0.2)
			var w0 := 0.20 * sin(PI * clampf((t - 0.2) * 0.9 + 0.1, 0, 1)) + 0.02
			r.face([last - sd * w0 + Vector3.DOWN * w0 * 0.4, last, p, p - sd * wd + Vector3.DOWN * wd * 0.4], "plastic", true)
			r.face([last, last + sd * w0 + Vector3.DOWN * w0 * 0.4, p + sd * wd + Vector3.DOWN * wd * 0.4, p], "plastic", true)
			last = p
	r.solid(Vector3(0, h * 0.4, 0), Vector3(0.5, h * 0.8, 0.5))


static func _guard(r: PlaceMesh) -> void:
	r.tint(0.66, 0.64, 0.56)
	for s: float in [-1.0, 1.0]:
		r.pipe(Vector3(s * 0.55, 0, -0.5), Vector3(s * 0.32, 1.7, -0.25), 0.035, "paint", 6)
		r.pipe(Vector3(s * 0.55, 0, 0.55), Vector3(s * 0.32, 2.5, 0.25), 0.035, "paint", 6)
		for y: float in [0.4, 0.8, 1.2]:
			r.pipe(Vector3(-0.5 + y * 0.12, y, -0.44 + y * 0.12), Vector3(0.5 - y * 0.12, y, -0.44 + y * 0.12), 0.02, "paint", 5) if s < 0 else null
	r.c3([0.62, 0.14, 0.10])
	r.soft(Vector3(0, 1.72, 0), Vector3(0.66, 0.06, 0.56), 0.015, "plank")
	r.soft(Vector3(0, 2.18, 0.24), Vector3(0.66, 0.5, 0.05), 0.015, "plank", 0, 6)
	r.solid(Vector3(0, 0.9, 0), Vector3(1.0, 1.8, 0.9))


static func _hot_tub(r: PlaceMesh, o: Dictionary) -> void:
	var q := float(o.get("rad", 1.5))
	r.c3([0.42, 0.56, 0.60])
	r.turned(Vector3.ZERO, [[q + 0.35, 0.0], [q + 0.35, 0.55]], "walltile", 28)
	r.tint(0.60, 0.58, 0.52)
	r.turned(Vector3.ZERO, [[q + 0.38, 0.55], [q + 0.38, 0.60], [q, 0.60], [q, 0.30]], "stone", 28)
	r.c3(o.get("color", [0.20, 0.10, 0.07]))
	r.turned(Vector3(0, 0.44, 0), [[0.0, 0.0], [q + 0.01, 0.0]], "glass_wet", 28)
	for i in 12:
		var a := TAU * i / 12.0
		r.solid(Vector3(sin(a) * (q + 0.18), 0.3, cos(a) * (q + 0.18)), Vector3(0.95, 0.6, 0.36), rad_to_deg(a))


static func _float(r: PlaceMesh, o: Dictionary) -> void:  # kind ring | duck | noodle | mat, lying at y 0
	match str(o.get("kind", "ring")):
		"ring":
			r.c3(o.get("color", [0.72, 0.52, 0.12]), 0.1)
			r.ring(Vector3(0, 0.05, 0), 0.40, 0.12, "vinyl", 22, Basis(), 9)
		"duck":
			r.c3([0.74, 0.60, 0.10])
			r.ring(Vector3(0, 0.08, 0), 0.38, 0.14, "vinyl", 22, Basis(), 9)
			F.blob(r, Vector3(0, 0.50, -0.42), Vector3(0.17, 0.18, 0.17), "vinyl")
			r.pipe(Vector3(0, 0.14, -0.40), Vector3(0, 0.45, -0.42), 0.09, "vinyl", 9)
			r.c3([0.66, 0.26, 0.06])
			F.blob(r, Vector3(0, 0.47, -0.60), Vector3(0.09, 0.035, 0.10), "vinyl")
			r.tint(0.03)
			for s: float in [-0.10, 0.10]:
				F.ball(r, Vector3(s, 0.56, -0.54), 0.028, "plastic")
		"noodle":
			r.col = Color.from_hsv(r.rng.randf(), 0.6, 0.6)
			r.tube(PackedVector3Array([Vector3(-0.7, 0.04, 0), Vector3(-0.2, 0.04, 0.12), Vector3(0.3, 0.04, 0.0), Vector3(0.75, 0.04, 0.15)]), 0.035, "vinyl", 7)
		_:
			r.c3(o.get("color", [0.50, 0.16, 0.30]), 0.1)
			for i in 6:
				r.soft(Vector3(-0.30 + i * 0.12, 0.05, 0), Vector3(0.115, 0.10, 1.7), 0.045, "vinyl")


static func _hoop(r: PlaceMesh) -> void:
	r.tint(0.3)
	r.pipe(Vector3(0, 0, 0), Vector3(0, 1.9, -0.1), 0.05, "paint", 8)
	r.tint(0.68, 0.66, 0.6)
	r.soft(Vector3(0, 2.0, -0.18), Vector3(0.95, 0.65, 0.04), 0.01, "plastic")
	r.c3([0.62, 0.22, 0.06])
	r.ring(Vector3(0, 1.86, -0.44), 0.22, 0.014, "paint", 18, Basis(), 5)
	r.solid(Vector3(0, 1.0, 0), Vector3(0.2, 2.0, 0.2))


static func _skylight(r: PlaceMesh, o: Dictionary) -> void:  # a cloudy panel strip under the roof, y = ceiling
	var w := float(o.w); var d := float(o.d)
	r.tint(0.62, 0.70, 0.72)
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], 0.0, "tube", [], true)
	for i in int(w / 1.2) + 1:
		r.tint(0.35)
		r.box(Vector3(-w * 0.5 + i * 1.2 - 0.03, -0.06, -d * 0.5), Vector3(-w * 0.5 + i * 1.2 + 0.03, 0.0, d * 0.5), "paint")


static func _truss(r: PlaceMesh, o: Dictionary) -> void:  # w long along x, h high, top at y 0
	var w := float(o.w); var h := float(o.get("h", 1.1)); var c: Array = o.get("color", [0.62, 0.62, 0.58])
	r.c3(c, 0.03)
	for y: float in [0.0, -h]:
		r.box(Vector3(-w * 0.5, y - 0.12, -0.09), Vector3(w * 0.5, y, 0.09), "paint")
	var n := maxi(2, roundi(w / 1.6))
	for i in n:
		var a := -w * 0.5 + w * i / n
		var b := -w * 0.5 + w * (i + 1) / n
		r.pipe(Vector3(a, -0.1 if i % 2 else -h, 0), Vector3(b, -h if i % 2 else -0.1, 0), 0.045, "paint", 6)


static func _towels(r: PlaceMesh) -> void:
	r.c3([0.42, 0.30, 0.20])
	for y: float in [0.05, 0.5, 0.95, 1.4]:
		r.box(Vector3(-0.6, y, -0.42), Vector3(0.6, y + 0.03, 0.0), "plank")
	for x: float in [-0.6, 0.57]:
		r.box(Vector3(x, 0, -0.42), Vector3(x + 0.03, 1.43, 0.0), "plank")
	for y: float in [0.08, 0.53, 0.98]:
		for i in 5:
			for j in 3:
				if r.rng.randf() < 0.4:
					break
				r.vary(Color(0.30, 0.48, 0.56) if i % 2 else Color(0.70, 0.68, 0.60), 0.07)
				r.push(Vector3(-0.47 + i * 0.235, y + 0.065 + j * 0.115, -0.21), 0, 90)
				r.turned(Vector3(0, -0.19, 0), [[0.0, 0.0], [0.06, 0.0], [0.06, 0.38], [0.0, 0.38]], "cloth", 9)
				r.pop()
	r.solid(Vector3(0, 0.7, -0.21), Vector3(1.24, 1.45, 0.44))


# The roof over a court w x d, seen from below at y: laminated beams every 5.6 m, board ceiling, a long row of cloudy domes, hanging lamps.
static func _court_roof(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var y := float(o.y)
	r.c3([0.46, 0.33, 0.21])
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], y, "plank", [], true)
	var n := roundi(w / 5.6)
	for i in n + 1:
		var x := -w * 0.5 + w * i / n
		r.c3([0.40, 0.26, 0.15], 0.05)
		r.box(Vector3(x - 0.12, y - 0.75, -d * 0.5), Vector3(x + 0.12, y, d * 0.5), "wood")
		if i < n:
			var m := x + w / n * 0.5
			r.tint(0.66, 0.72, 0.70)
			r.box(Vector3(m - 1.5, y - 0.05, -2.2), Vector3(m + 1.5, y - 0.01, 2.2), "tube")
			r.tint(0.3)
			for e: float in [-1.5, 0.0, 1.5]:
				r.box(Vector3(m + e - 0.05, y - 0.10, -2.25), Vector3(m + e + 0.05, y - 0.05, 2.25), "paint")
	for s: float in [-1.0, 1.0]:  # the wall over the galleries, below the band of windows
		r.c3([0.62, 0.55, 0.43])
		r.wface(["x", s * d * 0.5, -s], -w * 0.5, w * 0.5, 7.0, y, 0.02, "plaster")
	for s: float in [-1.0, 1.0]:
		r.c3([0.62, 0.55, 0.43])
		r.wface(["z", s * (w * 0.5 - 0.15), -s], -d * 0.5, d * 0.5, 3.2, y, 0.01, "plaster")


static func _golf(r: PlaceMesh) -> void:  # a carpet green with nine holes nobody finished: L of kerbs, flags, a windmill
	r.c3([0.16, 0.34, 0.14])
	r.level([-5.5, -4.5, 5.5, 4.5], 0.05, "carpet")
	r.solid(Vector3(0, 0.02, 0), Vector3(11, 0.06, 9))
	for e: Array in [[-5.6, -4.6, 5.6, -4.45], [-5.6, 4.45, 5.6, 4.6], [-5.6, -4.45, -5.45, 4.45], [5.45, -4.45, 5.6, 4.45], [-2.0, -4.45, -1.85, 1.6], [1.8, -1.6, 1.95, 4.45]]:
		r.vary(Color(0.42, 0.13, 0.09), 0.1)
		r.box(Vector3(e[0], 0, e[1]), Vector3(e[2], 0.16, e[3]), "brick")
	for q: Array in [[-3.8, -3.2], [0.0, 3.4], [3.8, 3.0], [3.7, -3.0]]:
		r.tint(0.02)
		r.turned(Vector3(q[0], 0.051, q[1]), [[0.0, 0.002], [0.06, 0.0]], "paint", 12)
		r.tint(0.7)
		r.push(Vector3(q[0], 0.05, q[1]), r.rng.randf() * 360, 0, r.rng.randf_range(-12, 12))
		r.pipe(Vector3.ZERO, Vector3(0, 0.95, 0), 0.008, "paint", 5)
		r.c3([0.62, 0.12, 0.08])
		r.face([Vector3(0, 0.93, 0), Vector3(0.24, 0.85, 0.02), Vector3(0, 0.77, 0)], "cloth", true)
		r.pop()
	r.push(Vector3(0.1, 0.05, 0.4))
	r.c3([0.66, 0.62, 0.52])
	r.turned(Vector3.ZERO, [[0.62, 0.0], [0.42, 1.5], [0.50, 1.5], [0.0, 2.1]], "plank", 8)
	r.tint(0.03)
	r.box(Vector3(-0.16, 0, -0.62), Vector3(0.16, 0.3, -0.5), "paint")
	for i in 4:
		r.push(Vector3(0, 1.35, -0.55), 0, 0, 22 + 90 * i)
		r.c3([0.52, 0.16, 0.11], 0.1)
		if i != 2:
			r.box(Vector3(-0.09, 0.1, -0.02), Vector3(0.09, 0.95, 0.0), "plank")
		r.pop()
	r.solid(Vector3(0, 0.9, 0), Vector3(0.9, 1.8, 0.9))
	r.pop()
