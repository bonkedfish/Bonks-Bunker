# BlackjackRules - D-200 pure blackjack for the casino tables (host only): a 6-deck shoe, seats that bet, the deal,
# hit / stand / double, the dealer's draw (stands on 17; soft 17 per tuning), settlement (blackjack 3:2, win 1:1,
# push) and a basic-strategy AI for the patrons. No splits or insurance. State is a Dictionary the table node syncs
# (without the shoe). Card timing belongs to the node: the rules deal one card per call.
# seat = {who: 0 empty / -1 AI / peer id, name, bet, hand: [cards], done, doubled, result, paid}.
# Depends on: Cards, DataLoader (tuning).
class_name BlackjackRules
extends RefCounted

const PATH := "res://data/casino/casino.json"

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(PATH).get("blackjack", {})
	return _t


static func new_table(t: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var seats: Array = []
	for i in int(t.seats):
		seats.append(blank_seat())
	return {"phase": "bet", "seats": seats, "dealer": [], "hole_shown": false, "turn": -1,
		"shoe": Cards.shoe(int(t.decks), rng), "shoe_i": 0, "msg": "Place your bets"}


static func blank_seat() -> Dictionary:
	return {"who": 0, "name": "", "bet": 0, "hand": [], "done": false, "doubled": false, "result": "", "paid": 0}


# Clears hands for a new round (keeps who sits where); reshuffles a used-up shoe.
static func new_round(s: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	for st: Dictionary in s.seats:
		st.bet = 0
		st.hand = []
		st.done = false
		st.doubled = false
		st.result = ""
		st.paid = 0
	s.dealer = []
	s.hole_shown = false
	s.turn = -1
	s.phase = "bet"
	s.msg = "Place your bets"
	var shoe: PackedInt32Array = s.shoe
	if s.shoe_i > int(shoe.size() * (1.0 - float(t.reshuffle_at))):
		s.shoe = Cards.shoe(int(t.decks), rng)
		s.shoe_i = 0


static func draw(s: Dictionary) -> int:
	var shoe: PackedInt32Array = s.shoe
	var c := shoe[int(s.shoe_i) % shoe.size()]
	s.shoe_i = int(s.shoe_i) + 1
	return c


static func betting_seats(s: Dictionary) -> Array:
	var out := []
	for i in (s.seats as Array).size():
		if int(s.seats[i].bet) > 0:
			out.append(i)
	return out


# The deal: two rounds, each seat with a bet then the dealer. Returns [seat index or -1 = dealer, ...] in order.
static func deal_order(s: Dictionary) -> Array:
	var order := []
	for r in 2:
		for i: int in betting_seats(s):
			order.append(i)
		order.append(-1)
	return order


static func deal_to(s: Dictionary, who: int) -> int:
	var c := draw(s)
	if who < 0:
		(s.dealer as Array).append(c)
	else:
		(s.seats[who].hand as Array).append(c)
	return c


# After the deal: naturals stand; the dealer's natural ends the round. Then the first seat to act (or -1).
static func start_play(s: Dictionary) -> int:
	for i: int in betting_seats(s):
		if Cards.bj_blackjack(s.seats[i].hand):
			s.seats[i].done = true
	if Cards.bj_blackjack(s.dealer):
		for i: int in betting_seats(s):
			s.seats[i].done = true
	s.phase = "play"
	s.turn = next_turn(s)
	return int(s.turn)


static func next_turn(s: Dictionary) -> int:
	for i: int in betting_seats(s):
		if not bool(s.seats[i].done):
			return i
	return -1


static func can_double(s: Dictionary, seat: int) -> bool:
	var st: Dictionary = s.seats[seat]
	return (st.hand as Array).size() == 2 and not bool(st.doubled)


# hit / stand / double for the seat whose turn it is (double: the node has already taken the second bet).
# Returns the card drawn or -1.
static func act(s: Dictionary, seat: int, kind: String) -> int:
	if int(s.turn) != seat or s.phase != "play":
		return -1
	var st: Dictionary = s.seats[seat]
	var c := -1
	match kind:
		"hit":
			c = deal_to(s, seat)
			if Cards.bj_total(st.hand).x >= 21:
				st.done = true
		"double":
			if not can_double(s, seat):
				return -1
			st.bet = int(st.bet) * 2
			st.doubled = true
			c = deal_to(s, seat)
			st.done = true
		_:
			st.done = true
	s.turn = next_turn(s)
	if int(s.turn) < 0:
		s.phase = "dealer"
		s.hole_shown = true
	return c


# Does the dealer draw another card? (Not when every bet is already bust or a natural.)
static func dealer_draws(s: Dictionary, t: Dictionary) -> bool:
	var live := false
	for i: int in betting_seats(s):
		var tot := Cards.bj_total(s.seats[i].hand).x
		if tot <= 21 and not Cards.bj_blackjack(s.seats[i].hand):
			live = true
	if not live or Cards.bj_blackjack(s.dealer):
		return false
	var d := Cards.bj_total(s.dealer)
	return d.x < 17 or (d.x == 17 and d.y == 1 and bool(t.dealer_hits_soft17))


# Results per seat: chips returned (stake included) in seat.paid, and a word in seat.result.
static func settle(s: Dictionary, t: Dictionary) -> void:
	var d := Cards.bj_total(s.dealer).x
	var d_bj := Cards.bj_blackjack(s.dealer)
	for i: int in betting_seats(s):
		var st: Dictionary = s.seats[i]
		var bet := int(st.bet)
		var p := Cards.bj_total(st.hand).x
		var p_bj := Cards.bj_blackjack(st.hand)
		if p > 21:
			st.result = "Bust"
			st.paid = 0
		elif p_bj and not d_bj:
			st.result = "Blackjack!"
			st.paid = bet + int(floor(bet * float(t.blackjack_pays)))
		elif d_bj and not p_bj:
			st.result = "Dealer blackjack"
			st.paid = 0
		elif d > 21 or p > d:
			st.result = "Win"
			st.paid = bet * 2
		elif p == d:
			st.result = "Push"
			st.paid = bet
		else:
			st.result = "Lose"
			st.paid = 0
	s.phase = "done"


# Basic strategy without splits: "hit" / "stand" / "double".
static func ai_action(hand: Array, dealer_up: int) -> String:
	var tot := Cards.bj_total(hand)
	var up := dealer_up % 13
	var u := 11 if up == 12 else (10 if up >= 8 else up + 2)
	var two := hand.size() == 2
	if tot.y == 1:  # soft
		if tot.x >= 19:
			return "stand"
		if tot.x == 18:
			return "double" if two and u >= 3 and u <= 6 else ("stand" if u <= 8 else "hit")
		return "double" if two and u >= 5 and u <= 6 else "hit"
	if tot.x >= 17:
		return "stand"
	if tot.x >= 13:
		return "stand" if u <= 6 else "hit"
	if tot.x == 12:
		return "stand" if u >= 4 and u <= 6 else "hit"
	if tot.x == 11:
		return "double" if two else "hit"
	if tot.x == 10:
		return "double" if two and u <= 9 else "hit"
	if tot.x == 9:
		return "double" if two and u >= 3 and u <= 6 else "hit"
	return "hit"
