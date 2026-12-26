# CasinoTest - D-200 the casino's pure rules: card helpers, blackjack (totals, naturals, dealer play, settlement,
# 2,000 basic-strategy rounds stay near the house edge), hold'em (hand ranking on known hands, side pots, 300 AI-only
# hands keep every chip), roulette (payouts, the spin is the same from the same seed, all pockets come up over many
# seeds, spins last a believable time) and slots (return rate). Results: tests/_look/casino_test.txt.
# Depends on: Cards, BlackjackRules, HoldemRules, RouletteRules, SlotsRules.
extends Node

var _log := PackedStringArray()
var _fails := 0


func _check(ok: bool, what: String) -> void:
	_log.append(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _c(s: String) -> int:  # "As" -> card
	return Cards.RANKS.find(s[0]) + 13 * Cards.SUITS.find(s[1])


func _h(names: String) -> Array:
	var out := []
	for n in names.split(" "):
		out.append(_c(n))
	return out


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 200
	# cards
	_check(Cards.shoe(6, rng).size() == 312, "a 6-deck shoe has 312 cards")
	_check(Cards.bj_total(_h("As Kd")) == Vector2i(21, 1), "A K = soft 21")
	_check(Cards.bj_total(_h("As Ad 9c")) == Vector2i(21, 1), "A A 9 = soft 21")
	_check(Cards.bj_total(_h("Ts 9d 5c")).x == 24, "T 9 5 = 24 (bust)")
	var order := [["2c 3d 4h 5s 7c 9d Jh", 0], ["As Ad 4h 5s 7c 9d Jh", 1], ["As Ad 4h 4s 7c 9d Jh", 2],
		["As Ad Ah 5s 7c 9d Jh", 3], ["2c 3d 4h 5s 6c 9d Kh", 4], ["2c 7c 4c 9c Jc 9d Kh", 5],
		["As Ad Ah 5s 5c 9d Jh", 6], ["As Ad Ah Ac 7c 9d Jh", 7], ["9c Tc Jc Qc Kc 2d 3h", 8]]
	for o: Array in order:
		_check(Cards.category(Cards.best_hand(_h(o[0]))) == int(o[1]), "%s is a %s" % [o[0], Cards.HAND_NAMES[o[1]]])
	_check(Cards.best_hand(_h("As 2d 3h 4s 5c 9d Jh")) >> 20 == 4, "the wheel A-2-3-4-5 is a straight")
	_check(Cards.best_hand(_h("2s 3d 4h 5s 6c")) > Cards.best_hand(_h("As 2d 3h 4s 5c")), "6-high straight beats the wheel")
	_check(Cards.best_hand(_h("As Ad Kh 7s 2c")) > Cards.best_hand(_h("As Ad Qh 7s 2c")), "pair of aces: king kicker beats queen")
	_check(Cards.best_hand(_h("Ks Kd 2h 2s 9c")) == Cards.best_hand(_h("Kh Kc 2d 2c 9s")), "equal hands tie")
	_blackjack(rng)
	_holdem(rng)
	_roulette()
	var rr := SlotsRules.return_rate(SlotsRules.tuning())
	_check(rr > 0.88 and rr < 0.97, "slots return %.1f%% of bets" % (rr * 100.0))
	_log.append("%d failure(s)" % _fails)
	var f := FileAccess.open("res://tests/_look/casino_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _blackjack(rng: RandomNumberGenerator) -> void:
	var t := BlackjackRules.tuning()
	var s := BlackjackRules.new_table(t, rng)
	s.seats[0].who = -1
	var staked := 0
	var back := 0
	var t0 := Time.get_ticks_usec()
	for r in 2000:
		BlackjackRules.new_round(s, t, rng)
		s.seats[0].bet = 10
		for w: int in BlackjackRules.deal_order(s):
			BlackjackRules.deal_to(s, w)
		BlackjackRules.start_play(s)
		var guard := 0
		while int(s.turn) >= 0 and guard < 20:
			var kind := BlackjackRules.ai_action(s.seats[0].hand, s.dealer[0])
			BlackjackRules.act(s, 0, kind)
			guard += 1
		while BlackjackRules.dealer_draws(s, t):
			BlackjackRules.deal_to(s, -1)
		staked += int(s.seats[0].bet)
		BlackjackRules.settle(s, t)
		back += int(s.seats[0].paid)
		if r == 0:
			_check(str(s.seats[0].result) != "", "a round settles with a result (%s)" % str(s.seats[0].result))
	var edge := 1.0 - float(back) / float(staked)
	_check(absf(edge) < 0.06, "2000 basic-strategy rounds: player return %.1f%% (house edge %.1f%%), %.0f us a round" % [
		100.0 * back / staked, edge * 100.0, (Time.get_ticks_usec() - t0) / 2000.0])
	var hand := _h("Ts 6d")
	_check(BlackjackRules.ai_action(hand, _c("Th")) == "hit" and BlackjackRules.ai_action(hand, _c("5h")) == "stand", "16 hits a 10, stands on a 5")


func _holdem(rng: RandomNumberGenerator) -> void:
	var t := HoldemRules.tuning()
	var s := HoldemRules.new_table(t)
	var total := 0
	for i in 6:
		s.seats[i].who = -1
		s.seats[i].name = "AI%d" % i
		s.seats[i].stack = 100 + i * 37
		total += int(s.seats[i].stack)
	var hands := 0
	var showdowns := 0
	var t0 := Time.get_ticks_usec()
	var conserved := true
	for h in 300:
		if not HoldemRules.can_start(s, t):
			break
		HoldemRules.start_hand(s, t, rng)
		var guard := 0
		while guard < 200:
			guard += 1
			if HoldemRules.hand_over_by_folds(s):
				break
			if HoldemRules.street_over(s):
				HoldemRules.next_street(s)
				if str(s.phase) == "showdown":
					break
				continue
			var i := int(s.to_act)
			var d: Array = HoldemRules.ai_decide(s, i, t, rng)
			if not HoldemRules.act(s, i, str(d[0]), int(d[1])):
				HoldemRules.act(s, i, "fold")
		var won := HoldemRules.showdown(s)
		if (s.pots as Array).size() > 0 and str(s.pots[0].hand) != "":
			showdowns += 1
		hands += 1
		var sum := 0
		for st: Dictionary in s.seats:
			sum += int(st.stack)
		if sum != total:
			conserved = false
			_log.append("  hand %d: chips %d != %d (won %s)" % [h, sum, total, str(won)])
			break
		for st: Dictionary in s.seats:  # keep the table full
			if int(st.stack) < int(t.big_blind):
				total += 100 - int(st.stack)
				st.stack = 100
	_check(conserved and hands >= 300, "%d AI hands, %d to a showdown, no chip made or lost, %.2f ms a hand" % [hands, showdowns,
		(Time.get_ticks_usec() - t0) / 1000.0 / maxf(hands, 1)])
	# side pot: A all-in for 10 with the best hand, B and C put 50 each
	var p := HoldemRules.new_table(t)
	for i in 3:
		p.seats[i].who = -1
		p.seats[i].name = "S%d" % i
		p.seats[i].in_hand = true
	p.seats[0].put = 10
	p.seats[1].put = 50
	p.seats[2].put = 50
	p.seats[0].hole = _h("As Ad")
	p.seats[1].hole = _h("Ks Kd")
	p.seats[2].hole = _h("2c 7d")
	p.board = _h("3h 8s 9c Jd 4h")
	var won := HoldemRules.showdown(p)
	_check(int(won.get(0, 0)) == 30 and int(won.get(1, 0)) == 80, "side pot: the short all-in wins 30, the next best the other 80 (%s)" % str(won))


func _roulette() -> void:
	var t := RouletteRules.tuning()
	_check(RouletteRules.payout("n:17", 2, 17) == 72 and RouletteRules.payout("n:17", 2, 18) == 0, "a straight-up pays 35:1")
	_check(RouletteRules.payout("red", 5, 1) == 10 and RouletteRules.payout("red", 5, 0) == 0, "red pays 1:1, zero loses")
	_check(RouletteRules.payout("dozen:2", 3, 24) == 9 and RouletteRules.payout("column:1", 3, 34) == 9, "dozens / columns pay 2:1")
	var a := RouletteRules.spin(1234, t)
	var b := RouletteRules.spin(1234, t)
	_check(int(a.result) == int(b.result) and (a.frames as PackedVector4Array).size() == (b.frames as PackedVector4Array).size(),
		"the same seed spins the same (%d)" % int(a.result))
	var seen := {}
	var secs := 0.0
	var t0 := Time.get_ticks_usec()
	for sd in 400:
		var sp := RouletteRules.spin(sd * 7919 + 3, t)
		seen[int(sp.result)] = int(seen.get(int(sp.result), 0)) + 1
		secs += float(sp.seconds)
	_check(seen.size() >= 33, "400 spins hit %d of 37 pockets" % seen.size())
	_check(secs / 400.0 > 6.0 and secs / 400.0 < 25.0, "a spin lasts %.1f s on average, %.1f ms to run" % [secs / 400.0, (Time.get_ticks_usec() - t0) / 400000.0])
