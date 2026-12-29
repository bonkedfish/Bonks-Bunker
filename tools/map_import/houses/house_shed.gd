# HouseShed - D-224: the small buildings behind the houses: detached garages (with a driveway door, a side door and a window) and garden
# sheds, gabled, sagging, leaning. The same for the same footprint. Offline only. Depends on: house_pen.gd, house_roofs.gd, trim_mesh.gd,
# house_windows.gd, HouseStyle, FootprintShape.
extends RefCounted

const Pen := preload("res://tools/map_import/houses/house_pen.gd")
const Roofs := preload("res://tools/map_import/houses/house_roofs.gd")
const T := preload("res://tools/map_import/trim_mesh.gd")
const Win := preload("res://tools/map_import/house_windows.gd")
const Layout := preload("res://tools/map_import/houses/wall_layout.gd")


static func add(cell: Dictionary, poly: PackedVector2Array, centre: Vector2, height: float, street: Variant, base: float, top: float, cond: Dictionary, quarter: int) -> Dictionary:
	var rect := FootprintShape.oriented_rect(poly)
	if rect.is_empty() or float(rect.width) < 1.4:
		return {}
	HouseStyle.load_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi(centre.x * 10.0), roundi(centre.y * 10.0), 225))
	var u: Vector2 = rect.axis
	var o := u  # garages open on the narrow side that is nearer the street, or the wide one when they are broad
	var to: Vector2 = ((street as Vector2) - centre) if street != null else Vector2.from_angle(rng.randf() * TAU)
	var y0 := base - top - 0.5
	var garage := float(rect.width) > 3.1 and float(rect.length) > 5.0
	for c: Vector2 in ([u, -u] if garage and float(rect.length) > float(rect.width) * 1.25 else [u, -u, u.orthogonal(), -u.orthogonal()]):
		if c.dot(to) > o.dot(to):
			o = c
	var r := Vector2(-o.y, o.x)
	var along: bool = absf(o.dot(u)) > 0.5
	var size := Vector2(rect.width, rect.length) if along else Vector2(rect.length, rect.width)
	var eave := clampf(height * 0.72, 2.25, 2.9) if garage else clampf(height * 0.65, 1.95, 2.4)
	var style: int = rng.randi() % 16 + 16 * [0, 0, 1, 2][rng.randi() % 4]
	var bare := not garage and rng.randf() < 0.5
	var plan := {"origin": rect.centre, "right": r, "out": o, "centre": centre, "type": "shed", "year": 1950, "floor": 0.05, "seed": rng.randi(), "eave_out": 0.28, "rake_out": 0.22,
		"walls_look": "planks" if bare else "siding", "wall_number": style, "siding": style, "bars": 0, "trim": HouseStyle.pick(HouseStyle.data.trims, rng.randf()), "porch_room": {}, "dormers": []}
	var body := Rect2(-size * 0.5, size)
	var slope := tan(deg_to_rad(rng.randf_range(18.0, 30.0)))
	var ridge := "z" if size.x <= size.y * 1.1 else "x"
	plan.wings = [{"rect": body, "role": "main", "roof": "gable", "ridge": ridge, "storeys": 1, "parent": -1, "side": "", "eave": eave, "slope": slope,
		"rise": (size.x if ridge == "z" else size.y) * 0.5 * slope, "into": 0.0}]
	var pen := Pen.new(cell, plan, top, quarter)
	pen.burn = 1.0 if cond.burned else 0.0
	var trim: Color = plan.trim
	if cond.burned:
		trim = trim.darkened(0.75)
	var wood := T.paint(trim, T.WOOD)
	var roof: Color = HouseStyle.pick(HouseStyle.data.roofs, rng.randf()) if not cond.burned else Color(0.1, 0.09, 0.085)
	roof.a = ((3 if rng.randf() < 0.2 else rng.randi() % 2) + 0.5) / 8.0
	Roofs.new(pen, plan, roof, trim).build(cond.caved)
	for side: String in Layout.SIDES:
		var a := pen.at2(Layout.start(body, side), 0.0)
		var right := pen.dir(Layout.SIDES[side][1])
		var out := pen.dir(Layout.SIDES[side][0])
		var long: float = size.x if side in ["f", "b"] else size.y
		var hole := Vector4.ZERO  # t, half width, bottom, top
		if side == "f" and garage:
			var w := 4.88 if long > 5.8 else 2.44
			hole = Vector4(long * 0.5, w * 0.5, 0.05, 2.12)
		elif side == "f" or (side == "r" and garage):
			hole = Vector4(clampf(long * 0.3, 0.7, long * 0.5), minf(0.42 if garage else 0.55, long * 0.35), 0.05, minf(2.0, eave - 0.15))
		if hole.y > 0.0:
			var t0 := hole.x - hole.y
			var t1 := hole.x + hole.y
			pen.wall(plan.walls_look, style, a, right, out, 0.0, t0, y0, eave, eave)
			pen.wall(plan.walls_look, style, a, right, out, t1, long, y0, eave, eave)
			pen.wall(plan.walls_look, style, a, right, out, t0, t1, hole.w, eave, eave)
			var c := a + right * hole.x + Vector3.UP * (hole.z + hole.w) * 0.5
			var hh := (hole.w - hole.z) * 0.5
			var in_c := c - out * 0.1
			for s: float in [-1.0, 1.0]:
				var x := c + right * s * hole.y
				T.quad(pen.trim, x - Vector3.UP * hh, x + Vector3.UP * hh, x + Vector3.UP * hh - out * 0.1, x - Vector3.UP * hh - out * 0.1, -right * s, wood)
				T.box(pen.trim, x + right * s * 0.05 + out * 0.012, right, out, Vector3(0.05, hh, 0.012), wood, T.FRONT)
			T.quad(pen.trim, c - right * hole.y + Vector3.UP * hh, c + right * hole.y + Vector3.UP * hh, c + right * hole.y + Vector3.UP * hh - out * 0.1, c - right * hole.y + Vector3.UP * hh - out * 0.1, Vector3.DOWN, wood)
			T.box(pen.trim, c + Vector3.UP * (hh + 0.06) + out * 0.014, right, out, Vector3(hole.y + 0.11, 0.06, 0.014), wood, T.FRONT | T.BOTTOM)
			var col := HouseStyle.pick([[0.72, 0.71, 0.66], [0.6, 0.58, 0.52], [0.45, 0.42, 0.36], [0.5, 0.33, 0.24]], rng.randf()) * (0.4 if cond.burned else 1.0)
			if side == "f" and garage:
				T.plate(pen.trim, in_c, right, Vector3.UP, out, Vector2(hole.y, hh), T.paint(col, T.GARAGE_LITE if rng.randf() < 0.3 else T.GARAGE), Vector2.ZERO, Vector2(roundf(hole.y * 2.0 / 0.62) * 0.62, 1.0))
			else:
				T.plate(pen.trim, in_c, right, Vector3.UP, out, Vector2(hole.y, hh), T.paint(col, T.DOOR_PANEL if garage else T.WOOD), Vector2.ZERO, Vector2.ONE)
		else:
			pen.wall(plan.walls_look, style, a, right, out, 0.0, long, y0, eave, eave)
			if side == "l" and long > 2.4 and rng.randf() < 0.6:
				var c := a + right * long * rng.randf_range(0.4, 0.6) + Vector3.UP * 1.5
				Win.glass(pen.trim, c, right, out, 0.7, 0.7, Win.STATES[["broken", "clear", "cracked", "papered"][rng.randi() % 4]], 1, centre)
				Win.casing(pen.trim, c, right, out, 0.7, 0.7, wood, 0.03, 0.08, false)
		if not bare:
			for t: float in [0.045, long - 0.045]:
				T.box(pen.trim, a + right * t + out * 0.012 + Vector3.UP * (eave * 0.5 + 0.05), right, out, Vector3(0.05, eave * 0.5 - 0.05, 0.012), wood, T.FRONT)
		pen.solid_wall(a, right, 0.0, long, y0, eave)
	(cell.b_faces as PackedVector3Array).append_array(pen.faces)
	if garage:
		plan.garage_door = [Vector2(0.0, size.y * 0.5), 2.44 if size.x > 5.8 else 1.22]
	plan.merge({"solids": [], "top": top, "burned": cond.burned, "roof": roof, "roof_kind": int(roof.a * 8.0), "walls": []})
	if cell.has("solids"):
		(cell.solids as Array).append(plan)
	return plan
