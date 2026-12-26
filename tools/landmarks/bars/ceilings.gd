# BarCeilings - D-218 one ceiling per kind of room: coffer (copper sheet between beams), vault (brick arches on steel beams), checker (the floor again),
# truss (barn timbers on tin), rafters (boards on joists), pipes (concrete with pipes and a duct), plain (painted plaster).
# Depends on: BarMesh.
extends RefCounted


# room.ceiling = [kind, material, tint, {options}]
static func build(r: BarMesh, room: Dictionary, y: float, top: float, holes: Array) -> void:
	var c: Array = room.ceiling
	var rc: Array = room.rect
	var mat := str(c[1])
	var tint := Color(c[2][0], c[2][1], c[2][2])
	var o: Dictionary = c[3] if c.size() > 3 else {}
	r.col = tint
	if str(c[0]) == "vault":
		_vault(r, rc, top, mat, tint, holes, float(o.get("step", 2.4)), float(o.get("rise", 0.3)))
		r.plain()
		return
	r.level(rc, top - 0.005, mat, holes, true)
	r.plain()
	match str(c[0]):
		"coffer": _coffer(r, rc, top, holes, float(o.get("step", 2.4)))
		"truss": _truss(r, rc, holes, top, float(o.get("step", 3.2)))
		"rafters": _rafters(r, rc, top, holes, float(o.get("step", 0.62)), o.get("color", [0.7, 0.55, 0.42]))
		"pipes": _pipes(r, rc, top, o)
	r.plain()


static func _crosses(holes: Array, a: Rect2) -> bool:
	for h: Rect2 in holes:
		if h.intersects(a):
			return true
	return false


# Timber beams both ways, a copper bead inside each field.
static func _coffer(r: BarMesh, rc: Array, top: float, holes: Array, step: float) -> void:
	var nx := maxi(1, roundi((float(rc[2]) - float(rc[0])) / step))
	var nz := maxi(1, roundi((float(rc[3]) - float(rc[1])) / step))
	r.tint(0.62, 0.5, 0.42)
	for i in nx + 1:
		var x := lerpf(rc[0], rc[2], float(i) / nx)
		if not _crosses(holes, Rect2(x - 0.11, rc[1], 0.22, float(rc[3]) - float(rc[1]))):
			r.box(Vector3(x - 0.11, top - 0.2, rc[1]), Vector3(x + 0.11, top, rc[3]), "walnut")
			r.box(Vector3(x - 0.07, top - 0.235, rc[1]), Vector3(x + 0.07, top - 0.2, rc[3]), "walnut")
	for i in nz + 1:
		var z := lerpf(rc[1], rc[3], float(i) / nz)
		if not _crosses(holes, Rect2(rc[0], z - 0.11, float(rc[2]) - float(rc[0]), 0.22)):
			r.box(Vector3(rc[0], top - 0.19, z - 0.11), Vector3(rc[2], top, z + 0.11), "walnut")
	r.plain()
	for i in nx:
		for j in nz:
			var a := Vector2(lerpf(rc[0], rc[2], float(i) / nx) + 0.11, lerpf(rc[1], rc[3], float(j) / nz) + 0.11)
			var b := Vector2(lerpf(rc[0], rc[2], float(i + 1) / nx) - 0.11, lerpf(rc[1], rc[3], float(j + 1) / nz) - 0.11)
			if _crosses(holes, Rect2(a, b - a)):
				continue
			for e: Array in [[a.x, a.y, b.x, a.y + 0.07], [a.x, b.y - 0.07, b.x, b.y], [a.x, a.y, a.x + 0.07, b.y], [b.x - 0.07, a.y, b.x, b.y]]:
				r.box(Vector3(e[0], top - 0.06, e[1]), Vector3(e[2], top, e[3]), "copper")
			var m := (a + b) * 0.5
			r.push(Vector3(m.x, top - 0.005, m.y), 0, 180)  # a pressed rose
			r.turned(Vector3.ZERO, [[0.42, 0.0], [0.40, 0.03], [0.33, 0.035], [0.30, 0.015], [0.18, 0.02], [0.12, 0.06], [0.0, 0.075]], "copper", 20)
			r.pop()


# Shallow brick barrels along z on riveted beams.
static func _vault(r: BarMesh, rc: Array, top: float, mat: String, tint: Color, holes: Array, step: float, rise: float) -> void:
	var n := maxi(1, roundi((float(rc[2]) - float(rc[0])) / step))
	var s := r.st(mat)
	for i in n:
		var x0 := lerpf(rc[0], rc[2], float(i) / n)
		var x1 := lerpf(rc[0], rc[2], float(i + 1) / n)
		var spans := [[float(rc[1]), float(rc[3])]]
		for h: Rect2 in holes:
			if h.position.x < x1 - 0.02 and h.end.x > x0 + 0.02:
				spans = [[float(rc[1]), h.position.y], [h.end.y, float(rc[3])]]
		r.col = tint * r.rng.randf_range(0.9, 1.08)
		r.col.a = 1.0
		for sp: Array in spans:
			if float(sp[1]) - float(sp[0]) < 0.05:
				continue
			for j in 8:
				var t0 := j / 8.0
				var t1 := (j + 1) / 8.0
				var f := func(t: float) -> Vector3: return Vector3(lerpf(x0, x1, t), top - rise * pow(absf(t * 2.0 - 1.0), 2.0) - 0.01, 0)
				var nf := func(t: float) -> Vector3: return Vector3(-(t * 2.0 - 1.0) * 4.0 * rise / (x1 - x0), -1, 0).normalized()
				var a: Vector3 = f.call(t0)
				var b: Vector3 = f.call(t1)
				var q := [Vector3(a.x, a.y, sp[1]), Vector3(b.x, b.y, sp[1]), Vector3(b.x, b.y, sp[0]), Vector3(a.x, a.y, sp[0])]
				var nn := [nf.call(t0), nf.call(t1), nf.call(t1), nf.call(t0)]
				for v: int in [0, 1, 2, 0, 2, 3]:
					r.vert(s, q[v], nn[v], Vector2(q[v].z, q[v].x))
				r.tris += 2
	r.plain()
	for i in range(1, n):
		var x := lerpf(rc[0], rc[2], float(i) / n)
		var z0 := float(rc[1])
		var z1 := float(rc[3])
		for h: Rect2 in holes:
			if h.position.x < x + 0.1 and h.end.x > x - 0.1:
				z0 = h.end.y
		r.box(Vector3(x - 0.09, top - rise - 0.10, z0), Vector3(x + 0.09, top - rise - 0.075, z1), "iron")
		r.box(Vector3(x - 0.02, top - rise - 0.08, z0), Vector3(x + 0.02, top - rise + 0.1, z1), "iron")
		var z := z0 + 0.3
		while z < z1:
			for e: float in [-0.06, 0.06]:
				r.push(Vector3(x + e, top - rise - 0.10, z), 0, 180)
				r.turned(Vector3.ZERO, [[0.016, 0.0], [0.012, 0.01], [0.0, 0.014]], "iron", 6)
				r.pop()
			z += 0.6


# Timber trusses across x, purlins along z.
static func _truss(r: BarMesh, rc: Array, holes: Array, top: float, step: float) -> void:
	var n := maxi(1, roundi((float(rc[3]) - float(rc[1])) / step))
	for i in range(1, n):
		var z := lerpf(rc[1], rc[3], float(i) / n)
		var x0 := float(rc[0])
		for h: Rect2 in holes:  # they stop at the stairs' opening, on a post
			if h.position.y - 0.3 < z and h.end.y + 0.3 > z:
				x0 = h.end.x + 0.08
				r.tint(0.7, 0.54, 0.4)
				r.box(Vector3(x0 - 0.02, top - 4.0, z - 0.09), Vector3(x0 + 0.16, top - 0.4, z + 0.09), "barnwood")
		var cx := (x0 + float(rc[2])) * 0.5
		var hw := (float(rc[2]) - x0) * 0.5
		r.vary(Color(0.8, 0.62, 0.46), 0.15)
		r.box(Vector3(x0, top - 0.62, z - 0.09), Vector3(rc[2], top - 0.42, z + 0.09), "barnwood")
		r.box(Vector3(x0, top - 0.16, z - 0.08), Vector3(rc[2], top, z + 0.08), "barnwood")
		var m := 6
		for j in m:
			var a := cx - hw + hw * 2.0 * j / m
			var b := cx - hw + hw * 2.0 * (j + 1) / m
			var up := j % 2 == 0
			var p := Vector3((a + b) * 0.5, top - 0.29, z)
			r.tbox(p, Vector3(Vector2(b - a, 0.26).length(), 0.1, 0.09), "barnwood", 0.0, 0.0, atan2(0.26, b - a) * (1.0 if up else -1.0))
			r.box(Vector3(b - 0.12, top - 0.64, z - 0.1), Vector3(b + 0.12, top - 0.40, z + 0.1), "iron")
	r.col = Color(0.62, 0.48, 0.36)
	for i in 7:
		var x := lerpf(float(rc[0]) + 0.5, float(rc[2]) - 0.5, i / 6.0)
		if _crosses(holes, Rect2(x - 0.1, rc[1], 0.2, float(rc[3]) - float(rc[1]))):
			continue
		r.box(Vector3(x - 0.05, top - 0.09, rc[1]), Vector3(x + 0.05, top - 0.005, rc[3]), "barnwood")


static func _rafters(r: BarMesh, rc: Array, top: float, holes: Array, step: float, c: Array) -> void:
	var n := maxi(1, roundi((float(rc[2]) - float(rc[0])) / step))
	for i in range(1, n):
		var x := lerpf(rc[0], rc[2], float(i) / n)
		if _crosses(holes, Rect2(x - 0.04, rc[1], 0.08, float(rc[3]) - float(rc[1]))):
			continue
		r.vary(Color(c[0], c[1], c[2]), 0.18)
		r.box(Vector3(x - 0.035, top - 0.19, rc[1]), Vector3(x + 0.035, top, rc[3]), "oak")
	var z := (float(rc[1]) + float(rc[3])) * 0.5
	r.col = Color(c[0], c[1], c[2]) * 0.8
	if holes.is_empty():
		r.box(Vector3(rc[0], top - 0.36, z - 0.09), Vector3(rc[2], top - 0.19, z + 0.09), "oak")


# o.runs [[x0, z0, x1, z1, radius, drop, material, tint], ...]; joints and hangers are added.
static func _pipes(r: BarMesh, _rc: Array, top: float, o: Dictionary) -> void:
	for q: Array in o.get("runs", []):
		var rad := float(q[4])
		var y := top - float(q[5])
		var a := Vector3(q[0], y, q[1])
		var b := Vector3(q[2], y, q[3])
		r.col = Color(q[7][0], q[7][1], q[7][2])
		r.pipe(a, b, rad, str(q[6]), 12, true)
		var d := (b - a).normalized()
		var s := 0.8
		while s < a.distance_to(b) - 0.2:
			var p := a + d * s
			r.pipe(p - d * 0.05, p + d * 0.05, rad * 1.22, str(q[6]), 12, true)
			r.pipe(p + Vector3.UP * rad, p + Vector3.UP * (top - y), 0.008, "iron", 4)
			s += 2.1
