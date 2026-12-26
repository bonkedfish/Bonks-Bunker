# CompanionTest - D-217 in a hosted world: earn Bonk and Evan through their three quests each (talking, quest sites, fights, all through
# the real host calls), ask them along, swap them, send them home, and the save rules (new world, old save, round trip).
# With a picture (not headless) it also takes companion_<name>.png. Results: tests/_look/companion_test.txt.
# Depends on: scenes/main.tscn, CompanionDirector, QuestSites, QuestWaves, DialogueDirector, QuestDirector, LairDirector.
extends Node

const OUT_DIR := "res://tests/_look"

var _log := PackedStringArray()
var _fails := 0
var _me: Node3D
var _main: Node
var _quests: Node
var _comp: CompanionDirector
var _dlg: Node
var _sites: QuestSites


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_check(DialogueDB.is_valid(), "all dialogue loads")
	_check(QuestSites.defs().size() > 0 and QuestWaves.defs().size() >= 4, "quest sites and fights load")
	_pure()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.0)
	_main.world_picker.choose_new("zz companions")
	_main.menu.play_offline.emit()
	await _wait(5.0)
	_me = get_tree().get_first_node_in_group("local_player")
	var prompt := get_tree().get_first_node_in_group("name_prompt")
	if prompt and prompt.visible:
		prompt.submit("Tester")
	_me.health.damage_mult = 0.0
	_quests = get_tree().get_first_node_in_group("quests")
	_comp = get_tree().get_first_node_in_group("companion_director")
	_dlg = get_tree().get_first_node_in_group("dialogue")
	_sites = get_tree().get_first_node_in_group("quest_sites")
	await _bonk()
	await _evan()
	await _swap()
	await _colin()
	_saves()
	_log.append("%d failure(s)" % _fails)
	var f := FileAccess.open(OUT_DIR + "/companion_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	print("\n".join(_log))
	SaveStore.delete(_main.saves.world_slug)
	get_tree().quit()


func _pure() -> void:
	_check(CompanionRules.mode("bonk", {}) == CompanionRules.Mode.HOME, "nobody travels with you at first")
	_check(CompanionRules.mode("evan", {"with_evan": 1, "away_evan": 1}) == CompanionRules.Mode.WITH, "with")
	_check(CompanionRules.mode("evan", {"with_evan": 0, "away_evan": 1}) == CompanionRules.Mode.RETURNING, "returning")
	_check(not CompanionRules.can_join("evan", {}) and CompanionRules.can_join("evan", {"companion_evan": 1}), "only somebody who trusts you joins")
	_check(CompanionRules.sees(Vector3(0, 0, -10), Vector3(0, 0, -1)) and not CompanionRules.sees(Vector3(0, 0, 10), Vector3(0, 0, -1)), "seen in front, not behind")
	var got := {}
	for i in 60:
		got[CompanionRules.pick_find(CompanionRules.get_def("evan"), i / 60.0)[0]] = true
	_check(got.size() == 6, "Evan finds every item of his list")
	var b := CompanionBrain.new(CompanionRules.get_def("evan"))
	for i in 20:
		b.tick(0.05, true, 20.0, 3.0)
	_check(b.wants_charge and not b.wants_fire, "Evan runs at a zombie 20 m away")
	b.tick(0.05, true, 8.0, 3.0)
	_check(b.wants_fire, "and shoots it at 8 m")


func _bonk() -> void:
	var bonk := _comp.body("bonk")
	await _wait(1.0)
	var home := _comp.home_of("bonk")
	_check(home != Vector3.INF and bonk.global_position.distance_to(home) < 0.3, "Bonk stands in his house (%s)" % bonk.global_position)
	_check(not bonk.is_in_group("players") and bonk.is_in_group("talkable") and bonk.visible, "at home: no target, can be talked to")
	_go(home + Vector3(1.2, 0.2, 0))
	await _wait(1.5)
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.6
	q.shape = cap
	q.transform.origin = home + Vector3.UP * 1.0
	q.collision_mask = 1
	_check(get_viewport().world_3d.direct_space_state.intersect_shape(q).is_empty(), "his spot is free of furniture")
	await _shot("home", bonk)
	await _say(bonk, ["Come with me, Bonk.", "What's on the list?", "I'll fix your generator.", "On it."])
	_check(CompanionRules.active(_quests.flags) == "", "he doesn't come before his quests")
	await _use("bonk_belt")
	await _use("bonk_gerald")
	_go(home + Vector3(1.2, 0.2, 0))
	await _say(bonk, ["Gerald is running", "There's a list?", "What else is on", "I'll check the mail", "Got it"])
	for i in [1, 2, 3]:
		await _use("bonk_mail_%d" % i)
	_go(home + Vector3(1.2, 0.2, 0))
	await _say(bonk, ["[Mail]", "You waved", "Good place", "Anything left", "Then we clear"])
	await _fight("bonk_lawn", "cq_bonk3_held")
	_go(home + Vector3(1.2, 0.2, 0))
	await _say(bonk, ["The lawn is yours", "Come with me"])
	_check(CompanionRules.active(_quests.flags) == "bonk", "after three quests Bonk comes along")
	_check(QuestRules.flag_met(_quests.flags, "cq_bonk3_done"), "his third quest is complete")
	await _wait(0.5)
	_check(bonk.is_in_group("players") and bonk.mode == CompanionRules.Mode.WITH, "he counts as one of the group")


func _evan() -> void:
	var at: Vector3 = _comp.home_of("evan")
	if at == Vector3.INF:
		_check(false, "the Archway is loaded")
		return
	_go(at + Vector3(0, 0.3, -1.6))
	await _wait(2.0)
	var bonk := _comp.body("bonk")
	_check(bonk.global_position.distance_to(_me.global_position) < 12.0, "Bonk came along to the Archway (%.1f m)" % bonk.global_position.distance_to(_me.global_position))
	var evan := _resident()
	_check(evan != null and evan.visible and not _comp.body("evan").visible, "Evan lives in the Archway, his travelling body is hidden")
	for f: String in ["mq_bonk_static", "mq_reach_archway", "mq_met_evan", "mq_evan_ack"]:
		_quests.host_set_flag(f)
	await _say(evan, ["You should come with us", "Fair enough", "Anything I can do", "What do you need", "I'll find them"])
	for s: String in ["evan_dish", "evan_coil", "evan_rod"]:
		await _use(s)
	_go(at + Vector3(0, 0.3, -1.6))
	await _wait(0.5)
	await _say(evan, ["[Dish", "Will it work", "Okay, Evan", "What's next", "I'll get your paper", "Understood"])
	await _fight("evan_drop", "cq_evan2_clear")
	await _use("evan_clip")
	_go(at + Vector3(0, 0.3, -1.6))
	await _wait(0.5)
	await _say(evan, ["[Clipboard]", "You're not a part", "Your secret", "So when do we", "I'll hold it", "Listen closely"])
	await _use("evan_antenna_spot")
	await _fight("evan_312", "cq_evan3_held")
	_go(at + Vector3(0, 0.3, -1.6))
	await _wait(0.5)
	await _say(evan, ["It's dead quiet", "They're right", "Come with me"])
	_check(QuestRules.flag_met(_quests.flags, "cq_evan3_done"), "his third quest is complete")


func _swap() -> void:
	await _wait(0.6)
	var body := _comp.body("evan")
	_check(CompanionRules.active(_quests.flags) == "evan", "Evan is the companion now")
	_check(body.visible and body.is_in_group("players") and body.is_in_group("talkable"), "his travelling body is there")
	var res := _resident()
	_check(res == null, "nobody stands at his old place")
	_check(_comp.body("bonk").mode == CompanionRules.Mode.RETURNING, "Bonk is on his way home")
	await _shot("evan", body)
	_go(_me.global_position + Vector3(0, 0, -14))
	await _wait(3.0)
	_check(body.global_position.distance_to(_me.global_position) < 12.0, "Evan follows (%.1f m)" % body.global_position.distance_to(_me.global_position))
	await _wait(CompanionRules.WAIT_MAX + 2.0)
	var bonk := _comp.body("bonk")
	_check(bonk.mode == CompanionRules.Mode.HOME and bonk.global_position.distance_to(_comp.home_of("bonk")) < 0.5, "Bonk is back in his house")
	body.host_place(_me.global_position + Vector3(1.4, 0, 0))
	await _wait(0.2)
	await _say(body, ["Head back to the Archway"])
	_check(CompanionRules.active(_quests.flags) == "", "sent home: nobody is with you")
	_go(_me.global_position + Vector3(200, 5, 0))
	await _wait(2.0)
	_check(_resident() != null and not body.visible, "Evan is back in the Archway")


# Colin's quest in the casino: three clues, a wrong name, the right one, 500 chips.
func _colin() -> void:
	var hall: Vector3 = _quests.objective_position({"at": {"landmark": "casino", "offset": [-7.0, 0.4, 5.0]}})
	if hall == Vector3.INF:
		_check(false, "the casino is loaded")
		return
	_go(hall)
	await _wait(6.0)
	var who := {}
	for id: String in ["colin", "colin_slim", "colin_odette", "colin_doc"]:
		var n: Node3D = _sites.get_node_or_null("Site_%s/Npc" % id)
		_check(n != null, "%s is in the casino" % id)
		if n == null:
			return
		who[id] = n
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.5
		q.shape = cap
		q.transform.origin = n.global_position + Vector3.UP * 1.05
		q.collision_mask = 1
		q.exclude = [n.get_rid()]
		_check(get_viewport().world_3d.direct_space_state.intersect_shape(q).is_empty(), "%s stands free" % id)
		await _shot(id, n)
	await _say(who.colin, ["You don't look like", "I'll find your cheater", "Deal", "I'll be back"])
	for c: String in ["colin_clue_cards", "colin_clue_candy", "colin_clue_tab"]:
		await _use(c)
	var chips := int(_me.inventory.count("casino_chip"))
	await _say(who.colin_slim, ["marked cards", "My mistake"])
	_check(not QuestRules.flag_met(_quests.flags, "cq_colin_caught"), "Slim is the wrong one")
	await _say(who.colin_doc, ["marked cards", "Nine soda"])
	await _wait(0.3)
	_check(QuestRules.flag_met(_quests.flags, "cq_colin_caught") and not who.colin_doc.visible, "Doc Renner is caught and gone")
	await _say(who.colin, ["You owe me", "Pleasure"])
	_check(int(_me.inventory.count("casino_chip")) == chips + 500, "Colin pays 500 chips (%d)" % (_me.inventory.count("casino_chip") - chips))


func _saves() -> void:
	var had: Dictionary = _quests.flags.duplicate()
	_quests.host_load_state({"mq_bonk_static": 1})
	_comp.host_load({"bonk": {"position": [1.0, 2.0, 3.0], "health": 90.0}})
	_check(CompanionRules.active(_quests.flags) == "bonk", "a save from before: Bonk is still with you")
	_check(_comp.body("bonk").global_position.distance_to(Vector3(1, 2, 3)) < 0.5, "and stands where he stood")
	_quests.host_load_state({"companion_evan": 1, "with_evan": 1, "away_evan": 1, "away_bonk": 1})
	_comp.host_load({"bonk": {"position": [1.0, 2.0, 3.0], "health": 90.0}, "companions": {"evan": {"position": [4.0, 5.0, 6.0], "health": 80.0}}})
	_check(CompanionRules.active(_quests.flags) == "evan" and _comp.body("bonk").mode == CompanionRules.Mode.HOME, "a new save keeps who is with you; others are home")
	_check(_comp.body("evan").global_position.distance_to(Vector3(4, 5, 6)) < 0.5, "Evan stands where he stood")
	_check((_comp.host_save() as Dictionary).has("evan"), "both bodies are saved")
	_quests.host_load_state(had)


# --- helpers ------------------------------------------------------------------------------------

func _resident() -> Node:
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "evan" and n.is_in_group("talkable"):
			return n
	return null


# Goes through a conversation by the starts of the replies.
func _say(npc: Node3D, replies: Array) -> void:
	_go(npc.global_position + Vector3(0.0, 0.2, 1.5))
	await get_tree().physics_frame
	_dlg.request_talk(npc.get_path())
	for r: String in replies:
		var i := -1
		var had: Array = _dlg._choices() if _dlg._talker != 0 else []
		for k in had.size():
			if str(had[k].text).contains(r):
				i = k
		if i < 0:
			_check(false, "reply '%s' is offered (there: %s)" % [r, str(had.map(func(c: Dictionary) -> String: return str(c.text)))])
			break
		_dlg.request_choice(i)
	if _dlg._talker != 0:
		_dlg.request_leave()
	await get_tree().physics_frame


# Goes to a quest site and presses E on its spot.
func _use(id: String) -> void:
	var d: Dictionary = QuestSites.defs()[id]
	var at: Vector3 = _quests.objective_position({"at": d})
	_go(at + Vector3(0, 0.3 if d.has("landmark") else 40.0, 1.2))
	var site: Node3D = null
	for i in 40:
		await _wait(0.25)
		site = _sites.get_node_or_null("Site_" + id)
		if site:
			break
	if site == null:
		_check(false, "site %s is there" % id)
		return
	_go(site.global_position + Vector3(0, 0.3, 1.3))
	await _wait(0.4)
	await _shot(id, site)
	var flag := str(d.uses[0].flag)
	_sites.request_use(int(site.slot) * 100)
	_check(QuestRules.flag_met(_quests.flags, flag), "E at %s sets %s" % [id, flag])


# Kills whatever a fight sends until its flag is set.
func _fight(id: String, flag: String) -> void:
	var f: Dictionary = QuestWaves.defs()[id]
	_go(_quests.objective_position({"at": f.at}) + Vector3(0, 40.0 if f.at.has("map") else 0.6, 0))
	var kills := {}
	var want := 0
	for w: Dictionary in f.waves:
		for e: String in w:
			want += int(w[e])
	var lairs := get_tree().get_first_node_in_group("lair_director")
	for i in 240:
		await _wait(0.25)
		for z: Node in lairs.get_children():
			if "net_active" in z and z.net_active and not z.health.is_dead() and str(z.get_meta("spawn_key", "")).begins_with("qwave_"):
				if kills.is_empty():
					await _shot(id, z)
				z.health.apply_damage(99999.0, 1)
				kills[str(z.get_meta("spawn_key"))] = true
		if QuestRules.flag_met(_quests.flags, flag):
			break
	_check(QuestRules.flag_met(_quests.flags, flag) and kills.size() == want, "fight %s is won: %d of %d killed" % [id, kills.size(), want])


func _go(at: Vector3) -> void:
	_me.global_position = at
	_me.net_position = at
	_me.velocity = Vector3.ZERO


func _shot(shot: String, target: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cam := Camera3D.new()
	add_child(cam)
	var from := target.global_position + Vector3(1.6, 1.7, 2.6)
	cam.look_at_from_position(from, target.global_position + Vector3.UP * 0.9)
	cam.make_current()
	await _wait(0.8)
	get_viewport().get_texture().get_image().save_png("%s/companion_%s.png" % [OUT_DIR, shot])
	cam.queue_free()
	_me.camera.make_current()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _check(ok: bool, what: String) -> void:
	_log.append(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
