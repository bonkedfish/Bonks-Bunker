# CasinoMesh - D-200 small mesh builders for the casino furniture (built once per kind, shared by every copy):
# a flat-topped slab from a 2D outline, an arc of rail, and a simple box; all into a SurfaceTool per material.
# D-216: lathe (stools, the roulette bowl) and sweep (the padded rail) with smooth normals, stool() = a gaming stool.
# Depends on: nothing.
class_name CasinoMesh
extends RefCounted


# Outline pts (x, z) in either winding, from y0 to y1: top, sides (no bottom). Materials draw both faces.
static func slab(st: SurfaceTool, pts_in: PackedVector2Array, y0: float, y1: float) -> void:
	var pts := pts_in
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	if area < 0.0:
		pts = pts.duplicate()
		pts.reverse()
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(c.x, c.y))
		st.add_vertex(Vector3(c.x, y1, c.y))
		st.set_uv(Vector2(b.x, b.y))
		st.add_vertex(Vector3(b.x, y1, b.y))
		st.set_uv(Vector2(a.x, a.y))
		st.add_vertex(Vector3(a.x, y1, a.y))
		var nrm := Vector3(b.y - a.y, 0.0, -(b.x - a.x)).normalized()
		_quad(st, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), nrm)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3) -> void:
	for v: Vector3 in [a, c, b, a, d, c]:
		st.set_normal(nrm)
		st.set_uv(Vector2(v.x + v.z, v.y))
		st.add_vertex(v)


# A padded rail along an arc (centre c, radii r0..r1, angles a0..a1 in the xz plane, 0 = +x toward +z), y0..y1.
static func rail(st: SurfaceTool, c: Vector2, r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, segs: int) -> void:
	for i in segs:
		var t0 := lerpf(a0, a1, float(i) / segs)
		var t1 := lerpf(a0, a1, float(i + 1) / segs)
		var pts := PackedVector2Array([
			c + Vector2(cos(t0), sin(t0)) * r0, c + Vector2(cos(t0), sin(t0)) * r1,
			c + Vector2(cos(t1), sin(t1)) * r1, c + Vector2(cos(t1), sin(t1)) * r0])
		slab(st, pts, y0, y1)


static func box(st: SurfaceTool, lo: Vector3, hi: Vector3) -> void:
	slab(st, PackedVector2Array([Vector2(lo.x, lo.z), Vector2(lo.x, hi.z), Vector2(hi.x, hi.z), Vector2(hi.x, lo.z)]), lo.y, hi.y)


# Finishes a set of SurfaceTools {material id: st} into one ArrayMesh with CasinoKit materials.
static func finish(sts: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for id: String in sts:
		var st: SurfaceTool = sts[id]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, CasinoKit.mat(id))
	return mesh


static func tools(ids: Array) -> Dictionary:
	var out := {}
	for id: String in ids:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		out[id] = st
	return out


static func arc_pts(c: Vector2, r: float, a0: float, a1: float, segs: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in segs + 1:
		var t := lerpf(a0, a1, float(i) / segs)
		out.append(c + Vector2(cos(t), sin(t)) * r)
	return out


# D-216 a profile of (radius, height) points turned about the vertical axis at `c`. planar: a texture
# laid over it from above, this radius wide (the roulette wheel's numbers).
static func lathe(st: SurfaceTool, c: Vector3, prof: PackedVector2Array, segs := 20, planar := 0.0) -> void:
	for i in prof.size() - 1:
		var a := prof[i]
		var b := prof[i + 1]
		var d := (b - a).normalized()
		for s in segs:
			var t0 := TAU * s / segs
			var t1 := TAU * (s + 1) / segs
			for e: Array in [[a, t0], [b, t0], [b, t1], [a, t0], [b, t1], [a, t1]]:
				var p: Vector2 = e[0]
				var dir := Vector3(cos(e[1]), 0.0, sin(e[1]))
				st.set_normal((dir * d.y - Vector3.UP * d.x).normalized())
				st.set_uv(Vector2(float(e[1]) / TAU * 4.0, p.y * 2.0 + p.x) if planar <= 0.0 else Vector2(dir.x, dir.z) * p.x / planar * 0.5 + Vector2(0.5, 0.5))
				st.add_vertex(c + dir * p.x + Vector3.UP * p.y)


# D-216 an oval bar (half sizes w across, h up) along the points `path` (x, z) at height y; round = closed.
static func sweep(st: SurfaceTool, path: PackedVector2Array, y: float, w: float, h: float, closed: bool, sides := 10) -> void:
	var n := path.size()
	var last := n if closed else n - 1
	for i in last:
		for s in sides:
			var q: Array[Vector3] = []
			var nr: Array[Vector3] = []
			for e: Vector2i in [Vector2i(i, s), Vector2i(i + 1, s), Vector2i(i + 1, s + 1), Vector2i(i, s + 1)]:
				var k := e.x % n if closed else e.x
				var before := path[posmod(k - 1, n) if closed else maxi(k - 1, 0)]
				var after := path[(k + 1) % n if closed else mini(k + 1, n - 1)]
				var out := (after - before).normalized().orthogonal()
				var a := TAU * e.y / sides
				q.append(Vector3(path[k].x + out.x * cos(a) * w, y + sin(a) * h, path[k].y + out.y * cos(a) * w))
				nr.append(Vector3(out.x * cos(a) / w, sin(a) / h, out.y * cos(a) / w).normalized())
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(nr[k])
				st.set_uv(Vector2(float(i) * 0.3, float(s) / sides))
				st.add_vertex(q[k])


# D-218 the moulded skirt under a table top along `path` (x, z), hanging from y: a panel between two beads, small raised fields, and a row of
# upholstery nails where the padding meets the wood.
static func apron(wood: SurfaceTool, brass: SurfaceTool, path: PackedVector2Array, y: float, closed: bool) -> void:
	var inner := PackedVector2Array()
	for p in path:
		inner.append(p * 0.975)
	sweep(wood, inner, y - 0.045, 0.014, 0.046, closed, 4)
	sweep(wood, path, y - 0.004, 0.02, 0.012, closed, 8)
	sweep(wood, path, y - 0.092, 0.016, 0.011, closed, 8)
	var n := path.size() if closed else path.size() - 1
	var run := 0.0
	for i in n:
		var a := path[i]
		var b := path[(i + 1) % path.size()]
		var len := a.distance_to(b)
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		if out.dot((a + b) * 0.5) < 0.0:
			out = -out
		if len > 0.2:  # a straight side: raised fields
			var k := maxi(roundi(len / 0.42), 1)
			for f in k:
				var c := a.lerp(b, (f + 0.5) / k)
				var d := (b - a).normalized() * (len / k * 0.5 - 0.035)
				slab(wood, PackedVector2Array([c - d, c + d, c + d - out * 0.02, c - d - out * 0.02]), y - 0.076, y - 0.02)
		var t := fposmod(0.05 - run, 0.05)
		while t < len:  # nails every 5 cm
			var at := a.lerp(b, t / len) + out * 0.028
			lathe(brass, Vector3(at.x, y + 0.045, at.y), PackedVector2Array([Vector2(0.0, -0.0055), Vector2(0.0055, 0.0), Vector2(0.0, 0.0055)]), 5)
			t += 0.05
		run += len


# D-216 a stool or chair at p, its sitter looking along `look`: brass foot, column and foot ring, padded seat top at h,
# a curved back when `back`.
static func stool(brass: SurfaceTool, leather: SurfaceTool, p: Vector3, look: Vector2, h: float, back := true, ring := 0.22) -> void:
	lathe(brass, p, PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.24, 0.012), Vector2(0.08, 0.035), Vector2(0.03, 0.06), Vector2(0.03, h - 0.1), Vector2(0.09, h - 0.09)]), 16)
	if ring > 0.0:
		var c := PackedVector2Array()
		for i in 16:
			c.append(Vector2(p.x, p.z) + Vector2(cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * 0.19)
		sweep(brass, c, p.y + ring, 0.011, 0.011, true, 6)
		for a in [0.0, PI * 0.5]:
			var d := Vector2(cos(a), sin(a)) * 0.19
			sweep(brass, PackedVector2Array([Vector2(p.x, p.z) - d, Vector2(p.x, p.z) + d]), p.y + ring, 0.007, 0.007, false, 5)
	lathe(leather, p, PackedVector2Array([Vector2(0.17, h - 0.09), Vector2(0.2, h - 0.075), Vector2(0.21, h - 0.04), Vector2(0.195, h - 0.01), Vector2(0.15, h + 0.004), Vector2(0.0, h)]), 18)
	if back:
		var b := look.normalized() * -1.0
		var arc := PackedVector2Array()
		for i in 11:
			var a := lerpf(-1.05, 1.05, i / 10.0)
			arc.append(Vector2(p.x, p.z) + b.rotated(a) * 0.215)
		sweep(leather, arc, p.y + h + 0.17, 0.022, 0.085, false, 8)
		for i: int in [2, 8]:
			var at := Vector3(arc[i].x, p.y, arc[i].y)
			lathe(brass, at, PackedVector2Array([Vector2(0.009, h - 0.06), Vector2(0.009, h + 0.12)]), 6)


# D-216 a brass-rimmed cup holder sunk in the rail at p, with somebody's drink in it when `full`.
static func cup(brass: SurfaceTool, black: SurfaceTool, drink: SurfaceTool, p: Vector3, full: bool) -> void:
	lathe(brass, p, PackedVector2Array([Vector2(0.05, -0.01), Vector2(0.049, 0.004), Vector2(0.041, 0.005), Vector2(0.039, -0.004)]), 16)
	lathe(black, p, PackedVector2Array([Vector2(0.04, 0.001), Vector2(0.0, 0.0005)]), 14)
	if full:
		lathe(drink, p, PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.034, 0.055), Vector2(0.0, 0.055)]), 12)
