# FutsalForecast - D-226 a guest's own "now": his runner and the ball, worked out on his own PC with the host's rules, so what his foot does to the ball he
# sees in the same frame instead of a round trip later. The host stays right: every snapshot says how it stood after his input number `ack`; from there the
# inputs the host has not played yet are played again (`replay`), and what then differs from the picture is worked off softly (`fix`).
# A free ball is forecast too (it only obeys physics), so an incoming pass is where he can really hit it. What the others do with it he sees as the
# host told it (FutsalFilm); how much of which is drawn: `share` (1 = his own now).
# Depends on: FutsalState, FutsalTouch, FutsalSnap.
class_name FutsalForecast
extends RefCounted

const KEEP := 128

var s: FutsalState            # only its ball, its owner and my runner count
var slot := -1
var share := 0.0
var fix := Vector3.ZERO       # what the drawn ball is still off the forecast
var before := Vector3.ZERO    # the ball a tick ago (the picture is between the two)
var theirs := false           # the host's last word: somebody else has the ball at his feet (his touches are not forecast here, so it only looks free: D-227)
var worst := 0.0              # m: biggest correction so far (tests)
var worst_own := 0.0          # ... while he had the ball
var _seq := PackedInt32Array()
var _move := PackedVector2Array()
var _buttons := PackedInt32Array()
var _aim := PackedVector3Array()
var _look := PackedFloat32Array()
var _p := PackedVector2Array()
var _now := 0
var _mute: Array = []


func _init(size: int) -> void:
	s = FutsalState.new(size)
	for a: Variant in [_seq, _move, _buttons, _aim, _look, _p]:
		a.resize(KEEP)


func me() -> FutsalRunner:
	return s.run[slot]


# My body has just been moved by input `seq` (FutsalRunner.step ran on me()).
func record(seq: int, move: Vector2, buttons: int, aim: Vector3, look: float) -> void:
	var i := seq % KEEP
	_seq[i] = seq
	_move[i] = move
	_buttons[i] = buttons
	_aim[i] = aim
	_look[i] = look
	_p[i] = me().p
	_now = seq


# One tick of ball and feet. s.events holds what my feet did.
func tick(t: Dictionary, dt: float) -> void:
	before = s.ball.p
	_play(t, dt)
	fix *= exp(-float(t.net.fix_rate) * dt)
	if fix.length_squared() < 0.000004:
		fix = Vector3.ZERO


func _play(t: Dictionary, dt: float) -> void:
	if s.phase == "play":
		FutsalTouch.play(s, t, slot)
	if s.phase != "kickoff":
		s.ball.fly(t, dt, s.events)


func replay(snap: FutsalSnap, t: Dictionary, dt: float) -> void:
	var was := s.ball.p
	var had := s.owner == slot and snap.owner == slot
	var was_before := before
	var r := me()
	snap.give_state(s)
	s.ball.p = snap.ball_p
	s.ball.v = snap.ball_v
	s.ball.spin = snap.spin
	s.ball.slip = snap.slip
	s.owner = snap.owner
	theirs = snap.owner >= 0 and snap.owner != slot
	s.last_touch = snap.last_touch
	if not snap.own or snap.ack <= 0 or _now - snap.ack >= KEEP - 1 or _seq[snap.ack % KEEP] != snap.ack:
		before = s.ball.p
		return
	var here := r.p
	var h := snap.mine
	for k: String in ["v", "face", "st", "st_wait", "ex", "act", "act_t", "act_s", "act_dir", "act_hit", "cd", "move_cd", "evade", "slow_t", "after_t", "stance", "sprint",
			"burst", "tired", "has", "look", "wind", "wind_t", "want", "want_left", "want_in", "want_power", "want_bend", "push_t", "touch_t", "press_t", "tap_t",
			"_swing", "_was", "_press", "kicks", "foot"]:
		r.set(k, h.get(k))
	r.p = _p[snap.ack % KEEP]
	r.ball_at = s.ball.flat()
	r.ball_h = s.ball.p.y
	var keep := s.events
	var touches := r.touches
	s.events = _mute
	var held := FutsalRules.freedom(s.phase) < 2
	before = s.ball.p
	for q in range(snap.ack + 1, _now + 1):
		var i := q % KEEP
		if _seq[i] != q:
			break
		if FutsalRules.freedom(s.phase) > 0:
			r.step(t, dt, _move[i], _buttons[i], _aim[i], _look[i], _mute, held)
		r.p = _p[i]
		before = s.ball.p
		_play(t, dt)
	_mute.clear()
	s.events = keep
	r.p = here
	r.touches = touches
	# the picture goes on where it was
	var off := was + fix - s.ball.p
	if share > 0.5:  # only where it is what he sees
		worst = maxf(worst, (was - s.ball.p).length())
		if had:
			worst_own = maxf(worst_own, (was - s.ball.p).length())
	if off.length() > float(t.net.snap_m):
		off = Vector3.ZERO
	fix = off
	if was_before == was:
		before = s.ball.p


# How much of the drawn ball is my own now. others: where the picture has them - a free ball that comes to one of them is his to play: the host's word goes.
func weigh(t: Dictionary, dt: float, others: Array[FutsalRunner]) -> void:
	var to := 0.0
	if s.owner == slot or (s.owner < 0 and s.last_touch == slot):
		to = 1.0
	elif s.owner < 0 and not theirs:
		to = 1.0 - smoothstep(float(t.net.near_m), float(t.net.far_m), me().p.distance_to(s.ball.flat()))
	if s.owner != slot and to > 0.0:
		var ball := s.ball.flat()
		var mine := me().p.distance_to(ball)
		for o in others:
			var d := o.p.distance_to(ball)
			if o.slot != slot and d < 2.0 and d < mine:
				to = minf(to, smoothstep(1.0, 2.0, d))
	share = move_toward(share, to, dt / float(t.net.blend_s))
