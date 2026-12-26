# CompanionRules - who can travel with the party and where he is right now (D-217). Pure: data and the party's flags only.
# Flags per companion <id>: "companion_<id>" he trusts you, can be asked along; "with_<id>" travels with the party (only one
# companion at a time); "away_<id>" not back home yet. They live in the quest flags, so they are saved and synced with them.
# Data: data/companions/<id>.json (see bonk.json, evan.json): home {landmark, at, yaw}, npc? (the ResidentNpc who stands in
# for him at home), finds? {every_s: [min, max], items: [[item, count, weight], ...]}.
# Depends on: DataLoader, QuestRules.
class_name CompanionRules
extends RefCounted

enum Mode { HOME, WITH, RETURNING }

const IDS := ["bonk", "evan"]
const WAIT_MAX := 45.0      # s; then he is gone even if somebody stares at him

static var _defs: Dictionary = {}


static func get_def(id: String) -> Dictionary:
	if not _defs.has(id):
		var d := DataLoader.load_json("res://data/companions/%s.json" % id)
		for key: String in ["display_name", "dialogue_tree", "home", "model", "weapon"]:
			if not d.has(key):
				push_error("CompanionRules: companion '%s' has no '%s'" % [id, key])
		_defs[id] = d
	return _defs[id]


static func mode(id: String, flags: Dictionary) -> Mode:
	if QuestRules.flag_met(flags, "with_" + id):
		return Mode.WITH
	return Mode.RETURNING if QuestRules.flag_met(flags, "away_" + id) else Mode.HOME


# The companion travelling with the party, "" when nobody does.
static func active(flags: Dictionary) -> String:
	for id: String in IDS:
		if QuestRules.flag_met(flags, "with_" + id):
			return id
	return ""


static func can_join(id: String, flags: Dictionary) -> bool:
	return id in IDS and QuestRules.flag_met(flags, "companion_" + id) and not QuestRules.flag_met(flags, "with_" + id)


# offset = companion minus player; forward = where the player looks. Roughly the screen, and not further than you'd notice.
static func sees(offset: Vector3, forward: Vector3) -> bool:
	var off := Vector2(offset.x, offset.z)
	var fwd := Vector2(forward.x, forward.z)
	return off.length() < 60.0 and off.normalized().dot(fwd.normalized()) > 0.35


# Can he be home already? After a few steps when nobody looks, or once he is far off.
static func home_now(seconds: float, nearest: float, seen: bool) -> bool:
	return seconds > WAIT_MAX or nearest > 60.0 or (seconds > 4.0 and nearest > 6.0 and not seen)


static func next_find(def: Dictionary) -> float:
	var span: Array = (def.get("finds", {}) as Dictionary).get("every_s", [600.0, 600.0])
	return randf_range(float(span[0]), float(span[1]))


# roll 0..1 -> [item, count], [] without a list.
static func pick_find(def: Dictionary, roll: float) -> Array:
	var items: Array = (def.get("finds", {}) as Dictionary).get("items", [])
	var total := 0.0
	for it: Array in items:
		total += float(it[2])
	var left := roll * total
	for it: Array in items:
		left -= float(it[2])
		if left <= 0.0:
			return [str(it[0]), int(it[1])]
	return []
