# MhBodyTest — D-131 MakeHuman player bodies through CharacterAnimator: build time of the first body (clip retarget
# + normal rebuild) and of a second look on the same file (cached), then four looks idling, walking, running and
# holding a pistol / rifle (GunPose + ArmIK on the UE-named rig), with triangle counts and perf.
# Screenshots tests/_look/mh_*.png, log tests/_look/mh_body.txt. Depends on: CharacterAnimator, AppearanceRules.
extends Node3D

const OUT := "res://tests/_look"

var _log := PackedStringArray()
var _rigs: Array[CharacterAnimator] = []
var _speed := 0.0
var _armed := false
var _cam: Camera3D
var _upd_usec := 0
var _upd_frames := 0


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.3, 0.32, 0.35)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, 8)
	floor_mesh.mesh = pm
	add_child(floor_mesh)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var bcam := Camera3D.new()
	add_child(bcam)
	bcam.position = Vector3(0, 1.2, 5.2)
	bcam.current = true
	await _perf("baseline, no bodies")
	bcam.queue_free()
	var looks := [
		{"body": "male_avg", "outfit": "casual", "skin": 0, "height": 5, "hair": "short", "hair_color": 1},
		{"body": "female_avg", "outfit": "shorts", "skin": 2, "height": 3, "hair": "ponytail", "hair_color": 4},
		{"body": "male_heavy", "outfit": "work", "skin": 3, "height": 6, "hair": "afro", "hair_color": 0},
		{"body": "female_heavy", "outfit": "casual", "skin": 1, "height": 2, "hair": "bob", "hair_color": 5}]
	for i in looks.size():
		var t0 := Time.get_ticks_msec()
		var a := CharacterAnimator.new()
		add_child(a)
		a.set_model(AppearanceRules.model_of(looks[i]), false, AppearanceRules.dress(looks[i]))
		a.position = Vector3(-2.4 + 1.6 * i, 0, 0)
		_rigs.append(a)
		var tris := 0
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			for si in mi.mesh.get_surface_count():
				tris += mi.mesh.surface_get_array_index_len(si) / 3
		var top := 0.0
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (mi.global_transform * mi.get_aabb()).end.y)
		_log.append("%s/%s: built in %d ms, %d triangles, clips %s, top of head %.2f m (asked %.2f)" % [looks[i].body,
			looks[i].outfit, Time.get_ticks_msec() - t0, tris, a._player.get_animation_list() if a._player else "none", top,
			AppearanceRules.dress(looks[i]).height_m])
	var t1 := Time.get_ticks_msec()
	var again := CharacterAnimator.new()
	add_child(again)
	again.set_model(AppearanceRules.model_of(looks[0]), false, AppearanceRules.dress(looks[0]))
	_log.append("same file again (cached): %d ms" % (Time.get_ticks_msec() - t1))
	again.queue_free()
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.2, 5.2)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true
	_cam = cam
	await _wait(1.0)
	await _shot("mh_idle")
	await _perf("4 bodies idle")
	_speed = 1.4
	await _wait(1.3)
	await _shot("mh_walk")
	_speed = 5.5
	await _wait(1.3)
	await _shot("mh_run")
	await _perf("4 bodies running")
	_speed = 0.0
	await _wait(0.6)
	_rigs[0].set_weapon("Pistol", "pistol_9mm")
	_rigs[1].set_weapon("Rifle", "rifle_ar")
	_rigs[2].set_weapon("Shotgun", "shotgun_pump")
	_rigs[3].set_weapon("Pistol", "pistol_9mm")
	_armed = true
	await _wait(1.5)
	await _shot("mh_armed")
	for r in _rigs:
		_log.append("grip error r %.3f l %.3f" % [r.grip_error_r, r.grip_error_l])
	cam.position = _rigs[0].global_position + Vector3(0.9, 1.5, -1.1)
	cam.look_at(_rigs[0].global_position + Vector3(0, 1.3, 0))
	await _wait(0.3)
	await _shot("mh_armed_close")
	cam.position = _rigs[0].global_position + Vector3(0, 1.5, 30.0)
	cam.look_at(_rigs[0].global_position + Vector3(0, 1.0, 0))
	await _perf("bodies 30 m away (LODs)")
	await _perf("armed")
	var f := FileAccess.open(OUT + "/mh_body.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	for r in _rigs:
		r.position.z -= _speed * delta  # the animator reads speed from position change (bodies face -Z)
		r.update(delta, false, false, 100.0, _armed, false)
	_upd_usec += Time.get_ticks_usec() - t0
	_upd_frames += 1
	if _cam:
		_cam.position.z -= _speed * delta


func _perf(what: String) -> void:
	var sum := 0.0
	var worst := 0.0
	_upd_usec = 0
	_upd_frames = 0
	for k in 60:
		await get_tree().process_frame
		var ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		sum += ms
		worst = maxf(worst, ms)
	_log.append("  update() of the 4 bodies: %.2f ms per frame" % (_upd_usec / 1000.0 / maxi(_upd_frames, 1)))
	var vp := get_viewport().get_viewport_rid()
	_log.append("  fps %d, render cpu %.1f ms, gpu %.1f ms" % [int(Performance.get_monitor(Performance.TIME_FPS)),
		RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp)])
	_log.append("perf %s (60 frames): avg %.1f ms, worst %.1f ms, %d draw calls, %d primitives, %d MB video memory" % [what,
		sum / 60.0, worst,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "/%s.png" % n)
