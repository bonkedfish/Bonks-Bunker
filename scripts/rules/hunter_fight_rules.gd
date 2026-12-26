# HunterFightRules - the rules of Hunter Conner's fight "Detention" (D-218): which phase, when a shot lands, who he notices in
# the dark, where the court burns, how a dodgeball flies. Pure: no nodes, no physics, no rendering; the same answer on every peer.
# Positions are Vector2 (x, z) in the school's frame unless said otherwise. Numbers: data/tuning/hunter_fight.json (`t`).
# Depends on: nothing.
class_name HunterFightRules
extends RefCounted

enum Stage { WAIT, SNIPE, CUT, DARK, BOARD, BRAWL, OVER }


# The phase (0..2) his health asks for.
static func phase_for(share: float, phases: Array) -> int:
	var at := 0
	for i in phases.size():
		if share <= float(phases[i].below):
			at = i
	return at


# The stage that follows, one at a time: a big hit never skips the dark.
static func next_stage(stage: int, share: float, phases: Array) -> int:
	var want := phase_for(share, phases)
	if stage == Stage.SNIPE and want >= 1:
		return Stage.CUT
	if stage == Stage.DARK and want >= 2:
		return Stage.BOARD
	return stage


static func title(stage: int, phases: Array) -> String:
	match stage:
		Stage.SNIPE:
			return str(phases[0].title)
		Stage.CUT, Stage.DARK:
			return str(phases[1].title)
		Stage.BOARD, Stage.BRAWL:
			return str(phases[2].title)
	return ""


# Share of his usual pauses with this many players in the gym.
static func tempo(players: int, table: Array) -> float:
	return float(table[clampi(players, 1, table.size()) - 1])


# The laser drags after its target and catches up while it settles (0..1).
static func aim_step(aim: Vector3, target: Vector3, settled: float, delta: float, t: Dictionary) -> Vector3:
	var pull := lerpf(float(t.lag_from), float(t.lag_to), clampf(settled, 0.0, 1.0))
	return aim.lerp(target, 1.0 - exp(-pull * delta))


# How much of a "there!" this moment is, 0..1 per notice_s: in his beam, too close, running nearby, or your own light on.
static func notices(from: Vector2, facing: Vector2, to: Vector2, sees: bool, speed: float, crouched: bool, torch: bool, t: Dictionary) -> bool:
	var off := to - from
	var d := off.length()
	if d <= float(t.near_m):
		return true
	if speed > float(t.hear_run_speed) and not crouched and d <= float(t.hear_run_m):
		return true
	if not sees:
		return false
	var away := absf(rad_to_deg(facing.angle_to(off)))
	if away <= float(t.beam_half_deg) and d <= float(t.beam_m) * (0.7 if crouched else 1.0):
		return true
	return torch and away <= float(t.see_torch_half_deg) and d <= float(t.see_torch_m)


# Is somebody standing in the path of a charge (a strip from a to b)?
static func in_strip(p: Vector2, a: Vector2, b: Vector2, half_width: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= half_width


static func in_arc(from: Vector2, facing: Vector2, p: Vector2, reach: float, arc_deg: float) -> bool:
	var off := p - from
	return off.length() <= reach and (off.length() < 0.6 or absf(rad_to_deg(facing.angle_to(off))) <= arc_deg * 0.5)


# --- dodgeballs (Vector3) ---------------------------------------------------------------------------------------------

static func ball_seconds(from: Vector3, to: Vector3, speed: float) -> float:
	return maxf(from.distance_to(to) / speed, 0.55)


static func ball_at(from: Vector3, to: Vector3, k: float) -> Vector3:
	var p := from.lerp(to, k)
	p.y += 4.0 * k * (1.0 - k) * (0.6 + from.distance_to(to) * 0.09)
	return p


# --- the burning court ------------------------------------------------------------------------------------------------

# Patches of one wave: [x, z, seconds after the wave starts]. Three figures take turns - stripes with lanes between, a ring with gaps,
# single patches kept apart - and every figure leaves lanes at least lane_m wide between the middles of its burning parts' edges.
static func fire_wave(seed_: int, wave: int, area: Array, centre: Vector2, clear: Array, t: Dictionary) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, wave])
	var spots := PackedVector2Array()
	var r := float(t.patch_r)
	var step := r * 1.7
	var pitch := float(t.lane_m) + r * 2.0
	match (wave + absi(seed_)) % 3:
		0:  # stripes across the court, each open at one end
			var z := float(area[1]) + rng.randf_range(1.0, pitch)
			var left := rng.randf() < 0.5
			while z < float(area[3]):
				var x := float(area[0]) + (0.0 if left else 8.0)
				while x < float(area[2]) - (8.0 if left else 0.0):
					spots.append(Vector2(x, z + sin(x * 0.35 + float(seed_ % 7)) * 0.6))
					x += step
				left = not left
				z += pitch * 1.7
		1:  # a ring round the scoreboard with four gaps
			var ring := rng.randf_range(8.0, 11.0)
			var turn := rng.randf() * TAU
			var n := int(TAU * ring / step)
			for i in n:
				var a := TAU * i / n
				var gap := absf(wrapf((a - turn) * 4.0, -PI, PI)) / 4.0 * ring  # metres to the middle of the nearest gap
				if gap > float(t.lane_m) * 0.5 + r:
					spots.append(centre + Vector2.from_angle(a) * ring)
		_:  # islands
			for tries in 240:
				var p := Vector2(rng.randf_range(area[0], area[2]), rng.randf_range(area[1], area[3]))
				var ok := true
				for q in spots:
					ok = ok and q.distance_to(p) >= pitch
				if ok:
					spots.append(p)
	var out := PackedVector3Array()
	for p in spots:
		if p.x < float(area[0]) or p.x > float(area[2]) or p.y < float(area[1]) or p.y > float(area[3]):
			continue
		var free := true
		for c: Array in clear:
			free = free and p.distance_to(Vector2(c[0], c[1])) > float(c[2]) + r
		if free:
			out.append(Vector3(p.x, p.y, p.distance_to(centre) / float(t.spread_mps)))
	while out.size() > int(t.max_patches):  # thinned out evenly, never a longer wall
		out.remove_at(rng.randi() % out.size())
	return out


# 0 nothing, below 0 = the warning (-1 .. 0), above 0 = burning this strongly. age = seconds since the wave started.
static func patch_heat(age: float, starts: float, t: Dictionary) -> float:
	var a := age - starts
	if a <= 0.0:
		return 0.0
	if a < float(t.warn_s):
		return -a / float(t.warn_s)
	a -= float(t.warn_s)
	return clampf(minf(a / 0.4, (float(t.burn_s) - a) / float(t.out_s)), 0.0, 1.0)


static func burns_at(p: Vector2, age: float, patches: PackedVector3Array, t: Dictionary) -> bool:
	for s in patches:
		if patch_heat(age, s.z, t) > 0.5 and Vector2(s.x, s.y).distance_to(p) <= float(t.patch_r):
			return true
	return false
