# HitchTest — hunts frame spikes (D-047 follow-up): hosts a throwaway world, runs the local player at sprint speed
# along a route (house -> gardens -> tower), puts it on the tower deck and turns it 360 deg in steps, then runs on
# past the lake; logs every frame over 25 ms with where it happened, plus WorldStreamer.slow_events (cell adds /
# blocking loads over slow_ms); D-214 for frames over 40 ms also what was new in the world. Results to tests/_look/hitch_result.txt. Depends on: scenes/main.tscn, SaveStore.
extends Node

const ROUTE := [Vector2(0, 0), Vector2(-250, -120), Vector2(-375, -190), Vector2(-327, 30)]
const ROUTE2 := [Vector2(-327, 30), Vector2(-120, 150), Vector2(-150, 450), Vector2(-383, 257)]
const SPEED := 10.0  # faster than sprint: worst case for streaming

var _log := PackedStringArray()
var _player: Node3D
var _stage := ""
var _t0 := 0


func _ready() -> void:
	if "--noprobes" in OS.get_cmdline_user_args():  # is it the rooms' light probes?
		for t: String in Graphics._tiers:
			Graphics._tiers[t]["interior_probes"] = false
	if "--warm" in OS.get_cmdline_user_args():  # as the exported game starts
		var warm := ShaderWarm.new()
		add_child(warm)
		await warm.tree_exited
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.world_picker.choose_new("zz hitch")
	main._on_host_pressed()
	await get_tree().create_timer(5.0).timeout
	for n: Node in get_tree().get_nodes_in_group("players"):
		if "water" in n:
			_player = n
	var w: Node = main.get_node("World")
	w.slow_events.clear()
	_t0 = Time.get_ticks_msec()
	get_tree().node_added.connect(_note)
	_stage = "run to tower"
	await _run(ROUTE)
	var tower: Node3D = get_tree().root.find_child("yanney_tower", true, false)
	_stage = "tower deck spin"
	_player.global_position = tower.global_position + Vector3(2.5, 21.2, -2.0)
	_player.velocity = Vector3.ZERO
	await get_tree().create_timer(2.0).timeout
	for i in 12:
		_player.yaw = TAU * i / 12.0
		await get_tree().create_timer(0.7).timeout
	_stage = "run past lake"
	await _run(ROUTE2)
	_say("--- streamer slow events ---")
	for e in w.slow_events:
		_say(e)
	var f := FileAccess.open("res://tests/_look/hitch_result%s.txt" % "".join(OS.get_cmdline_user_args()).replace("--", "_"), FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	SaveStore.delete(main.saves.world_slug)
	await get_tree().create_timer(20.0).timeout
	get_tree().quit()


# What is new in the tree this frame and the one before (over 40 ms), and what kind of zombie woke.
var _new := {}
var _old := {}
var _awake := {}


# D-216 [body being prepared, how many wait, pipelines compiled so far, video memory MB, ms the last frame's draw list took]
var _was := ["", 0, 0, 0.0, 0.0]


func _state() -> Array:
	var a: Variant = CharacterAnimator._warm_nodes[1] if CharacterAnimator._warm_nodes.size() > 1 else null
	var built := 0
	for m in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
			Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		built += int(Performance.get_monitor(m))
	return [str(a.get("_model_id")) if is_instance_valid(a) else ("files" if CharacterAnimator.warming() else "nothing"),
		CharacterAnimator._warm_queue.size(), built, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_frame_setup_time_cpu()]


func _note(n: Node) -> void:
	var sc: Script = n.get_script()
	var by := n.get_parent()
	var k := "%s in %s" % [sc.resource_path.get_file() if sc else n.get_class(), str(by.name) if by else ""]
	if sc or n is Skeleton3D or n is PhysicsBody3D:
		_new[k] = int(_new.get(k, 0)) + 1
	else:  # everything else by its kind and whose child it is
		k = "%s in %s" % [n.get_class(), str(by.name).rstrip("0123456789@") if by else ""]
		_new[k] = int(_new.get(k, 0)) + 1


func _process(delta: float) -> void:
	var zd := get_tree().get_first_node_in_group("zombie_director")
	if zd:
		for z: Node in zd.get("_pool"):
			if z.net_active != bool(_awake.get(z, false)):
				_awake[z] = z.net_active
				_new["%s %s %s" % ["woke" if z.net_active else "slept", z.net_enemy, z.body.get("_model_id") if z.body else ""]] = 1
	var state := _state()
	if _stage != "" and delta > 0.04:
		_say("   being prepared: %s, %d waiting; compiled %d pipelines, video memory %+.1f MB, draw set-up %.1f ms" % [state[0], state[1],
			state[2] - _was[2], state[3] - _was[3], state[4]])
		_say("   scripts %.1f, physics %.1f, before: %s, now: %s" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, _old, _new])
	_was = state
	_old = _new
	_new = {}
	if _stage != "" and delta > 0.025:
		var p := _player.global_position if _player else Vector3.ZERO
		_say("%.1f s: %.1f ms frame during '%s' at (%d, %d, %d) yaw %d" % [Time.get_ticks_msec() / 1000.0, delta * 1000.0,
			_stage, p.x, p.y, p.z, rad_to_deg(_player.yaw) if _player else 0])


# Moves the player along points at SPEED (placed on the ground every physics frame, so no input needed).
func _run(points: Array) -> void:
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var t := 0.0
		var dur := a.distance_to(b) / SPEED
		_player.yaw = atan2(-(b - a).x, -(b - a).y)
		while t < dur:
			t += get_physics_process_delta_time()
			var p := a.lerp(b, t / dur)
			_player.global_position = Vector3(p.x, _ground(p) + 0.1, p.y)
			_player.velocity = Vector3.ZERO
			await get_tree().physics_frame


func _ground(p: Vector2) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 300, p.y), Vector3(p.x, -300, p.y), 17)
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else 5.0


func _say(s: String) -> void:
	print("HITCH: " + s)
	_log.append(s)
