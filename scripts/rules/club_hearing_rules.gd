# ClubHearingRules - D-227 the rules of the hearing in the ballroom of the country club (ClubHearing): which part it is in, where the ball machine drops its balls, who gets hit.
# Pure: no scene, no rendering; numbers come from data/tuning/club_hearing.json. Depends on: nothing.
class_name ClubHearingRules

enum Stage {WAIT, INTERVIEW, VOTE, SUDDEN, OVER}


# The next part for his share of health; parts are never skipped and never go back.
static func next_stage(now: int, share: float, t: Dictionary) -> int:
	if now == Stage.INTERVIEW and share <= float(t.vote_below):
		return Stage.VOTE
	if now == Stage.VOTE and share <= float(t.sudden_below):
		return Stage.SUDDEN
	return now


# A number out of a list by how many players are there (the last one counts for more).
static func by_players(list: Array, players: int) -> float:
	return float(list[clampi(players - 1, 0, list.size() - 1)])


# Is p (the house's frame) in the room [x0, y0, z0, x1, y1, z1]?
static func inside(p: Vector3, r: Array) -> bool:
	return p.x >= r[0] and p.x <= r[3] and p.y >= r[1] and p.y <= r[4] and p.z >= r[2] and p.z <= r[5]


# Where a volley comes down: one ball for each player's feet and a little ahead of his run, the rest spread through the room, none on another.
static func volley(seed_value: int, players: PackedVector3Array, speeds: PackedVector3Array, n: int, t: Dictionary) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var r: Array = t.room
	var v: Dictionary = t.volley
	var gap := float(v.radius) * 1.25
	var out := PackedVector2Array()
	for i in players.size():
		var ahead := players[i] + speeds[i] * float(v.warn) * float(v.lead)
		out.append(Vector2(clampf(ahead.x, r[0] + 0.7, r[3] - 0.7), clampf(ahead.z, r[2] + 0.7, r[5] - 0.7)))
	var tries := 0
	while out.size() < n and tries < 200:
		tries += 1
		var p := Vector2(rng.randf_range(r[0] + 0.8, r[3] - 0.8), rng.randf_range(r[2] + 0.8, r[5] - 0.8))
		var free := true
		for q in out:
			free = free and q.distance_to(p) >= gap
		if free:
			out.append(p)
	return out


# Does a ball that comes down at `at` hit somebody whose feet are at p? Up on the gallery nobody is hit.
static func hit(at: Vector2, p: Vector3, t: Dictionary) -> bool:
	return p.y < float(t.volley.top_y) and at.distance_to(Vector2(p.x, p.z)) <= float(t.volley.radius)


# The place of a ball on its way, k 0..1: a high arc from the machine to the floor.
static func flight(from: Vector3, to: Vector2, floor_y: float, k: float) -> Vector3:
	var p := from.lerp(Vector3(to.x, floor_y, to.y), k)
	p.y += 1.5 * 4.0 * k * (1.0 - k)
	return p


# How much of a hit reaches him: sheltered by the vote, wide open right after a lost one.
static func damage_share(stage: int, players: int, exposed: bool, t: Dictionary) -> float:
	var base := by_players(t.toughness, players)
	if exposed:
		return base * float(t.vote.exposed)
	return base * (float(t.vote.in_chair_mult) if stage == Stage.VOTE else 1.0)
