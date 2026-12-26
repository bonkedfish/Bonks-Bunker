# CasinoTableLook - D-216 one casino table at a time with its people on a plain floor (studio renderer), a stand-in player who can sit
# down and play. Job json (--job=): {"size", "out", "shots": [{"name", "table": scene id, "player": seat or -1, "at": [x,y,z],
# "look": [x,y,z] (default: the seat's own camera when seated), "fov", "do": [[at_s, method, args...]], "times": [s ...]}]}.
# Depends on: scenes/casino/*.tscn, CasinoTable.
extends Node3D


class FakeInv:
	extends Node
	var n := {"casino_chip": 180, "bottle_cap": 100}

	func count(id: String) -> int:
		return int(n.get(id, 0))

	func host_add(id: String, k: int) -> void:
		n[id] = count(id) + k

	func host_remove(id: String, k: int) -> int:
		n[id] = count(id) - k
		return k


class FakeHealth:
	extends Node
	func is_dead() -> bool:
		return false


class FakePlayer:
	extends Node3D
	var peer_id := 1
	var net_name := "You"
	var net_look := {}
	var yaw := 0.0
	var pitch := 0.0
	var inventory := FakeInv.new()
	var health := FakeHealth.new()
	var head := Node3D.new()
	var camera := Camera3D.new()
	var body := Node3D.new()

	func _ready() -> void:
		add_to_group("players")
		add_to_group("local_player")
		for c: Node in [inventory, health, head, body]:
			add_child(c)
		head.position.y = 1.65
		head.add_child(camera)
		camera.near = 0.05
		camera.fov = 75
		net_look = AppearanceRules.default_look()

	func _model_id() -> String:
		return AppearanceRules.model_of(net_look)


var me := FakePlayer.new()


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.03, 0.02, 0.02)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.68, 0.55)
	we.environment.ambient_light_energy = 0.35
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment.tonemap_exposure = 1.2
	add_child(we)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0, 3.6, 0)
	lamp.rotation.x = -PI * 0.5
	lamp.spot_angle = 62
	lamp.spot_range = 7
	lamp.light_energy = 7.0
	lamp.light_color = Color(1, 0.84, 0.62)
	lamp.shadow_enabled = true
	add_child(lamp)
	var fill := OmniLight3D.new()
	fill.position = Vector3(3, 2.6, 4)
	fill.omni_range = 9
	fill.light_energy = 1.2
	fill.light_color = Color(1, 0.7, 0.5)
	add_child(fill)
	var fl := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(16, 0.1, 16)
	fl.mesh = b
	fl.position.y = -0.05
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.3, 0.06, 0.07)
	fl.material_override = fm
	add_child(fl)
	add_child(me)
	var cam := Camera3D.new()
	add_child(cam)
	var job: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	get_window().size = Vector2i(job.size[0], job.size[1])
	DirAccess.make_dir_recursive_absolute(str(job.out))
	for s: Dictionary in job.shots:
		get_viewport().disable_3d = true  # only the wanted moments are drawn
		var t: Node3D = (load("res://scenes/casino/%s.tscn" % s.table) as PackedScene).instantiate()
		t.name = str(s.get("node", "Table_0"))
		add_child(t)
		var seat := int(s.get("player", -1))
		me.global_position = t._seat_points()[maxi(seat, 0)]
		me.pitch = 0.0
		await get_tree().process_frame
		if seat >= 0:
			t.request_use(seat)
		var guard := 0
		while guard < 900 and t.crowd.people.any(func(p: CrowdPerson) -> bool: return p == null or not p.ready_now) and not (guard > 200 and seat >= 0):
			await get_tree().process_frame
			guard += 1
		var clock := 0.0
		var todo: Array = s.get("do", [])
		var k := 0
		var n := 0
		for at: float in s.get("times", [1.0]):
			while clock < at:
				while k < todo.size() and clock >= float(todo[k][0]):
					t.callv(str(todo[k][1]), (todo[k] as Array).slice(2))
					k += 1
				await get_tree().process_frame
				clock += 0.05
			if s.has("at"):
				cam.look_at_from_position(Vector3(s.at[0], s.at[1], s.at[2]), Vector3(s.look[0], s.look[1], s.look[2]))
				cam.fov = float(s.get("fov", 50))
				cam.make_current()
			else:
				me.camera.make_current()
			await get_tree().process_frame
			get_viewport().disable_3d = false
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(str(job.out).path_join("%s_%d.png" % [s.name, n]))
			get_viewport().disable_3d = true
			n += 1
		print("SHOT ", s.name, " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_viewport().disable_3d = false
		t.queue_free()
		for i in 3:
			await get_tree().process_frame
	get_tree().quit()
