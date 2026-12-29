# TradeRules - D-222 what things cost at a vendor and what may change hands. Pure: no nodes, no networking. Money = bottle caps.
#   price / gear_price      what a vendor asks for one item / one rolled weapon or armor piece
#   sale / gear_sale        what he pays: sell_rate of the price of the whole pile, rounded down (0 = not worth a cap)
#   sellable                quest items, worthless things and the "never" list stay with you
#   roll_stock              one day's goods: {"items": {id: count}, "gear": [instances with their own uid]}
#   buy_problem             "" or why a purchase is refused (stock, caps, weight)
#   crossed                 has the clock passed hour h between two looks at it (also over midnight, and when somebody slept)
# Depends on: VendorDB, ItemDB, GearRules, CarryRules.
class_name TradeRules
extends RefCounted

const CAP := "bottle_cap"
const HOURS := 24.0


static func price(id: String) -> int:
	return maxi(1, ceili(float(ItemDB.get_item(id).get("value", 0.0)) * float(VendorDB.rules().buy_rate)))


# What a rolled piece is worth: its item's value, by tier and condition, plus the mods on it.
static func worth(inst: Dictionary) -> float:
	var r := VendorDB.rules()
	var id := str(inst.id)
	var def := ItemDB.get_item(id)
	var v := float(def.get("value", 0.0))
	if not def.has("fixed_rarity"):  # those carry their tier in the value already
		v *= float(r.rarity_price.get(str(inst.get("rarity", "standard")), 1.0))
	v *= lerpf(float(r.cond_floor), 1.0, clampf(float(inst.get("cond", 1.0)), 0.0, 1.0))
	for m: String in inst.get("mods", []):
		v += float(ItemDB.get_item(m).get("value", 0.0))
	return v


static func gear_price(inst: Dictionary) -> int:
	return maxi(1, ceili(worth(inst) * float(VendorDB.rules().buy_rate)))


static func sale(id: String, n: int) -> int:
	return floori(float(ItemDB.get_item(id).get("value", 0.0)) * float(VendorDB.rules().sell_rate) * n + 0.0001)


static func gear_sale(inst: Dictionary) -> int:
	return floori(worth(inst) * float(VendorDB.rules().sell_rate) + 0.0001)


static func sellable(id: String) -> bool:
	if not ItemDB.has_item(id) or id in VendorDB.rules().never:
		return false
	var def := ItemDB.get_item(id)
	return str(def.category) != "quest" and float(def.value) > 0.0


# How many of an item make at least one cap (0 = never).
static func least(id: String) -> int:
	var one := float(ItemDB.get_item(id).get("value", 0.0)) * float(VendorDB.rules().sell_rate)
	return 0 if one <= 0.0 else maxi(1, ceili(1.0 / one - 0.0001))


static func roll_stock(goods: Array, rng: RandomNumberGenerator) -> Dictionary:
	var items := {}
	var gear := []
	for g: Dictionary in goods:
		if rng.randf() >= float(g.get("chance", 1.0)):
			continue
		var take := []
		if g.has("pick"):  # count draws, no weapon or armor twice while there are others
			var bag: Array = (g.pick as Array).duplicate()
			for i in int(g.get("count", 1)):
				if bag.is_empty():
					bag = (g.pick as Array).duplicate()
				take.append(str(bag.pop_at(rng.randi() % bag.size())))
		else:
			for i in rng.randi_range(int(g.min), int(g.max)):
				take.append(str(g.item))
		for id: String in take:
			if GearRules.is_gear(id):
				var inst := _roll_gear(id, g.get("rarity", []), rng)
				inst.uid = gear.size() + 1
				gear.append(inst)
			else:
				items[id] = int(items.get(id, 0)) + 1
	return {"items": items, "gear": gear}


# A rolled piece of one of these tiers (any tier when the list is empty), as good as GearRules makes them.
static func _roll_gear(id: String, tiers: Array, rng: RandomNumberGenerator) -> Dictionary:
	var inst := GearRules.roll(id, rng)
	for i in 400:
		if tiers.is_empty() or str(inst.rarity) in tiers:
			break
		inst = GearRules.roll(id, rng)
	return inst


static func buy_problem(cost: int, caps: int, weight_now: float, weight_more: float, n: int, in_stock: int) -> String:
	if n < 1 or in_stock < n:
		return "Sold out."
	if caps < cost:
		return "You are %d caps short." % (cost - caps)
	var t := CarryRules.load_tuning()
	if weight_more > 0.0 and weight_now + weight_more > float(t.carry_capacity) * float(t.stuck_ratio):
		return "You can't carry that."
	return ""


static func crossed(before: float, now: float, h: float) -> bool:
	if is_equal_approx(before, now):
		return false
	var span := fposmod(now - before, HOURS)
	var to := fposmod(h - before, HOURS)
	return to > 0.0 and to <= span


# A saved stock again, minus what the game no longer knows.
static func clean_stock(saved: Variant) -> Dictionary:
	var out := {"items": {}, "gear": []}
	if not saved is Dictionary:
		return out
	var items: Variant = (saved as Dictionary).get("items", {})
	if items is Dictionary:
		for id: String in items:
			if ItemDB.has_item(id) and int(items[id]) > 0:
				out.items[id] = int(items[id])
	var gear: Variant = (saved as Dictionary).get("gear", [])
	if gear is Array:
		for g: Variant in gear:
			if g is Dictionary and (g as Dictionary).has("id") and ItemDB.has_item(str(g.id)) and GearRules.is_gear(str(g.id)):
				var inst: Dictionary = (g as Dictionary).duplicate(true)
				inst.uid = out.gear.size() + 1
				out.gear.append(inst)
	return out
