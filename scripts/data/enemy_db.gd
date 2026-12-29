# EnemyDB — enemy definitions from data/enemies/enemies.json, looked up by string ID and validated.
# Optional per enemy (D-055): scale, tint [r,g,b,a], boss, armed, ranged {damage, range, noise_radius, spread_degrees},
# enrage {below, speed_mult, cooldown_mult}, drops {item: n}, bark_prefix + subtitle_range; faction ("zombies" or
# "raiders", D-060), weapon_slot (prop shown without gun animations), kill_count_as (quest kill counter name);
# D-100 open-world types: armor {body_mult, head_mult, melee_mult, head_from}, burst {radius_m, damage, edge_frac},
# hearing_mult (noise radius multiplier), rush_noise (runs to noises), drop_table (LootDB table rolled on death).
# Pure: no scene or rendering dependencies. Depends on: DataLoader.
class_name EnemyDB
extends RefCounted

const PATH := "res://data/enemies/enemies.json"
const SCHEMA := {
	"name": TYPE_STRING, "max_health": TYPE_FLOAT, "walk_speed": TYPE_FLOAT, "chase_speed": TYPE_FLOAT,
	"turn_speed": TYPE_FLOAT, "sight_range": TYPE_FLOAT, "sight_fov_degrees": TYPE_FLOAT,
	"close_sense_range": TYPE_FLOAT, "lose_interest_seconds": TYPE_FLOAT, "attack_range": TYPE_FLOAT,
	"attack_reach": TYPE_FLOAT, "attack_windup": TYPE_FLOAT, "attack_cooldown": TYPE_FLOAT,
	"attack_damage": TYPE_FLOAT, "wander_radius": TYPE_FLOAT, "wander_pause": TYPE_FLOAT,
	"models": TYPE_ARRAY,  # CharacterAnimator model IDs (data/art/character_models.json), picked per pool slot
}
const OPTIONAL := ["scale", "duel", "tint", "boss", "armed", "ranged", "enrage", "drops", "bark_prefix", "subtitle_range",
	"faction", "weapon_slot", "kill_count_as", "armor", "burst", "hearing_mult", "rush_noise", "drop_table",
	"hit_width", "glow", "radiates", "manners", "lair_drop_table"]  # D-227 manners: ClubManners, lair_drop_table: LairDirector; D-140 hit_width: hit capsule radius multiplier (bulky types); D-224 C glow: how strongly the skin glows (ZombieLook.glow), radiates: dose added near it in the crater

static var _enemies: Dictionary = {}
static var _loaded := false


static func get_enemy(id: String) -> Dictionary:
	_load()
	if not _enemies.has(id):
		push_error("EnemyDB: unknown enemy id '%s'" % id)
		return {}
	return _enemies[id]


static func all_ids() -> Array:
	_load()
	return _enemies.keys()


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var raw := DataLoader.load_json(PATH)
	for key: String in raw:
		var entry: Variant = raw[key]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var core: Dictionary = entry.duplicate()
		for k: String in OPTIONAL:
			core.erase(k)
		if DataLoader.validate(core, SCHEMA, "%s:%s" % [PATH, key]):
			_enemies[key] = entry
