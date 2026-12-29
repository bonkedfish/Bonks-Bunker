# GroundNature (D-160) — ground clutter and farmland for the map import: twigs, rocks and dead-grass patches in open
# ground, leaf litter and fallen branches under trees, and in rural cells crop fields (corn / soy row strips with
# cheap far strips, weedy edges, windbreak tree lines), center-pivot irrigation lines and abandoned tractors.
# Data: data/art/fields.json (placement) + data/art/vegetation.json (the plant / tree kinds). Each cell has its own
# seed, so what build_cells placed before stays where it was. Pivots and tractors are simple geometry added to the
# cell's roof mesh and building collision (SkylineBuilder's prism / beam helpers): no extra draw call.
# Landmarks: every plant goes through build_cells._plant (no_plant rects, water); geometry checks no_plant itself.
# Depends on: build_cells.gd (bc: _cells, _grid, _plant, _clear_of_roads, _clear_of_buildings, _tree_kind,
# _on_ground, _no_plant, _water, _skyline), SkylineBuilder, BuildingLooks.rand01, DataLoader.
class_name GroundNature
extends RefCounted

const DATA_PATH := "res://data/art/fields.json"

var data: Dictionary
var error := ""
var counts := {}
var examples := {}  # "corn" / "soy" / "pivot" / "tractor" / "litter" -> [x, z]: first of each in a saved cell (tests)


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	for key in ["litter", "fields", "pivot", "tractor"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [DATA_PATH, key]
			return


func place(bc: Node) -> int:
	var n := 0
	for c: Vector2i in bc._cells:
		var cell: Dictionary = bc._cells[c]
		if cell.get("context", false):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(c) + 160
		n += _litter(bc, c, cell, rng)
		if int(cell.b_count) <= int(data.fields.rural_max_buildings):
			n += _fields(bc, c, rng)
	(bc._skyline as SkylineBuilder).flush()
	return n


func _count(k: String, p: Vector2, amount := 1) -> void:
	counts[k] = int(counts.get(k, 0)) + amount
	if not examples.has(k):
		examples[k] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]


# Twigs, rocks, dead-grass patches in open ground; leaves and a fallen branch under trees.
func _litter(bc: Node, c: Vector2i, cell: Dictionary, rng: RandomNumberGenerator) -> int:
	var l: Dictionary = data.litter
	var r: Rect2 = bc._grid.rect_of(c)
	var clear := float(l.clear_m)
	var n := 0
	for kind: String in ["twigs", "rocks"]:
		for i in int(l[kind]):
			var p := r.position + Vector2(rng.randf(), rng.randf()) * r.size
			if bc._clear_of_roads(p, clear) and bc._clear_of_buildings(p, clear) and bc._plant(kind, rng, p, NAN, false, 0.0):
				n += 1
				_count(kind, p)
	var size: Array = l.patch_size
	for i in int(l.dead_grass_patches):
		var centre := r.position + Vector2(rng.randf(), rng.randf()) * r.size
		if not (bc._clear_of_roads(centre, float(l.patch_radius_m)) and bc._clear_of_buildings(centre, float(l.patch_radius_m))):
			continue
		for k in rng.randi_range(int(size[0]), int(size[1])):
			var p := centre + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(l.patch_radius_m)
			if bc._plant("dead_grass", rng, p):
				n += 1
				_count("dead_grass", p)
	var ring: Array = l.leaf_ring_m
	var per: Array = l.leaves_per_tree
	for e: Array in (cell.veg as Array).duplicate():
		var kind := str(e[0])
		if not kind.begins_with("tree_") or kind in ["tree_bush_round", "tree_juniper", "tree_lilac"]:
			continue
		var at := Vector2((e[2] as Vector3).x, (e[2] as Vector3).z)
		if rng.randf() < float(l.leaf_chance):
			for k in rng.randi_range(int(per[0]), int(per[1])):
				var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(float(ring[0]), float(ring[1]))
				if bc._clear_of_roads(p, 0.3) and bc._clear_of_buildings(p, 0.3) and bc._plant("leaf_litter", rng, p, NAN, false, 0.06):
					n += 1
					_count("leaf_litter", p)
		if l.has("autumn_litter_per_tree") and not kind in ["tree_spruce", "tree_pine", "tree_cedar"]:  # D-161 autumn only
			var ar: Array = l.autumn_ring_m
			for k in rng.randi_range(int(l.autumn_litter_per_tree[0]), int(l.autumn_litter_per_tree[1])):
				var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(float(ar[0]), float(ar[1]))
				if bc._clear_of_roads(p, 0.3) and bc._clear_of_buildings(p, 0.3) and bc._plant("autumn_litter", rng, p, NAN, false, 0.07):
					n += 1
		if rng.randf() < float(l.branch_chance):
			var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.5, 4.0)
			if bc._clear_of_roads(p, 2.0) and bc._clear_of_buildings(p, 2.0) and bc._plant("branch", rng, p, NAN, false, 0.0):
				n += 1
				_count("branch", p)
	return n


# A rural cell split into squares: crop rows, weedy edges, windbreaks, pivots, tractors.
func _fields(bc: Node, c: Vector2i, rng: RandomNumberGenerator) -> int:
	var f: Dictionary = data.fields
	var r: Rect2 = bc._grid.rect_of(c)
	var sq := float(f.square_m)
	var n := 0
	var sy := 0.0
	while sy < r.size.y - 1.0:
		var sx := 0.0
		while sx < r.size.x - 1.0:
			var area := Rect2(r.position + Vector2(sx, sy), Vector2(minf(sq, r.size.x - sx), minf(sq, r.size.y - sy)))
			n += _square(bc, area, rng)
			sx += sq
		sy += sq
	return n


func _square(bc: Node, area: Rect2, rng: RandomNumberGenerator) -> int:
	var f: Dictionary = data.fields
	var centre := area.get_center()
	for q: Array in bc._roughs:  # D-227 nobody ploughs a golf course
		var g: Array = q[0].rect
		if Rect2(g[0], g[1], float(g[2]) - float(g[0]), float(g[3]) - float(g[1])).has_point((centre - (q[1] as Vector2)).rotated(float(q[2]))):
			return 0
	var crop := _pick_crop(centre)
	var ns := BuildingLooks.rand01(centre, 161) < 0.5  # rows run north-south (else east-west)
	var m := float(f.edge_margin_m)
	var inner := area.grow(-m)
	var n := 0
	var rows := 0
	if crop != "fallow":
		var step := float(f.row_spacing_m)
		var seg := float(bc._veg.data.plants[crop].row_m)
		var far := str(f.far[crop])
		var across := inner.size.x if ns else inner.size.y
		var along := inner.size.y if ns else inner.size.x
		var yaw := 0.0 if ns else PI * 0.5  # the strip runs along its +Z; turned to +X for east-west
		var o := 0.0
		while o < across:
			var t := 0.0
			while t + seg <= along:
				var p := inner.position + (Vector2(o, t) if ns else Vector2(t, o))
				var mid := p + (Vector2(0, seg * 0.5) if ns else Vector2(seg * 0.5, 0))
				if bc._clear_of_roads(mid, float(f.road_clear_m)) and bc._clear_of_buildings(mid, float(f.building_clear_m)):
					if bc._plant(crop, rng, p, yaw, false, 0.0):
						bc._plant(far, rng, p, yaw, false, 0.0)
						rows += 1
						if rows == 1:
							_count(crop, mid, 0)
				t += seg
			o += step
		counts[crop] = int(counts.get(crop, 0)) + rows
		n += rows
	if rows == 0 and crop != "fallow":
		return n  # the square was all road / town: no edges, pivots or tractors either
	if crop == "fallow" and not (bc._clear_of_roads(centre, 20.0) and bc._clear_of_buildings(centre, 30.0)):
		return n
	# weedy edges round the square
	var corners := [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	var plants: Array = f.edge_plants
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var d := a.distance_to(b)
		var t := 0.0
		while t < d:
			var p := a.lerp(b, t / d) + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
			if rng.randf() < float(f.edge_chance) and bc._clear_of_roads(p, 1.0) and bc._clear_of_buildings(p, 2.0):
				if bc._plant(str(plants[rng.randi_range(0, plants.size() - 1)]), rng, p):
					n += 1
			t += float(f.edge_step_m)
	# a windbreak of trees along the north edge
	if BuildingLooks.rand01(centre, 162) < float(f.windbreak_chance):
		var t := 3.0
		while t < area.size.x - 3.0:
			var p := Vector2(area.position.x + t, area.position.y + 1.5)
			if bc._clear_of_roads(p, 2.0) and bc._clear_of_buildings(p, 3.0) and bc._plant(bc._tree_kind(rng, "farm"), rng, p):
				n += 1
				_count("windbreak_tree", p)
			t += float(f.windbreak_step_m) * rng.randf_range(0.8, 1.2)
	if crop != "fallow" and BuildingLooks.rand01(centre, 163) < float(data.pivot.pivot_chance):
		n += _pivot(bc, centre, inner)
	if BuildingLooks.rand01(centre, 164) < float(data.tractor.tractor_chance):
		var side := Vector2(area.position.x + area.size.x * rng.randf_range(0.2, 0.8), area.end.y - 2.5)
		n += _tractor(bc, side, rng)
	return n


func _pick_crop(centre: Vector2) -> String:
	var w: Dictionary = data.fields.crops
	var total := 0.0
	for k: String in w:
		total += float(w[k])
	var x := BuildingLooks.rand01(centre, 160) * total
	for k: String in w:
		x -= float(w[k])
		if x < 0.0:
			return k
	return "fallow"


func _target(bc: Node, p: Vector2) -> Array:
	var key: Vector2i = bc._grid.cell_of(Vector3(p.x, 0.0, p.y))
	if not bc._cells.has(key):
		return []
	var cell: Dictionary = bc._cells[key]
	(bc._skyline as SkylineBuilder).begin(cell)
	return [cell.roof_st, true]


func _blocked(bc: Node, p: Vector2) -> bool:
	for rr: Rect2 in bc._no_plant:
		if rr.has_point(p):
			return true
	return bc._water.is_water(p) or not bc._clear_of_roads(p, 3.0) or not bc._clear_of_buildings(p, 4.0)


# A center-pivot: a pipe on wheeled A-frame towers from the square's centre out to arm_m, at a seeded angle.
func _pivot(bc: Node, centre: Vector2, inner: Rect2) -> int:
	var pv: Dictionary = data.pivot
	var geo: SkylineBuilder = bc._skyline
	var ang := BuildingLooks.rand01(centre, 165) * TAU
	var dir := Vector2.from_angle(ang)
	var perp := dir.orthogonal()
	var arm := minf(float(pv.arm_m), minf(inner.size.x, inner.size.y) * 0.5 - 2.0)
	var col := Color(pv.color[0], pv.color[1], pv.color[2])
	var rust := Color(pv.rust_color[0], pv.rust_color[1], pv.rust_color[2])
	var span := float(pv.span_m)
	if _blocked(bc, centre) or arm < span:
		return 0
	var g0 := float(bc._field.sample(centre.x, centre.y))
	var t0 := _target(bc, centre)
	geo._prism(t0, centre, g0 - 0.3, g0 + float(pv.pipe_h_m) + 0.4, 0.7, 0.5, 4, ang + PI * 0.25, rust)
	var prev := Vector3(centre.x, g0 + float(pv.pipe_h_m), centre.y)
	var d := span
	var made := 1
	while d <= arm + 0.01:
		var p := centre + dir * d
		if _blocked(bc, p):
			break
		var t := _target(bc, p)
		if t.is_empty():
			break
		var g := float(bc._field.sample(p.x, p.y))
		var top := Vector3(p.x, g + float(pv.pipe_h_m), p.y)
		var spread := float(pv.leg_spread_m)
		for s: float in [1.0, -1.0]:  # A-frame legs and a wheel at each foot
			var foot := p + perp * spread * s
			geo._beam(t, foot, g + float(pv.wheel_d_m) * 0.5, p, top.y, float(pv.leg_w_m), col)
			geo._beam(t, foot - dir * 0.2, g + float(pv.wheel_d_m) * 0.5, foot + dir * 0.2, g + float(pv.wheel_d_m) * 0.5,
				float(pv.wheel_d_m), Color(0.07, 0.07, 0.07))
		# the pipe, and a sagging truss under it
		var mid := (Vector2(prev.x, prev.z) + p) * 0.5
		var low := (prev.y + top.y) * 0.5 - float(pv.sag_m)
		geo._beam(t, Vector2(prev.x, prev.z), prev.y, p, top.y, float(pv.pipe_w_m), col)
		geo._beam(t, Vector2(prev.x, prev.z), prev.y, mid, low, float(pv.leg_w_m) * 0.6, rust)
		geo._beam(t, mid, low, p, top.y, float(pv.leg_w_m) * 0.6, rust)
		prev = top
		d += span
		made += 1
	_count("pivot", centre)
	return made


# An abandoned tractor: body and hood, open cab frame and roof, big rear and small front wheels, exhaust stack.
func _tractor(bc: Node, at: Vector2, rng: RandomNumberGenerator) -> int:
	if _blocked(bc, at):
		return 0
	var tr_d: Dictionary = data.tractor
	var t := _target(bc, at)
	if t.is_empty():
		return 0
	var geo: SkylineBuilder = bc._skyline
	var paints: Array = tr_d.paints
	var pc: Array = paints[rng.randi_range(0, paints.size() - 1)]
	var paint := Color(pc[0], pc[1], pc[2]).lerp(Color(0.6, 0.58, 0.55), float(tr_d.fade))
	var rust := Color(tr_d.rust_color[0], tr_d.rust_color[1], tr_d.rust_color[2])
	var tyre := Color(tr_d.tyre_color[0], tr_d.tyre_color[1], tr_d.tyre_color[2])
	var yaw := rng.randf() * TAU
	var fwd := Vector2.from_angle(yaw)
	var right := fwd.orthogonal()
	var g := float(bc._field.sample(at.x, at.y)) - 0.15  # sunk a little, flat tyres
	geo._beam(t, at - fwd * 1.3, g + 1.05, at + fwd * 0.6, g + 1.05, 1.0, paint)  # body
	geo._beam(t, at + fwd * 0.6, g + 1.0, at + fwd * 2.0, g + 0.95, 0.75, paint.lerp(rust, 0.4))  # hood
	for s: float in [1.0, -1.0]:
		for k: float in [-1.9, -0.7]:  # cab posts
			geo._beam(t, at + fwd * k + right * 0.55 * s, g + 1.5, at + fwd * k + right * 0.55 * s, g + 2.7, 0.07, rust)
		geo._beam(t, at - fwd * 1.3 + right * 1.0 * s, g + 0.8, at - fwd * 1.3 + right * 1.45 * s, g + 0.8, 1.6, tyre)  # rear wheel
		geo._beam(t, at + fwd * 1.6 + right * 0.6 * s, g + 0.45, at + fwd * 1.6 + right * 0.85 * s, g + 0.45, 0.85, tyre)  # front
	geo._prism(t, at - fwd * 1.3, g + 2.7, g + 2.8, 0.95, 0.95, 4, yaw + PI * 0.25, paint.lerp(rust, 0.5))  # cab roof
	geo._beam(t, at + fwd * 1.5 + right * 0.25, g + 1.3, at + fwd * 1.5 + right * 0.25, g + 2.3, 0.09, rust)  # exhaust
	_count("tractor", at)
	return 1
