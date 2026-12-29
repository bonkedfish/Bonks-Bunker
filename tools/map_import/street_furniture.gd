# StreetFurniture — D-147 street furniture and power lines for the map import (offline only), from
# data/art/street_furniture.json by string ID:
#   make_assets(clutter)  builds the StreetMesh props (mailbox, stop sign, bus bench, parking meter, newspaper box) as
#                         extra clutter kinds, so they are MultiMesh-instanced per block like every other prop;
#   place(bc)             runs the rules on this batch's generated houses, crossings and streets (never on a
#                         carriageway, landmark no_plant rects and water refused through bc._plant);
#   lines(bc)             strings sagging wires between consecutive power poles of each street (bc._pole_tops, filled
#                         by build_cells as it plants the poles): one stretched instance per pole pair, one near and one
#                         far MultiMesh per cell (shaders/power_line.gdshader does the sag); a few spans lie fallen
#                         across the road.
# Hand-built landmarks are untouched. Depends on: DataLoader, StreetMesh, VegetationBuilder, build_cells.gd (bc).
class_name StreetFurniture
extends RefCounted

const DATA_PATH := "res://data/art/street_furniture.json"

var data: Dictionary
var error := ""
var counts := {}
var _near_mesh: ArrayMesh
var _far_mesh: ArrayMesh
var _line_mat: ShaderMaterial


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	for key in ["props", "rules", "lines"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [DATA_PATH, key]
	for id: String in data.get("rules", {}):
		if not data.props.has(str(data.rules[id].get("prop", ""))):
			error = "%s: rule '%s' uses an unknown prop" % [DATA_PATH, id]


func make_assets(clutter: VegetationBuilder) -> void:
	var dir := str(clutter.data.out_dir)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1147
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ResourceSaver.save(mat, dir + "/street_furniture.tres", ResourceSaver.FLAG_CHANGE_PATH)
	for id: String in data.props:
		var p: Dictionary = data.props[id]
		var meshes: Array = []
		var pm: Material = WindMaterial.make(dir, str(p.wind)) if p.has("wind") else mat  # D-151 moved by the wind
		for i in int(p.variants):
			var lean := rng.randf_range(float(p.lean_deg[0]), float(p.lean_deg[1])) * (0.3 if i == 0 else 1.0)  # variant 0 near upright
			var m := StreetMesh.build(str(p.gen), rng, p, lean)
			m.surface_set_material(0, pm)
			ResourceSaver.save(m, "%s/%s_%d.res" % [dir, id, i], ResourceSaver.FLAG_CHANGE_PATH)
			meshes.append(m)
		clutter.kinds[id] = {"meshes": meshes, "visible_m": float(p.visible_m), "shadows": true,
			"collide_radius": float(p.get("collide_radius_m", 0.0)), "collide_box": [], "collide": ""}
	var l: Dictionary = data.lines
	_line_mat = ShaderMaterial.new()
	_line_mat.shader = load("res://shaders/power_line.gdshader")
	_line_mat.set_shader_parameter("color", Color(l.color[0], l.color[1], l.color[2]))
	ResourceSaver.save(_line_mat, dir + "/power_line.tres", ResourceSaver.FLAG_CHANGE_PATH)
	_near_mesh = _wire_mesh([-float(l.spread_m), 0.0, float(l.spread_m)], 12, 0.012)
	_far_mesh = _wire_mesh([0.0], 4, 0.03)
	for m: ArrayMesh in [_near_mesh, _far_mesh]:
		m.surface_set_material(0, _line_mat)
	ResourceSaver.save(_near_mesh, dir + "/power_line_near.res", ResourceSaver.FLAG_CHANGE_PATH)
	ResourceSaver.save(_far_mesh, dir + "/power_line_far.res", ResourceSaver.FLAG_CHANGE_PATH)


# All furniture rules for the current batch. Returns the number placed.
func place(bc: Node) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2147
	var n := 0
	var ids: Array = data.rules.keys()
	ids.sort()
	for id: String in ids:
		var r: Dictionary = data.rules[id]
		var placed := 0
		if r.get("per_house", false):
			placed = _per_house(bc, rng, r)
		elif r.get("corners", false):
			placed = _corners(bc, rng, r)
		elif r.has("along"):
			placed = _along(bc, rng, r)
		counts[id] = int(counts.get(id, 0)) + placed
		n += placed
	return n


func _yaw_jitter(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(-0.14, 0.14)


func _per_house(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	for h: Array in bc._houses:
		if not str(h[2]) in r.classes or rng.randf() >= float(r.chance):
			continue
		var front: Array = bc._nearest_street(h[1], 40.0)
		if front.is_empty():
			continue
		var q: Vector2 = front[0]
		var toward := ((h[1] as Vector2) - q).normalized()
		var along := toward.orthogonal() * rng.randf_range(-3.0, 3.0)
		var p := q + toward * (float(front[2]) + float(r.street_m)) + along
		if not bc._on_carriageway(p, 0.3) and bc._plant(str(r.prop), rng, p, bc._yaw_z(-toward) + _yaw_jitter(rng), true):
			n += 1
	return n


# At the corners where a street meets a crossing street (stop signs, D-148 storm drains, curb ramps): `back_m` [min,
# max] before the corner, on the right of arriving traffic at half width + side_m, facing arriving traffic ("face":
# "traffic"), the road ("road") or the kerb ("curb"); on_road pieces sit on the carriageway (flush, lift_m) and skip the kerb check.
func _corners(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var n := 0
	var back: Array = r.get("back_m", [0.0, 1.5])
	var kinds: Array = r.get("kinds", [])
	for c: Array in bc._corners:
		if rng.randf() >= float(r.chance):
			continue
		if not kinds.is_empty() and not str(bc._ways[int(c[2])].kind) in kinds:
			continue
		var mid: Vector2 = c[0]
		var dir: Vector2 = c[1]
		var cross := Vector2.INF
		for x: Array in bc._crossings:
			if (x[0] as Vector2).distance_to(mid) < 30.0 and (cross == Vector2.INF or (x[0] as Vector2).distance_to(mid) < cross.distance_to(mid)):
				cross = x[0]
		var toward := (cross - mid).normalized() if cross != Vector2.INF else dir
		var right := -toward.orthogonal()
		var p := mid - toward * rng.randf_range(float(back[0]), float(back[1])) + right * (float(c[3]) + float(r.get("side_m", 1.0)))
		var face := str(r.get("face", "traffic"))
		var yaw: float = bc._yaw_z(-toward) if face == "traffic" else (bc._yaw_z(right) if face == "curb" else bc._yaw_z(-right))
		if r.get("on_road", false):
			if float(r.get("side_m", 1.0)) > 0.0 and (bc._on_carriageway(p, -0.45) or bc._on_carriageway(p + right * 0.9, -0.45)):
				continue  # D-221 a kerb ramp in the middle of the street it meets: a 17 cm ledge for wheels
			if bc._plant(str(r.prop), rng, p, yaw, true, float(r.lift_m)):
				n += 1
		elif not bc._on_carriageway(p, 0.3) and bc._plant(str(r.prop), rng, p, yaw + _yaw_jitter(rng), true, float(r.get("lift_m", -0.05))):
			n += 1
	return n


func _along(bc: Node, rng: RandomNumberGenerator, r: Dictionary) -> int:
	var sw: Dictionary = bc._streets.data.sidewalk
	var n := [0]
	var fn := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if rng.randf() > float(r.chance) or bc._crossing(p, dir, idx, 5.0):
			return
		var side := dir.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var walks: bool = bc._streets.has_sidewalks(w.kind)
		var off := float(w.half) + 1.0
		if r.has("curb_m"):
			off = float(w.half) + float(sw.curb_width_m) + float(r.curb_m)
		elif r.get("sidewalk", false) and walks:
			off = float(w.half) + float(sw.parkway_m) + float(sw.width_m) * 0.5
		if r.get("lane", false):  # D-148 manholes: in a lane, on the road surface
			off = float(w.half) * rng.randf_range(0.25, 0.6)
		var q := p + side * off
		if r.get("lane", false):
			if bc._plant(str(r.prop), rng, q, rng.randf() * TAU, true, float(r.lift_m)):
				n[0] += 1
			return
		if r.has("near_buildings_m") and not _near_building(bc, q, float(r.near_buildings_m), r.get("not_classes", [])):
			return
		var k := rng.randi_range(int(r.get("cluster", [1, 1])[0]), int(r.get("cluster", [1, 1])[1]))
		for i in k:
			var qi := q + dir * (i - (k - 1) * 0.5) * 0.65
			if not bc._on_carriageway(qi, 0.3) and bc._plant(str(r.prop), rng, qi, bc._yaw_z(-side) + _yaw_jitter(rng), true):
				n[0] += 1
				if r.has("top"):  # D-151 a second prop up the first (the flag on its pole)
					bc._plant(str(r.top.prop), rng, qi, rng.randf() * TAU, true, float(r.top.up_m))
	bc._along_ways(r.along, float(r.spacing_m), rng, fn)
	return n[0]


func _near_building(bc: Node, p: Vector2, reach: float, not_classes: Array) -> bool:
	for i: int in bc._bld_hash.get(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)), []):  # 32 = build_cells STREET_GRID
		var h: Array = bc._houses[i]
		if str(h[2]) in not_classes:
			continue
		var outline: PackedVector2Array = h[0]
		for j in outline.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, outline[j], outline[(j + 1) % outline.size()])) < reach:
				return true
	return false


# Wires between consecutive poles of the same street (bc._pole_tops: [way index, Vector3 wire height point], in
# placing order), one instance per span, grouped per cell. Returns the number of spans.
func lines(bc: Node) -> int:
	var l: Dictionary = data.lines
	var rng := RandomNumberGenerator.new()
	rng.seed = 3147
	var per_cell := {}  # Vector2i -> Array of [Transform3D, Color]
	var spans := 0
	for i in range(1, bc._pole_tops.size()):
		var a: Array = bc._pole_tops[i - 1]
		var b: Array = bc._pole_tops[i]
		if int(a[0]) != int(b[0]):
			continue
		var pa: Vector3 = a[1]
		var pb: Vector3 = b[1]
		var length := Vector2(pa.x, pa.z).distance_to(Vector2(pb.x, pb.z))
		if length < 4.0 or length > float(l.max_span_m) or (bc._plan and bc._plan.crosses(Vector2(pa.x, pa.z), Vector2(pb.x, pb.z))):  # D-227 no wire through a bridge
			continue
		var custom := Color(float(l.sag) * length / 10.0, 0.0, 0.0, 0.0)
		var end := pb
		if rng.randf() < float(l.fallen_chance):  # down across the road: from this pole top to the ground past the far curb
			var w: Dictionary = bc._ways[int(a[0])]
			var across := Vector2(pb.x - pa.x, pb.z - pa.z).normalized().orthogonal()
			var near: Array = bc._nearest_street(Vector2(pa.x, pa.z), 30.0)
			if not near.is_empty() and across.dot((near[0] as Vector2) - Vector2(pa.x, pa.z)) < 0.0:
				across = -across  # lean toward the road
			var g := Vector2(pa.x, pa.z) + across * (float(w.half) * 2.0 + float(l.fallen_reach_m)) + (Vector2(pb.x - pa.x, pb.z - pa.z).normalized() * rng.randf_range(2.0, 8.0))
			end = bc._on_ground(g, 0.02)
			custom = Color(maxf(pa.y - end.y, 1.0) * 1.3 / 10.0, 1.0, (pa.y - end.y) / 20.0, 0.0)
		var d := end - pa
		var side := Vector3(d.x, 0.0, d.z).normalized().cross(Vector3.UP)
		var xf := Transform3D(Basis(d, Vector3.UP, side), pa)
		var mid := pa + d * 0.5
		var key: Vector2i = bc._grid.cell_of(mid)
		if not bc._cells.has(key):
			continue
		if not per_cell.has(key):
			per_cell[key] = []
		per_cell[key].append([xf, custom])
		spans += 1
	for key: Vector2i in per_cell:
		var root: Node3D = bc._cells[key].root
		var list: Array = per_cell[key]
		for far in [false, true]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = _far_mesh if far else _near_mesh
			mm.instance_count = list.size()
			var centre := Vector3.ZERO
			for e: Array in list:
				centre += (e[0] as Transform3D).origin
			centre /= list.size()
			for j in list.size():
				var xf: Transform3D = list[j][0]
				xf.origin -= centre
				mm.set_instance_transform(j, xf)
				mm.set_instance_custom_data(j, list[j][1])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "PowerLinesFar" if far else "PowerLines"
			mmi.multimesh = mm
			mmi.position = centre
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_begin = float(l.near_m) if far else 0.0
			mmi.visibility_range_end = float(l.far_m) if far else float(l.near_m)
			mmi.custom_aabb = AABB(Vector3(-200, -40, -200), Vector3(400, 80, 400))
			root.add_child(mmi)
	counts["power_line_spans"] = int(counts.get("power_line_spans", 0)) + spans
	return spans


# Unit span along +X (UV.x = 0..1): one thin cross-shaped strand per entry of `offsets` (metres along Z).
func _wire_mesh(offsets: Array, segs: int, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in offsets:
		for k in segs:
			var t0 := float(k) / segs
			var t1 := float(k + 1) / segs
			for q: Array in [[Vector3(0, r, 0), Vector3(0, -r, 0)], [Vector3(0, 0, r), Vector3(0, 0, -r)]]:
				var a: Vector3 = q[0]
				var b: Vector3 = q[1]
				var v := [Vector3(t0, 0, z) + a, Vector3(t1, 0, z) + a, Vector3(t1, 0, z) + b, Vector3(t0, 0, z) + b]
				for idx: int in [0, 1, 2, 0, 2, 3]:
					st.set_uv(Vector2((v[idx] as Vector3).x, 0.0))
					st.set_normal(Vector3.UP)
					st.add_vertex(v[idx])
	return st.commit()
