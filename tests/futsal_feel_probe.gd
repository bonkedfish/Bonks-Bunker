# FutsalFeelProbe - D-226 how soon you see on your own screen what you did to the ball: as the host, and as a guest with 80 ms ping (two copies of the game, LagPeer).
# Presses the real intent flags and measures until the DRAWN ball reacts: a tapped pass, a held shot let go, a 90 degree turn while dribbling, a push; also how
# much the drawn ball jumps between two frames and how big the host's corrections were. Writes tests/_look/futsal_feel_<host|guest>.txt.
# Usage: futsal_feel_probe.tscn -- [--solo]   (without --solo: a guest is started too and measures). Depends on: FutsalYard, LagPeer.
extends Node

const PORT := 24656
var yard: FutsalYard
var g: FutsalMatch
var out := PackedStringArray()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var client := "--client" in args
	yard = FutsalYard.new()
	add_child(yard)
	yard.make()
	g = yard.game
	var enet := ENetMultiplayerPeer.new()
	if client:
		enet.create_client("127.0.0.1", PORT)
	else:
		enet.create_server(PORT, 6)
	multiplayer.multiplayer_peer = LagPeer.new().setup(enet, 40.0, 8.0, 0.01)
	if not client:
		yard.spawn_player(1, Vector3(6, 0.05, -8))
		multiplayer.peer_connected.connect(func(id: int) -> void: yard.spawn_player(id, Vector3(0, 0.05, -8)))
		if not "--solo" in args:
			OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file",
				ProjectSettings.globalize_path("res://tests/_look/futsal_feel_client.txt"), scene_file_path, "--", "--client"])
			multiplayer.peer_disconnected.connect(func(_id: int) -> void: get_tree().quit())
			await get_tree().create_timer(80.0).timeout
			get_tree().quit()
			return
	var me: Node3D = null
	while me == null:
		await get_tree().create_timer(0.3).timeout
		me = get_tree().get_first_node_in_group("local_player")
	await get_tree().create_timer(2.0).timeout
	setup.rpc_id(1)
	await get_tree().create_timer(1.0).timeout
	var tag := "guest, 80 ms ping" if client else "host"
	var sums := {}
	for rep in 4:
		for what: String in ["pass", "shot", "turn", "push"]:
			me.bot_move = Vector2.ZERO
			me.bot_flags = 0
			await get_tree().create_timer(0.4).timeout  # his last keys are still on their way
			setup.rpc_id(1)
			await get_tree().create_timer(0.8).timeout
			me.yaw = PI
			me.pitch = -0.1
			me.bot_move = Vector2(0, -1) if what != "shot" else Vector2.ZERO
			await get_tree().create_timer(0.9).timeout
			var jump := 0.0
			var last := g.shown_ball
			var lv := Vector3.ZERO
			var t0 := 0
			match what:
				"pass":
					me.bot_flags = 4096
					await _ticks(4)
					me.bot_flags = 0
				"shot":
					me.bot_flags = 2048
					await _ticks(24)
					me.bot_flags = 0
				"turn":
					me.bot_move = Vector2(1, 0)
				"push":
					me.bot_flags = 512
			t0 = Time.get_ticks_usec()
			last = g.shown_ball
			var tl := t0
			var seen := -1.0
			while Time.get_ticks_usec() - t0 < 900000:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				var dt := (now - tl) / 1000000.0
				if dt < 0.0005:
					continue
				var v := (g.shown_ball - last) / dt
				last = g.shown_ball
				tl = now
				var hit := false
				match what:
					"pass", "push":
						hit = v.z > 7.2
					"shot":
						hit = v.z > 8.0
					"turn":
						hit = absf(v.x) > 1.2 and absf(v.x) > absf(v.z) * 0.5
				if hit and seen < 0.0:
					seen = (now - t0) / 1000.0
					break
			sums[what] = (sums.get(what, []) as Array) + [snappedf(seen, 0.1)]
	for what: String in sums:
		out.append("%s: %s seen after %s ms" % [tag, what, sums[what]])
	# steadiness while dribbling
	setup.rpc_id(1)
	await get_tree().create_timer(0.8).timeout
	me.bot_move = Vector2(0, -1)
	await get_tree().create_timer(0.6).timeout
	var last2 := g.shown_ball
	var far := 0.0
	var back := 0
	for k in 120:
		await get_tree().process_frame
		var d := g.shown_ball - last2
		last2 = g.shown_ball
		far = maxf(far, d.length())
		if d.z < -0.004:
			back += 1
	out.append("%s: dribbling straight, biggest step of the drawn ball in one frame %.3f m, frames it went backwards %d of 120" % [tag, far, back])
	if g.fore:
		out.append("%s: biggest correction by the host %.3f m" % [tag, g.fore.worst])
	print("\n".join(out))
	FileAccess.open("res://tests/_look/futsal_feel_%s.txt" % ("guest" if client else "host"), FileAccess.WRITE).store_string("\n".join(out) + "\n")
	get_tree().quit()


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


@rpc("any_peer", "call_local", "reliable")
func setup() -> void:
	var peer := multiplayer.get_remote_sender_id()
	if peer == 0:
		peer = 1
	if not g.has_player(peer):
		yard.join(peer, 0)
	yard.alone([0], Vector2(0, -7.4))
	yard.put(0, Vector2(0, -8))
