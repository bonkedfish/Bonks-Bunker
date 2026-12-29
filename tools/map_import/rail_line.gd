# RailLine - D-227: the railway tracks of the map as lines with heights. Reads the OpenStreetMap tracks (data/map/railway.json "source"), puts the ways of the
# three main tracks together, evens their course and lays them on the smoothed natural ground (the elevation data has the real embankment in it):
# all three mains share the profile of the middle one; sidings and spurs have their own and meet the others at the switches.
#   height(x, z)        top of the rail of the nearest track (V: viaducts need 7 m over it)
#   nearest(x, z, r)    the track there: [track number, metres along, metres to the side, distance, rail top] or []
#   ground(x, z, h)     the ground once it is graded for the ballast bed and the level crossings (HeightField.rails in build_cells.gd)
#   clear(p, r)         does something of radius r at p stand free of the tracks?
# Pure: no nodes. Offline only. Depends on: DataLoader, MapProjection, HeightField, TiffReader (load_map only).
extends RefCounted

const CONFIG := "res://data/map/railway.json"
const STEP := 2.0
const GRID := 16.0
const TOUCH := 60.0         # m round a road crossing in which its road is remembered

var cfg: Dictionary
var tracks: Array[Dictionary] = []   # {id, kind "main" | "side" | "old", pts: PackedVector2Array (every ~2 m), s, y: PackedFloat32Array, box: Rect2, name}
var crossings: Array[Dictionary] = []  # level crossings: {road (id), name, kind, at, dir (of the road), half, wide (with sidewalks), track, s}
var raw: Callable           # (x, z) -> natural ground
var _bed: Dictionary
var _hash := {}             # Vector2i -> PackedInt32Array of track << 16 | sample
var _road_hash := {}        # Vector2i -> Array of [a, b, half, wide] road pieces that cross on the level
static var _of_map: RefCounted


# natural: Callable (x, z) -> natural height in the game without landmark pads. area: tracks end 40 m past it.
func _init(natural: Callable, proj: MapProjection, area: Rect2) -> void:
	raw = natural
	cfg = DataLoader.load_json(CONFIG)
	_bed = cfg.bed
	var src := DataLoader.load_json(str(cfg.source))
	var mains: Array = []
	var rest: Array = []
	for el: Dictionary in src.get("elements", []):
		var tags: Dictionary = el.get("tags", {})
		var kind := str(tags.get("railway", ""))
		if el.get("type", "") != "way" or not kind in ["rail", "abandoned", "disused"] or (cfg.skip_ways as Array).has(float(el.id)):
			continue
		var pts := PackedVector2Array()
		for g: Dictionary in el.get("geometry", []):
			pts.append(proj.to_local(float(g.lat), float(g.lon)))
			for m: Dictionary in cfg.get("moves", []):
				if (m.ways as Array).has(float(el.id)) and Rect2(m.box[0], m.box[1], m.box[2] - m.box[0], m.box[3] - m.box[1]).has_point(pts[-1]):
					pts[-1].x = float(m.x)
		if pts.size() < 2:
			continue
		if str(tags.get("usage", "")) == "main":
			mains.append(pts)
		else:
			rest.append([int(el.id), "old" if kind == "abandoned" else "side", pts, str(tags.get("service", ""))])
	mains = _chain(mains)
	mains.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return _z_at(a, 0.0) < _z_at(b, 0.0))
	var box := area.grow(40.0)
	var i := 0
	for m: PackedVector2Array in mains:
		_add(-1 - i, "main", _even(m, 12.0), box, "Main %d" % (i + 1))
		i += 1
	rest.sort_custom(func(a: Array, b: Array) -> bool: return (_len(a[2]) + (0.0 if a[1] == "old" else 1e6)) > (_len(b[2]) + (0.0 if b[1] == "old" else 1e6)))
	for r: Array in rest:
		_add(r[0], r[1], _even(r[2], float(_bed.line_sigma_m)), box, r[3])
	_heights()
	for t in tracks.size():
		var pts: PackedVector2Array = tracks[t].pts
		for k in pts.size():
			var key := Vector2i(floori(pts[k].x / GRID), floori(pts[k].y / GRID))
			if not _hash.has(key):
				_hash[key] = PackedInt32Array()
			_hash[key].append(t << 16 | k)


# The railway of the real map, heights from the elevation file (for scene builders and tests; the importer makes its own).
static func load_map() -> RefCounted:
	if _of_map:
		return _of_map
	var c := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(c.center_lat), float(c.center_lon))
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(str(c.elevation_path)))
	var field := HeightField.new(tif.width, tif.height, tif.values, DataLoader.load_json(str(c.elevation_path) + ".json").bbox, proj)
	_of_map = (load("res://tools/map_import/rail_line.gd") as GDScript).new(func(x: float, z: float) -> float: return field.raw(x, z) - field.datum, proj, CellGrid.from_config(c).area_rect())
	return _of_map


# --- the lines ---------------------------------------------------------------------------------------------------------------------------------------

# Ways that share an end become one line.
static func _chain(ways: Array) -> Array:
	var left := ways.duplicate()
	var out: Array = []
	while not left.is_empty():
		var line: PackedVector2Array = left.pop_back()
		var grew := true
		while grew:
			grew = false
			for w: PackedVector2Array in left:
				var q := w.duplicate()
				if line[0].distance_to(q[0]) < 0.05 or line[-1].distance_to(q[-1]) < 0.05:
					q.reverse()
				if line[-1].distance_to(q[0]) < 0.05:
					line.append_array(q.slice(1))
				elif line[0].distance_to(q[-1]) < 0.05:
					q.append_array(line.slice(1))
					line = q
				else:
					continue
				left.erase(w)
				grew = true
				break
		if line[0].x > line[-1].x:
			line.reverse()
		out.append(line)
	return out


static func _z_at(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		if line[i].x <= x and line[i + 1].x > x:
			return lerpf(line[i].y, line[i + 1].y, (x - line[i].x) / (line[i + 1].x - line[i].x))
	return line[0].y


static func _len(p: PackedVector2Array) -> float:
	var l := 0.0
	for i in p.size() - 1:
		l += p[i].distance_to(p[i + 1])
	return l


# Points every STEP metres, the corners of the drawn line rounded (Gauss over the points; the ends stay where they are).
static func _even(p: PackedVector2Array, sigma: float) -> PackedVector2Array:
	var n := maxi(2, roundi(_len(p) / STEP))
	var step := _len(p) / n
	var pts := PackedVector2Array([p[0]])
	var seg := 0
	var left := step
	var at := p[0]
	while pts.size() < n and seg < p.size() - 1:
		var d := at.distance_to(p[seg + 1])
		if d < left:
			left -= d
			at = p[seg + 1]
			seg += 1
			continue
		at = at.move_toward(p[seg + 1], left)
		left = step
		pts.append(at)
	pts.append(p[-1])
	var r := ceili(sigma * 2.5 / STEP)
	var out := PackedVector2Array()
	for i in pts.size():
		var w := mini(mini(i, pts.size() - 1 - i), r)  # a narrower window near the ends keeps them
		var sum := Vector2.ZERO
		var all := 0.0
		for k in range(-w, w + 1):
			var g := exp(-0.5 * pow(k * STEP / sigma, 2.0))
			sum += pts[i + k] * g
			all += g
		out.append(sum / all)
	return out


func _add(id: int, kind: String, pts: PackedVector2Array, box: Rect2, label: String) -> void:
	var run := PackedVector2Array()
	for i in pts.size() + 1:  # only the parts on the map
		if i < pts.size() and box.has_point(pts[i]):
			run.append(pts[i])
			continue
		if run.size() > 4:
			var s := PackedFloat32Array([0.0])
			var r := Rect2(run[0], Vector2.ZERO)
			for k in range(1, run.size()):
				s.append(s[-1] + run[k].distance_to(run[k - 1]))
				r = r.expand(run[k])
			tracks.append({"id": id, "kind": kind, "pts": run, "s": s, "y": PackedFloat32Array(), "box": r, "name": label})
		run = PackedVector2Array()


# --- heights -----------------------------------------------------------------------------------------------------------------------------------------

static func _median(h: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in h.size():
		var w := h.slice(maxi(0, i - r), mini(h.size(), i + r + 1))
		w.sort()
		out.append(w[w.size() / 2])
	return out


static func _gauss(h: PackedFloat32Array, sigma: float) -> PackedFloat32Array:
	var r := ceili(sigma * 2.5 / STEP)
	var g := PackedFloat32Array()
	for k in r + 1:
		g.append(exp(-0.5 * pow(k * STEP / sigma, 2.0)))
	var out := PackedFloat32Array()
	for i in h.size():
		var sum := h[i]
		var all := 1.0
		for k in range(1, r + 1):  # past an end the line goes straight on
			sum += g[k] * ((h[i - k] if i >= k else 2.0 * h[0] - h[mini(k - i, h.size() - 1)]) + (h[i + k] if i + k < h.size() else 2.0 * h[-1] - h[maxi(2 * h.size() - 2 - i - k, 0)]))
			all += 2.0 * g[k]
		out.append(sum / all)
	return out


func _heights() -> void:
	var top := float(_bed.top_m)
	for t in tracks.size():
		var tr: Dictionary = tracks[t]
		if tr.kind == "main" and t != 1:
			continue
		var h := PackedFloat32Array()
		for p: Vector2 in tr.pts:
			h.append(raw.call(p.x, p.y) + top)
		match str(tr.kind):
			"main":
				h = _gauss(_median(h, roundi(float(_bed.profile_median_m) * 0.5 / STEP)), float(_bed.profile_sigma_m))
			"side":
				h = _gauss(_median(h, roundi(float(_bed.side_median_m) * 0.5 / STEP)), float(_bed.side_sigma_m))
			_:
				h = _gauss(h, float(_bed.old_sigma_m))
		tr.y = h
	for t: int in [0, 2]:  # the outer mains lie as high as the middle one beside them
		var y := PackedFloat32Array()
		var k := 0
		var mid: Dictionary = tracks[1]
		for p: Vector2 in tracks[t].pts:
			while k < mid.pts.size() - 2 and p.distance_squared_to(mid.pts[k + 1]) < p.distance_squared_to(mid.pts[k]):
				k += 1
			y.append(mid.y[k])
		tracks[t].y = _gauss(y, 6.0)
	for t in range(3, tracks.size()):
		_meet(t)


# A track takes over the heights of the tracks before it in the list where it comes near them (switches, sidings along the mains); the correction fades out along it.
func _meet(t: int) -> void:
	var tr: Dictionary = tracks[t]
	var n: int = tr.pts.size()
	var up := PackedFloat32Array()
	var sure := PackedFloat32Array()
	for i in n:
		var p: Vector2 = tr.pts[i]
		var best := 14.0
		var y := 0.0
		var all := 0.0
		for o in t:
			var other: Dictionary = tracks[o]
			if not (other.box as Rect2).grow(14.0).has_point(p) or other.kind == "old":
				continue
			var a: int = _index_near(other, p)
			var d: float = p.distance_to(other.pts[a])
			if d < 14.0:
				var w := pow(1.0 - d / 14.0, 2.0) / (d + 0.15)
				y += float(other.y[a]) * w
				all += w
				best = minf(best, d)
		up.append(y / all - tr.y[i] if all > 0.0 else 0.0)
		sure.append(1.0 - smoothstep(7.0, 14.0, best))
	var fade := STEP / 45.0  # over 45 m
	var a_up := up.duplicate()
	var a_w := sure.duplicate()
	for i in range(1, n):
		if a_w[i - 1] - fade > a_w[i]:
			a_up[i] = a_up[i - 1]
			a_w[i] = a_w[i - 1] - fade
	var b_up := up.duplicate()
	var b_w := sure.duplicate()
	for i in range(n - 2, -1, -1):
		if b_w[i + 1] - fade > b_w[i]:
			b_up[i] = b_up[i + 1]
			b_w[i] = b_w[i + 1] - fade
	var y2 := PackedFloat32Array()
	for i in n:
		var w := maxf(a_w[i], b_w[i])
		var both := a_w[i] + b_w[i]
		y2.append(tr.y[i] + ((a_up[i] * a_w[i] + b_up[i] * b_w[i]) / both * smoothstep(0.0, 1.0, w) if both > 0.0 else 0.0))
	y2 = _gauss(y2, 7.0)
	for i in n:  # where it lies on another track it is exactly as high
		if sure[i] > 0.0:
			y2[i] = lerpf(y2[i], tr.y[i] + up[i], sure[i])
	tr.y = y2


# The sample of track tr nearest to p (first in steps, then one by one).
static func _index_near(tr: Dictionary, p: Vector2) -> int:
	var pts: PackedVector2Array = tr.pts
	var best := 0
	var d := INF
	for i in range(0, pts.size(), 16):
		var e := p.distance_squared_to(pts[i])
		if e < d:
			d = e
			best = i
	for i in range(maxi(0, best - 16), mini(pts.size(), best + 17)):
		var e := p.distance_squared_to(pts[i])
		if e < d:
			d = e
			best = i
	return best


# --- looking up --------------------------------------------------------------------------------------------------------------------------------------

# Top of the rail of the nearest track that is still one (not an abandoned bed); far from all of them the middle main's.
func height(x: float, z: float) -> float:
	var n := nearest(x, z, 15.0, false)
	if not n.is_empty():
		return n[4]
	return tracks[1].y[_index_near(tracks[1], Vector2(x, z))]


# [track number, metres along it, metres to the side (+ = right of its direction), distance, top of rail] of the nearest track within r (at most 32 m), [] = none.
func nearest(x: float, z: float, r := 15.0, old := true, but := -1) -> Array:
	var p := Vector2(x, z)
	var reach := ceili(r / GRID)
	var g := Vector2i(floori(x / GRID), floori(z / GRID))
	var hit := -1
	var d := (r + 1.5) * (r + 1.5)
	for cz in range(g.y - reach, g.y + reach + 1):
		for cx in range(g.x - reach, g.x + reach + 1):
			var list: Variant = _hash.get(Vector2i(cx, cz))
			if list == null:
				continue
			for e: int in list:
				var t := e >> 16
				if t == but or (not old and tracks[t].kind == "old"):
					continue
				var q := p.distance_squared_to(tracks[t].pts[e & 0xFFFF])
				if q < d:
					d = q
					hit = e
	if hit < 0:
		return []
	var out := on_track(hit >> 16, hit & 0xFFFF, p)
	return out if out[3] <= r else []


# The same for one track near its sample k.
func on_track(t: int, k: int, p: Vector2) -> Array:
	var tr: Dictionary = tracks[t]
	var best: Array = []
	for i in [k - 1, k]:
		if i < 0 or i >= tr.pts.size() - 1:
			continue
		var a: Vector2 = tr.pts[i]
		var ab: Vector2 = tr.pts[i + 1] - a
		var u := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q := a + ab * u
		var d := p.distance_to(q)
		if best.is_empty() or d < best[3]:
			best = [t, lerpf(tr.s[i], tr.s[i + 1], u), (p - q).dot(ab.normalized().orthogonal() * -1.0), d, lerpf(tr.y[i], tr.y[i + 1], u)]
	return best


# Place on track t at s metres: [point, direction, top of rail].
func at(t: int, s: float) -> Array:
	var tr: Dictionary = tracks[t]
	var i := clampi((tr.s as PackedFloat32Array).bsearch(s) - 1, 0, tr.pts.size() - 2)
	var u := clampf((s - tr.s[i]) / (tr.s[i + 1] - tr.s[i]), 0.0, 1.0)
	var j := maxi(i - 1, 0)
	var k := mini(i + 2, tr.pts.size() - 1)
	return [(tr.pts[i] as Vector2).lerp(tr.pts[i + 1], u), (tr.pts[k] - tr.pts[j] as Vector2).normalized(), lerpf(tr.y[i], tr.y[i + 1], u)]


# On a bridge of the railway (nothing is graded, no ballast)?
func bridge_at(x: float, z: float) -> Dictionary:
	for b: Dictionary in cfg.bridges:
		if x > float(b.x0) and x < float(b.x1) and absf(z - _z_at(tracks[1].pts, x)) < 16.0:
			return b
	return {}


# --- the ground --------------------------------------------------------------------------------------------------------------------------------------

func ground(x: float, z: float, h: float) -> float:
	var n := nearest(x, z, float(_bed.far_main_m), false)
	if n.is_empty() or not bridge_at(x, z).is_empty():
		return h
	var d: float = n[3]
	var far := float(_bed.far_main_m if tracks[n[0]].kind == "main" else _bed.far_side_m)
	var top: float = n[4]
	var out := lerpf(top - float(_bed.under_m), h, smoothstep(float(_bed.near_m), far, d)) if d < far else h
	for c: Array in _road_hash.get(Vector2i(floori(x / GRID), floori(z / GRID)), []):
		var p := Vector2(x, z)
		var side := p.distance_to(Geometry2D.get_closest_point_to_segment(p, c[0], c[1]))
		var w := (1.0 - smoothstep(float(c[3]) + 0.4, float(c[3]) + 3.4, side)) * (1.0 - smoothstep(3.0, float(cfg.crossing.ramp_m), d))
		out = lerpf(out, lerpf(h, top - float(cfg.crossing.road_drop_m), 1.0 - smoothstep(3.0, float(cfg.crossing.ramp_m), d)) if w > 0.0 else out, (1.0 - smoothstep(float(c[3]) + 0.4, float(c[3]) + 3.4, side)))
	return out


# The roads that cross on the level. ways: RoadNet.read() [{id, kind, name, half, bridge, pts}]; walk_kinds / walk_m: which have sidewalks and how much wider they are.
func set_roads(ways: Array, walk_kinds: Array, walk_m: float) -> void:
	crossings.clear()
	_road_hash.clear()
	for w: Dictionary in ways:
		if w.bridge:
			continue
		var wide := float(w.half) + (walk_m if w.kind in walk_kinds else 0.8)
		for t in tracks.size():
			var tr: Dictionary = tracks[t]
			if tr.kind == "old":
				continue
			for i in w.pts.size() - 1:
				var a: Vector2 = w.pts[i]
				var b: Vector2 = w.pts[i + 1]
				if not (tr.box as Rect2).grow(2.0).intersects(Rect2(a, Vector2.ZERO).expand(b).grow(1.0)):
					continue
				for k in range(0, tr.pts.size() - 1, 8):
					var k2 := mini(k + 8, tr.pts.size() - 1)
					if Geometry2D.segment_intersects_segment(a, b, tr.pts[k], tr.pts[k2]) == null and minf(_gap(tr.pts[k], a, b), _gap(tr.pts[k2], a, b)) > 8.0:
						continue
					for j in range(k, k2):
						var x: Variant = Geometry2D.segment_intersects_segment(a, b, tr.pts[j], tr.pts[j + 1])
						if x == null:
							continue
						crossings.append({"road": int(w.id), "name": str(w.name), "kind": str(w.kind), "at": x, "dir": (b - a).normalized(), "half": float(w.half), "wide": wide,
							"track": t, "s": lerpf(tr.s[j], tr.s[j + 1], (x as Vector2).distance_to(tr.pts[j]) / maxf(tr.pts[j].distance_to(tr.pts[j + 1]), 0.01))})
						_remember(w, x, wide)


static func _gap(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


func _remember(w: Dictionary, x: Vector2, wide: float) -> void:
	for i in w.pts.size() - 1:
		var a: Vector2 = w.pts[i]
		var b: Vector2 = w.pts[i + 1]
		if _gap(x, a, b) > TOUCH:
			continue
		var piece := [a, b, float(w.half), wide]
		var r := Rect2(a, Vector2.ZERO).expand(b).intersection(Rect2(x, Vector2.ZERO).grow(TOUCH)).grow(wide + 6.0)
		for gz in range(floori(r.position.y / GRID), floori(r.end.y / GRID) + 1):
			for gx in range(floori(r.position.x / GRID), floori(r.end.x / GRID) + 1):
				var k := Vector2i(gx, gz)
				if not _road_hash.has(k):
					_road_hash[k] = []
				if not _road_hash[k].has(piece):
					_road_hash[k].append(piece)


# Metres from p to the edge (sidewalks and all) of the nearest road that crosses on the level near here, INF = none; negative = on it.
func road_edge(p: Vector2) -> float:
	var best := INF
	for c: Array in _road_hash.get(Vector2i(floori(p.x / GRID), floori(p.y / GRID)), []):
		best = minf(best, _gap(p, c[0], c[1]) - float(c[3]))
	return best


# Road builder: no kerb, line or sidewalk here, the road goes over the tracks. p on the road, half: its half width.
func over_tracks(p: Vector2, half: float) -> bool:
	if not _road_hash.has(Vector2i(floori(p.x / GRID), floori(p.y / GRID))):
		return false
	return not nearest(p.x, p.y, half + 3.2, false).is_empty() and road_edge(p) < 0.5


# Is a thing of radius r at p clear of the tracks? (old beds: only of the bed itself)
func clear(p: Vector2, r := 0.0) -> bool:
	var c: Dictionary = cfg.clear
	var n := nearest(p.x, p.y, float(c.main_m) + r)
	if n.is_empty():
		return true
	if n[3] > float(c[str(tracks[n[0]].kind) + "_m"]) + r:  # the nearest is a spur far enough away: a main may be a little farther and still too near
		var m := nearest(p.x, p.y, float(c.main_m) + r, false)
		return m.is_empty() or m[3] > float(c[str(tracks[m[0]].kind) + "_m"]) + r and not _main_within(p, float(c.main_m) + r)
	return false


func _main_within(p: Vector2, r: float) -> bool:
	for t in 3:
		if (tracks[t].box as Rect2).grow(r).has_point(p) and p.distance_to(tracks[t].pts[_index_near(tracks[t], p)]) < r:
			return true
	return false


# May a building stand on this outline? Not over a track or nearer than clear.building_m to one.
func clear_poly(poly: PackedVector2Array) -> bool:
	var need := float(cfg.clear.building_m)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, ceili(a.distance_to(b) / 2.0))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			if not nearest(p.x, p.y, need, false).is_empty():
				return false
	return true
