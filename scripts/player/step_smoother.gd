# StepSmoother - D-214: roads, curbs and sidewalks are solid, so a body goes up or down a few cm within a frame or two
# when it crosses one (20 cm in one tick at riding speed). The eye doesn't jump with it: step() returns how far below
# (< 0) or above the body's height the camera still is, easing to 0. Slopes up to EASY pass through at once.
# Presentation only, local player. Pure numbers, no nodes. Used by: HeadBob (on foot, longboard), BikeRider (camera).
extends RefCounted

const EASY := 0.1      # metres of height per metre travelled that need no smoothing
const RATE := 11.0     # 1/s
const MOST := 0.3      # m

var _last := Vector3.INF
var _lag := 0.0


func step(at: Vector3, on_floor: bool, delta: float) -> float:
	if _last != Vector3.INF and on_floor:
		var dy := at.y - _last.y
		var easy := Vector2(at.x - _last.x, at.z - _last.z).length() * EASY
		if absf(dy) < 1.0:  # not a teleport
			_lag -= dy - clampf(dy, -easy, easy)
	_last = at
	_lag = clampf(_lag * exp(-RATE * delta), -MOST, MOST)
	if absf(_lag) < 0.001:
		_lag = 0.0
	return _lag
