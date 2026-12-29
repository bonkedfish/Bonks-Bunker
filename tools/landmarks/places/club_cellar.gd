# PlaceClubCellar - D-227 the cellar under the country club (a ground hole of the landmark, zone "c"): club_vault (floor, brick walls, a vault of beams over it, openings), club_stair
# (a flight with an open underside that may go down), club_hatch (the outside cellar steps with their two doors). y 0 = the ground's level. Depends on: PlaceMesh, openings.gd.
extends RefCounted


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"club_vault": _vault(r, o)
		"club_stair": _stair(r, o)
		"club_hatch": _hatch(r, o)
		_: return false
	r.plain()
	return true


# rooms [[x0, z0, x1, z1, floor material, colour]], walls [[axis, at, from, to, [[from, to, height] ...]]] (thickness 0.3 towards the earth on both sides), floor y, ceiling top.
static func _vault(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.y); var top := float(o.top)
	r.zone = r.zone_at("c", 4.0, -14.0)
	r.fy = y
	for q: Array in o.rooms:
		r.c3(q[5], 0.03)
		r.level(q.slice(0, 4), y + 0.002, str(q[4]))
		r.k.block(r.frame * Vector3(q[0], y - 0.3, q[1]), r.frame * Vector3(q[2], y, q[3]), "")
		r.c3([0.42, 0.38, 0.32], 0.03)
		r.level(q.slice(0, 4), top, "plaster", (o.get("wells", []) as Array).map(func(w: Array) -> Rect2: return Rect2(w[0], w[1], float(w[2]) - float(w[0]), float(w[3]) - float(w[1]))), true)
		var long_x := float(q[2]) - float(q[0]) > float(q[3]) - float(q[1])
		var n := int((float(q[2]) - float(q[0]) if long_x else float(q[3]) - float(q[1])) / 1.3)
		for i in n:  # joists
			r.vary(Color(0.32, 0.23, 0.15), 0.15)
			var s := (float(q[0]) if long_x else float(q[1])) + (i + 0.5) * 1.3
			var a := Vector3(s - 0.08, top - 0.22, q[1]) if long_x else Vector3(q[0], top - 0.22, s - 0.08)
			var b := Vector3(s + 0.08, top, q[3]) if long_x else Vector3(q[2], top, s + 0.08)
			if not (o.get("wells", []) as Array).any(func(w: Array) -> bool: return a.x < float(w[2]) and b.x > float(w[0]) and a.z < float(w[3]) and b.z > float(w[1])):
				r.box(a, b, "plank")
	for w: Array in o.walls:
		var t := 0.24
		var holes: Array = (w[4] as Array).map(func(h: Array) -> Array: return [h[0], h[1], y - 0.05, y + float(h[2]), "open"])
		for dir: float in [-1.0, 1.0]:
			if w.size() > 5 and float(w[5]) != dir:
				continue
			for band: Array in [[y, y + 0.5, "ledgestone", [0.46, 0.42, 0.35]], [y + 0.5, top, "brick", [0.42, 0.30, 0.24]]]:
				r.c3(band[3], 0.03)
				r.wface([w[0], float(w[1]) + dir * t * 0.5, dir], w[2], w[3], band[0], band[1], 0.0, band[2], holes)
		load("res://tools/landmarks/bar_building.gd")._wall(r.k, str(w[0]), float(w[1]), float(w[2]), float(w[3]), y, top + 0.02, t, "", holes.map(func(h: Array) -> Array: return [h[0], h[1], h[2], h[3], ""]))
		for h: Array in holes:
			r.c3([0.34, 0.25, 0.17], 0.05)
			for q: Array in [[float(h[0]) - 0.10, h[0], y, float(h[3])], [h[1], float(h[1]) + 0.10, y, float(h[3])], [float(h[0]) - 0.10, float(h[1]) + 0.10, h[3], float(h[3]) + 0.18]]:
				r.wbox([w[0], w[1], 1.0], q[0], q[1], q[2], q[3], -t * 0.5 - 0.02, t * 0.5 + 0.02, "plank")


# Climbs along +x from the frame: run long, y high (negative = goes down), w wide; treads on two strings, open below; rails on "sides".
static func _stair(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.y); var run := float(o.run); var w := float(o.w)
	if o.has("zone"):
		r.zone = r.zone_at(str(o.zone), (r.frame * Vector3.ZERO).x, (r.frame * Vector3.ZERO).z)
	var n := roundi(absf(y) / 0.176)
	var wood: Array = o.get("wood", [0.36, 0.25, 0.16])
	for i in n:
		var yy := y * (i + 1) / n if y > 0.0 else y * i / n - absf(y) / n
		r.c3(wood, 0.08)
		r.soft(Vector3(run * (i + 0.5) / n, yy - 0.025, 0), Vector3(run / n + 0.04, 0.05, w - 0.06), 0.008, "wood")
		r.box(Vector3(run * (i + (0.0 if y > 0.0 else 1.0)) / n - 0.012, yy - (absf(y) / n if y > 0.0 else 0.0), -w * 0.5 + 0.04), Vector3(run * (i + (0.0 if y > 0.0 else 1.0)) / n + 0.012, yy + (0.0 if y > 0.0 else 0.0) - (0.04 if y > 0.0 else -0.0), w * 0.5 - 0.04), "wood")
		if o.has("carpet"):
			r.c3(o.carpet, 0.05)
			r.soft(Vector3(run * (i + 0.5) / n - 0.01, yy + 0.004, 0), Vector3(run / n + 0.05, 0.018, w * 0.72), 0.006, "carpet")
			if y > 0.0:
				r.box(Vector3(run * i / n - 0.018, yy - y / n, -w * 0.36), Vector3(run * i / n - 0.010, yy, w * 0.36), "carpet")
	var L := Vector2(run, y).length(); var a := atan2(y, run)
	for s: float in [-1.0, 1.0]:
		r.c3(wood, 0.04)
		r.push(Vector3(run * 0.5, y * 0.5 - 0.10, s * (w * 0.5 - 0.03)), 0, 0, rad_to_deg(a))
		r.box(Vector3(-L * 0.5, -0.17, -0.03), Vector3(L * 0.5, 0.15, 0.03), "wood")
		r.pop()
	for s: Variant in o.get("sides", [1.0]):
		var z := float(s) * (w * 0.5 - 0.04)
		var up := Vector3(0, 0.92, z)
		if bool(o.get("grand", false)):
			r.c3([0.78, 0.76, 0.69], 0.03)
			for i in n * 2:
				var x := run * (i + 0.5) / (n * 2)
				r.turned(Vector3(x, y * x / run + 0.02, z), [[0.022, 0.0], [0.022, 0.06], [0.012, 0.10], [0.03, 0.26], [0.014, 0.50], [0.012, 0.74], [0.02, 0.80], [0.02, 0.86]], "paint", 6)
			for e: float in [0.0, 1.0]:
				r.soft(Vector3(run * e, y * e + 0.52, z), Vector3(0.16, 1.1, 0.16), 0.02, "wood")
				r.turned(Vector3(run * e, y * e + 1.07, z), [[0.05, 0.0], [0.09, 0.05], [0.09, 0.12], [0.0, 0.17]], "wood", 12)
		r.c3([0.30, 0.18, 0.11])
		r.pipe(up, Vector3(run, y, 0) + up, 0.034, "wood", 8)
		if not bool(o.get("grand", false)):
			for i in 5:
				var t := (i + 0.5) / 5.0
				r.pipe(Vector3(run * t, y * t, z), Vector3(run * t, y * t, 0) + up, 0.014, "iron", 5)
	var b := Basis(Vector3.BACK, a)
	r.k.box_xf(r.frame * Transform3D(b, Vector3(run * 0.5, y * 0.5, 0) - b * Vector3(0, 0.1, 0)), Vector3(L, 0.2, w), "", true)


# Stone steps from the ground (y 0, at -z) down to the cellar wall at the frame: w wide, run long, deep; cheeks of stone, two plank doors thrown open.
static func _hatch(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var run := float(o.run); var deep := float(o.deep); var n := roundi(deep / 0.18)
	r.zone = "out"
	for i in n:
		r.c3([0.50, 0.47, 0.41], 0.06)
		r.box(Vector3(-w * 0.5, -deep * (i + 1) / n - 0.3, -run + run * i / n), Vector3(w * 0.5, -deep * (i + 1) / n + 0.0, -run + run * (i + 1) / n + 0.03), "stone")
	for s: float in [-1.0, 1.0]:
		var g := ["z", s * w * 0.5, -s]
		r.c3([0.48, 0.44, 0.36], 0.03)
		r.wface(g, -run, 0.0, -deep - 0.2, 0.0, 0.0, "ledgestone")
		r.k.block(r.frame * Vector3(minf(s * w * 0.5, s * (w * 0.5 + 0.2)), -deep - 0.2, -run), r.frame * Vector3(maxf(s * w * 0.5, s * (w * 0.5 + 0.2)), 0.02, 0.0), "")
		r.c3([0.58, 0.55, 0.48])
		r.soft(Vector3(s * (w * 0.5 + 0.12), 0.10, -run * 0.5), Vector3(0.26, 0.22, run + 0.1), 0.03, "stone")
		r.push(Vector3(s * (w * 0.5 + 0.26), 0.22, -run * 0.5), 0, 0, -s * 16.0)  # a door lying open beside it
		for i in 5:
			r.vary(Color(0.16, 0.24, 0.17), 0.1)
			r.soft(Vector3(s * (0.1 + i * 0.17), 0.03, 0), Vector3(0.16, 0.05, run * 0.86), 0.01, "plank")
		r.tint(0.12)
		for z: float in [-run * 0.28, run * 0.28]:
			r.box(Vector3(minf(0.0, s * 0.85), 0.055, z - 0.04), Vector3(maxf(0.0, s * 0.85), 0.07, z + 0.04), "iron")
		r.pop()
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, atan2(deep, run)), Vector3(0, -deep * 0.5, -run * 0.5)) .translated_local(Vector3(0, -0.1, 0)), Vector3(w, 0.2, Vector2(run, deep).length() + 0.05), "", true)
