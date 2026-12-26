# SportMoves — D-206 the futsal moves that move a human's own body: a dodge (V: a quick sidestep in the direction
# you're steering, or to the right) and a slide tackle (crouch while sprinting: a long slide along your run, then a
# moment on the turf). Player._simulate asks step() for an extra velocity every tick on both the host and the owning
# client (same inputs, same result, so prediction agrees), and multiplies its speed by slow. Each new move bumps
# `count` and sets `kind` / `dir`, which FutsalMatch (host) reads to start the same move in FutsalRules.
# Only while the player is in a futsal match (FutsalMatch.plays). Tuning: data/sports/futsal.json "moves".
# Depends on: FutsalRules (tuning).
class_name SportMoves
extends RefCounted

const FLAG_SPRINT := 2
const FLAG_CROUCH := 4
const FLAG_DODGE := 512

var kind := ""            # "dodge" / "slide": the latest move
var dir := Vector3.ZERO   # its direction (world, flat)
var count := 0            # bumped on every new move
var slow := 1.0           # speed multiplier (lying on the turf after a slide)
var _t := 0.0             # seconds into the current move
var _len := 0.0
var _speed := 0.0
var _recover := 0.0
var _cd := 0.0
var _last_flags := 0


# Extra velocity (m/s, world) for this tick. wish: the steering direction (world, flat), vel: current velocity.
func step(active: bool, flags: int, wish: Vector3, vel: Vector3, yaw: float, dt: float) -> Vector3:
	var pressed := flags & ~_last_flags
	_last_flags = flags
	_cd = maxf(0.0, _cd - dt)
	if not active:
		_len = 0.0
		_recover = 0.0
		slow = 1.0
		return Vector3.ZERO
	var m: Dictionary = FutsalRules.tuning().moves
	var flat := Vector3(vel.x, 0.0, vel.z)
	if _len <= 0.0 and _recover <= 0.0 and _cd <= 0.0:
		if (pressed & FLAG_DODGE) != 0:
			var right := Vector3(cos(yaw), 0.0, -sin(yaw))
			var side := right * signf(wish.dot(right)) if absf(wish.dot(right)) > 0.2 else (wish if wish.length() > 0.2 else right)
			_start("dodge", side.normalized(), float(m.dodge_s), float(m.dodge_speed), float(m.dodge_cd))
		elif (pressed & FLAG_CROUCH) != 0 and (flags & FLAG_SPRINT) != 0 and flat.length() > float(m.slide_min_speed):
			_start("slide", flat.normalized(), float(m.slide_s), float(m.slide_speed), float(m.slide_cd))
	var extra := Vector3.ZERO
	if _len > 0.0:
		_t += dt
		var k := clampf(1.0 - _t / _len, 0.0, 1.0)
		extra = dir * _speed * (k if kind == "dodge" else 0.4 + 0.6 * k)
		if kind == "slide":
			extra -= flat.project(dir) * 0.5  # the slide carries you, your legs don't add to it
		if _t >= _len:
			_len = 0.0
			if kind == "slide":
				_recover = float(m.slide_recover_s)
	elif _recover > 0.0:
		_recover = maxf(0.0, _recover - dt)
	slow = float(m.slide_recover_mult) if _recover > 0.0 else 1.0
	return extra


func busy() -> bool:
	return _len > 0.0 or _recover > 0.0


func _start(what: String, d: Vector3, length: float, speed: float, cd: float) -> void:
	kind = what
	dir = d
	count += 1
	_t = 0.0
	_len = length
	_speed = speed
	_cd = cd
