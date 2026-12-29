# HousesLook - D-224: the generated houses of a real street on flat ground, without the rest of the map: for judging house_plan.gd and
# house_build.gd quickly. Job (--job=<json>): {"near": [x, z], "radius": m, "size": [w, h], "out": dir, "force": type or "", "shots": [{"name", "cam": [x, z],
# "look": [x, z], "eye": 1.7, "look_h": 2, "fov": 70, "hour": 10.5}]}. Depends on: Atmosphere, DayNight, house_maker.gd, BuildingLooks.
extends Node3D

const Maker := preload("res://tools/map_import/houses/house_maker.gd")

var dn: DayNight


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 600.0
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	DirAccess.make_dir_recursive_absolute(str(job.out))
	_read()
	var shots: Array = job.get("shots", [])
	if job.has("portraits"):  # {type: how many}: one picture each of real houses of that kind, with their neighbours
		shots = _portraits(job)
	else:
		print("SHOT houses: ", _houses(Vector2(job.near[0], job.near[1]), float(job.radius)))
	get_window().size = Vector2i(job.size[0], job.size[1])
	for s: Dictionary in shots:
		dn.set_meta("h", float(s.get("hour", 10.5)))
		cam.fov = float(s.get("fov", 70.0))
		cam.look_at_from_position(Vector3(s.cam[0], float(s.get("eye", 1.7)), s.cam[1]), Vector3(s.look[0], float(s.get("look_h", 2.0)), s.look[1]))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
		print("SHOT %s draws %d tris %d" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _process(_d: float) -> void:
	if dn:
		dn.hour = float(dn.get_meta("h", 10.5))


var _roads: Array = []
var _all: Array = []   # [outline, middle, height]
var _maker: Maker
var _done := {}


func _read() -> void:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	for el: Dictionary in DataLoader.load_json(str(cfg.source_path)).elements:
		if str(el.get("tags", {}).get("highway", "")) in ["residential", "tertiary", "secondary", "primary", "unclassified"]:
			var g: Array = el.geometry
			for i in g.size() - 1:
				_roads.append([proj.to_local(float(g[i].lat), float(g[i].lon)), proj.to_local(float(g[i + 1].lat), float(g[i + 1].lon))])
	for b: Dictionary in DataLoader.load_json(str(cfg.buildings_path)).buildings:
		var poly := PackedVector2Array()
		for pt in b.coords:
			poly.append(proj.to_local(float(pt[1]), float(pt[0])))
		if poly[0].distance_to(poly[-1]) < 0.01:
			poly.remove_at(poly.size() - 1)
		var c := Vector2.ZERO
		for p in poly:
			c += p / poly.size()
		_all.append([poly, c, maxf(float(b.height), 3.0)])
	_maker = Maker.new(BuildingLooks.new())


func _street(c: Vector2, within := 45.0) -> Variant:
	var street: Variant = null
	for r: Array in _roads:
		var q := Geometry2D.get_closest_point_to_segment(c, r[0], r[1])
		if q.distance_to(c) < within:
			within = q.distance_to(c)
			street = q
	return street


func _houses(near: Vector2, radius: float) -> Dictionary:
	for r: Array in _roads:
		if Geometry2D.get_closest_point_to_segment(near, r[0], r[1]).distance_to(near) < radius + 60.0 and not _done.has(r):
			_done[r] = true
			_box(Vector3((r[0].x + r[1].x) * 0.5, 0.01, (r[0].y + r[1].y) * 0.5), Vector3((r[0] as Vector2).distance_to(r[1]) + 6.0, 0.04, 8.0), -(r[1] - r[0]).angle(), Color(0.2, 0.19, 0.18))
	_box(Vector3(near.x, -0.05, near.y), Vector3(400, 0.1, 400), 0.0, Color(0.24, 0.24, 0.12))
	var cell := Maker.new_cell()
	var counts := {}
	for b: Array in _all:
		if (b[1] as Vector2).distance_to(near) > radius or _done.has(b[1]):
			continue
		_done[b[1]] = true
		var kind := _maker.place(cell, b[0], b[1], b[2], "", 0, _street(b[1]), 0.0, 0.0, {}, 0)
		counts[kind] = int(counts.get(kind, 0)) + 1
	for part: Array in Maker.meshes(cell):
		var mi := MeshInstance3D.new()
		mi.mesh = part[1]
		mi.material_override = _maker.material(part[0])
		add_child(mi)
		counts[part[0]] = part[1].surface_get_array_len(0) / 3
	return counts


func _portraits(job: Dictionary) -> Array:
	var shots: Array = []
	var want: Dictionary = job.portraits
	var skip := int(job.get("skip", 0))
	var got := {}
	for i in _all.size():
		var b: Array = _all[(i * 37 + skip * 101) % _all.size()]
		if got.size() == want.size() and want.keys().all(func(k: String) -> bool: return int(got[k]) >= int(want[k])):
			break
		if FootprintShape.area(b[0]) < 46.0 and not want.has("shed"):
			continue
		var plan := Maker.Plan.make(b[0], b[1], b[2], "", _street(b[1]), 0)
		if plan.is_empty() or not want.has(plan.type) or int(got.get(plan.type, 0)) >= int(want[plan.type]) or not plan.has_street:
			continue
		got[plan.type] = int(got.get(plan.type, 0)) + 1
		_houses(b[1], 42.0)
		var half := 0.0
		var deep := 0.0
		for w: Dictionary in plan.wings:
			half = maxf(half, absf(w.rect.get_center().x) + w.rect.size.x * 0.5)
			deep = maxf(deep, w.rect.end.y)
		var o: Vector2 = plan.out
		var r: Vector2 = plan.right
		var s := 1.0 if got[plan.type] % 2 == 1 else -1.0
		var cam: Vector2 = plan.origin + o * (deep + 7.5 + half * 0.75) + r * s * half * 0.8
		shots.append({"name": "%s_%d" % [plan.type, got[plan.type]], "cam": [cam.x, cam.y], "look": [plan.origin.x, plan.origin.y], "look_h": 2.3, "hour": job.get("hour", 10.5)})
		print("SHOT plan %s at %.0v year %d area %.0f storeys %d wings %s porch %s open %s" % [shots[-1].name, b[1], plan.year, plan.area, plan.storeys, plan.wings.map(func(w: Dictionary) -> String: return "%s/%s/%s" % [w.role, w.roof, w.ridge]), plan.porch.kind, plan.get("open", false)])
	return shots


func _box(at: Vector3, size: Vector3, yaw: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 1.0
	m.material = mat
	mi.mesh = m
	mi.position = at
	mi.rotation.y = yaw
	add_child(mi)
