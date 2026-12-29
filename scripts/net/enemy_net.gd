# EnemyNet - D-221: the pooled enemies (Zombie0.., Lair0..) between the PCs (child "Enemies" of NetState).
# Who runs one: the PC of the nearest player that is ready (its ground is loaded). That PC sees, thinks, walks and swings for it (Zombie._run_step) and sends
#   the host one packet with all its enemies 20 times a second; the host checks how far they moved, shows them and passes them on. Bosses and bodies moved by
#   a fight (driver) stay on the host. A PC that leaves, goes silent, refuses (ground not loaded) or cheats loses its enemies to the host at once.
# The host alone: waking and sleeping, health, damage both ways (a blow is a claim he checks by distance and time), poses of feigners, loot, deaths, noise.
# Guests know only enemies within relevance_m of their player: they "enter" and "leave" by reliable events, a few per packet, so nothing floods a joiner.
# Record: id u8, flags u8 (brain 2 bits, 4 attacking, pose 2 bits, life 2 bits, 128 lurking), place 8, yaw 1; host -> guest also health u16 (1/8 hp).
# In solo nothing here runs. Depends on: EnemyNetRules, NetPack, NetClock, NetState (parent), Zombie, WorldStreamer (group "world_streamer"), data/net/sync.json.
class_name EnemyNet
extends Node

enum Ev { ENTER, LEAVE, RUN, DROP, DIED, HEAR }
const LAIR := 128
const ATTACKING := 4
const LURKING := 128

var _z: Array[Node] = []        # id -> zombie or null
var _ids := PackedInt32Array()  # ids in use
var _t: Dictionary
var _state: NetState
var _clock: NetClock
var _streamer: Node
# host
var _known := {}      # guest -> {id: life}
var _able := {}       # guest -> true: its ground is loaded, it can run enemies
var _heard := {}      # guest -> ms of its last packet
var _rest_until := {} # guest -> ms: gets no enemies before this
var _events := {}     # guest -> Array of events waiting to go
var _check := 0.0
var _rec: Array[PackedByteArray] = []
var _sent_pos := PackedVector3Array()
var _sent_key := PackedInt64Array()
var _busy_until := PackedInt32Array()   # tick: this one changes, send it
var _enc := StreamPeerBuffer.new()
var _spill := 0       # host_write: where the next packet goes on
# guest
var _mine := {}       # id -> true: run here
var _am_able := false
var _able_check := 0.0
var _out := StreamPeerBuffer.new()
var _tick := 0


func _ready() -> void:
	_state = get_parent()
	_clock = _state.get_parent()
	_t = NetClock.load_tuning()
	_z.resize(256)
	_rec.resize(256)
	_sent_pos.resize(256)
	_sent_key.resize(256)
	_busy_until.resize(256)


static func of(tree: SceneTree) -> EnemyNet:
	var s := NetState.of(tree)
	return s.enemies if s else null


# Every pooled enemy, from its _ready. The id comes from its name, which is the same on every PC.
func register(z: Node) -> void:
	var n := str(z.name)
	var id := n.trim_prefix("Lair").to_int() + LAIR if n.begins_with("Lair") else n.trim_prefix("Zombie").to_int()
	if id < 0 or id > 255 or not (n.begins_with("Lair") or n.begins_with("Zombie")):
		return
	z.net_id = id
	_z[id] = z
	if not _ids.has(id):
		_ids.append(id)


func _alive(z: Variant) -> bool:
	return is_instance_valid(z)


# --- host: who runs what ----------------------------------------------------------------------------------------------

func host_step(delta: float) -> void:
	if _state.guests().is_empty():
		return
	_check -= delta
	if _check > 0.0:
		return
	_check = float(_t.runner.check_s)
	var now := Time.get_ticks_msec()
	var spot := {}
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		var id := int(p.peer_id)
		if id == 1 or (id > 1 and _able.has(id) and now >= int(_rest_until.get(id, 0))):
			spot[id] = p.global_position
	var silent := int(float(_t.runner.silent_s) * 1000.0)
	var dist := {}
	var work := runners()
	for id in _ids:
		var z: Node = _z[id]
		if not _alive(z) or not z.net_active:
			continue
		if z.runner != 1 and (not spot.has(z.runner) or now - maxi(int(_heard.get(z.runner, 0)), z.runner_since) > silent):
			_rest_until[z.runner] = now + int(float(_t.runner.rest_s) * 1000.0)
			spot.erase(z.runner)
			host_give(z, 1)
		if z.health.is_dead() or now - z.runner_since < int(float(_t.runner.hold_s) * 1000.0) or z.net_attacking:
			continue
		var want := 1
		if not host_only(z):
			dist.clear()
			for peer: int in spot:
				if peer == 1 or (_known.get(peer, {}) as Dictionary).get(id, -1) == z.life():
					dist[peer] = (spot[peer] as Vector3).distance_to(z.global_position)
			want = EnemyNetRules.pick(z.runner, dist, work, _t.runner)
		if want != z.runner:
			work[z.runner] = int(work.get(z.runner, 0)) - 1
			work[want] = int(work.get(want, 0)) + 1
			host_give(z, want)


func host_only(z: Node) -> bool:
	return z.driver != null or bool(z.def.get("boss", false))


# Host: from now on `peer` runs this body. It starts from what the host knows; the guest walks on from where it shows it.
func host_give(z: Node, peer: int) -> void:
	if z.runner == peer:
		return
	if z.runner != 1:
		_event(z.runner, [Ev.DROP, z.net_id])
	var st: Array = z.hand_over()
	z.set_runner(peer)
	if peer == 1:
		z.take_over(st)
	else:
		_event(peer, [Ev.RUN, z.net_id, z.life(), st])


func host_peer_gone(peer: int) -> void:
	for d: Dictionary in [_known, _able, _heard, _rest_until, _events]:
		d.erase(peer)
	for id in _ids:
		if _alive(_z[id]) and _z[id].runner == peer:
			host_give(_z[id], 1)


# Host: a body went back to the pool or was woken anew: nobody else runs it any more.
func host_reset(z: Node) -> void:
	if z.runner != 1:
		_event(z.runner, [Ev.DROP, z.net_id])
		z.set_runner(1)


func host_died(z: Node) -> void:
	for peer: int in _known:
		if (_known[peer] as Dictionary).has(z.net_id):
			_event(peer, [Ev.DIED, z.net_id, z.life()])


# Host: a noise reaches a body somebody else runs. Several bodies and one noise go as one event.
func host_hear(z: Node, pos: Vector3) -> void:
	var q: Array = _events.get(z.runner, [])
	if not q.is_empty() and q[-1][0] == Ev.HEAR and (q[-1][1] as Vector3).distance_squared_to(pos) < 1.0:
		if not (q[-1][2] as PackedByteArray).has(z.net_id):
			var ids: PackedByteArray = q[-1][2]
			ids.append(z.net_id)
			q[-1][2] = ids
		return
	_event(z.runner, [Ev.HEAR, pos, PackedByteArray([z.net_id])])


func _event(peer: int, e: Array) -> void:
	if not _state.clocks.has(peer) and not _known.has(peer):
		return
	if not _events.has(peer):
		_events[peer] = []
	(_events[peer] as Array).append(e)


# --- host -> guest ------------------------------------------------------------------------------------------------------

# Once per snapshot: every active body's record.
func host_encode() -> void:
	for id in _ids:
		var z: Node = _z[id]
		if not _alive(z) or not z.net_active:
			continue
		var flags := _flags(z)
		var hp := clampi(ceili(z.health.current * 8.0), 0, 65535)
		var key := flags | hp << 8 | (roundi(wrapf(z.rotation.y, 0.0, TAU) / TAU * 256.0) & 0xff) << 24
		if key != _sent_key[id] or z.global_position.distance_squared_to(_sent_pos[id]) > 0.0004:
			_sent_key[id] = key
			_sent_pos[id] = z.global_position
			_busy_until[id] = _clock.tick + 15
		_enc.clear()
		_enc.put_u8(id)
		_enc.put_u8(flags)
		NetPack.put_pos(_enc, z.global_position)
		NetPack.put_angle8(_enc, z.rotation.y)
		_enc.put_u16(hp)
		_rec[id] = _enc.data_array


func _flags(z: Node) -> int:
	return int(z.brain.state) | (ATTACKING if z.net_attacking else 0) | (int(z.net_pose) & 3) << 3 | (int(z.life()) & 3) << 5 | (LURKING if z.lurking() else 0)


# Writes this guest's enemies until the packet is full; true = there is more, call again with first = false.
func host_write(b: StreamPeerBuffer, peer: int, at: Vector3, count: int, first: bool) -> bool:
	if first:
		_spill = 0
		_relevance(peer, at)
		var q: Array = _events.get(peer, [])
		if not q.is_empty():
			_events[peer] = []
			_ev.rpc_id(peer, q)
	var known: Dictionary = _known.get(peer, {})
	var limit := int(_t.packet_bytes)
	var far := float(_t.far_m) * float(_t.far_m)
	var far_every := int(_t.far_every)
	var idle := roundi(float(_t.idle_resend_s) * float(_t.snapshot_hz))
	while _spill < _ids.size():
		var id := _ids[_spill]
		var z: Node = _z[id]
		if known.has(id) and _alive(z) and z.net_active and z.life() == int(known[id]):
			var due: bool = _busy_until[id] >= _clock.tick and (z.global_position.distance_squared_to(at) < far or (count + id) % far_every == 0)
			if due or (count + id) % idle == 0:
				if b.get_position() + 13 > limit:
					return true
				b.put_data(_rec[id])
		_spill += 1
	return false


# Which enemies this guest knows: those near its player. New ones a few at a time, nearest pool first.
func _relevance(peer: int, at: Vector3) -> void:
	var bodiless := not at.is_finite()  # a guest without a player body (tests) knows them all
	if not bodiless and not _able.has(peer):
		return
	if not _known.has(peer):
		_known[peer] = {}
	var known: Dictionary = _known[peer]
	var into := float(_t.relevance_m) * float(_t.relevance_m)
	var out := float(_t.relevance_out_m) * float(_t.relevance_out_m)
	var room := int(_t.enter_per_snapshot)
	for id in _ids:
		var z: Node = _z[id]
		var here: bool = _alive(z) and z.net_active
		var d: float = INF if not here else 0.0 if bodiless else z.global_position.distance_squared_to(at)
		if known.has(id):
			if not here or z.life() != int(known[id]) or d > out:
				known.erase(id)
				if here and z.runner == peer:
					host_give(z, 1)
				_event(peer, [Ev.LEAVE, id])
		if not known.has(id) and d < into and room > 0:
			room -= 1
			known[id] = z.life()
			_event(peer, [Ev.ENTER, id, z.life(), z.net_enemy, z.net_style, z.net_pose, z.global_position, z.rotation.y, z.health.current])


# --- guest --------------------------------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _ev(list: Array) -> void:
	for e: Array in list:
		if e[0] == Ev.HEAR:
			for id in e[2]:
				if _mine.has(id):
					_z[id].hear(e[1])
			continue
		var z: Node = _z[int(e[1])]
		if not _alive(z):
			continue
		var id := int(e[1])
		match int(e[0]):
			Ev.ENTER:
				_mine.erase(id)
				z.client_enter(e)
			Ev.LEAVE:
				_mine.erase(id)
				z.client_leave()
			Ev.RUN:
				if z.net_active and z.life() == int(e[2]):
					_mine[id] = true
					z.set_runner(multiplayer.get_unique_id())
					z.take_over(e[3])
			Ev.DROP:
				if _mine.erase(id):
					z.set_runner(1)
			Ev.DIED:
				if z.net_active and z.life() == int(e[2]):
					z.health.current = 0.0


func client_read(b: StreamPeerBuffer, tick: int) -> void:
	while b.get_available_bytes() >= 13:
		var id := b.get_u8()
		var flags := b.get_u8()
		var at := NetPack.get_pos(b)
		var yaw := NetPack.get_angle8(b)
		var hp := b.get_u16()
		var z: Node = _z[id]
		if not _alive(z) or not z.net_active or z.life() & 3 != flags >> 5 & 3 or z.health.current <= 0.0:
			continue
		z.health.current = hp / 8.0
		z.net_pose = flags >> 3 & 3
		if not _mine.has(id):
			z.net_attacking = (flags & ATTACKING) != 0
			z.brain.state = flags & 3
			z.on_state(tick, at, yaw)


func client_step(delta: float) -> void:
	_able_check -= delta
	if _able_check <= 0.0 and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_able_check = 0.5
		var me := get_tree().get_first_node_in_group("local_player") as Node3D
		var ok := me != null and ground_here(me.global_position)
		if ok != _am_able:
			_am_able = ok
			_say_able.rpc_id(1, ok)
	if _mine.is_empty():
		return
	for id: int in _mine.keys():  # never let one walk where there is no ground here
		if not _alive(_z[id]) or not _z[id].net_active:
			_mine.erase(id)
		elif not ground_here(_z[id].global_position):
			_mine.erase(id)
			_z[id].set_runner(1)
			_refuse.rpc_id(1, id)
	_tick += 1
	if _tick % maxi(roundi(Engine.physics_ticks_per_second / float(_t.snapshot_hz)), 1) == 0:
		_send_mine()


func _send_mine() -> void:
	var beat := (_tick / 3) % 5 == 0
	_out.clear()
	NetPack.put_tick(_out, _clock.view_tick())
	for id: int in _mine:
		var z: Node = _z[id]
		var flags := _flags(z)
		var key := flags | (roundi(wrapf(z.rotation.y, 0.0, TAU) / TAU * 256.0) & 0xff) << 24
		if key != _sent_key[id] or z.global_position.distance_squared_to(_sent_pos[id]) > 0.0004:
			_sent_key[id] = key
			_sent_pos[id] = z.global_position
			_busy_until[id] = _tick + 15
		if _busy_until[id] < _tick and not beat:
			continue
		if _out.get_position() + 11 > int(_t.packet_bytes):
			_run_state.rpc_id(1, _out.data_array)
			_out.clear()
			NetPack.put_tick(_out, _clock.view_tick())
		_out.put_u8(id)
		_out.put_u8(flags)
		NetPack.put_pos(_out, z.global_position)
		NetPack.put_angle8(_out, z.rotation.y)
	if _out.get_position() > 4 or beat:
		_run_state.rpc_id(1, _out.data_array)


func view_of(runner: int) -> float:
	return _state.view_of(runner)


func ahead_ticks() -> float:
	return float(_t.clock.extrapolate_s) * Engine.physics_ticks_per_second


# Is the map loaded under this place on this PC?
func ground_here(at: Vector3) -> bool:
	if _streamer == null or not is_instance_valid(_streamer):
		_streamer = get_tree().get_first_node_in_group("world_streamer")
	if _streamer and _streamer.has_method("has_ground"):
		return _streamer.has_ground(at)
	if _streamer == null or not "grid" in _streamer or _streamer.grid == null:
		return true
	var c: Vector2i = _streamer.grid.cell_of(at)
	return _streamer.is_loaded(c)


# Guest: something an enemy it runs has done. what: "swipe", "shot", "burst", "scream".
func claim(z: Node, what: String, target: Node) -> void:
	_claim.rpc_id(1, z.net_id, z.life(), what, target_code(target))


# --- guest -> host -------------------------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _say_able(ok: bool) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	if ok:
		_able[peer] = true
		return
	_able.erase(peer)
	for id in _ids:
		if _alive(_z[id]) and _z[id].runner == peer:
			host_give(_z[id], 1)


@rpc("any_peer", "call_remote", "reliable")
func _refuse(id: int) -> void:
	var z: Node = _z[id & 0xff]
	if multiplayer.is_server() and _alive(z) and z.runner == multiplayer.get_remote_sender_id():
		host_give(z, 1)
		z.runner_since = Time.get_ticks_msec() + int(float(_t.runner.rest_s) * 1000.0)


@rpc("any_peer", "call_remote", "unreliable")
func _run_state(data: PackedByteArray) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	_out.data_array = data
	_out.seek(0)
	if data.size() < 4:
		return
	var tick := minf(NetPack.get_tick(_out), float(_clock.tick))
	_state.heard(peer, tick)
	_heard[peer] = Time.get_ticks_msec()
	while _out.get_available_bytes() >= 11:
		var id := _out.get_u8()
		var flags := _out.get_u8()
		var at := NetPack.get_pos(_out)
		var yaw := NetPack.get_angle8(_out)
		var z: Node = _z[id]
		if not _alive(z) or not z.net_active or z.runner != peer or z.life() & 3 != flags >> 5 & 3 or z.health.is_dead():
			continue
		if not z.host_state(tick, at, yaw, flags & 3, (flags & ATTACKING) != 0, (flags & LURKING) != 0):
			if z.strikes >= int(_t.runner.max_strikes):
				push_warning("EnemyNet: %s moves too fast on peer %d; the host runs it again" % [z.name, peer])
				_rest_until[peer] = Time.get_ticks_msec() + int(float(_t.runner.rest_s) * 1000.0)
				host_give(z, 1)


@rpc("any_peer", "call_remote", "reliable")
func _claim(id: int, life: int, what: String, code: int) -> void:
	if not multiplayer.is_server():
		return
	var z: Node = _z[id & 0xff]
	if _alive(z) and z.net_active and z.runner == multiplayer.get_remote_sender_id() and z.life() == life and not z.health.is_dead():
		z.host_claim(what, target_of(code))


# A body an enemy can go for, as a number every PC reads the same: a player's peer, minus a companion's key, or below -1000000 an enemy's id.
static func target_code(t: Node) -> int:
	if not is_instance_valid(t):
		return 0
	if "net_id" in t:
		return -1000000 - int(t.net_id)
	if "companion_id" in t:
		return -1 - CompanionWire.key(t)
	return int(t.peer_id)


func target_of(code: int) -> Node:
	if code == 0:
		return null
	if code <= -1000000:
		return _z[(-1000000 - code) & 0xff]
	for p: Node in get_tree().get_nodes_in_group("players"):
		if (code < 0 and "companion_id" in p and CompanionWire.key(p) == -1 - code) or (code > 0 and int(p.peer_id) == code):
			return p
	return null


# For tests and the net graph: how many enemies each PC runs, as the host sees it.
func runners() -> Dictionary:
	var out := {}
	for id in _ids:
		if _alive(_z[id]) and _z[id].net_active:
			out[_z[id].runner] = int(out.get(_z[id].runner, 0)) + 1
	return out
