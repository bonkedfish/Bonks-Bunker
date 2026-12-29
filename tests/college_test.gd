# CollegeTest - D-227: Central Community College's own things. The rules and the node of the fight with Old Flux (steps, the stalled set, who is blinded and who is not, the class, an empty
# shop starts over, over for good), the hazards (only inside, only until their flag), the gate and the free workbench (flags, also for somebody who joins late), the safe zone of the cleared
# wing, the quest (every flag has a source, every person of quest_sites exists and can be talked through to an end), both vendors. "N failure(s)", tests/_look/college_test.txt.
# Notes: regional_test -- --notes. Depends on: MaskFight, MaskFightRules, WingHazards, FlagGate, FlagScene, SafeZones, DialogueDB, VendorDB, QuestSites.
extends Node3D

const S := MaskFightRules.Step
var fails := 0
var lines := PackedStringArray()


class Effects extends RefCounted:
	var got := {}
	func host_add(id: String, _n := 1.0) -> void: got[id] = int(got.get(id, 0)) + 1


class Inv extends RefCounted:
	var head := ""
	func equipped(slot: String) -> Dictionary: return {"id": head} if slot == "head" and head != "" else {}


class Who extends Node3D:
	var peer_id := 1
	var yaw := 0.0
	var health := Health.new()
	var effects := Effects.new()
	var inventory := Inv.new()


class Quests extends Node:
	signal flags_changed
	var flags := {}
	func host_set_flag(f: String) -> void:
		flags[f] = 1
		flags_changed.emit()


class Boss extends CharacterBody3D:
	var net_enemy := "old_flux"
	var net_active := true
	var net_attacking := false
	var boss_line := ""
	var driver: Node = null
	var barks := []
	var health := Health.new()
	func _bark(w: String) -> void: barks.append(w)


class Lairs extends Node3D:
	var released := ""
	var noise := 0
	func host_body(_m: String) -> Node3D: return null
	func host_release(p: String) -> void: released = p
	func host_noise(_p: Vector3, _r: float) -> void: noise += 1


func _ready() -> void:
	_rules()
	await _fight()
	await _hazards()
	await _flags()
	_zone()
	_quest()
	_people()
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/college_test.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	get_tree().quit(1 if fails else 0)


func _ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
		lines.append("FAIL " + what)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _rules() -> void:
	var t := DataLoader.load_json(MaskFight.TUNING)
	_ok(MaskFightRules.damage_share(S.LOOK, 1, t) > MaskFightRules.damage_share(S.HUNT, 1, t) * 5.0, "the hood matters")
	_ok(MaskFightRules.damage_share(S.LOOK, 6, t) < MaskFightRules.damage_share(S.LOOK, 1, t), "tougher against six")
	_ok(MaskFightRules.next(S.HUNT, 1.0, 5.0, false, t) == S.HUNT and MaskFightRules.next(S.HUNT, 9.0, 12.0, false, t) == S.WINDUP, "he hunts, then he strikes")
	_ok(MaskFightRules.next(S.HUNT, 60.0, 5.0, true, t) == S.HUNT, "no current, no arc")
	_ok(MaskFightRules.next(S.WINDUP, 5.0, 5.0, false, t) == S.BURN and MaskFightRules.next(S.BURN, 5.0, 5.0, false, t) == S.LOOK and MaskFightRules.next(S.LOOK, 9.0, 5.0, false, t) == S.HUNT, "arc, look, hunt")
	_ok(MaskFightRules.stares(Vector3(0, 1.6, 6), Vector3.FORWARD, Vector3(0, 0.4, 0), t) and not MaskFightRules.stares(Vector3(0, 1.6, 6), Vector3.BACK, Vector3(0, 0.4, 0), t), "only who looks is blinded")
	# alone with 55 damage a second: how long, with a fair share of open hoods?
	var hp := float(EnemyDB.get_enemy("old_flux").max_health)
	var cycle := float(t.hunt_s) * 0.7 + float(t.windup_s) + float(t.burn_s) + float(t.look_s)
	var per := 55.0 * (float(t.up_share) * float(t.look_s) + float(t.down_share) * (cycle - float(t.look_s)))
	lines.append("alone, 55 damage a second: about %.0f s, %d open hoods" % [hp / per * cycle, ceili(hp / per)])
	_ok(hp / per * cycle > 35.0 and hp / per * cycle < 150.0, "a fair fight")


func _fight() -> void:
	var quests := Quests.new(); quests.add_to_group("quests"); add_child(quests)
	var lairs := Lairs.new(); lairs.add_to_group("lair_director"); add_child(lairs)
	var boss := Boss.new()
	boss.health.max_health = 1700.0; boss.health.current = 1700.0
	boss.add_child(boss.health)
	lairs.add_child(boss)
	boss.position = Vector3(16, 0.12, -13)
	var who := Who.new(); who.add_to_group("players"); add_child(who)
	who.health.max_health = 100000.0; who.health.current = 100000.0
	who.position = Vector3(60, 0, 0)
	var f := MaskFight.new()
	add_child(f)
	await _wait(40)
	_ok(f.boss == boss and boss.driver == f and boss.health.damage_mult < 0.4, "his body found, hood down")
	who.position = Vector3(16, 0.12, -10.5)   # south of him, looking north into the arc
	await _wait(60 * 13)
	_ok("strike" in boss.barks and who.health.current < 100000.0 and int(who.effects.got.get("arc_eye", 0)) > 0, "he strikes: burnt and blinded (%s, %s)" % [boss.barks, who.effects.got])
	who.inventory.head = "helmet_flux"
	who.effects.got.clear()
	await _wait(60 * 14)
	_ok(who.effects.got.is_empty(), "his own hood shields the eyes")
	who.position = Vector3(8, 0.12, -13)
	f.request_use(0)
	_ok(not f.stalled(), "too far from the set")
	who.position = Vector3(27.0, 0.12, -13.4)
	f.request_use(0)
	_ok(f.stalled() and f.step == S.LOOK and lairs.noise == 1 and "stalled" in boss.barks and not f._engine.is_in_group("sport_spots"), "stalled: hood up at once")
	_ok(MaskFightRules.damage_share(f.step, 1, f.t) > 1.0, "now he can be hurt")
	await _wait(60 * 8)
	_ok(f.step == S.HUNT, "without current he only hunts (%d)" % f.step)
	await _wait(60 * 14)
	_ok(not f.stalled() and f._engine.is_in_group("sport_spots"), "the set runs again")
	boss.health.current = 900.0
	await _wait(5)
	var called := f.get_children().filter(func(n: Node) -> bool: return n is Marker3D).size()
	_ok(called == 2 and "class" in boss.barks, "his class comes (%d)" % called)
	who.position = Vector3(80, 0, 0)
	f._empty = float(f.t.reset_s) - 0.1
	await _wait(40)
	_ok(boss.health.current == 1700.0 and lairs.released == "fluxwave_" and f._called == 0, "an empty shop starts over")
	quests.flags["boss_old_flux_dead"] = 1
	await _wait(40)
	_ok(f.over and not f._engine.is_in_group("sport_spots"), "dead: also after loading")
	for n: Node in [f, lairs, quests, who]:
		n.queue_free()
	await _wait(2)


func _hazards() -> void:
	var quests := Quests.new(); quests.add_to_group("quests"); add_child(quests)
	var h := WingHazards.new(); add_child(h)
	_ok(h.list.size() == 5, "five hazards")
	for d: Dictionary in h.list:
		_ok(WingHazards.check(d) == "", "hazard %s %s" % [d.get("id"), WingHazards.check(d)])
		if d.has("effect"):
			_ok(EffectRules.has_effect(str(d.effect)), "effect %s" % d.effect)
	var who := Who.new(); who.add_to_group("players"); add_child(who)
	for d: Dictionary in h.list:
		who.position = Vector3((float(d.rect[0]) + float(d.rect[2])) * 0.5, 0.2, (float(d.rect[1]) + float(d.rect[3])) * 0.5)
		who.health.current = 100.0
		await _wait(65)
		_ok(who.health.current < 100.0, "%s hurts (%.0f)" % [d.id, who.health.current])
	quests.flags = {"sq_college_power": 1, "sq_college_gas": 1, "sq_college_passed": 1}
	await _wait(35)
	for d: Dictionary in h.list:
		who.position = Vector3((float(d.rect[0]) + float(d.rect[2])) * 0.5, 0.2, (float(d.rect[1]) + float(d.rect[3])) * 0.5)
		who.health.current = 100.0
		await _wait(65)
		_ok(who.health.current == 100.0, "%s is off" % d.id)
	for n: Node in [h, quests, who]:
		n.queue_free()
	await _wait(2)


func _flags() -> void:
	FlagGate.solid_always = true
	var quests := Quests.new(); quests.add_to_group("quests"); add_child(quests)
	var g := FlagGate.new(); add_child(g)
	var b := FlagScene.new(); b.requires = ["sq_college_passed"]; add_child(b)
	await _wait(3)
	_ok(not g.open and g._shape != null and b.get_node_or_null("Thing") == null, "shut, no bench")
	quests.host_set_flag("sq_college_passed")
	await _wait(3)
	_ok(g.open and b.get_node_or_null("Thing") != null and b.get_node("Thing").is_in_group("workbenches"), "open, a workbench")
	var late := FlagGate.new(); add_child(late)
	await _wait(3)
	_ok(late.open and absf(late.position.x) > 3.0, "somebody who joins late finds it open")
	for n: Node in [g, b, late, quests]:
		n.queue_free()
	FlagGate.solid_always = false
	await _wait(2)


func _zone() -> void:
	var quests := Quests.new(); quests.add_to_group("quests"); add_child(quests)
	var z := SafeZones.new(); add_child(z)
	var found := 0
	for q: Dictionary in z._zones:
		if str(q.landmark) in ["college", "college_shops"]:
			found += 1
			q.ready = true
			q.xf_inv = Transform3D.IDENTITY if str(q.landmark) == "college_shops" else Transform3D(Basis(), Vector3(5000, 0, 0))
	_ok(found == 2, "two zones")
	z._next_lookup = 1 << 40
	_ok(not z.contains(Vector3(10, 0, -10)), "the lost wing is not safe")
	quests.flags["sq_college_passed"] = 1
	_ok(z.contains(Vector3(10, 0, -10)), "cleared: it is")
	quests.queue_free()
	z.queue_free()


func _quest() -> void:
	var q: Dictionary = DataLoader.load_json("res://data/quests/quests.json").quests.sq_college
	var from := {"boss_old_flux_dead": true}
	for id: String in PlaceNote.notes():
		from[str(PlaceNote.notes()[id].get("flag", ""))] = true
	for id: String in QuestSites.defs():
		_ok(QuestSites.check(QuestSites.defs()[id]) == "", "site %s" % id)
		for u: Dictionary in QuestSites.defs()[id].get("uses", []):
			from[str(u.get("flag", ""))] = true
	for id: String in QuestSites.defs():
		if id.begins_with("cc_") and QuestSites.defs()[id].has("npc"):
			var tree := DialogueDB.get_dialogue_tree(id + "_talk")
			for n: String in tree.get("nodes", {}):
				from[str(tree.nodes[n].get("flag", ""))] = true
				for f: String in tree.nodes[n].get("flags", []):
					from[f] = true
	_ok(from.has(q.start), "something starts the quest")
	for o: Dictionary in q.objectives:
		_ok(from.has(o.flag), "objective %s has a source" % o.flag)
	for item: String in q.reward:
		_ok(ItemDB.has_item(item), "reward %s" % item)
	_ok(EnemyDB.get_enemy("old_flux").get("boss", false), "Old Flux is a boss")
	for item: String in EnemyDB.get_enemy("old_flux").drops:
		_ok(ItemDB.has_item(item), "drop %s" % item)
	for e: String in ["dead_apprentice", "dead_practical"]:
		_ok(not EnemyDB.get_enemy(e).is_empty(), "enemy %s" % e)


func _people() -> void:
	_ok(DialogueDB.is_valid(), "all dialogue is sound")
	_ok(VendorDB.problems().is_empty(), "vendors: %s" % ", ".join(VendorDB.problems()))
	var models: Dictionary = DataLoader.load_json("res://data/art/character_models.json").models
	var n := 0
	for id: String in QuestSites.defs():
		var d: Dictionary = QuestSites.defs()[id]
		if not id.begins_with("cc_") or not d.has("npc"):
			continue
		n += 1
		var def := DataLoader.load_json("res://data/npcs/%s.json" % d.npc.id)
		_ok(models.has(str(def.get("model"))) and ResourceLoader.exists(str(models.get(str(def.get("model")), {}).get("path", ""))), "%s has a body" % id)
		_ok(not DialogueDB.barks(str(def.bark_prefix) + "idle").is_empty() and not DialogueDB.barks(str(def.bark_prefix) + "greet").is_empty() and not DialogueDB.barks(str(def.bark_prefix) + "busy").is_empty(), "%s says something" % id)
		var tree := DialogueDB.get_dialogue_tree(str(def.dialogue_tree))
		_ok(not tree.is_empty(), "%s talks" % id)
		for start: String in [str(tree.start)] + tree.get("starts", []).map(func(s: Dictionary) -> String: return str(s.node)):   # from every opening there is a way to an end
			var seen := {start: true}
			var todo := [start]
			var ends := false
			while not todo.is_empty():
				var node: Dictionary = tree.nodes[todo.pop_back()]
				ends = ends or bool(node.get("end", false))
				if node.has("shop"):
					_ok(VendorDB.has(str(node.shop)), "shop %s" % node.shop)
				for c: Dictionary in node.get("choices", []):
					if not seen.has(c.next):
						seen[c.next] = true
						todo.append(c.next)
			_ok(ends, "%s: %s ends" % [id, start])
	_ok(n >= 12, "%d people" % n)
	lines.append("%d people, %d notes in the college" % [n, PlaceNote.notes().keys().filter(func(k: String) -> bool: return k.begins_with("cc_")).size()])
