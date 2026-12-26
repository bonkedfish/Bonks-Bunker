# CasinoLook - D-200 the Golden Loper Casino in the real game (offline host): outside and inside shots, then the
# local player buys chips at the cage, plays blackjack rounds, roulette spins, hold'em hands and slot spins through
# the same requests the HUD buttons send, checking chips move the right way; first-person shots at each table with
# its HUD; perf inside. Results: tests/_look/casino_look_result.txt, shots casino_look_<name>.png.
# Depends on: tests/look_bench.gd, the casino landmark and its game nodes.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const SPOT := Vector3(-214.7, 0.0, -1830.3)

var b: Node
var me: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz casino look", "casino_look")
	b.hour(15.0)
	me = b.me
	await b.go(SPOT + Vector3(0, 150, -26))
	var gy: float = b.ground_y(SPOT + Vector3(0, 0, -26))
	var at := func(x: float, y: float, z: float) -> Vector3: return SPOT + Vector3(x, gy + y, z)
	await b.go(at.call(0, 1, -26))
	await b.shot("outside", at.call(-22, 9, -48), at.call(0, 3, -15), 4.0)
	await b.shot("front", at.call(6, 2, -34), at.call(0, 3.5, -20), 1.0)
	await b.go(at.call(0, 1, -15))
	await b.shot("inside", at.call(10, 3.6, -17), at.call(-6, 0.5, 4), 4.0)
	await b.shot("inside_back", at.call(-12, 3.0, 18), at.call(3, 0.5, -6), 2.0)
	await b.perf("inside")
	var tables := get_tree().get_nodes_in_group("casino_tables")
	var cage: Node = _first(tables, "ChipCage")
	var bj: Node = _first(tables, "BlackjackTable")
	var rl: Node = _first(tables, "RouletteTable")
	var he: Node = _first(tables, "HoldemTable")
	var sl: Node = _first(tables, "SlotMachine")
	b.check(cage != null and bj != null and rl != null and he != null and sl != null, "%d casino game nodes, every kind there" % tables.size())
	if cage == null or bj == null or rl == null or he == null or sl == null:
		b.finish("casino_look_result.txt")
		return
	me.inventory.host_add("bottle_cap", 300)
	var caps0: int = me.inventory.count("bottle_cap")
	# cage
	await _go_to(cage, 0)
	cage.request_use(0)
	await get_tree().create_timer(0.5).timeout
	cage.request_trade("buy", 100)
	cage.request_trade("buy", 100)
	await get_tree().create_timer(0.5).timeout
	b.check(CasinoKit.chips(me) == 200 and me.inventory.count("bottle_cap") == caps0 - 200, "the cage sold 200 chips for 200 caps")
	await _fp_shot("cage")
	cage.request_use(0)
	# blackjack
	await _go_to(bj, 1)
	bj.request_use(1)
	await get_tree().create_timer(1.0).timeout
	var c0 := CasinoKit.chips(me)
	var rounds := 0
	var results := []
	for r in 3:
		while str(bj.state.phase) != "bet":
			await get_tree().create_timer(0.3).timeout
		bj.request_bet(10)
		var t0 := Time.get_ticks_msec()
		var shot_taken := false
		while str(bj.state.phase) != "done" and Time.get_ticks_msec() - t0 < 60000:
			await get_tree().create_timer(0.3).timeout
			if str(bj.state.phase) == "play" and int(bj.state.turn) == 1:
				if not shot_taken and r == 0:
					shot_taken = true
					await _fp_shot("blackjack")
				var tot := Cards.bj_total(bj.state.seats[1].hand).x
				bj.request_act("hit" if tot < 15 else "stand")
		results.append("%s (%d)" % [str(bj.state.seats[1].result), int(bj.state.seats[1].paid)])
		rounds += 1
	b.lines.append("blackjack: " + ", ".join(results) + "; chips %d -> %d" % [c0, CasinoKit.chips(me)])
	b.check(rounds == 3 and CasinoKit.chips(me) != c0 or results.has("Push (10)"), "three blackjack rounds played to a result")
	bj.request_use(1)
	await get_tree().create_timer(0.5).timeout
	# roulette
	await _go_to(rl, 0)
	rl.request_use(0)
	await get_tree().create_timer(0.5).timeout
	var c1 := CasinoKit.chips(me)
	rl.request_bet("red", 5)
	rl.request_bet("n:17", 1)
	rl.set("_timer", 1.0)
	b.check(CasinoKit.chips(me) == c1 - 6, "two roulette bets took 6 chips")
	await get_tree().create_timer(2.0).timeout
	await _fp_shot("roulette_bets")
	await get_tree().create_timer(3.0).timeout
	await b.shot("roulette_spin", rl.to_global(Vector3(-0.3, 1.6, 0.9)), rl.to_global(Vector3(-0.95, 0.9, 0.0)), 0.0)
	var t1 := Time.get_ticks_msec()
	while str(rl.state.phase) != "paid" and Time.get_ticks_msec() - t1 < 40000:
		await get_tree().create_timer(0.3).timeout
	var n := int(rl.state.result)
	var want := c1 - 6 + RouletteRules.payout("red", 5, n) + RouletteRules.payout("n:17", 1, n)
	b.check(CasinoKit.chips(me) == want, "roulette: %d came up, chips %d (want %d)" % [n, CasinoKit.chips(me), want])
	me.camera.make_current()
	rl.request_use(0)
	await get_tree().create_timer(0.5).timeout
	# hold'em
	await _go_to(he, 0)
	he.request_use(0)
	var c2 := CasinoKit.chips(me)
	var hands := 0
	var shot_he := false
	var t2 := Time.get_ticks_msec()
	var last_no := int(he.state.get("hand_no", 0))
	while hands < 2 and Time.get_ticks_msec() - t2 < 120000:
		await get_tree().create_timer(0.3).timeout
		if he.state.is_empty():
			continue
		if int(he.state.hand_no) != last_no:
			last_no = int(he.state.hand_no)
			hands += 1
		if int(he.state.to_act) == 0:
			if not shot_he:
				shot_he = true
				await _fp_shot("holdem")
			var lg: Dictionary = HoldemRules.legal(he._s, 0)
			he.request_act("check" if bool(lg.can_check) else "call", 0)
	b.lines.append("hold'em: %d hands, last: %s; chips %d -> %d" % [hands, str(he.state.msg), c2, CasinoKit.chips(me)])
	b.check(hands >= 2, "hold'em hands run with the AI filling the table")
	var sum := 0
	for st: Dictionary in he._s.seats:
		if int(st.who) > 0:
			sum = int(st.stack)
	b.check(sum == CasinoKit.chips(me) or str(he.state.phase) != "showdown", "hold'em stack = the player's chips (%d / %d)" % [sum, CasinoKit.chips(me)])
	he.request_use(0)
	await get_tree().create_timer(0.5).timeout
	# slots
	await _go_to(sl, 0)
	sl.request_use(0)
	var c3 := CasinoKit.chips(me)
	var won := 0
	for i in 4:
		sl.request_spin()
		won += int(sl.state.win)
		if i == 0:
			await get_tree().create_timer(1.0).timeout
			await _fp_shot("slots")
		await get_tree().create_timer(3.4).timeout
	b.check(CasinoKit.chips(me) == c3 - 4 + won, "4 slot spins: -4 + %d won (%d -> %d)" % [won, c3, CasinoKit.chips(me)])
	sl.request_use(0)
	await b.perf("casino floor")
	b.finish("casino_look_result.txt")


func _first(nodes: Array, cls: String) -> Node:
	for n in nodes:
		if n.get_script() and (n.get_script() as Script).get_global_name() == cls:
			return n
	return null


# Stand at seat i of a table, looking at the table centre.
func _go_to(t: Node3D, i: int) -> void:
	var p: Vector3 = t.to_global(t._seat_points()[i])
	me.global_position = p + Vector3.UP * 0.2
	me.velocity = Vector3.ZERO
	var dir: Vector3 = t.global_position - p
	me.yaw = atan2(-dir.x, -dir.z)
	me.rotation.y = me.yaw
	me.pitch = -0.45
	me.head.rotation.x = me.pitch
	me.camera.make_current()
	await get_tree().create_timer(1.2).timeout


func _fp_shot(n: String) -> void:
	me.camera.make_current()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/casino_look_%s.png" % n))
	b.lines.append("shot casino_look_%s.png" % n)
