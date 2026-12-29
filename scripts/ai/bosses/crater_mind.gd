# CraterMind - D-224 C: what The Yield does with his body, host only: walks round the boulders on the arena floor (ArenaGrid, move_and_slide), and picks one
# announced attack at a time: swing (near), slam (near, all round), boulder (far), charge (from the second phase on; a boulder in the way stuns him).
# Every blow is shown before it lands and he stops turning half way through, so a step aside is a miss. Positions: Vector2 (x, z) in the landmark's frame.
# Depends on: CraterFight, CraterFightRules, ArenaGrid.
class_name CraterMind
extends RefCounted

const REPATH_S := 0.5
const BODY_R := 1.3
const STUCK_S := 1.2

var f: CraterFight
var t: Dictionary
var grid: ArenaGrid
var _goal := Vector2.INF
var _route := PackedVector2Array()
var _repath := 0.0
var _stuck := 0.0
var _rest := 1.0
var _act := ""                    # what he is doing: "", swing, slam, throw, charge, run, stun, root
var _left := 0.0                  # seconds until it lands / ends
var _cool := {"slam": 0.0, "throw": 2.0, "charge": 6.0}
var _aim := Vector2.ZERO
var _from := Vector2.ZERO
var _flying: Array = []           # boulders in the air: [Vector2 where to, seconds left]
var _run_hit := {}
var _fall := 0.0


func _init(fight: CraterFight) -> void:
	f = fight
	t = f.t
	var r := float(f.arena.r) + 4.0
	grid = ArenaGrid.new([-r, -r, r, r])
	var boxes: Array = []
	for c: Array in f.covers:
		boxes.append([c[0], Vector2.ONE * 1.7, 0.0])
	for b: Array in f.arena.get("blocks", []):   # [x, z, half x, half z, yaw deg]: wrecks on the floor
		boxes.append([Vector2(b[0], b[1]), Vector2(b[2], b[3]), deg_to_rad(float(b[4]))])
	grid.rebuild(boxes, BODY_R)


func stunned() -> bool:
	return _act == "stun"


func to_pool() -> void:
	_act = "root"
	_goal = Vector2.from_angle(deg_to_rad(-150.0)) * 9.0
	_repath = 0.0


func go_on() -> void:
	_act = ""
	_rest = 0.8


func go_home() -> void:
	_act = "home"
	_flying.clear()
	_goal = Vector2.from_angle(deg_to_rad(-150.0)) * 25.0
	_repath = 0.0


# --- where ---------------------------------------------------------------------------------------------------------

func at() -> Vector2:
	return f.flat(f.boss.global_position)


func facing() -> Vector2:
	var d: Vector3 = f.global_basis.inverse() * -f.boss.global_basis.z
	return Vector2(d.x, d.z).normalized()


func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for p in (f.here if not f.here.is_empty() else f.targets()):
		var d := f.flat(p.global_position).distance_to(at())
		if d < best_d:
			best_d = d
			best = p
	return best


func _face(to: Vector2, delta: float, rate: float) -> void:
	var off := to - at()
	if off.length_squared() < 0.04:
		return
	var w: Vector3 = f.global_basis * Vector3(off.x, 0.0, off.y)
	f.boss.rotation.y = rotate_toward(f.boss.rotation.y, atan2(-w.x, -w.z), rate * delta)


# --- one tick ------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	for k: String in _cool:
		_cool[k] = maxf(float(_cool[k]) - delta, 0.0)
	_step_flying(delta)
	match _act:
		"home":
			f.boss.net_attacking = false
			if _walk(delta, float(t.walk_speed)):
				_face(Vector2.ZERO, delta, 1.5)
			return
		"root":
			if _walk(delta, float(t.run_speed) * 1.6):
				var p := _pick_target()
				if p:
					_face(f.flat(p.global_position), delta, 1.5)
			return
		"stun":
			_move(Vector2.ZERO, delta)
			_left -= delta
			if _left <= 0.0:
				go_on()
			return
		"swing", "slam", "throw", "charge":
			_wind_up(delta)
			return
		"run":
			_run(delta)
			return
	if f.stage == CraterFight.S.WAIT:
		_move(Vector2.ZERO, delta)
		return
	var target := _pick_target()
	if target == null:
		_move(Vector2.ZERO, delta)
		return
	var there := f.flat(target.global_position)
	var d := there.distance_to(at())
	_rest -= delta
	if _rest <= 0.0 and _choose(there, d, target):
		return
	if d > float(t.swing.from_m) * 0.75 and there.length() < float(f.arena.r) + 2.0:
		_goal = there
		_walk(delta, float(t.run_speed) if f.stage == CraterFight.S.HARVEST or d > 16.0 else float(t.walk_speed))
	else:
		_face(there, delta, 3.0)
		_move(Vector2.ZERO, delta)


func _choose(there: Vector2, d: float, target: Node3D) -> bool:
	var level: bool = absf(f.to_place(target.global_position).y - f.to_place(f.boss.global_position).y) < float(t.reach_up_m)
	var near := 0
	for p in f.here:
		near += 1 if f.flat(p.global_position).distance_to(at()) < float(t.slam.from_m) else 0
	if level and _cool.slam <= 0.0 and (near >= 2 or (near == 1 and randf() < 0.4)):
		_begin("slam")
		f.fx("slam", f.spot(at()), Vector3(float(t.slam.radius), 0, 0), _left)
	elif level and d <= float(t.swing.from_m):
		_begin("swing")
		_aim = there
		f.fx("swing", f.spot(at()), Vector3(facing().x, 0, facing().y) * float(t.swing.reach), _left)
	elif level and f.stage != CraterFight.S.PLANTING and _cool.charge <= 0.0 and d >= float(t.charge.from_m) and d <= float(t.charge.to_m):
		_begin("charge")
		_aim = there
	elif _cool.throw <= 0.0 and d >= float(t.throw.from_m):
		_begin("throw")
		_aim = there
		f.fx("lift", f.spot(at()), Vector3.ZERO, _left)
	else:
		return false
	return true


func _begin(what: String) -> void:
	_act = what
	_left = float(t[what].windup_s)
	f.boss.net_attacking = what in ["swing", "slam", "throw"]


func _wind_up(delta: float) -> void:
	var before := _left
	_left -= delta
	var whole := float(t[_act].windup_s)
	var target := _pick_target()
	if target and before > whole * 0.5:
		_aim = f.flat(target.global_position)
		_face(_aim, delta, 4.0)
		if _act == "charge" and _left <= whole * 0.5:   # the line is fixed now, and shown
			_from = at()
			var way := (_aim - _from).normalized()
			_aim = _stop_at(_from, (_from + way * (_from.distance_to(_aim) + float(t.charge.past_m))).limit_length(float(f.arena.r)))
			f.fx("charge", f.spot(_from), f.spot(_aim), _left)
	_move(Vector2.ZERO, delta)
	if _left > 0.0:
		return
	f.boss.net_attacking = false
	match _act:
		"swing":
			_land(func(q: Vector2) -> bool: return CraterFightRules.in_arc(at(), facing(), q, float(t.swing.reach), float(t.arc_deg)), t.swing, "blow")
		"slam":
			_land(func(q: Vector2) -> bool: return q.distance_to(at()) <= float(t.slam.radius), t.slam, "slammed")
			_cool.slam = float(t.slam.cooldown_s) * f.tempo()
		"throw":
			_throw(target)
			return
		"charge":
			_act = "run"
			_run_hit.clear()
			_cool.charge = float(t.charge.cooldown_s) * f.tempo()
			_left = _from.distance_to(_aim) / float(t.charge.speed) + 0.8
			return
	_rest = float(t[_act].rest_s) * f.tempo()
	_act = ""


func _land(inside: Callable, blow: Dictionary, sound: String) -> void:
	var hits := 0
	for p in f.targets():
		if inside.call(f.flat(p.global_position)) and absf(f.to_place(p.global_position).y - f.to_place(f.boss.global_position).y) < float(t.reach_up_m):
			hits += 1
			f.hurt(p, float(blow.damage), at(), float(blow.push))
	f.fx(sound, f.spot(at()), Vector3.ZERO, 0.0, hits)


func _throw(target: Node3D) -> void:
	_act = ""
	_rest = float(t.throw.rest_s) * f.tempo()
	_cool.throw = float(t.throw.cooldown_s) * f.tempo()
	if target == null:
		return
	var from := f.to_place(f.boss.global_position) + Vector3(facing().x, 0, facing().y) * 1.5 + Vector3.UP * 5.2
	var there := f.to_place(target.global_position)
	var s := CraterFightRules.boulder_seconds(from, there, float(t.throw.speed))
	var p := Vector2(there.x, there.z) + f._speed_of(target) * s * float(t.throw.lead)
	var to := Vector3(p.x, maxf(f.ground(p), there.y - 1.0), p.y)
	_flying.append([p, s, to.y])
	f.fx("throw", from, to, s)


func _step_flying(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		_flying[i][1] = float(_flying[i][1]) - delta
		if float(_flying[i][1]) <= 0.0:
			for p in f.targets():
				if f.flat(p.global_position).distance_to(_flying[i][0]) <= float(t.throw.radius) and absf(f.to_place(p.global_position).y - float(_flying[i][2])) < float(t.reach_up_m):
					f.hurt(p, float(t.throw.damage), _flying[i][0], float(t.throw.push))
			_flying.remove_at(i)


# Where a charge from a to b ends: at the first boulder in its way.
func _stop_at(a: Vector2, b: Vector2) -> Vector2:
	var way := (b - a).normalized()
	var best := a.distance_to(b)
	for c: Array in f.covers:
		var near := Geometry2D.get_closest_point_to_segment(c[0], a, b)
		if near.distance_to(c[0]) < 2.6:
			best = minf(best, maxf(a.distance_to(near) - 3.0, 0.5))
	return a + way * best


func _run(delta: float) -> void:
	_left -= delta
	var me := at()
	var way := _aim - me
	_face(_aim, delta, 8.0)
	_move(way.limit_length(1.0) * float(t.charge.speed) if way.length() > 0.5 else Vector2.ZERO, delta)
	for p in f.targets():
		if not _run_hit.has(p) and f.flat(p.global_position).distance_to(at()) < float(t.charge.half_width) + 0.4 \
				and absf(f.to_place(p.global_position).y - f.to_place(f.boss.global_position).y) < float(t.reach_up_m):
			_run_hit[p] = true
			f.hurt(p, float(t.charge.damage), at() - facing(), float(t.charge.push))
	if at().distance_to(_aim) > 0.9 and _left > 0.0:
		return
	var rock := false
	for c: Array in f.covers:
		rock = rock or (c[0] as Vector2).distance_to(_aim) < 3.8
	if rock:
		_act = "stun"
		_left = float(t.charge.stun_s)
		f.fx("crash", f.spot(at()), Vector3.ZERO, _left)
	else:
		_act = ""
		_rest = float(t.charge.rest_s) * f.tempo()


# --- walking -------------------------------------------------------------------------------------------------------

# One step on his way to _goal. True when he is there.
func _walk(delta: float, speed: float) -> bool:
	var me := at()
	if me.distance_to(_goal) < 0.8:
		_move(Vector2.ZERO, delta)
		return true
	_repath -= delta
	if _repath <= 0.0 or _route.is_empty():
		_repath = REPATH_S
		_route = grid.path(me, _goal.limit_length(float(f.arena.r)))
	while _route.size() > 1 and me.distance_to(_route[0]) < 0.7:
		_route.remove_at(0)
	if _route.is_empty():
		_move(Vector2.ZERO, delta)
		return true
	if me.length() < float(f.arena.pool_r) - 1.0:
		speed = minf(speed, float(t.wade_speed) * 1.6)
	var to := _route[0] - me
	_face(_route[0], delta, 3.2)
	_move(to.normalized() * minf(speed, to.length() / delta), delta)
	_stuck = _stuck + delta if at().distance_to(me) < speed * delta * 0.25 else 0.0
	if _stuck > STUCK_S:   # pushed against something that is not on his map: over it he goes
		_stuck = 0.0
		var p := grid.nearest_free(me + to.normalized() * 1.5)
		f.boss.global_position = f.global_transform * f.spot(p, 0.1)
	return false


func _move(v: Vector2, delta: float) -> void:
	var b: Node3D = f.boss
	var w: Vector3 = f.global_basis * Vector3(v.x, 0.0, v.y)
	_fall = 0.0 if b.is_on_floor() else _fall - 14.0 * delta
	b.velocity = Vector3(w.x, _fall, w.z)
	b.move_and_slide()
	var p := f.to_place(b.global_position)
	var g := f.ground(Vector2(p.x, p.z))
	if p.y < g - 0.4:   # never under the floor
		b.global_position = f.global_transform * Vector3(p.x, g + 0.05, p.z)
