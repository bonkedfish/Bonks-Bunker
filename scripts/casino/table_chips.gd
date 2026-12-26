# TableChips - D-216 the chips on one casino table: named piles (a bet, a player's own stack, the pot) and chips on their way
# between places, so nothing appears out of nowhere: move() slides an amount across the felt and the pile at the end grows when
# it arrives. Looks only; the amounts come from the table's synced state. Depends on: ChipPile, Sfx.
class_name TableChips
extends Node3D


class Slide:
	extends RefCounted
	var pile: ChipPile
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var t := 0.0
	var seconds := 0.5
	var wait := 0.0
	var key := ""      # pile that takes them ("" = gone)
	var total := 0     # what that pile holds then


var _piles := {}
var _at := {}
var _slides: Array[Slide] = []
var _spare: Array[ChipPile] = []


func pile(key: String, at := Vector3.INF, neat := false) -> ChipPile:
	if not _piles.has(key):
		var p := ChipPile.new(neat, hash(str(get_path()) + key))
		add_child(p)
		_piles[key] = p
	if at != Vector3.INF:
		_at[key] = at
		(_piles[key] as ChipPile).position = at
	return _piles[key]


func put(key: String, amount: int, at: Vector3, neat := false) -> void:
	pile(key, at, neat).show_amount(amount)


# Everything off the felt whose name starts so (another game begins).
func clear(starts: Array) -> void:
	for key: String in _piles:
		for w: String in starts:
			if key.begins_with(w):
				(_piles[key] as ChipPile).show_amount(0)
	for s in _slides:
		s.key = ""


func shown(key: String) -> int:
	return maxi((_piles[key] as ChipPile).amount, 0) if _piles.has(key) else 0


# `amount` slides from a to b; pile `key` shows `total` when it is there. wait: s before it sets off.
func move(amount: int, a: Vector3, b: Vector3, seconds := 0.5, wait := 0.0, key := "", total := 0) -> void:
	if amount <= 0:
		return
	var s := Slide.new()
	s.pile = _spare.pop_back() if not _spare.is_empty() else null
	if s.pile == null:
		s.pile = ChipPile.new(false, randi())
		add_child(s.pile)
	s.pile.show_amount(amount)
	s.pile.visible = false
	s.a = a
	s.b = b
	s.seconds = seconds
	s.wait = wait
	s.key = key
	s.total = total
	_slides.append(s)


func busy() -> bool:
	return not _slides.is_empty()


func tick(delta: float) -> void:
	for i in range(_slides.size() - 1, -1, -1):
		var s := _slides[i]
		if s.wait > 0.0:
			s.wait -= delta
			continue
		if s.t == 0.0:
			s.pile.visible = true
			Sfx.play_at("casino_chips", to_global(s.a))
		s.t = minf(s.t + delta / s.seconds, 1.0)
		var k := smoothstep(0.0, 1.0, s.t)
		s.pile.position = s.a.lerp(s.b, k) + Vector3(0, sin(k * PI) * 0.012, 0)
		if s.t >= 1.0:
			s.pile.visible = false
			_spare.append(s.pile)
			if s.key != "":
				pile(s.key, s.b).show_amount(s.total)
			_slides.remove_at(i)
