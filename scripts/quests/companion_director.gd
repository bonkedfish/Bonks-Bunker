# CompanionDirector - asks companions along and sends them home (D-217). Main child "Companions", group "companion_director".
# Host: spawns one body per companion at session start; a dialogue node's "companion": {"join" | "leave": id} ends up in
# host_join / host_leave. Joining sends the one who was with you home: one companion for the whole party.
# Everything a client needs is in the synced quest flags (CompanionRules).
# Saves: flags with the quests; the position and health of the bodies as world.companions (Bonk's stays in world.bonk).
# Depends on: CompanionRules, QuestDirector (group "quests"), Main's "NPCs" and "Landmarks" nodes, scenes in SCENES.
class_name CompanionDirector
extends Node

const SCENES := {"bonk": preload("res://scenes/bonk.tscn"), "evan": preload("res://scenes/evan_companion.tscn")}
const NAMES := {"bonk": "Bonk", "evan": "EvanCompanion"}

var _quests: Node


func _ready() -> void:
	add_to_group("companion_director")
	_quests = get_tree().get_first_node_in_group("quests")


func host_spawn(parent: Node) -> void:
	for id: String in CompanionRules.IDS:
		if not parent.has_node(NAMES[id]):
			var c: Node = SCENES[id].instantiate()
			c.name = NAMES[id]
			parent.add_child(c, true)


func body(id: String) -> Node3D:
	for c: Node3D in get_tree().get_nodes_in_group("companions"):
		if c.companion_id == id:
			return c
	return null


# World position of his place, INF while the building isn't there.
func home_of(id: String) -> Vector3:
	return _quests.objective_position({"at": CompanionRules.get_def(id).home}) if _quests else Vector3.INF


func host_join(id: String) -> void:
	if not multiplayer.is_server() or not CompanionRules.can_join(id, _quests.flags):
		return
	var other := CompanionRules.active(_quests.flags)
	if other != "":
		host_leave(other)
	_quests.host_set_flags({"with_" + id: 1, "away_" + id: 1})
	_quests.host_announce("%s is with you now" % _short(id))


func host_leave(id: String) -> void:
	if not multiplayer.is_server() or not QuestRules.flag_met(_quests.flags, "with_" + id):
		return
	_quests.host_set_flags({"with_" + id: 0, "away_" + id: 1})
	_quests.host_announce("%s is heading home: %s" % [_short(id), str(CompanionRules.get_def(id).home.get("name", "home"))])


func host_arrived(id: String) -> void:
	_quests.host_set_flags({"away_" + id: 0})


# Host, after the quest flags of a world are loaded.
func host_load(world: Dictionary) -> void:
	var fix := {}
	var bonk_save: Dictionary = world.get("bonk", {})
	if not bonk_save.is_empty() and not world.has("companions"):  # saved before D-217: Bonk was with you from the start
		fix["companion_bonk"] = 1
		fix["with_bonk"] = 1
	for id: String in CompanionRules.IDS:
		var is_with: bool = fix.has("with_" + id) or QuestRules.flag_met(_quests.flags, "with_" + id)
		fix["away_" + id] = 1 if is_with else 0
	_quests.host_set_flags(fix)
	var saved: Variant = world.get("companions", {})
	for id: String in CompanionRules.IDS:
		var e: Variant = bonk_save if id == "bonk" else (saved.get(id, {}) if typeof(saved) == TYPE_DICTIONARY else {})
		var c := body(id)
		if c and typeof(e) == TYPE_DICTIONARY and e.has("position") and CompanionRules.mode(id, _quests.flags) == CompanionRules.Mode.WITH:
			c.host_place(SaveFormat.array_to_vec(e.position))
			c.health.current = clampf(float(e.get("health", 100.0)), 1.0, c.health.max_health)


func host_save() -> Dictionary:
	var out := {}
	for id: String in CompanionRules.IDS:
		var c := body(id)
		if c:
			out[id] = entry(c)
	return out


static func entry(c: Node) -> Dictionary:
	return {"position": SaveFormat.vec_to_array(c.global_position),
		"health": maxf(c.health.current, float(c.def.get("revive_health", 60.0)))}


func _short(id: String) -> String:
	var d := CompanionRules.get_def(id)
	return str(d.get("short_name", d.display_name))
