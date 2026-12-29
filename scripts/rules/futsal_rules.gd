# FutsalRules - the 3v3 futsal match (D-198; D-226: as close to Rematch 3v3 as we get), pure. Court frame: x across, z along, y up, origin = centre spot on
# the turf; team 0 defends -z and attacks +z, team 1 the other way.
# step() is one host tick: the bots think (FutsalBot) and run (FutsalRunner - people's bodies have already run theirs, see FutsalMatch.drive), feet play the
# ball (FutsalTouch), the ball flies (FutsalBall), goals, clock. The clock runs match_s; level at 0:00 = next goal wins; otherwise the side with the ball
# gets a last attack (it ends when the others have the ball, 2 s after a kick nobody follows, or after last_s); `mercy` goals ahead ends it at once.
# Numbers: data/sports/futsal.json (court, match, bots, net, replay) and futsal_feel.json (everything you feel; here t.feel.<name>).
# Depends on: FutsalState, FutsalRunner, FutsalTouch, FutsalBall, FutsalBot, DataLoader.
class_name FutsalRules
extends RefCounted

const PATH := "res://data/sports/futsal.json"
const FEEL_PATH := "res://data/sports/futsal_feel.json"
const SCHEMA := {
	"note": TYPE_STRING, "court": TYPE_DICTIONARY, "match": TYPE_DICTIONARY, "bots": TYPE_DICTIONARY, "net": TYPE_DICTIONARY, "replay": TYPE_DICTIONARY,
}

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_validated(PATH, SCHEMA)
		_t.feel = read_feel(DataLoader.load_json(FEEL_PATH))
	return _t


# {"running": {"jog": [4.8, "what it does"]}} -> {"jog": 4.8}
static func read_feel(d: Dictionary) -> Dictionary:
	var out := {}
	for part: String in d:
		if d[part] is Dictionary:
			for k: String in d[part]:
				var v: Variant = d[part][k]
				if not (v is Array) or (v as Array).is_empty() or typeof(v[0]) != TYPE_FLOAT:
					push_error("FutsalRules: %s %s.%s should be [number, \"what it does\"]" % [FEEL_PATH, part, k])
					continue
				out[k] = float(v[0])
	return out


static func attack(team: int) -> float:
	return 1.0 if team == 0 else -1.0


static func goal_centre(t: Dictionary, team: int) -> Vector2:  # the goal `team` shoots at
	return Vector2(0.0, attack(team) * float(t.court.length) * 0.5)


static func new_state(t: Dictionary) -> FutsalState:
	var s := FutsalState.new(int(t.match.team_size))
	s.level = int(t.bots.start_level)
	s.clock = float(t.match.match_s)
	line_up(s, t, 0)
	s.phase = "wait"
	return s


# Where the man in `slot` stands at the kick-off of `team`. The three places go round after every goal.
static func spot(s: FutsalState, t: Dictionary, slot: int, team: int) -> Vector2:
	var n := int(t.match.team_size)
	var mine := slot / n
	var a := attack(mine)
	var turn: int = (int(s.score[0]) + int(s.score[1])) % n
	var f: Array = t.match.formation[(slot + turn) % n]
	if (slot + turn) % n == 0 and mine == team:
		return Vector2(0.0, -0.75 * a)
	return Vector2(float(f[0]) * a, float(f[1]) * a)


static func line_up(s: FutsalState, t: Dictionary, team: int) -> void:
	for r in s.run:
		r.reset(spot(s, t, r.slot, team), 0.0 if r.team == 0 else PI)
		r.st = 1.0
		r.ex = 1.0
		r.tired = false
	s.ball.put(Vector3(0, float(t.feel.radius), 0))
	s.owner = -1
	s.last_touch = -1
	s.last_pass = -1
	s.kick_team = team
	s.phase = "kickoff"
	s.timer = float(t.match.kickoff_wait)
	s.stuck_t = 0.0
	for r in s.run:
		r.ball_at = Vector2.ZERO
		r.ball_h = 0.0
		r.has = false


static func start_match(s: FutsalState, t: Dictionary, team := 0) -> void:
	s.score = [0, 0]
	s.winner = -1
	s.scorer = -1
	s.clock = float(t.match.match_s)
	s.golden = false
	s.last_team = -1
	line_up(s, t, team)


# May they run and play now? 0 = stand still, 1 = run but not play, 2 = play.
static func freedom(phase: String) -> int:
	return 2 if phase == "play" else (0 if phase == "kickoff" else 1)


static func step(s: FutsalState, t: Dictionary, dt: float) -> void:
	s.time += dt
	s.timer -= dt
	var free := freedom(s.phase)
	if s.phase != "wait":
		FutsalBot.think(s, t, dt)
		for r in s.run:
			if r.peer != 0:
				continue
			var b := s.brains[r.slot]
			if free == 0:
				r.v = Vector2.ZERO
				r.face = lerp_angle(r.face, atan2(-r.p.x, -r.p.y), 0.1)
				continue
			r.step(t, dt, b.move, b.buttons, b.aim, b.look_yaw, s.events, free < 2)
			r.p = clamp_court(t, r.p + r.v * dt, 0.35)
		FutsalTouch.shoulders(s, t.feel, dt)
	match s.phase:
		"wait":
			s.ball.fly(t, dt, s.events)
			return
		"kickoff":
			s.ball.put(Vector3(0, float(t.feel.radius), 0))
			if s.timer <= 0.0:
				s.phase = "play"
				s.events.append(["whistle", -1, 0.0])
			return
		"goal", "over":
			s.ball.fly(t, dt, s.events)
			if s.timer <= 0.0:
				if s.phase == "goal":
					line_up(s, t, 1 - s.scorer_team)
				else:
					s.phase = "wait"
				s.events.append(["reset", -1, 0.0])
			return
	_clock(s, t, dt)
	if s.phase != "play":
		return
	FutsalTouch.play(s, t)
	var scored := s.ball.fly(t, dt, s.events)
	if scored >= 0:
		_score(s, t, scored)
		return
	FutsalTouch.blocks(s, t.feel)
	s.mark_trail()
	_stuck(s, t, dt)


static func _score(s: FutsalState, t: Dictionary, team: int) -> void:
	s.score[team] = int(s.score[team]) + 1
	s.scorer = s.last_touch
	s.scorer_team = team
	s.owner = -1
	s.events.append(["goal", s.last_touch, s.ball.v.length(), team, s.last_pass])
	var ahead := absi(int(s.score[0]) - int(s.score[1]))
	if s.golden or ahead >= int(t.match.mercy) or (s.last_team >= 0 and int(s.score[0]) != int(s.score[1])):
		_full_time(s, t, team if s.golden else (0 if int(s.score[0]) > int(s.score[1]) else 1))
		return
	if s.last_team >= 0:  # level with the last kick
		s.last_team = -1
		s.golden = true
		s.events.append(["golden", -1, 0.0])
	s.phase = "goal"
	s.timer = float(t.match.goal_pause)


static func _clock(s: FutsalState, t: Dictionary, dt: float) -> void:
	if s.golden:
		return
	if s.clock > 0.0:
		s.clock = maxf(0.0, s.clock - dt)
		if s.clock > 0.0:
			return
		if int(s.score[0]) == int(s.score[1]):
			s.golden = true
			s.events.append(["golden", -1, 0.0])
			return
		s.last_team = s.run[s.owner].team if s.owner >= 0 else (s.run[s.last_touch].team if s.last_touch >= 0 else 0)
		s.last_t = 0.0
		s.events.append(["last", -1, 0.0, s.last_team])
		return
	s.last_t += dt
	var done := s.last_t > float(t.match.last_s) or (s.owner >= 0 and s.run[s.owner].team != s.last_team)
	if s.owner < 0 and s.last_touch >= 0 and s.run[s.last_touch].touch_t > 2.0:
		done = true
	if done:
		_full_time(s, t, 0 if int(s.score[0]) > int(s.score[1]) else 1)


static func _full_time(s: FutsalState, t: Dictionary, team: int) -> void:
	s.phase = "over"
	s.winner = team
	s.owner = -1
	s.timer = float(t.match.end_pause)
	s.events.append(["win", -1, 0.0, team])


# The ball lies where nobody goes: it drops in at the middle.
static func _stuck(s: FutsalState, t: Dictionary, dt: float) -> void:
	if s.owner >= 0 or s.ball.v.length() > 0.3:
		s.stuck_t = 0.0
		return
	s.stuck_t += dt
	if s.stuck_t > float(t.match.stuck_reset):
		s.stuck_t = 0.0
		s.ball.put(Vector3(0, 2.5, 0))
		s.events.append(["drop", -1, 0.0])


static func clamp_court(t: Dictionary, p: Vector2, margin: float) -> Vector2:
	var hw := float(t.court.width) * 0.5 - margin
	var hl := float(t.court.length) * 0.5 - margin
	return Vector2(clampf(p.x, -hw, hw), clampf(p.y, -hl, hl))
