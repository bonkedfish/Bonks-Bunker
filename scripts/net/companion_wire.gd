# CompanionWire - D-221: Bonk / Evan in a state packet (NetState): sent while they move or lie bleeding, else once a second.
# Depends on: NetPack, Companion, LifeState.
class_name CompanionWire


# Host: does this one go into this tick's packets?
static func due(c: Node, tick: int) -> bool:
	if c.net_position.distance_squared_to(c.wire_last) > 0.0004 or absf(angle_difference(c.net_yaw, c.wire_yaw)) > 0.02 or c.life.net_bleed_left > 0.0:
		c.wire_last = c.net_position
		c.wire_yaw = c.net_yaw
		c.wire_until = tick + 15
	return tick <= c.wire_until or tick % 60 < 3


static func write(b: StreamPeerBuffer, c: Node) -> void:
	b.put_u16(key(c))
	NetPack.put_pos(b, c.net_position)
	NetPack.put_angle8(b, c.net_yaw)
	b.put_half(c.life.net_bleed_left)
	b.put_u8(roundi(c.life.net_revive_progress * 255.0))


static func read(b: StreamPeerBuffer, tree: SceneTree, tick: int) -> void:
	var id := b.get_u16()
	var at := NetPack.get_pos(b)
	var yaw := NetPack.get_angle8(b)
	var bleed := b.get_half()
	var revive := b.get_u8() / 255.0
	for c: Node in tree.get_nodes_in_group("companions"):
		if key(c) == id:
			c.net_position = at
			c.net_yaw = yaw
			c.life.net_bleed_left = bleed
			c.life.net_revive_progress = revive
			c.on_state(tick)
			return


static func key(c: Node) -> int:
	return str(c.companion_id).hash() & 0xffff
