# VendorDB - D-222 the vendors (data/vendors/vendors.json) by id, checked once: people, goods, prices, where they stand. Pure lookups.
# problems() lists what is wrong with the file (tests). Depends on: DataLoader, ItemDB, GearRules.
class_name VendorDB
extends RefCounted

const PATH := "res://data/vendors/vendors.json"

static var _data: Dictionary = {}


static func _all() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(PATH)
		for line in problems():
			push_error("VendorDB: " + line)
	return _data


static func rules() -> Dictionary:
	return _all().get("rules", {})


static func ids() -> Array:
	return _all().get("vendors", {}).keys()


static func has(id: String) -> bool:
	return _all().get("vendors", {}).has(id)


static func get_vendor(id: String) -> Dictionary:
	return _all().get("vendors", {}).get(id, {})


# The vendor whose person is `npc_id` ("" = nobody's).
static func of_npc(npc_id: String) -> String:
	for id: String in ids():
		if str(get_vendor(id).npc) == npc_id:
			return id
	return ""


static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	var tiers: Dictionary = GearRules.rarity_data().tiers
	for key: String in ["buy_rate", "sell_rate", "restock_hour", "reach_m", "bare_m", "cond_floor", "rarity_price", "never"]:
		if not _data.get("rules", {}).has(key):
			out.append("rules: '%s' is missing" % key)
	for id: String in _data.get("rules", {}).get("never", []):
		if not ItemDB.has_item(id):
			out.append("never: unknown item '%s'" % id)
	for id: String in _data.get("vendors", {}):
		var v: Dictionary = _data.vendors[id]
		for key: String in ["name", "npc", "sign", "goods"]:
			if not v.has(key):
				out.append("%s: '%s' is missing" % [id, key])
		if v.has("stand") and not (v.has("landmark") and v.has("at") and v.has("yaw")):
			out.append("%s: has a stand but no place" % id)
		for g: Dictionary in v.get("goods", []):
			var list: Array = g.get("pick", [g.get("item", "")])
			for item: String in list:
				if not ItemDB.has_item(item) or str(ItemDB.get_item(item).category) == "quest" or item in _data.rules.never:
					out.append("%s: can't sell '%s'" % [id, item])
			for t: String in g.get("rarity", []):
				if not tiers.has(t):
					out.append("%s: unknown rarity '%s'" % [id, t])
			if not g.has("pick") and not (g.has("min") and g.has("max")):
				out.append("%s: '%s' needs min and max" % [id, g.get("item", "?")])
	return out
