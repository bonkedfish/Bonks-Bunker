# BridgeDecks - D-221: roads tagged as bridges get a deck. The elevation data has the bridges taken out, so draped roads
# dived 2-7 m down (up to 59 % steep) and up again: 2nd Avenue over I-80, the railway viaducts, the canal bridges.
# find() lays a taut line over the natural ground along such a way; where the ground falls more than `min_gap_m` below it
# there is a deck, in the same 4 m steps that build_cells.gd cuts its strips in. The rest of the way stays on the ground.
# Where another road lies beside or joins at the deck's own height (the two halves of 2nd Avenue, junctions) that side stays flat and open.
# D-227: the overpasses of viaduct_plan.gd bring their own height and pieces; foot bridges have decks too. What a bridge is built of: bridge_kit.gd.
# Tuning: data/art/streets.json "bridges". Offline only. Depends on: build_cells.gd (ROAD_STEP), viaduct_plan.gd, the ways of road_net.gd.
extends RefCounted

const ViaductPlan := preload("res://tools/map_import/viaduct_plan.gd")

var all: Array = []        # [{way, at: PackedVector2Array, y: PackedFloat32Array (road bed), tilt: PackedFloat32Array, half, out, v (viaduct or null)}] one per deck
var by_way := {}           # way id -> [decks]
var t: Dictionary
var _natural: Callable
var _low: Array = []       # _low_crossings() of the way in hand
var _others: Array = []    # [way id, a, b, half] of every carriageway piece near a deck
var _plan: RefCounted      # ViaductPlan, null = none


# foot: the foot and cycle ways that are bridges, same form as ways.
func _init(ways: Array, natural: Callable, tuning: Dictionary, step_m: float, walk_kinds: Array, walk_m: float, plan: RefCounted = null, foot: Array = []) -> void:
	t = tuning
	_natural = natural
	_plan = plan
	for twice in 2:  # the second time every deck is as long as the one beside it
		var first := all
		all = []
		by_way = {}
		for w: Dictionary in ways + foot:
			if _plan and _plan.by_way.has(w.id):
				_planned(w, step_m)
			if w.bridge and all.all(func(d: Dictionary) -> bool: return d.way.id != w.id):
				_low = _low_crossings(w, ways)
				_find(w, step_m, float(w.half) + (walk_m if w.kind in walk_kinds else (0.12 if w.get("foot", false) else float(t.edge_m))), first)
	_level_twins()
	_join_ends()
	for d: Dictionary in all:  # the roads the deck's own ends run into are no side streets either
		for w: Dictionary in ways:
			for x: Array in [[w.pts[0], w.pts[1]], [w.pts[-1], w.pts[-2]]]:
				var way := (x[1] - x[0] as Vector2).normalized()
				if (d.at[0].distance_to(x[0]) < 0.4 and way.dot((d.at[0] - d.at[1]).normalized()) > 0.8) \
						or (d.at[-1].distance_to(x[0]) < 0.4 and way.dot((d.at[-1] - d.at[-2]).normalized()) > 0.8):
					d.get_or_add("goes_on", {})[w.id] = true
	for w: Dictionary in ways:
		for i in w.pts.size() - 1:
			var box := Rect2(w.pts[i], Vector2.ZERO).expand(w.pts[i + 1]).grow(20.0)
			if all.any(func(k: Dictionary) -> bool: return box.intersects(Rect2(k.at[0], Vector2.ZERO).expand(k.at[-1]).grow(20.0))):
				_others.append([w.id, w.pts[i], w.pts[i + 1], float(w.half)])


# D-227 the pieces of a way that belong to a designed overpass.
func _planned(w: Dictionary, step_m: float) -> void:
	var at := _joints(w.pts, step_m)
	var s := PackedFloat32Array([0.0])
	for i in range(1, at.size()):
		s.append(s[-1] + at[i].distance_to(at[i - 1]))
	for e: Array in _plan.decks_of(w.id, at):
		var v: Dictionary = e[2]
		var d := {"way": w, "at": at.slice(e[0], e[1] + 1), "s0": s[e[0]], "s1": s[e[1]], "y": PackedFloat32Array(), "tilt": PackedFloat32Array(), "half": w.half,
			"out": float(w.half) + float(v.walk_m), "v": v, "along": PackedFloat32Array()}
		for p: Vector2 in d.at:
			var on: Array = ViaductPlan.along(v, p)
			d.along.append(on[0])
			d.y.append(ViaductPlan.top(v, on[0]))
			d.tilt.append(0.0)
		all.append(d)
		by_way.get_or_add(w.id, []).append(d)


# Decks of two ways that go on into each other: "before" / "after" = the next joint over there. No end wall, ramp or lap of the road there.
func _join_ends() -> void:
	for d: Dictionary in all:
		for e: Dictionary in all:
			if e == d:
				continue
			for x: int in [0, -1]:
				if d.at[0].distance_to(e.at[x]) < 0.3 and absf(d.y[0] - e.y[x]) < 0.3:
					d["before"] = e.at[1] if x == 0 else e.at[-2]
					d.get_or_add("goes_on", {})[e.way.id] = true
				if d.at[-1].distance_to(e.at[x]) < 0.3 and absf(d.y[-1] - e.y[x]) < 0.3:
					d["after"] = e.at[1] if x == 0 else e.at[-2]
					d.get_or_add("goes_on", {})[e.way.id] = true


# Road to underside at joint i.
func depth(d: Dictionary, i := 0) -> float:
	if d.get("v") != null:
		return ViaductPlan.depth(d.v, d.along[i])
	return float(t.foot_m if d.way.get("foot", false) else t.slab_m)


# Does step i of the deck stand on a filled ramp (walls down to the ground) instead of girders?
func filled(d: Dictionary, i: int) -> bool:
	if d.get("v") == null:
		return false
	return not ViaductPlan.inside(d.v.open, (d.along[i] + d.along[i + 1]) * 0.5)


# [point, reach] where another carriageway that is no bridge runs across way w.
func _low_crossings(w: Dictionary, ways: Array) -> Array:
	var out := []
	for o: Dictionary in ways:
		if o.bridge or o.id == w.id:
			continue
		for i in w.pts.size() - 1:
			for j in o.pts.size() - 1:
				var x: Variant = Geometry2D.segment_intersects_segment(w.pts[i], w.pts[i + 1], o.pts[j], o.pts[j + 1])
				if x != null and minf(x.distance_to(w.pts[0]), x.distance_to(w.pts[-1])) > 1.0:
					out.append([x, float(o.half) + 2.5])
	return out


# The road bed on the ground is ready: each end of a deck takes over its height and tilt, fading out over 12 m. grade = RoadGrade.
func fit_ends(grade: RefCounted) -> void:
	for d: Dictionary in all:
		var at: PackedVector2Array = d.at
		var n := at.size() - 1
		for e: int in [0, n]:
			if d.has("before" if e == 0 else "after"):
				continue
			if d.way.get("foot", false):  # as high as the path that arrives there
				var off: float = grade.height(at[e].x, at[e].y, _natural.call(at[e].x, at[e].y)) - float(d.y[e])
				for i in at.size():
					d.y[i] += off * (1.0 - smoothstep(0.0, minf(12.0, at[0].distance_to(at[n]) * 0.5), at[i].distance_to(at[e])))
				continue
			var on_way := (at[1] - at[0]).normalized()
			if e == n:
				on_way = (at[n] - at[n - 1]).normalized()
			var side := on_way.orthogonal() * float(d.half) * 0.9
			var p := at[e] + on_way * (0.3 if e == n else -0.3)
			var a: Vector2 = grade._road(p.x - side.x, p.y - side.y)
			var m: Vector2 = grade._road(p.x, p.y)
			var b: Vector2 = grade._road(p.x + side.x, p.y + side.y)
			if minf(a.y, minf(m.y, b.y)) < 0.9 or absf((a.x + b.x) * 0.5 - float(d.y[e])) > 0.6:
				continue
			var up: float = (a.x + b.x) * 0.5 - float(d.y[e])
			var turn: float = (b.x - a.x) / (1.8 * float(d.half)) - float(d.tilt[e])
			for i in at.size():
				var w := 1.0 - smoothstep(0.0, minf(12.0, at[0].distance_to(at[n]) * 0.5), at[i].distance_to(at[e]))
				d.y[i] += up * w
				d.tilt[i] += turn * w
	grade.forget()


# Is there a deck of another way beside the point p of way w, touching it and running the same way?
func _beside(w: Dictionary, p: Vector2, decks: Array) -> bool:
	for e: Dictionary in decks:
		if e.way.id == w.id or absf((w.pts[-1] - w.pts[0]).normalized().dot((e.at[-1] - e.at[0]).normalized())) < 0.95:
			continue
		var r := height(e, p)
		if r[2] <= 0.0 and r[1] < float(w.half) + float(e.half) + 1.5:
			return true
	return false


# Two decks side by side whose roads touch (the two halves of 2nd Avenue) get one height and no tilt between their ends.
func _level_twins() -> void:
	var next := []
	for d: Dictionary in all:
		var y: PackedFloat32Array = d.y.duplicate()
		var tilt: PackedFloat32Array = d.tilt.duplicate()
		for e: Dictionary in all:
			if e.way == d.way or absf((d.at[-1] - d.at[0]).normalized().dot((e.at[-1] - e.at[0]).normalized())) < 0.95:
				continue
			for i in range(1, d.at.size() - 1):
				var r := height(e, d.at[i])
				if r[2] > 0.0 or r[1] > float(d.half) + float(e.half) + 1.5:
					continue
				var from_end := minf(d.at[i].distance_to(d.at[0]), d.at[i].distance_to(d.at[-1]))
				from_end = minf(from_end, minf(d.at[i].distance_to(e.at[0]), d.at[i].distance_to(e.at[-1])))
				var w := smoothstep(0.0, 16.0, from_end)
				y[i] = lerpf(d.y[i], (d.y[i] + r[3]) * 0.5, w)
				tilt[i] = lerpf(d.tilt[i], 0.0, w)
		next.append([y, tilt])
	for k in all.size():
		all[k].y = next[k][0]
		all[k].tilt = next[k][1]


# Offset from the middle at which another road at the deck's own height begins on the side sd of p; INF = none there.
func _joined(d: Dictionary, p: Vector2, sd: Vector2) -> float:
	var o := float(d.half)
	while o < float(d.out) + 0.4:
		var q := p + sd * o
		for e: Array in _others:
			if e[0] == d.way.id or d.get("goes_on", {}).has(e[0]) or q.distance_to(Geometry2D.get_closest_point_to_segment(q, e[1], e[2])) > float(e[3]) + 0.5:
				continue
			var ab: Vector2 = e[2] - e[1]
			var u := (q - (e[1] as Vector2)).dot(ab) / ab.length()
			if u < -0.05 or u > ab.length() + 0.05:
				continue  # D-227 the round end of the road that goes on where the bridge ends is no side street
			var y: float = _natural.call(q.x, q.y)
			for k: Dictionary in by_way.get(e[0], []):
				var r := height(k, q)
				if r[2] <= 0.0 and r[1] < float(k.half) + 0.1:
					y = r[0]
			if absf(y - float(height(d, q)[0])) < float(t.join_m):
				return o
		o += 0.4
	return INF


# Per 4 m step of the deck and side (-1, +1): the offset _joined() gives. Worked out once, when the road bed is ready.
func open_sides(d: Dictionary) -> Array:
	if not d.has("open"):
		var out := []
		for i in d.at.size() - 1:
			var side: Vector2 = (d.at[i + 1] - d.at[i]).normalized().orthogonal()
			var two := []
			for sgn: float in [-1.0, 1.0]:
				var least := INF
				for u: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
					least = minf(least, _joined(d, d.at[i].lerp(d.at[i + 1], u), side * sgn))
				two.append(least)
			out.append(two)
		for s: int in 2:  # no short piece of kerb and wall left standing between two openings, or between one and the deck's end
			var from := 0
			for i in range(0, out.size() + 1):
				if i < out.size() and out[i][s] == INF:
					continue
				if i - from in [1, 2] and i - from < out.size():
					for k in range(from, i):
						out[k][s] = float(d.half)
				from = i + 1
		d["open"] = out
	return d.open


func _step_of(d: Dictionary, p: Vector2) -> int:
	var best := 0
	for i in d.at.size() - 1:
		if d.at[i].distance_squared_to(p) < d.at[best].distance_squared_to(p):
			best = i
	return best


# The joints of a way: every piece in equal steps of at most step_m, as build_cells.gd cuts its strips.
static func _joints(pts: PackedVector2Array, step_m: float) -> PackedVector2Array:
	var at := PackedVector2Array()
	for i in pts.size() - 1:
		var n := ceili(pts[i].distance_to(pts[i + 1]) / step_m)
		for k in n:
			at.append(pts[i].lerp(pts[i + 1], float(k) / n))
	at.append(pts[-1])
	return at


func _find(w: Dictionary, step_m: float, out: float, first: Array) -> void:
	var at := _joints(w.pts, step_m)
	var s := PackedFloat32Array([0.0])
	var h := PackedFloat32Array()
	var tilt := PackedFloat32Array()
	for i in at.size():
		if i > 0:
			s.append(s[-1] + at[i].distance_to(at[i - 1]))
		var side := _side(at, i) * float(w.half)
		var a: float = _natural.call(at[i].x - side.x, at[i].y - side.y)
		var m: float = _natural.call(at[i].x, at[i].y)
		var b: float = _natural.call(at[i].x + side.x, at[i].y + side.y)
		h.append((a + b + m) / 3.0)
		tilt.append(clampf((b - a) * 0.5 / float(w.half), -0.05, 0.05))
	if _plan:  # D-227 a cut for the canal takes the banks along: the road begins and ends where it always did
		for e: int in [0, at.size() - 1]:
			if w.get("foot", false):  # exactly where the path arrives
				h[e] = _natural.call(at[e].x, at[e].y)
				tilt[e] = 0.0
				continue
			var bare: float = _plan._bare(at[e].x, at[e].y)
			if bare > h[e] and bare < h[e] + 3.0:
				h[e] = bare
				tilt[e] = 0.0
	var line := _taut(s, h)
	var level := PackedInt32Array([0])  # where a road crosses with too little room under the deck both meet on the ground
	for x: Array in _low:
		for i in range(1, at.size() - 1):
			if at[i].distance_to(x[0]) < float(x[1]) and not level.has(i):
				var room := line[i] - h[i]
				if room < float(t.min_room_m):
					level.append(i)
	if level.size() > 1:
		level.sort()
		level.append(at.size() - 1)
		for k in level.size() - 1:
			var piece := _taut(s.slice(level[k], level[k + 1] + 1), h.slice(level[k], level[k + 1] + 1))
			for j in piece.size():
				line[level[k] + j] = piece[j]
	var with := []
	for k in at.size():
		with.append(not first.is_empty() and _beside(w, at[k], first))
	var i := 0
	while i < at.size() - 1:
		if line[i + 1] - h[i + 1] < float(t.min_gap_m) and not with[i + 1]:
			i += 1
			continue
		var a := i
		while a > 0 and (line[a] - h[a] > 0.15 or with[a]):
			a -= 1
		var b := i + 1
		while b < at.size() - 1 and (line[b] - h[b] > 0.15 or with[b]):
			b += 1
		var d := {"way": w, "at": at.slice(a, b + 1), "s0": s[a], "s1": s[b], "y": line.slice(a, b + 1), "tilt": PackedFloat32Array(), "half": w.half, "out": out}
		for k in range(a, b + 1):
			d.tilt.append(lerpf(tilt[a], tilt[b], (s[k] - s[a]) / (s[b] - s[a])))
		all.append(d)
		by_way.get_or_add(w.id, []).append(d)
		i = b


# The rope pulled tight over the heights h at s: never under them, straight across every dip.
static func _taut(s: PackedFloat32Array, h: PackedFloat32Array) -> PackedFloat32Array:
	var top: Array[int] = []
	for i in s.size():
		while top.size() > 1:
			var a := top[-2]
			var b := top[-1]
			if (h[b] - h[a]) * (s[i] - s[a]) >= (h[i] - h[a]) * (s[b] - s[a]):
				break
			top.pop_back()
		top.append(i)
	var out := PackedFloat32Array()
	for k in top.size() - 1:
		for i in range(top[k], top[k + 1]):
			out.append(lerpf(h[top[k]], h[top[k + 1]], (s[i] - s[top[k]]) / (s[top[k + 1]] - s[top[k]])))
	out.append(h[-1])
	return out


static func _side(at: PackedVector2Array, i: int) -> Vector2:
	return (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized().orthogonal()


# The sideways direction at a joint p of the deck, longer on a bend so that both pieces meet. side = the piece's own.
func mitre(d: Dictionary, p: Vector2, side: Vector2) -> Vector2:
	var at: PackedVector2Array = d.at
	for i in at.size():
		if at[i].distance_squared_to(p) < 0.0004:
			if (i == 0 and not d.has("before")) or (i == at.size() - 1 and not d.has("after")):
				return side
			var from: Vector2 = at[i - 1] if i > 0 else d.before
			var to: Vector2 = at[i + 1] if i < at.size() - 1 else d.after
			var a := (at[i] - from).normalized().orthogonal()
			var b := (to - at[i]).normalized().orthogonal()
			var m := (a + b).normalized()
			m /= maxf(m.dot(a), 0.5)
			return m if m.dot(side) > 0.0 else -m
	return side


# The deck of this way at `along` metres from its start, or null.
func of(way_id: int, along: float) -> Variant:
	for d: Dictionary in by_way.get(way_id, []):
		if along > d.s0 and along < d.s1:
			return d
	return null


# Height of the road bed of deck d at p (also beside it); [height, metres off the middle, metres past an end, height in the middle].
func height(d: Dictionary, p: Vector2) -> Array:
	var best := INF
	var out := [0.0, INF, 0.0, 0.0]
	var at: PackedVector2Array = d.at
	for i in at.size() - 1:
		var ab := at[i + 1] - at[i]
		var u := (p - at[i]).dot(ab) / ab.length_squared()
		var c := clampf(u, 0.0, 1.0)
		var q := at[i] + ab * c
		var dist := p.distance_squared_to(q)
		if dist < best:
			best = dist
			var past := 0.0
			var e := c  # up to 2 m past an end the height goes straight on
			if (i == 0 and u < 0.0) or (i == at.size() - 2 and u > 1.0):
				past = absf(u - c) * ab.length()
				if past < 2.0:
					e = u
			var off := (p - q).dot(ab.normalized().orthogonal())
			out = [lerpf(d.y[i], d.y[i + 1], e) + lerpf(d.tilt[i], d.tilt[i + 1], c) * off, absf(off), past, lerpf(d.y[i], d.y[i + 1], e)]
	return out


# [deck, height, metres off its middle] of a deck over (or under) the point, null when none; more = metres added to its width.
func over(p: Vector2, more := 0.0) -> Variant:
	for d: Dictionary in all:
		var box := Rect2(d.at[0], Vector2.ZERO).expand(d.at[-1]).expand(d.at[d.at.size() / 2]).grow(float(d.out) + 12.0)
		if not box.has_point(p):
			continue
		var r := height(d, p)
		if r[1] < float(d.out) + more and r[2] <= 0.0:
			return [d, r[0], r[1]]
	return null
