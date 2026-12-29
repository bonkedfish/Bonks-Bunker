# RidePose - D-223: a body sitting on a motorcycle, for anybody's rig: hips on the seat, back bent toward the bars, fingers round the grips and levers, feet on
# pegs, boards or the ground, head up and turned where they look. Whoever knows the bike (BikeSeat) fills in the targets, all in the character node's space, which is
# the bike's; CharacterAnimator calls apply() after its clip is sampled. Nothing of the clip is kept but the skeleton. No per-frame allocation.
# Presentation only. Depends on: ArmIK, HandPose, WeaponHands, FootPlant (leg bones), HumanoidRetarget (bone names).
class_name RidePose
extends RefCounted

class Hand:
	extends RefCounted
	var at := Vector3.ZERO     # middle of what is held
	var along := Vector3.RIGHT # outward along the grip
	var up := Vector3.UP       # over the grip
	var hold := 1.0            # 1 = fingers closed, 0 = open hand on its way
	var squeeze := 0.0         # two fingers on the lever
	var twist := 0.0           # rad: wrist down (throttle)


class Foot:
	extends RefCounted
	var at := Vector3.ZERO     # under the ball of the foot
	var toe := Vector3(0, 0, -1)
	var up := Vector3.UP       # out of the sole's top


var hip := Vector3(0, 0.9, 0.2)  # middle between the hip joints
var tilt := 0.0                   # rad: pelvis forward
var tuck := 0.0                   # rad: back forward on top of that
var roll := 0.0                   # rad: upper body to the right
var look := Vector2.ZERO          # rad: head (left +, up +) against straight ahead
var look_roll := 0.0
var elbow_out := 0.6
var knee_out := 0.12
var hand_l := Hand.new()
var hand_r := Hand.new()
var foot_l := Foot.new()
var foot_r := Foot.new()

var error := 0.0                  # m: the farthest hand or foot from where it should be, last pose (tests)
var eye := Vector3(0, 1.5, 0)     # between the eyes, node space, after the last pose

var _skel: Skeleton3D
var _spine := PackedInt32Array()
var _neck := -1
var _head := -1
var _pelvis := -1
var _arm_r: ArmIK
var _arm_l: ArmIK
var _legs: Array = []
var _leg_l: ArmIK
var _leg_r: ArmIK
var _hands: WeaponHands
var _grip := HandPose.Grip.new()
var _foot_rest: Array[Transform3D] = [Transform3D(), Transform3D()]  # foot bones at rest, node space
var _ball: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _sole: Array[float] = [0.02, 0.02]
var _hide_head := false


func _bind(node: Node3D, skel: Skeleton3D, rigs: Array) -> void:
	_skel = skel
	_spine.clear()
	_neck = -1
	_head = -1
	_pelvis = -1
	for i in skel.get_bone_count():
		var n := HumanoidRetarget.canon(skel.get_bone_name(i))
		if n.begins_with("spine_"):
			_spine.append(i)
		elif n == "neck_01":
			_neck = i
		elif n == "head":
			_head = i
		elif n == "pelvis":
			_pelvis = i
	_arm_r = ArmIK.find(skel, rigs)
	_arm_l = ArmIK.find(skel, rigs, "left")
	_leg_l = ArmIK.find(skel, rigs, "leg_l")
	_leg_r = ArmIK.find(skel, rigs, "leg_r")
	_legs = FootPlant.legs_of(skel, node)
	_hands = WeaponHands.find(skel)
	var to_node := node.global_transform.affine_inverse() * skel.global_transform
	for i in _legs.size():
		_foot_rest[i] = to_node * skel.get_bone_global_rest(_legs[i].foot)
		_foot_rest[i].basis = _foot_rest[i].basis.orthonormalized()
		var b := (to_node * skel.get_bone_global_rest(_legs[i].ball)).origin
		_ball[i] = b
		_sole[i] = clampf(b.y, 0.008, 0.05)  # the ball joint over the sole (the node stands on 0)


func apply(node: Node3D, model: Node3D, skel: Skeleton3D, rigs: Array) -> void:
	if skel == null or model == null:
		return
	model.position = Vector3.ZERO
	if skel != _skel:
		_bind(node, skel, rigs)
	if not _arm_r.valid or not _arm_l.valid or not _leg_l.valid or not _leg_r.valid or _pelvis < 0:
		return
	_rest(_pelvis)
	for i in _spine:
		_rest(i)
	for ik: ArmIK in [_arm_r, _arm_l, _leg_l, _leg_r]:
		_rest(_skel.get_bone_parent(ik.upper) if ik == _arm_r or ik == _arm_l else ik.upper)
		_rest(ik.upper)
		_rest(ik.lower)
		_rest(ik.end)
	if _neck >= 0:
		_rest(_neck)
	if _head >= 0:
		_rest(_head)
	var n2s := skel.global_transform.affine_inverse() * node.global_transform
	var b := n2s.basis.orthonormalized()
	var right := (b * Vector3.RIGHT).normalized()
	var fore := (b * Vector3.FORWARD).normalized()
	ArmIK._rotate_global(skel, _pelvis, Basis(right, -tilt))
	_bend(right, fore, tuck, roll)
	_seat(n2s, skel, model)
	n2s = skel.global_transform.affine_inverse() * node.global_transform
	# Bars out of reach: lean further, a little at a time (a long tank, a short rider).
	var wr := _wrist(n2s, hand_r, 1.0)
	var wl := _wrist(n2s, hand_l, -1.0)
	var len_r := _arm(_arm_r) * 0.985
	var len_l := _arm(_arm_l) * 0.985
	for k in 12:
		if (hand_r.hold < 0.5 or _arm_r.shoulder(skel).distance_to(wr) <= len_r) and (hand_l.hold < 0.5 or _arm_l.shoulder(skel).distance_to(wl) <= len_l):
			break
		_bend(right, fore, 0.05, 0.0)
	_look(b, right, fore)
	error = 0.0
	_hand(n2s, b, _arm_r, _hands._r, hand_r, 1.0)
	_hand(n2s, b, _arm_l, _hands._l, hand_l, -1.0)
	_foot(n2s, b, _leg_l, 0, foot_l, -1.0)
	_foot(n2s, b, _leg_r, 1, foot_r, 1.0)
	if _neck >= 0:
		eye = n2s.affine_inverse() * skel.get_bone_global_pose(_neck).origin + Vector3(0, 0.15, -0.06)


# Back to rest, but for its scale (the head hidden in first person, body proportions).
func _rest(i: int) -> void:
	var r := _skel.get_bone_rest(i)
	_skel.set_bone_pose_position(i, r.origin)
	_skel.set_bone_pose_rotation(i, r.basis.get_rotation_quaternion())


func _bend(right: Vector3, fore: Vector3, lean: float, side: float) -> void:
	var n := float(_spine.size())
	if n == 0.0:
		return
	var r := Basis(right, -lean / n) * Basis(fore, side / n)
	for i in _spine:
		ArmIK._rotate_global(_skel, i, r)


# Slides the model until the middle of its hip joints is at `hip`.
func _seat(n2s: Transform3D, skel: Skeleton3D, model: Node3D) -> void:
	var mid := (_leg_l.shoulder(skel) + _leg_r.shoulder(skel)) * 0.5
	var by := hip - n2s.affine_inverse() * mid
	model.position += by


func _look(b: Basis, right: Vector3, fore: Vector3) -> void:
	if _neck < 0 or _head < 0:
		return
	var up := (b * Vector3.UP).normalized()
	var back := tilt + tuck  # the back is bent: the neck lifts the face again
	var parts: Array[int] = [_neck, _head]
	for i in 2:
		ArmIK._rotate_global(_skel, parts[i], Basis(right, back * 0.44 + look.y * 0.5) * Basis(fore, -roll * 0.4 + look_roll * 0.5))
		ArmIK._rotate_global(_skel, parts[i], Basis(up, look.x * 0.5))


# The hand frame (HandPose: y wrist -> knuckles, z out of the palm) that lies over the bar: palm down, knuckles forward and a little down; the throttle hand
# turns with the grip.
func _over(h: Hand, side: float) -> Transform3D:
	var out := h.along.normalized()
	var z := -(h.up - out * h.up.dot(out)).normalized()
	var y := (-z).cross(out) * side
	var hb := Basis(out * side, -0.30 + h.twist) * Basis(y.cross(z), y, z)
	var fist := HandPose.grip("pose:fist", "right" if side > 0.0 else "left").hold
	return Transform3D(hb, h.at - hb * (fist + Vector3(0, -0.004, 0.0)))


# The wrist (skeleton space) of a hand that holds `h`.
func _wrist(n2s: Transform3D, h: Hand, side: float) -> Vector3:
	if not _hands.valid:
		return n2s * h.at
	var w := _over(h, side)
	return (_hands._r if side > 0.0 else _hands._l).wrist(Transform3D((n2s.basis * w.basis).orthonormalized(), n2s * w.origin)).origin


# Shoulder to wrist, skeleton units.
func _arm(ik: ArmIK) -> float:
	if not _hands.valid:
		return ik.arm_length(_skel)
	var bones := _hands._r if ik == _arm_r else _hands._l
	var e := _skel.get_bone_global_pose(ik.lower).origin
	return ik.shoulder(_skel).distance_to(e) + e.distance_to(_skel.get_bone_global_pose(bones.hand).origin)


func _hand(n2s: Transform3D, b: Basis, ik: ArmIK, bones: HandPose, h: Hand, side: float) -> void:
	var pole := b * Vector3(side * (0.35 + elbow_out), -1.0 + elbow_out * 0.6, 0.35)
	if not _hands.valid:
		ik.reach(_skel, n2s * h.at, pole)
		error = maxf(error, (n2s.affine_inverse() * ik.hand_tip(_skel)).distance_to(h.at))
		return
	var which := "right" if side > 0.0 else "left"
	_grip.set_from(HandPose.grip("pose:relaxed", which))
	_grip.blend(HandPose.grip("pose:fist", which), clampf(h.hold, 0.0, 1.0) * 0.86)
	for f: int in [1, 2]:  # fore and middle finger reach over the lever, then pull it in
		if h.squeeze > 0.0:
			var open := lerpf(0.42, 0.86, clampf(h.squeeze, 0.0, 1.0))
			for j in 3:
				_grip.curl[f * 5 + j] = lerpf(_grip.curl[f * 5 + j], _grip.curl[f * 5 + j] * open, clampf(h.squeeze * 6.0, 0.0, 1.0))
	_grip.rot = Quaternion.IDENTITY
	_grip.at = Vector3.ZERO
	var place := _over(h, side)
	_hands._hand(_skel, n2s, place, bones, _grip, Vector3.ZERO, ik, pole, 0.0, Vector3.ZERO)
	var got := n2s.affine_inverse() * (_skel.get_bone_global_pose(bones.hand) * bones.frame).origin
	if h.hold > 0.9:
		error = maxf(error, got.distance_to(place.origin))


func _foot(n2s: Transform3D, b: Basis, ik: ArmIK, i: int, f: Foot, side: float) -> void:
	var pole := b * Vector3(side * knee_out, 0.25, -1.0)
	if _legs.is_empty():
		ik.reach(_skel, n2s * (f.at + f.up * 0.07), pole)
		error = maxf(error, (n2s.affine_inverse() * ik.hand_tip(_skel)).distance_to(f.at + f.up * 0.07))
		return
	var up := f.up.normalized()
	var toe := (f.toe - up * f.toe.dot(up)).normalized()
	var turn := Basis(toe.cross(up).normalized(), up, -toe)  # from the rest pose (facing -z) to where the foot points
	var ankle := f.at + up * _sole[i] + turn * (_foot_rest[i].origin - _ball[i])
	var tip := ik.tip
	ik.tip = Vector3.ZERO
	ik.reach(_skel, n2s * ankle, pole)
	ik.tip = tip
	var foot: int = _legs[i].foot
	var got := _skel.get_bone_global_pose(foot).origin
	error = maxf(error, (n2s.affine_inverse() * got).distance_to(ankle))
	var want := b * turn * _foot_rest[i].basis
	var pg := _skel.get_bone_global_pose(_skel.get_bone_parent(foot)).basis.orthonormalized()
	_skel.set_bone_pose_rotation(foot, (pg.inverse() * want).orthonormalized().get_rotation_quaternion())
