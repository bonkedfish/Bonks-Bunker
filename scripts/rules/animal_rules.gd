# AnimalRules — D-152 pure decisions for the decorative animals (no nodes, no rendering): which kind to spawn, when
# one is spooked, which way it flees, where a perched bird sits on a sagging wire. AnimalDirector drives them.
# Tuning: data/tuning/animals.json.
class_name AnimalRules
extends RefCounted


# A weighted pick from kinds (data "kinds"), skipping day_only kinds at night and, when wires is true, kinds that
# don't sit on wires. "" when nothing fits.
static func pick_kind(kinds: Dictionary, night: float, day_max_night: float, wires: bool, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: String in kinds:
		if _fits(kinds[k], night, day_max_night, wires):
			total += float(kinds[k].weight)
	if total <= 0.0:
		return ""
	var r := rng.randf() * total
	for k: String in kinds:
		if _fits(kinds[k], night, day_max_night, wires):
			r -= float(kinds[k].weight)
			if r <= 0.0:
				return k
	return ""


static func _fits(k: Dictionary, night: float, day_max_night: float, wires: bool) -> bool:
	return (not bool(k.day_only) or night < day_max_night) and (not wires or bool(k.on_wires))


# Spooked when the player is within spook_m, or a loud noise went off within its radius.
static func spooked(player_d: float, spook_m: float, noise_d: float, noise_r: float) -> bool:
	return player_d < spook_m or noise_d < noise_r


# Away from the threat on the ground (unit, y = 0), turned by up to +-35 degrees so a group scatters.
static func flee_dir(at: Vector3, threat: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var d := Vector3(at.x - threat.x, 0.0, at.z - threat.z)
	if d.length_squared() < 0.0001:
		d = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
	return d.normalized().rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))


# Take-off velocity: mostly up at first, away from the threat.
static func takeoff(at: Vector3, threat: Vector3, speed: float, rng: RandomNumberGenerator) -> Vector3:
	return flee_dir(at, threat, rng) * speed * 0.7 + Vector3.UP * speed * rng.randf_range(0.55, 0.8)


# A point t (0..1) along a wire from a to b that sags sag metres in the middle (the D-147 4t(1-t) shape).
static func wire_point(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
