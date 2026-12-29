# FutsalTouch - D-226 everything a body does to the ball, pure: first touch, dribbling, pushes, flicks, kicks, volleys, headers, tackles, blocks.
# The ball is never held: between two touches it rolls by itself (FutsalBall). A touch is one kick of the foot, worked out so that the ball will lie
# `ahead` metres in front of the man at his next touch; when he turns, stops or speeds up so that it would not, he touches it again at once. That is what
# makes a cut instant and a sprint loose.
# play() runs for all six on the host; a guest's forecast runs it for himself alone (`only`), where nobody can take the ball from him (the host decides that).
# Events: ["touch" | "first" | "chest" | "push" | "flick" | "steal" | "block" | "won" | "stumble" | "fall", slot, m/s], ["kick", slot, m/s, kind].
# Depends on: FutsalState, FutsalAim (numbers: t.feel).
class_name FutsalTouch
extends RefCounted

const KICKS := {"shot": "shot", "pass": "pass", "soft": "pass", "lob": "lob"}


static func play(s: FutsalState, t: Dictionary, only := -1) -> void:
	var f: Dictionary = t.feel
	for r in s.run:
		if only >= 0 and r.slot != only:
			continue
		if r.want != "" and r.want_in <= 0.0:
			_try_kick(s, t, r)
	if only < 0:
		_tackles(s, f)
	_find_owner(s, f, only)
	if s.owner >= 0 and (only < 0 or s.owner == only):
		_carry(s, f, s.run[s.owner])
	for r in s.run:
		r.has = r.slot == s.owner
		r.ball_at = s.ball.flat()
		r.ball_h = s.ball.p.y


static func _off_foot(r: FutsalRunner, ball: Vector2) -> void:  # which foot is nearer
	var side := r.dir().cross(ball - r.p)
	if absf(side) > 0.06:
		r.foot = 1 if side > 0.0 else -1  # x right-handed: + = to his right
	r.touch_t = 0.0
	r.touches += 1


# --- kicks -------------------------------------------------------------------------------------------

static func _try_kick(s: FutsalState, t: Dictionary, r: FutsalRunner) -> void:
	var f: Dictionary = t.feel
	var b := s.ball.p
	var d := r.p.distance_to(s.ball.flat())
	var mine := s.owner == r.slot
	if (r.cd > 0.0 and not mine) or r.act in [FutsalRunner.DOWN, FutsalRunner.STUMBLE, FutsalRunner.SLIDE] or b.y > float(f.reach_h):
		return
	var kind: String = r.want
	if b.y > float(f.chest_h):
		kind = "header"
	elif b.y > float(f.low_h) and kind == "shot":
		kind = "volley"
	var reach := float(f.long_reach) if mine or r.act == FutsalRunner.DIVE else float(f.reach) + 0.12
	if kind == "header":
		reach = 0.95 if r.act != FutsalRunner.DIVE else 1.3
	if d > reach:
		return
	if s.owner >= 0 and not mine and s.run[s.owner].p.distance_to(s.ball.flat()) < d:
		return
	var to := r.aim
	var way := Vector2(to.x - b.x, to.z - b.z)
	var back := way.length() > 0.3 and absf(way.angle_to(r.dir())) > 1.9
	var mult := (float(f.burst_mult) if r.burst else 1.0) * (float(f.heel_mult) if back and kind != "lob" else 1.0) * (0.85 if r.tired else 1.0)
	var power := r.want_power
	if kind == "header" and r.want in ["pass", "soft"]:
		mult *= 0.7
	var spread := 0.0
	if kind in ["shot", "volley"]:
		spread = (float(f.spread_sprint_deg) if r.sprint else 0.0) + (0.0 if mine else float(f.spread_first_deg)) + (float(f.spread_tired_deg) if r.tired else 0.0)
	if spread > 0.0:
		var a := _dice(r, 0) * deg_to_rad(spread)
		var from := Vector2(b.x, b.z)
		var turned := from + way.rotated(a)
		to = Vector3(turned.x, maxf(to.y + _dice(r, 1) * deg_to_rad(spread) * way.length() * 0.5, 0.0), turned.y)
	var out := FutsalAim.kick(t, kind, power, b, to, r.want_bend, mult)
	s.ball.p.y = maxf(b.y, float(f.radius) + 0.004)
	s.ball.v = out[0]
	s.ball.spin = out[1]
	s.ball.slip = 0.0
	s.last_pass = s.last_touch if s.last_touch >= 0 and s.last_touch != r.slot and s.run[s.last_touch].team == r.team else -1
	_off_foot(r, s.ball.flat())
	s.owner = -1
	s.last_touch = r.slot
	r.cd = f.after_s
	r.want = ""
	r.kicks += 1
	r.kick_kind = "heel" if back and kind in ["pass", "soft", "shot"] else kind
	r.kick_power = clampf(s.ball.v.length() / float(f.shot_max), 0.0, 1.0)
	if kind in ["shot", "volley"]:
		r.after_t = f.after_shot_s
	s.events.append(["kick", r.slot, s.ball.v.length(), r.kick_kind])


# -1 .. 1, the same on every PC for the same kick.
static func _dice(r: FutsalRunner, n: int) -> float:
	return fposmod(sin((r.kicks + 1) * 12.9898 + r.slot * 78.233 + n * 37.719) * 43758.5453, 1.0) * 2.0 - 1.0


# --- who has it ----------------------------------------------------------------------------------------

static func _find_owner(s: FutsalState, f: Dictionary, only: int) -> void:
	var b := s.ball.flat()
	var h := s.ball.p.y
	var bv := s.ball.flat_v()
	var o := s.owner
	var od := INF
	if o >= 0:
		od = s.run[o].p.distance_to(b)
		if not s.run[o].can_touch() or h > float(f.low_h) + 0.25 or od > float(f.lose_m):
			s.owner = -1
			o = -1
	if h > float(f.chest_h):
		return
	var best: FutsalRunner = null
	var best_d := INF
	for r in s.run:
		if r.slot == o or (only >= 0 and r.slot != only) or not r.can_touch() or r.wind != "" or r.want != "":
			continue  # who winds up a kick lets the ball come: first time
		var d := r.p.distance_to(b)
		var reach := float(f.stance_reach) if r.stance or r.act == FutsalRunner.STAND else float(f.reach)
		if h > float(f.low_h):
			reach = 0.62
		if d > reach or d >= best_d:
			continue
		var away := (bv - r.v).dot((b - r.p) / maxf(d, 0.01))
		if (bv - r.v).length() > float(f.trap_max) or (away > 4.0 and d > 0.45):
			continue
		if o >= 0:
			var op := s.run[o]
			if only >= 0:
				continue
			if op.team == r.team:
				if od < 1.5 or d > od:
					continue
			elif d > (float(f.steal_reach) * (1.25 if r.stance else 1.0)) or od < float(f.own_gap) or d > od - 0.05 or op.evade > 0.0:
				continue
		best = r
		best_d = d
	if best != null:
		_first_touch(s, f, best, o, h, bv)


static func _first_touch(s: FutsalState, f: Dictionary, r: FutsalRunner, from: int, h: float, bv: Vector2) -> void:
	var hit := (bv - r.v).length()
	if from >= 0 and s.run[from].team != r.team:
		s.run[from].cd = float(f.lost_s)
	s.events.append(["steal" if from >= 0 and s.run[from].team != r.team else ("chest" if h > float(f.low_h) else "first"), r.slot, hit])
	s.owner = r.slot
	s.last_touch = r.slot
	if r.act == FutsalRunner.STAND:
		r.act_hit = true
	_off_foot(r, s.ball.flat())
	var way := r.wish()
	if h > float(f.low_h):
		s.ball.v = Vector3(r.v.x * 0.9 + way.x * 0.9, -0.4, r.v.y * 0.9 + way.y * 0.9)
		return
	var nv := _touch_v(s, f, r, way)
	if r.sprint and r.v.length() > 2.0:
		nv = r.v + way * float(f.run_on)
	var loose := maxf(0.0, hit - float(f.loose_from)) * float(f.loose_sprint if r.sprint else f.loose_share) * (0.35 if r.stance else 1.0)
	if loose > 0.0:
		nv += (bv.normalized() * 0.7 + way * 0.3) * loose
	s.ball.roll(nv, float(f.radius))


# --- dribbling -------------------------------------------------------------------------------------------

static func _every(f: Dictionary, r: FutsalRunner) -> float:
	if r.act == FutsalRunner.SKILL:
		return 0.17
	return float(f.every_stance if r.stance else (f.every_burst if r.burst else (f.every_sprint if r.sprint else f.every_jog)))


static func _ahead(f: Dictionary, r: FutsalRunner) -> float:
	if r.act == FutsalRunner.SKILL:
		return 0.45
	return float(f.ahead_stance if r.stance else (f.ahead_burst if r.burst else (f.ahead_sprint if r.sprint else f.ahead_jog)))


# How he will run until the next touch.
static func _soon(f: Dictionary, r: FutsalRunner, way: Vector2) -> Vector2:
	if r.act == FutsalRunner.SKILL:
		return r.v * 0.5 + r.act_dir * float(f.jog) * 0.5
	if r.steer.length_squared() < 0.04:
		return r.v * 0.2
	return r.v.lerp(way * r.top_speed(f) * minf(r.steer.length(), 1.0), 0.6)


static func _front(r: FutsalRunner, way: Vector2) -> Vector2:  # which side of him the ball is kept
	return r.look if r.stance or r.act == FutsalRunner.SKILL else (way if r.steer.length_squared() > 0.04 or r.v.length() > 1.0 else r.dir())


# The place it is kept at: ahead of him, a little toward the strong foot (the right one), so it is not hidden behind him either.
static func _keep(f: Dictionary, r: FutsalRunner, way: Vector2, ahead: float) -> Vector2:
	var front := _front(r, way)
	return front * ahead + Vector2(-front.y, front.x) * float(f.strong_side)


static func _touch_v(s: FutsalState, f: Dictionary, r: FutsalRunner, way: Vector2) -> Vector2:
	var still := r.steer.length_squared() < 0.04 and r.v.length() < 1.2
	var secs := 0.2 if still else _every(f, r)
	var to := r.p + _soon(f, r, way) * secs + _keep(f, r, way, float(f.stop_ahead) if still else _ahead(f, r))
	var nv := (to - s.ball.flat()) / secs
	var sp := nv.length()
	if sp > 0.05:  # what the turf takes on the way
		var slide := sp * float(f.touch_slip)
		nv += nv / sp * ((float(f.roll_decel) + float(f.roll_drag) * sp) * secs * 0.5 + slide * maxf(1.0 - slide / float(f.slide_decel) / secs * 0.5, 0.5))
	return nv.limit_length(maxf(r.v.length(), 3.0) + 6.0)


static func _carry(s: FutsalState, f: Dictionary, r: FutsalRunner) -> void:
	var ball := s.ball
	var b := ball.flat()
	var rad := float(f.radius)
	var d := r.p.distance_to(b)
	var way := r.wish()
	s.last_touch = r.slot
	if r.push_now > 0 and d < float(f.long_reach) + (0.9 if r.push_now == 2 else 0.0):
		if r.steer.length_squared() < 0.04:
			way = r.look
		var on := maxf(r.v.dot(way), 0.0) + float(f.push_long if r.push_now == 2 else f.push_speed) * (1.2 if r.burst else 1.0)
		ball.roll(way * on, rad)
		_off_foot(r, b)
		if r.push_now == 1:
			r.kicks += 1
			r.kick_kind = "push"
			r.kick_power = 0.25
			s.events.append(["push", r.slot, on])
		r.cd = 0.0 if r.push_now == 1 and r.push_t >= 0.0 else 0.22
		s.owner = r.slot if r.push_now == 1 else -1
		return
	if r.flick_now and d < float(f.long_reach):
		if r.steer.length_squared() < 0.04:
			way = r.look
		var go := way * (maxf(r.v.dot(way), 0.0) + float(f.flick_on))
		ball.p.y = rad + 0.01
		ball.v = Vector3(go.x, float(f.flick_up), go.y)
		ball.spin = Vector3(go.y, 0.0, -go.x) * 2.0
		_off_foot(r, b)
		r.cd = 0.45
		r.kicks += 1
		r.kick_kind = "flick"
		r.kick_power = 0.3
		s.owner = -1
		s.events.append(["flick", r.slot, ball.v.length()])
		return
	if r.push_t >= 0.0:
		return  # just pushed: it runs, the foot waits for the long one
	if d > float(f.long_reach) or ball.p.y > float(f.low_h):
		return
	var still := r.steer.length_squared() < 0.04 and r.v.length() < 1.2
	if still:
		var lie := r.p + _keep(f, r, way, float(f.stop_ahead))
		if b.distance_to(lie) < 0.16:
			if ball.v.length() > 0.1:
				ball.v = Vector3.ZERO  # under the sole
				ball.spin = Vector3.ZERO
			return
		if r.touch_t < 0.16:
			return
	else:
		var every := _every(f, r)
		var left := maxf(every - r.touch_t, 0.0)
		if left > 0.0:
			if r.touch_t < float(f.cut_min_s):
				return
			var bv := ball.flat_v()
			var then := b + bv * left - bv.normalized() * minf(ball.slip * left + (float(f.roll_decel) + float(f.roll_drag) * bv.length()) * left * left * 0.5, bv.length() * left)
			var want := r.p + _soon(f, r, way) * left + _keep(f, r, way, _ahead(f, r))
			var miss := then - want
			var under := (b - r.p).dot(way) < 0.18 and ball.flat_v().dot(way) < r.v.dot(way)  # he runs over it
			if miss.length() < float(f.cut_m) + 0.25 * _ahead(f, r) and not under:
				return
	var nv := _touch_v(s, f, r, way)
	var hit := (nv - ball.flat_v()).length()
	ball.roll(nv, rad, nv.length() * float(f.touch_slip))
	_off_foot(r, b)
	s.events.append(["touch", r.slot, hit])


# --- tackles and blocks (host) -----------------------------------------------------------------------------

static func _tackles(s: FutsalState, f: Dictionary) -> void:
	for r in s.run:
		if r.act_hit or not (r.act == FutsalRunner.STAND or r.act == FutsalRunner.SLIDE) or r.act_t < 0.03 or s.ball.p.y > 0.7:
			continue
		var slides := r.act == FutsalRunner.SLIDE
		var leg := r.p + r.act_dir * 0.35
		var ticks := int(float(f.coyote_s) * 60.0)
		if s.trail_near(leg, ticks) > float(f.slide_reach if slides else f.stand_reach) or (s.ball.flat() - r.p).dot(r.act_dir) < -0.35:
			continue
		var o := s.owner
		if o >= 0 and (s.run[o].team == r.team or s.run[o].evade > 0.0):
			continue
		if o < 0 and s.last_touch >= 0 and s.run[s.last_touch].team == r.team and s.run[s.last_touch].cd > 0.0:
			continue  # a mate's pass on its way
		r.act_hit = true
		var out := (r.act_dir + r.steer * 0.8).normalized()
		s.ball.roll(out * float(f.slide_knock if slides else f.knock), float(f.radius))
		_off_foot(r, s.ball.flat())
		s.events.append(["won", r.slot, 5.0])
		s.last_touch = r.slot
		s.owner = -1
		if o >= 0:
			s.run[o].knock_over(f, slides)
			s.events.append(["fall" if slides else "stumble", o, 0.0])


# The ball bounces off whoever is in its way (a defender in his stance is a wall).
static func blocks(s: FutsalState, f: Dictionary) -> void:
	var ball := s.ball
	if ball.p.y > 1.85:
		return
	for r in s.run:
		if r.slot == s.owner or (r.slot == s.last_touch and (r.cd > 0.0 or r.act_hit)) or (r.want != "" and r.act == FutsalRunner.FREE):
			continue
		if ball.p.y > (0.5 if r.act in [FutsalRunner.DOWN, FutsalRunner.SLIDE] else 1.8):
			continue
		var rel := ball.flat_v() - r.v
		var least := 3.5 if r.stance else 5.5  # a slow ball at his feet is his to play, it does not bounce about
		if s.owner >= 0:
			least = 4.5 if r.stance else 9.0   # a dribbled ball goes past legs that don't try for it
		if rel.length() < least:
			continue
		var br := float(f.stance_body_r if r.stance and not r.has else f.body_r) + float(f.radius)
		var off := ball.flat() - r.p
		var d := off.length()
		if d >= br or d < 0.001:
			continue
		var n := off / d
		if r.stance:
			n = (n + r.dir() * 0.8).normalized()  # he stands square to it
		var into := rel.dot(n)
		if into >= 0.0:
			continue
		rel -= n * into * (1.0 + float(f.body))
		rel *= 0.75
		var nv := rel + r.v
		ball.v = Vector3(nv.x, maxf(ball.v.y * 0.4, 0.0) - into * 0.14, nv.y)
		var np := r.p + off / d * br
		ball.p = Vector3(np.x, ball.p.y, np.y)
		s.last_touch = r.slot
		s.owner = -1
		s.events.append(["block", r.slot, -into])


# Shoulder to shoulder: bodies push each other apart, the slower one more.
static func shoulders(s: FutsalState, f: Dictionary, dt: float) -> void:
	for i in s.run.size():
		for j in range(i + 1, s.run.size()):
			var a := s.run[i]
			var b := s.run[j]
			var off := b.p - a.p
			var d := off.length()
			if d > 0.68 or d < 0.001:
				continue
			var n := off / d
			var push := n * (0.68 - d) * float(f.shoulder) * 60.0 * dt * 6.0
			a.v -= push
			b.v += push
			if a.peer == 0:
				a.p -= n * (0.68 - d) * 0.3
			if b.peer == 0:
				b.p += n * (0.68 - d) * 0.3
