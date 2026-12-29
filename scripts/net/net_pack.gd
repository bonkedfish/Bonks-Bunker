# NetPack - D-221: the small number formats of the state packets (NetState, EnemyNet, Player intents), on a StreamPeerBuffer.
# Depends on: nothing.
class_name NetPack

const HALF_MAP := 131072.0  # m; positions fit in 3 + 3 + 2 bytes at 1/64 m (height 1/32 m, -1024 .. 1023)


static func put_pos(b: StreamPeerBuffer, p: Vector3) -> void:
	_put24(b, clampi(roundi((p.x + HALF_MAP) * 64.0), 0, 0xffffff))
	_put24(b, clampi(roundi((p.z + HALF_MAP) * 64.0), 0, 0xffffff))
	b.put_u16(clampi(roundi((p.y + 1024.0) * 32.0), 0, 0xffff))


static func get_pos(b: StreamPeerBuffer) -> Vector3:
	var x := _get24(b) / 64.0 - HALF_MAP
	var z := _get24(b) / 64.0 - HALF_MAP
	return Vector3(x, b.get_u16() / 32.0 - 1024.0, z)


static func put_angle8(b: StreamPeerBuffer, a: float) -> void:
	b.put_u8(roundi(wrapf(a, 0.0, TAU) / TAU * 256.0) & 0xff)


static func get_angle8(b: StreamPeerBuffer) -> float:
	return wrapf(b.get_u8() / 256.0 * TAU, -PI, PI)


static func put_angle16(b: StreamPeerBuffer, a: float) -> void:
	b.put_u16(roundi(wrapf(a, 0.0, TAU) / TAU * 65536.0) & 0xffff)


static func get_angle16(b: StreamPeerBuffer) -> float:
	return wrapf(b.get_u16() / 65536.0 * TAU, -PI, PI)


# -1 .. 1 in one byte.
static func put_unit8(b: StreamPeerBuffer, v: float) -> void:
	b.put_8(roundi(clampf(v, -1.0, 1.0) * 127.0))


static func get_unit8(b: StreamPeerBuffer) -> float:
	return clampf(b.get_8() / 127.0, -1.0, 1.0)


# The same rounding without a trip: what the owner predicts with is what the host gets.
static func unit8(v: float) -> float:
	return roundf(clampf(v, -1.0, 1.0) * 127.0) / 127.0


static func put_tick(b: StreamPeerBuffer, tick: float) -> void:
	b.put_u32(maxi(roundi(tick * 16.0), 0))


static func get_tick(b: StreamPeerBuffer) -> float:
	return b.get_u32() / 16.0


static func _put24(b: StreamPeerBuffer, v: int) -> void:
	b.put_u16(v & 0xffff)
	b.put_u8(v >> 16)


static func _get24(b: StreamPeerBuffer) -> int:
	var lo := b.get_u16()
	return lo | (b.get_u8() << 16)
