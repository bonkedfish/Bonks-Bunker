# CrowdLook - D-216 strips of background people for judging: job json (--job=): {"size", "out", "shots": [{"name", "who": [[model,
# activity, {seat_h, table_h, ...}], ...], "gap", "cam", "look", "fov", "times": [s, ...], "react": [[at_s, kind, seconds]], "beat": s}]}.
# One picture per time. Stools / tables are plain boxes. Depends on: CrowdPerson, DayNight, Atmosphere.
extends Node3D

var people: Array[CrowdPerson] = []
var beat := -1.0
var clock := 0.0
var spent := 0
var frames := 0


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.1, 0.08, 0.08)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.7, 0.68)
	we.environment.ambient_light_energy = 0.7
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	_box(Vector3(20, 0.1, 20), Vector3(0, -0.05, 0), Color(0.3, 0.12, 0.12))
	var cam := Camera3D.new()
	add_child(cam)
	var job: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	var sz: Array = job.size
	get_window().size = Vector2i(sz[0], sz[1])
	DirAccess.make_dir_recursive_absolute(str(job.out))
	for s: Dictionary in job.shots:
		for p in people:
			p.queue_free()
		people.clear()
		for n in get_tree().get_nodes_in_group("furniture"):
			n.queue_free()
		var who: Array = s.who
		for i in who.size():
			var p := CrowdPerson.new()
			add_child(p)
			p.position = Vector3((i - (who.size() - 1) * 0.5) * float(s.get("gap", 1.0)), 0, 0)
			p.rotation.y = PI + deg_to_rad(float(s.get("yaw", 0.0)))
			var o: Dictionary = who[i][2] if who[i].size() > 2 else {}
			for k: String in o:
				if k != "yaw" and k != "bare":
					p.set(k, o[k])
			p.rotation.y += deg_to_rad(float(o.get("yaw", 0.0)))
			p.gaze = p.global_transform * Vector3(0, 1.1, -1.4)
			p.point = p.global_transform * Vector3(0.1, p.table_h, -0.75)
			p.from = p.global_transform * Vector3(0.3, p.table_h, -0.35)
			p.setup(str(who[i][0]), str(who[i][1]), int(s.get("seed", 7)) + i * 31)
			people.append(p)
			if str(who[i][1]).begins_with("sit"):
				_box(Vector3(0.36, p.seat_h, 0.36), p.global_transform * Vector3(0, p.seat_h * 0.5, 0.04), Color(0.1, 0.1, 0.12), true)
				if p.foot_h > 0.0:
					_box(Vector3(0.36, 0.03, 0.03), p.global_transform * Vector3(0, p.foot_h - 0.015, -0.32), Color(0.8, 0.7, 0.4), true)
			if str(who[i][1]) in ["sit_play", "sit_bar", "sit_slot", "deal", "lean", "dj", "tend", "count"] or o.has("table_h"):
				if not o.has("bare"):
					var t := _box(Vector3(0.9, 0.04, 0.5), p.global_transform * Vector3(0, p.table_h - 0.02, -p.table_ahead - 0.25), Color(0.1, 0.35, 0.2), true)
					t.rotation.y = p.rotation.y
		beat = float(s.get("beat", -1.0))
		clock = 0.0
		var c: Array = s.cam
		var l: Array = s.look
		cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(l[0], l[1], l[2]))
		cam.fov = float(s.get("fov", 40))
		var guard := 0
		while guard < 600 and people.any(func(p: CrowdPerson) -> bool: return not p.ready_now):
			await get_tree().process_frame
			guard += 1
		clock = 0.0
		var reacts: Array = s.get("react", [])
		var ri := 0
		var n := 0
		for t: float in s.get("times", [1.0]):
			while clock < t:
				while ri < reacts.size() and clock >= float(reacts[ri][0]):
					for p in people:
						p.react(str(reacts[ri][1]), float(reacts[ri][2]))
					ri += 1
				_step(1.0 / 30.0)
			for f in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(str(job.out).path_join("%s_%d.png" % [s.name, n]))
			n += 1
		print("SHOT ", s.name, " us/person-tick ", spent / maxi(frames, 1))
	get_tree().quit()


func _step(dt: float) -> void:
	clock += dt
	var t0 := Time.get_ticks_usec()
	for p in people:
		p.tick(dt, 3.0, beat - fmod(clock, beat) if beat > 0.0 else -1.0)
	spent += Time.get_ticks_usec() - t0
	frames += people.size()


func _box(size: Vector3, at: Vector3, col: Color, furn := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.material_override = mat
	m.position = at
	add_child(m)
	if furn:
		m.add_to_group("furniture")
	return m
