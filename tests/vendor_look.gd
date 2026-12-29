# VendorLook - D-222 pictures of the vendors' stands under the game's own sky, sun and exposure, with their people. Job (--job=<json>):
# {"size": [w, h], "out": dir, "people": bool, "shots": [{"name", "stand": kind, "npc": id, "at": [x, y, z] (npc), "cam": [x, y, z], "look": [x, y, z], "fov", "hour"}]}
# Prints draw calls and triangles per shot. Run like tests/studio.tscn (a real renderer is needed). Depends on: StandLooks, Atmosphere, DayNight, CharacterAnimator.
extends Node3D


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var at := Node.new()
	at.name = "Atmosphere"
	at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	var dn := DayNight.new()
	dn.name = "DayNight"
	add_child(dn)
	Graphics.choice = "high"
	Graphics._apply()
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://assets/textures/dirt/albedo.jpg") if ResourceLoader.exists("res://assets/textures/dirt/albedo.jpg") else null
	gm.albedo_color = Color(0.8, 0.78, 0.7) if gm.albedo_texture else Color(0.36, 0.33, 0.24)
	gm.uv1_scale = Vector3(60, 60, 1)
	g.material_override = gm
	add_child(g)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.near = 0.05
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	get_window().size = Vector2i(job.size[0], job.size[1])
	DirAccess.make_dir_recursive_absolute(str(job.out))
	var stand: StandLooks
	var body: CharacterAnimator
	var kind := ""
	for s: Dictionary in job.shots:
		dn.hour = float(s.get("hour", 15.0))
		if str(s.stand) != kind:
			kind = str(s.stand)
			if stand:
				stand.queue_free()
			stand = StandLooks.new(kind)
			add_child(stand)
			stand.draw_now()
			if body:
				body.queue_free()
				body = null
			if s.has("npc"):
				body = CharacterAnimator.new()
				add_child(body)
				var p: Array = s.get("at", [0, 0, -0.1])
				body.position = Vector3(p[0], p[1], p[2])
				if not body.set_model(str(s.npc), false):
					print("no body ", s.npc)
				body.set_weapon_slot(-1)
		cam.fov = float(s.get("fov", 60.0))
		cam.position = Vector3(s.cam[0], s.cam[1], s.cam[2])
		cam.look_at(Vector3(s.look[0], s.look[1], s.look[2]))
		stand._wait = 0.0
		for i in int(s.get("frames", 14)):
			if body:
				body.update(0.05, false, false, 100.0)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [job.out, s.name])
		print("SHOT %s draws %d tris %d" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
