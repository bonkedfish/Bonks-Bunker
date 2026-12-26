# ClubPlaceLook - D-216 a landmark seen from inside without the whole map: the game's sky and exposure, one landmark scene, a fake local
# player (a Node3D in group local_player that stands at the camera), a list of cameras. Job file (user arg --job=<path>, json):
# {"scene": "res://world/landmarks/x.scn", "size": [w, h], "out": dir, "settle": s, "shots": [{"name", "cam": [x, y, z], "look": [x, y, z],
#  "fov", "hour" (the club's set second = hour / 24 * 2880), "wait": s, "calm": bool, "body": bool}], "strip": n frames 0.25 s apart per shot}
# D-217: "bare": true = the room without dancers and crowd; "wear": [0, 1] = each shot once per strength of the club's wear, with everything
# standing still in between (files <name>_w0, <name>_w1 ...).
# Prints draw calls and what the club has built. Depends on: Atmosphere, DayNight, Graphics; ClubFloor if there is one.
extends Node3D

var _me := Node3D.new()
var _cam := Camera3D.new()


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	var dn := DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	var sz: Array = job.get("size", [960, 540])
	get_window().size = Vector2i(sz[0], sz[1])
	var out := str(job.out)
	DirAccess.make_dir_recursive_absolute(out)
	process_mode = Node.PROCESS_MODE_ALWAYS  # goes on while a wear pair holds the rest still
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(120, 120); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.2, 0.2, 0.19); g.material_override = gm
	g.position.y = -0.02; add_child(g)
	_me.add_to_group("local_player"); add_child(_me); add_child(_cam); _cam.current = true
	if we.camera_attributes is CameraAttributesPractical:  # the eye adapts at once instead of over seconds
		(we.camera_attributes as CameraAttributesPractical).auto_exposure_speed = 60.0
	print("eye adapts: ", we.camera_attributes)
	var shots: Array = job.shots
	_look(shots[0])
	dn.hour = float(shots[0].get("hour", 21.0))
	var place := (load(str(job.scene)) as PackedScene).instantiate() as Node3D
	place.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(place)
	# the CPU renderer needs seconds a frame: until the first shot draw a stamp-sized picture, and only every 6th frame (textures
	# being loaded in the background still need a frame now and then, or the loader waits for good)
	get_window().size = Vector2i(64, 36)
	for i in int(float(job.get("settle", 6.0)) * 20.0):
		var cf := get_tree().get_first_node_in_group("club_floors")
		if cf and bool(job.get("bare", false)) and not cf._cfg.is_empty():
			cf._cfg.near.people_m = -1000.0
		RenderingServer.render_loop_enabled = i % 6 == 0
		await get_tree().process_frame
	get_window().size = Vector2i(sz[0], sz[1])
	RenderingServer.render_loop_enabled = false
	print("settled")
	var first := true
	for s: Dictionary in shots:
		_look(s)
		dn.hour = float(s.get("hour", 21.0))
		FlashSetting.set_reduced(bool(s.get("calm", false)), false)
		await get_tree().create_timer(float(s.get("wait", 1.0))).timeout
		RenderingServer.render_loop_enabled = true
		var t0 := Time.get_ticks_msec()
		for i in (3 if job.has("wear") else 10 if first else 3):
			await RenderingServer.frame_post_draw
		first = false
		if job.has("wear"):
			get_tree().paused = true
			for w: float in job.wear:
				ClubWear.show_strength(place, w)
				get_window().size = Vector2i(192, 108)  # the eye settles on a small picture
				for i in 14:
					await RenderingServer.frame_post_draw
				get_window().size = Vector2i(sz[0], sz[1])
				await RenderingServer.frame_post_draw
				var f0 := Time.get_ticks_msec()
				for i in 4:
					await RenderingServer.frame_post_draw
				print("%.0f ms a frame" % ((Time.get_ticks_msec() - f0) / 4.0))
				get_viewport().get_texture().get_image().save_png("%s/%s_w%d.png" % [out, s.name, roundi(w * 10.0)])
				print("wear %.1f draws %d" % [w, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			get_tree().paused = false
		for i in (0 if job.has("wear") else int(job.get("strip", 1))):
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var n := str(s.name) + ("" if int(job.get("strip", 1)) == 1 else "_%d" % i)
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
			if int(job.get("strip", 1)) > 1:
				await get_tree().create_timer(float(job.get("strip_s", 0.25))).timeout
		RenderingServer.render_loop_enabled = false
		print("%d ms" % (Time.get_ticks_msec() - t0))
		var club := get_tree().get_first_node_in_group("club_floors")
		print("SHOT %s draws %d prims %d %s" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "" if club == null or club.crowd == null else
			"people %d dancers %d track %s %s beat %.1f" % [club.crowd.built(), club.dance_count(), club.music.clock.id, club.music.clock.section, club.music.clock.beat]])
	get_tree().quit()


func _look(s: Dictionary) -> void:
	var c: Array = s.cam; var l: Array = s.look
	_cam.fov = float(s.get("fov", 75.0))
	_cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(l[0], l[1], l[2]))
	_me.position = Vector3(c[0], float(c[1]) - 1.6, c[2])
