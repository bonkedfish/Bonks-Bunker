# BikeReplay - D-223: another player's bike between the host's packets: 20 a second come in, the picture needs one per frame. Numbers are kept with the host's tick and
# drawn at the time the rider is drawn (a little in the past, NetClock), at the exact moment of the frame, not of the last physics tick: with more frames than
# ticks the lean used to stand still and then jump a whole tick (coop_test: 8.1 deg against the bike's own 3.1). When a packet is missing the last movement
# goes on for a moment; what that guessed wrong is worked off softly when the next one comes. Pure numbers, preallocated. Used by: BikeRider, tests.
# Depends on: nothing.
class_name BikeReplay
extends RefCounted

const SIZE := 16
const HEADING := 1            # an angle that wraps
const HELD := [6, 7]          # gear, flags: whole numbers, never mixed
const GOES_ON := [0, 1, 2, 4] # speed, heading, pitch, lean: these keep moving when a packet is late
const WORK_OFF := 5.0         # 1/s

var out := PackedFloat32Array()  # the last sample()
var _n := 0                   # numbers per packet
var _t := PackedFloat64Array()
var _s: Array[PackedFloat32Array] = []
var _newest := -1
var _count := 0
var _err := PackedFloat32Array()
var _shown_at := -INF


func clear() -> void:
	_count = 0
	_newest = -1
	_shown_at = -INF
	_err.fill(0.0)


func is_empty() -> bool:
	return _count == 0


func newest() -> float:
	return _t[_newest] if _count > 0 else -INF


# The host's numbers as of its tick. ahead = how long (ticks) sample() may go on by itself.
func push(tick: float, state: PackedFloat32Array, ahead := 5.5) -> void:
	if _n != state.size():
		_n = state.size()
		_t.resize(SIZE)
		_s.clear()
		for i in SIZE:
			var a := PackedFloat32Array()
			a.resize(_n)
			_s.append(a)
		out.resize(_n)
		_err.resize(_n)
		clear()
	if _count > 0 and tick <= _t[_newest]:
		return
	var guessed := _count > 1 and _shown_at > _t[_newest]
	if guessed:
		_raw(_shown_at, ahead)
		for i: int in GOES_ON:
			_err[i] += out[i]
	_newest = (_newest + 1) % SIZE
	_count = mini(_count + 1, SIZE)
	_t[_newest] = tick
	for i in _n:
		_s[_newest][i] = state[i]
	if guessed:  # what is shown goes on from where it was
		_raw(_shown_at, ahead)
		for i: int in GOES_ON:
			_err[i] -= out[i]
			if i == HEADING:
				_err[i] = wrapf(_err[i], -PI, PI)


# The bike at `tick` (may be a fraction). delta = s since the last call.
func sample(tick: float, delta: float, ahead := 5.5) -> PackedFloat32Array:
	_shown_at = tick
	_raw(tick, ahead)
	var k := exp(-WORK_OFF * delta)
	for i: int in GOES_ON:
		_err[i] *= k
		out[i] += _err[i]
	return out


func _raw(tick: float, ahead: float) -> void:
	var newer := _newest
	if tick >= _t[_newest]:
		var a := _s[_newest]
		for i in _n:
			out[i] = a[i]
		if _count > 1:
			var b := (_newest - 1 + SIZE) % SIZE
			var span := _t[_newest] - _t[b]
			if span > 0.0 and span <= ahead * 2.0:
				# it goes on ever more slowly, to a stop
				var over := minf((tick - _t[_newest]) / ahead, 1.0)
				var go := ahead * (over - over * over * 0.5) / span
				for i: int in GOES_ON:
					out[i] += (angle_difference(_s[b][i], a[i]) if i == HEADING else a[i] - _s[b][i]) * go
		return
	for j in range(1, _count):
		var older := (_newest - j + SIZE) % SIZE
		if _t[older] <= tick:
			var f := (tick - _t[older]) / (_t[newer] - _t[older])
			var a := _s[older]
			var b := _s[newer]
			for i in _n:
				out[i] = lerp_angle(a[i], b[i], f) if i == HEADING else ((b[i] if f > 0.5 else a[i]) if i in HELD else lerpf(a[i], b[i], f))
			return
		newer = older
	for i in _n:
		out[i] = _s[newer][i]
