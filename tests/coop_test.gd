# CoopTest — two-player check on one PC: this scene hosts a throwaway world, then starts a SECOND copy of the
# game (OS.create_process, same scene, "--role=client --code=XXXXX") that joins through the real lobby flow
# (Tube/WebRTC). The host then walks the client through steps by RPC and both sides report what they see:
# spawn + world sync (Bonk, zombies, a drop made before joining), movement prediction vs host, timed item use,
# drop + pickup, crafting at the bunker workbench, Bonk in the same place on both, firing, swimming, then the client leaves and the host saves.
# Names (D-081): both get the name prompt in a new world, name themselves, and see each other's name tag.
# John Pork (D-091): the client walks up to his tent and presses E; the host must see the talk start.
# Weapons (D-123): the client sees the host's body holding its gun with both hands. Motorcycles (D-124): on the Cope
# Stadium field the host rides while the client watches its interpolated copy, then the client rides while the host
# checks the truth (lean, fork dive, skid) and that the client's prediction ends where the host put it.
# Host log + client reports -> tests/_look/coop_result.txt; screenshots coop_client_*.png.
# Depends on: scenes/main.tscn, Net, WorldDrops, Workbench, ItemUse, MovementRules, SaveStore.
extends Node

const OUT := "res://tests/_look"
const STEP_TIMEOUT := 15.0

var _role := "host"
var _code := ""
var _log := PackedStringArray()
var _main: Node
var _reports: Dictionary = {}  # step -> text (host)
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
		get_window().title = "CO-OP TEST CLIENT"
		_main.code_field.text = _code
		_main._on_join_pressed()
		_beat()
		await get_tree().create_timer(120.0).timeout
		get_tree().quit()  # safety: the host normally tells us to leave long before this
		return
	await _host_run()


# --- host ------------------------------------------------------------------------------

func _host_run() -> void:
	get_window().title = "CO-OP TEST HOST"
	_main.world_picker.choose_new("zz coop")
	_main._on_host_pressed()
	var t0 := Time.get_ticks_msec()
	while Net.lobby_code == "" and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().create_timer(0.5).timeout
	if Net.lobby_code == "":
		_check(false, "lobby created")
		await _finish()
		return
	_say("host: lobby %s after %.1f s" % [Net.lobby_code, (Time.get_ticks_msec() - t0) / 1000.0])
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	var prompt: Control = get_tree().get_first_node_in_group("name_prompt")
	_check(prompt.visible, "host: name prompt opened for a new character")
	prompt.submit("Host Tester")
	await get_tree().create_timer(0.3).timeout
	_check(me.net_name == "Host Tester", "host: named '%s'" % me.net_name)
	var drops: WorldDrops = get_tree().get_first_node_in_group("world_drops")
	drops.host_add("water_bottle", 1, me.global_position + Vector3(1.0, 0.0, 0.0))  # made before the client joins
	var pid := OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ProjectSettings.globalize_path("res://tests/_look/coop_client_log.txt"), "res://tests/coop_test.tscn", "--", "--role=client", "--code=" + Net.lobby_code])
	_say("host: started client process %d" % pid)
	t0 = Time.get_ticks_msec()
	var client: Node3D = null
	while client == null and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().create_timer(0.5).timeout
		client = _client_body()
	_check(client != null, "client joined and got a body (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if client == null:
		await _finish()
		return
	var peer: int = client.peer_id
	await get_tree().create_timer(4.0).timeout
	# 12-12: a fresh client stalls for 10-15 s while its first world loads (one frame of ~13 s measured); wait for it
	# to answer before timing the real steps.
	var r0 := Time.get_ticks_msec()
	_step.rpc_id(peer, 99, null)
	while not _reports.has(99) and Time.get_ticks_msec() - r0 < 60000:
		await get_tree().create_timer(0.25).timeout
	_say("host: client ready %.1f s after its body appeared + 4 s" % ((Time.get_ticks_msec() - r0) / 1000.0))

	# 1. World sync.
	await _ask(peer, 1, null)
	# 11. Names: the client names itself from its prompt and checks the host's tag; the host sees the client's name.
	await _ask(peer, 11, "Host Tester")
	_check(client.net_name == "Guest Tester", "host: client is named '%s'" % client.net_name)
	# 3. Timed item use: hurt the client, give items, client bandages.
	client.health.apply_damage(50.0, -1)
	for item: String in ["bandage", "scrap_metal", "canned_beans"]:
		client.inventory.host_add(item, 3 if item == "bandage" else 2)
	await get_tree().create_timer(1.0).timeout
	await _ask(peer, 3, null)
	_check(client.health.current > 50.0 and client.inventory.count("bandage") == 2,
		"host: client healed to %d with 2 bandages left" % roundi(client.health.current))
	# 4. Drop + 5. pickup.
	await _ask(peer, 4, null)
	var found := false
	for id: int in drops.drops:
		found = found or drops.drops[id][0] == "canned_beans"
	_check(found and client.inventory.count("canned_beans") == 0, "host: client's beans are on the ground")
	await _ask(peer, 5, null)
	_check(client.inventory.count("canned_beans") == 2, "host: client picked the beans back up")
	# 6. Crafting at the bunker workbench.
	var bench: Node3D = get_tree().get_first_node_in_group("workbenches")
	_teleport(client, bench.global_position + Vector3(0, 0.1, -1.3))
	await get_tree().create_timer(1.5).timeout
	var ammo: int = client.inventory.count("ammo_9mm")
	await _ask(peer, 6, null)
	_check(client.inventory.count("ammo_9mm") == ammo + 10, "host: client crafted 10 rounds at the workbench")
	# 2. Movement (from the bench, north across the open room): client walks 2 s; host measures; client compares
	# its copy of the host body with the host's real position.
	var before := client.global_position
	await _ask(peer, 2, me.global_position)
	_check(client.global_position.distance_to(before) > 2.0, "host saw the client move %.1f m" % client.global_position.distance_to(before))
	# 10. Bonk: one Bonk, and the client's copy is where the host's is.
	get_tree().get_first_node_in_group("quests").host_set_flags({"companion_bonk": 1, "with_bonk": 1, "away_bonk": 1})  # D-217 he travels with you
	var bonk: Node3D = get_tree().get_first_node_in_group("bonk")
	_teleport(bonk, bench.global_position + Vector3(0, 0.1, -3.0))  # move him off his spawn spot
	await get_tree().create_timer(0.3).timeout
	await _ask(peer, 10, bonk.global_position)
	# 7. Firing.
	await _ask(peer, 7, null)
	var cw: WeaponHolder = client.weapons
	_say("host: client's gun on the host: slot %d mag %d sim %.2f next %.2f reload_end %.2f fire_prev %s queued %d" % [
		cw._slot, cw._mags[cw._slot], cw._sim_time, cw._next_attack, cw._reload_end, cw._fire_prev, client._q_count])
	# 8. Swimming in Yanney Park Lake.
	_teleport(client, Vector3(-270, _surface(Vector3(-270, 0, 180)) + 0.3, 180))
	await get_tree().create_timer(5.0).timeout
	await _ask(peer, 8, null)
	_check(client.water == MovementRules.Water.SWIM, "host: client is swimming (mode %d)" % client.water)
	# 12. John Pork from the client (D-091: the tent used to get a different node path on every peer, so a
	# client's E reached nobody on the host).
	var dg: DiscGolfDirector = get_tree().get_first_node_in_group("disc_golf")
	var course: DiscCourse = dg.course_node("centennial")
	_teleport(client, course.box_position() + Vector3(2.5, 1.5, 0))
	for i in 30:
		await get_tree().create_timer(0.5).timeout
		if course.is_snapped():
			break
	await get_tree().create_timer(4.0).timeout
	var front := -course.camp.global_basis.z
	_teleport(client, course.camp.global_position + front * 1.85 + Vector3(0, 0.3, 0))
	await get_tree().create_timer(1.0).timeout
	await _ask(peer, 12, null)
	var dlg: Node = get_tree().get_first_node_in_group("dialogue")
	_check(int(dlg._talker) == int(client.peer_id), "host: the client's E started a talk with John Pork (talker %d, client %d)" % [
		int(dlg._talker), int(client.peer_id)])
	if int(dlg._talker) == int(client.peer_id):
		dlg._end()
	# 13 / 14. Motorcycles in co-op (D-124).
	await _bike_coop(peer, client, me)
	# 9. Leave + save.
	_step.rpc_id(peer, 9, null)
	await get_tree().create_timer(4.0).timeout
	_check(_client_body() == null, "client left cleanly, body removed")
	_check(_main.saves.host_save("test") and _main.saves.world.players.size() == 2,
		"save holds host + guest characters (%d)" % _main.saves.world.players.size())
	var names := []
	for k: String in _main.saves.world.players:
		names.append(str(_main.saves.world.players[k].get("name", "")))
	names.sort()
	_check(names == ["Guest Tester", "Host Tester"], "save keeps both names %s" % [names])
	await _finish()


# D-124: two dirt bikes on the Cope Stadium field. 13: the host rides (gas, lean right, brake hard while turning)
# while the client watches its copy of the host's bike - it must lean and dive like the host's and move smoothly
# (interpolated). 14: the client rides the same way; the host's numbers (the truth) must show the lean, the fork
# diving under braking and the skid, and the client's own prediction must end where the host put it.
var _bike_samples := Vector4.ZERO  # host: max lean, max fork, max skid, max speed of the body being watched
var _bike_watch := false
var _bike_lean_speed := 0.0
var _bike_src_step := 0.0  # D-204: the watched bike's own biggest lean change per 1/60 s (the copy can't be smoother)
var _bike_last_lean := INF


func _bike_coop(peer: int, client: Node3D, me: Node3D) -> void:
	var lm := get_tree().root.find_child("cope_stadium", true, false) as Node3D
	var dir := get_tree().get_first_node_in_group("bike_director")
	if lm == null or dir == null:
		_check(false, "bikes: cope_stadium and the bike director are there")
		return
	var xf := lm.global_transform
	var heading := xf.basis.get_euler().y + PI
	var a := xf * Vector3(0, 0.15, -54)  # bike_test's clear lane down the field (the tents stand either side)
	var b := xf * Vector3(12, 0.15, -54)  # bike_test's crash lane
	var id_h: String = dir.host_spawn_test("dirt_250", 1, 6.0, a, heading)
	var id_c: String = dir.host_spawn_test("dirt_250", 2, 6.0, b, heading)
	_teleport(me, a + xf.basis * Vector3(-1.2, 0.3, 0))
	_teleport(client, b + xf.basis * Vector3(1.2, 0.3, 0))
	await get_tree().create_timer(5.0).timeout
	dir.host_mount(1, id_h)
	dir.host_mount(client.peer_id, id_c)
	await get_tree().create_timer(1.0).timeout
	_check(me.bike.mounted and client.bike.mounted, "bikes: host and client both mounted (%s / %s)" % [me.bike.mounted, client.bike.mounted])
	if not (me.bike.mounted and client.bike.mounted):
		return
	# 13: the host rides, the client watches.
	_bike_samples = Vector4.ZERO
	_bike_src_step = 0.0
	_bike_last_lean = INF
	_bike_watch = true
	_watch_bike(me)
	_host_ride()
	await _ask(peer, 13, null)
	_bike_watch = false
	_say("host: after my ride: still riding %s, skid peak %.2f, top %.0f km/h" % [me.bike.mounted, _bike_samples.z, _bike_samples.w * 3.6])
	var host_lean := _bike_samples.x
	var host_fork := _bike_samples.y
	var seen: Array = _reports.get(13 + 100, [0.0, 0.0, 99.0])
	# D-204: smooth = no bigger lean step than the host's own bike makes (it was a flat 3 deg, below the bike's own rate)
	_check(float(seen[0]) > host_lean * 0.7 and float(seen[1]) > 0.4 and float(seen[2]) <= maxf(3.0, _bike_src_step * 1.2),
		"host: my bike leaned %.0f deg (at %.1f m/s) and dived %.2f, own biggest step %.1f deg per 1/60 s; the client's copy leaned %.0f, dived %.2f, biggest step %.1f" % [
		rad_to_deg(host_lean), _bike_lean_speed, host_fork, _bike_src_step, rad_to_deg(float(seen[0])), float(seen[1]), float(seen[2])])
	# 14: the client rides, the host checks.
	await get_tree().create_timer(1.0).timeout
	_bike_samples = Vector4.ZERO
	_bike_watch = true
	_watch_bike(client)
	await _ask(peer, 14, null)
	_bike_watch = false
	var mine: Array = _reports.get(14 + 100, [0.0, Vector3.ZERO])
	var off: float = client.global_position.distance_to(mine[1]) if mine[1] is Vector3 else 99.0
	_check(_bike_samples.x > deg_to_rad(15.0) and _bike_samples.y > 0.45 and _bike_samples.z > 0.2 and off < 1.0,
		"host: the client's bike (host truth) hit %.0f km/h, leaned %.0f deg, fork dived to %.2f, skidded %.2f; client's prediction %.2f m off" % [
		_bike_samples.w * 3.6, rad_to_deg(_bike_samples.x), _bike_samples.y, _bike_samples.z, off])
	await _shot("coop_host_bikes.png")


func _watch_bike(p: Node3D) -> void:
	while _bike_watch:
		await get_tree().physics_frame
		if p.bike.mounted:
			var st: Dictionary = p.bike._s
			_bike_samples = Vector4(maxf(_bike_samples.x, absf(float(st.lean))), maxf(_bike_samples.y, float(st.fork)),
				maxf(_bike_samples.z, float(st.skid)), maxf(_bike_samples.w, float(st.speed)))
			if absf(float(st.lean)) >= _bike_samples.x - 0.0001:
				_bike_lean_speed = float(st.speed)
			if _bike_last_lean != INF:
				_bike_src_step = maxf(_bike_src_step, rad_to_deg(absf(float(st.lean) - _bike_last_lean)) / (get_physics_process_delta_time() * 60.0))
			_bike_last_lean = float(st.lean)


# Clutch, 1st, gas 2.5 s leaning forward (no wheelie), sit up and lean right on the gas, then brake hard still
# steering right (a skid).
func _ride_inputs() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.action_press("sprint")
	await get_tree().create_timer(0.2).timeout
	var e := InputEventAction.new()
	e.action = "bike_shift_up"
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var u := InputEventAction.new()
	u.action = "bike_shift_up"
	u.pressed = false
	Input.parse_input_event(u)
	await get_tree().create_timer(0.2).timeout
	Input.action_press("crouch")  # lean forward: keeps the front down on the gas in 1st
	Input.action_press("move_forward")
	await get_tree().create_timer(0.3).timeout
	Input.action_release("sprint")
	await get_tree().create_timer(2.2).timeout
	Input.action_release("crouch")  # sit up before braking (leaning forward on the brakes goes over the bars)
	Input.action_press("move_right")  # short: the lane has tents either side
	await get_tree().create_timer(0.45).timeout
	Input.action_release("move_forward")
	Input.action_press("move_back")
	await get_tree().create_timer(1.4).timeout
	Input.action_release("move_right")
	Input.action_release("move_back")
	await get_tree().create_timer(0.6).timeout


func _host_ride() -> void:
	await _ride_inputs()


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


func _surface(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 300, p.z), Vector3(p.x, -300, p.z), 32)
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else 0.0


func _finish() -> void:
	_say("RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	var f := FileAccess.open(OUT + "/coop_result.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	SaveStore.delete(_main.saves.world_slug)
	await get_tree().create_timer(15.0).timeout
	get_tree().quit()


@rpc("any_peer", "call_remote", "reliable")
func _bike_report(n: int, data: Array) -> void:
	_reports[n + 100] = data


var _ride_watch := false
var _ride_max := Vector3.ZERO
var _ride_top := 0.0


func _ride_sampler(me: Node3D) -> void:
	while _ride_watch:
		await get_tree().physics_frame
		var st: Dictionary = me.bike._s
		_ride_max = Vector3(maxf(_ride_max.x, absf(float(st.lean))), maxf(_ride_max.y, float(st.fork)), maxf(_ride_max.z, float(st.skid)))
		_ride_top = maxf(_ride_top, float(st.speed))


@rpc("any_peer", "call_remote", "reliable")
func _report(n: int, ok: bool, text: String) -> void:
	_reports[n] = text
	_check(ok, "client %d: %s" % [n, text])


# --- client ------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _step(n: int, arg: Variant) -> void:
	_last_step = "%d got at %.1f s" % [n, Time.get_ticks_msec() / 1000.0]
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	var drops: WorldDrops = get_tree().get_first_node_in_group("world_drops")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	match n:
		99:
			_report.rpc_id(1, n, true, "ready")
		1:
			var bonk := get_tree().get_first_node_in_group("bonk")
			var waters := 0
			for id: int in drops.drops:
				waters += 1 if drops.drops[id][0] == "water_bottle" else 0
			var zombies := 0
			for z in get_tree().get_nodes_in_group("hittable"):
				zombies += 1 if z.has_method("hear") else 0
			await _shot("coop_client_spawn.png")
			_report.rpc_id(1, n, me != null and bonk != null and waters == 1,
				"spawned at %s, sees %d bodies, Bonk %s, %d active zombies, pre-join drop seen %d" % [
				me.global_position.snapped(Vector3.ONE * 0.1) if me else "-", get_tree().get_nodes_in_group("players").size(),
				"yes" if bonk else "NO", zombies, waters])
		2:
			var host_body: Node3D = null
			for p in get_tree().get_nodes_in_group("players"):
				if "water" in p and p.peer_id == 1:
					host_body = p
			var err: float = host_body.global_position.distance_to(arg) if host_body else -1.0
			var start := me.global_position
			me.yaw = 0.0  # face north, away from the workbench across the open room
			Input.action_press("move_forward")
			await get_tree().create_timer(2.0).timeout
			Input.action_release("move_forward")
			await get_tree().create_timer(0.5).timeout
			_report.rpc_id(1, n, err >= 0.0 and err < 0.5 and me.global_position.distance_to(start) > 2.0,
				"moved %.1f m by prediction; my copy of the host is %.2f m off" % [me.global_position.distance_to(start), err])
		3:
			var hp0: float = me.health.current
			var band0: int = me.inventory.count("bandage")
			me.item_use.request("bandage")
			await get_tree().create_timer(3.0).timeout
			_report.rpc_id(1, n, me.health.current > hp0 and me.inventory.count("bandage") == band0 - 1,
				"bandaged: HP %d -> %d, bandages %d -> %d" % [roundi(hp0), roundi(me.health.current), band0, me.inventory.count("bandage")])
		4:
			drops.request_drop.rpc_id(1, "canned_beans", 0)
			await get_tree().create_timer(1.0).timeout
			var seen := false
			for id: int in drops.drops:
				seen = seen or drops.drops[id][0] == "canned_beans"
			_report.rpc_id(1, n, seen and me.inventory.count("canned_beans") == 0, "dropped beans; I see them on the ground: %s" % seen)
		5:
			var beans := 0
			for id: int in drops.drops:
				if drops.drops[id][0] == "canned_beans":
					beans = id
			drops.request_pickup.rpc_id(1, beans)
			await get_tree().create_timer(1.0).timeout
			_report.rpc_id(1, n, me.inventory.count("canned_beans") == 2 and not drops.drops.has(beans),
				"picked up beans: have %d, drop gone %s" % [me.inventory.count("canned_beans"), not drops.drops.has(beans)])
		6:
			var bench: Node3D = get_tree().get_first_node_in_group("workbenches")
			var d := me.global_position.distance_to(bench.global_position)
			var a0: int = me.inventory.count("ammo_9mm")
			bench.request_craft.rpc_id(1, "handload_9mm")
			await get_tree().create_timer(1.0).timeout
			_report.rpc_id(1, n, me.inventory.count("ammo_9mm") == a0 + 10,
				"at the bench (%.1f m, synced after host teleport), crafted: ammo %d -> %d" % [d, a0, me.inventory.count("ammo_9mm")])
		7:
			var mag0: int = me.weapons.net_mag
			var pre := "fire held before %s, local prev %s" % [Input.is_action_pressed("fire"), me.weapons._local_fire_prev]
			Input.action_press("fire")
			await get_tree().create_timer(0.8).timeout
			Input.action_release("fire")
			var tw := Time.get_ticks_msec()  # the host's magazine can take a moment to replicate back (it did fire)
			while me.weapons.net_mag >= mag0 and Time.get_ticks_msec() - tw < 3000:
				await get_tree().create_timer(0.1).timeout
			var hb: Node3D = null  # D-123: the host's body here holds its weapon with both hands
			for p in get_tree().get_nodes_in_group("players"):
				if "water" in p and p.peer_id == 1:
					hb = p
			var holds: bool = hb != null and hb.weapons.net_weapon != "" and hb.body._gun_id == hb.weapons.net_weapon \
				and hb.body._held != null and hb.body._held.visible and hb.body.grip_error_r < 0.04
			_report.rpc_id(1, n, me.weapons.net_mag < mag0 and holds, "fired: magazine %d -> %d (host-confirmed); host's body holds '%s' (grip err %.3f m) [me: slot %d/%d '%s' reloading %s mouse %d cutscene %s disc %s sport '%s' hp %.0f]" % [
				mag0, me.weapons.net_mag, hb.body._gun_id if hb else "-", hb.body.grip_error_r if hb else -1.0, me.selected_slot,
				me.weapons.net_slot, me.weapons.net_weapon, me.weapons.net_reloading, Input.mouse_mode, me.cutscene, me.disc.active,
				me.sport.mode, me.health.current] + " " + pre)
		13:  # watch the host's bike for 6 s (my copy is interpolated)
			var hb: Node3D = null
			for p in get_tree().get_nodes_in_group("players"):
				if "water" in p and p.peer_id == 1:
					hb = p
			var lean := 0.0
			var fork := 0.0
			var step := 0.0
			var last := 0.0
			var shot := false
			var t0 := Time.get_ticks_msec()
			var series: PackedStringArray = []  # D-204: per-frame dump for diagnosing steps
			var skip_until := 0  # D-204: the screenshot stalls this window ~0.6 s; the catch-up after it isn't a snap
			while Time.get_ticks_msec() - t0 < 6000 and hb:
				await get_tree().process_frame
				var l: float = hb.bike._vis_lean
				var st_n: float = rad_to_deg(absf(l - last)) / maxf(get_process_delta_time() * 60.0, 0.25)
				if Time.get_ticks_msec() - t0 > 300 and Time.get_ticks_msec() > skip_until:  # 12-12: per 1/60 s
					step = maxf(step, st_n)
				series.append("%d %.2f %.4f %.2f %d %.4f" % [Time.get_ticks_usec(), rad_to_deg(l), get_process_delta_time(), st_n,
					hb.bike._snap_t.size(), (hb.bike._snap_t[-1] if hb.bike._snap_t.size() > 0 else 0.0)])
				last = l
				lean = maxf(lean, absf(l))
				fork = maxf(fork, float(hb.bike._vis_fork))
				if not shot and absf(l) > deg_to_rad(15.0):
					shot = true
					await _shot("coop_client_sees_host_bike.png")
					last = hb.bike._vis_lean  # the screenshot stalls the window: don't count the next 0.5 s
					skip_until = Time.get_ticks_msec() + 500
			var sf := FileAccess.open("res://tests/_look/coop_client_bike.txt", FileAccess.WRITE)
			sf.store_string("usec lean_deg delta step snaps last_stamp\n" + "\n".join(series))
			sf.close()
			_bike_report.rpc_id(1, 13, [lean, fork, step])
			_report.rpc_id(1, n, hb != null and lean > deg_to_rad(12.0),
				"watched the host ride: lean up to %.0f deg, fork %.2f, biggest step %.1f deg per 1/60 s" % [rad_to_deg(lean), fork, step])
		14:  # ride myself (I predict, the host decides)
			_ride_watch = true
			_ride_max = Vector3.ZERO
			_ride_top = 0.0
			_ride_sampler(me)
			await _ride_inputs()
			_ride_watch = false
			_bike_report.rpc_id(1, 14, [_ride_max.x, me.global_position])
			_report.rpc_id(1, n, me.bike.mounted and _ride_max.x > deg_to_rad(15.0),
				"rode: my prediction hit %.0f km/h, leaned %.0f deg, fork %.2f, skid %.2f, still riding %s" % [_ride_top * 3.6,
				rad_to_deg(_ride_max.x), _ride_max.y, _ride_max.z, me.bike.mounted])
		8:
			var surf := _surface(me.global_position)
			await _shot("coop_client_swim.png")
			_report.rpc_id(1, n, me.water == MovementRules.Water.SWIM,
				"in the lake: water mode %d (2 = swim), eyes %.2f m above water" % [me.water, me.eye_position().y - surf])
		11:
			var prompt: Control = get_tree().get_first_node_in_group("name_prompt")
			var asked := prompt.visible
			prompt.submit("Guest Tester")
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			await get_tree().create_timer(1.0).timeout
			var host_tag := ""
			for p in get_tree().get_nodes_in_group("players"):
				if "water" in p and p.peer_id == 1 and p.get_node_or_null("NameTag"):
					host_tag = p.get_node("NameTag").text
			_report.rpc_id(1, n, asked and me.net_name == "Guest Tester" and host_tag == arg,
				"name prompt %s; I'm '%s'; the host's tag reads '%s'" % ["shown" if asked else "NOT shown", me.net_name, host_tag])
		10:
			var bonks := get_tree().get_nodes_in_group("bonk")
			var d: float = bonks[0].global_position.distance_to(arg) if bonks.size() > 0 else -1.0
			_report.rpc_id(1, n, bonks.size() == 1 and d >= 0.0 and d < 1.5,
				"I see %d Bonk(s); my Bonk is %.2f m from the host's Bonk (%s vs %s)" % [bonks.size(), d,
				bonks[0].global_position.snapped(Vector3.ONE * 0.1) if bonks.size() > 0 else "-", (arg as Vector3).snapped(Vector3.ONE * 0.1)])
		12:
			var dg: DiscGolfDirector = get_tree().get_first_node_in_group("disc_golf")
			var course: DiscCourse = dg.course_node("centennial")
			var t1 := Time.get_ticks_msec()
			while not course.is_snapped() and Time.get_ticks_msec() - t1 < 6000:
				await get_tree().create_timer(0.25).timeout
			var npc: Node3D = null
			for n2 in get_tree().get_nodes_in_group("npcs"):
				if "npc_id" in n2 and n2.npc_id == "john_pork" and course.camp != null and course.camp.is_ancestor_of(n2):
					npc = n2
			if npc == null:
				_report.rpc_id(1, n, false, "no John Pork at my Centennial camp")
				return
			var d: Vector3 = npc.global_position + Vector3(0, 1.3, 0) - me.camera.global_position
			me.yaw = atan2(-d.x, -d.z)
			me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			me.rotation.y = me.yaw
			me.head.rotation.x = me.pitch
			await get_tree().create_timer(0.3).timeout
			me._update_look(1.0)
			var looked: bool = me.looked_talkable == npc
			me._try_open_container()
			await get_tree().create_timer(1.0).timeout
			_report.rpc_id(1, n, looked, "pressed E on John Pork at %s (crosshair on him: %s)" % [npc.get_path(), looked])
		9:
			get_tree().quit()


func _shot(file: String) -> void:
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "/" + file)


# --- shared ------------------------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_say(("ok   " if ok else "FAIL ") + what)


func _say(s: String) -> void:
	print("COOP: " + s)
	_log.append(s)


# 12-12 diagnosis: the client writes how it is doing twice a second (its own log is cut off when the host stops it).
var _last_step := "none"

var _beat_on := false
var _frame_t := 0

func _process(_d: float) -> void:
	if not _beat_on:
		return
	var now := Time.get_ticks_msec()
	if _frame_t > 0 and now - _frame_t > 400:
		var f := FileAccess.open(OUT + "/coop_client_beat.txt", FileAccess.READ_WRITE if FileAccess.file_exists(OUT + "/coop_client_beat.txt") else FileAccess.WRITE)
		f.seek_end()
		f.store_line("  long frame %d ms ending at %.1f s, nodes %d, step %s" % [now - _frame_t, now / 1000.0, get_tree().get_node_count(), _last_step])
		f.close()
	_frame_t = now


func _beat() -> void:
	_beat_on = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + "/coop_client_beat.txt"))
	var t0 := Time.get_ticks_msec()
	while true:
		await get_tree().create_timer(0.5).timeout
		var me := get_tree().get_first_node_in_group("local_player")
		var peer := multiplayer.multiplayer_peer
		var f := FileAccess.open(OUT + "/coop_client_beat.txt", FileAccess.READ_WRITE if FileAccess.file_exists(OUT + "/coop_client_beat.txt") else FileAccess.WRITE)
		f.seek_end()
		f.store_line("%.1f s fps %d peer %s id %d local_player %s at %s step %s" % [(Time.get_ticks_msec() - t0) / 1000.0,
			Engine.get_frames_per_second(), peer.get_connection_status() if peer else -1, multiplayer.get_unique_id(),
			me != null, me.global_position if me else Vector3.ZERO, _last_step])
		f.close()
