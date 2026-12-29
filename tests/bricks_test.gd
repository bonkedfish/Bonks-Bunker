# BricksTest - D-227 The Bricks without the map: data that hangs together (notes in their places, quest flags, vendor, people, dialogue, enemies, loot, the bell), the ladder's sums, and one evening at
# the ring on a host with stub players: stake, a friend's bet, the bell, a win, a loss, somebody who leaves, the belt, what is saved. Also markers by day and night and the people of the day market.
# Writes "N failure(s)". Depends on: FightRing, FightLadderRules, DialogueDB, VendorDB, EnemyDB, PlaceNote, LairDirector (the real one, with its pool).
extends Node3D

var fails := 0


class StubBag extends Node:
	var items := {"bottle_cap": 500}
	func count(id: String) -> int: return int(items.get(id, 0))
	func host_add(id: String, n: int) -> void: items[id] = count(id) + n
	func host_remove(id: String, n: int) -> bool:
		items[id] = count(id) - n
		return true


class StubPlayer extends Node3D:
	var peer_id := 1
	var net_name := "Tester"
	var health := Health.new()
	var inventory := StubBag.new()
	func _init(id: int, n: String) -> void:
		peer_id = id
		net_name = n
		add_child(health)
		add_child(inventory)
		add_to_group("players")


class StubLairs extends Node:  # bodies for "ringman_" markers
	var body: Node3D = null
	var killed := {}
	func _init() -> void: add_to_group("lair_director")
	func host_was_killed(m: String) -> bool: return killed.has(m)
	func host_body(_m: String) -> Node3D: return body
	func host_release(_p: String) -> void: body = null


class StubSky extends Node:
	var hour := 12.0
	func _init() -> void: add_to_group("daynight")
	func is_night() -> bool: return hour > 20.5 or hour < 5.5
	func night() -> float: return 1.0 if is_night() else 0.0


func ok(yes: bool, what: String) -> void:
	print(("BRICKS ok   " if yes else "BRICKS FAIL ") + what)
	if not yes:
		fails += 1


func _ready() -> void:
	_data()
	_rules()
	await _ring()
	await _people()
	await _markers()
	await _roofs()
	print("BRICKS test: %d failure(s)" % fails)
	get_tree().quit()


func _data() -> void:
	var places := {}
	for f: String in ["bricks", "bricks_open"]:
		places.merge(DataLoader.load_json("res://data/landmarks/places/%s.json" % f).places)
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	ok(places.keys().all(func(k: String) -> bool: return lms.has(k)), "all %d places are on the map" % places.size())
	var gone := places.keys().filter(func(k: String) -> bool: return not ResourceLoader.exists("res://world/landmarks/places/%s.scn" % k))
	ok(gone.is_empty(), "all are built (build_places) %s" % [gone.slice(0, 5)])
	for w: Array in [["bricks_s0", 2, 1], ["bricks_s1", 7, 0], ["bricks_s2", 2, 5], ["bricks_s3", 2, 1], ["bricks_s4", 0, 1]]:  # a build that breaks off half way leaves the people out
		if not str(w[0]) in gone:
			var st: Node = load("res://world/landmarks/places/%s.scn" % w[0]).instantiate()
			var n_ := st.get_children().filter(func(c: Node) -> bool: return c.has_meta("when")).size()
			var folk := st.get_children().filter(func(c: Node) -> bool: return "npc_id" in c).size()
			ok(n_ == int(w[1]) and folk == int(w[2]), "%s: %d raiders by night, %d people by day" % [w[0], n_, folk])
			st.free()
	var mine: Dictionary = DataLoader.load_json("res://data/lore/bricks.json").notes
	ok(mine.keys().all(func(k: String) -> bool: return PlaceNote.notes().has(k)), "PlaceNote knows all %d notes" % mine.size())
	var count := {}
	for k: String in mine:
		count[mine[k].place] = int(count.get(mine[k].place, 0)) + 1
	var open: Dictionary = DataLoader.load_json("res://data/landmarks/places/bricks_open.json").places
	ok(open.keys().all(func(k: String) -> bool: return int(count.get(k, 0)) >= 2), "two notes or more in every open house %s" % count)
	var q: Dictionary = DataLoader.load_json("res://data/quests/quests.json").quests.sq_overdue
	var flags: Array = [q.start] + (q.objectives as Array).map(func(o: Dictionary) -> String: return o.flag)
	var set_by := mine.values().map(func(n: Dictionary) -> String: return str(n.get("flag", "")))
	ok(flags.all(func(f: String) -> bool: return f in set_by), "a note sets every flag of 'Overdue'")
	for o: Dictionary in q.objectives:
		var n: Dictionary = mine.values().filter(func(v: Dictionary) -> bool: return str(v.get("flag", "")) == str(o.flag))[0]
		ok(str(n.place) == str(o.at.landmark) and Vector3(n.at[0], n.at[1], n.at[2]).distance_to(Vector3(o.at.offset[0], o.at.offset[1], o.at.offset[2])) < 0.1, "the marker of %s is at its note" % o.flag)
	ok(VendorDB.has("petra") and not DialogueDB.barks("bk_petra_idle").is_empty(), "Petra trades and talks")
	for id: String in ["bk_petra", "bk_otis", "bk_marn", "bk_scav_1", "bk_scav_2", "bk_scav_3", "bk_scav_4", "bk_scav_5"]:
		var d := DataLoader.load_json("res://data/npcs/%s.json" % id)
		ok(DataLoader.load_json("res://data/dialogue/bricks.json").trees.has(d.dialogue_tree) and DataLoader.load_json("res://data/art/character_models.json").models.has(d.model), "%s has a tree and a body" % id)
	var bad := []
	for k: String in places:
		for s: Array in places[k].get("spawns", []):
			if EnemyDB.get_enemy(str(s[1])).is_empty() or (s.size() > 6 and (s[6] as Dictionary).has("when") and not str(s[6].when) in ["day", "night"]):
				bad.append(s[0])
	ok(bad.is_empty(), "every spawn is a known enemy %s" % [bad])
	var stream: AudioStream = load("res://assets/audio/ring_bell/ring_bell_0.wav") if ResourceLoader.exists("res://assets/audio/ring_bell/ring_bell_0.wav") else null
	ok(stream != null and stream.get_length() > 0.5, "the bell rings (else: --import hasn't run here)")


func _rules() -> void:
	var t := DataLoader.load_json(FightRing.PATH)
	var c := FightLadderRules.clean({})
	ok(FightLadderRules.clean("nonsense") == c and FightLadderRules.clean({"best": -4}).best == 0, "a broken card is an empty card")
	for i in (t.rungs as Array).size():
		ok(FightLadderRules.rung(c, t, 0) == i and not FightLadderRules.defends(c, t), "rung %d comes next" % i)
		c = FightLadderRules.after(c, i, true, t)
	ok(c.belt and FightLadderRules.defends(c, t), "six wins: the belt")
	c = FightLadderRules.after(c, 2, false, t)
	ok(c.belt and int(c.lost) == 1 and int(c.best) == 6, "a lost defence keeps the belt")
	ok(not FightLadderRules.stake_ok(13, 500, t) and not FightLadderRules.stake_ok(-50, 500, t) and not FightLadderRules.stake_ok(100, 99, t) and FightLadderRules.stake_ok(100, 100, t), "only the book's stakes, only caps one has")
	for r: Dictionary in t.rungs:
		ok(1.0 / float(r.pays) + 1.0 / float(r.house_pays) > 1.0, "nobody wins by betting on both (%s)" % r.name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ring() -> void:
	var p := StubPlayer.new(1, "Tester")
	add_child(p)
	var lairs := StubLairs.new()
	add_child(lairs)
	var ring := FightRing.new()
	add_child(ring)
	ring.t = ring.t.duplicate(true)
	for k: String in ["bets_alone_s", "count_s", "over_s"]:
		ring.t[k] = 0.05
	ring.t.walk_s = 0.6
	var desk := ring.to_global(Vector3(ring.t.desk[0][0], 0.12, ring.t.desk[0][1]))
	var inside := ring.to_global(Vector3(ring.t.ring.at[0], ring.t.ring.floor_y, ring.t.ring.at[1]))
	await _frames(2)
	ring.request_fight(50)
	ok(ring.phase == FightRing.Phase.IDLE and p.inventory.count("bottle_cap") == 500, "no fight for somebody who isn't at the desk")
	var go := func(stake: int) -> void:
		p.global_position = desk
		ring.request_use(0)
		ring.request_fight(stake)
	go.call(13)
	ok(ring.phase == FightRing.Phase.IDLE and p.inventory.count("bottle_cap") == 500, "13 caps is no stake")
	ring.request_fight(50)
	ok(ring.phase == FightRing.Phase.BETS and p.inventory.count("bottle_cap") == 450 and not FightRing.fists(1), "50 down, no fists yet")
	ring.request_fight(50)
	ok(p.inventory.count("bottle_cap") == 450, "a second stake in the same fight is not taken")
	ring.request_bet(true, 50)
	ok(p.inventory.count("bottle_cap") == 450, "the challenger can't bet as a friend too")
	for i in 60:
		if ring.phase == FightRing.Phase.WALK: break
		await _frames(1)
	var man := StubPlayer.new(0, "New Guy")
	add_child(man)
	man.remove_from_group("players")
	lairs.body = man
	p.global_position = inside
	for i in 60:
		if ring.phase == FightRing.Phase.FIGHT: break
		await _frames(1)
	ok(ring.phase == FightRing.Phase.FIGHT and FightRing.fists(1) and FightRing.sees(p) and not FightRing.fists(2), "the bell: fists for the challenger alone")
	man.health.apply_damage(9999.0, 1)
	await _frames(3)
	ok(p.inventory.count("bottle_cap") == 550 and int(ring._card(1).best) == 1 and not FightRing.fists(1), "he is down: 100 back, rung 1 done (%d)" % p.inventory.count("bottle_cap"))
	for i in 60:
		if ring.phase == FightRing.Phase.IDLE: break
		await _frames(1)
	# a lost one: the last blow leaves him standing
	man.health.current = 100.0
	go.call(100)
	for i in 60:
		if ring.phase == FightRing.Phase.WALK: break
		await _frames(1)
	lairs.body = man
	p.global_position = inside
	for i in 60:
		if ring.phase == FightRing.Phase.FIGHT: break
		await _frames(1)
	p.health.apply_damage(9999.0, 0)
	await _frames(3)
	ok(not p.health.is_dead() and p.health.current >= float(ring.t.after_health) and p.inventory.count("bottle_cap") == 450 and int(ring._card(1).lost) == 1 and not p.health.down_once, "a lost fight costs the stake, not the life")
	for i in 60:
		if ring.phase == FightRing.Phase.IDLE: break
		await _frames(1)
	# somebody who never climbs in
	go.call(50)
	for i in 120:
		if ring.phase == FightRing.Phase.OVER: break
		await _frames(1)
	ok(ring.phase == FightRing.Phase.OVER and int(ring._card(1).lost) == 1, "no show: over, and nothing on the card")
	for i in 60:
		if ring.phase == FightRing.Phase.IDLE: break
		await _frames(1)
	# the last rung brings the belt, once
	ring.cards[ring._key(1)] = {"best": 5, "won": 5, "lost": 1, "belt": false}
	var caps: int = p.inventory.count("bottle_cap")
	for round_ in 2:
		man.health.current = 100.0
		go.call(10)
		for i in 60:
			if ring.phase == FightRing.Phase.WALK: break
			await _frames(1)
		lairs.body = man
		p.global_position = inside
		for i in 60:
			if ring.phase == FightRing.Phase.FIGHT: break
			await _frames(1)
		man.health.apply_damage(9999.0, 1)
		await _frames(3)
		for i in 60:
			if ring.phase == FightRing.Phase.IDLE: break
			await _frames(1)
	ok(p.inventory.count("champion_belt") == 1, "one belt, also after a defence (%d)" % p.inventory.count("champion_belt"))
	ok(p.inventory.count("bottle_cap") == caps - 20 + 60 + 250 + 20, "caps of the last rung and the defence (%d)" % (p.inventory.count("bottle_cap") - caps))
	ring.cards["char_a"] = {"best": 3, "won": 4, "lost": 2, "belt": false}
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ring.host_save_state()))
	ring.host_load_state(saved)
	ok(ring.cards == {"char_a": {"best": 3, "won": 4, "lost": 2, "belt": false}}, "saved by character, unknown peers are not")
	ring.free()
	ok(FightRing.challenger == 0 and not FightRing.bell, "the ring gone: nobody has fists")
	p.queue_free()
	man.queue_free()
	lairs.free()


func _people() -> void:
	var sky := StubSky.new()
	add_child(sky)
	var n: Node3D = load("res://scenes/resident_npc.tscn").instantiate()
	n.set("npc_id", "bk_petra")
	add_child(n)
	await get_tree().create_timer(0.4).timeout
	ok(n.visible and n.is_in_group("talkable"), "Petra is there at noon")
	sky.hour = 22.0
	await get_tree().create_timer(0.4).timeout
	ok(not n.visible and not n.is_in_group("talkable"), "and gone at ten at night")
	sky.hour = 7.0
	await get_tree().create_timer(0.4).timeout
	ok(n.visible and n.is_in_group("talkable"), "and back in the morning")
	sky.free()
	n.queue_free()


func _markers() -> void:  # the real LairDirector: a night marker and a day marker, noon, night, noon
	var sky := StubSky.new()
	add_child(sky)
	var lairs: Node3D = load("res://scripts/ai/lair_director.gd").new()
	add_child(lairs)
	var m := {}
	for w: String in ["day", "night"]:
		var k := Marker3D.new()
		k.name = "test_" + w
		k.set_meta("enemy", "raider_patrol")
		k.set_meta("when", w)
		k.add_to_group("lair_spawns")
		add_child(k)
		k.global_position = Vector3(4, 0, 0) if w == "day" else Vector3(-4, 0, 0)
		m[w] = k
	var p := StubPlayer.new(1, "Tester")
	add_child(p)
	p.global_position = Vector3(0, 0, 20)
	var up := func(w: String) -> bool: return lairs.host_body("test_" + w) != null
	for i in 400:
		if lairs.is_settled() and up.call("day"): break
		await get_tree().create_timer(0.1).timeout
	ok(up.call("day") and not up.call("night"), "noon: the day marker wakes, the night one sleeps")
	sky.hour = 23.0
	await get_tree().create_timer(1.5).timeout
	ok(up.call("day") and up.call("night"), "night falls: the raiders are there; nobody vanishes before one's eyes")
	p.global_position = Vector3(0, 0, 50)
	await get_tree().create_timer(1.5).timeout
	ok(not up.call("day") and up.call("night"), "fifty metres away the day people have gone")
	sky.hour = 12.0
	await get_tree().create_timer(1.5).timeout
	ok(not up.call("night"), "and by noon the night people")
	lairs.queue_free()
	p.queue_free()


func _roofs() -> void:  # the way over the 2100 block: never more than a low parapet to climb, never through a gap; the three ladders end on a roof
	var b: Node3D = load("res://world/landmarks/places/bricks_w2.scn").instantiate()
	add_child(b)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var top := func(x: float, z: float) -> float:
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 30, z), Vector3(x, -1, z), 1))
		return h.position.y if h else -9.0
	var path := [[27.5, 36.6], [27.5, 24.0], [11.4, 24.0], [2.4, 24.0], [1.4, 20.0], [-4.9, 20.0], [-20.0, 20.0], [-28.6, 11.5]]
	var was: float = top.call(path[0][0], path[0][1])
	var worst := 0.0
	var where := ""
	var low := 99.0
	for i in path.size() - 1:
		var a := Vector2(path[i][0], path[i][1])
		var e := Vector2(path[i + 1][0], path[i + 1][1])
		for k in int(a.distance_to(e) / 0.2) + 1:
			var p := a.move_toward(e, k * 0.2)
			var y: float = top.call(p.x, p.y)
			if y - was > worst:
				worst = y - was
				where = str(p)
			low = minf(low, y)
			was = y
	ok(worst < 0.62 and low > 5.0, "over the roofs: highest step %.2f m at %s, lowest spot %.2f" % [worst, where, low])
	for l: Node in b.get_children():
		if l is Ladder:
			var up: Vector3 = l.to_global(Vector3(0, float(l.height), 0) + l.top_exit)
			var y: float = top.call(up.x, up.z)
			ok(l.name == "LadderC" or absf(y - up.y) < 0.6, "%s ends on a roof (%.2f, roof %.2f)" % [l.name, up.y, y])
	b.queue_free()
