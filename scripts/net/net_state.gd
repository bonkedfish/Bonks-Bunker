# NetState - D-221: everything that moves all the time, in one small unreliable packet per guest, 20 times a second (child "State" of NetClock).
# Before, 80 pooled zombies, every player and Bonk each had a synchronizer that sent "always" to everybody.
#   packet = [host tick u32] [n players: peer u32, length u8, PlayerWire] [n companions: id u16, CompanionWire] [enemies: EnemyNet, to the end]
#   Host -> guest only; anything that does not fit goes into a second packet with no players. Things that change now and then stay with the synchronizers (on change)
#   or are events (reliable).
# A guest says hello once its connection stands; nobody is sent anything before that. near_rpc() sends an effect only to the PCs whose player is near.
# on_join(): what a joining PC must be told (quests, drops, parked bikes, tables ...). The guest asks for each node's state once it has that node, a few a tick,
# and the host answers a few a tick: no flood in one frame, and nothing is sent to a node that is not there yet (landmarks may load late).
# Child "Enemies" = EnemyNet. Group "net_state". Depends on: NetClock (parent), EnemyNet, PlayerWire, ClockFilter, groups "players", "companions".
class_name NetState
extends Node

var enemies: EnemyNet
var clocks := {}            # host: guest peer -> ClockFilter of its view of the host's clock (everything it sends is stamped with that)
var _clock: NetClock
var _t: Dictionary
var _hello_said := false
var _guests := {}           # host: peer -> true once it said hello
var _buf := StreamPeerBuffer.new()
var _count := 0
const ASK_PER_TICK := 6
const ANSWER_PER_TICK := 4
var _joiners := {}          # node path -> Callable(peer): tells one guest that node's state
var _last := {}             # node paths that may wait: hundreds of loot containers, asked for after quests, drops, bikes, tables
var _ask := PackedStringArray()     # guest: not asked for yet
var _answers: Array = []    # host: [peer, path] still to answer
var _missing := {}          # host: path -> [peers]: asked for a node that is not here yet
var _spots := {}            # host: peer -> Vector3, this tick


static func of(tree: SceneTree) -> NetState:
	return tree.get_first_node_in_group("net_state") as NetState


func _ready() -> void:
	add_to_group("net_state")
	process_physics_priority = 100  # after everybody has moved
	_clock = get_parent()
	_t = NetClock.load_tuning()
	enemies = EnemyNet.new()
	enemies.name = "Enemies"
	add_child(enemies)
	multiplayer.peer_disconnected.connect(_on_gone)


func _on_gone(peer: int) -> void:
	_guests.erase(peer)
	clocks.erase(peer)
	enemies.host_peer_gone(peer)
	_answers = _answers.filter(func(a: Array) -> bool: return a[0] != peer)
	for path: String in _missing.keys():
		(_missing[path] as Array).erase(peer)


# From a node's _ready, on every PC. `tell` is only called on the host, with the peer that asks.
static func on_join(node: Node, tell: Callable, last := false) -> void:
	var s := NetState.of(node.get_tree())
	if s == null:  # a test without a clock
		node.multiplayer.peer_connected.connect(tell)
		return
	var path := str(node.get_path())
	s._joiners[path] = tell
	if last:
		s._last[path] = true
	node.tree_exiting.connect(func() -> void:
		if is_instance_valid(s):
			s._joiners.erase(path)
			s._last.erase(path), CONNECT_ONE_SHOT)
	if s._hello_said:
		s._ask.append(path)
	for peer: int in s._missing.get(path, []):
		s._answers.append([peer, path])
	s._missing.erase(path)


@rpc("any_peer", "call_remote", "reliable")
func _want(paths: PackedStringArray) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	for path in paths:
		if _joiners.has(path):
			if _answers.size() < 5000:
				_answers.append([peer, path])
		elif _missing.size() < 500:
			if not _missing.has(path):
				_missing[path] = []
			if not (_missing[path] as Array).has(peer):
				(_missing[path] as Array).append(peer)


func _host_answer() -> void:
	for i in mini(ANSWER_PER_TICK, _answers.size()):
		var a: Array = _answers.pop_front()
		var tell: Callable = _joiners.get(a[1], Callable())
		if tell.is_valid() and int(a[0]) in multiplayer.get_peers():
			tell.call(int(a[0]))


func guests() -> Array:
	return _guests.keys()


func _physics_process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	if not multiplayer.is_server():
		if not _hello_said and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_hello_said = true
			_hello.rpc_id(1)
			_ask = PackedStringArray(_joiners.keys().filter(func(k: String) -> bool: return not _last.has(k)) + _last.keys())
		if not _ask.is_empty():
			_want.rpc_id(1, _ask.slice(0, ASK_PER_TICK))
			_ask = _ask.slice(ASK_PER_TICK)
		enemies.client_step(delta)
		return
	var now := Time.get_ticks_usec() / 1000000.0
	for c: ClockFilter in clocks.values():
		c.step(delta, now)
	enemies.host_step(delta)
	_host_answer()
	if _guests.is_empty():
		return
	_count += 1
	if _count % maxi(roundi(Engine.physics_ticks_per_second / float(_t.snapshot_hz)), 1) == 0:
		_host_send()


@rpc("any_peer", "call_remote", "reliable")
func _hello() -> void:
	if multiplayer.is_server():
		_guests[multiplayer.get_remote_sender_id()] = true


# Host: a guest's packet stamped with the tick it was seeing.
func heard(peer: int, view_tick: float) -> void:
	if not clocks.has(peer):
		clocks[peer] = ClockFilter.new(_t.clock, Engine.physics_ticks_per_second, 1.0 / float(_t.snapshot_hz))
	(clocks[peer] as ClockFilter).hear(view_tick, Time.get_ticks_usec() / 1000000.0)


# The time (tick) at which this PC shows what `runner` moves.
func view_of(runner: int) -> float:
	if not multiplayer.is_server():
		return _clock.view_tick()
	return (clocks[runner] as ClockFilter).tick() if clocks.has(runner) else -INF


# --- host -> guest -----------------------------------------------------------------------------------------------------

func _host_send() -> void:
	var players := []
	for p: Node in get_tree().get_nodes_in_group("players"):
		if p.peer_id > 0 and "net_ack_seq" in p:
			players.append(p)
			_spots[int(p.peer_id)] = (p as Node3D).global_position
	var mates := get_tree().get_nodes_in_group("companions")
	enemies.host_encode()
	for peer: int in _guests:
		if not peer in multiplayer.get_peers():
			continue
		var at: Vector3 = _spots.get(peer, Vector3.INF)
		_begin()
		_buf.put_u8(players.size())
		for p: Node3D in players:
			_buf.put_u32(int(p.peer_id))
			var from := _buf.get_position()
			_buf.put_u8(0)
			PlayerWire.write(_buf, p, int(p.peer_id) == peer, _count)
			var end := _buf.get_position()
			_buf.seek(from)
			_buf.put_u8(end - from - 1)
			_buf.seek(end)
		var n_at := _buf.get_position()
		var n := 0
		_buf.put_u8(0)
		for c: Node3D in mates:
			if CompanionWire.due(c, _clock.tick):
				n += 1
				CompanionWire.write(_buf, c)
		var end := _buf.get_position()
		_buf.seek(n_at)
		_buf.put_u8(n)
		_buf.seek(end)
		var more := enemies.host_write(_buf, peer, at, _count, true)
		_send(peer)
		while more:
			_begin()
			_buf.put_u8(0)
			_buf.put_u8(0)
			more = enemies.host_write(_buf, peer, at, _count, false)
			_send(peer)


func _begin() -> void:
	_buf.clear()
	_buf.put_u32(_clock.tick)


func _send(peer: int) -> void:
	_snap.rpc_id(peer, _buf.data_array)


@rpc("authority", "call_remote", "unreliable")
func _snap(data: PackedByteArray) -> void:
	_buf.data_array = data
	_buf.seek(0)
	var tick := _buf.get_u32()
	_clock.hear(tick)
	var n := _buf.get_u8()
	for i in n:
		var peer := _buf.get_u32()
		var length := _buf.get_u8()
		var next := _buf.get_position() + length
		for p: Node in get_tree().get_nodes_in_group("players"):
			if p.peer_id == peer and "net_ack_seq" in p:
				PlayerWire.read(_buf, p, tick)
				break
		_buf.seek(next)
	n = _buf.get_u8()
	for i in n:
		CompanionWire.read(_buf, get_tree(), tick)
	enemies.client_read(_buf, tick)


# --- effects -----------------------------------------------------------------------------------------------------------

# Host: this RPC on itself and on every guest whose player is within `metres` of `at` (0 = data "fx_m"). `also` = a peer that gets it anyway.
static func near_rpc(node: Node, method: StringName, args: Array, at: Vector3, metres := 0.0, also := 0) -> void:
	if metres <= 0.0:
		metres = float(NetClock.load_tuning().fx_m)
	node.callv("rpc_id", [1, method] + args)
	if node.multiplayer.get_peers().is_empty():
		return
	for p: Node in node.get_tree().get_nodes_in_group("players"):
		var id := int(p.peer_id)
		if id > 1 and id in node.multiplayer.get_peers() and (id == also or (p as Node3D).global_position.distance_squared_to(at) < metres * metres):
			node.callv("rpc_id", [id, method] + args)
