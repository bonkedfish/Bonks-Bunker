# FutsalAim - D-226 from where you look to where the ball goes, pure. The camera stands behind your shoulder (eye()), the cross in the middle of the
# picture lies on a wall, the turf or the goal (point()), and a kick is worked out so that the ball gets THERE: nobody helps you, nothing locks on, and what
# you see is what you aim at. The host works out the same point from the look you send. Curve: the ball sets off beside the line and bends back onto the
# point. Depends on: nothing (numbers: t.court, t.feel).
class_name FutsalAim
extends RefCounted


# Where the camera stands for a player at `feet` looking along `look` (unit).
static func eye(f: Dictionary, feet: Vector3, look: Vector3) -> Vector3:
	var right := Vector3(-look.z, 0.0, look.x)
	right = right.normalized() if right.length_squared() > 0.0001 else Vector3.RIGHT
	return feet + Vector3.UP * (float(f.cam_pivot_h) + float(f.cam_up)) + right * float(f.cam_side) - look * float(f.cam_back)


# The point of the cage the ray from `from` along `look` ends on (the camera may stand outside: nets don't stop it).
static func point(t: Dictionary, from: Vector3, look: Vector3) -> Vector3:
	var hw := float(t.court.width) * 0.5
	var hl := float(t.court.length) * 0.5
	var s := 200.0
	if absf(look.x) > 0.0001:
		s = minf(s, (signf(look.x) * hw - from.x) / look.x)
	if absf(look.z) > 0.0001:
		s = minf(s, (signf(look.z) * hl - from.z) / look.z)
	if look.y < -0.0001:
		s = minf(s, -from.y / look.y)
	elif look.y > 0.0001:
		s = minf(s, (float(t.court.roof_h) - from.y) / look.y)
	return from + look * maxf(s, 0.0)


# How fast and which way a kick of `kind` leaves, from the ball at `b` to the point `to`. power 0..1; bend -1 (left) .. 1 (right).
# Returns [velocity, spin].
static func kick(t: Dictionary, kind: String, power: float, b: Vector3, to: Vector3, bend: float, mult := 1.0) -> Array:
	var f: Dictionary = t.feel
	var way := Vector2(to.x - b.x, to.z - b.z)
	var dist := maxf(way.length(), 0.5)
	way = way / dist if way.length() > 0.05 else Vector2(0, 1)
	var speed := 0.0
	var up := 0.0
	match kind:
		"shot", "volley":
			speed = lerpf(float(f.shot_min), float(f.shot_max), power) * mult * (float(f.volley_mult) if kind == "volley" else 1.0)
			up = _pitch(f, speed, dist, to.y - b.y)
		"header":
			speed = float(f.header_speed) * mult
			up = _pitch(f, speed, dist, to.y - b.y)
		"pass":
			speed = lerpf(float(f.pass_min), float(f.pass_max), power) * mult
		"soft":
			speed = float(f.soft_pass)
		"lob":
			speed = lerpf(float(f.lob_min), float(f.lob_max), power) * mult
			up = deg_to_rad(float(f.lob_deg))
	var spin := Vector3.ZERO
	if kind in ["shot", "volley", "lob"] and absf(bend) > 0.02:
		var w := -bend * float(f.curve) * 60.0  # rad/s about the upright axis: right = clockwise from above
		var side := float(f.magnus) * absf(w) * speed          # m/s2 to the side
		var off := minf(atan(side * dist / (2.0 * speed * speed)), 0.4)
		way = way.rotated(-signf(bend) * off)
		spin.y = w
	var v := Vector3(way.x * cos(up), sin(up), way.y * cos(up)) * speed
	var axis := Vector3(v.z, 0.0, -v.x) / maxf(speed, 0.1)
	spin += axis * ((speed / float(f.radius)) if up < 0.02 else (-18.0 if kind == "lob" else 6.0))
	return [v, spin]


# The flatter of the two angles that bring a ball of this speed `dist` metres on and `high` metres up (45 degrees when it cannot get there).
static func _pitch(f: Dictionary, speed: float, dist: float, high: float) -> float:
	var v := speed * exp(-float(f.drag) * dist * 0.5)
	var g: float = f.gravity
	if high < 0.12 and dist < 12.0:
		high = maxf(high, 0.0)
	var under := v * v * v * v - g * (g * dist * dist + 2.0 * high * v * v)
	if under <= 0.0:
		return PI * 0.25
	return clampf(atan((v * v - sqrt(under)) / (g * dist)), 0.0, 1.1)


# The power (0..1) a pass along the turf needs to come in at `at_end` m/s after `dist` metres.
static func pass_power(f: Dictionary, dist: float, at_end: float) -> float:
	var v := at_end
	var left := dist
	while left > 0.0:  # back along its way, a metre at a time
		v = sqrt(v * v + 2.0 * (float(f.roll_decel) + float(f.roll_drag) * v))
		left -= 1.0
	return clampf(inverse_lerp(float(f.pass_min), float(f.pass_max), v), 0.0, 1.0)
