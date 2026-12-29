# ClubHearing - D-227 the fight with the chairman of the Kearney Country Club in the ballroom. A node of the clubhouse's scene (plan key "nodes"), on every peer.
#   1 The Interview   he comes at you with his driver; the ball machine up on the gallery drops golf balls where the rings on the floor are
#   2 The Vote        he sits down in the chair on the stage and hardly feels a hit while the committee votes with its clubs; once the last voter is down he is counted out: wide open
#   3 Sudden Death    the caddies come in, the machine fires faster, nobody sits down again
# E on the machine pulls its plug for a while. The body is an ordinary LairDirector body (health, drops, flag, death and corpse stay with Zombie / LairDirector); this node is its
# `driver` only for the way to the chair and the sitting. Nobody alive or downed in the room for reset_s: everything starts over. Host decides all of it; _state (part, plug) goes to
# everybody and to whoever joins, _volley says where the balls come down. Dead for good once his flag is set (saved with the quests).
# Numbers: data/tuning/club_hearing.json. Rules: ClubHearingRules (pure). Depends on: LairDirector (group "lair_director"), QuestDirector (group "quests"), ClubVolley (looks), NetState, Sfx.
class_name ClubHearing
extends Node3D

const TUNING := "res://data/tuning/club_hearing.json"
const DEAD_FLAG := "boss_kcc_chairman_dead"
const CHECK_S := 0.25
const WAVE := "clubvote_"
const S := ClubHearingRules.Stage

var t: Dictionary
var stage := S.WAIT               # every peer
var plugged := true               # every peer
var boss: Node3D                  # his body on this peer, null = asleep or gone
var here: Array[Node3D] = []      # host: players alive in the room
var stage_t := 0.0
var _looks: ClubVolley
var _spot: StaticBody3D
var _check := 0.0
var _empty := 0.0
var _waiting := false
var _volley_in := 4.0
var _balls: Array = []            # host: [PackedVector2Array, seconds until they land]
var _plug_in := 0.0
var _exposed := 0.0
var _seated := false
var _voted := false
var _serial := 0
var _lairs: Node
var _quests: Node


func _ready() -> void:
	add_to_group("club_hearing")
	t = DataLoader.load_json(TUNING)
	if t.is_empty():
		set_physics_process(false)
		return
	_looks = ClubVolley.new()
	_looks.name = "Volley"
	add_child(_looks)
	_looks.setup(t)
	_make_spot()
	NetState.on_join(self, func(id: int) -> void:
		if multiplayer.is_server():
			_state.rpc_id(id, stage, plugged))


# The machine itself is a piece of the house; this is the E on it.
func _make_spot() -> void:
	_spot = StaticBody3D.new()
	_spot.collision_layer = 8
	_spot.collision_mask = 0
	_spot.position = Vector3(t.machine[0], t.machine[1] + 0.7, t.machine[2])
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.2, 1.4, 1.2)
	cs.shape = b
	_spot.add_child(cs)
	_spot.set_meta("target", self)
	_spot.set_meta("index", 0)
	_spot.set_meta("display_name", "Pull the plug of the ball machine")
	add_child(_spot)
	_spot.add_to_group("sport_spots")


func to_house(p: Vector3) -> Vector3:
	return global_transform.affine_inverse() * p


# E on the machine, from any player: only the host acts.
@rpc("any_peer", "call_local", "reliable")
func request_use(_index: int) -> void:
	if not multiplayer.is_server() or not plugged:
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = peer if peer != 0 else 1
	for p in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) == peer and not p.health.is_dead() and p.global_position.distance_to(_spot.global_position) <= float(t.reach_m):
			_plug_in = float(t.unplug_s)
			_state.rpc(stage, false)
			_say("plug")
			return


@rpc("authority", "call_local", "reliable")
func _state(now: int, plug: bool) -> void:
	var was := plugged
	if now != stage:
		stage_t = 0.0
	stage = now
	plugged = plug
	if plug and not _spot.is_in_group("sport_spots"):
		_spot.add_to_group("sport_spots")
	elif not plug and _spot.is_in_group("sport_spots"):
		_spot.remove_from_group("sport_spots")
	if was != plug and is_inside_tree():
		Sfx.play_at("power_up" if plug else "power_down", _spot.global_position, 1.3)
	if boss:
		boss.boss_line = _line()


@rpc("authority", "call_local", "reliable")
func _volley(spots: PackedVector2Array) -> void:
	_looks.fire(spots, float(t.volley.warn))
	Sfx.play_at("ball_throw", global_transform * Vector3(t.muzzle[0], t.muzzle[1], t.muzzle[2]), 0.8)


func _line() -> String:
	return str(t.lines.get(S.keys()[stage], ""))


func _physics_process(delta: float) -> void:
	stage_t += delta
	_check -= delta
	var look := _check <= 0.0
	if look:
		_check = CHECK_S
		_find()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_step(delta, look)


func _find() -> void:
	if _lairs == null:
		_lairs = get_tree().get_first_node_in_group("lair_director")
		_quests = get_tree().get_first_node_in_group("quests")
		return
	var found: Node3D = null
	for z: Node in _lairs.get_children():
		if "net_enemy" in z and z.net_active and z.net_enemy == str(t.enemy):
			found = z
	if found != boss:
		boss = found
		if boss:
			boss.boss_line = _line()


# --- host -------------------------------------------------------------------------------------------------------------

func _say(what: String) -> void:
	if boss and not boss.health.is_dead():
		boss._bark(what)


func _host_step(delta: float, look: bool) -> void:
	_land_balls(delta)
	if look:
		_count_players()
	if (_quests and QuestRules.flag_met(_quests.flags, DEAD_FLAG)) or (boss and boss.health.is_dead()):
		if stage != S.OVER:
			_balls.clear()
			_state.rpc(S.OVER, false)
			_send_home()
		return
	if stage == S.OVER:   # another world was started
		_reset()
	if boss == null:
		if stage != S.WAIT:
			_reset()
		return
	if boss.driver != self:
		boss.driver = self
		_reset()
	if not here.is_empty():
		_empty = 0.0
	elif stage != S.WAIT and not _waiting:
		_empty += delta
		if _empty > float(t.reset_s):
			_reset()
			return
	_exposed = maxf(_exposed - delta, 0.0)
	if not plugged:
		_plug_in -= delta
		if _plug_in <= 0.0:
			_state.rpc(stage, true)
	match stage:
		S.WAIT:
			if here.is_empty():
				boss.health.reset()   # nobody wears him down through the door
				stage_t = 0.0
			elif stage_t > float(t.start_s):
				_say("open")
				_go(S.INTERVIEW)
		S.VOTE:
			if look and not _voted and (stage_t > float(t.vote.max_s) or (stage_t > 3.0 and voters_left() == 0)):
				_voted = true
				_exposed = float(t.vote.exposed_s)
				_say("counted")
			elif _voted and _exposed <= 0.0 and boss.health.current / boss.health.max_health > float(t.sudden_below):
				_voted = false   # a second ballot, if they were too slow with him
				_say("again")
				_go(S.VOTE)
	if stage in [S.INTERVIEW, S.VOTE]:
		var next := ClubHearingRules.next_stage(stage, boss.health.current / boss.health.max_health, t)
		if next != stage:
			_say("vote" if next == S.VOTE else "sudden")
			_go(next)
	boss.health.damage_mult = ClubHearingRules.damage_share(stage, maxi(here.size(), 1), _exposed > 0.0, t)
	if stage in [S.INTERVIEW, S.VOTE, S.SUDDEN] and plugged and not here.is_empty():
		_volley_in -= delta
		if _volley_in <= 0.0:
			_volley_in = float(t.volley.every_s[S.keys()[stage]])
			_shoot()


func _go(next: int) -> void:
	_state.rpc(next, plugged)
	stage_t = 0.0
	_seated = false
	_voted = false
	var n := here.size()
	if next == S.VOTE:
		_call_in(t.vote.voters, int(ClubHearingRules.by_players(t.vote.voters_by_players, n)))
	elif next == S.SUDDEN:
		_exposed = 0.0
		_call_in([t.sudden.caddie], int(ClubHearingRules.by_players(t.sudden.caddies_by_players, n)))


func _reset() -> void:
	_empty = 0.0
	_exposed = 0.0
	_seated = false
	_voted = false
	_balls.clear()
	_volley_in = 4.0
	stage_t = 0.0
	_send_home()
	if boss:
		boss.health.reset()
		boss.health.damage_mult = 1.0
	_state.rpc(S.WAIT, true)


func _count_players() -> void:
	here.clear()
	_waiting = false
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) <= 0 or not ClubHearingRules.inside(to_house(p.global_position), t.room):
			continue
		if not p.health.is_dead():
			here.append(p)
		elif "life" in p and p.life.is_downed():
			_waiting = true


func _shoot() -> void:
	var at := PackedVector3Array()
	var run := PackedVector3Array()
	for p in here:
		if is_instance_valid(p):
			at.append(to_house(p.global_position))
			run.append(global_basis.inverse() * (p.velocity if "velocity" in p else Vector3.ZERO))
	var spots := ClubHearingRules.volley(randi() & 0xffffff, at, run, int(ClubHearingRules.by_players(t.volley.n_by_players, here.size())), t)
	_balls.append([spots, float(t.volley.warn)])
	_volley.rpc(spots)


func _land_balls(delta: float) -> void:
	for i in range(_balls.size() - 1, -1, -1):
		_balls[i][1] -= delta
		if _balls[i][1] > 0.0:
			continue
		for p: Node3D in get_tree().get_nodes_in_group("players"):
			if p.health.is_dead():
				continue
			var q := to_house(p.global_position)
			if not ClubHearingRules.inside(q, t.room):
				continue
			for s: Vector2 in _balls[i][0]:
				if ClubHearingRules.hit(s, q, t):
					p.health.apply_damage(float(t.volley.damage), 0)
					if p.has_method("host_shove"):
						var away := Vector2(q.x, q.z) - s
						away = away.normalized() if away.length_squared() > 0.001 else Vector2.RIGHT
						p.host_shove(global_basis * Vector3(away.x, 0.0, away.y) * float(t.volley.push), 0.5)
					break
		_balls.remove_at(i)


func voters_left() -> int:
	var n := 0
	for m in get_children():
		if m is Marker3D and _lairs and not _lairs.host_was_killed(str(m.name)):
			n += 1
	return n


# Members come in through the doors: markers of LairDirector, as in WardNineFight.
func _call_in(kinds: Array, n: int) -> void:
	for i in n:
		var m := Marker3D.new()
		_serial += 1
		m.name = "%s%d" % [WAVE, _serial]
		m.set_meta("enemy", str(kinds[i % kinds.size()]))
		m.set_meta("requires", null)
		add_child(m)
		var d: Array = t.doors[(_serial + i) % (t.doors as Array).size()]
		m.position = Vector3(d[0], float(t.floor_y) + 0.1, d[1])
		m.add_to_group("lair_spawns")
	if _lairs:
		_lairs.host_noise.call_deferred(global_transform * Vector3(17.0, 1.0, -14.0), 24.0)


func _send_home() -> void:
	for m in get_children():
		if m is Marker3D:
			m.remove_from_group("lair_spawns")
			m.queue_free()
	if _lairs:
		_lairs.host_release(WAVE)


# Zombie asks every tick: true = the hearing moves him. Only for the vote: he walks to his chair and stays there until he is counted out.
func host_drive(delta: float) -> bool:
	if stage != S.VOTE or _voted or boss == null:
		return false
	var chair := global_transform * Vector3(t.chair[0], t.chair[1], t.chair[2])
	var to := chair - boss.global_position
	if not _seated:
		boss.velocity = Vector3.ZERO
		var step := float(t.walk_speed) * delta
		if to.length() <= maxf(step, 0.08) or stage_t > 8.0:
			boss.global_position = chair
			_seated = true
		else:   # straight over the dance floor and up the step: no wall between him and the stage
			var flat := Vector3(to.x, 0.0, to.z)
			var go := flat.limit_length(step)
			boss.global_position += go
			boss.global_position.y = move_toward(boss.global_position.y, chair.y if flat.length() < 1.6 else (global_transform * Vector3(0, t.floor_y, 0)).y, delta * 2.4)
			boss.rotation.y = rotate_toward(boss.rotation.y, atan2(-flat.x, -flat.z), delta * 9.0)
	else:
		boss.velocity = Vector3.ZERO
		boss.global_position = chair
		boss.rotation.y = rotate_toward(boss.rotation.y, global_rotation.y + deg_to_rad(float(t.chair_yaw)), delta * 6.0)
	return true


# LairDirector asks before it puts him to sleep: not while somebody lies in the room waiting for help.
func host_holds() -> bool:
	return _waiting
