# RoadGrade - D-221: the even bed every road lies on. Bare elevation data (4 m pixels, crowns, ditches, noise) used to be
# read at every road corner by itself, so where strips and round joints overlap their surfaces stood up to 28 cm apart
# and the motorcycle crashed into the edge. Here every carriageway gets a sample each 2 m: mean height over its width and an
# even slope across; any point near a road takes the weighted mean of the planes of the samples round it (Gauss, `sigma_m`).
# That is one smooth surface: strips, joints, curbs, sidewalks and crossing streets all meet on it. It reaches
# over the sidewalks and then fades into the natural ground within `fade_m`. Used by HeightField.grade in build_cells.gd.
# Under a bridge deck (bridge_decks.gd) the ground stays natural, but never comes through it.
# Tuning: data/art/streets.json "grade". Pure. Depends on: HeightField (natural heights), road_net.gd (the ways).
extends RefCounted

const GRID := 8.0
const STEP := 2.0

var reach := 16.0          # m: how far from a centre line a sample counts at all
var _sigma := 4.5
var _fade := 6.0
var _cross := 0.06         # most slope across the road
var _hash := {}            # Vector2i -> PackedInt32Array of samples
var _x := PackedFloat32Array()
var _z := PackedFloat32Array()
var _h := PackedFloat32Array()
var _gx := PackedFloat32Array()   # slope of the sample's plane
var _gz := PackedFloat32Array()
var _r := PackedFloat32Array()    # half width of all paving there
var _end := {}                    # sample -> [point, direction]: past this line (a deck starts there) the bed ends within 2 m
var _decks: RefCounted            # BridgeDecks
var _memo := {}
var _plan: RefCounted           # ViaductPlan, null = none


# ways: RoadNet.read(). natural: Callable (x, z) -> height. area: only what is needed for this part of the map.
func _init(ways: Array, natural: Callable, tuning: Dictionary, walk_kinds: Array, walk_m: float, area: Rect2, decks: RefCounted) -> void:
	_decks = decks
	_plan = decks._plan
	_sigma = float(tuning.sigma_m)
	_fade = float(tuning.fade_m)
	_cross = float(tuning.max_cross_slope)
	var lead := float(tuning.lead_m)
	var near := area.grow(reach * 2.0)
	for w: Dictionary in ways:
		_add_way(w, natural, near, lead, float(w.half) + (float(w.get("walk_m", walk_m)) if w.kind in walk_kinds else 1.0))


func _add_way(w: Dictionary, natural: Callable, area: Rect2, lead: float, wide: float) -> void:
	var at := PackedVector2Array()
	var pts: PackedVector2Array = w.pts
	for s in pts.size() - 1:
		var n := maxi(1, ceili(pts[s].distance_to(pts[s + 1]) / STEP))
		for k in n:
			at.append(pts[s].lerp(pts[s + 1], float(k) / n))
	at.append(pts[-1])
	var mean := PackedFloat32Array()
	var cross := PackedFloat32Array()
	var on := PackedByteArray()
	var half: float = w.half
	for i in at.size():
		var here := area.has_point(at[i])
		on.append(int(here))
		if not here:
			mean.append(0.0)
			cross.append(0.0)
			continue
		var side := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized().orthogonal()
		var sum := 0.0
		var tilt := 0.0
		for o: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var p := at[i] + side * o * half
			var h: float = natural.call(p.x, p.y)
			sum += h
			tilt += o * h
		mean.append(sum / 5.0)
		cross.append(clampf(tilt / (2.5 * half), -_cross, _cross))
	var stop := {}  # sample -> [point, direction] of the deck end next to it
	if _decks.by_way.has(w.id):
		var along := 0.0
		for i in at.size():
			if i > 0:
				along += at[i].distance_to(at[i - 1])
			for d: Dictionary in _decks.by_way[w.id]:
				if along > d.s0 + (-0.01 if d.has("before") else 0.01) and along < d.s1 + (0.01 if d.has("after") else -0.01):  # D-227 a deck that goes on into another one has no ground at that end
					on[i] = 0
				elif along > d.s0 - 14.0 and along <= d.s0 + 0.01:
					stop[i] = [d.at[0], (d.at[1] - d.at[0]).normalized()]
				elif along < d.s1 + 14.0 and along >= d.s1 - 0.01:
					stop[i] = [d.at[-1], (d.at[-2] - d.at[-1]).normalized()]
	var win := maxi(1, roundi(lead / STEP))  # samples to each side for the slopes
	for i in at.size():
		if on[i] == 0:
			continue
		var a := maxi(0, i - win)
		var b := mini(at.size() - 1, i + win)
		for k in range(i, a - 1, -1):  # not across a deck or the edge of the area
			if on[k] == 0:
				a = k + 1
				break
		for k in range(i, b + 1):
			if on[k] == 0:
				b = k - 1
				break
		var dir := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized()
		var way := 0.0
		for k in range(a, b):
			way += at[k].distance_to(at[k + 1])
		var along := (mean[b] - mean[a]) / way if way > 0.1 else 0.0
		var c := 0.0
		for k in range(a, b + 1):
			c += cross[k]
		c /= b - a + 1
		var g := dir * along + dir.orthogonal() * c
		var id := _x.size()
		_x.append(at[i].x)
		_z.append(at[i].y)
		_h.append(mean[i])
		_gx.append(g.x)
		_gz.append(g.y)
		_r.append(wide)
		if stop.has(i):
			_end[id] = stop[i]
		var key := Vector2i(floori(at[i].x / GRID), floori(at[i].y / GRID))
		if not _hash.has(key):
			_hash[key] = PackedInt32Array()
		_hash[key].append(id)


# The ground at (x, z) once the roads are levelled; h = the natural height there.
func height(x: float, z: float, h: float) -> float:
	var r := _road(x, z)
	if r.y > 0.0:
		h = lerpf(h, r.x, r.y)
	if _decks.all.is_empty():
		return h
	var d: Variant = _decks.over(Vector2(x, z), 2.0)
	if d == null:
		return h
	if d[0].way.get("foot", false) and minf(d[0].at[0].distance_to(Vector2(x, z)), d[0].at[-1].distance_to(Vector2(x, z))) < 1.6:
		return h  # D-227 the path arrives here
	if r.y > 0.99 and absf(h - float(d[1])) < 0.5:  # D-222 the road beside the deck or at its very end lies as high as the deck
		var at: PackedVector2Array = d[0].at
		var p := Vector2(x, z)
		if d[2] > float(d[0].half) - 0.5 or absf((p - at[0]).dot((at[1] - at[0]).normalized())) < 0.3 \
				or absf((p - at[-1]).dot((at[-1] - at[-2]).normalized())) < 0.3:
			return h
	return minf(h, d[1] - 0.12)


# (height of the road bed, how much it counts 0..1)
func _road(x: float, z: float) -> Vector2:
	var whole := x == roundf(x) and z == roundf(z)  # the terrain grid asks for the same points again and again
	var key := Vector2i(int(x), int(z))
	if whole and _memo.has(key):
		return _memo[key]
	var sum := 0.0
	var all := 0.0
	var edge := INF
	var most := reach * reach
	var k := -0.5 / (_sigma * _sigma)
	var cut := exp(most * k)
	var gx := floori(x / GRID)
	var gz := floori(z / GRID)
	for cz in range(gz - 2, gz + 3):
		for cx in range(gx - 2, gx + 3):
			var list: Variant = _hash.get(Vector2i(cx, cz))
			if list == null:
				continue
			for i: int in list:
				var dx := x - _x[i]
				var dz := z - _z[i]
				var d2 := dx * dx + dz * dz
				if d2 >= most:
					continue
				var w := exp(d2 * k) - cut
				var far := sqrt(d2) - _r[i]
				if _end.has(i):
					var past := (Vector2(x, z) - (_end[i][0] as Vector2)).dot(_end[i][1]) * 3.0
					if past >= _fade:
						continue
					far = maxf(far, past)
					w *= 1.0 - smoothstep(0.0, _fade, past)
				var y := _h[i] + _gx[i] * dx + _gz[i] * dz
				if _plan and not _plan.fits(Vector2(x, z), y):  # D-227 a street at the foot of a ramp, or the ramp over it
					continue
				edge = minf(edge, far)
				all += w
				sum += w * y
	var out := Vector2.ZERO
	if all > 0.0 and edge < _fade:
		out = Vector2(sum / all, 1.0 - smoothstep(0.0, _fade, edge))
	if whole:
		_memo[key] = out
	return out


func forget() -> void:
	_memo.clear()
