# FrameBench - D-221 F: where the milliseconds of one frame go, on the machine it runs on. Own offline throwaway world, tier "medium"
# (the GTX 1080's; "tier high" in the job file changes it), vsync and FPS cap off while measuring.
#   PLACES  frame times (average, 95 %, 99 %, worst, how many over 20 / 33 ms), and the frame cut into parts: scripts in the physics
#           tick, physics engine, scripts per frame, drawing on the CPU, GPU time.
#   SCRIPTS ms per frame of every script that has _process / _physics_process: for some frames the bench calls them itself with a clock.
#   ENGINE  animation players, trees, skeletons, particles, areas, awake bodies, lights: how many run.
#   GPU     what each drawing option costs in that place (each switched off alone).
#   RIDE    50 m/s along I-80's side of town with the frames over 25 ms and what happened in them.
# Optional job tests/_look/frame_bench_in.txt: words "tier high", "places street,casino", "zombies 30", "noride", "nogpu", "via 0,-1100;0,-1300", "warm".
# Result: tests/_look/frame_bench.txt (written after every place). About 4 minutes. Depends on: tests/look_bench.gd, FrameClock.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const FrameClock := preload("res://tests/frame_clock.gd")
const OUT := "res://tests/_look/frame_bench.txt"
const PLACES := ["street", "downtown", "casino", "sweet_sensations", "kearney_high", "zombies"]
const DRIVE_FRAMES := 90

var b: Node
var clock: Node
var tier := "medium"
var places: Array = PLACES
var zombies := 30
var with_gpu := true
var with_ride := true
var via := ""     # "x,z;x,z;...": the ride goes there instead
var warm := false # load all shaders first, as the exported game does
var out := PackedStringArray()

var _driving := false
var _nodes := {"_process": [], "_physics_process": []}
var _cost := {}  # "file _process" -> [us, calls, worst us]
var _frames := 0
var _ticks := 0
var _riding := false
var _slow := PackedStringArray()  # calls over 4 ms on the ride


func _ready() -> void:
	_read_job()
	process_priority = 1000000
	process_physics_priority = 1000000
	Graphics.choice = tier
	Graphics._apply()
	if warm:
		var sw := ShaderWarm.new()
		add_child(sw)
		while is_instance_valid(sw):
			await get_tree().process_frame
	b = Bench.new()
	add_child(b)
	await b.start("zz frame bench", "frame_bench")
	Graphics.choice = tier
	Graphics._apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	clock = FrameClock.new()
	add_child(clock)
	out.append("FRAME BENCH %s on %s (%s), tier %s, window %s, %s" % [Time.get_datetime_string_from_system(), RenderingServer.get_video_adapter_name(),
		OS.get_processor_name(), Graphics.tier, get_window().size, "headless" if DisplayServer.get_name() == "headless" else RenderingServer.get_current_rendering_driver_name()])
	out.append("Every node in the tree: %d" % int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	for p: String in places:
		await _place(p)
	if with_ride:
		await _ride()
	out.append("DONE")
	_write()
	SaveStore.delete(b.main.saves.world_slug)
	get_tree().quit()


func _read_job() -> void:
	var w := FileAccess.get_file_as_string("res://tests/_look/frame_bench_in.txt").replace("\n", " ").split(" ", false) if FileAccess.file_exists("res://tests/_look/frame_bench_in.txt") else PackedStringArray()
	for i in w.size():
		match w[i]:
			"tier": tier = w[i + 1]
			"places": places = Array(w[i + 1].split(","))
			"zombies": zombies = int(w[i + 1])
			"noride": with_ride = false
			"via": via = w[i + 1]
			"warm": warm = true
			"nogpu": with_gpu = false


func _write() -> void:
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()


func _place(p: String) -> void:
	out.append("\n===== %s" % p)
	if p in ["street", "interior", "mid", "country", "downtown"]:
		await b.spot(p)
	else:
		var lm := get_tree().root.find_child("bonk_house" if p == "zombies" else p, true, false) as Node3D
		if lm == null:
			out.append("not in this copy")
			return
		await b.go(lm.global_transform * Vector3(0, 1.2, 0))
		b.look(lm.global_transform * Vector3(0, 1.7, 0), lm.global_transform * Vector3(6, 1.4, 5))
	if p == "zombies":
		_wake_zombies()
	await get_tree().create_timer(12.0 if DisplayServer.get_name() != "headless" else 3.0).timeout  # bodies and probes built one a frame
	out.append(await clock.measure(240))
	await _scripts()
	_engine_counts()
	if with_gpu and DisplayServer.get_name() != "headless":
		await _gpu()
	if p == "zombies":
		for z: Node in _pool():
			if z.net_active:
				z.deactivate()
	_write()


func _pool() -> Array:
	var zd := get_tree().get_first_node_in_group("zombie_director")
	return zd.get("_pool") if zd else []


# N zombies in rings 8-40 m round the player, chasing.
func _wake_zombies() -> void:
	var n := 0
	for z: Node in _pool():
		if n >= zombies:
			break
		if z.net_active:
			continue
		var at: Vector3 = b.me.global_position + Vector3.FORWARD.rotated(Vector3.UP, n * 2.4) * (8.0 + 32.0 * n / zombies)
		at.y = b.ground_y(at) + 0.1
		z.activate(at)
		n += 1
	out.append("%d zombies woken" % n)


# --- scripts: called by the bench itself for a while, each with a clock round it ---------------------------------------
func _scripts() -> void:
	_drive()
	for i in DRIVE_FRAMES:
		await get_tree().process_frame
	_undrive()
	_table()


func _drive() -> void:
	_cost.clear()
	_frames = 0
	_ticks = 0
	for k: String in _nodes:
		_nodes[k].clear()
	_collect(get_tree().root)
	_driving = true


func _undrive() -> void:
	_driving = false
	for n: Variant in _nodes["_process"]:
		if is_instance_valid(n):
			n.set_process(true)
	for n: Variant in _nodes["_physics_process"]:
		if is_instance_valid(n):
			n.set_physics_process(true)


func _table() -> void:
	var rows := []
	var total := 0.0
	for k: String in _cost:
		var c: Array = _cost[k]
		rows.append([float(c[0]) / maxf(_frames, 1) / 1000.0, k, float(c[1]) / maxf(_frames, 1), float(c[2]) / 1000.0])
		total += rows[-1][0]
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	out.append("SCRIPTS %.2f ms a frame in %d nodes (%d frames, %d physics ticks)" % [total, _nodes["_process"].size() + _nodes["_physics_process"].size(), _frames, _ticks])
	out.append("  ms/frame  calls/frame  worst ms  script")
	for r: Array in rows.slice(0, 28):
		out.append("  %8.3f  %10.1f  %8.2f  %s" % [r[0], r[2], r[3], r[1]])


func _collect(n: Node) -> void:
	if n != self and n != clock and n != b and n.get_script() and n.get_parent() != clock:
		if n.has_method("_process") and n.is_processing() and n.can_process():
			_nodes["_process"].append(n)
			n.set_process(false)
		if n.has_method("_physics_process") and n.is_physics_processing() and n.can_process():
			_nodes["_physics_process"].append(n)
			n.set_physics_process(false)
	for c in n.get_children(true):
		_collect(c)


func _process(delta: float) -> void:
	if _driving:
		_frames += 1
		_call_all("_process", delta)


func _physics_process(delta: float) -> void:
	if _driving:
		_ticks += 1
		_call_all("_physics_process", delta)


func _call_all(what: String, delta: float) -> void:
	var list: Array = _nodes[what]
	for i in range(list.size() - 1, -1, -1):
		var v: Variant = list[i]
		if not is_instance_valid(v) or not (v as Node).is_inside_tree():
			list.remove_at(i)
			continue
	for n: Node in list:
		var t0 := Time.get_ticks_usec()
		n.call(what, delta)
		var us := Time.get_ticks_usec() - t0
		if not is_instance_valid(n):
			continue
		if us > 4000 and _riding:
			_slow.append("  %.1f s: %.1f ms in %s %s" % [clock.since_log(), us / 1000.0, (n.get_script() as Script).resource_path.trim_prefix("res://scripts/"), what])
		var key := "%s %s" % [(n.get_script() as Script).resource_path.trim_prefix("res://scripts/"), what]
		if not _cost.has(key):
			_cost[key] = [0, 0, 0]
		var c: Array = _cost[key]
		c[0] += us
		c[1] += 1
		c[2] = maxi(c[2], us)


# --- engine work ------------------------------------------------------------------------------------------------------
func _engine_counts() -> void:
	var c := {"AnimationPlayer playing": 0, "AnimationTree active": 0, "Skeleton3D": 0, "Skeleton3D visible": 0, "particles emitting": 0, "particles CPU": 0, "Area3D monitoring": 0,
		"RigidBody3D awake": 0, "RigidBody3D asleep": 0, "CharacterBody3D": 0, "OmniLight / Spot visible": 0, "of them with shadows": 0, "AudioStreamPlayer3D playing": 0, "NavigationAgent3D": 0,
		"MeshInstance3D visible": 0, "MultiMesh visible": 0, "Label3D visible": 0, "MultiplayerSynchronizer": 0, "ReflectionProbe visible": 0, "Decal visible": 0}
	_count(get_tree().root, c)
	var t := PackedStringArray()
	for k: String in c:
		if c[k] > 0:
			t.append("%s %d" % [k, c[k]])
	out.append("ENGINE  " + ", ".join(t))
	out.append("        physics: active bodies %d, pairs %d, islands %d; objects %d, resources %d, orphans %d" % [int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)), int(Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))])


func _count(n: Node, c: Dictionary) -> void:
	if n is AnimationPlayer:
		c["AnimationPlayer playing"] += int(n.is_playing() and n.active)
	elif n is AnimationTree:
		c["AnimationTree active"] += int(n.active)
	elif n is Skeleton3D:
		c["Skeleton3D"] += 1
		c["Skeleton3D visible"] += int(n.is_visible_in_tree())
	elif n is GPUParticles3D:
		c["particles emitting"] += int(n.emitting and n.is_visible_in_tree())
	elif n is CPUParticles3D:
		c["particles CPU"] += int(n.emitting and n.is_visible_in_tree())
	elif n is Area3D:
		c["Area3D monitoring"] += int(n.monitoring)
	elif n is RigidBody3D:
		c["RigidBody3D asleep" if n.sleeping or n.freeze else "RigidBody3D awake"] += 1
	elif n is CharacterBody3D:
		c["CharacterBody3D"] += 1
	elif n is OmniLight3D or n is SpotLight3D:
		if n.is_visible_in_tree():
			c["OmniLight / Spot visible"] += 1
			c["of them with shadows"] += int(n.shadow_enabled)
	elif n is AudioStreamPlayer3D:
		c["AudioStreamPlayer3D playing"] += int(n.playing)
	elif n is NavigationAgent3D:
		c["NavigationAgent3D"] += 1
	elif n is MeshInstance3D:
		c["MeshInstance3D visible"] += int(n.is_visible_in_tree())
	elif n is MultiMeshInstance3D:
		c["MultiMesh visible"] += int(n.is_visible_in_tree())
	elif n is Label3D:
		c["Label3D visible"] += int(n.is_visible_in_tree())
	elif n is MultiplayerSynchronizer:
		c["MultiplayerSynchronizer"] += 1
	elif n is ReflectionProbe:
		c["ReflectionProbe visible"] += int(n.is_visible_in_tree())
	elif n is Decal:
		c["Decal visible"] += int(n.is_visible_in_tree())
	for x in n.get_children(true):
		_count(x, c)


# --- GPU: one option off at a time ------------------------------------------------------------------------------------
func _gpu() -> void:
	var vp := get_viewport()
	var env := (get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	var sun := get_tree().root.find_child("Sun", true, false) as DirectionalLight3D
	var base: float = await clock.gpu_ms(60)
	var rows := PackedStringArray(["all on %.2f ms" % base])
	var tries := [
		["SSAO", func() -> void: env.ssao_enabled = false, func() -> void: env.ssao_enabled = bool(Graphics.setting("ssao"))],
		["glow", func() -> void: env.glow_enabled = false, func() -> void: env.glow_enabled = true],
		["sun shadows", func() -> void: sun.shadow_enabled = false, func() -> void: sun.shadow_enabled = bool(Graphics.setting("shadows"))],
		["edge smoothing", func() -> void: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED, func() -> void: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA],
		["grass", func() -> void: _show("grass", false), func() -> void: _show("grass", true)],
		["people and animals", func() -> void: _skeletons(false), func() -> void: _skeletons(true)],
		["particles", func() -> void: _kind("GPUParticles3D", false), func() -> void: _kind("GPUParticles3D", true)],
		["lamps", func() -> void: _kind("Light3D", false), func() -> void: _kind("Light3D", true)],
		["probes", func() -> void: _kind("ReflectionProbe", false), func() -> void: _kind("ReflectionProbe", true)],
		["decals", func() -> void: _kind("Decal", false), func() -> void: _kind("Decal", true)],
		["plants (MultiMesh)", func() -> void: _kind("MultiMeshInstance3D", false), func() -> void: _kind("MultiMeshInstance3D", true)],
	]
	for t: Array in tries:
		(t[1] as Callable).call()
		var ms: float = await clock.gpu_ms(40)
		(t[2] as Callable).call()
		rows.append("%s %.2f" % [t[0], base - ms])
	var s := vp.scaling_3d_scale
	for k: float in [0.5, 0.75, 1.0]:
		vp.scaling_3d_scale = k
		rows.append("at scale %.2f: %.2f ms" % [k, await clock.gpu_ms(40)])
	vp.scaling_3d_scale = s
	out.append("GPU     " + rows[0] + "; what it saves when off: " + ", ".join(rows.slice(1)))


var _hidden: Array[Node3D] = []


func _show(group: String, on: bool) -> void:
	for n: Node in get_tree().get_nodes_in_group(group):
		if n is Node3D:
			n.visible = on


func _kind(cls: String, on: bool) -> void:
	if on:
		for n in _hidden:
			if is_instance_valid(n):
				n.visible = true
		_hidden.clear()
		return
	for n: Node in get_tree().root.find_children("*", cls, true, false):
		if n is Node3D and n.visible and not n is DirectionalLight3D:
			n.visible = false
			_hidden.append(n)


func _skeletons(on: bool) -> void:
	_kind("Skeleton3D", on)


# --- ride -------------------------------------------------------------------------------------------------------------
func _ride() -> void:
	out.append("\n===== ride: 50 m/s, 1.5 km there and back")
	var from: Vector3 = b.me.global_position
	b.streamer.slow_events.clear()
	clock.start_log(25.0)
	_drive()
	_riding = true
	var ways := [[Vector3.ZERO, Vector3(1500, 0, -700)], [Vector3(1500, 0, -700), Vector3.ZERO]]
	if via != "":
		ways.clear()
		var last := from
		for q in via.split(";"):
			var to := Vector3(float(q.get_slice(",", 0)), from.y, float(q.get_slice(",", 1)))
			ways.append([last - from, to - from])
			last = to
	for way: Array in ways:
		var a: Vector3 = way[0]
		var z: Vector3 = way[1]
		var t := 0.0
		var dur := a.distance_to(z) / 50.0
		while t < dur:
			t += get_physics_process_delta_time()
			var p := from + a.lerp(z, t / dur)
			p.y = b.ground_y(p) + 1.5
			b.me.global_position = p
			b.me.velocity = Vector3.ZERO
			b.cam.global_position = p + Vector3.UP
			b.cam.look_at(p + Vector3.UP + (z - a).normalized() * 10.0)
			await get_tree().physics_frame
	out.append(clock.stop_log())
	_riding = false
	_undrive()
	_table()
	out.append("Single calls over 4 ms on the ride:")
	out.append_array(_slow)
	for e: String in b.streamer.slow_events:
		out.append("  streamer: " + e)
