# PlaceShell - D-224 the building itself, from the plan of a place (data/landmarks/places/*.json): solid floor, walls with openings, partitions, roof slab, second
# storey with its stairwell; outside skin in bands, inside rooms with the finishes of data/landmarks/place_looks.json, casings, frames and glass (openings.gd).
# Frame: x across, z front (-) to back (+), origin = middle of the footprint on the ground. Walls lie on the footprint's edge, T thick; rooms run between wall middles.
# Plan: w, d, top (parapet), ceil (first storey), storeys (1 | 2), walls {n, s, w, e: [[from, to, y0, y1, kind, options]]}, parts [[axis, at, from, to, [[middle, width, kind]],
#   {lv, top}]], rooms [[x0, z0, x1, z1, look, {lv, top, open}]], skin {n.. or all: [[y0, y1, material, colour]]}, roof [material, colour], wells [[x0, z0, x1, z1]].
# D-226 bigger houses: "rects" + "openings" instead of w / d / walls (footprint.gd), "low_top" / "low_roof" of their one-storey parts, "roof_wells" (stairs to the roof),
#   "chunks" [[x0, z0, x1, z1, letter]] = parts that are drawn apart; level 2 = the roof.
# Depends on: PlaceMesh, bars/shell.gd (wall dressing), bars/bar_building.gd (solid walls), openings.gd, footprint.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const BarShell := preload("res://tools/landmarks/bars/shell.gd")
const Openings := preload("res://tools/landmarks/places/openings.gd")
const Ceil := preload("res://tools/landmarks/places/ceilings.gd")
const Foot := preload("res://tools/landmarks/places/footprint.gd")
const T := 0.3
const PT := 0.16
const G := 0.12
const UP := 3.6
const UPC := 6.6
const WAY := 1.5  # the navmesh (agent radius 0.5, 0.25 m cells) runs through an opening this wide for sure
const DOOR_KINDS := ["door", "steel", "open", "arch", "dock", "swing", "slide", "none", "hatch", "front_way"]  # you or a bullet can pass


static var roof_floor := 7.08  # level 2 of the place being built


static func level_y(lv: int) -> float:
	return roof_floor if lv == 2 else (UP if lv == 1 else G)


static func plan(d: Dictionary) -> Dictionary:
	var hw := float(d.w) * 0.5
	var hd := float(d.d) * 0.5
	var walls: Array = []
	if d.has("rects"):
		for w: Dictionary in Foot.walls(d, UP, float(d.low_top), float(d.top)):
			w.merge({"t": T, "level": "", "lv": -1})
			walls.append(w)
	var ends := {} if d.has("rects") else {"n": ["x", -hd, -hw, hw], "s": ["x", hd, -hw, hw], "w": ["z", -hw, -hd, hd], "e": ["z", hw, -hd, hd]}
	for s: String in ends:
		var e: Array = ends[s]
		walls.append({"side": s, "axis": e[0], "at": e[1], "from": e[2], "to": e[3], "t": T, "level": "", "lv": -1, "holes": d.get("walls", {}).get(s, [])})
	for p: Array in d.get("parts", []):
		var o: Dictionary = p[5] if p.size() > 5 else {}
		var lv := int(o.get("lv", 0))
		var y0 := level_y(lv)
		var holes: Array = []
		for h: Array in p[4]:
			var kind := str(h[2]) if h.size() > 2 else "open"
			var ho: Dictionary = h[3] if h.size() > 3 else {}
			var hw2 := float(h[1]) * 0.5
			if kind in ["swing", "open"] and hw2 >= 0.5 and hw2 < WAY * 0.5:  # wide enough for the map's paths (zombies): a pair of leaves
				hw2 = WAY * 0.5
			holes.append([float(h[0]) - hw2, float(h[0]) + hw2, y0 + float(ho.get("y0", 0.0)), y0 + float(ho.get("y1", 2.2)), kind, ho])
		walls.append({"side": "", "axis": str(p[0]), "at": float(p[1]), "from": float(p[2]), "to": float(p[3]), "t": float(o.get("t", PT)), "level": str(lv), "lv": lv, "holes": holes, "o": o})
	var wells: Array = []
	for q: Array in d.get("wells", []):
		wells.append(Rect2(q[0], q[1], float(q[2]) - float(q[0]), float(q[3]) - float(q[1])))
	var roof_wells: Array = d.get("roof_wells", []).map(func(q: Array) -> Rect2: return Rect2(q[0], q[1], float(q[2]) - float(q[0]), float(q[3]) - float(q[1])))
	roof_floor = float(d.get("roof_y", float(d.top) - 0.6))
	var down: Array = d.get("floor_wells", []).map(func(q: Array) -> Rect2: return Rect2(q[0], q[1], float(q[2]) - float(q[0]), float(q[3]) - float(q[1])))  # D-227 stairs to a cellar
	return {"floor_wells": down, "rects": d.get("rects", []), "roof_wells": roof_wells, "low_top": float(d.get("low_top", 4.6)), "low_roof": float(d.get("low_roof", 3.9)), "hw": hw, "hd": hd, "walls": walls, "wells": wells, "two": int(d.get("storeys", 1)) == 2, "ceil": float(d.get("ceil", 3.2)), "top": float(d.top),
		"roof_y": float(d.get("roof_y", float(d.top) - 0.6))}


static func room_top(p: Dictionary, room: Array) -> float:
	var o: Dictionary = room[5] if room.size() > 5 else {}
	return float(o.get("top", UPC if int(o.get("lv", 0)) == 1 else p.ceil))


# --- everything you bump into --------------------------------------------------------------------------------------
static func solids(k: LandmarkKit, d: Dictionary, p: Dictionary) -> void:
	var hw: float = p.hw
	var hd: float = p.hd
	for q: Array in p.rects:
		if p.floor_wells.is_empty():
			k.block(Vector3(q[0], -0.8, q[1]), Vector3(q[2], G, q[3]), "")
		else:
			Foot.slab(k, q, -0.8, G, p.floor_wells)
		if int(q[4]) == 2:
			Foot.slab(k, q, UP - 0.3, UP, p.wells)
			Foot.slab(k, q, UPC, p.roof_y, p.roof_wells)
		else:
			k.block(Vector3(q[0], p.ceil, q[1]), Vector3(q[2], p.low_roof, q[3]), "")
	if p.rects.is_empty():
		k.block(Vector3(-hw, -0.8, -hd), Vector3(hw, G, hd), "")
		if p.two:
			B._slab_holes(k, hw, hd, UP - 0.3, UP, "", p.wells)
		k.block(Vector3(-hw, (UPC if p.two else p.ceil) + 0.0, -hd), Vector3(hw, p.roof_y, hd), "")
	for w: Dictionary in p.walls:
		var outer: bool = str(w.side) != ""
		var y0 := float(w.get("lo", -0.6)) if outer else level_y(w.lv)
		var y1: float = float(w.get("hi", p.top)) if outer else float(w.o.get("top", UPC if int(w.lv) == 1 else p.ceil))
		var a := float(w.from)
		var b := float(w.to)
		if outer and str(w.axis) == "z":
			a += T * 0.5
			b -= T * 0.5
		elif outer:
			a -= T * 0.5
			b += T * 0.5
		var bands := [[y0, y1]] if not (outer and p.two) or w.has("lo") else [[y0, UP], [UP, y1]]  # storey by storey: windows of one never close the doors of the other
		if bands.size() == 1 and outer and w.holes.any(func(h: Array) -> bool: return str(h[4]) == "front" and float(h[2]) >= float(p.ceil)):  # D-227 windows of a storey nobody gets into
			bands = [[y0, float(p.ceil)], [float(p.ceil), y1]]
		for q: Array in bands:
			var mine: Array = w.holes.filter(func(h: Array) -> bool: return float(h[2]) >= float(q[0]) - 0.01 and float(h[2]) < float(q[1]))
			B._wall(k, str(w.axis), float(w.at), a, b, q[0], q[1], float(w.t), "", mine.map(func(h: Array) -> Array: return [h[0], h[1], h[2], h[3], ""]))
		for h: Array in w.holes:
			if not str(h[4]) in DOOR_KINDS and not (h.size() > 5 and bool((h[5] as Dictionary).get("gone", false))):  # glass, shutters: solid
				B._piece(k, str(w.axis), float(w.at), float(h[0]), float(h[1]), float(h[2]), float(h[3]), 0.08, "")
		if outer:  # step-free at every door
			var dir := float(w.get("dir", signf(float(w.at))))
			for h: Array in w.holes:
				if str(h[4]) in ["door", "steel", "open", "slide", "arch", "front_way"] and float(h[2]) < 0.5:
					var m := (float(h[0]) + float(h[1])) * 0.5
					var o := Vector3(m, 0, float(w.at)) if str(w.axis) == "x" else Vector3(float(w.at), 0, m)
					var n := Vector3(0, 0, dir) if str(w.axis) == "x" else Vector3(dir, 0, 0)
					k.ramp(o + n * 1.15 + Vector3.UP * -0.03, o + Vector3.UP * G, float(h[1]) - float(h[0]) + 0.3, 0.3, "")


# --- the outside ------------------------------------------------------------------------------------------------------
static func skin(r: PlaceMesh, d: Dictionary, p: Dictionary) -> void:
	r.zone = "out"
	for w: Dictionary in p.walls:
		if str(w.side) == "":
			continue
		var dir := float(w.get("dir", signf(float(w.at))))
		var top := float(w.get("hi", p.top))
		var low := float(w.get("lo", -9.0))
		var roof: float = p.low_roof if w.has("lo") and int(w.storey) == 0 else p.roof_y
		var f := [str(w.axis), float(w.at) + dir * T * 0.5, dir]
		var a := float(w.from) - T * 0.5
		var b := float(w.to) + T * 0.5
		var bands: Array = d.skin.get("%s%s" % [w.axis, snappedf(w.at, 0.1)], d.skin.get(w.side, d.skin.all))  # D-227 "x56.5": the wall on that line
		for q: Array in bands:
			if maxf(float(q[0]), low) < minf(float(q[1]), top) - 0.01:
				r.c3(q[3])
				r.wface(f, a, b, maxf(float(q[0]), low), minf(float(q[1]), top), 0.0, str(q[2]), w.holes)
		if top > roof + 0.05 and not (w.has("lo") and int(w.storey) == 0 and top < p.low_top - 0.01):  # the parapet's inside and coping
			r.c3(bands[bands.size() - 1][3])
			r.wface([w.axis, float(w.at) - dir * T * 0.5, -dir], a, b, roof, top, 0.0, str(bands[bands.size() - 1][2]))
			var cp: Array = d.get("coping", [0.36, 0.35, 0.33])
			r.c3(cp, 0.05)
			r.wbox(f, a - 0.04, b + 0.04, top - 0.02, top + 0.06, -T - 0.04, 0.05, "alum")
		for h: Array in w.holes:
			Openings.outside(r, f, h, d)
	r.plain()
	var rf: Array = d.get("roof", ["asphalt", [0.30, 0.29, 0.28]])
	r.c3(rf[1])
	for q: Array in p.rects:
		r.level(q.slice(0, 4), (p.roof_y if int(q[4]) == 2 else p.low_roof) + 0.002, str(rf[0]), p.roof_wells if int(q[4]) == 2 else [])
	if p.rects.is_empty():
		r.level([-p.hw, -p.hd, p.hw, p.hd], p.roof_y + 0.002, str(rf[0]))
	r.plain()


# --- the inside --------------------------------------------------------------------------------------------------------
static func rooms(r: PlaceMesh, d: Dictionary, p: Dictionary, looks: Dictionary) -> void:
	for room: Array in d.rooms:
		_room(r, p, room, looks, d.get("tints", {}))
	for w: Dictionary in p.walls:
		if str(w.side) != "" or w.holes.is_empty():
			continue
		var base := _zone(w.lv, float(w.o.get("top", p.ceil)))
		for h: Array in w.holes:
			var m := (float(h[0]) + float(h[1])) * 0.5
			r.zone = r.zone_at(base, m if str(w.axis) == "x" else float(w.at), float(w.at) if str(w.axis) == "x" else m)
			if bool(w.o.get("quiet", false)) and float(h[2]) > UP - 0.3:
				continue  # the storey above has its own wall here
			Openings.inside(r, [str(w.axis), float(w.at), 1.0], h, float(w.t))
	r.plain()


static func _zone(lv: int, top: float) -> String:
	return "s" if lv == 1 else ("h" if top > 4.2 else "g")


static func _room(r: PlaceMesh, p: Dictionary, room: Array, looks: Dictionary, tints: Dictionary) -> void:
	var o: Dictionary = room[5] if room.size() > 5 else {}
	var lv := int(o.get("lv", 0))
	var y := level_y(lv)
	var top := room_top(p, room)
	var L: Dictionary = (looks[str(room[4])] as Dictionary).duplicate(true)
	r.zone = r.zone_at(_zone(lv, top), (float(room[0]) + float(room[2])) * 0.5, (float(room[1]) + float(room[3])) * 0.5)
	r.fy = y
	var rc := [float(room[0]), float(room[1]), float(room[2]), float(room[3])]
	_tint(r, tints.get(str(room[4]) + ".floor", L.floor[1]))
	r.level(rc, y + 0.001, str(L.floor[0]), p.wells if lv == 1 else p.floor_wells)
	r.plain()
	if not bool(o.get("open", false)):
		Ceil.build(r, L.ceiling, rc, y, top, float(p.ceil if lv == 0 else UPC), (p.wells if p.two and top <= p.ceil + 0.5 else []) if lv == 0 else p.roof_wells)  # a hall through both storeys keeps its ceiling
	var wall: Dictionary = L.wall
	if tints.has(str(room[4])):  # the place's own colours for the bands, lowest first
		var t: Array = tints[str(room[4])]
		for i in mini(t.size(), wall.bands.size()):
			wall.bands[i][3] = t[i]
	for s: Array in [["x", rc[1], 1.0, rc[0], rc[2]], ["x", rc[3], -1.0, rc[0], rc[2]], ["z", rc[0], 1.0, rc[1], rc[3]], ["z", rc[2], -1.0, rc[1], rc[3]]]:
		for f: Array in _side(p, lv, y, top, s[0], s[1], s[2], s[3], s[4]):
			var a0 := float(f[3]) + (0.075 if absf(float(f[3]) - float(s[3])) < 0.05 and _corner(p, lv, str(s[0]), float(s[1]), float(s[3])) else 0.0)
			var lo := maxf(y, float(f[5])); var hi := minf(top, float(f[6]))   # a tall hall's outer wall comes in two storeys, each with its own windows
			var b0 := float(f[4]) - (0.075 if absf(float(f[4]) - float(s[4])) < 0.05 and _corner(p, lv, str(s[0]), float(s[1]), float(s[4])) else 0.0)
			for b: Array in wall.bands:
				_tint(r, b[3])
				var y0 := maxf(lo, y + float(b[0])); var y1 := hi if b[1] == null else minf(hi, y + float(b[1]))
				if y1 > y0 + 0.01:
					r.wface(f[0], a0, b0, y0, y1, 0.0, str(b[2]), f[1])
			var w2 := wall.duplicate()
			w2["bands"] = []
			if lo < y + 0.1:
				BarShell._wall_dress(r, f[0], a0, b0, y, hi, f[1], w2)
			for h: Array in f[1]:
				Openings.casing(r, f[0], h, float(f[2]), wall)
	r.plain()
	for h: Rect2 in p.roof_wells if lv == 1 else (p.wells if top <= p.ceil + 0.5 else []):
		if Rect2(rc[0], rc[1], float(rc[2]) - float(rc[0]), float(rc[3]) - float(rc[1])).has_point(h.get_center()) and not p.rects.is_empty():
			r.tint(0.6, 0.59, 0.55)
			Foot.hole_lining(r, h, top - 0.02, p.roof_y if lv == 1 else UP)
			r.plain()
	if bool(o.get("lid", true)):
		_lid(r, rc, y, top, lv)


# Does a wall meet this side (axis, at) at its end `s`? If not, the next room goes on there and the face must run to the very edge.
static func _corner(p: Dictionary, lv: int, axis: String, at: float, s: float) -> bool:
	for w: Dictionary in p.walls:
		if str(w.axis) != axis and absf(float(w.at) - s) < 0.05 and float(w.from) - 0.05 <= at and float(w.to) + 0.05 >= at and (str(w.side) != "" or int(w.lv) == lv) \
				and (not w.has("lo") or (float(w.lo) < level_y(lv) + 0.5 and float(w.hi) > level_y(lv) + 0.5)):
			return true
	return false


# The faces of the walls on one side of a room: [[face, holes, thickness, from, to, foot, head], ...] (several short walls may share a line).
static func _side(p: Dictionary, lv: int, y0: float, y1: float, axis: String, at: float, dir: float, from: float, to: float) -> Array:
	var out: Array = []
	for w: Dictionary in p.walls:
		if str(w.axis) != axis or absf(float(w.at) - at) > 0.05 or (str(w.side) == "" and int(w.lv) != lv) \
				or (w.has("lo") and (float(w.hi) < y0 + 0.5 or float(w.lo) > y1 - 0.5)):
			continue
		var a := maxf(from, float(w.from))
		var b := minf(to, float(w.to))
		if b - a < 0.1:
			continue
		out.append([[axis, at + dir * float(w.t) * 0.5, dir], w.holes.filter(func(h: Array) -> bool: return float(h[3]) > y0 and float(h[2]) < y1 and float(h[1]) > a and float(h[0]) < b), w.t, a, b, float(w.get("lo", -99.0)) if float(w.get("lo", -99.0)) > y0 + 0.5 else -99.0, float(w.get("hi", 99.0)) if float(w.get("hi", 99.0)) < y1 - 0.5 else 99.0])
	return out


static func _tint(r: PlaceMesh, c: Array) -> void:
	r.col = Color(c[0], c[1], c[2])


# The room's lid for InteriorLook (a body without layers): light, reflections, a switch.
static func _lid(r: PlaceMesh, rc: Array, y: float, top: float, lv: int) -> void:
	var lid := StaticBody3D.new()
	lid.name = "Ceiling_%d_%d" % [lv, r.k.root.get_child_count()]
	lid.set_meta("floor_y", y)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(rc[2] - rc[0] - 0.1, 0.04, rc[3] - rc[1] - 0.1)
	cs.shape = bx
	lid.collision_layer = 0
	lid.collision_mask = 0
	lid.position = Vector3((rc[0] + rc[2]) * 0.5, top + 0.03, (rc[1] + rc[3]) * 0.5)
	lid.add_child(cs)
	r.k.root.add_child(lid)
