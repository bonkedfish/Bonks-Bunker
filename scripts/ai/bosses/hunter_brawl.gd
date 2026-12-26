# HunterBrawl - phase 3 of Hunter's fight (D-218, host): no gun, no bat, the court on fire. Far away he throws burning dodgeballs (a ring
# on the floor shows where each comes down), at middle distance he charges along a line you see first (into something solid: he is dazed
# and takes more damage), close up three blows, the last slow and big, or a shove if he is crowded. Never grabs. Fire does not bother him.
# Depends on: HunterMind, HunterFightRules.
class_name HunterBrawl
extends HunterMind

enum Do { CLOSE_IN, COMBO, SHOVE, CHARGE_UP, CHARGE, DAZED, BALLS, REST }

var doing := Do.CLOSE_IN
var target: Node3D
var _b: Dictionary
var _time := 0.0
var _cool := {"charge": 3.0, "combo": 0.0, "shove": 2.0, "balls": 1.5}
var _step := 0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _hit := {}              # players this charge has hit
var _thrown := 0
var _flying: Array = []     # [from, to, seconds, age]
var _bark_in := 9.0


func _init(fight: DetentionFight) -> void:
	super(fight)
	_b = t.brawl


func step(delta: float) -> void:
	_time += delta
	for k: String in _cool:
		_cool[k] = float(_cool[k]) - delta / f.tempo()
	_bark_in -= delta
	if _bark_in <= 0.0:
		_bark_in = randf_range(11.0, 16.0)
		f.say("brawl")
	_fly(delta)
	match doing:
		Do.CLOSE_IN:
			_close_in(delta)
		Do.COMBO:
			if step_swing(delta, target):
				_step += 1
				if _step < (_b.combo.blows as Array).size() and _alive(target):
					swing(_b.combo.blows[_step])
				else:
					_cool.combo = float(_b.combo.cooldown_s)
					_do(Do.REST)
		Do.SHOVE:
			if step_swing(delta, target):
				_cool.shove = float(_b.shove.cooldown_s)
				_do(Do.REST)
		Do.CHARGE_UP:
			_move(Vector2.ZERO, delta)
			face(_to, delta, 12.0)
			if _time >= float(_b.charge.windup_s):
				_hit.clear()
				_do(Do.CHARGE)
		Do.CHARGE:
			_charge(delta)
		Do.DAZED:
			_move(Vector2.ZERO, delta)
			if _time > float(_b.charge.stun_s):
				f.boss.health.damage_mult = 1.0
				_do(Do.CLOSE_IN)
		Do.BALLS:
			_throw(delta)
		Do.REST:
			_move(Vector2.ZERO, delta)
			if _alive(target):
				face(f.flat(target.global_position), delta, 4.0)
			if _time > float(_b.rest_s) * f.tempo():
				_do(Do.CLOSE_IN)


func _do(what: Do) -> void:
	doing = what
	_time = 0.0


func _close_in(delta: float) -> void:
	target = nearest()
	if target == null:
		_move(Vector2.ZERO, delta)
		return
	var to := f.flat(target.global_position)
	var d := to.distance_to(at())
	var sees: bool = f.sees(eye(), chest(target))
	var c: Dictionary = _b.charge
	if d < float(_b.combo.from_m) and sees and _cool.combo <= 0.0:
		stop()
		var close := 0
		for p in f.targets():
			close += 1 if f.flat(p.global_position).distance_to(at()) < float(_b.shove.reach) else 0
		if close >= int(_b.shove.crowd) and _cool.shove <= 0.0:
			swing(_b.shove)
			_do(Do.SHOVE)
		else:
			_step = 0
			swing(_b.combo.blows[0])
			_do(Do.COMBO)
		return
	if d > float(c.from_m) and d < float(c.to_m) and sees and _cool.charge <= 0.0:
		stop()
		_from = at()
		_to = _end_of_charge(to)
		_cool.charge = float(c.cooldown_s)
		f.fx("charge", Vector3(_from.x, 0.0, _from.y), Vector3(_to.x, 0.0, _to.y), float(c.windup_s))
		_do(Do.CHARGE_UP)
		return
	if d > float(_b.balls.from_m) and _cool.balls <= 0.0:
		stop()
		_thrown = 0
		_cool.balls = float(_b.balls.cooldown_s)
		f.fx("ball_up", pos(), Vector3.ZERO, float(_b.balls.windup_s))
		_do(Do.BALLS)
		return
	speed = float(_b.run_speed) if d > 5.0 else float(_b.walk_speed)
	if d < 1.6:
		_move(Vector2.ZERO, delta)
		face(to, delta)
		return
	if _goal == Vector2.INF or _goal.distance_to(to) > 0.7:
		_goal = to
	walk(delta)


# Some way past where you stand, but not through a wall of the gym.
func _end_of_charge(to: Vector2) -> Vector2:
	var way := (to - at()).normalized()
	var r: Array = f.gym.room
	var length := at().distance_to(to) + float(_b.charge.past_m)
	var out := at() + way * length
	while length > 2.0 and (out.x < float(r[0]) + 0.5 or out.x > float(r[2]) - 0.5 or out.y < float(r[1]) + 0.5 or out.y > float(r[3]) - 0.5):
		length -= 0.5
		out = at() + way * length
	return out


func _charge(delta: float) -> void:
	var c: Dictionary = _b.charge
	var before := at()
	var way := (_to - _from).normalized()
	face(_to, delta, 12.0)
	_move(way * float(c.speed), delta)
	for p in f.targets():
		if not _hit.has(p) and HunterFightRules.in_strip(f.flat(p.global_position), before, at(), float(c.half_width)) \
				and absf(f.to_school(p.global_position).y - pos().y) < float(t.reach_up_m):
			_hit[p] = true
			f.fx("blow", pos(), Vector3.ZERO, 0.0, 1)
			f.hurt(p, float(c.damage), at(), float(c.push))
	var done := _from.distance_to(at()) >= _from.distance_to(_to) - 0.3
	if _time > 0.15 and at().distance_to(before) < float(c.speed) * delta * 0.35 and not done:  # into something solid
		var i := cover_near(at() + way * 0.9, 2.4)
		if i >= 0:
			f.hit_cover(i, 9)
		f.boss.health.damage_mult = float(t.exposed_mult)
		f.fx("stun", pos(), Vector3.ZERO, float(c.stun_s))
		_do(Do.DAZED)
	elif done or _time > 4.0:
		_do(Do.REST)


func _throw(delta: float) -> void:
	var c: Dictionary = _b.balls
	_move(Vector2.ZERO, delta)
	if _alive(target):
		face(f.flat(target.global_position), delta)
	if _time < float(c.windup_s) + float(c.gap_s) * _thrown:
		return
	if _thrown >= int(c.count):
		_do(Do.REST)
		return
	_thrown += 1
	if not _alive(target):
		return
	var from := eye() + Vector3.UP * 0.4
	var to := f.to_school(target.global_position)
	var v: Vector3 = f.school.global_basis.inverse() * target.velocity if "velocity" in target else Vector3.ZERO
	var s := HunterFightRules.ball_seconds(from, to, float(c.speed))
	to += Vector3(v.x, 0.0, v.z) * s * float(c.lead) * (0.0 if _thrown == 1 else 1.0)
	s = HunterFightRules.ball_seconds(from, to, float(c.speed))
	_flying.append([from, to, s, 0.0])
	f.fx("ball", from, to, s)


func _fly(delta: float) -> void:
	var c: Dictionary = _b.balls
	for i in range(_flying.size() - 1, -1, -1):
		var b: Array = _flying[i]
		b[3] = float(b[3]) + delta
		if float(b[3]) < float(b[2]):
			continue
		_flying.remove_at(i)
		var to: Vector3 = b[1]
		for p in f.targets():
			var q := f.to_school(p.global_position)
			if q.distance_to(to) <= float(c.radius) and f.sees(to + Vector3.UP * 0.5, chest(p)):
				f.hurt(p, float(c.damage), Vector2(to.x, to.z), float(c.push))
		if to.y < float(f.gym.floor_y) + 0.6:
			f.small_fire(Vector2(to.x, to.z))


func _alive(p: Node3D) -> bool:
	return is_instance_valid(p) and not p.health.is_dead() and f.inside(p.global_position)
