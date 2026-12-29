# FightLadderRules - D-227 the sums of the fist-fight ladder in Kearney Combat (FightRing), without nodes. t = data/tuning/fight_ladder.json; card = what is saved of a player
# {"best": rungs won (0..6), "won", "lost", "belt": has the belt}. Pure.
class_name FightLadderRules
extends RefCounted


static func clean(card: Variant) -> Dictionary:
	var c: Dictionary = card if card is Dictionary else {}
	return {"best": maxi(0, int(c.get("best", 0))), "won": maxi(0, int(c.get("won", 0))), "lost": maxi(0, int(c.get("lost", 0))), "belt": bool(c.get("belt", false))}


# The rung this player fights next: one above his best; a champion defends the belt against anybody (salt picks whom).
static func rung(card: Dictionary, t: Dictionary, salt: int) -> int:
	var n := (t.rungs as Array).size()
	return int(card.best) if int(card.best) < n else absi(salt) % n


static func defends(card: Dictionary, t: Dictionary) -> bool:
	return int(card.best) >= (t.rungs as Array).size()


# Caps back for a stake on the challenger, the stake included.
static func pays(stake: int, at: int, defending: bool, t: Dictionary) -> int:
	return floori(stake * float(t.champion.again_pays if defending else t.rungs[at].pays))


static func house_pays(stake: int, at: int, t: Dictionary) -> int:
	return floori(stake * float(t.rungs[at].house_pays))


# May this be put down? A stake is one of the book's amounts and no more than what the player has.
static func stake_ok(stake: int, caps: int, t: Dictionary) -> bool:
	return caps >= stake and (t.stakes as Array).any(func(v: Variant) -> bool: return int(v) == stake)


static func after(card: Dictionary, at: int, won: bool, t: Dictionary) -> Dictionary:
	var c := card.duplicate()
	if won:
		c.won = int(c.won) + 1
		if at == int(c.best):
			c.best = int(c.best) + 1
		if int(c.best) >= (t.rungs as Array).size():
			c.belt = true
	else:
		c.lost = int(c.lost) + 1
	return c


static func in_ring(p: Vector3, t: Dictionary, grow := 0.0) -> bool:  # p in the house's frame
	var r: Dictionary = t.ring
	return absf(p.x - float(r.at[0])) < float(r.half_m) + grow and absf(p.z - float(r.at[1])) < float(r.half_m) + grow and p.y > float(r.floor_y) - 0.35 and p.y < float(r.floor_y) + 2.6
