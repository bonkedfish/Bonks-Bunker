# CasinoRoomLook - D-216 the whole Golden Loper with its people under the game's own light, with the stand-in player of
# casino_table_look.gd, who may sit down. Time runs without drawing; only the wanted moments are rendered. Job json (--job=): {"scene",
# "size", "out", "shots": [{"name", "cam", "look", "fov", "run": s before the picture, "sit": [table node, seat], "stand": bool, "do": [method, args...]}]}.
# (the render loop itself must stay on: loader threads wait for it.) Prints draw calls, people alive and the script time they cost. Depends on: Atmosphere, DayNight, CasinoTable, CrowdStage.
extends Node3D

const Look := preload("res://tests/casino_table_look.gd")

var dn: DayNight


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
	add_child(sun)
	var at := Node.new()
	at.name = "Atmosphere"
	at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new()
	dn.name = "DayNight"
	add_child(dn)
	Graphics.choice = "high"
	Graphics._apply()
	var job: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	get_window().size = Vector2i(job.size[0], job.size[1])
	DirAccess.make_dir_recursive_absolute(str(job.out))
	get_viewport().disable_3d = true
	var me := Look.FakePlayer.new()
	add_child(me)
	var cam := Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	var lm := (load(str(job.scene)) as PackedScene).instantiate() as Node3D
	lm.name = "casino"
	add_child(lm)
	var seated: Node = null
	for s: Dictionary in job.shots:
		if bool(s.get("stand", false)) and seated:
			seated.request_use(seated.my_seat())
			seated = null
		if s.has("cam"):
			cam.look_at_from_position(Vector3(s.cam[0], s.cam[1], s.cam[2]), Vector3(s.look[0], s.look[1], s.look[2]))
			cam.fov = float(s.get("fov", 75.0))
			cam.make_current()
			if seated == null:
				me.global_position = Vector3(s.cam[0], 0.12, s.cam[2])
		if s.has("sit"):
			seated = lm.find_child(str(s.sit[0]), true, false)
			me.global_position = (seated as Node3D).to_global(seated._seat_points()[int(s.sit[1])])
			await get_tree().process_frame
			seated.request_use(int(s.sit[1]))
			me.camera.make_current()
		if s.has("do"):
			seated.callv(str(s.do[0]), (s.do as Array).slice(1))
		for i in int(float(s.get("run", 3.0)) * 20.0):
			await get_tree().process_frame
		get_viewport().disable_3d = false
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
		get_viewport().disable_3d = true
		var alive := get_tree().get_nodes_in_group("crowd").size()
		print("SHOT %s draws %d people %d process %.2f ms" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			alive, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	get_tree().quit()


func _process(_delta: float) -> void:
	dn.hour = 21.0
