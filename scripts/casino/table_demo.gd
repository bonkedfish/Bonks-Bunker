# TableDemo - D-216 a card table keeps playing while no player sits at it: the patrons' own rounds, run by each peer for itself with
# the same rules code, only to look at (no chips of anybody, nothing sent; the real game's state is never touched). `state` has
# the same shape as the table's synced state. The table stops looking here as soon as somebody sits down.
# Depends on: BlackjackRules / HoldemRules.
class_name TableDemo
extends RefCounted


class Blackjack:
	extends RefCounted
	var state := {}
	var _s: Dictionary
	var _t: Dictionary
	var _rng := RandomNumberGenerator.new()
	var _wait := 2.0
	var _deal: Array = []

	func _init(t: Dictionary, names: Array) -> void:
		_t = t
		_rng.randomize()
		_s = BlackjackRules.new_table(t, _rng)
		for i: int in t.ai_seats:
			_s.seats[i].who = -1
			_s.seats[i].name = names[i]
		_show()

	func tick(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = 0.9
		match str(_s.phase):
			"bet":
				for i: int in _t.ai_seats:
					_s.seats[i].bet = _rng.randi_range(int(_t.ai_bet[0]), int(_t.ai_bet[1]))
				_s.phase = "deal"
				_deal = BlackjackRules.deal_order(_s)
				_wait = 1.6
			"deal":
				if _deal.is_empty():
					BlackjackRules.start_play(_s)
					if int(_s.turn) < 0:
						_s.phase = "dealer"
						_s.hole_shown = true
					_wait = 1.2
				else:
					BlackjackRules.deal_to(_s, int(_deal.pop_front()))
					_wait = float(_t.deal_seconds)
			"play":
				var i := int(_s.turn)
				if i >= 0:
					BlackjackRules.act(_s, i, BlackjackRules.ai_action(_s.seats[i].hand, int(_s.dealer[0])))
					_wait = _rng.randf_range(1.0, 2.4)
			"dealer":
				if BlackjackRules.dealer_draws(_s, _t):
					BlackjackRules.deal_to(_s, -1)
				else:
					BlackjackRules.settle(_s, _t)
					_wait = float(_t.settle_seconds) + 1.0
			"done":
				BlackjackRules.new_round(_s, _t, _rng)
				_wait = _rng.randf_range(3.0, 7.0)
		_show()

	func _show() -> void:
		state = {"phase": _s.phase, "seats": _s.seats, "dealer": (_s.dealer as Array).duplicate(), "turn": _s.turn, "msg": "", "timer": 0.0}
		if not bool(_s.hole_shown) and (state.dealer as Array).size() >= 2:
			state.dealer[1] = 52


class Holdem:
	extends RefCounted
	var state := {}
	var _s: Dictionary
	var _t: Dictionary
	var _rng := RandomNumberGenerator.new()
	var _wait := 2.0

	func _init(t: Dictionary, names: Array) -> void:
		_t = t
		_rng.randomize()
		_s = HoldemRules.new_table(t)
		for i in names.size():
			_s.seats[i].who = -1
			_s.seats[i].name = names[i]
			_s.seats[i].stack = int(t.ai_stack) + _rng.randi_range(-60, 90)
		_show()

	func tick(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		var ph := str(_s.phase)
		_wait = _think()
		if ph == "wait" or ph == "showdown":
			for st: Dictionary in _s.seats:
				if int(st.stack) < int(_t.big_blind):
					st.stack = int(_t.ai_stack)
			HoldemRules.start_hand(_s, _t, _rng)
			_wait = 3.0
		elif HoldemRules.hand_over_by_folds(_s) or ph == "showdown_pending":
			HoldemRules.showdown(_s)
			_wait = float(_t.between_hands) + 1.0
		elif HoldemRules.street_over(_s):
			HoldemRules.next_street(_s)
			if str(_s.phase) == "showdown":
				HoldemRules.showdown(_s)
				_wait = float(_t.between_hands) + 3.0
			else:
				_wait = 1.6
		elif int(_s.to_act) >= 0:
			var i := int(_s.to_act)
			var d: Array = HoldemRules.ai_decide(_s, i, _t, _rng)
			if not HoldemRules.act(_s, i, str(d[0]), int(d[1])):
				HoldemRules.act(_s, i, "fold")
		_show()

	func _think() -> float:
		return _rng.randf_range(float(_t.ai_think[0]), float(_t.ai_think[1]) + 0.8)

	func _show() -> void:
		state = _s.duplicate(true)
		state.erase("deck")
		for st: Dictionary in state.seats:
			if not bool(st.shown) and not (st.hole as Array).is_empty():
				st.hole = [52, 52] if bool(st.in_hand) else []
