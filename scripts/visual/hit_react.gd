# HitReact - D-214 a body giving way where it is hit, on top of whatever clip is playing: springs on the chest, head and
# arms that a hit kicks by how the shot would turn that part (lever from its joint x shot direction: the head snaps
# back, a shoulder twists away), a belly shot folds the body over, a leg shot buckles the knees. Hits add up when they
# come fast; everything springs back past upright. hit() starts it, apply() turns the bones after the clip was sampled.
# Vectors in skeleton space. Numbers: data/tuning/zombie_body.json "hit"."parts". Looks only.
# Depends on: BodyRig, ArmIK (bone turning).
class_name HitReact
extends RefCounted

enum { CHEST, HEAD, ARM_L, ARM_R, FORE_L, FORE_R, COUNT }

var rig: BodyRig
var tilt := Vector3.ZERO       # the whole body's lean (rotation vector, skeleton space), for the owner to add
var dip := 0.0                 # m the knees have given way
var last_part := ""            # tests
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _tilt_v := Vector3.ZERO
var _dip_v := 0.0
var _bones := PackedInt32Array()
var _spine := PackedInt32Array()
var _legs := PackedInt32Array()  # thigh, calf, foot (left) + thigh, calf, foot (right)
var _leg_m := 0.8
var _busy := false


func _init(r: BodyRig, skel: Skeleton3D) -> void:
	rig = r
	_pos.resize(COUNT)
	_vel.resize(COUNT)
	var p := func(n: String) -> BodyRig.Part: return rig.parts[rig.by_name[n]]
	for n: String in ["chest", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"]:
		_bones.append((p.call(n) as BodyRig.Part).bone)
	_spine = (p.call("chest") as BodyRig.Part).between.duplicate()
	_spine.append(_bones[CHEST])
	for side: String in ["l", "r"]:
		_legs.append_array([(p.call("thigh_" + side) as BodyRig.Part).bone, (p.call("calf_" + side) as BodyRig.Part).bone, (p.call("calf_" + side) as BodyRig.Part).foot])
	_leg_m = skel.get_bone_global_rest(_legs[0]).origin.distance_to(skel.get_bone_global_rest(_legs[1]).origin)


func reset() -> void:
	_pos.fill(Vector3.ZERO)
	_vel.fill(Vector3.ZERO)
	tilt = Vector3.ZERO
	_tilt_v = Vector3.ZERO
	dip = 0.0
	_dip_v = 0.0
	_busy = false


func busy() -> bool:
	return _busy


# A hit that ended at `at` going along `dir` (unit), power 0..1+ (how hard, for this body's size).
func hit(skel: Skeleton3D, at: Vector3, dir: Vector3, power: float, t: Dictionary) -> void:
	var pt: Dictionary = t.parts
	var part := rig.parts[rig.part_at(skel, at, dir)]
	last_part = part.name
	_busy = true
	var w := sqrt(float(t.spring_part))
	var kick := power * w * 1.7  # rad/s for a peak of about `power` rad
	var flat := (dir - rig.up * dir.dot(rig.up)).normalized()
	var back := rig.up.cross(flat)  # turning about this moves the top along the shot
	var joint := skel.get_bone_global_pose(part.bone).origin
	var lever := at - joint
	match part.name:
		"head":
			var turn := (rig.up * 0.16 + (lever - rig.up * lever.dot(rig.up)) * 0.8).cross(dir) / 0.16
			_vel[HEAD] += turn.limit_length(1.6) * kick * float(pt.head)
			_vel[CHEST] += back * kick * float(pt.head) * 0.3
			_tilt_v += back * kick * float(pt.tilt) * 0.6
		"chest":
			var side := lever.dot(rig.right)
			_vel[CHEST] += (back * 0.8 + rig.up * rig.up.dot((rig.right * side).cross(dir)) / 0.14 * float(pt.twist)) * kick * float(pt.chest)
			_vel[HEAD] -= back * kick * float(pt.whip)  # the head stays behind for a moment, then follows
			_vel[ARM_L] += back * kick * 0.5
			_vel[ARM_R] += back * kick * 0.5
			_tilt_v += back * kick * float(pt.tilt)
		"pelvis":
			_vel[CHEST] -= back * kick * float(pt.belly)  # folds over the wound
			_vel[HEAD] -= back * kick * float(pt.belly) * 0.6
			_tilt_v += back * kick * float(pt.tilt) * 0.5
			_dip_v += kick * float(pt.belly_dip_m)
		"thigh_l", "calf_l", "thigh_r", "calf_r":
			var out := 1.0 if part.name.ends_with("_r") else -1.0
			_dip_v += kick * float(pt.leg_dip_m)
			_tilt_v += (rig.fwd * out * 0.9 - back * 0.35) * kick * float(pt.leg_lean)  # over the leg that gives way
			_vel[CHEST] -= rig.fwd * out * kick * float(pt.leg_lean) * 0.7
		_:  # an arm is thrown the way of the shot and drags that shoulder with it
			var left := part.name.ends_with("_l")
			var arm := ARM_L if left else ARM_R
			var hang := (skel.get_bone_global_pose(part.tip).origin - joint).normalized() if part.tip >= 0 else -rig.up
			_vel[arm] += hang.cross(dir) * kick * float(pt.arm)
			_vel[FORE_L if left else FORE_R] += hang.cross(dir) * kick * float(pt.arm) * 0.6
			_vel[CHEST] += rig.up * (rig.right * (-1.0 if left else 1.0)).cross(dir).dot(rig.up) * kick * float(pt.arm) * float(pt.twist) * 0.7
			_tilt_v += back * kick * float(pt.tilt) * 0.5


# After the clip: moves the springs on by delta and turns the bones (bones = false far away: only tilt).
func apply(skel: Skeleton3D, delta: float, t: Dictionary, bones: bool) -> void:
	if not _busy:
		return
	var dt := minf(delta, 0.05)
	var k := float(t.spring_part)
	var c := float(t.damping_part)
	var most := 0.0
	for i in COUNT:
		var soft := 0.6 if i >= ARM_L else 1.0
		var v := _vel[i] + (-k * soft * _pos[i] - c * soft * _vel[i]) * dt
		var p := (_pos[i] + v * dt).limit_length(float(t.max_part_rad))
		_vel[i] = v
		_pos[i] = p
		most = maxf(most, p.length_squared() + v.length_squared() * 0.01)
	_tilt_v += (-float(t.spring) * tilt - float(t.damping) * _tilt_v) * dt
	tilt = (tilt + _tilt_v * dt).limit_length(deg_to_rad(float(t.flinch_max_deg)))
	_dip_v += (-k * 0.5 * dip - c * 0.8 * _dip_v) * dt
	dip = clampf(dip + _dip_v * dt, 0.0, float(t.max_dip_m))
	if dip == 0.0 and _dip_v < 0.0:
		_dip_v = 0.0
	if maxf(most, tilt.length_squared() + dip) < 0.00004:
		reset()
		return
	if not bones:
		return
	var n := _spine.size()
	for b in _spine:
		_turn(skel, b, _pos[CHEST] / n)
	for i in range(HEAD, COUNT):
		_turn(skel, _bones[i], _pos[i])
	if dip > 0.002:
		bend_knees(skel, dip)


# Both knees give: the pelvis drops by d (skeleton space metres) with the feet staying where they are.
func bend_knees(skel: Skeleton3D, d: float) -> void:
	var a := acos(clampf(1.0 - d / (2.0 * _leg_m), -1.0, 1.0))
	for s in 2:
		_turn(skel, _legs[s * 3], rig.right * a)
		_turn(skel, _legs[s * 3 + 1], -rig.right * a * 2.0)
		if _legs[s * 3 + 2] >= 0 and skel.get_bone_parent(_legs[s * 3 + 2]) == _legs[s * 3 + 1]:
			_turn(skel, _legs[s * 3 + 2], rig.right * a)
	var pelvis := rig.parts[0].bone
	var par := skel.get_bone_parent(pelvis)
	var down := -rig.up * d
	skel.set_bone_pose_position(pelvis, skel.get_bone_pose_position(pelvis) + (skel.get_bone_global_pose(par).basis.inverse() * down if par >= 0 else down))


static func _turn(skel: Skeleton3D, bone: int, r: Vector3) -> void:
	var a := r.length()
	if a > 0.0015:
		ArmIK._rotate_global(skel, bone, Basis(r / a, a))
