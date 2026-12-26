# DornTest - D-219: Dorn, his quest, the broadcast fight and the railgun, headless, without main.tscn: the real NetClock, CombatWorld,
# LairDirector, QuestDirector, QuestSites, QuestWaves, DialogueDirector, WorldDrops under the names they have in Main, flat stand-ins for the
# four landmarks, a stand-in player who has the real InventoryHolder and WeaponHolder.
#   1 rules and data  2 the gun: charge, early release, line of bodies, thin and thick wall, reload  3 the quest from the rumour to the gun,
#   jammed signal, one gun only, also after a load.
# Result: tests/_look/dorn_result.txt, last line "N failure(s)". Args: --real = use world/landmarks/bunge_elevator.scn.
extends Node

const OUT := "res://tests/_look/dorn_result.txt"
const GUN := "railgun_dorn"
const FIRE := 8

var _log := PackedStringArray()
var _fails := 0
var _main: Node3D
var _me: Dummy
var _quests: Node
var _talk: Node


class Dummy extends CharacterBody3D:
	var peer_id := 1
	var is_local := false
	var team := &"players"
	var hit_radius := 0.35
	var health := Health.new()
	var life := Life.new()
	var crouched := false
	var net_crouched := false
	var inventory := InventoryHolder.new()
	var weapons := WeaponHolder.new()
	var display_name := "Tester"
	class Life extends RefCounted:
		func is_downed() -> bool: return false
	func _init(mob := false) -> void:
		collision_layer = 2
		collision_mask = 1
		health.name = "Health"
		add_child(health)
		if mob:
			team = &"zombies"
			return
		inventory.name = "Inventory"
		add_child(inventory)
		weapons.name = "Weapons"
		add_child(weapons)
	func _ready() -> void:
		add_to_group("hittable")
		if team == &"players":
			add_to_group("players")
			weapons.inventory = inventory
	func hit_capsule_at(_tick: float) -> Vector4: return Vector4(global_position.x, global_position.y, global_position.z, 1.8)
	func armor_mult(_h: float, _m: bool) -> float: return 0.1
	func eye_position() -> Vector3: return global_position + Vector3.UP * 1.6
	func host_shove(_p: Vector3, _s: float) -> void: pass
	func _shove(_p: Vector3, _s: float) -> void: pass


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	_rules()
	await _world()
	await _gun()
	await _quest()
	_log.append("%d failure(s)" % _fails)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _rules() -> void:
	var w := WeaponDB.get_weapon(GUN)
	var c: Dictionary = w.charge
	var ch := 0.0
	for i in 60:
		ch = ChargeRules.step(ch, true, 1.0 / 60.0, c)
	_check(not ChargeRules.fires(ch, false, c), "let go after 1.0 s: no shot")
	for i in 30:
		ch = ChargeRules.step(ch, false, 1.0 / 60.0, c)
	_check(ch < 0.05, "the charge drains away (%.2f)" % ch)
	_check(ChargeRules.fires(1.25, false, c) and not ChargeRules.fires(1.25, true, c) and ChargeRules.fires(4.3, true, c), "full: fires on letting go, or by itself 3 s later")
	var best := 0.0
	for id: String in DataLoader.load_json(WeaponDB.PATH):
		if id != GUN:
			var o := WeaponDB.get_weapon(id)
			best = maxf(best, float(o.damage) * float(o.get("pellets", 1.0)))
	_check(float(w.damage) > best * 1.25 * 1.25 * 1.5, "best single shot: %d against %d" % [int(w.damage), int(best)])
	var rng := RandomNumberGenerator.new()
	var same := true
	for i in 200:
		var g := GearRules.roll(GUN, rng)
		same = same and g.rarity == "unique" and g.perk == "" and g.mods.is_empty() and is_equal_approx(GearRules.weapon_stats(g).damage, 650.0)
	_check(same, "always the same gun: unique, no perk, no mods, 650")
	_check(GearRules.display_name(GearRules.roll(GUN, rng)) == "Q.E.D.", "its name")
	var tables := FileAccess.get_file_as_string("res://data/loot/loot_tables.json")
	_check(not tables.contains(GUN) and not FileAccess.get_file_as_string("res://data/crafting/recipes.json").contains(GUN), "in no loot table and no recipe")
	_check(DialogueDB.is_valid() and not DialogueDB.get_dialogue_tree("dorn_talk").is_empty(), "dialogue valid")
	for s: String in QuestSites.defs():
		if s.begins_with("dorn_"):
			_check(QuestSites.check(QuestSites.defs()[s]) == "", "site %s" % s)
			for p: Dictionary in QuestSites.defs()[s].get("props", []):
				if p.has("mesh"):
					_check(ResourceLoader.exists(str(p.mesh)), "  its model is there: %s" % str(p.mesh).get_file())


func _world() -> void:
	_main = Node3D.new()
	_main.name = "Main"
	for n: Array in [["NetClock", "res://scripts/net/net_clock.gd", "net_clock"], ["Tracers", "res://scripts/fx/tracer_pool.gd", "tracers"],
			["Combat", "res://scripts/combat/combat_world.gd", "combat_world"], ["Quests", "res://scripts/quests/quest_director.gd", "quests"],
			["Dialogue", "res://scripts/dialogue/dialogue_director.gd", "dialogue"], ["Lairs", "res://scripts/ai/lair_director.gd", "lair_director"],
			["Drops", "res://scripts/inventory/world_drops.gd", "world_drops"], ["QuestSites", "res://scripts/quests/quest_sites.gd", "quest_sites"],
			["QuestWaves", "res://scripts/quests/quest_waves.gd", "quest_waves"]]:
		var node: Node = Node.new() if n[0] in ["NetClock", "Quests", "Dialogue"] else Node3D.new()
		node.name = n[0]
		node.add_to_group(n[2])
		node.set_script(load(n[1]))
		if n[0] == "NetClock":
			var sync := MultiplayerSynchronizer.new()
			sync.name = "Sync"
			var cfg := SceneReplicationConfig.new()
			cfg.add_property(NodePath(".:net_tick"))
			sync.replication_config = cfg
			node.add_child(sync)
		_main.add_child(node)
	var lms := Node3D.new()
	lms.name = "Landmarks"
	_main.add_child(lms)
	var x := 0.0
	for id: String in ["bunge_elevator", "yanney_tower", "cope_stadium", "archway"]:
		var path := "res://world/landmarks/%s.scn" % id
		var lm: Node3D = (load(path) as PackedScene).instantiate() if id == "bunge_elevator" and "--real" in OS.get_cmdline_user_args() else Node3D.new()
		lm.name = id
		lm.position = Vector3(x, 0, 0)
		lms.add_child(lm)
		x += 700.0
	_box(Vector3(1050, -0.5, 0), Vector3(2600, 1, 400))
	add_child(_main)
	_quests = _main.get_node("Quests")
	_talk = _main.get_node("Dialogue")
	_me = Dummy.new()
	_me.name = "Me"
	_main.add_child(_me)
	_me.global_position = Vector3(300, 0.05, 0)
	await _wait(0.5)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	s.shape = shape
	b.add_child(s)
	b.position = at
	_main.add_child(b)
	return b


# Holds or lets go of the trigger for `s` seconds, looking along -z.
func _trigger(down: bool, s: float) -> void:
	for i in roundi(s * 60.0):
		_me.weapons.host_step(FIRE if down else 0, 0.0, 0.0, 0.0, 1.0 / 60.0, false)


func _gun() -> void:
	_me.inventory.host_add(GUN, 1)
	_me.inventory.host_add("scrap_metal", 3)
	var uid := int(_me.inventory.gear_list()[0].uid)
	_check(_me.inventory.host_equip(uid, "gun1"), "it goes in a gun slot")
	var row: Array[Dummy] = []
	for i in 6:
		var d := Dummy.new(true)
		_main.add_child(d)
		d.health.max_health = 700.0
		d.health.current = 700.0
		d.global_position = _me.global_position + Vector3(0, 0, -6.0 - 4.0 * i)
		row.append(d)
	_box(_me.global_position + Vector3(0, 1.5, -16.0), Vector3(6, 3, 0.2))   # between the 3rd and the 4th
	_box(_me.global_position + Vector3(0, 1.5, -24.0), Vector3(6, 3, 1.2))   # between the 5th and the 6th
	await _wait(0.2)
	_trigger(false, 0.4)
	_trigger(true, 0.1)
	_check(_me.weapons.net_reloading and not _me.weapons.net_charging, "empty: it loads a piece of scrap")
	_trigger(false, 4.8)
	_check(_me.weapons.net_mag == 1 and _me.inventory.count("scrap_metal") == 2, "loaded: 1 in it, 2 pieces left")
	_trigger(true, 0.8)
	_check(_me.weapons.net_charging, "others see it charging")
	_trigger(false, 0.9)
	_check(_me.weapons.net_mag == 1 and row[0].health.current == 700.0, "let go early: nothing fired, nothing lost")
	_trigger(true, 1.4)
	_check(_me.weapons.net_mag == 1, "full and still held: it waits")
	_trigger(false, 0.1)
	_check(_me.weapons.net_mag == 0, "let go: it fires")
	var hp := row.map(func(d: Dummy) -> int: return int(d.health.current))
	_check(hp == [50, 50, 50, 180, 180, 700], "one shot, armor ignored, 80%% behind a thin wall, nothing behind a thick one: %s" % str(hp))
	_check(RailFx.of(get_tree()).beams_shown() == 1, "one beam drawn")
	_trigger(true, 0.6)
	_trigger(false, 0.1)
	_check(_me.weapons.net_reloading, "it loads itself after the shot")
	_trigger(true, 5.0)
	_check(_me.weapons.net_mag == 1, "loaded again after 4.6 s")
	_trigger(false, 1.0)
	_trigger(true, 4.4)
	_check(_me.weapons.net_mag == 0, "held 3 s too long: it goes off by itself")
	var space := _me.get_world_3d().direct_space_state
	var ground := PierceRay.cast(space, _me.global_position + Vector3(20, 1.6, 0), Vector3(0, -0.5, -1).normalized(), 200.0, WeaponDB.get_weapon(GUN).pierce)
	_check(ground.dist < 5.0, "the ground stops it")
	for d in row:
		d.queue_free()


func _flag(f: String) -> bool:
	return QuestRules.flag_met(_quests.flags, f)


# Talks to Dorn, taking the first choice whose next node is in `path`, else the last one.
func _chat(path: Array) -> void:
	var npc := _main.get_node_or_null("QuestSites/Site_dorn_roof/Npc")
	if npc == null:
		_check(false, "Dorn is there to talk to")
		return
	_talk.request_talk(npc.get_path())
	for i in 30:
		if _talk._talker == 0 or _talk._npc == null:
			return
		var node: Dictionary = _talk._tree.nodes[_talk._node_id]
		var open: Array = _talk._choices()
		var pick := open.size() - 1
		for k in open.size():
			if str(open[k].next) in path:
				pick = k
				break
		if bool(node.get("end", false)) or open.is_empty():
			break
		_talk.request_choice(pick)
		await get_tree().process_frame
	await _wait(0.1)
	if _talk._talker != 0:
		_talk.request_leave()


func _use(site: String) -> void:
	var s := _main.get_node_or_null("QuestSites/Site_" + site) as Node3D
	if s == null:
		_check(false, "site %s is built" % site)
		return
	var sites := _main.get_node("QuestSites")
	sites.request_use(sites._order.find(site) * 100)


func _go(lm: String, off: Array) -> void:
	_me.global_position = (_main.get_node("Landmarks/" + lm) as Node3D).global_transform * Vector3(off[0], off[1], off[2])
	await _wait(1.3)


func _quest() -> void:
	var q: Dictionary = QuestRules.defs().sq_dorn
	var top: Array = QuestSites.defs().dorn_roof.offset
	_quests.host_set_flag("dorn_rumor")
	_check(QuestRules.status(q, _quests.flags) == QuestRules.Status.ACTIVE, "the rumour starts the quest")
	await _go("bunge_elevator", [top[0] + 1.2, top[1], top[2] + 1.0])
	_check(await _until(func() -> bool: return _main.get_node_or_null("QuestSites/Site_dorn_roof/Npc") != null, 40.0), "Dorn stands on the roof")
	_check(_main.get_node_or_null("QuestSites/Site_dorn_gun") != null, "the gun lies on his bench")
	await _chat(["up_here", "decoded", "says", "who", "plan", "offer", "accept", "bye"])
	_check(_flag("sq_dorn_start"), "he explains, you accept")
	for i in [3, 1, 2]:
		var d: Dictionary = QuestSites.defs()["dorn_spot_%d" % i]
		await _go(str(d.landmark), d.offset)
		_use("dorn_spot_%d" % i)
		_check(_flag("sq_dorn_r%d" % i), "relay %d on (any order)" % i)
		await _wait(0.8)
		_check(_main.get_node_or_null("QuestSites/Site_dorn_relay_%d" % i) != null, "  it stays there")
	await _go("bunge_elevator", [top[0] + 1.2, top[1], top[2] + 1.0])
	await _until(func() -> bool: return _main.get_node_or_null("QuestSites/Site_dorn_roof/Npc") != null, 10.0)
	await _chat(["threat", "from_top", "go", "bye_go"])
	_check(_flag("sq_dorn_ready") and _flag("sq_dorn_on"), "back up, the broadcast starts")
	_check(not _me.inventory.gear_list().any(func(g: Dictionary) -> bool: return g.id == GUN and int(g.uid) != int(_me.inventory.gear_list()[0].uid)), "no gun yet")
	await _fight()
	await _go("bunge_elevator", [top[0] + 1.2, top[1], top[2] + 1.0])
	await _until(func() -> bool: return _main.get_node_or_null("QuestSites/Site_dorn_roof/Npc") != null, 10.0)
	_me.inventory.host_remove_gear(int(_me.inventory.gear_list()[0].uid))  # the test's own one
	await _chat(["granary", "tenth", "find", "gun", "howto", "next", "bye_friend"])
	_check(_guns() == 1, "he gives you the gun")
	_check(_flag("sq_dorn_done"), "quest complete")
	await _wait(0.8)
	_check(_main.get_node_or_null("QuestSites/Site_dorn_gun") == null, "it is gone from the bench")
	await _chat(["howto_again", "second", "lonely", "news", "bye_friend"])
	_talk._given.clear()
	var saved: Dictionary = _quests.host_save_state()
	_quests.host_load_state({})
	_quests.host_load_state(saved)
	await _chat(["gun", "answer", "granary"])
	_check(_guns() == 1, "talking again, also after a load: still one")
	var drops := _main.get_node("Drops")
	var inst: Dictionary = _me.inventory.host_remove_gear(int(_me.inventory.gear_list().filter(func(g: Dictionary) -> bool: return g.id == GUN)[0].uid))
	drops.host_add(GUN, 1, _me.global_position, inst)
	var kept: Array = drops.host_save_state()
	_check(kept.size() == 1 and kept[0].size() > 5 and kept[0][5].rarity == "unique", "dropped, it lies there and is saved with the world")


func _guns() -> int:
	return _me.inventory.gear_list().filter(func(g: Dictionary) -> bool: return g.id == GUN).size()


func _fight() -> void:
	var f: Dictionary = QuestWaves.defs().dorn_broadcast
	var waves := _main.get_node("QuestWaves")
	var lairs := _main.get_node("Lairs")
	_me.health.max_health = 1e7
	_me.health.current = 1e7
	f.lead_s = 3.0
	f.broadcast.seconds = 12.0
	f.pause_s = 1.0
	_check(await _until(func() -> bool: return waves._runs.has("dorn_broadcast"), 5.0), "the fight starts with the player still on the roof")
	var run: Dictionary = waves._runs.dorn_broadcast
	_check(await _until(func() -> bool: return int(run.wave) == 0, 8.0), "wave 1 after the lead time")
	_check((run.names as Array).size() == 8, "8 enemies for one player")
	await _wait(1.2)
	var awake := 0
	for n: String in run.names:
		awake += int(lairs.host_body(n) != null)
	_check(awake == 8, "they wake although the player is 37 m up (%d)" % awake)
	var at: Vector3 = _quests.objective_position({"at": f.at})
	var one: Node3D = lairs.host_body(run.names[0])
	if one == null:
		return
	one.set_physics_process(false)
	one.global_position = at + Vector3(2, 0, 0)
	await _wait(0.8)
	var before := float(run.through)
	await _wait(1.6)
	_check(is_equal_approx(float(run.through), before), "a dead man at the cable box stops the signal")
	_check(waves._shows != null and waves._shows.jammed, "everybody sees that it is jammed")
	for k in 3:
		await _until(func() -> bool: return int(run.wave) == k, 25.0)
		await _wait(1.2)
		if k > 0:
			_check((run.names as Array).size() >= 9, "wave %d: %d enemies" % [k + 1, (run.names as Array).size()])
		if k == 1:
			_check(float(run.through) >= 0.33, "its part was through first (%.2f)" % float(run.through))
		for n: String in run.names:
			var b: Node3D = lairs.host_body(n)
			if b:
				b.health.apply_damage(1e6, 1)
				b.health.apply_damage(1e6, 1)  # some get up again once (down_once)
	_check(await _until(func() -> bool: return _flag("sq_dorn_held"), 25.0), "three waves dead and the message through: held")


func _until(what: Callable, s: float) -> bool:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return bool(what.call())


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _check(ok: bool, what: String) -> void:
	_log.append(("ok    " if ok else "FAIL  ") + what)
	print(_log[-1])
	_fails += int(not ok)
