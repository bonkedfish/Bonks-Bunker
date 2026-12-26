# CrowdBody - D-216 what lies over the clip of a background person, in this order: hips put on the seat (or bounced to the beat)
# with the feet staying where they stand, the back leaned / turned, hands reached to points (a table, a glass, the mouth) with
# the right palm and fingers, the head turned to what it watches. Everything in the person's own space: x right, y up, -z ahead,
# origin on the floor under the hips. The owner sets the targets, then calls apply() after the clip was sampled.
# Works on MakeHuman and Mixamo skeletons; an old kit body (no fingers) only gets arms. No allocation per frame.
# Depends on: ArmIK, HandPose, CharacterAnimator.
class_name CrowdBody
extends RefCounted

const POLE_ARM := Vector3(0.55, -0.75, 0.45)
const POLE_KNEE := Vector3(0.12, 0.35, -1.0)
const HIP_UP := 0.095     # m of body between the seat and the hip joints (1.78 m person)


class Hand:
	extends RefCounted
	var ik: ArmIK
	var pose: HandPose
	var side := 1.0            # right +1, left -1
	var want := false
	var at := Vector3.ZERO     # palm centre wanted, person space
	var turn := Quaternion.IDENTITY
	var grip: HandPose.Grip = null
	var speed := 9.0
	var weight := 0.0
	var _at := Vector3.ZERO
	var _turn := Quaternion.IDENTITY
	var _grip := HandPose.Grip.new()
	var palm_now := Vector3.ZERO   # where the clip (then this layer) has the palm, person space


var size := 1.0               # height / 1.78
var right := Hand.new()
var left := Hand.new()
var seat_h := -1.0            # < 0 = standing
var sit_k := 1.0              # 0 standing over the seat .. 1 sitting on it
var seat_back := 0.0          # m the hips sit behind the origin
var foot_h := 0.0             # floor, stool ring ...
var feet: Array[Vector3] = [Vector3(-0.12, 0, -0.35), Vector3(0.12, 0, -0.38)]  # left, right, sitting: where the ankles go (y above foot_h)
var hip_shift := Vector3.ZERO # dancing: hips against the clip, feet staying put
var lean := 0.0               # rad forward
var twist := 0.0              # rad left
var roll := 0.0               # rad: ribs tipped to the right
var look_on := 0.0            # 0..1 how much the head follows
var look_at := Vector3.ZERO   # person space
var nod := 0.0                # rad down, shake: rad left on top
var shake := 0.0
var shrug := 0.0
var ok := false

var _skel: Skeleton3D
var _anim: CharacterAnimator
var _leg_l: ArmIK
var _leg_r: ArmIK
var _head := -1
var _neck := -1
var _chest := -1
var _pelvis := -1
var _yaw := 0.0
var _pitch := 0.0
var _ankle := 0.08
var _feet_now: Array[Vector3] = [Vector3.INF, Vector3.INF]


func setup(anim: CharacterAnimator) -> void:
	_anim = anim
	_skel = anim.skeleton()
	size = anim.height_m() / 1.78
	if _skel == null:
		return
	var rigs: Array = CharacterAnimator._data.throw_rigs
	right.ik = ArmIK.find(_skel, rigs)
	left.ik = ArmIK.find(_skel, rigs, "left")
	_leg_l = ArmIK.find(_skel, rigs, "leg_l")
	_leg_r = ArmIK.find(_skel, rigs, "leg_r")
	left.side = -1.0
	right.pose = HandPose.find(_skel, "right")
	left.pose = HandPose.find(_skel, "left")
	for h: Hand in [right, left]:
		h.ik.tip = Vector3.ZERO  # the wrist
		h._grip.set_from(HandPose.grip("pose:relaxed", "right" if h.side > 0.0 else "left"))
	_head = ArmIK.bone(_skel, "Head")
	_neck = _skel.get_bone_parent(_head) if _head >= 0 else -1
	_pelvis = _skel.get_bone_parent(_leg_l.upper) if _leg_l.valid else -1
	_chest = right.ik.spine[-1] if right.ik.valid and not right.ik.spine.is_empty() else -1
	ok = right.ik.valid and left.ik.valid and _leg_l.valid and _leg_r.valid and _head >= 0 and _chest >= 0


# skeleton space -> person space
func space() -> Transform3D:
	return _anim.transform * (_anim.global_transform.affine_inverse() * _skel.global_transform)


func bone_at(b: int) -> Vector3:
	return space() * _skel.get_bone_global_pose(b).origin


func mouth() -> Vector3:
	var x := space()
	var g := _skel.get_bone_global_pose(_head)
	var up := (x.basis * (g.basis * (_skel.get_bone_global_rest(_head).basis.inverse() * (x.basis.inverse() * Vector3.UP)))).normalized()
	return x * g.origin + up * 0.035 * size + Vector3(0, 0, -0.11 * size)


func chest() -> Vector3:
	return bone_at(_chest)


# step: seconds since the last call. far: only what shows from a distance (no fingers).
func apply(step: float, far := false) -> void:
	if not ok:
		return
	var x := _anim.global_transform.affine_inverse() * _skel.global_transform
	var hips := (x * _skel.get_bone_global_pose(_leg_l.upper).origin + x * _skel.get_bone_global_pose(_leg_r.upper).origin) * 0.5
	var foot_l := x * _skel.get_bone_global_pose(_leg_l.end).origin  # where the clip stands
	var foot_r := x * _skel.get_bone_global_pose(_leg_r.end).origin
	var turn_l := _skel.get_bone_global_pose(_leg_l.end).basis
	var turn_r := _skel.get_bone_global_pose(_leg_r.end).basis
	var moved := false
	if seat_h >= 0.0:
		_anim.position = Vector3(-hips.x, seat_h + HIP_UP * size - hips.y, seat_back - hips.z) * sit_k
		var kf := 1.0 - exp(-3.5 * step)  # a foot shifts, it doesn't jump
		for i in 2:
			_feet_now[i] = feet[i] if _feet_now[i] == Vector3.INF else _feet_now[i].lerp(feet[i], kf)
		foot_l = foot_l.lerp(_feet_now[0] * Vector3(size, 1, size) + Vector3(0, foot_h + _ankle * size, 0), sit_k)
		foot_r = foot_r.lerp(_feet_now[1] * Vector3(size, 1, size) + Vector3(0, foot_h + _ankle * size, 0), sit_k)
		moved = true
	elif hip_shift != Vector3.ZERO or _anim.position != Vector3.ZERO:
		_anim.position = hip_shift
		moved = true
	x = Transform3D(Basis.IDENTITY, _anim.position) * x
	var inv := x.affine_inverse()
	var up := (inv.basis * Vector3.UP).normalized()
	var side := (inv.basis * Vector3.RIGHT).normalized()
	var ahead := (inv.basis * Vector3.FORWARD).normalized()
	if absf(lean) + absf(twist) + absf(roll) > 0.001:
		var n := float(right.ik.spine.size())
		var r := Basis(up, twist / n) * Basis(side, -lean / n) * Basis(ahead, roll / n)
		for b in right.ik.spine:
			ArmIK._rotate_global(_skel, b, r)
	if moved:
		_leg_l.reach(_skel, inv * foot_l, (inv.basis * (POLE_KNEE * Vector3(-1, 1, 1))).normalized())
		_leg_r.reach(_skel, inv * foot_r, (inv.basis * POLE_KNEE).normalized())
		_set_turn(_leg_l.end, turn_l)
		_set_turn(_leg_r.end, turn_r)
	_reach(right, step, x, inv, far)
	_reach(left, step, x, inv, far)
	_look(step, x, up, side)


func _reach(h: Hand, step: float, x: Transform3D, inv: Transform3D, far: bool) -> void:
	var hand := _skel.get_bone_global_pose(h.ik.end)
	var frame := hand * h.pose.frame if h.pose.valid else hand
	var clip_at := x * frame.origin
	var clip_turn := (x.basis.orthonormalized() * frame.basis.orthonormalized()).get_rotation_quaternion()
	var k := 1.0 - exp(-h.speed * step)
	if h.want:
		if h.weight <= 0.001:
			h._at = clip_at
			h._turn = clip_turn
			h.weight = 1.0  # from where the clip has it, no jump
		h._at = h._at.lerp(h.at, k)
		h._turn = h._turn.slerp(h.turn, k)
	else:
		h.weight = maxf(h.weight - step * 2.2, 0.0)
	if h.weight > 0.0:
		var w := smoothstep(0.0, 1.0, h.weight)
		var at := clip_at.lerp(h._at, w)
		var turn := clip_turn.slerp(h._turn, w)
		var pole := (inv.basis * (POLE_ARM * Vector3(h.side, 1, 1))).normalized()
		if at.y > chest().y + 0.45 * size:  # arms up: elbows out, not down through the ribs
			pole = (inv.basis * Vector3(h.side, -0.35, -0.15)).normalized()
		if h.pose.valid:
			var wrist := h.pose.wrist(Transform3D(Basis(inv.basis.orthonormalized()) * Basis(turn), inv * at))
			h.ik.reach(_skel, wrist.origin, pole)
			_set_turn(h.ik.end, wrist.basis)
		else:
			h.ik.reach(_skel, inv * at, pole)
		h.palm_now = at
	else:
		h.palm_now = clip_at
	if h.pose.valid and not far and h.grip and h.weight > 0.0:
		h._grip.blend(h.grip, k)
		h.pose.curl(_skel, h._grip)


func _look(step: float, x: Transform3D, up: Vector3, side: Vector3) -> void:
	var yaw := 0.0
	var pitch := 0.0
	if look_on > 0.0:
		var d := look_at - x * _skel.get_bone_global_pose(_head).origin
		var flat := Vector2(d.x, d.z).length()
		yaw = clampf(atan2(-d.x, -d.z), -1.15, 1.15) if flat > 0.05 else 0.0
		if absf(atan2(-d.x, -d.z)) > 2.2:
			yaw = 0.0  # behind the back: nobody is an owl
		pitch = clampf(atan2(-d.y, maxf(flat, 0.2)), -0.5, 0.75)
	_yaw = lerpf(_yaw, yaw * look_on - twist * 0.8, 1.0 - exp(-5.0 * step))
	_pitch = lerpf(_pitch, (pitch - lean * 0.75) * look_on, 1.0 - exp(-5.0 * step))
	var r := Basis(up, (_yaw + shake) * 0.5) * Basis(side, -(_pitch + nod) * 0.5)
	ArmIK._rotate_global(_skel, _neck, r)
	ArmIK._rotate_global(_skel, _head, r)


# Bone b turned as `g` says (skeleton space), its place kept.
func _set_turn(b: int, g: Basis) -> void:
	var p := _skel.get_bone_parent(b)
	_skel.set_bone_pose_rotation(b, (_skel.get_bone_global_pose(p).basis.orthonormalized().inverse() * g.orthonormalized()).get_rotation_quaternion())


# A hand frame from where the palm faces and the fingers point (right hand; mirrored for the left).
static func turn_of(palm: Vector3, fingers: Vector3, side: float) -> Quaternion:
	var m := Vector3(side, 1, 1)
	var y := (fingers * m).normalized()
	var z := palm * m
	z = (z - y * z.dot(y)).normalized()
	return Basis(y.cross(z), y, z).get_rotation_quaternion()
