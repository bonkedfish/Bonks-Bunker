# LadderClimb - D-219 one player's climbing on a Ladder. Player._simulate asks step() first, on the host and on the owning client (same intents, same
# sums, so the prediction agrees); it moves the body itself while it returns true. The intent is a level, not an edge: FLAG_LADDER is held as long as the
# owner wants to be on the ladder, so a lost packet heals itself. The host checks reach and line of sight again; a client can only ask.
# Forward / back climb, sprint = faster, jump lets go, letting the flag go near the top (E) steps onto the landing, going down at the foot steps off.
# Depends on: Ladder, data/tuning/ladder.json.
class_name LadderClimb
extends RefCounted

const FLAG_JUMP := 1
const FLAG_SPRINT := 2
const FLAG_LADDER := 1024

enum { OFF, GRAB, ON, EXIT }

var state := OFF
var ladder: Ladder = null
var h := 0.0          # metres of the feet above the ladder's foot
var _wait := 0.0      # after letting go: seconds until the next grab
var _top_hold := 0.0
var _armed := true
var _sway := 0.0


# Every tick, on or off a ladder. After a climb the wish must end once before the next grab: a host that finishes a moment before the owner would
# take the next ladder with the old wish.
func cool(flags: int, dt: float) -> void:
	_wait = maxf(_wait - dt, 0.0)
	if (flags & FLAG_LADDER) == 0:
		_armed = true


func active() -> bool:
	return state != OFF


func at_top() -> bool:
	return state == ON and ladder != null and h > ladder.height - float(Ladder.tuning().top_zone)


# True while the ladder moves the body this tick.
func step(p: CharacterBody3D, eye: Vector3, dir: Vector3, move: Vector2, flags: int, dt: float) -> bool:
	var t := Ladder.tuning()
	if state == OFF:
		if (flags & FLAG_LADDER) == 0 or _wait > 0.0 or not _armed or not _grab(p, eye, dir):
			return false
	if not is_instance_valid(ladder) or not ladder.is_inside_tree():  # its place was unloaded
		drop()
		return false
	p.velocity = Vector3.ZERO
	match state:
		GRAB:
			var to := ladder.foot_point(h)
			p.global_position = p.global_position.move_toward(to, float(t.grab_speed) * dt)
			if p.global_position.distance_to(to) < 0.01:
				state = ON
			elif (flags & FLAG_LADDER) == 0:
				drop()
				return false
		ON:
			return _climb(p, move, flags, dt)
		EXIT:
			var off := ladder.global_transform * ladder.top_exit
			var flat := Vector3(off.x, maxf(p.global_position.y, off.y + 0.02), off.z)
			if p.global_position.y < off.y - 0.01:  # feet over the edge first, then across
				p.global_position.y = move_toward(p.global_position.y, off.y + 0.02, float(t.exit_speed) * dt)
			else:
				p.global_position = p.global_position.move_toward(flat, float(t.exit_speed) * dt)
			if Vector2(p.global_position.x - off.x, p.global_position.z - off.z).length() < 0.04:
				drop()
				_wait = float(t.regrab_s)
	return true


func drop() -> void:
	state = OFF
	ladder = null
	_top_hold = 0.0


func _grab(p: CharacterBody3D, eye: Vector3, dir: Vector3) -> bool:
	var l := Ladder.pick(eye, dir, p.global_position)
	if l == null:
		return false
	var local := l.global_transform.affine_inverse() * p.global_position
	h = clampf(local.y, 0.0, l.height)
	# nothing solid between the player's chest and the rungs
	var from := p.global_position + Vector3.UP * 1.0
	var to := l.global_transform * Vector3(0.0, minf(h + 1.0, l.height + 0.9), signf(local.z) * 0.12)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, [p.get_rid()])
	if not p.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return false
	ladder = l
	state = GRAB
	_armed = false
	return true


func _climb(p: CharacterBody3D, move: Vector2, flags: int, dt: float) -> bool:
	var t := Ladder.tuning()
	if (flags & FLAG_JUMP) != 0:
		p.velocity = ladder.global_basis.z.normalized() * float(t.let_go_push)
		drop()
		_wait = float(t.regrab_s)
		return false
	if (flags & FLAG_LADDER) == 0:
		if at_top():
			state = EXIT
			return true
		drop()
		_wait = float(t.regrab_s)
		return false
	h = clampf((ladder.global_transform.affine_inverse() * p.global_position).y, 0.0, ladder.height)  # the host's corrections move the body
	var fast := (flags & FLAG_SPRINT) != 0
	var v := 0.0
	if move.y < -0.1:
		v = float(t.up_sprint_speed if fast else t.up_speed) * -move.y
	elif move.y > 0.1:
		v = -float(t.down_sprint_speed if fast else t.down_speed) * move.y
	h += v * dt
	if h >= ladder.height:
		h = ladder.height
		_top_hold += dt
		if _top_hold > 0.3 and v > 0.0:  # still pushing up at the top: over the edge
			state = EXIT
	elif h < ladder.height - 0.15:
		_top_hold = 0.0
	if h <= 0.0 and v < 0.0:
		p.global_position = ladder.foot_point(0.0)
		drop()
		_wait = float(t.regrab_s)
		return false
	p.global_position = ladder.foot_point(h)
	return true


# Local view: the body hangs from one hand, then the other. Call after HeadBob, which leaves the camera alone while climbing.
func sway(cam: Camera3D, on: bool, delta: float) -> void:
	var was := _sway
	_sway = move_toward(_sway, 1.0 if on and state == ON else 0.0, delta * 4.0)
	if was <= 0.0 and _sway <= 0.0:
		return
	var t := Ladder.tuning()
	var a := h / (2.0 * float(t.rung_step)) * TAU
	cam.position = Vector3(sin(a) * float(t.sway_x), -absf(cos(a)) * float(t.sway_y), 0.0) * _sway
	cam.rotation.z = sin(a) * deg_to_rad(float(t.sway_roll_deg)) * _sway
