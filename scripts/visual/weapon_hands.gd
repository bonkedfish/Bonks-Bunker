# WeaponHands - D-213 other people's hands on the weapon they hold (friends, raiders, your own body from outside): the
# fitted grips of the first-person arms (HandPose, hand_grips.json) on any body with finger bones, MakeHuman or
# Mixamo. After CharacterAnimator has placed the weapon, place() reaches each wrist to its grip with ArmIK, turns the
# hand onto the metal, gives the forearm most of that roll and closes the fingers; a letting-go left hand (left 0..1)
# blends back to the clip's own hand and relaxed fingers. Only near bodies call it (hand_grips.json body.near_m).
# No per-frame allocation. Depends on: HandPose, ArmIK.
class_name WeaponHands
extends RefCounted

var valid := false
var _r: HandPose
var _l: HandPose
var _cur := HandPose.Grip.new()


static func find(skel: Skeleton3D) -> WeaponHands:
	var w := WeaponHands.new()
	w._r = HandPose.find(skel, "right")
	w._l = HandPose.find(skel, "left")
	w.valid = w._r.valid and w._l.valid
	return w


static func near_m() -> float:
	return float(HandPose.data().get("body", {}).get("near_m", 14.0))


# `held`: the weapon in the character's node space; free_l: where a free left hand hangs (node space); poles in skeleton
# space. Returns false (nothing done) when the weapon has no fitted grip.
func place(skel: Skeleton3D, n2s: Transform3D, held: Transform3D, id: String, ik_r: ArmIK, ik_l: ArmIK, pole_r: Vector3,
		pole_l: Vector3, left: float, left_at: Vector3, right_at: Vector3, free_l: Vector3) -> bool:
	var gr := HandPose.grip(id, "right")
	if gr == null:
		return false
	var w := Transform3D(held.basis.orthonormalized(), held.origin)
	_hand(skel, n2s, w, _r, gr, right_at, ik_r, pole_r, 0.0, Vector3.ZERO)
	var gl := HandPose.grip(id, "left")
	if gl != null:
		_hand(skel, n2s, w, _l, gl, left_at, ik_l, pole_l, clampf(left, 0.0, 1.0), free_l)
	else:
		ik_l.reach(skel, n2s * free_l, pole_l)
		_l.curl(skel, HandPose.grip("pose:relaxed", "left"))
	return true


func _hand(skel: Skeleton3D, n2s: Transform3D, w: Transform3D, h: HandPose, g: HandPose.Grip, off: Vector3, ik: ArmIK,
		pole: Vector3, free: float, free_at: Vector3) -> void:
	var f := w * Transform3D(Basis(g.rot), g.at + off)
	var at := h.wrist(Transform3D((n2s.basis * f.basis).orthonormalized(), n2s * f.origin))
	var tip := ik.tip
	ik.tip = Vector3.ZERO  # to the wrist
	ik.reach(skel, at.origin.lerp(n2s * free_at, free), pole)
	ik.tip = tip
	# roll the forearm with the hand
	var lo := skel.get_bone_global_pose(ik.lower)
	var rest := skel.get_bone_rest(h.hand)
	var dir := (skel.get_bone_global_pose(h.hand).origin - lo.origin).normalized()
	var straight := at.basis * rest.basis.orthonormalized().inverse()
	straight = ArmIK._arc(straight * rest.origin.normalized(), dir) * straight
	var side := lo.basis.orthonormalized() * Vector3.RIGHT
	side = (side - dir * side.dot(dir)).normalized()
	var want := straight * Vector3.RIGHT
	want = (want - dir * want.dot(dir)).normalized()
	ArmIK._rotate_global(skel, ik.lower, Basis(dir, side.signed_angle_to(want, dir) * 0.7 * (1.0 - free)))
	lo = skel.get_bone_global_pose(ik.lower)
	var q := (lo.basis.orthonormalized().inverse() * at.basis).orthonormalized().get_rotation_quaternion()
	skel.set_bone_pose_rotation(h.hand, q.slerp(rest.basis.get_rotation_quaternion(), free))
	if free > 0.0:
		_cur.set_from(g)
		_cur.blend(HandPose.grip("pose:relaxed", "left"), free)
		h.curl(skel, _cur)
	else:
		h.curl(skel, g)
