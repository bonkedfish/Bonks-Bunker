# FutsalCamera - D-226 the camera of a futsal match, only for who plays: behind and over the right shoulder like Rematch, turned by the mouse, free of where
# the body looks. The cross in the middle is the truth: FutsalAim works a kick out from the very same place (eye()), so the camera may only slide along its
# own line of sight - back when he sprints off, in when the cage is in the way - never to the side. It may stand outside the nets, not outside the apron, and not
# low behind the boards. A held key turns it to the ball. Eases out of the player's eyes at the start and back into them at the end.
# Depends on: FutsalAim, FutsalMatch (parent), Player (yaw, pitch, camera).
class_name FutsalCamera
extends Camera3D

const DOWN := -1.0
const UP := 0.5

var _match: FutsalMatch
var _me: Node
var _f: Dictionary
var _c: Dictionary
var _in := 0.0          # 0 = in his eyes .. 1 = behind him
var _pull := 0.0        # m it hangs back while he speeds up
var _back := 4.6        # m behind him now
var _fast := 0.0
var _shake := 0.0
var _time := 0.0
var off := false        # tests film with another camera


static func pitch_of(p: float) -> float:
	return clampf(p, DOWN, UP)


func setup(m: FutsalMatch, me: Node) -> void:
	_match = m
	_me = me
	_f = m.t.feel
	_c = m.t.court
	_back = _f.cam_back
	fov = me.camera.fov
	near = 0.08
	far = me.camera.far
	cull_mask = me.camera.cull_mask
	attributes = me.camera.attributes


func leave() -> void:
	if _me and is_instance_valid(_me):
		_me.camera.make_current()
	queue_free()


func event(e: Array, mine: bool) -> void:
	var hard := float(e[2])
	match str(e[0]):
		"kick":
			if mine and str(e[3]) in ["shot", "volley", "header"]:
				_shake = maxf(_shake, clampf(hard / 29.0, 0.0, 1.0) * 0.5)
		"post":
			_shake = maxf(_shake, 0.35)
		"stumble", "fall":
			if mine:
				_shake = maxf(_shake, 0.8)
		"won", "block":
			if mine:
				_shake = maxf(_shake, 0.4)
		"goal":
			_shake = maxf(_shake, 0.5)


func follow(r: FutsalRunner, ball: Vector3, delta: float) -> void:
	if _me == null or not is_instance_valid(_me):
		return
	if not _match.replay.running() and not current and not off:
		make_current()
	if Input.is_action_pressed("futsal_look") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn_to(ball, r, delta)
	var look := Basis.from_euler(Vector3(pitch_of(float(_me.pitch)), float(_me.yaw), 0.0))
	var ahead := look * Vector3.FORWARD
	var feet := _match.to_global(Vector3(r.p.x, 0.0, r.p.y))
	var pivot := FutsalAim.eye(_f, feet, ahead) + ahead * float(_f.cam_back)
	var on := (_match.global_basis * Vector3(r.v.x, 0.0, r.v.y)).dot(ahead)
	_pull = lerpf(_pull, on, 1.0 - exp(-float(_f.cam_follow) * 0.18 * delta))
	var want := float(_f.cam_back) + clampf((on - _pull) * 0.16, -0.5, 0.7)
	want += 0.7 * _fast  # further off at a run
	want = minf(want, _room(pivot, ahead, want))
	_back = lerpf(_back, want, 1.0 - exp(-(30.0 if want < _back else 6.0) * delta))
	var at := pivot - ahead * _back
	_in = minf(1.0, _in + delta / maxf(float(_f.cam_blend_s), 0.01))
	var ease_in := smoothstep(0.0, 1.0, _in)
	var from: Transform3D = _me.head.global_transform
	global_transform = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(look.get_rotation_quaternion(), ease_in)), from.origin.lerp(at, ease_in))
	var quick := clampf((r.v.length() - float(_f.jog)) / (float(_f.sprint) - float(_f.jog)), 0.0, 1.6)
	_fast = lerpf(_fast, quick, 1.0 - exp(-4.0 * delta))
	fov = lerpf(float(_me.camera.fov), float(_f.cam_fov) + float(_f.cam_fov_sprint) * _fast, ease_in)
	_time += delta
	_shake = maxf(0.0, _shake - delta * 2.6)
	if _shake > 0.01:  # turns a little, never moves: the cross stays honest within half a degree
		var a := _shake * _shake * float(_f.shake) * 0.011
		rotate_object_local(Vector3.RIGHT, sin(_time * 71.0) * a)
		rotate_object_local(Vector3.BACK, sin(_time * 53.0 + 1.3) * a * 1.6)


# How far back it can go along its line before it leaves the apron, dives under the turf or hides behind the boards.
func _room(pivot: Vector3, ahead: Vector3, want: float) -> float:
	var inv := _match.global_transform.affine_inverse()
	var p := inv * pivot
	var d := -(_match.global_basis.inverse() * ahead)
	var hw := float(_c.width) * 0.5
	var hl := float(_c.length) * 0.5
	var best := want
	best = minf(best, _until(p.x, d.x, hw + 1.25))
	best = minf(best, _until(p.z, d.z, hl + float(_c.goal_d) + 0.7))
	if d.y < -0.001:
		best = minf(best, maxf((p.y - 0.4) / -d.y, 0.6))
	if d.y > 0.001:
		best = minf(best, maxf((float(_c.roof_h) - 0.2 - p.y) / d.y, 0.6))
	var end := p + d * best
	if end.y < float(_c.board_h) + 0.35 and (absf(end.x) > hw - 0.1 or absf(end.z) > hl - 0.1):  # low outside: stay inside the boards
		best = minf(best, minf(_until(p.x, d.x, hw - 0.15), _until(p.z, d.z, hl - 0.15)))
	return maxf(best, 0.8)


static func _until(p: float, d: float, wall: float) -> float:
	if absf(d) < 0.0001:
		return 1e6
	return maxf((signf(d) * wall - p) / d, 0.0)


# The look turns to the ball: fast, but one can follow it.
func _turn_to(ball: Vector3, r: FutsalRunner, delta: float) -> void:
	var to := _match.global_basis * Vector3(ball.x - r.p.x, 0.0, ball.z - r.p.y)
	if to.length() < 0.8:
		return
	_me.yaw = lerp_angle(float(_me.yaw), atan2(-to.x, -to.z), 1.0 - exp(-9.0 * delta))
	_me.pitch = lerpf(float(_me.pitch), -0.16, 1.0 - exp(-6.0 * delta))
	_me.rotation.y = _me.yaw
	_me.head.rotation.x = _me.pitch
