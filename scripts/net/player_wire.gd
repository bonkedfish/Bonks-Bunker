# PlayerWire - D-221: one player in a state packet (NetState): place and view always; the slow meters (bleeding out, revive, using an item) while they run;
# the bike's numbers while on one; the number of the last intent done, to its owner only.
# Depends on: NetPack, Player, BikeRider, LifeState, ItemUse.
class_name PlayerWire

const CROUCHED := 1
const SLOW := 2
const BIKE := 4
const OWNER := 8
const FULL := [0, 1, 9]   # net_state fields sent as whole floats: speed, heading, fuel (the owner corrects itself by them)


static func write(b: StreamPeerBuffer, p: Node, owner: bool, count: int) -> void:
	var slow: bool = count % 10 == 0 or p.life.net_bleed_left > 0.0 or p.life.net_revive_progress > 0.0 or p.item_use.net_use_progress > 0.0
	var on_bike: bool = p.bike.mounted
	b.put_u8((CROUCHED if p.net_crouched else 0) | (SLOW if slow else 0) | (BIKE if on_bike else 0) | (OWNER if owner else 0))
	b.put_float(p.net_position.x)
	b.put_float(p.net_position.y)
	b.put_float(p.net_position.z)
	NetPack.put_angle16(b, p.net_yaw)
	NetPack.put_angle16(b, p.net_pitch)
	if owner:
		b.put_u32(p.net_ack_seq)
	if slow:
		b.put_half(p.life.net_bleed_left)
		b.put_u8(roundi(p.life.net_revive_progress * 255.0))
		b.put_u8(roundi(p.item_use.net_use_progress * 255.0))
	if on_bike:
		var s: PackedFloat32Array = p.bike.net_state
		for i in s.size():
			if i in FULL:
				b.put_float(s[i])
			else:
				b.put_half(s[i])


static func read(b: StreamPeerBuffer, p: Node, tick: int) -> void:
	var flags := b.get_u8()
	p.net_crouched = (flags & CROUCHED) != 0
	p.net_position = Vector3(b.get_float(), b.get_float(), b.get_float())
	p.net_yaw = NetPack.get_angle16(b)
	p.net_pitch = NetPack.get_angle16(b)
	if flags & OWNER:
		p.net_ack_seq = b.get_u32()
	if flags & SLOW:
		p.life.net_bleed_left = b.get_half()
		p.life.net_revive_progress = b.get_u8() / 255.0
		p.item_use.net_use_progress = b.get_u8() / 255.0
	if flags & BIKE:
		var s: PackedFloat32Array = p.bike.net_state
		for i in s.size():
			s[i] = b.get_float() if i in FULL else b.get_half()
		p.bike.net_state = s
	p.on_state(tick)
