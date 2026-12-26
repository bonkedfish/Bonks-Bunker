# HouseFacade - D-218: gives generated houses a silhouette and edges: cross gables with a bay below them, dormers, soffits, fascia,
# gutters with downspouts, bargeboards, gable vents and brackets, corner boards, flat eaves on flat-roofed houses. Looks only: the
# collision stays the plain walls and roof. Offline only. Depends on: trim_mesh.gd, house_windows.gd, HouseStyle, BuildingLooks.
extends RefCounted

const T := preload("res://tools/map_import/trim_mesh.gd")
const Win := preload("res://tools/map_import/house_windows.gd")
const Porch := preload("res://tools/map_import/house_porch.gd")


static func corners(st: SurfaceTool, poly: PackedVector2Array, y0: float, y1: float, col: Color) -> void:
	var wood := T.paint(col, T.WOOD)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var l := a.distance_to(b)
		if l < 1.0:
			continue
		var e := (b - a) / l
		var right := Vector3(e.x, 0.0, e.y)
		var out := Vector3(e.y, 0.0, -e.x)
		for t: float in [0.05, l - 0.05]:
			T.box(st, Vector3(a.x, (y0 + 0.55 + y1) * 0.5, a.y) + right * t + out * 0.0175, right, out, Vector3(0.0675, (y1 - y0 - 0.55) * 0.5, 0.0175), wood, T.FRONT | T.SIDES)


# Everything along the edges of a gable roof over rect (build_cells' numbers: slopes run ov past the walls).
static func roof_edges(cell: Dictionary, rect: Dictionary, eave: float, rise: float, ov: float, style: Dictionary, col: Color, cond: Dictionary, centre: Vector2) -> void:
	var st: SurfaceTool = cell.trim_st
	var c: Vector2 = rect.centre
	var u := Vector3(rect.axis.x, 0.0, rect.axis.y)
	var v := Vector3(-rect.axis.y, 0.0, rect.axis.x)
	var hl := float(rect.length) * 0.5
	var hw := float(rect.width) * 0.5
	var slope := rise / maxf(hw, 0.01)
	var drop := ov * slope
	var wood := T.paint(col, T.WOOD)
	var gutter := T.paint(col.lerp(Color(0.6, 0.6, 0.58), 0.4), T.METAL)
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(c.x, y, c.y) + u * x + v * z
	for s: float in [-1.0, 1.0]:
		var out := v * s
		var e := hw + ov
		var y := eave - drop
		T.quad(st, at.call(-hl - ov, y - 0.03, e * s), at.call(hl + ov, y - 0.03, e * s), at.call(hl + ov, eave - 0.03, hw * s), at.call(-hl - ov, eave - 0.03, hw * s), Vector3.DOWN, wood)  # soffit
		T.quad(st, at.call(-hl - ov, y - 0.17, e * s), at.call(hl + ov, y - 0.17, e * s), at.call(hl + ov, y + 0.01, e * s), at.call(-hl - ov, y + 0.01, e * s), out, wood)
		var lost := BuildingLooks.rand01(centre, 240 + int(s)) < 0.16  # the gutter came down
		if not lost:
			var sag := 0.05 if BuildingLooks.rand01(centre, 243 + int(s)) < 0.3 else 0.0
			var g0: Vector3 = at.call(-hl - ov, y - 0.02, e * s)
			var g1: Vector3 = at.call(hl + ov, y - 0.02 - sag, e * s)
			T.quad(st, g0 + out * 0.12, g1 + out * 0.12, g1 + out * 0.08 - Vector3.UP * 0.11, g0 + out * 0.08 - Vector3.UP * 0.11, out, gutter)
			T.quad(st, g0 - Vector3.UP * 0.11, g1 - Vector3.UP * 0.11, g1 + out * 0.08 - Vector3.UP * 0.11, g0 + out * 0.08 - Vector3.UP * 0.11, Vector3.DOWN, gutter)
			var end := hl - 0.12 if BuildingLooks.rand01(centre, 246 + int(s)) < 0.5 else -hl + 0.12
			var top: Vector3 = at.call(end, y - 0.13, (e + 0.04) * s)
			var bend: Vector3 = at.call(end, eave - 0.42, (hw + 0.06) * s)
			var foot: Vector3 = at.call(end, float(cell.house_ground) + 0.15, (hw + 0.06) * s)
			for seg: Array in [[top, bend], [bend, foot]]:
				var m: Vector3 = (seg[0] + seg[1]) * 0.5
				var dir: Vector3 = (seg[1] - seg[0]).normalized()
				T.box(st, m, dir, u.cross(dir).normalized() * (1.0 if u.cross(dir).dot(out) > 0.0 else -1.0), Vector3((seg[0] as Vector3).distance_to(seg[1]) * 0.5, 0.04, 0.03), gutter, T.FRONT | T.TOP | T.BOTTOM)
	for s: float in [-1.0, 1.0]:
		var out := u * s
		for z: float in [-1.0, 1.0]:
			var low: Vector3 = at.call((hl + ov) * s, eave - drop, (hw + ov) * z)
			var peak: Vector3 = at.call((hl + ov) * s, eave + rise, 0.0)
			var down := Vector3.UP * 0.17
			T.quad(st, low + Vector3.UP * 0.01, peak + Vector3.UP * 0.01, peak - down, low - down, out, wood)
			T.quad(st, low - Vector3.UP * 0.03, peak - Vector3.UP * 0.03, peak - out * ov - Vector3.UP * 0.03, low - out * ov - Vector3.UP * 0.03, Vector3.DOWN, wood)
		if rise < 1.0 or cond.shell:
			continue
		var kind := BuildingLooks.rand01(centre, 250 + int(s))
		var vent: Vector3 = at.call(hl * s, eave + rise * 0.6, 0.0) + out * 0.03
		if kind < 0.45 or rise < 1.6:
			var hs := Vector2(0.24, 0.3)
			T.plate(st, vent, out.cross(Vector3.UP), Vector3.UP, out, hs, T.paint(col.darkened(0.15), T.LOUVRE), -hs, hs)
		elif kind < 0.7:
			var m: Vector3 = at.call(hl * s, eave + rise * 0.42, 0.0)
			var r := out.cross(Vector3.UP)
			Win.glass(st, m, r, out, 0.75, 0.85, Win.state(centre + Vector2(s, 9.0), cond.burned, false), 0, centre + Vector2(s, 9.0))
			Win.casing(st, m, r, out, 0.75, 0.85, wood, 0.05, 0.08, false)
		if kind > 0.6 and hw > 2.5:  # knee brackets under the bargeboards
			for z: float in [-0.92, 0.0, 0.92]:
				var p: Vector3 = at.call(hl * s, eave + rise * (1.0 - absf(z)) - 0.2, hw * z)
				T.box(st, p + out * ov * 0.5 - Vector3.UP * 0.06, out, u.cross(Vector3.UP), Vector3(ov * 0.5, 0.05, 0.04), wood, T.FRONT | T.BOTTOM | T.SIDES)


# A gable over part of a front that lies under an eave. mid = middle on the wall (y ignored), half = half its width.
static func cross_gable(cell: Dictionary, wall_st: SurfaceTool, number: int, mid: Vector3, right: Vector3, out: Vector3, half: float, eave: float,
		rise: float, slope: float, ov: float, style: Dictionary, col: Color, roof_col: Color, burned: bool, key: Vector2) -> bool:
	var base := eave - ov * slope - 0.2
	var high := minf(half * lerpf(0.55, 0.85, BuildingLooks.rand01(key, 260)), eave + rise * 0.94 - base)
	if high < 0.9:
		return false
	var st: SurfaceTool = cell.trim_st
	var wood := T.paint(col, T.WOOD)
	var o := ov + 0.14
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(mid.x, y, mid.z) + right * x + out * z
	var a: Vector3 = at.call(-half, base, o)
	wall_st.set_color(Color(0.0, HouseStyle.green(number), 1.0 if burned else 0.0, 1.0))
	wall_st.set_normal(out)
	wall_st.set_uv2(Vector2.ZERO)
	var p := [[-half, 0.0], [half, 0.0], [0.0, high]]
	for i: int in ([0, 2, 1] if right.cross(Vector3.UP).dot(out) > 0.0 else [0, 1, 2]):
		wall_st.set_uv(Vector2(half + float(p[i][0]), 2.0 + float(p[i][1])))
		wall_st.add_vertex(at.call(p[i][0], base + float(p[i][1]), o))
	T.quad(st, a, at.call(half, base, o), at.call(half, base, 0.0), at.call(-half, base, 0.0), Vector3.DOWN, wood)
	T.box(st, at.call(0.0, base + 0.02, o + 0.02), right, out, Vector3(half + 0.05, 0.09, 0.02), wood, T.FRONT | T.TOP | T.BOTTOM)
	var side := half + 0.24
	var pitch := high / half
	var peak := base + high + 0.05
	var low := peak - side * pitch
	for s: float in [-1.0, 1.0]:
		var depth := func(y: float) -> float: return -(y - eave) / slope   # where the main roof is this high, metres out from the wall
		var n := (right * s * pitch + Vector3.UP).normalized()
		Porch._roof(cell, at.call(0.0, peak, depth.call(peak)), at.call(0.0, peak, o + 0.26), at.call(side * s, low, o + 0.26), at.call(side * s, low, minf(depth.call(low), o)), n, roof_col)
		var r0: Vector3 = at.call(0.0, peak - 0.08, o + 0.27)
		var r1: Vector3 = at.call(side * s, low - 0.08, o + 0.27)
		T.box(st, (r0 + r1) * 0.5, (r1 - r0).normalized(), out, Vector3(r0.distance_to(r1) * 0.5, 0.085, 0.015), wood, T.FRONT | T.BOTTOM)
	var hs := Vector2(0.22, 0.26)
	if half > 2.4 and high > 1.5:
		var m: Vector3 = at.call(0.0, base + high * 0.42, o)
		Win.glass(st, m, right, out, 0.7, 0.8, Win.state(key + Vector2(3.0, 1.0), burned, false), 0, key)
		Win.casing(st, m, right, out, 0.7, 0.8, wood, 0.05, 0.08, false)
	else:
		T.plate(st, at.call(0.0, base + high * 0.5, o + 0.02), right, Vector3.UP, out, hs, T.paint(col.darkened(0.15), T.LOUVRE), -hs, hs)
	return true


# A small gabled dormer on the slope over the front wall. True if the roof is high enough for one.
static func dormer(cell: Dictionary, wall_st: SurfaceTool, number: int, mid: Vector3, right: Vector3, out: Vector3, eave: float, rise: float,
		slope: float, col: Color, roof_col: Color, burned: bool, key: Vector2) -> bool:
	var inn := 0.7
	var y0 := eave + inn * slope
	var h := 0.95
	var half := 0.68
	var tip := 0.42
	if y0 + h + tip > eave + rise - 0.08:
		return false
	var st: SurfaceTool = cell.trim_st
	var wood := T.paint(col, T.WOOD)
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(mid.x, y, mid.z) + right * x + out * z
	T.quad(st, at.call(-half, y0, -inn), at.call(half, y0, -inn), at.call(half, y0 + h, -inn), at.call(-half, y0 + h, -inn), out, wood)
	T.tri(st, at.call(-half - 0.12, y0 + h, -inn + 0.02), at.call(half + 0.12, y0 + h, -inn + 0.02), at.call(0.0, y0 + h + tip + 0.03, -inn + 0.02), out, wood)
	var back := -(y0 + h - eave) / slope
	for s: float in [-1.0, 1.0]:
		var a: Vector3 = at.call(half * s, y0, -inn)
		var b: Vector3 = at.call(half * s, y0 + h, -inn)
		var c: Vector3 = at.call(half * s, y0 + h, back)
		wall_st.set_color(Color(0.0, HouseStyle.green(number), 1.0 if burned else 0.0, 1.0))
		wall_st.set_normal(right * s)
		wall_st.set_uv2(Vector2.ZERO)
		var tri := [[a, Vector2(0, 2)], [b, Vector2(0, 2 + h)], [c, Vector2(absf(back) - inn, 2 + h)]]
		for i: int in ([0, 1, 2] if (b - a).cross(c - a).dot(right * s) < 0.0 else [0, 2, 1]):
			wall_st.set_uv(tri[i][1])
			wall_st.add_vertex(tri[i][0])
		var pk := y0 + h + tip + 0.06
		var side := half + 0.18
		var low := y0 + h - 0.05
		Porch._roof(cell, at.call(0.0, pk, -(pk - eave) / slope), at.call(0.0, pk, -inn + 0.2), at.call(side * s, low, -inn + 0.2), at.call(side * s, low, -(low - eave) / slope),
			(right * s * tip + Vector3.UP * half).normalized(), roof_col)
	var m: Vector3 = at.call(0.0, y0 + h * 0.5, -inn)
	Win.glass(st, m, right, out, 0.72, 0.68, Win.state(key + Vector2(5.0, 2.0), burned, false), 0, key)
	Win.casing(st, m, right, out, 0.72, 0.68, wood, 0.04, 0.07, false)
	return true


# Flat-roofed houses: a deep flat eave all round instead of a bare box edge.
static func flat_eaves(st: SurfaceTool, poly: PackedVector2Array, y: float, parapet: float, col: Color) -> void:
	var wood := T.paint(col, T.WOOD)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var l := a.distance_to(b)
		if l < 0.6:
			continue
		var e := (b - a) / l
		var right := Vector3(e.x, 0.0, e.y)
		var out := Vector3(e.y, 0.0, -e.x)
		var m := (a + b) * 0.5
		T.box(st, Vector3(m.x, y + parapet - 0.16, m.y) + out * 0.25, right, out, Vector3(l * 0.5 + 0.5, 0.16, 0.25), wood, T.FRONT | T.TOP | T.BOTTOM | T.SIDES)
