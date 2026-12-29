# HazardRules — D-224 W: what weather does to a body that is outside in it, pure (no nodes). Acid: health and gear condition a second, the puddles afterwards;
# radiation and cold: doses of a timed effect a second; how much worn armor keeps off; what radiation does to the dead; where a puddle of
# shaders/street_surface.gdshader lies (the same noise, so what you see is what burns). Tuning: data/tuning/weather_hazards.json. Depends on: DataLoader.
class_name HazardRules
extends RefCounted

const PATH := "res://data/tuning/weather_hazards.json"

static var _t: Dictionary = {}


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(PATH)
	return _t


# Share of a hazard ("acid", "rad", "cold") that gets through these armor ids (1 = all of it).
static func exposure(hazard: String, worn: Array, t: Dictionary) -> float:
	var by: Dictionary = (t.get(hazard, {}) as Dictionary).get("cover", {})
	var kept := 0.0
	for id: String in worn:
		kept += float(by.get(id, 0.0))
	return 1.0 - minf(kept, float(t.cover_max))


# Health lost over `seconds` in acid rain at `level` 0..1.
static func acid_damage(level: float, seconds: float, through: float, t: Dictionary) -> float:
	return float(t.acid.hp_per_s) * clampf(level, 0.0, 1.0) * seconds * through


# Health a zombie loses, never below zombie_floor of its full health.
static func acid_on_zombie(level: float, seconds: float, health: float, full: float, t: Dictionary) -> float:
	var want := float(t.acid.zombie_share_per_s) * full * clampf(level, 0.0, 1.0) * seconds
	return clampf(health - full * float(t.acid.zombie_floor), 0.0, want)


# Condition an armor piece / the weapon in hand has after `seconds` of acid.
static func acid_wear(cond: float, level: float, seconds: float, weapon: bool, t: Dictionary) -> float:
	return maxf(cond - float(t.acid.weapon_per_s if weapon else t.acid.gear_per_s) * level * seconds, 0.0)


# How strong the acid on the ground still is (1 = it has just rained): one step on.
static func acid_left(now: float, raining: float, seconds: float, t: Dictionary) -> float:
	if raining > 0.05:
		return maxf(now, minf(1.0, raining))
	return move_toward(now, 0.0, seconds / maxf(float(t.acid.puddles.fade_s), 0.01))


static func puddle_damage(left: float, seconds: float, t: Dictionary) -> float:
	return float(t.acid.puddles.hp_per_s) * clampf(left, 0.0, 1.0) * seconds


# Doses of the effect over `seconds` (radiation, cold).
static func doses(hazard: String, level: float, seconds: float, through: float, t: Dictionary) -> float:
	return float(t[hazard].doses_per_s) * clampf(level, 0.0, 1.0) * seconds * through


# [speed, damage taken] of a zombie outside at radiation `level`.
static func rad_zombie(level: float, t: Dictionary) -> Vector2:
	var z: Dictionary = t.rad.zombies
	return Vector2(lerpf(1.0, float(z.speed), level), lerpf(1.0, float(z.damage_taken), level))


# Is there a puddle on paved ground at map (x, z)? Only the noise part of the shader's low spots: what it adds at the edges and in potholes makes puddles bigger,
# never smaller, so this never burns anybody on ground that looks dry.
static func puddle_at(p: Vector2, puddles: float) -> bool:
	if puddles <= 0.001:
		return false
	return _fbm(p / 4.5 + Vector2(13.0, 13.0)) > 1.0 - puddles * 0.48 + 0.03


static func _hash(p: Vector2) -> float:
	p = p * Vector2(123.34, 456.21)
	p = p - p.floor()
	var d := p.dot(p + Vector2(45.32, 45.32))
	p += Vector2(d, d)
	var v := p.x * p.y
	return v - floorf(v)


static func _vnoise(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	var u := f * f * (Vector2(3.0, 3.0) - f * 2.0)
	return lerpf(lerpf(_hash(i), _hash(i + Vector2(1, 0)), u.x), lerpf(_hash(i + Vector2(0, 1)), _hash(i + Vector2(1, 1)), u.x), u.y)


static func _fbm(p: Vector2) -> float:
	return _vnoise(p) * 0.58 + _vnoise(p * 2.13 + Vector2(7.1, 7.1)) * 0.27 + _vnoise(p * 4.71 + Vector2(3.3, 3.3)) * 0.15
