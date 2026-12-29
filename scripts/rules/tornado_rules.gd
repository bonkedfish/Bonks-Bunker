# TornadoRules — D-224 W: the one tornado, pure (no nodes): the way it takes over the map (a plan the host draws and sends; every PC works the funnel's place out
# from it and the seconds since it touched down, so it stands in the same spot everywhere), its strength while it grows and fades, the wind and the flying debris at a
# distance, and what counts as shelter. Tuning: data/tuning/weather_hazards.json "tornado". Depends on: nothing.
class_name TornadoRules
extends RefCounted


# A plan: [from x, from z, heading (rad, 0 = +x), wobble phase]. near = map (x, z) of whoever should see it; bunker = map (x, z) to keep bunker_m away from.
static func plan(rng: RandomNumberGenerator, near: Vector2, bunker: Vector2, bunker_m: float, t: Dictionary) -> PackedFloat32Array:
	var best := PackedFloat32Array()
	var best_d := -1.0
	for i in 40:
		var heading := deg_to_rad(-45.0 + rng.randf_range(-55.0, 55.0))  # most come up from the south-west
		var dir := Vector2.from_angle(heading)
		var side := dir.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var by := near + side * rng.randf_range(float(t.near_m[0]), float(t.near_m[1]))
		var from := by - dir * float(t.lead_m)
		var p := PackedFloat32Array([from.x, from.y, heading, rng.randf() * TAU])
		var d := nearest(p, bunker, t)
		if d >= bunker_m:
			return p
		if d > best_d:
			best_d = d
			best = p
	# somebody lives next door to the bunker: the whole line moves over, away from it
	var dir := Vector2.from_angle(best[2])
	var from := Vector2(best[0], best[1])
	var off := (from - bunker).dot(dir.orthogonal())
	var away := dir.orthogonal() * (1.0 if off >= 0.0 else -1.0)
	for i in 12:
		if best_d >= bunker_m:
			break
		from += away * (bunker_m - best_d + 5.0)
		best = PackedFloat32Array([from.x, from.y, best[2], best[3]])
		best_d = nearest(best, bunker, t)
	return best


static func seconds(t: Dictionary) -> float:
	return float(t.length_m) / float(t.speed_mps)


# Where it stands `s` seconds after touching down, map (x, z).
static func at(p: PackedFloat32Array, s: float, t: Dictionary) -> Vector2:
	var dir := Vector2.from_angle(p[2])
	var gone := s * float(t.speed_mps)
	var w := float(t.wobble_m)
	var side := (sin(gone * 0.0052 + p[3]) * 0.62 + sin(gone * 0.0131 + p[3] * 2.7) * 0.38) * w
	var lag := sin(gone * 0.009 + p[3] * 1.7) * w * 0.4  # it hesitates and hurries
	return Vector2(p[0], p[1]) + dir * (gone + lag) + dir.orthogonal() * side


# How near its whole way comes to `q`.
static func nearest(p: PackedFloat32Array, q: Vector2, t: Dictionary) -> float:
	var best := INF
	var s := 0.0
	var end := seconds(t)
	while s <= end:
		best = minf(best, at(p, s, t).distance_to(q))
		s += 1.0
	return best


# 0..1: the rope comes down over grow_s and goes back up over fade_s.
static func strength(s: float, t: Dictionary) -> float:
	if s < 0.0:
		return 0.0
	return clampf(minf(s / float(t.grow_s), (seconds(t) - s) / float(t.fade_s)), 0.0, 1.0)


# The wind's push on somebody `off` = his place minus the funnel's (x, z): (x, up, z) in m/s.
static func wind(off: Vector2, power: float, t: Dictionary) -> Vector3:
	var d := off.length()
	var reach := float(t.reach_m)
	if d >= reach or power <= 0.0:
		return Vector3.ZERO
	var core := float(t.core_m)
	var k := power * (1.0 if d <= core else pow(1.0 - (d - core) / (reach - core), 2.2))
	var inward := -off / d if d > 0.01 else Vector2.ZERO
	var round_it := Vector2(-inward.y, inward.x)  # counter-clockwise from above, as they turn in the north
	var pull := inward * float(t.pull_mps) * (minf(d / core, 1.0))
	var flat := (pull + round_it * float(t.spin_mps)) * k
	return Vector3(flat.x, float(t.lift_mps) * power if d <= core else 0.0, flat.y)


# Health a second from things flying about.
static func hurt(d: float, power: float, t: Dictionary) -> float:
	var core := float(t.core_m)
	var far := float(t.debris_m)
	if d >= far:
		return 0.0
	return power * lerpf(float(t.hurt_core), float(t.hurt_reach), clampf((d - core) / (far - core), 0.0, 1.0))


# Four walls and a roof (rays that hit something, of 8, and whether there is a roof).
static func sheltered(roof: bool, walls: int, t: Dictionary) -> bool:
	return roof and walls >= int(t.walls_needed)
