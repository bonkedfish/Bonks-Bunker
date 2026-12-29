# FutsalYard - D-226 a futsal court in the small test world (NetYard), without the rest of the map: used by futsal_net_test, futsal_strip and futsal_feel_probe.
# Depends on: NetYard, BotPlayer, FutsalMatch, world/landmarks/futsal_court.scn (only for pictures).
class_name FutsalYard
extends NetYard

var game: FutsalMatch


# looks: with the real court round it (needs a window).
func make(looks := false) -> void:
	build()
	if looks and ResourceLoader.exists("res://world/landmarks/futsal_court.scn"):
		var court: Node3D = load("res://world/landmarks/futsal_court.scn").instantiate()
		court.name = "futsal_court"
		add_child(court)
		game = court.find_child("FutsalMatch", true, false) as FutsalMatch
	else:
		game = load("res://scenes/futsal_match.tscn").instantiate()
		add_child(game)


# Host: `peer` plays in `slot` from now on.
func join(peer: int, slot: int) -> void:
	game.meta.peers[slot] = peer
	game.meta.names[slot] = "P%d" % peer
	game.s.run[slot].peer = peer
	game._sync_meta.rpc(game.meta)


# Host: only `slots` are on the pitch, the others stand in a corner; the ball lies at `ball`.
func alone(slots: Array, ball: Vector2) -> void:
	var s := game.s
	s.phase = "play"
	s.clock = 999.0
	for r in s.run:
		if not (r.slot in slots) and r.peer == 0:
			r.peer = 99
		if not (r.slot in slots):
			r.reset(Vector2(-11.0, -18.0 + r.slot), 0.0)
	s.ball.put(Vector3(ball.x, 0.105, ball.y))
	s.owner = -1
	s.last_touch = -1


func put(slot: int, at: Vector2, yaw := 0.0) -> void:
	game.s.run[slot].reset(at, yaw)
	game._place(slot)
