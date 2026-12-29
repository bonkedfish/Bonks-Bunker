# PlaceTall - D-226 the shell of a place with many storeys (hotels), from a plan with "levels" (floor heights, lowest first; written by tools/places/hotel_plans.py). Same frame,
# openings, ceilings, looks and materials as place_shell.gd; what is different: any number of storeys, outside walls anywhere (L shapes, a lobby in front), an outside made of
# strips that stand out by different depths (bays, piers, stepped parapets), triangles where two wings meet, each storey in a zone of its own ("f0", "f1" ...; saved as its own
# file, PlaceFloors shows it) with the dark panes that stand in for it ("p0", "p1" ...). The outside's zone is "o<storeys>".
# Plan: levels [y ...], room_h [ceiling above the floor ...], roof_y, outer [{axis, at, from, to, dir, y0, y1, holes}], skins [[axis, at, from, to, dir, out, [[y0, y1, material,
#   colour] ...], {roof, cap}]], slabs [[level, x0, z0, x1, z1]], tris [[level or "roof", [3 x [x, z]], {solid}]], roofs [[x0, z0, x1, z1, y, material, colour]], wells {level: [rect]},
#   parts / rooms as in place_shell.gd with lv 0..n and holes that count from their own floor. Depends on: PlaceMesh, place_shell.gd, openings.gd, ceilings.gd, bar_building.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const BarShell := preload("res://tools/landmarks/bars/shell.gd")
const Openings := preload("res://tools/landmarks/places/openings.gd")
const Ceil := preload("res://tools/landmarks/places/ceilings.gd")
const Shell := preload("res://tools/landmarks/places/place_shell.gd")
const T := 0.3
const SLAB := 0.3

static var levels: Array = [0.12]


static func level_y(lv: int) -> float:
	return float(levels[clampi(lv, 0, levels.size() - 1)])


static func plan(d: Dictionary) -> Dictionary:
	levels = d.levels
	var walls: Array = []
	for o: Dictionary in d.outer:
		walls.append({"outer": true, "axis": o.axis, "at": float(o.at), "from": float(o.from), "to": float(o.to), "dir": float(o.dir), "y0": float(o.y0), "y1": float(o.y1), "t": T, "lv": -1, "holes": o.holes, "o": {}})
	for q: Array in d.parts:
		var o: Dictionary = q[5] if q.size() > 5 else {}
		var lv := int(o.get("lv", 0))
		var y0 := level_y(lv)
		var holes: Array = []
		for h: Array in q[4]:
			var kind := str(h[2]) if h.size() > 2 else "open"
			var ho: Dictionary = h[3] if h.size() > 3 else {}
			var w := float(h[1]) * 0.5
			holes.append([float(h[0]) - w, float(h[0]) + w, y0 + float(ho.get("y0", 0.0)), y0 + float(ho.get("y1", 2.15)), kind, ho])
		walls.append({"outer": false, "axis": str(q[0]), "at": float(q[1]), "from": float(q[2]), "to": float(q[3]), "dir": 0.0, "y0": y0, "y1": y0 + float(o.top) if o.has("top") else top_of(d, lv), "t": float(o.get("t", 0.16)), "lv": lv, "holes": holes, "o": o})
	return {"walls": walls, "wells": d.get("wells", {})}


# Underside of the slab over a storey.
static func top_of(d: Dictionary, lv: int) -> float:
	return (level_y(lv + 1) if lv + 1 < levels.size() else float(d.roof_y)) - SLAB


static func wells_of(p: Dictionary, lv: int) -> Array:
	return (p.wells.get(str(lv), []) as Array).map(func(q: Array) -> Rect2: return Rect2(q[0], q[1], float(q[2]) - float(q[0]), float(q[3]) - float(q[1])))


# --- everything you bump into --------------------------------------------------------------------------------------
static func solids(k: LandmarkKit, d: Dictionary, p: Dictionary) -> void:
	for s: Array in d.slabs:
		var y := level_y(int(s[0]))
		_slab(k, s.slice(1), y - (0.92 if int(s[0]) == 0 else SLAB), y, [] if int(s[0]) == 0 else wells_of(p, int(s[0])))
	for s: Array in d.roofs:
		_slab(k, s.slice(0, 4), float(s[4]) - SLAB, float(s[4]), wells_of(p, 99))
	for q: Array in d.get("blocks", []):  # a wing nobody can enter
		k.block(Vector3(q[0], -0.9, q[1]), Vector3(q[2], q[4], q[3]), "")
	for w: Dictionary in p.walls:
		if d.has("blocks") and w.outer:
			continue
		var a := float(w.from)
		var b := float(w.to)
		if w.outer and str(w.axis) == "x":
			a -= T * 0.5
			b += T * 0.5
		elif w.outer:
			a += T * 0.5
			b -= T * 0.5
		var cuts := [float(w.y0)]  # storey by storey: windows of one never close the doors of the other
		if w.outer:
			for y: float in levels.slice(1):
				if y - SLAB > float(w.y0) + 0.3 and y - SLAB < float(w.y1) - 0.3 and not w.holes.any(func(h: Array) -> bool: return float(h[2]) < y - SLAB and float(h[3]) > y - SLAB):
					cuts.append(y - SLAB)
		cuts.append(float(w.y1))
		for i in cuts.size() - 1:
			var y0 := float(cuts[i])
			var y1 := float(cuts[i + 1])
			var mine: Array = w.holes.filter(func(h: Array) -> bool: return float(h[2]) >= y0 - 0.01 and float(h[2]) < y1 and _way(h))
			B._wall(k, str(w.axis), float(w.at), a, b, y0, y1, float(w.t), "", mine.map(func(h: Array) -> Array: return [h[0], h[1], h[2], h[3], ""]))
		if not w.outer:
			continue
		for h: Array in w.holes:  # step-free at every outside door
			if _way(h) and absf(float(h[2]) - level_y(0)) < 0.05 and not bool(Openings.opt(h, "no_ramp", false)):
				var m := (float(h[0]) + float(h[1])) * 0.5
				var o := Vector3(m, 0, float(w.at)) if str(w.axis) == "x" else Vector3(float(w.at), 0, m)
				var n := Vector3(0, 0, w.dir) if str(w.axis) == "x" else Vector3(w.dir, 0, 0)
				k.ramp(o + n * 1.15 + Vector3.UP * -0.03, o + Vector3.UP * level_y(0), float(h[1]) - float(h[0]) + 0.3, 0.3, "")


# Can a body or a bullet pass? (glass and closed rooms are part of the solid wall)
static func _way(h: Array) -> bool:
	return str(h[4]) in Shell.DOOR_KINDS or (h.size() > 5 and bool((h[5] as Dictionary).get("gone", false)))


static func _slab(k: LandmarkKit, q: Array, y0: float, y1: float, holes: Array) -> void:
	var zs := [float(q[1]), float(q[3])]
	for h: Rect2 in holes:
		for z: float in [h.position.y, h.end.y]:
			if z > float(q[1]) and z < float(q[3]):
				zs.append(z)
	zs.sort()
	for i in zs.size() - 1:
		var za := float(zs[i])
		var zb := float(zs[i + 1])
		if zb - za < 0.01:
			continue
		var cuts: Array = holes.filter(func(h: Rect2) -> bool: return h.position.y < zb - 0.01 and h.end.y > za + 0.01)
		cuts.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
		var x := float(q[0])
		for h: Rect2 in cuts + [Rect2(float(q[2]), 0, 0, 0)]:
			var e := minf(h.position.x, float(q[2]))
			if e > x + 0.01:
				k.block(Vector3(x, y0, za), Vector3(e, y1, zb), "")
			x = maxf(x, h.end.x)


# --- the outside ------------------------------------------------------------------------------------------------------
static func skin(r: PlaceMesh, d: Dictionary, p: Dictionary) -> void:
	r.zone = "out"
	for s: Array in d.skins:
		var o: Dictionary = s[7] if s.size() > 7 else {}
		var dir := float(s[4])
		var out := float(s[5])
		var f := [str(s[0]), float(s[1]) + dir * (T * 0.5 + out), dir]
		var a := float(s[2])
		var b := float(s[3])
		var bands: Array = s[6]
		var holes: Array = []
		for w: Dictionary in p.walls:
			if w.outer and str(w.axis) == str(s[0]) and absf(float(w.at) - float(s[1])) < 0.02 and is_equal_approx(float(w.dir), dir):
				holes += w.holes.filter(func(h: Array) -> bool: return (float(h[0]) + float(h[1])) * 0.5 > a and (float(h[0]) + float(h[1])) * 0.5 < b)
		var lo := float(bands[0][0])
		var hi := float(bands[bands.size() - 1][1])
		for q: Array in bands:
			var c: Array = q[3]
			var push := float(q[4]) if q.size() > 4 else 0.0  # a band that stands out of its strip (a base, a belt course)
			r.c3(c)
			var g := [f[0], float(f[1]) + dir * push, dir]
			r.wface(g, a, b, float(q[0]), float(q[1]), 0.0, str(q[2]), holes)
			if push > 0.0:
				for y: float in [float(q[0]), float(q[1])]:
					_ledge(r, f, a, b, y, push, str(q[2]), y > float(q[0]))
			for e: Array in [[a, -1.0], [b, 1.0]]:  # the strip's own sides
				if out + push > 0.005:
					_side_face(r, str(s[0]), float(s[1]) + dir * T * 0.5, dir, float(e[0]), float(e[1]), out + push, float(q[0]), float(q[1]), str(q[2]))
		if out > 0.005 and lo > 0.5:
			_ledge(r, [f[0], float(s[1]) + dir * T * 0.5, dir], a, b, lo, out, str(bands[0][2]), false)
		if o.has("roof") and hi > float(o.roof) + 0.05:  # the parapet's inside and its coping
			r.c3(bands[bands.size() - 1][3])
			var back := [f[0], float(s[1]) - dir * T * 0.5, -dir]
			r.wface(back, a, b, float(o.roof), hi, 0.0, "stucco")
			for e: Array in [[a, -1.0], [b, 1.0]]:
				_side_face(r, str(s[0]), float(s[1]) - dir * T * 0.5, dir, float(e[0]), float(e[1]), out + T, float(o.roof), hi, str(bands[bands.size() - 1][2]))
			r.c3(o.get("cap", d.get("coping", [0.30, 0.29, 0.28])), 0.04)
			r.wbox(f, a - 0.03, b + 0.03, hi - 0.03, hi + 0.06, -T - out - 0.05, 0.06, "alum")
			if o.has("cornice"):
				var c := float(o.cornice)
				for i in 3:
					r.c3(o.get("cornice_color", bands[bands.size() - 1][3]), 0.02)
					r.wbox(f, a - 0.02 - c * (i + 1) / 3.0, b + 0.02 + c * (i + 1) / 3.0, hi - 0.62 + 0.2 * i, hi - 0.42 + 0.2 * i, 0.0, c * (i + 1) / 3.0, "stucco")
		for h: Array in holes:
			if float(h[2]) < lo - 0.01 or float(h[2]) > hi:
				continue
			r.as_zone["far"] = "p%d" % _storey(float(h[2]))
			if out > 0.005:  # the wall is thicker here: linings back to the inner wall
				r.c3(Openings.opt(h, "frame", d.get("frame", [0.42, 0.42, 0.42])), 0.03)
				for q: Array in [[h[0], float(h[0]) + 0.05, h[2], h[3]], [float(h[1]) - 0.05, h[1], h[2], h[3]], [h[0], h[1], float(h[3]) - 0.05, h[3]], [h[0], h[1], h[2], float(h[2]) + 0.03]]:
					r.wbox(f, q[0], q[1], q[2], q[3], -T - out, -T + 0.01, "alum")
			Openings.outside(r, f, h, d)
	r.as_zone.erase("far")
	r.plain()
	for q: Array in d.roofs:
		if str(q[5]) == "none":  # only something to stand on; a triangle draws it
			continue
		r.c3(q[6])
		r.level(q.slice(0, 4), float(q[4]) + 0.004, str(q[5]), wells_of(p, 99))
	for q: Array in d.get("tris", []):
		if str(q[0]) == "roof":
			r.c3(q[2].get("color", [0.3, 0.29, 0.28]))
			_tri(r, q[1], float(q[2].get("y", d.roof_y)) + 0.004, "asphalt", false)
	r.plain()


static func _storey(y: float) -> int:
	var lv := 0
	for i in levels.size():
		if y >= float(levels[i]) - 0.1:
			lv = i
	return lv


# The side of a strip: `along` = -1 looks to -s, +1 to +s; from the wall's face `at` outwards by `out`.
static func _side_face(r: PlaceMesh, axis: String, at: float, dir: float, s: float, along: float, out: float, y0: float, y1: float, mat: String) -> void:
	var g := ["z" if axis == "x" else "x", s, along]
	r.wquad(g, minf(at, at + dir * out), maxf(at, at + dir * out), y0, y1, 0.0, mat, Rect2(0, -y1, out, y1 - y0))


static func _ledge(r: PlaceMesh, f: Array, a: float, b: float, y: float, out: float, mat: String, up: bool) -> void:
	var p := BarMesh.wall_pt(f[0], f[1], f[2], a, y, 0.0)
	var q := BarMesh.wall_pt(f[0], f[1], f[2], b, y, out)
	r.level([minf(p.x, q.x), minf(p.z, q.z), maxf(p.x, q.x), maxf(p.z, q.z)], y, mat, [], not up)


static func _tri(r: PlaceMesh, c: Array, y: float, mat: String, down: bool) -> void:
	var a := Vector3(c[0][0], y, c[0][1])
	var b := Vector3(c[1][0], y, c[1][1])
	var e := Vector3(c[2][0], y, c[2][1])
	if ((b - a).cross(e - a).y > 0.0) == down:
		var t := b
		b = e
		e = t
	r.face([a, b, e], mat)


# --- the inside --------------------------------------------------------------------------------------------------------
static func rooms(r: PlaceMesh, d: Dictionary, p: Dictionary, looks: Dictionary) -> void:
	for room: Array in d.rooms:
		_room(r, d, p, room, looks, d.get("tints", {}))
	for q: Array in d.get("tris", []):
		if str(q[0]) == "roof":
			continue
		var lv := int(q[0])
		var o: Dictionary = q[2]
		var look: Dictionary = looks[str(o.look)]
		r.zone = "f%d" % lv
		r.c3(d.get("tints", {}).get(str(o.look) + ".floor", look.floor[1]))
		_tri(r, q[1], level_y(lv) + 0.001, str(look.floor[0]), false)
		r.plain()
		if not bool(o.get("open", false)):
			_tri(r, q[1], level_y(lv) + float(o.get("top", d.room_h[lv])), "ceil_pale", true)
		if o.has("sides"):
			r.fy = level_y(lv)
			_walls(r, p, lv, level_y(lv), level_y(lv) + float(o.get("top", d.room_h[lv])), str(o.look), look.duplicate(true), d.get("tints", {}), {}, o.sides)
	for w: Dictionary in p.walls:
		if w.outer or w.holes.is_empty():
			continue
		r.zone = "f%d" % int(w.lv)
		for h: Array in w.holes:
			Openings.inside(r, [str(w.axis), float(w.at), 1.0], h, float(w.t))
	r.plain()


static func _room(r: PlaceMesh, d: Dictionary, p: Dictionary, room: Array, looks: Dictionary, tints: Dictionary) -> void:
	var o: Dictionary = room[5] if room.size() > 5 else {}
	var lv := int(o.get("lv", 0))
	var y := level_y(lv)
	var top := y + float(o.get("top", d.room_h[lv]))
	var name := str(room[4])
	var L: Dictionary = (looks[name] as Dictionary).duplicate(true)
	r.zone = ("t%d" if top - y > 4.6 else "f%d") % lv
	r.fy = y
	var rc := [float(room[0]), float(room[1]), float(room[2]), float(room[3])]
	if not bool(o.get("no_floor", false)):
		r.c3(o.get("floor", tints.get(name + ".floor", L.floor[1])))
		r.level(rc, y + 0.001, str(o.get("floor_mat", tints.get(name + ".floor_mat", L.floor[0]))), wells_of(p, lv) if lv > 0 else [])
	r.plain()
	if not bool(o.get("open", false)):
		Ceil.build(r, tints.get(name + ".ceiling", L.ceiling), rc, y, top, top, wells_of(p, lv + 1) if bool(o.get("well", false)) else [])
	_walls(r, p, lv, y, top, name, L, tints, o, [["x", rc[1], 1.0, rc[0], rc[2]], ["x", rc[3], -1.0, rc[0], rc[2]], ["z", rc[0], 1.0, rc[1], rc[3]], ["z", rc[2], -1.0, rc[1], rc[3]]])
	if bool(o.get("lid", true)):
		var q: Array = o.get("lid_rect", rc)  # one lid over a guest room and its bathroom
		Shell._lid(r, q, y, top, lv)


# The inside faces of the walls that stand along `sides` [[axis, at, looking to, from, to]].
static func _walls(r: PlaceMesh, p: Dictionary, lv: int, y: float, top: float, name: String, L: Dictionary, tints: Dictionary, o: Dictionary, sides: Array) -> void:
	var wall: Dictionary = L.wall
	if tints.has(name):
		var t: Array = tints[name]
		for i in mini(t.size(), wall.bands.size()):
			wall.bands[i][3] = t[i]
	if tints.has(name + ".mat"):
		wall.bands[wall.bands.size() - 1][2] = tints[name + ".mat"]
	if tints.has(name + ".trim"):
		wall["trim_color"] = tints[name + ".trim"]
	for s: Array in sides:
		for f: Array in _side(p, lv, y, top, s[0], s[1], s[2], s[3], s[4]):
			var a0 := float(f[3])
			var b0 := float(f[4])
			for b: Array in wall.bands:
				if o.has("wall"):
					r.c3(o.wall)
				else:
					r.c3(b[3])
				r.wface(f[0], a0, b0, y + float(b[0]), top if b[1] == null else minf(top, y + float(b[1])), 0.0, str(b[2]), f[1])
			var w2 := wall.duplicate()
			w2["bands"] = []
			BarShell._wall_dress(r, f[0], a0, b0, y, top, f[1], w2)
			for h: Array in f[1]:
				Openings.casing(r, f[0], h, float(f[2]), wall)
	r.plain()


# The faces of the walls on one side of a room: [[face, holes, thickness, from, to], ...].
static func _side(p: Dictionary, lv: int, y0: float, y1: float, axis: String, at: float, dir: float, from: float, to: float) -> Array:
	var out: Array = []
	for w: Dictionary in p.walls:
		if str(w.axis) != axis or absf(float(w.at) - at) > 0.05 or (not w.outer and int(w.lv) != lv) or (w.outer and (float(w.y0) > y0 + 0.3 or float(w.y1) < y0 + 0.5 or is_equal_approx(float(w.dir), dir))):
			continue
		var a := maxf(from, float(w.from))
		var b := minf(to, float(w.to))
		if b - a < 0.05:
			continue
		out.append([[axis, at + dir * float(w.t) * 0.5, dir], w.holes.filter(func(h: Array) -> bool: return float(h[3]) > y0 and float(h[2]) < y1 and float(h[1]) > a and float(h[0]) < b and not str(h[4]) in SEALED), w.t, a, b])
	return out

const SEALED := ["hw_shut", "curtain", "shut", "panel"]  # windows of rooms nobody can enter: the wall is whole inside
