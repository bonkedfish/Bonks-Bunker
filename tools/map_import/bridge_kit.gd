# BridgeKit - D-227: what a bridge is built of, besides its road: kerbs and walkways, concrete parapets with a steel rail (wire fence over the railway),
# the slab, steel or concrete girders with cross frames, piers with round columns, caps and crash walls, abutments with bearings, ramps between
# panelled retaining walls, joints, drain pipes, reflector posts. One mesh per material and map cell; the small things (rails, cross frames, bolts) are one
# mesh more that is only drawn near. Solid: deck, parapets, underside, walls and piers, much simpler than what is drawn. Far away: far().
# Colours come per piece from the vertex colour (shaders/worn_tint.gdshader), so all bridges share two materials (plus the wire).
# Offline only. Depends on: bridge_decks.gd (heights, mitres, open sides), viaduct_plan.gd, CraterMesh (shape tools), WornMaterials.
extends RefCounted

const Pen := preload("res://tools/landmarks/crater/crater_mesh.gd")
const ViaductPlan := preload("res://tools/map_import/viaduct_plan.gd")

const KERB := 0.15
const WALL := 0.85          # parapet over the walkway
const THICK := 0.30
const RAIL := 1.22          # top of the steel rail over the walkway
const FENCE := 2.7          # top of the wire over the tracks
const EDGE := 0.45          # depth of the edge beam
const SLAB := 0.32          # underside of the slab
const PANEL := Vector2(1.95, 1.5)   # retaining wall panels
const MAST_M := 42.0
const FINE_M := 170.0       # small steel is drawn this far

const CONCRETE := Color(0.50, 0.485, 0.45)
const PARAPET := Color(0.55, 0.535, 0.49)
const GREY_STEEL := Color(0.46, 0.47, 0.46)

var hard := PackedVector3Array()
var walls: Array = []        # [middle of a piece of wall, to the right along it, out of it, its height, its length]: room for graffiti and rust (build_cells.gd _tag_bridges)
var pen: Pen
var _d: RefCounted           # BridgeDecks
var _ground: Callable        # (x, z) -> height
var _rng := RandomNumberGenerator.new()


func _init(decks: RefCounted, ground: Callable) -> void:
	_d = decks
	_ground = ground
	pen = Pen.new()


# Everything of deck d whose steps have their middle inside rect. lift: the road's surface over its bed.
func add(d: Dictionary, rect: Rect2, clear: Callable) -> void:
	var lift := float(d.get("lift", 0.08))
	var open: Array = _d.open_sides(d)
	var n: int = d.at.size() - 1
	for i in n:
		if not rect.has_point((d.at[i] + d.at[i + 1]) * 0.5):
			continue
		_rng.seed = hash([d.way.id, i, 227])
		if d.way.get("foot", false):
			_foot_step(d, i, lift)
		else:
			_step(d, i, lift, open)
		var fill: bool = _d.filled(d, i)
		if d.has("v") and i > 0 and fill != _d.filled(d, i - 1):
			_front(d, i, open, not fill)
		if i == 0 and not d.has("before"):
			_end(d, 0, lift, open)
		if i == n - 1 and not d.has("after"):
			_end(d, n, lift, open)
	if d.get("v") != null and _steel(d) and not d.has("no_masts"):
		_masts(d, rect, open)
	for e: Array in _stations(d, clear):
		if rect.has_point(d.at[e[0]].lerp(d.at[mini(e[0] + 1, n)], e[1])):
			_pier(d, e, open)


# --- places on the deck --------------------------------------------------------------------------------------------------------------------

# Joint i, off metres to the side (+ = right hand), up metres over the road bed.
func _p(d: Dictionary, i: int, off: float, up: float) -> Vector3:
	var at: Vector2 = d.at[i]
	var dir: Vector2 = (d.at[mini(i + 1, d.at.size() - 1)] - d.at[maxi(i - 1, 0)]).normalized()
	var side: Vector2 = _d.mitre(d, at, dir.orthogonal()) if not (i == 0 and not d.has("before")) and not (i == d.at.size() - 1 and not d.has("after")) else dir.orthogonal()
	var q := at + side * off
	return Vector3(q.x, d.y[i] + d.tilt[i] * off + up, q.y)


func _colour(c: Color, spread := 0.05) -> void:
	var f := 1.0 + _rng.randf_range(-spread, spread)
	pen.col = Color(c.r * f, c.g * f, c.b * f)


# A quad seen from the side `toward`, no edge wear (long faces go on from step to step).
func _face(a: Vector3, b: Vector3, c: Vector3, e: Vector3, toward: Vector3, mat := "stone") -> void:
	var n := (b - a).cross(e - a)
	if n.length_squared() < 1e-8:
		n = (c - b).cross(e - b)
	n = n.normalized()
	var q := [a, b, c, e]
	if n.dot(toward) < 0.0:
		n = -n
		q = [a, e, c, b]
	var s: SurfaceTool = pen.st(mat)
	pen._tan = (q[1] - q[0] as Vector3).normalized() if q[0].distance_to(q[1]) > 0.001 else Vector3.RIGHT
	pen._a = 0.75
	for k: int in [0, 2, 1, 0, 3, 2]:
		pen.vert(s, q[k], n, Vector2.ZERO)
	pen._a = 0.0


# Solid, its front towards `toward`: only what faces up becomes walk map, so layers and undersides face down.
func _solid(a: Vector3, b: Vector3, c: Vector3, e: Vector3, toward := Vector3.ZERO) -> void:
	if toward != Vector3.ZERO and ((b - a).cross(c - a) + (c - a).cross(e - a)).dot(toward) > 0.0:
		hard.append_array([a, c, b, a, e, c])
	else:
		hard.append_array([a, b, c, a, c, e])


# Both: drawn and solid.
func _slab(a: Vector3, b: Vector3, c: Vector3, e: Vector3, toward: Vector3) -> void:
	_face(a, b, c, e, toward)
	_solid(a, b, c, e, toward)


# --- one step of a road bridge ----------------------------------------------------------------------------------------------------------------

func _step(d: Dictionary, i: int, lift: float, open: Array) -> void:
	var half: float = d.half
	var out: float = d.out
	var top := lift + KERB
	var j := i + 1
	var fill: bool = _d.filled(d, i)
	var dep: float = _d.depth(d, i)
	var up := Vector3.UP
	var on: float = (d.along[i] + d.along[j]) * 0.5 if d.has("along") else 0.0
	var fence: bool = d.get("v") != null and ViaductPlan.inside(d.v.get("fence", []), on)
	_solid(_p(d, i, -half, lift), _p(d, j, -half, lift), _p(d, j, half, lift), _p(d, i, half, lift), up)
	var edge := [0.0, 0.0]   # where the slab ends on the left and the right
	for k in 2:
		var g := -1.0 if k == 0 else 1.0
		var dir2: Vector2 = (d.at[j] - d.at[i]).normalized().orthogonal() * g
		var outward := Vector3(dir2.x, 0.0, dir2.y)
		var to: float = open[i][k]
		if to < INF:
			to = minf(to, out)
			_colour(CONCRETE)
			if to > half + 0.05:
				_slab(_p(d, i, half * g, lift - 0.01), _p(d, j, half * g, lift - 0.01), _p(d, j, to * g, lift - 0.01), _p(d, i, to * g, lift - 0.01), up)
			_face(_p(d, i, to * g, lift - 0.03), _p(d, j, to * g, lift - 0.03), _p(d, j, to * g, -EDGE), _p(d, i, to * g, -EDGE), outward)
			edge[k] = to
			continue
		edge[k] = out
		_colour(CONCRETE * 1.08)
		_face(_p(d, i, half * g, lift), _p(d, j, half * g, lift), _p(d, j, half * g, top), _p(d, i, half * g, top), -outward)
		_face(_p(d, i, half * g, top), _p(d, j, half * g, top), _p(d, j, out * g, top), _p(d, i, out * g, top), up)
		_solid(_p(d, i, half * g, top), _p(d, j, half * g, top), _p(d, j, out * g, top), _p(d, i, out * g, top), up)
		_solid(_p(d, i, (half - 0.5) * g, lift), _p(d, j, (half - 0.5) * g, lift), _p(d, j, half * g, top), _p(d, i, half * g, top), up)  # nobody can step up a kerb
		_parapet(d, i, g, outward, top, _gap(d, on, k), fence)
		if fill:
			_retaining(d, i, g, outward)
	if fill:  # nothing walks about inside a filled ramp: solid layers under the road, closer together than a man is high
		var low := minf(_ground.call(d.at[i].x, d.at[i].y), _ground.call(d.at[j].x, d.at[j].y))
		var y := -1.2
		while minf(d.y[i], d.y[j]) + y > low - 0.5:
			_solid(_p(d, i, -edge[0], y), _p(d, j, -edge[0], y), _p(d, j, edge[1], y), _p(d, i, edge[1], y), -up)
			y -= 1.4
		return
	_colour(CONCRETE * 0.80)
	_face(_p(d, i, -edge[0] + 0.2, -SLAB), _p(d, j, -edge[0] + 0.2, -SLAB), _p(d, j, edge[1] - 0.2, -SLAB), _p(d, i, edge[1] - 0.2, -SLAB), -up)
	_solid(_p(d, i, -edge[0], -dep), _p(d, j, -edge[0], -dep), _p(d, j, edge[1], -dep), _p(d, i, edge[1], -dep), -up)
	_girders(d, i, edge, dep)


# Is the parapet on side k gone here? viaducts.json "broken": [middle, 1 = east side / -1 = west, length].
func _gap(d: Dictionary, on: float, k: int) -> bool:
	if d.get("v") == null or not d.v.has("broken"):
		return false
	var b: Array = d.v.broken
	if absf(on - float(b[0])) > float(b[2]) * 0.5:
		return false
	var east: Vector2 = (d.at[-1] - d.at[0]).normalized().orthogonal() * (-1.0 if k == 0 else 1.0)
	return east.x * float(b[1]) > 0.0


func _parapet(d: Dictionary, i: int, g: float, outward: Vector3, top: float, gone: bool, fence: bool) -> void:
	var j := i + 1
	var o: float = d.out
	var up := Vector3.UP
	var a := o + THICK
	_colour(PARAPET, 0.07)
	if gone:  # the wall went over the side with a truck: a stump, bent bars
		_face(_p(d, i, o * g, top), _p(d, j, o * g, top), _p(d, j, a * g, top - 0.06), _p(d, i, a * g, top - 0.06), up)
		_solid(_p(d, i, o * g, top), _p(d, j, o * g, top), _p(d, j, a * g, top), _p(d, i, a * g, top))
		for n in 9:
			var u := (n + 0.5) / 9.0
			var foot := _p(d, i, (o + 0.15) * g, top - 0.05).lerp(_p(d, j, (o + 0.15) * g, top - 0.05), u)
			var tall := _rng.randf_range(0.10, 0.75)
			var bend := outward * _rng.randf_range(0.05, 0.5) * tall + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2)) * tall
			pen.col = Color(0.36, 0.20, 0.13)
			pen.bar(foot, foot + Vector3.UP * tall * 0.6 + bend * 0.35, 0.025, 0.025, "fine")
			pen.bar(foot + Vector3.UP * tall * 0.6 + bend * 0.35, foot + Vector3.UP * tall * 0.75 + bend, 0.025, 0.025, "fine")
	else:
		_face(_p(d, i, o * g, top), _p(d, j, o * g, top), _p(d, j, (o + 0.05) * g, top + WALL), _p(d, i, (o + 0.05) * g, top + WALL), -outward)
		_face(_p(d, i, (o + 0.05) * g, top + WALL), _p(d, j, (o + 0.05) * g, top + WALL), _p(d, j, a * g, top + WALL), _p(d, i, a * g, top + WALL), up)
		_face(_p(d, i, a * g, top + WALL), _p(d, j, a * g, top + WALL), _p(d, j, a * g, top - 0.12), _p(d, i, a * g, top - 0.12), outward)
		var high := top + (FENCE if fence else RAIL)
		_solid(_p(d, i, o * g, top), _p(d, j, o * g, top), _p(d, j, o * g, high), _p(d, i, o * g, high))
		_solid(_p(d, i, a * g, -EDGE), _p(d, j, a * g, -EDGE), _p(d, j, a * g, high), _p(d, i, a * g, high))
		_solid(_p(d, i, o * g, high), _p(d, j, o * g, high), _p(d, j, a * g, high), _p(d, i, a * g, high))
		# a gap between the pieces of wall every other joint
		pen.col = Color(0.10, 0.10, 0.10)
		if i % 2 == 0:
			var along := (_p(d, j, a * g, 0.0) - _p(d, i, a * g, 0.0)).normalized() * 0.025
			for x: Array in [[a + 0.004, outward], [o - 0.004, -outward]]:
				var q := _p(d, i, float(x[0]) * g, top)
				_face(q - along, q + along, q + along + up * WALL, q - along + up * WALL, x[1], "fine")
		_rail(d, i, g, outward, top + WALL, fence)
	# the edge beam stands out a little under the wall, darker where the water runs down
	_colour(CONCRETE * 0.92)
	var b := a + 0.06
	_face(_p(d, i, a * g, top - 0.12), _p(d, j, a * g, top - 0.12), _p(d, j, b * g, top - 0.18), _p(d, i, b * g, top - 0.18), outward + up)
	_face(_p(d, i, b * g, top - 0.18), _p(d, j, b * g, top - 0.18), _p(d, j, b * g, -EDGE), _p(d, i, b * g, -EDGE), outward)
	_colour(CONCRETE * 0.78)
	_face(_p(d, i, b * g, -EDGE), _p(d, j, b * g, -EDGE), _p(d, j, (o - 0.25) * g, -EDGE), _p(d, i, (o - 0.25) * g, -EDGE), -up)
	_face(_p(d, i, (o - 0.25) * g, -EDGE), _p(d, j, (o - 0.25) * g, -EDGE), _p(d, j, (o - 0.5) * g, -SLAB), _p(d, i, (o - 0.5) * g, -SLAB), -up)


func _rail(d: Dictionary, i: int, g: float, outward: Vector3, y: float, fence: bool) -> void:
	var o: float = d.out + 0.17
	var a := _p(d, i, o * g, y)
	var b := _p(d, i + 1, o * g, y)
	var high := (FENCE if fence else RAIL) - WALL
	pen.col = GREY_STEEL * _rng.randf_range(0.8, 1.05)
	for u: float in [0.25, 0.75]:
		var p := a.lerp(b, u)
		pen.bar(p, p + Vector3.UP * high, 0.06, 0.06, "fine")
		pen.bar(p, p + Vector3.UP * 0.02, 0.18, 0.2, "fine")
	for h: float in ([0.12, high * 0.5, high] if fence else [0.17, high]):
		var sag := Vector3.UP * _rng.randf_range(-0.015, 0.01)
		pen.bar(a + Vector3.UP * h, b + Vector3.UP * h + sag, 0.055, 0.07, "fine")
	if fence and _rng.randf() > 0.06:
		_face(a + Vector3.UP * 0.1, b + Vector3.UP * 0.1, b + Vector3.UP * high, a + Vector3.UP * high, outward, "wire")


# A ramp's wall: panels in a running pattern, each its own shade, on a dark back.
func _retaining(d: Dictionary, i: int, g: float, outward: Vector3) -> void:
	var o: float = d.out + 0.24
	var a := _p(d, i, o * g, 0.0)
	var b := _p(d, i + 1, o * g, 0.0)
	var ga: float = _ground.call(a.x, a.z) - 0.6
	var gb: float = _ground.call(b.x, b.z) - 0.6
	var ta := a.y - EDGE + 0.02
	var tb := b.y - EDGE + 0.02
	if maxf(ta - ga, tb - gb) < 0.05:
		return
	ga = minf(ga, ta - 0.02)
	gb = minf(gb, tb - 0.02)
	_solid(Vector3(a.x, ga, a.z), Vector3(b.x, gb, b.z), Vector3(b.x, tb + 0.3, b.z), Vector3(a.x, ta + 0.3, a.z))
	if i % 3 == 1 and minf(ta - _ground.call(a.x, a.z), tb - _ground.call(b.x, b.z)) > 1.9:
		walls.append([Vector3((a.x + b.x) * 0.5, ((ta + tb) * 0.5 + float(_ground.call(a.x, a.z)) + 0.1) * 0.5, (a.z + b.z) * 0.5), outward.cross(Vector3.UP).normalized(), outward, (ta + tb) * 0.5 - float(_ground.call(a.x, a.z)), 7.5])
	pen.col = CONCRETE * 0.32
	var back := -outward * 0.03
	_face(Vector3(a.x, ga, a.z) + back, Vector3(b.x, gb, b.z) + back, Vector3(b.x, tb, b.z) + back, Vector3(a.x, ta, a.z) + back, outward)
	var len := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	var cols := maxi(1, roundi(len / PANEL.x))
	for c in cols:
		var u0 := (c + 0.009) / cols
		var u1 := (c + 0.991) / cols
		var low := lerpf(ga, gb, (u0 + u1) * 0.5)
		var row := floori(low / PANEL.y)  # one grid, level from end to end
		while true:
			var y0 := row * PANEL.y
			row += 1
			var t0 := lerpf(ta, tb, u0)
			var t1 := lerpf(ta, tb, u1)
			if y0 > maxf(t0, t1):
				break
			var y1 := y0 + PANEL.y - 0.035
			_colour(CONCRETE * 0.98, 0.045)
			var p0 := a.lerp(b, u0)
			var p1 := a.lerp(b, u1)
			_face(Vector3(p0.x, minf(y0, t0), p0.z), Vector3(p1.x, minf(y0, t1), p1.z), Vector3(p1.x, minf(y1, t1), p1.z), Vector3(p0.x, minf(y1, t0), p0.z), outward)


# --- girders ---------------------------------------------------------------------------------------------------------------------------------------

func _girder_offs(d: Dictionary, edge: Array) -> PackedFloat32Array:
	var l := -float(edge[0]) + (1.0 if edge[0] > d.half + 0.05 else 0.9)
	var r := float(edge[1]) - (1.0 if edge[1] > d.half + 0.05 else 0.9)
	var n := maxi(1, roundi((r - l) / 2.6))
	var out := PackedFloat32Array()
	for k in n + 1:
		out.append(lerpf(l, r, float(k) / n))
	return out


func _steel(d: Dictionary) -> bool:
	return d.get("v") != null and str(d.v.style) == "steel"


func _paint(d: Dictionary) -> Color:
	var c: Array = d.v.get("paint", [0.36, 0.38, 0.36])
	return Color(c[0], c[1], c[2])


func _girders(d: Dictionary, i: int, edge: Array, dep: float) -> void:
	var j := i + 1
	var offs := _girder_offs(d, edge)
	var dir2: Vector2 = (d.at[j] - d.at[i]).normalized().orthogonal()
	var right := Vector3(dir2.x, 0.0, dir2.y)
	if not _steel(d):
		for o: float in offs:  # concrete beams, wider at the foot
			_colour(CONCRETE * 0.86)
			var w := 0.24
			_face(_p(d, i, o - w, -dep), _p(d, j, o - w, -dep), _p(d, j, o + w, -dep), _p(d, i, o + w, -dep), Vector3.DOWN)
			for g: float in [-1.0, 1.0]:
				_face(_p(d, i, o + w * g, -dep), _p(d, j, o + w * g, -dep), _p(d, j, o + w * g, -dep + 0.16), _p(d, i, o + w * g, -dep + 0.16), right * g)
				_face(_p(d, i, o + w * g, -dep + 0.16), _p(d, j, o + w * g, -dep + 0.16), _p(d, j, o + 0.11 * g, -dep + 0.26), _p(d, i, o + 0.11 * g, -dep + 0.26), right * g + Vector3.UP)
				_face(_p(d, i, o + 0.11 * g, -dep + 0.26), _p(d, j, o + 0.11 * g, -dep + 0.26), _p(d, j, o + 0.11 * g, -SLAB), _p(d, i, o + 0.11 * g, -SLAB), right * g)
		return
	var paint := _paint(d)
	for n in offs.size():
		var o := offs[n]
		_colour(paint, 0.04)
		var f := 0.21
		_face(_p(d, i, o - f, -dep), _p(d, j, o - f, -dep), _p(d, j, o + f, -dep), _p(d, i, o + f, -dep), Vector3.DOWN, "steel")
		for g: float in [-1.0, 1.0]:
			_face(_p(d, i, o + f * g, -dep), _p(d, j, o + f * g, -dep), _p(d, j, o + f * g, -dep + 0.05), _p(d, i, o + f * g, -dep + 0.05), right * g, "steel")
			_face(_p(d, i, o + f * g, -dep + 0.05), _p(d, j, o + f * g, -dep + 0.05), _p(d, j, o, -dep + 0.05), _p(d, i, o, -dep + 0.05), Vector3.UP, "steel")
			_face(_p(d, i, o + 0.012 * g, -dep + 0.05), _p(d, j, o + 0.012 * g, -dep + 0.05), _p(d, j, o + 0.012 * g, -SLAB), _p(d, i, o + 0.012 * g, -SLAB), right * g, "steel")
			_face(_p(d, i, o + 0.17 * g, -SLAB - 0.03), _p(d, j, o + 0.17 * g, -SLAB - 0.03), _p(d, j, o, -SLAB - 0.03), _p(d, i, o, -SLAB - 0.03), Vector3.DOWN, "steel")
		# stiffeners: plates across the web, close together on the outer faces
		for u: float in [0.0, 0.33, 0.67]:
			var end := n == 0 or n == offs.size() - 1
			if not end and u > 0.0:
				continue
			for g: float in [-1.0, 1.0]:
				var a := _p(d, i, o + 0.10 * g, -dep + 0.05).lerp(_p(d, j, o + 0.10 * g, -dep + 0.05), u)
				var b := _p(d, i, o + 0.10 * g, -SLAB).lerp(_p(d, j, o + 0.10 * g, -SLAB), u)
				pen.bar(a, b, 0.025 if absf(right.z) > 0.7 else 0.18, 0.18 if absf(right.z) > 0.7 else 0.025, "fine")
	if i % 2 == 0:  # cross frames
		pen.col = paint * 0.92
		for n in offs.size() - 1:
			var a := _p(d, i, offs[n] + 0.03, 0.0)
			var b := _p(d, i, offs[n + 1] - 0.03, 0.0)
			var lo := Vector3.UP * (-dep + 0.16)
			var hi := Vector3.UP * (-SLAB - 0.14)
			pen.bar(a + lo, b + hi, 0.075, 0.075, "fine")
			pen.bar(a + hi, b + lo, 0.075, 0.075, "fine")
			pen.bar(a + lo, b + lo, 0.09, 0.09, "fine")


# --- piers -----------------------------------------------------------------------------------------------------------------------------------------

# [[step, share of it, column offsets or []]] of the deck's piers: as designed, else about every pier_m where nothing runs below.
func _stations(d: Dictionary, clear: Callable) -> Array:
	var out: Array = []
	if d.get("v") != null:
		for q: Array in d.v.piers:
			for i: int in d.at.size() - 1:
				var a: float = d.along[i]
				var b: float = d.along[i + 1]
				if (float(q[0]) - a) * (float(q[0]) - b) <= 0.0 and a != float(q[0]):
					out.append([i, (float(q[0]) - a) / (b - a), q.slice(1)])
					break
		return out
	if d.way.get("foot", false) and d.at[0].distance_to(d.at[-1]) < 40.0:
		return out
	var every := maxi(1, roundi(float(_d.t.pier_m) / maxf(d.at[0].distance_to(d.at[1]), 0.5)))
	for i in range(every, d.at.size() - 1, every):
		var under: float = d.y[i] - _d.depth(d)
		if under - float(_ground.call(d.at[i].x, d.at[i].y)) > 1.2 and clear.call(d.at[i], float(d.half) * 0.75 + 1.5):
			out.append([i, 0.0, []])
	return out


func _pier(d: Dictionary, e: Array, open: Array) -> void:
	var i: int = e[0]
	var u: float = e[1]
	var sides: Array = [0.0, 0.0]
	for k in 2:
		sides[k] = d.out if open[i][k] == INF else minf(open[i][k], d.out)
	var dep: float = _d.depth(d, i)
	var dir2: Vector2 = (d.at[i + 1] - d.at[i]).normalized()
	var place := func(off: float, up: float) -> Vector3: return _p(d, i, off, up).lerp(_p(d, i + 1, off, up), u)
	var mid: Vector3 = place.call(0.0, -dep)
	var right := (_p(d, i, 1.0, 0.0) - _p(d, i, 0.0, 0.0)).normalized()
	var was: Transform3D = pen.place(Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), mid))
	_rng.seed = hash([d.way.id, i, 7])
	var steel := _steel(d)
	var l := -float(sides[0]) + (0.35 if sides[0] > d.half + 0.05 else 0.04)
	var r := float(sides[1]) - (0.35 if sides[1] > d.half + 0.05 else 0.04)
	var foot: bool = d.way.get("foot", false)
	var deep := 0.45 if foot else (1.25 if steel else 0.85)
	var wide := 0.35 if foot else (0.62 if steel else 0.5)   # half of the cap along the road
	var seat := 0.10 if steel else 0.0
	# the cap: a beam whose underside rises towards its ends
	_colour(CONCRETE)
	var cap := [Vector2(l, -seat), Vector2(l, -seat - deep * 0.55), Vector2(l + minf(1.6, (r - l) * 0.25), -seat - deep), Vector2(r - minf(1.6, (r - l) * 0.25), -seat - deep), Vector2(r, -seat - deep * 0.55), Vector2(r, -seat)]
	for g: float in [-1.0, 1.0]:
		var ring: Array = cap.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, wide * g))
		for t in range(1, cap.size() - 1):
			_face(ring[0], ring[t], ring[t + 1], ring[0], Vector3(0, 0, g))
	for t in cap.size():
		var a: Vector2 = cap[t]
		var b: Vector2 = cap[(t + 1) % cap.size()]
		var n := Vector2(b.y - a.y, -(b.x - a.x))
		if n.dot((a + b) * 0.5 - Vector2((l + r) * 0.5, -seat - deep * 0.5)) < 0.0:
			n = -n
		_face(Vector3(a.x, a.y, -wide), Vector3(b.x, b.y, -wide), Vector3(b.x, b.y, wide), Vector3(a.x, a.y, wide), Vector3(n.x, n.y, 0))
	_box_solid(Vector3(l, -seat - deep, -wide), Vector3(r, 0.0, wide))
	if steel:  # bearings under the girders
		for o: float in _girder_offs(d, sides):
			pen.col = Color(0.27, 0.22, 0.18)
			pen.box(Vector3(o - 0.2, -seat, -0.2), Vector3(o + 0.2, 0.0, 0.2), "fine", false)
	var cols: Array = e[2]
	if cols.is_empty():
		var n := 1 if foot else clampi(roundi((r - l) / 5.0), 2, 4)
		for k in n:
			cols.append((l + r) * 0.5 if n == 1 else lerpf(l + 1.5, r - 1.5, float(k) / (n - 1)))
	var radius := 0.3 if foot else (0.55 if steel else 0.4)
	var lows := PackedFloat32Array()
	for o: float in cols:
		var at := pen.frame * Vector3(o, 0, 0)
		var low := float(_ground.call(at.x, at.z)) - mid.y
		lows.append(low)
		_colour(CONCRETE * 0.97, 0.03)
		_column(o, low - 0.6, -seat - deep + 0.02, radius)
		if not foot:
			_colour(CONCRETE * 0.9)
			pen.box(Vector3(o - radius - 0.35, low - 0.6, -radius - 0.35), Vector3(o + radius + 0.35, low + 0.28, radius + 0.35), "stone", false)
			_box_solid(Vector3(o - radius - 0.35, low - 0.6, -radius - 0.35), Vector3(o + radius + 0.35, low + 0.28, radius + 0.35))
	if steel and cols.size() > 1 and _by_tracks(d, i, u):  # a crash wall joins the columns beside a railway
		var from: float = (cols.min() as float) - radius - 0.1
		var to: float = (cols.max() as float) + radius + 0.1
		var low: float = lows[0]
		for x in lows:
			low = minf(low, x)
		_colour(CONCRETE * 0.94)
		pen.box(Vector3(from, low - 0.4, -radius - 0.12), Vector3(to, low + 2.0, radius + 0.12), "stone", false)
		_box_solid(Vector3(from, low - 0.4, -radius - 0.12), Vector3(to, low + 2.0, radius + 0.12))
		for g: float in [-1.0, 1.0]:
			var out: Vector3 = pen.frame.basis * Vector3(0, 0, g)
			walls.append([pen.frame * Vector3((from + to) * 0.5, low + 1.15, (radius + 0.12) * g), out.cross(Vector3.UP).normalized(), out, 1.7, to - from - 1.0])
		for g: float in [-1.0, 1.0]:  # yellow and black warning boards on its ends
			for s in 4:
				pen.col = Color(0.78, 0.60, 0.12) if s % 2 == 0 else Color(0.07, 0.07, 0.07)
				var x := from - 0.02 if g < 0.0 else to + 0.02
				_face(Vector3(x, low + 0.7 + s * 0.28, -0.3), Vector3(x, low + 0.7 + s * 0.28, 0.3), Vector3(x, low + 0.98 + s * 0.28, 0.3), Vector3(x, low + 0.98 + s * 0.28, -0.3), Vector3(g, 0, 0), "fine")
	if steel:  # a drain pipe down the outer column
		var g := 1.0 if sides[1] > d.half + 0.05 else -1.0
		var o: float = cols.max() if g > 0.0 else cols.min()
		pen.col = Color(0.20, 0.21, 0.20)
		var x := o + (radius + 0.09) * g
		var x0 := (r if g > 0.0 else l) - 0.45 * g
		var z := wide + 0.12
		var low: float = lows[cols.find(o)]
		var under := -seat - deep
		pen.tube(PackedVector3Array([Vector3(x0, dep - SLAB - 0.04, z), Vector3(x0, under + 0.35, z), Vector3(x0 - 0.1 * g, under - 0.1, z * 0.8), Vector3(x, under - 0.9, 0.0),
			Vector3(x, low + 0.5, 0.0), Vector3(x + 0.35 * g, low + 0.18, 0.0)]), 0.085, "steel", 7)
	pen.place(was)
	if steel and not foot:  # the joint in the road over the pier: two steel edges with a dark gap
		for x: Array in [[-0.05, 0.10, 0.012, Color(0.33, 0.30, 0.27)], [-0.02, 0.04, 0.014, Color(0.03, 0.03, 0.03)]]:
			var along := Vector3(dir2.x, 0, dir2.y)
			var lo: Vector3 = place.call(-float(d.half) + 0.02, float(d.get("lift", 0.08)) + float(x[2]))
			var hi: Vector3 = place.call(float(d.half) - 0.02, float(d.get("lift", 0.08)) + float(x[2]))
			pen.col = x[3]
			_face(lo + along * float(x[0]), hi + along * float(x[0]), hi + along * (float(x[0]) + float(x[1])), lo + along * (float(x[0]) + float(x[1])), Vector3.UP, "fine")


func _by_tracks(d: Dictionary, i: int, u: float) -> bool:
	for f: Array in d.v.get("fence", []):
		var s: float = lerpf(d.along[i], d.along[i + 1], u)
		if s > float(f[0]) - 22.0 and s < float(f[1]) + 22.0:
			return true
	return false


func _column(x: float, y0: float, y1: float, r: float) -> void:
	var n := 14
	var s: SurfaceTool = pen.st("stone")
	pen._a = 0.75
	pen._tan = Vector3.UP
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var na := Vector3(cos(a), 0, sin(a))
		var nb := Vector3(cos(b), 0, sin(b))
		var q := [Vector3(x, y0, 0) + na * r, Vector3(x, y1, 0) + na * r, Vector3(x, y1, 0) + nb * r, Vector3(x, y0, 0) + nb * r]
		var m := [na, na, nb, nb]
		for t: int in [0, 2, 1, 0, 3, 2]:
			pen.vert(s, q[t], m[t], Vector2.ZERO)
		if k % 2 == 0:
			var c := TAU * (k + 2) / n
			var nc := Vector3(cos(c), 0, sin(c))
			_solid(pen.frame * q[0], pen.frame * q[1], pen.frame * (Vector3(x, y1, 0) + nc * r), pen.frame * (Vector3(x, y0, 0) + nc * r))
	pen._a = 0.0


func _box_solid(lo: Vector3, hi: Vector3) -> void:
	var f: Transform3D = pen.frame
	var p := [f * lo, f * Vector3(hi.x, lo.y, lo.z), f * Vector3(hi.x, lo.y, hi.z), f * Vector3(lo.x, lo.y, hi.z), f * Vector3(lo.x, hi.y, lo.z), f * Vector3(hi.x, hi.y, lo.z), f * hi, f * Vector3(lo.x, hi.y, hi.z)]
	for q: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [0, 3, 2, 1]]:
		_solid(p[q[0]], p[q[1]], p[q[2]], p[q[3]], (p[q[0]] + p[q[1]] + p[q[2]] + p[q[3]]) * 0.25 - (p[0] + p[6]) * 0.5)


# Plain highway lights on the parapets every MAST_M, left and right in turn: a tapered mast, an arm over the road, a dead lamp.
func _masts(d: Dictionary, rect: Rect2, open: Array) -> void:
	for i: int in d.at.size() - 1:
		var k0 := floori(float(d.along[i]) / MAST_M)
		if k0 == floori(float(d.along[i + 1]) / MAST_M) or not rect.has_point((d.at[i] + d.at[i + 1]) * 0.5):
			continue
		var s := posmod(k0, 2)
		if open[i][s] < INF:
			s = 1 - s
		if open[i][s] < INF or _gap(d, float(d.along[i]), s):
			continue
		var g := -1.0 if s == 0 else 1.0
		var foot := _p(d, i, (float(d.out) + THICK * 0.5) * g, float(d.get("lift", 0.08)) + KERB + WALL - 0.05)
		var over := (_p(d, i, 0.0, 0.0) - _p(d, i, g, 0.0)).normalized()
		_rng.seed = hash([d.way.id, k0, 5])
		var lean := Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12))
		var up := foot + Vector3.UP * 8.2 + lean
		pen.col = GREY_STEEL * 0.8
		pen.stick(PackedVector3Array([foot, foot.lerp(up, 0.5), up]), 0.11, 0.06, "steel", 8)
		pen.bar(foot, foot + Vector3.UP * 0.05, 0.34, 0.28, "steel")
		var tip := up + over * 2.6 + Vector3.UP * 0.55
		pen.tube(PackedVector3Array([up - Vector3.UP * 0.05, up + over * 0.9 + Vector3.UP * 0.35, tip]), 0.035, "steel", 6)
		if _rng.randf() < 0.75:
			pen.col = GREY_STEEL * 0.7
			pen.bar(tip - over * 0.1, tip + over * 0.62 + Vector3.UP * 0.03, 0.26, 0.13, "steel")
			pen.col = Color(0.62, 0.62, 0.56)
			pen.bar(tip + over * 0.12 - Vector3.UP * 0.08, tip + over * 0.5 - Vector3.UP * 0.07, 0.18, 0.05, "steel")


# --- ends ----------------------------------------------------------------------------------------------------------------------------------------

# The abutment at joint i, between a filled ramp and the open span: a wall across the road down into the ground, with a ledge for the girders.
func _front(d: Dictionary, i: int, open: Array, opens_after: bool) -> void:
	var dir2: Vector2 = (d.at[mini(i + 1, d.at.size() - 1)] - d.at[maxi(i - 1, 0)]).normalized() * (1.0 if opens_after else -1.0)
	var toward := Vector3(dir2.x, 0, dir2.y)
	var s := i if opens_after else i - 1
	var dep: float = _d.depth(d, s)
	var l := -(float(d.out) + 0.32 if open[s][0] == INF else minf(open[s][0], d.out))
	var r := float(d.out) + 0.32 if open[s][1] == INF else minf(open[s][1], d.out)
	var ledge := toward * 0.9
	_colour(CONCRETE)
	var cols := maxi(1, roundi((r - l) / 3.0))
	for c in cols:
		var a := _p(d, i, lerpf(l, r, float(c) / cols), 0.0)
		var b := _p(d, i, lerpf(l, r, float(c + 1) / cols), 0.0)
		var ga: float = minf(_ground.call(a.x + toward.x * 1.5, a.z + toward.z * 1.5), a.y - dep - 0.6) - 0.8
		var gb: float = minf(_ground.call(b.x + toward.x * 1.5, b.z + toward.z * 1.5), b.y - dep - 0.6) - 0.8
		_colour(CONCRETE, 0.03)
		_slab(a + Vector3.UP * (-dep - 0.05), b + Vector3.UP * (-dep - 0.05), b, a, toward)                                       # behind the girders' ends
		_slab(a + Vector3.UP * (-dep - 0.05), b + Vector3.UP * (-dep - 0.05), b + ledge + Vector3.UP * (-dep - 0.05), a + ledge + Vector3.UP * (-dep - 0.05), Vector3.UP)
		_slab(Vector3(a.x, ga, a.z) + ledge, Vector3(b.x, gb, b.z) + ledge, b + ledge + Vector3.UP * (-dep - 0.05), a + ledge + Vector3.UP * (-dep - 0.05), toward)
	var mid := _p(d, i, (l + r) * 0.5, 0.0) + ledge
	var low: float = _ground.call(mid.x + toward.x * 0.8, mid.z + toward.z * 0.8)
	if mid.y - dep - low > 2.0:
		walls.append([Vector3(mid.x, (mid.y - dep + low) * 0.5, mid.z), toward.cross(Vector3.UP).normalized(), toward, mid.y - dep - low, r - l - 2.0])
	for k in 2:  # the wall's two ends
		var a := _p(d, i, l if k == 0 else r, 0.0)
		var g: float = minf(_ground.call(a.x, a.z), a.y - dep - 0.6) - 0.8
		var side := (_p(d, i, 1.0, 0.0) - _p(d, i, 0.0, 0.0)) * (-1.0 if k == 0 else 1.0)
		_slab(Vector3(a.x, g, a.z), Vector3(a.x, g, a.z) + ledge, a + ledge + Vector3.UP * (-dep - 0.05), a + Vector3.UP * (-dep - 0.05), side)
	if _steel(d):
		for o: float in _girder_offs(d, [-l if open[s][0] < INF else d.out, r if open[s][1] < INF else d.out]):
			pen.col = Color(0.27, 0.22, 0.18)
			var c := _p(d, i, o, -dep) + toward * 0.45
			pen.bar(c - Vector3.UP * 0.05, c + Vector3.UP * 0.004, 0.4, 0.4, "fine")


# A deck's free end: end posts of the parapets, the closing faces, and a ramp up to the walkway that only the body has.
func _end(d: Dictionary, i: int, lift: float, open: Array) -> void:
	var s := 0 if i == 0 else i - 1
	var inward: Vector2 = (d.at[1] - d.at[0]).normalized() if i == 0 else (d.at[-2] - d.at[-1]).normalized()
	var away := -Vector3(inward.x, 0, inward.y)
	var top := lift + KERB
	var foot: bool = d.way.get("foot", false)
	if foot:
		return
	for k in 2:
		if open[s][k] < INF:
			continue
		var g := -1.0 if k == 0 else 1.0
		var o: float = d.out
		var h: float = d.half
		_colour(CONCRETE)
		_face(_p(d, i, h * g, -0.5), _p(d, i, (o + 0.36) * g, -0.5), _p(d, i, (o + 0.36) * g, top), _p(d, i, h * g, top), away)
		_colour(PARAPET)
		_face(_p(d, i, o * g, top), _p(d, i, (o + THICK) * g, top), _p(d, i, (o + THICK) * g, top + WALL), _p(d, i, (o + 0.05) * g, top + WALL), away)
		_solid(_p(d, i, o * g, top), _p(d, i, (o + THICK) * g, top), _p(d, i, (o + THICK) * g, top + RAIL), _p(d, i, o * g, top + RAIL))
		var e := away * 1.4
		_slab(_p(d, i, h * g, top), _p(d, i, (o + 0.3) * g, top), _p(d, i, (o + 0.3) * g, -0.06) + e, _p(d, i, h * g, -0.06) + e, Vector3.UP)  # the walkway comes down to the ground
		var post := _p(d, i, (o + 0.15) * g, top) + away * 0.02   # an end post with a striped board
		pen.col = Color(0.80, 0.62, 0.13)
		pen.bar(post + Vector3.UP * 0.25 + away * 0.03, post + Vector3.UP * 0.8 + away * 0.03, 0.22 if absf(away.z) > 0.7 else 0.02, 0.02 if absf(away.z) > 0.7 else 0.22, "fine")


# --- foot bridges ------------------------------------------------------------------------------------------------------------------------------------

# Two steel beams, a slab between them, a rail with bars on both sides.
func _foot_step(d: Dictionary, i: int, lift: float) -> void:
	var j := i + 1
	var h: float = d.half
	var o: float = d.out
	var dep: float = _d.depth(d)
	var dir2: Vector2 = (d.at[j] - d.at[i]).normalized().orthogonal()
	var right := Vector3(dir2.x, 0, dir2.y)
	var paint := Color(0.30, 0.23, 0.18)
	_solid(_p(d, i, -o, lift), _p(d, j, -o, lift), _p(d, j, o, lift), _p(d, i, o, lift), Vector3.UP)
	_solid(_p(d, i, -o, -dep), _p(d, j, -o, -dep), _p(d, j, o, -dep), _p(d, i, o, -dep), Vector3.DOWN)
	_colour(CONCRETE * 0.8)
	_face(_p(d, i, -h, -0.06), _p(d, j, -h, -0.06), _p(d, j, h, -0.06), _p(d, i, h, -0.06), Vector3.DOWN)
	for g: float in [-1.0, 1.0]:
		_colour(paint, 0.08)
		_face(_p(d, i, h * g, lift + 0.03), _p(d, j, h * g, lift + 0.03), _p(d, j, o * g, lift + 0.03), _p(d, i, o * g, lift + 0.03), Vector3.UP, "steel")
		_face(_p(d, i, o * g, lift + 0.03), _p(d, j, o * g, lift + 0.03), _p(d, j, o * g, -dep), _p(d, i, o * g, -dep), right * g, "steel")
		_face(_p(d, i, h * g, lift + 0.03), _p(d, j, h * g, lift + 0.03), _p(d, j, h * g, -dep), _p(d, i, h * g, -dep), -right * g, "steel")
		_face(_p(d, i, h * g, -dep), _p(d, j, h * g, -dep), _p(d, j, o * g, -dep), _p(d, i, o * g, -dep), Vector3.DOWN, "steel")
		var m := (h + o) * 0.5 * g
		var a := _p(d, i, m, lift)
		var b := _p(d, j, m, lift)
		_solid(a, b, b + Vector3.UP * 1.15, a + Vector3.UP * 1.15)
		pen.col = paint * _rng.randf_range(0.9, 1.1)
		pen.bar(a + Vector3.UP * 1.12, b + Vector3.UP * 1.12, 0.07, 0.07, "steel")
		pen.bar(a + Vector3.UP * 0.18, b + Vector3.UP * 0.18, 0.05, 0.05, "steel")
		pen.bar(a, a + Vector3.UP * 1.12, 0.08, 0.08, "steel")
		var bars := roundi(a.distance_to(b) / 0.34)
		for n in range(1, bars):
			if _rng.randf() < 0.04:
				continue
			var p := a.lerp(b, float(n) / bars)
			pen.bar(p + Vector3.UP * 0.18, p + Vector3.UP * 1.12, 0.022, 0.022, "fine")
		if i % 2 == 0 and g > 0.0:
			pen.bar(_p(d, i, -h, -dep + 0.1), _p(d, i, h, -dep + 0.1), 0.08, 0.1, "steel")


# --- putting it into the cell ------------------------------------------------------------------------------------------------------------------------

func finish(body: Node3D, mats: Dictionary) -> void:
	for id: String in ["stone", "steel", "fine", "wire"]:
		if not pen.sts.has(id):
			continue
		var st: SurfaceTool = pen.sts[id]
		st.index()
		var mi := MeshInstance3D.new()
		mi.name = "Kit_" + id
		mi.mesh = st.commit()
		mi.material_override = mats["bridge_" + ("steel" if id == "fine" else id)]
		if id == "fine" or id == "wire":
			mi.visibility_range_end = FINE_M
			mi.visibility_range_end_margin = 8.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)


# The shared materials, by the names finish() asks for.
static func materials() -> Dictionary:
	var looks := {
		"stone": ["concrete", {"color": [1, 1, 1], "tile_m": 2.6, "drips": 1.0, "cracks": 0.75, "rings": 0.35, "grime": 0.55, "dust": 0.25, "edge": 0.25, "trod": 0.35, "broad": 0.4, "peel": 0.0}],
		"steel": ["paint_metal", {"color": [1, 1, 1], "rust": 0.62, "peel": 0.30, "grime": 0.55, "dust": 0.5, "drips": 0.75, "roughness": 0.8, "metallic": 0.0, "under": [0.33, 0.24, 0.18]}]}
	var out := {}
	for id: String in looks:
		var m := WornMaterials.make(looks[id][0], looks[id][1], [-1000.0], 1.15)
		m.shader = load("res://shaders/worn_tint.gdshader")
		out["bridge_" + id] = m
	var wire := ShaderMaterial.new()
	wire.shader = load("res://shaders/futsal_net.gdshader")
	wire.set_shader_parameter("cord_color", Color(0.42, 0.40, 0.37))
	wire.set_shader_parameter("spacing", 0.075)
	wire.set_shader_parameter("thick", 0.006)
	wire.set_shader_parameter("opacity", 0.9)
	out["bridge_wire"] = wire
	return out


# Seen from another part of town (the far shell of a cell, vertex colours only): road, sides, piers and walls as plain boxes.
func far(st: SurfaceTool, d: Dictionary, rect: Rect2, clear: Callable) -> void:
	var open: Array = _d.open_sides(d)
	if d.way.get("foot", false):
		return
	for i: int in d.at.size() - 1:
		if not rect.has_point((d.at[i] + d.at[i + 1]) * 0.5):
			continue
		var j := i + 1
		var l := -float(d.out) if open[i][0] == INF else -minf(open[i][0], d.out)
		var r := float(d.out) if open[i][1] == INF else minf(open[i][1], d.out)
		var dir2: Vector2 = (d.at[j] - d.at[i]).normalized().orthogonal()
		var right := Vector3(dir2.x, 0, dir2.y)
		var fill: bool = _d.filled(d, i)
		_far(st, _p(d, i, l, 0.1), _p(d, j, l, 0.1), _p(d, j, r, 0.1), _p(d, i, r, 0.1), Vector3.UP, Color(0.25, 0.25, 0.25))
		if not fill:
			_far(st, _p(d, i, l, -SLAB), _p(d, j, l, -SLAB), _p(d, j, r, -SLAB), _p(d, i, r, -SLAB), Vector3.DOWN, Color(0.20, 0.20, 0.19))
		for k in 2:
			if open[i][k] < INF:
				continue
			var o: float = l if k == 0 else r
			var a := _p(d, i, o, 1.0)
			var b := _p(d, j, o, 1.0)
			var da := 1.0 + EDGE
			_far(st, a, b, b - Vector3.UP * da, a - Vector3.UP * da, right * (-1.0 if k == 0 else 1.0), Color(0.52, 0.51, 0.48))
			_far(st, a, b, b - Vector3.UP * 0.9, a - Vector3.UP * 0.9, right * (1.0 if k == 0 else -1.0), Color(0.45, 0.44, 0.41))
			var low: float = _d.depth(d, i) + 1.0
			var c := _paint(d) * 0.85 if _steel(d) else Color(0.40, 0.39, 0.36)
			var ya: float = a.y - low if not fill else minf(float(_ground.call(a.x, a.z)) - 0.4, a.y - da)
			var yb: float = b.y - low if not fill else minf(float(_ground.call(b.x, b.z)) - 0.4, b.y - da)
			_far(st, a - Vector3.UP * da, b - Vector3.UP * da, Vector3(b.x, yb, b.z), Vector3(a.x, ya, a.z), right * (-1.0 if k == 0 else 1.0), Color(0.46, 0.45, 0.42) if fill else c)
	for e: Array in _stations(d, clear):
		var i: int = e[0]
		if not rect.has_point(d.at[i].lerp(d.at[i + 1], e[1])):
			continue
		var m := _p(d, i, 0.0, -_d.depth(d, i)).lerp(_p(d, i + 1, 0.0, -_d.depth(d, i)), e[1])
		var right := (_p(d, i, 1.0, 0.0) - _p(d, i, 0.0, 0.0)).normalized()
		var fwd := right.cross(Vector3.UP)
		var w := float(d.out) * 0.8
		var low := Vector3.UP * (m.y - float(_ground.call(m.x, m.z)) + 0.5)
		for g: float in [-1.0, 1.0]:
			_far(st, m - right * w + fwd * 0.5 * g, m + right * w + fwd * 0.5 * g, m + right * w + fwd * 0.5 * g - Vector3.UP * 1.3, m - right * w + fwd * 0.5 * g - Vector3.UP * 1.3, fwd * g, Color(0.47, 0.46, 0.43))
			for o: float in [-0.6, 0.6]:
				var c := m + right * w * o + fwd * 0.45 * g
				_far(st, c - right * 0.5, c + right * 0.5, c + right * 0.5 - low, c - right * 0.5 - low, fwd * g, Color(0.44, 0.43, 0.40))
				var q := m + right * (w * o + 0.5 * g)
				_far(st, q - fwd * 0.45, q + fwd * 0.45, q + fwd * 0.45 - low, q - fwd * 0.45 - low, right * g, Color(0.42, 0.41, 0.38))


func _far(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, e: Vector3, toward: Vector3, col: Color) -> void:
	var q := [a, b, c, e]
	if (b - a).cross(e - a).dot(toward) > 0.0:
		q = [a, e, c, b]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color(col.r, col.g, col.b, 0.3))  # under 0.5: no autumn leaves
		st.set_normal(toward.normalized())
		st.add_vertex(q[k])
