# NavCut - D-224: changes a saved walk map (NavigationMesh) by hand instead of baking it again: cut() takes a convex patch out of it, add() puts
# floor pieces in, finish() makes every edge fit its neighbours (Godot joins two polygons only where they share both ends of an edge, so
# a corner that lies on somebody else's edge is added to it). Pure geometry, offline only. Depends on: nothing.
extends RefCounted

const EPS := 0.004
const GRID := 4.0
const WELD := 0.03    # corners closer than this are one (Godot itself cannot tell corners apart that are nearer than about that)
const NEAR := 0.035   # a corner this close to an edge lies on it: a little more than WELD, which may have moved the edge
const STEP := 0.35    # and this much higher or lower

var polys: Array = []      # PackedVector3Array, convex, in any winding
var _new_from := 0
var _touched: Array[Rect2] = []


func _init(nm: NavigationMesh) -> void:
	var v := nm.get_vertices()
	for i in nm.get_polygon_count():
		var p := PackedVector3Array()
		for k in nm.get_polygon(i):
			p.append(v[k])
		polys.append(p)


static func _box(p: PackedVector3Array) -> Rect2:
	var r := Rect2(p[0].x, p[0].z, 0.0, 0.0)
	for q in p:
		r = r.expand(Vector2(q.x, q.z))
	return r


# hole: convex outline, x and z.
func cut(hole: PackedVector2Array) -> void:
	var area := 0.0
	for i in hole.size():
		area += hole[i].cross(hole[(i + 1) % hole.size()])
	if area < 0.0:
		hole = hole.duplicate()
		hole.reverse()
	var hb := Rect2(hole[0], Vector2.ZERO)
	for q in hole:
		hb = hb.expand(q)
	_touched.append(hb.grow(1.0))
	var out: Array = []
	for p: PackedVector3Array in polys:
		if not _box(p).intersects(hb):
			out.append(p)
			continue
		var rest := p
		var pieces: Array = []
		for i in hole.size():
			var a := hole[i]
			var b := hole[(i + 1) % hole.size()]
			var n := (b - a).orthogonal().normalized()   # points out of a counter-clockwise outline (x right, z down)
			var parts := _split(rest, a, n)
			if parts[0].size() >= 3:
				pieces.append(parts[0])
			rest = parts[1]
			if rest.size() < 3:
				break
		if rest.size() < 3:
			out.append(p)      # the hole only touched its box
			continue
		_touched.append(_box(p).grow(0.1))
		out.append_array(pieces)
	polys = out


# [the part on n's side of the line through a, the rest]
static func _split(p: PackedVector3Array, a: Vector2, n: Vector2) -> Array:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for i in p.size():
		var q := p[i]
		var r := p[(i + 1) % p.size()]
		var dq := (Vector2(q.x, q.z) - a).dot(n)
		var dr := (Vector2(r.x, r.z) - a).dot(n)
		if dq > -EPS:
			front.append(q)
		if dq < EPS:
			back.append(q)
		if (dq > EPS and dr < -EPS) or (dq < -EPS and dr > EPS):
			var m := q.lerp(r, dq / (dq - dr))
			front.append(m)
			back.append(m)
	return [_clean(front), _clean(back)]


# Without doubled corners and slivers.
static func _clean(p: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in p.size():
		if out.is_empty() or out[-1].distance_to(p[i]) > EPS:
			out.append(p[i])
	if out.size() > 1 and out[0].distance_to(out[-1]) <= EPS:
		out.remove_at(out.size() - 1)
	if out.size() < 3:
		return PackedVector3Array()
	var area := 0.0
	for i in range(1, out.size() - 1):
		area += Vector2(out[i].x - out[0].x, out[i].z - out[0].z).cross(Vector2(out[i + 1].x - out[0].x, out[i + 1].z - out[0].z))
	return out if absf(area) > 0.004 else PackedVector3Array()


func add(p: PackedVector3Array) -> void:
	polys.append(p)
	_touched.append(_box(p).grow(0.2))


# Height of the walk map at a point, NAN = not walkable there.
func height(q: Vector2, near_y := NAN) -> float:
	var best := NAN
	for p: PackedVector3Array in polys:
		if not _box(p).grow(0.001).has_point(q):
			continue
		var inside := true
		var turn := 0.0
		for i in p.size():
			var a := Vector2(p[i].x, p[i].z)
			var b := Vector2(p[(i + 1) % p.size()].x, p[(i + 1) % p.size()].z)
			var c := (b - a).cross(q - a)
			if absf(c) < 1e-6:
				continue
			if turn == 0.0:
				turn = signf(c)
			elif signf(c) != turn:
				inside = false
				break
		if inside:
			var pl := _plane(p)
			var y := (pl.d - pl.normal.x * q.x - pl.normal.z * q.y) / pl.normal.y
			if is_nan(best) or (not is_nan(near_y) and absf(y - near_y) < absf(best - near_y)):
				best = y
	return best


static func _plane(p: PackedVector3Array) -> Plane:
	var n := Vector3.ZERO
	for i in range(1, p.size() - 1):
		n += (p[i] - p[0]).cross(p[i + 1] - p[0])
	n = n.normalized() if n.length_squared() > 0.0 else Vector3.UP
	return Plane(n, n.dot(p[0]))


# Puts a whole saved walk map in order (see finish). False when there was nothing to do.
static func mend(nm: NavigationMesh) -> bool:
	var cut := new(nm)
	if cut.polys.is_empty():
		return false
	var all := _box(cut.polys[0])
	for p: PackedVector3Array in cut.polys:
		all = all.merge(_box(p))
	cut._touched = [all.grow(1.0)]
	var was := [nm.get_polygon_count(), nm.get_vertices().size()]
	var fresh := NavigationMesh.new()
	cut.finish(fresh)
	var corners := 0
	for i in fresh.get_polygon_count():
		corners += fresh.get_polygon(i).size()
	for i in nm.get_polygon_count():
		corners -= nm.get_polygon(i).size()
	if corners == 0 and was == [fresh.get_polygon_count(), fresh.get_vertices().size()]:
		return false
	cut.finish(nm)
	return true


# Every corner within WELD of another becomes that one, corners on somebody's edge are added to it, then everything goes back into nm.
# A polygon thinner than NEAR falls together there (it is split where it touches itself, what has no area goes): its neighbours meet directly.
# Without this a corner sat on both sides of a sharp tip, the polygon had the same edge twice and Godot left the neighbour out (D-227).
func finish(nm: NavigationMesh) -> void:
	var v := PackedVector3Array()
	var at := {}
	var rings: Array = []
	for p: PackedVector3Array in polys:
		var ring := PackedInt32Array()
		for q in p:
			ring.append(_weld(v, at, q))
		rings.append(ring)
	var hash := {}
	var boxes: Array[Rect2] = []
	for i in rings.size():
		var b := Rect2(v[rings[i][0]].x, v[rings[i][0]].z, 0.0, 0.0)
		for k: int in rings[i]:
			b = b.expand(Vector2(v[k].x, v[k].z))
		boxes.append(b)
		if not _touched.any(func(t: Rect2) -> bool: return t.intersects(b)):
			continue
		for g in _tiles_of(b):
			hash.get_or_add(g, []).append(i)
	var out: Array = []
	for i in rings.size():
		var b := boxes[i].grow(NEAR * 2.0)
		var near := {}
		for g in _tiles_of(b):
			for k: int in hash.get(g, []):
				for q: int in rings[k]:
					if b.has_point(Vector2(v[q].x, v[q].z)):
						near[q] = true
		out.append_array(_loops(_with(rings[i], near.keys(), v)))
	nm.clear_polygons()
	nm.set_vertices(v)
	var spare := _spare(out, v)
	for i in out.size():
		if not spare.has(i):
			nm.add_polygon(out[i])


# Slivers (under 0.08 m2) that want an edge two others share already: they lie over one of those, and Godot would leave out whichever comes last.
static func _spare(rings: Array, v: PackedVector3Array) -> Dictionary:
	var users := {}
	for i in rings.size():
		var r: PackedInt32Array = rings[i]
		for k in r.size():
			var a := r[k]
			var b := r[(k + 1) % r.size()]
			users.get_or_add(Vector2i(mini(a, b), maxi(a, b)), []).append(i)
	var out := {}
	for e: Vector2i in users:
		var by: Array = users[e].filter(func(i: int) -> bool: return not out.has(i))
		while by.size() > 2:
			by.sort_custom(func(x: int, y: int) -> bool: return _area(rings[x], v) > _area(rings[y], v))
			if _area(rings[by[-1]], v) > 0.08:
				break
			out[by.pop_back()] = true
	return out


static func _area(r: PackedInt32Array, v: PackedVector3Array) -> float:
	var sum := 0.0
	for k in range(1, r.size() - 1):
		sum += Vector2(v[r[k]].x - v[r[0]].x, v[r[k]].z - v[r[0]].z).cross(Vector2(v[r[k + 1]].x - v[r[0]].x, v[r[k + 1]].z - v[r[0]].z))
	return absf(sum) * 0.5


static func _tiles_of(b: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for gx in range(floori(b.position.x / GRID), floori(b.end.x / GRID) + 1):
		for gz in range(floori(b.position.y / GRID), floori(b.end.y / GRID) + 1):
			out.append(Vector2i(gx, gz))
	return out


# The number of the corner at this place, a new one if there is none within WELD (and STEP up or down).
static func _weld(v: PackedVector3Array, at: Dictionary, q: Vector3) -> int:
	var key := Vector2i(floori(q.x / WELD), floori(q.z / WELD))
	for dx in [0, -1, 1]:
		for dz in [0, -1, 1]:
			for k: int in at.get(key + Vector2i(dx, dz), []):
				if absf(v[k].y - q.y) < STEP and Vector2(v[k].x - q.x, v[k].z - q.z).length() < WELD:
					return k
	v.append(q)
	at.get_or_add(key, []).append(v.size() - 1)
	return v.size() - 1


# The ring with every one of these corners that lies on one of its edges put in there: its own ones too, that is how thin places show.
static func _with(ring: PackedInt32Array, points: Array, v: PackedVector3Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in ring.size():
		var ia := ring[i]
		var ib := ring[(i + 1) % ring.size()]
		if ia == ib:
			continue
		out.append(ia)
		var a := v[ia]
		var b := v[ib]
		var a2 := Vector2(a.x, a.z)
		var ab := Vector2(b.x, b.z) - a2
		var l := ab.length()
		if l < WELD:
			continue
		var on: Array = []
		for k: int in points:
			if k == ia or k == ib:
				continue
			var q := v[k]
			var aq := Vector2(q.x, q.z) - a2
			var t := aq.dot(ab) / (l * l)
			if t > 0.0 and t < 1.0 and absf(aq.cross(ab)) / l < NEAR and absf(lerpf(a.y, b.y, t) - q.y) < STEP:
				on.append([t, k])
		on.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		for o: Array in on:
			out.append(o[1])
	return out


# A ring that comes back to a corner is two rings that touch there. Those with fewer than three corners have no area.
static func _loops(ring: PackedInt32Array) -> Array:
	var out: Array = []
	var open: Array[int] = []
	for k in ring:
		var was := open.find(k)
		if was >= 0:
			if open.size() - was >= 3:
				out.append(PackedInt32Array(open.slice(was)))
			open.resize(was)
		open.append(k)
	if open.size() >= 3:
		out.append(PackedInt32Array(open))
	return out
