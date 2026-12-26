# PhysSpotBuilder — D-153 start spots of the physics props (cans, bottles, boxes, chairs, bikes, glass panes) for the
# map import (offline only), from data/art/phys_spots.json: along sidewalks, in front of houses, on storefronts. Each
# cell of the batch gets a "PhysSpots" Node3D whose meta "spots" = [[kind, position, yaw, lean], ...] (at most
# max_per_cell); PhysPropDirector spawns the bodies at runtime. Landmark no_plant rects, water and roads refused.
# Depends on: DataLoader, build_cells.gd (bc).
class_name PhysSpotBuilder
extends RefCounted

const DATA_PATH := "res://data/art/phys_spots.json"

var data: Dictionary
var error := ""
var counts := {}
var _per_cell := {}  # Vector2i -> Array of spots


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	for key in ["max_per_cell", "rules"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [DATA_PATH, key]


func place(bc: Node) -> int:
	_per_cell.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1153
	var sw: Dictionary = bc._streets.data.sidewalk
	for id: String in data.rules:
		var r: Dictionary = data.rules[id]
		var kind := str(r.kind)
		if r.has("along"):
			var fn := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
				if rng.randf() > float(r.chance) or bc._crossing(p, dir, idx, 5.0) or not bc._streets.has_sidewalks(w.kind):
					return
				var side := dir.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
				var q: Vector2 = p + side * (float(w.half) + float(sw.parkway_m) + float(sw.width_m) * rng.randf_range(0.2, 0.8))
				for i in rng.randi_range(int(r.cluster[0]), int(r.cluster[1])):
					_add(bc, kind, q + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)), rng.randf() * TAU, 0.0)
			bc._along_ways(r.along, float(r.spacing_m), rng, fn)
			continue
		for h: Array in bc._houses:
			var cls := str(h[2])
			var house := cls == "house"
			if (r.get("house_front", false) and not house) or (r.get("storefront", false) and (house or cls == "shed")):
				continue
			if rng.randf() > float(r.chance):
				continue
			var front: Array = bc._nearest_street(h[1], 40.0)
			if front.is_empty():
				continue
			var e: Vector2 = bc._house_edge(h[0], front[0])
			var out := ((front[0] as Vector2) - e).normalized()
			var yaw: float = bc._yaw_z(out)
			if r.get("house_front", false):
				_add(bc, kind, e + out * float(r.front_m) + out.orthogonal() * rng.randf_range(-2.0, 2.0), rng.randf() * TAU, 0.0)
			else:
				_add(bc, kind, e + out * float(r.out_m) + out.orthogonal() * rng.randf_range(-3.0, 3.0), yaw, deg_to_rad(float(r.lean_deg)))
	var n := 0
	for key: Vector2i in _per_cell:
		var holder := Node3D.new()
		holder.name = "PhysSpots"
		holder.set_meta("spots", _per_cell[key])
		(bc._cells[key].root as Node3D).add_child(holder)
		n += (_per_cell[key] as Array).size()
	return n


func _add(bc: Node, kind: String, p: Vector2, yaw: float, lean: float) -> void:
	if not bc._in_map(p) or bc._water.is_water(p) or bc._on_carriageway(p, 0.3):
		return
	for rect: Rect2 in bc._no_plant:
		if rect.has_point(p):
			return
	var key: Vector2i = bc._grid.cell_of(Vector3(p.x, 0, p.y))
	if not bc._cells.has(key):
		return
	var list: Array = _per_cell.get_or_add(key, [])
	if list.size() >= int(data.max_per_cell):
		return
	list.append([kind, bc._on_ground(p, 0.02), yaw, lean])
	counts[kind] = int(counts.get(kind, 0)) + 1
