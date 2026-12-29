# Player — one co-op player body.
#   Host:          simulates every player from their intents on the fixed physics tick (authoritative),
#                  runs their weapons (WeaponHolder.host_step) and records their hit capsule history.
#   Owning client: makes an intent (move, look, buttons) each tick, predicts its own movement, and works off the host's
#                  correction using the acknowledged intent number, a little per tick (D-221: small errors stay, only big ones jump).
#   Other clients: show this player at NetClock.view_tick().
# D-221 (data/net/sync.json): intents go out as one small packet every second tick that repeats the last six, so a lost packet
# costs nothing; the host keeps a few ticks in hand (_lead) and plays one per tick, so a friend's body walks evenly on his screen.
# What moves (net_position, net_yaw ...) travels in NetState's packets (PlayerWire -> on_state); the child synchronizer ("Sync")
# only sends what changes now and then (Health:current, Weapons:net_* ...).
# Hittable interface: health, team, hit_radius, hit_capsule_at(tick).
# Also: carries an InventoryHolder (overweight slows movement, D-021) and, for the local player, finds the
# loot container under the crosshair (10x/sec) and opens it on E. Hunger/thirst live in "Needs" (low = no
# sprint) and timed item use in "ItemUse" (D-046); the host ticks both. Water (D-047): a ray against the water
# surface colliders (layer 32) gives the depth at the feet; wading slows, swimming floats (no sprint, no firing).
# Colour (D-092): net_color picks this player's PlayerColors colour on maps and scorecards.
# Name + look (D-081, D-096): net_name / net_look are the character's name and creator look in this world (host sets
# them from the save, then from the owner's CharacterCreator on every load-in via submit_look); other players see
# the name on a NameTag and the look on this body.
# Motorcycle (D-083): while "Bike" (BikeRider) is mounted, _simulate hands the intent (plus the gear the rider picked,
# sent with every intent) to it, the mouse orbits its camera, fire / reload / weapon swaps are off.
# Gear (D-087): keys 1 / 2 / 3 pick gun1 / gun2 / melee (WeaponHolder reads them from the equipped gear; empty =
# fists); right mouse zooms with guns that have a zoom (scopes); equipped armor sets health.resist and wears when it
# blocks damage.
# Tornado (D-224): Tornado.active.push_on(self) is the wind on this body, asked by the host and by the owner's prediction alike.
# Unstick (D-091): the host puts a player who has been falling for fall_rescue_seconds back where they last stood
# (only a hole in the map is that deep), and the pause menu's "Respawn at bunker" (request_respawn_bunker) puts the
# owner back at their spawn.
# Fall damage (D-220): the host hurts whoever lands faster than a 5 m drop gives (MovementRules.fall_damage).
# Camera bob (D-208): HeadBob moves the local camera a little per step while on foot.
# Futsal (D-226): in a FutsalMatch every intent goes to FutsalMatch.drive(), which moves this body by the futsal rules (host and owner alike); the futsal keys
# travel as intent flags (SportInput.futsal_flags) and FutsalFigure shows the body, third person for its owner too.
# Ladders (D-219): E on a Ladder sets _want_ladder, sent with every intent as FLAG_LADDER; LadderClimb moves the body on the host and in the owner's
# prediction, hands and feet are LadderPose's (net_climbing tells the others). No shooting while climbing.
# Depends on: LadderClimb, Ladder, LadderPose, MovementRules, CombatRules, CarryRules, DataLoader, NetClock, Health, WeaponHolder, LifeState,
#             InventoryHolder, Viewmodel, CharacterAnimator (Body: other players see an animated survivor model,
#             D-045), data/tuning/player_movement.json, combat.json, inventory.json, data/art/character_models.json,
#             NameTag, NameRules, CharacterCreator (group "name_prompt"), AppearanceRules, BikeRider, FutsalMatch.
extends CharacterBody3D

const NameTag := preload("res://scripts/player/name_tag.gd")
const NameRules := preload("res://scripts/rules/name_rules.gd")

const PLAYER_GEAR_PATH := "res://data/art/player_gear.json"  # D-146
const TUNING_PATH := "res://data/tuning/player_movement.json"
const FLAG_JUMP := 1
const FLAG_SPRINT := 2
const FLAG_CROUCH := 4
const FLAG_INTERACT := 64             # held: revive a downed teammate in range
const FLAG_LADDER := 1024             # D-219 wants to be on the ladder (level, see LadderClimb)
const ALL_FLAGS := 65535              # movement + WeaponHolder FIRE/RELOAD/SLOT2/SLOT3/AIM + INTERACT + LADDER + the futsal keys (512, 2048 .. 32768: SportInput.FUTSAL_KEYS)
const DOWNED_EYE_HEIGHT := 0.45
const INTERACT_MASK := 9              # world + interactables (layer 4); containers are on both
const LOOK_INTERVAL := 0.1
const WATER_MASK := 32
const SNAP_WALKING := 0.1   # m: how far down the ground may drop within a tick and the feet stay on it
const SNAP_RIDING := 0.35   # D-214 wheels stay down over solid curbs and their ramps at 15-20 m/s
const PITCH_LIMIT := 1.5              # radians, ~86 degrees
const HISTORY_SIZE := 128             # client prediction history ring (ticks)
const INTENT_QUEUE_SIZE := 32         # host-side buffered intents per player
const MAX_INTENTS_PER_TICK := 2       # host cap so a client can't move faster than real time

static var tuning: Dictionary = {}
var _push := Vector3.ZERO  # D-140 shove left to apply (m/s), fades out
var _bob := HeadBob.new()  # D-208 local camera bob
var climb := LadderClimb.new()  # D-219
var _want_ladder := false       # local player
var _climb_seq := 0
var _climb_shown := false
var _ladder_pose: LadderPose = null
var _ladder_grabs := 0

# Host -> clients: on change by $Sync, the ones that move by NetState (PlayerWire).
var net_position := Vector3.ZERO
var net_yaw := 0.0
var net_pitch := 0.0
var net_crouched := false
var _body_reloading := false  # D-123: last seen Weapons.net_reloading / net_swings (body animations)
var _body_swings := 0
var net_ack_seq := 0
var net_climbing := false  # D-219 on a ladder
var net_color := 0  # D-092: index into PlayerColors, set by the host when this body spawns
var net_name := "":  # D-081, "" until named
	set(value):
		net_name = value
		if _tag:
			_tag.text = value
var net_look := {}:  # D-096: the character creator's look (AppearanceRules), set by the host; others see the body
	set(value):
		net_look = value
		if is_node_ready():  # before _ready: body not bound yet and is_local not set; _ready dresses (D-211: own too)
			_dress_body()

var peer_id := 1
var is_local := false
var yaw := 0.0
var pitch := 0.0
var crouched := false
var selected_slot := 0
var team := &"players"
var hit_radius := 0.35

var _gravity := 9.8
var water := MovementRules.Water.DRY
var _clock: NetClock
var _hit_history := PositionHistory.new()
var _spawn_point := Vector3.ZERO
var _base_fov := 75.0
var _scoped := false
var _recoil := Vector2.ZERO  # local: view kick (deg pitch up, yaw right) still to recover (D-122)
var _recoil_rate := 8.0
var _recoil_hold := 0.0      # the view starts coming back this long after the last shot
var _safe_pos := Vector3.ZERO   # host: where this player last stood on solid ground (fall rescue, D-091)
var _safe_timer := 0.0
var _fall_time := 0.0
var _shown_life_state := -1
var _revive_range := 2.0
var _carry: Dictionary = {}
var looked_container: Node = null  # local player: loot container under the crosshair, in reach
var looked_talkable: Node = null   # local player: Bonk/Evan (group "talkable") under the crosshair, in reach
var looked_pickup := 0             # local player: id of the dropped item (WorldDrops) under the crosshair, 0 = none
var looked_workbench: Node = null  # local player: the crafting bench (group "workbenches") under the crosshair
var looked_course_box: Node = null  # local player: a disc golf course box (group "course_boxes", D-069) under the crosshair
var looked_ladder: Ladder = null    # local player: a ladder under the crosshair (D-219)
var looked_sport_spot: Node = null  # local player: a Drop Zone bay / putting start / court post (group "sport_spots", D-074)
var cutscene := false  # ace replay (D-076, set on every peer by AceReplay): no moving, looking or using
var _tag: Label3D = null  # other players' bodies only
var _look_timer := 0.0

# Owning client: prediction history, indexed by seq % HISTORY_SIZE.
var _seq := 0
var _history := PackedVector3Array()

# Host: ring buffer of received intents (parallel arrays, no per-tick allocation).
var _q_move := PackedVector2Array()
var _q_flags := PackedInt32Array()
var _q_yaw := PackedFloat32Array()
var _q_pitch := PackedFloat32Array()
var _q_view := PackedFloat64Array()
var _q_seq := PackedInt32Array()
var _q_gear := PackedInt32Array()
var _q_next := 0
var _q_count := 0
var _last_queued_seq := 0
var _last_processed_seq := 0

# D-221 host: intents kept in hand against jitter.
var _lead := 3
var _playing := false
var _waited := 0
var _spare := 99          # fewest left over lately
var _spare_ticks := 0
# D-221 owner: the error still to work off, how much was worked off so far, and the last intents, packed.
var _error := Vector3.ZERO
var _shift := Vector3.ZERO
var _net: Dictionary
var _sent_moves := PackedVector2Array()
var _sent_flags := PackedInt32Array()
var _sent_yaw := PackedFloat32Array()
var _sent_pitch := PackedFloat32Array()
var _sent_gear := PackedInt32Array()
var _wire := StreamPeerBuffer.new()

var _snapshots := SnapshotBuffer.new()  # other clients

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var viewmodel: Node3D = $Head/Camera3D/Viewmodel
@onready var body: CharacterAnimator = $Body
@onready var collider: CollisionShape3D = $Collider
@onready var sync: MultiplayerSynchronizer = $Sync
@onready var health: Health = $Health
@onready var weapons: WeaponHolder = $Weapons
@onready var life: LifeState = $Life
@onready var inventory: InventoryHolder = $Inventory
@onready var needs: PlayerNeeds = $Needs
@onready var item_use: ItemUse = $ItemUse
@onready var effects: ActiveEffects = $Effects
@onready var meepo: MeepoRider = $Meepo
@onready var disc: DiscThrower = $Disc
@onready var sport: SportInput = $Sport
@onready var bike: BikeRider = $Bike

var _shown_riding := false
const SELF_BODY_BACK := 0.14  # D-211 m your own body sits behind the camera (no neck / chest in the view)
const SELF_BODY_DOWN_BACK := 0.12  # D-211 looking down: the belly out from under the camera, legs and feet in view
const SELF_BODY_RIDE_BACK := 0.2   # ...less on the longboard: feet stay over the deck
const SELF_BODY_TILT_DEG := 13.0  # D-212 looking down: the whole body tips back over its heels, so the feet stay in view
const SELF_BODY_LEAN_DEG := 34.0  # D-211 the chest leans back this far looking down, so it doesn't cover the legs
const RIDE_STANCE_DEG := -75.0  # D-211 on the longboard the body stands side-on (left foot forward)
var _busy := false  # D-202: in an activity (busy_activity), re-checked every 250 ms
var _busy_at := -1000
var _shown_ring := false  # D-227 my fists are up in the ring (FightRing)
var _house_line := ""  # D-221 what the house here says about weapons ("" = nothing), same check
var _shown_away := false
var riding: bool:  # on the Meepo (D-057)
	get:
		return meepo.net_riding


func _enter_tree() -> void:
	peer_id = name.to_int()


func _ready() -> void:
	if tuning.is_empty():
		tuning = DataLoader.load_validated(TUNING_PATH, MovementRules.SCHEMA)
	if tuning.is_empty():
		set_physics_process(false)
		return
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	_clock = get_tree().get_first_node_in_group("net_clock")
	is_local = peer_id == multiplayer.get_unique_id()
	add_to_group("hittable")
	add_to_group("players")
	if is_local:
		add_to_group("local_player")
	var torch := Flashlight.new()  # D-171
	torch.name = "Flashlight"
	add_child(torch)
	camera.current = is_local
	body.visible = not is_local
	viewmodel.visible = is_local
	if is_local:
		var eye := EyeSmoother.new()  # D-221 F
		eye.name = "EyeSmoother"
		add_child(eye)
		_dress_body()  # D-211 your own body, seen when you look down; D-213 and its arms on the gun
	else:
		_dress_body()
		_tag = NameTag.new()
		add_child(_tag)
		_tag.text = net_name
	weapons.viewmodel = viewmodel
	weapons.inventory = inventory
	show_held_weapon()
	inventory.changed.connect(_update_armor)
	_base_fov = camera.fov
	_carry = CarryRules.load_tuning()

	var combat_tuning := CombatRules.load_tuning()
	health.max_health = combat_tuning.get("player_max_health", 100.0)
	_revive_range = combat_tuning.get("revive_range", 2.0)

	_history.resize(HISTORY_SIZE)
	_q_move.resize(INTENT_QUEUE_SIZE)
	_q_flags.resize(INTENT_QUEUE_SIZE)
	_q_yaw.resize(INTENT_QUEUE_SIZE)
	_q_pitch.resize(INTENT_QUEUE_SIZE)
	_q_view.resize(INTENT_QUEUE_SIZE)
	_q_seq.resize(INTENT_QUEUE_SIZE)
	_q_gear.resize(INTENT_QUEUE_SIZE)
	_net = NetClock.load_tuning()
	_lead = int(_net.intents.lead_min) + 1
	_sent_moves.resize(INTENT_QUEUE_SIZE)
	_sent_flags.resize(INTENT_QUEUE_SIZE)
	_sent_yaw.resize(INTENT_QUEUE_SIZE)
	_sent_pitch.resize(INTENT_QUEUE_SIZE)
	_sent_gear.resize(INTENT_QUEUE_SIZE)

	_set_crouched(false)
	if multiplayer.is_server():
		health.reset()
		health.died.connect(_on_died)
		health.damaged.connect(_on_hurt)
		health.armor_blocked.connect(_on_armor_blocked)
		life.revived.connect(_on_revived)
		life.bled_out.connect(_on_bled_out)
		_spawn_point = global_position
		_give_starting_items(combat_tuning)
	else:
		global_position = net_position


# Host -> the owning peer, every time they load in (D-096): open the character creator with this character's
# name ("" for a new one, D-081) and look filled in.
@rpc("authority", "call_local", "reliable")
func ask_name(char_name := "", look := {}) -> void:
	var creator := get_tree().get_first_node_in_group("name_prompt")
	if is_local and creator:
		creator.open(self, char_name, look)


# Owning peer -> host: the name and look from the creator. The host cleans the name (asks again if nothing usable
# is left) and the look (AppearanceRules.sanitize), sets net_name / net_look, which Sync sends to everyone and
# SaveDirector keeps in the world save.
@rpc("any_peer", "call_local", "reliable")
func submit_look(raw_name: String, look: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender != peer_id and not (is_local and sender in [0, multiplayer.get_unique_id()]):
		return
	var clean := NameRules.clean(raw_name, int(NameTag.load_tuning().get("max_length", 20)))
	if clean == "":
		ask_name.rpc_id(peer_id, net_name, net_look)
		return
	net_name = clean
	net_look = AppearanceRules.sanitize(look)


# This body in its look (or the old by-peer survivor before the host has sent one).
func _dress_body() -> void:
	var kit := {"extra_gear": DataLoader.load_json(PLAYER_GEAR_PATH).get("body", [])}  # D-146 visible survivor kit
	if net_look.is_empty():
		body.set_model(_model_id(), false, kit)
		if is_local:
			viewmodel.set_arms_model(_model_id())
	else:
		var dress := AppearanceRules.dress(net_look)
		if is_local:
			viewmodel.set_arms_model(AppearanceRules.model_of(net_look), dress)  # D-213 your own arms on the gun
		dress.merge(kit, true)
		body.set_model(AppearanceRules.model_of(net_look), false, dress)
	if is_local and is_node_ready():  # D-213 a new look: the new arms take the weapon up again
		show_held_weapon()


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or cutscene or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("interact"):
		_try_open_container()  # an open loot window consumes E first, so this never reopens it
		return
	var motion := event as InputEventMouseMotion
	if motion:
		var sens: float = tuning.mouse_sensitivity
		if bike.mounted:  # orbit the bike camera
			bike.look(motion.relative.x * sens, motion.relative.y * sens)
			return
		sens *= camera.fov / _base_fov  # zoomed in (D-087): finer aim
		yaw = wrapf(yaw - motion.relative.x * sens, -PI, PI)
		pitch = clampf(pitch - motion.relative.y * sens, -PITCH_LIMIT, PITCH_LIMIT)
		rotation.y = yaw
		head.rotation.x = pitch


func _physics_process(delta: float) -> void:
	var dead := health.is_dead()
	if multiplayer.is_server():
		if is_local:
			var flags := _read_local_flags()
			if bike.mounted:
				yaw = bike.look_yaw()
			if not dead:
				_simulate(_read_local_move(), flags, yaw, pitch, bike.want_gear)
				_after_ladder()
			weapons.host_step(_dry_flags(flags), yaw, pitch, float(_clock.tick), delta, dead)
			_host_try_revive(flags, delta)
		else:
			_process_queued_intents(delta)
		life.host_tick(delta)
		needs.host_tick(delta, life.net_state == LifeState.ALIVE)
		item_use.host_tick(delta)
		effects.host_tick(delta, life.net_state == LifeState.ALIVE)
		meepo.host_tick(delta)
		bike.host_tick(delta)
		_host_fall_guard(delta)
		_hit_history.record(_clock.tick, global_position, _current_height())
		net_position = global_position
		net_yaw = yaw
		net_pitch = pitch
		net_crouched = crouched
		net_ack_seq = _last_processed_seq
		net_climbing = climb.active()
	elif is_local:
		var move := Vector2.ZERO if dead else _read_local_move()
		var flags := _read_local_flags() if not dead else WeaponHolder.slot_flags(selected_slot)
		_seq += 1
		if bike.mounted:
			yaw = bike.look_yaw()
		move = _send_intent(move, flags)
		if not dead:
			_simulate(move, flags, yaw, pitch, bike.want_gear)
			_after_ladder()
		_work_off_error()
		_history[_seq % HISTORY_SIZE] = global_position - _shift
		bike.record(_seq)
		weapons.client_step(_dry_flags(flags), selected_slot, delta, dead)
	else:
		_interpolate_remote()
	if is_local:
		if meepo.net_riding != _shown_riding:  # D-205: hop on - fists; off - the gun comes back
			_shown_riding = meepo.net_riding
			show_held_weapon()
		if FightRing.fists(peer_id) != _shown_ring:  # D-227
			_shown_ring = not _shown_ring
			show_held_weapon()
		if (_house_line != "") != _shown_away:  # D-221 in at the door: weapons away; out: the one in hand comes back
			_shown_away = not _shown_away
			show_held_weapon()
			var hud := get_tree().get_first_node_in_group("hud")
			if _shown_away and hud:
				hud.show_toast(_house_line, 3.0)
		_update_look(delta)
		_update_aim(delta)
		weapons.local_feel_step(delta)
		weapons.charge_look(delta, viewmodel.arms)  # D-219
		# D-208 camera bob on foot
		_bob.step(camera, global_position, is_on_floor() and not climb.active(), not climb.active() and not bike.mounted and not meepo.net_riding
			and water != MovementRules.Water.SWIM and not health.is_dead() and not cutscene, delta, bike.mounted)
		climb.sway(camera, HeadBob.enabled(), delta)
		_climb_look(climb.ladder if climb.active() else null)
		_update_self_body(delta)
	else:
		_climb_look(Ladder.at(global_position) if net_climbing else null)
		body.set_weapon("" if bike.mounted or net_climbing else weapons.net_mesh, weapons.net_weapon)
		if weapons.net_reloading != _body_reloading:  # D-123: other players' reload / swing animations
			_body_reloading = weapons.net_reloading
			if _body_reloading and WeaponDB.has_weapon(weapons.net_weapon):
				body.gun_action("reload", float(WeaponDB.get_weapon(weapons.net_weapon).get("reload_time", 2.0)))
		if weapons.net_swings != _body_swings:
			_body_swings = weapons.net_swings
			body.gun_action("swing")
		weapons.charge_look(delta, body)  # D-219
		if FutsalMatch.of(self) == null:  # D-226 there FutsalFigure shows him
			_ride_stance(delta)
			body.update(delta, false, life.net_state != LifeState.ALIVE, health.current, weapons.net_armed, crouched)
	_update_life_visuals()


# D-211 local: your own body in first person - head (hair, hat) hidden, arms hidden while the gun arms show, set
# SELF_BODY_BACK behind the camera; looking down leans the chest back out of the way so you see your legs and feet
# (and the body's shadow). Hidden while another camera has the screen (golf view, replays, cutscenes). On the bike
# BikeRider drives it (its third-person camera shows the whole body).
func _update_self_body(delta: float) -> void:
	if sport.mode == "futsal":  # D-226 FutsalFigure
		return
	if bike.mounted:
		body.hide_head = false
		body.hide_arms = false
		body.lean_back = 0.0
		body.rotation.x = 0.0
		return
	body.visible = life.net_state == LifeState.ALIVE and camera.current
	if not body.visible:
		return
	var down := smoothstep(deg_to_rad(20.0), deg_to_rad(60.0), -pitch)
	body.position.z = lerpf(SELF_BODY_BACK, SELF_BODY_RIDE_BACK if meepo.net_riding else SELF_BODY_DOWN_BACK, down)
	body.hide_head = true
	body.hide_arms = viewmodel.shows_arms()
	body.lean_back = deg_to_rad(SELF_BODY_LEAN_DEG) * down
	body.rotation.x = 0.0 if meepo.net_riding else deg_to_rad(SELF_BODY_TILT_DEG) * down
	if climb.active():  # D-219 the body stays square to the rungs, behind the eye, wherever you look
		body.lean_back = 0.0
		body.rotation.x = 0.0
	_ride_stance(delta)
	if climb.active():
		body.position = Basis(Vector3.UP, body.rotation.y) * Vector3(0.0, 0.0, SELF_BODY_BACK)
	body.update(delta, false, false, health.current, false, crouched)


# D-211 on the Meepo (everyone's bodies): side-on on the deck like a longboarder, head turned to where you're going.
func _ride_stance(delta: float) -> void:
	if _ladder_pose != null and _ladder_pose.ladder != null:  # D-219 facing the rungs
		body.riding = false
		body.rotation.y = lerp_angle(body.rotation.y, _ladder_pose.ladder.face_yaw() - rotation.y, minf(delta * 12.0, 1.0)) if not is_local \
			else wrapf(_ladder_pose.ladder.face_yaw() - rotation.y, -PI, PI)
		body.position = Vector3.ZERO
		body.head_turn = clampf(-wrapf(body.rotation.y, -PI, PI), -1.1, 1.1)
		return
	body.riding = meepo.net_riding
	var want := deg_to_rad(RIDE_STANCE_DEG) if meepo.net_riding else 0.0
	body.rotation.y = move_toward(body.rotation.y, want, delta * 6.0)
	body.position.y = MeepoRider.DECK_TOP_M if meepo.net_riding else 0.0
	body.head_turn = -body.rotation.y


# D-219 every peer: this body on `l` (null = off the ladder): hands and feet on the rungs, the weapon put away, a clink per grip.
func _climb_look(l: Ladder) -> void:
	var on := l != null
	if on:
		if _ladder_pose == null:
			_ladder_pose = LadderPose.new()
		_ladder_pose.ladder = l
		if _ladder_pose.grabs != _ladder_grabs:
			_ladder_grabs = _ladder_pose.grabs
			Sfx.play_at("ladder_step", global_position + Vector3.UP)
	if on == _climb_shown:
		return
	_climb_shown = on
	body.climb_pose = _ladder_pose if on else null
	body.plant_feet = not on
	if not on:
		_ladder_pose.ladder = null
		body.position = Vector3.ZERO
		body.head_turn = 0.0
		if not is_local:
			body.rotation.y = 0.0
	if is_local:
		viewmodel.visible = not on and life.net_state == LifeState.ALIVE and not bike.mounted and not disc.active and sport.mode == ""


# D-219 local, after the tick's movement: the wish ends with the climb.
func _after_ladder() -> void:
	if not climb.active():
		_want_ladder = false
		_climb_seq = _seq


# Survivor model for this player: the look's base body (D-096), else by peer id.
func _model_id() -> String:
	if not net_look.is_empty():
		return AppearanceRules.model_of(net_look)
	var list: Array = DataLoader.load_json(CharacterAnimator.DATA_PATH).get("player_models", [])
	return str(list[absi(peer_id) % list.size()]) if not list.is_empty() else ""


# --- hittable ------------------------------------------------------------------

func hit_capsule_at(tick: float) -> Vector4:
	var s := _hit_history.sample(tick)
	if s.w < 0.0:
		return Vector4(global_position.x, global_position.y, global_position.z, _current_height())
	return s


func eye_position() -> Vector3:
	return head.global_position


func muzzle_position() -> Vector3:
	return viewmodel.muzzle_point()


func _current_height() -> float:
	return tuning.crouch_height if crouched else tuning.stand_height


# --- downed / revive / respawn (D-015) ------------------------------------------------

func _update_life_visuals() -> void:
	var state := life.net_state
	if state == _shown_life_state:
		return
	_shown_life_state = state
	if state != LifeState.ALIVE and climb.active():  # D-219 down on a ladder: to the foot of this piece of it
		var foot := climb.ladder.global_transform * climb.ladder.bottom_exit
		climb.drop()
		_want_ladder = false
		if multiplayer.is_server():
			_host_teleport(foot + Vector3.UP * 0.05)
	var alive := state == LifeState.ALIVE
	collider.set_deferred("disabled", not alive)
	body.visible = state != LifeState.DEAD and not is_local
	if is_local:
		viewmodel.visible = alive and sport.mode == ""
	if state == LifeState.DOWNED:
		head.position.y = DOWNED_EYE_HEIGHT
	else:
		_set_crouched(crouched)


# Host: a living player holding interact revives the nearest downed teammate in range.
func _host_try_revive(flags: int, delta: float) -> void:
	if (flags & FLAG_INTERACT) == 0 or health.is_dead():
		return
	var best: Node = null
	var best_dist := _revive_range
	for p in get_tree().get_nodes_in_group("players"):
		if p == self or not p.life.is_downed():
			continue
		var d := global_position.distance_to(p.global_position)
		if d <= best_dist:
			best = p
			best_dist = d
	if best:
		best.life.host_revive_step(delta)


# Host: a hit (not hunger/thirst, attacker -1) makes the hurt sound for everyone (D-077).
# D-140 host: a big hit shoves this player `push` (m/s, horizontal, fading at zombie_body.json attack.push_decay)
# and shakes their camera by `shake` (Dread trauma). The owner predicts the same push, so reconcile stays small.
func host_shove(push: Vector3, shake: float) -> void:
	if not multiplayer.is_server() or bike.mounted:
		return
	_shove.rpc(push, shake)


@rpc("authority", "call_local", "reliable")
func _shove(push: Vector3, shake: float) -> void:
	_push = push
	if is_local:
		var dread := get_tree().get_first_node_in_group("dread")
		if dread:
			dread.add_trauma(shake)


func _on_hurt(_amount: float, attacker_peer: int) -> void:
	if attacker_peer != -1:
		_fx_hurt.rpc()


@rpc("authority", "call_local", "unreliable")
func _fx_hurt() -> void:
	if is_local:
		Sfx.play_local("player_hurt")
	else:
		Sfx.play_at("player_hurt", global_position + Vector3.UP)


func _on_died(_attacker_peer: int) -> void:
	life.host_go_down()


func _on_revived() -> void:
	health.current = CombatRules.load_tuning().get("revive_health", 30.0)
	life.host_set_alive()


# --- inventory / looting ------------------------------------------------------------

func _give_starting_items(combat_tuning: Dictionary) -> void:
	for id in combat_tuning.get("loadout", []):
		inventory.host_add(str(id), 1)
	var start: Dictionary = _carry.get("starting_items", {})
	for id: String in start:
		inventory.host_add(id, int(start[id]))
	weapons.reset_loadout()  # rolled starting guns come with a full magazine


func _update_look(delta: float) -> void:
	_look_timer -= delta
	if _look_timer > 0.0:
		return
	_look_timer = LOOK_INTERVAL
	looked_container = null
	looked_talkable = null
	looked_pickup = 0
	looked_workbench = null
	looked_course_box = null
	looked_sport_spot = null
	looked_ladder = null
	if climb.active() or sport.mode == "futsal":  # D-226 E tackles there
		return
	if health.is_dead() or bike.mounted:  # no use prompts from the saddle (E shifts gears there)
		return
	var from := camera.global_position
	var to := from - camera.global_basis.z * float(_carry.get("interact_range", 2.5))
	var query := PhysicsRayQueryParameters3D.create(from, to, INTERACT_MASK, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider is Node:
		if hit.collider.is_in_group("loot_containers"):
			looked_container = hit.collider
		elif hit.collider.is_in_group("talkable") and not ("health" in hit.collider and hit.collider.health.is_dead()):
			looked_talkable = hit.collider
		elif hit.collider.is_in_group("pickups"):
			looked_pickup = int(hit.collider.get_meta("drop_id", 0))
		elif hit.collider.is_in_group("workbenches"):
			looked_workbench = hit.collider
		elif hit.collider.is_in_group("course_boxes"):
			looked_course_box = hit.collider
		elif hit.collider.is_in_group("sport_spots"):
			looked_sport_spot = hit.collider
		elif hit.collider is Ladder and not meepo.net_riding and Ladder.pick(from, -camera.global_basis.z, global_position) != null:
			looked_ladder = hit.collider


# E: reviving a downed teammate in range wins; otherwise open the container / talk to the NPC / pick up the dropped
# item / use the workbench / start a disc golf round at the course box / use a Drop Zone spot under the crosshair.
func _try_open_container() -> void:
	if climb.active():  # D-219 E steps off at the top; further down only jump lets go
		if climb.at_top():
			_want_ladder = false
		return
	if health.is_dead() or _downed_teammate_near():
		return
	if looked_container:
		looked_container.request_open.rpc_id(1)
	elif looked_talkable:
		var dialogue := get_tree().get_first_node_in_group("dialogue")
		if dialogue:
			dialogue.request_talk.rpc_id(1, looked_talkable.get_path())
	elif looked_pickup > 0:
		var drops := get_tree().get_first_node_in_group("world_drops")
		if drops:
			drops.request_pickup.rpc_id(1, looked_pickup)
	elif looked_workbench:
		var ui := get_tree().get_first_node_in_group("crafting_ui")
		if ui:
			ui.open(looked_workbench)
	elif looked_course_box:
		var dg := get_tree().get_first_node_in_group("disc_golf")
		if dg:
			dg.request_start.rpc_id(1, str(looked_course_box.get_meta("course_id", "")))
	elif looked_sport_spot:
		var target: Node = looked_sport_spot.get_meta("target")
		target.request_use.rpc_id(1, int(looked_sport_spot.get_meta("index", 0)))
	elif looked_ladder:
		_want_ladder = true


func _downed_teammate_near() -> bool:
	for p in get_tree().get_nodes_in_group("players"):
		if p != self and p.life.is_downed() and global_position.distance_to(p.global_position) <= _revive_range:
			return true
	return false


func _on_bled_out() -> void:
	get_tree().create_timer(CombatRules.load_tuning().get("respawn_seconds", 5.0)).timeout.connect(_respawn)


# --- unstick (D-091) ---------------------------------------------------------

# Pause menu "Respawn at bunker": the owner asks, the host moves them back to their spawn (the bunker), off any bike
# or Meepo; health, needs and items stay as they are. Not while down or dead (that has its own respawn).
@rpc("any_peer", "call_local", "reliable")
func request_respawn_bunker() -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	if sender != peer_id or life.net_state != LifeState.ALIVE:
		return
	_host_teleport(_spawn_point)


# Falling this long can only be a hole in the map (no drop in Kearney takes 8 s): back to the last solid ground.
func _host_fall_guard(delta: float) -> void:
	if climb.active():  # D-219
		_fall_time = 0.0
		return
	if is_on_floor():
		_fall_time = 0.0
		_safe_timer += delta
		if _safe_timer >= 0.5:
			_safe_timer = 0.0
			_safe_pos = global_position
		return
	if water != MovementRules.Water.DRY or velocity.y > -2.0:
		_fall_time = 0.0
		return
	_fall_time += delta
	if _fall_time >= float(tuning.get("fall_rescue_seconds", 8.0)):
		push_warning("Player %d fell for %.0f s at %s (a hole in the map); back to %s" % [peer_id, _fall_time,
			global_position, _safe_pos])
		_host_teleport((_safe_pos if _safe_pos != Vector3.ZERO else _spawn_point) + Vector3(0, 0.3, 0))


# D-220 fall damage, host only. Armor doesn't help (it would wear out on the pavement), so its share is taken out first.
func _host_land(speed: float) -> void:
	if life.net_state != LifeState.ALIVE:
		return
	var hurt := MovementRules.fall_damage(speed, _gravity, health.max_health, tuning)
	if hurt <= 0.0:
		return
	var armor := health.resist
	health.resist = 0.0
	health.apply_damage(hurt, -1)
	health.resist = armor
	_fx_hurt.rpc()


func _host_teleport(to: Vector3) -> void:
	if bike.mounted:
		bike.host_dismount(false)
	meepo.net_riding = false
	climb.drop()
	global_position = to
	velocity = Vector3.ZERO
	_fall_time = 0.0


func _respawn() -> void:
	climb.drop()
	global_position = _spawn_point
	velocity = Vector3.ZERO
	health.reset()
	needs.host_respawned()
	effects.host_clear()
	life.host_set_alive()  # inventory and magazines are kept (D-027)


# --- shared simulation -------------------------------------------------------

func _simulate(move: Vector2, flags: int, look_yaw: float, look_pitch: float, gear := 0) -> void:
	yaw = look_yaw
	pitch = clampf(look_pitch, -PITCH_LIMIT, PITCH_LIMIT)
	rotation.y = yaw
	head.rotation.x = pitch
	var depth := _water_depth()
	water = MovementRules.water_mode(depth, tuning)
	floor_snap_length = SNAP_RIDING if bike.mounted or meepo.net_riding else SNAP_WALKING
	if bike.mounted:
		bike.simulate(move, flags, gear)
		if Tornado.active != null:  # D-224
			var gale := Tornado.active.push_on(self)
			if gale != Vector3.ZERO:
				move_and_collide(Vector3(gale.x, 0.0, gale.z) * 0.55 * get_physics_process_delta_time())
		return
	var dt := get_physics_process_delta_time()
	climb.cool(flags, dt)
	if climb.active() or (flags & FLAG_LADDER) != 0:  # D-219
		if crouched and not climb.active() and _has_headroom():
			_set_crouched(false)
		if not meepo.net_riding and climb.step(self, head.global_position, -head.global_basis.z, move, flags, dt):
			return
	if water == MovementRules.Water.SWIM:
		if crouched and _has_headroom():
			_set_crouched(false)
		velocity = MovementRules.swim_velocity(velocity, MovementRules.wish_direction(move, yaw),
			(flags & FLAG_JUMP) != 0, (flags & FLAG_CROUCH) != 0, depth, tuning, dt)
		move_and_slide()
		return
	var want_crouch := (flags & FLAG_CROUCH) != 0 and not meepo.net_riding
	var futsal := FutsalMatch.of(self)  # D-226
	if futsal != null:
		if crouched:
			_set_crouched(false)
		futsal.drive(self, move, flags, _push, dt)
		if _push != Vector3.ZERO:
			_push = _push.move_toward(Vector3.ZERO, float(ZombieGait.tuning().attack.push_decay) * dt)
		return
	if want_crouch != crouched and (want_crouch or _has_headroom()):
		_set_crouched(want_crouch)
	var carried := inventory.weight
	var wading := water == MovementRules.Water.WADE
	var was_on_floor := is_on_floor()
	var wish := MovementRules.wish_direction(move, yaw)
	velocity = MovementRules.step_velocity(
		velocity, wish,
		(flags & FLAG_SPRINT) != 0 and not wading and CarryRules.can_sprint(carried, _carry) and needs.can_sprint(), crouched,
		(flags & FLAG_JUMP) != 0, was_on_floor, _gravity, meepo.movement(tuning) if meepo.net_riding else tuning, dt,
		CarryRules.speed_multiplier(carried, _carry) * (float(tuning.wade_speed_mult) if wading else 1.0) * effects.speed_mult())
	var shove := _push  # D-140 shoved by a zombie: moves us this frame without building up speed
	if Tornado.active != null:  # D-224 the wind has him: pushed like a shove, lifted for real (he comes down as anybody who falls)
		var gale := Tornado.active.push_on(self)
		shove += Vector3(gale.x, 0.0, gale.z)
		if gale.y > 0.0:
			velocity.y = move_toward(velocity.y, gale.y, 45.0 * dt)
	velocity += shove
	var fall := velocity.y
	move_and_slide()
	velocity -= shove
	if _push != Vector3.ZERO:
		_push = _push.move_toward(Vector3.ZERO, float(ZombieGait.tuning().attack.push_decay) * dt)
	if not was_on_floor and is_on_floor() and multiplayer.is_server():
		_host_land(-fall)
	if is_local:  # jump / landing sounds, heard by this player only (D-077)
		if was_on_floor and (flags & FLAG_JUMP) != 0 and fall > 0.5:
			Sfx.play_local("jump")
		elif not was_on_floor and is_on_floor() and fall < -float(Sfx.data.get("land_min_speed", 4.0)):
			Sfx.play_local("land")


# Metres of water above the feet (0 when dry), from the water surface colliders.
func _water_depth() -> float:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 6.0, global_position, WATER_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y - global_position.y if not hit.is_empty() else 0.0


# No firing while swimming; no firing or reloading on a motorcycle (D-083). D-205: on the Meepo the guns are away and
# the fists are out (WeaponHolder), so punching is allowed and reloading isn't.
func _dry_flags(flags: int) -> int:
	if climb.active():  # D-219 both hands on the rungs
		return flags & ~(WeaponHolder.FLAG_FIRE | WeaponHolder.FLAG_RELOAD | WeaponHolder.FLAG_AIM)
	if bike.mounted:
		return flags & ~(WeaponHolder.FLAG_FIRE | WeaponHolder.FLAG_RELOAD)
	if meepo.net_riding:
		return flags & ~WeaponHolder.FLAG_RELOAD
	return flags & ~WeaponHolder.FLAG_FIRE if water == MovementRules.Water.SWIM else flags


func _set_crouched(value: bool) -> void:
	crouched = value
	var stand: float = tuning.stand_height
	var height: float = tuning.crouch_height if value else stand
	(collider.shape as CapsuleShape3D).height = height
	collider.position.y = height * 0.5
	head.position.y = height - float(tuning.eye_offset)


func _has_headroom() -> bool:
	var rise: float = tuning.stand_height - tuning.crouch_height
	return not test_move(global_transform, Vector3.UP * rise)


# --- owning client -------------------------------------------------------------

func _read_local_move() -> Vector2:
	if cutscene or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return Vector2.ZERO
	if bike.mounted:  # throttle / brake and lean are separate axes (full throttle while leaning)
		return Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back"))
	return effects.stumble(Input.get_vector("move_left", "move_right", "move_forward", "move_back"))  # drunk (D-082)


func _read_local_flags() -> int:
	var flags := 0
	var busy := weapons_away()  # D-202: in a game - no weapon keys, no shooting / reloading / aiming
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not cutscene:
		if busy:
			pass
		elif Input.is_action_just_pressed("weapon_1"):
			_select_slot(0)
		elif Input.is_action_just_pressed("weapon_2"):
			_select_slot(1)
		elif Input.is_action_just_pressed("weapon_3"):
			_select_slot(2)
		if sport.mode == "futsal":  # D-226 its own keys, nothing else
			return sport.futsal_flags() | WeaponHolder.slot_flags(selected_slot)
		if Input.is_action_just_pressed("jump") or (bike.mounted and Input.is_action_pressed("jump")):  # bike: lean back
			flags |= FLAG_JUMP
		if Input.is_action_pressed("sprint"):
			flags |= FLAG_SPRINT
		if Input.is_action_pressed("crouch"):
			flags |= FLAG_CROUCH
		if Input.is_action_pressed("fire") and not busy:  # disc / Drop Zone / any game: left click is theirs
			flags |= WeaponHolder.FLAG_FIRE
		if Input.is_action_pressed("reload") and not busy:
			flags |= WeaponHolder.FLAG_RELOAD
		if Input.is_action_pressed("aim") and not busy and str(weapons.weapon_in_slot(selected_slot).get("kind", "")) == "gun":
			flags |= WeaponHolder.FLAG_AIM  # aiming down sights tightens the spread on the host (D-122)
		if Input.is_action_pressed("interact"):
			flags |= FLAG_INTERACT
	if _want_ladder and not bike.mounted:
		flags |= FLAG_LADDER
	flags |= WeaponHolder.slot_flags(selected_slot)
	return flags


func _select_slot(slot: int) -> void:
	if bike.mounted or slot == selected_slot or weapons.weapon_in_slot(slot).is_empty():
		return
	selected_slot = slot
	show_held_weapon()


# D-202: true while this player is in an activity (disc golf, golf, Drop Zone, pickleball, futsal, pool, casino ...):
# every node in group "activities" answers has_player(peer); the owner's own sport mode / disc count at once.
func busy_activity() -> bool:
	if is_local and (sport.mode != "" or disc.active):
		return true
	var now := Time.get_ticks_msec()
	if now - _busy_at > 250:
		_busy_at = now
		_busy = false
		for a in get_tree().get_nodes_in_group("activities"):
			if a.has_player(int(peer_id)):
				_busy = true
				break
		var safe := get_tree().get_first_node_in_group("safe_zones") as SafeZones  # D-221 the casino's house rules
		_house_line = safe.weapons_line(global_position, 0.6 if _house_line != "" else 0.0) if safe and not FightRing.fists(peer_id) else ""  # D-227 in the ring: bare fists
	return _busy


# D-221 in a game, or in a place that wants no weapons (SafeZones "weapons_away"). Every peer works it out for every player.
func weapons_away() -> bool:
	return busy_activity() or _house_line != ""


func house_rules() -> bool:
	return _house_line != ""


# The first-person view shows the weapon in the selected slot (D-087).
func show_held_weapon() -> void:
	var w: Dictionary = {} if _house_line != "" else weapons.weapon_in_slot(selected_slot)
	viewmodel.show_weapon(str(w.get("mesh", "")), str(w.get("kind", "")) == "gun", str(w.get("id", "")))


# Right mouse with a gun (aim down sights, D-122; scopes D-087): narrower view, slower mouse, the gun moves to the
# middle of the view. Also brings the view back from recoil kicks.
func _update_aim(delta: float) -> void:
	var w: Dictionary = weapons.weapon_in_slot(selected_slot)
	var zoom := GunFeelRules.ads_zoom(w) if str(w.get("kind", "")) == "gun" else 1.0
	var aiming := zoom > 1.0 and not bike.mounted and not climb.active() and not weapons_away() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
		and Input.is_action_pressed("aim") and not health.is_dead()
	viewmodel.set_aim(aiming)
	_recoil_hold -= delta
	if _recoil != Vector2.ZERO and _recoil_hold <= 0.0:
		var left := GunFeelRules.recover(_recoil, _recoil_rate, delta)
		var back := _recoil - left
		_recoil = left
		pitch = clampf(pitch - deg_to_rad(back.x), -PITCH_LIMIT, PITCH_LIMIT)
		yaw = wrapf(yaw + deg_to_rad(back.y), -PI, PI)
		rotation.y = yaw
		head.rotation.x = pitch
	var want := _base_fov / zoom if aiming else _base_fov
	if absf(camera.fov - want) > 0.01:
		camera.fov = lerpf(camera.fov, want, minf(delta * 14.0, 1.0))
	var scoped := aiming and (zoom >= 2.5 or float(w.get("zoom", 1.0)) >= 1.5)  # a real scope (D-199: a gun whose own scope zooms 1.5x+): hide the gun
	if scoped != _scoped:
		_scoped = scoped
		if scoped:
			viewmodel.visible = false
		else:
			viewmodel.visible = life.net_state == LifeState.ALIVE and not bike.mounted and not disc.active and sport.mode == "" and not climb.active()


# Local: one shot's view kick (D-122) - degrees up and right; _update_aim brings it back at rate deg/s once no shot
# has come for burst_reset_s (so a held burst climbs, a pause settles it).
func add_recoil(kick: Vector2, rate: float) -> void:
	pitch = clampf(pitch + deg_to_rad(kick.x), -PITCH_LIMIT, PITCH_LIMIT)
	yaw = wrapf(yaw - deg_to_rad(kick.y), -PI, PI)
	rotation.y = yaw
	head.rotation.x = pitch
	_recoil += kick
	_recoil_rate = rate
	_recoil_hold = float(GunFeelRules.tuning().burst_reset_s)


# Armor (D-087): resistance from the equipped pieces; blocking damage wears them (host).
func _update_armor() -> void:
	health.resist = GearRules.total_resist(_armor_pieces())


func _armor_pieces() -> Array:
	var out := []
	for s: String in GearRules.ARMOR_SLOTS:
		var g: Dictionary = inventory.equipped(s)
		if not g.is_empty():
			out.append(g)
	return out


func _on_armor_blocked(blocked: float) -> void:
	var pieces := _armor_pieces()
	if pieces.is_empty():
		return
	var conds := GearRules.armor_wear(pieces, blocked)
	var changes := {}
	for i in pieces.size():
		var c: Dictionary = (pieces[i] as Dictionary).duplicate(true)
		c.cond = snappedf(conds[i], 0.0001)
		changes[int(c.uid)] = c
	inventory.host_set_gears(changes)


# D-221 client: a state packet of host tick `tick` has just set net_position, net_yaw ... (PlayerWire).
func on_state(tick: int) -> void:
	bike.on_state(tick)
	if is_local:
		_reconcile()
		bike.reconcile(net_ack_seq, _seq)
	else:
		_snapshots.push(tick, net_position, net_yaw, net_pitch)
		if net_crouched != crouched:
			_set_crouched(net_crouched)


# Compare where the host put us after intent N with where we predicted we'd be after intent N.
func _reconcile() -> void:
	if climb.active() and not net_climbing and net_ack_seq > _climb_seq + 30:  # D-219 the host doesn't have us on it
		climb.drop()
		_want_ladder = false
	if net_ack_seq <= 0 or _seq - net_ack_seq >= HISTORY_SIZE:
		return
	var own: Dictionary = _net.own
	_error = net_position - (_history[net_ack_seq % HISTORY_SIZE] + _shift)
	var off := _error.length()
	if off <= float(own.ignore_bike_m if bike.mounted else own.ignore_m):
		_error = Vector3.ZERO
	elif off > float(own.snap_bike_m if bike.mounted else own.snap_m):  # put somewhere else: a teleport, a respawn
		global_position += _error
		_shift += _error
		_error = Vector3.ZERO


# D-221: a share of the error each tick, instead of all of it with every packet (rubber band).
func _work_off_error() -> void:
	if _error == Vector3.ZERO:
		return
	var part := _error * float(_net.own.share)
	global_position += part
	_shift += part
	_error -= part
	if _error.length_squared() < 0.0001:
		_error = Vector3.ZERO


# D-221 owner: keeps this tick's intent and sends the last few together. Returns the move as the host will read it.
func _send_intent(move: Vector2, flags: int) -> Vector2:
	var i := _seq % INTENT_QUEUE_SIZE
	move = Vector2(NetPack.unit8(move.x), NetPack.unit8(move.y))
	_sent_moves[i] = move
	_sent_flags[i] = flags
	_sent_yaw[i] = yaw
	_sent_pitch[i] = pitch
	_sent_gear[i] = bike.want_gear
	if _seq % int(_net.intents.every_ticks) != 0:
		return move
	var n := mini(int(_net.intents.bundle), _seq)
	_wire.clear()
	_wire.put_u32(_seq)
	NetPack.put_tick(_wire, _clock.view_tick())
	_wire.put_u8(n)
	for k in range(n - 1, -1, -1):
		var j := (_seq - k) % INTENT_QUEUE_SIZE
		NetPack.put_unit8(_wire, _sent_moves[j].x)
		NetPack.put_unit8(_wire, _sent_moves[j].y)
		_wire.put_u16(_sent_flags[j])
		NetPack.put_angle16(_wire, _sent_yaw[j])
		NetPack.put_angle16(_wire, _sent_pitch[j])
		_wire.put_u8(clampi(_sent_gear[j], 0, 9))
	_intents.rpc_id(1, _wire.data_array)
	return move


# --- host ----------------------------------------------------------------------

@rpc("any_peer", "call_remote", "unreliable")
func _intents(data: PackedByteArray) -> void:
	# Never trust the client: only its own body, only newer intents, sane values.
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id or data.size() < 9:
		return
	_wire.data_array = data
	_wire.seek(0)
	var newest := _wire.get_u32()
	var view := NetPack.get_tick(_wire)
	var n := _wire.get_u8()
	if n > INTENT_QUEUE_SIZE or data.size() != 9 + n * 9:
		return
	if _clock.state:
		_clock.state.heard(peer_id, minf(view, float(_clock.tick)))
	for k in range(n - 1, -1, -1):
		var move := Vector2(NetPack.get_unit8(_wire), NetPack.get_unit8(_wire))
		_queue_intent(newest - k, move, _wire.get_u16(), NetPack.get_angle16(_wire), NetPack.get_angle16(_wire), view - k, _wire.get_u8())


func _queue_intent(seq: int, move: Vector2, flags: int, look_yaw: float, look_pitch: float, view_tick: float, gear: int) -> void:
	if seq <= _last_queued_seq:
		return
	_last_queued_seq = seq
	if bike.mounted:  # throttle and lean are separate axes on a bike
		move = move.clamp(-Vector2.ONE, Vector2.ONE)
	elif move.length_squared() > 1.0:
		move = move.normalized()
	if cutscene:  # ace replay: hold still whatever the client sends
		move = Vector2.ZERO
		flags &= WeaponHolder.FLAG_SLOT2 | WeaponHolder.FLAG_SLOT3
	_q_move[_q_next] = move
	_q_flags[_q_next] = flags & ALL_FLAGS
	_q_yaw[_q_next] = look_yaw
	_q_pitch[_q_next] = look_pitch
	_q_view[_q_next] = view_tick
	_q_seq[_q_next] = seq
	_q_gear[_q_next] = clampi(gear, 0, 9)
	_q_next = (_q_next + 1) % INTENT_QUEUE_SIZE
	_q_count = mini(_q_count + 1, INTENT_QUEUE_SIZE)


# D-221 host: how many intents to play this tick. One, so the body moves evenly; none while a few are being put by after running dry; two while too
# many wait. Running dry raises what is kept in hand, plenty left over for five seconds lowers it. (Before: whatever had arrived, up to two - the
# friend stood still in half the ticks.)
func _intents_due() -> int:
	var lead: Dictionary = _net.intents
	if _q_count == 0:
		if _playing:
			_lead = mini(_lead + 1, int(lead.lead_max))
			_spare = 99
			_spare_ticks = 0
		_playing = false
		_waited = 0
		return 0
	if not _playing:
		_waited += 1
		if _q_count < _lead and _waited < _lead:
			return 0
		_playing = true
	_spare = mini(_spare, _q_count - 1)
	_spare_ticks += 1
	if _spare_ticks >= 300:
		if _spare >= 2 and _lead > int(lead.lead_min):
			_lead -= 1
		_spare = 99
		_spare_ticks = 0
	return MAX_INTENTS_PER_TICK if _q_count > _lead + 3 else 1


var _streamer: Node


func _process_queued_intents(delta: float) -> void:
	if _streamer == null:
		_streamer = get_tree().get_first_node_in_group("world_streamer")
	if _streamer and _streamer.has_method("has_ground") and not _streamer.has_ground(global_position):  # D-221 the host reads a far player's ground in the background: until it is there he stays put
		return
	var n := mini(_q_count, _intents_due())
	for i in n:
		var idx := (_q_next - _q_count + INTENT_QUEUE_SIZE) % INTENT_QUEUE_SIZE
		var dead := health.is_dead()
		if not dead:
			_simulate(_q_move[idx], _q_flags[idx], _q_yaw[idx], _q_pitch[idx], _q_gear[idx])
		weapons.host_step(_dry_flags(_q_flags[idx]), _q_yaw[idx], clampf(_q_pitch[idx], -PITCH_LIMIT, PITCH_LIMIT),
			_q_view[idx], delta, dead)
		_host_try_revive(_q_flags[idx], delta)
		_last_processed_seq = _q_seq[idx]
		_q_count -= 1


# --- remote view -----------------------------------------------------------------

# The host tick this PC shows other players at.
func view_time() -> float:
	return _clock.view_tick()


func _interpolate_remote() -> void:
	if _snapshots.is_empty():
		return
	var s := _snapshots.sample(_clock.view_tick(), float(_net.clock.extrapolate_s) * Engine.physics_ticks_per_second)
	_apply_view(Vector3(s.x, s.y, s.z), s.w, _snapshots.pitch)


# D-223 a rider on a motorcycle: his place at this very frame, not at the last physics tick (BikeRider, every frame).
func show_remote_between() -> void:
	if _snapshots.is_empty():
		return
	var s := _snapshots.sample(_clock.view_tick() + Engine.get_physics_interpolation_fraction(), float(_net.clock.extrapolate_s) * Engine.physics_ticks_per_second)
	global_position = Vector3(s.x, s.y, s.z)


func _apply_view(pos: Vector3, view_yaw: float, view_pitch: float) -> void:
	global_position = pos
	rotation.y = view_yaw
	head.rotation.x = view_pitch
