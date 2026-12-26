# DecalBuilder — D-141 map decals for the map import (offline only), from data/art/decals.json by string ID: tire
# marks, oil stains and scorch marks as Decal nodes under each cell root's "Decals" node (group "map_decals",
# saved with the cell, so a re-import regenerates them). Rules: along lanes / alleys (aligned with the road), at
# signed crossings (random yaw) and in front of burned houses. At most max_per_cell per cell. Graphics sets how far
# they draw per tier (map_decal_m). Hand-built landmarks are untouched: no_plant rects and water are refused, and
# only generated houses / ways are used.
# Depends on: DataLoader, build_cells.gd (bc: its cells, ways, crossings, houses, helpers).
class_name DecalBuilder
extends RefCounted

const DATA_PATH := "res://data/art/decals.json"

var data: Dictionary
var error := ""
var counts := {}
var _tex := {}  # decal id -> Texture2D


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	error = _check()
	if error == "":
		for id: String in data.decals:
			_tex[id] = load("%s/%s.png" % [data.textures_dir, data.decals[id].texture])


func _check() -> String:
	for key in ["textures_dir", "depth_m", "fade_m", "max_per_cell", "decals", "rules"]:
		if not data.has(key):
			return "%s: missing '%s'" % [DATA_PATH, key]
	for id: String in data.decals:
		var path := "%s/%s.png" % [data.textures_dir, data.decals[id].texture]
		if not ResourceLoader.exists(path):
			return "%s: decal '%s' texture %s not imported - run tools/decals/bake_decals.py, then open the editor once" % [DATA_PATH, id, path]
	for id: String in data.rules:
		if not data.decals.has(str(data.rules[id].get("decal", ""))):
			return "%s: rule '%s' uses an unknown decal" % [DATA_PATH, id]
	return ""


# All rules for the current batch. bc = the build_cells node. Returns the number of decals placed.
func place(bc: Node) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3141
	var n := 0
	var ids: Array = data.rules.keys()
	ids.sort()  # the same order every import
	for id: String in ids:
		var r: Dictionary = data.rules[id]
		var placed := 0
		match str(r.get("along", r.get("at", ""))):
			"lanes", "service":
				placed = _along(bc, rng, r)
			"crossing":
				placed = _crossings(bc, rng, r)
			"burned_house":
				placed = _burned(bc, rng, r)
			"approach":
				placed = _approaches(bc, rng, r)
		counts[id] = int(counts.get(id, 0)) + placed
		n += placed
	return n


func _along(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := [0]
	var service := str(r.along) == "service"
	var kinds: Array = []
	for w: Dictionary in bc._ways:
		if bool(w.drivable) and not w.kind in kinds and (w.kind == "service") == service:
			kinds.append(w.kind)
	var jitter := deg_to_rad(float(r.get("yaw_jitter_deg", 0.0)))
	var fn := func(p: Vector2, dir: Vector2, _idx: int, w: Dictionary) -> void:
		if rng.randf() > float(r.chance):
			return
		var lanes := maxi(int(w.lanes), 1)
		var lane_w := float(w.half) / lanes
		var off := lane_w * (rng.randi_range(0, lanes - 1) + 0.5) * (1.0 if rng.randf() < 0.5 else -1.0)
		var q := p + dir.orthogonal() * off
		if _add(bc, rng, str(r.decal), q, bc._yaw_x(dir) + rng.randf_range(-jitter, jitter)):
			n[0] += 1
	bc._along_ways(kinds, float(r.spacing_m), rng, fn, service)
	return n[0]


func _crossings(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	for x: Array in bc._crossings:
		var c: Vector2 = x[0]
		if rng.randf() >= float(r.chance):
			continue
		for i in rng.randi_range(int(r.count[0]), int(r.count[1])):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, float(r.spread_m))
			if bc._on_a_road(p) and _add(bc, rng, str(r.decal), p, rng.randf() * TAU):
				n += 1
	return n


func _burned(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	for h: Array in bc._houses:
		var cond: Dictionary = bc._details.condition(h[1], h[2])
		if not cond.burned or rng.randf() >= float(r.chance):
			continue
		var front: Array = bc._nearest_street(h[1], 40.0)
		if front.is_empty():
			continue
		var edge: Vector2 = bc._house_edge(h[0], front[0])
		var toward := ((front[0] as Vector2) - edge).normalized()
		for i in rng.randi_range(int(r.count[0]), int(r.count[1])):
			var p := edge + toward * rng.randf_range(0.5, 2.5) + toward.orthogonal() * rng.randf_range(-3.0, 3.0)
			if _add(bc, rng, str(r.decal), p, rng.randf() * TAU):
				n += 1
	return n


# D-148 crosswalks: across the street just before each corner of the listed kinds, as wide as the street.
func _approaches(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	for c: Array in bc._corners:
		var w: Dictionary = bc._ways[int(c[2])]
		if not str(w.kind) in r.kinds or rng.randf() >= float(r.chance):
			continue
		var mid: Vector2 = c[0]
		var cross := Vector2.INF
		for x: Array in bc._crossings:
			if (x[0] as Vector2).distance_to(mid) < 30.0 and (cross == Vector2.INF or (x[0] as Vector2).distance_to(mid) < cross.distance_to(mid)):
				cross = x[0]
		var toward: Vector2 = (cross - mid).normalized() if cross != Vector2.INF else c[1]
		if _add(bc, rng, str(r.decal), mid - toward * float(r.back_m), bc._yaw_x(toward.orthogonal()), float(c[3]) * 2.0):
			n += 1
	return n


# One decal `id` lying on the ground at p, its length along yaw. False if off the map, in water, in a landmark
# no_plant rect, outside this batch's cells, or the cell is full.
func _add(bc: Node, rng: RandomNumberGenerator, id: String, p: Vector2, yaw: float, span := 0.0) -> bool:
	if not bc._in_map(p) or bc._water.is_water(p):
		return false
	for rect: Rect2 in bc._no_plant:
		if rect.has_point(p):
			return false
	var key: Vector2i = bc._grid.cell_of(Vector3(p.x, 0, p.y))
	if not bc._cells.has(key):
		return false
	var root: Node3D = bc._cells[key].root
	var holder := root.get_node_or_null("Decals") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Decals"
		root.add_child(holder)
	if holder.get_child_count() >= int(data.max_per_cell):
		return false
	var dd: Dictionary = data.decals[id]
	var d := Decal.new()
	d.name = "%s_%d" % [id, holder.get_child_count()]
	d.texture_albedo = _tex[id]
	d.size = Vector3(span if span > 0.0 else rng.randf_range(float(dd.length_m[0]), float(dd.length_m[1])), float(data.depth_m),
		rng.randf_range(float(dd.width_m[0]), float(dd.width_m[1])))
	d.modulate = Color(1, 1, 1, float(dd.alpha))
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.distance_fade_enabled = true
	d.distance_fade_begin = 60.0  # Graphics replaces this with the tier's map_decal_m
	d.distance_fade_length = float(data.fade_m)
	d.position = bc._on_ground(p, 0.06)
	d.rotation.y = yaw
	d.add_to_group("map_decals", true)
	holder.add_child(d)
	return true
