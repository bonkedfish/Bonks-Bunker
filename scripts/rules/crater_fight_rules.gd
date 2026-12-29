# CraterFightRules - D-224 C: the rules of the fight with The Yield at the bottom of the bomb crater: which phase, where the ground breaks open, whether a
# radiation wave reaches somebody, how a thrown boulder flies, how many of the dead he calls. Pure: no nodes, no physics, no rendering; the same answer on
# every peer. Positions: Vector2 (x, z) from the crater's middle unless said otherwise. Numbers: data/tuning/crater_fight.json (`t`). Depends on: nothing.
class_name CraterFightRules
extends RefCounted

enum Stage { WAIT, PLANTING, ROOTING, GERMINATION, RISING, HARVEST, OVER }


# The stage that follows at this share of his health; one at a time, so a big hit never skips a phase.
static func next_stage(stage: int, share: float, phases: Array) -> int:
	if stage == Stage.PLANTING and share <= float(phases[1].below):
		return Stage.ROOTING
	if stage == Stage.GERMINATION and share <= float(phases[2].below):
		return Stage.RISING
	return stage


static func title(stage: int, phases: Array) -> String:
	match stage:
		Stage.PLANTING:
			return str(phases[0].title)
		Stage.ROOTING, Stage.GERMINATION:
			return str(phases[1].title)
		Stage.RISING, Stage.HARVEST:
			return str(phases[2].title)
	return ""


# A value listed for 1..6 players.
static func by_players(players: int, table: Array) -> float:
	return float(table[clampi(players, 1, table.size()) - 1])


static func in_arc(from: Vector2, facing: Vector2, p: Vector2, reach: float, arc_deg: float) -> bool:
	var off := p - from
	return off.length() <= reach and (off.length() < 1.2 or absf(rad_to_deg(facing.angle_to(off))) <= arc_deg * 0.5)


static func in_strip(p: Vector2, a: Vector2, b: Vector2, half_width: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= half_width


# Is `p` in the lee of one of the covers [Vector2 middle, half width]? The wave comes from the crater's middle.
static func sheltered(p: Vector2, covers: Array) -> bool:
	for c: Array in covers:
		var at: Vector2 = c[0]
		if p.length() > at.length() and Geometry2D.get_closest_point_to_segment(at, Vector2.ZERO, p).distance_to(at) < float(c[1]):
			return true
	return false


# Where the ground breaks open: one spot under every target (a little ahead of a runner), the rest scattered over the arena, never closer together than
# the gap somebody needs to stand in. seed_ = the same picture for everybody. [Vector2, ...]
static func eruptions(seed_: int, targets: PackedVector2Array, count: int, area: Vector2, t: Dictionary) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := PackedVector2Array()
	for p in targets:
		if out.size() < count:
			out.append(p.limit_length(area.y))
	var gap := float(t.radius) * 2.0 + float(t.gap_m)
	for tries in 160:
		if out.size() >= count:
			break
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(lerpf(area.x * area.x, area.y * area.y, rng.randf()))
		var ok := true
		for q in out:
			ok = ok and q.distance_to(p) >= gap
		if ok:
			out.append(p)
	return out


static func boulder_seconds(from: Vector3, to: Vector3, speed: float) -> float:
	return clampf(from.distance_to(to) / speed, 0.9, 2.4)


static func boulder_at(from: Vector3, to: Vector3, k: float) -> Vector3:
	var p := from.lerp(to, k)
	p.y += 4.0 * k * (1.0 - k) * (2.0 + from.distance_to(to) * 0.16)
	return p


# Radius of a wave `age` seconds after it broke loose.
static func wave_r(age: float, t: Dictionary) -> float:
	return float(t.from_r) + age * float(t.speed)
