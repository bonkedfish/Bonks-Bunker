# CraterFight - D-224 C: the fight with The Yield at the bottom of the bomb crater. A node of the landmark's scene ("bomb_crater/CraterFight", every peer).
#   1 Planting      he walks the fused floor, swings, slams, throws boulders; the ground breaks open under you (CraterMind)
#   2 Germination   he wades into the pool, calls the dead, the pool breaks loose once; then charges too - into a boulder he stuns himself
#   3 Harvest       radiation waves from the pool every few seconds: get behind one of the big boulders or up on a ledge
# The body is an ordinary LairDirector body (marker crater_boss): health, drops, flags, death and corpse stay with Zombie / LairDirector.
# Host: finds that body, becomes its `driver` (Zombie.host_drive), judges every blow. Nobody alive or downed on the floor for reset_s: everything starts
# over; until somebody comes down he takes no harm, so nobody shoots him asleep from the rim. Every peer: _state (stage, waves on or off) to everybody
# and whoever joins; _fx and _spots are the warnings and sounds; CraterLooks draws them. Rules: CraterFightRules (pure). Numbers: data/tuning/crater_fight.json.
# Places: data/landmarks/bomb_crater.json "arena" (landmark's frame). Depends on: CraterMind, CraterLooks, CraterPlace (dose, pool), LairDirector (group
#   "lair_director"), QuestDirector (group "quests"), NetState.
class_name CraterFight
extends Node3D

const TUNING_PATH := "res://data/tuning/crater_fight.json"
const LAYOUT_PATH := "res://data/landmarks/bomb_crater.json"
const ENEMY := "the_yield"
const DEAD_FLAG := "boss_the_yield_dead"
const CHECK_S := 0.25
const S := CraterFightRules.Stage

signal effect(kind: String, a: Vector3, b: Vector3, seconds: float, who: int)
signal spots(points: PackedVector2Array, seconds: float)
signal stage_changed

var t: Dictionary
var arena: Dictionary
var covers: Array = []            # [Vector2 middle, half width]
var boss: Node3D                  # his body on this peer, null = asleep or gone
var stage := S.WAIT               # every peer
var stage_t := 0.0
var here: Array[Node3D] = []      # host: players alive on the floor
var _mind: CraterMind
var _check := 0.0
var _empty := 0.0
var _waiting := false
var _wave_in := -1.0              # host: seconds until a wave breaks loose, < 0 = none on its way
var _wave_age := -1.0             # host: seconds since it did
var _wave_hit := {}
var _next_wave := 0.0
var _spots: Array = []            # host: [PackedVector2Array, seconds left]
var _erupt_in := 0.0
var _call_in := 0.0
var _called: Array[String] = []   # host: markers of the dead he called
var _serial := 0
var _rooted := {}                 # what has happened in a stage between the phases
var _quests: Node
var _lairs: Node
var _heights: HeightMapShape3D
var _height_data: PackedFloat32Array


func _ready() -> void:
	add_to_group("crater_fight")
	t = DataLoader.load_json(TUNING_PATH)
	arena = DataLoader.load_json(LAYOUT_PATH).get("arena", {})
	if t.is_empty() or arena.is_empty():
		set_physics_process(false)
		return
	for c: Array in arena.covers:
		covers.append([Vector2.from_angle(deg_to_rad(float(c[0]))) * float(c[1]), float(t.wave.cover_half_m)])
	var looks := CraterLooks.new()
	looks.name = "Looks"
	add_child(looks)
	looks.setup(self)
	NetState.on_join(self, func(id: int) -> void:
		if multiplayer.is_server():
			_state.rpc_id(id, stage, stage_t))


# --- places --------------------------------------------------------------------------------------------------------

func to_place(world: Vector3) -> Vector3:
	return global_transform.affine_inverse() * world


func flat(world: Vector3) -> Vector2:
	var q := to_place(world)
	return Vector2(q.x, q.z)


# Height of the ground at p, read from the crater's own collider (crater_ground.gd: 1 m, turned a quarter).
func ground(p: Vector2) -> float:
	if _heights == null:
		var c := get_node_or_null("../CraterGround/HeightMap") as CollisionShape3D
		if c == null:
			return float(arena.floor_y)
		_heights = c.shape as HeightMapShape3D
		_height_data = _heights.map_data
	var n := _heights.map_width
	var half := (n - 1) * 0.5
	var x := clampf(p.x + half, 0.0, n - 1.001)
	var z := clampf(p.y + half, 0.0, n - 1.001)
	var x0 := int(x)
	var z0 := int(z)
	var i := x0 * n + n - 1 - z0   # this corner; one more in x is a whole row on, one more in z the number before
	return lerpf(lerpf(_height_data[i], _height_data[i + n], x - x0), lerpf(_height_data[i - 1], _height_data[i + n - 1], x - x0), z - z0)


func spot(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x, ground(p) + lift, p.y)


func on_floor(world: Vector3) -> bool:
	var q := to_place(world)
	return Vector2(q.x, q.z).length() < float(t.wake_r) and q.y < float(t.wake_y)


# --- every peer ----------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	stage_t += delta
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_S
		_find()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_step(delta)


func _find() -> void:
	if _lairs == null:
		_lairs = get_tree().get_first_node_in_group("lair_director")
		_quests = get_tree().get_first_node_in_group("quests")
		if _lairs == null:
			return
	var found: Node3D = null
	for z: Node in _lairs.get_children():
		if "net_enemy" in z and z.net_active and z.net_enemy == ENEMY:
			found = z
	if found != boss:
		boss = found
		stage_changed.emit()
	if boss:
		boss.boss_line = CraterFightRules.title(stage, t.phases)


@rpc("authority", "call_local", "reliable")
func _state(new_stage: int, seconds: float) -> void:
	stage = new_stage
	stage_t = seconds
	if boss:
		boss.boss_line = CraterFightRules.title(stage, t.phases)
	stage_changed.emit()


@rpc("authority", "call_local", "reliable")
func _fx(kind: String, a: Vector3, b: Vector3, seconds: float, who: int) -> void:
	effect.emit(kind, a, b, seconds, who)


@rpc("authority", "call_local", "reliable")
func _erupt(points: PackedVector2Array, seconds: float) -> void:
	spots.emit(points, seconds)


# --- host: used by the mind ----------------------------------------------------------------------------------------

func fx(kind: String, a := Vector3.ZERO, b := Vector3.ZERO, seconds := 0.0, who := 0) -> void:
	_fx.rpc(kind, a, b, seconds, who)


func say(what: String) -> void:
	if boss:
		boss._bark(what)


func tempo() -> float:
	return CraterFightRules.by_players(here.size(), t.tempo_by_players)


# Everybody a blow can hurt: players and companions who are not down already, anywhere in the hole.
func targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if not p.health.is_dead() and flat(p.global_position).length() < 95.0:
			out.append(p)
	return out


func hurt(p: Node3D, damage: float, from: Vector2, push: float, dose := 0.0) -> void:
	p.health.apply_damage(damage, 0)
	if push > 0.0 and p.has_method("host_shove"):
		var away := flat(p.global_position) - from
		away = away.normalized() if away.length_squared() > 0.001 else Vector2.RIGHT
		p.host_shove(global_basis * Vector3(away.x, 0.0, away.y) * push, clampf(damage / 40.0, 0.2, 0.9))
	if dose > 0.0 and "effects" in p:
		p.effects.host_add("radiation", dose)


# --- host ----------------------------------------------------------------------------------------------------------

func host_drive(delta: float) -> bool:
	if _mind == null or boss == null:
		return false
	_mind.step(delta)
	return true


# LairDirector asks before it puts him to sleep: not while somebody lies on the floor waiting for help.
func host_holds() -> bool:
	return _waiting


func _host_step(delta: float) -> void:
	_count_players()
	if _dead():
		if stage != S.OVER:
			_over()
		return
	if stage == S.OVER:   # another world was started
		_reset()
	if boss == null:
		if stage != S.WAIT:
			_reset()
		return
	if boss.driver != self:
		boss.driver = self
		_mind = CraterMind.new(self)
		_reset()
	boss.health.damage_mult = CraterFightRules.by_players(here.size(), t.toughness_by_players) * (float(t.exposed_mult) if _mind.stunned() else 1.0)
	match stage:
		S.WAIT:
			if here.is_empty():
				boss.health.reset()
				stage_t = 0.0
			elif stage_t > float(t.start_s):
				say("aggro")
				_go(S.PLANTING)
		S.PLANTING, S.GERMINATION, S.HARVEST:
			_ground_breaks(delta)
			if stage == S.HARVEST:
				_next_wave -= delta
				if _next_wave <= 0.0 and _wave_in < 0.0:
					_start_wave()
			if stage != S.PLANTING:
				_call_in -= delta
				if _call_in <= 0.0:
					_call_dead()
			var next := CraterFightRules.next_stage(stage, boss.health.current / boss.health.max_health, t.phases)
			if next != stage:
				_go(next)
		S.ROOTING:
			_between(t.root, S.GERMINATION)
		S.RISING:
			_between(t.rise, S.HARVEST)
	_step_spots(delta)
	_step_wave(delta)
	if not here.is_empty():
		_empty = 0.0
	elif stage != S.WAIT and not _waiting:
		_empty += delta
		if _empty > float(t.reset_s):
			say("reset")
			_reset()


func _count_players() -> void:
	here.clear()
	_waiting = false
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if p.peer_id <= 0 or not on_floor(p.global_position):
			continue
		if not p.health.is_dead():
			here.append(p)
		elif "life" in p and p.life.is_downed():
			_waiting = true


func _go(next: int) -> void:
	stage = next
	stage_t = 0.0
	_rooted.clear()
	boss.health.invulnerable = stage in [S.ROOTING, S.RISING]
	match stage:
		S.PLANTING:
			_erupt_in = 7.0
			_mind.go_on()
		S.ROOTING:
			_mind.to_pool()
			fx("roar", to_place(boss.global_position))
			say("root")
		S.GERMINATION:
			_erupt_in = 5.0
			_call_in = float(t.call.again_s)
			_mind.go_on()
		S.RISING:
			_mind.to_pool()
			fx("roar", to_place(boss.global_position))
			say("enrage")
		S.HARVEST:
			_next_wave = 3.0
			_erupt_in = 9.0
			_call_in = float(t.call.again_s) * 0.6
			_mind.go_on()
	_state.rpc(stage, stage_t)


# He stands in the pool and cannot be hurt; the dead come; the pool breaks loose once.
func _between(o: Dictionary, next: int) -> void:
	if o.has("call_after_s") and stage_t > float(o.call_after_s) and not _rooted.has("call"):
		_rooted.call = true
		_call_dead()
	if o.has("wave_at_s") and stage_t > float(o.wave_at_s) - float(t.wave.warn_s) and not _rooted.has("wave"):
		_rooted.wave = true
		_start_wave()
	if stage_t > float(o.seconds):
		_go(next)


func _ground_breaks(delta: float) -> void:
	_erupt_in -= delta
	if _erupt_in > 0.0 or _wave_in >= 0.0:   # never both at once: a wave means standing still behind a rock
		return
	var phase: int = {S.PLANTING: 0, S.GERMINATION: 1, S.HARVEST: 2}[stage]
	_erupt_in = float(t.erupt.cooldown_s[phase]) * tempo()
	var at := PackedVector2Array()
	for p in here:
		at.append(flat(p.global_position) + _speed_of(p) * 0.35)
	var n := int(CraterFightRules.by_players(here.size(), t.erupt.count_by_players)) + phase * 2
	var points := CraterFightRules.eruptions(randi() & 0xffffff, at, n, Vector2(float(arena.pool_r) + 3.0, float(arena.r) - 2.0), t.erupt)
	_spots.append([points, float(t.erupt.warn_s)])
	_erupt.rpc(points, float(t.erupt.warn_s))


func _speed_of(p: Node3D) -> Vector2:
	var v: Vector3 = p.velocity if "velocity" in p else Vector3.ZERO
	v = global_basis.inverse() * v
	return Vector2(v.x, v.z)


func _step_spots(delta: float) -> void:
	for i in range(_spots.size() - 1, -1, -1):
		_spots[i][1] = float(_spots[i][1]) - delta
		if float(_spots[i][1]) > 0.0:
			continue
		for p in targets():
			var q := flat(p.global_position)
			for s: Vector2 in _spots[i][0]:
				if s.distance_to(q) <= float(t.erupt.radius) and to_place(p.global_position).y < ground(s) + float(t.reach_up_m):
					hurt(p, float(t.erupt.damage), s, float(t.erupt.push), float(t.erupt.dose))
					break
		_spots.remove_at(i)


func _start_wave() -> void:
	_wave_in = float(t.wave.warn_s)
	_next_wave = float(t.wave.every_s) * tempo()
	fx("wave", Vector3.ZERO, Vector3.ZERO, _wave_in)


func _step_wave(delta: float) -> void:
	if _wave_in >= 0.0:
		_wave_in -= delta
		if _wave_in < 0.0:
			_wave_age = 0.0
			_wave_hit.clear()
	if _wave_age < 0.0:
		return
	_wave_age += delta
	var r := CraterFightRules.wave_r(_wave_age, t.wave)
	for p in targets():
		var q := flat(p.global_position)
		if _wave_hit.has(p) or q.length() > r:
			continue
		_wave_hit[p] = true
		if to_place(p.global_position).y < float(t.wave.top_y) and not CraterFightRules.sheltered(q, covers):
			hurt(p, float(t.wave.damage), Vector2.ZERO, float(t.wave.push), float(t.wave.dose))
	if r > float(t.wave.to_r):
		_wave_age = -1.0


# --- the dead he calls: markers of LairDirector, as in QuestWaves ---

func _call_dead() -> void:
	_call_in = float(t.call.again_s) * tempo()
	if _lairs == null:
		return
	var alive := 0
	for m in _called:
		if _lairs.host_body(m) != null:
			alive += 1
	var n := mini(int(CraterFightRules.by_players(here.size(), t.call.count_by_players)), int(t.call.most_alive) - alive)
	if n <= 0:
		return
	fx("call", spot(Vector2.ZERO), Vector3.ZERO, 0.0, n)
	say("call")
	var turn := randf() * TAU
	for i in n:
		var m := Marker3D.new()
		_serial += 1
		m.name = "crwave_%d" % _serial
		m.set_meta("enemy", str(t.call.enemies[i % (t.call.enemies as Array).size()]))
		m.set_meta("wake_m", 90.0)
		add_child(m)
		var p := Vector2.from_angle(turn + TAU * i / n) * float(t.call.ring_r)
		m.position = spot(p, 0.1)
		m.rotation.y = atan2(-p.x, -p.y) + PI
		m.add_to_group("lair_spawns")
		_called.append(str(m.name))
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if _lairs and not here.is_empty():
			_lairs.host_noise(here[0].global_position, 80.0))


func _send_home() -> void:
	for m in _called:
		var n := get_node_or_null(m)
		if n:
			n.queue_free()
	_called.clear()
	if _lairs:
		_lairs.host_release("crwave_")


func _dead() -> bool:
	return (boss != null and boss.health.is_dead()) or (_quests != null and QuestRules.flag_met(_quests.flags, DEAD_FLAG))


func _over() -> void:
	var fought: bool = stage != S.WAIT
	_clear()
	_mind = null
	for m in _called:   # the last of them fall with him
		var b: Node3D = _lairs.host_body(m) if _lairs else null
		if b and not b.health.is_dead():
			b.health.apply_damage(b.health.max_health * 2.0, 0)
		var n := get_node_or_null(m)
		if n:
			n.remove_from_group("lair_spawns")
	_called.clear()
	stage = S.OVER
	if fought:
		fx("over")
	_state.rpc(stage, 0.0)


func _clear() -> void:
	stage_t = 0.0
	_empty = 0.0
	_wave_in = -1.0
	_wave_age = -1.0
	_spots.clear()


func _reset() -> void:
	_clear()
	_send_home()
	stage = S.WAIT
	if boss:
		boss.health.invulnerable = false
		boss.health.reset()
		if _mind == null:
			_mind = CraterMind.new(self)
		_mind.go_home()
	fx("calm")
	_state.rpc(stage, 0.0)
