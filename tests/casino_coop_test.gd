# CasinoCoopTest - D-202 two players at the Golden Loper Casino on one PC (like caps_coop_test: this scene hosts, then
# starts a second copy that joins through the real lobby). Steps:
#   1. the CLIENT buys 50 chips at the cage through its own requests - the host moves its caps to chips;
#   2. both sit at the hold'em table (host seat 0, client seat 3); the client acts through request_act on its turns;
#      two hands run with AI in the other seats; on the client, the host's hole cards stay hidden until a showdown
#      and its own are real cards; the client's seat stack on the host = its chips;
#   3. weapons: while seated both players' weapons are holstered for everyone (WeaponHolder net_mesh ""), and come
#      back when they stand up.
# Results: tests/_look/casino_coop_result.txt. Depends on: scenes/main.tscn, Net, the casino landmark.
extends Node

const OUT := "res://tests/_look"
const STEP_TIMEOUT := 20.0
const SPOT := Vector3(-214.7, 0.0, -1830.3)

var _role := "host"
var _code := ""
var _log := PackedStringArray()
var _main: Node
var _reports: Dictionary = {}
var _fails := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			_role = a.trim_prefix("--role=")
		elif a.begins_with("--code="):
			_code = a.trim_prefix("--code=")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	if _role == "client":
		get_window().title = "CASINO TEST CLIENT"
		_main.code_field.text = _code
		_main._on_join_pressed()
		await get_tree().create_timer(240.0).timeout
		get_tree().quit()
		return
	await _host_run()


func _table(cls: String) -> Node:
	for n in get_tree().get_nodes_in_group("casino_tables"):
		if (n.get_script() as Script).get_global_name() == cls:
			return n
	return null


func _host_run() -> void:
	get_window().title = "CASINO TEST HOST"
	_main.world_picker.choose_new("zz casino coop")
	_main._on_host_pressed()
	var t0 := Time.get_ticks_msec()
	while Net.lobby_code == "" and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().create_timer(0.5).timeout
	if Net.lobby_code == "":
		_check(false, "lobby created")
		await _finish()
		return
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	var prompt: Control = get_tree().get_first_node_in_group("name_prompt")
	if prompt and prompt.visible:
		prompt.submit("Host Tester")
	OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
		"res://tests/casino_coop_test.tscn", "--", "--role=client", "--code=" + Net.lobby_code])
	t0 = Time.get_ticks_msec()
	var client: Node3D = null
	while client == null and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().create_timer(0.5).timeout
		client = _client_body()
	_check(client != null, "client joined (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if client == null:
		await _finish()
		return
	var peer: int = client.peer_id
	await get_tree().create_timer(4.0).timeout
	await _ask(peer, 0, null)
	# Over to the casino (cells load around the host first).
	var hang := Time.get_ticks_msec()
	while Time.get_ticks_msec() - hang < 6000:  # held up there: landing at 60 m/s would kill him (D-220)
		_teleport(me, SPOT + Vector3(0, 200, -10))
		await get_tree().physics_frame
	var cage: Node3D = _table("ChipCage")
	var he: Node3D = _table("HoldemTable")
	if cage:
		_teleport(me, cage.to_global(cage._seat_points()[0]) + Vector3(0, 0.4, 0))
	_check(cage != null and he != null, "casino tables found")
	if cage == null or he == null:
		await _finish()
		return
	# 1. the client buys chips.
	client.inventory.host_add("bottle_cap", 80)
	me.inventory.host_add("bottle_cap", 80)
	cage.request_use(0)
	cage.request_trade("buy", 50)
	cage.request_use(0)
	_teleport(client, cage.to_global(cage._seat_points()[1]) + Vector3(0, 0.4, 0))
	await get_tree().create_timer(2.0).timeout
	var caps0: int = client.inventory.count("bottle_cap")
	await _ask(peer, 1, cage.get_path())
	await get_tree().create_timer(1.5).timeout
	_check(CasinoKit.chips(client) == 50 and client.inventory.count("bottle_cap") == caps0 - 50,
		"the client bought 50 chips (caps %d -> %d)" % [caps0, client.inventory.count("bottle_cap")])
	# 2. hold'em together.
	_teleport(me, he.to_global(he._seat_points()[0]) + Vector3(0, 0.4, 0))
	_teleport(client, he.to_global(he._seat_points()[3]) + Vector3(0, 0.4, 0))
	await get_tree().create_timer(2.0).timeout
	he.request_use(0)
	await _ask(peer, 2, he.get_path())  # the client sits at seat 3
	await get_tree().create_timer(1.0).timeout
	_check(he.peers[0] == 1 and he.peers[3] == peer, "both seated (seats %s)" % str(he.peers))
	await get_tree().create_timer(1.5).timeout
	_check(client.weapons.net_mesh == "" and me.weapons.net_mesh == "", "seated players' weapons holstered on the host ('%s' / '%s')" % [client.weapons.net_mesh, me.weapons.net_mesh])
	await _ask(peer, 4, null)  # client: host's weapon holstered there too
	var hands := 0
	var last := int(he._s.hand_no)
	t0 = Time.get_ticks_msec()
	var privacy_checked := false
	while hands < 3 and Time.get_ticks_msec() - t0 < 150000:
		await get_tree().create_timer(0.25).timeout
		if int(he._s.hand_no) != last:
			last = int(he._s.hand_no)
			hands += 1
		if int(he._s.to_act) == 0:
			var lg: Dictionary = HoldemRules.legal(he._s, 0)
			he.request_act("check" if bool(lg.can_check) else "call", 0)
		if not privacy_checked and str(he._s.phase) in ["preflop", "flop"] and bool(he._s.seats[0].in_hand) and bool(he._s.seats[3].in_hand):
			privacy_checked = true
			await _ask(peer, 3, he.get_path())  # client reports what it sees of seat 0 and its own seat
	_check(hands >= 3 and privacy_checked, "%d hands with both players and the AI (hidden-card check ran: %s)" % [hands, privacy_checked])
	_check(int(he._s.seats[3].stack) == CasinoKit.chips(client), "client's seat stack %d = its chips %d" % [int(he._s.seats[3].stack), CasinoKit.chips(client)])
	_say("table: " + str(he._s.msg))
	# 3. standing up gives the weapons back.
	he.request_use(0)
	await _ask(peer, 5, he.get_path())
	await get_tree().create_timer(2.0).timeout
	_check(me.weapons.net_mesh == "" and client.weapons.net_mesh == "" and me.weapons_away() and not me.busy_activity(),
		"D-221 house rules: standing in the casino, weapons still away ('%s' / '%s')" % [me.weapons.net_mesh, client.weapons.net_mesh])
	var hall: Node = he
	while hall.name != &"casino" and hall.get_parent() != null:
		hall = hall.get_parent()
	_teleport(me, (hall as Node3D).to_global(Vector3(-2, 0.6, -27)))
	_teleport(client, (hall as Node3D).to_global(Vector3(2, 0.6, -27)))
	await get_tree().create_timer(2.0).timeout
	_check(me.weapons.net_mesh != "" and client.weapons.net_mesh != "", "weapons back outside the door ('%s' / '%s')" % [me.weapons.net_mesh, client.weapons.net_mesh])
	await _finish()


func _teleport(body: Node3D, pos: Vector3) -> void:
	body.global_position = pos
	body.velocity = Vector3.ZERO  # it waits for the casino high up: no landing at 60 m/s (fall damage, D-220)
	body.set("_fall_time", 0.0)


func _ask(peer: int, n: int, arg: Variant) -> void:
	_step.rpc_id(peer, n, arg)
	var t0 := Time.get_ticks_msec()
	while not _reports.has(n) and Time.get_ticks_msec() - t0 < STEP_TIMEOUT * 1000.0:
		await get_tree().create_timer(0.25).timeout
	if not _reports.has(n):
		_check(false, "client answered step %d" % n)


func _client_body() -> Node3D:
	for p in get_tree().get_nodes_in_group("players"):
		if "water" in p and p.peer_id != 1:
			return p
	return null


func _finish() -> void:
	_say("RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	var f := FileAccess.open(OUT + "/casino_coop_result.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	SaveStore.delete(_main.saves.world_slug)
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()


@rpc("any_peer", "call_remote", "reliable")
func _report(n: int, ok: bool, text: String) -> void:
	_reports[n] = text
	_check(ok, "client %d: %s" % [n, text])


# --- client ------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _step(n: int, arg: Variant) -> void:
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	match n:
		0:
			var prompt: Control = get_tree().get_first_node_in_group("name_prompt")
			if prompt and prompt.visible:
				prompt.submit("Client Tester")
			_report.rpc_id(1, 0, true, "named")
		1:
			var cage: Node = get_node(arg)
			cage.request_use.rpc_id(1, 1)
			await get_tree().create_timer(0.8).timeout
			cage.request_trade.rpc_id(1, "buy", 50)
			await get_tree().create_timer(0.8).timeout
			cage.request_use.rpc_id(1, 1)
			_report.rpc_id(1, 1, true, "asked for 50 chips")
		2:
			var he: Node = get_node(arg)
			he.request_use.rpc_id(1, 3)
			_play(he)
			_report.rpc_id(1, 2, true, "sat down")
		3:
			var he: Node = get_node(arg)
			var other: Array = he.state.seats[0].hole
			var mine: Array = he.state.seats[3].hole
			var hidden := other.size() == 2 and int(other[0]) == 52 and int(other[1]) == 52
			var real := mine.size() == 2 and int(mine[0]) < 52 and int(mine[1]) < 52
			_report.rpc_id(1, 3, hidden and real, "sees the host's cards %s, its own %s" % [str(other), str(mine)])
		4:
			var host_body: Node = null
			for p in get_tree().get_nodes_in_group("players"):
				if int(p.peer_id) == 1:
					host_body = p
			var hv: bool = host_body != null and str(host_body.weapons.net_mesh) == ""
			_report.rpc_id(1, 4, hv and not me.viewmodel.visible and me.busy_activity(),
				"host's gun hidden here %s, own gun hidden %s, busy %s" % [hv, not me.viewmodel.visible, me.busy_activity()])
		5:
			var he: Node = get_node(arg)
			_stop_play = true
			he.request_use.rpc_id(1, he.my_seat())
			_report.rpc_id(1, 5, true, "stood up")


var _stop_play := false


# Client: act on our turns (check / call) until told to stop.
func _play(he: Node) -> void:
	var acted_at := -1
	while not _stop_play:
		await get_tree().create_timer(0.3).timeout
		if he.state.is_empty():
			continue
		var seat: int = he.my_seat()
		if seat >= 0 and int(he.state.to_act) == seat and int(he.state.get("hand_no", 0)) * 100 + (he.state.board as Array).size() * 10 + int(he.state.seats[seat].bet) != acted_at:
			acted_at = int(he.state.get("hand_no", 0)) * 100 + (he.state.board as Array).size() * 10 + int(he.state.seats[seat].bet)
			var to_call := int(he.state.cur_bet) - int(he.state.seats[seat].bet)
			he.request_act.rpc_id(1, "check" if to_call <= 0 else "call", 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_say(("ok   " if ok else "FAIL ") + what)


func _say(s: String) -> void:
	print("CASINO: " + s)
	_log.append(s)
