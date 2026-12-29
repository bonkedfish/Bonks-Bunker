# RideCost - D-227: which pieces of work on the main thread make single frames long while you cross town: the real game (Main, offline world), the player carried along a
# loop over the cells that are there, and for every long frame what it did: the streamer's own notes, what came into the tree, what woke, what loaded.
# On Linux it counts the main thread's own CPU time (/proc), so other programs on the machine don't disturb it; elsewhere the wall clock. Runs --headless.
# --into=<children of Main, with commas>: marks between their children too. Args: --warm (shaders first, as in the exported game), --speed=<m/s, default 16>, --over=<ms, default 12>, --laps=<n>, --route=x,z;x,z;...  Result: tests/_look/ride_cost.txt. Depends on: scenes/main.tscn, SaveStore.
extends Node

const ROUTE := "0,0;200,-60;440,-60;600,-400;300,-640;-60,-640;-300,-400;-300,-100;0,0"

var _player: Node3D
var _on := false
var _over := 12.0
var _log := PackedStringArray()
var _times := PackedFloat32Array()
var _new := {}
var _awake := {}
var _cpu := 0.0
var _events := 0
var _pipes := 0
var _mem := 0.0
var _w: Node
var _big := {}     # part -> its times over 5 ms
var _parts := {}   # what ran since the last frame -> ms
var _at := 0.0     # cpu ms at the last mark
var _last_part := ""


# Stands first or last in line of everybody's _process and _physics_process and says when it was its turn.
class Mark extends Node:
	var owner_: Node
	var name_ := ""
	func _process(_d: float) -> void:
		owner_.mark(name_ + "process")
	func _physics_process(_d: float) -> void:
		owner_.mark(name_ + "physics")


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	process_priority = -1000
	for i in 2:
		var m := Mark.new()
		m.owner_ = self
		m.name_ = ["first ", "last "][i]
		m.process_priority = [-1001, 100000][i]
		m.process_physics_priority = [-1001, 100000][i]
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(m)
	RenderingServer.frame_pre_draw.connect(mark.bind("pre draw"))
	RenderingServer.frame_post_draw.connect(mark.bind("post draw"))
	var speed := 16.0
	var laps := 1
	var route := ROUTE
	var into := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--speed="):
			speed = float(v)
		elif a.begins_with("--over="):
			_over = float(v)
		elif a.begins_with("--laps="):
			laps = int(v)
		elif a.begins_with("--route="):
			route = v
		elif a.begins_with("--into="):
			into = v.split(",")
	if "--warm" in OS.get_cmdline_user_args():  # as the exported game starts
		var warm := ShaderWarm.new()
		add_child(warm)
		await warm.tree_exited
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.world_picker.choose_new("zz ride")
	main._on_host_pressed()
	await get_tree().create_timer(12.0).timeout
	_player = get_tree().get_first_node_in_group("local_player")
	_w = main.get_node("World")
	_marks(main, "")   # a mark behind each of the game's systems: _process and _physics_process go down the tree in this order
	for n in into:
		_marks(main.get_node(NodePath(n)), n + "/")
	get_tree().node_added.connect(_note)
	var pts: Array = []
	for p in route.split(";"):
		pts.append(Vector2(float(p.get_slice(",", 0)), float(p.get_slice(",", 1))))
	_w.slow_events.clear()
	_on = true
	for lap in laps:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var t := 0.0
			_player.yaw = atan2(-(b - a).x, -(b - a).y)
			while t < a.distance_to(b):
				t += speed * get_physics_process_delta_time()
				var p := a.move_toward(b, t)
				_player.global_position = Vector3(p.x, _ground(p) + 0.1, p.y)
				_player.velocity = Vector3.ZERO
				_player.health.current = _player.health.max_health
				await get_tree().physics_frame
		_say("--- lap %d done" % (lap + 1))
	_on = false
	_say("places read with a wait after all (should be 0): %d" % MeshPlaces.waited)
	var sorted := _times.duplicate()
	sorted.sort()
	var n := sorted.size()
	_say("%d frames, main thread: middle %.1f ms, 99 %% under %.1f, longest %.1f; over %.0f ms: %d" % [n, sorted[n / 2], sorted[n * 99 / 100], sorted[n - 1], _over, Array(_times).filter(func(x: float) -> bool: return x > _over).size()])
	_say("--- parts that took more than 5 ms in one frame: how often, the longest ones")
	var ks := _big.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return (_big[a] as Array).max() > (_big[b] as Array).max())
	for k: String in ks:
		(_big[k] as Array).sort()
		(_big[k] as Array).reverse()
		_say("%5d  %s  %s" % [_big[k].size(), k, _big[k].slice(0, 8)])
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/ride_cost.txt", FileAccess.WRITE).store_string("\n".join(_log))
	SaveStore.delete(main.saves.world_slug)
	get_tree().quit()


func _marks(of: Node, before: String) -> void:
	for c: Node in [null] + of.get_children():
		var m := Mark.new()
		m.owner_ = self
		m.name_ = "|%s%s " % [before, c.name if c else &"itself"]
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		of.add_child(m)
		of.move_child(m, c.get_index() + 1 if c else 0)


# ms the main thread has worked since the start.
static func cpu_ms() -> float:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ) if OS.get_name() == "Linux" else null
	if f == null:
		return Time.get_ticks_usec() / 1000.0
	return float(f.get_line().get_slice(" ", 0)) / 1000000.0


const BETWEEN := {"first process>last process": "scripts' _process", "first physics>last physics": "scripts' _physics_process", "last physics>first physics": "physics step",
	"last physics>first process": "physics step", "last process>pre draw": "deferred calls, tree", "pre draw>post draw": "drawing", "post draw>first physics": "loader, audio, input", "post draw>first process": "loader, audio, input"}


func mark(what: String) -> void:
	var now := cpu_ms()
	var k := "%s>%s" % [_last_part, what]
	k = what.trim_prefix("|") if what.begins_with("|") else str(BETWEEN.get(k, k))
	_parts[k] = float(_parts.get(k, 0.0)) + now - _at
	_at = now
	_last_part = what


func _note(n: Node) -> void:
	if not _on:
		return
	var sc: Script = n.get_script()
	var by := n.get_parent()
	var k := "%s in %s" % [sc.resource_path.get_file() if sc else n.get_class(), str(by.name).rstrip("0123456789@") if by else ""]
	_new[k] = int(_new.get(k, 0)) + 1


func _process(_d: float) -> void:
	var now := cpu_ms()
	var ms := now - _cpu
	_cpu = now
	if not _on:
		return
	for g: String in ["zombie_director", "lair_director"]:
		var zd := get_tree().get_first_node_in_group(g)
		for z: Node in zd.get("_pool") if zd else []:
			if z.net_active != bool(_awake.get(z, false)):
				_awake[z] = z.net_active
				_new["%s %s" % ["woke" if z.net_active else "slept", z.net_enemy]] = 1
	_times.append(ms)
	if ms > _over:
		var p := _player.global_position
		var body: Variant = CharacterAnimator._warm_nodes[1] if CharacterAnimator._warm_nodes.size() > 1 else null
		_say("%.1f s: %.1f ms at (%d, %d); %d pipelines and %+.1f MB on the card since the last long one; scripts %.1f, physics %.1f; body being made: %s" % [Time.get_ticks_msec() / 1000.0, ms, p.x, p.z, FirstStart.compiled() - _pipes, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0 - _mem, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, body.get("_model_id") if is_instance_valid(body) else "none"])
		_pipes = FirstStart.compiled()
		_mem = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var parts := _parts.keys()
		parts.sort_custom(func(a: String, b: String) -> bool: return _parts[a] > _parts[b])
		_say("      " + ", ".join(parts.slice(0, 5).map(func(k: String) -> String: return "%s %.1f" % [k, _parts[k]])))
		for e in _w.slow_events.slice(_events):
			_say("      streamer: " + e)
		var most := _new.keys()
		most.sort_custom(func(a: String, b: String) -> bool: return _new[a] > _new[b])
		_say("      new: %s" % ", ".join(most.slice(0, 8).map(func(k: String) -> String: return "%d %s" % [_new[k], k])))
	_events = _w.slow_events.size()
	for k: String in _parts:
		if float(_parts[k]) > 5.0:
			(_big.get_or_add(k, []) as Array).append(snappedf(_parts[k], 0.1))
	_new = {}
	_parts = {}


func _ground(p: Vector2) -> float:
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 300, p.y), Vector3(p.x, -300, p.y), 17))
	return hit.position.y if hit else 5.0


func _say(s: String) -> void:
	print("RIDE: " + s)
	_log.append(s)
