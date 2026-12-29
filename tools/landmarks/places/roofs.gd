# PlaceRoofs - D-224 what gives each place its own outline, drawn in zone "out" in the place's own frame (y 0 = ground): mansard (a skirt of shingles or ribbed metal), hip,
# gable, vault (covered-waggon roof on ribs), mission (curved parapet), false_front (western boards), tower, band (box fascia), solarium, awning, columns, porch.
# o = the piece's options from the plan. Depends on: PlaceMesh, bars/front.gd (awning).
extends RefCounted

const Front := preload("res://tools/landmarks/bars/front.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"mansard": _mansard(r, o)
		"hip": _hip(r, o)
		"gable": _gable(r, o)
		"vault": _vault(r, o)
		"mission": _mission(r, o)
		"false_front": _false_front(r, o)
		"tower": _tower(r, o)
		"band": _band(r, o)
		"awning": _awning(r, o)
		"column": _column(r, o)
		"porch": _porch(r, o)
		"solarium": _solarium(r, o)
		"parapet_step": _parapet(r, o)
		_: return false
	r.plain()
	return true


static func _c(o: Dictionary, key: String, d: Array) -> Array:
	return o.get(key, d)


# A sloping skirt round rect: foot y0 `out` metres outside it, head y1 `inset` metres inside. ribs = raised ribs every so many metres (colour rib).
static func _mansard(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var y0 := float(o.y0); var y1 := float(o.y1); var ot := float(o.get("out", 0.7)); var ins := float(o.get("inset", 0.5))
	var c := _c(o, "color", [0.36, 0.18, 0.12])
	var mat := str(o.get("mat", "shingle"))
	var a := [Vector3(q[0] - ot, y0, q[1] - ot), Vector3(q[2] + ot, y0, q[1] - ot), Vector3(q[2] + ot, y0, q[3] + ot), Vector3(q[0] - ot, y0, q[3] + ot)]
	var b := [Vector3(q[0] + ins, y1, q[1] + ins), Vector3(q[2] - ins, y1, q[1] + ins), Vector3(q[2] - ins, y1, q[3] - ins), Vector3(q[0] + ins, y1, q[3] - ins)]
	var in_ := [Vector3(q[0], y0, q[1]), Vector3(q[2], y0, q[1]), Vector3(q[2], y0, q[3]), Vector3(q[0], y0, q[3])]
	var skip: Array = o.get("skip", [])
	for i in 4:
		if float(i) in skip or i in skip:
			continue
		var j := (i + 1) % 4
		r.c3(c, 0.05)
		r.face([a[j], a[i], b[i], b[j]], mat)
		r.c3(_c(o, "soffit", [0.62, 0.58, 0.50]))
		r.face([a[i], a[j], in_[j], in_[i]], "plaster")
		var dir: Vector3 = (a[j] - a[i]).normalized()
		var n := Vector3(dir.z, 0, -dir.x)
		var yaw := rad_to_deg(atan2(n.x, n.z))
		r.c3(_c(o, "fascia", [0.30, 0.16, 0.11]), 0.05)
		r.bx((a[i] + a[j]) * 0.5 + Vector3(0, -0.07, 0), Vector3(a[i].distance_to(a[j]) + 0.02, 0.18, 0.05), "paint", yaw)
		r.bx((b[i] + b[j]) * 0.5 + Vector3(0, 0.03, 0), Vector3(b[i].distance_to(b[j]) + 0.1, 0.10, 0.16), "paint", yaw)
		if o.has("ribs"):
			var m := maxi(1, roundi(a[i].distance_to(a[j]) / float(o.ribs)))
			r.c3(_c(o, "rib", c), 0.04)
			for e in range(1, m):
				var t := float(e) / m
				var p0: Vector3 = a[i].lerp(a[j], t)
				var top: Vector3 = b[i] + dir * clampf((p0 - b[i]).dot(dir), 0.0, b[i].distance_to(b[j]))
				var along: float = (p0 - a[i]).dot(dir)
				var L: float = a[i].distance_to(a[j])
				var run := minf(minf(along, L - along) / (ot + ins), 1.0)   # ribs stop at the hips
				if run < 0.15:
					continue
				top = p0 + ((b[i] + dir * (along - (ot + ins))) - p0) * run
				var w := float(o.get("rib_w", 0.05))
				var up := (top - p0).normalized()
				var nn := dir.cross(up) * -1.0
				var bs := Basis(dir, up, dir.cross(up))
				var keep := r.frame
				r.frame = keep * Transform3D(bs, (p0 + top) * 0.5)
				r.box(Vector3(-w * 0.5, -p0.distance_to(top) * 0.5, -0.05), Vector3(w * 0.5, p0.distance_to(top) * 0.5, 0.05), str(o.get("rib_mat", "paint")))
				r.frame = keep
				nn = nn
		if o.get("back", true):  # its back, seen from the roof
			r.c3([0.32, 0.30, 0.28])
			r.face([b[i], b[j], b[j] - Vector3.UP * (y1 - y0) * 0.8, b[i] - Vector3.UP * (y1 - y0) * 0.8], "plaster")


# Hip roof over rect with an overhang; ridge = its length along the long side (default: 45 degree hips).
static func _hip(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var ot := float(o.get("out", 0.6)); var y0 := float(o.y0); var y1 := float(o.y1)
	var x0 := float(q[0]) - ot; var x1 := float(q[2]) + ot; var z0 := float(q[1]) - ot; var z1 := float(q[3]) + ot
	var long_x := x1 - x0 >= z1 - z0
	var half := (minf(x1 - x0, z1 - z0)) * 0.5
	var cut := float(o.get("cut", half))
	var A: Vector3
	var B: Vector3
	if long_x:
		A = Vector3(x0 + cut, y1, (z0 + z1) * 0.5); B = Vector3(x1 - cut, y1, (z0 + z1) * 0.5)
	else:
		A = Vector3((x0 + x1) * 0.5, y1, z0 + cut); B = Vector3((x0 + x1) * 0.5, y1, z1 - cut)
	var c := _c(o, "color", [0.18, 0.32, 0.24])
	var mat := str(o.get("mat", "seam"))
	var nw := Vector3(x0, y0, z0); var ne := Vector3(x1, y0, z0); var se := Vector3(x1, y0, z1); var sw := Vector3(x0, y0, z1)
	r.c3(c, 0.03)
	if long_x:
		for f: Array in [[ne, nw, A, B], [sw, se, B, A], [nw, sw, A], [se, ne, B]]:
			r.c3(c, 0.05)
			r.face(f, mat)
	else:
		for f: Array in [[ne, nw, A], [sw, se, B], [nw, sw, B, A], [se, ne, A, B]]:
			r.c3(c, 0.05)
			r.face(f, mat)
	r.c3(_c(o, "soffit", [0.66, 0.62, 0.54]))
	r.face([nw, ne, se, sw], "plaster")
	_fascia(r, [nw, ne, se, sw], _c(o, "fascia", [0.70, 0.66, 0.56]))
	r.c3(c, 0.0)
	r.pipe(A, B, 0.07, "paint", 6)
	for e: Array in [[nw, A], [ne, B if long_x else A], [se, B], [sw, A if long_x else B]]:
		r.pipe(e[0], e[1], 0.05, "paint", 6)


static func _fascia(r: PlaceMesh, p: Array, c: Array) -> void:
	for i in p.size():
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % p.size()]
		var d := (b - a).normalized()
		r.c3(c, 0.05)
		r.bx((a + b) * 0.5 - Vector3(0, 0.06, 0), Vector3(a.distance_to(b) + 0.03, 0.18, 0.04), "paint", rad_to_deg(atan2(d.z, -d.x)) + 180.0)


# Gable roof over rect, ridge along axis ("x" | "z"); the gable ends are filled with `wall` [material, colour].
static func _gable(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var ot := float(o.get("out", 0.5)); var y0 := float(o.y0); var y1 := float(o.y1)
	var along_z := str(o.get("axis", "x")) == "z"
	var a0 := float(q[1] if along_z else q[0]); var a1 := float(q[3] if along_z else q[2])   # along the ridge
	var b0 := float(q[0] if along_z else q[1]); var b1 := float(q[2] if along_z else q[3])   # across
	var P := func(a: float, y: float, b: float) -> Vector3: return Vector3(b, y, a) if along_z else Vector3(a, y, b)
	var m := (b0 + b1) * 0.5
	var slope := (y1 - y0) / (m - b0)
	var c := _c(o, "color", [0.34, 0.33, 0.33])
	var mat := str(o.get("mat", "shingle"))
	var t := 0.14
	for s: float in [-1.0, 1.0]:
		var eb := m + s * (m - b0 + ot)
		var ey := y0 - slope * ot
		var f := [P.call(a0 - ot, ey, eb), P.call(a1 + ot, ey, eb), P.call(a1 + ot, y1, m), P.call(a0 - ot, y1, m)]
		if (s < 0.0) != along_z:
			f = [f[1], f[0], f[3], f[2]]
		r.c3(c, 0.05)
		r.face(f, mat)
		var g := []
		for v: Vector3 in f:
			g.append(v - Vector3.UP * t)
		g.reverse()
		r.c3(_c(o, "soffit", [0.60, 0.56, 0.48]))
		r.face(g, "plaster")
		r.c3(_c(o, "fascia", [0.66, 0.62, 0.52]), 0.05)
		var e0: Vector3 = P.call(a0 - ot, ey - 0.06, eb)
		var e1: Vector3 = P.call(a1 + ot, ey - 0.06, eb)
		r.box(Vector3(minf(e0.x, e1.x) - 0.02, e0.y - 0.08, minf(e0.z, e1.z) - 0.02), Vector3(maxf(e0.x, e1.x) + 0.02, e0.y + 0.07, maxf(e0.z, e1.z) + 0.02), "paint")
		for a: float in [a0 - ot, a1 + ot]:  # barge boards
			var p0: Vector3 = P.call(a, ey - 0.07, eb)
			var p1: Vector3 = P.call(a, y1 - 0.07, m)
			var h := Vector3.UP * 0.10
			var w: Vector3 = P.call(0.03, 0, 0)
			r.face([p0 - h + w, p1 - h + w, p1 + h + w, p0 + h + w], "paint", true)
			r.face([p0 - h - w, p1 - h - w, p1 + h - w, p0 + h - w], "paint", true)
	var wall := _c(o, "wall", ["siding", [0.7, 0.66, 0.56]])
	for e: Array in [[a0, 0], [a1, 1]]:
		if float(e[1]) in o.get("open", []) or e[1] in o.get("open", []):
			continue
		r.c3(wall[1])
		var tri := [P.call(e[0], y0 - 0.02, b0), P.call(e[0], y0 - 0.02, b1), P.call(e[0], y1 - 0.02, m)]
		r.face(tri, str(wall[0]), true)
	r.c3(c)
	r.pipe(P.call(a0 - ot, y1 + 0.02, m), P.call(a1 + ot, y1 + 0.02, m), 0.07, "paint", 6)


# Half-round roof on ribs along axis: the covered waggon.
static func _vault(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var ot := float(o.get("out", 0.5)); var y0 := float(o.y0); var h := float(o.y1) - y0
	var along_z := str(o.get("axis", "z")) == "z"
	var a0 := float(q[1] if along_z else q[0]) - ot; var a1 := float(q[3] if along_z else q[2]) + ot
	var b0 := float(q[0] if along_z else q[1]) - ot; var b1 := float(q[2] if along_z else q[3]) + ot
	var P := func(a: float, t: float, k: float) -> Vector3:
		var x := lerpf(b0, b1, 0.5 - 0.5 * cos(PI * t)); var y := y0 + sin(PI * t) * h * k
		return Vector3(x, y, a) if along_z else Vector3(a, y, x)
	var n := 14
	var c := _c(o, "color", [0.60, 0.52, 0.40])
	var m := maxi(1, roundi((a1 - a0) / 2.2))
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var f := [P.call(a0, t0, 1.0), P.call(a1, t0, 1.0), P.call(a1, t1, 1.0), P.call(a0, t1, 1.0)]
		if along_z:
			f.reverse()
		var nn: Vector3 = ((f[1] as Vector3) - (f[0] as Vector3)).cross((f[2] as Vector3) - (f[0] as Vector3))
		if nn.y < 0.0:
			f.reverse()
		r.c3(c, 0.04)
		r.face(f, str(o.get("mat", "cloth")))
		var g := f.duplicate()
		g.reverse()
		r.c3([c[0] * 0.6, c[1] * 0.6, c[2] * 0.6])
		r.face(g, str(o.get("mat", "cloth")))
	r.c3(_c(o, "rib", [0.36, 0.22, 0.14]))
	for j in m + 1:
		var a := lerpf(a0, a1, float(j) / m)
		var pts := PackedVector3Array()
		for i in n + 1:
			pts.append(P.call(a, float(i) / n, 1.02))
		r.tube(pts, 0.09, "wood", 6)
	var wall := _c(o, "wall", ["plank", [0.44, 0.30, 0.20]])
	for e: Array in [[a0 + ot, 0], [a1 - ot, 1]]:
		for i in n:
			r.c3(wall[1], 0.12)
			var v0: Vector3 = P.call(e[0], float(i) / n, 0.99)
			var v1: Vector3 = P.call(e[0], float(i + 1) / n, 0.99)
			r.face([Vector3(v0.x, y0 - 0.05, v0.z), Vector3(v1.x, y0 - 0.05, v1.z), v1, v0], str(wall[0]), true)


# A parapet with a curved head in front of the wall: from x0 to x1 at z, foot y0, shoulders y1, middle y2.
static func _mission(r: PlaceMesh, o: Dictionary) -> void:
	var c := _c(o, "color", [0.78, 0.62, 0.44])
	var cp := _c(o, "cap", [0.55, 0.24, 0.16])
	var x0 := float(o.x0); var x1 := float(o.x1); var z := float(o.z); var t := float(o.get("t", 0.35))
	var y0 := float(o.y0); var y1 := float(o.y1); var y2 := float(o.y2)
	r.push(Vector3.ZERO, float(o.get("turn", 0.0)))
	var prof := []
	var n := 30
	for i in n + 1:
		var u := absf(float(i) / n * 2.0 - 1.0)
		var y := y1
		if u < 0.42:
			y = y1 + 0.35 * (y2 - y1) + sqrt(maxf(0.0, 1.0 - pow(u / 0.42, 2.0))) * (y2 - y1) * 0.65
		elif u < 0.62:
			y = y1 + (y2 - y1) * 0.35 * (1.0 - smoothstep(0.42, 0.62, u))
		prof.append([lerpf(x0, x1, float(i) / n), y])
	for i in n:
		r.c3(c)
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		r.face([Vector3(b[0], y0, z), Vector3(a[0], y0, z), Vector3(a[0], a[1], z), Vector3(b[0], b[1], z)], str(o.get("mat", "stucco")))
		r.face([Vector3(a[0], y0, z + t), Vector3(b[0], y0, z + t), Vector3(b[0], b[1], z + t), Vector3(a[0], a[1], z + t)], str(o.get("mat", "stucco")))
		r.c3(cp, 0.08)
		r.face([Vector3(b[0], b[1] + 0.08, z - 0.09), Vector3(a[0], a[1] + 0.08, z - 0.09), Vector3(a[0], a[1] + 0.08, z + t + 0.09), Vector3(b[0], b[1] + 0.08, z + t + 0.09)], "paint", true)
		r.face([Vector3(b[0], b[1] - 0.06, z - 0.09), Vector3(a[0], a[1] - 0.06, z - 0.09), Vector3(a[0], a[1] + 0.08, z - 0.09), Vector3(b[0], b[1] + 0.08, z - 0.09)], "paint")
	r.c3(c)
	for e: float in [x0, x1]:
		r.box(Vector3(e - 0.01, y0, z), Vector3(e + 0.01, y1, z + t), str(o.get("mat", "stucco")))
	r.pop()


# Boards nailed to a frame above the front, stepped like an old main street.
static func _false_front(r: PlaceMesh, o: Dictionary) -> void:
	var x0 := float(o.x0); var x1 := float(o.x1); var z := float(o.z); var y0 := float(o.y0)
	var steps: Array = o.get("steps", [[1.0, 1.0]])   # [share of the width from the middle, height]
	var c := _c(o, "color", [0.46, 0.30, 0.19])
	r.push(Vector3.ZERO, float(o.get("turn", 0.0)))
	var n := roundi((x1 - x0) / 0.24)
	var hh := func(u: float) -> float:
		var y := y0 + 0.3
		for s: Array in steps:
			if absf(u * 2.0 - 1.0) <= float(s[0]):
				y = float(s[1])
		return y
	for i in n:
		r.c3(c, 0.16)
		var y: float = hh.call((i + 0.5) / n)
		r.box(Vector3(lerpf(x0, x1, float(i) / n) + 0.005, y0, z - 0.03), Vector3(lerpf(x0, x1, float(i + 1) / n) - 0.005, y + r.rng.randf_range(-0.015, 0.015), z + 0.02), "plank")
	for s: Array in steps:
		r.c3(_c(o, "trim", [0.30, 0.19, 0.12]), 0.05)
		var m := (x0 + x1) * 0.5
		var w := (x1 - x0) * 0.5 * float(s[0])
		r.box(Vector3(m - w - 0.12, float(s[1]) - 0.02, z - 0.16), Vector3(m + w + 0.12, float(s[1]) + 0.13, z + 0.08), "wood")
	for i in 5:
		var x := lerpf(x0 + 0.4, x1 - 0.4, i / 4.0)
		r.pipe(Vector3(x, y0 + 0.2, z + 1.2), Vector3(x, float(hh.call((x - x0) / (x1 - x0))) - 0.4, z + 0.05), 0.04, "wood", 5)
	r.pop()


# A square tower: rect, y0..y1, skin [material, colour], cap "flat" | "pyramid" (y2).
static func _tower(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var y0 := float(o.get("y0", 0.0)); var y1 := float(o.y1)
	var s: Array = o.skin
	r.c3(s[1])
	for f: Array in [["x", q[1], -1.0, q[0], q[2]], ["x", q[3], 1.0, q[0], q[2]], ["z", q[0], -1.0, q[1], q[3]], ["z", q[2], 1.0, q[1], q[3]]]:
		r.wface([f[0], float(f[1]), f[2]], f[3], f[4], y0, y1, 0.0, str(s[0]))
	if o.has("accent"):  # upright fins on the front
		r.c3(o.accent, 0.03)
		for x: float in [float(q[0]), float(q[2])]:
			r.box(Vector3(x - 0.12, y0, float(q[1]) - 0.12), Vector3(x + 0.12, y1 + 0.35, float(q[1]) + 0.12), "paint")
	if str(o.get("cap", "flat")) == "pyramid":
		var ot := float(o.get("out", 0.4)); var y2 := float(o.y2)
		var m := Vector3((float(q[0]) + float(q[2])) * 0.5, y2, (float(q[1]) + float(q[3])) * 0.5)
		var p := [Vector3(q[0] - ot, y1, q[1] - ot), Vector3(q[2] + ot, y1, q[1] - ot), Vector3(q[2] + ot, y1, q[3] + ot), Vector3(q[0] - ot, y1, q[3] + ot)]
		for i in 4:
			r.c3(o.get("color", [0.2, 0.3, 0.25]), 0.05)
			r.face([p[(i + 1) % 4], p[i], m], str(o.get("mat", "seam")))
		r.c3([0.6, 0.56, 0.48])
		r.face(p, "plaster")
		_fascia(r, p, o.get("fascia", [0.66, 0.62, 0.52]))
	else:
		r.c3([0.34, 0.33, 0.31])
		r.box(Vector3(float(q[0]) - 0.06, y1 - 0.02, float(q[1]) - 0.06), Vector3(float(q[2]) + 0.06, y1 + 0.08, float(q[3]) + 0.06), "alum")
	if bool(o.get("solid", true)):
		r.k.block(Vector3(q[0], y0, q[1]), Vector3(q[2], y1, q[3]), "")


# A box fascia round rect (petrol stations, box stores): y0..y1, sticking out `out`; sides as "nswe".
static func _band(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var ot := float(o.get("out", 0.3)); var y0 := float(o.y0); var y1 := float(o.y1)
	var c := _c(o, "color", [0.6, 0.1, 0.08])
	var mat := str(o.get("mat", "alum"))
	var sides := str(o.get("sides", "nswe"))
	for s: Array in [["n", Vector3(q[0] - ot, y0, q[1] - ot), Vector3(q[2] + ot, y1, q[1])], ["s", Vector3(q[0] - ot, y0, q[3]), Vector3(q[2] + ot, y1, q[3] + ot)], ["w", Vector3(q[0] - ot, y0, q[1]), Vector3(q[0], y1, q[3])], ["e", Vector3(q[2], y0, q[1]), Vector3(q[2] + ot, y1, q[3])]]:
		if not str(s[0]) in sides:
			continue
		var L: float = maxf(s[2].x - s[1].x, s[2].z - s[1].z)
		var n := maxi(1, roundi(L / 3.0))
		for i in n:
			r.c3(c, 0.045)
			var a: Vector3 = s[1]
			var b: Vector3 = s[2]
			if s[2].x - s[1].x > s[2].z - s[1].z:
				a.x = lerpf(s[1].x, s[2].x, float(i) / n) + 0.004; b.x = lerpf(s[1].x, s[2].x, float(i + 1) / n) - 0.004
			else:
				a.z = lerpf(s[1].z, s[2].z, float(i) / n) + 0.004; b.z = lerpf(s[1].z, s[2].z, float(i + 1) / n) - 0.004
			r.box(a, b, mat)
			if o.has("stripe"):
				r.c3(o.stripe, 0.04)
				var h := (y1 - y0) * 0.16
				r.box(Vector3(a.x - 0.012, y0 + (y1 - y0) * 0.18, a.z - 0.012), Vector3(b.x + 0.012, y0 + (y1 - y0) * 0.18 + h, b.z + 0.012), mat)


static func _awning(r: PlaceMesh, o: Dictionary) -> void:
	var c := _c(o, "color", [0.6, 0.1, 0.08])
	if str(o.get("kind", "cloth")) == "cloth":
		Front.awning(r, [o.axis, float(o.at), float(o.dir)], float(o.s0), float(o.s1), float(o.y), float(o.get("depth", 1.0)), Color(c[0], c[1], c[2]))
		return
	# a flat steel canopy hung on rods
	var f := [str(o.axis), float(o.at), float(o.dir)]
	r.c3(c, 0.04)
	r.wbox(f, o.s0, o.s1, float(o.y), float(o.y) + 0.16, 0.0, float(o.get("depth", 1.0)), "alum")
	var n := maxi(1, roundi((float(o.s1) - float(o.s0)) / 2.5))
	r.plain()
	for i in n + 1:
		var s := lerpf(float(o.s0) + 0.15, float(o.s1) - 0.15, float(i) / n)
		r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], s, float(o.y) + 1.0, 0.0), BarMesh.wall_pt(f[0], f[1], f[2], s, float(o.y) + 0.16, float(o.get("depth", 1.0)) - 0.15), 0.015, "iron", 5)


static func _column(r: PlaceMesh, o: Dictionary) -> void:
	var p := Vector3(o.at[0], float(o.get("y0", 0.0)), o.at[1])
	var h := float(o.h)
	var w := float(o.get("w", 0.3))
	r.c3(_c(o, "color", [0.7, 0.66, 0.56]), 0.04)
	r.box(p - Vector3(w * 0.5, 0, w * 0.5), p + Vector3(w * 0.5, h, w * 0.5), str(o.get("mat", "paint")))
	if o.has("base"):
		r.c3(o.base[1], 0.06)
		var b := float(o.base[2])
		r.box(p - Vector3(w * 0.5 + 0.12, 0, w * 0.5 + 0.12), p + Vector3(w * 0.5 + 0.12, b, w * 0.5 + 0.12), str(o.base[0]))
		r.c3([0.66, 0.64, 0.58])
		r.box(p + Vector3(-w * 0.5 - 0.16, b, -w * 0.5 - 0.16), p + Vector3(w * 0.5 + 0.16, b + 0.08, w * 0.5 + 0.16), "stone")
	r.solid(p + Vector3.UP * h * 0.5, Vector3(w, h, w))


# A plank porch with posts and a shed roof along the front: x0..x1, z (wall) out to z - depth.
static func _porch(r: PlaceMesh, o: Dictionary) -> void:
	var x0 := float(o.x0); var x1 := float(o.x1); var z := float(o.z); var dp := float(o.get("depth", 2.4)); var y := float(o.get("y", 3.1))
	var c := _c(o, "color", [0.42, 0.28, 0.18])
	r.push(Vector3.ZERO, float(o.get("turn", 0.0)))
	var n := roundi(dp / 0.16)
	for i in n:
		r.c3(c, 0.15)
		r.box(Vector3(x0, 0.0, z - dp * (i + 1) / n + 0.005), Vector3(x1, 0.10, z - dp * i / n - 0.005), "plank")
	r.solid(Vector3((x0 + x1) * 0.5, 0.045, z - dp * 0.5), Vector3(x1 - x0, 0.11, dp))
	var m := maxi(1, roundi((x1 - x0) / 3.0))
	for i in m + 1:
		var x := lerpf(x0 + 0.15, x1 - 0.15, float(i) / m)
		r.c3(c, 0.08)
		r.soft(Vector3(x, y * 0.5, z - dp + 0.15), Vector3(0.16, y, 0.16), 0.02, "wood")
		r.solid(Vector3(x, y * 0.5, z - dp + 0.15), Vector3(0.18, y, 0.18))
		if i < m:
			for s: float in [0.0, 1.0]:
				var xx := lerpf(x0 + 0.15, x1 - 0.15, float(i + s) / m)
				r.pipe(Vector3(xx, y - 0.7, z - dp + 0.15), Vector3(xx + (0.6 if s == 0.0 else -0.6), y - 0.1, z - dp + 0.15), 0.04, "wood", 5)
	r.c3(c, 0.05)
	r.box(Vector3(x0, y - 0.05, z - dp + 0.06), Vector3(x1, y + 0.15, z - dp + 0.24), "wood")
	r.c3(_c(o, "roof", [0.50, 0.47, 0.44]))
	r.face([Vector3(x1 + 0.2, y + 0.12, z - dp - 0.25), Vector3(x0 - 0.2, y + 0.12, z - dp - 0.25), Vector3(x0 - 0.2, y + 0.8, z), Vector3(x1 + 0.2, y + 0.8, z)], str(o.get("mat", "corrugated")), true)
	r.pop()


# Glass lean-to in front of a wall: curved bronze ribs. x0..x1 at z (wall), depth, head y.
static func _solarium(r: PlaceMesh, o: Dictionary) -> void:
	var x0 := float(o.x0); var x1 := float(o.x1); var z := float(o.z); var dp := float(o.get("depth", 2.2)); var y := float(o.get("y", 3.0)); var sill := 0.5
	r.push(Vector3.ZERO, float(o.get("turn", 0.0)))
	var prof := [[dp, sill], [dp, y * 0.58], [dp * 0.94, y * 0.72], [dp * 0.78, y * 0.84], [dp * 0.5, y * 0.93], [0.0, y]]
	var n := maxi(1, roundi((x1 - x0) / 1.05))
	r.c3(_c(o, "base", [0.42, 0.20, 0.14]))
	r.box(Vector3(x0, 0, z - dp - 0.1), Vector3(x1, sill, z - dp + 0.1), "brick")
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		r.c3(_c(o, "frame", [0.30, 0.22, 0.16]))
		for j in prof.size() - 1:
			var a: Array = prof[j]
			var b: Array = prof[j + 1]
			r.pipe(Vector3(x, a[1], z - float(a[0])), Vector3(x, b[1], z - float(b[0])), 0.035, "paint", 5)
	for j in prof.size() - 1:
		var a: Array = prof[j]
		var b: Array = prof[j + 1]
		r.c3(_c(o, "frame", [0.30, 0.22, 0.16]))
		r.pipe(Vector3(x0, a[1], z - float(a[0])), Vector3(x1, a[1], z - float(a[0])), 0.025, "paint", 5)
		r.plain()
		for i in n:
			if r.rng.randf() < 0.12:
				continue  # gone
			var xa := lerpf(x0, x1, float(i) / n)
			var xb := lerpf(x0, x1, float(i + 1) / n)
			r.face([Vector3(xb, a[1], z - float(a[0])), Vector3(xa, a[1], z - float(a[0])), Vector3(xa, b[1], z - float(b[0])), Vector3(xb, b[1], z - float(b[0]))], "glass", true)
	for x: float in [x0, x1]:
		var pts := [Vector3(x, 0.0, z)]
		pts.append(Vector3(x, 0.0, z - dp))
		for q: Array in prof:
			pts.append(Vector3(x, q[1], z - float(q[0])))
		r.face(pts, "glass", true)
	r.solid(Vector3((x0 + x1) * 0.5, y * 0.4, z - dp), Vector3(x1 - x0, y * 0.8, 0.15))
	for x: float in [x0, x1]:
		r.solid(Vector3(x, y * 0.45, z - dp * 0.5), Vector3(0.12, y * 0.9, dp))
	r.k.block(Vector3(x0, -0.5, z - dp) , Vector3(x1, 0.12, z), "") if float(o.get("turn", 0.0)) == 0.0 else r.solid(Vector3((x0 + x1) * 0.5, -0.19, z - dp * 0.5), Vector3(x1 - x0, 0.62, dp))
	r.c3(_c(o, "floor", [0.5, 0.26, 0.17]))
	r.level([x0, z - dp, x1, z], 0.121, "quarry")
	r.pop()


static func _parapet(r: PlaceMesh, o: Dictionary) -> void:  # a raised piece of wall behind the sign: s0..s1 on side f
	var f := [str(o.axis), float(o.at), float(o.dir)]
	r.c3(o.color)
	r.wbox(f, o.s0, o.s1, o.y0, o.y1, -float(o.get("t", 0.4)), float(o.get("out", 0.12)), str(o.get("mat", "stucco")))
	r.c3(_c(o, "cap", [0.4, 0.38, 0.35]))
	r.wbox(f, float(o.s0) - 0.05, float(o.s1) + 0.05, o.y1, float(o.y1) + 0.1, -float(o.get("t", 0.4)) - 0.05, float(o.get("out", 0.12)) + 0.05, "alum")
