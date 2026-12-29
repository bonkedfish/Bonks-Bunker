# EnemyNetRules - D-221, pure: which PC runs an enemy, and what the host believes of what that PC says.
# Depends on: nothing (numbers: data/net/sync.json "runner"). Used by: EnemyNet, net_split_test.
class_name EnemyNetRules


# dist: peer -> metres from its player to the enemy, only PCs that can run it. load: peer -> how many it runs now.
# The one that has it keeps it unless another is clearly nearer. Where players stand together nobody is clearly nearer: there the work is shared out,
# one body moving over when its PC runs share_gap more than the other.
static func pick(current: int, dist: Dictionary, load: Dictionary, t: Dictionary) -> int:
	var best := 1
	var best_d := INF
	for peer: int in dist:
		if float(dist[peer]) < best_d:
			best_d = dist[peer]
			best = peer
	var near := func(peer: int) -> bool: return float(dist[peer]) <= best_d / float(t.ratio) or float(dist[peer]) <= best_d + float(t.margin_m)
	if not dist.has(current) or not near.call(current):
		return best
	var least := current
	for peer: int in dist:
		if near.call(peer) and int(load.get(peer, 0)) < int(load.get(least, 0)):
			least = peer
	return least if int(load.get(current, 0)) - int(load.get(least, 0)) >= int(t.share_gap) else current


# Could it have walked from a to b in `seconds`? top = its fastest speed (m/s).
static func step_ok(a: Vector3, b: Vector3, seconds: float, top: float, t: Dictionary) -> bool:
	return b.is_finite() and Vector2(b.x - a.x, b.z - a.z).length() <= top * float(t.speed_slack) * clampf(seconds, 0.0, 2.0) + 0.75


# A swipe the runner says has landed. since_s = since the last one of this enemy.
static func swipe_ok(def: Dictionary, metres: float, target_radius: float, since_s: float, cooldown_mult: float, t: Dictionary) -> bool:
	var gap := (float(def.attack_windup) + float(def.attack_cooldown) * cooldown_mult) * 0.75
	return since_s >= gap and metres <= float(def.attack_reach) + target_radius + float(t.swipe_slack_m)
