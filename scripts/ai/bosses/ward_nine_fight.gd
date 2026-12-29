# WardNineFight - D-226 the fight on the sealed upper floor of Kearney Regional. A node of that place's scene (plan key "nodes"), on every peer.
# Bed Nine is an ordinary LairDirector body (marker regional_bed_nine: chasing, swiping, drops, flag and death stay with Zombie / LairDirector). What keeps him alive are four machines
# round the ward: while they run he heals and barely feels a hit. E on one switches it off (host checks range); each one that stops calls patients out of their beds and wakes his temper.
# Nobody alive or downed in the ward for reset_s: the machines start again and he is whole. Host decides all of it; _state (which machines are off) goes to everybody and to whoever
# joins. Dead for good once his flag is set (saved with the quests): the machines stay off. Numbers: data/tuning/ward_nine.json. Rules: WardNineRules (pure).
# Depends on: LairDirector (group "lair_director"), QuestDirector (group "quests"), WardMachine (looks), NetState, Sfx.
class_name WardNineFight
extends Node3D

const TUNING := "res://data/tuning/ward_nine.json"
const ENEMY := "bed_nine"
const DEAD_FLAG := "boss_bed_nine_dead"
const CHECK_S := 0.25

@export var place := "regional"

var t: Dictionary
var off := 0                       # every peer: bits of the machines that are switched off
var machines: Array[WardMachine] = []
var boss: Node3D                   # his body on this peer, null = asleep or gone
var here := 0                      # host: players alive in the ward
var _check := 0.0
var _empty := 0.0
var _serial := 0
var _lairs: Node
var _quests: Node


func _ready() -> void:
	add_to_group("ward_nine")
	t = DataLoader.load_json(TUNING)
	if t.is_empty():
		set_physics_process(false)
		return
	for i in (t.machines as Array).size():
		var d: Dictionary = t.machines[i]
		var m := WardMachine.new()
		m.name = "Machine%d" % i
		m.position = Vector3(d.at[0], d.at[1], d.at[2])
		m.rotation.y = deg_to_rad(float(d.yaw))
		add_child(m)
		m.setup(self, i, d)
		machines.append(m)
	NetState.on_join(self, func(id: int) -> void:
		if multiplayer.is_server():
			_state.rpc_id(id, off))


func running() -> int:
	return WardNineRules.running(off, machines.size())


# E on machine `index`, from any player: only the host acts.
@rpc("any_peer", "call_local", "reliable")
func request_use(index: int) -> void:
	if not multiplayer.is_server() or index < 0 or index >= machines.size() or off & (1 << index) != 0:
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = peer if peer != 0 else 1
	for p in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) == peer and not p.health.is_dead() and p.global_position.distance_to(machines[index].global_position) <= float(t.reach_m):
			_state.rpc(off | (1 << index))
			_call_patients(machines[index].position)
			if _lairs:
				_lairs.host_noise(machines[index].global_position, float(t.noise_m))
			if boss:
				boss._bark("machine" if running() > 0 else "last")
			return


@rpc("authority", "call_local", "reliable")
func _state(now_off: int) -> void:
	var was := off
	off = now_off
	for i in machines.size():
		var stopped := off & (1 << i) != 0
		machines[i].set_running(not stopped)
		if stopped != (was & (1 << i) != 0) and is_inside_tree():
			Sfx.play_at("power_down" if stopped else "power_up", machines[i].global_position + Vector3.UP, 0.9)
	if boss:
		boss.boss_line = _line()


func _line() -> String:
	return str(t.lines[mini(running(), (t.lines as Array).size() - 1)])


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = CHECK_S
	_find()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_step(CHECK_S)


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
		if boss:
			boss.boss_line = _line()


func _host_step(dt: float) -> void:
	if _quests and QuestRules.flag_met(_quests.flags, DEAD_FLAG):
		if running() > 0:
			_state.rpc((1 << machines.size()) - 1)
		return
	here = 0
	var waiting := false
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) <= 0 or not WardNineRules.inside(global_transform.affine_inverse() * p.global_position, t.room):
			continue
		if not p.health.is_dead():
			here += 1
		elif "life" in p and p.life.is_downed():
			waiting = true
	if here > 0 or waiting:
		_empty = 0.0
	elif off != 0:
		_empty += dt
		if _empty > float(t.reset_s):
			_empty = 0.0
			_send_home()
			_state.rpc(0)
			if boss:
				boss.health.reset()
	if boss == null or boss.health.is_dead():
		return
	var n := running()
	boss.health.damage_mult = WardNineRules.damage_share(n, here, t)
	if boss.health.current < boss.health.max_health:
		boss.health.current = minf(boss.health.max_health, boss.health.current + boss.health.max_health * WardNineRules.heal_share(n, t) * dt)


# Patients get up near the machine: markers of LairDirector, as in QuestWaves and CraterFight.
func _call_patients(from: Vector3) -> void:
	if _lairs == null:
		return
	var alive := 0
	for m in get_children():
		if m is Marker3D and _lairs.host_body(str(m.name)) != null:
			alive += 1
	var spots: Array = (t.beds as Array).duplicate()
	spots.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[0], a[1]).distance_squared_to(Vector2(from.x, from.z)) < Vector2(b[0], b[1]).distance_squared_to(Vector2(from.x, from.z)))
	var n := mini(WardNineRules.patients(here, t), int(t.most_alive) - alive)
	for i in clampi(n, 0, spots.size()):
		var m := Marker3D.new()
		_serial += 1
		m.name = "ward9wave_%d" % _serial
		m.set_meta("enemy", str(t.patients[(_serial + i) % (t.patients as Array).size()]))
		add_child(m)
		m.position = Vector3(spots[i][0], float(t.floor_y) + 0.1, spots[i][1])
		m.add_to_group("lair_spawns")


func _send_home() -> void:
	for m in get_children():
		if m is Marker3D:
			m.queue_free()
	if _lairs:
		_lairs.host_release("ward9wave_")
