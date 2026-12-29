# WeatherRules — the weather's rules (D-099), pure (no nodes): which state comes next and for how long, what each
# state means (rain / storm / fog levels), how levels blend, how much a lightning strike hurts at a distance, how
# much less zombies hear, how much a storm adds to the disc golf wind. Tuning: data/tuning/weather.json.
# D-224 W: acid rain, radiation storm, tornado ("danger": rare, never close together, not in a new world's first minutes), ash fall and snow; the AIR levels
# (acid, rad, gale, ash, snow) blend like dust does. What they do to people: HazardRules, TornadoRules.
# Depends on: DataLoader.
class_name WeatherRules
extends RefCounted

const DATA_PATH := "res://data/tuning/weather.json"
const STATES := ["clear", "fog", "rain", "storm", "dust", "acid", "radiation", "tornado", "ash", "snow"]  # D-162 dust storms; D-224
const AIR := ["acid", "rad", "gale", "ash", "snow"]  # D-224: more levels a state may name (PackedFloat32Array in this order)

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(DATA_PATH)
	return _t


# How likely a state is now. ctx (D-224, all optional): age_s = how long this world has been played, since_danger_s, night 0..1, season.
# Without ctx: the plain weight.
static func weight_of(state: String, t: Dictionary, ctx := {}) -> float:
	var d: Dictionary = t.states[state]
	var w := float(d.weight)
	if ctx.is_empty():
		return w
	if bool(d.get("danger", false)):
		var g: Dictionary = t.danger
		if float(ctx.get("age_s", 0.0)) < float(g.first_min) * 60.0 or float(ctx.get("since_danger_s", INF)) < float(g.gap_min) * 60.0:
			return 0.0
		w *= float(g.due_mult)
	w *= lerpf(1.0, float(d.get("night_mult", 1.0)), clampf(float(ctx.get("night", 0.0)), 0.0, 1.0))
	return w * float((d.get("season", {}) as Dictionary).get(str(ctx.get("season", "")), 1.0))


static func title(state: String, t: Dictionary) -> String:
	return str((t.states.get(state, {}) as Dictionary).get("name", state.capitalize()))


static func is_danger(state: String, t: Dictionary) -> bool:
	return bool((t.states.get(state, {}) as Dictionary).get("danger", false))


# How long before it starts everybody is told.
static func warn_s(state: String, t: Dictionary) -> float:
	return float((t.states.get(state, {}) as Dictionary).get("warn_s", 0.0))


# The next state by weight, never the current one, and never a dangerous one straight after another.
static func pick_next(current: String, rng: RandomNumberGenerator, t: Dictionary, ctx := {}) -> String:
	var total := 0.0
	for s: String in t.states:
		if s != current and not (is_danger(current, t) and is_danger(s, t)):
			total += weight_of(s, t, ctx)
	var r := rng.randf() * total
	for s: String in t.states:
		if s == current or (is_danger(current, t) and is_danger(s, t)):
			continue
		var w := weight_of(s, t, ctx)
		r -= w
		if r <= 0.0 and w > 0.0:
			return s
	return "clear"


# D-224: the AIR levels a state settles at, in the order of AIR.
static func air_levels(state: String, t: Dictionary) -> PackedFloat32Array:
	var d: Dictionary = t.states.get(state, t.states.clear)
	var out := PackedFloat32Array()
	for k: String in AIR:
		out.append(float(d.get(k, 0.0)))
	return out


# D-224: snow (or ash) lying on the ground, 0..max: one step on. falling = its level in the air now.
static func settle(now: float, falling: float, most: float, delta: float, t: Dictionary) -> float:
	var g: Dictionary = t.cover_ground
	if falling > 0.05:
		return move_toward(now, maxf(now, most), delta * falling * most / float(g.settle_s))
	return move_toward(now, 0.0, delta * most / float(g.melt_s))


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
