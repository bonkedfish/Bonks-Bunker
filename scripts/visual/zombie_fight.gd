# ZombieFight - D-214 what a body does in a fight, laid over its walk / idle clip by CharacterAnimator.update:
#   strikes   several attacks (overhead slam, swings with either arm, a backhand, a biting lunge) cut from longer clips and
#             timed so that the blow arrives exactly when the host lets it land (the end of attack_windup), then carry
#             through while the legs already walk again; the body leans into it, and much further when it hits nothing;
#   hits      HitReact springs on top, which also shake a swing;
#   getting up a short ease from the pose it lay in into the stand-up clip, turned the way it was lying.
# The owner (Zombie) starts them and adds root() to the Body. Looks only, every peer its own; when a blow lands is
# decided by ZombieBrain on the host. Numbers: data/tuning/zombie_body.json "attack" and "hit".
# Depends on: HitReact, ClipOverlay, BodyRig, CharacterAnimator (owner of the skeleton).
class_name ZombieFight
extends RefCounted

const CLIP_SIT_M := 0.18  # hip height of the stand-up clip's sitting part on a 1.8 m body

var react: HitReact
var striking := ""         # strike id, "" = none
var contact := false       # the blow arrives this step
var near := true           # close enough to the camera for bone work
var _a: CharacterAnimator
var _bt: Dictionary
var _clip: ClipOverlay
var _s: Dictionary = {}
var _t := 0.0              # clip time
var _rate := 1.0
var _hit_t := 0.0          # clip time of the blow
var _w := 0.0              # weight now
var _legs := 1.0
var _missed := false
var _shaken := 0.0         # a hit during the swing knocks it off for a moment
var _lean := 0.0           # rad forward
var _lean_v := 0.0
var _hold := 0.0           # s the lean is held after the blow
var _last := ""
var _from_rot: Array[Quaternion] = []  # getting up: the pose it lay in
var _from_pelvis := Vector3.ZERO
var _rise_t := -1.0
var _rise_first := false
var _rise_last: Array[Quaternion] = []
var _rise_s := 1.0
var _rise_yaw := 0.0
var _rise_off := Vector3.ZERO


# null for a skeleton that isn't a person.
static func make(a: CharacterAnimator, body_tuning: Dictionary) -> ZombieFight:
	var rig := BodyRig.of(a._model_id, a.skeleton())
	if rig == null:
		return null
	var f := ZombieFight.new()
	f._a = a
	f._bt = body_tuning
	f.react = HitReact.new(rig, a.skeleton())
	return f


func reset() -> void:
	react.reset()
	striking = ""
	contact = false
	_w = 0.0
	_lean = 0.0
	_lean_v = 0.0
	_hold = 0.0
	_shaken = 0.0
	_rise_t = -1.0


# --- strikes ----------------------------------------------------------------------------------------------------------

# Starts an attack whose blow arrives in windup_s. only: strike ids to pick from ([] = any this model has clips for).
func strike(windup_s: float, only: Array = []) -> void:
	var all: Dictionary = _bt.attack.strikes
	var total := 0.0
	for id: String in all:
		total += _odds(id, all[id], only)
	if total <= 0.0:
		return
	var r := randf() * total
	for id: String in all:
		r -= _odds(id, all[id], only)
		if r <= 0.0:
			start(id, windup_s)
			return


func start(id: String, windup_s: float) -> void:
	_s = _bt.attack.strikes[id]
	striking = id
	_last = id
	var anim := _a._player.get_animation(str(_a._def.clips[_s.clip]))
	_clip = ClipOverlay.of(anim, _a.skeleton())
	_hit_t = float(_s.contact)
	_rate = clampf((_hit_t - float(_s.from)) / maxf(windup_s, 0.05), 0.5, float(_s.get("rate_max", 1.4)))
	_t = _hit_t - windup_s * _rate
	_missed = false
	_hold = 0.0
	contact = false


func has(id: String) -> bool:
	var s: Dictionary = _bt.attack.strikes.get(id, {})
	return not s.is_empty() and _a.clip_length(str(s.clip)) >= float(s.contact)


func _odds(id: String, s: Dictionary, only: Array) -> float:
	if (not only.is_empty() and not id in only) or not has(id):
		return 0.0
	return float(s.weight) * (0.25 if id == _last else 1.0)  # rarely the same twice running


# The blow met nothing: it falls after its own swing.
func miss() -> void:
	_missed = true
	_hold = float(_bt.attack.miss_hold_s)


func _step_strike(skel: Skeleton3D, delta: float) -> void:
	var at: Dictionary = _bt.attack
	var before := _t
	_t += delta * _rate
	contact = before < _hit_t and _t >= _hit_t
	if contact:
		_rate = float(_s.get("after", 1.0)) * (0.8 if _missed else 1.0)
		_hold = maxf(_hold, float(at.lean_hold_s))
	var out_s := float(at.blend_out_s)
	var left := (float(_s.to) - _t) / maxf(_rate, 0.1)
	if left <= 0.0:
		striking = ""
		_w = 0.0
		return
	_w = minf(move_toward(_w, 1.0, delta / float(at.blend_in_s)), clampf(left / out_s, 0.0, 1.0))
	_shaken = move_toward(_shaken, 0.0, delta * 3.0)
	var moving := _t > _hit_t and _a._speed > 0.25  # the legs walk on, the arms finish
	_legs = move_toward(_legs, 0.0 if moving else 1.0, delta / 0.18)
	if near:
		var w := _w * (1.0 - clampf(_shaken, 0.0, 0.7))
		_clip.apply(skel, _t, smoothstep(0.0, 1.0, w), smoothstep(0.0, 1.0, w) * _legs)


# --- hits -------------------------------------------------------------------------------------------------------------

# World space; frac = share of max health, size = body size.
func hit(at: Vector3, dir: Vector3, frac: float, kind: String, size: float) -> void:
	var ht: Dictionary = _bt.hit
	var skel := _a.skeleton()
	var inv := skel.global_transform.affine_inverse()
	var power := (float(ht.power_floor) + float(ht.power_gain) * frac) * float(ht.kinds.get(kind, 1.0)) / size
	react.hit(skel, inv * at, (inv.basis * dir).normalized(), minf(power, float(ht.power_max)), ht)
	_shaken = minf(_shaken + frac * 3.0, 0.8)


# --- getting up -------------------------------------------------------------------------------------------------------

# Remember the pose it lies in; the stand-up clip starts from there. Call with the Body's own transform reset.
func rise(seconds: float) -> void:
	var skel := _a.skeleton()
	_rise_t = 0.0
	_rise_first = true
	_rise_last.resize(skel.get_bone_count())
	_rise_s = seconds
	for part: String in ["calf_l", "calf_r"]:  # the fall may have let a knee reach out
		var knee := react.rig.bone(part)
		if skel.get_bone_parent(knee) == react.rig.bone("thigh" + part.right(2)):
			skel.set_bone_pose_position(knee, skel.get_bone_rest(knee).origin)
	_from_rot.clear()
	for i in skel.get_bone_count():
		_from_rot.append(skel.get_bone_pose_rotation(i))
	var pelvis := react.rig.bone("pelvis")
	var g := skel.global_transform
	var pw := g * skel.get_bone_global_pose(pelvis)
	var hw := g * skel.get_bone_global_pose(react.rig.bone("head")).origin
	var lie := _a.global_basis.inverse() * (hw - pw.origin)
	_rise_yaw = 0.0
	_rise_off = Vector3.ZERO
	if Vector2(lie.x, lie.z).length() > 0.25:  # the clip lies on its back, head away from where it faces (+Z)
		_rise_yaw = atan2(lie.x, lie.z)
	var parent := (_a.get_parent() as Node3D).global_transform
	var off := parent.affine_inverse() * pw.origin
	_rise_off = Vector3(off.x, 0.0, off.z).limit_length(1.2) - Basis(Vector3.UP, _rise_yaw) * Vector3(0.0, 0.0, -0.2)
	# the pelvis as it lay, seen from the turned body
	var body := parent * Transform3D(Basis(Vector3.UP, _rise_yaw), _rise_off) * _a.transform
	var g2 := body * (_a.global_transform.affine_inverse() * g)
	var par := skel.get_bone_parent(pelvis)
	var pg := g2 * (skel.get_bone_global_pose(par) if par >= 0 else Transform3D.IDENTITY)
	_from_pelvis = pg.affine_inverse() * pw.origin
	_from_rot[pelvis] = (pg.basis.orthonormalized().inverse() * pw.basis.orthonormalized()).get_rotation_quaternion()


func _step_rise(skel: Skeleton3D, delta: float) -> void:
	_rise_t += delta
	var w := 1.0 - smoothstep(0.0, 1.0, _rise_t / float(_bt.attack.rise_blend_s))
	if w <= 0.0:
		return
	for i in _from_rot.size():  # D-214 Z1: ClipFade.same_side, or an arm half a turn away flips over on the way
		var now := skel.get_bone_pose_rotation(i)
		_rise_last[i] = ClipFade.same_side(_from_rot[i] if _rise_first else _rise_last[i], now)
		skel.set_bone_pose_rotation(i, _rise_last[i].slerpni(_from_rot[i], w).normalized())
	_rise_first = false
	var pelvis := react.rig.bone("pelvis")
	skel.set_bone_pose_position(pelvis, skel.get_bone_pose_position(pelvis).lerp(_from_pelvis, w))


# The dying and the stand-up clip were made on one body: here the hips lie as high as this body is thick - slim people
# hovered 8 cm over the ground sitting up, a fat one's belly went into it.
func _lie_on_ground(skel: Skeleton3D) -> void:
	var t: Dictionary = BodyRig.tuning()
	var bf: Array = (t.trunks.get(_a._model_id, {}) as Dictionary).get("pelvis", t.parts.pelvis.back_front)
	var k := _a.height_m() / float(t.ref_height_m)
	var pelvis := react.rig.bone("pelvis")
	var up := skel.global_basis.get_scale().y
	var h := skel.get_bone_global_pose(pelvis).origin.dot(react.rig.up) * up
	var move := 0.0
	if _rise_t >= 0.0:  # sits up on its back side, hips CLIP_SIT_M up in the clip
		move = (float(bf[0]) * k - CLIP_SIT_M * k) * (1.0 - smoothstep(0.3 * k, 0.55 * k, h)) * smoothstep(0.0, 0.5, _rise_t)
	else:  # falls on its face, lower than its belly allows
		move = maxf(float(bf[1]) * k - h, 0.0) * smoothstep(1.9, 2.3, _a._player.current_animation_position)
		for part: String in ["calf_l", "calf_r"]:  # nor its knees while it kneels
			move = maxf(move, 0.06 * k - skel.get_bone_global_pose(react.rig.bone(part)).origin.dot(react.rig.up) * up)
	var par := skel.get_bone_parent(pelvis)
	var by := react.rig.up * move / up
	skel.set_bone_pose_position(pelvis, skel.get_bone_pose_position(pelvis) + (skel.get_bone_global_pose(par).basis.inverse() * by if par >= 0 else by))


# --- per frame --------------------------------------------------------------------------------------------------------

# From CharacterAnimator.update, right after the clip and proportions.
func apply(delta: float) -> void:
	var skel := _a.skeleton()
	contact = false
	if _rise_t >= 0.0:
		_step_rise(skel, delta)
		if _rise_t > _rise_s:
			_rise_t = -1.0
	if striking != "":
		_step_strike(skel, delta)
	if _rise_t >= 0.0 or _a._current == "death":
		_lie_on_ground(skel)
	react.apply(skel, delta, _bt.hit, near)


# What the owner lays over the Body's transform this step (after the gait): the lean, the hits, the turn of getting up.
func root(delta: float, size: float) -> Transform3D:
	var at: Dictionary = _bt.attack
	var want := 0.0
	_hold = maxf(_hold - delta, 0.0)
	if striking != "":
		var lean := deg_to_rad(float(_s.get("lean_deg", 8.0)))
		if _hold > 0.0 or (_t < _hit_t and (_hit_t - _t) / _rate < 0.14):
			want = lean * (float(at.miss_lean_mult) if _missed else 1.0)
		elif _t < _hit_t:
			want = -lean * 0.45  # rears back first
	_lean_v += (-float(at.lean_spring) * (_lean - want) - float(at.lean_damping) * _lean_v) * minf(delta, 0.05)
	_lean += _lean_v * minf(delta, 0.05)
	var r := react.rig
	var to_body := _a.global_basis.orthonormalized().inverse() * _a.skeleton().global_basis.orthonormalized()
	var turn := to_body * react.tilt + Vector3.LEFT * _lean / maxf(size, 0.8)
	var b := Basis(turn.normalized(), turn.length()) if turn.length() > 0.0005 else Basis.IDENTITY
	var out := Transform3D(b, Vector3.ZERO)
	if _rise_t >= 0.0:
		var w := 1.0 - smoothstep(0.45, 1.0, _rise_t / _rise_s)
		out = Transform3D(Basis(Vector3.UP, _rise_yaw * w), _rise_off * w) * out
	return out
