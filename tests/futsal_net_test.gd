# FutsalNetTest - D-226 futsal on two PCs: two copies of the game (headless is fine) over ENet with 40 ms +- 10 ms and 1 % loss each way (80 ms ping). The guest
# joins at the gate through the real request, is put on his kick-off spot, plays 40 s against bots with scripted keys: what he sees of the others is what the
# host had at that moment, nothing jumps, corrections of his own ball stay small; he scores alone and the host counts it; the bytes a second; he leaves and a
# bot has his place, his body is his own again. Writes tests/_look/futsal_net_test.txt, last line "N failure(s)". Depends on: FutsalYard, LagPeer.
extends Node

const PORT := 24657

var client := false
var yard: FutsalYard
var g: FutsalMatch
var peer: LagPeer
var out := PackedStringArray()
var fails := 0
var reply: Variant = null
var _seen := {}          # guest: what he drew, by host tick
var _fixes := PackedFloat32Array()
var _ball_steps := PackedFloat32Array()
var _bot_steps := PackedFloat32Array()
var _rec := false
var _big := 0
var _last_ball := Vector3.INF
var _last_p: Array = []
var _host_at := {}       # host: tick -> [ball, positions]


func ok(cond: bool, what: String) -> void:
	out.append(("PASS " if cond else "FAIL ") + what)
	print(out[-1])
	fails += 0 if cond else 1


func _ready() -> void:
	client = "--client" in OS.get_cmdline_user_args()
	process_priority = 200000
	yard = FutsalYard.new()
	add_child(yard)
	yard.make()
	g = yard.game
	var enet := ENetMultiplayerPeer.new()
	if client:
		enet.create_client("127.0.0.1", PORT)
	else:
		enet.create_server(PORT, 6)
	peer = LagPeer.new().setup(enet, 40.0, 10.0, 0.01)
	multiplayer.multiplayer_peer = peer
	if client:
		multiplayer.server_disconnected.connect(func() -> void: get_tree().quit())
		get_tree().create_timer(170.0).timeout.connect(func() -> void: get_tree().quit())
		return
	yard.spawn_player(1, Vector3(9, 0.05, 25))
	multiplayer.peer_connected.connect(func(id: int) -> void: yard.spawn_player(id, Vector3(-9, 0.05, 25)))
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file",
		ProjectSettings.globalize_path("res://tests/_look/futsal_net_client.txt"), scene_file_path, "--", "--client"])
	await _host()
	out.append("%d failure(s)" % fails)
	print(out[-1])
	FileAccess.open("res://tests/_look/futsal_net_test.txt", FileAccess.WRITE).store_string("\n".join(out) + "\n")
	get_tree().quit()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _host() -> void:
	var guest: Node3D = null
	for i in 160:
		await wait(0.25)
		for p: Node in get_tree().get_nodes_in_group("players"):
			if p.peer_id > 1:
				guest = p
		if guest:
			break
	ok(guest != null, "guest connected")
	if guest == null:
		return
	var id: int = guest.peer_id
	await wait(3.0)
	do_it.rpc_id(id, "join")
	for i in 40:
		await wait(0.1)
		if g.has_player(id):
			break
	ok(g.has_player(id) and int(g.meta.peers[0]) == id, "he joins BLUE at the gate")
	await wait(float(g.t.match.start_delay) + 1.4)
	ok(g.s.phase == "kickoff", "the match begins (%s)" % g.s.phase)
	await _ask(id, "where")
	ok((reply as Vector3).distance_to(guest.global_position) < 0.15 and guest.global_position.distance_to(g.to_global(Vector3(g.s.run[0].p.x, 0, g.s.run[0].p.y))) < 0.2,
		"both PCs have him on his kick-off spot (%.2f m apart)" % (reply as Vector3).distance_to(guest.global_position))
	do_it.rpc_id(id, "play")
	peer.reset_counts()
	var t0 := Time.get_ticks_msec()
	var clock: NetClock = get_tree().get_first_node_in_group("net_clock")
	while Time.get_ticks_msec() - t0 < 40000:
		await get_tree().physics_frame
		var ps := PackedVector2Array()
		for r in g.s.run:
			ps.append(r.p)
		_host_at[clock.tick] = [g.s.ball.p, ps, g.s.phase]
	ok(peer.bytes_out / 40.0 < 14000.0, "the host sends him %.1f KB a second, the biggest packet %d bytes" % [peer.bytes_out / 40960.0, peer.biggest])
	do_it.rpc_id(id, "stop")
	await wait(0.5)
	await _ask(id, "seen")
	var r1: Dictionary = reply
	var worst := 0.0
	var sum := 0.0
	var n := 0
	for tick: int in r1.seen:
		if not (_host_at.has(tick) and _host_at.has(tick + 1)) or _host_at[tick][2] != "play":
			continue
		for i in range(1, 6):
			var d: float = (_host_at[tick][1][i] as Vector2).distance_to(r1.seen[tick][i])
			sum += d
			worst = maxf(worst, d)
			n += 1
	ok(n > 200 and sum / maxi(n, 1) < 0.06 and worst < 0.8, "he sees the others where they were: %.3f m off on average, %.2f m at worst (%d looks)" % [sum / maxi(n, 1), worst, n])
	ok(r1.bot_step < 0.42, "no player jumps in his picture (biggest step %.2f m in 1/60 s)" % r1.bot_step)
	ok(r1.fix95 < 0.6 or r1.fixes < 30, "while he has the ball the host corrects it by %.3f m (half of the time less), 95 %% under %.3f m (%d looks)" % [r1.fix50, r1.fix95, r1.fixes])
	ok(r1.big < 40, "somebody else played a ball he was near: %d corrections over half a metre in 40 s, worked off softly" % r1.big)
	out.append("     drawn ball: biggest step in 1/60 s %.2f m (a 29 m/s shot makes 0.48)" % r1.ball_step)
	# alone in front of goal
	for i in range(1, 6):
		g.s.run[i].peer = 99
		g.s.run[i].reset(Vector2(-11, -18 + i), 0.0)
	g.s.phase = "play"
	g.s.clock = 200.0
	g.s.score = [0, 0]
	g.s.golden = false
	g.s.last_team = -1
	g.s.ball.put(Vector3(0, 0.105, 12.6))
	g.s.owner = -1
	yard.put(0, Vector2(0, 12))
	do_it.rpc_id(id, "score")
	await wait(3.0)
	ok(int(g.s.score[0]) == 1 and g.s.scorer == 0, "he shoots alone at the goal: %d - %d on the host" % g.s.score)
	await _ask(id, "score")
	ok(reply == [1, 0], "... and on his PC %s" % [reply])
	do_it.rpc_id(id, "leave")
	await wait(1.0)
	await _ask(id, "body")
	ok(not g.has_player(id) and g.s.run[0].peer == 0 and reply == [false, false, true], "he leaves: a bot has his place, camera and clothes are his own again %s" % [reply])


func _ask(id: int, what: String) -> void:
	reply = null
	ask.rpc_id(id, what)
	for i in 80:
		await wait(0.05)
		if reply != null:
			return


@rpc("any_peer", "reliable")
func answer(v: Variant) -> void:
	reply = v


@rpc("authority", "reliable")
func ask(what: String) -> void:
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	match what:
		"where":
			answer.rpc_id(1, me.global_position)
		"score":
			answer.rpc_id(1, g.s.score)
		"body":
			answer.rpc_id(1, [g.cam != null, me.sport.mode == "futsal", me.body.find_child("kit_cloth", true, false) == null])
		"seen":
			_fixes.sort()
			_ball_steps.sort()
			_bot_steps.sort()
			answer.rpc_id(1, {"seen": _seen, "bot_step": _bot_steps[-1], "ball_step": _ball_steps[-1], "fix50": _fixes[_fixes.size() / 2], "fix95": _fixes[int(_fixes.size() * 0.95)], "fixes": _fixes.size(), "big": _big})


@rpc("authority", "reliable")
func do_it(what: String) -> void:
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	match what:
		"join":
			g.request_use.rpc_id(1, 0)
		"leave":
			g.request_use.rpc_id(1, 0)
		"play":
			_rec = true
			_keys()
		"stop":
			_rec = false
		"score":
			await wait(0.6)
			me.yaw = PI
			me.pitch = -0.1
			me.bot_flags = 2048
			await wait(0.35)
			me.bot_flags = 0


# Runs after the ball, now and then a key.
func _keys() -> void:
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	while _rec:
		var to := g.to_global(Vector3(g.shown_ball.x, 0, g.shown_ball.z)) - me.global_position
		var goal := g.to_global(Vector3(0, 0, 20)) - me.global_position
		var way := goal if g.shown_owner == 0 else to
		me.yaw = lerp_angle(me.yaw, atan2(-way.x, -way.z), 0.4)
		me.pitch = -0.1
		me.bot_move = Vector2(0, -1)
		me.bot_flags = [0, 2, 2, 0][rng.randi() % 4]
		if g.shown_owner == 0 and rng.randf() < 0.3:
			me.bot_flags = [2048, 4096, 512, 4 | 512][rng.randi() % 4]
		await wait(0.16)
	me.bot_move = Vector2.ZERO
	me.bot_flags = 0


func _process(delta: float) -> void:
	if not client or not _rec or g.fore == null or g.film.count == 0:
		return
	var tick := g._view_tick()
	var ps := PackedVector2Array()
	for r in g.shown:
		ps.append(r.p)
	if absf(tick - roundf(tick)) < 0.12 and g.s.phase == "play" and not g.replay.running():
		_seen[int(roundf(tick))] = ps
	if _last_ball != Vector3.INF and g.s.phase == "play" and not g.replay.running() and delta > 0.004:
		_ball_steps.append(g.shown_ball.distance_to(_last_ball) / delta / 60.0)
		for i in range(1, 6):
			var d: float = (_last_p[i] as Vector2).distance_to(ps[i])
			if d < 3.0:
				_bot_steps.append(d / delta / 60.0)
	_last_ball = g.shown_ball if g.s.phase == "play" and not g.replay.running() else Vector3.INF
	_last_p = Array(ps)
	if g.s.phase == "play":
		if g.fore.worst_own > 0.0:
			_fixes.append(g.fore.worst_own)
		_big += 1 if g.fore.worst > 0.5 else 0
	g.fore.worst = 0.0
	g.fore.worst_own = 0.0
