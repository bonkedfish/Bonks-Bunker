# QuestWaves - "hold this place" fights of a quest (D-217). Main child "QuestWaves"; only the host does anything.
# Data: data/quests/quest_waves.json, fights { id: {
#     requires: flag list - runs while it holds, at: {landmark, offset} or {map: [x, z]} the place to hold, start_m: starts once a player is
#     this near, spots: [[x, y, z], ...] where they come from (metres from the place, in the landmark's frame),
#     waves: [{enemy: count, ...}, ...], pause_s, wave_max_s (the next wave comes even if a straggler is stuck; the last one
#     then counts as won), flag: set when the last wave is dead, start_say / wave_say } }
# D-219 also: lead_s before the first wave, per_player: every enemy count x (1 + per_player x (players near - 1)), max_enemies, wake_m: how
#     far off its enemies wake up, lines: [[share, text], ...], broadcast: {seconds, jam_m, mast, npc}: a bar that must fill as well. Each wave has its
#     equal part of it; it stands still while an enemy is within jam_m of the place or nobody is near. The next wave comes when the last
#     one is dead AND its part is through. Every peer sees it through BroadcastShow (_show, twice a second while it runs).
# The enemies are ordinary LairDirector bodies: a wave is a set of markers in group "lair_spawns", so its pool cap holds. If
# everybody leaves they go back to sleep and the fight goes on when somebody returns. Not saved: a load starts at wave 1.
# Depends on: LairDirector (group "lair_director"), QuestRules, QuestDirector (group "quests"), EnemyDB.
class_name QuestWaves
extends Node3D

const PATH := "res://data/quests/quest_waves.json"
const CHECK_S := 0.5
const CALL_S := 6.0       # how often the enemies hear where the players are
const CALL_RADIUS := 70.0

static var _defs: Dictionary = {}

var _runs: Dictionary = {}  # fight id -> {wave, names: [], pause, time}
var _quests: Node
var _lairs: Node
var _timer := 0.0
var _call := 0.0
var _shows: BroadcastShow
var _serial := 0  # marker names are never used twice: LairDirector remembers who died


static func defs() -> Dictionary:
	if _defs.is_empty():
		_defs = DataLoader.load_json(PATH).get("fights", {})
		for id: String in _defs:
			var f: Dictionary = _defs[id]
			for key: String in ["at", "spots", "waves", "flag", "requires"]:
				if not f.has(key):
					push_error("QuestWaves: fight '%s' has no '%s'" % [id, key])
			for w: Dictionary in f.get("waves", []):
				for enemy: String in w:
					if EnemyDB.get_enemy(enemy).is_empty():
						push_error("QuestWaves: fight '%s' has unknown enemy '%s'" % [id, enemy])
	return _defs


func _ready() -> void:
	_quests = get_tree().get_first_node_in_group("quests")
	defs()


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()):
		return
	_timer = CHECK_S
	_call -= CHECK_S
	if _lairs == null:
		_lairs = get_tree().get_first_node_in_group("lair_director")
	for id: String in _defs:
		var f: Dictionary = _defs[id]
		var on: bool = QuestRules.requires_met(f.requires, _quests.flags) and not QuestRules.flag_met(_quests.flags, str(f.flag))
		if not on:
			if _runs.has(id):
				_clear(_runs[id])
				_runs.erase(id)
				if f.has("broadcast"):
					_show.rpc(id, -1.0, false)
			continue
		var at: Vector3 = _quests.objective_position({"at": f.at})
		if at == Vector3.INF:
			continue
		var near := _nearest(at)
		if not _runs.has(id):
			if near and _flat(near.global_position, at) <= float(f.get("start_m", 30.0)):
				_runs[id] = {"wave": -1, "names": [], "pause": float(f.get("lead_s", 3.0)), "time": 0.0, "through": 0.0, "line": 0}
				if f.has("start_say"):
					_quests.host_announce(str(f.start_say))
			continue
		_step(f, _runs[id], near)
	if _call <= 0.0:
		_call = CALL_S


func _step(f: Dictionary, run: Dictionary, near: Node3D) -> void:
	run.time = float(run.time) + CHECK_S
	if f.has("broadcast") and not _broadcast(f, run, near):
		return
	var left := 0
	for n: String in run.names:
		if not _lairs.host_was_killed(n):
			left += 1
	if left > 0 and float(run.time) < float(f.get("wave_max_s", 150.0)):
		if _call <= 0.0 and near:
			_lairs.host_noise(near.global_position, CALL_RADIUS)
		return
	run.pause = float(run.pause) - CHECK_S
	if int(run.wave) + 1 >= (f.waves as Array).size():
		_clear(run)
		_quests.host_set_flag(str(f.flag))
		return
	if float(run.pause) > 0.0 or near == null:
		return
	_clear(run)
	run.wave = int(run.wave) + 1
	run.pause = float(f.get("pause_s", 5.0))
	run.time = 0.0
	_spawn(f, run)
	if (f.waves as Array).size() > 1:
		_quests.host_announce("%s  %d / %d" % [str(f.get("wave_say", "Wave")), int(run.wave) + 1, (f.waves as Array).size()])


# D-219 the bar. False while the current wave is dead but its part of the message isn't through yet.
func _broadcast(f: Dictionary, run: Dictionary, near: Node3D) -> bool:
	var b: Dictionary = f.broadcast
	var n := (f.waves as Array).size()
	var part := float(int(run.wave) + 1) / n
	var at: Vector3 = _quests.objective_position({"at": f.at})
	var jam := false
	for m: String in run.names:
		var body: Node3D = _lairs.host_body(m)
		if body and not body.health.is_dead() and _flat(body.global_position, at) < float(b.jam_m) and absf(body.global_position.y - at.y) < 6.0:
			jam = true
			break
	if near and not jam and int(run.wave) >= 0:
		run.through = minf(float(run.through) + CHECK_S / float(b.seconds), part)
	var lines: Array = f.get("lines", [])
	if int(run.line) < lines.size() and float(run.through) >= float(lines[run.line][0]):
		_quests.host_announce(str(lines[run.line][1]))
		run.line = int(run.line) + 1
	for id: String in _runs:
		if _runs[id] == run:
			_show.rpc(id, float(run.through), jam)
	if float(run.through) >= part - 0.0001 or int(run.wave) < 0:
		return true
	for m: String in run.names:
		if not _lairs.host_was_killed(m):
			return true
	return false


# Every peer: the bar, the voice and the lamp on the mast. share < 0 = over.
@rpc("authority", "call_local", "unreliable_ordered")
func _show(id: String, share: float, jam: bool) -> void:
	if _shows == null:
		_shows = BroadcastShow.new()
		_shows.name = "Show"
		add_child(_shows)
	var f: Dictionary = defs().get(id, {})
	if _quests and not f.is_empty():
		_shows.step(share, jam, _quests.objective_position({"at": {"landmark": f.at.landmark, "offset": f.broadcast.mast}}), _quests.objective_position({"at": f.at}))


func _party() -> int:
	var n := 0
	for p in get_tree().get_nodes_in_group("players"):
		n += int(p.peer_id > 0)
	return maxi(n, 1)


func _spawn(f: Dictionary, run: Dictionary) -> void:
	var lm := get_node_or_null("../Landmarks/" + str((f.at as Dictionary).get("landmark", ""))) as Node3D
	var base: Vector3 = _quests.objective_position({"at": f.at})
	if f.at.has("map"):
		base = _ground(base, 120.0)
	var spots: Array = f.spots
	var i := 0
	for enemy: String in f.waves[run.wave]:
		var count := roundi(int(f.waves[run.wave][enemy]) * (1.0 + float(f.get("per_player", 0.0)) * (_party() - 1)))
		for k in mini(count, int(f.get("max_enemies", 99)) - i):
			var s: Array = spots[i % spots.size()]
			var m := Marker3D.new()
			_serial += 1
			m.name = "qwave_%d" % _serial
			m.set_meta("enemy", enemy)
			if f.has("wake_m"):
				m.set_meta("wake_m", float(f.wake_m))
			add_child(m)
			var off := Vector3(s[0] + 1.3 * floorf(float(i) / spots.size()), s[1], s[2])
			m.global_position = _ground(base + (lm.global_basis * off if lm else off))
			m.add_to_group("lair_spawns")
			run.names.append(str(m.name))
			i += 1


func _ground(p: Vector3, up := 4.0) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * maxf(up, 20.0), 1 | 16))
	return hit.position + Vector3.UP * 0.05 if not hit.is_empty() else p


# Takes the markers away; bodies still lying there are given back.
func _clear(run: Dictionary) -> void:
	for n: String in run.names:
		var m := get_node_or_null(n)
		if m:
			m.queue_free()
		if not _lairs.host_was_killed(n):
			_lairs.host_release(n)
	run.names = []


func _nearest(at: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := 80.0
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		var d := _flat(p.global_position, at)
		if p.peer_id > 0 and not p.health.is_dead() and d < best_d:
			best_d = d
			best = p
	return best


# A place given as map x / z has no height.
func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
