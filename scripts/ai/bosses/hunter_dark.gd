# HunterDark - phase 2 of Hunter's fight (D-218, host): the lights are out. He walks his round behind a torch, whistling, and talks over
# the PA; whoever stands in the beam, runs close by or shows a light is noticed ("spot": he stops, the beam snaps over, a word), then he
# comes with the bat. After two blows or a lost trail he puts the torch out and turns up somewhere else. Light back on (breaker or
# backup): he is blinded for a moment and takes more damage, fights in the open for a while, then walks to the breaker and pulls it again.
# Depends on: HunterMind, HunterFightRules.
class_name HunterDark
extends HunterMind

enum Do { PROWL, SPOT, RUSH, SWING, GONE, BLIND, LIT, PULL }

var doing := Do.PROWL
var target: Node3D
var _d: Dictionary
var _time := 0.0
var _seen_for := 0.0
var _bored := 0.0
var _whistle := 0.0
var _pa := 4.0
var _hits := 0
var _swings := 0
var _lit := 0.0
var _pull := 0.0
var _speeds := {}   # player -> [last place, m/s]


func _init(fight: DetentionFight) -> void:
	super(fight)
	_d = t.dark
	_round()
	f.set_beam(true)


func step(delta: float) -> void:
	_time += delta
	_clock_speeds(delta)
	if f.power >= 1.0 and doing != Do.BLIND:
		_lit -= delta
	match doing:
		Do.PROWL:
			_sounds(delta)
			speed = float(_d.prowl_speed)
			if walk(delta):
				_round()
			_bored += delta
			_look(delta)
			if doing == Do.PROWL and _bored > float(_d.bored_s):
				_bored = 0.0
				var p := nearest()
				if p:
					go_to(f.flat(p.global_position))
		Do.SPOT:
			_move(Vector2.ZERO, delta)
			if not _alive(target):
				_round()
			else:
				face(f.flat(target.global_position), delta, 7.0)
				if _time > float(_d.spot_s):
					_swings = 0
					_hits = 0
					_do(Do.RUSH)
		Do.RUSH, Do.LIT:
			_chase(delta)
		Do.SWING:
			if step_swing(delta, target):
				_hits += mini(_landed, 1)
				_swings += 1
				_time = 0.0
			elif not swinging() and _time > float(_d.swing.rest_s) * f.tempo():
				if f.power >= 1.0:
					_do(Do.LIT)
				elif _hits >= int(_d.hits_per_chase) or _swings >= int(_d.hits_per_chase) + 1:
					_vanish()
				else:
					_do(Do.RUSH)
			elif not swinging():
				_move(Vector2.ZERO, delta)
		Do.GONE:
			speed = float(_d.away_speed)
			var there := walk(delta)
			if there or _time > 7.0:
				if _time > float(_d.gone_s):
					f.set_beam(true)
					_round()
			elif _time > float(_d.gone_s) * 2.0 and not f.beam:
				f.set_beam(true)
		Do.BLIND:
			_move(Vector2.ZERO, delta)
			if _time > float(_d.blind_s):
				f.boss.health.damage_mult = 1.0
				_lit = float(_d.lit_s)
				_do(Do.LIT)
		Do.PULL:
			_pull_breaker(delta)


# The breaker or the backup: DetentionFight calls this.
func lights_on() -> void:
	_blow = {}
	stop()
	f.boss.health.damage_mult = float(t.exposed_mult)
	f.fx("stun", pos(), Vector3.ZERO, float(_d.blind_s))
	f.say("light")
	_do(Do.BLIND)


func _do(what: Do) -> void:
	doing = what
	_time = 0.0


# The next place on his round: often one near somebody, so he finds you in the end.
func _round() -> void:
	var list: Array = f.gym.patrol
	var pick: Array = list[randi() % list.size()]
	if randf() < 0.55 and not f.here.is_empty():
		var p := f.flat(f.here[randi() % f.here.size()].global_position)
		for a: Array in list:
			if p.distance_to(Vector2(a[0], a[1])) < p.distance_to(Vector2(pick[0], pick[1])) and at().distance_to(Vector2(a[0], a[1])) > 2.0:
				pick = a
	go_to(Vector2(pick[0], pick[1]))
	_seen_for = 0.0
	_do(Do.PROWL)


func _look(delta: float) -> void:
	var found: Node3D = null
	for p in f.here:
		var torch := p.get_node_or_null("Flashlight")
		if HunterFightRules.notices(at(), facing(), f.flat(p.global_position), f.sees(eye(), chest(p)), float(_speeds.get(p, [0, 0.0])[1]),
				"net_crouched" in p and p.net_crouched, torch != null and bool(torch.on), _d):
			found = p
	if found == null:
		_seen_for = maxf(_seen_for - delta, 0.0)
		return
	_seen_for += delta
	if _seen_for >= float(_d.notice_s):
		target = found
		_bored = 0.0
		stop()
		f.fx("spot", pos(), chest(target), float(_d.spot_s), target.peer_id)
		f.say("spot")
		_do(Do.SPOT)


func _chase(delta: float) -> void:
	if doing == Do.LIT:
		target = nearest()
		if _lit <= 0.0:
			f.say("again")
			_pull = 0.0
			go_to(Vector2(f.gym.breaker.stand[0], f.gym.breaker.stand[1]))
			_do(Do.PULL)
			return
	elif _time > float(_d.chase_s):
		_vanish()
		return
	if not _alive(target):
		if doing == Do.RUSH:
			_vanish()
		else:
			_move(Vector2.ZERO, delta)
		return
	speed = float(_d.rush_speed)
	var to := f.flat(target.global_position)
	if to.distance_to(at()) < float(_d.swing.reach) - 0.6 and f.sees(eye(), chest(target)):
		stop()
		swing(_d.swing)
		_do(Do.SWING)
		return
	if _goal == Vector2.INF or _goal.distance_to(to) > 0.7:
		_goal = to
	walk(delta)


# Torch out, away from everybody.
func _vanish() -> void:
	f.set_beam(false)
	f.fx("torch_out", pos())
	var best := Vector2.INF
	var best_d := 0.0
	for a: Array in f.gym.patrol:
		var p := Vector2(a[0], a[1])
		var near := INF
		for q in f.here:
			near = minf(near, f.flat(q.global_position).distance_to(p))
		near = minf(near, 30.0) + randf() * 8.0
		if near > best_d and p.distance_to(at()) > float(_d.gone_min_m) * 0.7:
			best_d = near
			best = p
	go_to(best if best != Vector2.INF else f.centre())
	_do(Do.GONE)


# He walks there in the open and holds the lever for pull_s: hurting him enough on the way does not stop him, being in his way does not either.
func _pull_breaker(delta: float) -> void:
	speed = float(_d.rush_speed)
	if not walk(delta) and _time < 14.0:
		return
	if _pull == 0.0:
		f.fx("flicker", Vector3.ZERO, Vector3.ZERO, float(_d.pull_s))
	_pull += delta
	face(at() + Vector2.RIGHT, delta)
	if _pull >= float(_d.pull_s):
		f.cut_again()
		_vanish()


# Whistling where he is, now and then a word over the PA.
func _sounds(delta: float) -> void:
	_whistle -= delta
	if _whistle <= 0.0:
		_whistle = float(_d.whistle_every_s)
		f.fx("whistle", pos())
	_pa -= delta
	if _pa <= 0.0:
		_pa = float(_d.pa_every_s)
		f.fx("pa")
		f.say("pa")


func _clock_speeds(delta: float) -> void:
	for p in f.here:
		var now := f.flat(p.global_position)
		var was: Array = _speeds.get(p, [now, 0.0])
		_speeds[p] = [now, lerpf(float(was[1]), now.distance_to(was[0]) / delta, 0.2)]


func _alive(p: Node3D) -> bool:
	return is_instance_valid(p) and not p.health.is_dead() and f.inside(p.global_position)
