# ZombiePosture - D-214: what a zombie's upper body does on top of its clip: a stoop, a hanging or tilted head and a
# stiff arm that belong to this one body (from its replicated style seed, so no two stand alike and every peer sees the
# same one), head, neck and chest following whoever it watches - late, in small jerks, only as far as a neck goes - and
# arms that come up and reach when it closes in (both, one, or late). Bones turn about body axes worked out once from
# the rest pose: two calls a bone, nothing read back. The owner sets watch / watch_at / reach; CharacterAnimator calls
# apply() after each clip sample. Numbers: data/tuning/zombie_body.json "posture". Presentation only.
# Depends on: HumanoidRetarget (bone names), Skeleton3D.
class_name ZombiePosture
extends RefCounted

const ARMS := ["_l", "_r"]

var watch := false           # it knows about somebody ...
var watch_at := Vector3.ZERO # ... whose eyes are here (world)
var reach := false           # close behind them
var free := true             # false: getting up, its habits come back afterwards
var _all := 1.0
var arms_busy := 0.0         # 0..1: a strike has the arms
var dist := INF              # m to them
var limp_side := -1          # 0 left, 1 right leg drags, -1 none
var limp := 0.0              # 0..1 how badly
var idle_rate := 1.0
var stance := 1.0            # feet apart against the clip's (made for a wide-legged creature)
var phase := 0.0             # 0..1, its own point in every slow rhythm
var valid := false
var _t := {}
var _far := 40.0
var _b := {}                 # canon name -> [bone, right axis, up axis, ahead axis (parent space)]
var _arm_dir := {}           # arm bone -> the way the next joint lies from it (bone space)
var _elbow_out := [0.0, 0.0]
var _reach_off := [Vector3.ZERO, Vector3.ZERO]  # each hand's own spot round the face it wants (share of the way there)
var _keen := 1.0             # how early it starts to reach
var _stoop := 0.0
var _side := 0.0
var _hang := 0.0
var _tilt := 0.0
var _stiff := -1             # arm that hangs stiff: 0 left, 1 right
var _reach_max := [0.0, 0.0]
var _late := [0.0, 0.0]      # s after it closes in
var _up := [0.0, 0.0]        # how far up each arm is now
var _near_s := 0.0
var _yaw := 0.0
var _yaw_v := 0.0
var _pitch := 0.0
var _pitch_v := 0.0
var _to := Vector2.ZERO      # where the head wants to go (yaw, pitch)
var _next := 0.0
var _knew := false
var brisk := false           # its legs do a living man's walk: the back and arms must not
var _brisk := 0.0
var _brisk_deg := 0.0
var standing := false        # idle: the arms hang nearer the body than the clip's
var _stand := 0.0
var _look := 0.0             # 0 dazed .. 1 on somebody
var _time := 0.0


# node: the CharacterAnimator (y up, -z ahead). seed: net_style.
func setup(skel: Skeleton3D, node: Node3D, style: int, t: Dictionary) -> void:
	_t = t
	_b.clear()
	_arm_dir.clear()
	var to_skel := (skel.global_basis.orthonormalized().inverse() * node.global_basis.orthonormalized())
	for i in skel.get_bone_count():
		var n := HumanoidRetarget.canon(skel.get_bone_name(i))
		if n in ["spine_01", "spine_03", "neck_01", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"] and not _b.has(n):
			var p := skel.get_bone_parent(i)
			var pq := skel.get_bone_global_rest(p).basis.get_rotation_quaternion().inverse() if p >= 0 else Quaternion.IDENTITY
			_b[n] = [i, (pq * (to_skel * Vector3.RIGHT)).normalized(), (pq * (to_skel * Vector3.UP)).normalized(), (pq * (to_skel * Vector3.FORWARD)).normalized()]
	valid = _b.size() == 10
	if not valid:
		return
	var r := RandomNumberGenerator.new()
	r.seed = style ^ 0x5bd1e995
	phase = r.randf()
	_time = phase * 60.0
	idle_rate = r.randf_range(0.75, 1.15)
	stance = r.randf_range(float(t.stance[0]), float(t.stance[1]))
	var own := float(t.bent.get(str(node.get("_model_id")), 0.0))  # a body that already stands bent takes less of it
	_stoop = deg_to_rad(r.randf_range(float(t.stoop_deg[0]), float(t.stoop_deg[1]))) * (1.0 - own)
	_brisk_deg = deg_to_rad(float(t.brisk_stoop_deg)) * (1.0 - own)
	_side = deg_to_rad(r.randf_range(-1.0, 1.0) * float(t.side_deg))
	_hang = deg_to_rad(r.randf_range(float(t.hang_deg[0]), float(t.hang_deg[1]))) * (1.0 - own)
	_tilt = deg_to_rad(r.randf_range(-1.0, 1.0) * float(t.tilt_deg))
	limp = r.randf_range(0.5, 1.0) if r.randf() < float(t.limp_chance) else r.randf() * 0.25
	limp_side = r.randi() % 2
	_stiff = r.randi() % 2 if r.randf() < float(t.stiff_chance) else -1
	var kind := r.randf()  # none (until it is on top of you), one arm, both with one late, or both
	for a in 2:
		_reach_max[a] = r.randf_range(0.8, 1.0)
		_late[a] = r.randf_range(0.0, 0.4)
		_reach_off[a] = Vector3((-1.0 if a == 0 else 1.0) * r.randf_range(0.02, 0.14), r.randf_range(-0.16, 0.03), 0.0)
		_elbow_out[a] = r.randf_range(0.15, 0.55)
	_keen = r.randf_range(0.75, 1.0)
	var other := r.randi() % 2
	if kind < float(t.no_arm_chance):
		_keen = 0.35
	elif kind < float(t.no_arm_chance) + float(t.one_arm_chance):
		_reach_max[other] = 0.0
	elif kind < float(t.no_arm_chance) + float(t.one_arm_chance) + float(t.late_chance):
		_late[other] = r.randf_range(0.8, 1.6)
	if _stiff >= 0:
		_reach_max[_stiff] *= 0.0 if _reach_max[1 - _stiff] > 0.0 else 1.0
	for a in 2:
		for pair: Array in [["upperarm", "lowerarm"], ["lowerarm", "hand"]]:
			_arm_dir[_b[pair[0] + ARMS[a]][0]] = skel.get_bone_rest(_b[pair[1] + ARMS[a]][0]).origin.normalized()


# After the clip has posed the skeleton. cam_d: metres from the camera (beyond detail_m only the fixed habits show).
func apply(skel: Skeleton3D, node: Node3D, delta: float, cam_d: float) -> void:
	if not valid:
		return
	_time += delta
	var near := cam_d < float(_t.detail_m)
	if near:
		_turn_head(node, delta)
	_stand = move_toward(_stand, 1.0 if standing else 0.0, delta * 1.5)
	_brisk = move_toward(_brisk, 1.0 if brisk else 0.0, delta * 2.0)
	_all = move_toward(_all, 1.0, delta * 1.2) if free else 0.0
	var bent := _stoop + _brisk * _brisk_deg * (0.6 + 0.8 * phase)
	var lift := 1.0 - _look * 0.8  # watching somebody lifts the hanging head
	var sway := sin(_time * 0.9 + phase * 40.0)
	_bend(skel, "spine_01", bent * 0.55 + sway * 0.012, 0.0, _side * 0.5 + sin(_time * 0.53) * 0.02)
	_bend(skel, "spine_03", bent * 0.45 - _pitch * 0.1, _yaw * float(_t.chest_share), _side * 0.5)
	_bend(skel, "neck_01", _hang * 0.5 * lift - _pitch * 0.4 - bent * 0.3, _yaw * (1.0 - float(_t.chest_share)) * 0.45, _tilt * 0.4 * lift)
	_bend(skel, "head", _hang * 0.5 * lift - _pitch * 0.5 - bent * 0.45, _yaw * (1.0 - float(_t.chest_share)) * 0.55, _tilt * 0.6)
	_near_s = _near_s + delta if reach else 0.0
	if not near:
		return
	var fade := _all * clampf((float(_t.detail_m) - cam_d) / 4.0, 0.0, 1.0)
	var to_skel := skel.global_basis.orthonormalized().inverse()
	var down := to_skel * Vector3.DOWN
	var ahead := to_skel * (node.global_basis.orthonormalized() * Vector3.FORWARD)
	for a in 2:
		var close := 1.0 - smoothstep(float(_t.reach_full_m), float(_t.reach_m) * _keen, dist)
		_up[a] = move_toward(_up[a], _reach_max[a] * lerpf(float(_t.reach_first), 1.0, close) if reach and close > 0.0 and _near_s > float(_late[a]) else 0.0,
			delta * float(_t.reach_rate))
		var hangs: float = maxf(0.8 if a == _stiff else 0.0, maxf(_brisk, _stand * 0.8) * (0.45 + 0.35 * absf(phase - a * 0.6))) * (1.0 - _up[a]) * fade * (1.0 - arms_busy)
		if hangs > 0.02:  # a stiff arm hangs; standing or in the brisk walk both keep nearer the body
			_arm(skel, a, down - ahead * 0.05, down + ahead * 0.12, hangs)
		if _up[a] > 0.01:
			_reach_arm(skel, a, to_skel, ahead, down, smoothstep(0.0, 1.0, _up[a]) * _all * (1.0 - arms_busy))


# The arm comes up towards the face it wants: the hand a little to its own side of it, trembling; elbow a bit out and low.
func _reach_arm(skel: Skeleton3D, a: int, to_skel: Basis, ahead: Vector3, down: Vector3, share: float) -> void:
	var u: int = _b["upperarm" + ARMS[a]][0]
	var from := skel.global_transform * skel.get_bone_global_pose(u).origin
	var way := to_skel * (watch_at - from).normalized()
	way = ahead.slerp(way, clampf(0.9 / maxf(ahead.angle_to(way), 0.01), 0.0, 1.0)) if ahead.dot(way) > -0.9 else ahead  # as far round as a shoulder goes
	var right := ahead.cross(-down).normalized()
	var s := _time * (3.1 + a * 0.7)
	var off: Vector3 = _reach_off[a]
	way = (way + right * (off.x + sin(s) * 0.05) - down * (off.y + cos(s * 0.71) * 0.06)).normalized()
	var out := right * (-1.0 if a == 0 else 1.0) * float(_elbow_out[a])
	_arm(skel, a, way + out + down * 0.22, way - out * 0.35 - down * 0.12, share)


# Late and in jerks: every now and then it takes in where they are, then the head swings there on a spring.
func _turn_head(node: Node3D, delta: float) -> void:
	if watch and not _knew:  # it takes a moment to notice, not a whole daze
		_next = minf(_next, float(_t.look_gap_s[1]))
	_next -= delta
	if _next <= 0.0:
		_knew = watch
		if watch:
			var to := node.global_transform.affine_inverse() * watch_at
			to.y -= float(_t.eye_share) * float(node.call("height_m"))
			var yaw := atan2(-to.x, -to.z)
			var limit := deg_to_rad(float(_t.look_yaw_deg))
			if absf(yaw) > limit * 1.6:
				yaw = limit * signf(yaw) * 0.6  # behind it: only part of the way round
			_to = Vector2(clampf(yaw, -limit, limit), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.45))
			_next = randf_range(float(_t.look_gap_s[0]), float(_t.look_gap_s[1]))
		else:
			_to = Vector2(randf_range(-1.0, 1.0) * deg_to_rad(float(_t.daze_yaw_deg)), randf_range(-0.2, 0.12))
			_next = randf_range(1.8, 6.0)
	_look = move_toward(_look, 1.0 if watch else 0.0, delta * 1.6)
	var w := float(_t.look_spring) if watch else float(_t.daze_spring)
	var dt := minf(delta, 0.05)
	_yaw_v += (w * w * (_to.x - _yaw) - 1.5 * w * _yaw_v) * dt
	_pitch_v += (w * w * (_to.y - _pitch) - 1.5 * w * _pitch_v) * dt
	_yaw += _yaw_v * dt
	_pitch += _pitch_v * dt


# Forward (+), turn left (+) and lean right (+), rad, on top of the clip.
func _bend(skel: Skeleton3D, bone: String, forward: float, turn: float, side: float) -> void:
	var b: Array = _b[bone]
	var i: int = b[0]
	skel.set_bone_pose_rotation(i, (Quaternion(b[2], turn * _all) * Quaternion(b[1], -forward * _all) * Quaternion(b[3], side * _all) * skel.get_bone_pose_rotation(i)).normalized())


# Turns the upper arm towards `upper` and the forearm towards `lower` (skeleton space) by `share` of the way.
func _arm(skel: Skeleton3D, a: int, upper: Vector3, lower: Vector3, share: float) -> void:
	var u: int = _b["upperarm" + ARMS[a]][0]
	var l: int = _b["lowerarm" + ARMS[a]][0]
	var parent := skel.get_bone_global_pose(skel.get_bone_parent(u)).basis.get_rotation_quaternion()
	var qu := parent * skel.get_bone_pose_rotation(u)
	var ql := qu * skel.get_bone_pose_rotation(l)
	var nu := _toward(qu, _arm_dir[u], upper.normalized(), share)
	var nl := _toward((nu * qu.inverse()) * ql, _arm_dir[l], lower.normalized(), share)
	skel.set_bone_pose_rotation(u, (parent.inverse() * nu).normalized())
	skel.set_bone_pose_rotation(l, (nu.inverse() * nl).normalized())


static func _toward(q: Quaternion, along: Vector3, to: Vector3, share: float) -> Quaternion:
	var now := q * along
	var angle := now.angle_to(to)
	if angle < 0.001 or angle > 3.1:
		return q
	return Quaternion(now.cross(to).normalized(), angle * share) * q
