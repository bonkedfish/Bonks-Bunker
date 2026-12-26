# TableCards - D-216 the cards on one casino table: lay() says which cards lie where (from the synced state), this makes them
# travel: out of the shoe under the dealer's hand one after another, turned over when a hidden card becomes known, swept
# to the discard when the hand is over. Looks only. Depends on: CasinoKit (card quad), CrowdPerson (the dealer), Sfx.
class_name TableCards
extends Node3D

const DEAL_S := 0.3
const TURN_S := 0.32
const MUCK_S := 0.4


class Card:
	extends RefCounted
	var mi: MeshInstance3D
	var code := 52
	var next := 52          # turning over to this one
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var angle := 0.0
	var t := 1.0            # 0..1 on its way
	var seconds := DEAL_S
	var wait := 0.0
	var turn := 1.0         # 0..1 turning over
	var gone := false       # on its way to the discard


var shoe := Vector3.ZERO      # table space
var discard := Vector3.ZERO
var gap := 0.17               # s between two cards of one batch
var dealer: CrowdPerson       # set by the table while he is there
var _rows := {}               # key -> Array[Card]
var _moving: Array[Card] = []
var _queue_s := 0.0           # s until the shoe is free again
var _fresh := true            # the first look at a table in play: cards already lie there


# The row `key` holds `cards` now: at base + i * step, long side turned by `angle` (radians).
func lay(key: String, cards: Array, base: Vector3, step: Vector3, angle: float) -> void:
	var row: Array = _rows.get(key, [])
	if cards.size() < row.size():
		_sweep(row)
		row = []
	while row.size() < cards.size():
		var c := Card.new()
		c.mi = CasinoKit.make_card(self)
		c.code = int(cards[row.size()])
		c.next = c.code
		c.a = shoe
		c.b = base + step * row.size()
		c.angle = angle
		CasinoKit.set_card(c.mi, c.code)
		if _fresh:
			c.mi.position = c.b
		else:
			c.t = 0.0
			c.wait = _queue_s
			_queue_s += gap
			c.mi.visible = false
			_moving.append(c)
		c.mi.rotation = Vector3(-PI * 0.5, angle - PI * 0.5, 0.0)
		row.append(c)
	_rows[key] = row
	for i in row.size():
		var c: Card = row[i]
		if int(cards[i]) != c.next:
			c.next = int(cards[i])
			c.turn = 0.0
			if not _moving.has(c):
				_moving.append(c)


# After a frame's lay() calls.
func tick(delta: float) -> void:
	_fresh = false
	_queue_s = maxf(_queue_s - delta, 0.0)
	for i in range(_moving.size() - 1, -1, -1):
		var c := _moving[i]
		if c.wait > 0.0:
			c.wait -= delta
			continue
		if c.t < 1.0:
			if c.t == 0.0:
				c.mi.visible = true
				if not c.gone:
					Sfx.play_at("casino_card", to_global(c.a))
					_hand(c)
			c.t = minf(c.t + delta / c.seconds, 1.0)
			var k := smoothstep(0.0, 1.0, c.t)
			c.mi.position = c.a.lerp(c.b, k) + Vector3(0, sin(k * PI) * (0.006 if c.gone else 0.02), 0)
			if not c.gone:
				c.mi.rotation.y = c.angle - PI * 0.5 + (1.0 - k) * 1.4  # it comes out of the shoe crosswise
		elif c.turn < 1.0:
			c.turn = minf(c.turn + delta / TURN_S, 1.0)
			if c.turn >= 0.5 and c.code != c.next:
				c.code = c.next
				CasinoKit.set_card(c.mi, c.code)
				Sfx.play_at("casino_card", to_global(c.b))
			var lift := sin(c.turn * PI)
			var side := c.turn * PI if c.turn < 0.5 else (c.turn - 1.0) * PI
			c.mi.basis = Basis(Vector3.UP, c.angle - PI * 0.5) * Basis(Vector3.BACK, side) * Basis(Vector3.RIGHT, -PI * 0.5)
			c.mi.position = c.b + Vector3(0, lift * CasinoKit.CARD_W * 0.6, 0)
		else:
			if c.gone:
				c.mi.queue_free()
			_moving.remove_at(i)


func _hand(c: Card) -> void:
	if dealer and is_instance_valid(dealer) and dealer.ready_now:
		dealer.from = to_global(c.a)
		dealer.point = to_global(c.b)
		dealer.react("deal")
		dealer.watch(dealer.point, 0.8)


func _sweep(row: Array) -> void:
	if row.is_empty():
		return
	if dealer and is_instance_valid(dealer) and dealer.ready_now:
		dealer.point = to_global((row[0] as Card).b)
		dealer.from = to_global(discard)
		dealer.react("sweep")
	for i in row.size():
		var c: Card = row[i]
		c.a = c.mi.position
		c.b = discard + Vector3(0, 0.001 * i, 0)
		c.t = 0.0
		c.turn = 1.0
		c.wait = 0.25 + i * 0.03
		c.seconds = MUCK_S
		c.gone = true
		if not _moving.has(c):
			_moving.append(c)


func busy() -> bool:
	return not _moving.is_empty()
