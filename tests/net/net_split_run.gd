# NetSplitRun - D-221 N: what co-op costs and how smooth it looks; started by net_split_probe.tscn (run that one). The host copy starts --players=2 minus one
# guests on this PC over ENet with an injected 80 ms +- 30 ms / 2 % loss each way (no lobby, no internet), wakes 40 zombies and measures
#   near (everybody together), apart (each guest 400 m further out) and firing: bytes and packets a second, CPU, evenness of movement.
# With the full map it runs scenes/main.tscn, else (or with --yard) the NetYard. Every step is a line in tests/_look/net_split_run_<who>.txt, every wait has a
# time-out and says what it waited for. The helpers are preloaded by path: no class cache (no --import) needed.
# Depends on: LagPeer, SmoothMeter, NetYard, Net autoload (main.tscn only).
extends Node

const LagPeerScript := preload("res://tests/net/lag_peer.gd")
const SmoothMeterScript := preload("res://tests/net/smooth_meter.gd")
const StepMeterScript := preload("res://tests/net/step_meter.gd")
const SELF := "res://tests/net/net_split_run.tscn"
const PORT := 24610
const OUT := "res://tests/_look/net_split_run_%s.txt"
var ZOMBIES := 40  # --zombies=
const PHASES := ["near", "apart", "firing"]

var _t0 := Time.get_ticks_msec()
var _client := false
var _n := 2
var _index := 0
var _sec := 12.0
var _yard: Node
var _main: Node
var _peer: MultiplayerPeer
var _log := PackedStringArray()
var _phase := ""
var _zoms := SmoothMeterScript.new()
var _mates := SmoothMeterScript.new()
var _own := SmoothMeterScript.new()
var _steps := StepMeterScript.new()
var _phys := 0.0
var _frame := 0.0
var _worst := 0.0
var _frames := 0
var _hurt := 0.0
var _hp := {}
var _t := 0.0
var _ready_guests := {}


func _ready() -> void:
	var delay := 80.0
	var jitter := 30.0
	var loss := 0.02
	var yard := not FileAccess.file_exists("res://addons/tube/tube_client.gd") or not DirAccess.dir_exists_absolute("res://world/generated/cells")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--client="):
			_client = true
			_index = int(a.trim_prefix("--client="))
		elif a.begins_with("--players="):
			_n = clampi(int(a.trim_prefix("--players=")), 2, 6)
		elif a.begins_with("--seconds="):
			_sec = float(a.trim_prefix("--seconds="))
		elif a.begins_with("--zombies="):
			ZOMBIES = int(a.trim_prefix("--zombies="))
		elif a == "--yard":
			yard = true
		elif a == "--main":  # the full Main although this copy has no map (cloud check of the way in)
			yard = false
		elif a == "--clean":
			delay = 0.0
			jitter = 0.0
			loss = 0.0
	_say("%s starting on %s: %d players, %d zombies, %s, one way %d ms +- %d, loss %d %%" % ["guest" if _client else "host", RenderingServer.get_video_adapter_name(), _n, ZOMBIES,
		"yard" if yard else "main.tscn", delay, jitter, roundi(loss * 100.0)])
	var pf := FileAccess.open("res://tests/_look/net_split_run_pid%d.txt" % _index, FileAccess.WRITE)
	pf.store_string(str(OS.get_process_id()))
	pf.close()
	get_tree().create_timer(720.0).timeout.connect(func() -> void:
		_say("gave up after 720 s")
		get_tree().quit())
	get_window().title = "NET PROBE " + ("GUEST %d" % _index if _client else "HOST")
	await get_tree().process_frame
	if yard:
		_yard = load("res://tests/net/net_yard.gd").new()
		add_child(_yard)
		_yard.build()
		_main = _yard
	else:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_say("main.tscn read")
		_main = packed.instantiate()
		_say("main.tscn made")
		add_child(_main)
		_say("main.tscn in the tree")
		for i in 3:
			await get_tree().process_frame
	_steps.attach(_main)
	_say("first frames drawn")
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_client("127.0.0.1", PORT) if _client else enet.create_server(PORT, 6)
	_say("ENet %s: %s" % ["guest" if _client else "server", error_string(err)])
	enet.peer_connected.connect(func(id: int) -> void:
		enet.get_peer(id).set_timeout(0, 90000, 180000)  # a copy that loads its map stands still for longer than ENet waits
		_say("peer %d connected" % id))
	enet.peer_disconnected.connect(func(id: int) -> void: _say("peer %d disconnected" % id))
	_peer = LagPeerScript.new().setup(enet, delay, jitter, loss)
	multiplayer.multiplayer_peer = _peer
	if _client:
		multiplayer.server_disconnected.connect(func() -> void:
			_say("the host is gone: bye")
			get_tree().quit())
		if not await _until("the connection to the host", func() -> bool: return _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 60.0):
			get_tree().quit()
			return
	if yard:
		if not _client:
			_yard.spawn_player(1, Vector3.ZERO)
			multiplayer.peer_connected.connect(func(id: int) -> void: _yard.spawn_player(id, Vector3(3.0 * _guests().size() + 3.0, 0, 0)))
	else:  # as Main's own buttons do, without the lobby
		if not _client:
			_main.world_picker.choose_new("zz net probe")
			_say("world opened: %s" % _main.saves.host_open_world(_main.world_picker.selected_slug(), _main.world_picker.new_world_name()))
		get_tree().root.get_node("Net").session_started.emit()
		_say("session started (start menu gone: %s)" % (not _main.menu.visible))
	await _until("my own body", func() -> bool: return _me() != null, 120.0)
	if not yard:
		await _through_creator()
	if _client:
		await _until("the map round me", _settled, 180.0)
		_say("ready")
		_guest_ready.rpc_id(1)
		return
	for i in range(1, _n):
		var args := ["--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path("res://tests/_look/net_split_log_guest%d.txt" % i),
			SELF, "--", "--client=%d" % i, "--players=%d" % _n]
		for a in OS.get_cmdline_user_args():
			if a in ["--yard", "--clean", "--main"]:
				args.append(a)
		if DisplayServer.get_name() == "headless":
			args.push_front("--headless")
		_say("guest copy %d started, process %d" % [i, OS.create_process(OS.get_executable_path(), args)])
	await _host_run()


func _me() -> Node3D:
	for p: Node3D in _players():
		if p.is_local:
			return p
	return null


# The name prompt / character creator that opens for a new character.
func _through_creator() -> void:
	var prompt := func() -> Control: return get_tree().get_first_node_in_group("name_prompt") as Control
	if await _until("the character creator", func() -> bool: return prompt.call() != null and prompt.call().visible, 60.0):
		await get_tree().create_timer(1.0).timeout
		prompt.call().submit("Probe %d" % _index)
		await _until("my name '%s'" % ("Probe %d" % _index), func() -> bool: return _me().net_name != "", 30.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _settled() -> bool:
	var w := get_tree().get_first_node_in_group("world_streamer")
	return w == null or _me() == null or bool(w.settled_at(_me().global_position))


func _until(what: String, done: Callable, limit_s: float) -> bool:
	var from := Time.get_ticks_msec()
	while not done.call():
		if Time.get_ticks_msec() - from > limit_s * 1000.0:
			_say("TIME-OUT after %.0f s waiting for %s" % [limit_s, what])
			return false
		await get_tree().create_timer(0.1).timeout
	_say("%s: after %.1f s" % [what, (Time.get_ticks_msec() - from) / 1000.0])
	return true


@rpc("any_peer", "call_remote", "reliable")
func _guest_ready() -> void:
	_ready_guests[multiplayer.get_remote_sender_id()] = true


func _guests() -> Array:
	return _players().filter(func(p: Node) -> bool: return p.peer_id > 1)


func _players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p: Node) -> bool: return "is_local" in p)


func _host_run() -> void:
	if not await _until("%d guest(s) with a body" % (_n - 1), func() -> bool: return _guests().size() >= _n - 1, 240.0):
		await _bye()
		return
	await _until("%d guest(s) ready" % (_n - 1), func() -> bool: return _ready_guests.size() >= _n - 1, 240.0)
	await get_tree().create_timer(2.0).timeout
	var home: Vector3 = _me().global_position
	if not _yard:  # an open field: the stadium
		var lm := _main.get_node_or_null("Landmarks/cope_stadium") as Node3D
		home = lm.global_position if lm else home + Vector3(60, 0, 0)
		_say("measuring at %s (%s)" % [home, "cope_stadium" if lm else "near the start"])
	for ph: String in PHASES:
		var ps := _players()
		for i in ps.size():
			var at := home + (Vector3(400.0 * i, 0, 0) if ph == "apart" else Vector3(3.0 * i, 0, 0))
			_place(ps[i], at)
		await get_tree().create_timer(1.0).timeout
		if not _yard:
			await _until("[%s] the map on the host" % ph, _settled, 90.0)
			await get_tree().create_timer(8.0).timeout  # and on the guests
			for i in ps.size():
				_place(ps[i], home + (Vector3(400.0 * i, 0, 0) if ph == "apart" else Vector3(3.0 * i, 0, 0)))
		_wake(ps)
		_say("[%s] %d zombies awake" % [ph, _main.get_node("Zombies").get_children().filter(func(z: Node) -> bool: return z.net_active).size()])
		_begin.rpc(ph)
		await get_tree().create_timer(3.0).timeout
		_clear()
		_peer.reset_counts()
		_phase = ph
		await get_tree().create_timer(_sec).timeout
		_phase = ""
		_say("[%s] host out %.1f KB/s in %.0f packets/s (reliable %.1f KB/s, %.0f/s), in %.1f KB/s in %.0f packets/s, biggest %d bytes" % [ph, _peer.bytes_out / _sec / 1024.0, _peer.packets_out / _sec,
			_peer.out_reliable_bytes / _sec / 1024.0, _peer.out_reliable / _sec, _peer.bytes_in / _sec / 1024.0, _peer.packets_in / _sec, _peer.biggest])
		_say("[%s] worst physics step of each second %.2f ms, frame %.2f ms (worst %.0f), players lost %.0f health; zombies %s; guests on the host %s" % [ph, _phys / _frames, _frame / _frames, _worst, _hurt, _zoms.text(), _mates.text()])
		_say("[%s] %s" % [ph, _steps.text()])
		var net := _main.get_node_or_null("NetClock/State/Enemies")
		if net:
			_say("[%s] enemies run per PC: %s; clock delay on the guests' side of the host %s" % [ph, net.runners(), net._state.clocks.values().map(func(c: RefCounted) -> float: return snappedf(c.delay, 0.001))])
		_end.rpc(ph)
		await get_tree().create_timer(1.0).timeout
	await _bye()


func _bye() -> void:
	_say("end")
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _place(p: Node3D, at: Vector3) -> void:
	if not _yard:
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 150.0, at + Vector3.DOWN * 150.0, 1)
		var h := p.get_world_3d().direct_space_state.intersect_ray(q)
		at = (h.position if not h.is_empty() else at) + Vector3.UP * 0.2
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.health.max_health = 100000.0
	p.health.current = 100000.0


# 40 zombies shared between the players, 12-30 m off, already hunting.
func _wake(ps: Array) -> void:
	var pool: Node = _main.get_node("Zombies")
	var types := ["zombie_shambler", "zombie_runner", "zombie_shambler", "zombie_riot"]
	for i in ZOMBIES:
		var z: Node = pool.get_node_or_null("Zombie%d" % i)
		if z == null:
			break
		var p: Node3D = ps[i % ps.size()]
		var a := TAU * i / ZOMBIES
		if z.net_active:
			z.deactivate()
		z.net_enemy = types[i % 4]
		z.activate(p.global_position + Vector3(sin(a), 0.02, cos(a)) * (12.0 + i % 5 * 4.0))
		z.health.max_health = 1000000.0
		z.health.current = 1000000.0
		z.hear(p.global_position)


func _clear() -> void:
	_zoms = SmoothMeterScript.new()
	_mates = SmoothMeterScript.new()
	_own = SmoothMeterScript.new()
	_steps.clear()
	_phys = 0.0
	_frame = 0.0
	_worst = 0.0
	_frames = 0
	_hurt = 0.0


@rpc("authority", "call_local", "reliable")
func _begin(ph: String) -> void:
	_drive(ph)
	if _client:
		_clear()
		await get_tree().create_timer(3.0).timeout
		_clear()
		_peer.reset_counts()
		_t = 0.0
		_phase = ph


@rpc("authority", "call_local", "reliable")
func _end(ph: String) -> void:
	if _client:
		_phase = ""
		_say("client %d [%s] out %.1f KB/s in %.0f packets/s, in %.1f KB/s in %.0f packets/s; worst physics step of each second %.2f ms, frame %.2f ms (worst %.0f)" % [_index, ph, _peer.bytes_out / _t / 1024.0, _peer.packets_out / _t,
			_peer.bytes_in / _t / 1024.0, _peer.packets_in / _t, _phys / _frames, _frame / _frames, _worst])
		_say("client %d [%s] %s" % [_index, ph, _steps.text()])
		_say("client %d [%s] own body %s" % [_index, ph, _own.text()])
		_say("client %d [%s] other players %s" % [_index, ph, _mates.text()])
		_say("client %d [%s] zombies %s" % [_index, ph, _zoms.text()])


# Everybody jogs in a wide circle; the last phase also fires.
func _drive(ph: String) -> void:
	for p: Node in _players():
		if p.is_local and "bot_move" in p:
			p.bot_move = Vector2(0, -1)
			p.bot_turn = 0.25
			p.bot_flags = WeaponHolder.FLAG_FIRE if ph == "firing" else 0
	if not _yard:
		Input.action_release("fire")
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		Input.action_press("move_forward")
		if ph == "firing":
			Input.action_press("fire")
		else:
			Input.action_release("fire")


func _physics_process(delta: float) -> void:
	if _phase == "":
		return
	var me: Node3D = null
	for p: Node3D in _players():
		if p.is_local:
			me = p
			_own.see(0, p.global_position)
			if not _yard:
				p.yaw = wrapf(p.yaw + 0.25 * delta, -PI, PI)
		else:
			_mates.see(p.peer_id, p.global_position)
		if not _client:
			_hurt += maxf(float(_hp.get(p, p.health.current)) - p.health.current, 0.0)
			_hp[p] = p.health.current
	if me == null:
		return
	for z: Node3D in _main.get_node("Zombies").get_children():
		if z.net_active and z.global_position.distance_squared_to(me.global_position) < 3600.0:
			_zoms.see(str(z.name).to_int(), z.global_position)
		else:
			_zoms.forget(str(z.name).to_int())


func _process(delta: float) -> void:
	if _phase == "":
		return
	_t += delta
	_frames += 1
	_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_frame += delta * 1000.0
	_worst = maxf(_worst, delta * 1000.0)


func _say(t: String) -> void:
	t = "%6.1f s  %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, t]
	print(t)
	_log.append(t)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open(OUT % ("guest%d" % _index if _client else "host"), FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log) + "\n")
