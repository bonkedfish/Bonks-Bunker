# RegionalTest - D-226: the new hospital's own things. The rules and the node of the fight with Bed Nine (machines switched off only by a living player within reach, healing and
# toughness by what still runs, patients called, everything back when the ward is empty, off for good once he is dead, a joining player's state), the quest (every flag has a source),
# the notes of all places (words not too long, place known, lying ON something and not in the air, unique). "N failure(s)", tests/_look/regional_test.txt.
# Args: --notes = only those. Depends on: WardNineFight, WardNineRules, PlaceNote, scenes of world/landmarks/places.
extends Node3D

var fails := 0
var lines := PackedStringArray()


class Who extends Node3D:
	var peer_id := 1
	var dead := false
	var health := self
	func is_dead() -> bool: return dead


class Quests extends Node:
	var flags := {}
	func host_set_flag(f: String) -> void: flags[f] = 1


class Boss extends Node3D:
	var net_enemy := "bed_nine"
	var net_active := true
	var boss_line := ""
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
	if not OS.get_cmdline_user_args().has("--notes"):
		_rules()
		await _fight()
		_quest()
	await _notes()
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/regional_test.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	get_tree().quit(1 if fails else 0)


func _ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
		lines.append("FAIL " + what)


func _rules() -> void:
	var t := DataLoader.load_json(WardNineFight.TUNING)
	_ok(WardNineRules.running(0, 4) == 4 and WardNineRules.running(5, 4) == 2 and WardNineRules.running(15, 4) == 0, "machines counted")
	_ok(WardNineRules.damage_share(4, 1, t) < 0.3 and WardNineRules.damage_share(0, 1, t) >= 1.0, "hits count once the machines are off")
	_ok(WardNineRules.damage_share(0, 6, t) < WardNineRules.damage_share(0, 1, t), "tougher against six")
	_ok(WardNineRules.heal_share(0, t) == 0.0 and WardNineRules.heal_share(4, t) > WardNineRules.heal_share(1, t), "he heals only from machines")
	_ok(WardNineRules.patients(6, t) >= WardNineRules.patients(1, t), "more patients for more players")
	_ok(WardNineRules.inside(Vector3(32, 4, 30), t.room) and not WardNineRules.inside(Vector3(32, 1, 30), t.room), "the ward is upstairs")
	for list: String in ["damage_by_running", "heal_by_running", "lines"]:
		_ok((t[list] as Array).size() == (t.machines as Array).size() + 1, "%s has a value for every number of machines" % list)
	# alone, off by the book: can he be killed at all, how long, and never while all four run?
	var hp := float(EnemyDB.get_enemy("bed_nine").max_health)
	var dps := 55.0
	_ok(dps * WardNineRules.damage_share(4, 1, t) < hp * WardNineRules.heal_share(4, t), "four machines: a pistol gets nowhere")
	var s := hp / (dps * WardNineRules.damage_share(0, 1, t))
	lines.append("alone, unplugged, 55 damage a second: %.0f s" % s)
	_ok(s > 15.0 and s < 90.0, "a fair fight once he is unplugged")


func _fight() -> void:
	var quests := Quests.new()
	quests.add_to_group("quests")
	add_child(quests)
	var lairs := Lairs.new()
	lairs.add_to_group("lair_director")
	add_child(lairs)
	var boss := Boss.new()
	boss.health.max_health = 1500.0
	boss.health.current = 1500.0
	boss.add_child(boss.health)
	lairs.add_child(boss)
	var who := Who.new()
	who.add_to_group("players")
	add_child(who)
	var f := WardNineFight.new()
	add_child(f)
	for i in 40:
		await get_tree().physics_frame
	_ok(f.machines.size() == 4 and f.boss == boss and f.running() == 4, "four machines, his body found")
	boss.health.current = 1000.0
	who.position = Vector3(32, 3.6, 30)
	for i in 60:
		await get_tree().physics_frame
	_ok(boss.health.current > 1000.0, "he heals while they run")
	f.request_use(0)
	_ok(f.off == 0, "too far away")
	who.position = f.machines[0].position + Vector3(1.5, 0, 0)
	who.dead = true
	f.request_use(0)
	_ok(f.off == 0, "the dead switch nothing off")
	who.dead = false
	f.request_use(0)
	_ok(f.off == 1 and not f.machines[0].is_in_group("sport_spots") and lairs.noise == 1 and "machine" in boss.barks, "one off: no prompt, noise, he notices")
	var called := f.get_children().filter(func(n: Node) -> bool: return n is Marker3D).size()
	_ok(called == 2, "two patients get up (%d)" % called)
	f.request_use(0)
	_ok(f.off == 1, "off is off")
	for i in [1, 2, 3]:
		who.position = f.machines[i].position + Vector3(0, 0, -1.4)
		f.request_use(i)
	_ok(f.running() == 0 and "last" in boss.barks, "all off")
	for i in 40:
		await get_tree().physics_frame
	var h := boss.health.current
	for i in 60:
		await get_tree().physics_frame
	_ok(is_equal_approx(boss.health.current, h) and boss.health.damage_mult > 1.0, "nothing heals him now")
	who.position = Vector3(0, 0, 0)
	f._empty = float(f.t.reset_s) - 0.1
	for i in 40:
		await get_tree().physics_frame
	_ok(f.running() == 4 and boss.health.current == 1500.0 and lairs.released == "ward9wave_", "an empty ward starts over")
	quests.flags["boss_bed_nine_dead"] = 1
	for i in 40:
		await get_tree().physics_frame
	_ok(f.running() == 0, "dead: the machines stay off, also after loading")
	for n: Node in [f, lairs, quests, who]:
		n.queue_free()
	await get_tree().physics_frame


func _quest() -> void:
	var q: Dictionary = DataLoader.load_json("res://data/quests/quests.json").quests.sq_ward9
	var sources := {"boss_bed_nine_dead": true}
	for id: String in PlaceNote.notes():
		sources[str(PlaceNote.notes()[id].get("flag", ""))] = true
	_ok(sources.has(q.start), "something starts the quest")
	for o: Dictionary in q.objectives:
		_ok(sources.has(o.flag) or o.has("have"), "objective %s has a source" % o.flag)
	_ok(EnemyDB.get_enemy("bed_nine").get("boss", false), "Bed Nine is a boss")


func _notes() -> void:
	var known := DataLoader.load_json("res://data/map/landmarks.json")
	var by_place := {}
	for id: String in PlaceNote.notes():
		var n: Dictionary = PlaceNote.notes()[id]
		_ok(known.has(n.place), "note %s: no place '%s'" % [id, n.place])
		_ok(str(n.text).length() <= 900 and str(n.title).length() <= 60 and str(n.text) != "", "note %s: too long or empty" % id)
		by_place[n.place] = (by_place.get(n.place, []) as Array) + [id]
	var space := get_world_3d().direct_space_state
	var air := 0
	var open := 0
	for place: String in by_place:
		var path := str(known[place].scene) if known.has(place) else ""
		if not ResourceLoader.exists(path):
			lines.append("(no scene of %s here)" % place)
			continue
		var lm: Node3D = (load(path) as PackedScene).instantiate()
		add_child(lm)
		for i in 3:
			await get_tree().physics_frame
		for id: String in by_place[place]:
			var note := PlaceNote.make(id)
			lm.add_child(note)
			_ok(note.has_meta("display_name"), "note %s stands" % id)
			var look := str(PlaceNote.notes()[id].get("look", "paper"))
			var up := note.global_position + Vector3.UP * 0.06
			if look == "none":
				continue
			var way := Vector3.DOWN if look != "wall" else note.global_basis.z * -1.0
			var from := up if look != "wall" else note.global_position + note.global_basis.z * 0.3
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 3.0, 1))
			var gap: float = from.distance_to(hit.position) - (0.06 if look != "wall" else 0.3) if hit else 9.0
			var pq := PhysicsPointQueryParameters3D.new()
			pq.collision_mask = 1
			pq.position = up if look != "wall" else from
			if not space.intersect_point(pq, 1).is_empty():
				gap = -1.0   # shut up in a solid: nobody could point at it
			if gap == 9.0 and look != "wall":  # D-227 nothing of the place below: it lies on the map's own ground or on camp things that are made in play
				open += 1
			elif gap > 0.09 or gap < -0.05:
				air += 1
				lines.append("  %s (%s): %.2f m from what it lies on" % [id, look, gap])
		lm.queue_free()
		await get_tree().physics_frame
	lines.append("%d notes lie on the map's own ground (look at them in the game)" % open)
	_ok(air == 0, "%d notes hang in the air" % air)
	var few := PackedStringArray()
	for place: String in DirAccess.get_files_at("res://data/landmarks/places"):
		var all: Dictionary = DataLoader.load_json("res://data/landmarks/places/" + place).places
		for id: String in all:
			if all[id].get("closed", false) or all[id].has("ground_only"):
				continue  # (nobody gets in)
			if (by_place.get(id, []) as Array).size() < 2:
				few.append(id)
	_ok(few.is_empty(), "fewer than two things to read: %s" % ", ".join(few))
	lines.append("%d notes in %d places" % [PlaceNote.notes().size(), by_place.size()])
