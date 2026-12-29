# StripLook - D-224 pictures of the new places standing at their real spots on the map, on a flat stand-in for the town: the streets of the OSM source as asphalt with lines, dry
# grass, lamp-less poles. For looking at the streets of signs without the map cells. Job (--job=<json>): {"places": [ids], "size", "out", "shots": [{name, cam, look (map metres),
# fov, hour, frames}], "weather": 0..1}. Depends on: Atmosphere, DayNight, data/map/landmarks.json.
extends Node3D

const HALF := {"trunk": 6.0, "primary": 6.0, "secondary": 5.0, "tertiary": 4.6, "residential": 4.2, "unclassified": 4.0, "service": 2.2}
var cam: Camera3D
var dn: DayNight


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	DirAccess.make_dir_recursive_absolute(str(job.out))
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 1500.0
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var mid := Vector3(job.shots[0].cam[0], 0, job.shots[0].cam[2])
	_ground(mid)
	_streets(DataLoader.load_json(str(cfg.source_path)), proj, mid)
	get_window().size = Vector2i(96, 54)
	for id: String in job.places:
		var lm: Dictionary = lms[id]
		var n := (load(str(lm.scene)) as PackedScene).instantiate() as Node3D
		n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(lm.rotation_deg))), proj.to_world(float(lm.lat), float(lm.lon)))
		add_child(n)
		await get_tree().process_frame
	var first := true
	for s: Dictionary in job.shots:
		dn.set_meta("h", float(s.get("hour", 12.5)))
		cam.fov = float(s.get("fov", 65.0))
		cam.look_at_from_position(Vector3(s.cam[0], s.cam[1], s.cam[2]), Vector3(s.look[0], s.look[1], s.look[2]))
		for i in 30 if first else 6:
			await get_tree().process_frame
		if first:
			get_window().size = Vector2i(job.size[0], job.size[1])
		first = false
		for i in int(s.get("frames", 6)):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
		print("SHOT %s draws %d tris %d  %d ms" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec()])
	get_tree().quit()


func _process(_delta: float) -> void:
	dn.hour = dn.get_meta("h", 12.5)


func _mat(folder: String, tile: float, c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s/albedo.jpg" % folder)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s/normal.jpg" % folder)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile
	m.albedo_color = c
	m.roughness = 0.95
	return m


func _ground(mid: Vector3) -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	g.mesh = pm
	g.material_override = _mat("grass_dry", 3.0, Color(0.62, 0.60, 0.46))
	g.position = mid - Vector3.UP * 0.02
	add_child(g)


func _streets(src: Dictionary, proj: MapProjection, mid: Vector3) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ln := SurfaceTool.new(); ln.begin(Mesh.PRIMITIVE_TRIANGLES)
	for el: Dictionary in src.elements:
		var kind := str(el.get("tags", {}).get("highway", ""))
		if not HALF.has(kind):
			continue
		var g: Array = el.get("geometry", [])
		for i in g.size() - 1:
			var a := proj.to_local(float(g[i].lat), float(g[i].lon))
			var b := proj.to_local(float(g[i + 1].lat), float(g[i + 1].lon))
			if minf(a.distance_to(Vector2(mid.x, mid.z)), b.distance_to(Vector2(mid.x, mid.z))) > 600.0:
				continue
			_strip(st, a, b, float(HALF[kind]), 0.02 if kind != "service" else 0.012)
			if kind != "service":
				var L := a.distance_to(b)
				var d := (b - a) / L
				for k in int(L / 9.0):
					_strip(ln, a + d * (k * 9.0), a + d * (k * 9.0 + 3.0), 0.07, 0.026)
	st.generate_normals()
	ln.generate_normals()
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _mat("road_cracked", 4.0, Color(2.0, 1.95, 1.9)); add_child(m)
	var l := MeshInstance3D.new(); l.mesh = ln.commit()
	var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.62, 0.56, 0.36); l.material_override = lm; add_child(l)


func _strip(st: SurfaceTool, a: Vector2, b: Vector2, h: float, y: float) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * h
	var e := d * minf(h, 2.0) if h > 1.0 else Vector2.ZERO
	var p := [a - e - n, b + e - n, b + e + n, a - e + n]
	for j: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(Vector3(p[j].x, y, p[j].y))
