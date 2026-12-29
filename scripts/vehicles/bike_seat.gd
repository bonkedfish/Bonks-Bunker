# BikeSeat - D-223: where a rider's body belongs on a motorcycle at every moment, as targets for RidePose: hands on the grips as the bars turn, two fingers on the
# levers, the throttle wrist, the left foot that shifts and the right one that brakes, a foot on the ground when it stops (both when it is pushed backwards), leaning
# further than the bike, tucking in at speed, eyes level and into the corner, and getting on and off (`on` 0 = standing beside it, 1 = seated).
# Everything in the bike's own frame (the character node stands there). Every PC works it out from the bike's few replicated numbers. No allocation per frame.
# Presentation only. Depends on: RidePose, BikeModel, BikeRules (tuning).
class_name BikeSeat
extends RefCounted

const HIP_OVER_SEAT := 0.085   # m: the hip joints of a seated adult over the seat
const DOWN_LEAN := 0.085       # rad: the bike leans onto the foot that holds it
const SHIFT_S := 0.26
const GROUND_OUT := 0.30       # m beside the wheels
const SIDE := Vector3(-0.56, 0.93, 0.0)  # standing beside the bike: hips against its middle

var pose := RidePose.new()
var on := 0.0                  # 0 standing on its left .. 1 seated
var down := 1.0                # 1 = left foot on the ground
var both := 0.0                # 1 = both feet, pushing backwards
var first_person := false      # the owner's own view: he sits up more, so that hands and clocks are in front of him
var lean_extra := 0.0          # rad the bike itself leans because a foot is down or the stand holds it (- = left)

var _t: Dictionary
var _cfg: Dictionary
var _p: Dictionary
var _lean_max := 1.0
var _shift := 0.0              # s left of a gear change
var _shift_dir := 1.0
var _tuck := 0.0
var _look := Vector2.ZERO
var _step := 0.0


func setup(model: BikeModel, b: Dictionary, t: Dictionary) -> void:
	_t = t
	_p = model.p
	_lean_max = deg_to_rad(float(b.lean_deg))
	_cfg = (t.rider_pose as Dictionary).get(str(b.shape.bars), t.rider_pose.wide)


func fp_down_deg() -> float:
	return float(_cfg.fp_down_deg)


func shifted(up: bool) -> void:
	_shift = SHIFT_S
	_shift_dir = 1.0 if up else -1.0


# speed m/s, lean / yaw_rate of the bike, work: + throttle, - brake (-1..1), clutch 0..1 (1 = out), look: where the player looks against the bike's nose (rad).
# steer_xf = the bars' transform, ground = the bike's frame seen from the ground (its whole tilt).
func update(delta: float, speed: float, lean: float, yaw_rate: float, accel: float, pitch: float, work: float, clutch: float, look: Vector2, steer_xf: Transform3D, ground: Transform3D) -> void:
	var v := absf(speed)
	_shift = maxf(_shift - delta, 0.0)
	down = move_toward(down, 1.0 if v < 0.7 else 0.0, delta * (4.5 if v < 0.7 else 3.2))
	both = move_toward(both, 1.0 if speed < -0.08 else 0.0, delta * 4.0)
	var d := smoothstep(0.0, 1.0, down)
	lean_extra = -DOWN_LEAN * d * (1.0 - both)
	var fast := smoothstep(18.0, 45.0, v)
	var shift := BikeRules.rider_shift(lean, accel, pitch, 0.0, rad_to_deg(_lean_max), _t)
	_tuck = lerpf(_tuck, deg_to_rad(float(_cfg.fast_deg)) * fast + clampf(accel, -9.0, 6.0) * 0.006, 1.0 - exp(-5.0 * delta))
	var side := lean / maxf(_lean_max, 0.1)
	pose.tilt = deg_to_rad(float(_cfg.tilt_deg)) + _tuck * 0.5
	pose.tuck = deg_to_rad(float(_cfg.tuck_deg)) + _tuck * 0.7
	if first_person:
		pose.tilt = minf(pose.tilt, pose.tilt * 0.35)
		pose.tuck *= 0.30
	pose.roll = shift.x - lean_extra * 0.8
	pose.elbow_out = float(_cfg.elbow_out)
	pose.knee_out = float(_cfg.knee_out) + absf(side) * 0.12
	var seat: Vector3 = _p.seat
	pose.hip = seat + Vector3(shift.z * 1.1, HIP_OVER_SEAT, shift.y * 0.6)
	# head: into the corner, level with the ground, or where the player looks
	var into := Vector2(clampf(yaw_rate * 0.45, -0.55, 0.55) * smoothstep(2.0, 6.0, v), 0.0)
	var want := into if absf(look.x) < 0.2 and absf(look.y) < 0.5 else Vector2(clampf(look.x, -1.15, 1.15), clampf(look.y, -0.6, 0.6))
	_look = _look.lerp(want, 1.0 - exp(-7.0 * delta))
	pose.look = _look
	pose.look_roll = -(lean + lean_extra) * 0.55
	_hands(work, clutch, steer_xf)
	_feet(delta, speed, d, work, ground)
	if on < 1.0:
		_getting_on(ground)


func _hands(work: float, clutch: float, steer_xf: Transform3D) -> void:
	for s in 2:
		var h := pose.hand_l if s == 0 else pose.hand_r
		var k := "l" if s == 0 else "r"
		h.at = steer_xf * (_p["grip_" + k] as Vector3)
		h.along = steer_xf.basis * (_p["bar_dir_" + k] as Vector3)
		h.up = steer_xf.basis * (_p["bar_up_" + k] as Vector3)
		h.hold = 1.0
	pose.hand_l.squeeze = clampf(1.0 - clutch, 0.0, 1.0)
	pose.hand_r.squeeze = clampf(-work * 1.4, 0.0, 1.0)
	pose.hand_l.twist = 0.0
	pose.hand_r.twist = clampf(work, 0.0, 1.0) * 0.55


func _feet(delta: float, speed: float, d: float, work: float, ground: Transform3D) -> void:
	var peg: Vector3 = _p.peg_r
	var up := ground.basis.inverse() * Vector3.UP
	var l := pose.foot_l
	var r := pose.foot_r
	var forward_board := peg.z < -0.1   # boards and highway pegs: feet up against them
	var toe_up := 0.28 if forward_board else -0.10
	l.at = Vector3(-peg.x, peg.y + 0.014, peg.z)
	r.at = Vector3(peg.x, peg.y + 0.014, peg.z)
	l.toe = Vector3(-0.10, toe_up, -1.0).normalized()
	r.toe = Vector3(0.10, toe_up, -1.0).normalized()
	l.up = Vector3(0, 1, toe_up).normalized()
	r.up = l.up
	if _shift > 0.0 and d < 0.5:  # the toe goes under the lever and lifts it, or onto it and presses
		var f := sin((1.0 - _shift / SHIFT_S) * PI)
		var tip: Vector3 = _p.shift_tip
		l.at = l.at.lerp(Vector3(tip.x, tip.y - 0.012 * _shift_dir, tip.z + 0.03), f * 0.85)
		l.toe = (l.toe + Vector3.UP * 0.22 * f * _shift_dir).normalized()
	if work < -0.02:  # the right toes press the brake
		var f := clampf(-work, 0.0, 1.0)
		var tip: Vector3 = _p.brake_tip
		r.at = r.at.lerp(Vector3(maxf(tip.x, peg.x * 0.92), tip.y + 0.004, tip.z + 0.045), 0.55 if not forward_board else 0.35)
		r.toe = (r.toe - Vector3.UP * 0.16 * f).normalized()
	if d > 0.0 or both > 0.0:
		_step = fposmod(_step + absf(speed) * delta * 5.5, TAU)
		var inv := ground.affine_inverse()
		var z := pose.hip.z - 0.16
		var wide := maxf(peg.x + 0.09, GROUND_OUT)
		_down(l, inv, up, Vector3(-wide, 0.0, z + 0.14 * sin(_step) * both), d, -0.22, 0.05 * maxf(cos(_step), 0.0) * both)
		if both > 0.0:
			_down(r, inv, up, Vector3(wide, 0.0, z - 0.14 * sin(_step) * both), both, 0.22, 0.05 * maxf(-cos(_step), 0.0) * both)


# Moves a foot from its peg to the ground point g (metres on the ground beside the bike) by d, lifting it over the way.
func _down(f: RidePose.Foot, inv: Transform3D, up: Vector3, g: Vector3, d: float, splay: float, lift: float) -> void:
	var at := inv * (g + Vector3.UP * lift)
	f.at = f.at.lerp(at, d) + up * 0.07 * sin(d * PI)
	var tiptoe := clampf(((_p.seat as Vector3).y - 0.82) * 4.5, 0.0, 0.62)  # a tall bike: only the toes get there
	f.toe = f.toe.lerp((inv.basis * Vector3(splay, -tiptoe, -1.0)).normalized(), d).normalized()
	f.up = f.up.lerp((up + inv.basis * Vector3(0, 0, -tiptoe)).normalized(), d).normalized()


# Getting on (and off, backwards): from standing at its left, the left hand takes its grip, the right leg goes over the tail, down onto the seat.
func _getting_on(ground: Transform3D) -> void:
	var inv := ground.affine_inverse()
	var up := (inv.basis * Vector3.UP).normalized()
	var seat := pose.hip
	var over := smoothstep(0.22, 0.80, on)
	var beside := inv * (Vector3(SIDE.x, SIDE.y, seat.z - 0.05))
	pose.hip = beside.lerp(seat, over) + up * 0.13 * sin(over * PI)
	pose.tilt = lerpf(0.18, pose.tilt, over)
	pose.tuck = lerpf(0.12, pose.tuck, over) + 0.30 * sin(over * PI)
	pose.roll = pose.roll * over - 0.10 * sin(over * PI)
	pose.elbow_out = lerpf(0.2, pose.elbow_out, over)
	var hl := smoothstep(0.05, 0.25, on)
	var hr := smoothstep(0.35, 0.72, on)
	_free(pose.hand_l, inv * Vector3(SIDE.x - 0.24, 0.88, seat.z - 0.08), hl)
	_free(pose.hand_r, inv * Vector3(SIDE.x + 0.22, 0.92, seat.z - 0.10), hr)
	# the left foot stands where it will hold the bike; the right one swings
	var g_l := inv * Vector3(SIDE.x + 0.06, 0.0, seat.z - 0.06)
	var stay := smoothstep(0.80, 1.0, on)
	var l := pose.foot_l
	l.at = g_l.lerp(l.at, stay) + up * 0.05 * sin(stay * PI)
	l.up = up.lerp(l.up, stay).normalized()
	l.toe = (inv.basis * Vector3(-0.15, 0, -1)).lerp(l.toe, stay).normalized()
	var r := pose.foot_r
	var a := inv * Vector3(SIDE.x + 0.24, 0.0, seat.z - 0.02)
	var top := Vector3(-0.02, maxf((_p.seat as Vector3).y + 0.36, 1.0), (_p.seat as Vector3).z + 0.42)
	var u := smoothstep(0.15, 0.85, on)
	r.at = a * (1.0 - u) * (1.0 - u) + (top * 2.0 - (a + r.at) * 0.5) * 2.0 * u * (1.0 - u) + r.at * u * u
	r.up = up.lerp(r.up, u).normalized()
	r.toe = (r.toe + Vector3(0.9, -0.2, 0.4) * sin(u * PI)).normalized()


func _free(h: RidePose.Hand, at: Vector3, take: float) -> void:
	h.at = at.lerp(h.at, take) + Vector3(0, 0.05, 0) * sin(take * PI)
	h.hold = take * take
	if take < 1.0:
		h.up = Vector3(-0.8 if h == pose.hand_l else 0.8, 0.2, 0.0).lerp(h.up, take).normalized()
		h.squeeze *= take
