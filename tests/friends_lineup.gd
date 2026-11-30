# FriendsLineup — D-128: the five friend NPC models (Mixamo characters, recoloured, at their heights) side by side
# through CharacterAnimator, idling; then Bonk and Hunter holding the pistol, and a close-up of Hunter's head (the
# glasses). Logs each model's real height, clip list and whether the fallback was used.
# Screenshots tests/_look/friends_*.png, log tests/_look/friends_lineup.txt.
# Depends on: CharacterAnimator.
extends Node3D

const IDS := ["mx_bonk", "mx_meekachu", "mx_hunter", "mx_evan", "mx_john_pork"]
const OUT := "res://tests/_look"

var _log := PackedStringArray()
var _rigs: Array[CharacterAnimator] = []
var _only := -1  # perf: update only this rig (-1 = all)
var _usec := PackedInt64Array([0, 0, 0, 0, 0])
var _frames := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.34, 0.36)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 20, 0)
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 6)
	floor_mesh.mesh = pm
	add_child(floor_mesh)
	for i in IDS.size():
		var a := CharacterAnimator.new()
		add_child(a)
		a.position = Vector3(-2.4 + 1.2 * i, 0, 0)
		a.rotation_degrees.y = 180.0  # face the camera (bodies face -Z)
		var ok := a.set_model(IDS[i])
		_rigs.append(a)
		var top := 0.0
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			top = maxf(top, b.end.y)
		var tris := 0
		var shapes := 0
		var verts := 0
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh:
				shapes += (mi.mesh as ArrayMesh).get_blend_shape_count()
				for si in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(si)
					verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					tris += ((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3) if arr[Mesh.ARRAY_INDEX] != null else 0
		_log.append("  %s: %d triangles, %d vertices, %d blend shapes" % [IDS[i], tris, verts, shapes])
		_log.append("%s: loaded %s as %s, height %.2f m, clips %s" % [IDS[i], ok, a._model_id, top,
			a._player.get_animation_list() if a._player else "none"])
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.1, 5.0)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true
	await _wait(1.0)
	await _shot("friends_front")
	for a in _rigs:
		a.rotation_degrees.y = 240.0
	await _wait(0.3)
	await _shot("friends_turned")
	_rigs[0].set_weapon("Pistol", "pistol_9mm")
	_rigs[2].set_weapon("Pistol", "pistol_9mm")
	for a in _rigs:
		a.rotation_degrees.y = 180.0
	await _wait(1.2)
	await _shot("friends_armed")
	_log.append("bonk grip error %.3f / %.3f, hunter %.3f / %.3f" % [_rigs[0].grip_error_r, _rigs[0].grip_error_l,
		_rigs[2].grip_error_r, _rigs[2].grip_error_l])
	_log.append("skeleton scale in model: " + ", ".join(_rigs.map(func(a: CharacterAnimator) -> String:
		return "%.3f" % (a._model.global_transform.affine_inverse() * a._skeleton.global_transform).basis.get_scale().x)))
	await _wait(1.0)
	var worst := 0.0
	var total := 0.0
	for k in 60:
		await get_tree().process_frame
		var ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		worst = maxf(worst, ms)
		total += ms
	_log.append("perf settled (5 bodies, 2 armed, 60 frames): avg %.1f ms, worst %.1f ms, %d draw calls, %d MB video memory" % [
		total / 60.0, worst,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	_usec = PackedInt64Array([0, 0, 0, 0, 0])
	_frames = 0
	for k in 60:
		await get_tree().process_frame
	for i in _rigs.size():
		_log.append("update() cost %s: %.2f ms per frame" % [IDS[i], _usec[i] / 1000.0 / _frames])
	for i in _rigs.size() + 1:
		_only = i if i < _rigs.size() else 99
		var sum := 0.0
		for k in 40:
			await get_tree().process_frame
			sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_log.append("perf updating only %s: avg %.1f ms" % [IDS[i] if i < _rigs.size() else "none", sum / 40.0])
	_only = -1
	var again := 0.0
	for k in 60:
		await get_tree().process_frame
		again += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_log.append("perf all five again: avg %.1f ms" % (again / 60.0))
	_rigs[0].set_weapon("", "")
	_rigs[2].set_weapon("", "")
	await _wait(1.0)
	again = 0.0
	for k in 60:
		await get_tree().process_frame
		again += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_log.append("perf all five, nobody armed: avg %.1f ms" % (again / 60.0))
	_rigs[0].set_weapon("Pistol", "pistol_9mm")
	await _wait(1.0)
	cam.position = _rigs[0].global_position + Vector3(1.6, 1.3, -1.2)
	cam.look_at(_rigs[0].global_position + Vector3(0, 1.1, 0))
	await _wait(0.2)
	await _shot("friends_bonk_armed")
	_rigs[2].set_weapon("", "")
	await _wait(0.8)
	cam.position = _rigs[2].global_position + Vector3(0.0, 1.7, 0.7)
	cam.look_at(_rigs[2].global_position + Vector3(0, 1.66, 0))
	await _wait(0.2)
	await _shot("friends_hunter_face")
	_rigs[0].set_weapon("", "")
	_rigs[0].set_weapon_slot(0)  # how Bonk (bonk.gd) and the Hunter boss (zombie.gd) actually carry a gun
	await _wait(0.5)
	cam.position = _rigs[0].global_position + Vector3(0.9, 1.3, 0.9)
	cam.look_at(_rigs[0].global_position + Vector3(0, 1.0, 0))
	await _wait(0.2)
	await _shot("friends_bonk_slot")
	_log.append("perf: %.1f ms frame, %d draw calls, %d MB video memory" % [
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	var f := FileAccess.open(OUT + "/friends_lineup.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _process(delta: float) -> void:
	for i in _rigs.size():
		if _only < 0 or _only == i:
			var t0 := Time.get_ticks_usec()
			_rigs[i].update(delta, false, false, 100.0, _rigs[i]._gun_id.begins_with("pistol"), false)
			_usec[i] += Time.get_ticks_usec() - t0
	_frames += 1


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "/%s.png" % n)
