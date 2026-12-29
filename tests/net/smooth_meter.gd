# SmoothMeter - how evenly something moves on the screen: per physics tick, how far its step is from the mean of the steps round it (D-221 N).
# stutter() = share of moving ticks whose step is off by more than 40 % ; freezes = ticks that stood still in the middle of a move ; jumps = steps > 0.6 m.
# Depends on: nothing. Used by the net probes.
class_name SmoothMeter
extends RefCounted

const SPAN := 9
var _last := {}    # id -> Vector3
var _steps := {}   # id -> PackedFloat32Array
var ticks := 0
var off := 0
var freezes := 0
var jumps := 0


func see(id: int, pos: Vector3) -> void:
	if _last.has(id):
		var d := Vector2(pos.x - _last[id].x, pos.z - _last[id].z).length()
		var s: PackedFloat32Array = _steps.get(id, PackedFloat32Array())
		s.append(d)
		if s.size() > SPAN:
			s.remove_at(0)
		_steps[id] = s
		if s.size() == SPAN:
			var sum := 0.0
			for v in s:
				sum += v
			var mean := sum / SPAN
			if mean > 0.01:  # moving at more than 0.6 m/s
				ticks += 1
				var mid := s[SPAN / 2]
				off += 1 if absf(mid - mean) > mean * 0.4 else 0
				freezes += 1 if mid < mean * 0.1 else 0
				jumps += 1 if mid > 0.6 and mid > mean * 3.0 else 0
	_last[id] = pos


func forget(id: int) -> void:
	_last.erase(id)
	_steps.erase(id)


func text() -> String:
	var n := maxf(ticks, 1.0)
	return "%d moving ticks: uneven %.1f %%, standing still %.1f %%, jumps %d" % [ticks, off * 100.0 / n, freezes * 100.0 / n, jumps]
