# NetSplitTest - D-221 N: two copies of the game (headless is fine) over ENet with 80 ms +- 30 ms and 2 % loss each way, in the NetYard.
# Solo sends nothing and fights as ever; a guest gets the enemies near him, runs them, is hit by them through the host and hits them where he sees them; noise reaches them;
# bosses stay on the host; a guest that lost its ground, cheats, freezes or leaves loses them; a joiner is told every node's state. 2 minutes.
# Writes tests/_look/net_split_test.txt, last line "N failure(s)". Depends on: LagPeer, NetYard, EnemyNet, Zombie.
extends Node

const PORT := 24617

var _client := false
var _yard: NetYard
var _peer: LagPeer
var _log := PackedStringArray()
var _fails := 0
var _reply: Variant = null
var _others := []
var _teller: Teller


class Teller extends Node:
	var word := ""
	var told := 0

	func _ready() -> void:
		NetState.on_join(self, func(peer: int) -> void: _say.rpc_id(peer, word))

	@rpc("authority", "call_remote", "reliable")
	func _say(w: String) -> void:
		word = w
		told += 1


func ok(what: String, good: bool) -> void:
	_fails += 0 if good else 1
	_say(("PASS " if good else "FAIL ") + what)


func _ready() -> void:
	_client = "--client" in OS.get_cmdline_user_args()
	_yard = NetYard.new()
	add_child(_yard)
	_yard.build()
	var enet := ENetMultiplayerPeer.new()
	if _client:
		enet.create_client("127.0.0.1", PORT)
		multiplayer.multiplayer_peer = LagPeer.new().setup(enet, 80.0, 30.0, 0.02)
		multiplayer.server_disconnected.connect(func() -> void: get_tree().quit())
		get_tree().create_timer(200.0).timeout.connect(func() -> void: get_tree().quit())
		await _wait(3.0)  # this node is there late, as a landmark may be
		_add_teller()
		return
	_add_teller()
	_teller.word = "seven"
	enet.create_server(PORT, 6)
	_peer = LagPeer.new().setup(enet, 80.0, 30.0, 0.02)
	multiplayer.multiplayer_peer = _peer
	await _host()
	_say("%d failure(s)" % _fails)
	get_tree().quit()


func _add_teller() -> void:
	_teller = Teller.new()
	_teller.name = "Teller"
	_yard.add_child(_teller)


func _host() -> void:
	var net: EnemyNet = NetState.of(get_tree()).enemies
	var me := _yard.spawn_player(1, Vector3.ZERO)
	me.health.max_health = 1e6
	me.health.current = 1e6
	# solo
	var z := _yard.wake(0, "zombie_runner", Vector3(0, 0.02, -8))
	z.hear(me.global_position)
	await _wait(6.0)
	ok("solo: a zombie finds and hits the player (lost %d)" % (1e6 - me.health.current), me.health.current < 1e6)
	ok("solo: nothing is sent (%d packets)" % _peer.packets_out, _peer.packets_out == 0)
	z.deactivate()
	# a guest joins, 300 m away
	multiplayer.peer_connected.connect(func(id: int) -> void:
		var p := _yard.spawn_player(id, Vector3(300, 0, 0))
		p.health.max_health = 1e6
		p.health.current = 1e6)
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file",
		ProjectSettings.globalize_path("res://tests/_look/net_split_test_client.txt"), scene_file_path, "--", "--client"])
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
	await _wait(6.0)
	ok("a node the guest got late was told once: %s" % [await _ask(g, "teller")], _reply == ["seven", 1])
	# near him, near me, far from both
	var by_g: Array[Node] = []
	for i in 6:
		by_g.append(_yard.wake(1 + i, "zombie_shambler", Vector3(300 + 12 * cos(i), 0.02, 12 * sin(i))))
	var by_me := _yard.wake(10, "zombie_shambler", Vector3(12, 0.02, 0))
	var boss: Node = _yard.get_node("Lairs/Lair0")
	boss.net_enemy = _boss_id()
	boss.activate(Vector3(300, 0.02, 20))
	await _wait(4.0)
	ok("the guest runs the 6 near him: %s" % net.runners(), by_g.all(func(b: Node) -> bool: return b.runner == g) and by_me.runner == 1)
	ok("the boss stays on the host", boss.runner == 1)
	var seen: Dictionary = await _ask(g, "enemies")
	ok("the guest knows only what is near him: %s" % [seen.keys()], seen.has(1) and seen.has(128) and not seen.has(10))
	boss.deactivate()
	# they hunt and hit him, the host takes the health
	var hp: float = guest.health.current
	_yard.get_node("Zombies").host_noise(guest.global_position, 60.0)
	await _wait(9.0)
	ok("they reach him and he loses health on the host (%d)" % (hp - guest.health.current), guest.health.current < hp)
	var worst := 0.0
	seen = await _ask(g, "enemies")
	for id: int in seen:
		worst = maxf(worst, (net._z[id].global_position as Vector3).distance_to(seen[id][0]))
	ok("they stand in the same places on both PCs (worst %.2f m apart)" % worst, worst < 1.5)
	# he shoots one that walks: aims at where he sees it
	for i in range(1, 6):
		by_g[i].deactivate()
	var t: Node = by_g[0]
	t.deactivate()
	t = _yard.wake(1, "zombie_runner", guest.global_position + Vector3(9, 0.02, -22))
	t.health.max_health = 100000.0
	t.health.current = 100000.0
	await _wait(1.5)
	guest.inventory.host_add("ammo_9mm", 200)
	_order.rpc_id(g, "shoot", 0)
	var shots: Array = [0, 0]
	var last: float = t.health.current
	var mag: int = guest.weapons.net_mag
	for i in 200:
		await get_tree().physics_frame
		if guest.weapons.net_mag < mag:
			shots[0] += mag - guest.weapons.net_mag
		mag = guest.weapons.net_mag
		if t.health.current < last:
			shots[1] += 1
		last = t.health.current
	ok("he hits the runner he aims at 22 m off, from the hip: %d of %d shots, run by %s" % [shots[1], shots[0], "him" if t.runner == g else "the host"], shots[0] >= 3 and shots[1] >= 2)
	for runner: int in [g, 1]:
		net.host_give(t, runner)
		t.runner_since = Time.get_ticks_msec() + 5000
		t.global_position = guest.global_position + Vector3(4, 0.02, -25)
		await _wait(1.0)
		var saw: Array = await _ask(g, "where")
		var off := 0.0
		for w: Array in saw:
			var c: Vector4 = t.hit_capsule_for(guest, w[0])
			off = maxf(off, Vector2(c.x - w[1].x, c.z - w[1].z).length())
		ok("where he saw it is where the host tests his shot: at most %.2f m off over %d ticks (run by %s)" % [off, saw.size(), "him" if runner == g else "the host"], off < 0.15 and saw.size() > 5)
	_order.rpc_id(g, "cease", 0)
	# death
	var life: int = t.life()
	t.health.apply_damage(1e7, 1)
	await _wait(0.6)
	seen = await _ask(g, "enemies")
	ok("he sees it dead", not seen.has(1) or float(seen[1][1]) <= 0.0)
	await _wait(1.5)
	seen = await _ask(g, "enemies")
	ok("and gone when it is back in the pool (life %d)" % life, not seen.has(1))
	# cheats
	z = _yard.wake(2, "zombie_shambler", guest.global_position + Vector3(20, 0.02, 0))
	await _wait(3.0)
	ok("he runs a new one", z.runner == g)
	var was: Vector3 = z.global_position
	hp = guest.health.current
	_order.rpc_id(g, "claims", 2)   # swings from 15-20 m off
	await _wait(1.0)
	ok("a blow from %.0f m does not count" % z.global_position.distance_to(guest.global_position), guest.health.current == hp)
	_order.rpc_id(g, "teleport", 2)
	await _wait(1.5)  # 5 strikes at 10 packets/s + the way
	ok("a jump of 60 m is not believed (moved %.1f m), the host runs it again" % z.global_position.distance_to(was), z.global_position.distance_to(was) < 8.0 and z.runner == 1)
	z.deactivate()
	await _wait(5.5)
	# his ground goes away
	z = _yard.wake(3, "zombie_shambler", guest.global_position + Vector3(14, 0.02, 0))
	await _wait(2.5)
	ok("he runs the next one", z.runner == g)
	_order.rpc_id(g, "hole", 0)
	await _wait(1.5)
	ok("no ground on his PC: the host runs it", z.runner == 1)
	_order.rpc_id(g, "ground", 0)
	await _wait(6.5)
	ok("ground back: he runs it again", z.runner == g)
	# he freezes
	_order.rpc_id(g, "freeze", 0)
	await _wait(2.6)
	ok("a frozen PC loses it to the host", z.runner == 1)
	z.hear(guest.global_position)
	was = z.global_position
	await _wait(1.0)
	ok("and it walks on (%.2f m)" % z.global_position.distance_to(was), z.global_position.distance_to(was) > 0.2 or z.net_attacking or z.global_position.distance_to(guest.global_position) < 2.5)
	await _wait(7.0)
	ok("back alive: he runs it again", z.runner == g)
	# 300 m further: he forgets it
	guest.global_position += Vector3(300, 0, 0)
	await _wait(2.0)
	seen = await _ask(g, "enemies")
	ok("300 m on he does not know it any more", not seen.has(3) and z.runner == 1)
	# he quits
	z.deactivate()
	z = _yard.wake(4, "zombie_shambler", guest.global_position + Vector3(14, 0.02, 0))
	await _wait(3.0)
	ok("one more for him", z.runner == g)
	_order.rpc_id(g, "quit", 0)
	await _wait(8.0)
	ok("he left: the host runs it", z.runner == 1)
	for i in 40:  # ENet needs up to 30 s to notice a PC that just went dark
		if multiplayer.get_peers().is_empty():
			break
		await _wait(1.0)
	_peer.reset_counts()
	await _wait(1.0)
	ok("alone again: nothing is sent (%d)" % _peer.packets_out, _peer.packets_out == 0)


func _boss_id() -> String:
	for id: String in EnemyDB.all_ids():
		if bool(EnemyDB.get_enemy(id).get("boss", false)):
			return id
	return ""


# --- guest ---------------------------------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _order(what: String, arg: int) -> void:
	var net: EnemyNet = NetState.of(get_tree()).enemies
	var me: Node = get_tree().get_first_node_in_group("local_player")
	match what:
		"teller":
			_answer.rpc_id(1, [_teller.word, _teller.told] if _teller else [])
		"where":
			var saw := []
			for i in 15:
				await get_tree().physics_frame
				saw.append([(net._clock as NetClock).view_tick(), net._z[1].global_position])
			_answer.rpc_id(1, saw)
		"enemies":
			var out := {}
			for id in net._ids:
				if net._z[id].net_active:
					out[id] = [net._z[id].global_position, net._z[id].health.current, net._z[id].runner]
			_answer.rpc_id(1, out)
		"shoot", "cease":
			set_meta("shoot", what == "shoot")
			me.bot_flags = 0
		"claims":
			for i in 5:
				net.claim(net._z[arg], "swipe", me)
		"teleport":
			net._z[arg].global_position += Vector3(60, 0, 0)
		"hole":
			for x in range(-4, 5):
				for y in range(-4, 5):
					_yard.ground.holes[Vector2i(x, y)] = true
		"ground":
			_yard.ground.holes.clear()
		"freeze":
			OS.delay_msec(3000)
		"quit":
			get_tree().quit()


func _physics_process(_d: float) -> void:
	if not _client or not get_meta("shoot", false):
		return
	var me: Node = get_tree().get_first_node_in_group("local_player")
	var z: Node3D = _yard.get_node("Zombies/Zombie1")
	if not z.net_active:
		return
	var to: Vector3 = z.global_position + Vector3.UP * 1.0 - me.eye_position()
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	me.bot_flags = WeaponHolder.FLAG_FIRE if Engine.get_physics_frames() % 24 < 4 else 0


@rpc("any_peer", "call_remote", "reliable")
func _answer(v: Variant) -> void:
	_reply = v


func _ask(peer: int, what: String) -> Variant:
	_reply = null
	_order.rpc_id(peer, what, 0)
	for i in 200:
		if _reply != null:
			break
		await _wait(0.05)
	return _reply if _reply != null else {}


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(t: String) -> void:
	print(t)
	_log.append(t)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	if _client:
		return
	var f := FileAccess.open("res://tests/_look/net_split_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
