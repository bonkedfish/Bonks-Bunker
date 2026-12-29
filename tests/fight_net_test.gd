# FightNetTest - D-227 the ring in Kearney Combat between two copies of the game over ENet on one machine, headless: the host fights, the guest bets on him, tries what he may not (a second bet, a stake
# the book doesn't know, a fight of his own while one is on) and sees the same evening; a second fight is on when he comes back, so he joins in the middle. The host's bags tell the truth.
# Start twice: -- --host and -- --join. Run: tests/fight_net_test.sh. Depends on: FightRing, BricksTest's little classes, NetState.
extends Node3D

const Parts := preload("res://tests/bricks_test.gd")
const PORT := 47341

var ring: FightRing
var me: Node3D
var guest: Node3D
var man: Node3D
var lairs: Node
var came := 0


func _ready() -> void:
	var host := OS.get_cmdline_user_args().has("--host")
	if host:
		var peer := ENetMultiplayerPeer.new()
		peer.create_server(PORT, 2)
		multiplayer.multiplayer_peer = peer
		lairs = Parts.StubLairs.new()
		add_child(lairs)
	ring = FightRing.new()
	ring.name = "Ring"
	add_child(ring)
	ring.t = ring.t.duplicate(true)
	ring.t.merge({"bets_s": 2.0, "bets_alone_s": 0.1, "count_s": 0.6, "over_s": 0.4}, true)
	if host:
		me = Parts.StubPlayer.new(1, "Host")
		add_child(me)
		man = Parts.StubPlayer.new(0, "New Guy")
		add_child(man)
		man.remove_from_group("players")
		multiplayer.peer_connected.connect(_host_run)
	else:
		multiplayer.connected_to_server.connect(_guest_run)
		_call_host()
	await get_tree().create_timer(900.0).timeout
	print("fight_net_test: 1 failure(s) - time ran out")
	get_tree().quit(1)


func _call_host() -> void:  # the two copies start when the machine has room for them: knock until somebody opens
	while true:
		var peer := ENetMultiplayerPeer.new()
		peer.create_client("127.0.0.1", PORT)
		multiplayer.multiplayer_peer = peer
		for i in 40:
			await get_tree().create_timer(0.1).timeout
			if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				return
		peer.close()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(p: int, s := 5.0) -> bool:
	while ring.phase != p and s > 0.0:
		await get_tree().physics_frame
		s -= 1.0 / 60.0
	return ring.phase == p


func _host_run(peer: int) -> void:
	came += 1
	if came > 1:
		return
	var desk := ring.to_global(Vector3(ring.t.desk[0][0], 0.12, ring.t.desk[0][1]))
	var inside := ring.to_global(Vector3(ring.t.ring.at[0], ring.t.ring.floor_y, ring.t.ring.at[1]))
	guest = Parts.StubPlayer.new(peer, "Guest")
	add_child(guest)
	guest.global_position = ring.to_global(Vector3(ring.t.desk[1][0], 0.12, ring.t.desk[1][1]))
	me.global_position = desk
	var bad := []
	await _wait(1.5)
	ring.request_use(0)
	ring.request_fight(100)
	if not await _until(FightRing.Phase.WALK): bad.append("no walk")
	if guest.inventory.count("bottle_cap") != 450: bad.append("guest's stake: %d" % guest.inventory.count("bottle_cap"))
	if int(ring.peer) != 1: bad.append("somebody else took the ring")
	lairs.body = man
	me.global_position = inside
	if not await _until(FightRing.Phase.FIGHT): bad.append("no fight")
	await _wait(1.0)
	man.health.apply_damage(9999.0, 1)
	if not await _until(FightRing.Phase.IDLE): bad.append("not over")
	if guest.inventory.count("bottle_cap") != 550: bad.append("guest was paid to %d" % guest.inventory.count("bottle_cap"))
	if me.inventory.count("bottle_cap") != 600: bad.append("host was paid to %d" % me.inventory.count("bottle_cap"))
	if int(ring._card(1).best) != 1 or int(ring._card(peer).best) != 0: bad.append("cards")
	# the guest is away; a fight begins; he comes back in the middle of it
	guest.queue_free()
	man.health.current = 100.0
	me.global_position = desk
	ring.request_use(0)
	ring.request_fight(10)
	await _until(FightRing.Phase.WALK)
	lairs.body = man
	me.global_position = inside
	await _until(FightRing.Phase.FIGHT)
	for i in 160:
		if came > 1: break
		await _wait(0.1)
	await _wait(2.0)
	print("fight_net_test: %d failure(s) %s" % [bad.size() + (0 if came > 1 else 1), bad])
	get_tree().quit(bad.size())


func _guest_run() -> void:
	if came > 0:
		await _wait(0.5)
		var early := int(ring.phase)  # told on arrival, whatever part of the evening it is
		await _until(FightRing.Phase.FIGHT)
		var right: bool = early != FightRing.Phase.IDLE and ring.phase == FightRing.Phase.FIGHT and FightRing.bell and FightRing.challenger == 1 and ring.who_name == "Host"
		print("guest: joined late, sees phase %d, bell %s, challenger %d: %s" % [ring.phase, FightRing.bell, FightRing.challenger, "0 failure(s)" if right else "1 failure(s)"])
		get_tree().quit()
		return
	came += 1
	await _wait(0.8)
	ring.request_use.rpc_id(1, 1)
	var seen := []
	for i in 100:
		if ring.phase == FightRing.Phase.BETS: break
		await _wait(0.05)
	seen.append(ring.phase == FightRing.Phase.BETS)
	ring.request_bet.rpc_id(1, true, 13)
	ring.request_bet.rpc_id(1, true, -500)
	ring.request_fight.rpc_id(1, 50)
	ring.request_bet.rpc_id(1, true, 50)
	ring.request_bet.rpc_id(1, false, 100)
	await _wait(0.4)
	seen.append(ring._my_bet == [true, 50])
	for i in 200:
		if ring.phase == FightRing.Phase.FIGHT: break
		await _wait(0.03)
	seen.append(FightRing.bell and FightRing.challenger == 1 and not FightRing.fists(multiplayer.get_unique_id()))
	for i in 200:
		if ring.phase == FightRing.Phase.IDLE: break
		await _wait(0.03)
	seen.append(ring.phase == FightRing.Phase.IDLE and FightRing.challenger == 0)
	print("guest: bets open, my bet told, bell, over = %s: %d failure(s)" % [seen, seen.count(false)])
	multiplayer.multiplayer_peer.close()
	await _wait(1.5)
	ring.phase = FightRing.Phase.IDLE
	FightRing.bell = false
	_call_host()
