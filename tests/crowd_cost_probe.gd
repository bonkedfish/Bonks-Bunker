# CrowdCostProbe - D-214: what 48 chasing zombies cost a physics tick on this PC, and which part of it: the
# zombies' tick, animation, moving, path, the pavement colliders, and the slowest other ticks. Writes tests/_look/crowd_cost.txt.
# Depends on: tests/look_bench.gd, ZombieDirector, Zombie, CharacterAnimator.
extends Node

const Bench := preload("res://tests/look_bench.gd")
var _dir: Node
var _b: Node
var _only := "nothing"  # the part of the zombies' tick this scene runs for them
var _paths := 0
var _own := 0.0
var _own_n := 0
var _run := 0.0
var _slow := []
var _home := Vector3.ZERO


func _physics_process(delta: float) -> void:
	if _only == "all, you run":  # round and round, 6 m/s
		_run += delta * 1.2
		_b.me.global_position = _home + Vector3(cos(_run) - 1.0, 0.0, sin(_run)) * 5.0
	if _only == "nothing" or _only.begins_with("all"):
		return
	var at := Time.get_ticks_usec()
	for z: Node in _dir.get("_pool"):
		if z.net_active:
			match _only:
				"think":
					var t0 := Time.get_ticks_usec()
					var was := _paths
					z._host_step(delta)
					var t1 := Time.get_ticks_usec()
					z.nav.get_next_path_position()
					var t2 := Time.get_ticks_usec()
					if t2 - t0 > 700:
						_slow.append([t2 - t0, "%s %s state %d, %.0f m off, goal %.1f m from you, floor %s: step %.2f path after %.2f ms, new paths %d, points %d, ends %.1f off goal" % [z.name, z.net_enemy, z.brain.state,
							z.global_position.distance_to(_b.me.global_position), z.nav.target_position.distance_to(_b.me.global_position), z.is_on_floor(), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, _paths - was,
							z.nav.get_current_navigation_path().size(), z.nav.get_final_position().distance_to(z.nav.target_position)]])
				"show":
					z._update_visuals(delta)
				"think, no body":
					z._host_step(delta)
				"shift", "shift, no body":
					z.global_position += Vector3(0.01, 0, 0) * (1 if _own_n % 2 else -1)
				"slide":
					z.velocity = Vector3(0.6, 0, 0) * (1 if _own_n % 2 else -1)
					z.move_and_slide()
				"perceive":
					z._perceive()
				"clip only":
					z.body._player.advance(delta)
				"show without clip":
					z._apply_gait(delta, false)
					z._apply_fight(delta)
					z._watch(delta, false)
	_own += Time.get_ticks_usec() - at
	_own_n += 1


func _ready() -> void:
	_b = Bench.new()
	add_child(_b)
	await _b.start("zz crowd", "crowd")
	_b.hour(15.5)
	await _b.spot("street")
	_dir = get_tree().get_first_node_in_group("zombie_director")
	_b.me.health.max_health = 1e9
	_b.me.health.current = 1e9
	await _phys("no zombies asked for")
	await _b.perf("looking down the street, none")
	var n := 0
	for z: Node in _dir.get("_pool"):
		if n >= 48:
			continue
		var a := n * TAU / 48.0
		var d := 25.0 + (n % 4) * 8.0
		z.net_enemy = ["zombie_shambler", "zombie_runner", "zombie_bloater", "zombie_riot", "zombie_spitter"][n % 5]
		z.activate(_b.me.global_position + Vector3(cos(a) * d, 0.3, sin(a) * d))
		n += 1
	await get_tree().create_timer(4.0).timeout
	await _phys("48 chasing")
	var pave: Array = get_tree().root.find_children("Paving", "StaticBody3D", true, false)
	_b.lines.append("%d paving bodies loaded" % pave.size())
	for i in [0, 7, 20, 33]:
		var kinds := {}
		for k: Node in _dir.get("_pool")[i].find_children("*", "", true, false):
			kinds[k.get_class()] = int(kinds.get(k.get_class(), 0)) + 1
		_b.lines.append("  one zombie (%s): %s" % [_dir.get("_pool")[i].body._model_id, kinds])
	await _b.perf("looking down the street, 48 chasing")
	_each(func(z: Node) -> void: z.nav.path_changed.connect(func() -> void: _paths += 1))
	_home = _b.me.global_position
	for only: String in ["all", "think", "show", "all, you run"]:
		_only = only
		_each(func(z: Node) -> void:
			z.set_physics_process(only.begins_with("all"))
			z.body._half_m = 10.0 if only.contains("half") else 20.0)
		if only.ends_with("no body"):
			_each(func(z: Node) -> void:
				if z.body.get_parent():
					z.remove_child(z.body))
		else:
			_each(func(z: Node) -> void:
				if not z.body.get_parent():
					z.add_child(z.body))
		_paths = 0
		var f := Engine.get_physics_frames()
		await _rates(only)
		_b.lines.append("  %d new paths in %d ticks; own calls %.2f ms a tick" % [_paths, Engine.get_physics_frames() - f, _own / maxf(_own_n, 1.0) / 1000.0])
		_own = 0.0
		_own_n = 0
	_slow.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	_b.lines.append("%d slow steps" % _slow.size())
	for e: Array in _slow.slice(0, 14):
		_b.lines.append("  " + e[1])
	_only = "nothing"
	var z0: Node = _dir.get("_pool")[0]
	var map: RID = z0.nav.get_navigation_map()
	for to: Vector3 in [_b.me.global_position, z0.global_position + Vector3(20, 0, 0), z0.global_position + Vector3(0, 60, 0)]:
		var at := Time.get_ticks_usec()
		var path: PackedVector3Array = []
		for i in 20:
			path = NavigationServer3D.map_get_path(map, z0.global_position, to, true)
		_b.lines.append("  a path to %s: %.3f ms, %d points, ends %.1f m off" % [to.snappedf(0.1), (Time.get_ticks_usec() - at) / 20000.0, path.size(), path[-1].distance_to(to) if path else -1.0])
	_each(func(z: Node) -> void: z.deactivate())
	await _phys("asleep again")
	_ticks(get_tree().root, "_physics_process")
	_b.finish("crowd_cost.txt")


func _each(what: Callable) -> void:
	for z: Node in _dir.get("_pool"):
		if z.body:
			what.call(z)


func _phys(label: String) -> void:
	await get_tree().create_timer(1.5).timeout
	var sum := 0.0
	var worst := 0.0
	for i in 120:
		await get_tree().physics_frame
		var p := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		sum += p
		worst = maxf(worst, p)
	_b.lines.append("%s: physics %.2f ms (worst %.1f), awake %d" % [label, sum / 120.0, worst, _dir.active_count])


# One call of each part for all 48, in ms.
func _parts(label: String) -> void:
	var t := {}
	var pool: Array = _dir.get("_pool").filter(func(z: Node) -> bool: return z.net_active)
	for what: String in ["whole tick", "_host_step", "_perceive", "brain.tick", "_scare.host_step", "chase_point", "_set_destination", "_move", "move_and_slide", "nav next", "_history", "_update_visuals", "_apply_gait", "_apply_fight", "_watch", "body.update", "_scare_visuals"]:
		var at := Time.get_ticks_usec()
		for z: Node in pool:
			match what:
				"whole tick":
					z._physics_process(1.0 / 60.0)
				"body.update":
					z.body.update(1.0 / 60.0, false, false, z.health.current)
				"move_and_slide":
					z.move_and_slide()
				"_host_step":
					z._host_step(1.0 / 60.0)
				"_perceive":
					z._perceive()
				"brain.tick":
					z.brain.tick(1.0 / 60.0, z._sees_target, 9.0, false, z.nav.is_navigation_finished())
				"_scare.host_step":
					if z._scare:
						z._scare.host_step(z, 1.0 / 60.0, z._sees_target, 9.0)
				"chase_point":
					if z._scare and is_instance_valid(z._target):
						z._scare.chase_point(z, z._target, 9.0)
				"_set_destination":
					z._set_destination(z.nav.target_position)
				"_move":
					z._move(1.0 / 60.0, 2.0)
				"_history":
					z._history.record(z._clock.tick, z.global_position, z._hit_height())
				"_update_visuals":
					z._update_visuals(1.0 / 60.0)
				"_apply_gait":
					z._apply_gait(1.0 / 60.0, false)
				"_apply_fight":
					if z.body.fight:
						z._apply_fight(1.0 / 60.0)
				"_watch":
					z._watch(1.0 / 60.0, false)
				"_scare_visuals":
					if z._scare:
						z._scare_visuals(1.0 / 60.0, false)
				"nav next":
					z.nav.get_next_path_position()
		t[what] = snappedf((Time.get_ticks_usec() - at) / 1000.0, 0.01)
	_b.lines.append("  parts, %s, %d zombies, ms: %s" % [label, pool.size(), t])


# Everything else that has a physics tick: called once by hand, the ten slowest scripts.
func _ticks(from: Node, tick: String) -> void:
	var cost := {}
	var count := {}
	for n: Node in from.find_children("*", "", true, false):
		if n == self or not (n.is_processing() if tick == "_process" else n.is_physics_processing()) or n.get_script() == null or not n.has_method(tick):
			continue
		var at := Time.get_ticks_usec()
		n.call(tick, 1.0 / 60.0)
		var key := str(n.get_script().resource_path).get_file()
		count[key] = int(count.get(key, 0)) + 1
		cost[key] = float(cost.get(key, 0.0)) + (Time.get_ticks_usec() - at) / 1000.0
	var keys := cost.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return cost[a] > cost[b])
	for k: String in keys.slice(0, 10):
		_b.lines.append("  %s of %s x%d: %.2f ms" % [tick, k, count[k], cost[k]])


# What a real step of all 48 costs (0.03 m forward), against everything and with one kind of thing left out; and the turn.
func _move_parts() -> void:
	var pool: Array = _dir.get("_pool").filter(func(z: Node) -> bool: return z.net_active)
	var root := get_tree().root
	var kinds := {"nothing": []}
	for k: String in ["Paving", "Terrain", "Buildings"]:
		kinds[k] = root.find_children(k, "StaticBody3D", true, false)
	for left_out: String in ["nothing", "Paving", "Terrain", "Buildings", "zombies", "nothing", "hidden body"]:
		await get_tree().create_timer(0.6).timeout
		for z: Node in pool:
			z.set_physics_process(false)
		var masks := {}
		for b: StaticBody3D in kinds.get(left_out, []):
			masks[b] = b.collision_layer
			b.collision_layer = 0
		for z: CharacterBody3D in pool:
			if left_out == "zombies":
				masks[z] = z.collision_mask
				z.collision_mask = 1
			elif left_out == "hidden body":
				z.remove_child(z.body)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var at := Time.get_ticks_usec()
		var slides := 0
		for z: CharacterBody3D in pool:
			z.velocity = -z.global_basis.z * 2.0
			z.move_and_slide()
			slides += z.get_slide_collision_count()
		var moved := Time.get_ticks_usec() - at
		at = Time.get_ticks_usec()
		for z: CharacterBody3D in pool:
			z.rotation.y += 0.01
		_b.lines.append("  step of %d without %s: %.2f ms (%d contacts, %d on the floor), turn %.2f ms" % [pool.size(), left_out, moved / 1000.0, slides,
			pool.filter(func(z: CharacterBody3D) -> bool: return z.is_on_floor()).size(), (Time.get_ticks_usec() - at) / 1000.0])
		for b: CollisionObject3D in masks:
			if b is StaticBody3D:
				b.collision_layer = masks[b]
			else:
				b.collision_mask = masks[b]
		for z: Node in pool:
			if left_out == "hidden body":
				z.add_child(z.body)
			z.set_physics_process(true)


# Frame time, and how much of it is the scripts' _process, for 2 s; vsync off so that the real time shows.
func _rates(label: String) -> void:
	await get_tree().create_timer(1.0).timeout
	var was := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var cap := Engine.max_fps
	Engine.max_fps = 0
	await get_tree().create_timer(0.5).timeout
	var t := Time.get_ticks_usec()
	var phys := 0.0
	var ticks := Engine.get_physics_frames()
	for i in 150:
		await get_tree().process_frame
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_b.lines.append("RATE %s, no vsync: frame %.2f ms, worst tick of the second %.2f ms, %d ticks in 150 frames" % [label, (Time.get_ticks_usec() - t) / 150000.0, phys / 150.0, Engine.get_physics_frames() - ticks])
	DisplayServer.window_set_vsync_mode(was)
	Engine.max_fps = cap
