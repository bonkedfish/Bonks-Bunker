# WeaponHolder — a player's three weapon slots (D-087: gun1, gun2, melee - whatever gear is equipped there, Fists
# when a slot is empty), magazines, reload and attack timing. Each slot's effective stats come from
# GearRules.weapon_stats(instance) (rarity, perk, mods, condition). Rounds in the magazine and wear live in the
# instance: the host keeps live copies and writes them back (host_flush) when you switch, reload, every few seconds
# and before saves / equipment changes.
# Spare ammo is the weapon's `ammo_item` in the player's inventory (D-025); reloading takes it from there.
# Host: host_step() runs once per processed intent, with that intent's buttons, aim and view tick.
#       It is the only place attacks happen (through CombatWorld). Slot/ammo/reload replicate as net_*, plus the
#       held weapon's mesh (net_mesh) and whether it's a gun (net_armed) so other players see it in hand.
# Owning client: client_step() mirrors attack timing locally for instant feedback only (kick, tracer, swing).
# Semi-auto fire and reload are edge-triggered on the host (held flag 0 -> 1), so one dropped packet doesn't lose a
# click; "auto" guns fire while held. Thrown (Golden Ace, D-088): one throw in the air at a time.
# Sounds (D-077): the local player hears their own fire / dry click / reload / swing here; others hear shots and
# melee hits through CombatWorld.
# Gun feel (D-122): the host keeps a spread bloom per player that grows with each shot and recovers once the
# shooting stops for burst_reset_s (GunFeelRules), tightened while the aim flag (right mouse, FLAG_AIM) is held, and passes the real cone to
# CombatWorld.host_fire. The local player's own feedback - view kick from the gun's recoil pattern, the gun kicking
# back, the pump / bolt cycle sound, reload sound cues at their data fractions, a revolver dumping its empties -
# runs in local_feel_step(), never anything that decides a hit.
# D-123: net_weapon (held weapon id) and net_swings (a count of melee swings) let other peers animate this player;
# the local reload start plays the first-person reload clip.
# D-219: a gun with "charge" (Dorn's railgun) is charged by holding fire and fires on letting go (ChargeRules); the host
# decides, the owner mirrors it, net_charging lets the others see and hear it (RailHum, CharacterAnimator.set_charge).
# Depends on: ChargeRules, RailHum, WeaponDB, GearRules, CombatRules, GunFeelRules, CombatWorld (group "combat_world"), GunFx (group
# "gun_fx"), Viewmodel, InventoryHolder, parent Player, Sfx.
class_name WeaponHolder
extends Node

const FLAG_FIRE := 8
const FLAG_RELOAD := 16
const FLAG_SLOT2 := 32
const FLAG_SLOT3 := 128
const FLAG_AIM := 256  # right mouse held with a gun: aiming down sights (D-122)
const SLOT_NAMES := ["gun1", "gun2", "melee"]
const FLUSH_SECONDS := 5.0

# Replicated host -> clients.
var net_slot := 0
var net_mag := 0
var net_reserve := 0
var net_reloading := false
var net_mesh := ""
var net_armed := false
var _holstered := false  # D-202: host - its player is in a game or in a no-weapons house (Player.weapons_away)
var _fists_only := false  # D-205: host - its player is on the longboard (fists only)
var net_weapon := ""   # D-123: held weapon id (other players' animations)
var net_swings := 0    # D-123: melee swings started (other players see each one)
var net_charging := false  # D-219: the trigger of a charged gun is held

var viewmodel: Node3D  # set by Player
var inventory: InventoryHolder:  # set by Player
	set(value):
		inventory = value
		if inventory and not inventory.changed.is_connected(_rebuild):
			inventory.changed.connect(_rebuild)
		_rebuild()

var _defs: Array[Dictionary] = [{}, {}, {}]
var _uids := PackedInt64Array([0, 0, 0])
var _mags := PackedInt32Array([0, 0, 0])
var _wear := PackedFloat32Array([0.0, 0.0, 0.0])
var _slot := 0
var _sim_time := 0.0
var _next_attack := 0.0
var _reload_end := 0.0
var _swing_at := -1.0
var _fire_prev := false
var _reload_prev := false
var _switch_time := 0.25
var _flush_left := FLUSH_SECONDS
var _flushing := false
var _fists: Dictionary = {}

var _local_time := 0.0
var _local_next_attack := 0.0
var _local_fire_prev := false
var _local_reloading_prev := false
var _bloom := 0.0            # host: spread bloom (deg) of the held gun
var last_cone := 0.0         # host: the cone (deg) the last shot got (tests / debug)
var _host_last_shot := -10.0
var _local_last_shot := -10.0
var _local_bloom := 0.0      # owning client: the same, mirrored for its own tracers
var _burst := 0              # local: shot index in the current burst (recoil pattern)
var _last_shot_t := -10.0
var _feel_time := 0.0
var _charge := 0.0           # D-219 host: seconds of charge
var _charge_armed := false   # the trigger was let go since the last shot
var _local_charge := 0.0     # owning client: the same, mirrored
var _local_armed := false
var _shown_charge := 0.0     # every peer: what is seen and heard
var _hum: RailHum
var _cycle_left := -1.0      # local: seconds to the pump / bolt sound
var _cycle_sound := ""
var _reload_elapsed := -1.0  # local: how far into the current reload (-1 = not reloading)
var _cues_played := 0

var _combat: Node
@onready var _player: CharacterBody3D = get_parent()


func _ready() -> void:
	_switch_time = CombatRules.load_tuning().get("switch_time", 0.25)
	_fists = WeaponDB.get_weapon("fists")
	_combat = get_tree().get_first_node_in_group("combat_world")
	_rebuild()


func weapon_in_slot(slot: int) -> Dictionary:
	if _fists_now():
		return _fists  # D-205: on the longboard only fists
	return _defs[slot] if slot >= 0 and slot < _defs.size() else {}


# D-205: riding the Meepo longboard - guns away, fists out (every peer knows: net_riding is replicated).
func _fists_now() -> bool:
	return _player != null and "riding" in _player and (bool(_player.riding) or FightRing.fists(int(_player.peer_id)))  # D-227 in the ring


# Slot index from intent flags.
static func slot_of_flags(flags: int) -> int:
	if (flags & FLAG_SLOT3) != 0:
		return 2
	return 1 if (flags & FLAG_SLOT2) != 0 else 0


static func slot_flags(slot: int) -> int:
	return FLAG_SLOT3 if slot == 2 else (FLAG_SLOT2 if slot == 1 else 0)


# Starting kit / respawn: every equipped gun's magazine full.
func reset_loadout() -> void:
	_rebuild()
	for i in _defs.size():
		_mags[i] = int(_defs[i].get("mag_size", 0.0))
	_reload_end = 0.0
	_swing_at = -1.0
	if multiplayer.is_server():
		host_flush()
	_publish()


# Saves before D-087 kept magazines here: the first one belongs to gun1 (the old pistol slot).
func host_load_mags(mags: Array) -> void:
	if mags.size() > 0 and _uids[0] != 0:
		_mags[0] = clampi(int(mags[0]), 0, int(_defs[0].get("mag_size", 0.0)))
		host_flush()
	_publish()


func host_save_mags() -> Array:
	host_flush()
	return []


# Writes live magazines and wear back into the equipped instances (one inventory publish).
func host_flush() -> void:
	if inventory == null or _flushing:
		return
	var changes := {}
	for i in _uids.size():
		if _uids[i] == 0:
			continue
		var g: Dictionary = inventory.get_gear(int(_uids[i]))
		if g.is_empty():
			continue
		var cond := maxf(float(g.get("cond", 1.0)) - _wear[i], 0.0)
		if int(g.get("mag", 0)) != _mags[i] or _wear[i] > 0.0:
			var c := g.duplicate(true)
			c.mag = _mags[i]
			c.cond = snappedf(cond, 0.0001)
			changes[int(_uids[i])] = c
		_wear[i] = 0.0
	_flushing = true
	inventory.host_set_gears(changes)
	_flushing = false


# Equipment or instance data changed: re-read the three slots.
func _rebuild() -> void:
	if _flushing:
		return
	for i in SLOT_NAMES.size():
		var g: Dictionary = inventory.equipped(SLOT_NAMES[i]) if inventory else {}
		var uid := int(g.get("uid", 0))
		if uid != _uids[i]:
			_uids[i] = uid
			_mags[i] = int(g.get("mag", 0)) if uid != 0 else 0
			_wear[i] = 0.0
			if i == _slot:
				_reload_end = 0.0
				_swing_at = -1.0
		_defs[i] = GearRules.weapon_stats(g) if uid != 0 else _fists
		if _defs[i].has("mag_size"):
			_mags[i] = mini(_mags[i], int(_defs[i].mag_size))
	if viewmodel and _player and _player.is_local and _player.has_method("show_held_weapon"):
		_player.show_held_weapon()
	if multiplayer.is_server():  # D-204: net_* are the host's word - a client re-reading its gear (the host's wear
		_publish()  # flush after a shot changes it) reset its own net_mag to the full magazine and never saw the shot


# --- host ----------------------------------------------------------------------

func host_step(flags: int, aim_yaw: float, aim_pitch: float, view_tick: float, delta: float, dead: bool) -> void:
	_sim_time += delta
	var fire_down := (flags & FLAG_FIRE) != 0
	var reload_down := (flags & FLAG_RELOAD) != 0
	var fire_pressed := fire_down and not _fire_prev
	var reload_pressed := reload_down and not _reload_prev
	_fire_prev = fire_down
	_reload_prev = reload_down
	_flush_left -= delta
	if _flush_left <= 0.0:
		_flush_left = FLUSH_SECONDS
		host_flush()
	if dead:
		_charge = 0.0
		net_charging = false
		return
	if _player.has_method("weapons_away") and _player.weapons_away():  # D-202: in a game (D-221: or a no-weapons house) - weapon holstered
		if not _holstered:
			_holstered = true
			_charge = 0.0
			net_charging = false
			_swing_at = -1.0  # D-221 a swing begun outside doesn't land inside
			host_flush()
			_reload_end = 0.0
			_publish()
		return
	if _holstered:
		_holstered = false
		_next_attack = maxf(_next_attack, _sim_time + _switch_time)
		_publish()
	if _fists_now() != _fists_only:  # D-205: on / off the longboard - a weapon switch
		_fists_only = not _fists_only
		host_flush()
		_reload_end = 0.0
		_swing_at = -1.0
		_next_attack = maxf(_next_attack, _sim_time + _switch_time)
		_publish()

	var want_slot := slot_of_flags(flags)
	if want_slot != _slot:
		host_flush()
		_bloom = 0.0
		_charge = 0.0
		_slot = want_slot
		_reload_end = 0.0
		_swing_at = -1.0
		_next_attack = maxf(_next_attack, _sim_time + _switch_time)

	var w := _fists if _fists_only else _defs[_slot]
	if _reload_end > 0.0 and _sim_time >= _reload_end:
		_finish_reload(w)
	var eye: Vector3 = _player.eye_position()
	var dir := CombatRules.aim_direction(aim_yaw, aim_pitch)
	var kind := str(w.get("kind", ""))

	if kind == "gun" and w.has("charge"):
		_host_charge(w, fire_down, fire_pressed, reload_pressed, eye, dir, view_tick, delta)
	elif kind == "gun":
		var feel: Dictionary = w.get("feel", {})
		if _sim_time - _host_last_shot > float(GunFeelRules.tuning().burst_reset_s):  # recovers once you stop
			_bloom = GunFeelRules.bloom_recover(_bloom, feel, delta)
		var trigger := fire_down if bool(w.get("auto", false)) else fire_pressed
		if reload_pressed:
			_start_reload(w)
		if trigger and _reload_end == 0.0 and _sim_time >= _next_attack:
			if _mags[_slot] <= 0:
				if fire_pressed:
					if _player.is_local:
						Sfx.play_local(_sound(w, "dry"))
					_start_reload(w)
			else:
				_mags[_slot] -= 1
				_wear[_slot] += float(w.get("wear", 0.0))
				_next_attack = _sim_time + float(w.fire_interval)
				var cone := GunFeelRules.shot_spread(float(w.get("spread_deg", 0.0)), _bloom, (flags & FLAG_AIM) != 0, feel)
				last_cone = cone
				_combat.host_fire(_player, w, eye, dir, view_tick, true, cone)
				_bloom = GunFeelRules.bloom_after_shot(_bloom, feel)
				_host_last_shot = _sim_time
				if _player.is_local:
					_local_fired(w)
	elif kind == "thrown":
		if fire_pressed and _sim_time >= _next_attack and not _combat.host_has_throw(_player):
			_next_attack = _sim_time + float(w.fire_interval)
			_combat.host_throw(_player, w, eye, dir)
			if _player.is_local:
				Sfx.play_local(_sound(w, "swing"))
	else:
		if fire_pressed and _sim_time >= _next_attack and _swing_at < 0.0:
			_swing_at = _sim_time + float(w.windup)
			_next_attack = _sim_time + float(w.swing_interval)
			net_swings += 1
			if _player.is_local:
				viewmodel.swing(float(w.windup))
				Sfx.play_local(_sound(w, "swing"))
		if _swing_at >= 0.0 and _sim_time >= _swing_at:
			_swing_at = -1.0
			_combat.host_melee(_player, w, eye, dir, view_tick)
			if not _fists_only:
				_wear[_slot] += float(w.get("wear", 0.0))
	_publish()


# D-219 one step of a charged gun. It loads itself again as soon as it has cooled (one shot in it, nothing else to do).
func _host_charge(w: Dictionary, down: bool, pressed: bool, reload_pressed: bool, eye: Vector3, dir: Vector3, view_tick: float,
		delta: float) -> void:
	var ready := _reload_end == 0.0 and _sim_time >= _next_attack
	if _mags[_slot] <= 0:
		if pressed and ready and _spare_ammo(w) <= 0 and _player.is_local:
			Sfx.play_local(_sound(w, "dry"))
		if ready:
			_start_reload(w)
		ready = false
	elif reload_pressed:
		_start_reload(w)
	if pressed:
		_charge_armed = true
	var held := down and ready and _charge_armed
	var fire := ready and ChargeRules.fires(_charge, held, w.charge)
	_charge = 0.0 if fire or not ready else ChargeRules.step(_charge, held, delta, w.charge)
	net_charging = held and not fire
	if not fire:
		return
	_charge_armed = false
	_mags[_slot] -= 1
	_wear[_slot] += float(w.get("wear", 0.0))
	_next_attack = _sim_time + float(w.fire_interval)
	_combat.host_pierce(_player, w, eye, dir, view_tick)
	if _player.is_local:
		_local_fired(w)


func _start_reload(w: Dictionary) -> void:
	if _reload_end > 0.0 or _mags[_slot] >= int(w.get("mag_size", 0)) or _spare_ammo(w) <= 0:
		return
	_reload_end = _sim_time + float(w.reload_time)
	if _player.is_local and not w.has("reload_cues"):  # guns with cues play them in local_feel_step (D-122)
		Sfx.play_local(_sound(w, "reload"))


func _finish_reload(w: Dictionary) -> void:
	var took := inventory.host_remove(str(w.ammo_item), int(w.mag_size) - _mags[_slot]) if inventory else 0
	_mags[_slot] += took
	_reload_end = 0.0
	host_flush()


func _spare_ammo(w: Dictionary) -> int:
	return inventory.count(str(w.get("ammo_item", ""))) if inventory else 0


func _publish() -> void:
	var w := _fists if _fists_only else _defs[_slot]
	net_slot = _slot
	net_mag = _mags[_slot]
	net_reserve = _spare_ammo(w)
	net_reloading = _reload_end > 0.0
	net_mesh = "" if _holstered else str(w.get("mesh", ""))
	net_armed = not _holstered and str(w.get("kind", "")) == "gun"
	net_weapon = "" if _holstered else str(w.get("id", ""))


# --- owning client (feedback only, never damage) ----------------------------------

func client_step(flags: int, slot: int, delta: float, dead: bool) -> void:
	_local_time += delta
	var fire_down := (flags & FLAG_FIRE) != 0
	var pressed := fire_down and not _local_fire_prev
	_local_fire_prev = fire_down
	if net_reloading and not _local_reloading_prev and not weapon_in_slot(net_slot).is_empty() \
			and not weapon_in_slot(net_slot).has("reload_cues"):
		Sfx.play_local(_sound(weapon_in_slot(net_slot), "reload"))
	_local_reloading_prev = net_reloading
	var w := weapon_in_slot(slot)
	var feel: Dictionary = w.get("feel", {})
	if _local_time - _local_last_shot > float(GunFeelRules.tuning().burst_reset_s):
		_local_bloom = GunFeelRules.bloom_recover(_local_bloom, feel, delta)
	if w.has("charge"):
		_client_charge(w, fire_down, pressed, slot, delta, dead)
		return
	_local_charge = 0.0
	if w.is_empty() or dead or _local_time < _local_next_attack:
		return
	var kind := str(w.get("kind", ""))
	if not (pressed or (fire_down and kind == "gun" and bool(w.get("auto", false)))):
		return
	if kind == "gun":
		if net_slot == slot and net_mag <= 0 and not net_reloading and pressed:
			Sfx.play_local(_sound(w, "dry"))
		if net_reloading or net_mag <= 0 or net_slot != slot:
			return
		_local_next_attack = _local_time + float(w.fire_interval)
		Sfx.play_local(_sound(w, "fire"))
		_combat.local_tracer(_player, w, GunFeelRules.shot_spread(float(w.get("spread_deg", 0.0)), _local_bloom,
			(flags & FLAG_AIM) != 0, feel))
		_local_bloom = GunFeelRules.bloom_after_shot(_local_bloom, feel)
		_local_last_shot = _local_time
		_local_fired(w)
	elif kind == "thrown":
		_local_next_attack = _local_time + float(w.fire_interval)
		Sfx.play_local(_sound(w, "swing"))
	else:
		_local_next_attack = _local_time + float(w.swing_interval)
		viewmodel.swing(float(w.windup))
		Sfx.play_local(_sound(w, "swing"))


# D-219 the owner's mirror of _host_charge: the bar, the glow and its own beam at once.
func _client_charge(w: Dictionary, down: bool, pressed: bool, slot: int, delta: float, dead: bool) -> void:
	var ready := not dead and net_slot == slot and net_mag > 0 and not net_reloading and _local_time >= _local_next_attack
	if pressed:
		_local_armed = true
		if not dead and net_slot == slot and net_mag <= 0 and net_reserve <= 0 and not net_reloading:
			Sfx.play_local(_sound(w, "dry"))
	var held := down and ready and _local_armed
	var fire := ready and ChargeRules.fires(_local_charge, held, w.charge)
	_local_charge = 0.0 if fire or not ready else ChargeRules.step(_local_charge, held, delta, w.charge)
	if fire:
		_local_armed = false
		_local_next_attack = _local_time + float(w.fire_interval)
		Sfx.play_local(_sound(w, "fire"))
		_combat.local_pierce(_player, w)
		_local_fired(w)


# D-219 how far the gun in hand is charged, 0..1 (HUD bar).
func charge_share() -> float:
	return _shown_charge


# D-219 every peer, once per physics frame: glow, whine and light of a charged gun. animator = the arms or the body that holds it.
func charge_look(delta: float, animator: CharacterAnimator) -> void:
	var id := net_weapon if not _player.is_local else str(weapon_in_slot(net_slot).get("id", ""))
	var c: Dictionary = WeaponDB.get_weapon(id).get("charge", {}) if id != "" and WeaponDB.has_weapon(id) else {}
	if c.is_empty():
		if _shown_charge > 0.0:
			_shown_charge = 0.0
			_hum.step(0.0, Vector3.ZERO)
		return
	if _player.is_local:
		_shown_charge = ChargeRules.share(_charge if multiplayer.is_server() else _local_charge, c)
	else:
		_shown_charge = clampf(_shown_charge + delta * (1.0 / float(c.seconds) if net_charging else -4.0), 0.0, 1.0)
	animator.set_charge(_shown_charge)
	if _shown_charge > 0.0 and _hum == null:
		_hum = RailHum.new()
		add_child(_hum)
	if _hum:
		_hum.step(_shown_charge, animator.global_position if _shown_charge <= 0.0 else _coils(animator))
	if _player.is_local and _shown_charge > 0.0:
		viewmodel.tremble(_shown_charge)


func _coils(animator: CharacterAnimator) -> Vector3:
	var tip := animator.weapon_tip(-_player.global_basis.z)
	return tip + _player.global_basis.z * 0.3 if tip != Vector3.INF else _player.eye_position()


# Local player's own feedback for one shot (D-122): view kick from the recoil pattern, the gun kicking back, and
# the pump / bolt cycle sound to come.
func _local_fired(w: Dictionary) -> void:
	var feel: Dictionary = w.get("feel", {})
	_burst = _burst + 1 if _feel_time - _last_shot_t < float(GunFeelRules.tuning().burst_reset_s) else 0
	_last_shot_t = _feel_time
	if _player.has_method("add_recoil"):
		_player.add_recoil(GunFeelRules.kick(feel, _burst), float(feel.get("recover", 8.0)))
	viewmodel.kick(feel)
	var cyc: Dictionary = w.get("cycle", {})
	if not cyc.is_empty():
		_cycle_left = float(cyc.at)
		_cycle_sound = str(cyc.sound)


# Local player, once per physics frame (D-122): the pump / bolt sound after a shot, reload sound cues at their
# fractions of reload_time (from the replicated reloading flag, so host and client alike), a revolver's empties.
func local_feel_step(delta: float) -> void:
	_feel_time += delta
	if _cycle_left >= 0.0:
		_cycle_left -= delta
		if _cycle_left < 0.0:
			Sfx.play_local(_cycle_sound)
	var w := weapon_in_slot(net_slot)
	if not net_reloading:
		_reload_elapsed = -1.0
		return
	if _reload_elapsed < 0.0:  # a reload just started
		_reload_elapsed = 0.0
		viewmodel.reload(float(w.get("reload_time", 1.0)))
		_cues_played = 0
		_cycle_left = -1.0
		if str(w.get("eject", "")) == "reload":
			var fx := get_tree().get_first_node_in_group("gun_fx")
			if fx:
				for k in maxi(int(w.get("mag_size", 0)) - net_mag, 0):
					fx.eject_now(_player.muzzle_position(), _player.global_basis.x, _player.global_position.y, false, k * 0.04)
	_reload_elapsed += delta
	var cues: Array = w.get("reload_cues", [])
	var i := GunFeelRules.due_cue(cues, _cues_played, reload_progress())
	if i >= 0:
		_cues_played += 1
		Sfx.play_local(str(cues[i][1]))


# 0..1 through the current reload, or -1 when not reloading (the HUD bar).
func reload_progress() -> float:
	if not net_reloading or _reload_elapsed < 0.0:
		return -1.0
	return GunFeelRules.reload_progress(_reload_elapsed, float(weapon_in_slot(net_slot).get("reload_time", 1.0)))


# Sound event id for this weapon (D-077): "<weapon id>_<what>", e.g. pistol_9mm_fire.
static func _sound(w: Dictionary, what: String) -> String:
	return "%s_%s" % [w.get("id", "gun"), what]
