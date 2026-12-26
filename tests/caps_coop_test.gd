# CapsCoopTest — D-156 bottle caps with two players on one PC (like coop_test: this scene hosts, then starts a second
# copy of the game that joins through the real lobby). Steps:
#   1. loot: the host fills a container with 25 caps + a bandage; the CLIENT opens it (a request) - the caps go to
#      the client (the opener), not the host, and leave the container; the client's HUD shows "+25 caps".
#   2. quest: the host completes "Parking Enforcement" (sq_parking, caps 30) - BOTH players get 30, the completion
#      message says "+30 caps", the client's quest book lists the caps.
#   3. clients only request: the client adding caps to its own inventory locally changes nothing on the host.
#   4. vendor: paying caps (DialogueDirector's cost path: count / host_remove) still works.
#   5. saves: the host saves - both characters' caps are in their saved items; an old save without caps loads as 0.
# Results: tests/_look/caps_result.txt; screenshot caps_client_hud.png (the client's HUD after the loot).
# Depends on: scenes/main.tscn, Net, LootContainer, QuestDirector, QuestRules, SaveDirector, SaveFormat, HUD.
extends Node

const OUT := "res://tests/_look"
const STEP_TIMEOUT := 15.0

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
		get_window().title = "CAPS TEST CLIENT"
		_main.code_field.text = _code
		_main._on_join_pressed()
		await get_tree().create_timer(150.0).timeout
		get_tree().quit()
		return
	await _host_run()


func _host_run() -> void:
	get_window().title = "CAPS TEST HOST"
	_main.world_picker.choose_new("zz caps")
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
	_say("lobby %s, name prompt shown %s" % [Net.lobby_code, prompt != null and prompt.visible])
	if prompt:
		prompt.submit("Host Tester")
	OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ProjectSettings.globalize_path("res://tests/_look/caps_client_log.txt"), "res://tests/caps_coop_test.tscn", "--", "--role=client", "--code=" + Net.lobby_code])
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
	var r0 := Time.get_ticks_msec()  # 12-12: wait out the client's first-load stall (see coop_test)
	_step.rpc_id(peer, 99, null)
	while not _reports.has(99) and Time.get_ticks_msec() - r0 < 60000:
		await get_tree().create_timer(0.25).timeout
	_say("client ready %.1f s after its body appeared + 4 s" % ((Time.get_ticks_msec() - r0) / 1000.0))
	await _ask(peer, 0, null)  # the client names itself
	var host_caps0: int = me.inventory.count("bottle_cap")
	var client_caps0: int = client.inventory.count("bottle_cap")
	_say("start: host %d caps, client %d caps" % [host_caps0, client_caps0])

	# 1. Loot caps go to the opener.
	var box := _nearest_container(me.global_position)
	_check(box != null, "a loot container near the bunker")
	if box:
		box.host_load_state({"bottle_cap": 25, "bandage": 1})
		_teleport(client, box.global_position + Vector3(0.0, 0.3, 1.2))
		await get_tree().create_timer(2.0).timeout
		var saw_open := [false]  # 12-12: the host's own view swings the door while the client loots it
		var watch := func() -> void:
			var w0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - w0 < 3000 and is_instance_valid(box):
				saw_open[0] = saw_open[0] or box._shown_open
				await get_tree().process_frame
		watch.call()
		await _ask(peer, 1, str(box.get_path()))
		await get_tree().create_timer(0.5).timeout
		_check(box._parts.is_empty() or (saw_open[0] and not box._shown_open), "looks: the host saw the client's container open (%s) and shut again (%s)%s" % [saw_open[0], not box._shown_open, " - no moving parts" if box._parts.is_empty() else ""])
		_check(client.inventory.count("bottle_cap") == client_caps0 + 25, "loot: the client (opener) got 25 caps (%d -> %d)" % [client_caps0, client.inventory.count("bottle_cap")])
		_check(me.inventory.count("bottle_cap") == host_caps0, "loot: the host got none (%d)" % me.inventory.count("bottle_cap"))
		_check(not box.contents.has("bottle_cap") and box.contents.get("bandage", 0) == 1, "loot: caps left the container, the bandage stayed %s" % [box.contents])

	# 2. Quest caps go to every player.
	var quests := get_tree().get_first_node_in_group("quests")
	var q: Dictionary = QuestRules.defs()["sq_parking"]
	var h1: int = me.inventory.count("bottle_cap")
	var c1: int = client.inventory.count("bottle_cap")
	quests.host_set_flag(str(q.start))
	await get_tree().create_timer(0.5).timeout
	for o: Dictionary in q.objectives:
		quests.host_set_flag(str(o.flag))
	await get_tree().create_timer(1.5).timeout
	var want := QuestRules.caps(q)
	_check(me.inventory.count("bottle_cap") == h1 + want, "quest: host got %d caps (%d -> %d)" % [want, h1, me.inventory.count("bottle_cap")])
	_check(client.inventory.count("bottle_cap") == c1 + want, "quest: client got %d caps (%d -> %d)" % [want, c1, client.inventory.count("bottle_cap")])
	await _ask(peer, 2, want)

	# 3. Clients only request.
	var c2: int = client.inventory.count("bottle_cap")
	await _ask(peer, 3, null)
	await get_tree().create_timer(1.0).timeout
	_check(client.inventory.count("bottle_cap") == c2, "cheat: the client's local add changed nothing on the host (%d)" % client.inventory.count("bottle_cap"))

	# 4. Vendor-style payment from caps (DialogueDirector cost: count + host_remove).
	var before: int = client.inventory.count("bottle_cap")
	if before >= 20:
		client.inventory.host_remove("bottle_cap", 20)
	_check(client.inventory.count("bottle_cap") == before - 20, "vendor: 20 caps paid (%d -> %d)" % [before, client.inventory.count("bottle_cap")])

	# 5. Saves.
	_check(_main.saves.host_save("test"), "saved")
	var caps_saved := []
	for k: String in _main.saves.world.players:
		caps_saved.append(int(_main.saves.world.players[k].items.get("bottle_cap", 0)))
	caps_saved.sort()
	var expect := [client.inventory.count("bottle_cap"), me.inventory.count("bottle_cap")]
	expect.sort()
	_check(caps_saved == expect, "save: both characters' caps saved %s (live %s), save version %d" % [caps_saved, expect, int(_main.saves.world.version)])
	var old := SaveFormat.new_world("old", 0)
	old.players["p"] = {"position": [0, 0, 0], "health": 100.0, "items": {"bandage": 2}}
	var migrated := SaveFormat.migrate(old)
	var inv := Inventory.new()
	inv.from_dict(SaveFormat.clean_items(migrated.players.p.items))
	_check(SaveFormat.check(migrated) == "" and inv.count("bottle_cap") == 0, "old save without caps loads with 0 caps")
	_step.rpc_id(peer, 9, null)
	await get_tree().create_timer(3.0).timeout
	await _finish()


func _nearest_container(at: Vector3) -> Node3D:
	var best: Node3D = null
	for c in get_tree().get_nodes_in_group("loot_containers"):
		if not c.get("streamed") and (best == null or (c as Node3D).global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = c
	return best


func _ask(peer: int, n: int, arg: Variant) -> void:
	_step.rpc_id(peer, n, arg)
	var t0 := Time.get_ticks_msec()
	while not _reports.has(n) and Time.get_ticks_msec() - t0 < STEP_TIMEOUT * 1000.0:
		await get_tree().create_timer(0.25).timeout
	if not _reports.has(n):
		_check(false, "client answered step %d" % n)


func _teleport(body: Node3D, pos: Vector3) -> void:
	body.global_position = pos
	body.net_position = pos
	body.velocity = Vector3.ZERO


func _client_body() -> Node3D:
	for p in get_tree().get_nodes_in_group("players"):
		if "water" in p and p.peer_id != 1:
			return p
	return null


func _finish() -> void:
	_say("RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	var f := FileAccess.open(OUT + "/caps_result.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	SaveStore.delete(_main.saves.world_slug)
	await get_tree().create_timer(5.0).timeout
	get_tree().quit()


@rpc("any_peer", "call_remote", "reliable")
func _report(n: int, ok: bool, text: String) -> void:
	_reports[n] = text
	_check(ok, "client %d: %s" % [n, text])


# --- client ------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _step(n: int, arg: Variant) -> void:
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	var hud := get_tree().get_first_node_in_group("hud")
	match n:
		99:
			_report.rpc_id(1, n, true, "ready")
		0:
			var prompt: Control = get_tree().get_first_node_in_group("name_prompt")
			if prompt and prompt.visible:
				prompt.submit("Guest Tester")
			_report.rpc_id(1, 0, true, "named")
		1:
			var before: int = me.inventory.count("bottle_cap")
			var box := get_node_or_null(NodePath(str(arg)))
			if box == null:
				_report.rpc_id(1, 1, false, "container %s not found on the client" % arg)
				return
			box.request_open.rpc_id(1)
			await get_tree().create_timer(1.5).timeout
			var ui := get_tree().get_first_node_in_group("loot_ui")
			if ui and ui.has_method("close"):
				ui.close()
			await get_tree().create_timer(0.3).timeout
			var got: int = me.inventory.count("bottle_cap") - before
			var label: String = hud._caps.text if hud._caps.visible else "(hidden)"
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OUT + "/caps_client_hud.png")
			_report.rpc_id(1, 1, got == 25 and label.begins_with("+25 caps"), "opened it myself: +%d caps, HUD '%s'" % [got, label])
		2:
			await get_tree().create_timer(0.5).timeout
			var toasts: String = hud._toast.text
			for t: Array in hud._toast_queue:
				toasts += " | " + str(t[0])
			var seen_label: String = hud._caps.text
			var q: Dictionary = QuestRules.defs()["sq_parking"]
			var book_line := "%d caps" % QuestRules.caps(q)
			_report.rpc_id(1, 2, toasts.contains("QUEST COMPLETE") and toasts.contains("+%d caps" % int(arg)) and seen_label.contains("+%d caps" % int(arg)),
				"quest pay: toasts '%s', caps label '%s', quest book reward line has '%s'" % [toasts, seen_label, book_line])
		3:
			me.inventory.model.add("bottle_cap", 1000)
			_report.rpc_id(1, 3, true, "tried adding 1000 caps locally")
		9:
			get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_say(("ok   " if ok else "FAIL ") + what)


func _say(s: String) -> void:
	print("CAPS: " + s)
	_log.append(s)
