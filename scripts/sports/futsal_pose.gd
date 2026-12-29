# FutsalPose - D-226 what a futsal player's body does on top of its clip, so nobody runs like a robot: hips sink in the stance and before a turn, head and
# chest follow the ball, the arms go out for balance, a leg winds up with a held kick, swings through the ball at the moment it leaves, follows through, and
# goes out to the ball at every touch of a dribble. FutsalFigure sets the wishes each frame; CharacterAnimator calls apply() after the clip and apply_feet()
# once the feet stand. Bones turn in skeleton space about axes worked out from the body; no allocation. Presentation only, every PC.
# Depends on: ArmIK (two-bone reach), HumanoidRetarget (bone names), Skeleton3D.
class_name FutsalPose
extends RefCounted

var sink := 0.0              # m the hips go down
var look_yaw := 0.0          # rad the ball lies to the left of where the body faces
var look_down := 0.0         # rad under eye height
var look_share := 0.0
var arms := 0.0              # 0..1 out for balance
var arms_up := 0.0           # 0..1 joy
var twist := 0.0             # rad the chest turns against the hips (+ left)
var bow := 0.0               # rad the back bends forward
# legs: 0 left, 1 right
var leg_at := [Vector3.ZERO, Vector3.ZERO]   # where the foot (ankle) goes: node space, metres
var leg_share := [0.0, 0.0]
var leg_toe := [0.0, 0.0]    # rad the toes point down
var leg_out := [0.0, 0.0]    # rad the foot turns out (side foot)
var leg_miss := 0.0          # m the foot stayed off its goal last time (tests)

var _b := {}
var _ready_for := 0
var _ik: Array[ArmIK] = [ArmIK.new(), ArmIK.new()]
var _look_y := 0.0
var _look_d := 0.0


func _find(skel: Skeleton3D) -> bool:
	if _ready_for == skel.get_instance_id():
		return not _b.is_empty()
	_ready_for = skel.get_instance_id()
	_b = {}
	var ids := {}
	for i in skel.get_bone_count():
		ids[HumanoidRetarget.canon(skel.get_bone_name(i))] = i
	for k: String in ["pelvis", "spine_02", "spine_03", "neck_01", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "thigh_l", "thigh_r", "calf_l", "calf_r",
			"foot_l", "foot_r"]:
		if not ids.has(k):
			return false
	_b = ids
	for i in 2:
		var sd: String = ["_l", "_r"][i]
		_ik[i].upper = ids["thigh" + sd]
		_ik[i].lower = ids["calf" + sd]
		_ik[i].end = ids["foot" + sd]
		_ik[i].tip = Vector3.ZERO
		_ik[i].valid = true
	return true


func apply(skel: Skeleton3D, node: Node3D, delta: float, _cam_d := 0.0) -> void:
	if not _find(skel):
		return
	var to_skel := (skel.global_transform.affine_inverse() * node.global_transform).basis.orthonormalized()
	var up := to_skel * Vector3.UP
	var right := to_skel * Vector3.RIGHT
	var ahead := to_skel * Vector3.FORWARD
	if sink > 0.001:
		var hp := skel.get_bone_parent(_b.pelvis)
		var hb := skel.get_bone_global_pose(hp).basis if hp >= 0 else Basis.IDENTITY
		var scl := (skel.global_transform.affine_inverse() * node.global_transform).basis.get_scale().y
		skel.set_bone_pose_position(_b.pelvis, skel.get_bone_pose_position(_b.pelvis) + hb.inverse() * (-up * sink * scl))
	var k := 1.0 - exp(-9.0 * delta)
	_look_y = lerpf(_look_y, clampf(look_yaw, -1.35, 1.35) * look_share, k)
	_look_d = lerpf(_look_d, clampf(look_down, -0.5, 0.8) * look_share, k)
	var chest := clampf(_look_y * 0.35, -0.5, 0.5) + twist
	if absf(chest) > 0.004 or absf(bow) > 0.004:
		var half := Basis(up, chest * 0.5) * Basis(right, -bow * 0.5)
		ArmIK._rotate_global(skel, _b.spine_02, half)
		ArmIK._rotate_global(skel, _b.spine_03, half)
	var neck := _look_y - clampf(_look_y * 0.35, -0.5, 0.5) - twist * 0.6
	if absf(neck) > 0.004 or absf(_look_d) > 0.004:
		var turned := right.rotated(up, neck * 0.5)
		var bit := Basis(up, neck * 0.5) * Basis(right, -_look_d * 0.45)
		ArmIK._rotate_global(skel, _b.neck_01, bit)
		ArmIK._rotate_global(skel, _b.head, Basis(up, neck * 0.5) * Basis(turned, -_look_d * 0.45))
	if arms > 0.01 or arms_up > 0.01:
		var a := arms * 0.75 + arms_up * 1.25
		ArmIK._rotate_global(skel, _b.upperarm_l, Basis(ahead, a))
		ArmIK._rotate_global(skel, _b.upperarm_r, Basis(ahead, -a))
		if arms_up > 0.01:
			ArmIK._rotate_global(skel, _b.lowerarm_l, Basis(ahead, arms_up * 0.35))
			ArmIK._rotate_global(skel, _b.lowerarm_r, Basis(ahead, -arms_up * 0.35))


func apply_feet(skel: Skeleton3D, node: Node3D, _delta: float) -> void:
	leg_miss = 0.0
	if _b.is_empty() or (leg_share[0] <= 0.01 and leg_share[1] <= 0.01):
		return
	var to := skel.global_transform.affine_inverse() * node.global_transform
	var dirs := to.basis.orthonormalized()
	for i in 2:
		var w: float = leg_share[i]
		if w <= 0.01:
			continue
		var foot: int = _ik[i].end
		var now := skel.get_bone_global_pose(foot)
		var goal := now.origin.lerp(to * (leg_at[i] as Vector3), w)
		_ik[i].reach(skel, goal, dirs * Vector3((0.12 if i == 1 else -0.12), 0.1, -1.0))
		var toe: float = leg_toe[i] * w
		var out: float = leg_out[i] * w * (-1.0 if i == 1 else 1.0)
		# the foot keeps its own direction in space, then turns out and points its toes
		var have := skel.get_bone_global_pose(foot).basis.orthonormalized()
		var want := Basis(dirs * Vector3.UP, out) * Basis(dirs * Vector3.RIGHT, -toe) * now.basis.orthonormalized()
		ArmIK._rotate_global(skel, foot, want * have.inverse())
		leg_miss = maxf(leg_miss, skel.get_bone_global_pose(foot).origin.distance_to(goal))
