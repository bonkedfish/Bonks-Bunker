# DetentionFight - Hunter Conner's boss fight in the gym of Kearney High (D-218). Main child "DetentionFight".
#   1 First Period  he snipes from the stand with a laser, from perch to perch; the things you hide behind break (HunterSniper)
#   2 Lights Out    he cuts the power and hunts by torch, whistling; the breaker (E) or the clock brings the light back (HunterDark)
#   3 Expulsion     the scoreboard comes down on the centre circle, the court burns in waves, he brawls (HunterBrawl)
# The body is an ordinary LairDirector body (marker gym_boss): health, drops, flags, death and corpse stay with Zombie / LairDirector.
# Host: finds that body, becomes its `driver` (Zombie.host_drive), runs the stage's mind, judges every blow. The doors are never
# locked: nobody alive or downed in the gym for reset_s and everything starts over. Every peer: _state (a few fields, sent when one
# changes and to whoever joins) says stage, power, board, cover, fire and clock; _fx are the warnings and sounds; FightLooks draws them.
# Rules: HunterFightRules (pure). Numbers: data/tuning/hunter_fight.json. Places: data/landmarks/khs_gym.json (school frame).
# Depends on: ArenaGrid, HunterMind and its three minds, FightLooks, GymCover / GymBoard / GymBreaker (nodes of the school's scene),
#   LairDirector (group "lair_director"), QuestDirector (group "quests"), CombatWorld (group "combat_world"), Main's "Landmarks".
class_name DetentionFight
extends Node3D

const TUNING_PATH := "res://data/tuning/hunter_fight.json"
const LAYOUT_PATH := "res://data/landmarks/khs_gym.json"
const SCHOOL := "kearney_high"
const ENEMY := "hunter_conner"
const DEAD_FLAG := "boss_hunter_conner_dead"
const CHECK_S := 0.25
const FLOOR_R := 0.42     # his radius on the grid
const S := HunterFightRules.Stage

signal effect(kind: String, a: Vector3, b: Vector3, seconds: float, who: int)

var t: Dictionary
var gym: Dictionary
var school: Node3D            # null until its scene is there
var boss: Node3D              # his body on this peer, null = asleep or gone
# The state every peer has.
var stage := S.WAIT
var power := 1.0              # 1 on, half_power, 0 out
var board := 0                # 0 hangs, 1 about to fall, 2 down
var beam := false             # his torch
var covers := PackedByteArray()   # hits each one still takes
var fire_seed := 0
var fire_wave := -1           # -1 = nothing burns
var fire_age := 0.0           # seconds into the wave
var clock := 0.0              # the scoreboard, counting down
var patches := PackedVector3Array()   # HunterFightRules.fire_wave
var _patch_key := Vector2i(-1, -1)

var grid: ArenaGrid           # host
var here: Array[Node3D] = []  # host: players alive in the gym
var stage_t := 0.0            # seconds in this stage
var _mind: HunterMind
var _check := 0.0
var _empty := 0.0
var _waiting := false         # somebody lies in the gym and can still be helped up
var _burn := {}               # host: player -> seconds in the fire
var _breaker_wait := 0.0
var _extra_fire: Array = []   # host: [Vector2, seconds left] small fires of the dodgeballs
var _quests: Node
var _looks: FightLooks
var _cover_nodes: Array[Node] = []


func _ready() -> void:
	add_to_group("detention_fight")
	t = DataLoader.load_json(TUNING_PATH)
	gym = DataLoader.load_json(LAYOUT_PATH)
	if t.is_empty() or gym.is_empty():
		set_physics_process(false)
		return
	_quests = get_tree().get_first_node_in_group("quests")
	covers = _full_covers()
	_looks = FightLooks.new()
	_looks.name = "Looks"
	add_child(_looks)
	_looks.setup(self)
	multiplayer.peer_connected.connect(_on_peer_connected)


func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		_state.rpc_id(id, _packet())


# --- places -----------------------------------------------------------------------------------------------------------

func to_world(p: Vector3) -> Vector3:
	return school.global_transform * p


func to_school(p: Vector3) -> Vector3:
	return school.global_transform.affine_inverse() * p


func flat(p: Vector3) -> Vector2:
	var q := to_school(p)
	return Vector2(q.x, q.z)


func centre() -> Vector2:
	return Vector2(gym.centre[0], gym.centre[1])


# How high the stand is at x: the walkway, the stairs, the floor.
func stand_y(x: float) -> float:
	var b: Dictionary = gym.bleachers
	var top := float(b.rows) * float(b.row_rise)
	return float(gym.floor_y) + top * clampf((float(b.x1) - x) / (float(b.x1) - float(b.x0) - float(b.walk_w)), 0.0, 1.0)


func inside(p: Vector3) -> bool:
	var q := to_school(p)
	var r: Array = gym.room
	return q.x > float(r[0]) - 1.0 and q.x < float(r[2]) + 1.0 and q.z > float(r[1]) - 1.0 and q.z < float(r[3]) + 1.0 and q.y > -2.0 and q.y < float(gym.roof_y)


# --- every peer -------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	stage_t += delta
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_S
		_find()
	if school == null:
		return
	if fire_wave >= 0:
		fire_age += delta
	if stage == S.DARK and power < 1.0:
		clock = maxf(clock - delta, 0.0)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_step(delta)


# The school's scene and his body, whenever they are there.
func _find() -> void:
	if not is_instance_valid(school):
		school = get_node_or_null("../Landmarks/" + SCHOOL)
		if school == null:
			return
		_cover_nodes.clear()
		for i in (gym.covers as Array).size():
			_cover_nodes.append(school.get_node_or_null("GymCover_%d" % i))
		for n: Node in [school.get_node_or_null("GymBoard"), school.get_node_or_null("GymBreaker")] + _cover_nodes:
			if n:
				n.call("setup", self)
		_looks.school_ready()
		_show()
	var found: Node3D = null
	var lairs := get_node_or_null("../Lairs")
	if lairs:
		for z: Node in lairs.get_children():
			if "net_enemy" in z and z.net_active and z.net_enemy == ENEMY:
				found = z
	boss = found
	_dress()


# Stage, name on the bar, what he holds: whenever one of them changes.
func _dress() -> void:
	if boss == null:
		return
	boss.boss_line = HunterFightRules.title(stage, t.phases)
	if boss._plate:
		boss._plate.visible = stage != S.CUT and stage != S.DARK  # his name doesn't float through the dark
	var body: CharacterAnimator = boss.body
	match stage:
		S.WAIT, S.SNIPE:
			boss.bare = false
			body.set_weapon("Rifle", "rifle_hunting")
		S.CUT, S.DARK:
			boss.bare = true
			body.set_weapon("WoodenBat_Barbed", "bat_baseball")
		_:
			boss.bare = true
			body.set_weapon("", "")


func _show() -> void:
	for i in _cover_nodes.size():
		if _cover_nodes[i]:
			_cover_nodes[i].show_hits(int(covers[i]))
	var b := school.get_node_or_null("GymBoard") if school else null
	if b:
		b.show_state(board, stage_t if board == 1 else 99.0)
	_looks.state_changed()
	_dress()


func _packet() -> Array:
	return [stage, power, board, beam, covers, fire_seed, fire_wave, fire_age, clock, stage_t]


# Host -> everyone, whenever something in it changed.
@rpc("authority", "call_local", "reliable")
func _state(p: Array) -> void:
	stage = p[0]
	power = p[1]
	board = p[2]
	beam = p[3]
	covers = p[4]
	fire_seed = p[5]
	fire_wave = p[6]
	fire_age = p[7]
	clock = p[8]
	stage_t = p[9]
	if fire_wave < 0:
		patches = PackedVector3Array()
		_patch_key = Vector2i(-1, -1)
	elif _patch_key != Vector2i(fire_seed, fire_wave):
		_patch_key = Vector2i(fire_seed, fire_wave)
		patches = HunterFightRules.fire_wave(fire_seed, fire_wave, gym.fire_area, centre(), gym.fire_clear, t.fire)
	if school:
		_show()


@rpc("authority", "call_local", "reliable")
func _fx(kind: String, a: Vector3, b: Vector3, seconds: float, who: int) -> void:
	effect.emit(kind, a, b, seconds, who)


# --- host: used by the minds ------------------------------------------------------------------------------------------

func fx(kind: String, a := Vector3.ZERO, b := Vector3.ZERO, seconds := 0.0, who := 0) -> void:
	_fx.rpc(kind, a, b, seconds, who)


func say(what: String) -> void:
	if boss:
		boss._bark(what)


func send() -> void:
	_state.rpc(_packet())


func set_beam(on: bool) -> void:
	if beam != on:
		beam = on
		send()


# Nothing of the school between two points (school frame)?
func sees(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to_world(a), to_world(b), 1)).is_empty()


func tempo() -> float:
	return HunterFightRules.tempo(here.size(), t.tempo_by_players)


# Everybody a blow can hurt: players and companions, not lying down already.
func targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if not p.health.is_dead() and inside(p.global_position):
			out.append(p)
	return out


func hurt(p: Node3D, damage: float, from: Vector2, push: float) -> void:
	p.health.apply_damage(damage, 0)
	if push > 0.0 and p.has_method("host_shove"):
		var away := flat(p.global_position) - from
		away = away.normalized() if away.length_squared() > 0.001 else Vector2.RIGHT
		p.host_shove(school.global_basis * Vector3(away.x, 0.0, away.y) * push, clampf(damage / 40.0, 0.15, 0.9))


func hit_cover(i: int, hits := 1) -> void:
	if i < 0 or i >= covers.size() or covers[i] == 0:
		return
	covers[i] = maxi(int(covers[i]) - hits, 0)
	if covers[i] == 0:
		_regrid()
	send()


# A dodgeball leaves a little fire behind.
func small_fire(at: Vector2) -> void:
	_extra_fire.append([at, float(t.brawl.balls.burn_s)])


# --- host -------------------------------------------------------------------------------------------------------------

# Zombie asks every tick: true = this fight moves him.
func host_drive(delta: float) -> bool:
	if school == null or _mind == null or boss == null:
		return false
	_mind.step(delta)
	return true


# LairDirector asks before it puts him to sleep because nobody alive is near: not while somebody lies in the gym waiting for help.
func host_holds() -> bool:
	return _waiting


func _host_step(delta: float) -> void:
	_count_players()
	if _dead():
		if stage != S.OVER:
			_over()
		return
	if stage == S.OVER:  # another world was started
		_reset()
	if boss == null:
		if stage != S.WAIT:
			_reset()
		return
	if boss.driver != self:
		boss.driver = self
		var on_hit := _on_hit.bind(boss)
		if not boss.health.damaged.is_connected(on_hit):
			boss.health.damaged.connect(on_hit)
		_reset()
	match stage:
		S.WAIT:
			if here.is_empty():
				boss.health.reset()  # nobody wears him down through the door
				stage_t = 0.0
			elif stage_t > float(t.start_s):
				say("aggro")
				_go(S.SNIPE)
		S.CUT:
			if power > 0.0 and stage_t >= float(t.cut.warn_s):
				_lights_out()
			if stage_t >= float(t.cut.down_s):
				_go(S.DARK)
		S.DARK:
			_breaker_wait -= delta
			if power < 1.0 and clock <= 0.0:
				_lights_on(0)
		S.BOARD:
			if board == 1 and stage_t >= float(t.board.warn_s) + float(t.board.fall_s):
				_board_lands()
			if board == 2 and stage_t >= float(t.board.warn_s) + float(t.board.fall_s) + float(t.board.fire_after_s):
				_go(S.BRAWL)
		S.BRAWL:
			if fire_wave < 0 or fire_age > float(t.fire.wave_s):
				fire_wave += 1
				fire_age = 0.0
				send()
			_burn_players(delta)
	if stage in [S.SNIPE, S.DARK]:
		var next := HunterFightRules.next_stage(stage, boss.health.current / boss.health.max_health, t.phases)
		if next != stage:
			_go(next)
	if not here.is_empty():
		_empty = 0.0
	elif stage != S.WAIT and not _waiting:
		_empty += delta
		if _empty > float(t.reset_s):
			say("reset")
			_reset()


# Who is in the gym. Somebody lying there waiting for help keeps the fight going, a dead one doesn't.
func _count_players() -> void:
	here.clear()
	_waiting = false
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if p.peer_id <= 0 or not inside(p.global_position):
			continue
		if not p.health.is_dead():
			here.append(p)
		elif "life" in p and p.life.is_downed():
			_waiting = true


func _go(next: int) -> void:
	stage = next
	stage_t = 0.0
	boss.health.invulnerable = stage in [S.CUT, S.BOARD]
	boss.health.damage_mult = 1.0
	match stage:
		S.SNIPE:
			_mind = HunterSniper.new(self)
			_regrid()
		S.CUT:
			fx("laser_off")
			fx("flicker", Vector3.ZERO, Vector3.ZERO, float(t.cut.warn_s))
			say("dark")
			_mind = HunterMind.new(self)
			_mind.go_to(_mind.stairs_foot())
			_mind.speed = float(t.dark.rush_speed)
		S.DARK:
			_mind = HunterDark.new(self)
		S.BOARD:
			power = float(t.looks.half_power)
			clock = 0.0
			beam = false
			board = 1
			fx("power_up")
			say("enrage")
			_mind = HunterMind.new(self)
			_mind.go_to(_away_from_board())
			_mind.speed = float(t.brawl.run_speed)
		S.BRAWL:
			fire_seed = randi() & 0xffff
			fire_wave = 0
			fire_age = 0.0
			_mind = HunterBrawl.new(self)
	send()


func _lights_out() -> void:
	power = 0.0
	clock = float(t.dark.clock_s)
	_breaker_wait = float(t.dark.breaker_wait_s)
	fx("power_down")
	send()


# who: 0 = the backup power, else the player at the breaker.
func _lights_on(who: int) -> void:
	power = 1.0
	beam = false
	fx("power_up", Vector3.ZERO, Vector3.ZERO, 0.0, who)
	send()
	if _mind is HunterDark:
		(_mind as HunterDark).lights_on()


# HunterDark at the breaker, after a while in the light.
func cut_again() -> void:
	_lights_out()


# E at the breaker (GymBreaker).
@rpc("any_peer", "call_local", "reliable")
func request_use(_index: int) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	host_breaker(sender if sender != 0 else multiplayer.get_unique_id())


func host_breaker(peer: int) -> bool:
	if stage != S.DARK or power >= 1.0 or _breaker_wait > 0.0:
		return false
	var b: Array = gym.breaker.at
	for p in here:
		if p.peer_id == peer and to_school(p.global_position + Vector3.UP).distance_to(Vector3(b[0], b[1], b[2])) <= float(t.dark.breaker_reach_m):
			_lights_on(peer)
			return true
	return false


func _away_from_board() -> Vector2:
	var out: Vector2 = _mind.at() - centre()
	out = out.normalized() if out.length() > 0.5 else Vector2.UP
	return centre() + out * (float(t.board.radius) + 5.0)


func _board_lands() -> void:
	board = 2
	fx("board_down")
	send()
	_regrid()
	for p in targets():
		var d := flat(p.global_position).distance_to(centre())
		if d <= float(t.board.radius) and to_school(p.global_position).y < 3.0:
			hurt(p, float(t.board.damage), centre(), float(t.board.push))


func _burn_players(delta: float) -> void:
	for i in range(_extra_fire.size() - 1, -1, -1):
		_extra_fire[i][1] = float(_extra_fire[i][1]) - delta
		if float(_extra_fire[i][1]) <= 0.0:
			_extra_fire.remove_at(i)
	for p in targets():
		var q := to_school(p.global_position)
		var at := Vector2(q.x, q.z)
		var hot := q.y < 1.0 and HunterFightRules.burns_at(at, fire_age, patches, t.fire)
		for f: Array in _extra_fire:
			hot = hot or (q.y < 1.0 and at.distance_to(f[0]) <= float(t.brawl.balls.burn_r))
		if not hot:
			_burn.erase(p)
			continue
		var before := float(_burn.get(p, 0.0))
		var now := before + delta
		_burn[p] = now
		var tick := float(t.fire.tick_s)
		if now > float(t.fire.grace_s) and floorf(now / tick) > floorf(before / tick):
			p.health.apply_damage(float(t.fire.damage_per_s) * tick, 0)


func _on_hit(amount: float, _peer: int, body: Node3D) -> void:
	if _mind and body == boss:
		_mind.hurt(amount)


func _dead() -> bool:
	return (boss != null and boss.health.is_dead()) or (_quests != null and QuestRules.flag_met(_quests.flags, DEAD_FLAG))


func _over() -> void:
	var fought: bool = stage != S.WAIT
	stage = S.OVER
	stage_t = 0.0
	power = 1.0
	clock = 0.0
	beam = false
	board = 2
	fire_wave = -1
	_extra_fire.clear()
	_burn.clear()
	_mind = null
	fx("laser_off")
	if fought:
		fx("power_up")
	send()


# Everything as it was before the first shot.
func _reset() -> void:
	stage = S.WAIT
	stage_t = 0.0
	_empty = 0.0
	power = 1.0
	clock = 0.0
	beam = false
	board = 0
	fire_wave = -1
	covers = _full_covers()
	_extra_fire.clear()
	_burn.clear()
	fx("laser_off")
	if boss:
		boss.health.invulnerable = false
		boss.health.damage_mult = 1.0
		boss.health.reset()
		_regrid()
		_mind = HunterMind.new(self)
		_mind.speed = float(t.brawl.run_speed)
		_mind.go_to(Vector2(gym.home[0], gym.home[1]))
	else:
		_mind = null
	send()


func _full_covers() -> PackedByteArray:
	var out := PackedByteArray()
	for c: Dictionary in gym.covers:
		out.append(int(t.snipe.cover_shots[c.kind]))
	return out


func _regrid() -> void:
	if grid == null:
		grid = ArenaGrid.new(gym.room)
	var boxes: Array = []
	var b: Dictionary = gym.bleachers
	var solids: Array = (gym.solids as Array) + [[b.x0, b.z0, b.x1, b.z1]]
	for s: Array in solids:
		boxes.append([Vector2(float(s[0]) + float(s[2]), float(s[1]) + float(s[3])) * 0.5, Vector2(float(s[2]) - float(s[0]), float(s[3]) - float(s[1])) * 0.5, 0.0])
	for i in covers.size():
		if covers[i] > 0:
			var c: Dictionary = gym.covers[i]
			var size := GymCover.size_of(str(c.kind))
			boxes.append([Vector2(c.at[0], c.at[1]), Vector2(size.x, size.z) * 0.5, deg_to_rad(float(c.yaw))])
	if board == 2:
		boxes.append([centre(), Vector2.ONE * float(gym.board.half), 0.0])
	grid.rebuild(boxes, FLOOR_R)
