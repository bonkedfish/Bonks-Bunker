# ParkingLots - D-227: lays the town's car parks into the map cells: asphalt or old concrete with stall lines, kerbs, islands, lamps, wheel stops, cart returns, signs, weeds, and
# where the cars stand. What lies where comes from data/map/parking_lots.json (find_lots.py makes it); how it looks from data/art/parking.json, data/art/streets.json "lot" and
# shaders/street_surface.gdshader. The surface is a street like any other (node "Street_lot"): solid_ground.gd cuts the ground out under it and makes it solid, build_grass_masks.gd keeps the grass
# off, and because fill() puts it among the roads of build_cells.gd, plants, crops, fences and props keep off as well.
# Used by build_cells.gd (bc in here). Offline only. Depends on: DataLoader, lot_props.gd, the helpers of build_cells.gd.
extends RefCounted

const DATA := "res://data/map/parking_lots.json"
const TUNING := "res://data/art/parking.json"
const LotProps := preload("res://tools/map_import/parking/lot_props.gd")
const REACH := 1.5   # m, how far a fill line keeps things off
const CODE := {"row": Color(0.15, 0.0, 1.0, 1.0), "blue": Color(0.2, 0.0, 1.0, 1.0), "lane": Color(0.0, 0.0, 1.0, 1.0), "rest": Color(0.0, 0.0, 1.0, 0.0)}

var tune: Dictionary
var lots: Array = []        # the file's, with "box" and "outline"
var error := ""
var counts := {"cars": 0, "props": 0, "weeds": 0, "triangles": 0}


func _init() -> void:
	tune = DataLoader.load_json(TUNING)
	lots = DataLoader.load_json(DATA).get("lots", [])
	for k in ["stall", "lift_m", "kerb", "lamp", "fill", "signs", "far_color", "far_color_concrete"]:
		if not tune.has(k):
			error = "%s: missing '%s'" % [TUNING, k]
	if lots.is_empty():
		error = "%s is missing or empty - run tools/map_import/parking/find_lots.py" % DATA
	for l: Dictionary in lots:
		for p: Array in l.parts:
			if not CODE.has(p[0]) or p.size() != 6:
				error = "%s: bad piece in %s" % [DATA, l.id]
		l.outline = (l.far as Array).map(func(q: Array) -> PackedVector2Array: return _poly(q))
		var box := Rect2()
		for q: PackedVector2Array in l.outline:
			for v in q:
				box = Rect2(v, Vector2.ZERO) if box == Rect2() else box.expand(v)
		l.box = box.grow(1.0)


static func _poly(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


# The ground under a lot is evened out like a road's: pseudo ways for road_grade.gd.
func bed() -> Array:
	var out: Array = []
	for l: Dictionary in lots:
		for s: Array in l.bed:
			out.append({"id": -1000 - out.size(), "kind": "lot", "half": 2.5, "pts": PackedVector2Array([Vector2(s[0], s[1]), Vector2(s[2], s[3])])})
	return out


# Among the roads of this batch: nothing grows, stands or is built here.
func fill(bc: Node) -> void:
	for l: Dictionary in lots:
		if not bc._part().intersects(l.box):
			continue
		for s: Array in l.fill:
			var e := [Vector2(s[0], s[1]), Vector2(s[2], s[3]), REACH]
			bc._hash_segment(bc._clear_hash, e, 8.0)
			bc._hash_segment(bc._drive_hash, e, 5.0)


func on(p: Vector2) -> bool:
	for l: Dictionary in lots:
		if (l.box as Rect2).has_point(p) and l.outline.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, q)):
			return true
	return false


# --- the surface ---------------------------------------------------------------------------------------------------

func lay(bc: Node) -> void:
	for c: Vector2i in bc._cells:
		var rect: Rect2 = bc._grid.rect_of(c)
		for l: Dictionary in lots:
			if not (l.box as Rect2).intersects(rect):
				continue
			var st: SurfaceTool = bc._street_st(c, str(l.surface))
			var shift := float(absi(hash(l.id)) % 900) * float(tune.stall.pitch_m)
			for i in l.parts.size():
				var p: Array = l.parts[i]
				counts.triangles += _piece(st, _poly(p[5]), rect, bc._water.ground, float(bc._cfg.terrain_step_m), float(tune.lift_m), CODE[p[0]],
					Vector2(p[1], p[2]), Vector2(p[3], p[4]), shift + float((i * 37) % 200) * float(tune.stall.pitch_m))
			for run: Array in l.kerb:
				_kerb(bc, c, run)


# A polygon on the terrain's own triangles, `lift` over them.
func _piece(st: SurfaceTool, poly: PackedVector2Array, rect: Rect2, ground: Callable, step: float, lift: float, col: Color, o: Vector2, d: Vector2, shift: float, flat := false) -> int:
	var box := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		box = box.expand(v)
	box = box.intersection(rect)
	if not box.has_area():
		return 0
	var n := 0
	var side := Vector2(-d.y, d.x)
	for z in range(floori((box.position.y - rect.position.y) / step), ceili((box.end.y - rect.position.y) / step)):
		for x in range(floori((box.position.x - rect.position.x) / step), ceili((box.end.x - rect.position.x) / step)):
			var a := rect.position + Vector2(x, z) * step
			var q := [a, a + Vector2(step, 0), a + Vector2(step, step), a + Vector2(0, step)]
			var h: Array = q.map(func(v: Vector2) -> float: return ground.call(v.x, v.y))
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var tri := PackedVector2Array([q[t[0]], q[t[1]], q[t[2]]])
				var pa := Vector3(tri[0].x, h[t[0]], tri[0].y)
				var up := (Vector3(tri[1].x, h[t[1]], tri[1].y) - pa).cross(Vector3(tri[2].x, h[t[2]], tri[2].y) - pa)
				up *= signf(up.y)
				for piece in Geometry2D.intersect_polygons(poly, tri):
					var idx := Geometry2D.triangulate_polygon(piece)
					for k in range(0, idx.size(), 3):
						var v := [piece[idx[k]], piece[idx[k + 1]], piece[idx[k + 2]]]
						var turn: float = ((v[1] as Vector2) - v[0]).cross((v[2] as Vector2) - v[0])
						if absf(turn) < 0.0004:
							continue
						if turn < 0.0:
							v = [v[0], v[2], v[1]]
						for w: Vector2 in v:
							st.set_color(col)
							st.set_normal(Vector3.UP)
							if not flat:  # (the far shell carries colours only)
								st.set_uv(w)
								st.set_uv2(Vector2((w - o).dot(side), (w - o).dot(d) + shift))
							st.add_vertex(Vector3(w.x, pa.y - (up.x * (w.x - pa.x) + up.z * (w.y - pa.z)) / up.y + lift, w.y))
						n += 1
	return n


# Kerb stones along a run; the asphalt lies on the far side of (-dz, dx).
func _kerb(bc: Node, c: Vector2i, run: Array) -> void:
	var w := float(tune.kerb.width_m)
	var top := float(tune.lift_m) + float(tune.kerb.height_m)
	var pts: Array[Vector2] = []
	for i in run.size():
		var v := Vector2(run[i][0], run[i][1])
		if i > 0:  # in pieces, so that it follows the ground
			var from := pts[-1]
			var m := ceili(from.distance_to(v) / 4.0)
			for k in range(1, m):
				pts.append(from.lerp(v, float(k) / m))
		pts.append(v)
	var closed := pts[0].distance_to(pts[-1]) < 0.02
	var out: Array[Vector2] = []
	for i in pts.size():
		var before := pts[i] - pts[i - 1] if i > 0 else (pts[-1] - pts[-2] if closed else pts[1] - pts[0])
		var after := pts[i + 1] - pts[i] if i < pts.size() - 1 else (pts[1] - pts[0] if closed else before)
		var a := Vector2(-before.y, before.x).normalized()
		var b := Vector2(-after.y, after.x).normalized()
		var m := (a + b).normalized() if (a + b).length() > 0.2 else a
		out.append(m / clampf(m.dot(a), 0.5, 1.0))
	var along := 0.0
	for i in pts.size() - 1:
		var mid := (pts[i] + pts[i + 1]) * 0.5
		var length := pts[i].distance_to(pts[i + 1])
		if length > 0.01 and bc._grid.cell_of(Vector3(mid.x, 0, mid.y)) == c:
			var st: SurfaceTool = bc._street_st(c, "sidewalk")
			var e := [[0.0, 0.0], [0.0, top], [w, top], [w, -0.3]]
			for k in 3:
				_face(st, bc, [pts[i] + out[i] * e[k][0], pts[i + 1] + out[i + 1] * e[k][0], pts[i + 1] + out[i + 1] * e[k + 1][0], pts[i] + out[i] * e[k + 1][0]],
					[e[k][1], e[k][1], e[k + 1][1], e[k + 1][1]], [along, along + length], Vector3.UP if k == 1 else Vector3(out[i].x, 0, out[i].y) * (-1.0 if k == 0 else 1.0))
			for end: Array in ([[0, -1.0], [pts.size() - 1, 1.0]] if not closed else []):  # its two ends
				if (end[0] == 0 and i == 0) or (end[0] > 0 and i == pts.size() - 2):
					var at: Vector2 = pts[end[0]]
					var o: Vector2 = out[end[0]]
					var dir := (pts[i + 1] - pts[i]).normalized() * float(end[1])
					_face(st, bc, [at, at + o * w, at + o * w, at], [-0.1, -0.1, top, top], [0.0, w], Vector3(dir.x, 0, dir.y))
		along += length


func _face(st: SurfaceTool, bc: Node, p: Array, lift: Array, s: Array, normal: Vector3) -> void:
	var v: Array[Vector3] = []
	for i in 4:
		v.append(bc._on_ground(p[i], lift[i]))
	var order := [0, 2, 1, 0, 3, 2] if (v[1] - v[0]).cross(v[2] - v[0]).dot(normal) > 0.0 else [0, 1, 2, 0, 2, 3]
	for i: int in order:
		st.set_color(Color(0, 0, 0, 0))
		st.set_normal(normal.normalized())
		st.set_uv(Vector2(v[i].x, v[i].z) if normal.y > 0.5 else Vector2(s[0 if i == 0 or i == 3 else 1], v[i].y))
		st.set_uv2(Vector2(0.0, s[0 if i == 0 or i == 3 else 1]))
		st.add_vertex(v[i])


# The same lots, flat and grey, in the far picture of a cell.
func far(bc: Node, c: Vector2i) -> void:
	var rect: Rect2 = bc._grid.rect_of(c)
	for l: Dictionary in lots:
		if not (l.box as Rect2).intersects(rect):
			continue
		var g: Array = tune.far_color_concrete if l.surface == "lot_concrete" else tune.far_color
		for q: PackedVector2Array in l.outline:
			_piece(bc._cells[c].far_st, q, rect, bc._water.ground, float(bc._cfg.far_terrain_step_m), 0.25, Color(g[0], g[1], g[2]), Vector2.ZERO, Vector2.RIGHT, 0.0, true)


# --- what stands on it ---------------------------------------------------------------------------------------------

func make_assets(clutter: VegetationBuilder) -> void:
	LotProps.make(clutter, tune)


# Spots for cars (build_cells.gd _car; CarPlanter keeps about half of them). Returns how many.
func cars(bc: Node, rng: RandomNumberGenerator, loot_chance: float) -> int:
	var f: Dictionary = tune.fill
	var n := 0
	var per_cell := {}
	for l: Dictionary in _here(bc):
		var share := lerpf(float(f.small), float(f.large), clampf(float(l.area) / float(f.large_m2), 0.0, 1.0))
		rng.seed = hash(l.id)
		for s: Array in l.stalls:
			var p := Vector2(s[0], s[1])
			var take := rng.randf() < share * (0.3 if s[3] == "blue" else 1.0)
			var back := rng.randf() < 0.3
			var skew := rng.randf_range(-0.07, 0.07) * (3.0 if rng.randf() < 0.12 else 1.0)
			var slide := rng.randf_range(-0.35, 0.2)
			p += Vector2(sin(float(s[2])), cos(float(s[2]))) * slide
			if not take or s[3] == "corral" or not bc._in_map(p):
				continue
			var c: Vector2i = bc._grid.cell_of(Vector3(p.x, 0, p.y))
			per_cell[c] = int(per_cell.get(c, 0)) + 1
			if per_cell[c] > int(f.most_per_cell):
				continue
			var yaw := float(s[2]) + skew + (PI if back else 0.0)
			if bc._car(rng, p, yaw, "parking") and rng.randf() < loot_chance:
				bc._loot_spot(p, yaw, "car_trunk", "Car Trunk", Vector3(2.3, 1.7, 4.9))
			n += 1
	counts.cars += n
	return n


# Lamps, stops, signs, carts, weeds and rubbish.
func furnish(bc: Node) -> int:
	var rng := RandomNumberGenerator.new()
	var n := 0
	var y := float(tune.lift_m)
	for l: Dictionary in _here(bc):
		rng.seed = hash(l.id) + 1
		for s: Array in l.lamps:
			var k := rng.randf()
			var kind := "lot_lamp_down" if k < float(tune.lamp.fallen_share) else ("lot_lamp_leaning" if k < float(tune.lamp.fallen_share) + float(tune.lamp.leaning_share) else "lot_lamp")
			n += _put(bc, rng, kind, Vector2(s[0], s[1]), float(s[2]), -0.02)
		for s: Array in l.stops:
			n += _put(bc, rng, "wheel_stop", Vector2(s[0], s[1]), float(s[2]), y)
		for s: Array in l.signs:
			n += _put(bc, rng, "lot_sign_" + str(s[3]), Vector2(s[0], s[1]), float(s[2]) + rng.randf_range(-0.12, 0.12), 0.0)
		for s: Array in l.plants:
			if bc._in_map(Vector2(s[0], s[1])):
				bc._plant(str(s[2]), rng, Vector2(s[0], s[1]), NAN, false, -0.03, true, 0.45 if str(s[2]).begins_with("tree_") else 1.0)
		for s: Array in l.stalls:
			if s[3] != "corral":
				continue
			var at := Vector2(s[0], s[1])
			n += _put(bc, rng, "lot_corral", at, float(s[2]), y)
			var head := Vector2(sin(float(s[2])), cos(float(s[2])))
			if bc._in_map(at):  # its rails: both sides and the head end
				var cell: Dictionary = bc._cells[bc._grid.cell_of(Vector3(at.x, 0, at.y))]
				for b: Array in [[head.orthogonal() * 1.2, Vector3(0.08, 1.1, 4.5)], [head.orthogonal() * -1.2, Vector3(0.08, 1.1, 4.5)], [head * 2.25, Vector3(2.4, 1.1, 0.08)]]:
					cell.clutter.append(["_box", 0, bc._on_ground(at + b[0], 0.55), float(s[2]), b[1]])
			for i in rng.randi_range(int(tune.corral.carts[0]), int(tune.corral.carts[1])):
				n += _put(bc, rng, "lot_cart", at + head * (1.5 - i * 0.42) + head.orthogonal() * (0.62 if i % 2 == 0 else -0.6), float(s[2]) + rng.randf_range(-0.05, 0.05), y)
			for i in rng.randi_range(0, 2):
				n += _put(bc, rng, "lot_cart_down" if rng.randf() < 0.5 else "lot_cart", at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 14.0), rng.randf() * TAU, y)
		var a := float(l.area)
		for i in int(a / 100.0 * float(tune.weeds_per_100_m2)):   # in the cracks and along the kerbs
			var run: Array = l.kerb[rng.randi() % l.kerb.size()] if not l.kerb.is_empty() and rng.randf() < 0.6 else []
			var p := Vector2.ZERO
			if run.is_empty():
				var s: Array = l.stalls[rng.randi() % l.stalls.size()] if not l.stalls.is_empty() else [l.fill[0][0], l.fill[0][1], 0.0]
				p = Vector2(s[0], s[1]) + Vector2(sin(s[2]), cos(s[2])) * 2.4 + Vector2(cos(s[2]), -sin(s[2])) * rng.randf_range(-1.5, 1.5)
			else:
				var j := rng.randi() % (run.size() - 1)
				p = Vector2(run[j][0], run[j][1]).lerp(Vector2(run[j + 1][0], run[j + 1][1]), rng.randf())
			if bc._in_map(p) and on(p) and bc._clutter.kinds.has("crack_weeds") and bc._plant("crack_weeds", rng, p, NAN, true, y, true):
				counts.weeds += 1
		for i in int(a / 1000.0 * float(tune.litter_per_1000_m2) + rng.randf()):
			var s: Array = l.fill[rng.randi() % l.fill.size()]
			n += _put(bc, rng, ["tyre", "trashbag", "cardboard_box", "trashbag", "wheel_rim"][rng.randi() % 5], Vector2(s[0], s[1]).lerp(Vector2(s[2], s[3]), rng.randf()), rng.randf() * TAU, y - 0.02)
	counts.props += n
	return n


func _put(bc: Node, rng: RandomNumberGenerator, kind: String, p: Vector2, yaw: float, lift: float) -> int:
	return int(bc._in_map(p) and bc._plant(kind, rng, p, yaw, true, lift, true))


func _here(bc: Node) -> Array:
	var part: Rect2 = bc._part()
	return lots.filter(func(l: Dictionary) -> bool: return part.intersects(l.box))
