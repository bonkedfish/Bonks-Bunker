# ClubTest - D-227: the Kearney Country Club's own things. Rules and node of the hearing (parts, votes, ball machine, plug, everything back in an empty room, over for good), the guest
# pass (ClubManners: who is left alone, when it is over, when it is forgotten), pockets of placed enemies, the quest and what Harriet says (every flag has a source), weapons, loot
# tables, people, safe zone, the lies of the course and its painted grass, and the clubhouse's scene when it is there: places the fight needs are free, a way on foot from the turning
# circle to every room. "N failure(s)", tests/_look/club_test.txt. Notes: regional_test -- --notes. Depends on: ClubHearing, ClubHearingRules, ClubManners, SafeZones, CourseLies.
extends Node3D

const SCENE := "res://world/landmarks/places/kcc_clubhouse.scn"

var fails := 0
var lines := PackedStringArray()


class Who extends Node3D:
	var peer_id := 1
	var velocity := Vector3.ZERO
	var health := Life.new()


class Life extends RefCounted:
	var dead := false
	var took := 0.0
	func is_dead() -> bool: return dead
	func apply_damage(d: float, _by: int) -> void: took += d


class Quests extends Node:
	var flags := {}
	func host_set_flag(f: String) -> void: flags[f] = 1


class Body extends Node3D:
	var net_enemy := "kcc_chairman"
	var net_active := true
	var boss_line := ""
	var driver: Node = null
	var velocity := Vector3.ZERO
	var def := {}
	var barks := []
	var health := Health.new()
	func _bark(w: String) -> void: barks.append(w)


class Lairs extends Node3D:
	var killed := {}
	var released := 0
	func host_body(_m: String) -> Node3D: return null
	func host_was_killed(m: String) -> bool: return killed.has(m)
	func host_release(_p: String) -> void: released += 1
	func host_noise(_p: Vector3, _r: float) -> void: pass


func _ready() -> void:
	_rules()
	await _fight()
	await _manners()
	_words()
	_things()
	_course()
	await _house()
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/club_test.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	get_tree().quit(1 if fails else 0)


func _ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
		lines.append("FAIL " + what)


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _rules() -> void:
	var t := DataLoader.load_json(ClubHearing.TUNING)
	var S := ClubHearingRules.Stage
	_ok(ClubHearingRules.next_stage(S.INTERVIEW, 0.9, t) == S.INTERVIEW and ClubHearingRules.next_stage(S.INTERVIEW, 0.1, t) == S.VOTE and ClubHearingRules.next_stage(S.VOTE, 0.3, t) == S.SUDDEN, "no part is skipped")
	for n: int in [1, 3, 6]:
		var at := PackedVector3Array()
		var run := PackedVector3Array()
		for i in n:
			at.append(Vector3(12 + i * 2, 0.1, -15))
			run.append(Vector3(3, 0, 0))
		var want := int(ClubHearingRules.by_players(t.volley.n_by_players, n))
		var v := ClubHearingRules.volley(77, at, run, want, t)
		_ok(v.size() == want and v == ClubHearingRules.volley(77, at, run, want, t), "%d balls for %d, the same for a seed" % [want, n])
		for p in v:
			_ok(p.x > t.room[0] and p.x < t.room[3] and p.y > t.room[2] and p.y < t.room[5], "a ball inside the room")
	_ok(ClubHearingRules.hit(Vector2(17, -15), Vector3(17.5, 0.1, -15), t) and not ClubHearingRules.hit(Vector2(17, -15), Vector3(19, 0.1, -15), t) and not ClubHearingRules.hit(Vector2(17, -15), Vector3(17, 3.6, -15), t), "a ball hits its ring and nobody on the gallery")
	# somebody who runs when the ring appears gets out in time
	_ok(float(t.volley.radius) / 4.0 < float(t.volley.warn), "time to walk out of a ring")
	var hp := float(EnemyDB.get_enemy("kcc_chairman").max_health)
	for n: int in [1, 6]:
		var dps := 55.0 * n
		var a := (hp * (1.0 - float(t.vote_below)) + hp * float(t.sudden_below)) / (dps * ClubHearingRules.damage_share(S.INTERVIEW, n, false, t))
		var b := hp * (float(t.vote_below) - float(t.sudden_below)) / (dps * ClubHearingRules.damage_share(S.VOTE, n, true, t))
		lines.append("%d player(s), 55 damage a second each: %.0f s of him, %.1f s of an open chair (it stays open %.0f s)" % [n, a, b, float(t.vote.exposed_s)])
		_ok(a > 10.0 and a < 120.0, "a fair length for %d" % n)
	_ok(ClubHearingRules.damage_share(S.VOTE, 1, false, t) < 0.1, "nothing gets through during the vote")


func _fight() -> void:
	var quests := Quests.new()
	quests.add_to_group("quests")
	add_child(quests)
	var lairs := Lairs.new()
	lairs.add_to_group("lair_director")
	add_child(lairs)
	var boss := Body.new()
	boss.health.max_health = 1900.0
	boss.health.current = 1900.0
	boss.add_child(boss.health)
	boss.position = Vector3(18.4, 0.6, -20)
	lairs.add_child(boss)
	var who := Who.new()
	who.position = Vector3(0, 0, 40)
	who.add_to_group("players")
	add_child(who)
	var f := ClubHearing.new()
	add_child(f)
	var S := ClubHearingRules.Stage
	await _ticks(40)
	_ok(f.boss == boss and boss.driver == f and f.stage == S.WAIT, "his body found, nothing starts without players")
	boss.health.current = 1500.0
	await _ticks(30)
	_ok(boss.health.current == 1900.0, "nobody wears him down through the door")
	who.position = Vector3(17, 0.1, -12)
	await _ticks(140)
	_ok(f.stage == S.INTERVIEW and "open" in boss.barks and boss.boss_line == str(f.t.lines.INTERVIEW), "the interview")
	f._volley_in = 0.0
	await _ticks(3)
	_ok(f._balls.size() == 1, "a volley is on its way")
	await _ticks(int(float(f.t.volley.warn) * 60.0) + 10)
	_ok(who.health.took >= float(f.t.volley.damage), "standing still costs (%.0f)" % who.health.took)
	f.request_use(0)
	_ok(f.plugged, "the plug is out of reach from down here")
	who.position = Vector3(12.6, 3.6, -15.4)
	await _ticks(20)
	f.request_use(0)
	_ok(not f.plugged and not f._spot.is_in_group("sport_spots") and "plug" in boss.barks, "unplugged")
	f._volley_in = 0.0
	await _ticks(10)
	_ok(f._balls.is_empty(), "no balls without power")
	f._plug_in = 0.05
	await _ticks(10)
	_ok(f.plugged and f._spot.is_in_group("sport_spots"), "somebody plugs it in again")
	who.position = Vector3(17, 0.1, -12)
	boss.health.current = 1900.0 * 0.6
	await _ticks(30)
	var voters := f.get_children().filter(func(n: Node) -> bool: return n is Marker3D)
	_ok(f.stage == S.VOTE and voters.size() == 3 and f.host_drive(0.016), "the vote: %d members, he goes to his chair" % voters.size())
	for i in 600:
		f.host_drive(1.0 / 60.0)
	_ok(boss.global_position.distance_to(f.global_transform * Vector3(f.t.chair[0], f.t.chair[1], f.t.chair[2])) < 0.05 and boss.health.damage_mult < 0.1, "he sits and hardly feels it")
	await _ticks(200)
	_ok(not f._voted, "he sits while they stand")
	for m in voters:
		lairs.killed[str(m.name)] = 1
	await _ticks(30)
	_ok(f._voted and boss.health.damage_mult > 1.0 and "counted" in boss.barks and not f.host_drive(0.016), "voted down: wide open and on his feet")
	f._exposed = 0.01
	await _ticks(30)
	_ok(f.stage == S.VOTE and not f._voted and "again" in boss.barks, "too slow: a second ballot")
	boss.health.current = 1900.0 * 0.3
	await _ticks(30)
	_ok(f.stage == S.SUDDEN and not f.host_drive(0.016), "sudden death")
	who.position = Vector3(0, 0, 40)
	await _ticks(20)
	f._empty = float(f.t.reset_s) - 0.1
	await _ticks(40)
	_ok(f.stage == S.WAIT and boss.health.current == 1900.0 and lairs.released > 0, "an empty room starts over")
	quests.flags["boss_kcc_chairman_dead"] = 1
	await _ticks(40)
	_ok(f.stage == S.OVER and not f.plugged, "dead is dead, also after loading")
	for n: Node in [f, lairs, quests, who]:
		n.queue_free()
	await _ticks(2)


func _manners() -> void:
	var quests := Quests.new()
	quests.add_to_group("quests")
	add_child(quests)
	var lairs := Lairs.new()
	lairs.add_to_group("lair_director")
	add_child(lairs)
	var b := Body.new()
	b.net_enemy = "kcc_member"
	b.def = EnemyDB.get_enemy("kcc_member")
	b.health.max_health = 125.0
	b.health.current = 125.0
	b.add_child(b.health)
	b.position = Vector3(-15, 0.1, -3)
	lairs.add_child(b)
	var who := Who.new()
	who.position = Vector3(-14, 0.1, 0)
	who.add_to_group("players")
	add_child(who)
	var m := ClubManners.new()
	add_child(m)
	await _ticks(70)
	_ok(not m.polite(who), "no pass, no manners")
	quests.flags["sq_club_pass"] = 1
	await _ticks(40)
	_ok(m.polite(who) and not m.polite(b), "a guest is left alone, a zombie is not")
	who.position = Vector3(5, 3.7, -15)
	await _ticks(40)
	_ok(m.polite(who), "upstairs, but nobody saw it")
	b.position = Vector3(1, 3.7, -15)
	await _ticks(40)
	_ok(m.broken and not m.polite(who) and "private" in b.barks, "seen upstairs: over")
	who.position = Vector3(0, 0, 400)
	m._gone = float(m.t.forget_s) - 0.2
	await _ticks(40)
	_ok(not m.broken, "forgotten after a while")
	who.position = Vector3(-14, 0.1, 0)
	await _ticks(40)
	b.health.current = 90.0
	await _ticks(40)
	_ok(m.broken, "a member hurt: over")
	for e: String in ["kcc_member", "kcc_enforcer", "kcc_caddie"]:
		_ok(str(EnemyDB.get_enemy(e).get("manners", "")) == "kcc", "%s has manners" % e)
	for n: Node in [m, lairs, quests, who]:
		n.queue_free()
	await _ticks(2)


func _words() -> void:
	var sources := {"boss_kcc_chairman_dead": true}
	for id: String in PlaceNote.notes():
		sources[str(PlaceNote.notes()[id].get("flag", ""))] = true
	for id: String in QuestSites.defs():
		for u: Dictionary in QuestSites.defs()[id].get("uses", []):
			sources[str(u.get("flag", ""))] = true
	var talk: Dictionary = DialogueDB.get_dialogue_tree("harriet_talk")
	_ok(not talk.is_empty(), "Harriet talks")
	for id: String in talk.get("nodes", {}):
		var n: Dictionary = talk.nodes[id]
		sources[str(n.get("flag", ""))] = true
		for fl: String in n.get("flags", []):
			sources[fl] = true
		for item: String in n.get("give", {}):
			_ok(ItemDB.has_item(item), "she gives %s" % item)
	var q: Dictionary = DataLoader.load_json("res://data/quests/quests.json").quests.sq_club
	_ok(sources.has(q.start), "something starts the quest")
	for o: Dictionary in q.objectives:
		_ok(sources.has(o.flag), "objective %s has a source" % o.flag)
	for item: String in q.reward:
		_ok(ItemDB.has_item(item), "reward %s" % item)
	for what: String in ["winthrop_open", "winthrop_vote", "winthrop_counted", "winthrop_again", "winthrop_plug", "winthrop_sudden", "winthrop_aggro", "winthrop_enrage", "winthrop_death", "kcc_aggro", "kcc_death", "kcc_private", "kcc_hurt", "harriet_greet", "harriet_idle"]:
		_ok(not DialogueDB.barks(what).is_empty(), "words for %s" % what)
	_ok(QuestSites.check(QuestSites.defs().club_book) == "" and QuestSites.check(QuestSites.defs().club_harriet) == "", "her sites are sound")


func _things() -> void:
	for id: String in ["iron_seven", "driver_handicap", "guest_pass", "key_kcc_dues", "hole_in_one_ball", "club_silver_cup", "club_blazer_button"]:
		_ok(ItemDB.has_item(id), "item %s" % id)
	for e: String in ["kcc_member", "kcc_enforcer", "kcc_caddie", "kcc_chairman"]:
		var d := EnemyDB.get_enemy(e)
		_ok(not d.is_empty(), "enemy %s" % e)
		if d.has("lair_drop_table"):
			_ok(not LootDB.get_table(str(d.lair_drop_table)).is_empty(), "%s: pockets %s" % [e, d.lair_drop_table])
		for item: String in d.get("drops", {}):
			_ok(ItemDB.has_item(item), "%s drops %s" % [e, item])
	var plan: Dictionary = DataLoader.load_json("res://data/landmarks/places/club.json").places
	for place: String in plan:
		for l: Array in plan[place].loot:
			_ok(not LootDB.get_table(str(l[2])).is_empty(), "%s: loot table %s" % [place, l[2]])
		for sp: Array in plan[place].spawns:
			_ok(not EnemyDB.get_enemy(str(sp[1])).is_empty(), "%s: enemy %s" % [place, sp[1]])
	var zone: Dictionary = DataLoader.load_json("res://data/tuning/safe_zones.json")
	_ok(JSON.stringify(zone).contains("except"), "the clubhouse is cut out of the safe zone")


func _course() -> void:
	var course := DataLoader.load_json("res://data/golf/country_club_course.json")
	var lies := CourseLies.new(course.bounds)
	var greens := 0
	for h: Dictionary in course.holes:
		greens += int(lies.lie_at(Vector2(h.cup[0], h.cup[1])) == "green")
	_ok(greens == 18, "every cup is on a green (%d of 18)" % greens)
	var paint := DataLoader.load_json("res://data/landmarks/country_club_paint.json")
	for p: Dictionary in paint.polys:
		_ok(paint.materials.has(p.mat) and p.mat in paint.layers, "paint %s" % p.mat)


func _house() -> void:
	if not ResourceLoader.exists(SCENE):
		lines.append("(no clubhouse scene here)")
		return
	ResourceLoader.set_abort_on_missing_resources(false)
	var h: Node3D = (load(SCENE) as PackedScene).instantiate()
	add_child(h)
	await _ticks(4)
	_ok(h.get_node_or_null("Hearing") is ClubHearing and h.get_node_or_null("Manners") is ClubManners, "the hearing and the manners live in the house")
	var t := DataLoader.load_json(ClubHearing.TUNING)
	var space := get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.4
	body.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = 1
	for d: Array in t.doors:
		q.transform = Transform3D(Basis.IDENTITY, Vector3(d[0], float(t.floor_y) + 1.0, d[1]))
		_ok(space.intersect_shape(q, 1).is_empty(), "a voter's place is free: %s" % str(d))
	var c := Vector3(t.chair[0], t.chair[1], t.chair[2])
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 1.0, c + Vector3.DOWN * 1.0, 1))
	_ok(not hit.is_empty() and absf(hit.position.y - c.y) < 0.4, "his chair stands on something (%.2f)" % (hit.position.y - c.y if hit else 9.0))
	var lawn := StaticBody3D.new()   # (the map's ground is not here)
	var slab := CollisionShape3D.new()
	slab.shape = BoxShape3D.new()
	(slab.shape as BoxShape3D).size = Vector3(60, 1, 8)
	lawn.add_child(slab)
	lawn.position = Vector3(0, -0.5, 8.4)
	add_child(lawn)
	await _ticks(2)
	var walk := WalkFill.new(space, h)
	var ways := walk.run(Vector3(-15, 0.4, 7.5))
	var plan: Dictionary = DataLoader.load_json("res://data/landmarks/places/club.json").places.kcc_clubhouse
	var shut := PackedStringArray()
	var i := 0
	for r: Array in plan.rooms:
		var y := 3.6 if r.size() > 5 and int(r[5].get("lv", 0)) == 1 else 0.12
		if not walk.reached(Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), y):
			shut.append("%d %s %s" % [i, r[4], str(r.slice(0, 4))])
		i += 1
	if not walk.reached(Rect2(0, -23, 7, 12), -3.4):
		shut.append("cellar")
	_ok(shut.is_empty(), "no way on foot to: %s" % ", ".join(shut))
	lines.append("on foot from the carriage porch: %d steps, %d rooms" % [ways, plan.rooms.size()])
	h.queue_free()


# Walks the floor in steps of 0.35 m like a player: up and down at most 0.45 m, a body 0.32 m wide and 1.5 m high must fit.
class WalkFill:
	const S := 0.35
	var space: PhysicsDirectSpaceState3D
	var seen := {}
	var ray := PhysicsRayQueryParameters3D.new()
	var fit := PhysicsShapeQueryParameters3D.new()

	func _init(sp: PhysicsDirectSpaceState3D, _house: Node3D) -> void:
		space = sp
		ray.collision_mask = 1
		var c := CapsuleShape3D.new()
		c.radius = 0.28
		c.height = 1.3
		fit.shape = c
		fit.collision_mask = 1

	func run(from: Vector3) -> int:
		var todo: Array[Vector3] = [from]
		while not todo.is_empty() and seen.size() < 60000:
			var p: Vector3 = todo.pop_back()
			for d: Vector2 in [Vector2(S, 0), Vector2(-S, 0), Vector2(0, S), Vector2(0, -S)]:
				var n := Vector3(snappedf(p.x + d.x, S), p.y, snappedf(p.z + d.y, S))
				if n.x < -27 or n.x > 28 or n.z < -31 or n.z > 9:
					continue
				ray.from = n + Vector3.UP * 0.5
				ray.to = n + Vector3.DOWN * 0.7
				var hit := space.intersect_ray(ray)
				if hit.is_empty():
					continue
				n.y = hit.position.y
				var key := Vector3i(roundi(n.x / S), roundi(n.y / 0.8), roundi(n.z / S))
				if seen.has(key):
					continue
				fit.transform = Transform3D(Basis.IDENTITY, n + Vector3.UP * 1.12)
				if not space.intersect_shape(fit, 1).is_empty():
					continue
				seen[key] = n
				todo.append(n)
		return seen.size()

	func reached(r: Rect2, y: float) -> bool:
		for k: Vector3i in seen:
			var p: Vector3 = seen[k]
			if absf(p.y - y) < 0.5 and r.has_point(Vector2(p.x, p.z)):
				return true
		return false
