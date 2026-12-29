# FutsalFigure - D-226 one of the six bodies on the court: a bot's own body or a person's (wear), shown from a FutsalRunner - what he does, not what the
# network says - the same way live and in a goal replay. Running is the game's own walk / jog / run by the ground covered with feet that stand (so nobody
# slides), side-steps and backpedals in the stance; tackles, falls, headers and big shots are Mixamo clips cut to the moment that counts; everything between
# (leaning into turns, eyes on the ball, the leg that meets the ball) is FutsalPose. Built late (LateBody). Everybody wears his side's kit with a number
# (assets/characters/futsal_kit, tools/characters/build_futsal_kit); a person keeps his own face, hair and build and gets his clothes back when he leaves.
# Clips that are not installed are left out: the pose layer carries on alone. Presentation only.
# Depends on: CharacterAnimator, FutsalPose, FutsalRunner, LateBody, AppearanceRules.
class_name FutsalFigure
extends Node3D

const KIT := "res://assets/characters/futsal_kit/kit_%s.scn"
const KIT_TEX := "res://assets/characters/futsal_kit/kit_%s_%d.res"
const NUMBERS := [[10, 7, 4], [9, 11, 5]]
const R := preload("res://scripts/rules/futsal/futsal_runner.gd")
# clip -> [from s, seconds, rate, fade s]: the piece that is used
const CUTS := {
	"shot": ["futsal_shot_run", 0.47, 0.5, 1.25, 0.05], "header": ["futsal_header", 0.92, 0.55, 1.15, 0.08],
	"slide": ["futsal_tackle", 0.12, 0.62, 1.0, 0.08], "trip": ["futsal_fall", 0.1, 0.95, 1.55, 0.07],
	"stumble": ["futsal_fall", 0.1, 0.36, 0.8, 0.08], "up": ["futsal_stand", 0.62, 0.9, 1.35, 0.16],
}
# where he walks against where he faces -> [clip, way (rad, + left)]
const SIDE := [[0.61, "futsal_jog_fd2", 0.785, "futsal_jog_fd", -0.785], [1.18, "futsal_strafe_l", 1.571, "futsal_strafe_r", -1.571],
	[1.96, "futsal_jog_bd2", 2.356, "futsal_jog_bd", -2.356], [2.75, "futsal_jog_b", 3.1416, "futsal_jog_b", 3.1416]]

static var _cloth := {}           # texture path -> shared material

var anim: CharacterAnimator       # the body in use
var person: Node = null           # whose it is (null = the bot's own)
var at := Vector3.ZERO            # where he stands (court frame)
var celebrate := 0.0              # s of joy left
var pose := FutsalPose.new()
var kicked_at := -1.0             # s since the last kick was seen (-1 none)

var _t: Dictionary
var _f: Dictionary
var _slot := 0
var _own: CharacterAnimator
var _root: Node3D
var _v := Vector2.ZERO
var _acc := Vector2.ZERO
var _lean := Vector2.ZERO
var _yaw := 0.0
var _last := Vector2.INF
var _kicks := -1
var _touches := -1
var _kick_kind := ""
var _kick_pow := 0.0
var _kick_way := Vector2.ZERO      # court frame
var _kick_foot := 1
var _kick_ball := Vector3.ZERO     # where the ball was hit (court frame)
var _touch_t := 9.0
var _touch_ball := Vector3.ZERO
var _touch_foot := 1
var _last_ball := Vector3.ZERO
var _act := -1
var _alert := false
var _jump := 0.0                   # s: a header has begun, it is not begun again
var _act_up := false
var _wind := 0.0
var _arms := 0.0


func setup(t: Dictionary, slot: int) -> void:
	_t = t
	_f = t.feel
	_slot = slot
	_root = Node3D.new()
	_root.name = "Stand"
	add_child(_root)
	_own = CharacterAnimator.new()
	_own.name = "Body"
	_root.add_child(_own)
	anim = _own
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + slot * 77
	var look := AppearanceRules.random_look(rng)
	LateBody.dress(_own, AppearanceRules.model_of(look), _kit_dress(look), func(ok: bool) -> void: _colour(_own, ok))  # D-221 when somebody comes near
	_put_on(_own)


# The look in futsal kit: his body, face and hair, nothing on his head.
func _kit_dress(look: Dictionary) -> Dictionary:
	var l := look.duplicate()
	l.hat = "none"
	l.extra = "none"
	l = AppearanceRules.sanitize(l)
	var d := AppearanceRules.dress(l)
	if ResourceLoader.exists(KIT % str(l.body)):
		d.path = KIT % str(l.body)
	return d


func _colour(a: CharacterAnimator, ok: bool) -> void:
	if not ok or not is_instance_valid(a):
		return
	var nums: Array = NUMBERS[team()]
	var path := KIT_TEX % [["blue", "red"][team()], int(nums[_slot % nums.size()])]
	if not _cloth.has(path):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(path)
		m.roughness = 0.92
		m.metallic_specular = 0.22
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth[path] = m
	for mi: MeshInstance3D in a.find_children("kit_cloth", "MeshInstance3D", true, false):
		mi.material_override = _cloth[path]


func team() -> int:
	return _slot / int(_t.match.team_size)


# Whose body plays here: a player (his Body) or, with null, the bot's own.
func wear(node: Node) -> void:
	if node == person and (node == null or is_instance_valid(person)):
		return
	_undress()
	person = node
	anim = node.body if node != null else _own
	_root.visible = node == null
	if node != null:
		var look: Dictionary = node.net_look
		_colour(anim, anim.set_model(AppearanceRules.model_of(look), false, _kit_dress(look)))
	_put_on(anim)


func _put_on(a: CharacterAnimator) -> void:
	a.body_pose = pose
	a.after_feet = pose
	a.hide_head = false
	a.hide_arms = false
	a.lean_back = 0.0
	a.head_turn = 0.0
	a.riding = false
	a.visible = true
	if person != null:
		a.set_weapon("", "")
	_kicks = -1
	_touches = -1
	_act = -1
	_last = Vector2.INF


func _take_off(a: CharacterAnimator) -> void:
	a.body_pose = null
	a.after_feet = null
	a.loco_key = ""
	a.loco_way = INF
	a.position = Vector3.ZERO
	a.rotation = Vector3.ZERO
	a.end_one_shot()


# Another piece of film begins (a replay, or life again): what was counted before means nothing.
func new_film() -> void:
	_kicks = -1
	_act = -1
	_last = Vector2.INF
	kicked_at = -1.0
	_touch_t = 9.0
	if anim and is_instance_valid(anim):
		anim.end_one_shot()


func _exit_tree() -> void:
	_undress()


func _undress() -> void:
	if person != null and is_instance_valid(person) and is_instance_valid(anim) and not person.is_queued_for_deletion():
		_take_off(anim)
		person._dress_body()


# replayed: this is film, the body stands where the film has it, also a person's.
func show_runner(r: FutsalRunner, ball: Vector3, ball_v: Vector3, has: bool, delta: float, replayed := false) -> void:
	at = Vector3(r.p.x, 0.0, r.p.y)
	if delta <= 0.0 or anim == null or not is_instance_valid(anim):
		return
	_measure(r, delta)
	_alert = not has and Vector2(ball.x - r.p.x, ball.z - r.p.y).length() < 26.0
	_notice(r, ball, ball_v, delta)
	_moves(r)
	_run_clip(r)
	_kick(r, ball, delta)
	_dribble(r, ball, has, delta)
	_upper(r, ball, delta)
	# the body's place, turn and lean
	var turn := r.face + PI
	if _last == Vector2.INF or absf(wrapf(turn - _yaw, -PI, PI)) > 2.6:
		_yaw = turn
	_yaw = lerp_angle(_yaw, turn, 1.0 - exp(-22.0 * delta))
	if person == null:
		_root.position = at
		anim.rotation = Vector3(_lean.x, _yaw, _lean.y)
	else:
		var node := person as Node3D
		if replayed or not node.is_local:
			anim.global_position = get_parent().to_global(at)
		else:
			anim.position = Vector3.ZERO  # EyeSmoother draws him between his steps
		anim.rotation = Vector3(_lean.x, wrapf(global_rotation.y + _yaw - node.global_rotation.y, -PI, PI), _lean.y)
		anim.visible = true
	_last = r.p
	_last_ball = ball
	anim.update(delta, false, false, 100.0)


func _measure(r: FutsalRunner, delta: float) -> void:
	var v := r.v
	if _last == Vector2.INF or _last.distance_to(r.p) > 1.5:
		_v = v
	var acc := (v - _v) / delta
	_v = v
	_acc = _acc.lerp(acc.limit_length(40.0), 1.0 - exp(-10.0 * delta))
	var fwd := r.dir()
	var side := Vector2(-fwd.y, fwd.x)  # his right
	var upright: bool = r.act in [R.SLIDE, R.DOWN, R.DIVE]
	var want := Vector2.ZERO
	if not upright:
		var a := _acc.dot(fwd) * float(_f.lean_run) + (0.05 if v.length() > 6.0 else 0.0)
		var b := _acc.dot(side) * float(_f.lean_turn)
		if r.act == R.STAND:
			a -= 0.2
		want = Vector2(-clampf(a, -float(_f.lean_max), float(_f.lean_max)), -clampf(b, -float(_f.lean_max), float(_f.lean_max)))
	_lean = _lean.lerp(want, 1.0 - exp(-11.0 * delta))


# A kick or a touch happened since the last frame.
func _notice(r: FutsalRunner, ball: Vector3, ball_v: Vector3, delta: float) -> void:
	if _kicks < 0:
		_kicks = r.kicks & 255
		_touches = r.touches & 255
	_jump = maxf(0.0, _jump - delta)
	_foresee_header(r, ball, ball_v)
	if (r.kicks & 255) != _kicks:
		_kicks = r.kicks & 255
		_touches = r.touches & 255
		kicked_at = 0.0
		_kick_kind = r.kick_kind
		_kick_pow = r.kick_power
		_kick_foot = r.foot
		_kick_ball = _last_ball
		var way := Vector2(ball_v.x, ball_v.z)
		_kick_way = way.normalized() if way.length() > 0.5 else r.dir()
		if _kick_kind == "header":
			if _jump <= 0.0:
				_cut("header")
		elif _kick_kind in ["shot", "volley"] and _kick_pow > 0.55 and r.act == R.FREE and _kick_way.dot(r.dir()) > 0.3:
			if anim.clip_length("futsal_shot_run_l") > 0.0 and _kick_foot < 0:
				_cut("shot", "futsal_shot_run_l")
			else:
				_cut("shot")
	elif (r.touches & 255) != _touches:
		_touches = r.touches & 255
		_touch_t = 0.0
		_touch_foot = r.foot
		_touch_ball = _last_ball


# He winds up under a high ball: off the ground in time, so that head and ball meet at the top.
func _foresee_header(r: FutsalRunner, ball: Vector3, ball_v: Vector3) -> void:
	if _jump > 0.0 or r.act != R.FREE or r.wind == "" or ball.y < float(_f.chest_h) or anim.clip_length("futsal_header") <= 0.0:
		return
	var to := Vector2(r.p.x - ball.x, r.p.y - ball.z)
	var come := (Vector2(ball_v.x, ball_v.z) - r.v).dot(to.normalized())
	if to.length() > 1.0 and come < 1.5:
		return
	var secs := maxf(to.length() - 0.55, 0.0) / maxf(come, 1.5)
	var high := ball.y + ball_v.y * secs - 4.9 * secs * secs
	if secs < 0.26 and high > float(_f.chest_h) and high < float(_f.reach_h) + 0.1:
		_jump = 0.8
		anim.one_shot("futsal_header", 0.62 + secs, 0.95 - secs, 1.0, 0.07)


func _cut(what: String, clip := "") -> bool:
	var c: Array = CUTS[what]
	var key: String = clip if clip != "" else str(c[0])
	if anim.clip_length(key) <= 0.0:
		return false
	anim.one_shot(key, float(c[2]), float(c[1]), float(c[3]), float(c[4]))
	return true


# Tackles, falls, getting up.
func _moves(r: FutsalRunner) -> void:
	if r.act != _act:
		var was := _act
		_act = r.act
		_act_up = false
		match r.act:
			R.SLIDE:
				_cut("slide")
			R.DIVE:
				_cut("trip")
			R.STUMBLE:
				_cut("stumble")
			R.DOWN:
				if was != R.SLIDE and was != R.DIVE:
					_cut("trip")
			_:
				if was in [R.STUMBLE, R.DOWN, R.SLIDE, R.DIVE]:
					anim.end_one_shot(0.18)
	if r.act == R.DOWN and not _act_up and r.act_s - r.act_t < 0.62:
		_act_up = true
		_cut("up")


func _run_clip(r: FutsalRunner) -> void:
	anim.loco_key = ""
	anim.loco_way = INF
	var sp := r.v.length()
	if sp < 0.4:
		var stand := "futsal_ready" if r.stance else ("futsal_idle" if _alert else "")  # on his toes while the ball is about
		if stand != "" and anim.clip_length(stand) > 0.0:
			anim.loco_key = stand
			anim.loco_speed = 1.0
		return
	var off := wrapf(atan2(r.v.x, r.v.y) - r.face, -PI, PI)  # + = to his left
	var a := absf(off)
	if a < 0.61 or sp > 5.6:
		return  # walk, jog, run
	for k in range(SIDE.size() - 1, -1, -1):
		var row: Array = SIDE[k]
		if a >= float(row[0]):
			var key: String = row[1] if off > 0.0 else row[3]
			if anim.clip_length(key) > 0.0:
				anim.loco_key = key
				anim.loco_way = float(row[2] if off > 0.0 else row[4])
			return


# --- legs ----------------------------------------------------------------------------------------------------------

func _to_body(p: Vector3) -> Vector3:  # court frame -> the body's own (x right, y up, -z ahead)
	return Basis(Vector3.UP, _yaw).inverse() * (p - at)


func _way_body(w: Vector2) -> Vector3:
	return Basis(Vector3.UP, _yaw).inverse() * Vector3(w.x, 0.0, w.y)


# Wind-up while the button is held, through the ball when it leaves, follow through.
func _kick(r: FutsalRunner, ball: Vector3, delta: float) -> void:
	pose.leg_share[0] = 0.0
	pose.leg_share[1] = 0.0
	pose.twist = lerpf(pose.twist, 0.0, 1.0 - exp(-10.0 * delta))
	var down: bool = r.act in [R.SLIDE, R.DOWN, R.DIVE, R.STUMBLE]
	var winds := r.wind == "shot" or r.wind == "lob"
	_wind = move_toward(_wind, minf(r.wind_t * 3.2, 1.0) if winds and not down else 0.0, delta * (7.0 if winds else 9.0))
	if kicked_at >= 0.0:
		kicked_at += delta
		if kicked_at > (0.4 if r.v.length() > 2.0 else 0.62) or down:
			kicked_at = -1.0
	if down:
		return
	var i := 1
	if kicked_at >= 0.0 and _kick_kind != "header":
		i = 1 if _kick_foot > 0 else 0
		var side := 0.1 if i == 1 else -0.1
		var hit := _to_body(_kick_ball)
		var way := _way_body(_kick_way)
		hit = hit.limit_length(1.15)
		var strong := clampf(_kick_pow * 1.25, 0.15, 1.0)
		var on := Vector3(hit.x, clampf(hit.y, 0.09, 1.1), hit.z) - way * 0.14
		var end := Vector3(side, 0.22 + 0.62 * strong, 0.0) + way * (0.42 + 0.3 * strong)
		if _kick_kind == "heel":
			end = Vector3(side, 0.45, 0.45)
		elif _kick_kind in ["lob", "flick"]:
			end.y += 0.22
		var k := kicked_at
		var stands := r.v.length() < 2.0  # from a standstill the leg swings out, and he steps after it
		var share := 1.0 if k < 0.13 else 1.0 - smoothstep(0.2 if stands else 0.13, 0.56 if stands else (0.34 if strong > 0.5 else 0.26), k)
		if _kick_kind in ["shot", "volley"] and _kick_pow > 0.55:
			share *= 1.0 - smoothstep(0.05, 0.14, k)  # the clip has the rest
		pose.leg_at[i] = on.lerp(end, smoothstep(0.0, 1.0, clampf(k / 0.13, 0.0, 1.0)))
		pose.leg_share[i] = share
		pose.leg_toe[i] = 0.75 if _kick_kind in ["shot", "volley", "lob"] else 0.1
		pose.leg_out[i] = 0.0 if _kick_kind in ["shot", "volley", "lob", "flick", "heel"] else 1.0
		pose.twist = lerpf(pose.twist, (-0.35 if i == 1 else 0.35) * -strong * share, 1.0 - exp(-25.0 * delta))
	elif _wind > 0.02:
		i = 1 if r.foot > 0 else 0
		var side2 := 0.13 if i == 1 else -0.13
		var way2 := _way_body(Vector2(ball.x - r.p.x, ball.z - r.p.y).normalized()) if Vector2(ball.x - r.p.x, ball.z - r.p.y).length() > 0.2 else Vector3.FORWARD
		pose.leg_at[i] = Vector3(side2, 0.42 + 0.16 * _wind, 0.0) - way2 * (0.32 + 0.22 * _wind)
		pose.leg_share[i] = _wind * (0.85 if r.v.length() < 2.5 else 0.55)
		pose.leg_toe[i] = 0.9
		pose.leg_out[i] = 0.0
		pose.twist = lerpf(pose.twist, (-0.3 if i == 1 else 0.3) * _wind, 1.0 - exp(-12.0 * delta))
	elif r.act == R.STAND:
		i = 1 if r.foot > 0 else 0
		var share3 := sin(clampf(r.act_t / maxf(r.act_s, 0.01), 0.0, 1.0) * PI)
		var to := _to_body(ball)
		to.y = 0.0
		var reach := to.normalized() * clampf(to.length(), 0.5, 1.0) if to.length() > 0.2 and to.z < 0.3 else Vector3.FORWARD * 0.8
		pose.leg_at[i] = reach + Vector3(0.0, 0.1, 0.0)
		pose.leg_share[i] = maxf(share3, 0.0)
		pose.leg_toe[i] = -0.25
		pose.leg_out[i] = 0.7


# The foot is at the ball when the ball is touched: it sets off a little before (the next touch is known) and swings back into the stride.
func _dribble(r: FutsalRunner, ball: Vector3, has: bool, delta: float) -> void:
	_touch_t += delta
	if kicked_at >= 0.0 or _wind > 0.02 or r.act in [R.SLIDE, R.DOWN, R.DIVE, R.STAND, R.STUMBLE]:
		return
	var back := float(_f.touch_back_s)
	var i := 1 if _touch_foot > 0 else 0
	if _touch_t < back:
		var way := _way_body(_v.normalized()) if _v.length() > 0.5 else Vector3.FORWARD
		var hit := _to_body(_touch_ball).limit_length(1.05)
		pose.leg_at[i] = Vector3(hit.x, 0.1, hit.z) - way * 0.12 + way * (_touch_t * 1.6)
		pose.leg_share[i] = 1.0 - smoothstep(0.0, 1.0, _touch_t / back)
		pose.leg_toe[i] = 0.15
		pose.leg_out[i] = 0.25
		return
	if not has or r.v.length() < 1.5:
		if has and r.v.length() < 1.0 and Vector2(ball.x - r.p.x, ball.z - r.p.y).length() < 0.62 and ball.y < 0.2 and r.stance:
			var sole := _to_body(ball)  # a sole on the ball
			pose.leg_at[1] = Vector3(sole.x, 0.27, sole.z + 0.03)
			pose.leg_share[1] = 0.9
			pose.leg_toe[1] = -0.35
			pose.leg_out[1] = 0.0
		return
	var every := float(_f.every_stance if r.stance else (_f.every_burst if r.burst else (_f.every_sprint if r.sprint else _f.every_jog)))
	var left := every - _touch_t
	var lead := float(_f.touch_reach_s)
	if left < lead and left > -0.1:
		var b := _to_body(ball + Vector3(_v.x, 0.0, _v.y) * 0.0)
		if b.length() < 1.2:
			i = 1 if b.x > 0.0 else 0
			pose.leg_at[i] = Vector3(b.x, 0.1, b.z) - _way_body(_v.normalized()) * 0.13
			pose.leg_share[i] = smoothstep(0.0, 1.0, 1.0 - maxf(left, 0.0) / lead) * 0.9
			pose.leg_toe[i] = 0.1
			pose.leg_out[i] = 0.2


# --- the rest of the body ------------------------------------------------------------------------------------------------

func _upper(r: FutsalRunner, ball: Vector3, delta: float) -> void:
	var down: bool = r.act in [R.SLIDE, R.DOWN, R.DIVE, R.STUMBLE] or _kick_kind == "header" and kicked_at >= 0.0 or _jump > 0.2
	var to := _to_body(ball)
	pose.look_yaw = atan2(-to.x, -to.z)
	pose.look_down = clampf(atan2(1.55 - ball.y, maxf(Vector2(to.x, to.z).length(), 0.4)), -0.6, 1.0)
	var behind := absf(pose.look_yaw) > 2.3
	pose.look_share = 0.0 if down or behind else float(_f.look_ball)
	var hard := clampf(_acc.length() / 26.0, 0.0, 1.0)
	var sink := 0.0
	if not down:
		sink = (0.16 if r.stance else (0.05 if _alert and r.v.length() < 0.4 else 0.0)) + 0.07 * hard + (0.1 if r.act == R.STAND else 0.0) + 0.05 * _wind + (0.05 if r.act in [R.SKILL, R.DASH] else 0.0)
	pose.sink = lerpf(pose.sink, sink, 1.0 - exp(-10.0 * delta))
	var out := 0.0
	if not down:
		out = maxf(maxf(hard * 0.7, _wind * 0.8), 0.55 if r.stance else (0.8 if r.act in [R.STAND, R.SKILL] else (0.12 if _alert and r.v.length() < 0.4 else 0.0)))
		if kicked_at >= 0.0:
			out = maxf(out, 0.8 * (1.0 - kicked_at / 0.4))
	_arms = lerpf(_arms, out, 1.0 - exp(-9.0 * delta))
	pose.arms = _arms
	celebrate = maxf(0.0, celebrate - delta)
	pose.arms_up = move_toward(pose.arms_up, 1.0 if celebrate > 0.0 and not down else 0.0, delta * 4.0)
	pose.bow = lerpf(pose.bow, (0.22 if r.stance else 0.0) + (0.12 if r.act == R.STAND else 0.0) - 0.14 * _wind, 1.0 - exp(-9.0 * delta))
