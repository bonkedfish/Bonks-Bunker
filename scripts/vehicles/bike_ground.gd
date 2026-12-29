# BikeGround - D-221: one tick of the motorcycle's body over the ground, the same on the host, in the rider's prediction
# and in tests/road_probe. Wheels roll over what is low (a ledge, a road joint, a kerb, a slab end up to "ledge_m" of
# data/vehicles/bikes.json): move_and_slide sees the side of such a ledge as a wall, stops the bike dead and the rules
# call that a crash. So when a tick loses speed the same way is tried again lifted by ledge_m; only what still
# stands in the way there (walls, cars, trees, rails) stops the bike. One ledge costs a little speed (BikeRules.ledge_speed).
# Depends on: BikeRules (pure rules), a CharacterBody3D.
extends RefCounted

const COYOTE := 0.12       # s: ledges are still rolled over this long after the wheels left the ground (a rough patch)
const FRONT := 0.45        # m ahead of the body where the top of the ledge is measured (capsule 0.35 + a hand)

var _climb := 0.0          # m gained in one go (D-214 a kerb never throws the bike in the air)
var _base := INF           # height of the last even ground: a ledge is measured from there, however slowly it is climbed
var _air := 0.0            # s since the wheels were down
var _col := KinematicCollision3D.new()
var _q := PhysicsRayQueryParameters3D.new()


func reset() -> void:
	_climb = 0.0
	_base = INF
	_air = 0.0


# Moves the body one tick with `speed` m/s along fwd (level, length 1; speed < 0 = backwards) and returns the speed left.
func move(body: CharacterBody3D, fwd: Vector3, speed: float, gravity: float, dt: float) -> float:
	var from := body.global_transform
	var on_floor := body.is_on_floor()
	_air = 0.0 if on_floor else _air + dt
	body.velocity = fwd * speed + Vector3.UP * BikeRules.ride_vy(body.velocity.y, on_floor, _climb, gravity, dt)
	body.move_and_slide()
	var after := Vector3(body.velocity.x, 0.0, body.velocity.z).dot(fwd)
	if absf(speed) > 0.2 and absf(speed) - after * signf(speed) > maxf(absf(speed) * 0.03, 0.15) and _air < COYOTE and not _hit_somebody(body):
		var ledge := _roll_over(body, from, fwd * signf(speed), absf(speed) * dt)
		if ledge >= 0.0:
			_climb = 0.0
			_air = 0.0
			return BikeRules.ledge_speed(speed, ledge, BikeRules.tuning())
	_climb = BikeRules.climb_after(_climb, body.global_position.y - from.origin.y, body.is_on_floor())
	if body.is_on_floor():
		_base = body.global_position.y
	return after


static func _hit_somebody(body: CharacterBody3D) -> bool:
	for i in body.get_slide_collision_count():
		var c := body.get_slide_collision(i).get_collider()
		if c is Node and (c as Node).is_in_group("hittable"):
			return true
	return false


# Tries the tick again with the wheels lifted. The ledge's height (m) when the bike got over it, else -1 with the body
# left where move_and_slide put it.
func _roll_over(body: CharacterBody3D, from: Transform3D, dir: Vector3, way: float) -> float:
	var most := float(BikeRules.tuning().ledge_m)
	var base := minf(_base, from.origin.y)
	if from.origin.y - base > most + 0.05:
		base = from.origin.y
	# how high is what stands there? Measured just ahead of the front, from a hand over the most the wheels can take
	var top := _height_at(body, from.origin + dir * (FRONT + way), base + most + 0.6, base - 0.5)
	if top - base > most:
		return -1.0
	var at := from
	var lift := Vector3.UP * (most + 0.03)
	if body.test_move(at, lift, _col):
		lift = _col.get_travel()
	at.origin += lift
	var step := dir * way
	if body.test_move(at, step, _col):
		if _col.get_normal().y < 0.7:  # still something in the way up here: that is a wall
			return -1.0
		step = _col.get_travel()
	at.origin += step
	if body.test_move(at, -lift + Vector3.DOWN * body.floor_snap_length, _col):
		at.origin += _col.get_travel()
	else:
		at.origin -= lift
	if at.origin.y - base > most + 0.05:
		return -1.0
	body.global_transform = at
	body.velocity = Vector3.DOWN * 0.1  # a hair's breadth, so that the body knows about the floor under it
	body.move_and_slide()
	body.velocity = dir * way
	return clampf(at.origin.y - from.origin.y, 0.0, most)


func _height_at(body: CharacterBody3D, p: Vector3, y0: float, y1: float) -> float:
	_q.from = Vector3(p.x, y0, p.z)
	_q.to = Vector3(p.x, y1, p.z)
	_q.collision_mask = body.collision_mask
	_q.exclude = [body.get_rid()]
	var hit := body.get_world_3d().direct_space_state.intersect_ray(_q)
	return hit.position.y if not hit.is_empty() else y1
