# RailBuilder - D-227: what of the railway lies in one map cell: ballast bed, ties, rails, joints, level crossings with panels and gates, signals, cabinets, mileposts, poles, switch
# stands, buffer stops, the canal bridge, weeds, and one body that is solid as drawn. Used by build_cells.gd (add_cell in _finish_cell, far in _build_far_terrain, weeds before the plants).
# Drawing: per cell one bed mesh (it paints its own ties and rails far away, shaders/rail_bed.gdshader), rails in 4 pieces, ties as MultiMeshes in 64 m squares, everything else one MultiMesh
# per kind; two materials (assets/rail/bed.tres, train.tres). Feet, wheels and zombies: rails are low ramps in the collider, crossings are flat.
# Numbers: data/map/railway.json. Offline only. Depends on: rail_line.gd, assets/rail/*, data/map/rail_stock.json.
extends RefCounted

const RailLine := preload("res://tools/map_import/rail_line.gd")
const BED := "res://assets/rail/bed.tres"
const STEEL := "res://assets/rail/train.tres"
const TRAINS := "res://data/landmarks/railway_trains.json"
const TIES_M := 105.0      # how far ties are real ones
const RAILS_M := 250.0
const GAUGE := 0.7525      # track centre to rail centre
const HUMP := 0.085        # a rail in the collider: this high over the ties, HUMP_RUN out to each side
const HUMP_RUN := 0.5
const FAR_COLOR := Color(0.35, 0.32, 0.29)
# rail section: x, y from the rail top
const SECTION := [[-0.076, -0.172], [-0.076, -0.160], [-0.012, -0.132], [-0.010, -0.052], [-0.037, -0.040], [-0.036, -0.008], [-0.027, 0.0], [0.027, 0.0], [0.036, -0.008], [0.037, -0.040], [0.010, -0.052], [0.012, -0.132], [0.076, -0.160], [0.076, -0.172]]

var line: RailLine
var stats := {}
var _b: Node               # build_cells.gd
var _spans := {}           # track -> [[s0, s1, crossing group]]
var _groups: Array = []    # roads over the tracks: {at, dir, kind, name, half, wide, u: [track positions along dir], roads: [ids]}
var _gear: Array = []      # [kind, Transform3D, custom Color] of everything that stands beside the tracks
var _torn := {}            # track -> [[x0, x1]] where a wreck has ripped the rails out (data/landmarks/railway_trains.json)
var _skip := {}            # track -> PackedByteArray: 1 = nothing is laid there (an old bed under a house or road, a track lying on another one)
var _mesh := {}
var _shape: Dictionary


func _init(rail: RailLine, builder: Node) -> void:
	line = rail
	_b = builder
	_shape = DataLoader.load_json("res://data/map/rail_stock.json")
	var sites: Dictionary = DataLoader.load_json(TRAINS).get("sites", {})
	for k: String in sites:
		for r: Array in sites[k].get("torn", []):
			var t := int(r[0])
			for i in line.tracks.size():
				if int(line.tracks[i].id) == t:
					t = i
			_torn.get_or_add(t, []).append([float(r[1]), float(r[2])])
	_crossings()
	_plan_gear()


# Beside a place where cars lie across everything: no poles, piles and signs there.
func _in_wreck(x: float) -> bool:
	for t: int in _torn:
		if _is_torn(t, x - 14.0) or _is_torn(t, x + 14.0) or _is_torn(t, x):
			return true
	return false


func _is_torn(t: int, x: float) -> bool:
	for r: Array in _torn.get(t, []):
		if x > r[0] and x < r[1]:
			return true
	return false


# --- plan --------------------------------------------------------------------------------------------------------------------------------------------

func _crossings() -> void:
	for c: Dictionary in line.crossings:
		var g: Dictionary = {}
		for o: Dictionary in _groups:
			if absf((o.dir as Vector2).dot(c.dir)) > 0.94 and absf((c.at - o.at as Vector2).cross(o.dir)) < 2.0 + c.half and absf((c.at - o.at as Vector2).dot(o.dir)) < 40.0:
				g = o
				break
		if g.is_empty():
			g = {"at": c.at, "dir": c.dir, "kind": c.kind, "name": c.name, "half": c.half, "wide": c.wide, "u": [], "tracks": []}
			_groups.append(g)
		g.u.append((c.at - g.at as Vector2).dot(g.dir))
		g.tracks.append(c.track)
		var t: Dictionary = line.tracks[c.track]
		var along: Vector2 = line.at(c.track, c.s)[1]
		var reach: float = (float(c.wide) + 0.2) / maxf(absf(along.cross(c.dir)), 0.35)
		var spans: Array = _spans.get_or_add(c.track, [])
		spans.append([maxf(c.s - reach, 0.0), minf(c.s + reach, t.s[-1]), g])
	for t: int in _spans:  # the two halves of Central Avenue share one crossing
		var list: Array = _spans[t]
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var out: Array = []
		for s: Array in list:
			if not out.is_empty() and s[0] < out[-1][1] + 3.0:
				out[-1][1] = maxf(out[-1][1], s[1])
			else:
				out.append(s)
		_spans[t] = out


func _span_at(t: int, s: float, more := 0.0) -> Array:
	for e: Array in _spans.get(t, []):
		if s > e[0] - more and s < e[1] + more:
			return e
	return []


func _put(kind: String, p: Vector2, y: float, front: Vector2, seed_ := -1.0, wear := 0.55, tilt := 0.0) -> void:
	if _b._plan and kind in ["line_pole", "signal_mast", "signal_bridge", "tie_pile", "no_trespass", "relay_box", "cabinet"] and _b._plan.under(p, 2.0):
		return  # under a viaduct
	var z := Vector3(front.x, 0, front.y)
	var basis := Basis(Vector3.UP.cross(z), Vector3.UP, z)
	if tilt != 0.0:
		basis = basis * Basis(Vector3(cos(p.x), 0, sin(p.x)).normalized(), tilt)
	_gear.append([kind, Transform3D(basis, Vector3(p.x, y, p.y)), Color(seed_ if seed_ >= 0.0 else fposmod(p.x * 0.137 + p.y * 0.071, 1.0), 14.0 + 32.0 * 14.0, wear, 0.0)])


func _free(p: Vector2, r: float, tracks_m := 2.6) -> bool:
	var n: Array = line.nearest(p.x, p.y, tracks_m, false)
	return n.is_empty() and line.road_edge(p) > r


func _ground(p: Vector2) -> float:
	return _b._field.sample(p.x, p.y)


func _plan_gear() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 227
	for g: Dictionary in _groups:
		_guard(g, rng)
	_points(rng)
	# signals of the map; the ones over the track become one bridge
	var src := DataLoader.load_json(str(line.cfg.source))
	var seen: Array[Vector2] = []
	for el: Dictionary in src.get("elements", []):
		var tags: Dictionary = el.get("tags", {})
		if el.get("type", "") != "node" or str(tags.get("railway", "")) != "signal":
			continue
		var p: Vector2 = _b._proj.to_local(float(el.lat), float(el.lon))
		var n: Array = line.nearest(p.x, p.y, 8.0, false)
		if n.is_empty() or not _b._grid.area_rect().has_point(p):
			continue
		var over := str(tags.get("railway:signal:position", "")) == "overhead"
		if over and seen.any(func(q: Vector2) -> bool: return q.distance_to(p) < 14.0):
			continue
		var here: Array = line.at(n[0], n[1])
		var dir: Vector2 = here[1]
		var side := -dir.orthogonal()  # right of the track's direction
		if str(tags.get("railway:signal:direction", "")) == "backward":
			dir = -dir
		if over:
			seen.append(p)
			var q := _outside(p, side, 3.4)
			_put("signal_bridge", q, _ground(q), dir if (q - p).dot(dir.orthogonal()) < 0.0 else -dir)
			continue
		var at := p + side * 3.0
		if not line.nearest(at.x, at.y, 2.7, false).is_empty():
			at = p - side * 3.0
		if line.nearest(at.x, at.y, 2.7, false).is_empty() and not seen.any(func(q: Vector2) -> bool: return q.distance_to(at) < 3.0):
			seen.append(at)
			_put("signal_mast", at, _ground(at), -dir)
	# along the main line: mileposts, poles, whistle posts, signs, heaps of old ties
	var mid: Dictionary = line.tracks[1]
	var mile0 := 0.0
	for i in mid.pts.size():
		if mid.pts[i].x > 259.0:
			mile0 = mid.s[i]
			break
	for k in range(-3, 4):
		var s := mile0 + k * 1609.34
		if s > 20.0 and s < mid.s[-1] - 20.0:
			var a: Array = line.at(1, s)
			var q: Vector2 = _outside(a[0], (a[1] as Vector2).orthogonal(), 3.2)
			_put("mile%d" % (190 - k), q, _ground(q), a[1])
	var s := 60.0
	while s < mid.s[-1] - 30.0:
		var a: Array = line.at(1, s)
		var north: Vector2 = (a[1] as Vector2).orthogonal()
		var q: Vector2 = _outside(a[0], north, 7.0) + north * rng.randf_range(-0.4, 0.4)
		if rng.randf() < 0.86 and not _in_wreck(q.x) and _free(q, 3.5) and line.bridge_at(q.x, q.y).is_empty():
			_put("line_pole", q, _ground(q), a[1], rng.randf(), 0.5, deg_to_rad(rng.randf_range(0.5, 5.0) if rng.randf() < 0.85 else rng.randf_range(9.0, 17.0)))
		s += rng.randf_range(42.0, 50.0)
	s = 140.0
	while s < mid.s[-1] - 60.0:
		var a: Array = line.at(1, s)
		var sd: Vector2 = (a[1] as Vector2).orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var q: Vector2 = _outside(a[0], sd, 4.6)
		if not _in_wreck(q.x) and _free(q, 5.0, 3.6) and line.bridge_at(q.x, q.y).is_empty():
			var kind: String = ["tie_pile", "no_trespass", "relay_box", "tie_pile", "no_trespass"][rng.randi_range(0, 4)]
			_put(kind, q, _ground(q), (a[1] as Vector2).rotated(rng.randf_range(-0.25, 0.25)) if kind == "tie_pile" else sd, rng.randf())
		s += rng.randf_range(190.0, 330.0)
	for g: Dictionary in _groups:
		if not g.tracks.has(1):
			continue
		for d: float in [-420.0, 420.0]:
			var x: Array = line.at(1, line.nearest(g.at.x, g.at.y, 30.0, false)[1] if line.nearest(g.at.x, g.at.y, 30.0, false)[0] == 1 else 0.0)
			var n: Array = line.on_track(1, line._index_near(mid, g.at), g.at)
			x = line.at(1, n[1] + d)
			var q: Vector2 = _outside(x[0], (x[1] as Vector2).orthogonal() * signf(d), 3.3)
			if _free(q, 4.0):
				_put("whistle_post", q, _ground(q), x[1])
	for b: Dictionary in line.cfg.bridges:
		_bridge(b)


# The first free place outside all the tracks beside p on this side, `gap` metres from the last one.
func _outside(p: Vector2, side: Vector2, gap: float) -> Vector2:
	var q := p + side * gap
	for i in 30:
		if line.nearest(q.x, q.y, gap - 0.1, false).is_empty():
			break
		q += side * 0.5
	return q


# Gates, flashers, crossbucks and the hut of one crossing: on the right hand side for who comes along the road.
func _guard(g: Dictionary, rng: RandomNumberGenerator) -> void:
	var big: bool = str(g.kind) in ["primary", "secondary", "tertiary"]
	var main: bool = g.tracks.has(0) or g.tracks.has(1)
	var lo := INF
	var hi := -INF
	for u: float in g.u:
		lo = minf(lo, u)
		hi = maxf(hi, u)
	for d: float in [1.0, -1.0]:
		var v: Vector2 = g.dir * d
		var u := lo if d > 0.0 else -hi
		var right := Vector2(-v.y, v.x)
		var p: Vector2 = g.at + v * (u - 4.7) + right * (float(g.half) + 1.3)
		if line.road_edge(p) < -float(g.wide) + float(g.half) + 0.4 or not line.nearest(p.x, p.y, 2.7, false).is_empty():
			continue
		var kind := "crossbuck"
		if big and main:
			kind = ["gate_up", "gate_snapped", "gate_up", "flasher"][rng.randi_range(0, 3)]
			if str(g.name).begins_with("5th"):
				kind = "gate_snapped" if d > 0.0 else "gate_up"
		elif big or main:
			kind = "flasher" if big else "crossbuck"
		_put(kind, p, _ground(p), -v, rng.randf(), 0.55)
		if str(g.name).begins_with("5th") and d < 0.0:  # the one that still has power from somewhere
			_gear[-1][2].a = 4.0
		if big and d > 0.0:
			var at: Vector2 = g.at + v * (u - 7.5) + right * (float(g.wide) + 4.5)
			var q := _outside(at, -v, 4.0)
			if _free(q, 2.5, 3.4):
				_put("cabinet" if main else "relay_box", q, _ground(q), v, rng.randf())
	if main and not big:
		pass


# Where a side track leaves another: a stand or a motor beside the points; where one just ends: a buffer stop.
func _points(rng: RandomNumberGenerator) -> void:
	for t in line.tracks.size():
		var tr: Dictionary = line.tracks[t]
		if tr.kind != "side":
			continue
		for e: int in [0, 1]:
			var i: int = 0 if e == 0 else tr.pts.size() - 1
			var p: Vector2 = tr.pts[i]
			var inward: Vector2 = (tr.pts[mini(i + 3, tr.pts.size() - 1)] if e == 0 else tr.pts[maxi(i - 3, 0)]) - p
			var n: Array = line.nearest(p.x, p.y, 1.2, false, t)
			if n.is_empty():
				if _b._grid.area_rect().grow(-6.0).has_point(p) and _b._water and not _b._water.is_water(p):
					_put("bumper", p + inward.normalized() * 1.9, tr.y[i], -inward.normalized(), rng.randf())
				continue
			var other: Dictionary = line.tracks[n[0]]
			var way: Vector2 = tr.pts[mini(i + 12, tr.pts.size() - 1)] if e == 0 else tr.pts[maxi(i - 12, 0)]
			var off: Array = line.on_track(n[0], line._index_near(other, way), way)
			var dir: Vector2 = line.at(n[0], n[1])[1]
			var side: Vector2 = -dir.orthogonal() * (-1.0 if off[2] > 0.0 else 1.0)  # away from where the other track goes
			if not line.nearest(p.x + side.x * 2.3, p.y + side.y * 2.3, 1.9, false).is_empty():
				side = -side
			if not line.nearest(p.x + side.x * 2.6, p.y + side.y * 2.6, 1.9, false).is_empty() or line.road_edge(p) < 3.0:
				continue
			var kind := "switch_motor" if other.kind == "main" else "switch_stand"
			_put(kind, p, n[4], Vector2(-side.y, side.x), rng.randf())


func _bridge(b: Dictionary) -> void:
	for t in 3:
		var tr: Dictionary = line.tracks[t]
		var x := (float(b.x0) + float(b.x1)) * 0.5
		var i := 0
		while i < tr.pts.size() - 2 and tr.pts[i + 1].x < x:
			i += 1
		var a: Array = line.at(t, tr.s[i])
		_put("girder_deck", a[0], a[2], a[1], 0.31 + t * 0.2, 0.75)
		for e: float in [-1.0, 1.0]:  # walls that hold the bank beside the outer tracks
			if t == 1:
				continue
			var out: Vector2 = (a[1] as Vector2).orthogonal() * (1.0 if t == 0 else -1.0)
			var q: Vector2 = a[0] + a[1] * e * 14.0 + out * 3.0
			_put("wing_wall", q, a[2], (out + a[1] * e * 0.55).normalized(), 0.4)


# --- before the plants: weeds between the ties, and what is not laid ----------------------------------------------------------------------------------

func plan_batch() -> void:
	for t in line.tracks.size():
		var tr: Dictionary = line.tracks[t]
		var off := PackedByteArray()
		off.resize(tr.pts.size())
		for i in tr.pts.size():
			var p: Vector2 = tr.pts[i]
			if not _b._in_map(p) and not _b._in_map(p + Vector2(3, 3)) and not _b._in_map(p - Vector2(3, 3)):
				off[i] = 1
				continue
			if tr.kind == "old":
				if not line.nearest(p.x, p.y, 3.6, false).is_empty() or _b._on_a_road(p) or not _b._clear_of_buildings(p, 1.2) or _b._water.is_water(p) or _b._no_plant.any(func(r: Rect2) -> bool: return r.has_point(p)):
					off[i] = 1
			else:
				var n: Array = line.nearest(p.x, p.y, 0.4, false, t)
				if not n.is_empty() and n[0] < t and n[3] < 0.32:
					off[i] = 1
		if tr.kind == "old":  # no scraps shorter than 14 m
			var from := 0
			for i in off.size() + 1:
				if i == off.size() or off[i] == 1:
					if i - from < 7:
						for k in range(from, i):
							off[k] = 1
					from = i + 1
		_skip[t] = off


func weeds() -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4227
	var noise := FastNoiseLite.new()
	noise.seed = 27
	noise.frequency = 1.0 / 60.0
	var n := 0
	for t in line.tracks.size():
		var tr: Dictionary = line.tracks[t]
		var share: float = {"main": 0.15, "side": 0.55, "old": 1.5}[tr.kind]
		for i in tr.pts.size() - 1:
			if _skip[t][i] == 1 or not line.bridge_at(tr.pts[i].x, tr.pts[i].y).is_empty():
				continue
			var grown := share * clampf(0.55 + 1.1 * noise.get_noise_2d(tr.pts[i].x, tr.pts[i].y), 0.05, 1.6)
			var dir: Vector2 = (tr.pts[i + 1] - tr.pts[i]).normalized()
			while grown > 0.0:
				if rng.randf() < grown:
					var u := rng.randf_range(-3.3, 3.3)
					var p: Vector2 = tr.pts[i] + dir * rng.randf_range(0.0, 2.0) + dir.orthogonal() * u
					if _b._in_map(p) and line.road_edge(p) > 0.3 and _mostly_alone(p, t, absf(u)):
						var y := _bed_y(t, absf(u), tr.y[i])
						var r := rng.randf()
						var cell: Dictionary = _b._cells[_b._grid.cell_of(Vector3(p.x, 0, p.y))]
						if tr.kind != "main" and r < (0.10 if tr.kind == "side" else 0.22):
							_add(cell.rail_veg, _b._veg, "tall_grass", rng, p, y - 0.12, 0.75)
						elif tr.kind == "old" and r < 0.27:
							_add(cell.rail_veg, _b._veg, _b._tree_kind(rng, "bush"), rng, p, y - 0.1, 0.7)
						else:
							_add(cell.rail_clutter, _b._clutter, "rail_weeds", rng, p, y - 0.03, 1.0)
						n += 1
				grown -= 1.0
	return n


# Chain-link fence beside the main line where railway.json "fences" says, with gaps where somebody cut it. The panels are the map's own (data/art/clutter.json).
func fences() -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 727
	var n := 0
	var wide: float = _b._clutter.kinds.fence_panel.meshes[0].get_aabb().size.x
	for f: Dictionary in line.cfg.get("fences", []):
		var mid: Dictionary = line.tracks[1]
		var s := 0.0
		var hole := 0
		while s < mid.s[-1]:
			var a: Array = line.at(1, s)
			s += wide
			if a[0].x < float(f.x0) or a[0].x > float(f.x1):
				continue
			hole -= 1
			if hole < -3 and rng.randf() < 0.07:
				hole = rng.randi_range(1, 3)
			var q: Vector2 = a[0] + (a[1] as Vector2).orthogonal() * float(f.side) * float(f.off)
			if hole > 0 or not _b._in_map(q) or not _free(q, 1.5, 3.2) or not _b._clear_of_buildings(q, 0.5) or _b._on_carriageway(q, 0.6):
				continue
			var cell: Dictionary = _b._cells[_b._grid.cell_of(Vector3(q.x, 0, q.y))]
			cell.rail_clutter.append(["fence_panel", 0, Vector3(q.x, _ground(q) - 0.05, q.y), _b._yaw_x(a[1]) + deg_to_rad(rng.randf_range(-2.0, 2.0)), 1.0])
			cell.rail_clutter.append(["fence_post", 0, Vector3(q.x, _ground(q) - 0.05, q.y) - Vector3(a[1].x, 0, a[1].y) * wide * 0.5, 0.0, 1.0])
			cell.rail_clutter.append(["_box", 0, Vector3(q.x, _ground(q) + 1.2, q.y), _b._yaw_x(a[1]), Vector3(wide, 2.4, 0.1)])
			n += 1
	return n


static func _add(list: Array, builder: Object, kind: String, rng: RandomNumberGenerator, p: Vector2, y: float, size: float) -> void:
	if not builder.kinds.has(kind):
		return
	var sr: Vector2 = builder.scale_range(kind)
	list.append([kind, rng.randi_range(0, builder.kinds[kind].meshes.size() - 1), Vector3(p.x, y, p.y), rng.randf() * TAU, rng.randf_range(sr.x, sr.y) * size])


func _mostly_alone(p: Vector2, t: int, u: float) -> bool:
	var n: Array = line.nearest(p.x, p.y, 3.0, false, t)
	return n.is_empty() or n[3] > u


func _bed_y(t: int, u: float, top: float) -> float:
	if line.tracks[t].kind == "old":
		return top - 0.03 - maxf(u - 1.4, 0.0) * 0.22
	return top - 0.19 if u < 1.85 else top - 0.19 - (u - 1.85) * 0.49


# What other builders put on the tracks goes (yard fences, scenes, litter bins ...); the railway's own weeds and fences come in.
func sweep(cell: Dictionary) -> void:
	for key: String in ["veg", "clutter"]:
		cell[key] = (cell[key] as Array).filter(func(e: Array) -> bool:
			var p := Vector2(e[2].x, e[2].z)
			if str(e[0]) != "_box":
				return line.nearest(p.x, p.y, 2.4, false).is_empty()
			var l := (e[4] as Vector3).x * 0.5
			var d := Vector2(cos(float(e[3])), -sin(float(e[3])))
			var n := maxi(1, ceili(l / 1.5))
			for k in range(-n, n + 1):
				var q := p + d * l * k / n
				if not line.nearest(q.x, q.y, 1.9, false).is_empty():
					return false
			return true)
		cell[key].append_array(cell["rail_" + key])


# --- one cell ----------------------------------------------------------------------------------------------------------------------------------------

func add_cell(root: Node3D, rect: Rect2) -> void:
	var holder := Node3D.new()
	holder.name = "Rail"
	var body := StaticBody3D.new()
	body.name = "RailBody"
	var faces := PackedVector3Array()
	var beds := {"RailBed": _st(), "RailOld": _st()}
	var ties := {}      # "kind|bx|bz" -> [Transform3D, Color]
	var joints: Array = []
	var rails: Array[SurfaceTool] = [_st(), _st(), _st(), _st()]
	for t in line.tracks.size():
		if (line.tracks[t].box as Rect2).grow(6.0).intersects(rect):
			_track(t, rect, beds, ties, joints, rails, faces)
	_pads(rect, holder, faces)
	for k: String in beds:
		var st: SurfaceTool = beds[k]
		if st.get_aabb().size == Vector3.ZERO:
			continue
		st.index()
		_mesh_node(holder, k, st.commit(), BED, 0.0, false)
	for i in 4:
		_mesh_node(holder, "Rails%d" % i, rails[i].commit(), STEEL, RAILS_M, false)
	for k: String in ties:
		var kind := k.get_slice("|", 0)
		_multi(holder, "Ties_" + k.replace("|", "_"), kind, "near", ties[k], TIES_M, false)
		holder.get_child(-1).set_meta("range_m", 0.0)  # range_boost.gd leaves them alone: thousands of pieces, and the bed paints its own from here on
	if not joints.is_empty():
		_multi(holder, "Joints", "joint", "near", joints, 60.0, false)
	var kinds := {}
	for e: Array in _gear:
		var o: Vector3 = (e[1] as Transform3D).origin
		if not rect.has_point(Vector2(o.x, o.z)) or e[0] == "":
			continue
		if not str(e[0]) in ["girder_deck", "wing_wall"] and not _b._clear_of_buildings(Vector2(o.x, o.z), 0.6):
			continue
		if not kinds.has(e[0]):
			kinds[e[0]] = []
		kinds[e[0]].append([e[1], e[2]])
	for kind: String in kinds:
		var small: bool = _shape[kind].tris[0] < 100
		for e: Array in kinds[kind]:
			_solid(body, kind, e[0])
		var far: float = {"line_pole": 420.0, "girder_deck": 900.0, "signal_bridge": 700.0, "signal_mast": 380.0, "wing_wall": 500.0}.get(kind, 260.0)
		_multi(holder, kind, kind, "near", kinds[kind], far if small else 60.0, true)
		if not small:
			_multi(holder, kind + "_mid", kind, "mid", kinds[kind], far, true, 60.0)
	if not faces.is_empty():
		var c := CollisionShape3D.new()
		c.name = "Shape"
		var mesh := ConcavePolygonShape3D.new()
		mesh.backface_collision = true
		var mid := Vector3(rect.get_center().x, 0, rect.get_center().y)
		for i in faces.size():
			faces[i] = ((faces[i] - mid) * 1024.0).round() / 1024.0
		mesh.set_faces(faces)
		c.shape = mesh
		c.position = mid
		body.add_child(c)
	if body.get_child_count() > 0:
		holder.add_child(body)
	else:
		body.free()
	if holder.get_child_count() > 0:
		root.add_child(holder)
	else:
		holder.free()


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _mesh_node(holder: Node3D, nm: String, mesh: ArrayMesh, mat: String, far: float, shadow: bool) -> void:
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = load(mat)
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far > 0.0:
		mi.visibility_range_end = far
		mi.visibility_range_end_margin = 12.0
	holder.add_child(mi)


func _multi(holder: Node3D, nm: String, kind: String, lod: String, list: Array, far: float, shadow: bool, from := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = load("res://assets/rail/%s_%s.res" % [kind, lod])
	mm.instance_count = list.size()
	var mid := Vector3.ZERO
	for e: Array in list:
		mid += (e[0] as Transform3D).origin / list.size()
	mid = mid.round()
	for i in list.size():
		var xf: Transform3D = list[i][0]
		xf.origin -= mid
		mm.set_instance_transform(i, xf)
		mm.set_instance_custom_data(i, list[i][1])
	var n := MultiMeshInstance3D.new()
	n.name = nm
	n.multimesh = mm
	n.position = mid
	n.visibility_range_begin = from
	n.visibility_range_end = far
	n.visibility_range_end_margin = 6.0
	if not shadow:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(n)


func _solid(body: StaticBody3D, kind: String, xf: Transform3D) -> void:
	var s: Dictionary = _shape.get(kind, {})
	if s.has("solid"):
		var c := CollisionShape3D.new()
		var h := float(s.solid[1])
		if s.solid.size() == 2 and float(s.solid[0]) < 1.0:
			var cyl := CylinderShape3D.new()
			cyl.radius = float(s.solid[0]) * 0.5
			cyl.height = h
			c.shape = cyl
		else:
			var box := BoxShape3D.new()
			box.size = Vector3(s.solid[0], h, s.solid[2] if s.solid.size() > 2 else 0.5)
			c.shape = box
		c.transform = Transform3D(xf.basis.orthonormalized(), xf * Vector3(0, h * 0.5, 0))
		c.name = "%s%d" % [kind, body.get_child_count()]
		body.add_child(c)
	for b: Array in s.get("boxes", []):
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(b[3], b[4], b[5])
		c.shape = box
		c.transform = Transform3D(xf.basis.orthonormalized(), xf * Vector3(b[0], b[1], b[2]))
		c.name = "%s%d" % [kind, body.get_child_count()]
		body.add_child(c)


# Distance to the next track on each side (INF = none within 7.6 m) at sample i of track t: [left, right]; right = -dir.orthogonal().
func _beside(t: int, i: int, dir: Vector2) -> Array:
	var p: Vector2 = line.tracks[t].pts[i]
	var out := [INF, INF]
	for o in line.tracks.size():
		if o == t or line.tracks[o].kind == "old" or not (line.tracks[o].box as Rect2).grow(8.0).has_point(p):
			continue
		var n: Array = line.on_track(o, line._index_near(line.tracks[o], p), p)
		if n[3] > 7.6 or n[3] < 0.02:
			continue
		var q: Vector2 = line.at(o, n[1])[0]
		if absf((q - p).dot(dir)) > 1.6 + n[3] * 0.3:
			continue
		var k := 1 if (q - p).dot(-dir.orthogonal()) > 0.0 else 0
		if n[3] < out[k]:
			out[k] = n[3]
	return out


# One track's share of this cell.
func _track(t: int, rect: Rect2, beds: Dictionary, ties: Dictionary, joints: Array, rails: Array[SurfaceTool], faces: PackedVector3Array) -> void:
	var tr: Dictionary = line.tracks[t]
	var old: bool = tr.kind == "old"
	var kind := 0.0 if tr.kind == "main" else (2.0 if old else 1.0)
	var st: SurfaceTool = beds["RailOld" if old else "RailBed"]
	var skip: PackedByteArray = _skip.get(t, PackedByteArray())
	var n: int = tr.pts.size()
	var rows := {}
	var i := 0
	while i < n - 1:
		var mid: Vector2 = (tr.pts[i] + tr.pts[i + 1]) * 0.5
		if not rect.has_point(mid) or (skip.size() > 0 and skip[i] == 1):
			i += 1
			continue
		var gone: bool = not line.bridge_at(mid.x, mid.y).is_empty()
		if not gone:
			for k in [i, i + 1]:
				if not rows.has(k):
					rows[k] = _section(t, k, old)
			_bed_piece(st, rows[i], rows[i + 1], tr, i, kind, _is_torn(t, tr.pts[i].x))
		if not old:
			_solid_piece(faces, t, i, rows, gone)
		i += 1
	if old:
		_old_ties(t, rect, skip, ties)
		return
	_ties(t, rect, skip, ties, joints)
	_rail(t, rect, skip, rails)


# Cross section at sample k: [Vector3 points from left to right, their offsets, how far down the slope 0..1].
func _section(t: int, k: int, old: bool) -> Array:
	var tr: Dictionary = line.tracks[t]
	var dir: Vector2 = (tr.pts[mini(k + 1, tr.pts.size() - 1)] - tr.pts[maxi(k - 1, 0)]).normalized()
	var right := -dir.orthogonal()
	var p: Vector2 = tr.pts[k]
	var top: float = tr.y[k]
	var off := PackedFloat32Array()
	var y := PackedFloat32Array()
	var down := PackedFloat32Array()
	if old:
		var j := 0.35 * sin(tr.s[k] * 0.31 + t) + 0.2 * sin(tr.s[k] * 1.1)
		for e: Array in [[-2.7 - j, -0.42, 1.0], [-1.45, -0.10, 0.45], [0.0, -0.07, 0.3], [1.45, -0.10, 0.45], [2.7 + j, -0.42, 1.0]]:
			off.append(e[0])
			down.append(e[2])
			var q := p + right * float(e[0])
			y.append(_ground(q) + (0.13 if absf(e[0]) < 2.0 else -0.12))
	else:
		var b := _beside(t, k, dir)
		var toe := float(line.cfg.bed.toe_m) + 0.28 * sin(tr.s[k] * 0.53 + t * 2.0) + 0.16 * sin(tr.s[k] * 1.7)
		var left: Array = []
		var rgt: Array = []
		for s in 2:
			var d: float = b[s] * 0.5
			var list: Array = left if s == 0 else rgt
			if d < 1.95:
				list.append([d, -0.19, 0.0])  # the other track's bed takes over; this one goes on 1.5 cm lower, for where that one ends
				list.append([1.96, -0.205, 0.0])
				list.append([toe, -float(line.cfg.bed.toe_drop_m), 1.0])
			else:  # two beds that run into each other, less and less the farther apart they lie
				var free := smoothstep(2.9, 3.8, d)
				list.append([1.9, -0.19, 0.0])
				list.append([minf(d, toe), lerpf(-0.19 - (minf(d, 3.8) - 1.9) * 0.16, -float(line.cfg.bed.toe_drop_m), free), lerpf(0.12, 1.0, free)])
				if free < 1.0:  # down into the ground under the other bed, for where that one ends
					list.append([minf(d, toe) + 1.7, -float(line.cfg.bed.toe_drop_m), 1.0])
		left.reverse()
		for e: Array in left:
			off.append(-e[0]); y.append(top + e[1]); down.append(e[2])
		off.append(0.0); y.append(top - 0.195); down.append(0.0)
		for e: Array in rgt:
			off.append(e[0]); y.append(top + e[1]); down.append(e[2])
	var pts := PackedVector3Array()
	for j in off.size():
		var q := p + right * off[j]
		pts.append(Vector3(q.x, y[j], q.y))
	return [pts, off, down]


func _bed_piece(st: SurfaceTool, a: Array, b: Array, tr: Dictionary, i: int, kind: float, torn: bool) -> void:
	var noise := clampf(0.5 + 0.5 * sin(tr.s[i] * 0.021 + tr.pts[0].x) * cos(tr.s[i] * 0.0087), 0.0, 1.0)
	var grown: float = {"main": 0.10 + 0.22 * noise, "side": 0.42 + 0.35 * noise, "old": 0.80 + 0.2 * noise}[tr.kind]
	var na: int = a[0].size()
	var nb: int = b[0].size()
	var ia := 0
	var ib := 0
	while ia < na - 1 or ib < nb - 1:  # zip two rows that may have different numbers of points
		var use_a := ib == nb - 1 or (ia < na - 1 and float(a[1][ia + 1]) - float(b[1][ib + 1]) <= 0.0)
		var t3: Array = [[a, ia, tr.s[i]], [b, ib, tr.s[i + 1]], [a, ia + 1, tr.s[i]] if use_a else [b, ib + 1, tr.s[i + 1]]]
		if use_a:
			ia += 1
		else:
			ib += 1
		var v: Array[Vector3] = []
		for q: Array in t3:
			v.append(q[0][0][q[1]])
		var nrm := (v[1] - v[0]).cross(v[2] - v[0])
		if nrm.length_squared() < 1e-9:
			continue
		var order := [0, 1, 2] if nrm.y < 0.0 else [0, 2, 1]
		for k: int in order:
			var q: Array = t3[k]
			var down: float = q[0][2][q[1]]
			var off: float = q[0][1][q[1]]
			st.set_normal(Vector3(0, 1, 0) if down < 0.5 else (Vector3(v[k].x, 0, v[k].z) - _axis(tr, i)).normalized() * 0.45 + Vector3(0, 0.89, 0))
			st.set_uv(Vector2(off, q[2]))
			st.set_uv2(Vector2(kind, down))
			st.set_color(Color(grown, 1.0 if torn else 0.0, noise, 1.0))
			st.add_vertex(v[k])


static func _axis(tr: Dictionary, i: int) -> Vector3:
	return Vector3(tr.pts[i].x, 0, tr.pts[i].y)


# Solid ground of 2 m of track: bed, low ramps over the rails; flat panels on crossings.
func _solid_piece(faces: PackedVector3Array, t: int, i: int, rows: Dictionary, on_bridge: bool) -> void:
	var tr: Dictionary = line.tracks[t]
	var cut := [0.0, 1.0]
	for e: Array in _spans.get(t, []):
		for s: float in [e[0], e[1]]:
			if s > tr.s[i] + 0.05 and s < tr.s[i + 1] - 0.05:
				cut.append((s - tr.s[i]) / (tr.s[i + 1] - tr.s[i]))
	cut.sort()
	for c in cut.size() - 1:
		var s0 := lerpf(tr.s[i], tr.s[i + 1], cut[c])
		var s1 := lerpf(tr.s[i], tr.s[i + 1], cut[c + 1])
		var cross := not _span_at(t, (s0 + s1) * 0.5).is_empty()
		var prof: Array = []
		if not cross and _is_torn(t, tr.pts[i].x) and rows.has(i):
			for k: int in rows[i][1].size():
				prof.append([rows[i][1][k], (rows[i][0][k] as Vector3).y - float(tr.y[i]) + 0.01])
		elif cross:
			prof = [[-1.95, -0.05], [-1.42, -0.004], [1.42, -0.004], [1.95, -0.05]]
		else:
			var ends: Array = [-1.9, 1.9]
			if not on_bridge and rows.has(i):
				ends = [rows[i][1][0], rows[i][1][-1]]
				for k: int in rows[i][1].size():
					if rows[i][1][k] < -0.01:  # the left side from outside in
						prof.append([rows[i][1][k], (rows[i][0][k] as Vector3).y - float(tr.y[i]) + 0.018])
			else:
				prof.append([-2.2, -0.172])
			for g: float in [-GAUGE, GAUGE]:
				for r: Array in [[g - HUMP_RUN, -0.172], [g - 0.04, -0.172 + HUMP], [g + 0.04, -0.172 + HUMP], [g + HUMP_RUN, -0.172]]:
					if r[0] > ends[0] + 0.02 and r[0] < ends[1] - 0.02 and (prof.is_empty() or r[0] > prof[-1][0]):
						prof.append(r)
			if not on_bridge and rows.has(i):
				for k: int in rows[i][1].size():
					if rows[i][1][k] > prof[-1][0] + 0.01:
						prof.append([rows[i][1][k], (rows[i][0][k] as Vector3).y - float(tr.y[i]) + 0.018])
			else:
				prof.append([2.2, -0.172])
		var a: Array = line.at(t, s0)
		var b: Array = line.at(t, s1)
		if c == 0:
			a[1] = _dir_at(tr, i)
		if c == cut.size() - 2:
			b[1] = _dir_at(tr, i + 1)
		var ra: Vector2 = -(a[1] as Vector2).orthogonal()
		var rb: Vector2 = -(b[1] as Vector2).orthogonal()
		for k in prof.size() - 1:
			var p0 := _at_off(a, ra, prof[k])
			var p1 := _at_off(a, ra, prof[k + 1])
			var q0 := _at_off(b, rb, prof[k])
			var q1 := _at_off(b, rb, prof[k + 1])
			for tri: Array in [[p0, q0, q1], [p0, q1, p1]]:
				var up: float = ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).y
				faces.append(tri[0])
				faces.append(tri[1] if up < 0.0 else tri[2])
				faces.append(tri[2] if up < 0.0 else tri[1])


static func _dir_at(tr: Dictionary, k: int) -> Vector2:
	return (tr.pts[mini(k + 1, tr.pts.size() - 1)] - tr.pts[maxi(k - 1, 0)]).normalized()


static func _at_off(at: Array, right: Vector2, e: Array) -> Vector3:
	var p: Vector2 = at[0] + right * float(e[0])
	return Vector3(p.x, float(at[2]) + float(e[1]), p.y)


# From where to where along the track it lies in this square (a little more is fine).
static func _inside(tr: Dictionary, rect: Rect2) -> Vector2:
	var box := rect.grow(4.0)
	var out := Vector2(INF, -INF)
	for i: int in tr.pts.size():
		if box.has_point(tr.pts[i]):
			out = Vector2(minf(out.x, tr.s[i]), maxf(out.y, tr.s[i]))
	return out if out.x < INF else Vector2.ZERO


func _ties(t: int, rect: Rect2, skip: PackedByteArray, ties: Dictionary, joints: Array) -> void:
	var tr: Dictionary = line.tracks[t]
	var wood: bool = tr.kind != "main"
	var pitch := 0.50 if wood else 0.61
	var rng := RandomNumberGenerator.new()
	var part := _inside(tr, rect)
	for j in range(int(part.x / pitch), mini(int(part.y / pitch) + 1, int(tr.s[-1] / pitch))):
		var s := (j + 0.5) * pitch
		var a: Array = line.at(t, s)
		var p: Vector2 = a[0]
		if not rect.has_point(p):
			continue
		var i := clampi((tr.s as PackedFloat32Array).bsearch(s) - 1, 0, tr.pts.size() - 2)
		if skip.size() > 0 and skip[i] == 1:
			continue
		if not _span_at(t, s, 0.25).is_empty():
			continue
		rng.seed = hash(Vector2i(t, j))
		var torn := _is_torn(t, p.x)
		if torn and rng.randf() < 0.45:
			continue
		var kind := "tie_wood" if wood else "tie_concrete"
		var dir: Vector2 = a[1]
		var right := -dir.orthogonal()
		var width := 1.0
		var shift := 0.0
		if not line.bridge_at(p.x, p.y).is_empty():
			kind = "tie_wood"
		else:  # through a switch one long tie carries both tracks
			var b := _beside(t, i, dir)
			var d := minf(b[0], b[1])
			if d < 2.75:
				var side := -1.0 if b[0] < b[1] else 1.0
				var q: Vector2 = p + right * side * d
				var other: Array = line.nearest(q.x, q.y, 0.6, false, t)
				if not other.is_empty() and other[0] < t:
					continue
				kind = "tie_wood"
				width = (d + 2.6) / 2.6
				shift = side * d * 0.5
		var z := Vector3(dir.x, 0, dir.y).rotated(Vector3.UP, deg_to_rad(rng.randf_range(-1.3, 1.3) if kind == "tie_wood" else rng.randf_range(-0.3, 0.3)))
		var at := p + right * shift
		if torn:
			at += Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
			z = z.rotated(Vector3.UP, rng.randf_range(-1.2, 1.2))
		var basis := Basis(Vector3.UP.cross(z) * width, Vector3.UP, z)
		if torn:
			basis = basis * Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.22))
		var key := "%s|%d|%d" % [kind, floori(p.x / 64.0), floori(p.y / 64.0)]
		if not ties.has(key):
			ties[key] = []
		ties[key].append([Transform3D(basis, Vector3(at.x, float(a[2]) + (rng.randf_range(0.02, 0.16) if torn else (rng.randf_range(-0.012, 0.0) if wood else 0.0)), at.y)), Color(rng.randf(), 0.0, rng.randf_range(0.4, 0.9), 0.0)])
		if wood and j % 24 == 0:
			joints.append([Transform3D(Basis(Vector3.UP.cross(Vector3(dir.x, 0, dir.y)), Vector3.UP, Vector3(dir.x, 0, dir.y)), Vector3(p.x, a[2], p.y)), Color(rng.randf(), 0, 0.7, 0)])


# What is left of the ties on a bed whose rails are gone.
func _old_ties(t: int, rect: Rect2, skip: PackedByteArray, ties: Dictionary) -> void:
	var tr: Dictionary = line.tracks[t]
	var rng := RandomNumberGenerator.new()
	var part := _inside(tr, rect)
	for j in range(int(part.x / 0.55), mini(int(part.y / 0.55) + 1, int(tr.s[-1] / 0.55))):
		rng.seed = hash(Vector2i(t + 500, j))
		var s := (j + 0.5) * 0.55
		var clump := 0.5 + 0.5 * sin(s * 0.09 + t) * sin(s * 0.031 + t * 3.0)
		if rng.randf() > 0.10 + 0.42 * clump:
			continue
		var a: Array = line.at(t, s)
		var i := clampi((tr.s as PackedFloat32Array).bsearch(s) - 1, 0, tr.pts.size() - 2)
		if not rect.has_point(a[0]) or skip.is_empty() or skip[i] == 1:
			continue
		var z := Vector3(a[1].x, 0, a[1].y).rotated(Vector3.UP, deg_to_rad(rng.randf_range(-9, 9) if rng.randf() < 0.85 else rng.randf_range(-60, 60)))
		var p: Vector2 = a[0] + (a[1] as Vector2).orthogonal() * rng.randf_range(-0.25, 0.25)
		var x := Vector3.UP.cross(z)
		var basis := Basis(x * rng.randf_range(0.45, 1.0), Vector3.UP, z) * Basis(Vector3.BACK, deg_to_rad(rng.randf_range(-3, 3)))
		var key := "tie_old|%d|%d" % [floori(p.x / 64.0), floori(p.y / 64.0)]
		if not ties.has(key):
			ties[key] = []
		ties[key].append([Transform3D(basis, Vector3(p.x, _ground(p) + 0.13 + 0.172 - 0.01 - rng.randf() * 0.07, p.y)), Color(rng.randf(), 0.0, 1.0, 0.0)])


# Two rails swept along the track, points only where it bends or climbs.
func _rail(t: int, rect: Rect2, skip: PackedByteArray, rails: Array[SurfaceTool]) -> void:
	var tr: Dictionary = line.tracks[t]
	var n: int = tr.pts.size()
	var i := 0
	while i < n - 1:
		if not rect.has_point((tr.pts[i] + tr.pts[i + 1]) * 0.5) or (skip.size() > 0 and skip[i] == 1) or _is_torn(t, tr.pts[i].x):
			i += 1
			continue
		var j := i + 1
		while j < n - 1 and j - i < 12 and rect.has_point((tr.pts[j] + tr.pts[j + 1]) * 0.5) and not (skip.size() > 0 and skip[j] == 1) and not _is_torn(t, tr.pts[j].x) and _straight(tr, i, j + 1):
			j += 1
		var a := [tr.pts[i], _dir_at(tr, i), tr.y[i]]
		var b := [tr.pts[j], _dir_at(tr, j), tr.y[j]]
		var c: Vector2 = tr.pts[i]
		var q := (1 if c.x > rect.get_center().x else 0) + (2 if c.y > rect.get_center().y else 0)
		for g: float in [-GAUGE, GAUGE]:
			_rail_piece(rails[q], a, b, g, tr.s[i], tr.s[j])
		i = j


static func _straight(tr: Dictionary, a: int, b: int) -> bool:
	for k in range(a + 1, b):
		var u: float = float(k - a) / (b - a)
		if (tr.pts[k] as Vector2).distance_to((tr.pts[a] as Vector2).lerp(tr.pts[b], u)) > 0.012 or absf(float(tr.y[k]) - lerpf(tr.y[a], tr.y[b], u)) > 0.006:
			return false
	return true


static func _rail_piece(st: SurfaceTool, a: Array, b: Array, g: float, s0: float, s1: float) -> void:
	var ra: Vector2 = -(a[1] as Vector2).orthogonal()
	var rb: Vector2 = -(b[1] as Vector2).orthogonal()
	var mat := 3.0 / 255.0
	for k in SECTION.size() - 1:
		var p: Array = SECTION[k]
		var q: Array = SECTION[k + 1]
		var p0 := _at_off(a, ra, [g + p[0], p[1]])
		var p1 := _at_off(a, ra, [g + q[0], q[1]])
		var q0 := _at_off(b, rb, [g + p[0], p[1]])
		var q1 := _at_off(b, rb, [g + q[0], q[1]])
		var e := Vector2(q[0] - p[0], q[1] - p[1]).normalized()
		var nn := Vector2(-e.y, e.x)  # outward: the section runs clockwise from the left foot over the head
		var nrm := Vector3(ra.x * nn.x, nn.y, ra.y * nn.x)
		var head := 1.0 if k in [5, 6, 7] else 0.0
		var ao0 := clampf(0.50 + (float(p[1]) + 0.172) * 3.2, 0.0, 1.0)
		var ao1 := clampf(0.50 + (float(q[1]) + 0.172) * 3.2, 0.0, 1.0)
		var quad := [[p0, ao0, s0], [q0, ao0, s1], [q1, ao1, s1], [p0, ao0, s0], [q1, ao1, s1], [p1, ao1, s0]]
		if (q0 - p0).cross(q1 - p0).dot(nrm) > 0.0:
			quad.reverse()
		for v: Array in quad:
			st.set_normal(nrm)
			st.set_uv(Vector2(v[2], 0.0))
			st.set_uv2(Vector2(head, 0.0))
			st.set_color(Color(v[1], 0.2, 0.0, mat))
			st.add_vertex(v[0])


# Crossing panels between and beside the rails, and asphalt for who walks across beside the road.
func _pads(rect: Rect2, holder: Node3D, faces: PackedVector3Array) -> void:
	var panels := {}
	for t: int in _spans:
		for e: Array in _spans[t]:
			var g: Dictionary = e[2]
			var n := ceili((e[1] - e[0]) / 2.44)
			var from: float = (e[0] + e[1]) * 0.5 - n * 1.22
			var kind := "panel_concrete" if str(g.kind) in ["primary", "secondary", "tertiary"] else ("panel_rubber" if g.kind == "residential" else "panel_timber")
			for k in n:
				var a: Array = line.at(t, from + (k + 0.5) * 2.44)
				if not rect.has_point(a[0]):
					continue
				var z := Vector3(a[1].x, 0, a[1].y)
				if not panels.has(kind):
					panels[kind] = []
				panels[kind].append([Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(a[0].x, a[2], a[0].y)), Color(fposmod(k * 0.37 + t * 0.13, 1.0), 0, 0.6, 0)])
	for kind: String in panels:
		_multi(holder, "Panels_" + kind, kind, "near", panels[kind], 70.0, false)
		_multi(holder, "PanelsFar_" + kind, kind, "mid", panels[kind], 220.0, false, 70.0)
	var st := _st()
	for g: Dictionary in _groups:
		if not rect.grow(30.0).has_point(g.at) or not str(g.kind) in ["primary", "secondary", "tertiary", "residential"]:
			continue
		var lo: float = g.u.min() - 5.5
		var hi: float = g.u.max() + 5.5
		var side := (g.dir as Vector2).orthogonal()
		for sgn: float in [-1.0, 1.0]:
			var u := lo
			while u < hi:
				var u1 := minf(u + 1.4, hi)
				var c: Vector2 = g.at + g.dir * (u + u1) * 0.5 + side * sgn * (g.half + g.wide) * 0.5
				if rect.has_point(c) and _own_side(g, c):
					var v: Array[Vector3] = []
					for q: Array in [[u, g.half - 0.05], [u1, g.half - 0.05], [u1, g.wide], [u, g.wide]]:
						var p: Vector2 = g.at + g.dir * float(q[0]) + side * sgn * float(q[1])
						var near: Array = line.nearest(p.x, p.y, 1.9, false)
						v.append(Vector3(p.x, (near[4] - 0.03) if not near.is_empty() else _ground(p) + 0.075, p.y))
					if (v[1] - v[0]).cross(v[2] - v[0]).y > 0.0:
						v.reverse()
					for k in [0, 1, 2, 0, 2, 3]:
						st.set_normal(Vector3.UP)
						st.set_uv(Vector2(v[k].x, v[k].z))
						st.set_uv2(Vector2(0.3, 0))
						st.set_color(Color(0.95, 0, 0, 13.0 / 255.0))
						st.add_vertex(v[k])
						faces.append(v[k])
				u = u1
	_mesh_node(holder, "RailPads", st.commit(), STEEL, 200.0, false)


# Is c beside this road and not on the other half of a divided one?
func _own_side(g: Dictionary, c: Vector2) -> bool:
	for o: Dictionary in _groups:
		if o != g and absf((c - o.at as Vector2).cross(o.dir)) < float(o.half) + 0.2 and absf((c - o.at as Vector2).dot(o.dir)) < 30.0:
			return false
	return true


# The strip in the light far cell: ballast colour, a little over the coarse ground.
func far(st: SurfaceTool, rect: Rect2) -> void:
	for t in line.tracks.size():
		var tr: Dictionary = line.tracks[t]
		if tr.kind == "old" or t in [0, 2] or not (tr.box as Rect2).grow(8.0).intersects(rect):
			continue
		var w := 9.4 if tr.kind == "main" else 2.6
		var n: int = tr.pts.size()
		var i := 0
		while i < n - 1:
			var j := mini(i + 12, n - 1)
			var c: Vector2 = tr.pts[(i + j) / 2]
			if rect.has_point(c):
				var v: Array[Vector3] = []
				for e: Array in [[i, -w], [j, -w], [j, w], [i, w]]:
					var p: Vector2 = tr.pts[e[0]] - _dir_at(tr, e[0]).orthogonal() * float(e[1])
					v.append(Vector3(p.x, float(tr.y[e[0]]) + (0.25 if tr.kind == "main" else 0.18), p.y))
				if (v[1] - v[0]).cross(v[2] - v[0]).y > 0.0:
					v.reverse()
				for k in [0, 1, 2, 0, 2, 3]:
					st.set_color(FAR_COLOR)
					st.set_normal(Vector3.UP)
					st.add_vertex(v[k])
			i = j
