# HouseBuild - D-224: draws the outside of one planned house (house_plan.gd) into its map cell: walls with doors and garage doors set
# back in them, windows with frame and depth, corner boards, porch with steps and rails, roofs (house_roofs.gd), chimney, meters,
# air conditioners, lamps; what the years did to it: boards, plywood, holes, soot. Closed houses are boarded up; the walls of open
# ones have real openings (house_rooms.gd builds the inside). Colliders: outline, roofs, decks and a ramp over every flight of steps.
# Offline only. Depends on: house_pen.gd, house_roofs.gd, trim_mesh.gd, house_windows.gd, house_porch.gd, HouseStyle, BuildingLooks.
extends RefCounted

const Pen := preload("res://tools/map_import/houses/house_pen.gd")
const Roofs := preload("res://tools/map_import/houses/house_roofs.gd")
const T := preload("res://tools/map_import/trim_mesh.gd")
const Win := preload("res://tools/map_import/house_windows.gd")
const Porch := preload("res://tools/map_import/house_porch.gd")
const RISER := 0.17
const TREAD := 0.3
const CASING := 0.095

var pen: Pen
var plan: Dictionary
var cond: Dictionary
var data: Dictionary
var rng := RandomNumberGenerator.new()
var wood: Color
var stone := T.paint(Color(0.56, 0.54, 0.50), T.STONE)
var spots: Array = []       # FxSpots of this house
var ways: Array = []        # ways in: the open doors with their porch and steps (open_house.gd)
var solids: Array[Rect2] = []  # porch and steps in the house's frame: nothing else may stand there


func _init(p: Pen, the_plan: Dictionary, the_cond: Dictionary, the_data: Dictionary) -> void:
	pen = p
	plan = the_plan
	cond = the_cond
	data = the_data
	rng.seed = int(plan.seed) + 1
	pen.burn = 1.0 if cond.burned else 0.0
	wood = T.paint((plan.trim as Color).darkened(0.75) if cond.burned else plan.trim, T.WOOD)


func build() -> void:
	for w: Dictionary in plan.walls:
		if w.low:
			w.y0 = -float(plan.get("sink", 0.6))
	var roof_c: Color = plan.roof
	if cond.burned:
		roof_c = Color(0.1, 0.09, 0.085)
	roof_c.a = (int(plan.roof_kind) + 0.5) / 8.0
	for i in plan.walls.size():
		_wall(plan.walls[i], i)
	Roofs.new(pen, plan, roof_c, Color(wood.r, wood.g, wood.b)).build(cond.caved)
	if int(plan.door.wall) >= 0:
		_porch(roof_c)
	if int(plan.back.wall) >= 0:
		_back_steps()
	_chimney()
	_service()


func _look_of(w: Dictionary) -> Array:
	var wing: Dictionary = plan.wings[w.wing]
	if w.side == "f" and wing.role != "back":
		return [plan.front_look, plan.front_number]
	return [plan.walls_look, plan.wall_number]


# One wall: the surface with its openings, and what sits in them.
func _wall(w: Dictionary, index: int) -> void:
	var a := pen.at2(w.a, 0.0)
	var right := pen.dir(w.right)
	var out := pen.dir(w.out)
	var look := _look_of(w)
	var cut: Array = []
	for h: Dictionary in w.holes:
		if h.kind in ["garage", "door", "patio", "back_door"] or _is_open(h):
			cut.append(h)
	surface(w, a, right, out, look, cut, index)
	if float(w.len) > 1.0 and look[0] == "siding":
		for t: float in [0.045, float(w.len) - 0.045]:
			var beyond: Vector2 = (w.a as Vector2) + (w.right as Vector2) * (t + 0.2 * signf(t - 0.1)) - (w.out as Vector2) * 0.15
			if plan.wings.any(func(o: Dictionary) -> bool: return o.role != "porch" and (o.rect as Rect2).has_point(beyond)):
				continue  # another wing goes on here
			T.box(pen.trim, a + right * t + out * 0.012 + Vector3.UP * ((float(w.y0) + float(w.y1)) * 0.5 + (0.0 if not w.low else 0.32)), right, out,
				Vector3(0.055, (float(w.y1) - float(w.y0)) * 0.5 - (0.0 if not w.low else 0.33), 0.012), wood, T.FRONT)
	for q: Array in _pieces(w, w.holes.filter(_is_open), float(w.y0), float(w.y1)):
		pen.solid_wall(a, right, q[0], q[1], q[2], q[3])
	for h: Dictionary in w.holes:
		var c := a + right * float(h.t) + Vector3.UP * float(h.y)
		var key: Vector2 = plan.centre + Vector2(index * 7.1 + float(h.t), float(h.y))
		match str(h.kind):
			"door", "back_door":
				_door(h, c, right, out, key)
			"garage":
				_garage(h, c, right, out)
			"patio":
				_patio(h, c, right, out, key)
			_:
				_window(h, c, right, out, key, w.side == "f")


# The wall itself, cut round the holes in cut; the reveals of cut holes come with it. split houses: brick below, siding above.
func surface(w: Dictionary, a: Vector3, right: Vector3, out: Vector3, look: Array, cut: Array, index: int) -> void:
	var y0 := float(w.y0)
	var y1 := float(w.y1)
	var bands := [[y0, y1, look]]
	if plan.type == "split" and w.low and y1 > 3.0:
		bands = [[y0, 1.45, look], [1.45, y1, [plan.walls_look, plan.wall_number]]]
		T.box(pen.trim, a + right * float(w.len) * 0.5 + Vector3.UP * 1.45 + out * 0.03, right, out, Vector3(float(w.len) * 0.5, 0.07, 0.03), wood, T.FRONT | T.TOP | T.BOTTOM)
	for b: Array in bands:
		for q: Array in _pieces(w, cut, b[0], b[1]):
			pen.wall(b[2][0], b[2][1], a, right, out, q[0], q[1], q[2], q[3], y1, index * 7.0)


# Can you see and go through it into rooms?
func _is_open(h: Dictionary) -> bool:
	return plan.get("open", false) and not h.get("blind", false) and not h.get("shut", false) and not h.kind in ["basement", "garage"]


# A wall between y0 and y1 without the holes: [t0, t1, y0, y1] rectangles.
func _pieces(w: Dictionary, cut: Array, y0: float, y1: float) -> Array:
	var out: Array = []
	var ts: Array[float] = [0.0, float(w.len)]
	for h: Dictionary in cut:
		ts.append(clampf(float(h.t) - float(h.w) * 0.5, 0.0, float(w.len)))
		ts.append(clampf(float(h.t) + float(h.w) * 0.5, 0.0, float(w.len)))
	ts.sort()
	for i in ts.size() - 1:
		var m := (ts[i] + ts[i + 1]) * 0.5
		if ts[i + 1] - ts[i] < 0.01:
			continue
		var at := y0
		var over: Array = cut.filter(func(h: Dictionary) -> bool: return absf(float(h.t) - m) < float(h.w) * 0.5)
		over.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p.y) < float(q.y))
		for h: Dictionary in over:
			var under := minf(float(h.y) - float(h.h) * 0.5, y1)
			if under > at + 0.005:
				out.append([ts[i], ts[i + 1], at, under])
			at = maxf(at, float(h.y) + float(h.h) * 0.5)
		if y1 > at + 0.005:
			out.append([ts[i], ts[i + 1], at, y1])
	return out


func _reveal(c: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, deep: float, sill := false) -> void:
	var u := Vector3.UP * hh
	var x := right * hw
	var b := -out * deep
	T.quad(pen.trim, c - x - u, c - x + u, c - x + u + b, c - x - u + b, right, wood)
	T.quad(pen.trim, c + x - u, c + x + u, c + x + u + b, c + x - u + b, -right, wood)
	T.quad(pen.trim, c - x + u, c + x + u, c + x + u + b, c - x + u + b, Vector3.DOWN, wood)
	if sill:
		T.quad(pen.trim, c - x - u, c + x - u, c + x - u + b, c - x - u + b, Vector3.UP, stone)


# Flat boards round an opening, seen from afar; the near ones stand off the wall (fine).
func _casing(c: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, wide := CASING, foot := false) -> void:
	var u := Vector3.UP
	var f := out * 0.022
	for s: float in [-1.0, 1.0]:
		T.quad(pen.trim, c + right * s * hw - u * hh + f, c + right * s * (hw + wide) - u * hh + f, c + right * s * (hw + wide) + u * hh + f, c + right * s * hw + u * hh + f, out, wood)
		T.quad(pen.fine, c + right * s * (hw + wide) - u * hh, c + right * s * (hw + wide) - u * hh + f, c + right * s * (hw + wide) + u * hh + f, c + right * s * (hw + wide) + u * hh, right * s, wood)
	T.box(pen.trim, c + u * (hh + wide * 0.6) + out * 0.016, right, out, Vector3(hw + wide + 0.02, wide * 0.6, 0.016), wood, T.FRONT | T.BOTTOM)
	T.box(pen.fine, c + u * (hh + wide * 1.2 + 0.02) + out * 0.035, right, out, Vector3(hw + wide + 0.05, 0.02, 0.035), wood, T.FRONT | T.TOP | T.BOTTOM)
	if foot:
		T.quad(pen.trim, c - right * (hw + wide) - u * (hh + wide) + f, c + right * (hw + wide) - u * (hh + wide) + f, c + right * (hw + wide) - u * hh + f, c - right * (hw + wide) - u * hh + f, out, wood)


func _window(h: Dictionary, c: Vector3, right: Vector3, out: Vector3, key: Vector2, front: bool) -> void:
	var hw := float(h.w) * 0.5
	var hh := float(h.h) * 0.5
	var open := _is_open(h)
	var state: String = _state(h, key) if not open else ["curtains", "clear", "broken", "clear", "lace"][int(BuildingLooks.rand01(key, 623) * 4.99)]
	var small: bool = h.kind in ["bath", "basement"]
	Win.glass(pen.cover if open else pen.trim, c, right, out, float(h.w), float(h.h), Win.STATES[state], 3 if h.kind in ["bath", "basement", "picture"] else plan.bars, key)
	if h.kind == "basement":
		return
	# the casing stands off the wall, the glass sits behind it
	var u := Vector3.UP
	var f := out * 0.06
	for s: float in [-1.0, 1.0]:
		var i := c + right * s * hw
		var o := c + right * s * (hw + CASING)
		T.quad(pen.trim, i - u * hh + f, o - u * hh + f, o + u * (hh + CASING) + f, i + u * hh + f, out, wood)
		T.quad(pen.fine, i - u * hh, i - u * hh + f, i + u * hh + f, i + u * hh, -right * s, wood)
		T.quad(pen.fine, o - u * hh, o - u * hh + f, o + u * (hh + CASING) + f, o + u * (hh + CASING), right * s, wood)
	T.quad(pen.trim, c - right * hw + u * hh + f, c + right * hw + u * hh + f, c + right * (hw + CASING) + u * (hh + CASING) + f, c - right * (hw + CASING) + u * (hh + CASING) + f, out, wood)
	T.quad(pen.fine, c - right * hw + u * hh, c + right * hw + u * hh, c + right * hw + u * hh + f, c - right * hw + u * hh + f, -u, wood)
	if not small:
		T.box(pen.fine, c + u * (hh + CASING + 0.02) + out * 0.045, right, out, Vector3(hw + CASING + 0.04, 0.02, 0.045), wood, T.FRONT | T.TOP | T.BOTTOM)
	T.box(pen.trim, c - u * (hh + 0.03) + out * 0.05, right, out, Vector3(hw + CASING * 1.3, 0.032, 0.05), wood, T.FRONT | T.TOP)
	if plan.shutters != null and front and float(h.w) < 1.3 and not cond.burned and not plan.get("porch_dark", false):
		Win.shutters(pen.trim, c, right, out, float(h.w), float(h.h), CASING, plan.shutters, key)
	if h.get("boards", "") == "ply":
		_plywood(c, right, out, hw + 0.08, hh + 0.08, key)
	elif h.get("boards", "") == "planks":
		_planks(c, right, out, hw, hh, key)
	elif not small and int(h.level) >= 0 and rng.randf() < 0.05 and not cond.burned and not front:
		_window_unit(c - u * (hh - 0.21), right, out)


# What is behind or on a window: closed houses are boarded up or blind, mostly.
func _state(h: Dictionary, key: Vector2) -> String:
	var b: Dictionary = data.boarded
	if cond.burned:
		return "broken"
	var share := float(b.ground) if float(h.y) < 3.0 else float(b.upper)
	if cond.boarded:
		share = float(b.boarded_house)
	if h.kind in ["bath", "basement"]:
		share *= 0.4
	if BuildingLooks.rand01(key, 620) < share:
		h.boards = "ply" if BuildingLooks.rand01(key, 621) < float(b.plywood) else "planks"
		return "broken" if BuildingLooks.rand01(key, 622) < 0.6 else "clear"
	var x := BuildingLooks.rand01(key, 623)
	if x < float(b.blind):
		return ["curtains", "blinds", "curtains", "lace", "curtains", "blinds", "papered", "blinds", "lace"][int(x / float(b.blind) * 8.99)]
	return ["broken", "cracked", "clear"][int(BuildingLooks.rand01(key, 624) * 2.99)]


func _plywood(c: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, key: Vector2) -> void:
	var tilt := (BuildingLooks.rand01(key, 625) - 0.5) * 0.05
	var rr := (right + Vector3.UP * tilt).normalized()
	var n := 2 if hw > 0.75 else 1
	for k in n:
		var x := 0.0 if n == 1 else (k - 0.5) * hw
		if n == 2 and BuildingLooks.rand01(key + Vector2(k, 0), 626) < 0.15:
			continue
		var m := c + rr * x + out * (0.075 + 0.008 * k)
		var half := hw / n + 0.02
		_board(m, rr, out, half, hh * (1.0 if BuildingLooks.rand01(key + Vector2(k, 1), 627) > 0.2 else 0.72), 0.16)


func _planks(c: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, key: Vector2) -> void:
	var n := maxi(3, int(hh * 2.0 / 0.27))
	for k in n:
		if BuildingLooks.rand01(key + Vector2(k, 0.5), 299) < 0.12:
			continue
		var y := -hh * 0.88 + hh * 1.76 * float(k) / float(n - 1)
		var tilt := (BuildingLooks.rand01(key + Vector2(k, 1.5), 300) - 0.5) * 0.14
		_board(c + Vector3.UP * y + out * (0.075 + 0.014 * (k % 2)), (right + Vector3.UP * tilt).normalized(), out, hw + 0.1, 0.09, 0.0)


# One nailed board or sheet; plain = the share of the plank photo it shows, so plywood has no plank joints.
func _board(c: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, plain: float) -> void:
	var up := right.cross(out).normalized()
	if up.y < 0.0:
		up = -up
	var x := right * hw
	var y := up * hh
	var s := Vector2(fmod(absf(c.x * 1.7 + c.z), 3.0), floorf(fmod(absf(c.y * 2.3 + c.x), 2.0) * 5.0) * 0.18)
	var h := hh * 2.0 if plain == 0.0 else plain
	var uv := [s, s + Vector2(hw * 2.0, 0.0), s + Vector2(hw * 2.0, h), s + Vector2(0.0, h)]
	if plain > 0.0:
		uv = [s, s + Vector2(0.0, hw), s + Vector2(plain, hw), s + Vector2(plain, 0.0)]
	var p := [c - x - y, c + x - y, c + x + y, c - x + y]
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		var ix := t if (p[t[1]] - p[t[0]]).cross(p[t[2]] - p[t[0]]).dot(out) < 0.0 else [t[0], t[2], t[1]]
		for i: int in ix:
			pen.boards.set_normal(out)
			pen.boards.set_uv(uv[i])
			pen.boards.add_vertex(p[i])


func _window_unit(c: Vector3, right: Vector3, out: Vector3) -> void:
	var col := T.paint(Color(0.62, 0.60, 0.55).darkened(rng.randf() * 0.35), T.METAL)
	T.box(pen.fine, c + out * 0.2, right, out, Vector3(0.31, 0.2, 0.26), col)
	for k in 4:
		T.box(pen.fine, c + out * 0.462 + Vector3.UP * (-0.12 + k * 0.08), right, out, Vector3(0.26, 0.012, 0.004), col.darkened(0.45), T.FRONT)


# A closed front or back door, 14 cm back in the wall: panels, a peephole light above or beside it on newer houses, a storm door hanging.
func _door(h: Dictionary, c: Vector3, right: Vector3, out: Vector3, key: Vector2) -> void:
	var hw := float(h.w) * 0.5
	var hh := float(h.h) * 0.5
	var front: bool = h.kind == "door"
	if front:
		h["frame"] = [c, right, out]
	_casing(c, right, out, hw, hh, 0.11)
	if _is_open(h):
		_open_door(h, c, right, out, front)
		return
	_reveal(c, right, out, hw, hh, 0.14, true)
	var col: Color = plan.door_color if front else (plan.trim as Color).darkened(0.25)
	if cond.burned:
		col = col.darkened(0.8)
	T.plate(pen.trim, c - out * 0.12, right, Vector3.UP, out, Vector2(hw, hh), T.paint(col, int(plan.door.look) if front else T.DOOR_LITE), Vector2.ZERO, Vector2.ONE)
	if cond.burned:
		return
	var x := BuildingLooks.rand01(key, 630)
	if x < 0.45 or cond.boarded:
		_planks(c - out * 0.02, right, out, hw, hh * 0.86, key)
		if x < 0.2:
			var diag := right * hw * 2.0 + Vector3.UP * hh * 1.6
			_board(c + out * 0.09, diag.normalized(), out, diag.length() * 0.5, 0.08, 0.0)
	elif x < 0.72:
		_plywood(c - out * 0.02, right, out, hw + 0.06, hh, key)
	else:
		for k in 3:
			_board(c + Vector3.UP * (-0.55 + 0.55 * k) + out * 0.045, (right + Vector3.UP * (BuildingLooks.rand01(key + Vector2(k, 0), 631) - 0.5) * 0.2).normalized(), out, hw + 0.17, 0.075, 0.0)


# Nothing to see in a doorway while the rooms are not there.
func _dark(c: Vector3, right: Vector3, out: Vector3, hw: float, hh: float) -> void:
	T.plate(pen.cover, c - out * 0.16, right, Vector3.UP, out, Vector2(hw, hh), T.paint(Color(0.05, 0.045, 0.04), T.DARK))
	T.quad(pen.cover, c - right * hw - Vector3.UP * hh, c + right * hw - Vector3.UP * hh, c + right * hw - Vector3.UP * hh - out * 0.16, c - right * hw - Vector3.UP * hh - out * 0.16, Vector3.UP, stone)
	for s: float in [-1.0, 1.0]:
		T.quad(pen.cover, c + right * s * hw - Vector3.UP * hh, c + right * s * hw + Vector3.UP * hh, c + right * s * hw + Vector3.UP * hh - out * 0.16, c + right * s * hw - Vector3.UP * hh - out * 0.16, -right * s, wood)


# The way in: the door stands open into the room, on its hinges at the back of the frame, sill to head.
func _open_door(h: Dictionary, c: Vector3, right: Vector3, out: Vector3, front: bool) -> void:
	var hw := float(h.w) * 0.5
	var hh := float(h.h) * 0.5
	_dark(c, right, out, hw, hh)
	var w: Dictionary = plan.walls[plan.door.wall if front else plan.back.wall]
	var s := -1.0 if float(h.t) < float(w.len) * 0.5 else 1.0      # it swings toward the nearer corner
	if (float(h.t) if s < 0.0 else float(w.len) - float(h.t)) < 0.5:
		s = -s
	var open := deg_to_rad(rng.randf_range(76.0, 97.0))
	var hinge := c + right * s * (hw - 0.01) - out * 0.17
	var way := (-right * s).rotated(Vector3.UP, 0.0) * cos(open) - out * sin(open)
	var n := way.cross(Vector3.UP).normalized()
	var m := hinge + way * (hw - 0.01)
	var col: Color = plan.door_color if front else (plan.trim as Color).darkened(0.25)
	var kind := int(plan.door.look) if front else T.DOOR_LITE
	for q: float in [-1.0, 1.0]:
		T.plate(pen.trim, m + n * q * 0.022, way, Vector3.UP, n * q, Vector2(hw - 0.01, hh - 0.012), T.paint(col, kind), Vector2.ZERO, Vector2.ONE)
	var edge := T.paint(col.darkened(0.2), T.WOOD)
	var u := Vector3.UP * (hh - 0.012)
	for e: Array in [[hinge + way * (hw * 2.0 - 0.02), way], [hinge, -way]]:
		T.quad(pen.trim, e[0] - n * 0.022 - u, e[0] + n * 0.022 - u, e[0] + n * 0.022 + u, e[0] - n * 0.022 + u, e[1], edge)
	T.quad(pen.trim, hinge - n * 0.022 + u, hinge + n * 0.022 + u, hinge + n * 0.022 + u + way * (hw * 2.0 - 0.02), hinge - n * 0.022 + u + way * (hw * 2.0 - 0.02), Vector3.UP, edge)
	for y: float in [-0.75, 0.0, 0.75]:
		T.box(pen.fine, hinge + Vector3.UP * y, way, n, Vector3(0.02, 0.05, 0.027), T.paint(Color(0.35, 0.3, 0.22), T.METAL), T.FRONT | T.SIDES)


func _garage(h: Dictionary, c: Vector3, right: Vector3, out: Vector3) -> void:
	var hw := float(h.w) * 0.5
	var hh := float(h.h) * 0.5
	_reveal(c, right, out, hw, hh, 0.22)
	_casing(c, right, out, hw, hh, 0.12)
	var col: Color = (plan.garage_color as Color) * (0.5 if cond.burned else 1.0)
	var up := 0.0
	if not plan.get("open", false) and rng.randf() < 0.12:
		up = rng.randf_range(0.25, 0.7)   # stuck half open
		T.plate(pen.trim, c - out * 0.22 - Vector3.UP * (hh - up * 0.5), right, Vector3.UP, out, Vector2(hw, up * 0.5), T.paint(Color(0.02, 0.02, 0.02), T.DARK))
	var kind := T.GARAGE_LITE if plan.year > 1955 and int(plan.seed) % 5 < 2 else T.GARAGE
	T.plate(pen.trim, c - out * 0.2 + Vector3.UP * up * 0.5, right, Vector3.UP, out, Vector2(hw, hh - up * 0.5), T.paint(col, kind), Vector2(0.0, up / (hh * 2.0)), Vector2(roundf(hw * 2.0 / 0.62) * 0.62, 1.0))
	T.quad(pen.trim, c - right * hw - Vector3.UP * hh, c + right * hw - Vector3.UP * hh, c + right * hw - Vector3.UP * hh - out * 0.22, c - right * hw - Vector3.UP * hh - out * 0.22, Vector3.UP, stone)


func _patio(h: Dictionary, c: Vector3, right: Vector3, out: Vector3, key: Vector2) -> void:
	var hw := float(h.w) * 0.5
	var hh := float(h.h) * 0.5
	if not _is_open(h):
		_reveal(c, right, out, hw, hh, 0.12, true)
	_casing(c, right, out, hw, hh)
	if _is_open(h):
		_dark(c, right, out, hw, hh)
		return
	for s: float in [-0.5, 0.5]:
		Win.glass(pen.trim, c + right * s * hw - out * 0.1, right, out, hw, hh * 2.0, Win.STATES["broken" if cond.burned or rng.randf() < 0.3 else ["curtains", "blinds", "clear"][rng.randi() % 3]], 3, key + Vector2(s, 0))
	if not cond.burned and rng.randf() < 0.6:
		_planks(c - out * 0.03, right, out, hw, hh * 0.8, key)


# Height of the ground at a point of the house's frame, over the ground the house is measured from.
func _ground(p: Vector2) -> float:
	return float(plan.ground_at.call(p)) if plan.has("ground_at") else 0.0


# Steps from floor height y down to the ground, w wide, their top edge at foot (on the wall or deck line); a ramp over them to walk on.
func _steps(foot: Vector3, right: Vector3, out: Vector3, w: float, y: float, col: Color) -> float:
	var far_foot := foot + out * 0.6 - pen.origin
	var down_to := minf(_ground(Vector2(far_foot.dot(pen.r), far_foot.dot(pen.o))), y - 0.02)
	var n := maxi(1, ceili((y - down_to) / RISER - 0.35))
	var rise := RISER if n > 1 else y - down_to
	for k in range(1, n):
		var top := y - rise * k
		var c := foot + out * TREAD * (k - 0.5) + Vector3.UP * ((top + down_to) * 0.5 - 0.15)
		T.box(pen.trim, c, right, out, Vector3(w * 0.5, (top - down_to) * 0.5 + 0.15, TREAD * 0.5), col, T.FRONT | T.TOP | T.SIDES)
	var slope := minf(rise, RISER) / TREAD
	var run := (y + 0.7 - minf(down_to, 0.0)) / slope
	var a := foot + Vector3.UP * y - right * w * 0.5
	var b := foot + Vector3.UP * y + right * w * 0.5
	var fall := run * slope
	var down := out * run - Vector3.UP * fall
	pen.solid(a, b, b + down, a + down)
	for q: Vector3 in [a, b]:
		pen.faces.append_array([q, q + down, q - Vector3.UP * fall])
	return TREAD * (n - 1)


func _note_way(w: Dictionary, kind: String, t: float, d: float, run: float, y: float) -> void:
	for h: Dictionary in w.holes:
		if (h.kind == kind or (kind == "back_door" and h.kind == "patio")) and _is_open(h) and not h.has("second"):
			ways.append({"a": w.a, "right": w.right, "out": w.out, "t_steps": t, "t_door": float(h.t), "depth": d, "run": run, "y": y})


func _deck(a: Vector3, right: Vector3, out: Vector3, t0: float, t1: float, depth: float, y: float, col: Color) -> void:
	var low := -float(plan.get("sink", 0.6)) - 0.1
	var c := a + right * (t0 + t1) * 0.5 + out * depth * 0.5 + Vector3.UP * (y + low) * 0.5
	var half := Vector3((t1 - t0) * 0.5, (y - low) * 0.5, depth * 0.5)
	T.box(pen.trim, c, right, out, half, col)
	pen.solid_box(c, right, out, half)


func _porch(roof_c: Color) -> void:
	var w: Dictionary = plan.walls[plan.door.wall]
	var a := pen.at2(w.a, 0.0)
	var right := pen.dir(w.right)
	var out := pen.dir(w.out)
	var p: Dictionary = plan.porch
	var t := float(plan.door.t)
	var fl := float(plan.floor)
	var y := fl - 0.02
	var old: bool = plan.year < 1945
	var deck_c := T.paint(Color(0.46, 0.42, 0.36), T.WOOD) if (old or plan.type == "trailer") and p.kind in ["full", "door"] else stone
	var t0 := float(p.t0)
	var t1 := float(p.t1)
	var d := float(p.depth)
	_deck(a, right, out, t0, t1, d, y, deck_c)
	var sw := minf(1.5, t1 - t0)
	var st := clampf(t, t0 + sw * 0.5, t1 - sw * 0.5)
	var run := _steps(a + right * st + out * d, right, out, sw, y, stone)
	_note_way(w, "door", st, d, run, y)
	plan.path_from = [(w.a as Vector2) + (w.right as Vector2) * st, w.out, d + run - 0.05]
	var solid := Rect2((w.a as Vector2) + (w.right as Vector2) * t0, Vector2.ZERO)
	solid = solid.expand((w.a as Vector2) + (w.right as Vector2) * t1 + (w.out as Vector2) * (d + run))
	solids.append(solid.abs())
	for h: Dictionary in w.holes:  # the other half of a duplex
		if h.get("second", false):
			_deck(a, right, out, float(h.t) - 0.85, float(h.t) + 0.85, 1.15, y, stone)
			_steps(a + right * float(h.t) + out * 1.15, right, out, 1.5, y, stone)
	var wing: Dictionary = plan.wings[w.wing]
	var eave := float(wing.eave)
	if plan.type == "split":
		eave = 2.9
	elif int(wing.storeys) > 1:
		eave = fl + float(plan.storey) + 0.12
	if p.kind == "full" or p.kind == "recess":
		_porch_roof(a, right, out, t0, t1, d, eave, fl, wing, roof_c, st, sw)
	elif p.kind == "door":
		_porch_gable(a, right, out, t0, t1, d, eave, fl, wing, roof_c, st, sw)
	elif p.kind == "hood" and not cond.burned:
		var room := eave - float(plan.eave_out) * float(wing.slope) - 0.2 if int(wing.storeys) < 2 else 9.0   # under the main roof's edge
		var y1 := minf(fl + 2.42, room - 0.26)
		if y1 > fl + 2.24:
			_hood(a + right * t + Vector3.UP * y1, right, out, roof_c)
	elif fl > 0.4 or rng.randf() < 0.3:
		_rails(a, right, out, t0, t1, d, fl, st, sw)


func _beam_and_posts(a: Vector3, right: Vector3, out: Vector3, t0: float, t1: float, d: float, under: float, fl: float, door_t: float) -> void:
	var n := maxi(1, roundi((t1 - t0) / 2.7))
	for k in n + 1:
		var x := lerpf(t0 + 0.14, t1 - 0.14, float(k) / n)
		if n > 1 and k > 0 and k < n and absf(x - door_t) < 0.8:
			x = door_t + 0.85 * signf(x - door_t + 0.01)
		var foot := a + right * x + out * (d - 0.14) + Vector3.UP * (fl - 0.02)
		if cond.porch_caved and k == 0:
			continue
		Porch._post(pen.trim, foot, under - fl + 0.02, right, out, int(plan.post), wood)
	var m := a + right * (t0 + t1) * 0.5 + Vector3.UP * (under + 0.1)
	T.box(pen.trim, m + out * (d - 0.14), right, out, Vector3((t1 - t0) * 0.5, 0.1, 0.08), wood, T.FRONT | T.BOTTOM | T.SIDES)
	for s: float in [t0 + 0.07, t1 - 0.07]:
		T.box(pen.trim, a + right * s + out * (d * 0.5) + Vector3.UP * (under + 0.1), out, right * signf(s - (t0 + t1) * 0.5), Vector3(d * 0.5, 0.1, 0.07), wood, T.FRONT | T.BOTTOM)


# A shallow roof along the front: it starts a little up the main roof (or on the wall of a two-storey house) and falls to its posts.
func _porch_roof(a: Vector3, right: Vector3, out: Vector3, t0: float, t1: float, d: float, eave: float, fl: float, wing: Dictionary, roof_c: Color, st: float, sw: float) -> void:
	var over := 0.3
	var on_wall: bool = int(wing.storeys) > 1 or plan.type == "split" or (wing.ridge == "z" and wing.roof != "hip")
	var fall := 0.18
	var top := eave + (0.42 if on_wall else 0.12)
	var under := maxf(top - fall * d - 0.32, fl + 2.12)
	fall = (top - under - 0.32) / d
	var back := 0.0
	if not on_wall:
		back = (top - eave) / maxf(float(wing.slope) - fall, 0.05) + 0.1
	var e0 := 0.2 if t0 > 0.3 or on_wall else 0.12
	var hi := a + Vector3.UP * (top + fall * back) - out * back
	var lo := a + Vector3.UP * (top - fall * (d + over)) + out * (d + over)
	var sag := Vector3.DOWN * (0.0 if not cond.porch_caved else minf(under - fl, 1.5))
	pen.roof(hi + right * (t0 - e0), hi + right * (t1 + e0), lo + right * (t1 + e0), lo + right * (t0 - e0) + sag, roof_c, false)
	T.quad(pen.trim, lo + right * (t0 - e0) + sag - Vector3.UP * 0.17, lo + right * (t1 + e0) - Vector3.UP * 0.17, lo + right * (t1 + e0) + Vector3.UP * 0.01, lo + right * (t0 - e0) + sag + Vector3.UP * 0.01, out, wood)
	var ceil := T.paint((plan.trim as Color).lerp(Color(0.5, 0.6, 0.62), 0.35), T.WOOD)
	if not cond.porch_caved:
		var y := Vector3.UP * (under + 0.2)
		T.quad(pen.trim, a + right * t0 + y, a + right * t1 + y, a + right * t1 + out * (d + over) + y, a + right * t0 + out * (d + over) + y, Vector3.DOWN, ceil)
	for s: float in [t0 - e0, t1 + e0]:
		var n := right * signf(s - (t0 + t1) * 0.5)
		var drop := sag if s < t0 else Vector3.ZERO
		T.quad(pen.trim, a + right * s + Vector3.UP * (top + 0.01), lo + right * s + drop + Vector3.UP * 0.01, lo + right * s + drop - Vector3.UP * 0.17, a + right * s + Vector3.UP * minf(under + 0.1, top - 0.17), n, wood)
	_beam_and_posts(a, right, out, t0, t1, d, under, fl, st)
	if plan.type != "ranch" or rng.randf() < 0.3:
		_rails(a, right, out, t0, t1, d, fl, st, sw)


# A small gable over the front door.
func _porch_gable(a: Vector3, right: Vector3, out: Vector3, t0: float, t1: float, d: float, eave: float, fl: float, wing: Dictionary, roof_c: Color, st: float, sw: float) -> void:
	var half := (t1 - t0) * 0.5 + 0.22
	var m := a + right * (t0 + t1) * 0.5
	var slope := clampf(float(wing.slope), 0.35, 0.75)
	var base := maxf(eave - 0.12, fl + 2.45)
	var rise := half * slope
	var on_wall: bool = int(wing.storeys) > 1 or plan.type == "split" or (wing.ridge == "z" and wing.roof != "hip")
	var back := 0.02 if on_wall else maxf(base + rise - eave, 0.0) / float(wing.slope) + 0.1
	var ridge := m + Vector3.UP * (base + rise)
	var f := d + 0.25
	var sag := Vector3.DOWN * (0.9 if cond.porch_caved else 0.0)
	for s: float in [-1.0, 1.0]:
		var low := m + right * s * half + Vector3.UP * base
		var g := sag if s < 0.0 else Vector3.ZERO
		pen.roof(ridge - out * back, ridge + out * f, low + out * f + g, low - out * back, roof_c, false)
		var dir := (low + g - ridge).normalized()
		T.box(pen.trim, (low + g + ridge) * 0.5 + out * (f + 0.012) - Vector3.UP * 0.07, dir, out, Vector3((low + g).distance_to(ridge) * 0.5, 0.085, 0.012), wood, T.FRONT | T.BOTTOM)
		T.quad(pen.trim, low + Vector3.UP * 0.01, low + out * f + g + Vector3.UP * 0.01, low + out * f + g - Vector3.UP * 0.14, low - Vector3.UP * 0.14, right * s, wood)
		T.quad(pen.trim, low - Vector3.UP * 0.14, low + out * f + g - Vector3.UP * 0.14, low + out * f + g - right * s * 0.2 - Vector3.UP * 0.14, low - right * s * 0.2 - Vector3.UP * 0.14, Vector3.DOWN, wood)
	if not cond.porch_caved:
		pen.wall_shape(plan.walls_look if plan.walls_look != "brick" else "siding", plan.wall_number if plan.walls_look != "brick" else plan.siding, m - right * (half - 0.1) + out * (d - 0.06), right, out, [Vector2(0.0, base - 0.02), Vector2(half * 2.0 - 0.2, base - 0.02), Vector2(half - 0.1, base + rise - 0.06)], 0.0, 2.0)
		T.quad(pen.trim, m - right * half + Vector3.UP * (base - 0.03), m + right * half + Vector3.UP * (base - 0.03), m + right * half + out * d + Vector3.UP * (base - 0.03), m - right * half + out * d + Vector3.UP * (base - 0.03), Vector3.DOWN, T.paint((plan.trim as Color).lerp(Color(0.5, 0.6, 0.62), 0.35), T.WOOD))
	_beam_and_posts(a, right, out, t0, t1, d, base - 0.22, fl, st)
	_rails(a, right, out, t0, t1, d, fl, st, sw)


# A little roof on brackets, or a metal awning, over a stoop.
func _hood(c: Vector3, right: Vector3, out: Vector3, roof_c: Color) -> void:
	var hw := 0.85
	if plan.year > 1940 and int(plan.seed) % 3 == 0:
		var awn := T.paint(HouseStyle.pick(HouseStyle.data.shops.awnings, BuildingLooks.rand01(plan.centre, 640)), T.AWNING)
		T.quad(pen.trim, c - right * hw + Vector3.UP * 0.25, c + right * hw + Vector3.UP * 0.25, c + right * hw + out * 1.0 - Vector3.UP * 0.2, c - right * hw + out * 1.0 - Vector3.UP * 0.2, (out + Vector3.UP * 2.0).normalized(), awn,
			[Vector2(0, 0), Vector2(1.7, 0), Vector2(1.7, 1.1), Vector2(0, 1.1)])
		return
	var ridge := c + Vector3.UP * 0.55
	for s: float in [-1.0, 1.0]:
		var low := c + right * s * hw
		pen.roof(ridge, ridge + out * 1.05, low + out * 1.05, low, roof_c, false)
		T.box(pen.trim, (low + ridge) * 0.5 + out * 1.06 - Vector3.UP * 0.05, (low - ridge).normalized(), out, Vector3(low.distance_to(ridge) * 0.5, 0.07, 0.012), wood, T.FRONT | T.BOTTOM)
		T.box(pen.fine, low - right * s * 0.12 + out * 0.4 - Vector3.UP * 0.28, (out + Vector3.UP * 0.7).normalized(), right * s, Vector3(0.45, 0.035, 0.03), wood)
	T.tri(pen.trim, c - right * hw + out * 0.98, c + right * hw + out * 0.98, ridge + out * 0.98 - Vector3.UP * 0.03, out, wood)
	T.quad(pen.trim, c - right * hw, c + right * hw, c + right * hw + out * 1.0, c - right * hw + out * 1.0, Vector3.DOWN, wood)


# Rails along the open sides of a deck, a gap at the steps; some are gone or lean.
func _rails(a: Vector3, right: Vector3, out: Vector3, t0: float, t1: float, d: float, fl: float, st: float, sw: float) -> void:
	if cond.burned:
		return
	var f := d - 0.14
	var runs := [[Vector2(t0 + 0.12, 0.05), Vector2(t0 + 0.12, f)], [Vector2(t1 - 0.12, 0.05), Vector2(t1 - 0.12, f)],
		[Vector2(t0 + 0.12, f), Vector2(st - sw * 0.5 - 0.02, f)], [Vector2(st + sw * 0.5 + 0.02, f), Vector2(t1 - 0.12, f)]]
	for i in runs.size():
		var p0: Vector2 = runs[i][0]
		var p1: Vector2 = runs[i][1]
		if p0.distance_to(p1) < 0.35 or (p1.x < p0.x - 0.01) or rng.randf() < 0.16:
			continue
		var y := Vector3.UP * fl
		var p := a + right * p0.x + out * p0.y + y
		var q := a + right * p1.x + out * p1.y + y - Vector3.UP * (0.22 if rng.randf() < 0.12 else 0.0)
		var way := (q - p).normalized()
		var n := way.cross(Vector3.UP).normalized()
		var l := p.distance_to(q) * 0.5
		T.box(pen.trim, (p + q) * 0.5 + Vector3.UP * 0.88, way, n, Vector3(l, 0.03, 0.045), wood)
		T.box(pen.fine, (p + q) * 0.5 + Vector3.UP * 0.12, way, n, Vector3(l, 0.03, 0.03), wood)
		var many := int(l * 2.0 / 0.14)
		for k in range(1, many):
			if rng.randf() < 0.07:
				continue
			var m := p.lerp(q, float(k) / many)
			T.quad(pen.fine, m + Vector3.UP * 0.14 - way * 0.018, m + Vector3.UP * 0.14 + way * 0.018, m + Vector3.UP * 0.86 + way * 0.018, m + Vector3.UP * 0.86 - way * 0.018, n, wood)


func _back_steps() -> void:
	var w: Dictionary = plan.walls[plan.back.wall]
	var a := pen.at2(w.a, 0.0)
	var right := pen.dir(w.right)
	var out := pen.dir(w.out)
	var t := float(plan.back.t)
	var half := 0.75
	var d := 1.1
	var col := stone
	for h: Dictionary in w.holes:
		if h.kind == "patio":
			half = 1.7
			d = 2.4
			col = T.paint(Color(0.42, 0.37, 0.30), T.WOOD)
	var y := float(plan.floor) - 0.02
	var t0 := maxf(t - half, 0.0)
	var t1 := minf(t + half, float(w.len))
	_deck(a, right, out, t0, t1, d, y, col)
	var run := _steps(a + right * t + out * d, right, out, minf(1.4, t1 - t0), y, col)
	_note_way(w, "back_door", t, d, run, y)
	var solid := Rect2((w.a as Vector2) + (w.right as Vector2) * t0, Vector2.ZERO)
	solids.append(solid.expand((w.a as Vector2) + (w.right as Vector2) * t1 + (w.out as Vector2) * (d + run)).abs())


func _chimney() -> void:
	var c: Dictionary = plan.chimney
	if c.is_empty():
		return
	var m: Dictionary = plan.wings[0]
	var ridge := float(m.eave) + float(m.rise)
	var look := "brick" if not c.stone else "concrete"
	var number: int = plan.brick if look == "brick" else 32 + int(plan.seed) % 16
	var hw := float(c.w) * 0.5
	var mid: Vector3
	var right := pen.r
	var out := pen.o
	var y0 := float(m.eave)
	var deep := 0.31
	if c.kind == "outside":
		var w: Dictionary = plan.walls[c.wall]
		right = pen.dir(w.right)
		out = pen.dir(w.out)
		mid = pen.at2(w.a, 0.0) + right * float(c.t) + out * 0.25
		var shoulder := float(plan.floor) + 1.75
		_stack(look, number, mid, right, out, hw, 0.3, -0.5, shoulder)
		# shoulders: the broad firebox narrows to the flue
		for s: float in [-1.0, 1.0]:
			var p0 := mid + right * s * hw + Vector3.UP * shoulder
			var p1 := mid + right * s * 0.33 + Vector3.UP * (shoulder + (hw - 0.33) * 1.2)
			T.quad(pen.trim, p0 - out * 0.3, p0 + out * 0.3, p1 + out * 0.3, p1 - out * 0.3, (right * s + Vector3.UP).normalized(), stone)
			pen.wall_shape(look, number, mid + out * 0.3, right, out, [Vector2(s * 0.33, shoulder), Vector2(s * hw, shoulder), Vector2(s * 0.33, shoulder + (hw - 0.33) * 1.2)])
		hw = 0.33
		deep = 0.3
		y0 = shoulder
	else:
		var r: Rect2 = m.rect
		var along: float = c.along * (r.size.x if m.ridge == "x" else r.size.y) * 0.5
		var across: float = c.across * (r.size.y if m.ridge == "x" else r.size.x) * 0.5
		var q := r.get_center() + (Vector2(along, across) if m.ridge == "x" else Vector2(across, along))
		mid = pen.at2(q, 0.0)
	var top := ridge + 0.75
	if rng.randf() < 0.12:
		top = ridge + 0.1  # its head fell off
	_stack(look, number, mid, right, out, hw, deep, y0, top)
	var cap := T.paint(Color(0.5, 0.48, 0.44), T.STONE)
	T.box(pen.trim, mid + Vector3.UP * (top + 0.04), right, out, Vector3(hw + 0.06, 0.05, deep + 0.06), cap)
	T.box(pen.trim, mid + Vector3.UP * (top + 0.04), -right, -out, Vector3(hw + 0.06, 0.05, deep + 0.06), cap, T.FRONT)
	T.post(pen.fine, mid + Vector3.UP * (top + 0.08), 0.28, 0.13, 0.11, 6, T.paint(Color(0.48, 0.28, 0.2), T.STONE))


func _stack(look: String, number: int, mid: Vector3, right: Vector3, out: Vector3, hw: float, hd: float, y0: float, y1: float) -> void:
	for s: Array in [[out, right, hd, hw], [-out, -right, hd, hw], [right, -out, hw, hd], [-right, out, hw, hd]]:
		var a: Vector3 = mid + (s[0] as Vector3) * float(s[2]) - (s[1] as Vector3) * float(s[3])
		pen.wall_shape(look, number, a, s[1], s[0], [Vector2(0.0, y0), Vector2(float(s[3]) * 2.0, y0), Vector2(float(s[3]) * 2.0, y1), Vector2(0.0, y1)], 0.0, 2.0)


# What hangs on real walls: electric meter with its pipe, gas meter, air conditioner on a pad, porch lamp, hose tap, dryer vent.
func _service() -> void:
	var sides: Array = plan.walls.filter(func(w: Dictionary) -> bool: return w.low and w.side in ["l", "r", "b"] and float(w.len) > 3.0)
	if sides.is_empty() or plan.type == "flats":
		return
	var grey := T.paint(Color(0.46, 0.47, 0.46), T.METAL)
	var w: Dictionary = sides[rng.randi() % sides.size()]
	for tries in 6:
		var t := rng.randf_range(0.6, float(w.len) - 0.6)
		if not _free(w, t, 0.35):
			continue
		var c := pen.at2(w.a, 1.5) + pen.dir(w.right) * t
		var out := pen.dir(w.out)
		var right := pen.dir(w.right)
		T.box(pen.fine, c + out * 0.06, right, out, Vector3(0.14, 0.2, 0.06), grey)
		T.box(pen.fine, c + out * 0.13 + Vector3.UP * 0.05, right, out, Vector3(0.075, 0.075, 0.02), T.paint(Color(0.12, 0.13, 0.13), T.PRINT))
		T.box(pen.fine, c + out * 0.04 + Vector3.UP * ((float(w.y1) - 1.5) * 0.5 + 0.2), right, out, Vector3(0.025, (float(w.y1) - 1.5) * 0.5 - 0.1, 0.025), grey, T.FRONT | T.SIDES)
		break
	w = sides[rng.randi() % sides.size()]
	if plan.year > 1945 and rng.randf() < 0.7:
		for tries in 6:
			var t := rng.randf_range(0.9, float(w.len) - 0.9)
			if not _free(w, t, 0.6) or (int(plan.back.wall) >= 0 and plan.walls[plan.back.wall] == w and absf(t - float(plan.back.t)) < 2.6):
				continue
			var c := pen.at2(w.a, 0.0) + pen.dir(w.right) * t + pen.dir(w.out) * 0.7
			var col := T.paint(Color(0.55, 0.54, 0.49).darkened(rng.randf() * 0.3), T.METAL)
			T.box(pen.fine, c + Vector3.UP * -0.02, pen.dir(w.right), pen.dir(w.out), Vector3(0.5, 0.1, 0.5), stone)
			for q: Array in [[pen.dir(w.right), pen.dir(w.out)], [-pen.dir(w.out), pen.dir(w.right)], [pen.dir(w.out), -pen.dir(w.right)], [-pen.dir(w.right), -pen.dir(w.out)]]:
				T.plate(pen.fine, c + Vector3.UP * 0.46 + q[1] * 0.38, q[0], Vector3.UP, q[1], Vector2(0.38, 0.38), Color(col.r, col.g, col.b, T.paint(col, T.LOUVRE).a), Vector2(-0.38, -0.38), Vector2(0.38, 0.38))
			T.quad(pen.fine, c + Vector3(0, 0.84, 0) - pen.r * 0.4 - pen.o * 0.4, c + Vector3(0, 0.84, 0) + pen.r * 0.4 - pen.o * 0.4, c + Vector3(0, 0.84, 0) + pen.r * 0.4 + pen.o * 0.4, c + Vector3(0, 0.84, 0) - pen.r * 0.4 + pen.o * 0.4, Vector3.UP, col)
			T.post(pen.fine, c + Vector3.UP * 0.85, 0.01, 0.3, 0.3, 10, T.paint(Color(0.1, 0.1, 0.1), T.DARK))
			break
	for d: Dictionary in plan.walls[maxi(int(plan.door.wall), 0)].holes:  # a lamp beside the front door
		if d.kind == "door" and rng.randf() < 0.75:
			var f: Array = d.get("frame", [])
			if not f.is_empty():
				var c: Vector3 = f[0] + (f[1] as Vector3) * 0.75 + Vector3.UP * 0.75 + (f[2] as Vector3) * 0.09
				T.box(pen.fine, c, f[1], f[2], Vector3(0.06, 0.12, 0.06), T.paint(Color(0.1, 0.09, 0.08), T.METAL))


func _free(w: Dictionary, t: float, half: float) -> bool:
	for h: Dictionary in w.holes:
		if int(h.level) <= 0 and absf(float(h.t) - t) < half + float(h.w) * 0.5:
			return false
	return not w.has("blocked") or absf(t - (w.blocked as Vector2).x) > half + (w.blocked as Vector2).y
