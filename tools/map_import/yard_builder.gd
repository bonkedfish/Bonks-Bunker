# YardBuilder — D-149 yards for the map import (offline only), from data/art/yards.json by string ID:
#   make_assets(clutter)  builds the YardMesh fence panels and yard things as extra clutter kinds (MultiMesh-instanced
#                         per block like every other prop);
#   place(bc)             gives every generated house its own lot plan, seeded from its footprint: maybe a fence (wood /
#                         chain-link round the back yard, picket across the front), with panels missing or leaning, a
#                         few things in the front / side yard (hose, bike, toys, grill, lawn chairs) and sometimes a
#                         laundry line out back. Nothing on roads, in water, in landmark no_plant rects or other houses.
# The lot frame comes from the footprint and the nearest street (front = toward it). Driveway cars are D-116 / D-118.
# Hand-built landmarks are untouched. Depends on: DataLoader, YardMesh, VegetationBuilder, build_cells.gd (bc).
class_name YardBuilder
extends RefCounted

const DATA_PATH := "res://data/art/yards.json"

var data: Dictionary
var error := ""
var counts := {}


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	for key in ["props", "lots"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [DATA_PATH, key]


func make_assets(clutter: VegetationBuilder) -> void:
	var dir := str(clutter.data.out_dir)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1149
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ResourceSaver.save(mat, dir + "/yard.tres", ResourceSaver.FLAG_CHANGE_PATH)
	for id: String in data.props:
		var p: Dictionary = data.props[id]
		var meshes: Array = []
		var lean: Array = p.get("lean_deg", [0.0, 0.0])
		var pm: Material = WindMaterial.make(dir, str(p.wind), float(p.get("pivot_y", 1.0))) if p.has("wind") else mat  # D-151
		for i in int(p.variants):
			var m := YardMesh.build(str(p.gen), rng, p, 0.0 if i == 0 else rng.randf_range(float(lean[0]), float(lean[1])) * (1.0 if rng.randf() < 0.5 else -1.0))
			m.surface_set_material(0, pm)
			ResourceSaver.save(m, "%s/%s_%d.res" % [dir, id, i], ResourceSaver.FLAG_CHANGE_PATH)
			meshes.append(m)
		clutter.kinds[id] = {"meshes": meshes, "visible_m": float(p.visible_m), "shadows": true,
			"collide_radius": float(p.get("collide_radius_m", 0.0)), "collide_box": p.get("collide_box_m", []), "collide": ""}


func place(bc: Node) -> int:
	var l: Dictionary = data.lots
	var n := 0
	for h: Array in bc._houses:
		if not str(h[2]) in l.classes:
			continue
		var centre: Vector2 = h[1]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(roundi(centre.x * 10.0), roundi(centre.y * 10.0)))  # the same plan every import
		var front: Array = bc._nearest_street(centre, 45.0)
		if front.is_empty():
			continue
		var f := ((front[0] as Vector2) - centre).normalized()
		var s := f.orthogonal()
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p: Vector2 in (h[0] as PackedVector2Array):
			var q := Vector2((p - centre).dot(s), (p - centre).dot(f))
			lo = lo.min(q)
			hi = hi.max(q)
		var frame := [centre, s, f, lo, hi]
		if rng.randf() < float(l.fence_chance):
			n += _fence(bc, rng, frame, _weighted(rng, l.fence_mix))
		for i in rng.randi_range(int(l.count[0]), int(l.count[1])):
			var kind := _weighted(rng, l.item_mix)
			var side := rng.randf() < 0.5
			var p := _local(frame, rng.randf_range(lo.x - 3.0, hi.x + 3.0), hi.y + rng.randf_range(1.0, float(l.front_yard_m[0])))
			if side:
				var x := hi.x + rng.randf_range(1.0, 2.5) if rng.randf() < 0.5 else lo.x - rng.randf_range(1.0, 2.5)
				p = _local(frame, x, rng.randf_range(lo.y, hi.y))
			if _clear(bc, p, 0.6) and bc._plant(kind, rng, p, rng.randf() * TAU, true):
				n += 1
				counts[kind] = int(counts.get(kind, 0)) + 1
		if rng.randf() < float(l.laundry_chance):
			var p := _local(frame, (lo.x + hi.x) * 0.5 + rng.randf_range(-2.0, 2.0), lo.y - rng.randf_range(3.0, 5.0))
			if _clear(bc, p, 2.3) and bc._plant("laundry_line", rng, p, bc._yaw_x(s), true):
				n += 1
				counts["laundry_line"] = int(counts.get("laundry_line", 0)) + 1
	return n


# Fence panels along a polyline in the lot frame: wood / chain round the back yard (from the back corners out to the
# sides and round), picket across the front yard. Panels may be missing (panel_gap) and pick a leaning variant.
func _fence(bc: Node, rng: RandomNumberGenerator, frame: Array, kind: String) -> int:
	var l: Dictionary = data.lots
	var lo: Vector2 = frame[3]
	var hi: Vector2 = frame[4]
	var side_out := rng.randf_range(float(l.side_reach_m[0]), float(l.side_reach_m[1]))
	var pts: Array[Vector2] = []
	if kind == "fence_picket":
		var fy := hi.y + rng.randf_range(float(l.front_yard_m[0]), float(l.front_yard_m[1]))
		pts = [Vector2(lo.x - side_out, fy), Vector2(hi.x + side_out, fy)]
	else:
		var by := lo.y - rng.randf_range(float(l.back_yard_m[0]), float(l.back_yard_m[1]))
		pts = [Vector2(lo.x - side_out, lo.y + 0.5), Vector2(lo.x - side_out, by), Vector2(hi.x + side_out, by), Vector2(hi.x + side_out, lo.y + 0.5)]
	var w := float(data.props[kind].get("width_m", 2.4))
	var variants := int(data.props[kind].variants)
	var placed := 0
	for i in range(pts.size() - 1):
		var a := _local(frame, pts[i].x, pts[i].y)
		var b := _local(frame, pts[i + 1].x, pts[i + 1].y)
		var length := a.distance_to(b)
		var dir := (b - a) / maxf(length, 0.01)
		var k := int(length / w)
		for j in k:
			if rng.randf() < float(l.panel_gap):
				continue
			var c := a + dir * (w * (j + 0.5))
			if not _clear(bc, c, 0.4):
				continue
			var cell: Dictionary = bc._cells.get(bc._grid.cell_of(Vector3(c.x, 0, c.y)), {})
			if cell.is_empty() or bc._water.is_water(c) or not bc._in_map(c):
				continue
			var lean := rng.randf() < float(l.lean_share)
			var v := rng.randi_range(1, variants - 1) if lean and variants > 1 else 0
			var yaw: float = bc._yaw_x(dir)
			var at: Vector3 = bc._on_ground(c, -0.03)
			var yw := yaw + rng.randf_range(-0.03, 0.03)
			cell.clutter.append([kind, v, at, yw, 1.0])
			placed += 1
			if kind == "fence_chain" and v == 0 and rng.randf() < float(l.tarp_on_chain_chance):  # D-151 a tarp tied on, flapping
				cell.clutter.append(["fence_tarp", rng.randi_range(0, int(data.props.fence_tarp.variants) - 1), at, yw, 1.0])
				counts["fence_tarp"] = int(counts.get("fence_tarp", 0)) + 1
	counts[kind] = int(counts.get(kind, 0)) + placed
	return placed


func _clear(bc: Node, p: Vector2, r: float) -> bool:
	for rect: Rect2 in bc._no_plant:
		if rect.has_point(p):
			return false
	return bc._on_map_clear(p, r) and bc._clear_of_roads(p, r)


func _local(frame: Array, x: float, y: float) -> Vector2:
	return (frame[0] as Vector2) + (frame[1] as Vector2) * x + (frame[2] as Vector2) * y


func _weighted(rng: RandomNumberGenerator, mix: Dictionary) -> String:
	var total := 0.0
	for k: String in mix:
		total += float(mix[k])
	var r := rng.randf() * total
	for k: String in mix:
		r -= float(mix[k])
		if r <= 0.0:
			return k
	return str(mix.keys()[0])
