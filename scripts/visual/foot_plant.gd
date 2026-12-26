# FootPlant - D-214: keeps a walking or standing body's feet on the ground, after its clip has posed it. The standing
# foot stays where it is on the ground while the body moves over it; a foot in the air follows the clip; both sit on
# the real ground under them (one ray a foot: slopes, curbs, stairs), tilted with it, toes never through it. The hips
# drop when a foot needs it and glide over steps the capsule jumps up. A standing body that turns or is pushed takes
# steps instead of sliding. Works in the frame the feet live in (`base`: the body without its lean), so leaning moves
# hips and up only. One per CharacterAnimator, made when the body first comes near; share() keeps the number of
# bodies that get it at the cap by drawing the radius in. Tuning: data/art/character_models.json "foot_plant".
# Presentation only, every peer. Depends on: HumanoidRetarget (bone names), StrideClip (who stands when), Skeleton3D.
class_name FootPlant
extends RefCounted

const WORLD_MASK := 1
const WINDOW := 6
const GENTLE := 0.96  # normal.y: slopes up to ~16 deg are followed exactly, steeper bits (ramps, steps) are eased over
const SOFT := 0.975  # of the leg's length: from here on a leg gives instead of snapping straight
const FULL := 0.999


class Foot:
	var thigh := -1
	var calf := -1
	var foot := -1
	var ball := -1
	var parent := -1
	var heel_h := 0.0        # m the ankle / ball joints rest above the floor (character node space)
	var ball_h := 0.0
	var off := Vector3.ZERO  # world, flat: how far the foot is held from where the clip has it
	var yaw := 0.0           # rad, the same for its direction
	var was := Vector3.INF   # world: the clip's contact point last frame (heel and ball)
	var was_b := Vector3.ZERO
	var on := 1.0            # 0 in the air .. 1 standing
	var firm := 1.0          # `on` eased over a few frames: how much the ground and the leg's full length count
	var grip := 1.0          # how firmly it holds its place on the ground: taken and given up over a few frames
	var shift := Vector3.ZERO # world: the step's stretch / the narrow stance last frame
	var out := Vector3.ZERO  # world: where the ankle went last frame, and how fast
	var vel := Vector3.ZERO
	var step := -1.0         # a step taken on the spot: 0..1 through it, -1 none
	var step_s := 0.3
	var from := Vector3.ZERO
	var from_yaw := 0.0
	var ground := 0.0        # m, world height under the foot now (eased while it swings)
	var plane_y := 0.0       # the ground's height at cast_at (its slope: normal)
	var ease := 0.0          # m: what is left of a sudden change (a curb), running out
	var normal := Vector3.UP
	var tilt := Vector3.UP   # the normal, eased: what the foot leans to
	var cast_at := Vector3.INF
	var lift := 1.0          # habits: how high it lifts (a dragged leg: little)
	var splay := 0.0         # habits: rad this foot turns out
	var over_nothing := false
	var fresh := true


static var _query: PhysicsRayQueryParameters3D
static var _radius := -1.0
static var _count := 0
static var _window := -1
static var _t := {}

var _counted := -1
var feet: Array[Foot] = [Foot.new(), Foot.new()]
var pelvis := -1
var valid := false
var stance := 1.0     # how far apart the feet stand against the clip (standing still only)
var weight := 0.0     # eased 0..1: how much of it shows
var landed := 0       # bit 1 left, bit 2 right came down this frame
var hold_yaw := 0.0   # rad/s the base turns (for steps on the spot)
var debug_error := 0.0  # m: the farthest a foot stayed from where it should be last frame (tests)
var _to_node := Transform3D.IDENTITY  # skeleton space -> character node space
var _drop := 0.0
var _base_y := INF
var _last_base := Transform3D.IDENTITY
var _still := 0.0     # s since the base last moved
var _air := false
var _mode := 2        # walking, loose, standing


static func tuning(t: Dictionary) -> void:
	_t = t
	_radius = float(t.near_m)


# How much planting this body gets at `d` metres from the camera (0 = none). Bodies are counted over WINDOW physics
# ticks, each once: more than the cap draw the radius in, fewer let it out again.
func share(d: float) -> float:
	var w := Engine.get_physics_frames() / WINDOW
	if w != _window:
		_window = w
		_radius = maxf(_radius * 0.8, 2.0) if _count > int(_t.max_bodies) else minf(_radius * 1.08 + 0.1, float(_t.near_m))
		_count = 0
	if d >= _radius:
		return 0.0
	if _counted != w:
		if _count >= int(_t.max_bodies) + 4:
			return 0.0
		_counted = w
		_count += 1
	return clampf((_radius - d) / maxf(float(_t.fade_m), 0.1), 0.0, 1.0)


# Both legs of a skeleton: {thigh, calf, foot, ball, chain (root .. ball), rest_h [ankle, ball]: m above the floor} -
# [] when it has no such legs.
static func legs_of(skel: Skeleton3D, node: Node3D) -> Array:
	var ids := {}
	for i in skel.get_bone_count():
		ids[HumanoidRetarget.canon(skel.get_bone_name(i))] = i
	var to_node := node.global_transform.affine_inverse() * skel.global_transform
	var out := []
	for sd: String in ["_l", "_r"]:
		var leg := {}
		for part: String in ["thigh", "calf", "foot", "ball"]:
			if not ids.has(part + sd):
				return []
			leg[part] = ids[part + sd]
		if skel.get_bone_parent(leg.calf) != int(leg.thigh) or skel.get_bone_parent(leg.foot) != int(leg.calf) or not ids.has("pelvis"):
			return []
		var chain := PackedInt32Array()
		var b: int = leg.ball
		while b >= 0:
			chain.insert(0, b)
			b = skel.get_bone_parent(b)
		leg.chain = chain
		leg.pelvis = ids.pelvis
		leg.rest_h = [(to_node * skel.get_bone_global_rest(leg.foot).origin).y, (to_node * skel.get_bone_global_rest(leg.ball).origin).y]
		out.append(leg)
	return out


static func track_path(skel: Skeleton3D, node: Node) -> String:
	return String(node.get_child(0).get_path_to(skel))


func setup(skel: Skeleton3D, legs: Array, to_node: Transform3D) -> void:
	valid = legs.size() == 2
	_to_node = to_node
	for i in legs.size():
		var f := feet[i]
		f.thigh = legs[i].thigh
		f.calf = legs[i].calf
		f.foot = legs[i].foot
		f.ball = legs[i].ball
		f.parent = skel.get_bone_parent(f.thigh)
		f.heel_h = legs[i].rest_h[0]
		f.ball_h = legs[i].rest_h[1]
		pelvis = legs[i].pelvis


# Forgets where the feet stood (a spawn, a teleport, back from being out of range).
func reset() -> void:
	weight = 0.0
	_drop = 0.0
	_base_y = INF
	for f in feet:
		f.fresh = true
		f.off = Vector3.ZERO
		f.yaw = 0.0
		f.step = -1.0
		f.on = 1.0
		f.firm = 1.0
		f.grip = 1.0
		f.cast_at = Vector3.INF


# loose: the clip moves the feet itself (a strike, a stagger, getting up): they stay on the ground's height and slope but
# are not held in place.
# base: the body's frame without lean (world, y up, -z ahead, uniform scale). stand_l / stand_r: how much each foot
# stands by the clip, or < 0 when the body is not walking (then both stand and step after the body when it turns).
# warp: step length against the clip's. way: which way it walks in `base` (rad, 0 = ahead). want: 0..1.
func apply(skel: Skeleton3D, base: Transform3D, delta: float, stand_l: float, stand_r: float, warp: float, way: float, want: float, loose := false) -> void:
	landed = 0
	if not valid or delta <= 0.0:
		return
	var scl := base.basis.get_scale().y
	var moved := base.origin - _last_base.origin
	var turned := 0.0
	if _base_y == INF or moved.length_squared() > 1.0:
		reset()
		_base_y = base.origin.y
		moved = Vector3.ZERO
		hold_yaw = 0.0
	else:
		turned = wrapf(_yaw_of(base.basis) - _yaw_of(_last_base.basis), -PI, PI)
		hold_yaw = lerpf(hold_yaw, turned / delta, clampf(delta * 15.0, 0.0, 1.0))
	_last_base = base
	var walking := stand_l >= 0.0
	if loose:
		walking = false
	var mode := 0 if walking else (1 if loose else 2)
	var changed := mode != _mode
	_mode = mode
	_still = 0.0 if walking or moved.length() > 0.2 * delta else _still + delta
	var flat := base.basis.orthonormalized()
	var to_world := base * _to_node       # where the clip's pose would be without the lean
	var actual := skel.global_transform   # where it is drawn
	var to_skel := actual.affine_inverse()
	var hips := skel.get_bone_global_pose(pelvis)
	var space := skel.get_world_3d().direct_space_state
	_base_y = lerpf(_base_y, base.origin.y, 1.0 - exp(-float(_t.body_rate) * delta))
	_base_y = clampf(_base_y, base.origin.y - 0.35 * scl, base.origin.y + 0.35 * scl)
	var low := 0.0        # how far the lowest ground under a foot is below the body
	var high := -INF
	var reach_drop := 0.0
	var spare := INF      # how much higher the hips could be with the legs as bent as the clip has them
	var targets: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var poses: Array[Transform3D] = [Transform3D(), Transform3D(), Transform3D(), Transform3D(), Transform3D(), Transform3D()]
	debug_error = 0.0
	for i in 2:
		var f := feet[i]
		var thigh := skel.get_bone_global_pose(f.thigh)
		var calf := skel.get_bone_global_pose(f.calf)
		var foot := skel.get_bone_global_pose(f.foot)
		var ball := foot * skel.get_bone_pose_position(f.ball)
		poses[i * 3] = thigh
		poses[i * 3 + 1] = calf
		poses[i * 3 + 2] = foot
		# The clip's foot in the node frame, the step made longer / shorter and turned to the way it walks.
		var heel := _to_node * foot.origin
		var toe := _to_node * ball
		var shift := Vector3.ZERO
		if walking:
			var z := heel.z * warp
			shift = Vector3(sin(way) * z, 0.0, cos(way) * z - heel.z)
		elif stance != 1.0:  # stands with its feet closer together than the clip's creature
			shift = Vector3(heel.x, 0.0, heel.z) * (stance - 1.0)
		var hh := heel.y - f.heel_h
		var hb := toe.y - f.ball_h
		if f.lift < 1.0 and minf(hh, hb) > 0.0:
			var less := minf(hh, hb) * (1.0 - f.lift)
			hh -= less
			hb -= less
			heel.y -= less
			toe.y -= less
		var w_heel := base * (heel + shift)
		var w_toe := base * (toe + shift)
		# Who stands.
		var on := (stand_l if i == 0 else stand_r) if walking else 1.0
		if walking:
			f.step = -1.0
		elif loose:
			f.step = -1.0
			on = 1.0 - smoothstep(0.03, 0.09, minf(hh, hb))
		elif f.on < 0.5 and f.step < 0.0 and not f.fresh:  # it was in the air when the body stopped: put it down
			f.step = 0.35
			f.step_s = float(_t.step_s) * sqrt(scl)
			f.from = f.off
			f.from_yaw = f.yaw
		var shift_w := base.basis * shift
		if changed and not f.fresh:  # another rule for where feet go: a foot in the air eases over, one that stands is held
			f.off += (f.shift - shift_w) * (0.0 if f.grip > 0.5 and not loose else 1.0)
			if f.grip > 0.5 and loose:
				f.was += shift_w - f.shift
				f.was_b += shift_w - f.shift
		f.shift = shift_w
		if f.fresh:
			f.was = w_heel
			f.was_b = w_toe
		f.grip = 1.0 if f.fresh else move_toward(f.grip, 0.0 if loose else smoothstep(0.3, 0.7, on), delta * float(_t.grip_rate))
		var held := f.grip
		if f.step < 0.0 and held > 0.0:  # keep the lower end of the foot where it is on the ground
			var on_heel := smoothstep(-0.02, 0.02, hb - hh) if walking else 0.5  # standing: about its middle
			var slip := (w_heel - f.was) * on_heel + (w_toe - f.was_b) * (1.0 - on_heel)
			f.off -= Vector3(slip.x, 0.0, slip.z) * held
			f.yaw = clampf(f.yaw - turned * held, -1.2, 1.2)
		if (walking or loose) and held < 1.0:
			var gone := exp(-delta * (1.0 - held) * float(_t.release_rate))
			f.off *= gone
			f.yaw *= gone
		f.was = w_heel
		f.was_b = w_toe
		if not walking and not loose:
			_step_on_spot(f, feet[1 - i], delta, scl, moved / delta)
			on = 0.0 if f.step >= 0.0 else 1.0
		var limit := float(_t.max_hold_m) * scl
		if f.off.length_squared() > limit * limit:
			f.off = f.off.normalized() * limit
		if f.on < 0.5 and on >= 0.5 and not f.fresh:
			landed |= 1 << i
		f.on = on
		f.firm = on if f.fresh else move_toward(f.firm, on, delta * float(_t.firm_rate))
		# The ground under it.
		var at := w_heel.lerp(w_toe, 0.5) + f.off
		if on < 0.3 and walking:
			at += Vector3(moved.x, 0.0, moved.z).normalized() * 0.1 * scl  # look ahead while it swings
		_find_ground(f, space, at, base.origin.y, delta, on, scl)
		if not f.over_nothing:
			high = maxf(high, f.ground)
			low = maxf(low, base.origin.y - f.ground)
		# The foot's turn: held yaw + the ground's slope.
		f.tilt = f.normal if f.fresh else f.tilt.lerp(f.normal, 1.0 - exp(-delta * float(_t.tilt_rate))).normalized()
		var tilt := Quaternion(Vector3.UP, f.tilt) if f.tilt.y < 0.9999 else Quaternion.IDENTITY
		var turn := Basis(tilt * Quaternion(Vector3.UP, f.yaw + f.splay))
		# Lowest end on the ground when it stands, never under it when it doesn't.
		var under := minf(hh, hb) * scl
		var ease_on := smoothstep(0.0, 1.0, f.firm)
		var up := -under * ease_on + maxf(-under, 0.0) * (1.0 - ease_on)
		if f.step >= 0.0:
			up += sin(PI * f.step) * float(_t.step_lift_m) * scl * f.lift
		var arm := turn * (w_heel - w_heel.lerp(w_toe, 0.5))  # turned about the middle of the foot
		targets[i] = w_heel.lerp(w_toe, 0.5) + f.off + arm
		targets[i].y = f.ground + (heel.y * scl) + up + (arm.y - (w_heel.y - w_heel.lerp(w_toe, 0.5).y))
		_no_snap(f, targets, i, delta, scl, held)
		poses[i * 3 + 2].basis = Basis(to_skel.basis.orthonormalized() * turn * to_world.basis.orthonormalized()) * foot.basis
		f.fresh = false
	# In the air (a jump, a fall): the clip alone.
	_air = base.origin.y - high > float(_t.air_m) * scl
	weight = move_toward(weight, 0.0 if _air else want, delta * float(_t.weight_rate))
	if weight <= 0.0:
		return
	# Hips: down for the lower foot and for a leg that would be too short, gliding when the capsule jumps a step.
	var glide := _base_y - base.origin.y
	for i in 2:
		var hip := actual * poses[i * 3].origin
		hip.y += glide
		var leg := (poses[i * 3].origin.distance_to(poses[i * 3 + 1].origin) + poses[i * 3 + 1].origin.distance_to(poses[i * 3 + 2].origin)) * actual.basis.get_scale().y
		var side := Vector2(targets[i].x - hip.x, targets[i].z - hip.z).length()
		var full := leg * float(_t.straight)
		var needs := (hip.y - targets[i].y) - sqrt(maxf(full * full - side * side, 0.01))
		if stance < 1.0 and not walking:
			var clip_leg := minf((actual * poses[i * 3].origin).distance_to(actual * poses[i * 3 + 2].origin), full)
			spare = minf(spare, sqrt(maxf(clip_leg * clip_leg - side * side, 0.01)) - (hip.y - targets[i].y))
		reach_drop = maxf(reach_drop, needs * smoothstep(0.0, 1.0, feet[i].firm) if walking or loose else needs)
	reach_drop = clampf(maxf(reach_drop, low * float(_t.follow_low)), 0.0, float(_t.max_drop_m) * scl)
	if spare < INF and reach_drop <= 0.0:
		reach_drop = -clampf(spare, 0.0, float(_t.max_rise_m) * scl)
	_drop = lerpf(_drop, reach_drop, 1.0 - exp(-delta * float(_t.drop_rate if reach_drop > _drop else _t.rise_rate)))
	var d_world := Vector3(0.0, (glide - _drop) * weight, 0.0)
	var d_skel := to_skel.basis * d_world
	var hp := skel.get_bone_parent(pelvis)
	var hp_basis := skel.get_bone_global_pose(hp).basis if hp >= 0 else Basis.IDENTITY
	skel.set_bone_pose_position(pelvis, skel.get_bone_pose_position(pelvis) + hp_basis.inverse() * d_skel)
	var ahead := (to_skel.basis * (flat * Vector3.FORWARD)).normalized()
	var hips_q := hips.basis.get_rotation_quaternion()
	for i in 2:
		_solve(skel, feet[i], poses[i * 3], poses[i * 3 + 1], poses[i * 3 + 2], d_skel, to_skel * targets[i], ahead,
			hips_q if feet[i].parent == pelvis else skel.get_bone_global_pose(feet[i].parent).basis.get_rotation_quaternion())


# A foot is a heavy thing: it can't stop or start within one frame. Where it would, it goes a little further, and a foot
# that has just come down stays there.
func _no_snap(f: Foot, targets: Array[Vector3], i: int, delta: float, scl: float, held: float) -> void:
	var to := targets[i]
	if not f.fresh:
		var guess := f.out + f.vel * delta
		var err := to - guess
		var most := float(_t.foot_accel) * delta * delta * scl
		if err.length_squared() > most * most:
			var p := guess + err * (most / err.length())
			p.y = maxf(p.y, to.y - (f.normal.x * (p.x - to.x) + f.normal.z * (p.z - to.z)) / f.normal.y)  # never into the ground
			var over := Vector3(p.x - to.x, 0.0, p.z - to.z)
			if over.length() > 0.12 * scl:
				p -= over - over.normalized() * 0.12 * scl
				over = over.normalized() * 0.12 * scl
			f.off += over * held
			targets[i] = p
		f.vel = (targets[i] - f.out) / delta
	else:
		f.vel = Vector3.ZERO
	f.out = targets[i]


# Two bones to the ankle's target, the knee kept on the side the clip bends it to; then the foot's own turn.
func _solve(skel: Skeleton3D, f: Foot, thigh: Transform3D, calf: Transform3D, foot: Transform3D, drop: Vector3, target: Vector3,
		ahead: Vector3, parent_q: Quaternion) -> void:
	var hip := thigh.origin + drop
	var k := calf.origin + drop
	var h := foot.origin + drop
	target = h.lerp(target, weight)
	var a := hip.distance_to(k)
	var b := k.distance_to(h)
	var to := target - hip
	var len := to.length()
	if a < 0.00001 or b < 0.00001 or len < 0.00001:
		return
	var u := to / len
	var own := hip.distance_to(h)  # a leg in the air stretches little more than the clip has it
	if f.step < 0.0 and len > own:
		len = lerpf(own, len, lerpf(0.4, 1.0, smoothstep(0.0, 1.0, f.firm)))
	var d := maxf(len, absf(a - b) * 1.05 + 0.0001)
	var soft := (a + b) * SOFT
	if d > soft:  # nearly straight: the foot comes up a little short instead of the knee snapping straight
		var left := (a + b) * (FULL - SOFT)
		d = soft + left * (1.0 - exp(-(d - soft) / left))
	debug_error = maxf(debug_error, (len - d) * skel.global_basis.get_scale().y)
	var line := (h - hip).normalized()
	var bend := (k - hip) - line * (k - hip).dot(line) + ahead * a * 0.08
	bend -= u * bend.dot(u)
	bend = bend.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var knee := hip + a * (cos_a * u + sqrt(1.0 - cos_a * cos_a) * bend)
	var r1 := _arc(k - hip, knee - hip)
	var h1 := knee + r1 * (h - k)
	var r2 := _arc(h1 - knee, hip + u * d - knee) * r1
	var tq := (r1 * thigh.basis.get_rotation_quaternion()).normalized()
	var cq := (r2 * calf.basis.get_rotation_quaternion()).normalized()
	var fq := foot.basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(f.thigh, (parent_q.inverse() * tq).normalized())
	skel.set_bone_pose_rotation(f.calf, (tq.inverse() * cq).normalized())
	var local := (cq.inverse() * fq).normalized()
	skel.set_bone_pose_rotation(f.foot, local if weight >= 0.999 else skel.get_bone_pose_rotation(f.foot).slerp(local, weight))


# Standing: the foot stays until the body has turned or moved too far off it, then it steps (one foot at a time).
func _step_on_spot(f: Foot, other: Foot, delta: float, scl: float, vel: Vector3) -> void:
	if f.step >= 0.0:
		f.step += delta / f.step_s
		var e := smoothstep(0.0, 1.0, clampf(f.step, 0.0, 1.0))
		var lead := Vector3(vel.x, 0.0, vel.z) * f.step_s * 0.5
		f.off = f.from.lerp(lead, e)
		f.yaw = lerpf(f.from_yaw, clampf(hold_yaw * f.step_s * 0.5, -0.5, 0.5), e)
		if f.step >= 1.0:
			f.step = -1.0
		return
	var late := clampf(_still / float(_t.settle_s), 0.0, 1.0)
	var far := f.off.length() / (lerpf(float(_t.step_from_m), float(_t.settle_m), late) * scl)
	var turned := absf(f.yaw) / deg_to_rad(lerpf(float(_t.step_from_deg), float(_t.settle_deg), late))
	var much := maxf(far, turned)
	if much < 1.0 or (other.step >= 0.0 and (other.step < 0.6 or much < 2.0)):
		return
	f.step = 0.0
	f.step_s = float(_t.step_s) * sqrt(scl) / clampf(much, 1.0, 1.7)
	f.from = f.off
	f.from_yaw = f.yaw


func _find_ground(f: Foot, space: PhysicsDirectSpaceState3D, at: Vector3, base_y: float, delta: float, on: float, scl: float) -> void:
	if f.cast_at == Vector3.INF or Vector2(at.x - f.cast_at.x, at.z - f.cast_at.z).length_squared() > 0.0016 or absf(base_y - f.cast_at.y) > 0.03:
		var was_at := f.cast_at
		f.cast_at = Vector3(at.x, base_y, at.z)
		if _query == null:
			_query = PhysicsRayQueryParameters3D.new()
			_query.collision_mask = WORLD_MASK
		var up := float(_t.ray_up_m) * scl
		_query.from = Vector3(at.x, base_y + up, at.z)
		_query.to = Vector3(at.x, base_y - float(_t.ray_down_m) * scl, at.z)
		# what the last cast's slope says is here: a change against that is a step, the slope itself is not
		# (a curb's ramp is a step too: carried on past its end it would throw the foot up)
		var before := f.ground if f.fresh or f.normal.y < GENTLE else f.plane_y - (f.normal.x * (at.x - was_at.x) + f.normal.z * (at.z - was_at.z)) / f.normal.y + f.ease
		var hit := space.intersect_ray(_query)
		f.over_nothing = hit.is_empty()
		if f.over_nothing:  # off a ledge, or in the air
			f.plane_y = base_y
			f.normal = Vector3.UP
		else:
			f.plane_y = hit.position.y
			var n: Vector3 = hit.normal
			f.normal = n if n.y > float(_t.min_normal_y) else Vector3.UP
		f.ease = 0.0 if f.fresh else f.ease + before - (f.plane_y + f.ease) if absf(before - f.plane_y - f.ease) > 0.004 else f.ease
	f.ease *= exp(-delta * float(_t.ground_rate))
	if f.normal.y < GENTLE and on < 0.5:
		f.ground = f.plane_y + f.ease
		return
	f.ground = f.plane_y - (f.normal.x * (at.x - f.cast_at.x) + f.normal.z * (at.z - f.cast_at.z)) / f.normal.y + f.ease


static func _yaw_of(b: Basis) -> float:
	return atan2(b.z.x, b.z.z)


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	if f.dot(t) > 0.999999 or f.dot(t) < -0.9999:
		return Quaternion.IDENTITY
	return Quaternion(f, t)
