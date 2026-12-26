# HunterLook - pictures of the gym and of every phase of Hunter's fight (D-218) on the CPU renderer: tests/gym_box.gd's gym (or the whole
# school) under the game's own sky, a posed Hunter, DetentionFight held still in the state a shot asks for. Job (--job=<json>): {"size",
# "out", "warm", "scene"?, "shots": [{"name", "cam", "look", "fov"?, "hour"?, "frames"?, "stage", "power", "board", "beam", "boss": [x, y, z, yaw deg],
# "fire": [seed, wave, age], "covers": [[index, hits]...], "aim": [x, y, z] (laser), "tell": [kind, ax, az, bx, bz, share]}]}. Run: outF/look.sh pattern.
# Depends on: DetentionFight, Atmosphere, DayNight, scenes/zombie.tscn.
extends Node3D

var cam: Camera3D
var dn: DayNight
var f: DetentionFight
var boss: Node3D


func _ready() -> void:
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	if job.is_empty():  # started without arguments
		job = JSON.parse_string(FileAccess.get_file_as_string("res://tests/_look/hunter_job.json"))
	DirAccess.make_dir_recursive_absolute(str(job.out))
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var at := Node.new()
	at.name = "Atmosphere"
	at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new()
	dn.name = "DayNight"
	add_child(dn)
	Graphics.choice = str(job.get("tier", "high"))
	Graphics._apply()
	get_window().size = Vector2i(96, 54)
	cam = Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	var lms := Node3D.new()
	lms.name = "Landmarks"
	add_child(lms)
	var school := (load(str(job.get("scene", "res://tests/_look/gym_only.scn"))) as PackedScene).instantiate() as Node3D
	school.name = "kearney_high"
	school.set_script(null)
	lms.add_child(school)
	var kids := school.get_children().filter(func(n: Node) -> bool: return n is Node3D and (n as Node3D).visible)
	for n: Node3D in kids:
		n.visible = false
	var lairs := Node3D.new()
	lairs.name = "Lairs"
	add_child(lairs)
	(load("res://scripts/ai/zombie.gd") as GDScript).set("frozen", true)
	boss = (load("res://scenes/zombie.tscn") as PackedScene).instantiate()
	boss.name = "Lair0"
	boss.net_enemy = "hunter_conner"
	lairs.add_child(boss)
	boss.health.reset()
	boss.net_active = true
	if bool(job.get("interior", true)):
		school.add_child(InteriorLook.new())
	f = DetentionFight.new()
	f.name = "DetentionFight"
	add_child(f)
	f._find()
	f.set_physics_process(false)
	for n: Node3D in kids:
		n.visible = true
		await get_tree().process_frame
	print("shown at %d ms" % Time.get_ticks_msec())
	get_window().size = Vector2i(job.size[0], job.size[1])
	var first := true
	for s: Dictionary in job.shots:
		_pose(s)
		for i in int(job.get("warm", 6)) if first else int(s.get("frames", 5)):
			await get_tree().process_frame
		first = false
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
		print("SHOT %s draws %d tris %d  %d ms" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec()])
	get_tree().quit()


func _pose(s: Dictionary) -> void:
	dn.set_meta("h", float(s.get("hour", 14.0)))
	cam.fov = float(s.get("fov", 75.0))
	cam.look_at_from_position(Vector3(s.cam[0], s.cam[1], s.cam[2]), Vector3(s.look[0], s.look[1], s.look[2]))
	var b: Array = s.get("boss", [-74.0, 0.12, 81.0, 90.0])
	boss.global_position = Vector3(b[0], b[1], b[2])
	boss.net_position = boss.global_position
	boss.rotation.y = deg_to_rad(float(b[3]))
	var fire: Array = s.get("fire", [0, -1, 0.0])
	var cv := f._full_covers()
	for c: Array in s.get("covers", []):
		cv[int(c[0])] = int(c[1])
	f._state([int(s.get("stage", 0)), float(s.get("power", 1.0)), int(s.get("board", 0)), bool(s.get("beam", false)), cv, int(fire[0]), int(fire[1]), float(fire[2]), float(s.get("clock", 74.0)), float(s.get("stage_t", 1.8))])
	f._looks.lights._now = f.power
	f._looks._torch_on = 1.0 if f.beam else 0.0
	f._looks._settle = 0.0
	if s.has("aim"):
		f._fx("lock", Vector3(s.aim[0], s.aim[1], s.aim[2]), Vector3.ZERO, 0.5, 0)
		f._looks._laser_t = -9.0
	for e: Array in f._looks._tells:
		(e[0] as MeshInstance3D).visible = false
	if s.has("tell"):
		var t: Array = s.tell
		f._fx(str(t[0]), Vector3(t[1], 0.12, t[2]), Vector3(t[3], 0.12 if str(t[0]) != "swing" else 0.0, t[4]), 100.0, 0)
		for e: Array in f._looks._tells:
			e[2] = float(e[3]) * float(t[5])


func _process(_delta: float) -> void:
	if dn:
		dn.hour = dn.get_meta("h", 14.0)
