# WardNineRules - D-226 the arithmetic of the fight with Bed Nine (WardNineFight), without nodes. t = data/tuning/ward_nine.json.
class_name WardNineRules
extends RefCounted


static func running(off: int, machines: int) -> int:
	var n := 0
	for i in machines:
		n += 0 if off & (1 << i) != 0 else 1
	return n


# Share of a hit that counts with n machines running and `players` in the ward.
static func damage_share(n: int, players: int, t: Dictionary) -> float:
	var by_n: Array = t.damage_by_running
	var by_p: Array = t.toughness_by_players
	return float(by_n[clampi(n, 0, by_n.size() - 1)]) * float(by_p[clampi(players - 1, 0, by_p.size() - 1)])


# Share of his whole health that comes back each second.
static func heal_share(n: int, t: Dictionary) -> float:
	var h: Array = t.heal_by_running
	return float(h[clampi(n, 0, h.size() - 1)])


static func patients(players: int, t: Dictionary) -> int:
	var c: Array = t.patients_by_players
	return int(c[clampi(players - 1, 0, c.size() - 1)])


# room = [x0, y0, z0, x1, y1, z1] in the place's frame.
static func inside(p: Vector3, room: Array) -> bool:
	return p.x > float(room[0]) and p.y > float(room[1]) and p.z > float(room[2]) and p.x < float(room[3]) and p.y < float(room[4]) and p.z < float(room[5])
