# HunterMind - what the three minds of Hunter's fight share (D-218, host only): where he is, walking round things (on the court by
# ArenaGrid and move_and_slide, on the stand along its stairs and walkway), and blows that are announced, then land in an arc.
# On its own it only walks where go_to() sends him. Positions: Vector2 (x, z) in the school's frame. Depends on: DetentionFight.
class_name HunterMind
extends RefCounted

const REPATH_S := 0.4
const STUCK_S := 0.9

var f: DetentionFight
var t: Dictionary          # hunter_fight.json
var speed := 4.0
var _route := PackedVector2Array()
var _goal := Vector2.INF
var _repath := 0.0
var _stuck := 0.0
var _was := Vector2.INF
var _blow := {}            # being swung now
var _blow_left := 0.0
var _landed := 0           # players the last blow hit


func _init(fight: DetentionFight) -> void:
	f = fight
	t = fight.t


func step(delta: float) -> void:
	walk(delta)


# He lost this much health.
func hurt(_amount: float) -> void:
	pass


# --- where ------------------------------------------------------------------------------------------------------------

func pos() -> Vector3:
	return f.to_school(f.boss.global_position)


func at() -> Vector2:
	var p := pos()
	return Vector2(p.x, p.z)


func eye() -> Vector3:
	return pos() + Vector3.UP * 1.72


func facing() -> Vector2:
	var d: Vector3 = f.school.global_basis.inverse() * -f.boss.global_basis.z
	return Vector2(d.x, d.z).normalized()


func chest(p: Node3D) -> Vector3:
	var low: bool = "net_crouched" in p and (p.net_crouched or p.crouched)
	return f.to_school(p.global_position) + Vector3.UP * (0.75 if low else 1.1)


func on_stand() -> bool:
	return at().x < float(f.gym.bleachers.x1) and pos().y > float(f.gym.floor_y) + 0.05


func nearest() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for p in f.here:
		var d := f.flat(p.global_position).distance_to(at())
		if d < best_d:
			best_d = d
			best = p
	return best


func face(to: Vector2, delta: float, rate := 9.0) -> void:
	var off := to - at()
	if off.length_squared() < 0.01:
		return
	var w: Vector3 = f.school.global_basis * Vector3(off.x, 0.0, off.y)
	f.boss.rotation.y = rotate_toward(f.boss.rotation.y, atan2(-w.x, -w.z), rate * delta)


# --- walking ----------------------------------------------------------------------------------------------------------

func walkway_x() -> float:
	return float(f.gym.bleachers.x0) + float(f.gym.bleachers.walk_w) * 0.55


# The stairs nearest to z.
func aisle(z: float) -> float:
	var best := 0.0
	var best_d := INF
	for a: float in f.gym.bleachers.aisles:
		if absf(a - z) < best_d:
			best_d = absf(a - z)
			best = a
	return best


# In front of the stairs nearest to him.
func stairs_foot() -> Vector2:
	return Vector2(float(f.gym.bleachers.x1) + 1.0, aisle(at().y))


func go_to(goal: Vector2) -> void:
	_goal = goal
	_repath = 0.0


func stop() -> void:
	_goal = Vector2.INF
	_route.clear()


# One step on his way. True when he is there (or has nowhere to go).
func walk(delta: float, look := Vector2.INF) -> bool:
	if _goal == Vector2.INF:
		_move(Vector2.ZERO, delta)
		return true
	var me := at()
	if me.distance_to(_goal) < 0.45:
		stop()
		_move(Vector2.ZERO, delta)
		return true
	_repath -= delta
	if _repath <= 0.0 or _route.is_empty():
		_repath = REPATH_S
		_plan(me)
	while _route.size() > 1 and me.distance_to(_route[0]) < 0.35:
		_route.remove_at(0)
	if _route.is_empty():
		return true
	var to := _route[0] - me
	if to.length() < 0.3 and _route.size() == 1:
		stop()
		return true
	face(look if look != Vector2.INF else _route[0], delta)
	_move(to.normalized() * minf(speed, to.length() / delta), delta)
	_unstick(me, delta)
	return false


func _plan(me: Vector2) -> void:
	_route.clear()
	var edge := float(f.gym.bleachers.x1)
	var up := _goal.x < edge - 0.2 and _in_stand(_goal)
	var high := me.x < edge - 0.2 and _in_stand(me)
	var top := walkway_x()
	if high and up and me.x < top + 0.6 and _goal.x < top + 0.6:
		_route.append(_goal)
		return
	var start := me
	if high:  # along the walkway to some stairs and down (on stairs already: straight down)
		var a := aisle(me.y)
		if absf(me.y - a) > 0.5:
			_route.append(Vector2(minf(me.x, top), a))
		if up and me.x < top + 0.6:
			_route.append(_goal)
			return
		if up:  # on the stairs: on to the top
			_route.append_array(PackedVector2Array([Vector2(top, a), _goal]))
			return
		start = Vector2(edge + 0.9, a)
		_route.append(start)
	if up:
		var a := aisle(_goal.y)
		_route.append_array(f.grid.path(start, Vector2(edge + 0.9, a)))
		_route.append(Vector2(top, a))
		if absf(_goal.y - a) > 0.4:
			_route.append(_goal)
	else:
		_route.append_array(f.grid.path(start, _goal))


func _in_stand(p: Vector2) -> bool:
	return p.y > float(f.gym.bleachers.z0) and p.y < float(f.gym.bleachers.z1)


# Velocity on the ground, m/s. On the stand he is put where the stairs are; on the court he collides like everybody.
func _move(v: Vector2, delta: float) -> void:
	var b: Node3D = f.boss
	var me := at()
	var next := me + v * delta
	var edge := float(f.gym.bleachers.x1)
	if (me.x < edge + 0.05 or next.x < edge) and _in_stand(me):
		b.global_position = f.to_world(Vector3(next.x, f.stand_y(next.x), next.y))
		b.velocity = Vector3.ZERO
		return
	var w: Vector3 = f.school.global_basis * Vector3(v.x, 0.0, v.y)
	b.velocity = Vector3(w.x, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 * delta, w.z)
	b.move_and_slide()


# Running into something that isn't on his map (or was pushed there): a moment, then he goes through it.
func _unstick(before: Vector2, delta: float) -> void:
	_stuck = _stuck + delta if at().distance_to(before) < speed * delta * 0.25 else 0.0
	if _stuck < STUCK_S:
		return
	_stuck = 0.0
	var i := cover_near(at(), 1.9)
	if i >= 0:
		f.hit_cover(i, 9)
	else:
		var p := f.grid.nearest_free(at())
		f.boss.global_position = f.to_world(Vector3(p.x, float(f.gym.floor_y), p.y))


# The standing cover whose middle is nearest within reach, -1 = none.
func cover_near(p: Vector2, reach: float) -> int:
	var best := -1
	for i in f.covers.size():
		if f.covers[i] > 0:
			var c: Array = f.gym.covers[i].at
			var d := p.distance_to(Vector2(c[0], c[1]))
			if d < reach:
				reach = d
				best = i
	return best


# --- blows ------------------------------------------------------------------------------------------------------------

# Announce a blow {windup_s, reach, damage, push, step_m?}: everybody sees the arc, hears his shoes, sees him wind up.
func swing(blow: Dictionary) -> void:
	_blow = blow
	_blow_left = float(blow.windup_s)
	var d := facing()
	f.fx("swing", pos(), Vector3(d.x, 0.0, d.y) * float(blow.reach), _blow_left)


func swinging() -> bool:
	return not _blow.is_empty()


# True on the tick it lands. He turns with you only in the first half, so a step aside in time is a miss.
func step_swing(delta: float, target: Node3D) -> bool:
	if _blow.is_empty():
		return false
	var before := _blow_left
	_blow_left -= delta
	var go := Vector2.ZERO
	if target and is_instance_valid(target):
		if before > float(_blow.windup_s) * 0.5:
			face(f.flat(target.global_position), delta, 6.0)
		if f.flat(target.global_position).distance_to(at()) > 1.3:
			go = facing() * float(_blow.get("step_m", 0.0)) / float(_blow.windup_s)
	_move(go, delta)
	if _blow_left > 0.0:
		return false
	_landed = 0
	for p in f.targets():
		var q := f.to_school(p.global_position)
		if absf(q.y - pos().y) < float(t.reach_up_m) and HunterFightRules.in_arc(at(), facing(), Vector2(q.x, q.z), float(_blow.reach), float(t.melee_arc_deg)) \
				and f.sees(pos() + Vector3.UP * 1.2, chest(p)):
			_landed += 1
			f.hurt(p, float(_blow.damage), at(), float(_blow.push))
	f.fx("blow", pos(), Vector3.ZERO, 0.0, _landed)
	_blow = {}
	return true
