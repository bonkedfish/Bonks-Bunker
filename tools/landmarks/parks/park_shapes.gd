# ParkShapes - D-227 shapes the park pieces need and the place pen lacks: a profile swept along a line (slides, tubes, belts), a board cut from an outline, a flat rounded patch with its kerb, a net of
# wire. Depends on: PlaceMesh.
extends RefCounted


# prof = the cross-section (x to the right of the way, y up). both = seen from inside too.
static func sweep(r: PlaceMesh, pts: PackedVector3Array, prof: PackedVector2Array, mat: String, both := false) -> void:
	var s := r.st(mat)
	var rows: Array = []
	var nrm: Array = []
	var way := 0.0
	var ways: Array = []
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.98 else Vector3.RIGHT
		var up := side.cross(d)
		if i > 0:
			way += pts[i].distance_to(pts[i - 1])
		ways.append(way)
		var row := PackedVector3Array()
		var ns := PackedVector3Array()
		for k in prof.size():
			var t := prof[mini(k + 1, prof.size() - 1)] - prof[maxi(k - 1, 0)]
			if prof[0].distance_to(prof[-1]) < 0.001 and (k == 0 or k == prof.size() - 1):
				t = prof[1] - prof[-2]
			var n2 := Vector2(-t.y, t.x).normalized()
			row.append(pts[i] + side * prof[k].x + up * prof[k].y)
			ns.append(side * n2.x + up * n2.y)
		rows.append(row)
		nrm.append(ns)
	for sg: float in ([1.0, -1.0] if both else [1.0]):
		for i in pts.size() - 1:
			for k in prof.size() - 1:
				var p := [rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]
				var n := [nrm[i][k] * sg, nrm[i][k + 1] * sg, nrm[i + 1][k + 1] * sg, nrm[i + 1][k] * sg]
				var uv := [Vector2(prof[k].x, ways[i]), Vector2(prof[k + 1].x, ways[i]), Vector2(prof[k + 1].x, ways[i + 1]), Vector2(prof[k].x, ways[i + 1])]
				var g: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
				var turn: bool = g.dot(n[0] + n[1] + n[2] + n[3]) > 0.0
				for j: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
					r.vert(s, p[j], n[j], uv[j])
				r.tris += 2


# A board of thickness t standing in the y-z plane at x; outline = [[z, y], ...].
static func board(r: PlaceMesh, outline: Array, x: float, t: float, mat: String) -> void:
	var poly := PackedVector2Array()
	for q: Array in outline:
		poly.append(Vector2(q[0], q[1]))
	var idx := Geometry2D.triangulate_polygon(poly)
	var s := r.st(mat)
	for sg: float in [-1.0, 1.0]:
		for i in range(0, idx.size(), 3):
			var p: Array = [0, 1, 2].map(func(j: int) -> Vector3: return Vector3(x + sg * t * 0.5, poly[idx[i + j]].y, poly[idx[i + j]].x))
			var turn: bool = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).x * sg > 0.0
			for j: int in ([0, 2, 1] if turn else [0, 1, 2]):
				r.vert(s, p[j], Vector3(sg, 0, 0), Vector2(p[j].z, p[j].y))
			r.tris += 1
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n2 := Vector2((b - a).y, -(b - a).x).normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n2 * 0.01, poly):
			n2 = -n2
		var n := Vector3(0, n2.y, n2.x)
		r._poly(s, [Vector3(x - t * 0.5, a.y, a.x), Vector3(x + t * 0.5, a.y, a.x), Vector3(x + t * 0.5, b.y, b.x), Vector3(x - t * 0.5, b.y, b.x)], [n, n, n, n], mat)


# Points of a rounded outline: power 2 = ellipse, more = squarer.
static func outline(c: Vector3, rx: float, rz: float, power: float, n := 40) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		var u := cos(a)
		var v := sin(a)
		out.append(c + Vector3(signf(u) * pow(absf(u), 2.0 / power) * rx, 0, signf(v) * pow(absf(v), 2.0 / power) * rz))
	return out


static func blob(r: PlaceMesh, c: Vector3, rx: float, rz: float, power: float, mat: String, n := 40) -> void:
	var p := outline(c, rx, rz, power, n)
	var s := r.st(mat)
	for i in p.size():
		for v: Vector3 in [c, p[i], p[(i + 1) % p.size()]]:
			r.vert(s, v, Vector3.UP, Vector2(v.x, v.z))
		r.tris += 1


# A concrete rim round it: w wide, h high.
static func kerb(r: PlaceMesh, c: Vector3, rx: float, rz: float, power: float, w: float, h: float, mat := "concrete", n := 40) -> void:
	var a := outline(c, rx, rz, power, n)
	var b := outline(c, rx + w, rz + w, power, n)
	var s := r.st(mat)
	for i in a.size():
		var j := (i + 1) % a.size()
		var out := (b[i] - a[i]).normalized()
		var y := Vector3(0, h, 0)
		r._poly(s, [a[i] + y, b[i] + y, b[j] + y, a[j] + y], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], mat)
		r._poly(s, [a[i], a[i] + y, a[j] + y, a[j]], [-out, -out, -out, -out], mat)
		r._poly(s, [b[i] - y * 2.0, b[i] + y, b[j] + y, b[j] - y * 2.0], [out, out, out, out], mat)


# A sheet of wire between corners a (low) - b (low) - c (high) - d (high), from both sides; the shader draws the wires.
static func wire(r: PlaceMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var s := r.st("chainlink")
	var n := (b - a).cross(d - a).normalized()
	r.col = Color.WHITE
	for v: Vector3 in [a, c, b, a, d, c]:
		r.vert(s, v, n, Vector2.ZERO)
	r.tris += 2
