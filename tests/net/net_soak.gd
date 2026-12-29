# NetSoak - D-221 N: does co-op leak or break over time? A guest joins, plays 15 s and leaves, three times; then one stays for --seconds=120 while twenty enemies
# are killed and woken again all the time, people run between two places 400 m apart, fire and get shoved. Every 15 s: objects, nodes, memory of both copies.
# Script errors are in net_soak_log_guest.txt and the console. Writes tests/_look/net_soak_host.txt / _guest.txt; headless, NetYard.
# Depends on: LagPeer, NetYard.
extends Node

const PORT := 24619
const TYPES := ["zombie_shambler", "zombie_runner", "zombie_spitter", "zombie_bloater", "zombie_riot", "zombie_brute"]
var _client := false
var _sec := 120.0
var _yard: Node
var _peer: MultiplayerPeer
var _log := PackedStringArray()
var _left := 0.0
var _kills := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_client = _client or a == "--client"
		if a.begins_with("--seconds="):
			_sec = float(a.trim_prefix("--seconds="))
	_yard = load("res://tests/net/net_yard.gd").new()
	add_child(_yard)
	_yard.build()
	var enet := ENetMultiplayerPeer.new()
	if _client:
		enet.create_client("127.0.0.1", PORT)
	else:
		enet.create_server(PORT, 6)
	_peer = load("res://tests/net/lag_peer.gd").new().setup(enet, 80.0, 30.0, 0.02)
	multiplayer.multiplayer_peer = _peer
	if _client:
		multiplayer.server_disconnected.connect(func() -> void: get_tree().quit())
		get_tree().create_timer(_sec).timeout.connect(func() -> void:
			_note("leaving")
			get_tree().quit())
		_notes()
		return
	_body(1)
	multiplayer.peer_connected.connect(_body)
	multiplayer.peer_disconnected.connect(func(id: int) -> void:
		if _yard.player(id):
			_yard.player(id).queue_free())
	_notes()
	for i in 20:
		_wake(i)
	for run: float in [15.0, 15.0, 15.0, _sec]:
		var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path("res://tests/_look/net_soak_log_guest.txt"),
			scene_file_path, "--", "--client", "--seconds=%d" % (run + 8)])
		while OS.is_process_running(pid):
			await get_tree().create_timer(0.5).timeout
		_note("a guest has left after %d s; %d kills" % [run, _kills])
	_note("end")
	get_tree().quit()


func _body(id: int) -> void:
	var p: Node = _yard.spawn_player(id, Vector3(4 if id > 1 else 0, 0, 0))
	p.health.max_health = 1e6
	p.health.current = 1e6


func _wake(i: int) -> void:
	var ps: Array = _yard.players.get_children()
	var p: Node3D = ps[i % ps.size()]
	var a := _rng.randf() * TAU
	_yard.wake(i, TYPES[_rng.randi() % TYPES.size()], p.global_position + Vector3(sin(a), 0.02, cos(a)) * _rng.randf_range(10.0, 30.0)).hear(p.global_position)


func _physics_process(delta: float) -> void:
	var me: Node = get_tree().get_first_node_in_group("local_player")
	if me:
		me.bot_move = Vector2(0, -1)
		me.bot_turn = 0.4
		me.bot_flags = WeaponHolder.FLAG_FIRE if Engine.get_physics_frames() % 40 < 10 else 0
	_left -= delta
	if _client or _left > 0.0:
		return
	_left = 0.4
	var i := _rng.randi() % 20
	var z: Node = _yard.get_node("Zombies/Zombie%d" % i)
	if z.net_active and not z.health.is_dead():
		z.health.apply_damage(1e7, 1)
		_kills += 1
	for k in 20:
		if not _yard.get_node("Zombies/Zombie%d" % k).net_active:
			_wake(k)
			break
	if _rng.randf() < 0.03:
		var ps: Array = _yard.players.get_children()
		(ps[_rng.randi() % ps.size()] as Node3D).global_position = Vector3(400.0 * (_rng.randi() % 2), 0, 0)


func _notes() -> void:
	while true:
		await get_tree().create_timer(15.0).timeout
		_note("")


func _note(t: String) -> void:
	t = "%4d s  objects %d, nodes %d, orphans %d, memory %.1f MB, waiting packets %d  %s" % [Time.get_ticks_msec() / 1000, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, _peer._wait.size(), t]
	print(t)
	_log.append(t)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/net_soak_%s.txt" % ("guest" if _client else "host"), FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
