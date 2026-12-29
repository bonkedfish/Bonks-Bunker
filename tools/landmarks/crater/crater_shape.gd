# CraterShape - D-224 C: the form of the bomb crater, pure (no nodes): how far the ground at (x, z) lies above or below the natural field, what it is made of
# there (burnt, fused to glass, worn track), which 16 m squares of the map it owns, and which plants near it are gone. One place for everybody: the
# builder of the landmark's ground (crater_ground.gd), build_cells.gd (clears()), and carve_crater.gd. x, z = metres from the crater's middle, which
# lies on the map's 16 m grid. Numbers: data/landmarks/bomb_crater.json "shape". Depends on: nothing.
class_name CraterShape
extends RefCounted

const SQUARE := 16.0        # m: the crater owns whole squares of the far terrain's grid, so near and far cells get the same hole
const PATH_GRID := 8.0

var map := Vector2.ZERO
var cut_r := 116.0          # inside: the crater's own ground material; outside: the field's, with scorched patches over it
var _profile: PackedVector2Array
var _reach := 150.0
var _edge := 16.0
var _keep := PackedVector2Array()
var _seed := 0
var _tracks: Array = []     # {half, fade, pts: PackedVector3Array (x, h, z), hash: Vector2i -> PackedInt32Array}
var _pads: Array = []       # {at, r, fade, h}: level places (the camp, the overlook)
var _own := {}              # Vector2i (square, counted from the middle) -> true


func _init(d: Dictionary) -> void:
	map = Vector2(d.map[0], d.map[1])
	var s: Dictionary = d.shape
	_seed = int(s.seed)
	_reach = float(s.reach_m)
	_edge = float(s.edge_fade_m)
	cut_r = float(s.cut_r)
	for p: Array in s.profile:
		_profile.append(Vector2(p[0], p[1]))
	for p: Array in s.keep_out:
		_keep.append(Vector2(p[0], p[1]))
	_pads = s.pads
	for t: Dictionary in s.paths:
		_tracks.append(_track(t))
	var n := ceili(_reach / SQUARE)
	for z in range(-n, n):
		for x in range(-n, n):
			var r := Rect2(Vector2(x, z) * SQUARE, Vector2.ONE * SQUARE)
			var near := Vector2.ZERO.clamp(r.position, r.end)
			if near.length() < _reach - 4.0 and not _touches_keep(r):
				_own[Vector2i(x, z)] = true


func _touches_keep(r: Rect2) -> bool:
	var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	return not Geometry2D.intersect_polygons(q, _keep).is_empty()


# --- what belongs to it --------------------------------------------------------------------------------------------

func owns(x: float, z: float) -> bool:
	return _own.has(Vector2i(floori(x / SQUARE), floori(z / SQUARE)))


# The owned squares as rows [x0, z0, x1, z1]: landmarks.json "ground_holes".
func rects() -> Array:
	var out: Array = []
	var n := ceili(_reach / SQUARE)
	for z in range(-n, n):
		var from := 9999
		for x in range(-n, n + 1):
			if _own.has(Vector2i(x, z)):
				from = mini(from, x)
			elif from != 9999:
				out.append([from * SQUARE, z * SQUARE, x * SQUARE, (z + 1) * SQUARE])
				from = 9999
	return out


# Metres from the outer line of the owned squares (0 on it or outside), up to `most`.
func inside_m(x: float, z: float, most := 40.0) -> float:
	if not owns(x, z):
		return 0.0
	var best := most
	var c := Vector2i(floori(x / SQUARE), floori(z / SQUARE))
	var p := Vector2(x, z)
	var n := ceili(most / SQUARE)
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var k := c + Vector2i(dx, dz)
			if not _own.has(k):
				var lo := Vector2(k) * SQUARE
				best = minf(best, p.distance_to(p.clamp(lo, lo + Vector2.ONE * SQUARE)))
	return best


func near_keep(x: float, z: float, m: float) -> bool:
	var p := Vector2(x, z)
	if Geometry2D.is_point_in_polygon(p, _keep):
		return true
	for i in _keep.size():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, _keep[i], _keep[(i + 1) % _keep.size()])) < m:
			return true
	return false


# Is a plant or prop that stood here gone? All of them near the crater, fewer and fewer farther out.
func clears(x: float, z: float) -> bool:
	if owns(x, z):
		return true
	var r := sqrt(x * x + z * z)
	if r > _reach + 62.0:
		return false
	return _hash(x * 3.1, z * 3.1) > smoothstep(_reach + 2.0, _reach + 62.0, r)


# --- height --------------------------------------------------------------------------------------------------------

# Metres above (+) or below the natural field.
func offset(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	if r > _reach + 2.0:
		return 0.0
	var a := atan2(z, x)
	var h := _wild(x, z, r, a)
	for p: Dictionary in _pads:
		var d := Vector2(x - float(p.at[0]), z - float(p.at[1])).length()
		if d < float(p.r) + float(p.fade):
			h = lerpf(float(p.h), h, smoothstep(float(p.r), float(p.r) + float(p.fade), d))
	for t: Dictionary in _tracks:
		var hit := _on_track(t, x, z)
		if hit.y > 0.0:
			h = lerpf(h, hit.x, hit.y)
	if r > 96.0:  # down to the field exactly at the outer line
		h *= smoothstep(0.0, _edge, inside_m(x, z, _edge))
	return h


func _wild(x: float, z: float, r: float, a: float) -> float:
	var rr := r / (1.0 + 0.045 * sin(a * 2.0 + 0.7) + 0.03 * sin(a * 3.0 + 2.1) + 0.018 * sin(a * 5.0 + 4.0))
	var wall := smoothstep(30.0, 50.0, r) * (1.0 - smoothstep(94.0, 104.0, r))
	rr += (_fbm(x / 15.0, z / 15.0) - 0.5) * 7.0 * smoothstep(26.0, 52.0, r) * (1.0 - smoothstep(104.0, 130.0, r))
	var gully := absf(_noise(cos(a) * 9.0 + 40.0, sin(a) * 9.0) * 2.0 - 1.0)       # water has cut into the walls since
	rr += (0.35 - gully) * 3.2 * wall
	var h := _table(rr)
	if wall > 0.0:  # layers of earth stand out as small steps
		var step := 1.45 + 0.5 * _noise(x / 40.0, z / 40.0)
		var f := h / step
		var benched := (floorf(f) + smoothstep(0.25, 0.75, f - floorf(f))) * step
		h = lerpf(h, benched, 0.55 * wall)
		h += (_noise(x / 2.3, z / 2.3) - 0.5) * 0.55 * wall
	var floor_in := 1.0 - smoothstep(40.0, 52.0, r)
	h += (_fbm(x / 9.0 + 9.0, z / 9.0) - 0.5) * 0.7 * floor_in * smoothstep(14.0, 24.0, r)
	if r > 92.0:  # clods thrown out in rays
		var ray := _noise(cos(a) * 11.0 + 7.0, sin(a) * 11.0 + 3.0)
		var out := smoothstep(92.0, 104.0, r) * (1.0 - smoothstep(130.0, 150.0, r))
		h += ((_fbm(x / 7.0, z / 7.0) - 0.45) * 2.2 + (ray - 0.5) * 2.6 * smoothstep(100.0, 112.0, r)) * out
		h = maxf(h, 0.05 * out)
	return h


func _table(r: float) -> float:
	if r <= _profile[0].x:
		return _profile[0].y
	for i in range(1, _profile.size()):
		if r <= _profile[i].x:
			var k := (r - _profile[i - 1].x) / (_profile[i].x - _profile[i - 1].x)
			return lerpf(_profile[i - 1].y, _profile[i].y, k)
	return 0.0


# --- the ways down ------------------------------------------------------------------------------------------------

func _track(t: Dictionary) -> Dictionary:
	var at := PackedVector3Array()  # deg, r, h
	for p: Array in t.at:
		at.append(Vector3(p[0], p[1], p[2]))
	var pts := PackedVector3Array()
	for i in at.size() - 1:
		var n := maxi(2, ceili((at[i].y * absf(deg_to_rad(at[i + 1].x - at[i].x)) + absf(at[i + 1].y - at[i].y)) / 0.8))
		for k in n:
			var q := at[i].cubic_interpolate(at[i + 1], at[maxi(i - 1, 0)], at[mini(i + 2, at.size() - 1)], float(k) / n)
			q.z = lerpf(at[i].z, at[i + 1].z, float(k) / n)
			pts.append(Vector3(cos(deg_to_rad(q.x)) * q.y, q.z, sin(deg_to_rad(q.x)) * q.y))
	var e := at[-1]
	pts.append(Vector3(cos(deg_to_rad(e.x)) * e.y, e.z, sin(deg_to_rad(e.x)) * e.y))
	for turns in 3:  # no kinks in the slope
		var was := pts.duplicate()
		for i in range(4, pts.size() - 4):
			var sum := 0.0
			for j in range(-4, 5):
				sum += was[i + j].y
			pts[i].y = sum / 9.0
	var hash_ := {}
	for i in pts.size():
		var k := Vector2i(floori(pts[i].x / PATH_GRID), floori(pts[i].z / PATH_GRID))
		if not hash_.has(k):
			hash_[k] = PackedInt32Array()
		hash_[k].append(i)
	return {"id": str(t.id), "half": float(t.half), "fade": float(t.fade), "pts": pts, "hash": hash_}


# (height of the track, how much it counts) at a place.
func _on_track(t: Dictionary, x: float, z: float) -> Vector2:
	var reach: float = t.half + t.fade
	var best := reach * reach
	var id := -1
	var sum := 0.0        # height: mean of the samples round it, so the two legs of a bend run into each other
	var all := 0.0
	var soft: float = -0.5 / (t.half * t.half * 0.5)
	var c := Vector2i(floori(x / PATH_GRID), floori(z / PATH_GRID))
	var pts: PackedVector3Array = t.pts
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for i: int in (t.hash as Dictionary).get(c + Vector2i(dx, dz), PackedInt32Array()):
				var d := (pts[i].x - x) * (pts[i].x - x) + (pts[i].z - z) * (pts[i].z - z)
				if d < best:
					best = d
					id = i
				if d < reach * reach:
					var w := exp(d * soft)
					sum += w * pts[i].y
					all += w
	if id < 0:
		return Vector2.ZERO
	var d := sqrt(best)
	var wide: float = t.half * (0.85 + 0.35 * _noise(x / 6.0 + 50.0, z / 6.0))
	return Vector2((sum / all if all > 0.0001 else pts[id].y) + (_noise(x / 3.0, z / 3.0) - 0.5) * 0.16, 1.0 - smoothstep(wide, wide + t.fade, d))


# Metres from the edge of the nearest way down (0 on it).
func off_track(x: float, z: float) -> float:
	var best := INF
	for t: Dictionary in _tracks:
		for p: Vector3 in t.pts:
			best = minf(best, Vector2(p.x - x, p.z - z).length() - float(t.half))
	return maxf(best, 0.0)


func track_points(id: String) -> PackedVector3Array:
	for t: Dictionary in _tracks:
		if t.id == id:
			return t.pts
	return PackedVector3Array()


# --- what the ground is made of ------------------------------------------------------------------------------------

# r burnt (0 = the field as it was, 1 = black), g fused to glass, b worn track, a loose rubble. 0..1 each.
func stuff(x: float, z: float) -> Color:
	var r := sqrt(x * x + z * z)
	var n := _fbm(x / 12.0 + 3.0, z / 12.0)
	var burnt := 1.0 - smoothstep(118.0, 150.0, r + (n - 0.5) * 34.0)
	var glass := 1.0 - smoothstep(34.0, 60.0, r + (n - 0.5) * 26.0)
	glass = maxf(glass, 0.8 * smoothstep(0.66, 0.74, _fbm(x / 8.0 + 60.0, z / 8.0)) * (1.0 - smoothstep(70.0, 108.0, r)))
	var track := 0.0
	for t: Dictionary in _tracks:
		track = maxf(track, _on_track(t, x, z).y)
	var loose := smoothstep(0.45, 0.62, _fbm(x / 6.0 + 21.0, z / 6.0 + 5.0)) * smoothstep(20.0, 30.0, r)
	return Color(burnt, glass * (1.0 - track * 0.75), track, loose * (1.0 - track))


# --- noise --------------------------------------------------------------------------------------------------------

func _hash(x: float, z: float) -> float:
	var v := sin(x * 127.1 + z * 311.7 + _seed) * 43758.5453
	return v - floorf(v)


func _noise(x: float, z: float) -> float:
	var ix := floorf(x)
	var iz := floorf(z)
	var fx := x - ix
	var fz := z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	return lerpf(lerpf(_hash(ix, iz), _hash(ix + 1.0, iz), fx), lerpf(_hash(ix, iz + 1.0), _hash(ix + 1.0, iz + 1.0), fx), fz)


func _fbm(x: float, z: float) -> float:
	return _noise(x, z) * 0.55 + _noise(x * 2.1 + 5.2, z * 2.1 + 1.3) * 0.28 + _noise(x * 4.3 + 9.1, z * 4.3 + 7.7) * 0.17
