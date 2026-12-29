# WeatherHazards — D-224 W what the weather does to players (child "Hazards" of WeatherDirector). Host, once a second for every player who is up: outside in acid
# rain it burns and eats the condition of worn armor and the weapon in hand; the green puddles go on burning for a while; a radiation storm gives doses of the effect
# "radiation"; snow gives "chilled", which a roof or a fire takes away; the tornado's debris hurts whoever is not behind walls, throws riders off their bikes, kills the
# dead it runs over and flings loose props. Damage goes round armor (it wears instead) and has no attacker. "Outside" = nothing solid above (WeatherDirector.is_outside).
# Every peer: tells its own player once per storm what is happening to him, and whether he stands by a fire (only his own PC knows the fires; a guest's word is good
# enough for warmth). Tuning: data/tuning/weather_hazards.json. Depends on: HazardRules, TornadoRules, Tornado, GearRules' instances (InventoryHolder), ActiveEffects,
# Health, FxDirector (group "fx": fire_near), PhysPropDirector (host_wind), DropZone.toast.
class_name WeatherHazards
extends Node

const PAVING := "Paving"

var _t: Dictionary
var _w: WeatherDirector
var _tick := 0.0
var _gear_in := 0.0
var _warm := {}          # host: peer -> ms until which his fire counts
var _told := ""          # local: the storm he has been told about
var _fire_said := false
var _q := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_t = HazardRules.tuning()
	_w = get_parent()
	_gear_in = float(_t.acid.gear_every_s)
	_q.collision_mask = 1


# Anything here to do at all?
func _quiet() -> bool:
	return _w.air[0] <= 0.05 and _w.air[1] <= 0.05 and _w.air[4] <= 0.05 and _w.acid_ground <= 0.02 and Tornado.active == null


func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var step := float(_t.tick_s)
	_tick = step
	if _quiet():
		_told = ""
		return
	_local()
	if not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()):
		return
	_gear_in -= step
	var wear := _w.air[0] > 0.05 and _gear_in <= 0.0
	if _gear_in <= 0.0:
		_gear_in = float(_t.acid.gear_every_s)
	for p: Node in get_tree().get_nodes_in_group("players"):
		if "peer_id" in p and not p.health.is_dead():
			_host_player(p, step, wear)
	if Tornado.active != null:
		_host_tornado()


func _host_player(p: Node, step: float, wear: bool) -> void:
	var at: Vector3 = p.global_position
	var out := _w.is_outside(at)
	if Tornado.active != null:
		_host_debris(p, step)
	if out and _w.air[0] > 0.05:
		var through := HazardRules.exposure("acid", _worn(p), _t)
		p.effects.host_add("acid_burns")
		p.health.apply_inner_damage(HazardRules.acid_damage(_w.air[0], step, through, _t))
		if wear:
			_eat_gear(p)
	elif _w.acid_ground > 0.02 and not p.bike.mounted and _in_puddle(p):
		p.effects.host_add("acid_burns")
		p.health.apply_inner_damage(HazardRules.puddle_damage(_w.acid_ground, step, _t))
	if p.health.is_dead():
		return
	if out and _w.air[1] > 0.05:
		p.effects.host_add("radiation", HazardRules.doses("rad", _w.air[1], step, HazardRules.exposure("rad", _worn(p), _t), _t))
	if _w.air[4] > 0.05 and out and Time.get_ticks_msec() > int(_warm.get(p.peer_id, 0)):
		p.effects.host_add("chilled", HazardRules.doses("cold", _w.air[4], step, HazardRules.exposure("cold", _worn(p), _t), _t))
	elif p.effects.net_effects.has("chilled"):
		p.effects.host_cure("chilled", float(_t.cold.warm_per_s) * step)


# Item ids of the armor he wears.
func _worn(p: Node) -> Array:
	var out: Array = []
	for slot: String in ["head", "chest", "legs"]:
		var g: Dictionary = p.inventory.equipped(slot)
		if not g.is_empty():
			out.append(str(g.id))
	return out


# gear_every_s seconds of acid in one go: every worn piece and the weapon in hand.
func _eat_gear(p: Node) -> void:
	var over := float(_t.acid.gear_every_s)
	p.weapons.host_flush()  # his magazine and wear are in the instances before they change
	var changes := {}
	for slot: String in ["head", "chest", "legs"]:
		var g: Dictionary = p.inventory.equipped(slot)
		if not g.is_empty():
			var inst := g.duplicate(true)
			inst["cond"] = HazardRules.acid_wear(float(g.get("cond", 1.0)), _w.air[0], over, false, _t)
			changes[int(g.uid)] = inst
	var held: Dictionary = p.inventory.equipped(WeaponHolder.SLOT_NAMES[p.weapons.net_slot])
	if not held.is_empty():
		var inst := held.duplicate(true)
		inst["cond"] = HazardRules.acid_wear(float(held.get("cond", 1.0)), _w.air[0], over, true, _t)
		changes[int(held.uid)] = inst
	if not changes.is_empty():
		p.inventory.host_set_gears(changes)


# Do his feet stand on paved ground where the shader shows a puddle?
func _in_puddle(p: Node3D) -> bool:
	if not HazardRules.puddle_at(Vector2(p.global_position.x, p.global_position.z), _w.wet.y):
		return false
	_q.from = p.global_position + Vector3.UP * 0.5
	_q.to = p.global_position + Vector3.DOWN * 0.4
	var hit := get_viewport().world_3d.direct_space_state.intersect_ray(_q)
	return not hit.is_empty() and hit.collider is Node and str((hit.collider as Node).name) == PAVING


# --- host: the tornado ------------------------------------------------------------------------------------------------

func _host_debris(p: Node, step: float) -> void:
	var t: Dictionary = _t.tornado
	var d := Vector2(p.global_position.x - Tornado.active.here.x, p.global_position.z - Tornado.active.here.y).length()
	var hurt := TornadoRules.hurt(d, Tornado.active.power, t) * step
	if hurt <= 0.0 or Tornado.active.sheltered(p):
		return
	if p.bike.mounted and d < float(t.core_m) * 1.6:
		p.bike.host_blown_off()
	p.health.apply_damage(hurt, 0)  # boards and glass: armor is made for that


func _host_tornado() -> void:
	var t: Dictionary = _t.tornado
	var at := Vector3(Tornado.active.here.x, Tornado.active.ground, Tornado.active.here.y)
	if Tornado.active.power < 0.4:
		return
	var kill := float(t.kill_zombies_m) * float(t.kill_zombies_m)
	for z: Node in get_tree().get_nodes_in_group("hittable"):
		if "net_enemy" in z and z.net_active and not z.health.is_dead() and not bool(z.def.get("boss", false)) \
				and Vector2(z.global_position.x - at.x, z.global_position.z - at.z).length_squared() < kill and _w.is_outside(z.global_position):
			z.health.apply_damage(z.health.max_health * 10.0, 0)
	var props := get_tree().get_first_node_in_group("phys_props")
	if props:
		props.host_wind(at, float(t.prop_m), float(t.prop_impulse) * Tornado.active.power)


# --- every peer: its own player -----------------------------------------------------------------------------------------

func _local() -> void:
	var me := get_tree().get_first_node_in_group("local_player") as Node3D
	if me == null or me.health.is_dead():
		return
	if _w.air[4] > 0.05:
		var fx := get_tree().get_first_node_in_group("fx")
		var by_fire: bool = fx != null and fx.fire_near(me.global_position, float(_t.cold.fire_m))
		if by_fire:
			if multiplayer.is_server():
				_warm[me.peer_id] = Time.get_ticks_msec() + 2500
			else:
				_by_a_fire.rpc_id(1)
	if _told == _w.state or (_w.levels.x + _w.air[1] + _w.air[2] + _w.air[4]) < 0.3:
		return
	var hit := false
	if _w.state == "tornado":
		hit = Tornado.active != null and Tornado.active.push_on(me) != Vector3.ZERO
	else:
		hit = _w.is_outside(me.global_position)
	var line := str((_t.say.get(_w.state, {}) as Dictionary).get("first", ""))
	if hit and line != "":
		_told = _w.state
		DropZone.toast(self, line, 5.0)


@rpc("any_peer", "call_remote", "unreliable")
func _by_a_fire() -> void:
	if multiplayer.is_server():
		_warm[multiplayer.get_remote_sender_id()] = Time.get_ticks_msec() + 2500
