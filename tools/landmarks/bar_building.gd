# BarBuilding — the downtown bars' shared parts and entry point (D-059): build() puts one bar of data/landmarks/downtown_bars.json into a LandmarkKit. Local
# frame: origin = middle of the bar's footprint at street level, x across the front, z from the front (-Z, facing the street) to the back. Two storeys:
# the ground floor plus a basement (stairs down through a hole; the landmark's ground_holes cut the terrain there) or an upstairs.
# D-218: a bar with "rooms" (the four raider bars) is built by tools/landmarks/bars/raider_bar.gd, which uses the solid walls, slabs and _place() from here;
# the code below the "rooms" line draws Sweet Sensations only and must keep giving the same scene (tests/scene_signature.tscn).
# Loot containers, lights, signs and raider spawn markers (Marker3D in group "lair_spawns", meta "enemy", D-062) come from the data for every bar.
# Stairs: "from" is the bottom end, "to" the top end (centre of each end edge).
# D-201 / D-216: "club" (Sweet Sensations) places scenes/club/club_floor.tscn for that id (data/club/<id>.json: music, light, people);
# "atrium" [x0, z0, x1, z1] opens the upper floor over the main room; furniture types "club_..." come from club_furniture.gd.
# D-217: bars with "club" get materials that can show light wear and "club_marks" (club_wear.gd).
# Depends on: LandmarkKit, bars/raider_bar.gd, club_furniture.gd, club_wear.gd, scenes/loot_container.tscn.
extends RefCounted

const LOOT := preload("res://scenes/loot_container.tscn")
const CLUB := preload("res://scenes/club/club_floor.tscn")
const ClubFurniture := preload("res://tools/landmarks/club_furniture.gd")
const ClubWearKit := preload("res://tools/landmarks/club_wear.gd")
const T := 0.35           # outer wall thickness
const PT := 0.2           # partition thickness
const SLAB := 0.3
const GROUND := 0.12      # ground floor surface (a hair above the terrain pad)
const CEIL := 4.0         # ground storey ceiling = underside of the upper floor slab
const UP := 4.3           # upstairs floor surface
const ROOF := 7.6
const BASE := -3.3        # basement floor surface
const DOOR_H := 2.6


# Floor surface height of a level name.
static func level_y(level: String) -> float:
	match level:
		"basement":
			return BASE
		"upstairs":
			return UP
	return GROUND


static func build(k: LandmarkKit, id: String, d: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if d.has("rooms"):  # D-218 the four raider bars
		load("res://tools/landmarks/bars/raider_bar.gd").build(k, id, d, rng)
		return _place(k, id, d)
	var hw := float(d.w) * 0.5
	var hd := float(d.d) * 0.5
	var second := str(d.second)  # "basement" | "upstairs"
	var fac := str(d.facade)
	var st: Dictionary = d.stairs  # from = bottom end, to = top end (centre of each end edge), w = width
	var a := Vector2(st.from[0], st.from[1])
	var b := Vector2(st.to[0], st.to[1])
	var sw := float(st.w) * 0.5
	var along_z := absf(b.x - a.x) < absf(b.y - a.y)
	var pad := Vector2(sw, 0.0) if along_z else Vector2(0.0, sw)
	var hole := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)) - pad, Vector2.ZERO).expand(Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + pad)
	var open_side := ("pz" if b.y > a.y else "nz") if along_z else ("px" if b.x > a.x else "nx")
	if d.has("club"):  # D-217
		ClubWearKit.materials(k, k._defs)
	# Slabs: ground floor, upper floor (ceiling), roof; the stair hole is cut from the floor it passes through.
	_slab(k, hw, hd, -SLAB, GROUND, "floor_wood" if not d.has("floor") else str(d.floor), hole if second == "basement" else Rect2())
	if d.has("atrium"):  # D-216
		var at: Array = d.atrium
		_slab_holes(k, hw, hd, CEIL, UP, "floor_wood", [hole, Rect2(at[0], at[1], at[2] - at[0], at[3] - at[1])])
	else:
		_slab(k, hw, hd, CEIL, UP, "floor_wood" if second == "upstairs" else "plaster", hole if second == "upstairs" else Rect2())
	k.block(Vector3(-hw, ROOF, -hd), Vector3(hw, ROOF + 0.3, hd), "roof")
	if second == "basement":
		k.block(Vector3(-hw, BASE - SLAB, -hd), Vector3(hw, BASE, hd), "concrete")
	# Outer walls (bottom of the basement or just below ground, up to the roof).
	var bottom := BASE - SLAB if second == "basement" else -0.6
	var fr: Dictionary = d.front
	var door: Array = fr.door
	var front_holes: Array = [[float(door[0]) - float(door[1]), float(door[0]) + float(door[1]), GROUND, DOOR_H, ""]]
	for wnd: Array in fr.windows:
		front_holes.append([wnd[0], wnd[1], 0.9, 3.1, "glass"])
	for wnd: Array in d.get("upper_windows", []):
		front_holes.append([wnd[0], wnd[1], UP + 0.9, UP + 2.6, "" if second == "upstairs" else "glass_dark"])
	_wall(k, "x", -hd, -hw, hw, bottom, ROOF + 0.9, T, fac, front_holes)
	var back_holes: Array = [[float(d.back_door) - 0.9, float(d.back_door) + 0.9, GROUND, DOOR_H - 0.2, ""]]
	_wall(k, "x", hd, -hw, hw, bottom, ROOF + 0.9, T, fac, back_holes)
	for side: String in ["nx", "px"]:
		var holes: Array = []
		for wnd: Array in d.get("side_" + side, []):
			holes.append([wnd[0], wnd[1], 0.9, 3.1, "glass"])
			holes.append([wnd[0], wnd[1], UP + 0.9, UP + 2.6, "" if second == "upstairs" else "glass_dark"])
		_wall(k, "z", -hw if side == "nx" else hw, -hd + T, hd - T, bottom, ROOF + 0.9, T, fac, holes)
	# Trim: a band between the storeys and a cornice on the front.
	k.block(Vector3(-hw - 0.1, CEIL - 0.1, -hd - 0.15), Vector3(hw + 0.1, CEIL + 0.35, -hd), str(d.trim), false)
	k.block(Vector3(-hw - 0.15, ROOF + 0.6, -hd - 0.2), Vector3(hw + 0.15, ROOF + 0.9, -hd), str(d.trim), false)
	# Step-free thresholds at both doors.
	k.ramp(Vector3(float(door[0]), -0.05, -hd - 1.0), Vector3(float(door[0]), GROUND, -hd), float(door[1]) * 2.0, 0.3, "concrete")
	k.ramp(Vector3(float(d.back_door), -0.05, hd + 1.0), Vector3(float(d.back_door), GROUND, hd), 1.8, 0.3, "concrete")
	# Stairs (a walkable ramp) and a railing round the hole on the upper of the two floors, open where they arrive.
	var low := BASE if second == "basement" else GROUND
	var high := GROUND if second == "basement" else UP
	k.ramp(Vector3(a.x, low, a.y), Vector3(b.x, high, b.y), float(st.w), 0.3, "wood_dark")
	_hole_rail(k, hole, high, open_side)
	# Partitions.
	for p: Dictionary in d.get("partitions", []):
		var y0 := level_y(str(p.level))
		var y1: float = {"ground": CEIL, "upstairs": ROOF, "basement": -SLAB}.get(str(p.level), CEIL)
		var holes: Array = []
		for g: Array in p.get("doors", []):
			holes.append([float(g[0]) - float(g[1]), float(g[0]) + float(g[1]), y0, y0 + 2.4, ""])
		_wall(k, str(p.axis), float(p.at), float(p.from), float(p.to), y0, y1, PT, str(p.get("mat", "plaster")), holes)
	for f: Dictionary in d.get("furniture", []):
		if str(f.type) == "club_marks":  # D-217
			ClubWearKit.marks(k, f.marks)
			continue
		if str(f.type).begins_with("club_"):  # D-216
			ClubFurniture.add(k, f, level_y(str(f.get("level", "ground"))), rng)
		else:
			_shelf_or_mirror(k, f, level_y(str(f.get("level", "ground"))), rng)
	return _place(k, id, d)


# The two plain pieces Sweet Sensations still uses: a stockroom shelf (at pos) and a strip of mirror (from - to).
static func _shelf_or_mirror(k: LandmarkKit, f: Dictionary, y: float, rng: RandomNumberGenerator) -> void:
	if str(f.type) == "mirror":
		var a := Vector3(f.from[0], y, f.from[1])
		var b := Vector3(f.to[0], y, f.to[1])
		var h := float(f.get("h", 1.2))
		k.box((a + b) * 0.5 + Vector3(0, float(f.get("y", 0.9)) + h * 0.5, 0), Vector3(0.03, h, (b - a).length()), "mirror", atan2((b - a).x, (b - a).z), false)
		return
	var p := Vector3(f.pos[0], y, f.pos[1])
	var yaw := deg_to_rad(float(f.get("yaw", 0.0)))
	var w := float(f.get("w", 1.8))
	k.box(p + Vector3(0, 0.95, 0), Vector3(w, 1.9, 0.5), "metal_dark", yaw, true)
	for i in 6:
		k.box(p + Basis(Vector3.UP, yaw) * Vector3(rng.randf_range(-w * 0.4, w * 0.4), [0.35, 1.0, 1.6][i % 3], -0.1), Vector3(0.3, 0.25, 0.3), "canvas_b", yaw, false)


# Floor slab over the footprint between y0 and y1, minus an optional hole.
static func _slab(k: LandmarkKit, hw: float, hd: float, y0: float, y1: float, mat: String, hole: Rect2) -> void:
	if hole.size == Vector2.ZERO:
		k.block(Vector3(-hw, y0, -hd), Vector3(hw, y1, hd), mat)
		return
	var x0 := hole.position.x
	var x1 := hole.end.x
	var z0 := hole.position.y
	var z1 := hole.end.y
	k.block(Vector3(-hw, y0, -hd), Vector3(hw, y1, z0), mat)
	k.block(Vector3(-hw, y0, z1), Vector3(hw, y1, hd), mat)
	if x0 > -hw:
		k.block(Vector3(-hw, y0, z0), Vector3(x0, y1, z1), mat)
	if x1 < hw:
		k.block(Vector3(x1, y0, z0), Vector3(hw, y1, z1), mat)


# D-216 the same with several holes: strips along x cut where a hole begins or ends in z.
static func _slab_holes(k: LandmarkKit, hw: float, hd: float, y0: float, y1: float, mat: String, holes: Array) -> void:
	var zs := [-hd, hd]
	for h: Rect2 in holes:
		zs.append_array([h.position.y, h.end.y])
	zs.sort()
	for i in zs.size() - 1:
		var za := float(zs[i])
		var zb := float(zs[i + 1])
		if zb - za < 0.01:
			continue
		var cuts: Array = holes.filter(func(h: Rect2) -> bool: return h.position.y < zb - 0.01 and h.end.y > za + 0.01)
		cuts.sort_custom(func(p: Rect2, q: Rect2) -> bool: return p.position.x < q.position.x)
		var x := -hw
		for h: Rect2 in cuts:
			if h.position.x > x + 0.01:
				k.block(Vector3(x, y0, za), Vector3(h.position.x, y1, zb), mat)
			x = maxf(x, h.end.x)
		if x < hw - 0.01:
			k.block(Vector3(x, y0, za), Vector3(hw, y1, zb), mat)


# Waist-high railing round a stair hole at floor height y, leaving the side the stairs come in from open
# (open_side: "nx" | "px" | "nz" | "pz", the edge the walkable top of the stairs meets).
static func _hole_rail(k: LandmarkKit, hole: Rect2, y: float, open_side: String) -> void:
	var p0 := hole.position
	var p1 := hole.end
	var sides := {"nz": [Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p0.y)], "pz": [Vector3(p0.x, y, p1.y), Vector3(p1.x, y, p1.y)],
		"nx": [Vector3(p0.x, y, p0.y), Vector3(p0.x, y, p1.y)], "px": [Vector3(p1.x, y, p0.y), Vector3(p1.x, y, p1.y)]}
	for s: String in sides:
		if s == open_side:
			continue
		var pts := PackedVector3Array(sides[s])
		k.railing(pts, 1.0, "steel", 1.2, true)


# Axis-aligned wall. axis "x": runs along x at z = at (from..to are x); axis "z": along z at x = at. Holes are
# [s0, s1, y0, y1, fill] in along-wall coordinates; fill "" leaves an opening, otherwise a pane of that material.
static func _wall(k: LandmarkKit, axis: String, at: float, from: float, to: float, y0: float, y1: float, t: float,
		mat: String, holes: Array) -> void:
	holes = holes.duplicate()
	holes.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var s := from
	var i := 0
	while i < holes.size():
		# Group holes sharing the same span (a shopfront window with an upper window above it).
		var h: Array = holes[i]
		var s0 := clampf(float(h[0]), from, to)
		var s1 := clampf(float(h[1]), from, to)
		var col: Array = [h]
		var j := i + 1
		while j < holes.size() and float(holes[j][0]) < s1 - 0.01:
			col.append(holes[j])
			s1 = maxf(s1, clampf(float(holes[j][1]), from, to))
			j += 1
		if s0 > s:
			_piece(k, axis, at, s, s0, y0, y1, t, mat)
		col.sort_custom(func(p: Array, q: Array) -> bool: return float(p[2]) < float(q[2]))
		var y := y0
		for c: Array in col:
			var c0 := clampf(float(c[0]), from, to)
			var c1 := clampf(float(c[1]), from, to)
			if c0 > s0:  # narrower hole in a grouped column: fill beside it
				_piece(k, axis, at, s0, c0, float(c[2]), float(c[3]), t, mat)
			if c1 < s1:
				_piece(k, axis, at, c1, s1, float(c[2]), float(c[3]), t, mat)
			if float(c[2]) > y:
				_piece(k, axis, at, s0, s1, y, float(c[2]), t, mat)
			if str(c[4]) != "":
				_piece(k, axis, at, c0, c1, float(c[2]), float(c[3]), 0.06, str(c[4]))
			y = float(c[3])
		if y1 > y:
			_piece(k, axis, at, s0, s1, y, y1, t, mat)
		s = s1
		i = j
	if to > s:
		_piece(k, axis, at, s, to, y0, y1, t, mat)


static func _piece(k: LandmarkKit, axis: String, at: float, s0: float, s1: float, y0: float, y1: float, t: float,
		mat: String) -> void:
	if s1 - s0 < 0.01 or y1 - y0 < 0.01:
		return
	if axis == "x":
		k.block(Vector3(s0, y0, at - t * 0.5), Vector3(s1, y1, at + t * 0.5), mat)
	else:
		k.block(Vector3(at - t * 0.5, y0, s0), Vector3(at + t * 0.5, y1, s1), mat)


# Signs, lights, loot and spawn markers. Returns counts for the build log.
static func _place(k: LandmarkKit, id: String, d: Dictionary) -> Dictionary:
	var i := 0
	for s: Dictionary in d.get("signs", []):
		var sd := s.duplicate()
		if not sd.has("yaw_deg"):
			sd["yaw_deg"] = 180.0
		SignMaker.make(k.root, sd, "Sign_%d" % i, "spray" if bool(s.get("glow", false)) else "storefront")  # D-197
		i += 1
	i = 0
	for ld: Dictionary in d.get("lights", []):
		var p: Array = ld.pos
		var c: Array = ld.color
		var light := OmniLight3D.new()
		light.name = "Light_%d" % i
		light.position = Vector3(p[0], level_y(str(ld.get("level", "ground"))) + float(p[1]), p[2])
		light.light_color = Color(c[0], c[1], c[2])
		light.light_energy = float(ld.energy)
		light.omni_range = float(ld.range)
		light.shadow_enabled = false
		if d.has("rooms") and p[2] > -float(d.d) * 0.5:  # D-218 a storey's lamps leave the other storey alone
			light.light_cull_mask = 0xFFFFF & ~(1 << (13 if str(ld.get("level", "ground")) != "ground" else 14))
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 12.0
		k.root.add_child(light)
		i += 1
	for l: Dictionary in d.get("loot", []):
		var p: Array = l.pos
		var sz: Array = l.size
		var y := level_y(str(l.get("level", "ground"))) + float(l.get("y", 0.0))
		k.place(LOOT, Transform3D(Basis(Vector3.UP, deg_to_rad(float(l.get("yaw_deg", 0.0)))), Vector3(p[0], y, p[1])),
			{"container_id": "%s_%s" % [id, l.id], "display_name": str(l.name), "loot_table": str(l.table),
			"size": Vector3(sz[0], sz[1], sz[2]), "color": Color(0.3, 0.27, 0.24)}, "Loot_" + str(l.id))
	for s: Array in d.get("spawns", []):
		var mk := Marker3D.new()
		mk.name = "%s_%s" % [id, s[0]]
		var xz: Array = s[3]
		mk.position = Vector3(xz[0], level_y(str(s[2])) + (float(xz[2]) if xz.size() > 2 else 0.0) + 0.05, xz[1])
		mk.rotation.y = deg_to_rad(float(s[4]) if s.size() > 4 else 0.0)
		mk.set_meta("enemy", str(s[1]))
		mk.add_to_group("lair_spawns", true)
		k.root.add_child(mk)
	if d.has("club"):
		k.place(CLUB, Transform3D.IDENTITY, {"club_id": str(d.club)}, "ClubFloor")
	return {"loot": d.get("loot", []).size(), "spawns": d.get("spawns", []).size(), "lights": d.get("lights", []).size()}
