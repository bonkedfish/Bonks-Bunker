# WeatherRules — the weather's rules (D-099), pure (no nodes): which state comes next and for how long, what each
# state means (rain / storm / fog levels), how levels blend, how much a lightning strike hurts at a distance, how
# much less zombies hear, how much a storm adds to the disc golf wind. Tuning: data/tuning/weather.json.
# Depends on: DataLoader.
class_name WeatherRules
extends RefCounted

const DATA_PATH := "res://data/tuning/weather.json"
const STATES := ["clear", "fog", "rain", "storm", "dust"]  # D-162 dust storms

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(DATA_PATH)
	return _t


# The next state by weight, never the current one.
static func pick_next(current: String, rng: RandomNumberGenerator, t: Dictionary) -> String:
	var total := 0.0
	for s: String in t.states:
		if s != current:
			total += float(t.states[s].weight)
	var r := rng.randf() * total
	for s: String in t.states:
		if s == current:
			continue
		r -= float(t.states[s].weight)
		if r <= 0.0:
			return s
	return "clear"


static func duration_s(state: String, rng: RandomNumberGenerator, t: Dictionary) -> float:
	var m: Array = t.states[state].minutes
	return rng.randf_range(float(m[0]), float(m[1])) * 60.0


# (rain, storm, fog) a state settles at.
static func levels(state: String, t: Dictionary) -> Vector3:
	var s: Dictionary = t.states.get(state, t.states.clear)
	return Vector3(float(s.rain), float(s.storm), float(s.fog))


# Moves `now` toward `target` at full change per blend_seconds.
static func blend(now: Vector3, target: Vector3, delta: float, t: Dictionary) -> Vector3:
	var step := delta / maxf(float(t.blend_seconds), 0.01)  # each level on its own
	return Vector3(move_toward(now.x, target.x, step), move_toward(now.y, target.y, step), move_toward(now.z, target.z, step))


# Multiplier on zombies' noise radius for the current levels (the strongest effect wins).
static func hearing_mult(lv: Vector3, t: Dictionary) -> float:
	var h: Dictionary = t.hearing
	return minf(minf(lerpf(1.0, float(h.rain), lv.x), lerpf(1.0, float(h.storm), lv.y)), lerpf(1.0, float(h.fog), lv.z))


# Damage from a strike `d` metres away (0 outside radius_m, full at the centre, linear between).
static func strike_damage(d: float, t: Dictionary) -> float:
	var l: Dictionary = t.lightning
	return float(l.damage) * clampf(1.0 - d / float(l.radius_m), 0.0, 1.0)


# D-136: wetness (x) and puddles (y), 0..1, one step on. rain = the rain level now; sun = 1 by day .. 0 at night
# (things dry slower after dark). Puddles only fill once the ground is properly wet and keep surfaces damp.
static func wet_step(wet: Vector2, rain: float, sun: float, delta: float, t: Dictionary) -> Vector2:
	var w: Dictionary = t.get("wet", {})
	if w.is_empty():
		return Vector2.ZERO
	var dry := lerpf(float(w.night_dry_mult), 1.0, clampf(sun, 0.0, 1.0))
	var x := wet.x
	var y := wet.y
	if rain > 0.05:
		x = move_toward(x, 1.0, delta * rain / float(w.wet_in_s))
		if x >= float(w.puddle_start):
			y = move_toward(y, 1.0, delta * rain / float(w.puddle_in_s))
	else:
		x = move_toward(x, 0.0, delta * dry / float(w.dry_s))
		y = move_toward(y, 0.0, delta * dry / float(w.puddle_dry_s))
	return Vector2(maxf(x, y * 0.6), y)


# D-162: how dusty a state is (0..1; only the dust storm has any).
static func dust_level(state: String, t: Dictionary) -> float:
	return float(t.states.get(state, t.states.clear).get("dust", 0.0))


# D-137: foliage wind (strength, gust) 0..1 for the blended weather levels (rain, storm, fog).
static func wind_for(lv: Vector3, t: Dictionary) -> Vector2:
	var w: Dictionary = t.get("wind", {})
	if w.is_empty():
		return Vector2(0.25, 0.3)
	var v := Vector2(w.clear[0], w.clear[1])
	v = v.lerp(Vector2(w.fog[0], w.fog[1]), clampf(lv.z - lv.x, 0.0, 1.0))
	v = v.lerp(Vector2(w.rain[0], w.rain[1]), clampf(lv.x, 0.0, 1.0))
	return v.lerp(Vector2(w.storm[0], w.storm[1]), clampf(lv.y, 0.0, 1.0))


# D-137: the wind's direction (unit, map x/z) at time `s` seconds: dir_deg swinging +-dir_turn_deg.
static func wind_dir(s: float, t: Dictionary) -> Vector2:
	var w: Dictionary = t.get("wind", {})
	if w.is_empty():
		return Vector2.RIGHT
	var a := deg_to_rad(float(w.dir_deg) + float(w.dir_turn_deg) * sin(TAU * s / float(w.dir_period_s)))
	return Vector2(cos(a), sin(a))


# Disc golf wind in a storm: stronger by storm_wind_add_mps (scaled by the storm level), capped.
static func storm_wind(wind: Vector2, storm: float, rng: RandomNumberGenerator, t: Dictionary) -> Vector2:
	if storm <= 0.01:
		return wind
	var dir := wind.normalized() if wind.length() > 0.01 else Vector2.from_angle(rng.randf() * TAU)
	return dir * minf(wind.length() + float(t.storm_wind_add_mps) * storm, float(t.storm_wind_max_mps))
