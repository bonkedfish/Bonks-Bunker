# HeadBob — D-208 a small, realistic camera bob for the local first-person view so walking and running don't feel
# like gliding: per step the eye dips and rises (vertical), sways a little side to side (once per stride) and rolls a
# fraction of a degree; a short dip when you land. Speed is measured from the body's real movement (velocity is 0
# on most drawn frames), the bob eases in / out with speed and is off in the air, on a bike / board, swimming or
# dead. Moves only the Camera3D under Head (the viewmodel rides along and keeps its own sway). Amounts in
# data/tuning/head_bob.json; Settings "Camera bob" turns it off (user://settings.cfg [view] head_bob).
# Presentation only. Depends on: DataLoader.
class_name HeadBob
extends RefCounted

const StepSmoother := preload("res://scripts/player/step_smoother.gd")
const DATA_PATH := "res://data/tuning/head_bob.json"
const SETTINGS_PATH := "user://settings.cfg"

static var _t: Dictionary = {}
static var _enabled := -1  # -1 = not read yet

var _phase := 0.0
var _amount := 0.0        # 0..1 eased with speed
var _speed := 0.0
var _last := Vector3.INF
var _was_floor := true
var _land := 0.0          # landing dip left (m)
var _smooth := StepSmoother.new()  # D-214 the eye eases over curbs
var _rest := true         # the camera is at rest (0, 0, 0): leave it alone (the bike's chase camera moves it)


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(DATA_PATH)
	return _t


static func enabled() -> bool:
	if _enabled < 0:
		var cfg := ConfigFile.new()
		_enabled = 1 if cfg.load(SETTINGS_PATH) != OK or bool(cfg.get_value("view", "head_bob", true)) else 0
	return _enabled == 1


static func set_enabled(on: bool) -> void:
	_enabled = 1 if on else 0
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("view", "head_bob", on)
	cfg.save(SETTINGS_PATH)


# Called every tick for the local player. active = on foot and alive (no bike / board / swimming); on_bike = the
# bike's chase camera has the view (BikeRider smooths that itself).
func step(cam: Camera3D, body_pos: Vector3, on_floor: bool, active: bool, delta: float, on_bike := false) -> void:
	if delta <= 0.0:
		return
	var lag := _smooth.step(body_pos, on_floor and not on_bike, delta)
	var t := tuning()
	if _last != Vector3.INF:
		var moved := Vector2(body_pos.x - _last.x, body_pos.z - _last.z).length() / delta
		_speed = lerpf(_speed, minf(moved, 12.0), clampf(delta * 10.0, 0.0, 1.0))
	_last = body_pos
	if on_floor and not _was_floor and active and enabled():
		_land = float(t.land_dip_m)
	_was_floor = on_floor
	_land = move_toward(_land, 0.0, delta * float(t.land_recover_mps))
	var moving := active and on_floor and _speed > float(t.min_speed) and enabled()
	_amount = move_toward(_amount, 1.0 if moving else 0.0, delta * float(t.ease_per_s))
	var run := clampf(inverse_lerp(float(t.walk_speed), float(t.run_speed), _speed), 0.0, 1.0)
	if moving:  # one phase cycle = one stride (two steps); stride length grows a bit with speed
		_phase = fmod(_phase + _speed / lerpf(float(t.stride_walk_m), float(t.stride_run_m), run) * TAU * delta, TAU)
	var amp_y := lerpf(float(t.walk_y_m), float(t.run_y_m), run) * _amount
	var amp_x := lerpf(float(t.walk_x_m), float(t.run_x_m), run) * _amount
	var roll := deg_to_rad(lerpf(float(t.walk_roll_deg), float(t.run_roll_deg), run)) * _amount
	if on_bike or (_amount <= 0.0 and _land <= 0.0 and lag == 0.0):
		if not _rest:
			cam.position = Vector3.ZERO
			cam.rotation.z = 0.0
			_rest = true
		return
	_rest = false
	var y := -amp_y * (0.5 - 0.5 * cos(_phase * 2.0)) - _land + lag  # dips on every footfall
	cam.position = Vector3(sin(_phase) * amp_x, y, 0.0)
	cam.rotation.z = sin(_phase) * roll
