# FutsalRunner - D-226 one futsal player, pure: how the body runs (inertia, grip that lets go at speed, turning), the two stamina bars, the stance, and
# every move that is a movement (push, dribble move, dash, tackle, slide, dive, stumble, getting up), all from the same few inputs a tick: the way he steers,
# the buttons he holds and the point he looks at. People, bots, the host and a guest's own forecast all go through step(), so they obey the same rules and
# the forecast agrees with the host. What touches the ball is FutsalTouch; step() only leaves it wishes: `want` (a kick let go, waiting for the ball),
# `push_now` ... A press while busy is kept for buffer_s.
# Buttons are held flags; what they mean depends on having the ball. Court frame (see FutsalRules).
# Depends on: nothing (numbers: t.feel).
class_name FutsalRunner
extends RefCounted

const SPRINT := 1
const STANCE := 2
const SHOOT := 4
const PASS := 8
const LOB := 16
const PUSH := 32
const TACKLE := 64
const FLICK := 128

# what the body is doing
const FREE := 0
const SKILL := 1      # a dribble move with the ball
const DASH := 2
const STAND := 3      # standing tackle, the leg goes in
const SLIDE := 4
const DIVE := 5
const MISSED := 6     # getting over a tackle / slide / dive (act_s long)
const STUMBLE := 7    # was tackled
const DOWN := 8       # on the turf
const FAKE := 9
const BUSY := [SLIDE, DIVE, MISSED, STUMBLE, DOWN]
const KINDS := ["", "shot", "pass", "soft", "lob", "volley", "header", "heel", "flick", "push"]

var team := 0
var slot := 0
var peer := 0             # 0 = a bot
var name := ""
var p := Vector2.ZERO
var v := Vector2.ZERO
var face := 0.0           # rad: 0 = +z, PI/2 = +x (atan2(x, z))
var sprint := false       # sprinting now
var burst := false        # ... with extra effort
var tired := false
var st := 1.0
var ex := 1.0
var st_wait := 0.0
var act := FREE
var act_t := 0.0          # s into it
var act_s := 0.0          # how long it takes
var act_dir := Vector2.ZERO
var act_hit := false      # this tackle got the ball
var cd := 0.0             # s until the feet may play the ball again
var move_cd := 0.0
var evade := 0.0          # tackles miss for this long
var fooled := 0.0         # bots: fell for a fake
var slow_t := 0.0         # after extra effort
var stance := false
var has := false          # the ball is his (set by FutsalTouch each tick)
var ball_at := Vector2.ZERO  # where the ball is (set each tick)
var ball_h := 0.0
var steer := Vector2.ZERO    # this tick's inputs
var aim := Vector3.ZERO
var look := Vector2(0, 1)
var wind := ""            # "shot" / "pass" / "lob" while the button is held
var wind_t := 0.0
var want := ""            # a kick let go: "shot" / "pass" / "soft" / "lob"
var want_left := 0.0      # s it still waits for the ball
var want_in := 0.0        # s until the boot is there
var want_power := 0.0
var want_bend := 0.0
var push_now := 0         # 1 short, 2 longer (still held)
var flick_now := false
var push_t := -1.0        # s Space has been held since a push (-1 = no)
var touch_t := 9.0        # s since his last touch
var kicks := 0            # counts every kick: the spread of a shot comes from it, the same on every PC
var kick_kind := ""       # the last one, how hard (0..1) and where to (for the picture)
var kick_power := 0.0
var touches := 0          # counts the touches of a dribble (the picture moves the foot when it changes)
var after_t := 0.0        # just shot: slower for a moment
var foot := 1             # 1 right, -1 left: the last foot on the ball
var _was := 0             # last tick's buttons
var _press := 0           # a press kept for later
var press_t := 0.0
var tap_t := 9.0          # s since Shift went down
var _swing := 0.0         # how the look turned lately (rad), for the bend


# Only what the picture needs (every frame, for six).
func copy_look(o: FutsalRunner) -> void:
	p = o.p
	v = o.v
	face = o.face
	sprint = o.sprint
	burst = o.burst
	tired = o.tired
	st = o.st
	ex = o.ex
	act = o.act
	act_t = o.act_t
	act_s = o.act_s
	act_dir = o.act_dir
	act_hit = o.act_hit
	stance = o.stance
	has = o.has
	wind = o.wind
	wind_t = o.wind_t
	kicks = o.kicks
	kick_kind = o.kick_kind
	kick_power = o.kick_power
	touches = o.touches
	foot = o.foot


func reset(at: Vector2, face_yaw: float) -> void:
	p = at
	v = Vector2.ZERO
	face = face_yaw
	act = FREE
	act_t = 0.0
	cd = 0.0
	move_cd = 0.0
	evade = 0.0
	fooled = 0.0
	wind = ""
	want = ""
	push_t = -1.0
	push_now = 0
	flick_now = false
	burst = false
	_press = 0
	after_t = 0.0
	kick_kind = ""


func dir() -> Vector2:
	return Vector2(sin(face), cos(face))


# May his feet play the ball?
func can_touch() -> bool:
	return cd <= 0.0 and (not (act in BUSY) or (act == MISSED and act_hit))


func busy() -> bool:
	return act != FREE


# Where he wants to go with the ball.
func wish() -> Vector2:
	if steer.length_squared() > 0.04:
		return steer.normalized()
	return v.normalized() if v.length_squared() > 1.0 else dir()


# One tick. move: the way he steers (court frame, up to 1 long). at: the point he looks at. look_yaw: atan2(x, z) of his look. Sets v; whoever owns the
# body moves it. held: the match has not begun (or a goal was scored): he may run but not play.
func step(t: Dictionary, dt: float, move: Vector2, buttons: int, at: Vector3, look_yaw: float, events: Array, held := false) -> void:
	var f: Dictionary = t.feel
	var pressed := buttons & ~_was
	var let_go := _was & ~buttons
	_was = buttons
	steer = move.limit_length(1.0)
	aim = at
	var new_look := Vector2(sin(look_yaw), cos(look_yaw))
	_swing = _swing * maxf(0.0, 1.0 - 7.0 * dt) + look.angle_to(new_look)  # right = +
	look = new_look
	cd = maxf(0.0, cd - dt)
	move_cd = maxf(0.0, move_cd - dt)
	evade = maxf(0.0, evade - dt)
	fooled = maxf(0.0, fooled - dt)
	slow_t = maxf(0.0, slow_t - dt)
	after_t = maxf(0.0, after_t - dt)
	press_t = maxf(0.0, press_t - dt)
	touch_t += dt
	tap_t += dt
	push_now = 0
	flick_now = false
	if press_t <= 0.0:
		_press = 0
	if act != FREE:
		act_t += dt
		if act_t >= act_s:
			_act_ends(f)
	_buttons(f, dt, pressed, let_go, buttons, events, held)
	_stamina(f, dt, pressed, buttons)
	stance = (buttons & STANCE) != 0 and act in [FREE, FAKE] and not sprint
	_run(f, dt)


# --- buttons ----------------------------------------------------------------------------------------

func _buttons(f: Dictionary, dt: float, pressed: int, let_go: int, buttons: int, events: Array, held: bool) -> void:
	if held:
		wind = ""
		want = ""
		return
	# kicks: hold winds up, letting go strikes (when the ball is there)
	if wind == "":
		for k: Array in [[SHOOT, "shot"], [PASS, "pass"], [LOB, "lob"]]:
			if (pressed & int(k[0])) != 0 and act not in [SLIDE, DIVE, DOWN]:
				wind = k[1]
				wind_t = 0.0
				if want != "" and want != wind:
					want = ""
				break
	else:
		var key: int = {"shot": SHOOT, "pass": PASS, "lob": LOB}[wind]
		wind_t += dt
		if wind == "shot" and (pressed & PASS) != 0 and act == FREE:  # Rematch's fake: the pass button in the middle of a wind-up
			wind = ""
			_fake(f, events)
		elif (let_go & key) != 0 or (buttons & key) == 0:
			_release(f, buttons)
	if want != "":
		want_in -= dt
		want_left -= dt
		if want_left <= 0.0:
			want = ""
			events.append(["air", slot, 0.0])  # swung at nothing
	# moves: the ones that cannot start yet wait a moment
	var asked := pressed & (PUSH | TACKLE | FLICK)
	if (asked & PUSH) != 0 and wind == "pass":
		asked &= ~PUSH  # Space + right click is the light tap
	if asked != 0:
		_press = asked
		press_t = float(f.buffer_s)
	if _press != 0 and _start_move(f, events):
		_press = 0
	if push_t >= 0.0:  # the push of a moment ago: still held = the long one
		push_t += dt
		if (buttons & PUSH) == 0:
			push_t = -1.0
		elif push_t >= float(f.hold_s):
			push_now = 2
			push_t = -1.0


func _release(f: Dictionary, buttons: int) -> void:
	want = wind
	wind = ""
	want_power = clampf(wind_t / float(f.shot_full_s if want != "pass" else f.pass_full_s), 0.0, 1.0)
	if want == "pass":
		want_power = clampf((wind_t - 0.1) / float(f.pass_full_s), 0.0, 1.0)  # a click is a click
		if (buttons & PUSH) != 0:
			want = "soft"
	want_in = float(f.shot_swing_s if want == "shot" else f.pass_swing_s)
	want_left = float(f.shot_wait_s if want == "shot" else f.pass_wait_s) + want_in
	var right := Vector2(-look.y, look.x)
	want_bend = clampf(steer.dot(right) * 0.9 + _swing * 1.6, -1.0, 1.0)
	if absf(want_bend) < 0.15:
		want_bend = 0.0


func _start_move(f: Dictionary, events: Array) -> bool:
	if move_cd > 0.0 or act in [STAND, SLIDE, DIVE, MISSED, STUMBLE, DOWN] or (act in [SKILL, DASH] and act_t < act_s * 0.7):
		return false
	var way := steer.normalized() if steer.length_squared() > 0.04 else Vector2.ZERO
	if has:
		if (_press & PUSH) != 0 and _was & STANCE:
			if not _pay(f, "cost_skill"):
				return false
			_begin(SKILL, float(f.skill_s), way if way != Vector2.ZERO else look)
			evade = float(f.skill_evade_s)
			move_cd = float(f.skill_cd)
			events.append(["skill", slot, 0.0])
			return true
		if (_press & PUSH) != 0:
			_pay(f, "cost_push")  # with empty legs it still works
			push_now = 1
			push_t = 0.0
			move_cd = float(f.push_cd)
			return true
		if (_press & FLICK) != 0:
			if not _pay(f, "cost_flick"):
				return false
			flick_now = true
			move_cd = float(f.push_cd)
			return true
		return (_press & TACKLE) != 0  # nothing to tackle: forget it
	if (_press & TACKLE) != 0:
		var fast := v.length() > float(f.slide_from)
		if not _pay(f, "cost_slide" if fast else "cost_tackle"):
			return false
		var to_ball := ball_at - p
		var d := v.normalized() if fast else (way if way != Vector2.ZERO else dir())
		if not fast and to_ball.length() < 2.4 and to_ball.normalized().dot(d) > 0.3:
			d = to_ball.normalized()  # the leg goes for the ball in front of it, not past it
		_begin(SLIDE if fast else STAND, float(f.slide_s if fast else f.stand_s), d)
		events.append(["slide" if fast else "tackle", slot, 0.0])
		return true
	if (_press & PUSH) != 0:
		var off := ball_at - p
		if ball_h > float(f.low_h) and off.length() < 4.5 and not (_was & STANCE):
			if not _pay(f, "cost_dash"):
				return false
			_begin(DIVE, float(f.dive_s), way if way != Vector2.ZERO else (off.normalized() if off.length() > 0.3 else dir()))
			events.append(["dive", slot, 0.0])
			return true
		if not _pay(f, "cost_dash"):
			return false
		_begin(DASH, float(f.dash_s), way if way != Vector2.ZERO else dir())
		move_cd = float(f.dash_s) + float(f.dash_cd)
		events.append(["dash", slot, 0.0])
		return true
	return (_press & FLICK) != 0


func _fake(f: Dictionary, events: Array) -> void:
	_pay(f, "cost_fake")
	_begin(FAKE, float(f.fake_s) * (1.5 if tired else 1.0), look)
	events.append(["fake", slot, 0.0])


func _begin(what: int, seconds: float, way: Vector2) -> void:
	act = what
	act_t = 0.0
	act_s = seconds
	act_dir = way
	act_hit = false


func _act_ends(f: Dictionary) -> void:
	var hit := act_hit
	match act:
		STAND:
			_begin(MISSED, float(f.stand_hit_s if hit else f.stand_miss_s), act_dir)
			act_hit = hit
		SLIDE:
			_begin(DOWN, float(f.slide_hit_s if act_hit else f.slide_miss_s), act_dir)
		DIVE:
			_begin(DOWN, float(f.dive_down_s), act_dir)
		_:
			act = FREE
			act_t = 0.0


# Tackled: he trips over it, or a slide has his legs.
func knock_over(f: Dictionary, falls: bool) -> void:
	_begin(DOWN if falls else STUMBLE, float(f.fall_s if falls else f.stumble_s), v.normalized() if v.length() > 0.5 else dir())
	wind = ""
	want = ""
	cd = maxf(cd, float(f.lost_s))


# --- stamina ----------------------------------------------------------------------------------------

func _pay(f: Dictionary, what: String) -> bool:
	var cost := float(f[what])
	if st < cost * 0.5:
		return false
	st = maxf(0.0, st - cost)
	st_wait = float(f.regen_delay)
	return true


func _stamina(f: Dictionary, dt: float, pressed: int, buttons: int) -> void:
	var holds := (buttons & SPRINT) != 0
	if (pressed & SPRINT) != 0:
		if tap_t < float(f.double_tap_s) and ex >= float(f.extra_min) and not tired:
			burst = true
		tap_t = 0.0
	if burst and (not holds or ex <= 0.0):
		burst = false
		slow_t = float(f.after_burst_s)
	sprint = holds and not tired and steer.length_squared() > 0.09 and act not in BUSY
	burst = burst and not (act in BUSY)
	if sprint:
		st = maxf(0.0, st - float(f.sprint_drain) * dt)
		st_wait = float(f.regen_delay)
	else:
		st_wait = maxf(0.0, st_wait - dt)
		if st_wait <= 0.0:
			st = minf(1.0, st + float(f.regen) * dt)
	if burst and sprint:
		ex = maxf(0.0, ex - float(f.extra_drain) * dt)
	elif not burst:
		ex = minf(1.0, ex + float(f.extra_regen) * dt)
	if st <= 0.0:
		tired = true
	elif st >= float(f.recover_at):
		tired = false


# --- running ----------------------------------------------------------------------------------------

func top_speed(f: Dictionary) -> float:
	var s := float(f.jog)
	if stance:
		s = f.stance_speed
	elif sprint:
		s = f.burst if burst else f.sprint
	if has:
		s *= float(f.ball_mult)
	if wind == "shot":
		s *= float(f.wind_mult)
	if tired:
		s *= float(f.tired_mult)
	if slow_t > 0.0 and not burst:
		s *= float(f.after_burst_mult)
	if after_t > 0.0:
		s *= float(f.after_shot_mult)
	if fooled > 0.0:
		s *= 0.35
	return s


func _run(f: Dictionary, dt: float) -> void:
	var sp := v.length()
	var share := clampf(act_t / maxf(act_s, 0.01), 0.0, 1.0)
	match act:
		SKILL:
			v = act_dir * lerpf(float(f.skill_speed), float(f.jog), share * share)
			_turn(look, float(f.turn_slow), dt)
			return
		DASH:
			v = act_dir * lerpf(float(f.dash_speed), float(f.jog), share * share)
			_turn(act_dir if not (_was & STANCE) else (ball_at - p), float(f.turn_slow), dt)
			return
		STAND:
			v = act_dir * lerpf(float(f.stand_speed), 1.5, share)
			_turn(act_dir, 22.0, dt)
			return
		SLIDE:
			v = act_dir * lerpf(float(f.slide_speed), 3.0, share)
			_turn(act_dir, 22.0, dt)
			return
		DIVE:
			v = act_dir * lerpf(float(f.dive_speed), 3.0, share)
			_turn(act_dir, 22.0, dt)
			return
		DOWN:
			v = v.move_toward(Vector2.ZERO, 11.0 * dt)
			return
		MISSED, STUMBLE:
			v = v.move_toward(steer * 1.6, 13.0 * dt)
			return
	var to := steer * top_speed(f)
	if act == FAKE:
		to *= 0.5
	var fast := smoothstep(float(f.jog), float(f.sprint), sp)
	var a := lerpf(float(f.grip_slow), float(f.grip_fast), fast)
	if to.length() > sp and to.dot(v) > 0.7 * to.length() * sp:
		a = lerpf(float(f.accel_slow), float(f.accel_fast), smoothstep(float(f.jog) * 0.7, float(f.jog) * 1.05, sp))
	v = v.move_toward(to, a * dt)
	# where the body turns: winding up or standing over the ball to where he looks, in the defence stance to the ball, else the way he runs
	if stance and not has:
		_turn(ball_at - p, float(f.turn_slow), dt)
	elif stance or wind != "" or (want != "" and has):
		_turn(look, float(f.turn_slow), dt)
	elif v.length() > 0.7:
		_turn(v, lerpf(float(f.turn_slow), float(f.turn_fast), fast), dt)
	elif has:
		_turn(look, float(f.turn_slow) * 0.4, dt)
	elif (ball_at - p).length() > 0.5:
		_turn(ball_at - p, float(f.turn_slow) * 0.35, dt)


func _turn(to: Vector2, rate: float, dt: float) -> void:
	if to.length_squared() < 0.0001:
		return
	var off := wrapf(atan2(to.x, to.y) - face, -PI, PI)
	face = wrapf(face + clampf(off * rate * dt * 1.2, -rate * dt, rate * dt) if absf(off) < 0.8 else face + signf(off) * rate * dt, -PI, PI)
