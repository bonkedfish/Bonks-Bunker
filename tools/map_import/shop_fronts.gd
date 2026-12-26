# ShopFronts - D-218: the street side of big generated buildings (downtown blocks) as a row of different shops: every 2-4 window columns
# are one front with its own brick or stucco, height, shop window with bulkhead and transom, glass door, sign band, awning, cornice
# and stone pilasters. The wall behind, its door and its collision stay as they are. Offline only.
# Depends on: trim_mesh.gd, house_windows.gd, HouseStyle, BuildingLooks (rand01).
extends RefCounted

const T := preload("res://tools/map_import/trim_mesh.gd")
const Win := preload("res://tools/map_import/house_windows.gd")
static var far_color := Color.BLACK  # the paints of the last wall, averaged by width (linear), for the far shells
const OFF := 0.06  # m, the fronts stand this far off the building's wall


# One wall edge from a, n window columns; door_col = the building's own door (left free) or -1. cell.walls gets the bricks.
# Returns how far the new wall stands off the old one.
static func add(cell: Dictionary, a: Vector3, right: Vector3, out: Vector3, length: float, n: int, margin: float, spacing: float, y0: float,
		ground: float, y1: float, parapet: float, door_col: int, burned: bool, centre: Vector2, edge: int) -> float:
	var d: Dictionary = HouseStyle.data.shops
	var st: SurfaceTool = cell.trim_st
	var col := 0
	var unit := 0
	far_color = Color(0.0, 0.0, 0.0)
	while col < n:
		var key := centre + Vector2(edge * 11.0, unit * 3.7)
		var many := int(d.unit_columns[0]) + int(BuildingLooks.rand01(key, 270) * (int(d.unit_columns[1]) - int(d.unit_columns[0]) + 0.99))
		if n - col - many < int(d.unit_columns[0]):
			many = n - col
		var t0 := 0.0 if col == 0 else margin + col * spacing
		var t1 := length if col + many >= n else margin + (col + many) * spacing
		var brick := BuildingLooks.rand01(key, 271) < float(d.brick_share)
		var number := int(BuildingLooks.rand01(key, 272) * 15.99) + 16 * (int(BuildingLooks.rand01(key, 273) * 2.99) if not brick else 4 * int(BuildingLooks.rand01(key, 273) * 1.6))
		var stone := HouseStyle.pick(d.stone, BuildingLooks.rand01(key, 274)).darkened(0.7 if burned else 0.0)
		var paint := HouseStyle.pick(d.fronts, BuildingLooks.rand01(key, 275)).darkened(0.7 if burned else 0.0)
		var top := y1 + parapet + snappedf(lerpf(float(d.raise_m[0]), float(d.raise_m[1]), BuildingLooks.rand01(key, 276)), 0.05)
		T.wall(_wall_st(cell, "brick" if brick else "concrete"), a + right * t0 + out * OFF, right, out, t1 - t0, y0, top, number, 1.0 if burned else 0.0)
		var w := t1 - t0
		far_color += HouseStyle.far_wall(2 if brick else 3, number) * (w / length)
		var m := a + right * (t0 + t1) * 0.5
		_cornice(st, m, right, out, w, top, y1, stone, paint, BuildingLooks.rand01(key, 277))
		for t: float in [t0 + 0.19, t1 - 0.19]:  # pilasters
			var tall := top - 0.45 - y0
			T.box(st, Vector3(a.x, y0 + tall * 0.5, a.z) + right * t + out * (OFF + 0.05), right, out, Vector3(0.17, tall * 0.5, 0.05), T.paint(stone, T.STONE), T.FRONT | T.SIDES)
		_ground_floor(st, cell, a, right, out, t0, t1, col, many, margin, spacing, y0, ground, y1, door_col, paint, stone, burned, key)
		col += many
		unit += 1
	return OFF


static func _wall_st(cell: Dictionary, look: String) -> SurfaceTool:
	if not cell.walls.has(look):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.walls[look] = st
	return cell.walls[look]


static func _cornice(st: SurfaceTool, m: Vector3, right: Vector3, out: Vector3, w: float, top: float, y1: float, stone: Color, paint: Color, kind: float) -> void:
	var s := T.paint(stone, T.STONE)
	var h := w * 0.5
	var at := func(y: float, o: float) -> Vector3: return Vector3(m.x, y, m.z) + out * (OFF + o)
	const F := T.FRONT | T.TOP | T.BOTTOM | T.SIDES
	if kind < 0.45:  # a real cornice: three steps, dentils under them
		var c := T.paint(paint.lerp(stone, 0.35), T.WOOD)
		T.box(st, at.call(top + 0.03, 0.17), right, out, Vector3(h, 0.07, 0.17), c, F)
		T.box(st, at.call(top - 0.09, 0.12), right, out, Vector3(h, 0.05, 0.12), c, T.FRONT | T.BOTTOM | T.SIDES)
		T.box(st, at.call(top - 0.24, 0.06), right, out, Vector3(h, 0.10, 0.06), T.paint(paint.lerp(stone, 0.35), T.DENTIL), T.FRONT | T.BOTTOM)
		T.box(st, at.call(top - 0.42, 0.04), right, out, Vector3(h, 0.04, 0.04), c, F)
	elif kind < 0.75:  # stone coping and a corbelled band
		T.box(st, at.call(top + 0.04, 0.0), right, out, Vector3(h, 0.06, 0.12), s, F)
		T.box(st, at.call(top - 0.4, 0.03), right, out, Vector3(h, 0.12, 0.03), s, F)
	else:  # tin cap and a stepped middle
		T.box(st, at.call(top + 0.02, 0.0), right, out, Vector3(h, 0.04, 0.09), T.paint(stone.darkened(0.3), T.METAL), F)
		T.box(st, at.call(top + 0.28, -0.02), right, out, Vector3(h * 0.45, 0.24, 0.08), s, F)
	if y1 > top - 20.0 and top - m.y > 5.5:  # a string course over the shop floor
		T.box(st, at.call(minf(y1 - 0.4, m.y + 3.75), 0.03), right, out, Vector3(h, 0.07, 0.03), s, F)


static func _ground_floor(st: SurfaceTool, _cell: Dictionary, a: Vector3, right: Vector3, out: Vector3, t0: float, t1: float, col: int, many: int, margin: float,
		spacing: float, y0: float, ground: float, y1: float, door_col: int, paint: Color, stone: Color, burned: bool, key: Vector2) -> void:
	var d: Dictionary = HouseStyle.data.shops
	var wood := T.paint(paint, T.WOOD)
	var band := minf(ground + 3.3, y1 - 0.1)       # top of the sign band
	var glass_top := band - 0.62
	var foot := ground + 0.5
	var closed := BuildingLooks.rand01(key, 280) < float(d.boarded_share)
	var o := out * OFF
	var own_door := col + int(BuildingLooks.rand01(key, 281) * many)
	if door_col >= col and door_col < col + many:
		own_door = -1
	var at := func(t: float, y: float) -> Vector3: return Vector3(a.x, y, a.z) + right * t + o
	var x0 := t0 + 0.42
	var x1 := t1 - 0.42
	T.box(st, at.call((x0 + x1) * 0.5, band - 0.24) + out * 0.03, right, out, Vector3((x1 - x0) * 0.5, 0.24, 0.03), wood, T.FRONT | T.TOP | T.BOTTOM | T.SIDES)
	if door_col < col or door_col >= col + many:  # the building's own sign hangs over its door
		if not burned and BuildingLooks.rand01(key, 287) < float(d.letters_share):
			var f := int(BuildingLooks.rand01(key, 288) * 31.99)
			var u := (f % 2) * 0.5
			var v := (f / 2) / 16.0
			var hw := minf((x1 - x0) * 0.5 - 0.1, 1.72)  # u runs backwards: right is the reader's left
			T.plate(st, at.call((x0 + x1) * 0.5, band - 0.24) + out * 0.063, right, Vector3.UP, out, Vector2(hw, hw / 8.0), T.paint(paint, T.LETTERS), Vector2(u + 0.5, v + 0.0625), Vector2(u, v))
	T.box(st, at.call((x0 + x1) * 0.5, band + 0.03) + out * 0.07, right, out, Vector3((x1 - x0) * 0.5 + 0.05, 0.035, 0.07), wood, T.FRONT | T.TOP | T.BOTTOM)
	for c in range(col, col + many):
		var tm := margin + c * spacing + spacing * 0.5
		if c == door_col:
			continue
		var l := maxf(tm - spacing * 0.5 + 0.05, x0)
		var r := minf(tm + spacing * 0.5 - 0.05, x1)
		var ck := key + Vector2(c, 5.0)
		if c == own_door:  # glass door, a narrow light beside it
			var dw := 1.05
			var dm := l + dw * 0.5 + 0.08
			T.plate(st, at.call(dm, ground + 1.1) + out * 0.02, right, Vector3.UP, out, Vector2(dw * 0.5, 1.1), T.paint(paint.lightened(0.08), T.DOOR_LITE), Vector2.ZERO, Vector2.ONE)
			Win.glass(st, at.call(dm, (ground + 2.24 + glass_top) * 0.5), right, out, dw, maxf(glass_top - ground - 2.24, 0.12), 0, 3, ck)
			for x: float in [dm - dw * 0.5 - 0.04, dm + dw * 0.5 + 0.04]:
				T.box(st, at.call(x, (ground + glass_top) * 0.5) + out * 0.04, right, out, Vector3(0.04, (glass_top - ground) * 0.5, 0.04), wood, T.FRONT | T.SIDES)
			l = dm + dw * 0.5 + 0.08
		var w := r - l
		if w < 0.4:
			continue
		var m := (l + r) * 0.5
		T.box(st, at.call(m, (y0 + foot) * 0.5) + out * 0.04, right, out, Vector3(w * 0.5, (foot - y0) * 0.5, 0.04), wood, T.FRONT | T.TOP)   # bulkhead
		T.plate(st, at.call(m, ground + 0.27) + out * 0.085, right, Vector3.UP, out, Vector2(w * 0.5 - 0.16, 0.13), T.paint(paint.darkened(0.3), T.WOOD))
		var trans := glass_top - 0.45
		var x := BuildingLooks.rand01(ck, 282)
		var g: Dictionary = d.glass
		var state: int = Win.STATES.shop
		if burned or x < float(g.broken):
			state = Win.STATES.broken
		elif x < float(g.broken) + float(g.cracked):
			state = Win.STATES.cracked
		elif closed or x < float(g.broken) + float(g.cracked) + float(g.papered):
			state = Win.STATES.papered
		Win.glass(st, at.call(m, (foot + trans) * 0.5), right, out, w - 0.08, trans - foot, state, 3, ck)
		Win.glass(st, at.call(m, trans + 0.25), right, out, w - 0.08, 0.36, 6 if x > 0.08 else 3, 3, ck + Vector2(0.0, 1.0))
		T.box(st, at.call(m, trans + 0.035) + out * 0.035, right, out, Vector3(w * 0.5, 0.035, 0.035), wood, T.FRONT | T.TOP | T.BOTTOM)
		T.box(st, at.call(m, foot + 0.02) + out * 0.05, right, out, Vector3(w * 0.5, 0.03, 0.05), T.paint(stone, T.STONE), T.FRONT | T.TOP)
		for e: float in [l + 0.02, r - 0.02]:
			T.box(st, at.call(e, (foot + glass_top) * 0.5) + out * 0.035, right, out, Vector3(0.035, (glass_top - foot) * 0.5, 0.035), wood, T.FRONT | T.SIDES)
		if closed or (state == Win.STATES.broken and BuildingLooks.rand01(ck, 283) < 0.35):
			_cell.board.call(at.call(m, (foot + trans) * 0.5), right, out, w * 0.5, (trans - foot) * 0.5, ck)
	var roll := BuildingLooks.rand01(key, 284)
	if roll < float(d.awning_chance) and not burned and door_col < 0:
		_awning(st, at.call((x0 + x1) * 0.5, band - 0.5), right, out, (x1 - x0) * 0.5, HouseStyle.pick(d.awnings, BuildingLooks.rand01(key, 285)), key)


# A canvas awning on a frame, one end sometimes hanging.
static func _awning(st: SurfaceTool, m: Vector3, right: Vector3, out: Vector3, half: float, col: Color, key: Vector2) -> void:
	var c := T.paint(col, T.AWNING)
	var fall := 0.32 if BuildingLooks.rand01(key, 286) < 0.3 else 0.0
	var h := Vector3.UP
	var l0 := m - right * half + h * 0.05
	var r0 := m + right * half + h * 0.05
	var l1 := l0 + out * 1.05 - h * (0.5 + fall)
	var r1 := r0 + out * 1.05 - h * 0.5
	var w := half * 2.0
	T.quad(st, l0, r0, r1, l1, (out * 0.5 + h).normalized(), c, [Vector2(0, 0), Vector2(w, 0), Vector2(w, 1.2), Vector2(0, 1.2)])
	T.quad(st, l1, r1, r1 - h * 0.2, l1 - h * 0.2, out, c, [Vector2(0, 1.2), Vector2(w, 1.2), Vector2(w, 1.4), Vector2(0, 1.4)])
	T.tri(st, l0, l1, l0 - h * 0.5, -right, c)
	T.tri(st, r0, r1, r0 - h * 0.5, right, c)
