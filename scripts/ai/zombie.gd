# Zombie — one pooled zombie body.
#   Host:    perception (sight cone + line of sight at perception_hz; noise via hear()), ZombieBrain decisions,
#            NavigationAgent3D movement, swipe resolution, and hit-capsule history for lag compensation.
#   Clients: render only, interpolated NetClock.INTERP_DELAY behind (same as remote players).
#   All peers: the Body is a CharacterAnimator (D-045) showing one of the enemy's "models" (pick_model: by pool index;
#            retired pre-Mixamo zombies swapped, session 12-11), animated from movement, attacks, death, health drops.
# Pooled by ZombieDirector (street zombies) and LairDirector (placed enemies + bosses, D-055): activate()/deactivate()
# instead of instancing/freeing. Hittable only while active. The enemy type can change per activation: the host
# sets `net_enemy` (replicated) and every peer applies that definition's look (model, scale, tint, boss nameplate).
# Optional definition extras: "ranged" (stops at attack_range and fires a hitscan shot through CombatWorld; swipes
# instead when the target is inside attack_reach), "enrage" (faster + shorter cooldown below a health fraction),
# "bark_prefix" (aggro / enrage / death lines as subtitles), "boss" (group "bosses" for the HUD bar),
# "faction" (D-060: `team`; bodies of another faction are targets like players, so raiders and zombies fight),
# "weapon_slot" (shows that prop, e.g. a raider brute's bat, without the gun animations).
# D-100 open-world types: "armor" (armor_mult(): body shots mostly blocked, head and melee get through - Riot Cop),
# "burst" (the attack is bursting: on its swing or on death it damages players and other bodies around it, then it's
# dead - Bloater), "hearing_mult" + "rush_noise" (hears gunfire farther and runs to it - Runner).
# Safe zones (D-101, SafeZones group "safe_zones"): a body ignores players and noises inside a zone, so a chase ends
# at the edge, and a body that finds itself inside walks back out.
# Scare features (D-114, ZombieScare - only for the enemy IDs in data/tuning/scare.json): `net_style` (replicated
# seed) gives each activation its traits on every peer (stumbler, crawler, screamer, feigner, lurker, stalker,
# flanker, twitchy); `net_pose` (replicated) is NORMAL / DOWN (a feigner lying there) / RISE (getting back up).
# The spotting scream is an RPC (clip + sound + camera shake near it) and calls other zombies nearby through hear().
# Presentation on every peer: Twitch (bone jerks), EyeShine (eyes catching the light at night), a snarl on swings.
# D-139 (zombie team only): ZombieLook varies skin / clothes / grime / wounds per activation from net_style and
# BloodFx (session 12-11) puts the blood where each hit landed; BloodDecals pools it under a body that dies.
# D-140 size (data/tuning/zombie_body.json): the hit capsule follows the model's height_m x scale (`size` = that /
# 1.8 m); the movement collider stays 1.8 m so doorways and the navmesh keep working. Every peer: ZombieGait sways,
# lurches and leans the Body and lands heavy footsteps (pitched by size, capped per second across all zombies),
# CharacterAnimator plays the walk slower for bigger bodies, rags hang off the bones, bones get zombie proportions.
# D-175 hits (zombie_body.json "hit"): every peer - the Body snaps back away from the viewer by the share of max
# health the hit took (less for bigger bodies) and springs forward again past upright (follow-through); host - a hit
# of more than stagger_from of max health staggers it (moves at stagger_speed for up to stagger_max_s / size).
# D-214 the fight, every peer from what it sees: ZombieFight (body.fight) plays one of several strikes whose blow arrives when
# attack_windup ends (it leans into it; a blow that finds nobody in reach carries it too far), HitReact makes the struck
# part give way along the shot (BloodFx notes say where), a stagger plays the clip that steps back. Dying or feigning:
# Corpses.fall() drops the body as a ragdoll thrown by the killing shot (far away or too many: the death clip); when the
# host puts the zombie back in its pool the body stays lying there (Corpses.adopt) and this node wears another one.
# Host: a landed swipe shoves the player back (Player.host_shove) and shakes their camera, both scaled by size.
# D-214 how it moves: host - it works up to its speed and slows down, holds back while turning round and surges and drags
# with its own steps, the average speed unchanged (_with_weight, CharacterAnimator.pace); every peer - ZombieGait leans
# the Body over the standing leg, FootPlant (in CharacterAnimator) keeps the feet where they stand, ZombiePosture gives it
# its own stoop, limp and arms and turns its head to a player it has noticed (_watch).
# Depends on: ZombiePosture, ZombieGait, ZombieBrain, ZombieScare, Twitch, EyeShine, ZombieTypeRules, EnemyDB, CombatRules, CombatWorld, DialogueDB, PositionHistory,
# SnapshotBuffer, NetClock, Health, CharacterAnimator, Sfx, ZombieLook, BloodDecals, BloodFx, ZombieFight, Corpses.
extends CharacterBody3D

const HEIGHT := 1.8
const EYE_HEIGHT := 1.6
const WORLD_MASK := 1
const RETARGET_DISTANCE := 0.75
const RETARGET_SHARE := 0.1  # of the way there: 2 m of your running for one 20 m off
const PATHS_PER_TICK := 3
const REPATH_MS := 400  # at the end of a path, to nearly the same place
const SWIPE_ARC_DEGREES := 100.0
const BURST_COLOR := Color(0.55, 0.75, 0.15, 0.55)

var driver: Node = null   # host, D-218 F: a boss fight that moves this body itself (DetentionFight), host_drive(delta) -> bool
var bare := false         # every peer, D-218 F: no gun animations although the definition says "armed" (he holds a bat, or nothing)
var boss_line := ""       # every peer, D-218 F: the phase, behind the name on the boss bar
static var frozen := false  # host: every zombie holds still (ace replay, D-076; set by AceReplay)
static var _retired := {}  # pick_model: retired model id -> replacement

var team := &"zombies"
var hit_radius := 0.35
var peer_id := 0  # not a player
var display_name := "Zombie"
var def: Dictionary:  # talk-style interface for DialogueDirector.host_bark (subtitle_range)
	get:
		return _def

# Replicated host -> clients.
var net_enemy := "":  # enemy ID (EnemyDB) this body currently is
	set(value):
		if value != net_enemy:
			net_enemy = value
			if is_node_ready() and value != "":
				_apply_def(EnemyDB.get_enemy(value))
var net_active := false
var net_position := Vector3.ZERO
var net_yaw := 0.0
var net_attacking := false
var net_style := 0:  # scare trait seed for this activation (D-114)
	set(value):
		if value != net_style:
			net_style = value
			if is_node_ready() and _scare:
				_scare.set_style(value)
				_apply_scare_look()
			if is_node_ready() and not _look.is_empty():
				ZombieLook.vary(_look, value, _def.get("tint", []))  # D-139
				_apply_posture()  # D-214
var net_pose := 0:  # ZombieScare.Pose
	set(value):
		if value != net_pose:
			net_pose = value
			if is_node_ready() and value == ZombieScare.Pose.RISE:
				_get_up(float(ZombieScare.tuning.feign.rise_s))

var brain: ZombieBrain
var _def: Dictionary
var _clock: NetClock
var _history := PositionHistory.new()
var _snapshots := SnapshotBuffer.new()
var _gravity := 9.8
var _perceive_period := 0.2
var _perceive_timer := 0.0
var _corpse_seconds := 1.0
var _target: Node = null
var _sees_target := false
var _repath_ms := 0
var _noise_todo := false  # heard something, no path to it yet
static var _paths := 0
static var _paths_tick := -1
var _last_seen := Vector3.ZERO
var _heard := false
var _noise_pos := Vector3.ZERO
var _home := Vector3.ZERO
var _wander_wait := 0.0
var _shown_active := false
var _height := HEIGHT
var _enraged := false
var _barked_aggro := false
var _burst_done := false
var _life := 0  # host: bumped on every activation, so a corpse timer from an earlier life can't despawn a reused body
var _combat: Node
var _dialogue: Node
var _plate: Label3D
var _safe: Node
var _scare: ZombieScare  # null for enemy IDs without scare traits
var _twitch: Twitch
var _eyes: Node3D
var _eyes_skel: Skeleton3D
var _was_attacking := false
var _face_dir := Vector3.ZERO  # host: face this way this step (scare holds), ZERO = by movement
var _look: Array[MeshInstance3D] = []  # D-139 meshes ZombieLook dressed ([] = not a zombie-team look)
var size := 1.0  # D-140 standing height / ref_height_m
var _gait := ZombieGait.new()
var _posture := ZombiePosture.new()  # D-214 stoop, head, arms, limp of this one
var _watch_in := randf() * 0.25
var _go := 0.0  # D-214 host: m/s it has worked up to
static var _step_window_ms := 0  # D-140 footfalls heard in the current quarter second, across all zombies
static var _steps_in_window := 0
var _last_hp := -1.0  # D-139 health last frame (blood on a drop)
var _noted: Array = []     # D-214 the shot this hit came from: [point, direction, kind] ([] = unknown)
var _fell := false         # lying: the ragdoll / death clip has been started
var _swung := false        # net_attacking last step, for the strikes
var _was_at := Vector3.INF
var _going := Vector3.ZERO # how it has been moving, as this peer sees it
var _extra := {}           # what set_model was given (a swapped-in body needs the same)
var _stagger_left := 0.0   # host: seconds of stagger left

@onready var nav: NavigationAgent3D = $Nav
@onready var health: Health = $Health
@onready var collider: CollisionShape3D = $Collider
@onready var body: CharacterAnimator = $Body
@onready var sync: MultiplayerSynchronizer = $Sync


func _ready() -> void:
	_clock = get_tree().get_first_node_in_group("net_clock")
	_combat = get_tree().get_first_node_in_group("combat_world")
	_dialogue = get_tree().get_first_node_in_group("dialogue")
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	sync.synchronized.connect(_on_snapshot)
	health.died.connect(_on_died)
	health.downed.connect(_on_downed)
	_apply_active(false)
	if net_enemy != "" and _def.is_empty():
		_apply_def(EnemyDB.get_enemy(net_enemy))


# Called by ZombieDirector right after add_child, on every peer.
func setup(enemy_def: Dictionary, perception_hz: float, corpse_seconds: float) -> void:
	_perceive_period = 1.0 / maxf(perception_hz, 0.1)
	_corpse_seconds = corpse_seconds
	if enemy_def != _def:  # _ready may already have applied it from a preset net_enemy
		_apply_def(enemy_def)


# Every peer: become this enemy definition (stats on the host, look everywhere).
func _apply_def(enemy_def: Dictionary) -> void:
	if enemy_def.is_empty():
		return
	_def = enemy_def
	brain = ZombieBrain.new(enemy_def)
	health.max_health = enemy_def.max_health
	display_name = str(enemy_def.name)
	team = StringName(str(enemy_def.get("faction", "zombies")))
	_scare = ZombieScare.make(net_enemy)
	if _scare:
		_scare.set_style(net_style)
	var s := float(enemy_def.get("scale", 1.0))
	_height = HEIGHT * s
	hit_radius = 0.35 * s
	var bt := body_tuning()
	_extra = {"extra_gear": bt.presence.rags_mixamo + bt.presence.rags_kit} if team == &"zombies" else {}
	var model := pick_model(enemy_def, str(name).to_int())
	_wear(enemy_def, s, model != "" and body.set_model(model, false, _extra))
	var boss := bool(enemy_def.get("boss", false))
	if boss and _plate == null:
		_plate = Label3D.new()
		_plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_plate.pixel_size = 0.005
		_plate.font_size = 48
		_plate.outline_size = 10
		_plate.modulate = Color(1.0, 0.45, 0.35)
		add_child(_plate)
	if _plate:
		_plate.visible = boss
		_plate.text = display_name
		_plate.position = Vector3(0, _height + 0.4, 0)


# The Body as it stands now becomes this enemy's: size, proportions, weapon, look (D-214: also a swapped-in body).
func _wear(enemy_def: Dictionary, s: float, has_model: bool) -> void:
	var bt := body_tuning()
	var zombie_look := team == &"zombies"
	body.scale = Vector3.ONE * s
	if has_model:
		_height = body.height_m() * s  # D-140 the hit capsule matches the model as drawn
		size = _height / float(bt.ref_height_m)
		hit_radius = 0.35 * size * float(enemy_def.get("hit_width", 1.0))
		if zombie_look:
			body.stride_mult = size
			body.set_proportions(bt.proportions)
		body.fight = ZombieFight.make(body, bt)
		body.hit_clip_s = 0.0 if body.fight else 0.35  # small hits are springs, big ones call stagger()
		var slot := int(enemy_def.get("weapon_slot", 0 if bool(enemy_def.get("armed", false)) else -1))
		if slot >= 0:
			body.set_weapon_slot(slot)
		_look.clear()
		if team == &"zombies":  # D-139
			_look = ZombieLook.dress(body)
			ZombieLook.vary(_look, net_style, enemy_def.get("tint", []))
		_apply_posture()  # D-214
		if enemy_def.has("tint") and not zombie_look:  # D-212 zombies are dyed by ZombieLook, no film over the skin
			var t: Array = enemy_def.tint
			var overlay := StandardMaterial3D.new()
			overlay.albedo_color = Color(t[0], t[1], t[2], t[3])
			overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
				mi.material_overlay = overlay
		_apply_scare_look()


static func body_tuning() -> Dictionary:
	return ZombieGait.tuning()


# Session 12-11: the one place a body's model is picked, for every spawn path (ZombieDirector, LairDirector and the
# encounters that use its markers): the definition's "models" by pool index; for the zombie team, a retired
# pre-Mixamo model (data/tuning/zombies.json "retired_models") is swapped for its Mixamo replacement.
static func pick_model(enemy_def: Dictionary, index: int) -> String:
	var models: Array = enemy_def.get("models", [])
	if models.is_empty():
		return ""
	var id := str(models[index % models.size()])
	if str(enemy_def.get("faction", "zombies")) == "zombies":
		if _retired.is_empty():
			_retired = DataLoader.load_json("res://data/tuning/zombies.json").get("retired_models", {"": ""})
		id = str(_retired.get(id, id))
	return id


# --- host: pool lifecycle --------------------------------------------------------

func activate(pos: Vector3, yaw := 0.0) -> void:
	global_position = pos
	rotation.y = yaw
	_home = pos
	velocity = Vector3.ZERO
	_go = 0.0
	health.reset()
	brain.reset()
	_enraged = false
	_barked_aggro = false
	_burst_done = false
	_life += 1
	health.down_once = false
	net_pose = ZombieScare.Pose.NORMAL
	net_style = randi() & 0x7fffffff
	_snapshots.clear()
	_history.clear()  # else rewound shots could still hit where this pooled body stood last time
	_target = null
	_sees_target = false
	_heard = false
	_perceive_timer = randf() * _perceive_period  # stagger perception across zombies
	_wander_wait = randf() * float(_def.wander_pause)
	nav.target_position = pos
	net_position = pos
	net_yaw = rotation.y
	net_attacking = false
	net_active = true
	add_to_group("hittable")
	if bool(_def.get("boss", false)):
		add_to_group("bosses")
	_apply_active(true)
	if _scare:
		_scare.host_activate(self)


func deactivate() -> void:
	driver = null  # D-218 F
	net_active = false
	net_attacking = false
	remove_from_group("hittable")
	if is_in_group("bosses"):
		remove_from_group("bosses")
	_apply_active(false)


func hear(pos: Vector3) -> void:
	if not net_active or health.is_dead():
		return
	if brain.state == ZombieBrain.State.CHASE or brain.state == ZombieBrain.State.ATTACK:
		return
	if _safe == null:
		_safe = get_tree().get_first_node_in_group("safe_zones")  # Main adds it after the pools are built
	if _safe and _safe.contains(pos):
		return
	_noise_pos = pos
	_heard = true


# Share of a hit that gets through this body's armor (1 = no armor). hit_frac: 0 feet .. 1 top of the head.
func armor_mult(hit_frac: float, melee: bool) -> float:
	return ZombieTypeRules.armor_mult(_def.get("armor", {}), hit_frac, melee)


# Noise radius multiplier for this type (Runners hear gunfire from farther away).
func hearing_mult() -> float:
	return float(_def.get("hearing_mult", 1.0))


func hit_capsule_at(tick: float) -> Vector4:
	var s := _history.sample(tick)
	if s.w < 0.0:
		return Vector4(global_position.x, global_position.y, global_position.z, _hit_height())
	return s


# Standing height, or lower for a crawler / a body lying down.
func _hit_height() -> float:
	return _scare.height(_height, net_pose) if _scare else _height


func has_scare() -> bool:
	return _scare != null


# --- per tick --------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		if net_active and not health.is_dead() and not frozen:
			_host_step(delta)
	elif net_active and not _snapshots.is_empty():
		var s := _snapshots.sample(Time.get_ticks_msec() / 1000.0 - NetClock.INTERP_DELAY)
		global_position = Vector3(s.x, s.y, s.z)
		rotation.y = s.w
	_update_visuals(delta)


func _host_step(delta: float) -> void:
	if driver != null and driver.host_drive(delta):  # D-218 F
		_host_record()
		return
	_perceive_timer -= delta
	if _perceive_timer <= 0.0:
		_perceive_timer += _perceive_period
		_perceive()

	var target_ok := _sees_target and is_instance_valid(_target)
	var target_dist := global_position.distance_to(_target.global_position) if target_ok else INF
	var heard_now := _heard
	_heard = false
	brain.tick(delta, target_ok, target_dist, heard_now, nav.is_navigation_finished())

	var enrage: Dictionary = _def.get("enrage", {})
	if not _enraged and not enrage.is_empty() and health.current <= health.max_health * float(enrage.get("below", 0.0)):
		_enraged = true
		brain.cooldown_mult = float(enrage.get("cooldown_mult", 1.0))
		_bark("enrage")
	if not _barked_aggro and brain.state == ZombieBrain.State.CHASE:
		_barked_aggro = true
		_bark("aggro")

	var mult := _scare.host_step(self, delta, target_ok, target_dist) if _scare else 1.0
	var busy := _scare != null and _scare.busy(net_pose)
	_face_dir = Vector3.ZERO
	if mult == 0.0 and net_pose == ZombieScare.Pose.NORMAL:
		if target_ok:
			_face_dir = _target.global_position - global_position  # screaming, stalking, lurking: watch you
		elif _scare and _scare.lurking:
			_face_dir = _scare.lurk_face
	var speed := float(_def.walk_speed) * mult
	match brain.state:
		ZombieBrain.State.CHASE:
			speed = float(_def.chase_speed) * (float(enrage.get("speed_mult", 1.0)) if _enraged else 1.0) * mult
			if target_ok and _scare:
				_set_destination(_scare.chase_point(self, _target, target_dist))
			else:
				_set_destination(_target.global_position if target_ok else _last_seen)
		ZombieBrain.State.INVESTIGATE:
			if bool(_def.get("rush_noise", false)):
				speed = float(_def.chase_speed) * mult
			_noise_todo = _noise_todo or heard_now
			if _noise_todo:
				_noise_todo = not _set_destination(_noise_pos)
		ZombieBrain.State.WANDER:
			if _scare and _scare.lurking:
				pass  # waiting at its wall
			elif nav.is_navigation_finished():
				_wander_wait -= delta
				if _wander_wait <= 0.0:
					if _set_destination(_random_wander_point()):
						_wander_wait = float(_def.wander_pause)
		ZombieBrain.State.ATTACK:
			speed = 0.0

	if brain.attack_landed and not busy:
		if _def.has("burst"):
			_burst()
			return
		if _def.has("ranged") and target_dist > float(_def.attack_reach):
			_resolve_shot()
		else:
			_resolve_swipe()
	_move(delta, speed)

	_host_record()
	net_attacking = brain.state == ZombieBrain.State.ATTACK


func _host_record() -> void:
	_history.record(_clock.tick, global_position, _hit_height())
	net_position = global_position
	net_yaw = rotation.y


func _perceive() -> void:
	if _safe == null:
		_safe = get_tree().get_first_node_in_group("safe_zones")
	if _safe and _safe.contains(global_position):  # wandered or was carried into a safe zone: walk back out
		_home = _safe.exit_point(global_position)
		brain.reset()
		_sees_target = false
		_set_destination(_home)
		return
	var eye := global_position + Vector3.UP * EYE_HEIGHT
	var forward := -global_basis.z
	var half_fov := deg_to_rad(float(_def.sight_fov_degrees)) * 0.5
	var close := float(_def.close_sense_range)
	var best: Node = null
	var best_dist := float(_def.sight_range)
	var space := get_world_3d().direct_space_state
	for group: StringName in [&"players", &"hittable"]:
		for p in get_tree().get_nodes_in_group(group):
			if p == self or p.health.is_dead():
				continue
			if group == &"hittable" and not ("net_enemy" in p and p.team != team):
				continue  # players were checked above; other enemy bodies only when they're another faction
			if group == &"players" and _safe and _safe.contains(p.global_position):
				continue  # nobody gets chased into a safe zone
			var to: Vector3 = p.global_position - global_position
			to.y = 0.0
			var d := to.length()
			if d > best_dist:
				continue
			if d > close and forward.angle_to(to) > half_fov:
				continue
			var their_eye: Vector3 = p.eye_position() if p.has_method("eye_position") else p.global_position + Vector3.UP * EYE_HEIGHT
			var query := PhysicsRayQueryParameters3D.create(eye, their_eye, WORLD_MASK)
			if not space.intersect_ray(query).is_empty():
				continue
			best = p
			best_dist = d
	_sees_target = best != null
	if best:
		_target = best
		_last_seen = best.global_position


func _resolve_swipe() -> void:
	if not is_instance_valid(_target) or _target.health.is_dead():
		return
	var eye := global_position + Vector3.UP * EYE_HEIGHT
	if CombatRules.melee_hits_capsule(eye, -global_basis.z, float(_def.attack_reach), SWIPE_ARC_DEGREES,
			_target.global_position, _target.hit_radius, HEIGHT):
		_target.health.apply_damage(float(_def.attack_damage), peer_id)
		if _target.has_method("host_shove") and float(_def.attack_damage) > 0.0:  # D-140
			var a: Dictionary = body_tuning().attack
			var away: Vector3 = _target.global_position - global_position
			away.y = 0.0
			_target.host_shove(away.normalized() * float(a.push_mps) * size, float(a.shake) * size)


# Ranged enemies: one hitscan shot at the target's chest with some spread, through CombatWorld (tracer, noise,
# walls block it, never hits other zombies).
func _resolve_shot() -> void:
	if not is_instance_valid(_target) or _target.health.is_dead() or _combat == null:
		return
	var r: Dictionary = _def.ranged
	var eye := global_position + Vector3.UP * EYE_HEIGHT * (_height / HEIGHT)
	var dir: Vector3 = (_target.global_position + Vector3.UP * 1.0 - eye).normalized()
	var spread := tan(deg_to_rad(float(r.get("spread_degrees", 3.0))))
	dir = (dir + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	_combat.host_fire(self, r, eye, dir, float(_clock.tick), false)


# Host: a boss line as a subtitle for players nearby (lines: DialogueDB barks "<bark_prefix><context>").
func _bark(context: String) -> void:
	if not _def.has("bark_prefix") or _dialogue == null:
		return
	var lines := DialogueDB.barks(str(_def.bark_prefix) + context)
	if not lines.is_empty():
		_dialogue.host_bark(self, str(lines[randi() % lines.size()]))


func _move(delta: float, speed: float) -> void:
	if _stagger_left > 0.0:  # D-175 host: a heavy hit staggers it
		_stagger_left -= delta
		speed *= float(body_tuning().hit.stagger_speed)
	var horizontal := Vector3.ZERO
	var face := Vector3.ZERO
	if speed > 0.0 and not nav.is_navigation_finished():
		var to := NavStep.to_next(nav, global_position)
		if to.length_squared() > 0.0001:
			horizontal = to.normalized() * speed
			face = horizontal
	if brain.state == ZombieBrain.State.ATTACK and is_instance_valid(_target):
		face = _target.global_position - global_position
		face.y = 0.0
	elif _face_dir != Vector3.ZERO:
		face = Vector3(_face_dir.x, 0.0, _face_dir.z)
	horizontal = _with_weight(horizontal, face, delta)  # D-214
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	if face.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(-face.x, -face.z), float(_def.turn_speed) * delta)


# D-214 host: works up to its speed and comes down from it, holds back while it is still turning round, and moves with its
# own steps - faster and slower within a step, the same speed on average (CharacterAnimator.pace).
func _with_weight(want: Vector3, face: Vector3, delta: float) -> Vector3:
	var g: Dictionary = body_tuning().gait
	var speed := want.length()
	if speed > 0.01 and face.length_squared() > 0.0001:
		var away := absf(rad_to_deg((-global_basis.z).signed_angle_to(face, Vector3.UP)))
		if away > float(g.turn_slow_deg):
			speed *= float(g.turn_slow)
	var top := maxf(speed, float(_def.walk_speed))
	_go = move_toward(_go, speed, delta * maxf(top, _go) / float(g.speed_up_s if speed > _go else g.slow_down_s))
	var along := want.normalized() if want.length_squared() > 0.0001 else Vector3(velocity.x, 0.0, velocity.z).normalized()
	var pulse := body.pace(float(g.surge)) if not _look.is_empty() else 1.0
	return along * _go * pulse


# A new path costs about 0.85 ms (D-214). So: the further away, the more the goal has to move before it asks again; at the
# end of its path (crowding round you, you are out of reach) only now and then; and all zombies together a few per tick.
# False = not this tick, ask again. must: never put off, for a goal that is set only once.
func _set_destination(pos: Vector3, must := false) -> bool:
	var now := Time.get_ticks_msec()
	if not must:
		var far := maxf(RETARGET_DISTANCE, global_position.distance_to(pos) * RETARGET_SHARE)
		if nav.target_position.distance_to(pos) <= far and (now < _repath_ms or not nav.is_navigation_finished()):
			return true
		if _paths_tick != Engine.get_physics_frames():
			_paths_tick = Engine.get_physics_frames()
			_paths = 0
		if _paths >= PATHS_PER_TICK:
			return false
	_paths += 1
	nav.target_position = pos
	_repath_ms = now + REPATH_MS + randi() % 200
	return true


func _random_wander_point() -> Vector3:
	var r := float(_def.wander_radius)
	var p := _home + Vector3(randf_range(-r, r), 0.0, randf_range(-r, r))
	if _safe and _safe.contains(p):
		p = _home
	return NavigationServer3D.map_get_closest_point(nav.get_navigation_map(), p)


# Host: a Bloater bursts - damage falls off with distance for every living player and body around it (zombies and
# raiders too), then it is dead. Runs once per activation, on its own swing or on its death (deferred, so a chain of
# bursts doesn't recurse inside Health.died).
func _burst() -> void:
	if _burst_done or not net_active:
		return
	_burst_done = true
	var b: Dictionary = _def.burst
	var centre := global_position + Vector3.UP * 0.9
	var seen := {}
	for group: StringName in [&"players", &"hittable"]:
		for t in get_tree().get_nodes_in_group(group):
			if t == self or seen.has(t) or t.health.is_dead():
				continue
			seen[t] = true
			var dmg := ZombieTypeRules.burst_damage(b, (t.global_position + Vector3.UP * 0.9).distance_to(centre))
			if dmg > 0.0:
				t.health.apply_damage(dmg, peer_id)
	_fx_burst.rpc(centre, float(b.radius_m))
	if not health.is_dead():
		health.apply_damage(health.current, peer_id)


@rpc("authority", "call_local", "unreliable")
func _fx_burst(at: Vector3, radius: float) -> void:
	Sfx.play_at("zombie_burst", at)
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = BURST_COLOR
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = mat
	mi.mesh = sphere
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * 0.3
	var lying := get_tree().get_first_node_in_group("corpses") as Corpses
	if lying:
		lying.blast(at, radius)
	PlantReactor.blast(at, radius)  # D-219 G
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * radius * 0.8, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.6)
	tw.chain().tween_callback(mi.queue_free)


# Host: the spotting scream - everyone near sees and hears it, and zombies within call_radius_m come running.
func host_scream() -> void:
	_fx_scream.rpc(global_position + Vector3.UP * _hit_height() * 0.85)
	var to: Vector3 = _target.global_position if is_instance_valid(_target) else global_position
	var r := float(ZombieScare.tuning.scream.call_radius_m)
	for n in get_tree().get_nodes_in_group("hittable"):
		if n != self and "net_enemy" in n and n.team == team and n.net_active \
				and n.global_position.distance_squared_to(global_position) < r * r:
			n.hear(to)


@rpc("authority", "call_local", "unreliable")
func _fx_scream(at: Vector3) -> void:
	body.one_shot("scream", float(ZombieScare.tuning.scream.seconds))
	Sfx.play_at("zombie_scream", at)
	var dread := get_tree().get_first_node_in_group("dread")
	if dread:
		dread.heard_scream(at)


func _on_downed() -> void:
	net_attacking = false
	if multiplayer.is_server() and _scare:
		_scare.host_downed(self)


func _on_died(_attacker_peer: int) -> void:
	net_attacking = false
	if multiplayer.is_server():
		if _def.has("burst") and not _burst_done:
			_burst.call_deferred()
		_bark("death")
		get_tree().create_timer(_corpse_seconds).timeout.connect(_corpse_gone.bind(_life))


func _corpse_gone(life: int) -> void:
	if life == _life:
		deactivate()


# --- visuals (all peers) -----------------------------------------------------------

func _on_snapshot() -> void:
	if net_active:
		_snapshots.push(Time.get_ticks_msec() / 1000.0, net_position, net_yaw)


func _update_visuals(delta: float) -> void:
	if net_active != _shown_active:
		if net_active and not multiplayer.is_server():
			_snapshots.clear()
			global_position = net_position
			rotation.y = net_yaw
		_apply_active(net_active)
		if net_active:  # D-139 a fresh body: no blood yet
			_fresh()
	if net_active:
		var down := health.is_dead() or net_pose == ZombieScare.Pose.DOWN
		if _fell and not down:  # a client that never saw it put back in the pool in between (D-214)
			_leave_corpse()
			_fresh()
		var frac := (_last_hp - health.current) / maxf(health.max_health, 1.0)
		_noted = []
		if frac > 0.00001:
			var bf := BloodFx.of(get_tree())
			_noted = bf.hit_on(global_position, _hit_height(), hit_radius + 0.25) if bf else []
			_hurt_fx(down, frac)
		if down and not _fell:
			_fall(frac)
		elif not down and _was_at != Vector3.INF and delta > 0.0:
			_going = _going.lerp((global_position - _was_at) / delta, 0.3)
		_was_at = global_position
		_apply_gait(delta, down)
		if body.limp < 1.0 and body.fight:
			_apply_fight(delta)  # the lean comes before the clip and the feet
		_watch(delta, down)
		body.update(delta, net_attacking and not _strikes(), down, health.current, bool(_def.get("armed", false)) and not bare)
		if frac > 0.00001:
			_hit_react(frac)
		_last_hp = health.current
		if _scare:
			_scare_visuals(delta, down)


# D-140 / D-214 all peers: weight on the Body (over the standing leg, dips, surge, turn lean, stop kick, hips behind a
# turn) and heavy footfalls, zombie team only.
func _apply_gait(delta: float, down: bool) -> void:
	if _look.is_empty():
		body.rotation = Vector3.ZERO  # D-214 F: _apply_fight adds its lean each step
		return
	if down or net_pose != ZombieScare.Pose.NORMAL or body.limp >= 1.0 or (_scare and bool(_scare.roles.get("crawler", false))):
		body.rotation = Vector3.ZERO
		body.position = Vector3.ZERO
		return
	var bt := body_tuning()
	if _gait.step(delta, body._speed, rotation.y, size, bt.gait, body, _posture.limp_side, _posture.limp, _posture.phase):
		_footfall(bt.sound)
	var firm := 1.0 - body.limp
	body.rotation = Vector3(-_gait.pitch, _gait.hips_yaw, -_gait.roll) * firm
	body.position = Vector3(0.0, _gait.bob * firm, 0.0)


# D-214 all peers: this body's own habits (ZombiePosture) from its style seed.
func _apply_posture() -> void:
	var skel := body.skeleton()
	body.body_pose = null
	if skel == null or _look.is_empty() or str(body._def.get("anim_set", "")) != "mixamo_zombie":
		return
	var bt := body_tuning()
	_posture.setup(skel, body, net_style, bt.posture)
	if _posture.valid and not (_scare and bool(_scare.roles.get("crawler", false))):
		body.body_pose = _posture
	body.idle_rate = _posture.idle_rate
	body.stance = _posture.stance
	for i in 2:
		var bad := _posture.limp if i == _posture.limp_side else 0.0
		body.foot_lift[i] = lerpf(1.0, float(bt.gait.limp_lift), bad)
		body.foot_splay[i] = deg_to_rad(float(bt.gait.limp_splay_deg)) * bad * (1.0 if i == 0 else -1.0)
	body._plant = null  # made again with these feet


# D-214 all peers: who the head follows - the nearest player it has noticed, by what every peer can see (it runs, it
# attacks, or they are right by it), so a look never gives away more than its walk does. Four times a second.
func _watch(delta: float, down: bool) -> void:
	if body.body_pose == null:
		return
	_posture.brisk = body._current == "jog"
	_posture.standing = body._current.begins_with("idle")
	_watch_in -= delta
	if _watch_in > 0.0:
		return
	_watch_in = 0.25
	var p: Dictionary = body_tuning().posture
	var best: Node3D = null
	var d := 30.0
	if not down:
		for n: Node3D in get_tree().get_nodes_in_group("players"):
			var dn := n.global_position.distance_to(global_position)
			if dn < d and not n.health.is_dead():
				best = n
				d = dn
	var hunting := net_attacking or body._cruise > float(_def.walk_speed) * float(p.notice_speed)
	_posture.watch = best != null and (hunting or d < float(p.notice_m)) and not (_safe and _safe.contains(best.global_position))
	_posture.reach = _posture.watch and hunting and d < float(p.reach_m) and not net_attacking
	_posture.dist = d
	if best:
		_posture.watch_at = best.global_position + Vector3.UP * EYE_HEIGHT


func _footfall(sd: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > float(sd.step_m) * float(sd.step_m):
		return
	var now := Time.get_ticks_msec()
	if now - _step_window_ms > 250:
		_step_window_ms = now
		_steps_in_window = 0
	if _steps_in_window >= int(float(sd.max_steps_per_s) * 0.25):
		return
	_steps_in_window += 1
	Sfx.play_at("zombie_step", global_position, pow(1.0 / size, float(sd.step_pitch_exp)), (size - 1.0) * float(sd.step_db_per_size))


# --- the fight, all peers (D-214) ------------------------------------------------------------------------------------

func _strikes() -> bool:
	return body.fight != null and not _look.is_empty() and not (_scare and _scare.is_crawler()) and body.fight.has("slam")


# The struck part gives way along the shot; host: a big enough hit staggers it (D-175).
func _hit_react(frac: float) -> void:
	var ht: Dictionary = body_tuning().hit
	if health.is_dead() or net_pose != ZombieScare.Pose.NORMAL:
		return
	var big := frac >= float(ht.stagger_from)
	if body.fight:
		var at := global_position + Vector3.UP * _hit_height() * 0.7
		var dir := _away()
		if not _noted.is_empty():
			at = _noted[0]
			dir = _noted[1]
		body.fight.hit(at, dir, frac, str(_noted[2]) if not _noted.is_empty() else "other", size)
		if big and not net_attacking and not (_scare and _scare.is_crawler()):
			body.stagger(float(ht.clip_s), float(ht.clip_from_s))
	if multiplayer.is_server() and big:
		_stagger_left = maxf(_stagger_left, minf(frac * float(ht.stagger_s_per_frac), float(ht.stagger_max_s)) / size)


# Away from this peer's camera (a hit without a noted shot).
func _away() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var away := global_position - cam.global_position if cam else global_basis.z
	away.y = 0.0
	return away.normalized() if away.length_squared() > 0.0001 else global_basis.z


# It dies, or a feigner drops (they fall alike): a ragdoll thrown by what hit it, else the death clip.
func _fall(frac: float) -> void:
	_fell = true
	var c := Corpses.of(get_tree())
	if c == null:
		return
	if health.is_dead():
		c.want(body._model_id, _extra)
	var h := _hit_height()
	var at := global_position + Vector3.UP * h * 0.7
	var dir := _away()
	var kind := "other"
	if _def.has("burst") and health.is_dead():
		kind = "burst"
		dir = (dir * 0.4 + Vector3.UP).normalized()
	elif not _noted.is_empty():
		at = _noted[0]
		dir = _noted[1]
		kind = str(_noted[2])
	var head := (at.y - global_position.y) / maxf(h, 0.01) >= float(ZombieLook.data().hit_wounds.get("head_from", 0.84))
	c.fall(body, _height, _going, at, dir, kind, clampf(frac, 0.0, 1.0), head and kind == "shot")


# A feigner gets back up from however it fell.
func _get_up(seconds: float) -> void:
	if body.limp >= 1.0:
		var c := Corpses.of(get_tree())
		if c:
			c.let_go(body)
		body.limp = 0.0
		body.position = Vector3.ZERO
		body.rotation = Vector3.ZERO
		if body.fight:
			body.fight.reset()
			body.fight.rise(seconds)
	_fell = false
	body.one_shot("stand_up", seconds)


# Strikes that arrive with the host's blow, and everything ZombieFight lays over the whole Body.
func _apply_fight(delta: float) -> void:
	var f := body.fight
	if net_attacking and not _swung and _strikes():
		var reach := _nearest_player()
		f.strike(float(_def.attack_windup), body_tuning().attack.ranged if _def.has("ranged") and reach > float(_def.attack_reach) else [])
	_swung = net_attacking
	if f.contact:  # set by the clip step before this one
		f.contact = false
		Sfx.play_at(str(body_tuning().attack.swipe_event), global_position + Vector3.UP * _hit_height() * 0.7, 1.0 / size)
		if not _def.has("ranged") and _nearest_player() > float(_def.attack_reach) + 0.35:
			f.miss()
	body.transform = f.root(delta, size) * body.transform


func _nearest_player() -> float:
	var best := INF
	for p: Node in get_tree().get_nodes_in_group("players"):
		if not p.health.is_dead():
			var d: Vector3 = p.global_position - global_position
			best = minf(best, Vector2(d.x, d.z).length())
	return best


# This activation starts clean.
func _fresh() -> void:
	_gait.reset()
	_last_hp = health.max_health
	_fell = false
	_going = Vector3.ZERO
	_was_at = Vector3.INF
	if body.limp > 0.0:
		body.rouse()
	elif body.fight:
		body.fight.reset()
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	Corpses.of(get_tree())  # made here, not at the first death
	var bf := BloodFx.of(get_tree())  # session 12-11: last activation's wounds go
	if bf:
		bf.clear_for(self)


# The dead body stays where it lies (Corpses) and this pooled zombie wears another one of the same model.
func _leave_corpse() -> void:
	var c := Corpses.of(get_tree())
	var cam := get_viewport().get_camera_3d()
	if c == null or body._model_id == "" or (cam and cam.global_position.distance_to(global_position) > float(BodyRig.tuning().corpses.gone_m)):
		return
	if _eyes:  # the glints go with the living
		_eyes.get_parent().queue_free()
	_eyes = null
	_eyes_skel = null
	var bf := BloodFx.of(get_tree())
	if bf:
		bf.move_to(self, body)
	var slot := body.get_index()
	var s := body.scale.x
	body = c.adopt(body, _extra)
	add_child(body)
	body.name = "Body"
	move_child(body, slot)
	_wear(_def, s, true)


# D-139 / session 12-11 all peers: blood where the hit landed (BloodFx: a wound on the bone there that dries darker,
# a droplet spray along the shot, drips, splats on the ground and the wall behind), heavier for headshots and big hits;
# a pool under it when it drops (a feigner too, or it would give itself away). `frac` = share of max health the hit took. Zombie team only.
func _hurt_fx(dead: bool, frac: float) -> void:
	if _look.is_empty():
		return
	var feet := global_position + Vector3.UP * 0.05
	if dead:
		var bd := BloodDecals.of(get_tree())
		if bd:
			var dt: Dictionary = ZombieLook.data().decals
			bd.splat(feet, Vector3.UP, randf_range(float(dt.death_size_m[0]), float(dt.death_size_m[1])))
	var bf := BloodFx.of(get_tree())
	if bf == null:
		return
	var h := _hit_height()
	var at := global_position + Vector3.UP * h * 0.65
	var dir := Vector3.ZERO
	if not _noted.is_empty():
		at = _noted[0]
		dir = _noted[1]
	var head := (at.y - global_position.y) / maxf(h, 0.01) >= float(ZombieLook.data().hit_wounds.get("head_from", 0.84))
	bf.hit(self, body._skeleton, at, dir, clampf(frac, 0.0, 1.0), head, feet)


# All peers: the stumble / crawl look, twitchy bones and night eyes for this activation's traits.
func _apply_scare_look() -> void:
	if _scare == null:
		body.clip_remap.clear()
		body.unhide_bones()
		_twitch = null
		_eyes = null
		_eyes_skel = null
		return
	_scare.apply_look(body)
	var skel := body.skeleton()
	_twitch = Twitch.make(skel, ZombieScare.tuning.twitch) if skel and bool(_scare.roles.get("twitchy", false)) else null
	if skel != _eyes_skel:  # a new model: its eyes go on the new head (the old ones were freed with the old model)
		_eyes_skel = skel
		_eyes = EyeShine.attach(skel, ZombieScare.tuning.eyes, pick_model(_def, str(name).to_int())) if skel else null


func _scare_visuals(delta: float, down: bool) -> void:
	if net_attacking and not _was_attacking:
		Sfx.play_at("zombie_attack", global_position + Vector3.UP * _hit_height() * 0.8)
	_was_attacking = net_attacking
	if _eyes:
		_eyes.visible = not down
	if _twitch and body.advanced and not down and not net_attacking:
		var cam := get_viewport().get_camera_3d()
		if cam and cam.global_position.distance_squared_to(global_position) < _twitch.range_sq:
			_twitch.apply(body.skeleton(), delta)


func _apply_active(on: bool) -> void:
	if not on and _shown_active and _fell and health.is_dead():
		_leave_corpse()  # D-214
	_shown_active = on
	if not on:  # D-218 F: the next enemy in this body is not in that fight
		bare = false
		boss_line = ""
	visible = on
	if on and bool(_def.get("boss", false)):  # D-218 F: on every peer, or only the host has a boss bar
		add_to_group("bosses")
	elif is_in_group("bosses"):
		remove_from_group("bosses")
	collider.set_deferred("disabled", not on)
