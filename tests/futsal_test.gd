# FutsalTest — D-198 / D-206 checks of FutsalRules with no scene: a rolling ball stops; the boards bounce it back; a shot
# into the goal mouth scores and one over the bar doesn't; a pass goes exactly where it's aimed (no assist) and the
# charge sets its pace; close control keeps the ball at a walking player's feet through a turn; first touch traps
# when walking and lets it run when sprinting; a tackle from the front can win the ball, a dodge beats it; a slide
# tackle takes the ball and leaves the slider down; knock-on, feint, stamina (sprint to tired and back), the clock
# (full time / golden goal); then AI-vs-AI matches (seeded) are played to the end at 60 Hz: each must finish with
# real play (kicks, passes, possession changes), and the step cost is timed. Writes tests/_look/futsal_test.txt.
# Depends on: FutsalRules.
extends Node

var out := PackedStringArray()
var fails := 0


func _ready() -> void:
	var t := FutsalRules.tuning()
	var rng := RandomNumberGenerator.new()
	rng.seed = 198
	# 1. rolling ball stops
	var s := FutsalRules.new_state(t)
	s.phase = "play"
	s.ball_v = Vector3(6.0, 0, 0)
	for i in 600:
		FutsalRules._ball_physics(s, t, 1.0 / 60.0)
	_ok((s.ball_v as Vector3).length() < 0.01, "a ball rolled at 6 m/s stops within 10 s (%.2f m/s left)" % (s.ball_v as Vector3).length())
	# 2. board bounce
	s = FutsalRules.new_state(t)
	s.phase = "play"
	s.ball_p = Vector3(5.0, 0.101, 3.0)
	s.ball_v = Vector3(10.0, 0, 0)
	for i in 120:
		FutsalRules._ball_physics(s, t, 1.0 / 60.0)
	_ok((s.ball_v as Vector3).x < 0.0 and absf((s.ball_p as Vector3).x) <= float(t.court.width) * 0.5, "the side board sends the ball back (vx %.2f)" % (s.ball_v as Vector3).x)
	# 3. shot scores / over the bar doesn't
	for case: Array in [[Vector3(0.12, 0.12, 1.0), true], [Vector3(0.0, 0.5, 1.0), false]]:
		s = FutsalRules.new_state(t)
		s.phase = "play"
		for j in range(1, 6):  # everyone else stands still out of the way (as "humans", so no AI moves them)
			(s.players[j] as Dictionary).peer = 99
			(s.players[j] as Dictionary).p = Vector2(-6.5, -12.0 + j)
		var pl: Dictionary = s.players[0]
		pl.peer = 99
		pl.p = Vector2(0, 15.0)
		s.ball_p = Vector3(0, 0.101, 15.4)
		var aim: Vector3 = (case[0] as Vector3).normalized()
		var kicked := FutsalRules.kick(s, t, 0, "shot", 0.6, aim, rng)
		var scored := false
		for i in 240:
			FutsalRules.step(s, t, 1.0 / 60.0, rng)
			for e: Array in s.events:
				if str(e[0]) == "goal":
					scored = true
			if scored:
				break
		_ok(kicked and scored == bool(case[1]), "shot aimed %s: kicked %s, scored %s (want %s)" % [case[0], kicked, scored, case[1]])
	# 4. a pass goes exactly where it's aimed, the charge sets its pace
	var speeds: Array = []
	var worst := 0.0
	for ch: float in [0.0, 1.0]:
		s = _lone(t)
		(s.players[1] as Dictionary).p = Vector2(6, 6)  # a teammate off the aim line: no assist pulls it there
		s.ball_p = Vector3(0, 0.101, 0.4)
		FutsalRules.kick(s, t, 0, "pass", ch, Vector3(0.0, 0, 1.0), rng)
		var v: Vector3 = s.ball_v
		worst = maxf(worst, absf(rad_to_deg(Vector2(v.x, v.z).angle_to(Vector2(0, 1)))))
		speeds.append(v.length())
	_ok(worst < 1.5 and float(speeds[1]) > float(speeds[0]) * 2.5, "passes go where aimed (worst %.2f deg off), tap %.1f m/s vs full %.1f m/s" % [worst, speeds[0], speeds[1]])
	# 4b. close control through a 90 degree turn
	s = _lone(t)
	var me: Dictionary = s.players[0]
	me.p = Vector2(0, -6)
	me.v = Vector2(0, 3)
	me.face = Vector2(0, 1)
	s.ball_p = Vector3(0, 0.101, -5.5)
	s.owner = 0
	var gap_max := 0.0
	for i in 150:
		if i == 90:
			me.v = Vector2(3, 0)
			me.face = Vector2(1, 0)
		me.p = (me.p as Vector2) + (me.v as Vector2) / 60.0
		FutsalRules.step(s, t, 1.0 / 60.0, rng)
		var bp := Vector2((s.ball_p as Vector3).x, (s.ball_p as Vector3).z)
		gap_max = maxf(gap_max, bp.distance_to(me.p))
	var rel := Vector2((s.ball_p as Vector3).x, (s.ball_p as Vector3).z) - (me.p as Vector2)
	_ok(int(s.owner) == 0 and gap_max < 1.0 and rel.dot(Vector2(1, 0)) > 0.3, "close control: ball kept (gap max %.2f m), ahead after the turn (%.2f m)" % [gap_max, rel.dot(Vector2(1, 0))])
	# 4c. first touch: trap when walking, let it run when sprinting
	var after: Array = []
	for sprint: bool in [false, true]:
		s = _lone(t)
		me = s.players[0]
		me.p = Vector2(0, 0)
		me.v = Vector2(0, 5.2) if sprint else Vector2(0, 1.0)
		me.face = Vector2(0, 1)
		me.sprint = sprint
		s.ball_p = Vector3(0, 0.101, 2.0)
		s.ball_v = Vector3(0, 0, -2.0)
		for i in 30:
			me.p = (me.p as Vector2) + (me.v as Vector2) / 60.0
			FutsalRules.step(s, t, 1.0 / 60.0, rng)
		after.append((s.ball_v as Vector3).z)
	_ok(absf(float(after[0]) - 1.0) < 1.5 and float(after[1]) > 5.0, "first touch: walking traps it (ball %.1f m/s), sprinting lets it run (%.1f m/s)" % [after[0], after[1]])
	# 4d. D-209 a pass off the side board finds the teammate when the straight lane is blocked
	s = _lone(t)
	(s.players[1] as Dictionary).p = Vector2(0, 8)
	(s.players[3] as Dictionary).p = Vector2(0, 4)  # an opponent in the way
	s.ball_p = Vector3(0, 0.101, 0.4)
	var wp := FutsalRules._wall_pass(s, t, 0)
	var closest := INF
	if not wp.is_empty():
		var to_w: Vector2 = (wp[1] as Vector2) - Vector2(0, 0.4)
		FutsalRules.kick(s, t, 0, "pass", FutsalRules.pass_charge(t, float(wp[2]) * float(t.ai.wall_pass_extra)), Vector3(to_w.x, 0, to_w.y).normalized(), rng)
		for i in 240:
			FutsalRules.fly_ball(s, t, 1.0 / 60.0)
			closest = minf(closest, Vector2((s.ball_p as Vector3).x, (s.ball_p as Vector3).z).distance_to(Vector2(0, 8)))
	_ok(not wp.is_empty() and closest < 1.5, "wall pass: found %s, ball passes %.2f m from the teammate" % [not wp.is_empty(), closest])
	# 5. tackles from the front win sometimes, from behind less
	var wins := [0, 0]
	for side in 2:
		for k in 200:
			s = FutsalRules.new_state(t)
			s.phase = "play"
			var carrier: Dictionary = s.players[3]
			carrier.p = Vector2(0, 0)
			carrier.v = Vector2(0, -3)
			carrier.face = Vector2(0, -1)
			s.owner = 3
			s.ball_p = Vector3(0, 0.101, -0.4)
			(s.players[0] as Dictionary).p = Vector2(0, -1.2) if side == 0 else Vector2(0, 1.2)
			if FutsalRules.tackle(s, t, 0, rng) == "won":
				wins[side] += 1
	_ok(wins[0] > wins[1] and wins[0] > 80, "tackles won from the front %d / 200, from behind %d / 200" % [wins[0], wins[1]])
	# 5b. a dodge beats the tackle
	s = FutsalRules.new_state(t)
	s.phase = "play"
	(s.players[3] as Dictionary).p = Vector2(0, 0)
	s.owner = 3
	s.ball_p = Vector3(0, 0.101, -0.4)
	(s.players[0] as Dictionary).p = Vector2(0, -1.2)
	FutsalRules.dodge(s, t, 3)
	_ok(FutsalRules.tackle(s, t, 0, rng) == "missed", "a dodging carrier beats the tackle")
	# 5c. slide tackle takes the ball, the slider is down after
	s = _lone(t)
	var carrier2: Dictionary = s.players[3]
	carrier2.peer = 99
	carrier2.p = Vector2(0, 0)
	s.owner = 3
	s.ball_p = Vector3(0, 0.101, -0.45)
	me = s.players[0]
	me.p = Vector2(0, -3.0)
	FutsalRules.slide(s, t, 0, Vector2(0, 1))
	var won := false
	for i in 40:
		me.p = (me.p as Vector2) + Vector2(0, 7.0) / 60.0
		FutsalRules.step(s, t, 1.0 / 60.0, rng)
		for e: Array in s.events:
			won = won or str(e[0]) == "slide_won"
	_ok(won and int(s.owner) != 3 and float(me.stun) > 0.0, "slide tackle wins the ball (%s), slider down after (stun %.2f)" % [won, float(me.stun)])
	# 5d. knock-on, feint
	s = _lone(t)
	s.owner = 0
	s.ball_p = Vector3(0, 0.101, 0.4)
	var kn := FutsalRules.knock(s, t, 0, Vector2(0, 1))
	_ok(kn and (s.ball_v as Vector3).z > 9.0 and int(s.owner) == -1, "knock-on pushes the ball ahead (%.1f m/s)" % (s.ball_v as Vector3).z)
	s = FutsalRules.new_state(t)
	s.phase = "play"
	(s.players[0] as Dictionary).peer = 99
	(s.players[0] as Dictionary).p = Vector2(0, 0)
	(s.players[3] as Dictionary).p = Vector2(0, 2)
	FutsalRules.feint(s, t, 0)
	_ok(float((s.players[3] as Dictionary).fooled) > 0.0, "a feint wrong-foots the AI defender near by")
	# 5e. stamina: sprint until tired, then it comes back
	s = _lone(t)
	me = s.players[0]
	me.v = Vector2(0, 6)
	me.sprint = true
	var tired_at := -1.0
	for i in 900:
		FutsalRules._stamina(s, t, 1.0 / 60.0)
		if bool(me.tired) and tired_at < 0.0:
			tired_at = i / 60.0
	me.sprint = false
	me.v = Vector2.ZERO
	for i in 300:
		FutsalRules._stamina(s, t, 1.0 / 60.0)
	_ok(tired_at > 4.0 and tired_at < 12.0 and not bool(me.tired), "stamina: tired after %.1f s of sprinting, recovered after 5 s rest (%.2f)" % [tired_at, float(me.st)])
	# 5f. clock: level at full time = golden goal, the next goal ends it
	s = _lone(t)
	s.clock = 0.01
	FutsalRules.step(s, t, 1.0 / 60.0, rng)
	var golden := bool(s.golden) and str(s.phase) == "play"
	FutsalRules._score(s, t, 1)
	_ok(golden and str(s.phase) == "over" and int(s.winner) == 1, "full time level -> golden goal (%s), next goal wins (%s, winner %d)" % [golden, s.phase, int(s.winner)])
	# 6. AI v AI matches
	var total_us := 0
	var steps_n := 0
	for m in 3:
		s = FutsalRules.new_state(t)
		rng.seed = 1000 + m
		FutsalRules.start_match(s, t, m % 2)
		var counts := {}
		var time := 0.0
		var owner_changes := 0
		var last_owner := -1
		while time < 900.0:
			var t0 := Time.get_ticks_usec()
			FutsalRules.step(s, t, 1.0 / 60.0, rng)
			total_us += Time.get_ticks_usec() - t0
			steps_n += 1
			time += 1.0 / 60.0
			for e: Array in s.events:
				counts[str(e[0])] = int(counts.get(str(e[0]), 0)) + 1
			if int(s.owner) >= 0 and int(s.owner) != last_owner:
				owner_changes += 1
				last_owner = int(s.owner)
			if str(s.phase) == "wait" and int(s.winner) >= 0:
				break
		var finished := int(s.winner) >= 0
		_ok(finished and int(counts.get("pass", 0)) > 5 and int(counts.get("shot", 0)) >= int(s.score[0]) + int(s.score[1]) - 2,
			"AI match %d (want: finished, real passing, goals mostly from shots): %s %d-%d in %.0f s game time%s; shots %d, passes %d, lobs %d, tackles %d (won by steal %d), slides %d (won %d), dodges %d, knocks %d, wall passes %d, posts %d, possession changes %d, stuck resets %d" % [
			m, "finished" if finished else "NOT finished", int(s.score[0]), int(s.score[1]), time,
			" (golden goal)" if bool(s.golden) else "", int(counts.get("shot", 0)),
			int(counts.get("pass", 0)), int(counts.get("lob", 0)), int(counts.get("tackle", 0)), int(counts.get("steal", 0)),
			int(counts.get("slide", 0)), int(counts.get("slide_won", 0)), int(counts.get("dodge", 0)), int(counts.get("knock", 0)), int(counts.get("wall_pass", 0)),
			int(counts.get("post", 0)), owner_changes, int(counts.get("drop", 0))])
	out.append("step cost: %.1f us average over %d steps" % [float(total_us) / maxf(steps_n, 1), steps_n])
	out.append("RESULT: %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	FileAccess.open("res://tests/_look/futsal_test.txt", FileAccess.WRITE).store_string("\n".join(out) + "\n")
	print("\n".join(out))
	get_tree().quit()


# A state in play with player 0 a still "human" at the centre and everyone else far out of the way.
func _lone(t: Dictionary) -> Dictionary:
	var s := FutsalRules.new_state(t)
	s.phase = "play"
	for j in 6:
		var pl: Dictionary = s.players[j]
		pl.peer = 99
		pl.p = Vector2(-8.0, -16.0 + j) if j > 0 else Vector2.ZERO
	return s


func _ok(cond: bool, what: String) -> void:
	out.append(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1
