# HunterSniper - phase 1 of Hunter's fight (D-218, host): from perch to perch on the stand's walkway. At each: the laser settles on
# somebody (settle_s), holds still on one spot (lock_s, brighter, a double click), the shot goes exactly there, a rest. A shot that
# ends in your cover breaks it bit by bit. Enough damage while he aims makes him flinch; crowd him and he shoves and moves on.
# Depends on: HunterMind, HunterFightRules, CombatWorld.
class_name HunterSniper
extends HunterMind

enum Do { MOVE, SETTLE, LOCK, REST, SHOVE }

var doing := Do.MOVE
var perch := -1
var target: Node3D
var aim := Vector3.ZERO     # where the laser points
var _s: Dictionary
var _time := 0.0
var _shots := 0
var _taken_here := 0.0
var _taken_aiming := 0.0
var _last: Node3D
var _weapon: Dictionary


func _init(fight: DetentionFight) -> void:
	super(fight)
	_s = t.snipe
	_weapon = (_s.weapon as Dictionary)
	speed = float(_s.run_speed)
	_next_perch()


func hurt(amount: float) -> void:
	_taken_here += amount
	_taken_aiming += amount


func step(delta: float) -> void:
	_time += delta
	if doing != Do.SHOVE and doing != Do.MOVE and _crowded(float(_s.shove.reach) - 0.2) != null:
		f.fx("laser_off")
		doing = Do.SHOVE
		swing(_s.shove)
	match doing:
		Do.MOVE:
			speed = float(_s.walkway_speed if on_stand() else _s.run_speed)
			if walk(delta):
				_start(Do.REST)
		Do.REST:
			var near := nearest()
			if near:
				face(f.flat(near.global_position), delta)
			_move(Vector2.ZERO, delta)
			if _time > float(_s.rest_s) * f.tempo():
				if _shots >= int(_s.shots_per_perch) or _taken_here >= float(_s.leave_damage) or _crowded(float(_s.crowd_m)) != null:
					_next_perch()
				else:
					_pick()
		Do.SETTLE:
			if not _alive(target):
				f.fx("laser_off")
				_start(Do.REST)
				return
			var to := chest(target)
			aim = HunterFightRules.aim_step(aim, to, _time / float(_s.settle_s), delta, _s)
			face(Vector2(aim.x, aim.z), delta, 12.0)
			if _taken_aiming >= float(_s.flinch_damage):
				f.fx("laser_off")
				f.fx("flinch")
				_shots += 1
				_start(Do.REST)
			elif _time >= float(_s.settle_s):
				aim = to
				f.fx("lock", aim, eye(), float(_s.lock_s))
				_start(Do.LOCK)
		Do.LOCK:
			face(Vector2(aim.x, aim.z), delta, 12.0)
			if _time >= float(_s.lock_s):
				_shoot()
				_start(Do.REST)
		Do.SHOVE:
			if step_swing(delta, nearest()) or not swinging():
				_next_perch()


func _start(what: Do) -> void:
	doing = what
	_time = 0.0


func _next_perch() -> void:
	var list: Array = f.gym.perches
	var near := nearest()
	var options: Array[int] = []
	for i in list.size():
		if i == perch or (perch < 0 and absf(float(list[i]) - at().y) > 30.0):
			continue
		if near == null or f.flat(near.global_position).distance_to(Vector2(walkway_x(), list[i])) > float(_s.crowd_m) + 2.0:
			options.append(i)
	if options.is_empty():
		options.append((perch + 1) % list.size())
	perch = options[randi() % options.size()]
	_shots = 0
	_taken_here = 0.0
	go_to(Vector2(walkway_x(), float(list[perch])))
	_start(Do.MOVE)


# Somebody he can see, not the same one twice running if there is a choice; nobody in sight: whoever hides nearest gets his cover shot away.
func _pick() -> void:
	var open: Array[Node3D] = []
	for p in f.here:
		if f.sees(eye(), chest(p)):
			open.append(p)
	if open.size() > 1:
		open.erase(_last)
	target = open[randi() % open.size()] if not open.is_empty() else nearest()
	if target == null:
		_start(Do.REST)
		return
	_last = target
	_taken_aiming = 0.0
	var to := chest(target)
	aim = to + Vector3(randf_range(-3.0, 3.0), -0.6, randf_range(-5.0, 5.0))
	f.fx("laser_on", aim, eye(), float(_s.settle_s), target.peer_id)
	_start(Do.SETTLE)


func _shoot() -> void:
	_shots += 1
	f.fx("laser_off")
	var from: Vector3 = f.to_world(eye())
	var dir: Vector3 = (f.to_world(aim) - from).normalized()
	var hit := f.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * float(_weapon.range), 1))
	if not hit.is_empty() and hit.collider is GymCover:
		f.hit_cover((hit.collider as GymCover).index)
	var combat := f.get_tree().get_first_node_in_group("combat_world")
	if combat:
		combat.host_fire(f.boss, _weapon, from, dir, float(combat._clock.tick), false)


func _alive(p: Node3D) -> bool:
	return is_instance_valid(p) and not p.health.is_dead() and f.inside(p.global_position)


func _crowded(reach: float) -> Node3D:
	for p in f.targets():
		var q := f.to_school(p.global_position)
		if absf(q.y - pos().y) < float(t.reach_up_m) and Vector2(q.x, q.z).distance_to(at()) < reach:
			return p
	return null
