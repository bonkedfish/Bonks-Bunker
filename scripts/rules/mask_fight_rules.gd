# MaskFightRules - D-227 the arithmetic of the fight with Old Flux (MaskFight), without nodes. t = data/tuning/old_flux.json.
class_name MaskFightRules
extends RefCounted

enum Step { HUNT, WINDUP, BURN, LOOK }


static func by_players(list: Array, players: int) -> float:
	return float(list[clampi(players - 1, 0, list.size() - 1)])


# Share of a hit that counts.
static func damage_share(step: int, players: int, t: Dictionary) -> float:
	return (float(t.up_share) if step == Step.LOOK else float(t.down_share)) * by_players(t.toughness_by_players, players)


# How long a step lasts; HUNT ends earlier when somebody is near enough to be shown a proper arc.
static func seconds(step: int, stalled: bool, t: Dictionary) -> float:
	match step:
		Step.HUNT: return float(t.hunt_s)
		Step.WINDUP: return float(t.windup_s)
		Step.BURN: return float(t.burn_s)
	return float(t.stalled_look_s) if stalled else float(t.look_s)


# The step after `step` has run its time (`age` s); the same one while it goes on. near = metres to the nearest player.
static func next(step: int, age: float, near: float, stalled: bool, t: Dictionary) -> int:
	if step == Step.HUNT:
		if stalled or near > float(t.blind_m):
			return step   # no current, or nobody to teach
		return Step.WINDUP if age > float(t.hunt_s) or (age > float(t.hunt_s) * 0.45 and near < float(t.strike_m)) else step
	if age < seconds(step, stalled, t):
		return step
	return {Step.WINDUP: Step.BURN, Step.BURN: Step.LOOK, Step.LOOK: Step.HUNT}[step]


# Does somebody at `eye` looking along `way` stare into the arc at `arc`? (Walls are the fight's business.)
static func stares(eye: Vector3, way: Vector3, arc: Vector3, t: Dictionary) -> bool:
	var to := arc - eye
	return to.length() < float(t.blind_m) and rad_to_deg(way.angle_to(to)) < float(t.blind_deg)


# room = [x0, y0, z0, x1, y1, z1] in the place's frame.
static func inside(p: Vector3, room: Array) -> bool:
	return p.x > float(room[0]) and p.y > float(room[1]) and p.z > float(room[2]) and p.x < float(room[3]) and p.y < float(room[4]) and p.z < float(room[5])
