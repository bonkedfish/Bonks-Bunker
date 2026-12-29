# RadiationRules - D-224 C: how much radiation a place gives and how a body fills up with it (what the doses do: EffectRules). Pure: no nodes, no rendering; the same answer on every peer.
# "Dose" = the level of the timed effect "radiation" (data/effects/effects.json): 0 none .. 5 as much as a body holds; the radiation storm gives the same. A place has a dose it pulls everybody
# towards: deeper in the crater and nearer the pool = higher. Leaving, the effect wears off by itself. Numbers: data/tuning/radiation.json.
# Depends on: nothing.
class_name RadiationRules
extends RefCounted


# The dose of a spot in a zone {r_m, depth: [[y, dose] ...] top first, pool: {r_m, dose, fade_m}}. at = metres from the zone's middle, y over its rim's field.
static func dose_at(at: Vector3, zone: Dictionary) -> float:
	var r := Vector2(at.x, at.z).length()
	if r > float(zone.r_m):
		return 0.0
	var out := _table(at.y, zone.depth)
	var pool: Dictionary = zone.get("pool", {})
	if not pool.is_empty() and at.y < float(pool.top_y):
		var off := maxf(r - float(pool.r_m), 0.0)
		out = maxf(out, float(pool.dose) * (1.0 - smoothstep(0.0, float(pool.fade_m), off)))
	return out * (1.0 - smoothstep(float(zone.r_m) - float(zone.fade_m), float(zone.r_m), r))


static func _table(y: float, t: Array) -> float:
	if y >= float(t[0][0]):
		return float(t[0][1])
	for i in range(1, t.size()):
		if y >= float(t[i][0]):
			return lerpf(float(t[i][1]), float(t[i - 1][1]), inverse_lerp(float(t[i][0]), float(t[i - 1][0]), y))
	return float(t[-1][1])


# Doses to add over `seconds` to a body that has `have` (0 = it holds already what the place gives), plus what wears off meanwhile. through = what the armor lets in.
static func add(have: float, place: float, through: float, seconds: float, effect_seconds: float, t: Dictionary) -> float:
	var want := place * through
	if want <= 0.0 or have >= want:
		return 0.0
	return minf(want - have, want * float(t.gain_per_s) * seconds) + seconds / effect_seconds


# Health lost per second only for being in such a place, whatever the body holds: the pool.
static func scald(place: float, t: Dictionary) -> float:
	return maxf(place - float(t.scald_from), 0.0) * float(t.scald_per_s)


# Clicks per second of a Geiger counter.
static func clicks(dose: float, t: Dictionary) -> float:
	return 0.0 if dose <= 0.05 else minf(float(t.clicks_min) + pow(dose, 1.6) * float(t.clicks_per_dose), float(t.clicks_max))
