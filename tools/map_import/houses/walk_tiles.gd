# WalkTiles - D-224: where one can walk in an open house: rectangles over the floors of its rooms that keep clear of walls and furniture, doorways,
# stairs, the steps into the garage. floors() is what goes into the walk map (open_house.gd); cut_off() says which rooms they do not lead to,
# so that house_rooms.gd can move furniture out of the way. Pure, room space (floor_plan.gd). Offline only. Depends on: floor_plan.gd.
extends RefCounted

const FloorPlan := preload("res://tools/map_import/houses/floor_plan.gd")
const APART := 0.3
const BODY := 0.3    # a zombie keeps this far from walls and furniture in here


# Walkable pieces of all rooms, doorways and stairs, in room space.
static func floors(fp: FloorPlan, things: Array) -> Array:
	var out: Array = []
	var levels := {}
	for i in fp.rooms.size():
		var l := "%d %.2f" % [fp.rooms[i].level, fp.rooms[i].y]
		levels.get_or_add(l, []).append(i)
	for key: String in levels:
		var y := float(fp.rooms[levels[key][0]].y)
		var level := int(fp.rooms[levels[key][0]].level)
		var free: Array[Rect2] = []
		var shut: Array[Rect2] = []
		for i: int in levels[key]:
			free.append((fp.rooms[i].rect as Rect2).grow(-BODY))
			for t: Dictionary in things:
				if int(t.room) == i and float(t.h) > 0.3 and float(t.y) < 0.5 and t.id != "picture" and t.id != "chair":
					shut.append((t.area as Rect2).grow(BODY - 0.04))
		var doors: Array[Rect2] = []
		var firm: Array[Rect2] = []   # their edges must be edges of tiles: slopes begin and end there
		for g: Dictionary in fp.gaps:
			if g.get("step", false) and int(g.level) == level:   # steps down into the garage: a slope between the two floors
				var n := Vector2(0, 1) if int(g.ax) == 0 else Vector2(1, 0)
				var s := signf(((fp.rooms[g.b].rect as Rect2).get_center() - (g.at as Vector2)).dot(n))
				var x := Vector2(n.y, n.x) * 0.2
				if absf(float(g.y0) - y) < 0.05:
					doors.append(Rect2((g.at as Vector2) - x - n * s * (BODY + 0.32), Vector2.ZERO).expand((g.at as Vector2) + x + n * s * 0.35))
					firm.append(Rect2((g.at as Vector2) - x + n * s * 0.35, Vector2.ZERO).expand((g.at as Vector2) + x + n * s * 0.35))
				else:
					shut.append(Rect2((g.at as Vector2) - x, Vector2.ZERO).expand((g.at as Vector2) + x + n * s * 1.0))
					firm.append(Rect2((g.at as Vector2) - x + n * s * 1.0, Vector2.ZERO).expand((g.at as Vector2) + x + n * s * 1.0))
				continue
			if g.kind in ["window", "picture", "bath", "garage"] or absf(float(g.y0) - y) > 0.05 or int(g.level) != level or g.get("shut", false):
				continue
			var half := Vector2(0.2, BODY + 0.32) if int(g.ax) == 0 else Vector2(BODY + 0.32, 0.2)
			var q := Rect2((g.at as Vector2) - half, half * 2.0)
			if int(g.b) < 0:   # outside doors end on the wall line, where the porch piece begins
				var o: Vector2 = g.out
				firm.append(Rect2((g.at as Vector2) - Vector2(half.x if absf(o.y) > 0.5 else 0.0, half.y if absf(o.x) > 0.5 else 0.0), Vector2.ZERO).expand(
					(g.at as Vector2) + Vector2(half.x if absf(o.y) > 0.5 else 0.0, half.y if absf(o.x) > 0.5 else 0.0)))
				if o.y > 0.5: q = Rect2(q.position, Vector2(q.size.x, (g.at as Vector2).y - q.position.y))
				elif o.y < -0.5: q = Rect2(q.position.x, (g.at as Vector2).y, q.size.x, q.end.y - (g.at as Vector2).y)
				elif o.x > 0.5: q = Rect2(q.position, Vector2((g.at as Vector2).x - q.position.x, q.size.y))
				else: q = Rect2((g.at as Vector2).x, q.position.y, q.end.x - (g.at as Vector2).x, q.size.y)
			doors.append(q)
		if not fp.stairs.is_empty() and level < 2 and absf(y - float(fp.stairs.y0 if level == 0 else fp.stairs.y1)) < 0.05:
			var r: Rect2 = fp.stairs.rect
			if level == 0:
				shut.append(Rect2(r.position.x - BODY, r.position.y, r.size.x + BODY * 2.0, r.size.y + BODY))
				doors.append(Rect2(r.position.x + 0.25, r.position.y - 0.6, r.size.x - 0.5, 0.6))
				firm.append(Rect2(r.position.x + 0.25, r.position.y, r.size.x - 0.5, 0.0))
				var x0 := r.position.x + 0.25
				var x1 := r.end.x - 0.25
				out.append(PackedVector3Array([Vector3(x0, fp.stairs.y0, r.position.y), Vector3(x1, fp.stairs.y0, r.position.y), Vector3(x1, fp.stairs.y1, r.end.y), Vector3(x0, fp.stairs.y1, r.end.y)]))
			else:
				shut.append(Rect2(r.position.x - BODY, r.position.y - BODY, r.size.x + BODY * 2.0, r.size.y + BODY))
				doors.append(Rect2(r.position.x + 0.25, r.end.y, r.size.x - 0.5, 0.45))
				firm.append(Rect2(r.position.x + 0.25, r.end.y, r.size.x - 0.5, 0.0))
		for q: Rect2 in _tiles(free, shut, doors, firm):
			out.append(PackedVector3Array([Vector3(q.position.x, y, q.position.y), Vector3(q.end.x, y, q.position.y), Vector3(q.end.x, y, q.end.y), Vector3(q.position.x, y, q.end.y)]))
	for g: Dictionary in fp.gaps:   # down into the garage
		if g.get("step", false):
			out.append_array(_down(fp, g))
	return out


# The floor behind a doorway with steps: from the house's floor down to the garage's.
static func _down(fp: FloorPlan, g: Dictionary) -> Array:
	var n := Vector2(0, 1) if int(g.ax) == 0 else Vector2(1, 0)
	var s := signf(((fp.rooms[g.b].rect as Rect2).get_center() - (g.at as Vector2)).dot(n))
	var x := Vector2(n.y, n.x)
	var hi := float(g.y0)
	var lo := float(fp.rooms[g.b].y)
	var p := func(t: float, z: float, y: float) -> Vector3:
		var q: Vector2 = (g.at as Vector2) + x * t + n * s * z
		return Vector3(q.x, y, q.y)
	return [PackedVector3Array([p.call(-0.2, 0.35, hi), p.call(0.2, 0.35, hi), p.call(0.2, 1.0, lo), p.call(-0.2, 1.0, lo)])]


# Rectangles covering what is in free or doors and not in shut (doors win), as few as a greedy sweep gives.
static func _tiles(free: Array[Rect2], shut: Array[Rect2], doors: Array[Rect2], firm: Array[Rect2]) -> Array[Rect2]:
	var across_x := doors.filter(func(r: Rect2) -> bool: return r.size.x < r.size.y)   # what a doorway is wide counts most
	var across_z := doors.filter(func(r: Rect2) -> bool: return r.size.x >= r.size.y)
	var xs := _lines([firm, across_x, free, across_z, shut], true)
	var zs := _lines([firm, across_z, free, across_x, shut], false)
	var wider := doors.map(func(r: Rect2) -> Rect2: return r.grow_individual(0.14, 0.0, 0.14, 0.0) if r.size.x < r.size.y else r.grow_individual(0.0, 0.14, 0.0, 0.14))
	var on := {}
	for i in xs.size() - 1:
		for k in zs.size() - 1:
			var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[k] + zs[k + 1]) * 0.5)
			if wider.any(func(r: Rect2) -> bool: return r.has_point(c)) or (free.any(func(r: Rect2) -> bool: return r.has_point(c)) and not shut.any(func(r: Rect2) -> bool: return r.has_point(c))):
				on[Vector2i(i, k)] = true
	var out: Array[Rect2] = []
	for k in zs.size() - 1:
		for i in xs.size() - 1:
			if not on.has(Vector2i(i, k)):
				continue
			var i1 := i
			while on.has(Vector2i(i1 + 1, k)):
				i1 += 1
			var k1 := k
			while range(i, i1 + 1).all(func(q: int) -> bool: return on.has(Vector2i(q, k1 + 1))):
				k1 += 1
			for a in range(i, i1 + 1):
				for b in range(k, k1 + 1):
					on.erase(Vector2i(a, b))
			out.append(Rect2(xs[i], zs[k], xs[i1 + 1] - xs[i], zs[k1 + 1] - zs[k]))
	return out


# Grid lines through all these rectangles, the first lists first. None closer than APART: Godot takes corners less than one
# cell of the walk map (25 cm) apart for the same, and an edge between two such corners joins nothing.
static func _lines(lists: Array, x: bool) -> Array[float]:
	var out: Array[float] = []
	for list: Array in lists:
		for r: Rect2 in list:
			for v: float in ([r.position.x, r.end.x] if x else [r.position.y, r.end.y]):
				if not out.any(func(q: float) -> bool: return absf(q - v) < APART):
					out.append(v)
	out.sort()
	return out


# Rooms (numbers) that cannot be walked to from the front door's room.
static func cut_off(fp: FloorPlan, things: Array) -> Array[int]:
	var polys := floors(fp, things)
	var mids: Array = polys.map(func(p: PackedVector3Array) -> Vector3: return (p[0] + p[1] + p[2] + p[3]) * 0.25)
	var room_of: Array[int] = []
	for m: Vector3 in mids:
		var r := -1
		for i in fp.rooms.size():
			if absf(float(fp.rooms[i].y) - m.y) < 0.1 and (fp.rooms[i].rect as Rect2).has_point(Vector2(m.x, m.z)):
				r = i
		room_of.append(r)
	var seen := {}
	var next: Array[int] = []
	for i in polys.size():   # the doorstep
		for g: Dictionary in fp.gaps:
			if int(g.b) < 0 and g.kind in ["door", "back_door", "patio"] and not g.shut and _box(polys[i]).grow(0.02).has_point(g.at):
				seen[i] = true
				next.append(i)
	while not next.is_empty():
		var i: int = next.pop_back()
		for k in polys.size():
			if not seen.has(k) and _touch(polys[i], polys[k]):
				seen[k] = true
				next.append(k)
	var got := PackedFloat32Array()
	var all := PackedFloat32Array()
	got.resize(fp.rooms.size())
	all.resize(fp.rooms.size())
	for i in polys.size():
		if room_of[i] >= 0:
			var a := _box(polys[i]).get_area()
			all[room_of[i]] += a
			got[room_of[i]] += a if seen.has(i) else 0.0
	var out: Array[int] = []
	for i in fp.rooms.size():
		if all[i] < 0.3 or got[i] < all[i] * 0.6:
			out.append(i)
	return out


static func _box(p: PackedVector3Array) -> Rect2:
	var r := Rect2(p[0].x, p[0].z, 0.0, 0.0)
	for q in p:
		r = r.expand(Vector2(q.x, q.z))
	return r


# Do two pieces share at least a door's width of edge at the same height?
static func _touch(p: PackedVector3Array, q: PackedVector3Array) -> bool:
	if not _box(p).grow(0.02).intersects(_box(q)):
		return false
	for i in 4:
		var a := p[i]
		var b := p[(i + 1) % 4]
		var l := a.distance_to(b)
		if l < 0.26:
			continue
		var d := (b - a) / l
		for k in 4:
			var c := q[k] - a
			var e := q[(k + 1) % 4] - a
			if (c - d * c.dot(d)).length() > 0.03 or (e - d * e.dot(d)).length() > 0.03:
				continue
			if minf(maxf(c.dot(d), e.dot(d)), l) - maxf(minf(c.dot(d), e.dot(d)), 0.0) > 0.26:
				return true
	return false
