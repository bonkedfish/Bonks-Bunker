# Companion — an NPC who can travel with the party (D-217; Bonk since D-031, D-032). One body per companion and world,
# data/companions/<companion_id>.json. Where he is follows from the party's flags on every peer (CompanionRules.mode):
#   HOME       at his "home" spot; doesn't fight and isn't a target. With "npc" (Evan) the ResidentNpc there stands in
#              for him and this body is hidden.
#   WITH       travels with the group, everything below.
#   RETURNING  sent home: walks off, and is home once nobody watches (host clears the flag through CompanionDirector).
#   Host:    perceives zombies (sight + line of sight) and the nearest player at perception_hz, runs
#            CompanionBrain, follows on the navmesh, shoots (infinite reserve, mag + reload) or bats
#            zombies without hurting teammates, teleports to the group if left far behind, and barks.
#            Downed at 0 HP; gets himself up after self_revive_seconds (or a player revives him with E).
#            D-133: while he is up himself, a downed player within revive_search_m makes him drop everything, run
#            over and revive them (the same revive as a player holding E, from within the revive range).
#   Clients: render only, at NetClock.view_tick() like zombies; place and yaw come with NetState (CompanionWire, D-221).
# "finds" in his data: now and then he hands the nearest player something he picked up (Evan).
# While away from home: groups "players" (zombies target him, players can revive him) and "hittable" (lag-comp hits).
# Always in group "companions", Bonk also in "bonk".
# Talkable (group "talkable", collision layer 4): E opens dialogue via DialogueDirector.
# Depends on: CompanionBrain, CompanionRules, CompanionDirector + QuestDirector (groups), DialogueDB, WeaponDB, CombatWorld, DialogueDirector, NetClock, Health,
#             LifeState, PositionHistory, SnapshotBuffer, CharacterAnimator (Body: animated survivor "model",
#             holding his pistol, D-045), data/companions/<companion_id>.json.
# Context barks (host, once a second): first time near each landmark ("landmark_<name>", once per session), a boss
# in view ("boss", once per boss type), a player on chems nearby ("high") or riding the Meepo ("meepo"), with
# per-context cooldowns from his data (context_bark_seconds).
extends CharacterBody3D

const HEIGHT := 1.8
const EYE_HEIGHT := 1.6
const WORLD_MASK := 1
const PERCEPTION_PERIOD := 0.2
const RELOAD_TIME := 1.4
const URGENT_BARKS := ["boss", "downed", "self_revive", "revived_by_player", "player_downed", "friendly_fire", "combat_start", "busy"]
const URGENT_GAP := 1.5
const REPATH_DISTANCE := 1.0  # metres the leader must move before Bonk asks for a new path

var team := &"players"
var hit_radius := 0.35
var peer_id := 0  # not a network player
@export var companion_id := "bonk"
var display_name := ""  # talkable NPC interface (D-049)
var dialogue_tree := ""

# Replicated host -> clients.
var net_position := Vector3.ZERO
var net_yaw := 0.0

var def: Dictionary
var brain: CompanionBrain
var _clock: NetClock
var _combat: Node
var _dialogue: Node
var _gun: Dictionary
var _bat: Dictionary
var _history := PositionHistory.new()
var _snapshots := SnapshotBuffer.new()
var wire_last := Vector3.INF  # host, CompanionWire: what was sent last
var wire_yaw := 0.0
var wire_until := 0
var _gravity := 9.8
var _perceive_timer := 0.0
var _enemy: Node3D = null
var _leader: Node3D = null
var _downed: Node3D = null  # D-133: nearest downed player within revive_search_m
var _revive_range := 2.0
var _known_downed := {}
var _mag := 12
var _reload_left := 0.0
var _bark_timer := 0.0
var _ctx_timer := 0.0
var _ctx_done: Dictionary = {}  # host: one-time context barks already said
var _ctx_last: Dictionary = {}  # host: context -> last time (s)
var _idle_timer := 30.0
var _shown_life_state := -1
var _nav_target := Vector3.INF  # last leader position we pathed to; repath only when they move
var _dodge_left := 0.0  # seconds left stepping out of a player's way (D-035)
var _dodge_target := Vector3.ZERO
var mode := CompanionRules.Mode.HOME
var _quests: Node
var _at_home := false       # host: standing on his home spot
var _return_time := 0.0     # host: seconds since he was sent home
var _find_timer := 0.0      # host: until he finds something
var _applied := false

@onready var nav: NavigationAgent3D = $Nav
@onready var health: Health = $Health
@onready var life: LifeState = $Life
@onready var collider: CollisionShape3D = $Collider
@onready var body: CharacterAnimator = $Body
@onready var sync: MultiplayerSynchronizer = $Sync


func _ready() -> void:
	def = CompanionRules.get_def(companion_id)
	display_name = str(def.get("display_name", companion_id))
	dialogue_tree = str(def.get("dialogue_tree", ""))
	$Nameplate.text = str(def.get("short_name", display_name))
	add_to_group("companions")
	if companion_id == "bonk":
		add_to_group("bonk")
	brain = CompanionBrain.new(def)
	_gun = WeaponDB.get_weapon(str(def.get("weapon", "pistol_9mm")))
	_bat = WeaponDB.get_weapon(str(def.get("melee_weapon", "bat_baseball")))
	_mag = int(_gun.get("mag_size", 12.0))
	_clock = get_tree().get_first_node_in_group("net_clock")
	_combat = get_tree().get_first_node_in_group("combat_world")
	_dialogue = get_tree().get_first_node_in_group("dialogue")
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	_revive_range = float(CombatRules.load_tuning().get("revive_range", 2.0))
	health.max_health = float(def.get("max_health", 150.0))
	health.reset()
	life.set_bleed_out_seconds(float(def.get("self_revive_seconds", 20.0)))
	health.died.connect(_on_downed)
	health.damaged.connect(_on_damaged)
	life.bled_out.connect(_on_get_up.bind("self_revive"))
	life.revived.connect(_on_get_up.bind("revived_by_player"))
	if body.set_model(str(def.get("model", ""))) and def.has("hat_color"):
		add_child(FoilHat.build(def))
	_idle_timer = randf_range(float(def.get("idle_bark_min", 25.0)), float(def.get("idle_bark_max", 55.0)))
	_find_timer = CompanionRules.next_find(def)
	_quests = get_tree().get_first_node_in_group("quests")
	if _quests:
		_quests.flags_changed.connect(_apply_mode)
	_apply_mode()
	global_position = net_position  # clients: spawned by the host's NpcSpawner with its current position


# Every peer: what the flags say about him now.
func _apply_mode() -> void:
	var now := CompanionRules.mode(companion_id, _quests.flags if _quests else {})
	if _applied and now == mode:
		return
	_applied = true
	mode = now
	_return_time = 0.0
	_at_home = false
	var out := mode != CompanionRules.Mode.HOME
	var stand_in := not out and str(def.get("npc", "")) != ""
	visible = not stand_in
	collider.set_deferred("disabled", stand_in or life.net_state != LifeState.ALIVE)
	for g: String in ["players", "hittable"]:
		_in_group(g, out)
	_in_group("talkable", not stand_in)
	body.set_weapon_slot(0 if out else -1)
	if mode == CompanionRules.Mode.RETURNING:
		bark.call_deferred("heading_home")
	if not out:
		_enemy = null
		_leader = null
		_downed = null


func _in_group(group: String, yes: bool) -> void:
	if yes:
		add_to_group(group)
	elif is_in_group(group):
		remove_from_group(group)


# Host: put him somewhere (a loaded save, or beside the group when he joins).
func host_place(pos: Vector3) -> void:
	global_position = pos
	net_position = pos
	velocity = Vector3.ZERO
	_nav_target = Vector3.INF
	reset_physics_interpolation()


func eye_position() -> Vector3:
	return global_position + Vector3.UP * EYE_HEIGHT


func hit_capsule_at(tick: float) -> Vector4:
	var s := _history.sample(tick)
	if s.w < 0.0:
		return Vector4(global_position.x, global_position.y, global_position.z, HEIGHT)
	return s


# Host: a short line as a subtitle for everyone nearby. Urgent contexts skip the cooldown.
func bark(context: String) -> void:
	if not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()) or _dialogue == null:
		return
	var urgent := context in URGENT_BARKS
	if _bark_timer > 0.0 and not (urgent and _bark_timer <= float(def.get("bark_cooldown", 6.0)) - URGENT_GAP):
		return
	var lines := DialogueDB.barks(str(def.get("bark_prefix", "")) + context)
	if lines.is_empty():
		return
	_bark_timer = float(def.get("bark_cooldown", 6.0))
	_dialogue.host_bark(self, str(lines[randi() % lines.size()]))


func _physics_process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var map := get_tree().get_first_node_in_group("world_streamer")
		if map == null or not map.has_method("has_ground") or map.has_ground(global_position):  # D-221 far from the host's player the ground comes in the background
			_host_step(delta)
	elif multiplayer.has_multiplayer_peer() and not _snapshots.is_empty():
		var s := _snapshots.sample(_clock.view_tick(), 6.0)
		global_position = Vector3(s.x, s.y, s.z)
		rotation.y = s.w
	_update_life_visuals()
	if not visible:
		return
	body.update(delta, false, life.net_state != LifeState.ALIVE, health.current, mode != CompanionRules.Mode.HOME, false)


# --- host ----------------------------------------------------------------------

func _host_step(delta: float) -> void:
	if mode == CompanionRules.Mode.HOME:
		_host_home(delta)
		return
	life.host_tick(delta)
	_bark_timer = maxf(_bark_timer - delta, 0.0)
	if health.is_dead():
		_move(delta, Vector3.ZERO, Vector3.ZERO)
		_publish()
		return
	if mode == CompanionRules.Mode.RETURNING:
		_host_return(delta)
		_publish()
		return
	_context_barks(delta)
	_host_find(delta)

	_perceive_timer -= delta
	if _perceive_timer <= 0.0:
		_perceive_timer = PERCEPTION_PERIOD
		_perceive()
	var enemy_ok: bool = is_instance_valid(_enemy) and not _enemy.health.is_dead()
	var leader_ok: bool = is_instance_valid(_leader)
	var enemy_dist: float = global_position.distance_to(_enemy.global_position) if enemy_ok else INF
	var leader_dist: float = global_position.distance_to(_leader.global_position) if leader_ok else 0.0
	if leader_ok and leader_dist > float(def.teleport_distance):
		_teleport_near(_leader)
		leader_dist = 0.0

	if is_instance_valid(_downed) and _downed.life.is_downed():  # D-133: get them up before anything else
		_host_revive(delta)
		_publish()
		return
	brain.tick(delta, enemy_ok, enemy_dist, leader_dist)
	if brain.combat_started:
		bark("combat_start")

	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_mag = int(_gun.get("mag_size", 12.0))
	if brain.wants_fire and enemy_ok and _reload_left <= 0.0:
		_shoot(_enemy)
	if brain.wants_melee and enemy_ok:
		var to: Vector3 = (_enemy.global_position - global_position).normalized()
		if _combat.host_melee(self, _bat, eye_position(), to, float(_clock.tick), false):
			bark("kill")

	var move_dir := Vector3.ZERO
	if _dodge_left <= 0.0:
		_check_dodge()
	if _dodge_left > 0.0:
		_dodge_left -= delta
		var to_spot := _dodge_target - global_position
		to_spot.y = 0.0
		if to_spot.length_squared() < 0.04:
			_dodge_left = 0.0
		else:
			move_dir = to_spot.normalized() * float(def.walk_speed)
	elif brain.wants_charge and enemy_ok:
		move_dir = _toward(_enemy.global_position) * float(def.run_speed)
	elif brain.wants_move and leader_ok:
		move_dir = _toward(_leader.global_position) * float(def.run_speed if brain.move_fast else def.walk_speed)
	var face := move_dir
	if brain.state == CompanionBrain.State.COMBAT and enemy_ok:
		face = _enemy.global_position - global_position
	_move(delta, move_dir, face)

	if brain.state == CompanionBrain.State.FOLLOW:
		_idle_timer -= delta
		if _idle_timer <= 0.0:
			_idle_timer = randf_range(float(def.idle_bark_min), float(def.idle_bark_max))
			bark("idle")
	_publish()


# Unit direction along the navmesh to a place (zero when there is no path).
func _toward(place: Vector3) -> Vector3:
	if _nav_target.distance_squared_to(place) > REPATH_DISTANCE * REPATH_DISTANCE:
		_nav_target = place
		nav.target_position = place
	var to_next := NavStep.to_next(nav, global_position)
	return to_next.normalized() if to_next.length_squared() > 0.0001 else Vector3.ZERO


# At home: on his spot, looking at whoever comes near, talking to himself. Nothing else runs.
func _host_home(delta: float) -> void:
	_bark_timer = maxf(_bark_timer - delta, 0.0)
	if not _at_home:
		var spot := _director_home()
		if spot == Vector3.INF:
			return  # the building isn't loaded yet
		host_place(spot)
		rotation.y = deg_to_rad(float((def.home as Dictionary).get("yaw", 0.0)))
		if life.net_state != LifeState.ALIVE:
			life.host_set_alive()
		health.reset()
		_at_home = true
		_publish()
	if not visible:
		return
	var near: Node3D = null
	var best := float(def.get("subtitle_range", 25.0))
	for p in get_tree().get_nodes_in_group("players"):
		var d: float = p.global_position.distance_to(global_position)
		if p.peer_id > 0 and d < best:
			best = d
			near = p
	if near == null:
		return
	if best < 8.0:
		var to := near.global_position - global_position
		rotation.y = rotate_toward(rotation.y, atan2(-to.x, -to.z), 4.0 * delta)
		_publish()
	_idle_timer -= delta
	if _idle_timer <= 0.0:
		_idle_timer = randf_range(float(def.idle_bark_min), float(def.idle_bark_max))
		bark("home_idle")


# Sent home: walks that way; home as soon as nobody would see him vanish.
func _host_return(delta: float) -> void:
	_return_time += delta
	var home := _director_home()
	var near := INF
	var seen := false
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id <= 0:
			continue
		var off: Vector3 = global_position - p.global_position
		near = minf(near, off.length())
		seen = seen or CompanionRules.sees(off, -p.global_basis.z)
	if CompanionRules.home_now(_return_time, near, seen) or (home != Vector3.INF and global_position.distance_to(home) < 1.5):
		get_tree().get_first_node_in_group("companion_director").host_arrived(companion_id)
		return
	var goal := home if home != Vector3.INF else global_position
	if global_position.distance_to(goal) > 50.0:  # the navmesh only covers the surroundings: a way point in that direction
		if _nav_target != Vector3.INF and global_position.distance_to(_nav_target) > 6.0:
			goal = _nav_target
		else:
			goal = global_position + (goal - global_position).normalized() * 30.0
	var dir := _toward(goal)
	_move(delta, dir * float(def.walk_speed), dir)


func _director_home() -> Vector3:
	var d := get_tree().get_first_node_in_group("companion_director")
	return d.home_of(companion_id) if d else Vector3.INF


func _host_find(delta: float) -> void:
	if not def.has("finds") or not is_instance_valid(_leader):
		return
	_find_timer -= delta
	if _find_timer > 0.0 or global_position.distance_to(_leader.global_position) > 8.0 or brain.state == CompanionBrain.State.COMBAT:
		return
	_find_timer = CompanionRules.next_find(def)
	var got := CompanionRules.pick_find(def, randf())
	if got.is_empty():
		return
	_leader.inventory.host_add(str(got[0]), int(got[1]))
	bark("find")


# A player walking into Bonk: pick the first sidestep spot that is on the navmesh, at his level, and not
# behind a wall, and walk there for up to dodge_max_seconds. Runs every host tick; allocates only on a dodge.
func _context_barks(delta: float) -> void:
	_ctx_timer -= delta
	if _ctx_timer > 0.0:
		return
	_ctx_timer = 1.0
	var lms := get_parent().get_parent().get_node_or_null("Landmarks") if get_parent() else null
	if lms:
		for lm: Node3D in lms.get_children():
			var key := "landmark_" + str(lm.name)
			var said := str(def.get("bark_prefix", "")) + key
			if not _ctx_done.has(key) and global_position.distance_to(lm.global_position) < float(def.get("landmark_bark_m", 70.0)) \
					and not DialogueDB.barks(said).is_empty():
				_ctx_done[key] = true
				bark(key)
				return
	for b in get_tree().get_nodes_in_group("bosses"):
		var key := "boss_" + str(b.net_enemy)
		if not _ctx_done.has(key) and not b.health.is_dead() and global_position.distance_to(b.global_position) < 30.0:
			_ctx_done[key] = true
			bark("boss")
			return
	var now := Time.get_ticks_msec() / 1000.0
	var gap := float(def.get("context_bark_seconds", 150.0))
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id <= 0 or p.global_position.distance_to(global_position) > 12.0:
			continue
		if "riding" in p and p.riding and now - _ctx_last.get("meepo", -INF) > gap:
			_ctx_last["meepo"] = now
			bark("meepo")
			return
		if p.effects.net_effects.keys().any(func(e: String) -> bool: return not e in ["radiation", "acid_burns", "chilled"]) and now - _ctx_last.get("high", -INF) > gap:
			_ctx_last["high"] = now
			bark("high")
			return


func _check_dodge() -> void:
	var trigger := float(def.get("dodge_trigger_distance", 1.4))
	var min_speed := float(def.get("dodge_min_player_speed", 1.0))
	for p in get_tree().get_nodes_in_group("players"):
		if p == self or p.peer_id <= 0 or p.health.is_dead():
			continue
		var pv: Vector3 = p.velocity
		if not CompanionBrain.player_walking_into(global_position - p.global_position, pv, trigger, min_speed):
			continue
		var map := nav.get_navigation_map()
		var space := get_world_3d().direct_space_state
		var knee := global_position + Vector3.UP * 0.4  # navmesh points sit ~0.4 m above the floor too
		for i in 3:
			var spot := CompanionBrain.dodge_spot(global_position, p.global_position, pv, i, float(def.get("dodge_step", 1.5)))
			var on_mesh := NavigationServer3D.map_get_closest_point(map, spot)
			if Vector2(on_mesh.x - spot.x, on_mesh.z - spot.z).length() > 0.4 or absf(on_mesh.y - spot.y) > 0.8:
				continue
			var ray := PhysicsRayQueryParameters3D.create(knee, on_mesh, WORLD_MASK)  # catches walls, curbs, ledges
			if not space.intersect_ray(ray).is_empty():
				continue
			_dodge_target = spot
			_dodge_left = float(def.get("dodge_max_seconds", 1.0))
			return
		return


func _shoot(target: Node3D) -> void:
	if _mag <= 0:
		_reload_left = RELOAD_TIME
		bark("reload")
		return
	_mag -= 1
	var eye := eye_position()
	var aim: Vector3 = target.global_position + Vector3.UP * 1.1
	var spread := tan(deg_to_rad(float(def.aim_spread_degrees)))
	var dir := ((aim - eye).normalized() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * spread).normalized()
	if _combat.host_fire(self, _gun, eye, dir, float(_clock.tick), false):
		if randf() < 0.6:
			bark("kill")


func _perceive() -> void:
	var space := get_world_3d().direct_space_state
	var eye := eye_position()
	var best: Node3D = null
	var best_dist := float(def.sight_range)
	for t in get_tree().get_nodes_in_group("hittable"):
		if t.team != &"zombies" or t.health.is_dead():
			continue
		var d: float = global_position.distance_to(t.global_position)
		if d > best_dist:
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, t.global_position + Vector3.UP * 1.2, WORLD_MASK)
		if not space.intersect_ray(query).is_empty():
			continue
		best = t
		best_dist = d
	_enemy = best

	_leader = null
	_downed = null
	var down_dist := float(def.get("revive_search_m", 15.0))
	var lead_dist := INF
	for p in get_tree().get_nodes_in_group("players"):
		if p == self or p.peer_id <= 0:
			continue
		var downed: bool = p.life.is_downed()
		if downed and not _known_downed.has(p.peer_id):
			bark("player_downed")
		if downed:
			_known_downed[p.peer_id] = true
			var dd: float = global_position.distance_to(p.global_position)
			if dd < down_dist:
				down_dist = dd
				_downed = p
		else:
			_known_downed.erase(p.peer_id)
		if p.health.is_dead():
			continue
		var d: float = global_position.distance_to(p.global_position)
		if d < lead_dist:
			lead_dist = d
			_leader = p


# D-133: run to the downed player on the navmesh; once within the revive range, kneel there reviving them.
func _host_revive(delta: float) -> void:
	var to := _downed.global_position - global_position
	to.y = 0.0
	if to.length() <= _revive_range * 0.8:
		_move(delta, Vector3.ZERO, to)
		_downed.life.host_revive_step(delta)
		return
	if _nav_target.distance_squared_to(_downed.global_position) > REPATH_DISTANCE * REPATH_DISTANCE:
		_nav_target = _downed.global_position
		nav.target_position = _nav_target
	var to_next := NavStep.to_next(nav, global_position)
	if to_next.length_squared() < 0.0001 or nav.is_navigation_finished():
		to_next = to  # no path (navmesh not baked here): straight at them
	_move(delta, to_next.normalized() * float(def.run_speed), to_next)


func _teleport_near(leader: Node3D) -> void:
	var behind: Vector3 = leader.global_position + leader.global_basis.z * 2.0
	var on_mesh := NavigationServer3D.map_get_closest_point(nav.get_navigation_map(), behind)
	global_position = on_mesh if on_mesh.distance_to(behind) < 3.0 else behind  # navmesh may not be baked yet
	velocity = Vector3.ZERO
	_nav_target = Vector3.INF


func _move(delta: float, horizontal: Vector3, face: Vector3) -> void:
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	face.y = 0.0
	if face.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(-face.x, -face.z), float(def.get("turn_speed", 8.0)) * delta)


func _publish() -> void:
	_history.record(_clock.tick, global_position, HEIGHT)
	net_position = global_position
	net_yaw = rotation.y


func _on_downed(_attacker_peer: int) -> void:
	if multiplayer.is_server():
		life.host_go_down()
		bark("downed")


func _on_get_up(context: String) -> void:
	health.current = float(def.get("revive_health", 60.0))
	life.host_set_alive()
	bark(context)


func _on_damaged(_amount: float, attacker_peer: int) -> void:
	if attacker_peer > 0 and not health.is_dead():
		bark("friendly_fire")


# --- visuals (all peers) -------------------------------------------------------------

func on_state(tick: int) -> void:
	_snapshots.push(tick, net_position, net_yaw)


func _update_life_visuals() -> void:
	var state: int = life.net_state
	if state == _shown_life_state:
		return
	_shown_life_state = state
	collider.set_deferred("disabled", state != LifeState.ALIVE or not visible)
