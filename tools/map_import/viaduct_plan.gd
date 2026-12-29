# ViaductPlan - D-227: overpasses whose road is designed (data/map/viaducts.json) instead of laid over the elevation data, which has every bridge taken
# out and most of their ramps too. For each one: the height of its road along an axis (straight slopes with rounds between them), which stretches
# stand on piers, which are ramps between retaining walls, and the earth banks of the rest.
#   height(x, z, h)   the ground with banks, cuts and dips (HeightField.works; the roads' own bed comes on top of it)
#   decks_of(way)     the pieces of a way that are built instead of lying on the ground (bridge_decks.gd)
#   under(p, r) / keeps_off(p, r) / over_poly(poly)   is this spot under or beside a bridge? For plants, props and houses.
#   retag(src)        foot ways that ARE a bridge's walkway go, chosen motorway links become roads
# Pure, offline only. Depends on: DataLoader, HeightField, the ways of road_net.gd.
extends RefCounted

const PATH := "res://data/map/viaducts.json"
const LAP := 6.0            # m of a deck that reaches into the bank behind its abutment
const GRID := 32.0

var data: Dictionary
var all: Array = []         # one dictionary per viaduct: the json's, plus id, at / s (axis), roads [[a, b, reach, half]], box, sides (flatten)
var by_way := {}            # way id -> viaduct
var _field: HeightField
var _roads_near := {}       # viaduct id -> [[a, b, reach]] of the other streets beside its banks
var _cuts: Array = []       # [a, b, reach, direction of the water, box]
var _hash := {}             # Vector2i -> [viaducts] whose banks reach into this square
var _raw := {}              # memo of the elevation data


static func load_data() -> Dictionary:
	return DataLoader.load_json(PATH)


# src: the map's OSM file as loaded. Must run before RoadNet.read().
static func retag(src: Dictionary) -> void:
	var d := load_data()
	var gone := {}
	for id: String in d.viaducts:
		for w: float in d.viaducts[id].absorb:
			gone[int(w)] = true
	for w: float in d.get("absorb", []):
		gone[int(w)] = true
	var draw := {}
	for w: float in d.draw:
		draw[int(w)] = true
	src.elements = (src.elements as Array).filter(func(e: Dictionary) -> bool: return not (gone.has(int(e.id)) and (e.get("tags", {}) as Dictionary).has("highway")))
	for e: Dictionary in src.elements:
		if draw.has(int(e.id)) and str(e.get("tags", {}).get("highway", "")) == "motorway_link":
			e.tags.highway = "unclassified"


func _init(ways: Array, field: HeightField) -> void:
	data = load_data()
	_field = field
	var ids := {}
	for w: Dictionary in ways:
		ids[w.id] = w
	for id: String in data.viaducts:
		var v: Dictionary = (data.viaducts[id] as Dictionary).duplicate(true)
		v.id = id
		v.merge({"walk_m": 3.5, "walled": [], "open": [], "piers": [], "absorb": []})
		if not _axis(v, ids):
			push_error("viaducts.json: %s has an axis way that is not on the map" % id)
			continue
		v.from = float(v.profile[0][0])
		v.to = float(v.profile[-1][0])
		v.roads = []
		for wid: float in v.ways:
			if not ids.has(int(wid)):
				continue
			var w: Dictionary = ids[int(wid)]
			by_way[int(wid)] = by_way.get(int(wid), []) + [v]
			for i in w.pts.size() - 1:
				var a := along(v, w.pts[i])
				var b := along(v, w.pts[i + 1])
				if maxf(a[0], b[0]) > v.from and minf(a[0], b[0]) < v.to and minf(a[1], b[1]) < 40.0:
					var clip := _clip(w.pts[i], w.pts[i + 1], a[0], b[0], v.from, v.to)
					v.roads.append([clip[0], clip[1], float(w.half) + float(v.walk_m) + float(data.berm_m), float(w.half)])
		var box := Rect2(v.roads[0][0], Vector2.ZERO)
		for r: Array in v.roads:
			box = box.expand(r[0]).expand(r[1])
		v.box = box.grow(48.0)
		_flat(v)
		all.append(v)
		for gz in range(floori(v.box.position.y / GRID), floori(v.box.end.y / GRID) + 1):
			for gx in range(floori(v.box.position.x / GRID), floori(v.box.end.x / GRID) + 1):
				var c := (Vector2(gx, gz) + Vector2(0.5, 0.5)) * GRID
				for r: Array in v.roads:
					if c.distance_to(Geometry2D.get_closest_point_to_segment(c, r[0], r[1])) < 48.0 + GRID * 0.71:
						_hash.get_or_add(Vector2i(gx, gz), []).append(v)
						break
	for v: Dictionary in all:
		var near: Array = []
		for w: Dictionary in ways:
			if (v.ways as Array).has(float(w.id)):
				continue
			for i in w.pts.size() - 1:
				if (v.box as Rect2).intersects(Rect2(w.pts[i], Vector2.ZERO).expand(w.pts[i + 1])):
					near.append([w.pts[i], w.pts[i + 1], float(w.half) + float(data.keep_road_m)])
		_roads_near[v.id] = near
	for k: String in data.cuts:
		if not ids.has(int(k)):
			continue
		var w: Dictionary = ids[int(k)]
		var more: Vector2 = (w.pts[-1] - w.pts[0] as Vector2).normalized() * (float(data.cuts[k][3]) if (data.cuts[k] as Array).size() > 3 else 0.0)
		_cuts.append([w.pts[0] - more, w.pts[-1] + more, float(data.cuts[k][0]), Vector2(data.cuts[k][1], data.cuts[k][2]).normalized(), Rect2(w.pts[0], Vector2.ZERO).expand(w.pts[-1]).grow(30.0)])


# --- the design ----------------------------------------------------------------------------------------------------------------------------------

# The axis: its ways end to end, evenly s metres along.
func _axis(v: Dictionary, ids: Dictionary) -> bool:
	var line := PackedVector2Array()
	for k: float in v.axis:
		if not ids.has(int(k)):
			return false
		var p: PackedVector2Array = (ids[int(k)].pts as PackedVector2Array).duplicate()
		if line.is_empty():
			line = p
			continue
		if minf(line[0].distance_to(p[0]), line[0].distance_to(p[-1])) < minf(line[-1].distance_to(p[0]), line[-1].distance_to(p[-1])):
			line.reverse()
		if line[-1].distance_to(p[-1]) < line[-1].distance_to(p[0]):
			p.reverse()
		line.append_array(p.slice(1))
	var s := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		s.append(s[-1] + line[i].distance_to(line[i - 1]))
	v.at = line
	v.s = s
	return true


# [metres along the axis, metres off it (+ = right of its direction)] of p; past its ends it goes straight on.
static func along(v: Dictionary, p: Vector2) -> Array:
	var best := INF
	var out := [0.0, INF]
	var at: PackedVector2Array = v.at
	for i in at.size() - 1:
		var ab := at[i + 1] - at[i]
		var l := ab.length()
		if l < 0.01:
			continue
		var u := (p - at[i]).dot(ab) / l
		var c := clampf(u, -INF if i == 0 else 0.0, INF if i == at.size() - 2 else l)
		var d := p.distance_squared_to(at[i] + ab / l * c)
		if d < best:
			best = d
			out = [v.s[i] + c, sqrt(d) * signf((p - at[i]).dot(Vector2(-ab.y, ab.x)))]
	return out


static func point(v: Dictionary, s: float) -> Array:
	var at: PackedVector2Array = v.at
	var i := clampi((v.s as PackedFloat32Array).bsearch(s) - 1, 0, at.size() - 2)
	var dir := (at[i + 1] - at[i]).normalized()
	return [at[i] + dir * (s - v.s[i]), dir]


# Height of the road s metres along: straight slopes with a parabola between them.
static func top(v: Dictionary, s: float) -> float:
	var p: Array = v.profile
	if s <= float(p[0][0]):
		return p[0][1]
	if s >= float(p[-1][0]):
		return p[-1][1]
	for i in range(1, p.size() - 1):
		var half := float(p[i][2]) * 0.5
		if absf(s - float(p[i][0])) < half:
			var g1 := _slope(p, i - 1)
			var g2 := _slope(p, i)
			var t := s - float(p[i][0]) + half
			return float(p[i][1]) - g1 * half + g1 * t + (g2 - g1) * t * t / (4.0 * half)
	for i in range(1, p.size()):
		if s <= float(p[i][0]):
			return float(p[i][1]) - (float(p[i][0]) - s) * _slope(p, i - 1)
	return p[-1][1]


static func _slope(p: Array, i: int) -> float:
	return (float(p[i + 1][1]) - float(p[i][1])) / (float(p[i + 1][0]) - float(p[i][0]))


static func depth(v: Dictionary, s: float) -> float:
	for d: Array in v.get("depths", []):
		if s > float(d[0]) and s < float(d[1]):
			return d[2]
	return v.depth_m


static func inside(list: Array, s: float) -> bool:
	for r: Array in list:
		if s > float(r[0]) and s < float(r[1]):
			return true
	return false


static func _clip(a: Vector2, b: Vector2, sa: float, sb: float, from: float, to: float) -> Array:
	var u0 := 0.0
	var u1 := 1.0
	if absf(sb - sa) > 0.01:
		var x := (from - sa) / (sb - sa)
		var y := (to - sa) / (sb - sa)
		u0 = clampf(minf(x, y), 0.0, 1.0)
		u1 = clampf(maxf(x, y), 0.0, 1.0)
	return [a.lerp(b, u0), a.lerp(b, u1)]


# [[first joint, last joint]] of the 4 m steps `at` of a way that are built: on piers, between walls, and LAP metres into the banks.
func decks_of(way_id: int, at: PackedVector2Array) -> Array:
	var out: Array = []
	for v: Dictionary in by_way.get(way_id, []):
		var on: Array = []
		for r: Array in v.walled:
			on.append([float(r[0]), float(r[1])])
		for r: Array in v.open:
			var a := float(r[0])
			var b := float(r[1])
			on.append([a if _meets_wall(v, a) else a - LAP, b if _meets_wall(v, b) else b + LAP])
		var from := -1
		for i in at.size() - 1:
			var s := along(v, (at[i] + at[i + 1]) * 0.5)
			var built: bool = s[1] < 30.0 and s[1] > -30.0 and inside(on, s[0])
			if built and from < 0:
				from = i
			if from >= 0 and (not built or i == at.size() - 2):
				out.append([from, i + 1 if built else i, v])
				from = -1
	return out


static func _meets_wall(v: Dictionary, s: float) -> bool:
	for r: Array in v.walled:
		if absf(float(r[0]) - s) < 1.0 or absf(float(r[1]) - s) < 1.0:
			return true
	return false


# --- the ground ------------------------------------------------------------------------------------------------------------------------------------

func _bare(x: float, z: float) -> float:
	return _field.raw(x, z) - _field.datum


# Along every stretch to flatten: the ground `reach` m to the left and right, every 4 m, evened out.
func _flat(v: Dictionary) -> void:
	v.sides = []
	for r: Array in v.get("flatten", []):
		var n := ceili((float(r[1]) - float(r[0])) / 4.0)
		var two := [PackedFloat32Array(), PackedFloat32Array()]
		for i in n + 1:
			var p := point(v, lerpf(r[0], r[1], float(i) / n))
			var side := Vector2(-p[1].y, p[1].x) * float(r[2])
			two[0].append(_bare(p[0].x - side.x, p[0].y - side.y))
			two[1].append(_bare(p[0].x + side.x, p[0].y + side.y))
		for k in 2:
			var h: PackedFloat32Array = two[k]
			var even := PackedFloat32Array()
			for i in h.size():
				var w := h.slice(maxi(0, i - 4), i + 5)
				w.sort()
				even.append(w[w.size() / 2])
			two[k] = even
		v.sides.append(two)


func height(x: float, z: float, h: float) -> float:
	var p := Vector2(x, z)
	for c: Array in _cuts:
		if (c[4] as Rect2).has_point(p):
			h = _cut(c, p, h)
	for v: Dictionary in _hash.get(Vector2i(floori(x / GRID), floori(z / GRID)), []):
		h = _bank(v, p, h)
	return h


# The canal under a filled-in bridge: the ground on both sides of the road, joined under it along the water.
func _cut(c: Array, p: Vector2, h: float) -> float:
	var ab: Vector2 = c[1] - c[0]
	var l := ab.length()
	var dir := ab / l
	var flow: Vector2 = c[3]
	var off := (p - (c[0] as Vector2)).cross(dir) / flow.cross(dir)   # metres along the water from the road's middle
	var u := (p - (c[0] as Vector2) - flow * off).dot(dir)
	var reach: float = c[2]
	if u < 0.3 or u > l - 0.3 or absf(off) > reach:
		return h
	var q: Vector2 = c[0] + dir * u
	var under := lerpf(_bare(q.x - flow.x * reach, q.y - flow.y * reach), _bare(q.x + flow.x * reach, q.y + flow.y * reach), (off + reach) / (2.0 * reach))
	return lerpf(h, minf(h, under), smoothstep(0.3, 2.5, minf(u, l - u)) * (1.0 - smoothstep(reach - 3.0, reach, absf(off))))


func _bank(v: Dictionary, p: Vector2, h: float) -> float:
	var on := along(v, p)
	var s: float = on[0]
	var i := 0
	for r: Array in v.get("flatten", []):
		var reach: float = r[2]
		if s > float(r[0]) and s < float(r[1]) and absf(on[1]) < reach:
			var n: int = v.sides[i][0].size() - 1
			var k := (s - float(r[0])) / (float(r[1]) - float(r[0])) * n
			var a := mini(int(k), n - 1)
			var left := lerpf(v.sides[i][0][a], v.sides[i][0][a + 1], k - a)
			var right := lerpf(v.sides[i][1][a], v.sides[i][1][a + 1], k - a)
			var w := smoothstep(0.0, 8.0, minf(s - float(r[0]), float(r[1]) - s)) * (1.0 - smoothstep(reach - 4.0, reach, absf(on[1])))
			h = lerpf(h, lerpf(left, right, (on[1] + reach) / (2.0 * reach)), w)
		i += 1
	for d: Array in v.get("dips", []):
		h -= float(d[4]) * (1.0 - smoothstep(float(d[2]), float(d[2]) + float(d[3]), p.distance_to(Vector2(d[0], d[1]))))
	if s <= v.from or s >= v.to or inside(v.walled, s):
		return h
	var d := INF
	for r: Array in v.roads:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])) - float(r[2]))
	if d > 45.0:
		return h
	var bank := float(v.get("slope", 2.0))
	var y := top(v, s)
	for r: Array in v.open:  # the bank's end under a bridge: from a seat below the girders down to the ground
		var a := float(r[0])
		var b := float(r[1])
		if s > a - LAP + 2.8 and s < b + LAP - 2.8:
			var from_a := s - a
			var from_b := b - s
			var e := minf(from_a, from_b)
			var edge := a if from_a < from_b else b
			if _meets_wall(v, edge):
				return h
			y = top(v, edge) - depth(v, edge + (0.5 if edge == a else -0.5)) - 0.7 - maxf(e, 0.0) / 1.5
			break
	if d <= 0.0:
		return maxf(y, h) if _in_open(v, s) else y
	y -= d / bank
	if y <= h:
		return h
	for r: Array in _roads_near[v.id]:  # the bank stops at the next street
		var q := p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])) - float(r[2])
		if q < 30.0:
			y = minf(y, h + maxf(q, 0.0) * 1.0)
	return maxf(y, h)


static func _in_open(v: Dictionary, s: float) -> bool:
	for r: Array in v.open:
		if s > float(r[0]) - LAP and s < float(r[1]) + LAP:
			return true
	return false


# Does a road's bed of height y belong at p? Not when p lies on a raised road and the bed is the street's below, or the other way round (road_grade.gd).
func fits(p: Vector2, y: float) -> bool:
	if _hash.get(Vector2i(floori(p.x / GRID), floori(p.y / GRID)), []).is_empty():
		return true
	var n := near(p, 1.0)
	var here: float = _bare(p.x, p.y) if n.is_empty() or inside(n[0].open, n[1]) else top(n[0], n[1])
	return absf(y - here) < 1.3


# --- what may stand there --------------------------------------------------------------------------------------------------------------------------

# [viaduct, metres along, metres outside the outer edge of its road and walkways (negative = under or on it)] of a bridge or ramp within r of p, or [].
func near(p: Vector2, r := 0.0) -> Array:
	for v: Dictionary in _hash.get(Vector2i(floori(p.x / GRID), floori(p.y / GRID)), []):
		var s: float = along(v, p)[0]
		if s < v.from or s > v.to:
			continue
		for e: Array in v.roads:
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) - float(e[2])
			if d < r:
				return [v, s, d]
	return []


# Is p under a stretch that stands on piers?
func under(p: Vector2, r := 0.0) -> bool:
	var n := near(p, r)
	return not n.is_empty() and inside(n[0].open, n[1])


# How high the road lies over the bare ground at p (0 = no designed road there).
func raised(p: Vector2, r := 0.0) -> float:
	var n := near(p, r)
	return 0.0 if n.is_empty() else maxf(top(n[0], n[1]) - _bare(p.x, p.y), 0.0)


# Does a wire from a to b go through or close over a bridge?
func crosses(a: Vector2, b: Vector2) -> bool:
	for k in 13:
		if raised(a.lerp(b, k / 12.0), 0.5) > 2.0:
			return true
	return false


# May nothing big (tree, house, pole) stand here? On or under a road that lies more than 0.5 m up, or on its bank.
func keeps_off(p: Vector2, r: float) -> bool:
	if raised(p, r) > 0.5:
		return true
	if _hash.get(Vector2i(floori(p.x / GRID), floori(p.y / GRID)), []).is_empty():
		return false
	return height(p.x, p.y, _bare(p.x, p.y)) - _bare(p.x, p.y) > 0.6


func over_poly(poly: PackedVector2Array) -> bool:
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, ceili(a.distance_to(b) / 2.0))
		for k in n:
			if keeps_off(a.lerp(b, float(k) / n), 0.6):
				return true
	return false


# Would this plant or prop stand in a bridge? kind as in data/art/vegetation.json / clutter.json.
const ON_ROAD := ["car", "covered", "barrier", "lamp", "debris", "litter", "trash", "rubble", "cone", "tire", "oil", "scorch", "crash", "manhole", "sign", "paper", "leaf", "leaves"]
const SMALL := ["grass", "shrub", "rock", "stone", "twig", "stick", "flower", "weed", "stump"]

func refuses(kind: String, p: Vector2, clutter: bool) -> bool:
	if _hash.get(Vector2i(floori(p.x / GRID), floori(p.y / GRID)), []).is_empty():
		return false
	var n := near(p, 0.3)
	if n.is_empty():  # beside it: no tall tree against the parapet, no corn or fence on the bank
		if SMALL.any(func(k: String) -> bool: return kind.contains(k)) or (clutter and not (kind.contains("pole") or kind.contains("fence") or kind.contains("crop") or kind.contains("corn"))):
			return false
		return keeps_off(p, 3.5 if clutter else 8.0)  # a tree's crown leaves some 4 m free
	if kind == "street_lamp" and str(n[0].style) == "steel":
		return true  # highway masts stand there (bridge_kit.gd)
	if top(n[0], n[1]) - _bare(p.x, p.y) < 0.6:
		return false
	if _roads_near[n[0].id].any(func(r: Array) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])) < float(r[2]) + 1.5):
		return true  # it belongs to the street that ends at the ramp or goes through below
	return not clutter or not ON_ROAD.any(func(k: String) -> bool: return kind.contains(k))
