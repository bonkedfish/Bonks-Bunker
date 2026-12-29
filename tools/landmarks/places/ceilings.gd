# PlaceCeilings - D-224 grid (dropped tiles on T-bars, some hanging or gone, troffers with a few tubes still on), deck (open steel joists under a metal deck, for the big stores),
# plaster (painted, for motel rooms and toilets), dark (black, for the auditoriums). look = [kind, colour, {lit: share of troffers that glow, step}]. Depends on: PlaceMesh.
extends RefCounted

const Glow := preload("res://tools/landmarks/casino/shell.gd")


static func build(r: PlaceMesh, look: Array, rc: Array, y: float, top: float, _slab: float, wells: Array) -> void:
	var o: Dictionary = look[2] if look.size() > 2 else {}
	match str(look[0]):
		"grid": _grid(r, rc, y, top, o, wells, str(o.get("mat", "ceil_tile")), look[1] if o.has("mat") else [])
		"grid_pale": _grid(r, rc, y, top, o, wells, "ceil_board", look[1])
		"deck": _deck(r, rc, top, o)
		"dark":
			r.tint(0.05, 0.045, 0.05)
			r.level(rc, top - 0.005, "plaster", wells, true)
		"pale":  # D-226 dull white plaster of the hotels, stained where water came through
			r.c3(look[1], 0.03)
			r.level(rc, top - 0.005, "ceil_pale", wells, true)
			r.plain()
			for i in int((float(rc[2]) - float(rc[0])) * (float(rc[3]) - float(rc[1])) / 22.0) + 1:
				var s := r.rng.randf_range(0.8, 2.0) if not r.far_mesh else r.rng.randf_range(0.35, 1.7) * r.rng.randf_range(0.6, 1.0)  # D-227 downtown: fewer of the big ring
				var p := Vector3(r.rng.randf_range(float(rc[0]) + s * 0.6, float(rc[2]) - s * 0.6), top - 0.008, r.rng.randf_range(float(rc[1]) + s * 0.6, float(rc[3]) - s * 0.6))
				if float(rc[2]) - float(rc[0]) > s * 1.3 and float(rc[3]) - float(rc[1]) > s * 1.3 and not wells.any(func(h: Rect2) -> bool: return h.grow(s * 0.6).has_point(Vector2(p.x, p.z))):
					r.mark(p, Vector3.DOWN, s * (r.rng.randf_range(0.7, 1.5) if r.far_mesh else 1.0), s, [0, 0, 14, 6][r.rng.randi() % 4] if not r.far_mesh else [14, 6, 13, 14, 5, 6, 0][r.rng.randi() % 7], r.rng.randf() * 360)
		_:
			if o.has("mat"):
				r.c3(look[1])
			r.level(rc, top - 0.005, str(o.get("mat", "ceil_plaster")), wells, true)
	r.plain()


static func _grid(r: PlaceMesh, rc: Array, y: float, top: float, o: Dictionary, wells: Array, tile := "ceil_tile", tint := []) -> void:
	var gone: Array = wells.duplicate()
	var W := float(rc[2]) - float(rc[0])
	var D := float(rc[3]) - float(rc[1])
	var c := 0.6
	var nx := int(W / c)
	var nz := int(D / c)
	var x0 := float(rc[0]) + (W - nx * c) * 0.5
	var z0 := float(rc[1]) + (D - nz * c) * 0.5
	var lit := float(o.get("lit", 0.3))
	# lights in a regular pattern of 0.6 x 1.2 m troffers
	var step := int(o.get("step", 4))
	for i in range(step / 2, nx, step):
		for j in range(1, nz - 1, step):
			var q := Rect2(x0 + i * c, z0 + j * c, c, c * 2.0)
			if _hits(q, wells):
				continue
			gone.append(q)
			var on := r.rng.randf() < lit
			r.col = Color(0.72, 0.71, 0.66)
			for e: Array in [[q.position.x, q.position.y, q.end.x, q.position.y + 0.03], [q.position.x, q.end.y - 0.03, q.end.x, q.end.y], [q.position.x, q.position.y, q.position.x + 0.03, q.end.y], [q.end.x - 0.03, q.position.y, q.end.x, q.end.y]]:
				r.box(Vector3(e[0], top - 0.012, e[1]), Vector3(e[2], top + 0.05, e[3]), "paint")
			if on:
				r.level([q.position.x, q.position.y, q.end.x, q.end.y], top + 0.02, "tube", [], true)
			else:
				r.tint(0.30, 0.30, 0.28)
				r.level([q.position.x, q.position.y, q.end.x, q.end.y], top + 0.02, "plastic", [], true)
	# tiles that fell: a dark hole, some hang by a corner
	for n in int(nx * nz * float(o.get("fallen", 0.05))):
		var q := Rect2(x0 + r.rng.randi_range(0, nx - 1) * c, z0 + r.rng.randi_range(0, nz - 1) * c, c, c)
		if _hits(q, gone):
			continue
		gone.append(q)
		r.tint(0.045, 0.042, 0.04)
		r.level([q.position.x, q.position.y, q.end.x, q.end.y], top + 0.16, "paint", [], true)
		for e: Array in [[q.position.x, q.position.y - 0.01, q.end.x, q.position.y], [q.position.x, q.end.y, q.end.x, q.end.y + 0.01], [q.position.x - 0.01, q.position.y, q.position.x, q.end.y], [q.end.x, q.position.y, q.end.x + 0.01, q.end.y]]:
			r.box(Vector3(e[0], top, e[1]), Vector3(e[2], top + 0.17, e[3]), "paint")
		_ceiling_color(r, tint)  # what came down is the same stained tile that is still up there
		var fate := r.rng.randf()
		if fate < float(o.get("hang", 0.05)):  # one in twenty still hangs by a corner, each its own way
			r.bx(Vector3(q.get_center().x + r.rng.randf_range(-0.08, 0.08), top - r.rng.randf_range(0.16, 0.26), q.get_center().y + r.rng.randf_range(-0.12, 0.18)), Vector3(0.58, 0.015, 0.56), tile, [0, 90, 180, 270][r.rng.randi() % 4] + r.rng.randf_range(-9, 9), r.rng.randf_range(38, 74), r.rng.randf_range(-22, 22))
		elif fate < 0.55:  # the others lie broken on the floor or were carried off
			r.bx(Vector3(q.get_center().x + r.rng.randf_range(-0.2, 0.2), y + 0.012, q.get_center().y), Vector3(0.5, 0.018, 0.5), tile, r.rng.randf() * 90)
			for i in 3:
				r.bx(Vector3(q.get_center().x + r.rng.randf_range(-0.5, 0.5), y + 0.01, q.get_center().y + r.rng.randf_range(-0.5, 0.5)), Vector3(r.rng.randf_range(0.08, 0.2), 0.015, r.rng.randf_range(0.08, 0.2)), tile, r.rng.randf() * 90)
	r.plain()
	if not tint.is_empty():
		r.c3(tint)
	r.level(rc, top - 0.005, tile, gone, true)
	r.tint(0.62, 0.60, 0.54)
	for i in nx + 1:
		r.box(Vector3(x0 + i * c - 0.011, top - 0.012, rc[1]), Vector3(x0 + i * c + 0.011, top - 0.003, rc[3]), "paint")
	for j in nz + 1:
		r.box(Vector3(rc[0], top - 0.012, z0 + j * c - 0.011), Vector3(rc[2], top - 0.003, z0 + j * c + 0.011), "paint")


static func _hits(q: Rect2, list: Array) -> bool:
	for h: Rect2 in list:
		if h.grow(-0.01).intersects(q):
			return true
	return false


# Metal deck, bar joists every 1.8 m, girders on columns are the plan's own business; hanging tube lights in rows.
static func _deck(r: PlaceMesh, rc: Array, top: float, o: Dictionary) -> void:
	r.level(rc, top - 0.005, "deck", [], true)
	var along_x: bool = float(rc[2]) - float(rc[0]) <= float(rc[3]) - float(rc[1])  # joists span the short way
	var a0 := float(rc[1] if along_x else rc[0])
	var a1 := float(rc[3] if along_x else rc[2])
	var b0 := float(rc[0] if along_x else rc[1])
	var b1 := float(rc[2] if along_x else rc[3])
	var P := func(a: float, h: float, b: float) -> Vector3: return Vector3(b, h, a) if along_x else Vector3(a, h, b)
	var n := maxi(1, int((a1 - a0) / 2.4))
	for i in range(1, n):
		var a := lerpf(a0, a1, float(i) / n)
		r.tint(0.52, 0.50, 0.47)
		for h: float in [top - 0.05, top - 0.55]:
			var u: Vector3 = P.call(a - 0.04, h - 0.025, b0)
			var v: Vector3 = P.call(a + 0.04, h + 0.025, b1)
			r.box(u.min(v), u.max(v), "paint")
		var m := int((b1 - b0) / 1.1)
		for j in m:
			var p0: Vector3 = P.call(a, top - 0.55 if j % 2 == 0 else top - 0.05, lerpf(b0, b1, float(j) / m))
			var p1: Vector3 = P.call(a, top - 0.05 if j % 2 == 0 else top - 0.55, lerpf(b0, b1, float(j + 1) / m))
			r.pipe(p0, p1, 0.014, "paint", 4)
	r.plain()
	var lit := float(o.get("lit", 0.3))
	var rows := maxi(1, int((b1 - b0) / 5.0))
	var cols := maxi(1, int((a1 - a0) / 4.5))
	for i in rows:
		for j in cols:
			var a := lerpf(a0, a1, (j + 0.5) / cols)
			var b := lerpf(b0, b1, (i + 0.5) / rows)
			var c: Vector3 = P.call(a, top - 0.95, b)
			var s := Vector3(0.16, 0.07, 1.3) if along_x else Vector3(1.3, 0.07, 0.16)
			var tilt := r.rng.randf_range(-16, 16) if r.rng.randf() < 0.2 else 0.0
			r.tint(0.78, 0.77, 0.72)
			r.soft(c, s, 0.015, "paint", 0, tilt if along_x else 0.0, 0.0 if along_x else tilt)
			if r.rng.randf() < lit:
				r.plain()
				r.bx(c - Vector3.UP * 0.045, s * Vector3(0.7, 0.25, 0.94), "tube")
			r.plain()
			for e: float in [-0.5, 0.5]:
				var off := Vector3(0, 0, e) if along_x else Vector3(e, 0, 0)
				r.pipe(c + off, c + off + Vector3.UP * 0.42, 0.004, "iron", 3)
	if not bool(o.get("duct", true)):
		r.plain()
		return
	r.tint(0.45, 0.45, 0.45)  # a round duct down the middle, a sprinkler main in red
	var mid := (b0 + b1) * 0.5 + 1.2
	r.pipe(P.call(a0 + 1.0, top - 0.95, mid), P.call(a1 - 1.0, top - 0.95, mid), 0.28, "steel", 14, true)
	r.tint(0.55, 0.10, 0.07)
	r.pipe(P.call(a0, top - 0.66, mid - 2.4), P.call(a1, top - 0.66, mid - 2.4), 0.05, "paint", 8)
	r.plain()


static func _ceiling_color(r: PlaceMesh, tint: Array) -> void:
	if tint.is_empty():
		r.plain()
	else:
		r.c3(tint)
