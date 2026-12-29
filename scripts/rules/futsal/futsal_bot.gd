# FutsalBot - D-226 a futsal bot's head, pure: it looks at the match think_hz times a second and presses the same buttons a person has (steer, sprint, hold
# and let go a shot, push, dribble move, stance, tackle), so it runs, tires, touches and misses by the same rules. think() does all of them.
# A side of three: the one nearest the ball plays it or presses, the last man stays between ball and goal, the third gives width; who is what changes as they
# move, the last man goes forward when a mate drops back. On the ball: shoot when the line is free, else the best pass (into the space a mate runs to; off the
# boards when nobody is free; to a person who called for it first), else carry it away from the nearest man with a move when he comes too close.
# How good it is: data/sports/futsal.json bots.levels. Depends on: FutsalState, FutsalRunner, FutsalAim, FutsalRules.
class_name FutsalBot
extends RefCounted

const R := preload("res://scripts/rules/futsal/futsal_runner.gd")

var move := Vector2.ZERO
var buttons := 0
var aim := Vector3.ZERO
var look_yaw := 0.0
var job := ""              # "ball" / "back" / "wing"
var call_t := 0.0          # a person called for the ball (counts down)
var _think := 0.0
var _goal := Vector2.ZERO  # where it runs
var _pace := 1.0
var _sprint := false
var _extra := false        # wants the double tap
var _tap := 0
var _react := 0.0          # s until it may decide again
var _hold := 0             # the kick button it holds ...
var _hold_s := 0.0         # ... for this much longer
var _once := 0             # a button to press this tick
var _stance := 0.0
var _had := false
var _dodge := 0.0          # steers this way for a moment
var _dodge_way := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


static func think(s: FutsalState, t: Dictionary, dt: float) -> void:
	for r in s.run:
		var b := s.brains[r.slot]
		b.call_t = maxf(0.0, b.call_t - dt)
	_jobs(s, t)
	var lv: Dictionary = t.bots.levels[clampi(s.level, 0, (t.bots.levels as Array).size() - 1)]
	for r in s.run:
		if r.peer == 0:
			s.brains[r.slot]._tick(s, t, r, lv, dt)


# Who goes to the ball, who stays back, who gives width. The one who has a job keeps it until somebody is clearly better placed.
static func _jobs(s: FutsalState, t: Dictionary) -> void:
	var b := s.ball.flat() + s.ball.flat_v() * 0.35
	for team in 2:
		var a := FutsalRules.attack(team)
		var on := -1
		var best := INF
		for r in s.run:
			if r.team != team:
				continue
			var d := r.p.distance_to(b) + (2.5 if r.act in R.BUSY else 0.0) - (1.2 if s.brains[r.slot].job == "ball" else 0.0)
			if r.slot == s.owner:
				d = -10.0
			if d < best:
				best = d
				on = r.slot
		var back := -1
		var low := INF
		for r in s.run:
			if r.team != team or r.slot == on:
				continue
			var deep := r.p.y * a - (2.5 if s.brains[r.slot].job == "back" else 0.0)
			if deep < low:
				low = deep
				back = r.slot
		for r in s.run:
			if r.team == team:
				s.brains[r.slot].job = "ball" if r.slot == on else ("back" if r.slot == back else "wing")


func _tick(s: FutsalState, t: Dictionary, r: FutsalRunner, lv: Dictionary, dt: float) -> void:
	_think -= dt
	_react -= dt
	_stance -= dt
	_dodge -= dt
	if r.has and not _had:
		_react = maxf(_react, float(lv.react) * _rng.randf_range(0.5, 1.2))
	_had = r.has
	if _think <= 0.0:
		_think = _rng.randf_range(0.8, 1.2) / float(t.bots.think_hz)
		if s.phase == "play":
			if r.has:
				_with_ball(s, t, r, lv)
			else:
				_without(s, t, r, lv)
		else:
			_goal = FutsalRules.spot(s, t, r.slot, 1 - s.scorer_team) if s.phase == "goal" and s.timer < 3.0 else r.p
			_pace = 0.6
			_sprint = false
			_hold = 0
	# steering, every tick
	var to := _goal - r.p
	var dist := to.length()
	move = to / maxf(dist, 0.01) * clampf(dist / 0.9, 0.0, 1.0) * _pace if dist > 0.25 else Vector2.ZERO
	if _dodge > 0.0:
		move = _dodge_way
	elif not r.has:
		for o in s.run:  # round the others, not through them
			var off := r.p - o.p
			if o.slot != r.slot and off.length() < 1.3 and o.slot != s.owner:
				move += off.normalized() * (1.3 - off.length()) * 0.7
		move = move.limit_length(1.0)
	buttons = _once
	_once = 0
	if _hold != 0:
		_hold_s -= dt
		if _hold_s > 0.0:
			buttons |= _hold
		else:
			_hold = 0
	if _stance > 0.0:
		buttons |= R.STANCE
	elif _sprint and dist > 1.0:
		_tap += 1
		if not (_extra and _tap in [3, 4, 5]):  # up and down again: the double tap
			buttons |= R.SPRINT
	else:
		_tap = 0
	if not r.has or _hold == 0:
		var see := s.ball.flat() - r.p if not r.has else (move if move.length() > 0.1 else Vector2(0, FutsalRules.attack(r.team)))
		if see.length() > 0.2:
			look_yaw = atan2(see.x, see.y)


# --- with the ball ---------------------------------------------------------------------------------------------

func _with_ball(s: FutsalState, t: Dictionary, r: FutsalRunner, lv: Dictionary) -> void:
	var a := FutsalRules.attack(r.team)
	var goal := FutsalRules.goal_centre(t, r.team)
	var to_goal := goal - r.p
	var near := _nearest_opp(s, r)
	var press := near.p.distance_to(r.p) if near else INF
	_stance = 0.0
	# where it carries the ball: at goal, round the man in the way, off the boards
	var way := to_goal.normalized()
	if near and press < 5.0:
		var off := near.p - r.p
		var ahead := off.normalized().dot(way)
		if ahead > 0.2:
			var side := way.orthogonal()
			if side.dot(off) > 0.0:
				side = -side
			way = (way + side * (1.6 - press * 0.22) * ahead).normalized()
		else:
			way = (way - off.normalized() * 0.35).normalized()
	_goal = FutsalRules.clamp_court(t, r.p + way * 3.5, 1.2)
	_pace = 1.0
	_sprint = (press > 3.2 or (near and (near.p - r.p).dot(way) < 0.0)) and r.st > 0.3 and to_goal.length() > 6.0
	_extra = _sprint and press < 5.0 and _rng.randf() < float(lv.extra)
	if _hold != 0 or _react > 0.0:
		return
	# a shot
	var far := to_goal.length()
	if far < float(lv.shoot_m):
		var gw := float(t.court.goal_w) * 0.5 - 0.3
		var best_x := INF
		var best_gap := float(t.bots.shoot_clear_m) * (0.6 if far < 6.0 else 1.0)
		for x: float in [-gw, 0.0, gw, -gw * 0.5, gw * 0.5]:
			var gap := lane(s, r.team, s.ball.flat(), Vector2(x, goal.y), 1.5)
			if gap > best_gap:
				best_gap = gap
				best_x = x
		if best_x < INF:
			var err := _rng.randfn(0.0, deg_to_rad(float(lv.aim_deg)))
			var line := (Vector2(best_x, goal.y) - r.p).rotated(err)
			_strike(r, R.SHOOT, _rng.randf_range(0.18, 0.55) if far > 5.0 else 0.1, Vector3(r.p.x + line.x, _rng.randf_range(0.2, 1.3), r.p.y + line.y))
			return
	# a pass
	var need := press < float(t.bots.pressure_m) or (_rng.randf() < 0.03 * float(lv.see))
	var opt := best_pass(s, t, r, float(lv.see), _rng.randf() < float(lv.wall))
	if not opt.is_empty() and (need or float(opt.score) > 7.0):
		var at: Vector2 = opt.at
		var err2 := _rng.randfn(0.0, deg_to_rad(float(lv.aim_deg) * 0.5))
		var line2 := (at - s.ball.flat()).rotated(err2)
		var power: float = opt.power
		if opt.get("lob", false):
			_strike(r, R.LOB, clampf(inverse_lerp(4.0, 15.0, float(opt.path)), 0.05, 1.0) * float(t.feel.shot_full_s), _on(s, line2))
		else:
			_strike(r, R.PASS, 0.1 + power * float(t.feel.pass_full_s), _on(s, line2))
		return
	if press < 1.7:
		if _rng.randf() < float(lv.skill):  # past him with a dribble move
			var side2 := (r.p - near.p).normalized().rotated((1.0 if _rng.randf() < 0.5 else -1.0) * 1.1)
			_dodge = 0.3
			_dodge_way = side2
			_stance = 0.05
			_once = R.PUSH
			_react = float(lv.react)
		elif _rng.randf() < 0.015:
			_once = R.FLICK
			_react = 0.4
	elif press > 6.0 and far > 14.0 and r.st > 0.5 and _rng.randf() < 0.05:
		_once = R.PUSH
		_react = 0.3


func _on(s: FutsalState, line: Vector2) -> Vector3:
	return Vector3(s.ball.p.x + line.x, 0.2, s.ball.p.z + line.y)


func _strike(r: FutsalRunner, key: int, secs: float, at: Vector3) -> void:
	_hold = key
	_hold_s = maxf(secs, 0.03)
	aim = at
	look_yaw = atan2(at.x - r.p.x, at.z - r.p.y)
	_sprint = false


# --- without it --------------------------------------------------------------------------------------------------

func _without(s: FutsalState, t: Dictionary, r: FutsalRunner, lv: Dictionary) -> void:
	var a := FutsalRules.attack(r.team)
	var own := Vector2(0.0, -a * float(t.court.length) * 0.5)
	var goal := -own
	var b := s.ball.flat()
	var bv := s.ball.flat_v()
	var theirs := s.owner >= 0 and s.run[s.owner].team != r.team
	var ours := s.owner >= 0 and s.run[s.owner].team == r.team
	_hold = 0 if not ours else _hold
	_pace = 1.0
	_extra = false
	_stance = 0.0
	_sprint = false
	if job == "ball" and not ours:
		if not theirs:
			var secs := meet(t, r.p, b, bv, float(t.feel.sprint) * 0.92)
			_goal = FutsalRules.clamp_court(t, b + bv * secs * (1.0 - 0.04 * secs), 0.35)
			_sprint = r.p.distance_to(_goal) > 1.5
			_extra = r.p.distance_to(_goal) > 4.0 and _rng.randf() < float(lv.extra)
			if s.ball.p.y > float(t.feel.low_h) and b.distance_to(r.p) < 2.2 and s.ball.p.y < 2.4 and _react <= 0.0 and s.run[maxi(s.last_touch, 0)].team != r.team:
				_strike(r, R.SHOOT, 0.02, Vector3(0.0 if a * b.y > 0.0 else signf(b.x) * 6.0, 1.0, goal.y))
				_react = float(lv.react)
			return
		var man := s.run[s.owner]
		var gap := (own - man.p).normalized()
		var d := man.p.distance_to(r.p)
		_goal = man.p + man.v * 0.18 + gap * lerpf(1.6, 0.75, float(lv.press))
		_sprint = d > 2.6
		_extra = d > 6.0 and _rng.randf() < float(lv.extra)
		if man.wind == "shot" and d < 5.0:  # in the way of it
			_stance = 0.2
		elif d < 2.4 and (r.p - own).length() < (man.p - own).length():
			_stance = 0.12  # stands him up
		if _react > 0.0 or man.evade > 0.0:
			return
		var bd := b.distance_to(r.p)
		if bd < 1.7 and _rng.randf() < float(lv.tackle):
			_once = R.TACKLE
			_stance = 0.0
			_sprint = false
			_react = float(lv.react) * 2.0 + 0.3
		elif bd < 3.0 and bd > 1.7 and r.v.length() > float(t.feel.slide_from) and r.v.normalized().dot((b - r.p) / bd) > 0.9 and _rng.randf() < float(lv.slide):
			_once = R.TACKLE
			_react = 0.8
		return
	if ours:
		var man2 := s.run[s.owner]
		if job == "back":
			_goal = Vector2(clampf(-man2.p.x * 0.5, -5.0, 5.0), clampf(man2.p.y - a * 7.5, -absf(own.y) + 3.0, absf(own.y) - 3.0))
			_sprint = (r.p.y - _goal.y) * a > 6.0
		else:
			_goal = open_spot(s, t, r, man2)
			_sprint = r.p.distance_to(_goal) > 3.0 and r.st > 0.35
		return
	# they have it (or nobody) and somebody else goes: the last man in front of his goal, the third man on theirs
	if job == "back":
		var line := b - own
		var off := clampf(line.length() * 0.34, 1.6, 7.0)
		_goal = own + line.normalized() * off
		_sprint = r.p.distance_to(_goal) > 2.5
		if s.owner >= 0 and s.run[s.owner].wind == "shot" and r.p.distance_to(_goal) < 1.2:
			_stance = 0.2
	else:
		var mark: FutsalRunner = null
		var best := INF
		for o in s.run:
			if o.team != r.team and o.slot != s.owner:
				var worth := o.p.distance_to(r.p) + o.p.distance_to(own) * 0.6
				if worth < best:
					best = worth
					mark = o
		_goal = mark.p.lerp(own, 0.16).lerp(b, 0.12) if mark else b.lerp(own, 0.5)
		for m in s.run:  # one man at the ball is enough
			if m.team == r.team and s.brains[m.slot].job == "ball" and _goal.distance_to(m.p) < 3.2:
				var out := _goal - m.p
				_goal = FutsalRules.clamp_court(t, m.p + (out.normalized() if out.length() > 0.3 else Vector2(-signf(m.p.x + 0.01), 0.0)) * 3.2, 0.8)
		_sprint = r.p.distance_to(_goal) > 3.0


# --- seeing ------------------------------------------------------------------------------------------------------

# How far the nearest opponent is from the line a -> b (m, at most `cap`); those behind the ball don't count.
static func lane(s: FutsalState, team: int, a: Vector2, b: Vector2, cap: float) -> float:
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 0.0001)
	var gap := cap
	for o in s.run:
		if o.team == team:
			continue
		var k := clampf((o.p - a).dot(ab) / l2, 0.0, 1.0)
		if k > 0.02:
			gap = minf(gap, (o.p + o.v * 0.12).distance_to(a + ab * k) - k * 0.15)
	return gap


# The best man to pass to: {at (where on the turf / board to aim), path (m), power, score, lob} or {}.
static func best_pass(s: FutsalState, t: Dictionary, r: FutsalRunner, see: float, walls: bool) -> Dictionary:
	var f: Dictionary = t.feel
	var a := FutsalRules.attack(r.team)
	var b := s.ball.flat()
	var best := {}
	var top := 0.0
	for m in s.run:
		if m.team != r.team or m.slot == r.slot or m.act in R.BUSY:
			continue
		var at := m.p
		for k in 2:  # where he will be
			at = FutsalRules.clamp_court(t, m.p + m.v * see * (0.12 + b.distance_to(at) / 13.0), 0.8)
		var dist := b.distance_to(at)
		if dist < 2.5:
			continue
		var gap := lane(s, r.team, b, at, 2.5)
		var room := minf(_room(s, m.team, at), 5.0)
		var on := (at.y - b.y) * a
		var score := room + on * 0.16 + minf(gap, 2.0) * 1.2 - dist * 0.05 + (6.0 if s.brains[m.slot].call_t > 0.0 else 0.0) + (0.8 if m.peer != 0 else 0.0)
		if gap > float(t.bots.lane_m) and score > top:
			top = score
			best = {"at": at, "path": dist, "power": FutsalAim.pass_power(f, dist, 4.5), "score": score}
		if walls:
			var w := off_board(s, t, r, at)
			if not w.is_empty() and score - 1.0 > top and float(w.gap) > float(t.bots.lane_m):
				top = score - 1.0
				best = {"at": w.at, "path": w.path, "power": minf(FutsalAim.pass_power(f, float(w.path), 4.0) * 1.2, 1.0), "score": top, "wall": true}
		if gap < float(t.bots.lane_m) and dist > 7.0 and room > 2.5 and score - 3.5 > top:
			top = score - 3.5
			best = {"at": at, "path": dist, "power": 0.5, "score": top, "lob": true}
	return best


# A pass to `to` off a side board: {at: the point on the board, path, gap}, or {}. The board takes speed across the court, so it comes off flatter.
static func off_board(s: FutsalState, t: Dictionary, r: FutsalRunner, to: Vector2) -> Dictionary:
	var b := s.ball.flat()
	var hw := float(t.court.width) * 0.5 - float(t.feel.radius)
	var best := {}
	var top := 0.0
	for side: float in [-1.0, 1.0]:
		var d1 := absf(side * hw - b.x)
		var d2 := absf(side * hw - to.x) / float(t.feel.board)
		if d1 < 0.6 or d2 < 0.8:
			continue
		var hit := Vector2(side * hw, b.y + (to.y - b.y) * d1 / (d1 + d2))
		var gap := minf(lane(s, r.team, b, hit, 2.0), lane(s, r.team, hit, to, 2.0))
		if gap > top:
			top = gap
			best = {"at": hit, "path": b.distance_to(hit) + hit.distance_to(to), "gap": gap}
	return best


# Where the third man shows himself: wide or far, free, with a clear line from the man on the ball.
static func open_spot(s: FutsalState, t: Dictionary, r: FutsalRunner, man: FutsalRunner) -> Vector2:
	var a := FutsalRules.attack(r.team)
	var wx := float(t.bots.wing_x)
	var hl := float(t.court.length) * 0.5
	var best := r.p
	var top := -INF
	for x: float in [-wx, -wx * 0.45, 0.0, wx * 0.45, wx]:
		for ahead: float in [2.0, 6.0, 10.0]:
			var at := Vector2(x, clampf(man.p.y + a * ahead, -hl + 3.0, hl - 3.0))
			var score := minf(_room(s, r.team, at), 5.0) + minf(lane(s, r.team, man.p, at, 2.0), 2.0) * 1.4 - at.distance_to(r.p) * 0.22 - absf(at.distance_to(man.p) - 8.0) * 0.15
			if score > top:
				top = score
				best = at
	return best


static func _room(s: FutsalState, team: int, at: Vector2) -> float:
	var d := INF
	for o in s.run:
		if o.team != team:
			d = minf(d, o.p.distance_to(at))
	return d


static func _nearest_opp(s: FutsalState, r: FutsalRunner) -> FutsalRunner:
	var best: FutsalRunner = null
	var d := INF
	for o in s.run:
		if o.team != r.team and o.p.distance_to(r.p) < d and o.act != R.DOWN:
			d = o.p.distance_to(r.p)
			best = o
	return best


# Seconds until somebody at `p` running `speed` can be where the rolling ball is.
static func meet(t: Dictionary, p: Vector2, b: Vector2, bv: Vector2, speed: float) -> float:
	for k in 16:
		var secs := k * 0.12
		var at := FutsalRules.clamp_court(t, b + bv * secs * (1.0 - 0.04 * secs), 0.1)
		if p.distance_to(at) - 0.6 <= speed * secs:
			return secs
	return 1.9
