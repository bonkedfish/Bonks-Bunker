# SmoothKit - D-216 rounded shapes for generated landmarks: turned (lathed) things, cushions with soft edges, cloth and sofas
# swept along a curve. Writes smooth-shaded triangles into a LandmarkKit's per-material meshes, so pieces cost no extra draw calls.
# Tool time only. Depends on: LandmarkKit.
extends RefCounted


# One triangle with its own normals; the winding is put right from the normals.
static func tri(k: LandmarkKit, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, mat: String) -> void:
	var g := (b - a).cross(c - a)
	if g.length_squared() < 1e-12:
		return
	var worn := k.worn_look(mat) != ""  # D-218: worn materials carry more per vertex
	var st: SurfaceTool = k._st(mat, (a + b + c) / 3.0)
	var flip := g.dot(na + nb + nc) > 0.0  # Godot's front faces are clockwise
	for i: int in ([0, 2, 1] if flip else [0, 1, 2]):
		if worn:
			k.worn_vertex(st)
		st.set_normal((k.frame.basis * [na, nb, nc][i]).normalized())
		st.add_vertex(k.frame * [a, b, c][i])
	k._tris += 1


static func quad(k: LandmarkKit, p: Array, n: Array, mat: String) -> void:
	tri(k, p[0], p[1], p[2], n[0], n[1], n[2], mat)
	tri(k, p[0], p[2], p[3], n[0], n[2], n[3], mat)


# Profile [r, y] turned round `xf`'s y axis.
static func lathe(k: LandmarkKit, xf: Transform3D, prof: Array, mat: String, sides := 14) -> void:
	for i in prof.size() - 1:
		var r0 := float(prof[i][0]); var y0 := float(prof[i][1]); var r1 := float(prof[i + 1][0]); var y1 := float(prof[i + 1][1])
		var n2 := Vector2(y1 - y0, r0 - r1).normalized()  # outward for a profile drawn from the bottom up
		for s in sides:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var up := Vector3.UP * n2.y
			var p := [xf * (d0 * r0 + Vector3.UP * y0), xf * (d1 * r0 + Vector3.UP * y0), xf * (d1 * r1 + Vector3.UP * y1), xf * (d0 * r1 + Vector3.UP * y1)]
			var m0 := xf.basis * (d0 * n2.x + up)
			var m1 := xf.basis * (d1 * n2.x + up)
			quad(k, p, [m0, m1, m1, m0], mat)


# A cushion / panel: a box with rounded edges (radius r).
static func soft_box(k: LandmarkKit, xf: Transform3D, size: Vector3, r: float, mat: String) -> void:
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)))
	var inner := h - Vector3.ONE * r
	for axis in 3:
		for sgn: float in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var us := [-h[u], -h[u] + r * 0.42, -h[u] + r, h[u] - r, h[u] - r * 0.42, h[u]]
			var vs := [-h[v], -h[v] + r * 0.42, -h[v] + r, h[v] - r, h[v] - r * 0.42, h[v]]
			var pos := []
			var nor := []
			for i in 6:
				for j in 6:
					var p := Vector3.ZERO
					p[axis] = sgn * h[axis]
					p[u] = us[i]
					p[v] = vs[j]
					var q := p.clamp(-inner, inner)
					var n := (p - q).normalized()
					pos.append(xf * (q + n * r))
					nor.append(xf.basis * n)
			for i in 5:
				for j in 5:
					var a := i * 6 + j
					quad(k, [pos[a], pos[a + 6], pos[a + 7], pos[a + 1]], [nor[a], nor[a + 6], nor[a + 7], nor[a + 1]], mat)


# A profile [[out, y], ...] swept along a horizontal path; ruffle(s, i) -> extra metres outward at s metres along (pleats, folds).
# `out` points to the left of the path's direction. closed profile ends are left open.
static func sweep(k: LandmarkKit, xf: Transform3D, path: PackedVector2Array, prof: Array, mat: String, step := 0.05,
		pleat_m := 0.0, pleat_d := 0.0, pleat_from := 0) -> void:
	var pts := PackedVector2Array()
	var dirs := PackedVector2Array()
	var dist := PackedFloat32Array()
	var run := 0.0
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var n := maxi(1, ceili(a.distance_to(b) / step))
		for j in n + (1 if i == path.size() - 2 else 0):
			pts.append(a.lerp(b, float(j) / n))
			dist.append(run + a.distance_to(b) * j / n)
		run += a.distance_to(b)
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		dirs.append(Vector2(-d.y, d.x))
	var m := prof.size()
	var grid := []
	for i in pts.size():
		var fold := pleat_d * absf(sin(PI * dist[i] / pleat_m)) if pleat_m > 0.0 else 0.0
		for j in m:
			var o := float(prof[j][0]) + (fold if j >= pleat_from else 0.0)
			grid.append(Vector3(pts[i].x + dirs[i].x * o, float(prof[j][1]), pts[i].y + dirs[i].y * o))
	var nor := []
	for i in pts.size():
		for j in m:
			var du: Vector3 = grid[mini(i + 1, pts.size() - 1) * m + j] - grid[maxi(i - 1, 0) * m + j]
			var dv: Vector3 = grid[i * m + mini(j + 1, m - 1)] - grid[i * m + maxi(j - 1, 0)]
			nor.append(du.cross(dv).normalized())
	for i in pts.size() - 1:
		for j in m - 1:
			var a := i * m + j
			var ids := [a, a + m, a + m + 1, a + 1]
			quad(k, ids.map(func(x: int) -> Vector3: return xf * grid[x]), ids.map(func(x: int) -> Vector3: return xf.basis * nor[x]), mat)


# Points of an arc (angles in degrees, 0 = +x, 90 = +z).
static func arc(c: Vector2, r: float, a0: float, a1: float, n := 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


static func tube(k: LandmarkKit, a: Vector3, b: Vector3, r: float, mat: String, sides := 8) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
	lathe(k, Transform3D(Basis(x, y, x.cross(y)), a), [[r, 0.0], [r, d.length()]], mat, sides)


static func solid(k: LandmarkKit, xf: Transform3D, size: Vector3) -> void:
	k.box_xf(xf, size, "", true)


# D-218 a cheap cushion (20 triangles): puffed front (+z) with sloping shoulders, flat back. For things that come by the hundred (theatre seats).
static func pad(k: LandmarkKit, xf: Transform3D, size: Vector3, r: float, mat: String) -> void:
	var h := size * 0.5
	var f := [Vector3(-h.x + r, -h.y + r, h.z), Vector3(h.x - r, -h.y + r, h.z), Vector3(h.x - r, h.y - r, h.z), Vector3(-h.x + r, h.y - r, h.z)]
	var s := [Vector3(-h.x, -h.y, h.z - r), Vector3(h.x, -h.y, h.z - r), Vector3(h.x, h.y, h.z - r), Vector3(-h.x, h.y, h.z - r)]
	var b := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z)]
	var nf := []
	var ns := []
	for i in 4:
		var o := Vector3(signf((f[i] as Vector3).x), signf((f[i] as Vector3).y), 0)
		nf.append(xf.basis * (o * 0.28 + Vector3.BACK).normalized())
		ns.append(xf.basis * (o + Vector3.BACK * 0.35).normalized())
	quad(k, f.map(func(v: Vector3) -> Vector3: return xf * v), nf, mat)
	for i in 4:
		var j := (i + 1) % 4
		quad(k, [xf * (f[i] as Vector3), xf * (s[i] as Vector3), xf * (s[j] as Vector3), xf * (f[j] as Vector3)], [nf[i], ns[i], ns[j], nf[j]], mat)
		quad(k, [xf * (s[i] as Vector3), xf * (b[i] as Vector3), xf * (b[j] as Vector3), xf * (s[j] as Vector3)], [ns[i], ns[i], ns[j], ns[j]], mat)
	var nb := xf.basis * Vector3.FORWARD
	quad(k, b.map(func(v: Vector3) -> Vector3: return xf * v), [nb, nb, nb, nb], mat)
