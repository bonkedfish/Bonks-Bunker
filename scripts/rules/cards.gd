# Cards - D-200 pure playing-card helpers for the casino: a card is an int 0..51 (rank = c % 13, 0 = two .. 12 = ace;
# suit = c / 13: clubs, diamonds, hearts, spades). Shuffled shoes, short names, blackjack hand totals and Texas
# Hold'em hand ranking (best 5 of up to 7 cards -> one comparable int + a name). No nodes.
# Depends on: nothing.
class_name Cards
extends RefCounted

const RANKS := "23456789TJQKA"
const SUITS := "cdhs"
const HAND_NAMES := ["High card", "Pair", "Two pair", "Three of a kind", "Straight", "Flush", "Full house",
	"Four of a kind", "Straight flush"]


static func rank(c: int) -> int:
	return c % 13


static func suit(c: int) -> int:
	return c / 13


static func name_of(c: int) -> String:
	return RANKS[c % 13] + SUITS[c / 13]


# `decks` full decks, shuffled with rng (Fisher-Yates).
static func shoe(decks: int, rng: RandomNumberGenerator) -> PackedInt32Array:
	var out := PackedInt32Array()
	for d in decks:
		for c in 52:
			out.append(c)
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := out[i]
		out[i] = out[j]
		out[j] = t
	return out


# --- blackjack ---------------------------------------------------------------------------------------

# Best total (aces 11 while it doesn't bust) and whether an ace still counts 11 (soft).
static func bj_total(hand: Array) -> Vector2i:
	var total := 0
	var aces := 0
	for c: int in hand:
		var r := c % 13
		if r == 12:
			aces += 1
			total += 11
		elif r >= 8:
			total += 10
		else:
			total += r + 2
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return Vector2i(total, 1 if aces > 0 else 0)


static func bj_blackjack(hand: Array) -> bool:
	return hand.size() == 2 and bj_total(hand).x == 21


# --- Texas Hold'em -------------------------------------------------------------------------------------

# Score of the best 5-card hand in `cards` (5..7 cards): higher wins, equal ties. category = score >> 20.
static func best_hand(cards: Array) -> int:
	var n := cards.size()
	var best := -1
	for a in n:
		for b in range(a + 1, n):
			for c in range(b + 1, n):
				for d in range(c + 1, n):
					for e in range(d + 1, n):
						best = maxi(best, _five(cards[a], cards[b], cards[c], cards[d], cards[e]))
	return best


static func category(score: int) -> int:
	return score >> 20


static func hand_name(score: int) -> String:
	return HAND_NAMES[clampi(score >> 20, 0, 8)]


static func _five(a: int, b: int, c: int, d: int, e: int) -> int:
	var rs: Array[int] = [a % 13, b % 13, c % 13, d % 13, e % 13]
	var flush := a / 13 == b / 13 and b / 13 == c / 13 and c / 13 == d / 13 and d / 13 == e / 13
	var counts := {}
	for r in rs:
		counts[r] = int(counts.get(r, 0)) + 1
	# ranks ordered by (count, rank) high first: the kickers in comparison order
	var order: Array = counts.keys()
	order.sort_custom(func(x: int, y: int) -> bool:
		return counts[x] > counts[y] or (counts[x] == counts[y] and x > y))
	var straight_hi := -1
	if counts.size() == 5:
		var s := rs.duplicate()
		s.sort()
		if s[4] - s[0] == 4:
			straight_hi = s[4]
		elif s == [0, 1, 2, 3, 12]:  # wheel: A-2-3-4-5
			straight_hi = 3
	var cat := 0
	var c0: int = counts[order[0]]
	if straight_hi >= 0 and flush:
		cat = 8
	elif c0 == 4:
		cat = 7
	elif c0 == 3 and counts.size() == 2:
		cat = 6
	elif flush:
		cat = 5
	elif straight_hi >= 0:
		cat = 4
	elif c0 == 3:
		cat = 3
	elif c0 == 2 and counts.size() == 3:
		cat = 2
	elif c0 == 2:
		cat = 1
	var score := cat << 20
	if cat == 8 or cat == 4:
		return score | (straight_hi << 16)
	var shift := 16
	for r: int in order:
		score |= r << shift
		shift -= 4
	return score
