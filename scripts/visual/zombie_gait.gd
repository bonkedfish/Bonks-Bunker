# ZombieGait - D-140, D-214 a zombie's weight on top of its walk, presentation only (every peer, from what it sees). The
# steps are the clip's own (CharacterAnimator.stands_l / stands_r): the body leans over the leg it stands on, drops
# into a bad leg, dips on every footfall, pitches with the surge and drag of its pace, leans into turns (yaw rate x
# speed) and into running, rocks forward when it slows; the hips lag behind a turn of the feet's owner (hips_yaw) while
# the turn itself stays as fast as before; standing it sways from leg to leg. step() returns true on a footfall (sound).
# FootPlant keeps the feet where they stand under all of it. Numbers: data/tuning/zombie_body.json "gait". No nodes,
# no allocation per step. Depends on: nothing.
class_name ZombieGait
extends RefCounted

const DATA_PATH := "res://data/tuning/zombie_body.json"

static var _t: Dictionary = {}

var roll := 0.0      # rad, + = lean right
var pitch := 0.0     # rad, + = lean forward
var bob := 0.0       # m, <= 0
var hips_yaw := 0.0  # rad: the body behind the way it faces
var _yaw := INF
var _speed := 0.0
var _lean := 0.0
var _kick := 0.0
var _kick_v := 0.0
var _side := 0.0
var _surge := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _on := [true, true]
var _time := 0.0


# data/tuning/zombie_body.json (gait, posture, sound, attack, proportions, presence), loaded once.
static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(DATA_PATH)
	return _t


func reset() -> void:
	roll = 0.0
	pitch = 0.0
	bob = 0.0
	hips_yaw = 0.0
	_yaw = INF
	_speed = 0.0
	_lean = 0.0
	_kick = 0.0
	_kick_v = 0.0
	_side = 0.0
	_surge = 0.0
	_dip = 0.0
	_dip_v = 0.0


# speed m/s on the ground, yaw rad, size = height / ref height, body: its CharacterAnimator (stands_l / stands_r / pace),
# limp_side 0 left / 1 right with limp 0..1. True when a foot lands this step.
func step(delta: float, speed: float, yaw: float, size: float, g: Dictionary, body: CharacterAnimator, limp_side := 0, limp := 0.0, phase := 0.0) -> bool:
	if delta <= 0.0:
		return false
	_time += delta
	var amp := pow(size, float(g.size_amp_exp))
	var walking := clampf(speed / 1.2, 0.0, 1.0)
	var l := body.stands_l
	var r := body.stands_r
	var landed := false
	for i in 2:
		var on := (l if i == 0 else r) > 0.5
		if on and not _on[i] and speed > 0.2:
			landed = true
			_dip_v -= float(g.footfall_mps) * amp * walking * (1.0 + (limp if i == limp_side else 0.0))
		_on[i] = on
	_dip_v += (-float(g.dip_spring) * _dip - float(g.dip_damp) * _dip_v) * delta
	_dip += _dip_v * delta
	var turned := 0.0 if _yaw == INF else wrapf(yaw - _yaw, -PI, PI)
	_yaw = yaw
	var yaw_rate := turned / delta
	var most := deg_to_rad(float(g.hips_lag_deg))
	hips_yaw = clampf((hips_yaw - turned) * exp(-delta * float(g.hips_rate)), -most, most)
	var lean_to := clampf(-yaw_rate * walking * deg_to_rad(float(g.turn_lean_deg)), -deg_to_rad(float(g.max_turn_lean_deg)), deg_to_rad(float(g.max_turn_lean_deg)))
	_lean = lerpf(_lean, lean_to, clampf(delta * float(g.lean_rate), 0.0, 1.0))
	var slowing := clampf((_speed - speed) / delta, 0.0, 20.0)  # m/s^2 of slowing down
	_speed = speed
	_kick_v += slowing * deg_to_rad(float(g.stop_kick_deg)) * delta * 4.0
	_kick_v += (-float(g.stop_spring) * _kick - float(g.stop_damp) * _kick_v) * delta
	_kick = clampf(_kick + _kick_v * delta, -deg_to_rad(float(g.max_stop_deg)), deg_to_rad(float(g.max_stop_deg)))
	var over := (r - l) * deg_to_rad(float(g.sway_deg)) * amp * walking
	var bad := (l if limp_side == 0 else r) * limp * walking  # its weight comes down on the bad leg
	over += bad * deg_to_rad(float(g.limp_deg)) * (-1.0 if limp_side == 0 else 1.0)
	var idle := (1.0 - walking) * deg_to_rad(float(g.idle_sway_deg))
	over += sin(_time * 0.55 + phase * TAU) * idle
	_side = lerpf(_side, over, clampf(delta * 7.0, 0.0, 1.0))
	_surge = lerpf(_surge, (body.pace() - 1.0) * walking, clampf(delta * 6.0, 0.0, 1.0))
	roll = _side + _lean
	pitch = _surge * deg_to_rad(float(g.lurch_deg)) * amp + _kick + clampf(speed, 0.0, 4.0) * deg_to_rad(float(g.run_lean_deg)) \
		+ sin(_time * 0.37 + phase * 9.0) * idle * 0.7
	bob = minf(_dip - bad * float(g.limp_dip_m) * amp, 0.0)
	return landed
