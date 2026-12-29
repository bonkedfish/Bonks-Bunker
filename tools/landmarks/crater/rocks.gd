# CraterRocks - D-224 C: clods, boulders and lumps of fused sand. They wear the crater's ground material, so they cost no draw call of their own: vertex colour =
# CraterShape.stuff (burnt, glass, track, rubble), UV = place on the map. Tool time only. Depends on: nothing.
extends RefCounted

static var _ico: Array = []


# Unit sphere, faces cut `n` times: [points, triangle indices].
static func _sphere(n: int) -> Array:
	if _ico.size() > n:
		return _ico[n]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var p := PackedVector3Array()
	for v: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		p.append(v.normalized())
	var f := PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	_ico = [[p, f]]
	for level in n:
		p = (_ico[level][0] as PackedVector3Array).duplicate()
		f = _ico[level][1]
		var mid := {}
		var g := PackedInt32Array()
		for i in range(0, f.size(), 3):
			var e := []
			for k in 3:
				var a := f[i + k]
				var b := f[i + (k + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(key):
					mid[key] = p.size()
					p.append(((p[a] + p[b]) * 0.5).normalized())
				e.append(mid[key])
			g.append_array([f[i], e[0], e[2], f[i + 1], e[1], e[0], f[i + 2], e[2], e[1], e[0], e[1], e[2]])
		_ico.append([p, g])
	return _ico[n]


# Points of one boulder round the origin: an uneven block with flat broken faces.
static func points(size: Vector3, seed_: int, detail: int) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var cuts := []
	for i in 9:   # planes that broke it
		var n := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		cuts.append([n, rng.randf_range(0.62, 0.92)])
	var out := PackedVector3Array()
	for v: Vector3 in _sphere(detail)[0]:
		var r := 1.0
		for c: Array in cuts:
			var d := v.dot(c[0])
			if d > 0.05:
				r = minf(r, float(c[1]) / d)
		var w := v * r
		w += v * (sin(v.x * 9.0 + seed_) * sin(v.y * 8.0 + 2.0) * sin(v.z * 10.0 + 1.0)) * 0.07
		w += v * (sin(v.x * 23.0 + v.y * 11.0 + seed_) * sin(v.z * 21.0 - v.y * 13.0)) * 0.022
		out.append(w * size * 0.5)
	return out


# Adds it to a mesh being made. xf = where (landmark frame), stuff = its vertex colour, map = the landmark's place on the map (for UV).
static func add(st: SurfaceTool, pts: PackedVector3Array, detail: int, xf: Transform3D, stuff: Color, map: Vector2) -> void:
	var f: PackedInt32Array = _sphere(detail)[1]
	var nor := PackedVector3Array()
	nor.resize(pts.size())
	for i in range(0, f.size(), 3):
		var g := (pts[f[i + 1]] - pts[f[i]]).cross(pts[f[i + 2]] - pts[f[i]])
		for k in 3:
			nor[f[i + k]] += g
	for i in range(0, f.size(), 3):
		var flat_ := (pts[f[i + 1]] - pts[f[i]]).cross(pts[f[i + 2]] - pts[f[i]]).normalized()
		for k: int in [0, 2, 1]:   # clockwise = front
			var p := xf * pts[f[i + k]]
			st.set_normal((xf.basis * nor[f[i + k]].normalized().lerp(flat_, 0.12)).normalized())
			st.set_uv(Vector2(p.x, p.z) + map)
			st.set_color(stuff)
			st.add_vertex(p)
