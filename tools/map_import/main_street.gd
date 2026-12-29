# MainStreet - D-227 The Bricks: the brick streets of downtown Kearney (paved in 1915) as the cell builder lays them. Takes over the OSM ways named in
# data/map/main_street.json inside its bounds: split() cuts them there (used by build_cells.gd and road_net.gd, so the level road bed knows them too), lay() draws
# them once all roads are known: brick from kerb to kerb with a crown, crossings, corners that reach into the parking lane, kerbs, a brick band and concrete
# up to the fronts (whose outlines and floor heights are in main_street_fronts.json), ramps where alleys come out. All of it goes into the cells' street meshes
# ("brick", "downtown_walk", "sidewalk"), so the solid ground, the grass and the sharing of meshes work as for every road. Furniture: main_street_things.gd.
# Contract with shaders/street_surface.gdshader for "brick": UV2 = (across, along) also at crossings; COLOR.g = 0.25 plain, 0.5 angled, 0.75 parallel parking, 1.0 a band
# in the sidewalk; COLOR.b = half width / 16; COLOR.a = 1 wheel tracks and paint, 0 none.
# Depends on: build_cells.gd (bc: heights, cells, surface tools).
extends RefCounted

const PATH := "res://data/map/main_street.json"
const FRONTS := "res://data/map/main_street_fronts.json"
const CODE := {"none": 0.25, "angled": 0.5, "parallel": 0.75}
const STEP := 3.0

static var _data: Dictionary = {}

var roads: Array = []     # {poly, rect, way} carriageways and rounded corners
var walks: Array = []     # {poly, rect, way}
var bulbs: Array = []     # {poly, rect}
var aprons: Array = []    # {poly, rect, a, b}: where alleys come out
var fronts: Array = []    # {poly, rect, y}
var crossings: Array = [] # {at, main, cross}: indices into bc._ways
var bc: Node


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(PATH)
	return _data


# The ways as they come (dictionaries with id, half, pts), those of the main street cut at the bounds; the inner parts get "bricks" and their own width.
static func split(ways: Array) -> Array:
	var d := data()
	var b: Array = d.bounds
	var box := Rect2(b[0], b[1], float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
	var out: Array = []
	for w: Dictionary in ways:
		var skip: bool = d.skip_ways.any(func(id: Variant) -> bool: return int(id) == int(w.id))
		var style: Dictionary = d.ways.get(str(int(w.id)), {})
		if style.is_empty() and not skip:
			out.append(w)
			continue
		var run: Array[Vector2] = []
		var inside := box.has_point(w.pts[0])
		var parts: Array = []  # [inside, points]
		run.append(w.pts[0])
		for i in range(1, w.pts.size()):
			var a: Vector2 = w.pts[i - 1]
			var e: Vector2 = w.pts[i]
			var cuts: Array = []
			for q: Array in [[Vector2(b[0], b[1]), Vector2(b[2], b[1])], [Vector2(b[2], b[1]), Vector2(b[2], b[3])], [Vector2(b[2], b[3]), Vector2(b[0], b[3])], [Vector2(b[0], b[3]), Vector2(b[0], b[1])]]:
				var x: Variant = Geometry2D.segment_intersects_segment(a, e, q[0], q[1])
				if x != null:
					cuts.append(x)
			cuts.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(a) < q.distance_squared_to(a))
			for x: Vector2 in cuts:
				if x.distance_to(run[-1]) > 0.05:
					run.append(x)
				if run.size() > 1:
					parts.append([inside, run])
				run = [x] as Array[Vector2]
				inside = not inside
			if e.distance_to(run[-1]) > 0.05:
				run.append(e)
		if run.size() > 1:
			parts.append([inside, run])
		for p: Array in parts:
			var n := w.duplicate()
			n.pts = PackedVector2Array(p[1]) if w.pts is PackedVector2Array else p[1]
			if p[0]:
				if skip:
					continue
				n["bricks"] = style
				n["half"] = float(style.half)
				n["walk_m"] = float(style.walk)
			out.append(n)
	return out


# --- laying ------------------------------------------------------------------------------------------------------------

func lay(builder: Node) -> int:
	bc = builder
	var d := data()
	roads.clear(); walks.clear(); bulbs.clear(); aprons.clear(); fronts.clear(); crossings.clear()
	var mine: Array = []
	var box := Rect2()
	for i in bc._ways.size():
		if bc._ways[i].has("bricks"):
			mine.append(i)
			for p: Vector2 in bc._ways[i].pts:
				box = Rect2(p, Vector2.ZERO) if not box.has_area() and box.position == Vector2.ZERO else box.expand(p)
	if mine.is_empty() or not bc._cells.keys().any(func(c: Vector2i) -> bool: return bc._grid.rect_of(c).intersects(box.grow(20.0))):
		return 0
	if FileAccess.file_exists(FRONTS):
		for f: Dictionary in DataLoader.load_json(FRONTS).fronts:
			var poly := PackedVector2Array()
			for p: Array in f.poly:
				poly.append(Vector2(p[0], p[1]))
			if Geometry2D.is_polygon_clockwise(poly):
				poly.reverse()
			fronts.append({"poly": poly, "rect": _box(poly), "y": float(f.y)})
	for i: int in mine:
		var w: Dictionary = bc._ways[i]
		_buffer(roads, w.pts, float(w.half), i)
		_buffer(walks, w.pts, float(w.half) + float(w.walk_m), i)
	_find_crossings(mine)
	var round: Array = []
	for x: Dictionary in crossings:
		_corners(x, round)
	_cut_bulbs()
	roads.append_array(round)
	var others: Array = []
	for i in bc._ways.size():  # the usual roads round it: nothing of ours on them
		var w: Dictionary = bc._ways[i]
		if w.has("bricks") or not bool(w.drivable):
			continue
		if w.kind != "service":
			_buffer(others, w.pts, float(w.half) + 0.15, i, box.grow(12.0))
		elif w.service == "alley" or w.service == "":
			_aprons_of(w)
	for i: int in mine:
		_road(bc._ways[i], i)
	for x: Dictionary in crossings:
		_crosswalks(x)
	_sidewalks(others, box.grow(16.0))
	return mine.size()


static func _box(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p:
		r = r.expand(v)
	return r


func _buffer(into: Array, pts: Variant, by: float, way: int, only := Rect2()) -> void:
	for j in range(pts.size() - 1):  # piece by piece: a round street around a block would give a ring
		var a: Vector2 = pts[j]
		var b: Vector2 = pts[j + 1]
		if a.distance_to(b) < 0.05 or (only.has_area() and not only.intersects(Rect2(a, Vector2.ZERO).expand(b).grow(by))):
			continue
		var dir := (b - a).normalized()
		var n := dir.orthogonal() * by
		var lap := 0.35  # the pieces lap at a bend
		var poly := PackedVector2Array([a - dir * lap - n, b + dir * lap - n, b + dir * lap + n, a - dir * lap + n])
		if Geometry2D.is_polygon_clockwise(poly):
			poly.reverse()
		into.append({"poly": poly, "rect": _box(poly), "way": way})


func _find_crossings(mine: Array) -> void:
	for i: int in mine:
		var m: Dictionary = bc._ways[i]
		if not bool(m.bricks.get("main", false)):
			continue
		for j: int in mine:
			var c: Dictionary = bc._ways[j]
			if j == i or bool(c.bricks.get("main", false)):
				continue
			for u in range(m.pts.size() - 1):
				for v in range(c.pts.size() - 1):
					var a: Vector2 = m.pts[u]; var b: Vector2 = m.pts[u + 1]
					var p: Vector2 = c.pts[v]; var q: Vector2 = c.pts[v + 1]
					var e := (q - p).normalized() * 1.5
					var x: Variant = Geometry2D.segment_intersects_segment(a, b, p - e, q + e)
					if x == null:
						continue
					# which arms of the crossing street are there
					var known := false
					var arms: Array = []
					for k: Dictionary in crossings:
						if (k.at as Vector2).distance_to(x) < 6.0 and int(k.main) == i:
							known = true
							arms = k.arms
					if (x as Vector2).distance_to(q) > 9.0:
						_arm(arms, (q - p).normalized())
					if (x as Vector2).distance_to(p) > 9.0:
						_arm(arms, (p - q).normalized())
					if known:
						continue
					crossings.append({"at": x, "main": i, "cross": j, "dir": (b - a).normalized(), "arms": arms, "half": float(m.half), "wide": float(c.half)})


static func _arm(arms: Array, d: Vector2) -> void:
	if not arms.any(func(q: Vector2) -> bool: return q.dot(d) > 0.8):
		arms.append(d)


# Rounded kerbs at the four corners, and where the main street has angled parking the sidewalk reaches out over the parking lane.
func _corners(x: Dictionary, round: Array) -> void:
	var d := data()
	var m: Dictionary = bc._ways[int(x.main)]
	var dir: Vector2 = x.dir
	var at: Vector2 = x.at
	var r := float(d.corner_r_m)
	for arm: Vector2 in x.arms:
		for sgn: float in [-1.0, 1.0]:  # along the main street, away from the crossing
			var al := dir * sgn
			var side := arm
			var kerb := float(x.half)
			if str(m.bricks.park) != "none":
				var o := float(x.half) - float(m.bricks.park_m) + (0.5 if str(m.bricks.park) == "angled" else 0.2)
				var far := float(x.wide) + float(d.bulb_m)
				var len_ := _free_length(m, at, al)
				if len_ > far + 8.0:
					var P := func(a: float, s: float) -> Vector2: return at + al * a + side * s
					var poly := PackedVector2Array([P.call(float(x.wide) - 0.02, o), P.call(far, o), P.call(far + float(d.bulb_taper_m), float(x.half) + 0.3), P.call(float(x.wide) - 0.02, float(x.half) + 0.3)])
					if Geometry2D.is_polygon_clockwise(poly):
						poly.reverse()
					bulbs.append({"poly": poly, "rect": _box(poly)})
					kerb = o
			var c := at + al * float(x.wide) + side * kerb
			var mid := c + (al + side) * r
			var fillet := PackedVector2Array([c - (al + side) * 0.05])
			for k in 7:
				var t := PI * 0.5 * k / 6.0
				fillet.append(mid - al * cos(t) * r - side * sin(t) * r)  # from the crossing street's kerb round to the main street's
			if Geometry2D.is_polygon_clockwise(fillet):
				fillet.reverse()
			round.append({"poly": fillet, "rect": _box(fillet), "way": int(x.main), "fillet": true})


# The corners that reach out are no carriageway any more.
func _cut_bulbs() -> void:
	var out: Array = []
	for q: Dictionary in roads:
		for p in _without([q.poly], bulbs.filter(func(b: Dictionary) -> bool: return (b.rect as Rect2).intersects(q.rect))):
			out.append({"poly": p, "rect": _box(p), "way": q.way})
	roads = out


# How far the main street goes on from a crossing.
func _free_length(m: Dictionary, at: Vector2, al: Vector2) -> float:
	var end: Vector2 = m.pts[-1] if al.dot(m.pts[-1] - m.pts[0]) > 0.0 else m.pts[0]
	return (end - at).dot(al)


func _aprons_of(w: Dictionary) -> void:
	for j in range(w.pts.size() - 1):
		var a: Vector2 = w.pts[j]
		var b: Vector2 = w.pts[j + 1]
		var dir := (b - a).normalized()
		for q: Dictionary in walks:
			var st: Dictionary = bc._ways[int(q.way)]
			for i in range(st.pts.size() - 1):
				var x: Variant = Geometry2D.segment_intersects_segment(a - dir * 1.5, b + dir * 1.5, st.pts[i], st.pts[i + 1])
				if x == null or q.poly.size() == 0 or not (q.rect as Rect2).grow(1.0).has_point(x):
					continue
				var along: Vector2 = (st.pts[i + 1] - st.pts[i]).normalized()
				if absf(along.dot(dir)) > 0.5:
					continue
				for sgn: float in [-1.0, 1.0]:
					var out := dir * sgn
					if (x as Vector2).distance_to(b if sgn > 0.0 else a) < float(st.half) + 3.0:
						continue
					var n := out.orthogonal() * 2.4
					var s: Vector2 = (x as Vector2) + out * (float(st.half) - 0.3)
					var e: Vector2 = (x as Vector2) + out * (float(st.half) + float(st.walk_m))
					var poly := PackedVector2Array([s - n, e - n, e + n, s + n])
					if Geometry2D.is_polygon_clockwise(poly):
						poly.reverse()
					aprons.append({"poly": poly, "rect": _box(poly), "from": (x as Vector2) + out * float(st.half), "out": out})


# --- the carriageway ---------------------------------------------------------------------------------------------------

func _crown(w: Dictionary, p: Vector2, o: float) -> float:
	var d := data()
	var k := 1.0
	if not bool(w.bricks.get("main", false)):
		for x: Dictionary in crossings:
			k = minf(k, smoothstep(float(x.half) + 1.0, float(x.half) + 12.0, p.distance_to(x.at)))
	var t := o / float(w.half)
	return float(d.lift_m) + (0.012 if bool(w.bricks.get("main", false)) else 0.0) + float(d.crown_m) * k * (1.0 - t * t)


func _road(w: Dictionary, idx: int) -> void:
	var half := float(w.half)
	var code: float = CODE[str(w.bricks.park)]
	var along := 0.0
	var cols: Array = [-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0]
	for i in range(w.pts.size() - 1):
		var a: Vector2 = w.pts[i]
		var b: Vector2 = w.pts[i + 1]
		var length := a.distance_to(b)
		if length < 0.05:
			continue
		var dir := (b - a) / length
		var side := dir.orthogonal()
		var n := ceili(length / STEP)
		var s0 := side if i == 0 else ((side + (a - (w.pts[i - 1] as Vector2)).normalized().orthogonal()) * 0.5).normalized()
		var s1 := side if i == w.pts.size() - 2 else ((side + ((w.pts[i + 2] as Vector2) - b).normalized().orthogonal()) * 0.5).normalized()
		for k in n:
			var t0 := float(k) / n
			var t1 := float(k + 1) / n
			var p0 := a.lerp(b, t0)
			var p1 := a.lerp(b, t1)
			var mid := (p0 + p1) * 0.5
			var c: Vector2i = bc._grid.cell_of(Vector3(mid.x, 0, mid.y))
			if not bc._cells.has(c):
				continue
			var crossing: bool = bc._crossing(mid, dir, idx, half + 0.6)
			var col := Color(0.0, code, half / 16.0, 0.0 if crossing else 1.0)
			var st: SurfaceTool = bc._street_st(c, "brick")
			var q0 := s0.lerp(side, minf(1.0, t0 * n)).normalized() if k == 0 else side
			var q1 := s1 if k == n - 1 else side
			for j in cols.size() - 1:
				var o0 := float(cols[j]) * (half + 0.06)
				var o1 := float(cols[j + 1]) * (half + 0.06)
				var v: Array = []
				for e: Array in [[p0, q0, o0, t0], [p1, q1, o0, t1], [p1, q1, o1, t1], [p0, q0, o1, t0]]:
					var p: Vector2 = (e[0] as Vector2) + (e[1] as Vector2) * float(e[2])
					v.append([Vector3(p.x, bc._field.sample(p.x, p.y) + _crown(w, p, clampf(float(e[2]), -half, half)), p.y), Vector2(e[2], along + length * float(e[3]))])
				_quad(st, v, col)
		along += length


func _quad(st: SurfaceTool, v: Array, col: Color) -> void:  # v = 4 x [point, UV2]
	var up: bool = ((v[1][0] as Vector3) - (v[0][0] as Vector3)).cross((v[2][0] as Vector3) - (v[0][0] as Vector3)).y > 0.0
	for i: int in ([0, 2, 1, 0, 3, 2] if up else [0, 1, 2, 0, 2, 3]):
		_v(st, v[i][0], v[i][1], col, Vector3.UP)


func _v(st: SurfaceTool, p: Vector3, uv2: Vector2, col: Color, n: Vector3) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2(p.x, p.z) if n.y > 0.5 else Vector2(p.x + p.z, p.y))
	st.set_uv2(uv2)
	st.add_vertex(p)


# Concrete bands across the streets where people cross, flush with the brick.
func _crosswalks(x: Dictionary) -> void:
	var d := data()
	var wide := float(d.crosswalk_m)
	var m: Dictionary = bc._ways[int(x.main)]
	for sgn: float in [-1.0, 1.0]:  # over the main street
		if _free_length(m, x.at, x.dir * sgn) < float(x.wide) + 8.0:
			continue
		_band(m, x.at + (x.dir as Vector2) * sgn * (float(x.wide) + 0.9 + wide * 0.5), x.dir, wide, float(x.half))
	for arm: Vector2 in x.arms:  # over the crossing street
		_band(bc._ways[int(x.cross)], x.at + arm * (float(x.half) + 0.9 + wide * 0.5), arm, wide, float(x.wide))


func _band(w: Dictionary, at: Vector2, dir: Vector2, wide: float, half: float) -> void:
	var side := dir.orthogonal()
	var n := 8
	var c: Vector2i = bc._grid.cell_of(Vector3(at.x, 0, at.y))
	if not bc._cells.has(c):
		return
	var st: SurfaceTool = bc._street_st(c, "downtown_walk")
	for i in n:
		var v: Array = []
		for e: Array in [[-1.0, i], [1.0, i], [1.0, i + 1], [-1.0, i + 1]]:
			var o := lerpf(-half, half, float(e[1]) / n)
			var p := at + dir * float(e[0]) * wide * 0.5 + side * o
			v.append([Vector3(p.x, bc._field.sample(p.x, p.y) + _crown(w, p, o) + 0.007, p.y), Vector2(float(e[0]) * wide * 0.5, o)])
		_quad(st, v, Color(1.0, 0, wide * 0.5 / 16.0, 0))


# --- sidewalks, tile by tile ---------------------------------------------------------------------------------------------

func _sidewalks(others: Array, box: Rect2) -> void:
	var d := data()
	var t := float(d.tile_m)
	var wide_kerb: Array = []
	var wide_band: Array = []
	for q: Dictionary in roads:  # grown by the kerb and by the band
		for e: Array in [[wide_kerb, float(d.kerb_m)], [wide_band, float(d.kerb_m) + float(d.band_m)]]:
			for g in Geometry2D.offset_polygon(q.poly, e[1], Geometry2D.JOIN_MITER):
				e[0].append({"poly": g, "rect": _box(g)})
	for gz in range(floori(box.position.y / t), ceili(box.end.y / t)):
		for gx in range(floori(box.position.x / t), ceili(box.end.x / t)):
			var tile := Rect2(gx * t, gz * t, t, t)
			var c: Vector2i = bc._grid.cell_of(Vector3(tile.get_center().x, 0, tile.get_center().y))
			if not bc._cells.has(c):
				continue
			var near := func(list: Array) -> Array: return list.filter(func(q: Dictionary) -> bool: return (q.rect as Rect2).intersects(tile))
			var w: Array = near.call(walks)
			if w.is_empty():
				continue
			var sq := PackedVector2Array([tile.position, tile.position + Vector2(t, 0), tile.end, tile.position + Vector2(0, t)])
			if Geometry2D.is_polygon_clockwise(sq):
				sq.reverse()
			var road: Array = near.call(roads)
			var free: Array = _without(_without(_without(_within([sq], w)[0], road), near.call(others)), near.call(fronts))
			if free.is_empty():
				continue
			var ap: Array = near.call(aprons)
			var parts := _within(free, ap)
			for poly: PackedVector2Array in parts[0]:
				_tile(c, poly, "apron", ap, road)
			var rest: Array = parts[1]
			var k := _within(rest, near.call(wide_kerb))
			for poly: PackedVector2Array in k[0]:
				_tile(c, poly, "kerb", ap, road)
			var b := _within(k[1], near.call(wide_band))
			for poly: PackedVector2Array in b[0]:
				_tile(c, poly, "band", ap, road)
			for poly: PackedVector2Array in b[1]:
				_tile(c, poly, "walk", ap, road)


# [parts of the polygons that lie in any of the shapes, the rest]
func _within(polys: Array, shapes: Array) -> Array:
	var hit: Array = []
	var rest := polys
	for q: Dictionary in shapes:
		var next: Array = []
		for p: PackedVector2Array in rest:
			for i in Geometry2D.intersect_polygons(p, q.poly):
				if _area(i) > 0.0004:
					hit.append(i)
			for i in Geometry2D.clip_polygons(p, q.poly):
				if _area(i) > 0.0004 and not Geometry2D.is_polygon_clockwise(i):
					next.append(i)
		rest = next
	return [hit, rest]


func _without(polys: Array, shapes: Array) -> Array:
	return _within(polys, shapes)[1]


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()]) * 0.5
	return absf(a)


# Height over the ground bed of the sidewalk at p.
func _walk_y(p: Vector2, kind: String, ap: Array) -> float:
	var d := data()
	var bed: float = bc._field.sample(p.x, p.y)
	var y := bed + float(d.kerb_top_m)
	if kind == "apron":
		for a: Dictionary in ap:
			if Geometry2D.is_point_in_polygon(p, _grown(a.poly)):
				var out: float = (p - (a.from as Vector2)).dot(a.out)
				y = bed + lerpf(float(d.lift_m) + 0.012, float(d.kerb_top_m) - 0.02, smoothstep(0.0, 2.2, out))
	var blend := float(d.front_blend_m)
	var best := blend
	var floor_y := 0.0
	for f: Dictionary in fronts:
		if (f.rect as Rect2).grow(blend).has_point(p):
			var e := _dist(p, f.poly)
			if e < best:
				best = e
				floor_y = f.y
	if best < blend:
		y = lerpf(floor_y + 0.105, y, smoothstep(0.0, blend, best))
	return y


static func _grown(p: PackedVector2Array) -> PackedVector2Array:
	return Geometry2D.offset_polygon(p, 0.02, Geometry2D.JOIN_MITER)[0]


static func _dist(p: Vector2, poly: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best


# (across, along) of p in the street it belongs to: the picture of the bricks and the joints of the slabs follow it.
func _street_uv(p: Vector2, way: int) -> Vector2:
	var w: Dictionary = bc._ways[way]
	var along := 0.0
	var best := INF
	var out := Vector2.ZERO
	for i in range(w.pts.size() - 1):
		var a: Vector2 = w.pts[i]
		var b: Vector2 = w.pts[i + 1]
		var l := a.distance_to(b)
		var dir := (b - a) / l
		var u := (p - a).dot(dir)
		var off := maxf(0.0, maxf(-u, u - l)) + absf((p - a).dot(dir.orthogonal())) * 0.001
		if off < best:
			best = off
			out = Vector2((p - a).dot(dir.orthogonal()), along + u)
		along += l
	return out


func _way_at(p: Vector2) -> int:
	var best := INF
	var way: int = roads[0].way
	for q: Dictionary in roads:
		if q.has("fillet"):
			continue
		var w: Dictionary = bc._ways[int(q.way)]
		if not (q.rect as Rect2).grow(9.0).has_point(p):
			continue
		var e := _dist(p, q.poly)
		if e < best:
			best = e
			way = q.way
	return way


func _tile(c: Vector2i, poly: PackedVector2Array, kind: String, ap: Array, road: Array) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		return
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	var way := _way_at(mid)
	var st: SurfaceTool = bc._street_st(c, "brick" if kind == "band" else ("sidewalk" if kind == "kerb" else "downtown_walk"))
	var col := Color(0, 0, 0, 0)
	if kind == "band":
		col = Color(0, 1.0, 0.5 / 16.0, 0)
	var at: Array = []
	for p in poly:
		at.append([Vector3(p.x, _walk_y(p, kind, ap), p.y), _street_uv(p, way)])
	for i in range(0, idx.size(), 3):
		var a: Array = at[idx[i]]
		var b: Array = at[idx[i + 1]]
		var e: Array = at[idx[i + 2]]
		var up: bool = ((b[0] as Vector3) - (a[0] as Vector3)).cross((e[0] as Vector3) - (a[0] as Vector3)).y > 0.0
		for q: Array in ([a, e, b] if up else [a, b, e]):
			_v(st, q[0], q[1], col, Vector3.UP)
	# faces down to the road, and beside the ramps of the alleys
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if a.distance_to(b) < 0.01:
			continue
		var out := (b - a).normalized().orthogonal() * -1.0  # counter-clockwise in x, z
		var m := (a + b) * 0.5
		if Geometry2D.is_point_in_polygon(m + out * 0.012, poly):
			out = -out
		var o := m + out * 0.025
		var lower := false
		if kind == "apron":
			lower = _in(o, road)
		else:
			lower = _in(o, road) or _in(o, ap)
		if not lower:
			continue
		var y0a: float = bc._field.sample(a.x, a.y) - 0.02
		var y0b: float = bc._field.sample(b.x, b.y) - 0.02
		var f: SurfaceTool = bc._street_st(c, "sidewalk")
		var n := Vector3(out.x, 0, out.y)
		var v := [at[i][0], at[(i + 1) % poly.size()][0], Vector3(b.x, y0b, b.y), Vector3(a.x, y0a, a.y)]
		var ccw: bool = ((v[1] as Vector3) - (v[0] as Vector3)).cross((v[2] as Vector3) - (v[0] as Vector3)).dot(n) > 0.0
		for k: int in ([0, 2, 1, 0, 3, 2] if ccw else [0, 1, 2, 0, 2, 3]):
			f.set_color(Color(0, 0, 0, 0))
			f.set_normal(n)
			f.set_uv(Vector2((v[k] as Vector3).x + (v[k] as Vector3).z, (v[k] as Vector3).y))
			f.set_uv2(Vector2(0.3, 0.7))
			f.add_vertex(v[k])


func _in(p: Vector2, list: Array) -> bool:
	for q: Dictionary in list:
		if (q.rect as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, q.poly):
			return true
	return false
