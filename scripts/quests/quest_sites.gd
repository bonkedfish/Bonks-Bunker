# QuestSites - the things and people a quest puts into the world (D-217). Main child "QuestSites", same path on every peer.
# Data: data/quests/quest_sites.json, sites { id: {
#     landmark + offset [x,y,z] (+ yaw; "drop": true = onto the ground below)  or  map [x, z] (always dropped onto the ground),
#     requires: flag list - the site only exists while it holds ("!flag" once something is picked up),
#     props / npc: as in EncounterSite,
#     uses: [{label, at, size, needs? {item: n}, gives? {item: n}, flag?, say?, sound?, fail_say?}] } }
# Every peer builds a site from the synced flags while a player it answers for is within NEAR_M (host: any player, a client:
# its own), so nothing is replicated. The host checks range, flags and items of a use and sets the flag.
# Depends on: EncounterSite, QuestRules, QuestDirector (group "quests"), HUD (group "hud"), ItemDB.
class_name QuestSites
extends Node3D

const PATH := "res://data/quests/quest_sites.json"
const NEAR_M := 90.0
const REACH_M := 6.0
const GROUND_MASK := 17
const CHECK_S := 0.5

static var _defs: Dictionary = {}

var _order: Array = []
var _built: Dictionary = {}  # site id -> EncounterSite
var _quests: Node
var _timer := 1.0


static func defs() -> Dictionary:
	if _defs.is_empty():
		_defs = DataLoader.load_json(PATH).get("sites", {})
		for id: String in _defs:
			var problem := check(_defs[id])
			if problem != "":
				push_error("QuestSites: site '%s' %s" % [id, problem])
	return _defs


# "" when a site can be built, else what is wrong with it.
static func check(d: Dictionary) -> String:
	if not (d.has("landmark") and d.has("offset")) and not d.has("map"):
		return "has no place (landmark + offset, or map)"
	for u: Dictionary in d.get("uses", []):
		for key: String in ["needs", "gives"]:
			for item: String in u.get(key, {}):
				if not ItemDB.has_item(item):
					return "%s unknown item '%s'" % [key, item]
	for p: Dictionary in d.get("props", []):
		if p.has("kit") and not PropKits.has(str(p.kit)):
			return "uses unknown kit '%s'" % str(p.kit)
	return ""


func _ready() -> void:
	add_to_group("quest_sites")
	_quests = get_tree().get_first_node_in_group("quests")
	_order = defs().keys()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _quests == null or not multiplayer.has_multiplayer_peer():
		return
	_timer = CHECK_S
	for id: String in _order:
		var want := QuestRules.requires_met(_defs[id].get("requires"), _quests.flags)
		var at: Vector3 = _quests.objective_position({"at": _defs[id]}) if want else Vector3.INF
		want = want and at != Vector3.INF and _watched(at, NEAR_M + (15.0 if _built.has(id) else 0.0))
		if want and not _built.has(id):
			_build(id, at)
		elif not want and _built.has(id):
			(_built[id] as Node).name = "Old_%s" % id
			(_built[id] as Node).queue_free()
			_built.erase(id)


func _watched(at: Vector3, within: float) -> bool:
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id <= 0 or not (multiplayer.is_server() or p.peer_id == multiplayer.get_unique_id()):
			continue
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < within:
			return true
	return false


func _build(id: String, at: Vector3) -> void:
	var d: Dictionary = _defs[id]
	var yaw := deg_to_rad(float(d.get("yaw", 0.0)))
	if d.has("map") or bool(d.get("drop", false)):
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(at + Vector3.UP * (120.0 if d.has("map") else 5.0), at + Vector3.DOWN * 120.0, GROUND_MASK))
		if hit.is_empty():
			return  # the ground isn't loaded yet
		at = hit.position
	if d.has("landmark"):
		var lm := get_node_or_null("../Landmarks/" + str(d.landmark)) as Node3D
		yaw += lm.global_rotation.y if lm else 0.0
	var site := EncounterSite.new()
	site.name = "Site_" + id
	add_child(site)
	site.global_position = at
	site.global_rotation.y = yaw
	site.build(_order.find(id), id, d, hash(id), self)
	_built[id] = site


# An E-spot of a site (index = site number * 100 + use number).
@rpc("any_peer", "call_local", "reliable")
func request_use(index: int) -> void:
	if not multiplayer.is_server():
		return
	var number := floori(index / 100.0)
	if number < 0 or number >= _order.size() or not _built.has(_order[number]):
		return
	var site: EncounterSite = _built[_order[number]]
	var uses: Array = site.def.get("uses", [])
	var player := _player()
	if player == null or index % 100 >= uses.size() or not QuestRules.requires_met(site.def.get("requires"), _quests.flags):
		return
	var u: Dictionary = uses[index % 100]
	var a: Array = u.get("at", [0, 0, 0])
	if player.global_position.distance_to(site.global_transform * Vector3(a[0], a[1], a[2])) > REACH_M:
		return
	var needs: Dictionary = u.get("needs", {})
	for item: String in needs:
		if player.inventory.count(item) < int(needs[item]):
			_say.rpc_id(player.peer_id, str(u.get("fail_say", "Something is missing.")))
			return
	for item: String in needs:
		player.inventory.host_remove(item, int(needs[item]))
	for item: String in u.get("gives", {}):
		player.inventory.host_add(item, int(u.gives[item]))
	if str(u.get("say", "")) != "":
		_say.rpc(str(u.say))
	if u.has("sound"):  # D-219
		_sound.rpc(str(u.sound), player.global_position)
	_quests.host_set_flag(str(u.get("flag", "")))


func _player() -> Node:
	var id := multiplayer.get_remote_sender_id()
	var peer := id if id != 0 else multiplayer.get_unique_id()
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id == peer and not p.health.is_dead():
			return p
	return null


@rpc("authority", "call_local", "unreliable")
func _sound(id: String, at: Vector3) -> void:
	Sfx.play_at(id, at)


@rpc("authority", "call_local", "reliable")
func _say(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_toast(text, 5.0)
