# WeatherLook - D-224 W: pictures of every weather over real, saved map cells under the game's own sky, sun, exposure, season and weather nodes, without the rest
# of the game. Job (--job=<json>): {"cells": [res paths], "landmarks": [ids of data/map/landmarks.json], "size": [w, h], "out": dir, "tier"?, "shots": [{"name",
# "state" (weather.json), "cam": [x, z], "look": [x, z], "eye", "look_h", "fov", "hour", "frames" (small ones at 20 fps, to fill the air), "lie"? (snow / ash on the
# ground 0..1), "puddles"?, "tornado"? [x, z] (where the funnel stands), "flash"?, "who"? [[model id, x, z]]}]}. cam / look are map metres, heights from the ground there.
# Prints draw calls, triangles and particles per shot. Run it like tests/studio.tscn (Vulkan, Forward+). Depends on: Atmosphere, DayNight, SeasonDirector, WeatherDirector.
extends Node3D

var dn: DayNight
var w: WeatherDirector
var season: SeasonDirector
var cam: Camera3D
var hour := 10.5
var people: Array[CharacterAnimator] = []


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	we.environment.fog_enabled = true
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	season = SeasonDirector.new(); season.name = "Season"; add_child(season)
	w = WeatherDirector.new(); w.name = "Weather"; add_child(w)
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	Graphics.choice = str(job.get("tier", "high")); Graphics._apply()
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = float(job.get("far", 1000.0))
	ResourceLoader.set_abort_on_missing_resources(false)
	DirAccess.make_dir_recursive_absolute(str(job.out))
	get_window().size = Vector2i(96, 54)
	for path: String in job.cells:
		var cell := (load(path) as PackedScene).instantiate()
		cell.add_to_group("snow_cells")  # (there is no streamer here)
		add_child(cell)
		await get_tree().process_frame
	if job.has("flat"):  # a bare plain with a few sheds, for the sky and the funnel: quick to draw
		for q: Array in [[0, -0.5, 0, 8000, 1, 8000], [60, 2, -40, 10, 4, 8], [-70, 3, -160, 18, 6, 10], [30, 2, -260, 12, 4, 12], [110, 5, -420, 40, 10, 16]]:
			var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(q[3], q[4], q[5]); cs.shape = bs; b.add_child(cs)
			var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = bs.size; mi.mesh = bm; var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.27, 0.25, 0.14) if q[4] == 1 else Color(0.4, 0.33, 0.27); mi.material_override = m; b.add_child(mi); add_child(b); b.position = Vector3(q[0], q[1], q[2])
		if ResourceLoader.exists("res://world/generated/new/materials/pitched_roof.tres"):  # the houses' roof, for snow
			for x: float in [-9.0, 9.0]:
				var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_color(Color(0.42, 0.36, 0.32, 0.12))
				for k: float in [-1.0, 1.0]:
					var q := [Vector3(-6, 5.4, 0), Vector3(6, 5.4, 0), Vector3(6, 2.8, 5 * k), Vector3(-6, 2.8, 5 * k)]
					var uv := [Vector2(0, 0), Vector2(12, 0), Vector2(12, 5.6), Vector2(0, 5.6)]
					for i: int in ([0, 1, 2, 0, 2, 3] if k > 0 else [0, 2, 1, 0, 3, 2]):
						st.set_uv(uv[i]); st.set_normal(Vector3(0, 5, 2.6 * k).normalized()); st.add_vertex(q[i])
				st.generate_tangents()
				var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = load("res://world/generated/new/materials/pitched_roof.tres")
				add_child(mi); mi.position = Vector3(x, 0, -17)
	_old_trees()
	_landmarks(job.get("landmarks", []))
	for i in 4:
		await get_tree().physics_frame
	for s: Dictionary in job.shots:
		await _shot(s, job)
	get_tree().quit()


# Older saved cells name tree shaders that are gone: those trees are drawn in their vertex colours, like the ones in the distance.
func _old_trees() -> void:
	var vc := load("res://shaders/season_vc.gdshader")
	var roof: Material = load("res://world/generated/new/materials/pitched_roof.tres") if ResourceLoader.exists("res://world/generated/new/materials/pitched_roof.tres") else null
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = (n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh else (n as MeshInstance3D).mesh if n is MeshInstance3D else null
		if m == null:
			continue
		for i in m.get_surface_count():
			var was := m.surface_get_material(i)
			if was is BaseMaterial3D and was.resource_path.ends_with("pitched_roof.tres") and roof:
				m.surface_set_material(i, roof)
			var mat := m.surface_get_material(i) as ShaderMaterial
			if mat and mat.shader == null:
				mat.shader = vc


func _landmarks(ids: Array) -> void:
	var c := DataLoader.load_json("res://data/map/import_config.json")
	var pr := MapProjection.new(float(c.center_lat), float(c.center_lon))
	var defs := DataLoader.load_json("res://data/map/landmarks.json")
	var idx := DataLoader.load_json("res://world/generated/cells/index.json")
	for id: String in ids:
		var d: Dictionary = defs[id]
		var n := (load(str(d.scene)) as PackedScene).instantiate() as Node3D
		add_child(n)
		n.position = pr.to_world(float(d.lat), float(d.lon), float(idx.landmarks[id]))
		n.rotation_degrees.y = float(d.get("rotation_deg", 0.0))


func _shot(s: Dictionary, job: Dictionary) -> void:
	hour = float(s.get("hour", 10.5))
	cam.fov = float(s.get("fov", 70.0))
	cam.look_at_from_position(_at(s.cam, float(s.get("eye", 1.7))), _at(s.look, float(s.get("look_h", 2.0))))
	for p in people:
		p.queue_free()
	people.clear()
	for who: Array in s.get("who", []):
		var body := CharacterAnimator.new()
		add_child(body)
		body.set_model(str(who[0]))
		body.global_position = _at([who[1], who[2]], 0.0)
		body.look_at(Vector3(cam.global_position.x, body.global_position.y, cam.global_position.z))
		people.append(body)
	var state := str(s.get("state", "clear"))
	w.request_mode(state)
	w.levels = WeatherRules.levels(state, w._t)
	w.dust = WeatherRules.dust_level(state, w._t)
	w.air = WeatherRules.air_levels(state, w._t)
	w._look = w.air.duplicate()
	if w.air[1] > 0.5:  # the dead glow in it (WeatherDead does this in the game)
		var glow := ShaderMaterial.new()
		glow.shader = load("res://shaders/char_weather.gdshader")
		for p in people:
			for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
				m.material_overlay = glow
				m.set_instance_shader_parameter("glow", 1.0)
				m.set_instance_shader_parameter("body_h", 1.8)
	w.acid_ground = 1.0 if w.air[0] > 0.0 else float(s.get("acid", 0.0))
	w.fallen_snow = float(s.get("lie", 1.0)) * float(w._t.cover_ground.snow_max) * w.air[4]
	w.fallen_ash = float(s.get("lie", 1.0)) * float(w._t.cover_ground.ash_max) * w.air[3]
	w._strike_in = 1.0e9
	if s.has("tornado"):
		var tt: Dictionary = HazardRules.tuning().tornado
		w.tornado.begin(PackedFloat32Array([float(s.tornado[0]) - 60.0 * float(tt.speed_mps), float(s.tornado[1]), 0.0, 0.0]), 60.0)
		var off := TornadoRules.at(w.tornado.plan, 60.0 + float(s.get("frames", 30)) / 20.0, tt) - Vector2(s.tornado[0], s.tornado[1])
		w.tornado.plan[0] -= off.x
		w.tornado.plan[1] -= off.y
	elif w.tornado.is_going():
		w.tornado.elapsed = 1.0e6
	w.wet = Vector2(1.0, 0.85) if w.levels.x > 0.05 else Vector2.ZERO
	if s.has("puddles"):
		w.wet = Vector2(1.0, float(s.puddles))
	get_window().size = Vector2i(96, 54)
	for i in int(s.get("frames", 30)):
		await get_tree().process_frame
	get_window().size = Vector2i(job.size[0], job.size[1])
	for i in 3:
		await get_tree().process_frame
	if s.has("flash"):
		w._flash = float(s.flash)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
	print("SHOT %s draws %d tris %d  %d ms" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec()])


# Map metres + a height over the lowest solid thing there (so a roof or tree above does not count).
func _at(p: Array, h: float) -> Vector3:
	if p.size() == 3:
		return Vector3(p[0], p[1], p[2])
	var y := 0.0
	var from := 60.0
	for i in 12:
		var q := PhysicsRayQueryParameters3D.create(Vector3(p[0], from, p[1]), Vector3(p[0], -60.0, p[1]))
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		y = hit.position.y
		from = y - 0.4
	return Vector3(p[0], y + h, p[1])


func _process(_delta: float) -> void:
	dn.hour = hour
