# HoldemRules - D-200 pure no-limit Texas Hold'em for the casino poker table (host only): seats with stacks, the
# button and blinds, hole cards, four betting rounds (fold / check / call / raise / all-in), side pots, showdown with
# Cards.best_hand, and a simple AI (hand strength + pot odds + a little bluff). State is a Dictionary the table node
# syncs (hole cards of others hidden by the node, not here).
# seat = {who: 0 empty / -1 AI / peer id, name, stack, bet (this street), put (this hand), in_hand, all_in, acted,
#         hole: [cards], shown: bool}
# Depends on: Cards, DataLoader (tuning).
class_name HoldemRules
extends RefCounted

const PATH := "res://data/casino/casino.json"
const STREETS := ["preflop", "flop", "turn", "river"]

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(PATH).get("holdem", {})
	return _t


static func new_table(t: Dictionary) -> Dictionary:
	var seats: Array = []
	for i in int(t.seats):
		seats.append(blank_seat())
	return {"phase": "wait", "seats": seats, "board": [], "button": 0, "to_act": -1, "cur_bet": 0, "min_raise": 0,
		"deck": PackedInt32Array(), "di": 0, "pots": [], "msg": "Waiting for players", "hand_no": 0}


static func blank_seat() -> Dictionary:
	return {"who": 0, "name": "", "stack": 0, "bet": 0, "put": 0, "in_hand": false, "all_in": false, "acted": false,
		"hole": [], "shown": false}


static func pot(s: Dictionary) -> int:
	var p := 0
	for st: Dictionary in s.seats:
		p += int(st.put)
	return p


static func ready_seats(s: Dictionary, t: Dictionary) -> Array:
	var out := []
	for i in (s.seats as Array).size():
		var st: Dictionary = s.seats[i]
		if int(st.who) != 0 and int(st.stack) >= int(t.big_blind):
			out.append(i)
	return out


static func can_start(s: Dictionary, t: Dictionary) -> bool:
	return ready_seats(s, t).size() >= 2


static func _next(s: Dictionary, from: int, pred: Callable) -> int:
	var n := (s.seats as Array).size()
	for k in range(1, n + 1):
		var i := (from + k) % n
		if pred.call(s.seats[i]):
			return i
	return -1


static func _live(st: Dictionary) -> bool:
	return bool(st.in_hand) and not bool(st.all_in)


static func start_hand(s: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var playing := ready_seats(s, t)
	for i in (s.seats as Array).size():
		var st: Dictionary = s.seats[i]
		st.bet = 0
		st.put = 0
		st.hole = []
		st.acted = false
		st.all_in = false
		st.shown = false
		st.in_hand = playing.has(i)
	s.board = []
	s.pots = []
	s.deck = Cards.shoe(1, rng)
	s.di = 0
	s.hand_no = int(s.hand_no) + 1
	s.button = _next(s, int(s.button), func(st: Dictionary) -> bool: return bool(st.in_hand))
	var heads_up := playing.size() == 2
	var sb := int(s.button) if heads_up else _next(s, int(s.button), func(st: Dictionary) -> bool: return bool(st.in_hand))
	var bb := _next(s, sb, func(st: Dictionary) -> bool: return bool(st.in_hand))
	_put(s, sb, int(t.small_blind))
	_put(s, bb, int(t.big_blind))
	s.cur_bet = int(t.big_blind)
	s.min_raise = int(t.big_blind)
	for r in 2:
		for k in (s.seats as Array).size():
			var i := (sb + k) % (s.seats as Array).size()
			if bool(s.seats[i].in_hand):
				(s.seats[i].hole as Array).append(_draw(s))
	s.phase = "preflop"
	s.to_act = _next(s, bb, _live)
	s.msg = "Blinds %d / %d" % [int(t.small_blind), int(t.big_blind)]
	if _round_done(s):
		s.to_act = -1


static func _draw(s: Dictionary) -> int:
	var d: PackedInt32Array = s.deck
	var c := d[int(s.di)]
	s.di = int(s.di) + 1
	return c


static func _put(s: Dictionary, i: int, amount: int) -> void:
	var st: Dictionary = s.seats[i]
	var a := mini(amount, int(st.stack))
	st.stack = int(st.stack) - a
	st.bet = int(st.bet) + a
	st.put = int(st.put) + a
	if int(st.stack) == 0:
		st.all_in = true


# What seat i may do now: {to_call, can_check, min_to (raise to at least), max_to (all-in)}.
static func legal(s: Dictionary, i: int) -> Dictionary:
	var st: Dictionary = s.seats[i]
	var to_call := mini(int(s.cur_bet) - int(st.bet), int(st.stack))
	var max_to := int(st.bet) + int(st.stack)
	return {"to_call": to_call, "can_check": to_call == 0, "min_to": mini(int(s.cur_bet) + int(s.min_raise), max_to),
		"max_to": max_to, "can_raise": max_to > int(s.cur_bet)}


# fold / check / call / raise (to `amount` this street) / allin by the seat to act. Returns false if not allowed.
static func act(s: Dictionary, i: int, kind: String, amount := 0) -> bool:
	if int(s.to_act) != i or not (STREETS.has(s.phase)):
		return false
	var st: Dictionary = s.seats[i]
	var lg := legal(s, i)
	match kind:
		"fold":
			st.in_hand = false
		"check":
			if not lg.can_check:
				return false
		"call":
			_put(s, i, int(lg.to_call))
		"raise", "allin":
			if not lg.can_raise:
				return false
			var to := int(lg.max_to) if kind == "allin" else clampi(amount, int(lg.min_to), int(lg.max_to))
			var raise_by := to - int(s.cur_bet)
			_put(s, i, to - int(st.bet))
			if raise_by >= int(s.min_raise):
				s.min_raise = raise_by
				for o: Dictionary in s.seats:  # a full raise reopens the betting
					o.acted = false
			s.cur_bet = maxi(int(s.cur_bet), int(st.bet))
		_:
			return false
	st.acted = true
	s.msg = "%s %s" % [str(st.name), _verb(kind, st)]
	if _alive(s).size() <= 1:
		s.to_act = -1
		return true
	s.to_act = -1 if _round_done(s) else _next(s, i, _live)
	return true


static func _verb(kind: String, st: Dictionary) -> String:
	match kind:
		"fold": return "folds"
		"check": return "checks"
		"call": return "calls" + (" (all in)" if bool(st.all_in) else "")
		"allin": return "is ALL IN (%d)" % int(st.bet)
	return "raises to %d" % int(st.bet)


static func _alive(s: Dictionary) -> Array:
	var out := []
	for i in (s.seats as Array).size():
		if bool(s.seats[i].in_hand):
			out.append(i)
	return out


static func _round_done(s: Dictionary) -> bool:
	var live := 0
	for st: Dictionary in s.seats:
		if _live(st):
			live += 1
			if not bool(st.acted) or int(st.bet) < int(s.cur_bet):
				return false
	return true if live >= 0 else false


# Betting on this street is over (or only one player is left in): the node then calls next_street / showdown.
static func street_over(s: Dictionary) -> bool:
	return STREETS.has(s.phase) and int(s.to_act) < 0


static func hand_over_by_folds(s: Dictionary) -> bool:
	return _alive(s).size() <= 1


# Deals the next street (flop 3, turn 1, river 1); after the river -> "showdown". Returns the cards dealt.
static func next_street(s: Dictionary) -> Array:
	var idx := STREETS.find(s.phase)
	for st: Dictionary in s.seats:
		st.bet = 0
		st.acted = false
	s.cur_bet = 0
	s.min_raise = int(tuning().get("big_blind", 2))
	if idx >= 3:
		s.phase = "showdown"
		return []
	s.phase = STREETS[idx + 1]
	var dealt := []
	for k in (3 if idx == 0 else 1):
		var c := _draw(s)
		(s.board as Array).append(c)
		dealt.append(c)
	var live := 0
	for st: Dictionary in s.seats:
		if _live(st):
			live += 1
	s.to_act = _next(s, int(s.button), _live) if live >= 2 else -1
	s.msg = str(s.phase).capitalize()
	return dealt


# Pays the pot(s). One player left: they take everything, cards not shown. Else side pots by contribution, best
# hand wins each, ties split (odd chip to the first winner after the button). Fills s.pots = [{amount, winners,
# hand}] and s.msg; returns {seat: chips won}.
static func showdown(s: Dictionary) -> Dictionary:
	var won := {}
	var alive := _alive(s)
	s.phase = "showdown"
	s.to_act = -1
	if alive.size() == 1:
		var p := pot(s)
		won[alive[0]] = p
		s.seats[alive[0]].stack = int(s.seats[alive[0]].stack) + p
		s.pots = [{"amount": p, "winners": alive, "hand": ""}]
		s.msg = "%s wins %d" % [str(s.seats[alive[0]].name), p]
		_clear_puts(s)
		return won
	var score := {}
	for i: int in alive:
		score[i] = Cards.best_hand((s.seats[i].hole as Array) + (s.board as Array))
		s.seats[i].shown = true
	var levels := []
	for st: Dictionary in s.seats:
		if int(st.put) > 0 and not levels.has(int(st.put)):
			levels.append(int(st.put))
	levels.sort()
	var prev := 0
	var pots := []
	for lv: int in levels:
		var amount := 0
		var eligible := []
		for i in (s.seats as Array).size():
			var st: Dictionary = s.seats[i]
			amount += clampi(int(st.put) - prev, 0, lv - prev)
			if bool(st.in_hand) and int(st.put) >= lv:
				eligible.append(i)
		prev = lv
		if amount == 0:
			continue
		if eligible.is_empty():  # everyone who put this much folded: it goes to the best hand still in
			eligible = alive
		var best := -1
		for i: int in eligible:
			best = maxi(best, int(score[i]))
		var winners := []
		var n := (s.seats as Array).size()
		for k in range(1, n + 1):
			var i := (int(s.button) + k) % n
			if eligible.has(i) and int(score[i]) == best:
				winners.append(i)
		var share := amount / winners.size()
		var odd := amount - share * winners.size()
		for w: int in winners:
			var got := share + (odd if w == winners[0] else 0)
			won[w] = int(won.get(w, 0)) + got
			s.seats[w].stack = int(s.seats[w].stack) + got
		pots.append({"amount": amount, "winners": winners, "hand": Cards.hand_name(best)})
	s.pots = pots
	var lines := []
	for p: Dictionary in pots:
		var names := []
		for w: int in p.winners:
			names.append(str(s.seats[w].name))
		lines.append("%s wins %d with %s" % [" & ".join(names), int(p.amount), str(p.hand).to_lower()])
		if lines.size() >= 2:
			break
	s.msg = "; ".join(lines)
	_clear_puts(s)
	return won


static func _clear_puts(s: Dictionary) -> void:
	for st: Dictionary in s.seats:
		st.put = 0
		st.bet = 0


# --- AI ----------------------------------------------------------------------------------------------------

# 0..1 how good seat i's cards look now (no simulation: made hand + draws, preflop chart-ish).
static func strength(hole: Array, board: Array) -> float:
	var r1 := Cards.rank(hole[0])
	var r2 := Cards.rank(hole[1])
	if board.is_empty():
		var hi := maxi(r1, r2)
		var lo := mini(r1, r2)
		var v := (hi + lo) / 26.0 * 0.55 + (0.12 if Cards.suit(hole[0]) == Cards.suit(hole[1]) else 0.0) \
			+ (0.06 if hi - lo == 1 else 0.0)
		if r1 == r2:
			v = 0.55 + r1 / 12.0 * 0.4
		return clampf(v, 0.05, 0.97)
	var all := hole + board
	var cat := Cards.category(Cards.best_hand(all))
	var base: Array = [0.15, 0.42, 0.66, 0.76, 0.83, 0.87, 0.93, 0.97, 0.99]
	var v2: float = base[cat]
	if cat == 1:  # which pair: on the board only = nothing; top pair = good
		var board_ranks := []
		for c: int in board:
			board_ranks.append(Cards.rank(c))
		var pair_rank := r1 if (r1 == r2 or board_ranks.has(r1)) else (r2 if board_ranks.has(r2) else -1)
		if pair_rank < 0:
			v2 = 0.2
		elif pair_rank >= board_ranks.max():
			v2 += 0.12
	if board.size() < 5:  # four to a flush: a draw
		var suits := {}
		for c: int in all:
			suits[Cards.suit(c)] = int(suits.get(Cards.suit(c), 0)) + 1
		if suits.values().max() == 4 and cat < 5:
			v2 = maxf(v2, 0.5)
	return clampf(v2, 0.0, 1.0)


# [kind, raise_to] for an AI seat.
static func ai_decide(s: Dictionary, i: int, t: Dictionary, rng: RandomNumberGenerator) -> Array:
	var st: Dictionary = s.seats[i]
	var ai: Dictionary = t.get("ai", {})
	var lg := legal(s, i)
	var str_v := strength(st.hole, s.board) + rng.randf_range(-0.08, 0.08)
	var p := pot(s)
	var to_call := int(lg.to_call)
	var odds := float(to_call) / float(maxi(p + to_call, 1))
	var loose := float(ai.get("loose", 0.45))
	var aggr := float(ai.get("aggression", 0.35))
	var bluff := rng.randf() < float(ai.get("bluff", 0.08))
	if bool(lg.can_raise) and (str_v > 0.78 - aggr * 0.2 or (bluff and to_call <= int(t.big_blind) * 2)):
		var size := maxi(int(lg.min_to), int(s.cur_bet) + int(p * rng.randf_range(0.45, 0.8)))
		if str_v > 0.95 and rng.randf() < 0.3:
			return ["allin", int(lg.max_to)]
		return ["raise", mini(size, int(lg.max_to))]
	if bool(lg.can_check):
		return ["check", 0]
	if str_v > odds + (1.0 - loose) * 0.35 or (to_call <= int(t.big_blind) and str_v > 0.3):
		return ["call", 0]
	return ["fold", 0]
