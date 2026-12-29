# ClockFilter - D-221: at which tick of another PC's clock this PC shows things. Pure numbers, no nodes.
# Every packet carries the sender's tick. The fastest packet of the last two seconds says how far the clocks are apart; how late the others are says how
# much delay keeps the picture even (delay_min .. delay_max). The view time runs with this PC's physics steps and only leans gently toward the goal, so
# neither jitter nor two steps in one frame show as stutter. (Before: the time a packet arrived was taken for the time it was sent.)
# Depends on: nothing. Used by: NetClock (the host's clock on a guest), NetState (each guest's clock on the host).
class_name ClockFilter
extends RefCounted

const WINDOW := 40

var delay := 0.1
var time := 0.0           # s on the sender's clock now shown
var heard := 0            # packets so far
var _off := PackedFloat64Array()
var _i := 0
var _base := 0.0
var _late := PackedFloat64Array()
var _interval := 0.05
var _t: Dictionary
var _hz: float


func _init(tuning: Dictionary, ticks_per_s := 60.0, interval_s := 0.05) -> void:
	_t = tuning
	_hz = ticks_per_s
	_interval = interval_s
	delay = float(_t.delay_min_s) + 0.02


# A packet stamped `tick` arrived at `now` (s, this PC's clock).
func hear(tick: float, now: float) -> void:
	var o := tick / _hz - now
	if _off.size() < WINDOW:
		_off.append(o)
	else:
		_off[_i] = o
		_i = (_i + 1) % WINDOW
	_base = o
	for v in _off:
		_base = maxf(_base, v)
	_late.resize(_off.size())
	for k in _off.size():
		_late[k] = _base - _off[k]
	_late.sort()
	var want := clampf(_late[int((_late.size() - 1) * 0.95)] + _interval * 1.1, float(_t.delay_min_s), float(_t.delay_max_s))
	delay = lerpf(delay, want, 0.1 if want > delay else 0.01)
	if heard == 0:
		time = now + _base - delay
	heard += 1


# Once per physics step.
func step(delta: float, now: float) -> void:
	if heard == 0:
		return
	var off := now + _base - delay - time
	if absf(off) > float(_t.snap_s):
		time += off
	else:
		time += delta * (1.0 + clampf(off * 2.0, -float(_t.slew), float(_t.slew)))


func tick() -> float:
	return time * _hz
