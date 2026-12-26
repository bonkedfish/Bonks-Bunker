# HandMotion - D-213: the small life of the weapon in first person, as an offset (pos, m, camera axes) and a turn (rot,
# deg: pitch up, yaw left, roll) that Viewmodel lays on the hip / aimed pose. Layers: breathing + faint tremor (harder
# after a sprint), a spring lagging the mouse, inertia when the body starts / stops / strafes, steps (a figure eight
# with a quick heel strike, D-205's speed measured from how far the body moved), the arm pump of a sprint, the dip of a
# jump / landing / crouch, and jolts (a melee hit, the stock settling when the sights come up). Presentation only, the
# same at any frame rate, nothing allocated per frame. Settings "Camera bob" off shrinks what follows the feet.
# Numbers: data/weapons/gun_feel.json fp_motion (fp_motion.classes: per weight class), fp_sway, fp_bob, fp_sprint.
# Depends on: DampedSpring, HeadBob (the setting).
class_name HandMotion
extends RefCounted

const WINDOW_TICKS := 4  # the body only moves on physics ticks: speed = distance over a few whole ticks

var pos := Vector3.ZERO
var rot := Vector3.ZERO
var speed := 0.0         # m/s over the ground (0 in the air)
var turn := Vector2.ZERO # rad/s the view turns: yaw, pitch
var sprint := 0.0        # 0..1 how far the gun is in its sprint pose (springs a little past)

var _t: Dictionary = {}
var _breath: Dictionary
var _swayt: Dictionary
var _lag: Dictionary
var _bob: Dictionary
var _air: Dictionary
var _run: Dictionary
var _c_sway := 1.0       # this weight class: times how much it lags / bobs / breathes, times how fast it answers
var _c_step := 1.0
var _c_breath := 1.0
var _c_freq := 1.0

var _sway := DampedSpring.new()
var _inertia := DampedSpring.new()
var _drop := DampedSpring.new()    # y m, pitch, roll
var _jolt_p := DampedSpring.new()
var _jolt_r := DampedSpring.new()
var _sprint := DampedSpring.new()
var _time := 0.0
var _breath_phase := 0.0
var _exertion := 0.0
var _phase := 0.0
var _amt := 0.0
var _last_basis := Basis.IDENTITY
var _last_pos := Vector3.INF
var _moved := Vector3.ZERO
var _tick := 0
var _vel := Vector3.ZERO
var _vel_slow := Vector3.ZERO
var _air_time := 0.0
var _fall := 0.0
var _crouched := false


func setup(tuning: Dictionary, weight_class: String) -> void:
	_t = tuning.fp_motion
	_breath = _t.breath
	_lag = _t.inertia
	_air = _t.air
	_swayt = tuning.fp_sway
	_bob = tuning.fp_bob
	_run = tuning.fp_sprint
	var c: Dictionary = _t.classes.get(weight_class, _t.classes.long)
	_c_sway = float(c.sway)
	_c_step = float(c.step)
	_c_breath = float(c.breath)
	_c_freq = float(c.freq)


# view = the camera; aim 0..1 sights up; quiet 0..1 how much a reload / swing hushes everything; want_sprint = the
# weapon may drop into its sprint pose.
func step(delta: float, view: Node3D, body: Node3D, aim: float, quiet: float, want_sprint: bool) -> void:
	pos = Vector3.ZERO
	rot = Vector3.ZERO
	if delta <= 0.0:
		return
	_time += delta
	var k := float(_t.scale) * lerpf(1.0, float(_t.quiet), quiet)
	var feet := k * (1.0 if HeadBob.enabled() else float(_t.no_bob_scale))
	_measure(body)
	_sprint.step(Vector3(1.0 if want_sprint and speed > float(_run.min_speed) else 0.0, 0, 0),
		float(_run.freq_hz) * (1.0 if want_sprint else 1.8), float(_run.damping), delta)
	sprint = _sprint.x.x
	_breathe(delta, aim, k)
	_follow_view(delta, view, aim, k)
	_lean(delta, view, aim, feet)
	_steps(delta, aim, feet)
	_drops(delta, body, aim, feet)
	pos += _jolt_p.step(Vector3.ZERO, 5.5, 0.5, delta) * k
	rot += _jolt_r.step(Vector3.ZERO, 5.5, 0.45, delta) * k


# A sudden knock: speed in m/s and deg/s; it swings out and settles (a melee hit, the stock meeting the shoulder).
func jolt(push_m: Vector3, turn_deg: Vector3) -> void:
	_jolt_p.push(push_m)
	_jolt_r.push(turn_deg)


# D-205: speed from how far the body moved (its velocity reads 0 on most drawn frames), here over whole physics ticks.
func _measure(body: Node3D) -> void:
	if body == null:
		return
	var p := body.global_position
	var tick := Engine.get_physics_frames()
	if _last_pos != Vector3.INF and p.distance_to(_last_pos) < 3.0:  # not a teleport
		_moved += p - _last_pos
	_last_pos = p
	if tick - _tick >= WINDOW_TICKS:
		_vel = _moved * (float(Engine.physics_ticks_per_second) / float(tick - _tick))
		_moved = Vector3.ZERO
		_tick = tick
	var grounded: bool = _on_floor(body) and not ("riding" in body and body.riding)
	speed = Vector2(_vel.x, _vel.z).length() if grounded else 0.0


func _on_floor(body: Node3D) -> bool:
	return body.is_on_floor() if body.has_method("is_on_floor") else absf(_vel.y) < 2.5


# Slow and never quite regular; deeper and faster for some seconds after a sprint; nearly still with the sights up.
func _breathe(delta: float, aim: float, k: float) -> void:
	var rate := delta / float(_breath.rise_s if sprint > 0.5 else _breath.rest_s)
	_exertion = move_toward(_exertion, 1.0 if sprint > 0.5 else 0.0, rate)
	var drift := sin(_time * 0.43) + sin(_time * 0.71 + 1.3)  # -2..2
	_breath_phase = fmod(_breath_phase + delta * TAU * float(_breath.hz) * (1.0 + _exertion * float(_breath.tired_rate) + drift * 0.08), TAU)
	var b := sin(_breath_phase) + 0.22 * sin(_breath_phase * 2.0 + 0.6)  # in quicker than out
	var amp := k * _c_breath * (1.0 + _exertion * float(_breath.tired_amp)) * (1.0 + drift * 0.12)
	var m := amp * lerpf(1.0, float(_breath.ads_m), aim)
	var d := amp * lerpf(1.0, float(_breath.ads_deg), aim)
	pos += Vector3(sin(_time * 0.37 + 0.5) * float(_breath.side_m), b * float(_breath.up_m), 0.0) * m
	rot += Vector3(sin(_breath_phase - 0.7) * float(_breath.pitch_deg), sin(_time * 0.53) * float(_breath.yaw_deg), 0.0) * d
	var tr := float(_breath.tremor_deg) * d
	rot += Vector3(sin(_time * 8.9) * sin(_time * 2.3 + 1.0), sin(_time * 7.3 + 2.0) * sin(_time * 1.9), 0.6 * sin(_time * 6.1)) * tr


# The gun trails the view's turn on a spring, swings a little past when the turn stops, and cants into it.
func _follow_view(delta: float, view: Node3D, aim: float, k: float) -> void:
	var b := view.global_basis.orthonormalized()
	var dq := (_last_basis.inverse() * b).get_euler() if _time > delta else Vector3.ZERO
	_last_basis = b
	turn = Vector2(dq.y, dq.x) / delta
	var g := float(_swayt.deg_per_rad_s) * _c_sway * lerpf(1.0, float(_swayt.ads_scale), aim)
	var cap := float(_swayt.max_deg)
	var want := Vector3(clampf(-turn.y * g, -cap, cap), clampf(-turn.x * g, -cap, cap), 0.0)
	want.z = want.y * float(_swayt.roll)
	var s := _sway.step(want, float(_swayt.freq_hz) * _c_freq, float(_swayt.damping), delta)
	s = Vector3(clampf(s.x, -cap, cap), clampf(s.y, -cap, cap), s.z) * k  # never past the old limits
	rot += s
	pos += Vector3(-s.y, s.x, 0.0) * float(_swayt.shift_m)


# Starting, stopping, changing direction: the weight stays behind for a moment, then catches up; a faint cant while
# side-stepping.
func _lean(delta: float, view: Node3D, aim: float, k: float) -> void:
	_vel_slow = _vel_slow.lerp(_vel, 1.0 - exp(-delta / float(_lag.catch_up_s)))
	var fwd := -view.global_basis.z
	var flat := Vector2(fwd.x, fwd.z).normalized()
	var d := _vel - _vel_slow
	var ahead := clampf(d.x * flat.x + d.z * flat.y, -5.0, 5.0)
	var side := clampf(d.z * flat.x - d.x * flat.y, -5.0, 5.0)
	var strafe := clampf(_vel.z * flat.x - _vel.x * flat.y, -5.0, 5.0) if speed > 0.0 else 0.0
	var s := _inertia.step(Vector3(ahead, side, strafe), float(_lag.freq_hz) * _c_freq, float(_lag.damping), delta) \
		* (k * _c_sway * lerpf(1.0, float(_lag.ads_scale), aim))
	pos += Vector3(-s.y, 0.0, s.x) * float(_lag.shift_m)
	rot += Vector3(s.x * float(_lag.pitch_deg), s.y * float(_lag.yaw_deg), -s.y * float(_lag.roll_deg) - s.z * float(_lag.strafe_roll_deg))


# One figure eight per stride (two footfalls): the drop after each heel strike is quicker than the rise; the muzzle
# nods a moment later. While sprinting the arms pump on top of it.
func _steps(delta: float, aim: float, k: float) -> void:
	_amt = lerpf(_amt, clampf(speed / float(_bob.ref_speed), 0.0, 1.6), 1.0 - exp(-8.0 * delta))
	_phase = fmod(_phase + delta * speed * float(_bob.cycles_per_m) * TAU, TAU * 2.0)
	if _amt < 0.001:
		return
	var a := _amt * k * _c_step * lerpf(1.0, float(_bob.ads_scale), aim)
	var side := sin(_phase * 0.5 - 0.4)
	var skew := float(_bob.heel)
	var dip := 0.5 - 0.5 * cos(_phase + skew * (1.0 - cos(_phase)))
	var nod := 0.5 - 0.5 * cos(_phase - 0.7 + skew * (1.0 - cos(_phase - 0.7)))
	var amp: Array = _bob.amp_m
	var deg: Array = _bob.rot_deg
	pos += Vector3(side * float(amp[0]), -dip * float(amp[1]), dip * float(_bob.back_m)) * a
	rot += Vector3(-nod * float(deg[1]), sin(_phase * 0.5 - 0.9) * float(_bob.yaw_deg), side * float(deg[0])) * a
	var p := sprint * k * _c_step * (1.0 - aim)
	if p > 0.001:
		var pump := sin(_phase * 0.5 - 0.2)
		pos += Vector3(0.0, -absf(pump) * float(_run.pump_up_m), pump * float(_run.pump_m)) * p
		rot += Vector3(pump * float(_run.pump_pitch_deg), pump * float(_run.pump_yaw_deg), -pump * float(_run.pump_roll_deg)) * p


# In the air the gun is left behind (down on the way up, up while falling), a landing drives it down by the landing
# speed, a crouch lets it float up for a moment and standing up presses it down.
func _drops(delta: float, body: Node3D, aim: float, k: float) -> void:
	var want := Vector3.ZERO
	if body != null:
		if _on_floor(body):
			if _air_time > 0.12 and _fall > float(_air.min_mps):
				var hit := minf(_fall, float(_air.max_mps))
				_drop.push(Vector3(-hit * float(_air.land_m), -hit * float(_air.land_pitch_deg), hit * float(_air.land_roll_deg)))
			_air_time = 0.0
			_fall = 0.0
		else:
			_air_time += delta
			_fall = maxf(_fall, -_vel.y)
			if _air_time > 0.05:
				var vy := clampf(_vel.y, -6.0, 6.0)
				want = Vector3(-vy * float(_air.lag_m), -vy * float(_air.lag_pitch_deg), 0.0)
		var low: bool = "crouched" in body and body.crouched
		if low != _crouched:
			_crouched = low
			var s := 1.0 if low else -1.0
			_drop.push(Vector3(s * float(_air.crouch_m), s * float(_air.crouch_pitch_deg), s * float(_air.crouch_roll_deg)))
	var d := _drop.step(want, float(_air.freq_hz) * _c_freq, float(_air.damping), delta) * k * lerpf(1.0, float(_air.ads_scale), aim)
	pos.y += d.x
	rot += Vector3(d.y, 0.0, d.z)
