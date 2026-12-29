# RoomFurnish - D-224: decides what stands where in the rooms of floor_plan.gd: furniture along the walls (never in front of a door, nothing
# tall before a window), tables in the free middle, loot containers, one small story. The same for the same house. Pure: numbers only.
#   things: [{id, room, at (X, Z of the back's middle), yaw (its front looks along +Z turned by it), w, d, h, y (over the floor), kind mesh / model / loot, extra ...}]
# Offline only. Numbers: data/art/house_rooms.json. Depends on: nothing.
extends RefCounted

# w, d, h of what is placed; free = away from the walls, flat = you walk over it, up = hangs at this height
const SIZE := {
	"sofa": [1.95, 0.88, 0.8], "tv": [1.3, 0.5, 1.0], "armchair": [0.85, 0.85, 1.0], "bookcase": [1.0, 0.36, 2.0], "floor_lamp": [0.4, 0.4, 1.5], "side_table": [0.5, 0.45, 0.6],
	"coffee_table": [1.15, 0.6, 0.45], "rug": [2.3, 1.6, 0.0], "picture": [0.7, 0.05, 0.6], "piano": [1.5, 0.75, 1.2], "box": [0.55, 0.55, 0.5], "table": [1.35, 0.8, 0.78],
	"bin": [0.34, 0.34, 0.45], "tub": [1.55, 0.76, 0.55], "toilet": [0.5, 0.75, 0.8], "basin": [0.7, 0.52, 0.82], "bed": [1.42, 2.05, 0.95], "nightstand": [0.5, 0.42, 0.6],
	"wardrobe": [1.05, 0.62, 2.0], "chair": [0.5, 0.52, 1.0], "washer": [0.68, 0.7, 1.05], "dryer": [0.68, 0.7, 1.05], "workbench": [1.8, 0.66, 0.9], "garage_shelf": [1.2, 0.62, 1.8],
	"mower": [0.7, 1.5, 1.0], "tyres": [0.7, 0.72, 0.6], "barrel": [0.6, 0.6, 0.9], "bike": [1.7, 0.6, 1.0], "cooler": [0.75, 0.42, 0.45], "counter": [2.4, 0.63, 0.92]}
const MESHES := ["rug", "tub", "toilet", "basin", "bed", "counter", "workbench", "washer", "dryer", "floor_lamp", "tyres", "bin"]

var plan: Dictionary
var fp: RefCounted    # floor_plan.gd
var data: Dictionary
var things: Array = []
var looks: Array = []     # per room {wall [material, colour], floor [material, colour]}
var story := {}
var rng := RandomNumberGenerator.new()

var _taken: Array = []    # per room: Array of Rect2 something stands in (or a door needs)


func _init(p: Dictionary, floor_plan: RefCounted, d: Dictionary) -> void:
	plan = p
	fp = floor_plan
	data = d
	rng.seed = int(p.seed) + 5
	var wood := rng.randi()
	for i in fp.rooms.size():
		var def: Dictionary = data.rooms[fp.rooms[i].kind]
		var fl: Array = def.floors[(wood if def.floors.size() > 1 and rng.randf() < 0.5 else rng.randi()) % def.floors.size()]
		looks.append({"wall": def.walls[rng.randi() % def.walls.size()], "floor": fl})
		_taken.append([])
	for g: Dictionary in fp.gaps:
		_keep_doors_free(g)
	if not fp.stairs.is_empty():
		_taken[fp.stairs.room].append((fp.stairs.rect as Rect2).grow(0.1))
		var foot: Rect2 = fp.stairs.rect
		_taken[fp.stairs.room].append(Rect2(foot.position.x - 0.2, foot.position.y - 1.0, foot.size.x + 0.4, 1.0))
		_taken[fp.stairs.top].append((fp.stairs.rect as Rect2).grow(0.1))
		_taken[fp.stairs.top].append(Rect2(foot.position.x - 0.2, foot.end.y, foot.size.x + 0.4, 1.2))
	for i in fp.rooms.size():
		_room(i)
	_tell_story()


func _keep_doors_free(g: Dictionary) -> void:
	if g.kind in ["window", "picture", "bath", "garage"]:
		return
	var deep := 0.95 if g.kind != "arch" else 0.8
	for r: int in [g.a, g.b]:
		if r < 0:
			continue
		var half := Vector2(float(g.w) * 0.5 + 0.06, deep) if int(g.ax) == 0 else Vector2(deep, float(g.w) * 0.5 + 0.06)
		_taken[r].append(Rect2((g.at as Vector2) - half, half * 2.0))


# The four walls of a room: [start corner, direction along it, into the room, length].
static func sides(r: Rect2) -> Array:
	return [[r.position, Vector2(1, 0), Vector2(0, 1), r.size.x], [Vector2(r.end.x, r.position.y), Vector2(0, 1), Vector2(-1, 0), r.size.y],
		[r.end, Vector2(-1, 0), Vector2(0, -1), r.size.x], [Vector2(r.position.x, r.end.y), Vector2(0, -1), Vector2(1, 0), r.size.y]]


# Openings on this side of a room: [t from, t to, bottom, top] over the room's floor.
func openings(room: int, side: Array) -> Array:
	var out: Array = []
	var y: float = fp.rooms[room].y
	for g: Dictionary in fp.gaps:
		if int(g.a) != room and int(g.b) != room:
			continue
		var along_x: bool = absf((side[1] as Vector2).x) > 0.5
		if along_x != (int(g.ax) == 0):
			continue
		var rel: Vector2 = (g.at as Vector2) - (side[0] as Vector2)
		if absf(rel.dot(side[2])) > 0.4:
			continue
		var t := rel.dot(side[1])
		out.append([t - float(g.w) * 0.5, t + float(g.w) * 0.5, float(g.y0) - y, float(g.y1) - y, g])
	return out


# Finds a place along the walls. Returns the thing or {}.
func _against(room: int, id: String, w: float, d: float, h: float, want := Callable()) -> Dictionary:
	var r: Rect2 = fp.rooms[room].rect
	var tries: Array = []
	var ss := sides(r)
	for k in 4:
		var s: Array = ss[k]
		var long: float = s[3]
		if w > long:
			continue
		var holes := openings(room, s)
		var n := maxi(1, int((long - w) / 0.25))
		for i in n + 1:
			var t := w * 0.5 + (long - w) * float(i) / n
			var fine := true
			for o: Array in holes:
				if float(o[2]) < h - 0.04 and t + w * 0.5 > float(o[0]) - 0.03 and t - w * 0.5 < float(o[1]) + 0.03:
					fine = false
					break
			if not fine:
				continue
			var at: Vector2 = (s[0] as Vector2) + (s[1] as Vector2) * t
			var area := _area(at, s[1], s[2], w, d)
			if not _free(room, area):
				continue
			var score := rng.randf()
			var corner := minf(t - w * 0.5, long - t - w * 0.5)
			if id != "bed" and id != "sofa":
				score += 0.6 if corner < 0.05 else 0.0
			if want.is_valid():
				score += float(want.call(at, s[2], t, long))
			tries.append([score, at, s[2], area])
	if tries.is_empty():
		return {}
	var best: Array = tries[0]
	for q: Array in tries:
		if q[0] > best[0]:
			best = q
	var into: Vector2 = best[2]
	return _put(room, id, best[1], atan2(into.x, into.y), w, d, h, best[3])


static func _area(at: Vector2, along: Vector2, into: Vector2, w: float, d: float) -> Rect2:
	var a := at - along * w * 0.5
	var b := at + along * w * 0.5 + into * d
	return Rect2(a.min(b), (b - a).abs())


func _free(room: int, area: Rect2) -> bool:
	for q: Rect2 in _taken[room]:
		if q.grow(-0.02).intersects(area):
			return false
	return (fp.rooms[room].rect as Rect2).grow(0.03).encloses(area)


func _put(room: int, id: String, at: Vector2, yaw: float, w: float, d: float, h: float, area: Rect2) -> Dictionary:
	var t := {"id": id, "room": room, "at": at, "yaw": yaw, "w": w, "d": d, "h": h, "y": 0.0, "kind": "mesh" if id in MESHES else "model", "area": area, "pick": rng.randi()}
	things.append(t)
	if h > 0.0:
		_taken[room].append(area)
	return t


func _room(i: int) -> void:
	var room: Dictionary = fp.rooms[i]
	var def: Dictionary = data.rooms[room.kind]
	var r: Rect2 = room.rect
	if room.kind == "kitchen":
		_kitchen(i)
	for l: Array in def.loot:
		if room.kind == "kitchen" or rng.randf() > float(l[6]):
			continue
		var up := float(l[7])
		var t := _against(i, "loot", float(l[3]), float(l[5]), float(l[4]) if up == 0.0 else 2.0)
		if not t.is_empty():
			t.merge({"kind": "loot", "name": l[0], "table": l[1], "look": l[2], "h": float(l[4]), "y": up}, true)
	var list: Array = def.furniture.duplicate()
	if def.has("more"):   # big rooms get more
		for k in int(r.get_area() / float(data.more_per_m2)):
			list.append([def.more[rng.randi() % def.more.size()], 0.8])
	for f: Array in list:
		if rng.randf() > float(f[1]):
			continue
		var id: String = f[0]
		var s: Array = SIZE[id]
		var w := float(s[0])
		var d := float(s[1])
		var h := float(s[2])
		match id:
			"counter":
				pass  # done
			"rug":
				var c := r.get_center() + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
				var turn := r.size.y > r.size.x
				var a := Rect2(c - (Vector2(d, w) if turn else Vector2(w, d)) * 0.5, Vector2(d, w) if turn else Vector2(w, d))
				if r.grow(-0.15).encloses(a):
					var yaw := PI * 0.5 if turn else 0.0
					_put(i, id, c - Vector2(sin(yaw), cos(yaw)) * d * 0.5, yaw + rng.randf_range(-0.08, 0.08), w, d, 0.0, a)
			"coffee_table", "table":
				_in_the_middle(i, id, w, d, h)
			"picture":
				var t := _against(i, id, w, d, 2.1)
				if not t.is_empty():
					_taken[i].pop_back()
					_taken[i].append((t.area as Rect2).grow_individual(0.0, 0.0, 0.0, 0.0))
					t.y = rng.randf_range(1.35, 1.5)
					t.h = h
					t.tilt = 0.0 if rng.randf() < 0.5 else rng.randf_range(-0.25, 0.25)
			"bed":
				if r.get_area() < 8.0:
					w = 1.02
				var t := _against(i, id, w + 0.06, d, h)
				if t.is_empty():
					t = _against(i, id, 0.98, d, h)
				if not t.is_empty():
					t.w -= 0.06
			"nightstand":
				var bed: Array = things.filter(func(q: Dictionary) -> bool: return int(q.room) == i and q.id == "bed")
				_against(i, id, w, d, h, func(at: Vector2, _into: Vector2, _t: float, _l: float) -> float: return -at.distance_to(bed[0].at) if not bed.is_empty() else 0.0)
			"tv":
				var sofa: Array = things.filter(func(q: Dictionary) -> bool: return int(q.room) == i and q.id == "sofa")
				_against(i, id, w, d, h, func(at: Vector2, into: Vector2, _t: float, _l: float) -> float:
					if sofa.is_empty():
						return 0.0
					var way := Vector2(sin(sofa[0].yaw), cos(sofa[0].yaw))
					return -absf((at - (sofa[0].at as Vector2)).dot(Vector2(way.y, -way.x))) + (3.0 if way.dot(into) < -0.9 else 0.0))
			"tub":
				if _against(i, id, w, d, h).is_empty():
					_against(i, id, 1.3, 0.7, h)
			_:
				_against(i, id, w, d, h)


# Counter under the window (or on the longest free wall), fridge beside it, a cabinet that can be searched.
func _kitchen(i: int) -> void:
	var ss := sides(fp.rooms[i].rect)
	var best := {}
	for s: Array in ss:
		var holes := openings(i, s)
		var cuts: Array = [Vector2(0.0, 0.0), Vector2(float(s[3]), float(s[3]))]
		var win := NAN
		for o: Array in holes:
			if float(o[2]) < 0.9:
				cuts.append(Vector2(float(o[0]) - 0.05, float(o[1]) + 0.05))
		cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		for k in cuts.size() - 1:
			var a: float = cuts[k].y
			var b: float = cuts[k + 1].x
			while b - a > 1.4 and not _free(i, _area((s[0] as Vector2) + (s[1] as Vector2) * (a + 0.35), s[1], s[2], 0.68, 0.64)):
				a += 0.1
			while b - a > 1.4 and not _free(i, _area((s[0] as Vector2) + (s[1] as Vector2) * (b - 0.35), s[1], s[2], 0.68, 0.64)):
				b -= 0.1
			if b - a < 1.4 or not _free(i, _area((s[0] as Vector2) + (s[1] as Vector2) * (a + b) * 0.5, s[1], s[2], (b - a) * 0.8, 0.64)):
				continue
			var light := 0.0
			win = NAN
			for o: Array in holes:
				var m := (float(o[0]) + float(o[1])) * 0.5
				if float(o[2]) >= 0.9 and m > a and m < b:
					light = 1.2
					win = m
			var score := minf(b - a, 4.4) + light
			if best.is_empty() or score > float(best.score):
				best = {"score": score, "s": s, "a": a, "b": b, "win": win, "holes": holes}
	if best.is_empty():
		return
	var a: float = best.a
	var b: float = best.b
	var s: Array = best.s
	var defs: Array = data.rooms.kitchen.loot
	var place := func(t0: float, l: Array) -> void:
		var w := float(l[3])
		var at: Vector2 = (s[0] as Vector2) + (s[1] as Vector2) * (t0 + w * 0.5)
		var into: Vector2 = s[2]
		var t := _put(i, "loot", at, atan2(into.x, into.y), w, float(l[5]), float(l[4]), _area(at, s[1], into, w, float(l[5])))
		t.merge({"kind": "loot", "name": l[0], "table": l[1], "look": l[2]}, true)
	var tall_ok := func(t0: float, w: float) -> bool:
		return not (best.holes as Array).any(func(o: Array) -> bool: return float(o[1]) > t0 and float(o[0]) < t0 + w)
	if b - a > 2.6 and rng.randf() < float(defs[0][6]):
		var w := float(defs[0][3])
		if tall_ok.call(b - w, w):
			place.call(b - w, defs[0])
			b -= w + 0.03
		elif tall_ok.call(a, w):
			place.call(a, defs[0])
			a += w + 0.03
	if b - a > 2.2 and rng.randf() < float(defs[1][6]):
		var w := float(defs[1][3])
		if rng.randf() < 0.5:
			place.call(a, defs[1])
			a += w + 0.01
		else:
			place.call(b - w, defs[1])
			b -= w + 0.01
	b = minf(b, a + 4.2)
	var mid := (a + b) * 0.5
	var at: Vector2 = (s[0] as Vector2) + (s[1] as Vector2) * mid
	var into: Vector2 = s[2]
	var c := _put(i, "counter", at, atan2(into.x, into.y), b - a, 0.63, 0.92, _area(at, s[1], into, b - a, 0.63))
	# the thing's own x runs along the wall the other way round or not: right = its yaw's x
	var right := Vector2(cos(c.yaw), -sin(c.yaw))
	var sign := right.dot(s[1])
	c.sink = (float(best.win) - mid) * sign if not is_nan(best.win) else rng.randf_range(-0.2, 0.2)
	var walls: Array = [Vector2(-(b - a) * 0.5, (b - a) * 0.5)]
	for o: Array in best.holes:
		if float(o[3]) < 1.35:
			continue
		var x0 := (float(o[0]) - mid) * sign
		var x1 := (float(o[1]) - mid) * sign
		var lo := minf(x0, x1) - 0.12
		var hi := maxf(x0, x1) + 0.12
		var next: Array = []
		for q: Vector2 in walls:
			if hi <= q.x or lo >= q.y:
				next.append(q)
				continue
			if lo > q.x: next.append(Vector2(q.x, lo))
			if hi < q.y: next.append(Vector2(hi, q.y))
		walls = next
	c.uppers = walls.map(func(q: Vector2) -> Array: return [q.x, q.y])


func _in_the_middle(i: int, id: String, w: float, d: float, h: float) -> void:
	var r: Rect2 = fp.rooms[i].rect
	var want := r.get_center()
	var turn := r.size.y > r.size.x
	if id == "coffee_table":
		for t: Dictionary in things:
			if int(t.room) == i and t.id == "sofa":
				want = (t.at as Vector2) + Vector2(sin(t.yaw), cos(t.yaw)) * (float(t.d) + 0.75)
				turn = absf(sin(t.yaw)) > 0.5
	for k in 24:
		var c := want + Vector2.from_angle(k * 2.4) * 0.08 * k
		var size := Vector2(d, w) if turn else Vector2(w, d)
		var a := Rect2(c - size * 0.5, size)
		if not _free(i, a.grow(0.28 if id == "coffee_table" else 0.36)):
			continue
		var yaw := (PI * 0.5 if turn else 0.0) + rng.randf_range(-0.12, 0.12)
		_put(i, id, c - Vector2(sin(yaw), cos(yaw)) * d * 0.5, yaw, w, d, h, a)
		if id == "table":
			for q: Array in [[0.0, -1.0, 0.0], [0.0, 1.0, PI], [-1.0, 0.0, PI * 0.5], [1.0, 0.0, -PI * 0.5]]:
				if rng.randf() < 0.3:
					continue
				var side := Vector2(q[0], q[1]) * Vector2(w * 0.5 + 0.12, d * 0.5 + 0.12)
				var at := c + side.rotated(-yaw)
				var cy := yaw + float(q[2]) + rng.randf_range(-0.5, 0.5)
				var fallen := rng.randf() < 0.2
				var t := {"id": "chair", "room": i, "at": at - Vector2(sin(cy), cos(cy)) * 0.26, "yaw": cy, "w": 0.48, "d": 0.5, "h": 0.95, "y": 0.0, "kind": "model",
					"area": Rect2(at - Vector2.ONE * 0.24, Vector2.ONE * 0.48), "pick": things[-1].pick, "fallen": fallen}
				if _free(i, t.area.grow(-0.1)):
					things.append(t)
		return


func _tell_story() -> void:
	if rng.randf() > float(data.story_chance):
		return
	var order: Array = data.stories.duplicate()
	var first := rng.randi() % order.size()
	for k in order.size():
		var s: Dictionary = order[(first + k) % order.size()]
		for i in fp.rooms.size():
			if not fp.rooms[i].kind in s.rooms:
				continue
			var r: Rect2 = fp.rooms[i].rect
			var size := Vector2(1.7, 1.2) if not s.has("bedroll") else Vector2(2.1, 2.1)
			for q in 30:
				var c := r.position + Vector2(rng.randf(), rng.randf()) * r.size
				var a := Rect2(c - size * 0.5, size)
				if _free(i, a):
					story = {"def": s, "room": i, "at": c, "yaw": rng.randi() % 4 * PI * 0.5}
					_taken[i].append(a)
					return
