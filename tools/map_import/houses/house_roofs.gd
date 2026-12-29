# HouseRoofs - D-224: the roofs of one planned house, wing by wing: gables, hips and lean-tos that run into each other, with overhang,
# soffit, fascia, bargeboards, gutters and downspouts; gable walls with their attic window, vent or half timbering; dormers; a hole
# with broken rafters where one fell in. Offline only. Depends on: house_pen.gd, trim_mesh.gd, house_windows.gd, HouseStyle.
extends RefCounted

const Pen := preload("res://tools/map_import/houses/house_pen.gd")
const T := preload("res://tools/map_import/trim_mesh.gd")
const Win := preload("res://tools/map_import/house_windows.gd")
const BOARD := 0.17

var pen: Pen
var plan: Dictionary
var col: Color        # roof colour, alpha = kind for the shader
var wood: Color       # painted trim
var gutter: Color
var rng := RandomNumberGenerator.new()
var hole_at := {}     # where the roof fell in: {wing, side, s0, s1}


func _init(p: Pen, the_plan: Dictionary, roof_col: Color, trim_col: Color) -> void:
	pen = p
	plan = the_plan
	col = roof_col
	wood = T.paint(trim_col, T.WOOD)
	gutter = T.paint(trim_col.lerp(Color(0.62, 0.62, 0.6), 0.4), T.METAL)
	rng.seed = int(plan.seed) + 7


func build(caved: bool) -> void:
	for i in plan.wings.size():
		var w: Dictionary = plan.wings[i]
		if w.role == "porch":
			continue
		if w.roof == "hip":
			_hip(w, caved and i == 0)
		elif w.roof == "lean":
			_lean(w)
		else:
			_gable(i, w, caved and i == 0)
	for d: Dictionary in plan.dormers:
		_dormer(float(d.x))


# What stands against this end of a gable roof: [how far the roof runs on into it, is the gable wall seen, does the roof stand out past it].
func _end(i: int, w: Dictionary, end: Vector2, line: float) -> Array:
	var along_x: bool = w.ridge == "x"
	var r: Rect2 = w.rect
	var top := float(w.eave) + float(w.rise)
	for k in plan.wings.size():
		var n: Dictionary = plan.wings[k]
		if k == i or n.role == "porch":
			continue
		var q: Rect2 = n.rect
		var near := q.position.x if along_x else q.position.y
		var far := q.end.x if along_x else q.end.y
		var face := near if (end.x + end.y) > 0.0 else far
		if absf(face - line) > 0.3:
			continue
		var a0 := r.position.y if along_x else r.position.x
		var a1 := r.end.y if along_x else r.end.x
		var b0 := q.position.y if along_x else q.position.x
		var b1 := q.end.y if along_x else q.end.x
		if minf(a1, b1) - maxf(a0, b0) < (a1 - a0) * 0.5:
			continue
		var over := float(n.eave) + float(n.rise)
		if n.roof == "lean":
			continue
		var side_on: bool = n.roof == "hip" or n.ridge != w.ridge
		if side_on and top <= over + 0.05 and float(w.eave) >= float(n.eave) - 0.1:
			return [maxf(top - float(n.eave), 0.1) / float(n.slope) + 0.1, false, false]
		if float(n.eave) >= top - 0.1 or (not side_on and over >= top - 0.05):
			return [0.02, false, false]
		return [0.0, true, over < float(w.eave) + 0.4]
	return [0.0, true, true]


func _gable(i: int, w: Dictionary, caved: bool) -> void:
	var r: Rect2 = w.rect
	var along_x: bool = w.ridge == "x"
	var u := Vector2(1, 0) if along_x else Vector2(0, 1)
	var v := Vector2(0, 1) if along_x else Vector2(1, 0)
	var c := r.get_center()
	var hl := (r.size.x if along_x else r.size.y) * 0.5
	var hw := (r.size.y if along_x else r.size.x) * 0.5
	var ov := float(plan.eave_out) * (0.8 if int(w.parent) >= 0 else 1.0)
	var rk := float(plan.rake_out)
	var e1 := _end(i, w, u, (c.x if along_x else c.y) + hl)
	var e0 := _end(i, w, -u, (c.x if along_x else c.y) - hl)
	var s1 := hl + (rk if e1[2] else float(e1[0]))
	var s0 := -hl - (rk if e0[2] else float(e0[0]))
	var eave := float(w.eave)
	var ridge := eave + float(w.rise)
	var low := eave - ov * float(w.slope)
	var p := func(s: float, y: float, x: float) -> Vector3: return pen.at2(c + u * s + v * x, y)
	for side: float in [-1.0, 1.0]:
		var spans := [[s0, s1, 0.0, 1.0]]
		if caved and side > 0.0:  # part of the roof fell in
			var h0 := lerpf(s0, s1, rng.randf_range(0.15, 0.35))
			var h1 := h0 + minf(rng.randf_range(2.2, 4.0), (s1 - s0) * 0.4)
			spans = [[s0, h0, 0.0, 1.0], [h1, s1, 0.0, 1.0], [h0, h1, 0.72, 1.0]]
			_hole(p, h0, h1, ridge, low, (hw + ov) * side)
		for sp: Array in spans:
			var f0: float = sp[2]
			pen.roof(p.call(sp[0], lerpf(ridge, low, f0), (hw + ov) * side * f0), p.call(sp[1], lerpf(ridge, low, f0), (hw + ov) * side * f0),
				p.call(sp[1], low, (hw + ov) * side), p.call(sp[0], low, (hw + ov) * side), col, true, f0 * Vector2(hw + ov, ridge - low).length(), sp[0] - s0)
		_eave(p.call(s0, low, (hw + ov) * side), p.call(s1, low, (hw + ov) * side), p.call(s0, eave, hw * side), p.call(s1, eave, hw * side), pen.dir(v * side), pen.dir(u), e0[2], e1[2])
	var ends := [[e1, s1, 1.0], [e0, s0, -1.0]]
	for e: Array in ends:
		var out := pen.dir(u * float(e[2]))
		var on: float = hl * float(e[2])
		if e[0][1]:
			_gable_wall(i, w, c + u * on, u * float(e[2]), hw, eave, float(w.rise))
		if not e[0][2]:
			continue
		for side: float in [-1.0, 1.0]:  # bargeboards and what is under them
			var a: Vector3 = p.call(e[1], ridge, 0.0)
			var b: Vector3 = p.call(e[1], low, (hw + ov) * side)
			var d := Vector3.UP * BOARD
			T.quad(pen.trim, a + Vector3.UP * 0.015, b + Vector3.UP * 0.015, b - d, a - d, out, wood)
			T.quad(pen.trim, a - Vector3.UP * 0.05, b - Vector3.UP * 0.05, b - out * rk - Vector3.UP * 0.05, a - out * rk - Vector3.UP * 0.05, Vector3.DOWN, wood)


# The low edge of a roof: soffit, fascia, gutter, a downspout. a, b = the edge, wa, wb = the wall's top below it.
func _eave(a: Vector3, b: Vector3, wa: Vector3, wb: Vector3, out: Vector3, along: Vector3, open_a := true, open_b := true) -> void:
	T.quad(pen.trim, a - Vector3.UP * 0.14, b - Vector3.UP * 0.14, wb + Vector3.UP * (a.y - 0.14 - wb.y), wa + Vector3.UP * (a.y - 0.14 - wa.y), Vector3.DOWN, wood)
	T.quad(pen.trim, a - Vector3.UP * BOARD, b - Vector3.UP * BOARD, b + Vector3.UP * 0.012, a + Vector3.UP * 0.012, out, wood)
	if rng.randf() < 0.15 or a.distance_to(b) < 1.5:
		return  # the gutter came down
	var sag := Vector3.DOWN * (rng.randf_range(0.05, 0.22) if rng.randf() < 0.2 else 0.0)
	var g := out * 0.12
	T.quad(pen.fine, a + g, b + g + sag, b + out * 0.075 + sag - Vector3.UP * 0.11, a + out * 0.075 - Vector3.UP * 0.11, out, gutter)
	T.quad(pen.fine, a - Vector3.UP * 0.11, b - Vector3.UP * 0.11 + sag, b + out * 0.075 + sag - Vector3.UP * 0.11, a + out * 0.075 - Vector3.UP * 0.11, Vector3.DOWN, gutter)
	T.quad(pen.fine, a + g, b + g + sag, b + g + sag - out * 0.02, a + g - out * 0.02, Vector3.UP, gutter)
	if not open_a and not open_b:
		return
	var end := b - along * 0.5 + sag if open_b and (not open_a or rng.randf() < 0.5) else a + along * 0.5
	var flat := out * (wa - a).dot(out)
	var top := end + out * 0.05 - Vector3.UP * 0.1
	var bend := end + flat + out * 0.05 - Vector3.UP * 0.42
	var foot := Vector3(bend.x, pen.origin.y + 0.12, bend.z)
	for seg: Array in [[top, bend], [bend, foot]]:
		var way: Vector3 = (seg[1] - seg[0]).normalized()
		var n := along.cross(way).normalized()
		if n.dot(out) < 0.0:
			n = -n
		T.box(pen.fine, (seg[0] + seg[1]) * 0.5, way, n, Vector3((seg[0] as Vector3).distance_to(seg[1]) * 0.5, 0.045, 0.03), gutter, T.FRONT | T.TOP | T.BOTTOM)


func _gable_wall(i: int, w: Dictionary, mid: Vector2, out2: Vector2, hw: float, eave: float, rise: float) -> void:
	var right2 := Vector2(out2.y, -out2.x)
	var out := pen.dir(out2)
	var right := pen.dir(right2)
	var a := pen.at2(mid - right2 * hw, 0.0)
	var front: bool = out2.y > 0.5
	var look: String = plan.walls_look
	var number: int = plan.wall_number
	if look == "brick" and (plan.year > 1935 or w.role != "main"):
		look = "siding"
		number = plan.siding
	pen.wall_shape(look, number | (8 * 16 if look == "siding" else 0), a, right, out, [Vector2(0.0, eave), Vector2(hw * 2.0, eave), Vector2(hw, eave + rise)], float(i) * 7.0, 2.0)
	pen.faces.append_array([pen.at2(mid - right2 * hw, eave), pen.at2(mid + right2 * hw, eave), pen.at2(mid, eave + rise)])
	if front and rise > 0.9:  # a board between wall and gable
		T.box(pen.trim, pen.at2(mid, eave + 0.02) + out * 0.02, right, out, Vector3(hw, 0.09, 0.02), wood, T.FRONT | T.TOP | T.BOTTOM)
	var m := pen.at2(mid, eave + rise * 0.42)
	var key: Vector2 = plan.centre + mid
	if rise > 2.2 and (plan.get("attic", false) or front):
		var many := 2 if rise > 2.9 and hw > 3.4 and plan.get("attic", false) else 1
		for k in many:
			var c := m + right * (0.0 if many == 1 else (k - 0.5) * 1.5) - Vector3.UP * (0.0 if many == 1 else 0.25)
			Win.glass(pen.trim, c, right, out, 0.8, 1.05 if rise > 2.6 else 0.8, Win.state(key + Vector2(k, 0), pen.burn > 0.5, false), plan.bars if plan.bars != 3 else 0, key + Vector2(k, 0))
			Win.casing(pen.trim, c, right, out, 0.8, 1.05 if rise > 2.6 else 0.8, wood, 0.05, 0.09, front)
	elif rise > 1.0:
		var hs := Vector2(0.2, 0.24) if rise < 1.7 else Vector2(0.28, 0.36)
		T.plate(pen.trim, pen.at2(mid, eave + rise * 0.6) + out * 0.03, right, Vector3.UP, out, hs, T.paint(Color(wood.r, wood.g, wood.b).darkened(0.15), T.LOUVRE), -hs, hs)
	if plan.type in ["bungalow", "folk"] and front:  # knee brackets
		for z: float in [-0.9, 0.9]:
			var q := pen.at2(mid + right2 * hw * z, eave + rise * (1.0 - absf(z)) - 0.22)
			T.box(pen.fine, q + out * float(plan.rake_out) * 0.5, out, right, Vector3(float(plan.rake_out) * 0.5, 0.05, 0.05), wood)


func _hip(w: Dictionary, caved: bool) -> void:
	var r: Rect2 = w.rect
	var along_x := r.size.x >= r.size.y
	var u := Vector2(1, 0) if along_x else Vector2(0, 1)
	var v := Vector2(0, 1) if along_x else Vector2(1, 0)
	var c := r.get_center()
	var hl := maxf(r.size.x, r.size.y) * 0.5
	var hw := minf(r.size.x, r.size.y) * 0.5
	var ov := float(plan.eave_out)
	var eave := float(w.eave)
	var ridge := eave + float(w.rise)
	var low := eave - ov * float(w.slope)
	var half := maxf(hl - hw, 0.0)
	var p := func(s: float, y: float, x: float) -> Vector3: return pen.at2(c + u * s + v * x, y)
	for side: float in [-1.0, 1.0]:
		if caved and side > 0.0 and half > 1.2:
			var h0 := -half + 0.2
			var h1 := minf(h0 + 3.0, half)
			var f := 0.7
			var lo_a: Vector3 = p.call(-hl - ov, low, (hw + ov) * side)
			var lo_b: Vector3 = p.call(hl + ov, low, (hw + ov) * side)
			var top_h0: Vector3 = p.call(h0, ridge, 0.0)
			var top_h1: Vector3 = p.call(h1, ridge, 0.0)
			var e0: Vector3 = p.call(h0, low, (hw + ov) * side)
			var e1: Vector3 = p.call(h1, low, (hw + ov) * side)
			pen.roof(p.call(-half, ridge, 0.0), top_h0, e0, lo_a, col)
			pen.roof(top_h1, p.call(half, ridge, 0.0), lo_b, e1, col)
			pen.roof(top_h0.lerp(e0, f), top_h1.lerp(e1, f), e1, e0, col, true, 3.0)
			_hole(p, h0, h1, ridge, low, (hw + ov) * side)
		else:
			pen.roof(p.call(-half, ridge, 0.0), p.call(half, ridge, 0.0), p.call(hl + ov, low, (hw + ov) * side), p.call(-hl - ov, low, (hw + ov) * side), col)
		pen.roof(p.call(half * side, ridge, 0.0), p.call(half * side, ridge, 0.0), p.call((hl + ov) * side, low, hw + ov), p.call((hl + ov) * side, low, -hw - ov), col)
		_eave(p.call(-hl - ov, low, (hw + ov) * side), p.call(hl + ov, low, (hw + ov) * side), p.call(-hl, eave, hw * side), p.call(hl, eave, hw * side), pen.dir(v * side), pen.dir(u))
		_eave(p.call((hl + ov) * side, low, -hw - ov), p.call((hl + ov) * side, low, hw + ov), p.call(hl * side, eave, -hw), p.call(hl * side, eave, hw), pen.dir(u * side), pen.dir(v))


# A lean-to against a higher wall.
func _lean(w: Dictionary) -> void:
	var r: Rect2 = w.rect
	var out2: Vector2 = {"f": Vector2(0, 1), "b": Vector2(0, -1), "r": Vector2(1, 0), "l": Vector2(-1, 0)}.get(w.side, Vector2(0, 1))
	var right2 := Vector2(out2.y, -out2.x)
	var deep := r.size.y if absf(out2.y) > 0.5 else r.size.x
	var half := (r.size.x if absf(out2.y) > 0.5 else r.size.y) * 0.5
	var c := r.get_center() - out2 * deep * 0.5
	var ov := minf(float(plan.eave_out), 0.35)
	var eave := float(w.eave)
	var top := eave + float(w.rise)
	var low := eave - ov * float(w.slope)
	var a := pen.at2(c - right2 * (half + 0.15), top)
	var b := pen.at2(c + right2 * (half + 0.15), top)
	var d := pen.at2(c - right2 * (half + 0.15) + out2 * (deep + ov), low)
	var e := pen.at2(c + right2 * (half + 0.15) + out2 * (deep + ov), low)
	pen.roof(a, b, e, d, col)
	_eave(d, e, pen.at2(c - right2 * half + out2 * deep, eave), pen.at2(c + right2 * half + out2 * deep, eave), pen.dir(out2), pen.dir(right2))
	for s: float in [-1.0, 1.0]:
		var n := pen.dir(right2 * s)
		var foot := pen.at2(c + right2 * half * s, 0.0)
		pen.wall_shape(plan.walls_look, plan.wall_number, foot, pen.dir(out2), n, [Vector2(0.0, eave), Vector2(deep, eave), Vector2(0.0, top)], 3.0)
		var x: Vector3 = a if s < 0.0 else b
		var y: Vector3 = d if s < 0.0 else e
		T.quad(pen.trim, x + Vector3.UP * 0.012, y + Vector3.UP * 0.012, y - Vector3.UP * BOARD, x - Vector3.UP * BOARD, n, wood)


# A gabled dormer standing on the front slope of the main roof.
func _dormer(x: float) -> void:
	var m: Dictionary = plan.wings[0]
	var r: Rect2 = m.rect
	var slope := float(m.slope)
	var eave := float(m.eave)
	var rise := float(m.rise)
	var half := 0.72
	var h := 1.1
	var tip := 0.5
	var inn := maxf(0.55, 0.3 / slope)   # the dormer's face, metres in from the wall
	var y0 := eave + inn * slope
	if y0 + h + tip > eave + rise - 0.05:
		h = eave + rise - 0.05 - tip - y0
		if h < 0.75:
			return
	var z := r.end.y
	var p := func(dx: float, y: float, back: float) -> Vector3: return pen.at(x + dx, y, z - back)
	var out := pen.o
	var right := pen.r
	var look: String = "siding"
	var a: Vector3 = p.call(-half, 0.0, inn)
	pen.wall_shape(look, plan.siding | 128, a, right, out, [Vector2(0.0, y0 - 0.1), Vector2(half * 2.0, y0 - 0.1), Vector2(half * 2.0, y0 + h), Vector2(half, y0 + h + tip), Vector2(0.0, y0 + h)], 0.0, 2.0)
	for s: float in [-1.0, 1.0]:
		var foot: Vector3 = p.call(half * s, 0.0, inn)
		pen.wall_shape(look, plan.siding | 128, foot, -out, right * s, [Vector2(0.0, y0), Vector2(0.0, y0 + h), Vector2((y0 + h - eave) / slope - inn, y0 + h)], 0.0, 2.0)
		var pk := y0 + h + tip + 0.04
		var side := half + 0.2
		var low := y0 + h - 0.2 * tip / half + 0.02
		pen.roof(p.call(0.0, pk, inn - 0.22), p.call(0.0, pk, (pk - eave) / slope), p.call(side * s, low, (low - eave) / slope), p.call(side * s, low, inn - 0.22), col, false)
		var q0: Vector3 = p.call(0.0, pk, inn - 0.225)
		var q1: Vector3 = p.call(side * s, low, inn - 0.225)
		T.quad(pen.trim, q0, q1, q1 - Vector3.UP * 0.13, q0 - Vector3.UP * 0.13, out, wood)
	var c: Vector3 = p.call(0.0, y0 + h * 0.5 + 0.02, inn)
	var key: Vector2 = plan.centre + Vector2(x, 5.0)
	Win.glass(pen.trim, c, right, out, 0.82, h - 0.28, Win.state(key, pen.burn > 0.5, false), plan.bars if plan.bars != 3 else 0, key)
	Win.casing(pen.trim, c, right, out, 0.82, h - 0.28, wood, 0.05, 0.09, false)


# Broken rafters and hanging sheathing in a hole of a slope; p(s, y, x) gives points, x_low = the slope's low edge.
func _hole(p: Callable, s0: float, s1: float, ridge: float, low: float, x_low: float) -> void:
	var dark := T.paint(Color(0.24, 0.18, 0.12), T.WOOD)
	var n := maxi(3, int((s1 - s0) / 0.6))
	for k in n:
		var s := lerpf(s0, s1, (k + 0.5) / n)
		var top: Vector3 = p.call(s, ridge - 0.12, 0.0)
		var end: Vector3 = p.call(s, low - 0.05, x_low)
		var f := 1.0 if rng.randf() < 0.45 else rng.randf_range(0.25, 0.6)
		var foot := top.lerp(end, f)
		if f < 0.99:
			foot.y -= rng.randf_range(0.1, 0.9)
		var way := (foot - top).normalized()
		var side := (p.call(s + 0.1, 0.0, 0.0) as Vector3 - (p.call(s, 0.0, 0.0) as Vector3)).normalized()
		T.box(pen.trim, (top + foot) * 0.5, way, side, Vector3(top.distance_to(foot) * 0.5, 0.08, 0.025), dark)
		T.box(pen.trim, (top + foot) * 0.5, way, -side, Vector3(top.distance_to(foot) * 0.5, 0.08, 0.025), dark, T.FRONT)
	for k in 3:  # sheets of plywood hanging from the edge
		var s := lerpf(s0, s1, rng.randf())
		var f := rng.randf_range(0.5, 0.72)
		var c: Vector3 = (p.call(s, ridge, 0.0) as Vector3).lerp(p.call(s, low, x_low), f)
		var along := ((p.call(s1, 0.0, 0.0) as Vector3) - (p.call(s0, 0.0, 0.0) as Vector3)).normalized()
		var fall := ((p.call(s, low, x_low) as Vector3) - (p.call(s, ridge, 0.0) as Vector3)).normalized()
		var tilt := fall.rotated(along, rng.randf_range(-0.5, 0.5))
		T.plate(pen.trim, c - Vector3.UP * 0.25, along, -tilt, along.cross(tilt).normalized(), Vector2(rng.randf_range(0.3, 0.7), rng.randf_range(0.3, 0.6)), T.paint(Color(0.3, 0.24, 0.16), T.WOOD))
