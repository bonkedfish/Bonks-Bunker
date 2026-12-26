# Ragdoll - D-214 one falling body: eleven physics bodies (pelvis, chest, head, arms, legs) with jointed limits that take
# over a character's skeleton in the pose it died in, fall, settle, and are switched off again with the pose left standing
# in the skeleton. Made straight on the physics server and kept: launch() only resizes and places them, so a death costs
# a fraction of a millisecond. (Not PhysicalBone3D: those are nodes inside each skeleton, they can't be shared between
# bodies and don't take the scale our models stand at.)
# Joints are set up in the pose of death: hinges bend in the plane the elbow / knee is bent in now, and limits open as far
# as that pose needs, so nothing snaps on the first step. Parts don't touch players, zombies or each other - only the world.
# Looks only, every peer its own. Numbers: data/tuning/ragdoll.json. Depends on: BodyRig, PhysicsServer3D (Jolt).
class_name Ragdoll
extends RefCounted

const WORLD_MASK := 1

var active := false            # simulating
var skel: Skeleton3D
var age := 0.0
var thud := 0.0                # m/s the body hit the ground with this step (0 = it didn't)
var carry: Node3D              # a weapon still in a hand (drawn beside the skeleton), carry_bone = that hand
var carry_bone := -1
var _carry_rel := Transform3D.IDENTITY
var cost_us := 0               # last step, for tests
var _t: Dictionary
var _rig: BodyRig
var _bodies: Array[RID] = []
var _shapes: Array[RID] = []   # main shape of each part
var _toes: Array[RID] = []     # extra ball at the toes (calves), RID() elsewhere
var _joints: Array[RID] = []   # joint to the parent part, RID() for the pelvis
var _live := PackedByteArray() # part in use (a crawler has no legs)
var _g0: Array[Quaternion] = []     # part rotation relative to its parent part at launch
var _between0: Array = []           # part -> Array[Quaternion], each between-bone relative to the parent part at launch
var _link0: Array[Quaternion] = []  # rotation of the bone's own parent relative to the last mapped bone at launch
var _now: Array[Quaternion] = []    # part rotation, skeleton space
var _foot0: Array[Quaternion] = []
var _kit_foot: Array[Transform3D] = []  # kit rigs hang the feet off the root: foot relative to the calf
var _loose := PackedByteArray()         # and the thighs off another bone than the pelvis: placed by hand, not by their parent
var _loose_at := PackedVector3Array()   # where that is, relative to the parent part
var _root_inv := Transform3D.IDENTITY  # pelvis' parent bone, skeleton space, inverted
var _still := 0.0
var _size := 1.0
var _late := 0.0
var _fall_v := 0.0
var _nudges := 0
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ONE, WORLD_MASK)
var _grips := false
var _slick := false
var _lean_side := 1.0
var _hit_dir := Vector3.FORWARD


func _init() -> void:
	_t = BodyRig.tuning()
	var ps := PhysicsServer3D
	for key: String in _t.parts:
		var d: Dictionary = _t.parts[key]
		var b := ps.body_create()
		ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_RIGID)
		ps.body_set_collision_layer(b, 0)
		ps.body_set_collision_mask(b, WORLD_MASK)
		ps.body_set_enable_continuous_collision_detection(b, true)  # a shin swinging down on a step must not end up in it
		var s := RID()
		match str(d.shape):
			"box": s = ps.box_shape_create()
			"sphere": s = ps.sphere_shape_create()
			_: s = ps.capsule_shape_create()
		_bodies.append(b)
		_shapes.append(s)
		_toes.append(ps.sphere_shape_create() if d.has("toe") else RID())
		_joints.append(ps.joint_create() if d.has("parent") else RID())
		_live.append(0)
		_loose.append(0)
		_loose_at.append(Vector3.ZERO)
		for a: Array in [_g0, _link0, _now, _foot0]:
			a.append(Quaternion.IDENTITY)
		_between0.append([] as Array[Quaternion])
		_kit_foot.append(Transform3D.IDENTITY)


func free_rids() -> void:
	stop()
	for list: Array in [_joints, _bodies, _shapes, _toes]:
		for r: RID in list:
			if r.is_valid():
				PhysicsServer3D.free_rid(r)
		list.clear()


# After launch(): this node goes with the hand (a raider's gun).
func hold(node: Node3D, bone: int) -> void:
	carry = node
	carry_bone = bone
	_carry_rel = (skel.global_transform * skel.get_bone_global_pose(bone)).affine_inverse() * node.global_transform


# Take over `s` as it stands. vel: how the character was moving. hit_at / hit_dir / kick (m/s, 0 = nothing): what killed
# it (world space). trunk: how deep this model's chest and hips are. hidden: bones shrunk to nothing (a crawler's legs) - their parts are left out.
func launch(s: Skeleton3D, rig: BodyRig, height: float, width: float, vel: Vector3, hit_at: Vector3, hit_dir: Vector3,
		kick: float, head: bool, hidden: PackedInt32Array, trunk := {}) -> void:
	stop()
	skel = s
	_rig = rig
	age = 0.0
	_still = 0.0
	_late = 0.0
	_nudges = 0
	_grips = false
	_slick = false
	_lean_side = 1.0 if randf() < 0.5 else -1.0
	_hit_dir = Vector3(hit_dir.x + 0.01, 0.0, hit_dir.z)
	_fall_v = 0.0
	thud = 0.0
	active = true
	var ps := PhysicsServer3D
	var space := s.get_world_3d().space
	var g := s.global_transform
	var gr := g.basis.orthonormalized()
	var k := height / float(_t.ref_height_m)
	_size = k
	var lt: Dictionary = _t.launch
	var st: Dictionary = _t.settle
	var at: Array[Transform3D] = []
	var centre: Array[Vector3] = []
	var feet_y := INF
	for i in rig.parts.size():
		var p := rig.parts[i]
		var pose := s.get_bone_global_pose(p.bone)
		at.append(Transform3D(gr * pose.basis.orthonormalized(), g * pose.origin))
		_live[i] = 0 if p.bone in hidden or (p.parent >= 0 and _live[p.parent] == 0) else 1
		feet_y = minf(feet_y, at[i].origin.y)
	var head_y: float = maxf(at[rig.by_name.head].origin.y, feet_y + 0.4)
	for i in rig.parts.size():
		centre.append(at[i].origin)
		if _live[i] == 0:
			continue
		var p := rig.parts[i]
		var b := _bodies[i]
		var inv := at[i].affine_inverse()
		var wide := k * width
		var shape_x := Transform3D(Basis(p.rest_rot).inverse() * Basis(rig.right, rig.up, -rig.fwd), Vector3.ZERO)
		ps.body_clear_shapes(b)
		if p.tip >= 0:  # a limb: from its joint to the next one
			var end := g * s.get_bone_global_pose(p.tip).origin
			var along := (end - at[i].origin)
			var dir := along.normalized()
			end += dir * float(p.d.get("past_m", 0.0)) * k
			var rad := float(p.d.radius) * wide
			var free := true
			if p.foot >= 0:  # a leg standing half inside the next step (feet overlap stairs): only the part outside is solid
				_ray.from = at[i].origin
				_ray.to = end + dir * rad
				var blocked := s.get_world_3d().direct_space_state.intersect_ray(_ray)
				if not blocked.is_empty() and (blocked.position as Vector3).distance_to(at[i].origin) < (end - at[i].origin).length() * 0.92:
					end = (blocked.position as Vector3) - dir * rad
					free = false
			var length := maxf((end - at[i].origin).length() + rad * 0.6, rad * 2.02)
			centre[i] = (at[i].origin + end) * 0.5
			ps.shape_set_data(_shapes[i], {"radius": rad, "height": length})
			ps.body_add_shape(b, _shapes[i], inv * Transform3D(_y_along(dir), centre[i]))
			if free and _toes[i].is_valid() and p.toe >= 0 and p.foot >= 0:
				var foot_rest := s.get_bone_global_rest(p.foot).affine_inverse() * s.get_bone_global_rest(p.toe).origin
				var toe := (g.basis.get_scale().x * (s.get_bone_pose_position(p.foot) + Basis(p.foot_limp) * foot_rest))
				ps.shape_set_data(_toes[i], 0.035 * wide)
				ps.body_add_shape(b, _toes[i], Transform3D(Basis.IDENTITY, toe))
		else:
			shape_x.origin = Basis(p.rest_rot).inverse() * rig.up * float(p.d.get("up_m", 0.0)) * k
			if p.mid >= 0:  # the chest: between its own bone and the neck, wherever this rig puts them
				shape_x.origin = inv * at[i].origin.lerp(g * s.get_bone_global_pose(p.mid).origin, 0.45)
			centre[i] = at[i] * shape_x.origin
			if p.d.has("size"):
				var z: Array = p.d.size
				var bf: Array = trunk.get(p.name, p.d.back_front)
				shape_x.origin += Basis(p.rest_rot).inverse() * rig.fwd * (float(bf[1]) - float(bf[0])) * 0.5 * k
				ps.shape_set_data(_shapes[i], Vector3(float(z[0]) * wide, float(z[1]) * k, (float(bf[0]) + float(bf[1])) * k) * 0.5)
			else:
				ps.shape_set_data(_shapes[i], float(p.d.radius) * k)
			ps.body_add_shape(b, _shapes[i], shape_x)
		ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_MASS, float(p.d.mass) * k * k * wide)
		ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, float(_t.limb_friction if p.tip >= 0 else _t.friction))
		ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, 0.0)
		ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE, float(_t.gravity))
		ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, float(st.damp))
		ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, float(st.damp_ang))
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, at[i])
	_remember(s, at, gr)
	# pushes: the way it was going (feet catch, head keeps going), then the hit, strongest where it landed
	for i in rig.parts.size():
		if _live[i] == 0:
			continue
		var h := clampf((centre[i].y - feet_y) / (head_y - feet_y), 0.0, 1.0)
		var v := vel * lerpf(float(lt.run_low), float(lt.run_high), h)
		if kick > 0.0:
			var near := exp(-centre[i].distance_to(hit_at) / (float(lt.reach_m) * k))
			var push := kick * maxf(near, float(lt.rest) * (0.4 if head else 1.0) * (0.35 + 0.65 * h))
			v += hit_dir * push + Vector3.UP * push * float(lt.lift)
		if rig.parts[i].name.begins_with("thigh") and absf(vel.x) + absf(vel.z) < 2.0:
			var inward := 1.0 if rig.parts[i].name.ends_with("_l") else -1.0
			v += (gr * rig.fwd) * float(lt.knees) * randf_range(0.6, 1.4) + (gr * rig.right) * inward * float(lt.knees_in)
		var b := _bodies[i]
		ps.body_set_space(b, space)
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v.limit_length(float(_t.max_mps)))
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3(randf_range(-1, 1), randf_range(-1, 1),
			randf_range(-1, 1)) * float(lt.spin))
	for i in rig.parts.size():
		if _live[i] == 1 and rig.parts[i].parent >= 0:
			_join(s, i, at, g, gr)


static func _y_along(dir: Vector3) -> Basis:
	var x := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, dir, x.cross(dir))


# Joint of part i to its parent part, in the pose it is in now.
func _join(s: Skeleton3D, i: int, at: Array[Transform3D], g: Transform3D, gr: Basis) -> void:
	var p := _rig.parts[i]
	var par := _rig.parts[p.parent]
	var ps := PhysicsServer3D
	var turn := at[i].basis * Basis(p.rest_rot).inverse()                    # part: rest -> now (from skeleton space)
	var pturn := at[p.parent].basis * Basis(par.rest_rot).inverse()
	var anchor := at[i].origin
	if not p.between.is_empty():
		anchor = g * s.get_bone_global_pose(p.between[p.between.size() / 2]).origin
		if p.between.size() == 1:  # the neck and the head bend half each
			anchor = anchor.lerp(at[i].origin, 0.5)
	var a_inv := at[p.parent].affine_inverse()
	var b_inv := at[i].affine_inverse()
	if str(p.d.joint) == "hip":  # its own reach forward / back and out / in: people sit, but they don't do the splits
		var fl: Array = p.d.flex
		var ab: Array = p.d.out
		var side := -1.0 if p.name.ends_with("_l") else 1.0
		var ahead := deg_to_rad((float(fl[0]) + float(fl[1])) * 0.5)
		var apart := deg_to_rad((float(ab[0]) + float(ab[1])) * 0.5) * side
		var mid := pturn * Basis(_rig.fwd, apart) * Basis(_rig.right, ahead)
		var fa := Basis(mid * -_rig.up, mid * _rig.right.cross(-_rig.up), mid * _rig.right)
		var is_now := (g * s.get_bone_global_pose(p.tip).origin - at[i].origin).normalized()
		var fb := Basis(ArmIK._arc(fa.x, is_now)) * fa
		var loc := fa.inverse() * is_now
		var spans := [deg_to_rad(float(p.d.twist)),
			maxf(deg_to_rad((float(ab[1]) - float(ab[0])) * 0.5), absf(atan2(loc.z, loc.x)) + 0.05),
			maxf(deg_to_rad((float(fl[1]) - float(fl[0])) * 0.5), absf(atan2(loc.y, loc.x)) + 0.05)]
		ps.joint_make_generic_6dof(_joints[i], _bodies[p.parent], a_inv * Transform3D(fa, anchor), _bodies[i], b_inv * Transform3D(fb, anchor))
		for ax in 3:
			ps.generic_6dof_joint_set_flag(_joints[i], ax, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_LINEAR_LIMIT, true)
			ps.generic_6dof_joint_set_param(_joints[i], ax, PhysicsServer3D.G6DOF_JOINT_LINEAR_LOWER_LIMIT, 0.0)
			ps.generic_6dof_joint_set_param(_joints[i], ax, PhysicsServer3D.G6DOF_JOINT_LINEAR_UPPER_LIMIT, 0.0)
			ps.generic_6dof_joint_set_flag(_joints[i], ax, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_ANGULAR_LIMIT, true)
			ps.generic_6dof_joint_set_param(_joints[i], ax, PhysicsServer3D.G6DOF_JOINT_ANGULAR_LOWER_LIMIT, -minf(spans[ax], 3.0))
			ps.generic_6dof_joint_set_param(_joints[i], ax, PhysicsServer3D.G6DOF_JOINT_ANGULAR_UPPER_LIMIT, minf(spans[ax], 3.0))
	elif str(p.d.joint) == "cone":
		var n: Array = p.d.neutral
		var side := -1.0 if p.name.ends_with("_l") else 1.0
		var want := (pturn * (_rig.right * float(n[0]) * side + _rig.up * float(n[1]) + _rig.fwd * float(n[2]))).normalized()
		var is_now := (turn * _rig.up).normalized()
		if p.tip >= 0:
			is_now = (g * s.get_bone_global_pose(p.tip).origin - at[i].origin).normalized()
		var fa := _x_along(want)
		var fb := Basis(ArmIK._arc(want, is_now)) * fa
		var swing := maxf(deg_to_rad(float(p.d.swing)), want.angle_to(is_now) + 0.06)
		ps.joint_make_cone_twist(_joints[i], _bodies[p.parent], a_inv * Transform3D(fa, anchor), _bodies[i], b_inv * Transform3D(fb, anchor))
		ps.cone_twist_joint_set_param(_joints[i], PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN, minf(swing, PI * 0.95))
		ps.cone_twist_joint_set_param(_joints[i], PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN, deg_to_rad(float(p.d.twist)))
	else:
		var upper := (at[i].origin - at[p.parent].origin).normalized()
		var lower := (g * s.get_bone_global_pose(p.tip).origin - at[i].origin).normalized() if p.tip >= 0 else upper
		var toward := (pturn * (_rig.fwd if str(p.d.bend) == "forward" else -_rig.fwd))
		var axis := upper.cross(toward)
		if axis.length() < 0.2:  # an arm held straight forward: it bends upward
			axis = upper.cross(pturn * _rig.up)
		axis = axis.normalized()
		var bent := upper.angle_to(lower)
		var plane := upper.cross(lower)
		if bent > 0.2 and plane.normalized().dot(axis) > 0.0:
			axis = plane.normalized()  # the plane it is bent in now
		elif bent > 0.2:
			bent = -bent if plane.normalized().dot(axis) < -0.5 else 0.0
		var f := _z_along(axis)
		var lo := deg_to_rad(float(p.d.min)) - bent
		var hi := deg_to_rad(float(p.d.max)) - bent
		ps.joint_make_hinge(_joints[i], _bodies[p.parent], a_inv * Transform3D(f, anchor), _bodies[i], b_inv * Transform3D(f, anchor))
		ps.hinge_joint_set_flag(_joints[i], PhysicsServer3D.HINGE_JOINT_FLAG_USE_LIMIT, true)
		ps.hinge_joint_set_param(_joints[i], PhysicsServer3D.HINGE_JOINT_LIMIT_LOWER, minf(lo, -0.02))
		ps.hinge_joint_set_param(_joints[i], PhysicsServer3D.HINGE_JOINT_LIMIT_UPPER, maxf(hi, 0.02))
	ps.joint_disable_collisions_between_bodies(_joints[i], true)


static func _x_along(x: Vector3) -> Basis:
	var y := x.cross(Vector3.FORWARD if absf(x.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


static func _z_along(z: Vector3) -> Basis:
	var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, z.cross(x), z)


# What stays as it was in the pose of death: the bends between parts, the collarbones, the feet.
func _remember(s: Skeleton3D, at: Array[Transform3D], gr: Basis) -> void:
	var inv := gr.inverse()
	for i in _rig.parts.size():
		var p := _rig.parts[i]
		_now[i] = (inv * at[i].basis).get_rotation_quaternion()
		var own := s.get_bone_parent(p.bone)
		if p.parent < 0:
			_root_inv = s.get_bone_global_pose(own).affine_inverse() if own >= 0 else Transform3D.IDENTITY
			continue
		var pq := _now[p.parent].inverse()
		_g0[i] = pq * _now[i]
		var list: Array[Quaternion] = _between0[i]
		list.clear()
		for b in p.between:
			list.append(pq * s.get_bone_global_pose(b).basis.get_rotation_quaternion())
		_link0[i] = pq * s.get_bone_global_pose(own).basis.get_rotation_quaternion() if own >= 0 else Quaternion.IDENTITY
		var up_to := own
		while up_to >= 0 and up_to != _rig.parts[p.parent].bone:
			up_to = s.get_bone_parent(up_to)
		_loose[i] = 1 if up_to < 0 else 0
		if up_to < 0:
			_loose_at[i] = s.get_bone_global_pose(_rig.parts[p.parent].bone).affine_inverse() * s.get_bone_global_pose(p.bone).origin
		if p.foot >= 0:
			_foot0[i] = s.get_bone_pose_rotation(p.foot)
			if s.get_bone_parent(p.foot) != p.bone:
				_kit_foot[i] = s.get_bone_global_pose(p.bone).affine_inverse() * s.get_bone_global_pose(p.foot)


# One physics step: the bodies' pose into the bones. False once it has settled (or fallen out of the world).
func step(delta: float) -> bool:
	if not active:
		return false
	var t0 := Time.get_ticks_usec()
	if not is_instance_valid(skel) or not skel.is_inside_tree():
		stop()
		return false
	age += delta
	var ps := PhysicsServer3D
	var st: Dictionary = _t.settle
	var g := skel.global_transform
	var inv_rot := g.basis.orthonormalized().inverse()
	var fastest := 0.0
	var turning := 0.0
	thud = 0.0
	var late := clampf((age - float(st.damp_from_s)) / (float(st.damp_to_s) - float(st.damp_from_s)), 0.0, 1.0)
	var set_damp := late - _late > 0.1
	if set_damp:
		_late = late
	var grip := age > 0.9 and not _grips  # limbs slide while it falls, not after (it would creep down every slope)
	_grips = _grips or grip
	var measure := Engine.get_physics_frames() % 3 == 0
	for i in _rig.parts.size():
		if _live[i] == 0:
			continue
		var p := _rig.parts[i]
		var b := _bodies[i]
		var x: Transform3D = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var q := (inv_rot * x.basis).get_rotation_quaternion()
		_now[i] = q
		if p.parent < 0:
			if not x.origin.is_finite() or x.origin.y < g.origin.y - 40.0:
				stop()
				return false
			skel.set_bone_pose_position(p.bone, _root_inv * (g.affine_inverse() * x.origin))
			skel.set_bone_pose_rotation(p.bone, _root_inv.basis.get_rotation_quaternion() * q)
			var v: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
			if _fall_v < -float(_t.sound.min_drop_mps) and v.y > _fall_v * 0.4:
				thud = -_fall_v
			_fall_v = v.y
		else:
			var pq := _now[p.parent]
			var rel := pq.inverse() * q
			var list: Array[Quaternion] = _between0[i]
			var prev := _link0[i]
			var n := list.size()
			if n > 0:  # the lower back and the neck take their share of the bend
				var bend := rel * _g0[i].inverse()
				prev = Quaternion.IDENTITY
				for j in n:
					var bq := Quaternion.IDENTITY.slerp(bend, float(j + 1) / float(n + 1)) * list[j]
					skel.set_bone_pose_rotation(p.between[j], prev.inverse() * bq)
					prev = bq
			if _loose[i] == 1:
				var over := skel.get_bone_parent(p.bone)
				var og := skel.get_bone_global_pose(over) if over >= 0 else Transform3D.IDENTITY
				skel.set_bone_pose_position(p.bone, og.affine_inverse() * (skel.get_bone_global_pose(_rig.parts[p.parent].bone) * _loose_at[i]))
				skel.set_bone_pose_rotation(p.bone, og.basis.get_rotation_quaternion().inverse() * q)
			else:
				skel.set_bone_pose_rotation(p.bone, prev.inverse() * rel)
			if p.foot >= 0:
				if skel.get_bone_parent(p.foot) == p.bone:
					if age < 0.7:
						skel.set_bone_pose_rotation(p.foot, _foot0[i].slerp(p.foot_limp, smoothstep(0.0, 0.6, age)))
				else:
					var fg := skel.get_bone_global_pose(p.bone) * _kit_foot[i]
					var fp := skel.get_bone_parent(p.foot)
					var fl := (skel.get_bone_global_pose(fp).affine_inverse() if fp >= 0 else Transform3D.IDENTITY) * fg
					skel.set_bone_pose_position(p.foot, fl.origin)
					skel.set_bone_pose_rotation(p.foot, fl.basis.get_rotation_quaternion())
		if grip:
			ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, float(_t.friction))
		if set_damp:
			ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, lerpf(float(st.damp), float(st.damp_late), late))
			ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, lerpf(float(st.damp_ang), float(st.damp_ang_late), late))
		if measure or age < 0.5:
			var lv: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
			var av: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
			fastest = maxf(fastest, lv.length())
			turning = maxf(turning, av.length())
			if lv.length() > float(_t.max_mps):
				ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, lv.limit_length(float(_t.max_mps)))
			if av.length() > float(_t.max_radps):
				ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, av.limit_length(float(_t.max_radps)))
	if age > 0.4:
		_reach_knees()
	if measure and age > float(st.topple_from_s) and age < 4.5:
		_topple(float(st.topple_mps2) * delta * 3.0)
	if measure and age > float(st.min_s):
		_still = _still + delta * 3.0 if fastest < float(st.still_mps) and turning < float(st.still_radps) else 0.0
	if carry and is_instance_valid(carry):
		carry.global_transform = g * skel.get_bone_global_pose(carry_bone) * _carry_rel
	cost_us = Time.get_ticks_usec() - t0
	if _still >= float(st.still_s) and _nudges < 2 and age < float(st.max_s) - 2.0 and _propped(float(st.propped_m) * _size):
		_nudges += 1
		_still = 0.0
		_push(float(st.nudge_mps))
	if _still >= float(st.still_s) or age > float(st.max_s):
		stop()
		return false
	return true


# At rest, but on its hands and knees.
func _propped(over: float) -> bool:
	var low := INF
	var high := -INF
	for i in _bodies.size():
		if _live[i] == 1:
			var y: float = (PhysicsServer3D.body_get_state(_bodies[i], PhysicsServer3D.BODY_STATE_TRANSFORM) as Transform3D).origin.y
			low = minf(low, y)
			if _rig.parts[i].name in ["pelvis", "chest"]:
				high = maxf(high, y)
	return high - low > over


# The bones follow the bodies' turns from the hips down; where a wedged leg's joints give (stairs), its knee would end up
# up to 12 cm away, inside the step: what is over give_m is taken up by letting that thigh reach a little farther.
func _reach_knees() -> void:
	for part: String in ["calf_l", "calf_r"]:
		var i: int = _rig.by_name[part]
		if _live[i] == 0:
			continue
		var bone := _rig.parts[i].bone
		var over := skel.get_bone_parent(bone)
		if over != _rig.parts[_rig.parts[i].parent].bone:
			continue
		var x: Transform3D = PhysicsServer3D.body_get_state(_bodies[i], PhysicsServer3D.BODY_STATE_TRANSFORM)
		var pg := skel.global_transform * skel.get_bone_global_pose(over)
		var base := skel.get_bone_rest(bone).origin
		var off := x.origin - pg * base
		var more := off.normalized() * maxf(off.length() - float(_t.settle.give_m), 0.0)
		skel.set_bone_pose_position(bone, base + pg.basis.inverse() * more)


# Sitting or kneeling with the trunk upright: nobody holds it up, so it goes the way it leans.
func _topple(dv: float) -> void:
	var slick := _tip(dv)
	if slick != _slick:  # forehead, hands and knees slide along what holds them, and grip again once it is down
		_slick = slick
		for i in _bodies.size():
			if _live[i] == 1:
				PhysicsServer3D.body_set_param(_bodies[i], PhysicsServer3D.BODY_PARAM_FRICTION, 0.1 if slick else float(_t.friction))


# True while it has to slide off something it kneels against.
func _tip(dv: float) -> bool:
	var ps := PhysicsServer3D
	var slick := false
	var chest: RID = _bodies[_rig.by_name.chest]
	var c: Transform3D = ps.body_get_state(chest, PhysicsServer3D.BODY_STATE_TRANSFORM)
	var p: Transform3D = ps.body_get_state(_bodies[0], PhysicsServer3D.BODY_STATE_TRANSFORM)
	_fold_legs(p, dv)
	var up := c.origin - p.origin
	if up.y < up.length() * 0.62:
		_stretch()
		return false
	var v := Vector3(up.x, 0.0, up.z)
	v = (v if v.length() > 0.03 else _hit_dir).normalized() * dv
	if age > 1.4:  # something holds it up: slumped back against a wall it may sit there, on its knees it slides off sideways
		var rest := Basis(_rig.parts[_rig.by_name.chest].rest_rot).inverse()
		if v.dot(c.basis * (rest * _rig.fwd)) < 0.0:
			return false
		var side := c.basis * (rest * _rig.right)
		v = Vector3(side.x, 0.0, side.z).normalized() * _lean_side * dv * 3.0
		slick = true
	for b: RID in [chest, _bodies[_rig.by_name.head]]:
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, (ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY) as Vector3) + v)
	_still = 0.0
	return slick


# Down, but folded over its own legs like somebody praying: head and shins slide apart, as the fall would have carried them.
func _stretch() -> void:
	var ps := PhysicsServer3D
	var l: int = _rig.by_name.calf_l
	var r: int = _rig.by_name.calf_r
	if _live[l] == 0 or age > 3.0:
		return
	var head: Transform3D = ps.body_get_state(_bodies[_rig.by_name.head], PhysicsServer3D.BODY_STATE_TRANSFORM)
	var hips: Transform3D = ps.body_get_state(_bodies[0], PhysicsServer3D.BODY_STATE_TRANSFORM)
	var a: Transform3D = ps.body_get_state(_bodies[l], PhysicsServer3D.BODY_STATE_TRANSFORM)
	var b: Transform3D = ps.body_get_state(_bodies[r], PhysicsServer3D.BODY_STATE_TRANSFORM)
	var knees := (a.origin + b.origin) * 0.5
	var out := head.origin - knees
	if out.length() > float(_t.settle.curled) * (head.origin.distance_to(hips.origin) + hips.origin.distance_to(knees)):
		return
	out = Vector3(out.x, 0.0, out.z).normalized() * float(_t.settle.stretch_mps2) * 0.05
	for i: int in [_rig.by_name.head, _rig.by_name.chest, l, r]:
		ps.body_set_state(_bodies[i], PhysicsServer3D.BODY_STATE_SLEEPING, false)
		ps.body_set_state(_bodies[i], PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,
			(ps.body_get_state(_bodies[i], PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY) as Vector3) + (-out if i == l or i == r else out))
	_still = 0.0


# Straight legs wedged apart can hold the hips up like a trestle: the knees give, forward and inward.
func _fold_legs(hips: Transform3D, dv: float) -> void:
	var ps := PhysicsServer3D
	var turn := hips.basis * Basis(_rig.parts[0].rest_rot).inverse()
	for side: String in ["l", "r"]:
		var i: int = _rig.by_name["calf_" + side]
		if _live[i] == 0:
			continue
		var knee: Transform3D = ps.body_get_state(_bodies[i], PhysicsServer3D.BODY_STATE_TRANSFORM)
		if hips.origin.y - knee.origin.y < float(_t.settle.hips_up_m) * _size:
			continue
		_still = 0.0
		var fwd := turn * _rig.fwd
		if age > 1.2:  # still up: it kneels against something, so the hips slide back and off to one side
			var off := (turn * _rig.right) * _lean_side - fwd
			for b: RID in [_bodies[0], _bodies[_rig.by_name["thigh_" + side]]]:
				ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
				ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, (ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY) as Vector3) + Vector3(off.x, -0.4, off.z) * dv)
			continue
		var v := Vector3(fwd.x, 0.0, fwd.z).limit_length(1.0) * 1.3 + (turn * _rig.right) * (1.0 if side == "l" else -1.0) * 0.8 + Vector3.DOWN * 0.5
		for b: RID in [_bodies[i], _bodies[_rig.by_name["thigh_" + side]]]:
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, (ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY) as Vector3) + v * dv)


# Tips the trunk over sideways, the arms with it.
func _push(mps: float) -> void:
	var a := randf() * TAU
	var v := Vector3(cos(a), 0.0, sin(a)) * mps
	for i in _bodies.size():
		if _live[i] == 1:
			PhysicsServer3D.body_set_state(_bodies[i], PhysicsServer3D.BODY_STATE_SLEEPING, false)
			PhysicsServer3D.body_set_state(_bodies[i], PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,
				v * (1.0 if _rig.parts[i].tip < 0 else 0.3))


# A push on a body still falling (a blast next to it).
func shove(from: Vector3, mps: float, radius: float) -> void:
	if not active:
		return
	for i in _bodies.size():
		if _live[i] == 0:
			continue
		var x: Transform3D = PhysicsServer3D.body_get_state(_bodies[i], PhysicsServer3D.BODY_STATE_TRANSFORM)
		var to := x.origin - from
		var f := 1.0 - to.length() / radius
		if f > 0.0:
			var v: Vector3 = PhysicsServer3D.body_get_state(_bodies[i], PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
			PhysicsServer3D.body_set_state(_bodies[i], PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v + (to.normalized() + Vector3.UP * 0.4) * mps * f)


# Out of the physics world; the bones keep the pose they have.
func stop() -> void:
	active = false
	skel = null
	carry = null
	for i in _bodies.size():
		if _live[i] == 1:
			if _joints[i].is_valid():
				PhysicsServer3D.joint_clear(_joints[i])
			PhysicsServer3D.body_set_space(_bodies[i], RID())
			_live[i] = 0


# Tests: how far (m) the farthest joint has come apart, and the lowest part centre.
func check() -> Dictionary:
	var gap := 0.0
	var low := INF
	var where := ""
	for i in _bodies.size():
		if _live[i] == 0:
			continue
		var x: Transform3D = PhysicsServer3D.body_get_state(_bodies[i], PhysicsServer3D.BODY_STATE_TRANSFORM)
		low = minf(low, x.origin.y)
		var bone_at := skel.global_transform * skel.get_bone_global_pose(_rig.parts[i].bone).origin
		if bone_at.distance_to(x.origin) > gap:
			gap = bone_at.distance_to(x.origin)
			where = _rig.parts[i].name
	return {"gap": gap, "low": low, "part": where}
