# LairDirector — placed enemies and bosses at landmark spawn markers (D-055), main.tscn node "Lairs".
# Landmark scenes carry Marker3D nodes in group "lair_spawns" (unique name; meta "enemy" = EnemyDB id, optional meta
# "requires" = quest-flag list). All peers build the same pool (Lair0..N-1, scenes/zombie.tscn) so every body's
# synchronizer exists everywhere. Host, every check_seconds: a marker with a living player within activate_m gets a
# free pool body (net_enemy = its enemy, full health, at the marker); a live one with everybody beyond deactivate_m
# goes back to the pool. Deaths: mobs count "kills_<enemy>" (or "kills_<kill_count_as>": every raider type counts as
# "raider") on the party's quests and return after respawn_seconds; bosses set "boss_<enemy>_dead" (saved with the
# quest flags, so they never return) and drop their "drops".
# D-227: a boss always gets a body, also when all are awake (_spare).
# Host: host_noise() alerts active lair enemies like street zombies. Markers inside a safe zone never wake (D-101).
# host_release(prefix) puts back every body whose marker name starts with `prefix` - random encounters (D-105) use
# it when a site with a sprung ambush closes, since its markers leave the tree with it.
# D-226: a marker with meta "storey_m" (big houses) wakes only for players on its own storey (that many metres up or down) or right beside it.
# D-227: a marker with meta "when" = "day" | "night" wakes only then; when its time is over its body goes as soon as nobody is within when_gone_m of it.
# D-227 "lair_drop_table" of an enemy: what is rolled for it when it dies. Group "lair_director". Depends on: LootDB, scenes/zombie.tscn, EnemyDB, QuestRules, QuestDirector (group "quests"),
# WorldDrops (group "world_drops"), data/tuning/lairs.json, data/tuning/zombies.json (perception_hz, corpse_seconds).
extends Node3D

const ZOMBIE_SCENE := preload("res://scenes/zombie.tscn")
const TUNING_PATH := "res://data/tuning/lairs.json"
const ZOMBIE_TUNING_PATH := "res://data/tuning/zombies.json"
const DRESS_M := 45.0  # D-227 this much farther out than it wakes, a marker's body is made ready
const DRESS_EVERY := 4  # ticks between two bodies
const PATIENCE_MS := 4000  # then a body is made with whatever is there
const SPARE_M := 25.0  # an ordinary enemy nearer than this to anybody keeps his body

var active_count := 0

var _pool: Array[Node] = []
var _t: Dictionary
var _timer := 0.0
var _by_spawn: Dictionary = {}  # host: marker name -> pool body
var _killed: Dictionary = {}    # host: marker name -> msec when it died
var _due: Array = []             # host: markers whose bodies wake next, one a tick (D-221)
var _quests: Node
var _rng := RandomNumberGenerator.new()
var _ready_for: Dictionary = {}  # host, D-227: marker name -> [pool body that looks like its enemy (soon), ms when it was chosen, the enemy]
var _soon: Array = []            # host: markers somebody is coming near to, still without one
var _wait := 0


var background := false  # D-221 as in ZombieDirector
var _dresser := PoolDresser.new()


func _ready() -> void:
	add_child(_dresser, false, INTERNAL_MODE_BACK)
	_t = DataLoader.load_json(TUNING_PATH)
	var zt := DataLoader.load_json(ZOMBIE_TUNING_PATH)
	var def := EnemyDB.get_enemy(str(zt.get("enemy_id", "")))
	if _t.is_empty() or def.is_empty():
		set_physics_process(false)
		return
	_quests = get_tree().get_first_node_in_group("quests")
	for i in int(_t.pool_size):
		var z := ZOMBIE_SCENE.instantiate()
		z.name = "Lair%d" % i
		add_child(z)
		if background:
			_dresser.add(z, i, def, "", float(zt.get("perception_hz", 5.0)), float(zt.get("corpse_seconds", 8.0)))
		else:
			z.setup(def, float(zt.get("perception_hz", 5.0)), float(zt.get("corpse_seconds", 8.0)))
		z.health.died.connect(_on_died.bind(z))
		_pool.append(z)


func is_settled() -> bool:
	return _dresser.is_settled()


func host_noise(pos: Vector3, radius: float) -> void:
	var weather := get_tree().get_first_node_in_group("weather")
	if weather:
		radius *= weather.hearing_mult()  # rain and storms drown noise out (D-099)
	if radius <= 0.0:
		return
	for z in _pool:
		if z.net_active and z.global_position.distance_to(pos) <= radius:
			z.hear(pos)


# Host: has the enemy of this marker been killed (this session)? D-217, QuestWaves.
func host_was_killed(marker: String) -> bool:
	return _killed.has(marker)


# Host: the body of this marker, or null (D-219, QuestWaves).
func host_body(marker: String) -> Node3D:
	var b: Variant = _by_spawn.get(marker)
	return b if is_instance_valid(b) and b.net_active else null


# Host: free the bodies of markers named "<prefix>..." (a closing encounter site, D-105).
func host_release(prefix: String) -> void:
	if not multiplayer.is_server():
		return
	_due = _due.filter(func(m: Variant) -> bool: return is_instance_valid(m) and not str(m.name).begins_with(prefix))
	for key: String in _by_spawn.keys():
		if key.begins_with(prefix):
			var body: Node = _by_spawn[key]
			if is_instance_valid(body) and body.net_active:
				body.deactivate()
			_by_spawn.erase(key)
			_killed.erase(key)


func _physics_process(delta: float) -> void:
	if not _dresser.is_settled() or not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()):
		return
	_wait -= 1
	if not _due.is_empty():
		_wake_one()
	elif not _soon.is_empty() and _wait <= 0:
		_dress_one(_soon.pop_front())
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = float(_t.get("check_seconds", 0.5))
	_due.clear()  # looked at anew below
	_soon.clear()
	var still := {}
	var players: Array[Vector3] = []
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id > 0 and not p.health.is_dead():
			players.append(p.global_position)
	var flags: Dictionary = _quests.flags if _quests else {}
	var safe := get_tree().get_first_node_in_group("safe_zones")
	var wake := float(_t.activate_m)
	var sleep := float(_t.deactivate_m)
	var now := Time.get_ticks_msec()
	active_count = 0
	var sky := get_tree().get_first_node_in_group("daynight")
	var dark: bool = sky != null and sky.is_night()
	for m: Node3D in get_tree().get_nodes_in_group("lair_spawns"):
		var key := str(m.name)
		var far := float(m.get_meta("wake_m", 0.0))  # D-219 a marker may wake from farther away (players on a tall roof)
		var near := INF
		var storey := float(m.get_meta("storey_m", 0.0))  # D-226 in a house of many storeys only somebody on the same one wakes it; two storeys away it sleeps again
		var other := storey > 0.0
		for pp in players:
			var up := absf(pp.y - m.global_position.y)
			if storey <= 0.0 or up < storey or _by_spawn.has(key):
				near = minf(near, pp.distance_to(m.global_position))
			other = other and up > storey + 3.6
		var off: bool = m.has_meta("when") and (str(m.get_meta("when")) == "night") != dark  # D-227
		if _by_spawn.has(key):
			var body: Node = _by_spawn[key]
			if not body.net_active:
				_by_spawn.erase(key)  # died and its corpse is gone
			elif (near > maxf(sleep, far * 1.3) or other or (off and near > float(_t.get("when_gone_m", 40.0)))) and not body.health.is_dead() and not (body.driver != null and body.driver.host_holds()):  # D-218 F
				body.deactivate()
				_by_spawn.erase(key)
			else:
				active_count += 1
			continue
		if off or near > maxf(wake, far) + DRESS_M:
			continue
		if safe and safe.contains(m.global_position):
			continue
		var enemy := str(m.get_meta("enemy", ""))
		var def := EnemyDB.get_enemy(enemy)
		if def.is_empty() or not QuestRules.requires_met(m.get_meta("requires") if m.has_meta("requires") else null, flags):
			continue
		if bool(def.get("boss", false)):
			if QuestRules.flag_met(flags, "boss_%s_dead" % enemy):
				continue
		elif _killed.has(key) and now - int(_killed[key]) < int(float(_t.respawn_seconds) * 1000.0):
			continue
		still[key] = true
		if near > maxf(wake, far):
			if not _is_dressed(key):
				_soon.append(m)
		elif bool(def.get("boss", false)):
			_due.push_front(m)  # D-227 before the small ones take the last bodies
		else:
			_due.append(m)
	for key: String in _ready_for.keys():
		if not still.has(key):
			_ready_for.erase(key)  # nobody comes any more: the body is free for others


func _is_dressed(key: String) -> bool:
	return _ready_for.has(key) and str(_ready_for[key][0].net_enemy) == str(_ready_for[key][2])


# D-227: gives the marker a body and turns it into its enemy while nobody can see it: the files first (LookFiles, clips), then the body, in a frame of its own.
# False = not yet.
# due: it should be awake already, so it may take a body that waits for a marker farther away. Those never hold more than half of the pool.
func _dress_one(m: Variant, due := false) -> bool:
	if not is_instance_valid(m) or not (m as Node3D).is_inside_tree():
		return false
	var key := str(m.name)
	var enemy := str(m.get_meta("enemy", ""))
	if not _ready_for.has(key):
		if not due and _ready_for.size() >= _pool.size() / 2:
			return false
		var taken := _ready_for.values().map(func(r: Array) -> Node: return r[0])
		var free := _pool.filter(func(b: Node) -> bool: return not b.net_active and not taken.has(b))
		if free.is_empty() and due:
			var names := _due.map(func(d: Variant) -> String: return str(d.name) if is_instance_valid(d) else "")
			for other: String in _ready_for.keys():
				if not names.has(other):
					free = [_ready_for[other][0]]
					_ready_for.erase(other)
					break
		if free.is_empty():
			free = [_spare()] if bool(EnemyDB.get_enemy(enemy).get("boss", false)) else []
		if free.is_empty() or free[0] == null:
			return false
		var same := free.filter(func(b: Node) -> bool: return b.net_enemy == enemy)
		_ready_for[key] = [same[0] if not same.is_empty() else free[0], Time.get_ticks_msec(), enemy]
	var z: Node = _ready_for[key][0]
	if z.net_enemy == enemy:
		return true
	var model: String = z.pick_model(EnemyDB.get_enemy(enemy), str(z.name).to_int())
	LookFiles.prepare(model, true, true)
	CharacterAnimator.warm_next(model)
	if not (LookFiles.is_ready(model) and CharacterAnimator.is_warm(model)) and Time.get_ticks_msec() - int(_ready_for[key][1]) < PATIENCE_MS:
		return false
	_wait = DRESS_EVERY
	z.net_enemy = enemy
	return true


# D-221: one body a tick. A whole lair waking in one tick was a hitch of 18 ms.
func _wake_one() -> void:
	var m: Variant = _due.pop_front()
	if not is_instance_valid(m) or not (m as Node3D).is_inside_tree() or _by_spawn.has(str(m.name)):
		return
	if not _is_dressed(str(m.name)):   # came too fast to see it coming: its body now, awake in the next tick (or at the next look, half a second on)
		if _dress_one(m, true) or _ready_for.has(str(m.name)):
			_due.append(m)
		return
	var z: Node = _ready_for[str(m.name)][0]
	_ready_for.erase(str(m.name))
	z.set_meta("spawn_key", str(m.name))
	z.activate(m.global_position, m.global_rotation.y)
	_by_spawn[str(m.name)] = z
	active_count += 1


# D-227: all bodies are awake (players in several big places at once) and a boss is due: the ordinary one farthest from everybody goes back to sleep for
# him. Null when none is farther than SPARE_M: the boss's marker is asked again at the next look.
func _spare() -> Node:
	var best: Node = null
	var far := SPARE_M
	for z in _pool:
		if bool(z.def.get("boss", false)) or z.driver != null or z.health.is_dead():
			continue
		var near := INF
		for p: Node3D in get_tree().get_nodes_in_group("players"):
			near = minf(near, p.global_position.distance_to(z.global_position))
		if near > far:
			far = near
			best = z
	if best:
		_by_spawn.erase(str(best.get_meta("spawn_key", "")))
		best.deactivate()
	return best


func _on_died(_attacker: int, z: Node) -> void:
	if not multiplayer.is_server():
		return
	_killed[str(z.get_meta("spawn_key", ""))] = Time.get_ticks_msec()
	var enemy: String = z.net_enemy
	var def: Dictionary = z.def
	if _quests:
		if bool(def.get("boss", false)):
			_quests.host_set_flag("boss_%s_dead" % enemy)
		else:
			_quests.host_add_count("kills_%s" % str(def.get("kill_count_as", enemy)))
	var drops := get_tree().get_first_node_in_group("world_drops")
	if drops:
		var i := 0
		for item: String in def.get("drops", {}):
			drops.host_add(item, int(def.drops[item]), z.global_position + Vector3(0.5 * i - 0.5, 0.3, 0.6))
			i += 1
		if def.has("lair_drop_table"):  # D-227 what a placed enemy has in its pockets, rolled
			var got := LootRules.roll(LootDB.get_table(str(def.lair_drop_table)), _rng)
			for item: String in got:
				drops.host_add(item, int(got[item]), z.global_position + Vector3(0.5 * i - 0.5, 0.3, 0.6))
				i += 1
