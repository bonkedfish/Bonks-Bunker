# DecayBuilder — D-138 decay for the map import (offline only), from data/art/decay.json by string ID:
#   make_assets(clutter)  builds the generated decay props (ivy, litter) as extra kinds of the clutter
#                         VegetationBuilder, so they are MultiMesh-instanced per 64 m block like every other prop;
#   place(bc)             runs the placement rules on the batch's generated buildings and streets: climbing plants
#                         on walls and corners (more on boarded houses, none on burned), litter on sidewalks / grass
#                         strips / round trash cans / alley edges - never on a carriageway (D-133: only cars and bikes
#                         belong there) - crashed-car pile-ups in intersections and abandoned cars on front lawns.
# Rust and boarded doors are applied elsewhere from the same file (VegetationBuilder.rust, HouseDetails.boarded_doors).
# Hand-built landmarks are untouched: only generated buildings (bc._houses) and streets are used, and every prop
# goes through bc._plant, which refuses landmark no_plant rects and water.
# Depends on: DataLoader, DecayMesh, VegetationBuilder, build_cells.gd (bc: its houses, ways, helpers).
class_name DecayBuilder
extends RefCounted

const DATA_PATH := "res://data/art/decay.json"

var data: Dictionary
var error := ""
var counts := {}


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	error = _check()


func _check() -> String:
	for key in ["props", "rules", "rust", "boarded_doors"]:
		if not data.has(key):
			return "%s: missing '%s'" % [DATA_PATH, key]
	for id: String in data.props:
		if not str(data.props[id].get("gen", "")) in ["ivy", "litter", "weeds"]:
			return "%s: prop '%s' has an unknown gen" % [DATA_PATH, id]
	for id: String in data.rules:
		var r: Dictionary = data.rules[id]
		if r.has("prop") and not data.props.has(str(r.prop)):
			return "%s: rule '%s' uses unknown prop '%s'" % [DATA_PATH, id, r.prop]
	return ""


func make_assets(clutter: VegetationBuilder) -> void:
	var dir := str(clutter.data.out_dir)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1138
	var litter_mat := StandardMaterial3D.new()
	litter_mat.vertex_color_use_as_albedo = true
	litter_mat.roughness = 0.85
	litter_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ResourceSaver.save(litter_mat, dir + "/decay_litter.tres", ResourceSaver.FLAG_CHANGE_PATH)
	for id: String in data.props:
		var p: Dictionary = data.props[id]
		var mat: Material = litter_mat
		if p.gen == "ivy" or p.gen == "weeds":
			var ivy := ShaderMaterial.new()  # sways a little with the wind (D-137)
			ivy.shader = load("res://shaders/plant_sway.gdshader")
			ivy.set_shader_parameter("sway_m", float(p.get("sway_m", 0.02)))
			ivy.set_shader_parameter("sway_height_m", float(p.height_m[1]))
			ivy.set_shader_parameter("flutter_m", 0.01)
			ResourceSaver.save(ivy, "%s/decay_%s.tres" % [dir, id], ResourceSaver.FLAG_CHANGE_PATH)
			mat = ivy
		elif p.has("wind"):  # D-151 loose papers / bags blowing along the sidewalk
			mat = WindMaterial.make(dir, str(p.wind))
		var meshes: Array = []
		for i in int(p.variants):
			var m := DecayMesh.ivy(rng, p) if p.gen == "ivy" else (PlantCards.weeds(rng, rng.randf_range(float(p.length_m[0]), float(p.length_m[1])), float(p.height_m[1])) if p.gen == "weeds" else DecayMesh.litter(rng, p))
			if id == "rail_weeds":  # D-227
				m = PlantCards.rail_weeds(rng, rng.randf_range(float(p.length_m[0]), float(p.length_m[1])), float(p.height_m[1]))
			if p.gen != "weeds":  # D-219 G weeds: pictures from the plant atlas, with their own material
				m.surface_set_material(0, mat)
			ResourceSaver.save(m, "%s/%s_%d.res" % [dir, id, i], ResourceSaver.FLAG_CHANGE_PATH)
			meshes.append(m)
		clutter.kinds[id] = {"meshes": meshes, "visible_m": float(p.visible_m), "shadows": bool(p.shadows),
			"collide_radius": 0.0, "collide_box": [], "collide": ""}


# All rules for the current batch. bc = the build_cells node. Returns the number of things placed.
func place(bc: Node) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2138
	var n := 0
	var ids: Array = data.rules.keys()
	ids.sort()  # the same order every import
	for id: String in ids:
		var r: Dictionary = data.rules[id]
		var placed := 0
		if r.has("classes"):
			placed = _walls(bc, rng, r)
		elif r.get("along", "") != "":
			placed = _along(bc, rng, r)
		elif r.get("around", "") == "trash":
			placed = _around_trash(bc, rng, r)
		elif r.get("at", "") == "intersection":
			placed = _pileups(bc, rng, r)
		elif r.get("at", "") == "front_yard":
			placed = _lawn_cars(bc, rng, r)
		counts[id] = int(counts.get(id, 0)) + placed
		n += placed
	return n


# Climbing plants: patches on wall edges (ivy) or at corners (vines), facing out of the wall.
func _walls(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	var corners: bool = r.prop == "vine_stub"
	for h: Array in bc._houses:
		if not str(h[2]) in r.classes:
			continue
		var cond: Dictionary = bc._details.condition(h[1], h[2])
		var chance := float(r.chance) * (float(r.boarded_mult) if cond.boarded else 1.0) * (float(r.burned_mult) if cond.burned else 1.0)
		if rng.randf() >= chance:
			continue
		var outline: PackedVector2Array = h[0]
		for k in rng.randi_range(int(r.patches[0]), int(r.patches[1])):
			var i := rng.randi_range(0, outline.size() - 1)
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			if a.distance_to(b) < float(r.min_edge_m):
				continue
			var out := _outward(outline, a, b)
			var p := a + out * 0.1 + (b - a).normalized() * 0.35 if corners else a.lerp(b, rng.randf_range(0.15, 0.85)) + out * 0.06
			if bc._plant(str(r.prop), rng, p, bc._yaw_z(out), true):
				n += 1
	return n


# Litter every spacing_m along the street kinds that have sidewalks: on the sidewalk, in the grass strip, or along
# alley edges - always off the carriageway. D-141: weeds the same way along the sidewalk's edges.
func _along(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var sw: Dictionary = bc._streets.data.sidewalk
	var n := [0]
	var where := str(r.along)
	var fn := func(p: Vector2, dir: Vector2, _idx: int, w: Dictionary) -> void:
		if rng.randf() > float(r.chance):
			return
		var side := dir.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var off := float(w.half) + float(sw.parkway_m) + float(sw.width_m) * 0.5  # sidewalk middle
		if where == "parkway":
			off = float(w.half) + float(sw.curb_width_m) + float(sw.parkway_m) * 0.5
		elif where == "sidewalk_edge":  # D-141 weeds: in the crack where the slabs meet the grass, either side
			off = float(w.half) + float(sw.parkway_m) + (float(sw.width_m) if rng.randf() < 0.5 else 0.0)
		elif where == "sidewalk_seam":  # D-148 weeds in a seam across the sidewalk
			off = float(w.half) + float(sw.parkway_m) + float(sw.width_m) * rng.randf_range(0.2, 0.8)
		elif where == "alley_edge":
			off = float(w.half) + 0.9
		var q := p + side * off + dir * rng.randf_range(-2.0, 2.0)
		var yaw: float = bc._yaw_x(dir) if where == "sidewalk_edge" else (bc._yaw_x(side) if where == "sidewalk_seam" else rng.randf() * TAU)  # weeds run along the crack
		if not bc._on_carriageway(q, 0.6) and bc._on_map_clear(q, 0.3) and bc._plant(str(r.prop), rng, q, yaw, true, float(r.get("lift_m", -0.05))):
			n[0] += 1
	if where == "alley_edge":
		bc._along_ways(["service"], float(r.spacing_m), rng, fn, true)
	else:
		bc._along_ways(bc._streets.data.sidewalk_kinds, float(r.spacing_m), rng, fn)
	return n[0]


# A heap of litter beside trash cans already placed in this batch's cells.
func _around_trash(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var spots: Array[Vector2] = []
	for c: Vector2i in bc._cells:
		for e: Array in bc._cells[c].clutter:
			if str(e[0]) == "trash_can":
				spots.append(Vector2((e[2] as Vector3).x, (e[2] as Vector3).z))
	var n := 0
	for s in spots:
		if rng.randf() >= float(r.chance):
			continue
		var q := s + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.6, 1.2)
		if not bc._on_carriageway(q, 0.6) and bc._plant(str(r.prop), rng, q, rng.randf() * TAU, true):
			n += 1
	return n


# Crashed cars piled into an intersection: 2-3 cars of the car context, skewed every which way.
func _pileups(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	for x: Array in bc._crossings:
		var c: Vector2 = x[0]
		if not bc._in_map(c) or not bc._cells.has(bc._grid.cell_of(Vector3(c.x, 0, c.y))) or rng.randf() >= float(r.chance):
			continue
		for i in rng.randi_range(int(r.count[0]), int(r.count[1])):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, float(r.spread_m))
			if bc._on_a_road(p) and bc._on_map_clear(p, 1.0) and bc._car(rng, p, rng.randf() * TAU, str(r.cars)):
				n += 1
	return n


# An abandoned car parked on the front lawn (flat tyres), more often at boarded-up houses.
func _lawn_cars(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	for h: Array in bc._houses:
		if h[2] != "house":
			continue
		var cond: Dictionary = bc._details.condition(h[1], h[2])
		if rng.randf() >= float(r.chance) * (float(r.boarded_mult) if cond.boarded else 1.0):
			continue
		var front: Array = bc._nearest_street(h[1], 40.0)
		if front.is_empty():
			continue
		var edge: Vector2 = bc._house_edge(h[0], front[0])
		var toward := ((front[0] as Vector2) - edge).normalized()
		var p := edge + toward * 4.0 + toward.orthogonal() * rng.randf_range(-3.0, 3.0)
		if bc._on_map_clear(p, 1.2) and bc._clear_of_roads(p, 2.6):
			if bc._car(rng, p, bc._yaw_z(toward.orthogonal()) + rng.randf_range(-0.5, 0.5), str(r.cars), true):
				n += 1
	return n


# Unit normal of outline edge a -> b pointing away from the building.
func _outward(outline: PackedVector2Array, a: Vector2, b: Vector2) -> Vector2:
	var out := (b - a).normalized().orthogonal()
	return -out if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.3, outline) else out
