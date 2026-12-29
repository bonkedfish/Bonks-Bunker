# FutsalBall - D-226 the futsal's flight, pure: gravity, drag, bend from its spin (Magnus), bounces that turn sliding into rolling, rolling friction,
# boards, netting, roof net, posts and bar, the nets of the goals. Court frame (see FutsalRules). Used by the host's match, by every PC's own forecast of
# the ball (FutsalForecast) and by the bots to see where it will be. `spin` is the real angular velocity (rad/s), so the picture can turn it as it is.
# Events: ["bounce" | "wall" | "net" | "post", -1, speed of the hit]. Depends on: nothing (numbers: t.court, t.feel).
class_name FutsalBall
extends RefCounted

var p := Vector3.ZERO
var v := Vector3.ZERO
var spin := Vector3.ZERO
var slip := 0.0        # m/s it still loses quickly: a foot has pushed it, it slides before it rolls


func copy(o: FutsalBall) -> void:
	p = o.p
	v = o.v
	spin = o.spin
	slip = o.slip


func put(at: Vector3) -> void:
	p = at
	v = Vector3.ZERO
	spin = Vector3.ZERO
	slip = 0.0


func flat() -> Vector2:
	return Vector2(p.x, p.z)


func flat_v() -> Vector2:
	return Vector2(v.x, v.z)


# The foot sends it along the ground. slides: that much of its speed goes in the first moment.
func roll(to: Vector2, radius: float, slides := 0.0) -> void:
	slip = slides
	v = Vector3(to.x, 0.0, to.y)
	p.y = maxf(p.y, radius)
	spin = Vector3(to.y, 0.0, -to.x) / radius


# dt in as many parts as its speed needs. Returns the team that scored (-1: nobody).
func fly(t: Dictionary, dt: float, events: Array) -> int:
	var sp := v.length()
	var n := 1 if sp < 11.0 else (2 if sp < 22.0 else 3)
	for k in n:
		_part(t, dt / n, events)
		var g := goal(t)
		if g >= 0:
			return g
	return -1


func goal(t: Dictionary) -> int:
	var hl := float(t.court.length) * 0.5
	if absf(p.z) > hl + float(t.feel.radius) and absf(p.x) < float(t.court.goal_w) * 0.5 and p.y < float(t.court.goal_h):
		return 0 if p.z > 0.0 else 1
	return -1


func _part(t: Dictionary, dt: float, events: Array) -> void:
	var f: Dictionary = t.feel
	var r: float = f.radius
	if p.y <= r + 0.002 and absf(v.y) < 0.5:
		var h := Vector2(v.x, v.z)
		var sp := h.length()
		var dec := (float(f.roll_decel) + float(f.roll_drag) * sp) * dt
		if slip > 0.0:
			var lost := minf(slip, float(f.slide_decel) * dt)
			slip -= lost
			dec += lost
		h = h * ((sp - dec) / sp) if sp > dec else Vector2.ZERO
		if h.length_squared() < 0.0036:
			h = Vector2.ZERO
		v = Vector3(h.x, 0.0, h.y)
		p.y = r
		spin = Vector3(h.y / r, spin.y * maxf(0.0, 1.0 - 4.0 * dt), -h.x / r)
	else:
		v.y -= float(f.gravity) * dt
		v -= v * (v.length() * float(f.drag) * dt)
		v += spin.cross(v) * (float(f.magnus) * dt)
		spin *= maxf(0.0, 1.0 - float(f.spin_fade) * dt)
	p += v * dt
	if p.y < r:
		p.y = r
		if v.y < -0.9:
			events.append(["bounce", -1, -v.y])
			v.y = -v.y * float(f.bounce)
			# the turf takes hold: the sliding part of the ball's lower side goes into roll
			var slip := Vector3(v.x - spin.z * -r, 0.0, v.z - spin.x * r)
			v -= Vector3(slip.x, 0.0, slip.z) * float(f.grip) * 0.4
			spin.x = lerpf(spin.x, v.z / r, float(f.grip) * 1.6)
			spin.z = lerpf(spin.z, -v.x / r, float(f.grip) * 1.6)
		else:
			v.y = 0.0
	_posts(t, r, events)
	_walls(t, r, events)


func _walls(t: Dictionary, r: float, events: Array) -> void:
	var c: Dictionary = t.court
	var f: Dictionary = t.feel
	var hw := float(c.width) * 0.5
	var hl := float(c.length) * 0.5
	var gw := float(c.goal_w) * 0.5
	var gh: float = c.goal_h
	if p.y > float(c.roof_h) - r:
		p.y = float(c.roof_h) - r
		v.y = -absf(v.y) * float(f.net)
		events.append(["net", -1, absf(v.y)])
	if absf(p.z) > hl - r and absf(p.x) < gw and p.y < gh:  # in the mouth of a goal: only its own net is behind it
		var s := signf(p.z)
		var e: float = f.goal_net
		if absf(p.z) > hl + float(c.goal_d) - r:
			p.z = s * (hl + float(c.goal_d) - r)
			v = Vector3(v.x * 0.35, v.y * 0.5, -v.z * e)
			spin *= 0.3
		if absf(p.z) > hl + r:
			if absf(p.x) > gw - r:
				p.x = signf(p.x) * (gw - r)
				v.x = -v.x * e
			if p.y > gh - r:
				p.y = gh - r
				v.y = -absf(v.y) * e
		return
	var hard := p.y < float(c.board_h) + 0.03
	var back: float = f.board if hard else f.net
	if absf(p.x) > hw - r:
		p.x = signf(p.x) * (hw - r)
		if v.x * p.x > 0.0:
			_wall_event(events, absf(v.x), hard)
			v.x = -v.x * back
			v.z *= 0.94 if hard else 0.8
			spin.y *= -0.3
	if absf(p.z) > hl - r:
		p.z = signf(p.z) * (hl - r)
		if v.z * p.z > 0.0:
			_wall_event(events, absf(v.z), hard)
			v.z = -v.z * back
			v.x *= 0.94 if hard else 0.8
			spin.y *= -0.3


func _wall_event(events: Array, speed: float, hard: bool) -> void:
	if speed > 0.8:
		events.append(["wall" if hard else "net", -1, speed])


func _posts(t: Dictionary, r: float, events: Array) -> void:
	var c: Dictionary = t.court
	var hl := float(c.length) * 0.5
	var pr: float = c.post_r
	if absf(absf(p.z) - hl) > r + pr:
		return
	var gw := float(c.goal_w) * 0.5
	var gh: float = c.goal_h
	if absf(p.x) > gw + r + pr or p.y > gh + r + pr:
		return
	var z := signf(p.z) * hl
	for k in 3:  # left post, right post, bar
		var near := Vector3(clampf(p.x, -gw, gw), gh, z) if k == 2 else Vector3(-gw if k == 0 else gw, clampf(p.y, 0.0, gh), z)
		var d := p - near
		var l := d.length()
		if l < r + pr and l > 0.0001:
			var n := d / l
			p = near + n * (r + pr)
			var into := v.dot(n)
			if into < 0.0:
				v -= n * (into * (1.0 + float(t.feel.post)))
				events.append(["post", -1, -into])
