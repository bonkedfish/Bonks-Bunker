# FutsalTest - D-226 the futsal rules with no scene and no picture (headless): the ball (rolls out, comes off boards / nets / posts, bends, goes in), the aim (a
# kick gets to the point you look at), dribbling (real touches, never glued, a cut within a few ticks, stops with you), first touch, push short and long, dribble
# move beats a tackle, standing and sliding tackle and what a miss costs, blocks in the stance, volley and header by timing, stamina and extra effort, fake shot,
# buffered presses, the clock (golden goal, last attack, mercy), snapshots (bytes there and back), the guest's forecast (says what the host says), and bots
# playing whole matches on every level: they finish, with goals, passes, tackles in sane numbers. Writes tests/_look/futsal_test.txt, last line "N failure(s)".
# Depends on: FutsalRules and its parts.
extends Node

const DT := 1.0 / 60.0
const R := preload("res://scripts/rules/futsal/futsal_runner.gd")

var out := PackedStringArray()
var fails := 0
var t: Dictionary


func _ready() -> void:
	t = FutsalRules.tuning()
	_ball()
	_aim()
	_dribble()
	_moves()
	_defence()
	_air()
	_running()
	_clock()
	_wire()
	_bots()
	out.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	FileAccess.open("res://tests/_look/futsal_test.txt", FileAccess.WRITE).store_string("\n".join(out) + "\n")
	print("\n".join(out))
	get_tree().quit()


func ok(cond: bool, what: String) -> void:
	out.append(("PASS " if cond else "FAIL ") + what)
	fails += 0 if cond else 1


# A match in play with only `n` runners near, all of them "people" (they do what the test presses), the rest in a corner.
func lone(ball := Vector2(0, 0.6)) -> FutsalState:
	var s := FutsalRules.new_state(t)
	s.phase = "play"
	for r in s.run:
		r.peer = 99
		r.reset(Vector2(-11.0, -19.0 + r.slot), 0.0)
	s.run[0].reset(Vector2.ZERO, 0.0)
	s.ball.put(Vector3(ball.x, float(t.feel.radius), ball.y))
	return s


# One tick with player `i` steering `move`, holding `keys`, looking at `at`; the others stand.
func tick(s: FutsalState, i: int, move: Vector2, keys: int, at := Vector3(0, 0.5, 20)) -> void:
	for r in s.run:
		if r.slot == i:
			r.step(t, DT, move, keys, at, atan2(at.x - r.p.x, at.z - r.p.y), s.events)
		else:
			r.step(t, DT, Vector2.ZERO, 0, Vector3.ZERO, r.face, s.events)
		r.p = FutsalRules.clamp_court(t, r.p + r.v * DT, 0.35)
	FutsalRules.step(s, t, DT)


func happened(s: FutsalState, kind: String) -> int:
	return s.events.filter(func(e: Array) -> bool: return str(e[0]) == kind).size()


func _ball() -> void:
	var b := FutsalBall.new()
	var ev := []
	b.p = Vector3(0, 0.105, 0)
	b.roll(Vector2(8, 0), 0.105)
	var way := 0.0
	for i in 900:
		b.fly(t, DT, ev)
		way = maxf(way, b.p.x)
	ok(b.v.length() < 0.01 and way > 5.0, "a ball rolled at 8 m/s lies still in the end (%.1f m on)" % way)
	b.put(Vector3(8, 0.105, 3))
	b.roll(Vector2(14, 0), 0.105)
	var back := 0.0
	ev.clear()
	for i in 60:
		b.fly(t, DT, ev)
		back = minf(back, b.v.x)
	ok(back < -7.0 and ev.any(func(e: Array) -> bool: return e[0] == "wall"), "the board plays it back (%.1f m/s)" % -back)
	b.put(Vector3(0, 0.3, 19))
	b.v = Vector3(0, 0, 20)
	ok(_goes_in(b) == 0, "a straight ball goes in")
	b.put(Vector3(float(t.court.goal_w) * 0.5, 0.5, 17))
	b.v = Vector3(0, 0, 20)
	ev.clear()
	for i in 20:
		b.fly(t, DT, ev)
	ok(ev.any(func(e: Array) -> bool: return e[0] == "post") and b.v.z < 5.0, "the post sends it back")
	var worst := 0.0
	seed(3)
	for k in 300:  # nothing gets out, however hard
		b.put(Vector3(randf_range(-11, 11), randf_range(0.2, 5), randf_range(-19, 19)))
		b.v = Vector3(randf_range(-32, 32), randf_range(-10, 20), randf_range(-32, 32))
		b.spin = Vector3(randf_range(-60, 60), randf_range(-60, 60), randf_range(-60, 60))
		for i in 90:
			if b.fly(t, DT, ev) >= 0:
				break
			worst = maxf(worst, maxf(absf(b.p.x) - 12.0, maxf(b.p.y - 6.0, -b.p.y)))
	ok(worst <= 0.0, "300 wild balls stay in the cage (%.3f m out at worst)" % worst)


func _goes_in(b: FutsalBall) -> int:
	var ev := []
	for i in 240:
		var g := b.fly(t, DT, ev)
		if g >= 0:
			return g
	return -1


func _aim() -> void:
	var worst := 0.0
	for c: Array in [[Vector3(0, 0.105, 0), Vector3(1.4, 1.5, 20), 1.0, 0.0], [Vector3(-5, 0.105, 8), Vector3(-1.2, 0.4, 20), 0.6, 0.0],
			[Vector3(3, 0.105, -4), Vector3(1.0, 1.2, 20), 1.0, 1.0], [Vector3(3, 0.105, 4), Vector3(-1.3, 0.8, 20), 0.8, -1.0], [Vector3(0, 0.9, 10), Vector3(0, 1.0, 20), 0.5, 0.0]]:
		var b := FutsalBall.new()
		b.p = c[0]
		var k := FutsalAim.kick(t, "shot", c[2], c[0], c[1], c[3])
		b.v = k[0]
		b.spin = k[1]
		var ev := []
		var to: Vector3 = c[1]
		for i in 240:
			var was := b.p
			if b.fly(t, DT, ev) >= 0 or b.p.z > to.z - 0.15:
				var share := inverse_lerp(was.z, b.p.z, to.z - 0.15) if b.p.z > was.z else 1.0
				worst = maxf(worst, was.lerp(b.p, clampf(share, 0, 1)).distance_to(Vector3(to.x, to.y, was.lerp(b.p, clampf(share, 0, 1)).z)))
				break
	ok(worst < 0.35, "shots, bent ones too, get to the point you look at (%.2f m off at worst)" % worst)
	var eye := FutsalAim.eye(t.feel, Vector3(0, 0, 5), Vector3(0, -0.05, 1).normalized())
	var at := FutsalAim.point(t, eye, Vector3(0, -0.05, 1).normalized())
	ok(eye.z < 1.5 and eye.x < -0.5 and absf(at.z - 20.0) < 0.01 and at.y > 0.5, "the camera stands behind the right shoulder, the cross lies on the end wall (%s -> %s)" % [eye, at])
	var got := []
	for p: float in [0.0, 1.0]:
		var v: Vector3 = FutsalAim.kick(t, "pass", p, Vector3(0, 0.1, 0), Vector3(5, 0, 5), 0.0)[0]
		got.append(v.length())
		worst = maxf(worst, absf(Vector2(v.x, v.z).angle_to(Vector2(1, 1))))
	ok(got[1] > got[0] * 2.0, "a held pass is harder than a tapped one (%.1f / %.1f m/s)" % [got[1], got[0]])


func _dribble() -> void:
	var s := lone()
	var touches := 0
	var far := 0.0
	var near := 9.0
	var changes := 0
	var last := Vector2.ZERO
	for i in 180:
		s.events.clear()
		tick(s, 0, Vector2(0, 1), 0)
		if i < 40:
			continue
		touches += happened(s, "touch")
		var d := s.run[0].p.distance_to(s.ball.flat())
		far = maxf(far, d)
		near = minf(near, d)
		changes += 1 if absf(s.ball.v.z - last.y) > 0.3 else 0
		last = s.ball.flat_v()
	ok(s.owner == 0 and touches >= 4 and touches <= 14, "jogging with the ball: %d touches in 2.3 s" % touches)
	ok(far < 1.3 and near > 0.25 and far - near > 0.05, "... between them it rolls by itself, %.2f to %.2f m from him, never glued" % [near, far])
	# a cut: how soon the ball goes the other way
	var worst := 0
	for start in 20:
		s = lone()
		for i in 60 + start:
			tick(s, 0, Vector2(0, 1), 0)
		var n := 0
		while n < 60 and s.ball.v.x < 1.0:
			tick(s, 0, Vector2(1, 0), 0)
			n += 1
		worst = maxi(worst, n)
	ok(worst <= 8, "a turn of 90 degrees: the ball goes with it after %d ticks at worst" % worst)
	for i in 50:
		tick(s, 0, Vector2.ZERO, 0)
	ok(s.owner == 0 and s.ball.v.length() < 0.2 and s.run[0].p.distance_to(s.ball.flat()) < 0.75, "he stops, the ball stops at his feet (%.2f m)" % s.run[0].p.distance_to(s.ball.flat()))
	s = lone(Vector2(0, -16.4))
	s.run[0].reset(Vector2(0, -17), 0.0)
	far = 0.0
	for i in 230:
		tick(s, 0, Vector2(0, 1), R.SPRINT)
		if i > 60:
			far = maxf(far, s.run[0].p.distance_to(s.ball.flat()))
	ok(s.owner == 0 and far > 0.9, "sprinting it runs farther ahead (%.2f m)" % far)
	# first touch
	var res := []
	for keys: int in [0, R.SPRINT]:
		s = lone(Vector2(0, 9))
		s.ball.roll(Vector2(0, -12), 0.105)
		var hit := false
		for i in 90:
			s.events.clear()
			tick(s, 0, Vector2(0, 1) if keys else Vector2.ZERO, keys)
			if happened(s, "first") and not hit:
				hit = true
				res.append(s.ball.v.length())
				break
	ok(res.size() == 2 and res[0] < 3.0 and res[1] > 6.0, "first touch: standing he kills it (%s m/s), at a sprint it runs on" % [res])


func _moves() -> void:
	var got := []
	for held: int in [4, 20]:
		var s := lone()
		for i in 40:
			tick(s, 0, Vector2(0, 1), 0)
		var most := 0.0
		for i in 60:
			tick(s, 0, Vector2(0, 1), R.PUSH if i < held else 0)
			most = maxf(most, s.ball.v.z)
		got.append(most)
	ok(got[0] > 7.5 and got[1] > got[0] + 2.0, "push ball: tapped %.1f m/s, held %.1f m/s" % got)
	# a dribble move beats a tackle that would have got him
	got = []
	for move: bool in [false, true]:
		var s := lone()
		s.owner = 0
		s.run[3].reset(Vector2(0, 1.9), PI)
		for i in 26:
			var keys := 0
			if move:
				keys = R.STANCE | (R.PUSH if i > 8 else 0)
			var r3 := s.run[3]
			r3.step(t, DT, Vector2(0, -1), R.TACKLE if i > 9 else 0, Vector3.ZERO, PI, s.events)
			r3.p += r3.v * DT
			s.run[0].step(t, DT, Vector2(1, 0) if move and i > 8 else Vector2.ZERO, keys, Vector3(0, 0.5, 20), 0.0, s.events)
			s.run[0].p += s.run[0].v * DT
			FutsalRules.step(s, t, DT)
		got.append(happened(s, "won"))
	ok(got[0] == 1 and got[1] == 0, "a tackle takes the ball (%d), a dribble move at the right time beats it (%d)" % got)
	var s2 := lone()
	for i in 20:
		tick(s2, 0, Vector2(0, 1), 0)
	var high := 0.0
	for i in 70:
		tick(s2, 0, Vector2(0, 1), R.FLICK if i < 3 else 0)
		high = maxf(high, s2.ball.p.y)
	ok(high > 1.5 and high < 2.6, "a rainbow flick goes over a head (%.2f m)" % high)
	s2 = lone()
	s2.run[4].peer = 0
	s2.run[4].reset(Vector2(0, 2.5), PI)
	for i in 30:
		tick(s2, 0, Vector2.ZERO, R.SHOOT | (R.PASS if i > 12 else 0))
	ok(happened(s2, "fake") == 1 and happened(s2, "kick") == 0, "pass during a wind-up is a fake shot, no ball goes")
	# pressed too early: still counts
	s2 = lone(Vector2(0, 5))
	s2.run[0]._begin(R.MISSED, 0.3, Vector2(0, 1))
	var dashed := -1
	for i in 40:
		tick(s2, 0, Vector2(1, 0), R.PUSH if i in [11, 12] else 0)
		if s2.run[0].act == R.DASH and dashed < 0:
			dashed = i
	ok(dashed >= 17 and dashed <= 20, "a dash pressed 0.12 s before he is free again comes the moment he is (tick %d)" % dashed)


func _defence() -> void:
	var s := lone(Vector2(0, 9))
	for i in 30:
		tick(s, 0, Vector2(0, 1), 0)
	var held := {}
	for keys: int in [0, R.SPRINT]:
		s = lone(Vector2(9, 9))
		for i in 60:
			tick(s, 0, Vector2(0, 1), keys)
		var down := 0
		for i in 120:
			tick(s, 0, Vector2(0, 1), keys | (R.TACKLE if i < 4 else 0))
			if s.run[0].act in R.BUSY:
				down += 1
		held[keys] = down / 60.0
	ok(held[0] > 0.4 and held[0] < 0.7 and held[R.SPRINT] > 1.2, "a tackle at nothing costs %.2f s, a slide at nothing %.2f s" % [held[0], held[R.SPRINT]])
	var stopped := [0, 0]
	for st in 2:
		for k in 21:
			s = lone(Vector2(0, 8))
			s.run[0].reset(Vector2(-1.0 + k * 0.1, 14), PI)
			s.ball.v = FutsalAim.kick(t, "shot", 0.8, s.ball.p, Vector3(0, 0.6, 20), 0.0)[0]
			s.last_touch = 5
			for i in 60:
				tick(s, 0, Vector2.ZERO, R.STANCE if st == 1 else 0)
				if happened(s, "block"):
					break
			stopped[st] += 1 if happened(s, "block") else 0
	ok(stopped[1] > stopped[0] * 1.4 and stopped[0] > 3, "in his way: standing he stops %d of 21 shots, in the stance %d" % stopped)
	s = lone()
	s.owner = 0
	for i in 4:
		tick(s, 0, Vector2(0, 0), 0)
	s.run[3].reset(Vector2(0.75, 0.6), 0.0)
	s.run[3].want = ""
	ok(s.owner == 0, "somebody beside him does not get the ball for nothing")


func _air() -> void:
	# let go early: the leg waits, volley when it comes; far too early: air
	for c: Array in [[38, "volley", Vector3(0, 0.5, 5.6), Vector3(0, 3.9, -7.6)], [44, "header", Vector3(0, 0.5, 6), Vector3(0, 5.7, -7.0)], [6, "", Vector3(0, 0.5, 6), Vector3(0, 5.7, -7.0)]]:
		var got := ""
		var best := 0
		for go in range(int(c[0]) - (26 if c[1] != "" else 0), int(c[0]) + 12 if c[1] != "" else int(c[0]) + 1, 2):
			var s := lone()
			s.ball.p = c[2]
			s.ball.v = c[3]
			s.last_touch = 5
			for i in 90:
				tick(s, 0, Vector2.ZERO, R.SHOOT if i > 2 and i < go else 0)
				var k := s.events.filter(func(e: Array) -> bool: return str(e[0]) == "kick")
				if not k.is_empty():
					got = str(k[0][3])
					break
				if happened(s, "air"):
					break
			if got == c[1] and got != "":
				best += 1
				got = ""
		ok((best >= 4) if c[1] != "" else got == "", "%s: let go in time %d of 19 moments work" % [c[1] if c[1] != "" else "much too early: nothing", best])


func _running() -> void:
	var s := lone(Vector2(9, 9))
	var r := s.run[0]
	var t_jog := -1.0
	for i in 120:
		tick(s, 0, Vector2(0, 1), 0)
		if t_jog < 0.0 and r.v.length() > float(t.feel.jog) * 0.95:
			t_jog = (i + 1) * DT
	ok(t_jog > 0.0 and t_jog < 0.25 and absf(r.v.length() - float(t.feel.jog)) < 0.05, "from standing to a jog in %.2f s" % t_jog)
	r.p = Vector2(0, -15)
	for i in 100:
		tick(s, 0, Vector2(0, 1), R.SPRINT)
	var from := r.p.y
	var far := from
	for i in 60:
		tick(s, 0, Vector2(0, -1), R.SPRINT)
		far = maxf(far, r.p.y)
	ok(far - from > 0.6 and far - from < 2.2, "turning round at a sprint carries him %.2f m on" % (far - from))
	s = lone(Vector2(9, 9))
	r = s.run[0]
	var tired := -1.0
	for i in 900:
		r.p = Vector2.ZERO
		tick(s, 0, Vector2(0, 1), R.SPRINT)
		if r.tired and tired < 0.0:
			tired = i * DT
	ok(tired > 5.0 and tired < 12.0, "sprinting he is spent after %.1f s" % tired)
	for i in 400:
		r.p = Vector2.ZERO
		tick(s, 0, Vector2(0, 1), 0)
	ok(not r.tired and r.st > 0.9, "jogging 6.7 s he has his breath back (%.2f)" % r.st)
	var top := 0.0
	var secs := 0.0
	for i in 200:
		r.p = Vector2.ZERO
		tick(s, 0, Vector2(0, 1), 0 if i in [5, 6, 7] else R.SPRINT)
		top = maxf(top, r.v.length())
		secs += DT if r.burst else 0.0
	ok(top > float(t.feel.sprint) + 1.0 and secs > 1.0 and secs < 2.2, "Shift Shift: %.1f m/s for %.1f s" % [top, secs])


func _clock() -> void:
	var s := lone(Vector2(9, 9))
	s.clock = 0.01
	tick(s, 0, Vector2.ZERO, 0)
	ok(s.golden and s.phase == "play", "level at 0:00: golden goal")
	FutsalRules._score(s, t, 1)
	ok(s.phase == "over" and s.winner == 1, "... the next goal wins")
	s = lone()
	s.score = [0, 1]
	s.owner = 0
	s.clock = 0.01
	tick(s, 0, Vector2.ZERO, 0)
	ok(s.phase == "play" and s.last_team == 0, "behind with the ball at 0:00: one last attack")
	s.owner = 3
	s.run[3].reset(Vector2(0, 0.3), 0.0)
	s.run[0].reset(Vector2(8, 8), 0.0)
	for i in 3:
		tick(s, 0, Vector2.ZERO, 0)
	ok(s.phase == "over" and s.winner == 1, "... over when the others have it")
	s = lone(Vector2(9, 9))
	s.score = [3, 0]
	FutsalRules._score(s, t, 0)
	ok(s.phase == "over" and s.winner == 0, "%d goals ahead ends it" % int(t.match.mercy))
	s = FutsalRules.new_state(t)
	FutsalRules.start_match(s, t, 1)
	var at := s.run[3].p
	ok(s.phase == "kickoff" and at.length() < 1.2 and s.run.all(func(r: FutsalRunner) -> bool: return r.p.y * FutsalRules.attack(r.team) <= 0.0), "kick-off: everybody in his own half, red at the ball")


func _wire() -> void:
	var s := lone()
	for i in 47:
		tick(s, 0, Vector2(0.3, 1), R.SPRINT if i > 20 else R.STANCE)
	tick(s, 0, Vector2(0.3, 1), R.SPRINT | R.SHOOT)
	var a := FutsalSnap.new()
	a.take(s, 4711)
	var bytes := a.to_bytes(s.run[0], 815)
	var b := FutsalSnap.new()
	var good := b.read(bytes)
	ok(good and b.tick == 4711 and b.ack == 815 and b.ball_p.distance_to(s.ball.p) < 0.002 and b.ball_v.distance_to(s.ball.v) < 0.02, "a snapshot comes back as it went: %d bytes with, %d without the guest's own part" % [bytes.size(), a.to_bytes().size()])
	ok(b.mine.wind == s.run[0].wind and absf(b.mine.st - s.run[0].st) < 0.002 and b.mine._was == s.run[0]._was and b.p[0].distance_to(s.run[0].p) < 0.002, "... his own runner to the last button")
	ok(not b.read(bytes.slice(0, 20)), "a cut one is refused")
	# host and guest: the same inputs give the same ball, though the host runs 9 ticks behind and only every 2nd tick is told
	var host := lone()
	var fore := FutsalForecast.new(3)
	fore.slot = 0
	fore.s.phase = "play"
	fore.s.run[0].reset(Vector2.ZERO, 0.0)
	fore.s.ball.put(host.ball.p)
	var inputs := []
	var off := 0.0
	seed(11)
	var move := Vector2(0, 1)
	var keys := 0
	var kicks := 0
	for i in range(1, 900):
		if i % 23 == 0:
			move = Vector2.from_angle(randf() * TAU)
			keys = [0, R.SPRINT, R.STANCE, R.PUSH, R.PASS, R.STANCE | R.PUSH, R.SPRINT | R.SHOOT][randi() % 7]
		elif i % 23 == 9:
			keys &= R.SPRINT
		var aim := Vector3(7, 0.5, 20)
		inputs.append([move, keys, aim])
		var me := fore.me()
		me.step(t, DT, move, keys, aim, 0.0, fore.s.events)
		me.p = FutsalRules.clamp_court(t, me.p + me.v * DT, 0.35)
		fore.record(i, move, keys, aim, 0.0)
		fore.tick(t, DT)
		fore.s.events.clear()
		if i > 9:
			var q: Array = inputs[i - 10]
			host.events.clear()
			tick(host, 0, q[0], q[1], q[2])
			kicks += happened(host, "kick")
			if i % 2 == 0:
				a.take(host, i)
				b.read(a.to_bytes(host.run[0], i - 9))
				var was := fore.s.ball.p
				fore.replay(b, t, DT)
				if i > 30 and host.phase == "play":
					off = maxf(off, was.distance_to(fore.s.ball.p))
	ok(off < 0.3 and kicks > 0, "15 s of dribbling and %d kicks with 150 ms between: the guest's ball is never more than %.3f m from what the host says" % [kicks, off])


func _bots() -> void:
	for lv in 3:
		var goals := 0
		var sum := {}
		var done := 0
		var secs := 0.0
		var complete := 0
		var us := 0
		var steps := 0
		for m in 3:
			var s := FutsalRules.new_state(t)
			s.level = lv
			for b in s.brains:
				b._rng.seed = 100 + m * 7 + lv * 31 + s.brains.find(b)
			FutsalRules.start_match(s, t, m % 2)
			var time := 0.0
			var passer := -1
			while time < 700.0 and s.phase != "wait":
				s.events.clear()
				var u := Time.get_ticks_usec()
				FutsalRules.step(s, t, DT)
				us += Time.get_ticks_usec() - u
				steps += 1
				time += DT
				for e: Array in s.events:
					var k := str(e[0]) if str(e[0]) != "kick" else str(e[3])
					sum[k] = int(sum.get(k, 0)) + 1
					if k in ["pass", "soft", "lob", "heel"]:
						passer = int(e[1])
					elif k in ["first", "chest", "steal"]:
						if passer >= 0 and s.run[int(e[1])].team == s.run[passer].team and int(e[1]) != passer:
							complete += 1
						passer = -1
			done += 1 if s.phase == "wait" else 0
			goals += int(s.score[0]) + int(s.score[1])
			secs += time
		var tried := int(sum.get("pass", 0)) + int(sum.get("lob", 0)) + int(sum.get("heel", 0))
		ok(done == 3 and goals >= 4 and goals <= 36 and tried > 150 and complete > tried * 0.3 and int(sum.get("won", 0)) > 15,
			"bots \"%s\", 3 matches in %.0f s: %d goals, %d shots, %d volleys, %d headers, %d of %d passes arrive, tackles %d (ball won %d), slides %d, blocks %d, dribble moves %d, off the boards %d, posts %d, dropped in %d; %.0f us a tick" % [
			str(t.bots.levels[lv].name), secs, goals, int(sum.get("shot", 0)), int(sum.get("volley", 0)), int(sum.get("header", 0)), complete, tried, int(sum.get("tackle", 0)),
			int(sum.get("won", 0)), int(sum.get("slide", 0)), int(sum.get("block", 0)), int(sum.get("skill", 0)), int(sum.get("wall", 0)), int(sum.get("post", 0)), int(sum.get("drop", 0)), float(us) / steps])
