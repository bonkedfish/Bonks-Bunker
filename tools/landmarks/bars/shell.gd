# BarShell - D-218 the building of a raider bar: solid slabs, outer walls, partitions and stairs (same sizes as the old bars), and what you see of them
# from inside: floors, walls in bands (panelling, plaster, brick), skirting, rails, cornices, door and window casings, stairs with real treads.
# Rooms come from the bar's data ("rooms": level, rect [x0, z0, x1, z1] between wall middles, floor, wall, ceiling). Ceilings: ceilings.gd.
# Each room gets a thin solid "Ceiling" body, by which the game's InteriorLook finds it (light, reflections, a switch).
# Depends on: BarMesh, bar_building.gd (sizes, solid walls and slabs), ceilings.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const Ceilings := preload("res://tools/landmarks/bars/ceilings.gd")


# What the whole build shares: walls = [{axis, at, from, to, t, level, holes}], hole = the stairs' opening.
static func plan(d: Dictionary) -> Dictionary:
	var hw := float(d.w) * 0.5
	var hd := float(d.d) * 0.5
	var second := str(d.second)
	var walls: Array = []
	var fr: Dictionary = d.front
	var gh := B.GROUND
	var front: Array = [[float(fr.door[0]) - float(fr.door[1]), float(fr.door[0]) + float(fr.door[1]), gh, B.DOOR_H, "door"]]
	for w: Array in fr.windows:
		front.append([w[0], w[1], 0.9, 3.1, "glass"])
	for w: Array in d.get("upper_windows", []):
		front.append([w[0], w[1], B.UP + 0.9, B.UP + 2.6, "open" if second == "upstairs" else "dark"])
	walls.append({"axis": "x", "at": -hd, "from": -hw, "to": hw, "t": B.T, "level": "", "holes": front})
	walls.append({"axis": "x", "at": hd, "from": -hw, "to": hw, "t": B.T, "level": "",
		"holes": [[float(d.back_door) - 0.9, float(d.back_door) + 0.9, gh, B.DOOR_H - 0.2, "door"]]})
	for side: String in ["nx", "px"]:
		var holes: Array = []
		for w: Array in d.get("side_" + side, []):
			holes.append([w[0], w[1], 0.9, 3.1, "glass"])
			holes.append([w[0], w[1], B.UP + 0.9, B.UP + 2.6, "open" if second == "upstairs" else "dark"])
		walls.append({"axis": "z", "at": -hw if side == "nx" else hw, "from": -hd, "to": hd, "t": B.T, "level": "", "holes": holes})
	for p: Dictionary in d.get("partitions", []):
		var y0 := B.level_y(str(p.level))
		var holes: Array = []
		for g: Array in p.get("doors", []):
			holes.append([float(g[0]) - float(g[1]), float(g[0]) + float(g[1]), y0, y0 + 2.4, "door"])
		walls.append({"axis": str(p.axis), "at": float(p.at), "from": float(p.from), "to": float(p.to), "t": B.PT, "level": str(p.level), "holes": holes})
	var s: Dictionary = d.stairs
	var a := Vector2(s.from[0], s.from[1])
	var b := Vector2(s.to[0], s.to[1])
	var along_z := absf(b.x - a.x) < absf(b.y - a.y)
	var pad := Vector2(float(s.w) * 0.5, 0.0) if along_z else Vector2(0.0, float(s.w) * 0.5)
	var hole := Rect2(a.min(b) - pad, Vector2.ZERO).expand(a.max(b) + pad)
	return {"hw": hw, "hd": hd, "second": second, "walls": walls, "hole": hole, "a": a, "b": b, "sw": float(s.w), "along_z": along_z,
		"open_side": ("pz" if b.y > a.y else "nz") if along_z else ("px" if b.x > a.x else "nx")}


static func ceil_of(level: String) -> float:
	return {"ground": B.CEIL, "upstairs": B.ROOF, "basement": -B.SLAB}.get(level, B.CEIL)


# Everything you bump into: nothing here is drawn.
static func solids(k: LandmarkKit, d: Dictionary, p: Dictionary) -> void:
	var hw: float = p.hw
	var hd: float = p.hd
	var base: bool = p.second == "basement"
	B._slab(k, hw, hd, -B.SLAB, B.GROUND, "", p.hole if base else Rect2())
	B._slab(k, hw, hd, B.CEIL, B.UP, "", Rect2() if base else p.hole)
	k.block(Vector3(-hw, B.ROOF, -hd), Vector3(hw, B.ROOF + 0.3, hd), "")
	if base:
		k.block(Vector3(-hw, B.BASE - B.SLAB, -hd), Vector3(hw, B.BASE, hd), "")
	for w: Dictionary in p.walls:
		var outer := str(w.level) == ""
		var y0: float = (B.BASE - B.SLAB if base else -0.6) if outer else B.level_y(str(w.level))
		var y1: float = B.ROOF + 0.9 if outer else ceil_of(str(w.level))
		var from := float(w.from)
		var to := float(w.to)
		if outer and str(w.axis) == "z":
			from += B.T
			to -= B.T
		B._wall(k, str(w.axis), float(w.at), from, to, y0, y1, float(w.t), "", w.holes.map(func(h: Array) -> Array: return [h[0], h[1], h[2], h[3], ""]))
		for h: Array in w.holes:
			if str(h[4]) in ["glass", "dark"]:
				B._piece(k, str(w.axis), float(w.at), float(h[0]), float(h[1]), float(h[2]), float(h[3]), 0.06, "")
	var door: Array = d.front.door
	k.ramp(Vector3(float(door[0]), -0.05, -hd - 1.0), Vector3(float(door[0]), B.GROUND, -hd), float(door[1]) * 2.0, 0.3, "")
	k.ramp(Vector3(float(d.back_door), -0.05, hd + 1.0), Vector3(float(d.back_door), B.GROUND, hd), 1.8, 0.3, "")
	var low := B.BASE if base else B.GROUND
	var high := B.GROUND if base else B.UP
	k.ramp(Vector3(p.a.x, low, p.a.y), Vector3(p.b.x, high, p.b.y), p.sw, 0.3, "")


static func rooms(r: BarMesh, d: Dictionary, p: Dictionary) -> void:
	for room: Dictionary in d.rooms:
		r.zone = "g" if str(room.level) == "ground" else "s"
		_room(r, d, p, room)
		r.plain()
	for w: Dictionary in p.walls:  # a post on every end of a partition that stops in the room
		if str(w.level) == "":
			continue
		r.zone = "g" if str(w.level) == "ground" else "s"
		for e: float in [float(w.from), float(w.to)]:
			if absf(e) < (float(p.hw) if str(w.axis) == "x" else float(p.hd)) - 0.5:
				var c := Vector3(e, B.level_y(str(w.level)), w.at) if str(w.axis) == "x" else Vector3(w.at, B.level_y(str(w.level)), e)
				r.tint(0.6, 0.5, 0.42)
				r.box(c - Vector3(0.15, 0, 0.15), c + Vector3(0.15, ceil_of(str(w.level)) - c.y, 0.15), "oak")
				r.plain()
	_stairs(r, d, p)


# Wall the room's side lies on, the holes in it that belong to this storey, its thickness and from where to where: [face, holes, t, from, to] or [].
static func side(p: Dictionary, room: Dictionary, axis: String, at: float, dir: float, from: float, to: float) -> Array:
	var y0 := B.level_y(str(room.level))
	var y1 := ceil_of(str(room.level))
	var t := B.PT
	var holes: Array = []
	var lo := INF
	var hi := -INF
	for w: Dictionary in p.walls:
		if str(w.axis) != axis or absf(float(w.at) - at) > 0.05 or (str(w.level) != "" and str(w.level) != str(room.level)):
			continue
		var a := maxf(from, float(w.from))
		var b := minf(to, float(w.to))
		if b - a < 0.2:
			continue
		lo = minf(lo, a)
		hi = maxf(hi, b)
		t = float(w.t)
		for h: Array in w.holes:
			if float(h[3]) > y0 and float(h[2]) < y1 and float(h[1]) > from and float(h[0]) < to:
				holes.append(h)
	return [[axis, at + dir * t * 0.5, dir], holes, t, lo, hi] if hi > lo else []


static func _room(r: BarMesh, d: Dictionary, p: Dictionary, room: Dictionary) -> void:
	var rc: Array = room.rect
	var level := str(room.level)
	var y := B.level_y(level)
	var top := ceil_of(level)
	var down_hole: bool = p.second == "basement" and level == "ground"
	var up_hole: bool = (p.second == "upstairs" and level == "ground") or (p.second == "basement" and level == "basement")
	var floor_hole: bool = down_hole or (p.second == "upstairs" and level == "upstairs")
	r.fy = y
	_tint(r, room.floor)
	r.level(rc, y, str(room.floor[0]), [p.hole] if floor_hole else [])
	r.plain()
	Ceilings.build(r, room, y, top, [p.hole] if up_hole else [])
	var w: Dictionary = room.wall
	for s: Array in [["x", rc[1], 1.0, rc[0], rc[2]], ["x", rc[3], -1.0, rc[0], rc[2]], ["z", rc[0], 1.0, rc[1], rc[3]], ["z", rc[2], -1.0, rc[1], rc[3]]]:
		var f := side(p, room, s[0], float(s[1]), s[2], float(s[3]), float(s[4]))
		if f.is_empty():
			continue
		_wall_dress(r, f[0], float(f[3]) + (0.09 if absf(float(f[3]) - float(s[3])) < 0.05 else 0.0), float(f[4]) - (0.09 if absf(float(f[4]) - float(s[4])) < 0.05 else 0.0), y, top, f[1], w)
		for h: Array in f[1]:
			_casing(r, f[0], h, float(f[2]), str(w.get("trim", "walnut")), w.get("trim_color", [1, 1, 1]), y)
	# the room's lid for InteriorLook
	var lid := StaticBody3D.new()
	lid.name = "Ceiling_%s_%d" % [level, r.k.root.get_child_count()]
	lid.set_meta("floor_y", y)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(float(rc[2]) - float(rc[0]) - 0.1, 0.04, float(rc[3]) - float(rc[1]) - 0.1)
	cs.shape = bx
	cs.disabled = false
	lid.collision_layer = 0
	lid.collision_mask = 0
	lid.position = Vector3((float(rc[0]) + float(rc[2])) * 0.5, top + 0.03, (float(rc[1]) + float(rc[3])) * 0.5)
	lid.add_child(cs)
	r.k.root.add_child(lid)


static func _tint(r: BarMesh, m: Array) -> void:
	if m.size() > 1:
		r.col = Color(m[1][0], m[1][1], m[1][2])


# bands [[y0, y1, material, tint], ...] above the floor (y1 null = ceiling), skirt / rail / cornice, panels (stiles and rails over a band).
static func _wall_dress(r: BarMesh, f: Array, s0: float, s1: float, y: float, top: float, holes: Array, w: Dictionary) -> void:
	for b: Array in w.bands:
		_tint(r, b.slice(2))
		r.wface(f, s0, s1, y + float(b[0]), top if b[1] == null else minf(top, y + float(b[1])), 0.0, str(b[2]), holes)
	var tm := str(w.get("trim", "walnut"))
	var tc: Array = w.get("trim_color", [1, 1, 1])
	r.col = Color(tc[0], tc[1], tc[2])
	if w.has("panel"):  # [y0, y1, step]
		var a := y + float(w.panel[0])
		var b := y + float(w.panel[1])
		var n := maxi(1, roundi((s1 - s0) / float(w.panel[2])))
		for i in n + 1:
			var s := lerpf(s0 + 0.05, s1 - 0.05, float(i) / n)
			var clear := true
			for h: Array in holes:
				clear = clear and not (s + 0.12 > float(h[0]) and s - 0.12 < float(h[1]) and float(h[2]) < b and float(h[3]) > a)
			if clear:
				r.wbox(f, s - 0.05, s + 0.05, a, b, 0.0, 0.022, tm)
		r.wtrim(f, s0, s1, a, a + 0.1, 0.0, 0.022, tm, holes)
		r.wtrim(f, s0, s1, b - 0.1, b, 0.0, 0.022, tm, holes)
	if w.has("board"):  # upright cover strips [y0, y1, step]: board and batten
		var n := maxi(1, roundi((s1 - s0) / float(w.board[2])))
		for i in n + 1:
			var s := lerpf(s0 + 0.03, s1 - 0.03, float(i) / n)
			var cut: Array = [[s - 0.03, s + 0.03]]
			var lo := y + float(w.board[0])
			var hi := minf(top, y + float(w.board[1]))
			for h: Array in holes:
				if s + 0.1 > float(h[0]) and s - 0.1 < float(h[1]):
					if float(h[2]) - lo > 0.1:
						r.wbox(f, s - 0.03, s + 0.03, lo, float(h[2]) - 0.1, 0.0, 0.02, tm)
					lo = maxf(lo, float(h[3]) + 0.1)
			if hi - lo > 0.05:
				r.wbox(f, s - 0.03, s + 0.03, lo, hi, 0.0, 0.02, tm)
	if w.has("skirt"):
		r.wtrim(f, s0, s1, y, y + float(w.skirt), 0.0, 0.03, tm, holes)
		r.wtrim(f, s0, s1, y + float(w.skirt), y + float(w.skirt) + 0.02, 0.0, 0.018, tm, holes)
	for ry: float in w.get("rails", []):
		r.wtrim(f, s0, s1, y + ry - 0.04, y + ry, 0.0, 0.05, tm, holes)
		r.wtrim(f, s0, s1, y + ry - 0.08, y + ry - 0.04, 0.0, 0.028, tm, holes)
	if w.has("cornice"):
		var c := float(w.cornice)
		r.wtrim(f, s0, s1, top - c, top, 0.0, c * 0.55, tm)
		r.wtrim(f, s0, s1, top - c * 1.35, top - c, 0.0, c * 0.25, tm)
	r.plain()


# Frame round a hole: linings through the wall's thickness, an architrave on this side, a sill under windows.
static func _casing(r: BarMesh, f: Array, h: Array, t: float, mat: String, tc: Array, _y: float) -> void:
	r.col = Color(tc[0], tc[1], tc[2])
	var s0 := float(h[0])
	var s1 := float(h[1])
	var y0 := float(h[2])
	var y1 := float(h[3])
	var win := str(h[4]) != "door"
	var in_d := -t * 0.5 if not win or str(h[4]) == "open" else -t * 0.5 + 0.03
	r.wbox(f, s0 - 0.01, s0 + 0.035, y0, y1, in_d, 0.02, mat)
	r.wbox(f, s1 - 0.035, s1 + 0.01, y0, y1, in_d, 0.02, mat)
	r.wbox(f, s0, s1, y1 - 0.035, y1 + 0.01, in_d, 0.02, mat)
	r.wbox(f, s0 - 0.11, s0 - 0.01, y0, y1 + 0.11, 0.0, 0.035, mat)
	r.wbox(f, s1 + 0.01, s1 + 0.11, y0, y1 + 0.11, 0.0, 0.035, mat)
	r.wbox(f, s0 - 0.13, s1 + 0.13, y1 + 0.01, y1 + 0.13, 0.0, 0.045, mat)
	if win:
		r.wbox(f, s0 - 0.13, s1 + 0.13, y0 - 0.05, y0, in_d, 0.10, mat)
		r.wbox(f, s0 - 0.09, s1 + 0.09, y0 - 0.13, y0 - 0.05, 0.0, 0.03, mat)
	else:
		r.wbox(f, s0, s1, y0 + 0.001, y0 + 0.012, in_d, 0.0, mat)
	r.plain()


# Treads and risers on the solid ramp, strings, a handrail; boards round the opening; the rail round the hole.
static func _stairs(r: BarMesh, d: Dictionary, p: Dictionary) -> void:
	var base: bool = p.second == "basement"
	r.zone = "s" if base else "g"
	var low := B.BASE if base else B.GROUND
	var high := B.GROUND if base else B.UP
	var a := Vector3(p.a.x, low, p.a.y)
	var b := Vector3(p.b.x, high, p.b.y)
	var run := Vector2(b.x - a.x, b.z - a.z).length()
	var st: Dictionary = d.stairs
	var tread := str(st.get("tread", "oak"))
	var c: Array = st.get("color", [1, 1, 1])
	var n := roundi((high - low) / 0.19)
	var w: float = p.sw
	r.frame = Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)), a)  # z runs up the stairs
	r.col = Color(c[0], c[1], c[2])
	var td := run / n
	for i in n:
		var y := (high - low) * (i + 1) / n - 0.06
		r.box(Vector3(-w * 0.5 + 0.03, y - 0.045, td * i - 0.03), Vector3(w * 0.5 - 0.03, y, td * (i + 1)), tread)
		if not bool(st.get("open", false)):
			r.box(Vector3(-w * 0.5 + 0.03, y - (high - low) / n, td * i), Vector3(w * 0.5 - 0.03, y - 0.045, td * i + 0.025), tread)
	var len := Vector3(0, high - low, run).length()
	var ang := atan2(high - low, run)
	for s: float in [-1.0, 1.0]:  # strings
		r.tbox(Vector3(s * (w * 0.5 - 0.02), (high - low) * 0.5 - 0.12, run * 0.5), Vector3(0.05, 0.34, len - 0.1), tread, 0.0, -ang)
	r.col = Color.WHITE
	var rail := str(st.get("rail", "iron"))
	for s: float in st.get("handrail", [-1.0, 1.0]):
		var pts := PackedVector3Array()
		for i in 5:
			pts.append(Vector3(s * (w * 0.5 - 0.05), (high - low) * i / 4.0 + 0.92, run * i / 4.0))
		r.tube(pts, 0.024, rail, 8)
		for i in 9:
			var t := (i + 0.5) / 9.0
			r.pipe(Vector3(s * (w * 0.5 - 0.05), (high - low) * t - 0.05, run * t), Vector3(s * (w * 0.5 - 0.05), (high - low) * t + 0.92, run * t), 0.011, rail, 6)
	r.frame = Transform3D.IDENTITY
	# the edge of the floor the stairs pass through
	var h: Rect2 = p.hole
	var y0 := -B.SLAB if base else B.CEIL
	for e: Array in [["x", h.position.y, 1.0, h.position.x, h.end.x], ["x", h.end.y, -1.0, h.position.x, h.end.x], ["z", h.position.x, 1.0, h.position.y, h.end.y], ["z", h.end.x, -1.0, h.position.y, h.end.y]]:
		r.wquad([e[0], e[1], e[2]], e[3], e[4], y0, high + 0.001, 0.0, tread)
	# railing on the upper floor, open where you step off
	r.zone = "g" if base else "s"
	var p0 := h.position
	var p1 := h.end
	var sides := {"nz": [Vector3(p0.x, high, p0.y), Vector3(p1.x, high, p0.y)], "pz": [Vector3(p0.x, high, p1.y), Vector3(p1.x, high, p1.y)],
		"nx": [Vector3(p0.x, high, p0.y), Vector3(p0.x, high, p1.y)], "px": [Vector3(p1.x, high, p0.y), Vector3(p1.x, high, p1.y)]}
	for s: String in sides:
		if s == str(p.open_side):
			continue
		var u: Vector3 = sides[s][0]
		var v: Vector3 = sides[s][1]
		r.pipe(u + Vector3.UP * 1.0, v + Vector3.UP * 1.0, 0.03, rail, 8)
		r.pipe(u + Vector3.UP * 0.12, v + Vector3.UP * 0.12, 0.014, rail, 6)
		var m := maxi(2, roundi(u.distance_to(v) / 0.16))
		for i in m + 1:
			var q := u.lerp(v, float(i) / m)
			r.pipe(q + Vector3.UP * (0.0 if i % 8 == 0 else 0.12), q + Vector3.UP * 1.0, 0.024 if i % 8 == 0 else 0.009, rail, 6 if i % 8 == 0 else 4)
		var dv := v - u
		r.k.box_xf(Transform3D(Basis(Vector3.UP, atan2(dv.x, dv.z)), (u + v) * 0.5 + Vector3.UP * 0.5), Vector3(0.1, 1.0, dv.length()), "", true)
