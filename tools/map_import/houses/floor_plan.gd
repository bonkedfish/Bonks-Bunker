# FloorPlan - D-224: the rooms of a house you can walk into, laid out inside the walls house_plan.gd made: living room at the front door,
# kitchen behind it, bedrooms and bath along a hall (or beside them in small houses), one more room per wing, the garage, upstairs over
# two-storey houses. Partitions keep clear of windows; a window that is still in the way is taken out of the plan.
# Works in the house's own room space: X to the left seen from the street, Z toward the street (Vector2 = X, Z), y from the ground.
#   rooms: [{kind, rect (between the wall faces), level, y (floor), h, wing}]
#   gaps:  [{at (middle on the wall line), ax (0 = the wall runs along X, 1 = along Z), w, y0, y1 (above the ground), kind, a, b (rooms, -1 = outside), out}]
#   stairs {rect, room, up (rise in m)} or {}
# Pure. Offline only. Depends on: nothing.
extends RefCounted

const WALL := 0.15      # outer walls
const HALF := 0.055     # half a partition
const DOOR_W := 0.86
const DOOR_H := 2.05
const HALL := 1.3

var plan: Dictionary
var rng := RandomNumberGenerator.new()
var rooms: Array = []
var gaps: Array = []
var stairs := {}
var ok := false

var _main: Rect2        # inside of the main body
var _flip := false      # u runs from the end nearer the front door
var _holes: Array = []  # [wall, hole, at, ax]


func _init(p: Dictionary) -> void:
	plan = p
	rng.seed = int(p.seed) + 3
	for w: Dictionary in plan.walls:
		for h: Dictionary in w.holes:
			var q: Vector2 = (w.a as Vector2) + (w.right as Vector2) * float(h.t)
			_holes.append([w, h, Vector2(-q.x, q.y), 0 if w.side in ["f", "b"] else 1])
	ok = _lay_out()


static func flip(r: Rect2) -> Rect2:
	return Rect2(-r.end.x, r.position.y, r.size.x, r.size.y)


func _lay_out() -> bool:
	if int(plan.door.wall) < 0 or plan.walls[plan.door.wall].wing != 0 or plan.walls[plan.door.wall].side != "f":
		return false
	_main = flip(plan.wings[0].rect).grow(-WALL)
	if _main.size.x < 3.4 or _main.size.y < 3.4 or _main.get_area() < 32.0:
		return false
	var door := Vector2(-(plan.door.at as Vector2).x, (plan.door.at as Vector2).y)
	_flip = door.x > _main.get_center().x
	var td := (_main.end.x - door.x) if _flip else (door.x - _main.position.x)
	var lv: Dictionary = plan.levels[0]
	var up: bool = int(plan.wings[0].storeys) > 1 and plan.levels.size() > 1
	var split := _level(0, lv, td, up)
	if split < 0.0:
		return false
	for i in range(1, plan.wings.size()):
		_wing_room(i, lv)
	if not stairs.is_empty():
		_upstairs(plan.levels[1], split)
	_outside_gaps()
	return rooms.size() >= 3 and gaps.any(func(g: Dictionary) -> bool: return g.kind == "door" and int(g.a) == 0) and _joined()


# Can every room be walked to from the first one?
func _joined() -> bool:
	var seen := {0: true}
	var grew := true
	while grew:
		grew = false
		for g: Dictionary in gaps:
			if int(g.b) >= 0 and seen.has(g.a) != seen.has(g.b):
				seen[g.a] = true
				seen[g.b] = true
				grew = true
		if not stairs.is_empty() and seen.has(stairs.room) and not seen.has(stairs.top):
			seen[stairs.top] = true
			grew = true
	return seen.size() == rooms.size()


# u from the front door's end, v from the back wall, in metres; a rectangle of the main body. Sides that are partitions give up HALF.
func _r(u0: float, u1: float, v0: float, v1: float) -> Rect2:
	var l := _main.size.x
	var d := _main.size.y
	if u0 > 0.01: u0 += HALF
	if u1 < l - 0.01: u1 -= HALF
	if v0 > 0.01: v0 += HALF
	if v1 < d - 0.01: v1 -= HALF
	var x := _main.end.x - u1 if _flip else _main.position.x + u0
	return Rect2(x, _main.position.y + v0, u1 - u0, v1 - v0)


func _add(kind: String, r: Rect2, level: int, lv: Dictionary, wing := 0) -> int:
	rooms.append({"kind": kind, "rect": r, "level": level, "y": float(lv.y), "h": float(lv.h), "wing": wing})
	return rooms.size() - 1


# How badly a partition would cut openings: across = it stands at this u (from back to front) or at this v.
func _hits(level: int, at: float, is_u: bool, lo: float, hi: float) -> int:
	var n := 0
	for q: Array in _holes:
		var h: Dictionary = q[1]
		if int(q[0].wing) != 0 or int(h.level) != level:
			continue
		var p: Vector2 = q[2]
		var u := _main.end.x - p.x if _flip else p.x - _main.position.x
		var v := p.y - _main.position.y
		if is_u and int(q[3]) == 0 and absf(u - at) < float(h.w) * 0.5 + 0.12 and v > lo - 0.5 and v < hi + 0.5:
			n += 100 if h.kind in ["door", "back_door", "patio"] else 1
		elif not is_u and int(q[3]) == 1 and absf(v - at) < float(h.w) * 0.5 + 0.12 and u > lo - 0.5 and u < hi + 0.5:
			n += 1
	return n


# The place nearest to `want` within lo..hi where a partition cuts no opening (or the fewest).
func _snap(level: int, want: float, lo: float, hi: float, is_u: bool, from: float, to: float) -> float:
	var best := clampf(want, lo, hi)
	var least := 1000.0
	for k in 41:
		var x := want + (0.1 * ((k + 1) / 2)) * (1.0 if k % 2 == 0 else -1.0)
		if x < lo or x > hi:
			continue
		var score := _hits(level, x, is_u, from, to) * 3.0 + absf(x - want)
		if score < least:
			least = score
			best = x
	return best


# One storey of the main body. Returns where living side and bedroom side part (u), -1 = no plan fits.
func _level(level: int, lv: Dictionary, td: float, with_stairs := false) -> float:
	var l := _main.size.x
	var d := _main.size.y
	var first := "living" if level == 0 else "den"
	var second := "kitchen" if level == 0 else "bedroom"
	if l >= 9.4 and d >= 6.2:
		var wl := _snap(level, clampf(l * 0.44, maxf(td + 0.8, 3.7), l - 4.6), maxf(td + 0.6, 3.4), l - 4.2, true, 0.0, d)
		var bd := _snap(level, (d - HALL) * 0.5, 2.5, d - HALL - 2.5, false, wl, l)
		var kd := _snap(level, minf(d * 0.42, bd) if not with_stairs else 2.5, 2.4, maxf(bd, 2.45), false, 0.0, wl)
		var a := _add(first, _r(0.0, wl, kd, d), level, lv)
		var k := _add(second, _r(0.0, wl, 0.0, kd), level, lv)
		_connect(a, k, 1.5 if level == 0 else DOOR_W, "arch" if level == 0 else "inner")
		var hall := _add("hall", _r(wl, l, bd, bd + HALL), level, lv)
		_connect(a, hall, 0.96, "arch")
		var front := maxi(1, floori((l - wl) / 3.1))
		_row(level, lv, hall, wl, l, bd + HALL, d, front, "bedroom")
		var bath := _snap(level, wl + 2.0, wl + 1.7, wl + 2.9, true, 0.0, bd)
		var b := _add("bath", _r(wl, bath, 0.0, bd), level, lv)
		_connect(hall, b, DOOR_W, "inner")
		_row(level, lv, hall, bath, l, 0.0, bd, maxi(1, floori((l - bath) / 3.1)), "bedroom")
		if with_stairs:
			_stairs(lv, a, kd, td, d)
		return wl
	if l >= 6.0 and d >= 6.2:
		var wl := _snap(level, clampf(l * 0.56, maxf(td + 0.7, 3.1), l - 2.7), maxf(minf(td + 0.6, l - 2.6), 3.0), l - 2.5, true, 0.0, d)
		var kd := _snap(level, d * 0.42 if not with_stairs else 2.5, 2.5, d - 3.0, false, 0.0, wl)
		var a := _add(first, _r(0.0, wl, kd, d), level, lv)
		var k := _add(second, _r(0.0, wl, 0.0, kd), level, lv)
		_connect(a, k, 1.4 if level == 0 else DOOR_W, "arch" if level == 0 else "inner")
		if d >= 8.0:
			var b0 := _snap(level, kd - 0.5, 2.5, minf(kd + 0.4, d - 4.6), false, wl, l)
			var b1 := _snap(level, b0 + 1.9, b0 + 1.7, minf(b0 + 2.6, d - 2.6), false, wl, l)
			var f := _add("bedroom", _r(wl, l, b1, d), level, lv)
			var b := _add("bath", _r(wl, l, b0, b1), level, lv)
			var r := _add("bedroom", _r(wl, l, 0.0, b0), level, lv)
			_connect(a, f, DOOR_W, "inner")
			if not _connect(a, b, 0.76, "inner"):
				_connect(k, b, 0.76, "inner")
			_connect(k, r, DOOR_W, "inner")
		else:
			var b1 := _snap(level, 2.2, 1.8, minf(kd, 2.8), false, wl, l)
			var f := _add("bedroom", _r(wl, l, b1, d), level, lv)
			var b := _add("bath", _r(wl, l, 0.0, b1), level, lv)
			_connect(a, f, DOOR_W, "inner")
			_connect(k, b, 0.76, "inner")
		if with_stairs:
			_stairs(lv, a, kd, td, d)
		return wl
	if level > 0:
		return -1.0
	if l >= d:  # one row of rooms side by side
		var a1 := _snap(level, clampf(l * 0.36, td + 0.7, l - 5.0), maxf(td + 0.6, 2.9), maxf(l - 4.8, 3.0), true, 0.0, d)
		var k1 := _snap(level, a1 + (l - a1) * 0.42, a1 + 2.2, l - 2.4, true, 0.0, d)
		if l - a1 < 4.6:
			return -1.0
		var a := _add("living", _r(0.0, a1, 0.0, d), level, lv)
		var k := _add("kitchen", _r(a1, k1, 0.0, d), level, lv)
		_connect(a, k, 1.2, "arch")
		if l - k1 > 5.0 and d > 3.6:  # bath in the corner, a passage beside it
			var b1 := _snap(level, k1 + 1.9, k1 + 1.7, k1 + 2.6, true, 0.0, d)
			var b := _add("bath", _r(k1, b1, 0.0, d - 1.15), level, lv)
			var h := _add("hall", _r(k1, b1, d - 1.15, d), level, lv)
			var r := _add("bedroom", _r(b1, l, 0.0, d), level, lv)
			_connect(k, h, 0.9, "arch")
			_connect(h, b, 0.76, "inner")
			_connect(h, r, DOOR_W, "inner")
		else:
			var r := _add("bedroom", _r(k1, l, 0.0, d), level, lv)
			_connect(k, r, DOOR_W, "inner")
		return a1
	var lz := _snap(level, d * 0.6, 4.6, d - 3.2, false, 0.0, l)
	if d < 7.6 or l < 3.4:
		return -1.0
	var a := _add("living", _r(0.0, l, lz, d), level, lv)
	var kz := _snap(level, lz * 0.5, 2.3, lz - 2.2, false, 0.0, l)
	var k := _add("kitchen", _r(0.0, l, kz, lz), level, lv)
	_connect(a, k, 1.3, "arch")
	if l > 4.6:
		var b := _add("bath", _r(0.0, 1.95, 0.0, kz), level, lv)
		var r := _add("bedroom", _r(1.95, l, 0.0, kz), level, lv)
		_connect(k, b, 0.76, "inner")
		_connect(k, r, DOOR_W, "inner")
	else:
		var r := _add("bedroom", _r(0.0, l, 0.0, kz), level, lv)
		_connect(k, r, DOOR_W, "inner")
	return l


# n rooms side by side between u0 and u1, each with a door to `from`.
func _row(level: int, lv: Dictionary, from: int, u0: float, u1: float, v0: float, v1: float, n: int, kind: String) -> void:
	var at := u0
	for i in n:
		var next := u1 if i == n - 1 else _snap(level, u0 + (u1 - u0) * (i + 1) / n, at + 2.5, u1 - 2.5 * (n - 1 - i), true, v0, v1)
		var r := _add(kind, _r(at, next, v0, v1), level, lv)
		_connect(from, r, DOOR_W, "inner")
		at = next


# A doorway between two rooms that lie side by side. false = they do not touch enough.
func _connect(a: int, b: int, w: float, kind: String) -> bool:
	var p: Rect2 = rooms[a].rect
	var q: Rect2 = rooms[b].rect
	var ax := -1
	var line := 0.0
	var lo := 0.0
	var hi := 0.0
	for k: Array in [[1, p.end.x, q.position.x], [1, q.end.x, p.position.x], [0, p.end.y, q.position.y], [0, q.end.y, p.position.y]]:
		if absf(float(k[2]) - float(k[1])) > 0.5:
			continue
		var l := maxf(p.position.y, q.position.y) if k[0] == 1 else maxf(p.position.x, q.position.x)
		var h := minf(p.end.y, q.end.y) if k[0] == 1 else minf(p.end.x, q.end.x)
		if h - l > w + 0.16:
			ax = k[0]
			line = (float(k[1]) + float(k[2])) * 0.5
			lo = l + w * 0.5 + 0.08
			hi = h - w * 0.5 - 0.08
	if ax < 0:
		return false
	var t := (lo + hi) * 0.5
	if kind == "inner":
		t = lo + 0.06 if rng.randf() < 0.5 else hi - 0.06
		t = clampf(t, lo, hi)
	var at := Vector2(line, t) if ax == 1 else Vector2(t, line)
	gaps.append({"at": at, "ax": ax, "w": w, "y0": float(rooms[a].y), "y1": float(rooms[a].y) + (DOOR_H if kind == "inner" else 2.15), "kind": kind, "a": a, "b": b, "out": Vector2.ZERO, "level": int(rooms[a].level)})
	return true


func _wing_room(i: int, lv: Dictionary) -> void:
	var w: Dictionary = plan.wings[i]
	if w.role == "porch":
		return
	var r := flip(w.rect).grow(-WALL)
	if minf(r.size.x, r.size.y) < 1.35:
		return
	var kind := "bedroom"
	if w.role == "garage":
		kind = "garage"
	elif r.get_area() < 9.0:
		kind = "storage"
	elif w.role in ["back", "side"] and rng.randf() < 0.6:
		kind = "family"
	var floor_y := 0.06 if kind == "garage" else float(lv.y)
	var high := minf(float(lv.h) + float(lv.y) - floor_y, float(w.eave) - 0.1 - floor_y)
	if high < 2.05:
		return
	var room := _add(kind, r, 0, {"y": floor_y, "h": high}, i)
	var order: Array = range(room)
	var liking := {"kitchen": 0, "hall": 1, "living": 2, "family": 3, "bedroom": 4, "storage": 5, "bath": 9, "garage": 9, "den": 9}
	order.sort_custom(func(a: int, b: int) -> bool: return int(liking[rooms[a].kind]) < int(liking[rooms[b].kind]))
	var n := gaps.size()
	for a: int in order:
		if rooms[a].kind != "bath" and int(rooms[a].level) == 0 and _connect(a, room, DOOR_W if kind != "family" else 1.3, "inner" if kind != "family" else "arch"):
			break
	if gaps.size() == n:
		rooms.remove_at(room)
	elif kind == "garage":
		gaps[-1].y0 = float(lv.y)
		gaps[-1].y1 = float(lv.y) + minf(DOOR_H, high + 0.06 - float(lv.y) - 0.08)
		gaps[-1]["step"] = true   # the garage floor is lower than the house's: two steps inside it


# A straight flight along the outer side wall of the living room, up toward the front.
func _stairs(lv: Dictionary, living: int, kd: float, td: float, d: float) -> void:
	var run := 3.35
	if td < 2.0 or d - 0.8 - run < kd + 0.95:   # room to stand at its foot
		return
	stairs = {"rect": _r(0.0, 1.0 + HALF, d - 0.8 - run, d - 0.8), "room": living, "y0": float(lv.y), "y1": float(plan.levels[1].y), "v1": d - 0.8}
	if _flip:
		stairs.side = 1.0
	else:
		stairs.side = -1.0


func _upstairs(lv: Dictionary, _split: float) -> void:
	var n := rooms.size()
	if _level(1, lv, 1.6) < 0.0:
		stairs = {}
		return
	stairs.top = n


# Windows and outside doors belong to the room behind them; those that fall between two rooms go.
func _outside_gaps() -> void:
	for q: Array in _holes:
		var w: Dictionary = q[0]
		var h: Dictionary = q[1]
		var p: Vector2 = q[2]
		if h.kind == "basement":
			continue
		var found := -1
		for i in rooms.size():
			var r: Rect2 = rooms[i].rect
			if int(rooms[i].level) != maxi(int(h.level), 0) or int(rooms[i].wing) != int(w.wing):
				continue
			var on: bool
			if q[3] == 0:
				on = minf(absf(p.y - r.position.y), absf(p.y - r.end.y)) < 0.3 and p.x - float(h.w) * 0.5 > r.position.x - 0.01 and p.x + float(h.w) * 0.5 < r.end.x + 0.01
			else:
				on = minf(absf(p.x - r.position.x), absf(p.x - r.end.x)) < 0.3 and p.y - float(h.w) * 0.5 > r.position.y - 0.01 and p.y + float(h.w) * 0.5 < r.end.y + 0.01
			if on and float(h.y) + float(h.h) * 0.5 < float(rooms[i].y) + float(rooms[i].h) + 0.02:
				found = i
				break
		if found < 0:
			var bad: bool = rooms.any(func(r: Dictionary) -> bool: return int(r.wing) == int(w.wing) and int(r.level) == maxi(int(h.level), 0))
			if bad and not h.kind in ["door", "garage"]:
				(w.holes as Array).erase(h)
				if h.kind in ["back_door", "patio"]:
					plan.back.wall = -1
			else:
				h.blind = true   # nothing to see behind it: drawn closed
			continue
		gaps.append({"at": p, "ax": q[3], "w": float(h.w), "y0": float(h.y) - float(h.h) * 0.5, "y1": float(h.y) + float(h.h) * 0.5, "kind": h.kind, "a": found, "b": -1,
			"out": Vector2(-(w.out as Vector2).x, (w.out as Vector2).y), "level": maxi(int(h.level), 0), "hole": h, "shut": false})
