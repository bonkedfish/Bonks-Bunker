# HousePorch - D-218: what stands on and over a generated house's porch deck: posts, beam, a gabled, sloped or flat roof, rails with
# balusters. Some houses get a sloped roof along more of the front. The deck and the steps themselves stay HouseDetails' boxes
# (porch_steps.gd finds them by their size). Looks only, no collision, as before. Offline only.
# Depends on: trim_mesh.gd, BuildingLooks (rand01).
extends RefCounted

const T := preload("res://tools/map_import/trim_mesh.gd")
const GABLE := 0
const SLOPE := 1
const FLAT := 2


# base = foot of the wall under the door's middle; along = [metres free to the left, to the right] of it on this wall.
static func add(cell: Dictionary, base: Vector3, right: Vector3, out: Vector3, floor_y: float, ground: float, wall_top: float, door_h: float,
		size: Dictionary, style: Dictionary, trim_col: Color, roof_col: Color, burned: bool, along: Array, key: Vector2) -> void:
	var st: SurfaceTool = cell.trim_st
	var pw := float(size.w_m) * 0.5
	var pd := float(size.d_m)
	var under := maxf(minf(floor_y + float(size.roof_h_m), wall_top - 0.12), floor_y + door_h + 0.14)
	var wood := T.paint(trim_col, T.WOOD)
	var x0 := -pw
	var x1 := pw
	var kind: int = style.porch
	if style.wide_porch and float(along[0]) + float(along[1]) > 7.0:
		kind = SLOPE
		x0 = -minf(float(along[0]) - 0.15, pw + 3.2 * (1 + int(BuildingLooks.rand01(key, 230) * 1.99)))
		x1 = minf(float(along[1]) - 0.15, pw + 3.2 * int(BuildingLooks.rand01(key, 231) * 2.99))
	var posts: Array[float] = [-pw + 0.12, pw - 0.12]
	if x0 < -pw - 0.8:
		posts.append(x0 + 0.12)
		if x0 < -pw - 3.6:
			posts.append((x0 - pw) * 0.5)
	if x1 > pw + 0.8:
		posts.append(x1 - 0.12)
		if x1 > pw + 3.6:
			posts.append((x1 + pw) * 0.5)
	for x: float in posts:
		var on_deck := absf(x) < pw
		var foot := base + right * x + out * (pd - 0.14) + Vector3.UP * (floor_y if on_deck else ground - 0.1)
		if not on_deck:
			T.box(st, foot + Vector3.UP * 0.14, right, out, Vector3(0.17, 0.14, 0.17), T.paint(Color(0.5, 0.48, 0.44), T.STONE), T.FRONT | T.TOP | T.SIDES)
		_post(st, foot, under - foot.y, right, out, style.post, wood)
	var mid := (x0 + x1) * 0.5
	var hw := (x1 - x0) * 0.5
	var c := base + right * mid + Vector3.UP * under
	T.box(st, c + out * (pd - 0.14) + Vector3.UP * 0.1, right, out, Vector3(hw, 0.1, 0.08), wood, T.FRONT | T.BOTTOM | T.SIDES)
	for s: float in [-1.0, 1.0]:
		T.box(st, c + right * s * (hw - 0.07) + out * (pd * 0.5 - 0.1) + Vector3.UP * 0.1, out, right * s, Vector3(pd * 0.5 - 0.1, 0.1, 0.07), wood, T.FRONT)
	T.quad(st, c - right * hw + Vector3.UP * 0.12, c + right * hw + Vector3.UP * 0.12, c + right * hw + out * (pd - 0.2) + Vector3.UP * 0.12,
		c - right * hw + out * (pd - 0.2) + Vector3.UP * 0.12, Vector3.DOWN, T.paint(trim_col.lerp(Color(0.5, 0.6, 0.62), 0.35), T.WOOD))  # ceiling
	var top := under + 0.2
	var e := hw + 0.22   # eaves past the posts
	var f := pd + 0.2
	if kind == GABLE:
		var rise := e * 0.5
		var m := base + right * mid
		var back := -1.4  # runs into the main roof
		var ridge := m + Vector3.UP * (top + rise)
		for s: float in [-1.0, 1.0]:
			var low := m + right * s * e + Vector3.UP * top
			var n := (right * s * rise + Vector3.UP * e).normalized()
			_roof(cell, ridge + out * back, ridge + out * f, low + out * f, low + out * back, n, roof_col)
			var dir := (low - ridge).normalized()
			var mid_rake := (low + ridge) * 0.5 + out * (f + 0.012) - Vector3.UP * 0.06
			T.box(st, mid_rake, dir, out, Vector3(low.distance_to(ridge) * 0.5, 0.075, 0.012), wood, T.FRONT | T.BOTTOM)
			T.quad(st, low + out * 0.0, low + out * f, low + out * f - Vector3.UP * 0.1, low - Vector3.UP * 0.1, right * s, wood)
		T.tri(st, m - right * (e - 0.1) + out * (f - 0.12) + Vector3.UP * top, m + right * (e - 0.1) + out * (f - 0.12) + Vector3.UP * top,
			m + out * (f - 0.12) + Vector3.UP * (top + rise - 0.04), out, wood)
	elif kind == SLOPE:
		var rise := 0.52
		var m := base + right * mid
		var a := m + Vector3.UP * (top + rise)
		var b := m + Vector3.UP * top + out * f
		_roof(cell, a - right * e, a + right * e, b + right * e, b - right * e, (out * rise + Vector3.UP * f).normalized(), roof_col)
		T.box(st, b - Vector3.UP * 0.06, right, out, Vector3(e, 0.075, 0.015), wood, T.FRONT | T.BOTTOM | T.SIDES)
		for s: float in [-1.0, 1.0]:
			T.tri(st, a + right * s * (e - 0.05) - Vector3.UP * 0.02, b + right * s * (e - 0.05) - Vector3.UP * 0.02, m + right * s * (e - 0.05) + Vector3.UP * top, right * s, wood)
	else:
		T.box(st, base + right * mid + out * f * 0.5 + Vector3.UP * (top + 0.05), right, out, Vector3(e, 0.09, f * 0.5), wood, T.FRONT | T.BOTTOM | T.SIDES)
		var y := Vector3.UP * (top + 0.145)
		var m := base + right * mid + y
		_roof(cell, m - right * e, m + right * e, m + right * e + out * f, m - right * e + out * f, Vector3.UP, roof_col.darkened(0.25))
	if style.rail and not burned:
		_rails(st, base, right, out, floor_y, pw, pd, style.post, wood, key)


static func _post(st: SurfaceTool, foot: Vector3, h: float, right: Vector3, out: Vector3, kind: int, wood: Color) -> void:
	const F := T.FRONT | T.SIDES
	if kind == 0:
		T.box(st, foot + Vector3.UP * h * 0.5, right, out, Vector3(0.065, h * 0.5, 0.065), wood, F)
		T.box(st, foot + Vector3.UP * 0.09, right, out, Vector3(0.095, 0.09, 0.095), wood, F | T.TOP)
		T.box(st, foot + Vector3.UP * (h - 0.05), right, out, Vector3(0.1, 0.05, 0.1), wood, F | T.BOTTOM)
	elif kind == 1:  # tapered column on a brick pier
		T.box(st, foot + Vector3.UP * 0.42, right, out, Vector3(0.2, 0.42, 0.2), T.paint(Color(0.45, 0.25, 0.19), T.STONE), F)
		T.box(st, foot + Vector3.UP * 0.87, right, out, Vector3(0.24, 0.035, 0.24), T.paint(Color(0.55, 0.52, 0.47), T.STONE), F | T.TOP | T.BOTTOM)
		T.post(st, foot + Vector3.UP * 0.9, h - 0.9, 0.19, 0.13, 4, wood, (right + out).normalized())
	else:
		T.post(st, foot, h, 0.075, 0.06, 6, wood, right)
		T.box(st, foot + Vector3.UP * 0.05, right, out, Vector3(0.1, 0.05, 0.1), wood, F | T.TOP)
		T.box(st, foot + Vector3.UP * (h - 0.04), right, out, Vector3(0.1, 0.04, 0.1), wood, F | T.BOTTOM)


# Along both sides of the deck and beside the steps.
static func _rails(st: SurfaceTool, base: Vector3, right: Vector3, out: Vector3, y: float, pw: float, pd: float, post: int, wood: Color, key: Vector2) -> void:
	var front := pd - 0.14
	var runs := [[Vector2(-pw + 0.12, 0.05), Vector2(-pw + 0.12, front)], [Vector2(pw - 0.12, 0.05), Vector2(pw - 0.12, front)],
		[Vector2(-pw + 0.12, front), Vector2(-0.82, front)], [Vector2(0.82, front), Vector2(pw - 0.12, front)]]
	var wide := 0.02 if post != 2 else 0.013
	for i in runs.size():
		var r := BuildingLooks.rand01(key + Vector2(i, 0), 232)
		if r < 0.14:
			continue  # gone
		var p0: Vector2 = runs[i][0]
		var p1: Vector2 = runs[i][1]
		var a := base + right * p0.x + out * p0.y + Vector3.UP * y
		var b := base + right * p1.x + out * p1.y + Vector3.UP * y
		if r < 0.24:
			b += Vector3.DOWN * 0.25  # sagging
		var dir := (b - a).normalized()
		var n := dir.cross(Vector3.UP).normalized()
		var l := a.distance_to(b) * 0.5
		T.box(st, (a + b) * 0.5 + Vector3.UP * 0.86, dir, n, Vector3(l, 0.025, 0.04), wood, T.FRONT | T.TOP)
		T.box(st, (a + b) * 0.5 + Vector3.UP * 0.12, dir, n, Vector3(l, 0.025, 0.025), wood, T.FRONT | T.TOP)
		var many := int(l * 2.0 / 0.15)
		for k in range(1, many):
			if BuildingLooks.rand01(key + Vector2(i, k), 233) < 0.1:
				continue
			var m := a.lerp(b, float(k) / many)
			T.quad(st, m + Vector3.UP * 0.13 - dir * wide, m + Vector3.UP * 0.13 + dir * wide, m + Vector3.UP * 0.85 + dir * wide, m + Vector3.UP * 0.85 - dir * wide, n, wood)


# A piece of shingled roof: a, b on the high edge, c, d on the low one.
static func _roof(cell: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	cell.pitched_used = true
	var w := a.distance_to(b)
	var l := b.distance_to(c)
	T.quad(cell.pitched_st, a, b, c, d, n, col, [Vector2(0, 0.2), Vector2(w, 0.2), Vector2(w, 0.2 + l), Vector2(0, 0.2 + l)])
