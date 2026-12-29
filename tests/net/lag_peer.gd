# LagPeer - a MultiplayerPeer round an ENet peer that delays, jitters and drops what ARRIVES, and counts it (D-221 N, tests only).
# Reliable packets keep their order and a "lost" one comes a retransmission later, holding up those behind it (head of line), as SCTP does.
# Depends on: nothing. Used by: net_split_probe.gd, net_split_test.gd.
class_name LagPeer
extends MultiplayerPeerExtension

var inner: MultiplayerPeer
var delay_ms := 0.0
var jitter_ms := 0.0
var loss := 0.0
var bytes_out := 0
var packets_out := 0
var bytes_in := 0
var packets_in := 0
var biggest := 0
var out_reliable := 0          # packets
var out_reliable_bytes := 0
var _wait: Array = []          # [due ms, peer, channel, mode, data], sorted by due
var _ready_q: Array = []
var _rel_due := {}             # peer -> due of its last reliable packet
var _target := 0
var _mode := TRANSFER_MODE_RELIABLE
var _channel := 0
var _rng := RandomNumberGenerator.new()


func setup(p: MultiplayerPeer, delay := 0.0, jitter := 0.0, lost := 0.0) -> MultiplayerPeer:
	inner = p
	delay_ms = delay
	jitter_ms = jitter
	loss = lost
	_rng.seed = 7
	p.peer_connected.connect(func(id: int) -> void: peer_connected.emit(id))
	p.peer_disconnected.connect(func(id: int) -> void: peer_disconnected.emit(id))
	return self


func reset_counts() -> void:
	bytes_out = 0
	packets_out = 0
	bytes_in = 0
	packets_in = 0
	biggest = 0
	out_reliable = 0
	out_reliable_bytes = 0


func _poll() -> void:
	inner.poll()
	var now := Time.get_ticks_usec() / 1000.0
	while inner.get_available_packet_count() > 0:
		var from := inner.get_packet_peer()
		var ch := inner.get_packet_channel()
		var m := inner.get_packet_mode()
		var data := inner.get_packet()
		bytes_in += data.size()
		packets_in += 1
		var due := now + maxf(delay_ms + _rng.randf_range(-jitter_ms, jitter_ms), 0.0)
		var lost := _rng.randf() < loss
		if m == TRANSFER_MODE_RELIABLE:
			if lost:
				due += delay_ms * 2.0 + 50.0
			due = maxf(due, float(_rel_due.get(from, 0.0)))
			_rel_due[from] = due
		elif lost:
			continue
		var i := _wait.size()
		while i > 0 and float(_wait[i - 1][0]) > due:
			i -= 1
		_wait.insert(i, [due, from, ch, m, data])
	var n := 0
	while n < _wait.size() and float(_wait[n][0]) <= now:
		_ready_q.append(_wait[n])
		n += 1
	if n > 0:
		_wait = _wait.slice(n)


func _get_available_packet_count() -> int:
	return _ready_q.size()


func _get_packet_script() -> PackedByteArray:
	return _ready_q.pop_front()[4]


func _get_packet_peer() -> int:
	return _ready_q[0][1]


func _get_packet_channel() -> int:
	return _ready_q[0][2]


func _get_packet_mode() -> TransferMode:
	return _ready_q[0][3]


func _put_packet_script(data: PackedByteArray) -> Error:
	var copies := 1 if _target > 0 else maxi(inner.host.get_peers().size(), 1)
	bytes_out += data.size() * copies
	packets_out += copies
	biggest = maxi(biggest, data.size())
	if _mode == TRANSFER_MODE_RELIABLE:
		out_reliable += copies
		out_reliable_bytes += data.size() * copies
	inner.set_target_peer(_target)
	inner.transfer_mode = _mode
	inner.transfer_channel = _channel
	return inner.put_packet(data)


func _set_target_peer(p: int) -> void:
	_target = p


func _set_transfer_mode(m: TransferMode) -> void:
	_mode = m


func _get_transfer_mode() -> TransferMode:
	return _mode


func _set_transfer_channel(c: int) -> void:
	_channel = c


func _get_transfer_channel() -> int:
	return _channel


func _get_max_packet_size() -> int:
	return 1 << 24


func _is_server() -> bool:
	return inner.get_unique_id() == 1


func _get_unique_id() -> int:
	return inner.get_unique_id()


func _get_connection_status() -> ConnectionStatus:
	return inner.get_connection_status()


func _is_server_relay_supported() -> bool:
	return true


func _set_refuse_new_connections(on: bool) -> void:
	inner.refuse_new_connections = on


func _is_refusing_new_connections() -> bool:
	return inner.refuse_new_connections


func _close() -> void:
	inner.close()


func _disconnect_peer(p: int, force: bool) -> void:
	inner.disconnect_peer(p, force)
