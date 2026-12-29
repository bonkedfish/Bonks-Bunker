# NetBikeTest - D-223: two copies of the game (headless) over ENet with 80 ms +- 30 ms and 2 % loss each way, in the NetYard, both riding. The guest draws the host's bike at 144
# frames a second as smoothly as the bike itself moves (lean, place); the guest's own bike stays where the host has it; surfaces, getting on and off and the riders'
# hands and feet are the same on both. 1 minute. Writes tests/_look/net_bike_test.txt, last line "N failure(s)". Depends on: LagPeer, NetYard, BikeRider.
extends Node

const PORT := 24631

var _client := false
var _yard: NetYard
var _log := PackedStringArray()
var _fails := 0
var _reply: Variant = null
var _seen := {}


class Eye extends Node:  # sees everything as it is drawn: after everybody's _process
	signal drawn

	func _init() -> void:
		process_priority = 1000

	func _process(_delta: float) -> void:
		drawn.emit()


func ok(what: String, good: bool) -> void:
	_fails += 0 if good else 1
	_say(("PASS " if good else "FAIL ") + what)


func _say(s: String) -> void:
	_log.append(s)
	print(s)
	var f := FileAccess.open("res://tests/_look/net_bike_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	_client = "--client" in OS.get_cmdline_user_args()
	Engine.max_fps = 144 if _client else 0
	_yard = NetYard.new()
	add_child(_yard)
	_yard.build()
	var enet := ENetMultiplayerPeer.new()
	if _client:
		enet.create_client("127.0.0.1", PORT)
		multiplayer.multiplayer_peer = LagPeer.new().setup(enet, 80.0, 30.0, 0.02)
		multiplayer.server_disconnected.connect(func() -> void: get_tree().quit())
		get_tree().create_timer(150.0).timeout.connect(func() -> void: get_tree().quit())
		return
	enet.create_server(PORT, 6)
	multiplayer.multiplayer_peer = LagPeer.new().setup(enet, 80.0, 30.0, 0.02)
	await _host()
	_say("%d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))


func _host() -> void:
	var me := _yard.spawn_player(1, Vector3.ZERO)
	multiplayer.peer_connected.connect(func(id: int) -> void: _yard.spawn_player(id, Vector3(30, 0, 0)))
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file",
		ProjectSettings.globalize_path("res://tests/_look/net_bike_test_client.txt"), scene_file_path, "--", "--client"])
	var guest: Node3D = null
	for i in 240:
		await _wait(0.25)
		for p: Node in get_tree().get_nodes_in_group("players"):
			if p.peer_id > 1:
				guest = p
		if guest:
			break
	ok("guest joined", guest != null)
	if guest == null:
		return
	var g: int = guest.peer_id
	await _wait(4.0)
	me.bike.host_mount("t1", {"model": "dirt_250", "scheme": 0, "fuel": 7.0, "pos": [0, 0.05, 0], "yaw": 0.0})
	guest.bike.host_mount("t2", {"model": "bagger_1700", "scheme": 1, "fuel": 20.0, "pos": [30, 0.05, 0], "yaw": 0.0})
	await _wait(0.5)
	_watch.rpc_id(g)
	_order.rpc_id(g, Vector2(0, -1), 0, 1, true)
	await _go(me, 1)
	var own := 0.0
	var last := INF
	var top := 0.0
	var i := 0
	while i < 60 * 14:  # side to side, now and then the brakes
		me.bot_move = Vector2(1.0 if (i / 72) % 2 == 0 else -1.0, 1.0 if i % 420 > 380 else -0.45)
		if i % 6 == 0:
			_order.rpc_id(g, Vector2(0.6 if (i / 90) % 2 == 0 else -0.6, -0.5), 0, 1, false)
		await get_tree().physics_frame
		i += 1
		var l: float = me.bike._s.lean
		if last != INF:
			own = maxf(own, absf(l - last))
		last = l
		top = maxf(top, absf(l))
	var seen: Dictionary = await _ask(g, "seen")
	ok("the guest saw the host lean %.0f deg (truth %.0f), biggest step %.2f deg per 1/60 s against the bike's own %.2f" % [rad_to_deg(seen.lean), rad_to_deg(top), rad_to_deg(seen.step), rad_to_deg(own)],
		seen.lean > top * 0.85 and seen.step <= maxf(own * 1.25, deg_to_rad(1.0)))
	ok("its place moved evenly: worst step %.2f x the mean of the steps round it, %d frames that stood still of %d" % [seen.uneven, seen.still, seen.frames], seen.uneven < 1.8 and seen.still < seen.frames * 0.02)
	ok("the body sat on it: worst reach of a hand or foot %.3f m" % seen.reach, seen.reach < 0.05)
	var truth: Vector3 = guest.global_position
	var his: Array = await _ask(g, "me")
	ok("the guest rides his bagger where the host has it: %.1f m apart at %.1f m/s, lean %.0f / %.0f deg" % [truth.distance_to(his[0]), his[1], rad_to_deg(his[2]), rad_to_deg(guest.bike._s.lean)],
		truth.distance_to(his[0]) < maxf(float(his[1]) * 0.55, 1.0) and his[1] > 4.0)
	_order.rpc_id(g, Vector2(0, 1), 4 if false else 0, 1, false)
	me.bot_move = Vector2(0, 1)
	await _wait(4.0)
	me.bot_move = Vector2.ZERO
	_order.rpc_id(g, Vector2.ZERO, 0, 0, false)
	await _wait(1.0)
	me.bike.host_dismount(false)
	await _wait(0.45)
	var off: Array = await _ask(g, "off")
	ok("he sees the host get off (%s), swinging his leg over" % [off], not off[0] and off[1])
	await _wait(1.0)
	off = await _ask(g, "off")
	ok("the host is off the bike on the guest's PC: riding %s, swinging off %s" % off, not off[0] and not off[1])


func _go(p: Node, gear: int) -> void:
	p.bot_flags = 2  # clutch
	await _wait(0.2)
	p.bike.want_gear = gear
	await _wait(0.2)
	p.bot_move = Vector2(0, -1)
	await _wait(0.2)
	p.bot_flags = 0
	await _wait(2.5)
	p.bot_flags = 2
	p.bot_move = Vector2.ZERO
	await _wait(0.1)
	p.bike.want_gear = gear + 1
	await _wait(0.15)
	p.bot_flags = 0


# --- the guest ------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _order(move: Vector2, flags: int, _gear: int, start: bool) -> void:
	var me: Node = _yard.player(multiplayer.get_unique_id())
	if start:
		_go(me, 1)
		return
	me.bot_move = move
	if flags >= 0 and me.bot_flags != 2:
		me.bot_flags = flags


@rpc("authority", "call_remote", "reliable")
func _watch() -> void:
	_seen = {"lean": 0.0, "step": 0.0, "uneven": 0.0, "still": 0, "frames": 0, "reach": 0.0}
	var p: Node3D = _yard.player(1)
	await _wait(3.5)
	var eye := Eye.new()
	add_child(eye)
	var last := 0.0
	var at := Vector3.INF
	var steps := PackedFloat32Array()
	while p.bike.mounted and is_inside_tree():
		await eye.drawn
		if not p.bike.mounted:
			break
		var d := get_process_delta_time()
		var l: float = p.bike._vis_lean
		if at != Vector3.INF:
			_seen.step = maxf(_seen.step, absf(l - last) / maxf(d * 60.0, 0.25))
			var speed := (p.global_position - at).length() / d
			steps.append(speed)
			if steps.size() > 15:
				steps.remove_at(0)
				var sum := 0.0
				for s in steps:
					sum += s
				var mean := sum / steps.size()
				if mean > 3.0:
					_seen.frames += 1
					_seen.uneven = maxf(_seen.uneven, steps[7] / mean)
					_seen.still += int(steps[7] < mean * 0.05)
		at = p.global_position
		last = l
		_seen.lean = maxf(_seen.lean, absf(l))
		_seen.reach = maxf(_seen.reach, p.body.ride_error)


@rpc("authority", "call_remote", "reliable")
func _question(what: String) -> void:
	var me: Node = _yard.player(multiplayer.get_unique_id())
	var host: Node = _yard.player(1)
	match what:
		"seen":
			_answer.rpc_id(1, _seen)
		"me":
			_answer.rpc_id(1, [me.global_position, me.bike._s.speed, me.bike._s.lean])
		"off":
			_answer.rpc_id(1, [host.bike.mounted, host.bike._left != null])


@rpc("any_peer", "call_remote", "reliable")
func _answer(v: Variant) -> void:
	_reply = v


func _ask(peer: int, what: String) -> Variant:
	_reply = null
	_question.rpc_id(peer, what)
	for i in 300:
		await get_tree().physics_frame
		if _reply != null:
			return _reply
	return {}
