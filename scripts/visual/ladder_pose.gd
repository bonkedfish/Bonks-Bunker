# LadderPose - D-219 hands and feet of a climbing body on the rungs, for your own body (first person) and everybody else's. From the ladder and how high
# the feet are it knows which rung each hand and foot holds: they take turns, one moves two rungs up while the others hold. CharacterAnimator calls
# apply() after the clip (idle) is sampled. Presentation only, no per-frame allocation. Depends on: Ladder, ArmIK, HandPose, WeaponHands.
class_name LadderPose
extends RefCounted

var ladder: Ladder = null
var error := 0.0        # m: the farthest limb from its rung last pose (tests)
var grabs := 0          # counts hands that closed on a rung (sound)
var _skel: Skeleton3D
var _leg_l: ArmIK
var _leg_r: ArmIK
var _hands := WeaponHands.new()
var _have_hands := false
var _grip := HandPose.Grip.new()
var _last_l := 0
var _last_r := 0
var _arm_r: ArmIK
var _arm_l: ArmIK


func _bind(skel: Skeleton3D, rigs: Array) -> void:
	_skel = skel
	_arm_r = ArmIK.find(skel, rigs)
	_arm_l = ArmIK.find(skel, rigs, "left")
	_leg_l = ArmIK.find(skel, rigs, "leg_l")
	_leg_r = ArmIK.find(skel, rigs, "leg_r")
	_hands = WeaponHands.find(skel)
	_have_hands = _hands.valid
	if _have_hands:
		_grip.set_from(HandPose.grip("pose:relaxed", "right"))


# Height of the rung a limb holds: `base` over the feet, `shift` 0 or 0.5 = which of the two takes turns.
func _rung(h: float, base: float, shift: float, step: float, share: float) -> Vector2:
	var u := (h + base) / (2.0 * step) + shift
	var k := floorf(u)
	var f := clampf((u - k) / share, 0.0, 1.0)
	return Vector2((k - shift + f * f * (3.0 - 2.0 * f)) * 2.0 * step, sin(f * PI))


func apply(node: Node3D, skel: Skeleton3D, rigs: Array) -> void:
	if ladder == null or not is_instance_valid(ladder) or skel == null:
		return
	if skel != _skel:
		_bind(skel, rigs)
	if not _arm_r.valid or not _arm_l.valid:
		return
	var t := Ladder.tuning()
	var step := float(t.rung_step)
	var share := float(t.move_share)
	var inv := ladder.global_transform.affine_inverse()
	var h := (inv * node.global_position).y
	var top := ladder.height + float(t.rail_over_top) - 0.1
	var hr := _rung(h, float(t.hand_base), 0.0, step, share)
	var hl := _rung(h, float(t.hand_base), 0.5, step, share)
	var fr := _rung(h, 0.02, 0.5, step, share)
	var fl := _rung(h, 0.02, 0.0, step, share)
	_count(hr, hl, step)
	var l2s := skel.global_transform.affine_inverse() * ladder.global_transform
	var b := l2s.basis.orthonormalized()
	error = 0.0
	_hand(l2s, b, _arm_r, Vector3(float(t.hand_half_width), minf(hr.x, top), hr.y * 0.07), 1.0)
	_hand(l2s, b, _arm_l, Vector3(-float(t.hand_half_width), minf(hl.x, top), hl.y * 0.07), -1.0)
	if _leg_l.valid and _leg_r.valid:
		var w := float(t.foot_half_width)
		_foot(l2s, b, _leg_r, Vector3(w, maxf(fr.x, 0.0) + 0.09, 0.13 + fr.y * 0.08), 1.0)
		_foot(l2s, b, _leg_l, Vector3(-w, maxf(fl.x, 0.0) + 0.09, 0.13 + fl.y * 0.08), -1.0)


func _count(hr: Vector2, hl: Vector2, step: float) -> void:
	var r := roundi(hr.x / step)
	var l := roundi(hl.x / step)
	if r != _last_r:
		_last_r = r
		grabs += 1
	if l != _last_l:
		_last_l = l
		grabs += 1


func _hand(l2s: Transform3D, b: Basis, ik: ArmIK, at: Vector3, side: float) -> void:
	_skel.reset_bone_pose(ik.upper)
	_skel.reset_bone_pose(ik.lower)
	_skel.reset_bone_pose(ik.end)
	var pole := b * Vector3(side * 0.75, -1.0, 0.25)
	if _have_hands:
		var which := "right" if side > 0.0 else "left"
		_grip.set_from(HandPose.grip("pose:relaxed", which))
		_grip.blend(HandPose.grip("pose:fist", which), clampf(1.0 - at.z * 12.0, 0.15, 0.85))
		_grip.rot = Quaternion.IDENTITY
		_grip.at = Vector3.ZERO
		# palm to the ladder, knuckles up and a little over the rung
		var hb := Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD) * Basis(Vector3.RIGHT, -0.35)
		var place := Transform3D(hb, at + Vector3(0.0, -0.015, 0.045))
		_hands._hand(_skel, l2s, place, _hands._r if side > 0.0 else _hands._l, _grip, Vector3.ZERO, ik, pole, 0.0, Vector3.ZERO)
		var got := l2s.affine_inverse() * _skel.get_bone_global_pose(ik.end).origin
		error = maxf(error, got.distance_to(at) - 0.16)
	else:
		ik.reach(_skel, l2s * (at + Vector3(0.0, 0.0, 0.03)), pole)
		error = maxf(error, (l2s.affine_inverse() * ik.hand_tip(_skel)).distance_to(at) - 0.03)


func _foot(l2s: Transform3D, b: Basis, ik: ArmIK, at: Vector3, side: float) -> void:
	_skel.reset_bone_pose(ik.upper)
	_skel.reset_bone_pose(ik.lower)
	_skel.reset_bone_pose(ik.end)
	ik.reach(_skel, l2s * at, b * Vector3(side * 0.45, 0.15, -1.0))
	error = maxf(error, (l2s.affine_inverse() * ik.hand_tip(_skel)).distance_to(at))
