# FutsalRules — pure 3v3 futsal (D-198, Rematch-style since D-206), tuned in data/sports/futsal.json. Court frame:
# x across, z along, y up, origin = centre spot on the turf; team 0 defends -z and attacks +z, team 1 the other way.
# A match state (new_state) holds the ball (p, v, spin), who controls it (owner), six players
# {team, peer (0 = AI), p Vector2, v Vector2, face Vector2, sprint, cd, stun, tk, st (stamina), tired, evade, slide,
# stance, fooled, name}, score, phase ("wait" / "kickoff" / "play" / "goal" / "over") with its timer, the match clock
# (seconds left; golden goal when it runs out level) and the events of the last step ([kind, player]).
#   step(): one host tick - phase timers, match clock / golden goal, stamina, AI players think and move,
#   possession (first touch: trap when walking, let it run when sprinting; a defending stance reaches further),
#   close control (the ball held just in front while walking) and sprint touches, steals between touches, slide
#   tackles in progress, ball flight (gravity, drag, Magnus curve, low bounce, rolling friction), the boards /
#   netting / roof net (always live), posts and crossbar, the goals' nets, deflections off bodies, goals, stuck reset.
#   kick(): shot / chip / pass / lob exactly where the player aims (power from the charge, no assist; small error
#   from over-charging, sprinting, first time), a volley or header when the ball is in the air - only in reach.
#   knock() pushes the ball ahead for a sprint, feint() fakes a shot (wrong-foots AI defenders near by),
#   dodge() / slide() start those moves (the human's body movement itself is SportMoves on the Player),
#   tackle(): a standing poke on the ball carrier (angle-based; fails against a dodge) or at a loose ball.
#   AI: _think() picks a target and an action for every AI player from the same state (shoot when the line to goal
#   is clear, pass under pressure with its own lead (D-209: or off the side boards when no lane is open), dribble away from defenders, knock into open space, dodge
#   tackles, press / slide / mark / cover when defending, chase loose balls by intercept time). Uses its own
#   RandomNumberGenerator passed in, so a seeded test is repeatable.
# Pure: no scene or rendering dependencies. Depends on: DataLoader.
class_name FutsalRules
extends RefCounted

const PATH := "res://data/sports/futsal.json"
const SCHEMA := {
	"note": TYPE_STRING, "court": TYPE_DICTIONARY, "match": TYPE_DICTIONARY, "ball": TYPE_DICTIONARY,
	"control": TYPE_DICTIONARY, "kick": TYPE_DICTIONARY, "tackle": TYPE_DICTIONARY, "ai": TYPE_DICTIONARY,
	"net": TYPE_DICTIONARY, "moves": TYPE_DICTIONARY, "stamina": TYPE_DICTIONARY,
}
const BODY_H := 1.8

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_validated(PATH, SCHEMA)
	return _t


static func attack(team: int) -> float:
	return 1.0 if team == 0 else -1.0


static func goal_centre(t: Dictionary, team: int) -> Vector2:  # the goal `team` shoots at
	return Vector2(0.0, attack(team) * float(t.court.length) * 0.5)


static func new_state(t: Dictionary) -> Dictionary:
	var players := []
	for team in 2:
		for k in int(t.match.team_size):
			players.append({"team": team, "peer": 0, "p": Vector2.ZERO, "v": Vector2.ZERO, "face": Vector2(0, attack(team)),
				"sprint": false, "cd": 0.0, "stun": 0.0, "tk": 0.0, "name": "", "slot": k,
				"target": Vector2.ZERO, "want_speed": 0.0, "react": 0.0, "st": 1.0, "tired": false, "st_wait": 0.0,
				"evade": 0.0, "slide": 0.0, "slide_dir": Vector2.ZERO, "stance": false, "fooled": 0.0, "mv_cd": 0.0})
	var s := {"ball_p": Vector3(0, float(t.ball.radius), 0), "ball_v": Vector3.ZERO, "spin": 0.0, "owner": -1,
		"touch_t": 0.0, "last_touch": -1, "players": players, "score": [0, 0], "phase": "wait", "timer": 0.0,
		"kick_team": 0, "winner": -1, "last_scorer": -1, "events": [], "think_t": 0.0, "stuck_t": 0.0,
		"clock": float(t.match.match_s), "golden": false}
	reset_kickoff(s, t, 0)
	s.phase = "wait"
	return s


# Everyone back to their formation spots, the ball on the centre spot; `team` kicks off.
static func reset_kickoff(s: Dictionary, t: Dictionary, team: int) -> void:
	var f: Array = t.match.formation
	for i in (s.players as Array).size():
		var pl: Dictionary = s.players[i]
		var spot: Array = f[int(pl.slot) % f.size()]
		var a := attack(int(pl.team))
		var p := Vector2(float(spot[0]) * a, float(spot[1]) * a)
		if int(pl.team) == team and int(pl.slot) == 0:
			p = Vector2(0.0, -0.45 * a)  # the kick-off taker stands at the ball
		elif int(pl.team) != team and p.length() < 3.2:
			p = p.normalized() * 3.2 if p.length() > 0.01 else Vector2(0, -3.2 * a)  # outside the centre circle
		pl.p = p
		pl.v = Vector2.ZERO
		pl.face = Vector2(0, a)
		pl.cd = 0.0
		pl.stun = 0.0
		pl.slide = 0.0
		pl.evade = 0.0
		pl.fooled = 0.0
		pl.target = p
	s.ball_p = Vector3(0, float(t.ball.radius), 0)
	s.ball_v = Vector3.ZERO
	s.spin = 0.0
	s.owner = -1
	s.kick_team = team
	s.phase = "kickoff"
	s.timer = float(t.match.kickoff_wait)
	s.stuck_t = 0.0


static func start_match(s: Dictionary, t: Dictionary, team := 0) -> void:
	s.score = [0, 0]
	s.winner = -1
	s.last_scorer = -1
	s.clock = float(t.match.match_s)
	s.golden = false
	for pl: Dictionary in s.players:
		pl.st = 1.0
		pl.tired = false
	reset_kickoff(s, t, team)


# --- the tick --------------------------------------------------------------------------------------

static func step(s: Dictionary, t: Dictionary, dt: float, rng: RandomNumberGenerator) -> void:
	s.events = []
	for pl: Dictionary in s.players:
		pl.cd = maxf(0.0, float(pl.cd) - dt)
		pl.stun = maxf(0.0, float(pl.stun) - dt)
		pl.tk = maxf(0.0, float(pl.tk) - dt)
		pl.evade = maxf(0.0, float(pl.evade) - dt)
		pl.fooled = maxf(0.0, float(pl.fooled) - dt)
		pl.mv_cd = maxf(0.0, float(pl.mv_cd) - dt)
	s.timer = float(s.timer) - dt
	match str(s.phase):
		"wait":
			_ball_physics(s, t, dt)
			return
		"kickoff":
			s.ball_p = Vector3(0, float(t.ball.radius), 0)
			s.ball_v = Vector3.ZERO
			_ai(s, t, dt, rng, true)
			if float(s.timer) <= 0.0:
				s.phase = "play"
				s.events.append(["whistle", -1])
			return
		"goal", "over":
			_ai(s, t, dt, rng, true)
			_ball_physics(s, t, dt)
			if float(s.timer) <= 0.0:
				if str(s.phase) == "goal":
					reset_kickoff(s, t, 1 - int(s.last_scorer_team) if s.has("last_scorer_team") else 0)
				else:
					s.phase = "wait"
					s.events.append(["reset", -1])
			return
	# play
	_clock(s, t, dt)
	if str(s.phase) != "play":
		return
	_stamina(s, t, dt)
	_ai(s, t, dt, rng, false)
	_slides(s, t, dt)
	_possession(s, t, dt)
	var steps := 2 if (s.ball_v as Vector3).length() > 12.0 else 1
	for k in steps:
		_ball_physics(s, t, dt / steps)
		var g := _goal_check(s, t)
		if g >= 0:
			_score(s, t, g)
			return
	_bodies(s, t)
	_stuck(s, t, dt)


static func _score(s: Dictionary, t: Dictionary, team: int) -> void:
	s.score[team] = int(s.score[team]) + 1
	s.last_scorer = int(s.last_touch)
	s.last_scorer_team = team
	s.owner = -1
	s.events.append(["goal", int(s.last_touch), team])
	if bool(s.golden):
		_full_time(s, t, team)
	else:
		s.phase = "goal"
		s.timer = float(t.match.goal_pause)


# The match clock: at 0 the leading team wins; level = golden goal (next goal wins, no clock).
static func _clock(s: Dictionary, t: Dictionary, dt: float) -> void:
	if bool(s.golden):
		return
	s.clock = maxf(0.0, float(s.clock) - dt)
	if float(s.clock) > 0.0:
		return
	var sc: Array = s.score
	if int(sc[0]) == int(sc[1]):
		s.golden = true
		s.events.append(["golden", -1])
	else:
		_full_time(s, t, 0 if int(sc[0]) > int(sc[1]) else 1)


static func _full_time(s: Dictionary, t: Dictionary, team: int) -> void:
	s.phase = "over"
	s.winner = team
	s.owner = -1
	s.timer = float(t.match.end_pause)
	s.events.append(["win", -1, team])


# Sprinting drains stamina (moves cost it in their own functions); it comes back after regen_delay. At 0 a player is
# tired (no sprint) until it is back to recover_at.
static func _stamina(s: Dictionary, t: Dictionary, dt: float) -> void:
	var st: Dictionary = t.stamina
	for pl: Dictionary in s.players:
		if bool(pl.sprint) and (pl.v as Vector2).length() > 1.0:
			pl.st = maxf(0.0, float(pl.st) - float(st.sprint_drain) * dt)
			pl.st_wait = float(st.regen_delay)
		else:
			pl.st_wait = maxf(0.0, float(pl.st_wait) - dt)
			if float(pl.st_wait) <= 0.0:
				pl.st = minf(1.0, float(pl.st) + float(st.regen) * dt)
		if float(pl.st) <= 0.0:
			pl.tired = true
		elif float(pl.st) >= float(st.recover_at):
			pl.tired = false


static func _spend(pl: Dictionary, t: Dictionary, what: String) -> bool:
	var cost := float(t.stamina[what])
	if float(pl.st) < cost * 0.5:
		return false
	pl.st = maxf(0.0, float(pl.st) - cost)
	pl.st_wait = float(t.stamina.regen_delay)
	return true


static func _stuck(s: Dictionary, t: Dictionary, dt: float) -> void:
	var b := Vector2((s.ball_p as Vector3).x, (s.ball_p as Vector3).z)
	var near := false
	for pl: Dictionary in s.players:
		if (pl.p as Vector2).distance_to(b) < 3.0:
			near = true
			break
	if near or (s.ball_v as Vector3).length() > 0.3:
		s.stuck_t = 0.0
		return
	s.stuck_t = float(s.stuck_t) + dt
	if float(s.stuck_t) > float(t.match.stuck_reset):
		s.ball_p = Vector3(0, 1.5, 0)
		s.ball_v = Vector3.ZERO
		s.owner = -1
		s.stuck_t = 0.0
		s.events.append(["drop", -1])


# --- possession and dribbling ------------------------------------------------------------------------

static func _possession(s: Dictionary, t: Dictionary, dt: float) -> void:
	var c: Dictionary = t.control
	var b3: Vector3 = s.ball_p
	var b := Vector2(b3.x, b3.z)
	var bv := Vector2((s.ball_v as Vector3).x, (s.ball_v as Vector3).z)
	var low := b3.y < float(c.control_max_h)
	var o := int(s.owner)
	if o >= 0:
		var op: Dictionary = s.players[o]
		if not low or (op.p as Vector2).distance_to(b) > float(c.control_r) * 1.9 or float(op.stun) > 0.0 \
				or float(op.slide) > 0.0:
			s.owner = -1
			o = -1
	# steal: an opponent's foot reaches the ball while it is away from the carrier's feet (between touches)
	if o >= 0 and low:
		var op: Dictionary = s.players[o]
		var gap := (op.p as Vector2).distance_to(b)
		for i in (s.players as Array).size():
			var pl: Dictionary = s.players[i]
			if int(pl.team) == int(op.team) or not _can_play(pl):
				continue
			if (pl.p as Vector2).distance_to(b) < float(c.steal_r) and gap > 0.62 and (pl.p as Vector2).distance_to(b) < gap:
				op.cd = float(c.lost_cooldown)
				s.owner = i
				o = i
				s.touch_t = 99.0
				s.events.append(["steal", i])
				break
	if o < 0 and low:
		var best := -1
		var best_d := INF
		for i in (s.players as Array).size():
			var pl: Dictionary = s.players[i]
			if not _can_play(pl):
				continue
			var d := (pl.p as Vector2).distance_to(b)
			var r := float(c.stance_control_r) if bool(pl.stance) else float(c.control_r)  # a defending stance reaches further
			if d < r and d < best_d and (bv - (pl.v as Vector2)).length() < float(c.control_max_speed):
				best_d = d
				best = i
		if best >= 0:
			var pl: Dictionary = s.players[best]
			var pv: Vector2 = pl.v
			var keep := pv  # trap: the ball dies at the feet and goes where you go
			if bool(pl.sprint) and pv.length() > 2.0:  # let it run: take it in stride, ahead of you
				keep = pv + pv.normalized() * float(c.let_run_extra)
			s.ball_v = Vector3(keep.x, 0.0, keep.y)
			s.owner = best
			s.last_touch = best
			s.touch_t = 99.0
			o = best
			s.events.append(["control", best])
	if o < 0:
		return
	_dribble(s, t, dt, o)


static func _can_play(pl: Dictionary) -> bool:
	return float(pl.cd) <= 0.0 and float(pl.stun) <= 0.0 and float(pl.slide) <= 0.0


# Walking: close control - the ball is held close_ahead in front of the feet (in the move direction, or where you
# face when standing) by a stiff spring with a capped correction speed, so it turns with you but has to travel
# round. Sprinting: FIFA-style touches, a push ahead every touch_every_sprint, steals possible in between.
static func _dribble(s: Dictionary, t: Dictionary, dt: float, o: int) -> void:
	var c: Dictionary = t.control
	var pl: Dictionary = s.players[o]
	var b3: Vector3 = s.ball_p
	var b := Vector2(b3.x, b3.z)
	var pv: Vector2 = pl.v
	var speed := pv.length()
	var dir: Vector2 = pv / speed if speed > 0.8 else pl.face
	s.touch_t = float(s.touch_t) + dt
	s.last_touch = o
	var sprint: bool = bool(pl.sprint) or speed > 5.2
	if not sprint:
		var spot := (pl.p as Vector2) + dir * float(c.close_ahead)
		var fix := ((spot - b) * float(c.close_spring)).limit_length(float(c.close_max_fix))
		var nv := pv + fix
		s.ball_v = Vector3(nv.x, minf((s.ball_v as Vector3).y, 0.0), nv.y)
		s.touch_t = 99.0  # the first sprint step touches at once
		return
	var reach := float(c.touch_sprint)
	var every := float(c.touch_every_sprint)
	var rel := b - (pl.p as Vector2)
	var ahead := rel.dot(dir)
	var side := absf(rel.cross(dir))
	if float(s.touch_t) >= every or ahead < 0.22 or side > 0.45:
		var push := pv * float(c.touch_push) + dir * (reach / every + float(t.ball.roll_decel) * every * 0.5)
		var from := (pl.p as Vector2) + dir * 0.32 + Vector2(-dir.y, dir.x) * clampf(rel.cross(dir), -0.12, 0.12)
		if ahead < 0.22 or side > 0.45:
			s.ball_p = Vector3(from.x, float(t.ball.radius), from.y)  # the foot reaches round and takes it on
		s.ball_v = Vector3(push.x, 0.0, push.y)
		s.spin = 0.0
		s.touch_t = 0.0
		s.events.append(["touch", o])


# --- kicks and tackles -------------------------------------------------------------------------------

# kind: "shot" | "chip" | "pass" | "lob" (a ball in the air turns a shot into a volley, anything at head height
# into a header). aim: unit 3D direction in the court frame (the look direction) - the ball goes exactly there.
# charge 0..1 = power. Returns false when the ball isn't playable for this player right now.
static func kick(s: Dictionary, t: Dictionary, i: int, kind: String, charge: float, aim: Vector3,
		rng: RandomNumberGenerator) -> bool:
	if str(s.phase) not in ["play", "kickoff"]:
		return false
	var c: Dictionary = t.control
	var pl: Dictionary = s.players[i]
	if float(pl.cd) > 0.0 or float(pl.stun) > 0.0 or float(pl.slide) > 0.0:
		return false
	if str(s.phase) == "kickoff":
		if int(pl.team) != int(s.kick_team):
			return false
	var b3: Vector3 = s.ball_p
	var d := (pl.p as Vector2).distance_to(Vector2(b3.x, b3.z))
	if d > float(c.reach):
		return false
	kind = air_kind(t, kind, b3.y)
	if kind == "":
		return false
	if str(s.phase) == "kickoff":
		s.phase = "play"
		s.events.append(["whistle", -1])
	var err := 0.0
	var k: Dictionary = t.kick
	if kind in ["shot", "chip", "volley"]:
		err = float(k.error_base_deg)
		var over := float(k.over_from)
		if charge > over:
			err += float(k.error_over_deg) * (charge - over) / (1.0 - over)
		if bool(pl.sprint):
			err += float(k.error_sprint_deg)
		if int(s.owner) != i:
			err += float(k.error_first_time_deg)
		if kind == "volley":
			err += float(k.error_volley_deg)
		if bool(pl.tired):  # D-209: legs gone, shots wander
			err += float(k.error_tired_deg)
	elif kind != "header":
		err = float(k.error_base_deg) * (2.0 if int(s.owner) != i else 1.0)
	var v := kick_velocity(t, kind, charge, aim, pl.face)
	if err > 0.0:  # yaw and a little pitch, in degrees (normal spread)
		var flat := Vector2(v.x, v.z).rotated(deg_to_rad(rng.randfn(0.0, err * 0.5)))
		v = Vector3(flat.x, v.y, flat.y)
		if kind in ["shot", "volley"]:
			v.y += v.length() * deg_to_rad(rng.randfn(0.0, err * 0.3))
	s.spin = rng.randf_range(-0.5, 0.5) * charge if kind in ["shot", "volley"] else 0.0
	if b3.y < float(t.ball.radius) + 0.01:
		s.ball_p = Vector3(b3.x, float(t.ball.radius) + 0.01, b3.z)
	s.ball_v = v
	s.owner = -1
	s.last_touch = i
	pl.cd = float(c.kick_cooldown)
	s.events.append([kind, i])
	return true


# What a kick becomes for a ball at height y: "header" at head height, "volley" for a shot (a pass / lob is a
# volleyed pass) between the control height and the head, the kind itself on the ground; "" = out of reach.
static func air_kind(t: Dictionary, kind: String, y: float) -> String:
	var c: Dictionary = t.control
	if y >= float(c.header_min_h) and y <= float(c.header_max_h):
		return "header"
	if y > float(c.header_max_h):
		return ""
	if y > float(c.control_max_h) and kind in ["shot", "chip"]:
		return "volley"
	return kind


# The ball's velocity for a kick with no error (also used by clients to show their own kick at once).
static func kick_velocity(t: Dictionary, kind: String, charge: float, aim: Vector3, face: Vector2) -> Vector3:
	var k: Dictionary = t.kick
	charge = clampf(charge, 0.0, 1.0)
	var flat := Vector2(aim.x, aim.z)
	flat = flat.normalized() if flat.length() > 0.001 else face.normalized()
	var look_pitch := asin(clampf(aim.y, -1.0, 1.0))
	var pitch := 0.0
	var speed := 0.0
	match kind:
		"shot", "volley":
			speed = lerpf(float(k.shot_min), float(k.shot_max), charge) * (float(k.volley_mult) if kind == "volley" else 1.0)
			pitch = clampf(look_pitch, float(k.pitch_min), float(k.pitch_max))
			pitch += lerpf(float(k.shot_lift_min), float(k.shot_lift_max), charge)
		"chip":
			speed = lerpf(float(k.chip_min), float(k.chip_max), charge)
			pitch = deg_to_rad(float(k.chip_angle_deg)) + clampf(look_pitch, -0.1, 0.35) * 0.5
		"pass":
			speed = lerpf(float(k.pass_min), float(k.pass_max), charge)
		"lob":
			speed = lerpf(float(k.lob_min), float(k.lob_max), charge)
			pitch = deg_to_rad(float(k.lob_angle_deg))
		"header":
			speed = float(t.control.header_speed)
			pitch = clampf(look_pitch, -0.35, 0.25)
	return Vector3(flat.x * cos(pitch), sin(pitch), flat.y * cos(pitch)) * speed


# The charge an AI pass of `dist` metres along the ground needs (pass_ai_base + per metre, as a charge 0..1).
static func pass_charge(t: Dictionary, dist: float) -> float:
	var k: Dictionary = t.kick
	var want := float(k.pass_ai_base) + dist * float(k.pass_ai_per_m)
	return clampf(inverse_lerp(float(k.pass_min), float(k.pass_max), want), 0.0, 1.0)


# Knock-on: the carrier pushes the ball well ahead (dir, court frame) to sprint onto it.
static func knock(s: Dictionary, t: Dictionary, i: int, dir: Vector2) -> bool:
	var pl: Dictionary = s.players[i]
	if str(s.phase) != "play" or int(s.owner) != i or float(pl.mv_cd) > 0.0 or not _spend(pl, t, "knock"):
		return false
	if dir.length() < 0.01:
		dir = (pl.v as Vector2) if (pl.v as Vector2).length() > 0.5 else (pl.face as Vector2)
	dir = dir.normalized()
	var v := (pl.v as Vector2).project(dir).length() * 0.5 + float(t.moves.knock_speed)
	s.ball_v = Vector3(dir.x * v, 0.0, dir.y * v)
	s.owner = -1
	s.last_touch = i
	pl.cd = float(t.moves.knock_cd)
	pl.mv_cd = float(t.moves.knock_cd)
	s.events.append(["knock", i])
	return true


# Fake shot / feint: AI defenders within feint_fool_m bite (frozen for feint_fool_s). Humans see it for themselves.
static func feint(s: Dictionary, t: Dictionary, i: int) -> bool:
	var pl: Dictionary = s.players[i]
	var m: Dictionary = t.moves
	if str(s.phase) != "play" or float(pl.mv_cd) > 0.0:
		return false
	pl.mv_cd = float(m.feint_cd)
	for op: Dictionary in s.players:
		if int(op.team) != int(pl.team) and int(op.peer) == 0 \
				and (op.p as Vector2).distance_to(pl.p) < float(m.feint_fool_m):
			op.fooled = float(m.feint_fool_s)
			op.react = maxf(float(op.react), float(m.feint_fool_s))
	s.events.append(["feint", i])
	return true


# A dodge started (the body's sidestep is SportMoves on humans, _move on AI): tackles fail for evade_s.
static func dodge(s: Dictionary, t: Dictionary, i: int) -> bool:
	var pl: Dictionary = s.players[i]
	if str(s.phase) != "play" or not _spend(pl, t, "dodge"):
		return false
	pl.evade = float(t.moves.evade_s)
	s.events.append(["dodge", i])
	return true


# A slide tackle started along dir: for slide_s the slider takes the ball off anyone whose ball comes within
# slide_reach (_slides), then lies on the turf (stun) for slide_recover_s. No fouls.
static func slide(s: Dictionary, t: Dictionary, i: int, dir: Vector2) -> bool:
	var pl: Dictionary = s.players[i]
	if str(s.phase) != "play" or float(pl.slide) > 0.0 or float(pl.stun) > 0.0 or not _spend(pl, t, "slide"):
		return false
	if int(s.owner) == i:
		s.owner = -1
	pl.slide = float(t.moves.slide_s)
	pl.slide_dir = dir.normalized() if dir.length() > 0.01 else (pl.face as Vector2)
	s.events.append(["slide", i])
	return true


static func _slides(s: Dictionary, t: Dictionary, dt: float) -> void:
	var b3: Vector3 = s.ball_p
	var b := Vector2(b3.x, b3.z)
	for i in (s.players as Array).size():
		var pl: Dictionary = s.players[i]
		if float(pl.slide) <= 0.0:
			continue
		pl.slide = maxf(0.0, float(pl.slide) - dt)
		if float(pl.slide) <= 0.0:
			pl.stun = float(t.moves.slide_recover_s)  # on the turf a moment, win or miss
			continue
		if b3.y < 0.5 and (pl.p as Vector2).distance_to(b) < float(t.tackle.slide_reach):
			var o := int(s.owner)
			if o >= 0 and float((s.players[o] as Dictionary).evade) > 0.0:
				continue  # dodged
			var dir: Vector2 = pl.slide_dir
			var v := dir * float(t.tackle.slide_knock)
			s.ball_v = Vector3(v.x, 0.0, v.y)
			s.owner = -1
			s.last_touch = i
			if o >= 0 and o != i:
				var op: Dictionary = s.players[o]
				op.cd = float(t.control.lost_cooldown) * 1.5
				op.stun = float(t.tackle.stumble)
				s.events.append(["fall", o])
			s.events.append(["slide_won", i])
			pl.slide = 0.0
			pl.stun = float(t.moves.slide_recover_s)


static func _lane_clear(s: Dictionary, team: int, a: Vector2, b: Vector2, gap: float) -> bool:
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.0001)
	for pl: Dictionary in s.players:
		if int(pl.team) == team:
			continue
		var tt := clampf(((pl.p as Vector2) - a).dot(ab) / len2, 0.0, 1.0)
		if tt > 0.05 and tt < 0.98 and (pl.p as Vector2).distance_to(a + ab * tt) < gap:
			return false
	return true


# A standing tackle by player i on whoever has the ball. Returns "won" | "missed" | "" (nobody to tackle).
static func tackle(s: Dictionary, t: Dictionary, i: int, rng: RandomNumberGenerator) -> String:
	var tk: Dictionary = t.tackle
	var pl: Dictionary = s.players[i]
	if str(s.phase) != "play" or float(pl.tk) > 0.0 or float(pl.stun) > 0.0 or float(pl.slide) > 0.0:
		return ""
	var o := int(s.owner)
	if o < 0 or int((s.players[o] as Dictionary).team) == int(pl.team):
		var b := Vector2((s.ball_p as Vector3).x, (s.ball_p as Vector3).z)
		if (pl.p as Vector2).distance_to(b) < float(tk.range) and (s.ball_p as Vector3).y < 0.6:  # a poke at a loose ball
			var dir := (b - (pl.p as Vector2)).normalized()
			s.ball_v = Vector3(dir.x, 0.0, dir.y) * float(tk.knock_speed)
			s.last_touch = i
			pl.tk = float(tk.cooldown) * 0.5
			s.events.append(["poke", i])
			return "won"
		return ""
	var op: Dictionary = s.players[o]
	var to_me: Vector2 = (pl.p as Vector2) - (op.p as Vector2)
	if to_me.length() > float(tk.range):
		return ""
	pl.tk = float(tk.cooldown)
	if float(op.evade) > 0.0:  # dodged
		pl.stun = float(tk.stumble)
		s.events.append(["miss", i])
		return "missed"
	var facing: Vector2 = op.v if (op.v as Vector2).length() > 0.5 else op.face
	var ang := rad_to_deg(absf(facing.normalized().angle_to(to_me)))
	var p := float(tk.win_front) if ang < float(tk.front_deg) else (float(tk.win_side) if ang < 120.0 else float(tk.win_behind))
	s.events.append(["tackle", i])
	if rng.randf() < p:
		var dir := (-to_me).normalized().rotated(rng.randf_range(-0.6, 0.6))
		s.ball_v = Vector3(dir.x, 0.0, dir.y) * float(tk.knock_speed) * 0.6
		s.owner = -1
		s.last_touch = i
		op.cd = float(t.control.lost_cooldown) * 1.5
		if ang >= 120.0:
			op.stun = float(tk.stumble)
			s.events.append(["fall", o])
		return "won"
	pl.stun = float(tk.stumble)
	s.events.append(["miss", i])
	return "missed"


# --- ball flight ---------------------------------------------------------------------------------------

# The ball on its own for dt (state needs ball_p, ball_v, spin, events) - also a client's own predicted kick.
static func fly_ball(s: Dictionary, t: Dictionary, dt: float) -> void:
	_ball_physics(s, t, dt)


static func _ball_physics(s: Dictionary, t: Dictionary, dt: float) -> void:
	var bt: Dictionary = t.ball
	var ct: Dictionary = t.court
	var r := float(bt.radius)
	var p: Vector3 = s.ball_p
	var v: Vector3 = s.ball_v
	var on_ground := p.y <= r + 0.002 and absf(v.y) < 0.6
	if not on_ground:
		v.y -= float(bt.gravity) * dt
		v -= v * v.length() * float(bt.drag) * dt
		var spin := float(s.spin)
		if absf(spin) > 0.01:  # Magnus: curve sideways
			var side := Vector3(-v.z, 0.0, v.x).normalized()
			v += side * spin * float(bt.curve) * minf(v.length(), 30.0) * 0.1 * dt
			s.spin = spin * maxf(0.0, 1.0 - float(bt.spin_decay) * dt)
	else:
		var h := Vector2(v.x, v.z)
		var sp := h.length()
		var dec := (float(bt.roll_decel) + float(bt.roll_drag) * sp) * dt
		h = h * maxf(0.0, sp - dec) / sp if sp > dec else Vector2.ZERO
		if h.length() < float(bt.stop_speed):
			h = Vector2.ZERO
		v = Vector3(h.x, 0.0, h.y)
	p += v * dt
	if p.y < r:
		p.y = r
		if v.y < -1.0:
			v.y = -v.y * float(bt.bounce)
			v.x *= float(bt.bounce_keep)
			v.z *= float(bt.bounce_keep)
		else:
			v.y = 0.0
	var hw := float(ct.width) * 0.5
	var hl := float(ct.length) * 0.5
	var gw := float(ct.goal_w) * 0.5
	var gh := float(ct.goal_h)
	var gd := float(ct.goal_d)
	var roof := float(ct.roof_h)
	if p.y > roof - r:
		p.y = roof - r
		v.y = -absf(v.y) * float(bt.net_e)
	var in_goal := absf(p.z) > hl - r and absf(p.x) < gw and p.y < gh
	if in_goal:
		# inside a goal: side nets, roof net, back net (all dead)
		var sgn := signf(p.z)
		if absf(p.z) > hl + gd - r:
			p.z = sgn * (hl + gd - r)
			v.z = -v.z * float(bt.net_e)
			v.x *= 0.5
		if absf(p.x) > gw - r and absf(p.z) > hl + r:
			p.x = signf(p.x) * (gw - r)
			v.x = -v.x * float(bt.net_e)
		if p.y > gh - r and absf(p.z) > hl + r:
			p.y = gh - r
			v.y = -absf(v.y) * float(bt.net_e)
	else:
		if absf(p.x) > hw - r:
			var e := float(bt.board_e) if p.y < float(ct.board_h) else float(bt.net_e)
			p.x = signf(p.x) * (hw - r)
			v.x = -v.x * e
		if absf(p.z) > hl - r:
			var e2 := float(bt.board_e) if p.y < float(ct.board_h) else float(bt.net_e)
			p.z = signf(p.z) * (hl - r)
			v.z = -v.z * e2
	# posts and crossbar (both goals)
	var pr := float(ct.post_r)
	for zs: float in [-hl, hl]:
		for seg: Array in [[Vector3(-gw, 0, zs), Vector3(-gw, gh, zs)], [Vector3(gw, 0, zs), Vector3(gw, gh, zs)],
				[Vector3(-gw, gh, zs), Vector3(gw, gh, zs)]]:
			var a: Vector3 = seg[0]
			var bb: Vector3 = seg[1]
			var ab := bb - a
			var tt := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var q := a + ab * tt
			var dvec := p - q
			var dist := dvec.length()
			if dist < r + pr and dist > 0.0001:
				var n := dvec / dist
				p = q + n * (r + pr)
				var vn := v.dot(n)
				if vn < 0.0:
					v -= n * vn * (1.0 + float(bt.post_e))
					s.events.append(["post", -1])
	s.ball_p = p
	s.ball_v = v


# The ball bounces off any player's body it hits (other than the one dribbling it).
static func _bodies(s: Dictionary, t: Dictionary) -> void:
	var p: Vector3 = s.ball_p
	var v: Vector3 = s.ball_v
	if p.y > BODY_H or Vector2(v.x, v.z).length() < 2.0:
		return
	var br := float(t.ai.body_r) + float(t.ball.radius)
	for i in (s.players as Array).size():
		if i == int(s.owner) or i == int(s.last_touch) and float((s.players[i] as Dictionary).cd) > 0.0:
			continue
		var pl: Dictionary = s.players[i]
		var d := Vector2(p.x, p.z) - (pl.p as Vector2)
		if d.length() < br and d.length() > 0.001:
			var n := d.normalized()
			var rel := Vector2(v.x, v.z) - (pl.v as Vector2)
			var vn := rel.dot(n)
			if vn < 0.0:
				rel -= n * vn * (1.0 + float(t.ball.body_e))
				var nv := rel + (pl.v as Vector2)
				v = Vector3(nv.x, v.y * 0.6, nv.y)
				var np := (pl.p as Vector2) + n * br
				p = Vector3(np.x, p.y, np.y)
				s.last_touch = i
				s.events.append(["block", i])
	s.ball_p = p
	s.ball_v = v


# Team that scored (0 / 1) or -1.
static func _goal_check(s: Dictionary, t: Dictionary) -> int:
	var p: Vector3 = s.ball_p
	var hl := float(t.court.length) * 0.5
	if absf(p.x) < float(t.court.goal_w) * 0.5 and p.y < float(t.court.goal_h) and absf(p.z) > hl + float(t.ball.radius):
		return 0 if p.z > 0.0 else 1
	return -1


# --- AI ------------------------------------------------------------------------------------------------

static func _ai(s: Dictionary, t: Dictionary, dt: float, rng: RandomNumberGenerator, hold: bool) -> void:
	var at: Dictionary = t.ai
	s.think_t = float(s.think_t) - dt
	if float(s.think_t) <= 0.0:
		s.think_t = 1.0 / float(at.think_hz)
		_think(s, t, rng, hold)
	_move(s, t, dt)


static func _think(s: Dictionary, t: Dictionary, rng: RandomNumberGenerator, hold: bool) -> void:
	var at: Dictionary = t.ai
	var ct: Dictionary = t.court
	var b3: Vector3 = s.ball_p
	var b := Vector2(b3.x, b3.z)
	var bv := Vector2((s.ball_v as Vector3).x, (s.ball_v as Vector3).z)
	var o := int(s.owner)
	var f: Array = t.match.formation
	# who chases a loose ball / presses: per team the player (human or AI) with the shortest time to the ball
	var chaser := [-1, -1]
	var best_t := [INF, INF]
	for i in (s.players as Array).size():
		var pl: Dictionary = s.players[i]
		var tt := _intercept_time(pl.p, b, bv, float(at.sprint))
		if float(pl.stun) > 0.0:
			tt += 1.0
		if tt < float(best_t[int(pl.team)]):
			best_t[int(pl.team)] = tt
			chaser[int(pl.team)] = i
	for i in (s.players as Array).size():
		var pl: Dictionary = s.players[i]
		if int(pl.peer) != 0:
			continue
		var team := int(pl.team)
		var a := attack(team)
		var own := Vector2(0, -a * float(ct.length) * 0.5)
		var goal := goal_centre(t, team)
		pl.react = maxf(0.0, float(pl.react) - 1.0 / float(at.think_hz))
		if hold or str(s.phase) != "play":
			var spot: Array = f[int(pl.slot) % f.size()]
			var home := Vector2(float(spot[0]) * a, float(spot[1]) * a)
			if str(s.phase) == "kickoff" and team == int(s.kick_team) and int(pl.slot) == 0:
				home = Vector2(0.0, -0.45 * a)
				if float(s.timer) <= 0.15:
					kick(s, t, i, "pass", 0.4, Vector3(0.6 * (1.0 if rng.randf() > 0.5 else -1.0), 0.0, -0.8 * a).normalized(), rng)
			pl.target = home if str(s.phase) != "over" else pl.p
			pl.want_speed = float(at.jog)
			continue
		if o == i:  # on the ball
			var to_goal := goal - (pl.p as Vector2)
			var dist := to_goal.length()
			var press := _nearest_opp(s, team, pl.p)
			if dist < float(at.shoot_range) and float(pl.react) <= 0.0:
				var aim_x := rng.randf_range(-1.0, 1.0) * (float(ct.goal_w) * 0.5 - 0.35)
				var aim := Vector2(aim_x, goal.y)
				if _lane_clear(s, team, pl.p, aim, float(at.shoot_clear_m)) or dist < 3.0:
					var aim3 := Vector3(aim.x - (pl.p as Vector2).x, 0.12, aim.y - (pl.p as Vector2).y).normalized()
					aim3 = aim3.rotated(Vector3.UP, deg_to_rad(rng.randfn(0.0, float(at.aim_error_deg))))
					var pw: Array = at.shot_power
					if kick(s, t, i, "shot", rng.randf_range(float(pw[0]), float(pw[1])), aim3, rng):
						continue
			if press < 1.6 and float(pl.react) <= 0.0 and float(pl.evade) <= 0.0 and rng.randf() < float(at.dodge_chance):
				var near0 := _nearest_opp_pos(s, team, pl.p)
				var side0 := ((pl.p as Vector2) - near0).normalized().rotated(PI * 0.5 * (1.0 if rng.randf() > 0.5 else -1.0))
				if dodge(s, t, i):
					pl.v = (pl.v as Vector2) + side0 * float(t.moves.dodge_speed) * 0.6
				pl.react = float(at.reaction)
			if press < float(at.pressure_m) and float(pl.react) <= 0.0:
				var mate := _open_mate(s, t, i)
				if mate >= 0:
					var m: Dictionary = s.players[mate]
					var lead: Vector2 = m.p
					for it in 2:  # lead the runner: where they'll be when the ball gets there
						var dl := (pl.p as Vector2).distance_to(lead)
						var spd := lerpf(float(t.kick.pass_min), float(t.kick.pass_max), pass_charge(t, dl))
						lead = (m.p as Vector2) + (m.v as Vector2) * (dl / maxf(spd, 1.0))
					var to := lead - (pl.p as Vector2)
					if kick(s, t, i, "pass", pass_charge(t, to.length()), Vector3(to.x, 0.0, to.y).normalized(), rng):
						pl.react = float(at.reaction)
						continue
			if press < float(at.pressure_m) and float(pl.react) <= 0.0 and rng.randf() < float(at.wall_pass_chance):
				var wp := _wall_pass(s, t, i)  # D-209 no open lane: play it off the side boards (futsal's one-two)
				if not wp.is_empty():
					var to2: Vector2 = (wp[1] as Vector2) - (pl.p as Vector2)
					var ch := pass_charge(t, float(wp[2]) * float(at.wall_pass_extra))
					if kick(s, t, i, "pass", ch, Vector3(to2.x, 0.0, to2.y).normalized(), rng):
						s.events.append(["wall_pass", i])
						pl.react = float(at.reaction)
						continue
			if press > float(at.knock_space_m) and dist > float(at.shoot_range) + 5.0 and float(pl.react) <= 0.0 \
					and not bool(pl.tired) and rng.randf() < 0.06:
				if knock(s, t, i, to_goal):
					pl.react = float(at.reaction)
					continue
			# dribble at goal, bending away from the nearest defender
			var dir := to_goal.normalized()
			var near := _nearest_opp_pos(s, team, pl.p)
			if near != Vector2.INF and near.distance_to(pl.p) < 4.0:
				var away := ((pl.p as Vector2) - near).normalized()
				dir = (dir + away * 0.9).normalized()
			pl.target = _clamp_court(t, (pl.p as Vector2) + dir * 3.0, 0.6)
			pl.want_speed = float(at.sprint) if press > 4.0 and not bool(pl.tired) else float(at.jog)
			continue
		var holder_team := int((s.players[o] as Dictionary).team) if o >= 0 else -1
		var deepest := _deepest(s, team, i)
		if holder_team == team:  # support the carrier
			var carrier: Vector2 = (s.players[o] as Dictionary).p
			if deepest:
				pl.target = _clamp_court(t, Vector2(carrier.x * 0.4, carrier.y - a * 6.0), 1.0)
			else:
				pl.target = _support_spot(s, t, i, carrier)
			pl.want_speed = float(at.jog)
		elif i == int(chaser[team]):  # press the carrier / chase the loose ball
			if o >= 0:
				var hp: Vector2 = (s.players[o] as Dictionary).p
				pl.target = hp + (own - hp).normalized() * 0.7
				pl.want_speed = float(at.sprint)
				var hd := hp.distance_to(pl.p)
				if float(pl.fooled) > 0.0:
					pass
				elif hd > 1.3 and hd < 2.4 and bool(pl.sprint) and float(pl.react) <= 0.0 \
						and rng.randf() < float(at.slide_chance) / float(at.think_hz):
					slide(s, t, i, hp - (pl.p as Vector2))
					pl.react = float(at.reaction) * 2.0
				elif hd < float(at.tackle_try_m) and float(pl.react) <= 0.0 and rng.randf() < 0.35:
					tackle(s, t, i, rng)
					pl.react = float(at.reaction) * 2.0
			else:
				var tt2 := _intercept_time(pl.p, b, bv, float(at.sprint))
				pl.target = _clamp_court(t, b + bv * minf(tt2, 2.0) * 0.8, 0.3)
				pl.want_speed = float(at.sprint)
				if b3.y > float(t.control.header_min_h) and b3.y < float(t.control.header_max_h) \
						and (pl.p as Vector2).distance_to(b) < float(t.control.reach):
					var to2 := goal - (pl.p as Vector2)
					kick(s, t, i, "header", 1.0, Vector3(to2.x, 0.1, to2.y).normalized(), rng)
		elif deepest:  # last man: on the line from our goal to the ball, close to the goal when the ball is near it
			var gap := clampf(own.distance_to(b) * 0.3, 1.2, float(at.cover_m) * 2.5)
			if (b.y - own.y) * a < float(ct.length) * 0.5:  # ball in our half: stay tight on the goal
				gap = minf(gap, float(at.cover_m))
			pl.target = _clamp_court(t, own + (b - own).normalized() * gap, 0.6)
			pl.want_speed = float(at.sprint) if (b.y - own.y) * a < 10.0 else float(at.jog)
		else:  # mark the nearest opponent goal-side, or hold a spot
			var mark := _mark_target(s, team, pl.p)
			if mark != Vector2.INF:
				pl.target = mark + (own - mark).normalized() * float(at.mark_gap) * 0.5
			else:
				pl.target = _clamp_court(t, b.lerp(own, 0.5) + Vector2(4.0, 0), 1.0)
			pl.want_speed = float(at.jog)


static func _move(s: Dictionary, t: Dictionary, dt: float) -> void:
	var at: Dictionary = t.ai
	var players: Array = s.players
	for i in players.size():
		var pl: Dictionary = players[i]
		if int(pl.peer) != 0:
			continue
		var p: Vector2 = pl.p
		var to: Vector2 = (pl.target as Vector2) - p
		var dist := to.length()
		if float(pl.slide) > 0.0:  # sliding: along the slide, slowing down
			var sv: Vector2 = (pl.slide_dir as Vector2) * float(t.moves.slide_speed) * (0.4 + 0.6 * float(pl.slide) / float(t.moves.slide_s))
			pl.v = sv
			pl.p = _clamp_court(t, p + sv * dt, 0.35)
			pl.sprint = false
			continue
		var want := minf(float(pl.want_speed), float(at.jog) if bool(pl.tired) else INF) * clampf(dist / 1.2, 0.0, 1.0)
		if float(pl.stun) > 0.0:
			want *= 0.25
		if float(pl.fooled) > 0.0:
			want *= 0.3
		var desired := to.normalized() * want if dist > 0.05 else Vector2.ZERO
		for j in players.size():  # keep a gap from everyone else
			if j == i:
				continue
			var d: Vector2 = p - (players[j] as Dictionary).p
			var l := d.length()
			if l < float(at.keep_gap) and l > 0.001:
				desired += d / l * (float(at.keep_gap) - l) * 3.0
		var v: Vector2 = pl.v
		v = v.move_toward(desired, float(at.accel) * dt)
		pl.v = v
		pl.p = _clamp_court(t, p + v * dt, 0.35)
		pl.sprint = v.length() > float(at.jog) + 0.4
		# D-209: like real players - the carrier and anyone sprinting face where they run; everyone else near the play
		# keeps the ball in view (backpedalling / side-stepping), far off they face their run
		var to_ball := Vector2((s.ball_p as Vector3).x, (s.ball_p as Vector3).z) - p
		var look := to_ball
		if int(s.owner) == i or v.length() > float(at.jog) + 0.3 or (to_ball.length() > float(at.watch_ball_m) and v.length() > 0.4):
			look = v if v.length() > 0.4 else to_ball
		if look.length() > 0.01:
			pl.face = (pl.face as Vector2).slerp(look.normalized(), clampf(float(at.turn_rate) * dt, 0.0, 1.0)).normalized()


static func _intercept_time(p: Vector2, b: Vector2, bv: Vector2, speed: float) -> float:
	var best := INF
	for k in 12:
		var tt := k * 0.2
		var at := b + bv * tt * 0.85
		var need := p.distance_to(at) / speed
		if need <= tt:
			return tt
		best = minf(best, need)
	return best


static func _nearest_opp(s: Dictionary, team: int, p: Vector2) -> float:
	var best := INF
	for pl: Dictionary in s.players:
		if int(pl.team) != team:
			best = minf(best, (pl.p as Vector2).distance_to(p))
	return best


static func _nearest_opp_pos(s: Dictionary, team: int, p: Vector2) -> Vector2:
	var best := INF
	var at := Vector2.INF
	for pl: Dictionary in s.players:
		if int(pl.team) != team and (pl.p as Vector2).distance_to(p) < best:
			best = (pl.p as Vector2).distance_to(p)
			at = pl.p
	return at


static func _open_mate(s: Dictionary, t: Dictionary, i: int) -> int:
	var pl: Dictionary = s.players[i]
	var a := attack(int(pl.team))
	var best := -1
	var best_score := -INF
	for j in (s.players as Array).size():
		var m: Dictionary = s.players[j]
		if j == i or int(m.team) != int(pl.team):
			continue
		if not _lane_clear(s, int(pl.team), pl.p, m.p, float(t.ai.pass_lane_m)):
			continue
		var space := _nearest_opp(s, int(pl.team), m.p)
		var fwd := ((m.p as Vector2).y - (pl.p as Vector2).y) * a
		var score := minf(space, 5.0) + fwd * 0.25
		if score > best_score:
			best_score = score
			best = j
	return best


# D-209 a pass off a side board to a teammate: [mate, the point on the board to aim at, the path length] when both
# legs (to the board, board to the mate) are clear, else []. The bounce point allows for the board taking speed off
# the ball across the court (board_e), so it comes off at a flatter angle than a mirror would.
static func _wall_pass(s: Dictionary, t: Dictionary, i: int) -> Array:
	var pl: Dictionary = s.players[i]
	var me: Vector2 = pl.p
	var bx := float(t.court.width) * 0.5 - float(t.ball.radius)
	var e := float(t.ball.board_e)
	var a := attack(int(pl.team))
	var best: Array = []
	var best_score := -INF
	for j in (s.players as Array).size():
		var m: Dictionary = s.players[j]
		if j == i or int(m.team) != int(pl.team):
			continue
		var mp: Vector2 = m.p
		for side: float in [-1.0, 1.0]:
			var d1 := absf(side * bx - me.x)
			var d2 := absf(side * bx - mp.x) / e
			if d1 < 0.5:
				continue
			var hit := Vector2(side * bx, me.y + (mp.y - me.y) * d1 / (d1 + d2))
			if not _lane_clear(s, int(pl.team), me, hit, float(t.ai.pass_lane_m)) \
					or not _lane_clear(s, int(pl.team), hit, mp, float(t.ai.pass_lane_m)):
				continue
			var path := me.distance_to(hit) + hit.distance_to(mp)
			var score := minf(_nearest_opp(s, int(pl.team), mp), 5.0) + (mp.y - me.y) * a * 0.25 - path * 0.05
			if score > best_score:
				best_score = score
				best = [j, hit, path]
	return best


static func _deepest(s: Dictionary, team: int, i: int) -> bool:
	var a := attack(team)
	var mine := ((s.players[i] as Dictionary).p as Vector2).y * a
	for j in (s.players as Array).size():
		var m: Dictionary = s.players[j]
		if j != i and int(m.team) == team and int(m.peer) == 0 and (m.p as Vector2).y * a < mine:
			return false
	return true


static func _support_spot(s: Dictionary, t: Dictionary, i: int, carrier: Vector2) -> Vector2:
	var pl: Dictionary = s.players[i]
	var a := attack(int(pl.team))
	var spread := float(t.ai.spread_m)
	var best := carrier
	var best_score := -INF
	for c: Vector2 in [Vector2(-spread, 3.5), Vector2(spread, 3.5), Vector2(-spread, 7.0), Vector2(spread, 7.0), Vector2(0, 6.0)]:
		var spot := _clamp_court(t, carrier + Vector2(c.x, c.y * a), 1.0)
		var score := minf(_nearest_opp(s, int(pl.team), spot), 5.0) - spot.distance_to(pl.p) * 0.15
		if _lane_clear(s, int(pl.team), carrier, spot, float(t.ai.pass_lane_m)):
			score += 2.0
		if score > best_score:
			best_score = score
			best = spot
	return best


static func _mark_target(s: Dictionary, team: int, p: Vector2) -> Vector2:
	var best := INF
	var at := Vector2.INF
	for pl: Dictionary in s.players:
		if int(pl.team) != team and (pl.p as Vector2).distance_to(p) < best:
			best = (pl.p as Vector2).distance_to(p)
			at = pl.p
	return at


static func _clamp_court(t: Dictionary, p: Vector2, margin: float) -> Vector2:
	var hw := float(t.court.width) * 0.5 - margin
	var hl := float(t.court.length) * 0.5 - margin
	return Vector2(clampf(p.x, -hw, hw), clampf(p.y, -hl, hl))
