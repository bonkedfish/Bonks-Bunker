# MaskFight - D-227 the fight in the welding shop of Central Community College. A node of that place's scene (plan key "nodes"), on every peer.
# Old Flux is an ordinary LairDirector body (marker college_shops_flux: chasing, swiping, drops, flag and death stay with Zombie / LairDirector). The fight takes his body over (driver) whenever
# he stands still: HUNT (mask down, hits barely count) -> WINDUP (he sets the rod) -> BURN (the arc: burns whoever is close, blinds whoever looks at it) -> LOOK (he lifts the mask to look at
# his seam: now) -> HUNT. The diesel set in the corner feeds him: E stalls it, he lifts the mask at once and cannot strike until it runs again.
# Host decides all of it; _state (step, how long it has run, engine) goes to everybody and to whoever joins; MaskLooks draws it. Nobody alive or downed in the shop for reset_s: he is whole
# again. Dead for good once his flag is set (saved with the quests). Numbers: data/tuning/old_flux.json. Rules: MaskFightRules (pure).
# Depends on: LairDirector (group "lair_director"), QuestDirector (group "quests"), MaskLooks, NetState, Sfx.
class_name MaskFight
extends Node3D

const TUNING := "res://data/tuning/old_flux.json"
const ENEMY := "old_flux"
const DEAD_FLAG := "boss_old_flux_dead"
const CHECK_S := 0.25
const S := MaskFightRules.Step

signal changed

var t: Dictionary
var step := S.HUNT                 # every peer
var age := 0.0
var stall := 0.0                   # every peer: seconds until the set runs again
var boss: Node3D                   # his body on this peer, null = asleep or gone
var over := false                  # every peer: he is dead for good
var here: Array[Node3D] = []       # host: players alive in the shop
var _waiting := false
var _check := 0.0
var _empty := 0.0
var _tick := 0.0
var _called := 0
var _serial := 0
var _lairs: Node
var _quests: Node
var _engine: StaticBody3D


func _ready() -> void:
	add_to_group("mask_fight")
	t = DataLoader.load_json(TUNING)
	if t.is_empty():
		set_physics_process(false)
		return
	_make_engine()
	var looks := MaskLooks.new()
	looks.name = "Looks"
	add_child(looks)
	looks.setup(self)
	NetState.on_join(self, func(id: int) -> void:
		if multiplayer.is_server():
			_state.rpc_id(id, step, age, stall))


# The E spot on the diesel set (the set itself is drawn with the shop).
func _make_engine() -> void:
	var e: Dictionary = t.engine
	_engine = StaticBody3D.new()
	_engine.name = "Engine"
	_engine.collision_layer = 8
	_engine.collision_mask = 0
	_engine.position = Vector3(e.at[0], float(e.at[1]) + float(e.size[1]) * 0.5, e.at[2])
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(e.size[0], e.size[1], e.size[2])
	cs.shape = b
	_engine.add_child(cs)
	_engine.set_meta("target", self)
	_engine.set_meta("index", 0)
	_engine.set_meta("display_name", "Stall the %s" % str(e.name))
	_engine.add_to_group("sport_spots")
	_engine.add_to_group("no_merge")
	add_child(_engine)


func stalled() -> bool:
	return stall > 0.0


# Where the arc burns: in front of him, over the floor (every peer).
func arc_at() -> Vector3:
	return boss.global_position - boss.global_basis.z * 0.75 + Vector3.UP * 0.35 if boss else global_position


# E on the set, from any player: only the host acts.
@rpc("any_peer", "call_local", "reliable")
func request_use(_index: int) -> void:
	if not multiplayer.is_server() or stalled() or over:
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = peer if peer != 0 else 1
	for p in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) == peer and not p.health.is_dead() and p.global_position.distance_to(_engine.global_position) <= float(t.engine.reach_m):
			stall = float(t.stall_s)
			if boss and not boss.health.is_dead():
				step = S.LOOK
				age = 0.0
				boss._bark("stalled")
			_state.rpc(step, age, stall)
			if _lairs:
				_lairs.host_noise(_engine.global_position, float(t.noise_m))
			return


@rpc("authority", "call_local", "reliable")
func _state(now: int, seconds: float, engine_s: float) -> void:
	var was := stalled()
	step = now
	age = seconds
	stall = engine_s
	if stalled() != was and is_inside_tree():
		Sfx.play_at("power_down" if stalled() else "power_up", _engine.global_position, 0.8)
	_title()
	changed.emit()


func _title() -> void:
	if stalled() or over:
		_engine.remove_from_group("sport_spots")
	elif not _engine.is_in_group("sport_spots"):
		_engine.add_to_group("sport_spots")
	if boss:
		boss.boss_line = str(t.lines[["hunt", "strike", "strike", "look"][step]] if not (step == S.LOOK and stalled()) else t.lines.stalled)


func _physics_process(delta: float) -> void:
	age += delta
	if stall > 0.0:
		stall -= delta
		if stall <= 0.0 and multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not over:
			stall = 0.001   # so that _state hears the change
			_state.rpc(step, age, 0.0)
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_S
		_find()
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_host_look()
	if boss and not over and multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_step(delta)


func _find() -> void:
	if _lairs == null:
		_lairs = get_tree().get_first_node_in_group("lair_director")
		_quests = get_tree().get_first_node_in_group("quests")
		return
	var found: Node3D = null
	for z: Node in _lairs.get_children():
		if "net_enemy" in z and z.net_active and z.net_enemy == ENEMY:
			found = z
	if found != boss:
		boss = found
		_title()
		changed.emit()
	var gone: bool = _quests != null and QuestRules.flag_met(_quests.flags, DEAD_FLAG)
	if gone != over:
		over = gone
		_title()
		changed.emit()


# --- host ---------------------------------------------------------------------------------------------------------------

func _host_look() -> void:
	here.clear()
	_waiting = false
	var back := global_transform.affine_inverse()
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) <= 0 or not MaskFightRules.inside(back * p.global_position, t.room):
			continue
		if not p.health.is_dead():
			here.append(p)
		elif "life" in p and p.life.is_downed():
			_waiting = true
	if over or not here.is_empty() or _waiting:
		_empty = 0.0
		return
	_empty += CHECK_S
	if _empty > float(t.reset_s) and (_called > 0 or stalled() or (boss and boss.health.current < boss.health.max_health)):
		_empty = 0.0
		_send_home()
		if boss:
			boss.health.reset()
		stall = 0.0
		_go(S.HUNT)


func _host_step(delta: float) -> void:
	if boss.health.is_dead():
		return
	if boss.driver != self:
		boss.driver = self
		_go(S.HUNT)
	boss.health.damage_mult = MaskFightRules.damage_share(step, here.size(), t)
	var near := INF
	for p in here:
		near = minf(near, p.global_position.distance_to(boss.global_position))
	var next := MaskFightRules.next(step, age, near, stalled(), t)
	if next != step:
		_go(next)
	if step == S.BURN:
		_tick -= delta
		if _tick <= 0.0:
			_tick = float(t.burn_tick_s)
			_burn()
	for share: float in t.calls_below:
		var i := (t.calls_below as Array).find(share)
		if _called == i and boss.health.current < boss.health.max_health * share:
			_called += 1
			_call_class()


func _go(next: int) -> void:
	step = next
	age = 0.0
	_tick = 0.0
	_state.rpc(step, age, stall)
	if boss and next == S.WINDUP:
		boss._bark("strike")
	elif boss and next == S.LOOK and randf() < 0.6:
		boss._bark("look")


func _burn() -> void:
	var arc := arc_at()
	for p in here:
		if p.health.is_dead():
			continue
		var d := p.global_position.distance_to(boss.global_position)
		if d < float(t.burn_m):
			p.health.apply_damage(float(t.burn_damage), 0)
		if "effects" in p and not _shielded(p) and MaskFightRules.stares(p.global_position + Vector3.UP * 1.6, Basis(Vector3.UP, float(p.get("yaw"))) * Vector3.FORWARD, arc, t) and _sees(p, arc):
			p.effects.host_add("arc_eye")


func _shielded(p: Node) -> bool:
	return "inventory" in p and p.inventory.has_method("equipped") and str(p.inventory.equipped("head").get("id", "")) == str(t.shielded_by)


func _sees(p: Node3D, arc: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 1.6, arc + Vector3.UP * 0.5, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# The class comes when he is hurt: markers of LairDirector, as in WardNineFight.
func _call_class() -> void:
	if _lairs == null:
		return
	boss._bark("class")
	var spots: Array = (t.doors as Array).duplicate()
	spots.shuffle()
	for i in mini(int(MaskFightRules.by_players(t.class_by_players, here.size())), spots.size()):
		var m := Marker3D.new()
		_serial += 1
		m.name = "fluxwave_%d" % _serial
		m.set_meta("enemy", str(t["class"][_serial % (t["class"] as Array).size()]))
		add_child(m)
		m.position = Vector3(spots[i][0], 0.2, spots[i][1])
		m.add_to_group("lair_spawns")


func _send_home() -> void:
	_called = 0
	for m in get_children():
		if m is Marker3D:
			m.queue_free()
	if _lairs:
		_lairs.host_release("fluxwave_")


# Zombie asks every step: while he strikes or looks at his work he stands still and turns to the nearest player; else he hunts by himself.
func host_drive(delta: float) -> bool:
	if step == S.HUNT or boss == null:
		return false
	var best: Node3D = null
	for p in here:
		if is_instance_valid(p) and (best == null or p.global_position.distance_squared_to(boss.global_position) < best.global_position.distance_squared_to(boss.global_position)):
			best = p
	if best and step != S.BURN:
		var to := best.global_position - boss.global_position
		boss.rotation.y = rotate_toward(boss.rotation.y, atan2(-to.x, -to.z), 1.8 * delta)
	boss.net_attacking = false
	boss.velocity = Vector3(0, 0.0 if boss.is_on_floor() else boss.velocity.y - 9.8 * delta, 0)
	boss.move_and_slide()
	return true


# LairDirector asks before it puts him to sleep: not while somebody lies in the shop waiting for help.
func host_holds() -> bool:
	return _waiting
