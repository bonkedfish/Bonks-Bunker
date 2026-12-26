# LandmarkParts — data-driven building parts shared by the D-079 landmark generators (Merryman, Big Apple, Cope
# Stadium, RV park, country club): box "masses" (four walls with door / window gaps + flat roof), free walls,
# floor slabs, stairs, stepped seating rows, plain props, and the placed things every landmark has: signs (Label3D),
# lights (OmniLight3D), loot containers and lair spawn markers. All coordinates are landmark-local metres
# (x, y up, z), the same frame the data file uses.
# Data shapes (arrays are plain JSON arrays):
#   outline {poly [[x, z], ...], top, mat, t?, y0?, gaps? {"<edge i>": [gap, ...]}, tops? {"<edge i>": top},
#            band? {y, mat}}  band (D-196): a cladding skin in another material over the outer face from y to each
#            edge's top (Big Apple: split-face block below, ribbed metal panels above), looks only
#   mass   {rect [x0, z0, x1, z1], y0?, top, t?, mat, roof?, roof_y?, sides? {n|e|s|w: "skip" | [gap, ...]}}
#          gap = [at (m from the side's west / north end), half width, sill?, top?, glazed?] (sill > 0 = window,
#          glazed unless the 5th value is 0, which makes a doorway that starts at the sill height)
#   wall   {a [x, z], b [x, z], y0?, top, t?, mat, gaps? [gap, ...]}
#   floor  {rect [x0, z0, x1, z1], y, mat, thick?}  or  {poly [[x, z], ...], y, mat}
#   stair  {a [x, y, z] (bottom centre), b [x, y, z] (top centre), w, mat}
#   rows   {axis "x"|"z", start, step, count, rise, y0, span [a, b], aisles? [[a, b], ...], mat, seat_mat?,
#           seat_w?, bench?, face?, thick?}  rows run across `span` on the other axis; row i is `step` further
#           along and `rise` higher than row i-1.
#   prop   {box [cx, cy, cz, sx, sy, sz], mat, yaw?, collide?} | {cyl [x, y, z, r, h], mat, sides?, collide?}
#   sign   {text, pos [x, y, z], yaw_deg, pitch_deg?, size, color [r, g, b], visible_m?, style?, mount?, sub?} (SignMaker, D-197)
#   light  {pos [x, y, z], color, energy, range}
#   loot   {id, name, table, pos [x, z] | [x, y, z], size [sx, sy, sz], color?, yaw_deg?}  (container_id = prefix_id)
#   D-218: "trim" {floor, ceil, skirt | cove, frame, leaf, ...} dresses all walls (WornDress.dress_wall), "dress": true draws boxes as real things, "finish" [...] gives rooms
#   their own skins, "indoor" [...] warm ambient boxes (WornTrim.indoor).
#   spawn  [name, enemy id, [x, z] | [x, y, z], requires?]   (Marker3D "<prefix>_<name>", group lair_spawns, meta enemy;
#          optional quest-flag list -> meta "requires", so LairDirector only wakes it while the list holds)
# Every ground-level doorway (outline / mass gap with sill 0) whose inside floor is higher than the ground outside gets
# a step-free ramp (outer_doors / door_ramps): the player capsule can't step onto a 0.15 m floor edge.
# Depends on: LandmarkKit, scenes/loot_container.tscn.
extends RefCounted

const LOOT := preload("res://scenes/loot_container.tscn")


static var _trim: Dictionary = {}   # D-218 the landmark's "trim" (WornDress.dress_wall), {} = bare walls as before


static func build_all(k: LandmarkKit, d: Dictionary, prefix: String, floor_y: float) -> void:
	_trim = d.get("trim", {})
	k.dress = k.dress or bool(d.get("dress", false))
	WornDress.openings = []
	if k.floors == [0.0]:
		k.floors = [floor_y]
	for r: Array in d.get("room_middles", []):
		k.room_middles.append(Vector3(r[0], floor_y, r[1]))
	for o: Dictionary in d.get("outlines", []):
		outline(k, o)
	for m: Dictionary in d.get("masses", []):
		mass(k, m)
	for w: Dictionary in d.get("walls", []):
		wall(k, _v2(w.a), _v2(w.b), float(w.get("t", 0.2)), float(w.get("y0", floor_y - 0.3)), float(w.top),
			str(w.mat), w.get("gaps", []), float(w.get("door_h", 2.3)))
	for f: Dictionary in d.get("floors", []):
		slab(k, f)
	door_ramps(k, d)
	for s: Dictionary in d.get("stairs", []):
		k.ramp(_v3(s.a), _v3(s.b), float(s.w), 0.3, str(s.mat))
	for r: Dictionary in d.get("rows", []):
		rows(k, r)
	for p: Dictionary in d.get("props", []):
		prop(k, p)
	signs(k, d.get("signs", []))
	WornTrim.indoor(k, d.get("indoor", []))   # D-218
	for r: Dictionary in d.get("finish", []):  # D-218 a look per room: {rect, y?, ceil_y, insets?, wall?, floor?, ceil?, skirt? ...} (WornDress.finish_room)
		WornDress.finish_room(k, r.rect, float(r.get("y", floor_y)), float(r.ceil_y), r, r.get("insets", [0.1, 0.1, 0.1, 0.1]))
	if _trim.has("light_housing"):  # D-218 a lamp for every light
		WornDress.fixtures(k, d.get("lights", []), float(_trim.ceil), str(_trim.light_housing), str(_trim.light_glow), str(_trim.get("light_kind", "tube")))
	lights(k, d.get("lights", []))
	loot(k, prefix, d.get("loot", []), floor_y)
	spawns(k, prefix, d.get("spawns", []), floor_y)


# --- walls -----------------------------------------------------------------------------------------

static func mass(k: LandmarkKit, m: Dictionary) -> void:
	var r: Array = m.rect
	var t := float(m.get("t", 0.3))
	var y0 := float(m.get("y0", -0.3))
	var top := float(m.top)
	var sides: Dictionary = m.get("sides", {})
	var h := t * 0.5
	var edges := {"n": [Vector2(r[0], float(r[1]) + h), Vector2(r[2], float(r[1]) + h)],
		"s": [Vector2(r[0], float(r[3]) - h), Vector2(r[2], float(r[3]) - h)],
		"w": [Vector2(float(r[0]) + h, r[1]), Vector2(float(r[0]) + h, r[3])],
		"e": [Vector2(float(r[2]) - h, r[1]), Vector2(float(r[2]) - h, r[3])]}
	for side: String in edges:
		var g = sides.get(side, [])
		if g is String and g == "skip":
			continue
		wall(k, edges[side][0], edges[side][1], t, y0, top, str(m.mat), g, float(m.get("door_h", 2.4)))
	if str(m.get("roof", "roof")) != "":
		var ry := float(m.get("roof_y", top))
		k.block(Vector3(r[0], ry, r[1]), Vector3(r[2], ry + 0.25, r[3]), str(m.get("roof", "roof")))


# Outer walls along a footprint polygon {poly [[x, z], ...], t, y0, top, mat, gaps {"<edge index>": [gap, ...]},
# tops? {"<edge index>": top}}: one wall per edge (point i -> i+1), centred t/2 inside the outline.
static func outline(k: LandmarkKit, o: Dictionary) -> void:
	var pts := PackedVector2Array()
	for p: Array in o.poly:
		pts.append(Vector2(p[0], p[1]))
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	var t := float(o.get("t", 0.3))
	var gaps: Dictionary = o.get("gaps", {})
	var tops: Dictionary = o.get("tops", {})
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := (b - a).normalized().orthogonal() * (-1.0 if area > 0.0 else 1.0)  # inward
		wall(k, a + n * t * 0.5, b + n * t * 0.5, t, float(o.get("y0", -0.3)), float(tops.get(str(i), o.top)), str(o.mat),
			gaps.get(str(i), []), float(o.get("door_h", 2.4)), [1.0 if area > 0.0 else -1.0])
		if o.has("band"):  # D-196 a 4 cm skin just outside the wall face, no collision
			var top := float(tops.get(str(i), o.top))
			var by := float(o.band.y)
			if top > by:
				seg(k, a - n * 0.03, (b - a).normalized(), -0.03, a.distance_to(b) + 0.03, by, top, 0.04, str(o.band.mat), false)


# Wall from a to b (centre line), thickness t, from y0 to top, with gaps [at, half, sill?, top?] measured from a.
# Gaps on different storeys may overlap along the wall (a door under upper windows): each stretch between gap ends
# is solid wherever no gap covering it is open, so a window's sill wall never closes a door below it.
static func wall(k: LandmarkKit, a: Vector2, b: Vector2, t: float, y0: float, top: float, mat: String, gaps: Array,
		door_h := 2.4, faces: Array = [-1.0, 1.0]) -> void:
	var dir := (b - a).normalized()
	var length := a.distance_to(b)
	var dressed: bool = _trim.has("floor") and y0 < float(_trim.floor) and top > float(_trim.floor) + 0.6 and not mat in _trim.get("bare", [])
	if dressed:  # D-218
		WornDress.dress_wall(k, a, b, t, gaps, door_h, _trim, faces, top)
	var cuts: Array = []  # [s0, s1, sill, top, glazed]
	var marks: Array = [0.0, length]
	for g: Array in gaps:
		var c := [float(g[0]) - float(g[1]), float(g[0]) + float(g[1]), float(g[2]) if g.size() > 2 else 0.0,
			float(g[3]) if g.size() > 3 else door_h, g.size() < 5 or bool(g[4])]
		cuts.append(c)
		marks.append(clampf(c[0], 0.0, length))
		marks.append(clampf(c[1], 0.0, length))
	marks.sort()
	for i in marks.size() - 1:
		var s0: float = marks[i]
		var s1: float = marks[i + 1]
		if s1 - s0 < 0.01:
			continue
		var mid := (s0 + s1) * 0.5
		var open: Array = []  # [y_lo, y_hi] of every gap over this stretch (a doorway is open from the foundation)
		for c: Array in cuts:
			if c[0] <= mid and mid <= c[1]:
				open.append([y0 if c[2] <= 0.0 else c[2], c[3]])
		open.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var y := y0
		for o: Array in open:
			if o[0] > y:
				seg(k, a, dir, s0, s1, y, o[0], t, mat)
			y = maxf(y, o[1])
		if top > y:
			seg(k, a, dir, s0, s1, y, top, t, mat)
	for c: Array in cuts:  # glass in the windows (a raised doorway, 5th value 0, has none)
		if dressed and _trim.has("frame"):
			continue
		if c[2] > 0.0 and c[4]:
			seg(k, a, dir, c[0], c[1], c[2], c[3], 0.04, "glass", false)


static func seg(k: LandmarkKit, a: Vector2, dir: Vector2, s0: float, s1: float, y0: float, y1: float, t: float,
		mat: String, collide := true) -> void:
	if s1 - s0 < 0.01 or y1 - y0 < 0.01:
		return
	var mid := a + dir * (s0 + s1) * 0.5
	k.box_xf(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(mid.x, (y0 + y1) * 0.5, mid.y)),
		Vector3(t, y1 - y0, s1 - s0), mat, collide)


# --- door ramps --------------------------------------------------------------------------------------

# Outer doorways that need a ramp: [{at: Vector2 (on the outer face), inward: Vector2, half, inside_y, outside_y, t}].
# A doorway counts when a floor covers the spot 1.2 m inside and its top is > 0.05 m above whatever is 1.2 m outside
# (another floor, or the ground at 0). tests/door_walk_test walks a player through each one.
static func outer_doors(d: Dictionary) -> Array:
	var floors: Array = d.get("floors", [])
	var cands: Array = []  # [at, inward, half, t]
	for o: Dictionary in d.get("outlines", []):
		var pts := PackedVector2Array()
		for p: Array in o.poly:
			pts.append(Vector2(p[0], p[1]))
		var area := 0.0
		for i in pts.size():
			area += pts[i].cross(pts[(i + 1) % pts.size()])
		var gaps: Dictionary = o.get("gaps", {})
		for e: String in gaps:
			var a := pts[int(e)]
			var b := pts[(int(e) + 1) % pts.size()]
			var dir := (b - a).normalized()
			for g: Array in gaps[e]:
				if g.size() < 3 or float(g[2]) <= 0.0:
					cands.append([a + dir * float(g[0]), dir.orthogonal() * (-1.0 if area > 0.0 else 1.0), float(g[1]),
						float(o.get("t", 0.3))])
	for m: Dictionary in d.get("masses", []):
		var r: Array = m.rect
		var sides: Dictionary = m.get("sides", {})
		var starts := {"n": [Vector2(r[0], r[1]), Vector2(1, 0), Vector2(0, 1)], "s": [Vector2(r[0], r[3]), Vector2(1, 0), Vector2(0, -1)],
			"w": [Vector2(r[0], r[1]), Vector2(0, 1), Vector2(1, 0)], "e": [Vector2(r[2], r[1]), Vector2(0, 1), Vector2(-1, 0)]}
		for side: String in starts:
			var g_list = sides.get(side, [])
			if not g_list is Array:
				continue
			for g: Array in g_list:
				if g.size() < 3 or float(g[2]) <= 0.0:
					var st: Array = starts[side]
					cands.append([st[0] + st[1] * float(g[0]), st[2], float(g[1]), float(m.get("t", 0.3))])
	var out: Array = []
	for c: Array in cands:
		var inside := _floor_top(floors, c[0] + c[1] * 1.2)
		var outside := maxf(_floor_top(floors, c[0] - c[1] * 1.2), 0.0)
		if inside - outside > 0.05:
			out.append({"at": c[0], "inward": c[1], "half": c[2], "inside_y": inside, "outside_y": outside, "t": c[3]})
	return out


# Like Kenwood's: from 1.6 m past the wall (0.15 below the outside level) up to the inside floor just inside the
# outer face, 0.6 m wider than the doorway.
static func door_ramps(k: LandmarkKit, d: Dictionary) -> void:
	var mats: Dictionary = d.get("materials", {})
	var mat := "concrete" if mats.has("concrete") else "floor"
	for dr: Dictionary in outer_doors(d):
		var at: Vector2 = dr.at
		var n: Vector2 = dr.inward
		var reach := float(dr.t) + 1.6
		k.ramp(Vector3(at.x - n.x * reach, float(dr.outside_y) - 0.15, at.y - n.y * reach),
			Vector3(at.x + n.x * 0.05, float(dr.inside_y), at.y + n.y * 0.05), float(dr.half) * 2.0 + 0.6, 0.3, mat)


# Top of the highest ground-storey floor (y <= 1 m) covering p, or -1 when none does.
static func _floor_top(floors: Array, p: Vector2) -> float:
	var best := -1.0
	for f: Dictionary in floors:
		var y := float(f.y)
		if y > 1.0 or y <= best:
			continue
		if f.has("rect"):
			var r: Array = f.rect
			if p.x >= float(r[0]) and p.x <= float(r[2]) and p.y >= float(r[1]) and p.y <= float(r[3]):
				best = y
		else:
			var poly := PackedVector2Array()
			for q: Array in f.poly:
				poly.append(Vector2(q[0], q[1]))
			if Geometry2D.is_point_in_polygon(p, poly):
				best = y
	return best


# --- floors, rows, props --------------------------------------------------------------------------

static func slab(k: LandmarkKit, f: Dictionary) -> void:
	var y := float(f.y)
	if f.has("rect"):
		var r: Array = f.rect
		k.block(Vector3(r[0], y - float(f.get("thick", 0.15)), r[1]), Vector3(r[2], y, r[3]), str(f.mat))
		return
	var poly := PackedVector2Array()
	for p: Array in f.poly:
		poly.append(Vector2(p[0], p[1]))
	var idx := Geometry2D.triangulate_polygon(poly)
	var faces := PackedVector3Array()
	for i in range(0, idx.size(), 3):
		var t := [poly[idx[i]], poly[idx[i + 1]], poly[idx[i + 2]]]
		var v := [Vector3(t[0].x, y, t[0].y), Vector3(t[1].x, y, t[1].y), Vector3(t[2].x, y, t[2].y)]
		k.tri(v[0], v[1], v[2], str(f.mat))
		faces.append_array(PackedVector3Array(v))
	k.trimesh(faces)


# Stepped seating: row i covers [start + i*step, start + (i+1)*step] along `axis`, its floor at y0 + i*rise, running
# across `span` (other axis). Each row is a solid step (collision) in `mat`; seats are individual chairs (seat_w
# apart) or one bench, set at the row's back edge and facing `face` (-1 = toward -axis, default: toward row 0).
static func rows(k: LandmarkKit, r: Dictionary) -> void:
	var along_x := str(r.axis) == "x"
	var step := float(r.step)
	var face := float(r.get("face", -signf(step)))
	var span: Array = r.span
	var aisles: Array = r.get("aisles", [])
	var seat_mat := str(r.get("seat_mat", ""))
	var seat_w := float(r.get("seat_w", 0.55))
	var bench := bool(r.get("bench", false))
	for i in int(r.count):
		var a := float(r.start) + i * step
		var y := float(r.y0) + i * float(r.rise)
		var lo := minf(a, a + step)
		var hi := maxf(a, a + step)
		_rows_block(k, along_x, lo, hi, float(span[0]), float(span[1]), y - float(r.get("thick", 0.6)), y, str(r.mat))
		if seat_mat == "":
			continue
		var s0 := float(span[0])
		var pieces: Array = []
		for ai: Array in aisles:
			pieces.append([s0, float(ai[0])])
			s0 = float(ai[1])
		pieces.append([s0, float(span[1])])
		var seat := (hi - 0.35) if face < 0.0 else (lo + 0.35)  # seat near the back edge, legroom toward `face`
		var back := seat - face * 0.24
		for p: Array in pieces:
			if bench:
				_rows_block(k, along_x, seat - 0.15, seat + 0.15, float(p[0]) + 0.1, float(p[1]) - 0.1, y + 0.38, y + 0.45, seat_mat, false)
				continue
			var n := floori((float(p[1]) - float(p[0])) / seat_w)
			for j in n:
				var c := float(p[0]) + (j + 0.5) * seat_w
				if k.dress and seat_w > 0.4:  # D-218 real theatre seats
					var fw := Vector3(face, 0, 0) if along_x else Vector3(0, 0, face)
					var sx := Transform3D(Basis(Vector3.UP, atan2(fw.x, fw.z)), Vector3(seat, y, c) if along_x else Vector3(c, y, seat))
					WornFurniture.theatre_seat(k, sx, seat_mat, str(r.get("seat_frame", "steel")), k._seed(sx.origin) > 0.12, str(r.get("seat_wood", "wood")))
					continue
				var sp := Vector3(seat, y + 0.45, c) if along_x else Vector3(c, y + 0.45, seat)
				var bk := Vector3(back, y + 0.75, c) if along_x else Vector3(c, y + 0.75, back)
				var ss := Vector3(0.45, 0.08, seat_w - 0.06) if along_x else Vector3(seat_w - 0.06, 0.08, 0.45)
				var bs := Vector3(0.06, 0.55, seat_w - 0.06) if along_x else Vector3(seat_w - 0.06, 0.55, 0.06)
				k.box(sp, ss, seat_mat, 0.0, false)
				k.box(bk, bs, seat_mat, 0.0, false)


static func _rows_block(k: LandmarkKit, along_x: bool, a0: float, a1: float, s0: float, s1: float, y0: float, y1: float,
		mat: String, collide := true) -> void:
	if along_x:
		k.block(Vector3(a0, y0, s0), Vector3(a1, y1, s1), mat, collide)
	else:
		k.block(Vector3(s0, y0, a0), Vector3(s1, y1, a1), mat, collide)


static func prop(k: LandmarkKit, p: Dictionary) -> void:
	if p.has("box"):
		var b: Array = p.box
		k.box(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), str(p.mat), deg_to_rad(float(p.get("yaw", 0.0))),
			bool(p.get("collide", true)))
	elif p.has("cyl"):
		var c: Array = p.cyl
		var h := float(c[4])
		if k.dress and str(p.mat) == "steel" and h > 0.6 and h < 0.85 and float(c[3]) > 0.15 and float(c[3]) < 0.3:   # D-218 bar stools, round tables
			WornFurniture.stool(k, Transform3D(Basis(), Vector3(c[0], c[1], c[2])), "booth" if k._defs.has("booth") else "steel", "steel", h, bool(p.get("collide", false)))
			return
		if k.dress and h > 0.65 and h < 0.85 and float(c[3]) > 0.4:
			WornFurniture.table(k, Transform3D(Basis(), Vector3(c[0], c[1], c[2])), Vector3(float(c[3]) * 2.0, h, float(c[3]) * 2.0), str(p.mat), "steel", "pedestal", true, bool(p.get("collide", false)))
			return
		k.cylinder(Vector3(c[0], c[1], c[2]), float(c[3]), float(c[4]), str(p.mat), int(p.get("sides", 8)),
			bool(p.get("collide", false)))


# --- placed things -------------------------------------------------------------------------------

static func signs(k: LandmarkKit, list: Array) -> void:
	var i := k.root.get_child_count()
	for s: Dictionary in list:
		SignMaker.make(k.root, s, "Sign_%d" % i, str(s.get("style", "plain")))  # D-197 real font + backing
		i += 1


static func lights(k: LandmarkKit, list: Array) -> void:
	var i := 0
	for ld: Dictionary in list:
		var p: Array = ld.pos
		var c: Array = ld.color
		var light := OmniLight3D.new()
		light.name = "Light_%d" % i
		light.position = Vector3(p[0], p[1], p[2])
		light.light_color = Color(c[0], c[1], c[2])
		light.light_energy = float(ld.energy)
		light.omni_range = float(ld.range)
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 15.0
		k.root.add_child(light)
		i += 1


static func loot(k: LandmarkKit, prefix: String, list: Array, floor_y: float) -> void:
	for l: Dictionary in list:
		var p: Array = l.pos
		var sz: Array = l.size
		var col: Array = l.get("color", [0.35, 0.36, 0.4])
		var base := float(p[1]) if p.size() > 2 else floor_y
		var xz := Vector2(p[0], p[2] if p.size() > 2 else p[1])
		k.place(LOOT, Transform3D(Basis(Vector3.UP, deg_to_rad(float(l.get("yaw_deg", 0.0)))), Vector3(xz.x, base + float(sz[1]) * 0.5, xz.y)),
			{"container_id": prefix + "_" + str(l.id), "display_name": str(l.name), "loot_table": str(l.table),
			"size": Vector3(sz[0], sz[1], sz[2]), "color": Color(col[0], col[1], col[2])}, "Loot_" + str(l.id))


static func spawns(k: LandmarkKit, prefix: String, list: Array, floor_y: float) -> void:
	for s: Array in list:
		var p: Array = s[2]
		var mk := Marker3D.new()
		mk.name = prefix + "_" + str(s[0])
		mk.position = Vector3(p[0], float(p[1]) + 0.05, p[2]) if p.size() > 2 else Vector3(p[0], floor_y + 0.05, p[1])
		mk.set_meta("enemy", str(s[1]))
		if s.size() > 3:
			mk.set_meta("requires", s[3])
		mk.add_to_group("lair_spawns", true)
		k.root.add_child(mk)


static func _v2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


# D-218 "fill": [{rect, y?, kinds, mats?, ...}] (WornFill), called by a landmark after everything else is in place; "fill_mats" = the shared materials.
static func fills(k: LandmarkKit, d: Dictionary, floor_y: float) -> void:
	var i := 0
	for f: Dictionary in d.get("fill", []):
		var o := f.duplicate()
		var m: Dictionary = (d.get("fill_mats", {}) as Dictionary).duplicate()
		m.merge(f.get("mats", {}), true)
		o["mats"] = m
		o["seed"] = int(f.get("seed", 100 + i))
		WornFill.fill(k, f.rect, float(f.get("y", floor_y)), o)
		i += 1
