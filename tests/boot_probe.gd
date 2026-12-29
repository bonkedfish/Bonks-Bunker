# BootProbe - D-221: how long the game needs to start, how much memory it takes, and what a fast ride does to both.
# 1) time from engine start to the first script, loading main.tscn, building it (each child of Main with its ms), first frame, map settled;
# 2) single player: until the player stands in loaded map; 3) 60 m/s across the map and back: slow frames, how often the full cell 150 / 250 m ahead
# and the far shell 700 m ahead were missing, video memory / RAM every 5 s, and what is left at the place it began (leaks);
# 4) a second body (as if a friend) set down 2.5 km away: what the host has to load for it, blocked ms and memory. Runs on the medium tier (GTX 1080).
# Log: tests/_look/boot_probe.txt (written as it goes on). About 6 minutes. Depends on: scenes/main.tscn, WorldStreamer, SaveStore.
extends Node

const OUT := "res://tests/_look/boot_probe.txt"
const MB := 1048576.0
const SPEED := 60.0
const ROUTE := [Vector2(0, 0), Vector2(-15, -1700), Vector2(1867, -1500), Vector2(3200, -300), Vector2(5300, 1250), Vector2(2500, 1250), Vector2(0, 0)]
const FRIEND := Vector3(1867, 60, -1500)

var _log := PackedStringArray()
var _main: Node
var _w: Node
var _me: Node3D
var _last_us := 0
var _frames := PackedFloat32Array()
var _count := false
var _worst_log := false  # name every frame over 100 ms while the player comes in


func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(func() -> void: _marks[2] = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _marks[3] = Time.get_ticks_usec())
	process_priority = -100
	ResourceLoader.set_abort_on_missing_resources(false)  # the cloud copy lacks files; on the PC it changes nothing
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	_say("engine start -> first scene script: %d ms (engine, autoloads)" % Time.get_ticks_msec())
	Graphics.choice = "medium"
	Graphics._apply()
	if "--warm" in OS.get_cmdline_user_args():  # what the exported game does first
		var warm := ShaderWarm.new()
		add_child(warm)
		var t_warm := Time.get_ticks_msec()
		while is_instance_valid(warm):
			await get_tree().process_frame
		_say("shaders warmed in %d ms" % (Time.get_ticks_msec() - t_warm))
	_mem("before main.tscn")
	var t := Time.get_ticks_usec()
	var ps := load("res://scenes/main.tscn") as PackedScene
	_say("load main.tscn (scripts and all they preload): %.0f ms" % _ms(t))
	t = Time.get_ticks_usec()
	_main = ps.instantiate()
	_say("instantiate: %.0f ms" % _ms(t))
	for part: String in ["World", "Landmarks", "Zombies", "Lairs"]:  # D-221: load as the real game does (a test gets everything at once); older builds have no such switch
		if "background" in _main.get_node(part):
			_main.get_node(part).background = true
	var stamps := {}
	for c in _main.get_children():
		c.ready.connect(func() -> void: stamps[c.name] = Time.get_ticks_usec())
	t = Time.get_ticks_usec()
	add_child(_main)
	var prev := t
	for c: StringName in stamps:
		var ms := (int(stamps[c]) - prev) / 1000.0
		prev = stamps[c]
		if ms > 2.0:
			_say("    %s %.0f ms" % [c, ms])
	_say("    Main._ready (directors, UI) %.0f ms" % ((Time.get_ticks_usec() - prev) / 1000.0))
	_say("add main: %.0f ms" % _ms(t))
	await get_tree().process_frame
	await get_tree().process_frame
	_say("TIME TO FIRST FRAME since engine start: %d ms" % Time.get_ticks_msec())
	_mem("menu")
	_w = _main.get_node("World")
	var lms := _main.get_node("Landmarks")
	await _until(func() -> bool: return _settled(_w.spawn_hint), 120.0)
	_say("MAP SETTLED since engine start: %d ms (landmarks %d)" % [Time.get_ticks_msec(), lms.get_child_count()])
	await _wait(2.0)
	_mem("menu, map settled")
	await _play()
	await _ride()
	await _friend()
	_say("slow events: " + "\n    ".join(_w.slow_events))
	_say("DONE")
	SaveStore.delete(_main.saves.world_slug)
	await _wait(1.0)
	get_tree().quit()


func _play() -> void:
	_main.world_picker.choose_new("zz boot probe")
	var t := Time.get_ticks_usec()
	_count = true
	_worst_log = true
	_main._on_singleplayer_pressed()
	_say("Play pressed: blocked %.0f ms" % _ms(t))
	await _until(func() -> bool:
		_me = get_tree().get_first_node_in_group("local_player")
		return _me != null and _settled(_me.global_position), 60.0)
	_say("PLAYER IN LOADED MAP after %.0f ms" % _ms(t))
	await _wait(10.0)
	_worst_log = false
	_frames_line("first 10 s")
	_mem("in the game")
	if _me and _me.get("health"):
		_me.health.invulnerable = true
	var cr := _main.get_node_or_null("UI/Creator")
	if cr and cr.visible:
		cr.submit("Probe")


func _ride() -> void:
	if _me == null:
		_say("FAIL no player")
		return
	var miss := {"full 150 m": 0, "full 250 m": 0, "far 700 m": 0}
	var looks := 0
	var next_look := 0.0
	var next_mem := 0.0
	var gone := 0.0
	var peak := Vector3.ZERO
	var at: Vector2 = ROUTE[0]
	_frames.clear()
	for leg in range(1, ROUTE.size()):
		var to: Vector2 = ROUTE[leg]
		while at.distance_to(to) > 1.0:
			await get_tree().physics_frame
			var dt := get_physics_process_delta_time()
			var way := (to - at).normalized()
			at = at.move_toward(to, SPEED * dt)
			gone += dt
			_me.global_position = Vector3(at.x, _ground(at) + 0.3, at.y)
			_me.velocity = Vector3(way.x, 0, way.y) * SPEED
			_me.yaw = atan2(-way.x, -way.y)
			if gone >= next_look:
				next_look += 0.25
				looks += 1
				for d: Array in [["full 150 m", 150.0, "near_loaded"], ["full 250 m", 250.0, "near_loaded"], ["far 700 m", 700.0, "_far_loaded"]]:
					var c: Vector2i = _w.grid.cell_of(_me.global_position + Vector3(way.x, 0, way.y) * float(d[1]))
					if _w.grid.in_bounds(c) and _w._path(c, d[2] == "_far_loaded") != "" and not (_w.get(d[2]) as Dictionary).has(c) and not _w.near_loaded.has(c):
						miss[d[0]] += 1
			if gone >= next_mem:
				next_mem += 5.0
				var m := _now()
				peak = Vector3(maxf(peak.x, m.x), maxf(peak.y, m.y), maxf(peak.z, m.z))
		_mem("leg %d, %.0f s, at %s" % [leg, gone, at])
		_frames_line("leg %d" % leg)
	_say("RIDE %.0f s at %.0f m/s: missing ahead (share of %d looks): %s; peak video %.0f MB, RAM %.0f MB" % [gone, SPEED, looks,
		", ".join(miss.keys().map(func(k: String) -> String: return "%s %.1f %%" % [k, 100.0 * int(miss[k]) / maxi(looks, 1)])), peak.x, peak.y])
	await _wait(12.0)
	_mem("back at the start after 12 s (compare with 'in the game': the difference is what the ride left behind)")


func _friend() -> void:
	_frames.clear()
	var before := _now()
	_main._spawn_player(2)
	var p := _main.players.get_node_or_null("2") as Node3D
	if p == null:
		_say("friend stage skipped: no second body")
		return
	p.global_position = FRIEND
	var cells: int = _w.near_loaded.size()
	await _wait(12.0)
	var now := _now()
	_frames_line("friend 2.5 km away, 12 s")
	_say("FRIEND: %d more cells on the host, video %+.0f MB, RAM %+.0f MB, nodes %+.0f" % [_w.near_loaded.size() - cells, now.x - before.x, now.y - before.y, now.z - before.z])


func _settled(at: Vector3) -> bool:
	return _w.settled_at(at) and (not _main.get_node("Zombies").has_method("is_settled") or (_main.get_node("Zombies").is_settled() and _main.get_node("Lairs").is_settled())) and (not _main.get_node("Landmarks").has_method("is_settled") or _main.get_node("Landmarks").is_settled())


func _ground(p: Vector2) -> float:
	var from := Vector3(p.x, _me.global_position.y + 40.0, p.y)
	var hit := _me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 120.0, 16))
	return (hit.position as Vector3).y if not hit.is_empty() else _me.global_position.y


const PIPES := [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]
var _pipes := [0, 0, 0, 0, 0]
var _marks := PackedInt64Array([0, 0, 0, 0])  # when the physics, the scripts, the drawing began and ended in this frame
var _mem_was := Vector3.ZERO


# Where a long frame went: physics ticks | scripts | drawing | the wait after it, pipelines built by reason, video memory and nodes that came.
func _why(ms: float) -> String:
	var now: Array = PIPES.map(func(k: int) -> int: return RenderingServer.get_rendering_info(k))
	var d := []
	for i in 5:
		d.append(now[i] - _pipes[i])
	var m := _now()
	return "%.0f ms = scripts %.0f, drawing %.0f, then swap + physics %.0f; pipelines canvas %d mesh %d surface %d draw %d special %d; video %+.0f MB, nodes %+.0f" % [ms,
		(_marks[2] - _marks[1]) / 1000.0, (_marks[3] - _marks[2]) / 1000.0,
		ms - (_marks[3] - _marks[1]) / 1000.0, d[0], d[1], d[2], d[3], d[4], m.x - _mem_was.x, m.z - _mem_was.z]


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_us > 0 and _count and now - _last_us > 60000:
		_say("    LONG at %.1f s %s: %s" % [now / 1.0e6, str(_me.global_position.round()) if _me else "-", _why((now - _last_us) / 1000.0)])
	_pipes = PIPES.map(func(k: int) -> int: return RenderingServer.get_rendering_info(k))
	_mem_was = _now()
	_marks[1] = now
	if _count and _last_us > 0:
		_frames.append((now - _last_us) / 1000.0)
		if _worst_log and now - _last_us > 100000:
			_say("    frame of %.0f ms at %.1f s (nodes %.0f)" % [(now - _last_us) / 1000.0, now / 1.0e6, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	_last_us = now


func _frames_line(what: String) -> void:
	var n := [0, 0, 0]
	var worst := 0.0
	var sum := 0.0
	for f in _frames:
		sum += f
		worst = maxf(worst, f)
		for i in 3:
			n[i] += 1 if f > [25.0, 50.0, 100.0][i] else 0
	_say("  frames %s: %d, avg %.1f ms, worst %.0f ms, over 25 / 50 / 100 ms: %d / %d / %d" % [what, _frames.size(), sum / maxi(_frames.size(), 1), worst, n[0], n[1], n[2]])
	_frames.clear()


# video MB, RAM MB, nodes
func _now() -> Vector3:
	return Vector3(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB, OS.get_static_memory_usage() / MB, Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


func _mem(what: String) -> void:
	var m := _now()
	_say("  memory %s: video %.0f MB (textures %.0f, buffers %.0f), RAM %.0f MB, nodes %.0f, resources %.0f, orphans %.0f" % [what, m.x,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MB, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MB, m.y, m.z,
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])


func _until(done: Callable, most_s: float) -> void:
	var t := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - t < most_s * 1000.0:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ms(t: int) -> float:
	return (Time.get_ticks_usec() - t) / 1000.0


func _say(s: String) -> void:
	print("BOOT: " + s)
	_log.append(s)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
