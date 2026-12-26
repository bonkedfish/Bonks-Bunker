# HunterFightTest - Hunter's three phases, a reset and what a second peer sees (D-218), headless, without main.tscn: NetClock, CombatWorld,
# LairDirector, QuestDirector, DetentionFight and the gym (tests/gym_box.gd) under the same names as in Main, stand-in players.
#   1 pure rules (phases, laser, notice, 300 fire patterns with lanes to every door, balls)  2 the fight, hits checked one attack at a time
#   3 everybody leaves / dies: reset  4 a second process joins in the dark over ENet and reports its stage, power, cover, clock and boss line.
# Result: tests/_look/hunter_fight_result.txt, last line "N failure(s)". Args: --role=client is the second process; --rules only step 1.
extends Node

const OUT := "res://tests/_look/hunter_fight_result.txt"
const PORT := 28417
const S := HunterFightRules.Stage
const Box := preload("res://tests/gym_box.gd")

var _log := PackedStringArray()
var _fails := 0
var _main: Node3D
var _fight: DetentionFight
var _t: Dictionary
var _gym: Dictionary
var _me: Dummy
var _seen: Dictionary = {}    # effect kinds -> count
var _report: Dictionary = {}
var _client := false


# Stands in for a player: what enemies, CombatWorld and the fight read from one.
class Dummy extends CharacterBody3D:
	var peer_id := 1
	var team := &"players"
	var hit_radius := 0.35
	var health := Health.new()
	var life := Life.new()
	var crouched := false
	var net_crouched := false
	var shoved := 0
	var display_name := "Tester"
	class Life extends RefCounted:
		var downed := false
		func is_downed() -> bool: return downed
	func _init() -> void:
		collision_layer = 2
		collision_mask = 1
		health.name = "Health"
		add_child(health)
		var cs := CollisionShape3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.35
		c.height = 1.8
		cs.shape = c
		cs.position.y = 0.9
		add_child(cs)
	func _ready() -> void:
		add_to_group("players")
		add_to_group("hittable")
	func hit_capsule_at(_tick: float) -> Vector4: return Vector4(global_position.x, global_position.y, global_position.z, 1.8)
	func eye_position() -> Vector3: return global_position + Vector3.UP * 1.6
	func host_shove(_push: Vector3, _shake: float) -> void: shoved += 1
	func _shove(_push: Vector3, _shake: float) -> void: pass


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	_t = DataLoader.load_json(DetentionFight.TUNING_PATH)
	_gym = DataLoader.load_json(DetentionFight.LAYOUT_PATH)
	_client = "--role=client" in OS.get_cmdline_user_args()
	if _client:
		await _run_client()
		return
	_rules()
	if "--rules" in OS.get_cmdline_user_args():
		_finish()
		return
	var peer := ENetMultiplayerPeer.new()
	_check(peer.create_server(PORT, 3) == OK, "host listens")
	multiplayer.multiplayer_peer = peer
	_say(Box.build().left(120))
	await _world()
	await _fight_through()
	_finish()


# --- 1 rules ----------------------------------------------------------------------------------------------------------

func _rules() -> void:
	var ph: Array = _t.phases
	_check(HunterFightRules.phase_for(1.0, ph) == 0 and HunterFightRules.phase_for(0.6, ph) == 1 and HunterFightRules.phase_for(0.2, ph) == 2, "phase by health")
	_check(HunterFightRules.next_stage(S.SNIPE, 0.1, ph) == S.CUT and HunterFightRules.next_stage(S.DARK, 0.1, ph) == S.BOARD, "phases come one at a time, never skipped")
	var aim := Vector3(5, 0, 0)
	for i in 102:
		aim = HunterFightRules.aim_step(aim, Vector3.ZERO, i / 102.0, 1.0 / 60.0, _t.snipe)
	_check(aim.length() < 0.15, "the laser settles on somebody who stands still (%.2f m off)" % aim.length())
	var run := float(_t.snipe.lock_s) * 4.5
	_check(run > 1.2, "walking %.1f m during the lock is a miss (body 0.35 m)" % run)
	var d: Dictionary = _t.dark
	var o := Vector2.ZERO
	_check(HunterFightRules.notices(o, Vector2.RIGHT, Vector2(12, 1), true, 0.0, false, false, d), "seen in the beam at 12 m")
	_check(not HunterFightRules.notices(o, Vector2.RIGHT, Vector2(-9, 1), true, 1.0, false, false, d), "not seen behind him")
	_check(not HunterFightRules.notices(o, Vector2.RIGHT, Vector2(12, 1), false, 0.0, false, false, d), "not seen behind cover")
	_check(HunterFightRules.notices(o, Vector2.RIGHT, Vector2(-7, 1), false, 7.0, false, false, d), "heard running at 7 m")
	var worst := 0.0
	var cut := 0
	var short_ := INF
	var grid := ArenaGrid.new(_gym.room)
	var r := float(_t.fire.patch_r)
	for s in 300:
		var w := HunterFightRules.fire_wave(s * 7919, s % 5, _gym.fire_area, Vector2(_gym.centre[0], _gym.centre[1]), _gym.fire_clear, _t.fire)
		var boxes: Array = []
		for p in w:
			boxes.append([Vector2(p.x, p.y), Vector2.ONE * r * 0.9, 0.0])
			short_ = minf(short_, float(_t.fire.warn_s))
		grid.rebuild(boxes, 0.35)
		worst = maxf(worst, w.size() * PI * r * r / ((-54.5 + 87.0) * (109.0 - 53.0)))
		for z: float in _gym.doors.hall_z:
			for from: Vector2 in [Vector2(-85, 56), Vector2(-85, 106), Vector2(-58, 81), Vector2(-72, 92)]:
				var way := grid.path(from, Vector2(-52.2, z))
				if way.is_empty() or way[-1].distance_to(Vector2(-52.2, z)) > 1.0:
					cut += 1
	_check(cut == 0, "300 fire patterns: a free lane from everywhere to both doors (%d cut off)" % cut)
	_check(worst < 0.15, "at most %d %% of the floor burns at once" % roundi(worst * 100.0))
	_check(HunterFightRules.fire_wave(5, 2, _gym.fire_area, Vector2.ZERO, [], _t.fire) == HunterFightRules.fire_wave(5, 2, _gym.fire_area, Vector2.ZERO, [], _t.fire), "the same fire on every peer")
	_check(HunterFightRules.patch_heat(1.0, 0.0, _t.fire) < 0.0 and HunterFightRules.patch_heat(3.0, 0.0, _t.fire) > 0.9, "a patch glows %.1f s before it burns" % float(_t.fire.warn_s))
	var hits := [float(_t.snipe.weapon.damage), float(_t.dark.swing.damage), float(_t.board.damage), float(_t.brawl.charge.damage), float(_t.brawl.balls.damage)]
	_check(hits.max() < 80.0, "no attack takes more than %d of 100" % int(hits.max()))
	var warns := [float(_t.snipe.lock_s), float(_t.dark.swing.windup_s), float(_t.board.warn_s), float(_t.brawl.charge.windup_s), float(_t.brawl.balls.windup_s)]
	for b: Dictionary in _t.brawl.combo.blows:
		warns.append(float(b.windup_s))
	_check(warns.min() >= 0.45, "every attack is announced at least %.2f s before it lands" % warns.min())


# --- the little world -------------------------------------------------------------------------------------------------

func _world() -> void:
	_main = Node3D.new()
	_main.name = "Main"
	var clock := Node.new()
	clock.name = "NetClock"
	clock.set_script(load("res://scripts/net/net_clock.gd"))
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	cfg.add_property(NodePath(".:net_tick"))
	sync.replication_config = cfg
	clock.add_child(sync)
	_main.add_child(clock)
	for n: Array in [["Tracers", "res://scripts/fx/tracer_pool.gd", "tracers"], ["Combat", "res://scripts/combat/combat_world.gd", "combat_world"], ["Quests", "res://scripts/quests/quest_director.gd", "quests"],
			["Dialogue", "res://scripts/dialogue/dialogue_director.gd", "dialogue"], ["Lairs", "res://scripts/ai/lair_director.gd", "lair_director"]]:
		var node: Node = Node3D.new() if n[0] in ["Tracers", "Combat", "Lairs"] else Node.new()
		node.name = n[0]
		node.add_to_group(n[2])
		node.set_script(load(n[1]))
		_main.add_child(node)
	var lms := Node3D.new()
	lms.name = "Landmarks"
	var whole := "--school" in OS.get_cmdline_user_args()  # the real, built school instead of the gym alone
	var school := (load("res://world/landmarks/kearney_high.scn" if whole else Box.OUT) as PackedScene).instantiate() as Node3D
	school.name = "kearney_high"
	school.position = Vector3(1500, 3, 900)  # not at the origin, turned: every place goes through the school's frame
	school.rotation.y = 0.4
	for m: Node in school.get_children():  # only him: the others would come for the stand-in player
		if m.is_in_group("lair_spawns") and not str(m.name).ends_with("gym_boss"):
			m.free()
	lms.add_child(school)
	school.add_child(InteriorLook.new())
	_main.add_child(lms)
	_fight = DetentionFight.new()
	_fight.name = "DetentionFight"
	_main.add_child(_fight)
	_fight.effect.connect(func(kind: String, _a: Vector3, _b: Vector3, _s: float, _w: int) -> void: _seen[kind] = int(_seen.get(kind, 0)) + 1)
	add_child(_main)
	if not _client:
		_me = Dummy.new()
		_me.name = "Me"
		_main.add_child(_me)
		_put(Vector2(-64, 81))
	await _wait(1.0)


func _put(at: Vector2) -> void:
	_me.global_position = (_main.get_node("Landmarks/kearney_high") as Node3D).global_transform * Vector3(at.x, 0.2, at.y)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(what: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0 / Engine.time_scale:
		if what.call():
			return true
		await get_tree().physics_frame
	return what.call()


func _room_light() -> float:
	var p: ReflectionProbe = _fight._looks.lights._probe
	return float(p.get_meta("dim", 1.0)) if p else -1.0


func _heal() -> void:
	_me.health.current = 100.0


# --- 2..4 the fight ---------------------------------------------------------------------------------------------------

func _fight_through() -> void:
	var quests := _main.get_node("Quests")
	_check(_fight.school != null and _fight.boss == null and _fight.stage == S.WAIT, "before the talk: no boss, the gym is quiet")
	quests.host_set_flag("hunter_fight")
	_check(await _until(func() -> bool: return _fight.boss != null, 6.0), "he is there once the talk is over")
	if _fight.boss == null:
		return
	var boss: Node3D = _fight.boss
	_check(await _until(func() -> bool: return _fight.stage == S.SNIPE, 8.0), "phase 1 starts")
	# 1: onto the stand, laser, lock, shot
	_check(await _until(func() -> bool: return (_fight._mind as HunterMind).pos().y > 3.0, 15.0), "he runs up the stand (height %.1f)" % (_fight._mind as HunterMind).pos().y)
	_check(boss.boss_line == "First Period", "the bar says '%s'" % boss.boss_line)
	_put(Vector2(-68, 84))
	_check(await _until(func() -> bool: return _me.health.current < 100.0, 20.0), "standing still in the open: hit for %d" % roundi(100.0 - _me.health.current))
	_check(_seen.get("laser_on", 0) > 0 and _seen.get("lock", 0) > 0, "the laser came first (%d on, %d locked)" % [_seen.get("laser_on", 0), _seen.get("lock", 0)])
	_heal()
	var sniper: HunterSniper = _fight._mind
	_check(await _until(func() -> bool: return sniper.doing == HunterSniper.Do.LOCK, 20.0), "he aims again")
	_put(_fight.flat(_me.global_position) + Vector2(2.2, 0.0))
	await _wait(float(_t.snipe.lock_s) + 0.3)
	_check(_me.health.current == 100.0, "a step aside during the lock: missed")
	# cover breaks
	var before: int = Array(_fight.covers).reduce(func(a: int, b: int) -> int: return a + b, 0)
	var hid := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 45000.0 / Engine.time_scale and Array(_fight.covers).reduce(func(a: int, b: int) -> int: return a + b, 0) == before:
		_heal()
		var c: Array = _gym.covers[7].at  # behind the ball cart, seen from where he is
		var away := (Vector2(c[0], c[1]) - (_fight._mind as HunterMind).at()).normalized()
		_put(Vector2(c[0], c[1]) + away * 1.1)
		_me.net_crouched = true
		hid = hid or _me.health.current == 100.0
		await get_tree().physics_frame
	_me.net_crouched = false
	_check(Array(_fight.covers).reduce(func(a: int, b: int) -> int: return a + b, 0) < before, "behind cover: the shot goes into the cover")
	_fight.hit_cover(7, 9)
	await _wait(0.2)
	var node: GymCover = _fight.school.get_node("GymCover_7")
	_check(node._broken.visible and (node.get_child(0) as CollisionShape3D).disabled, "a broken cover is a heap without collision")
	# leaving: all over again
	_put(Vector2(-30, 81))
	_check(await _until(func() -> bool: return _fight.stage == S.WAIT, float(_t.reset_s) + 4.0) and boss.health.current == boss.health.max_health and _fight.covers[7] > 0, "everybody gone: health, cover and stage start over")
	boss.health.apply_damage(300.0, 1)
	await _wait(0.3)
	_check(boss.health.current == boss.health.max_health, "shooting him from outside while he waits does nothing")
	_put(Vector2(-60, 81))
	_heal()
	_check(await _until(func() -> bool: return _fight.stage == S.SNIPE, 8.0), "back in: he starts again")
	# downed: he waits, dead: he resets
	_me.health.current = 0.0
	_me.life.downed = true
	await _wait(float(_t.reset_s) + 2.0)
	_check(_fight.stage == S.SNIPE, "somebody lies there to be helped up: the fight goes on")
	_me.life.downed = false
	_check(await _until(func() -> bool: return _fight.stage == S.WAIT, float(_t.reset_s) + 4.0), "everybody dead: it starts over")
	_heal()
	_check(await _until(func() -> bool: return _fight.stage == S.SNIPE, 8.0), "and again")
	# 2: lights out
	await _until(func() -> bool: return (_fight._mind as HunterMind).pos().y > 3.0, 15.0)
	_put(Vector2(-56, 45))
	boss.health.apply_damage(boss.health.max_health * 0.4, 1)
	_check(await _until(func() -> bool: return _fight.stage == S.CUT, 1.0), "at two thirds he cuts the lights")
	var hp: float = boss.health.current
	boss.health.apply_damage(200.0, 1)
	_check(boss.health.current == hp, "no damage while the lights go")
	_check(await _until(func() -> bool: return _fight.stage == S.DARK, 6.0) and _fight.power == 0.0 and _fight.clock > 60.0 and _fight.beam, "dark: power %.1f, clock %.0f, torch on" % [_fight.power, _fight.clock])
	_check(not boss.health.invulnerable and boss.boss_line == "Lights Out", "he can be hurt again, bar '%s'" % boss.boss_line)
	await _wait(1.0)
	_check(_room_light() < 0.1, "near black: the room's own light is down to %d %%, day or night" % roundi(_room_light() * 100.0))
	_check(not _fight.host_breaker(1), "the breaker does nothing from across the hall")
	await _two_peers()
	_put(Vector2(-56, 45))
	_check(await _until(func() -> bool: return (_fight._mind as HunterMind).pos().y < 0.5, 8.0), "he is down on the floor")
	_check(await _until(func() -> bool: return _seen.get("whistle", 0) > 0, 12.0), "he whistles")
	_seen.erase("spot")
	_heal()
	var dark: HunterDark = _fight._mind
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000.0 / Engine.time_scale and _me.health.current == 100.0:
		if dark.doing == HunterDark.Do.PROWL:
			_put(_fight.grid.nearest_free(dark.at() + dark.facing() * 6.0))
		await get_tree().physics_frame
	_check(_seen.get("spot", 0) > 0 and _me.health.current < 100.0 and _me.health.current > 40.0, "in his beam: noticed (%d), then hit (health %d)" % [_seen.get("spot", 0), roundi(_me.health.current)])
	_heal()
	_fight._breaker_wait = 0.0
	_put(Vector2(_gym.breaker.stand[0], _gym.breaker.stand[1]))
	await _wait(0.1)
	_fight.request_use(0)
	await _wait(0.1)
	_check(_fight.power == 1.0 and dark.doing == HunterDark.Do.BLIND and boss.health.damage_mult > 1.0, "E at the breaker: light, he is blinded and takes more damage")
	await _wait(1.0)
	_check(_room_light() > 0.99, "and the room is as bright as before")
	_put(Vector2(-90, 45.5 + 5.0))
	_check(await _until(func() -> bool: _heal(); return _fight.power == 0.0, 60.0), "after a while he pulls the breaker again")
	_fight.clock = 0.5
	_check(await _until(func() -> bool: _heal(); return _fight.power == 1.0, 3.0), "the clock at 0:00 brings the backup power")
	_check(boss.health.damage_mult > 1.0, "and blinds him too")
	_fight.cut_again()
	await _wait(1.0)
	_put(Vector2(-30, 81))
	_check(await _until(func() -> bool: return _fight.stage == S.WAIT, float(_t.reset_s) + 4.0), "left in the dark: he resets")
	await _wait(1.0)
	_check(_room_light() > 0.99 and _fight.power == 1.0, "and the light is back")
	_put(Vector2(-60, 60))
	_heal()
	await _until(func() -> bool: return _fight.stage == S.SNIPE, 8.0)
	boss.health.apply_damage(boss.health.max_health * 0.4, 1)
	await _until(func() -> bool: _heal(); return _fight.stage == S.DARK, 8.0)
	# 3: the board, the fire, the brawl
	_put(Vector2(-72, 81))
	_heal()
	boss.health.damage_mult = 1.0
	boss.health.apply_damage(boss.health.current - boss.health.max_health * 0.3, 1)
	_check(await _until(func() -> bool: return _fight.stage == S.BOARD, 1.0) and _fight.board == 1, "at one third the scoreboard gives way")
	await _wait(float(_t.board.warn_s) - 0.3)
	_check(_me.health.current == 100.0, "%.1f s of warning under it" % float(_t.board.warn_s))
	_check(await _until(func() -> bool: return _fight.board == 2, 3.0) and _me.health.current < 60.0 and _me.health.current > 0.0, "it lands: %d damage in the circle, not deadly" % roundi(100.0 - _me.health.current))
	_heal()
	_put(Vector2(-60, 60))
	_check(await _until(func() -> bool: return _fight.stage == S.BRAWL and _fight.patches.size() > 5, 5.0), "the court burns in %d patches" % _fight.patches.size())
	boss.health.current = boss.health.max_health * 0.3
	var brawl: HunterBrawl = _fight._mind
	# fire: stand in a patch
	await _until(func() -> bool: return _fight.fire_age > 6.0, 8.0)
	_heal()
	var in_fire := 100.0
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2500.0 / Engine.time_scale:
		_put(Vector2(_fight.patches[0].x, _fight.patches[0].y))
		if _seen.get("blow", 0) == 0:
			in_fire = _me.health.current
		await get_tree().physics_frame
	_check(_me.health.current < 100.0 and _me.health.current > 40.0, "standing in the fire burns (health %d after 2.5 s)" % roundi(_me.health.current))
	for k: String in ["swing", "charge", "ball"]:
		_seen.erase(k)
	var got := {}
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 70000.0 / Engine.time_scale and got.size() < 4:
		_heal()
		var d := 1.6 if not got.has("combo") else (10.0 if not got.has("charge") else (15.0 if not got.has("balls") else 12.0))
		if brawl.doing == HunterBrawl.Do.CLOSE_IN:
			var p := _fight.grid.nearest_free(brawl.at() + (Vector2(-72, 95) - brawl.at()).normalized().rotated(0.5) * d)
			_put(p)
		match brawl.doing:
			HunterBrawl.Do.COMBO: got.combo = true
			HunterBrawl.Do.CHARGE: got.charge = true
			HunterBrawl.Do.BALLS: got.balls = true
			HunterBrawl.Do.DAZED: got.dazed = true
		if got.size() == 3 and brawl.doing == HunterBrawl.Do.CHARGE_UP:  # a wall behind you: he runs into it
			brawl._to = brawl._from + (Vector2(_fight.centre()) - brawl._from).normalized() * 30.0
		await get_tree().physics_frame
	_check(got.has("combo") and got.has("charge") and got.has("balls"), "he used his fists, a charge and dodgeballs (%s)" % ", ".join(got.keys()))
	_check(got.has("dazed"), "a charge into something solid dazes him")
	var r: Array = _gym.room
	var q := brawl.at()
	_check(q.x > float(r[0]) and q.x < float(r[2]) and q.y > float(r[1]) and q.y < float(r[3]) and brawl.pos().y > -0.5 and brawl.pos().y < 3.6, "he is still in the gym (%s, height %.2f)" % [q.round(), brawl.pos().y])
	# the end
	boss.health.apply_damage(5000.0, 1)
	_check(await _until(func() -> bool: return _fight.stage == S.OVER, 2.0) and QuestRules.flag_met(quests.flags, "boss_hunter_conner_dead"), "he falls: flag set, the fight is over")
	_check(_fight.fire_wave < 0 and _fight.power == 1.0 and _fight.board == 2, "fire out, light on, the board stays down")
	_put(Vector2(-60, 81))
	await _wait(3.0)
	_check(_fight.stage == S.OVER, "and it stays over")


# --- 4 the second peer ------------------------------------------------------------------------------------------------

func _two_peers() -> void:
	var others := [0]
	multiplayer.peer_connected.connect(func(id: int) -> void: others[0] = id)
	_fight.clock = 90.0
	Engine.time_scale = 1.0
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy", "res://tests/hunter_fight_test.tscn", "--", "--role=client"] + (["--school"] if "--school" in OS.get_cmdline_user_args() else []))
	var t0 := Time.get_ticks_msec()
	while _report.is_empty() and Time.get_ticks_msec() - t0 < 60000:
		_heal()
		_fight.boss.health.current = maxf(_fight.boss.health.current, _fight.boss.health.max_health * 0.5)
		await get_tree().physics_frame
	_check(not _report.is_empty(), "a second peer joined in the dark and answered (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if not _report.is_empty():
		_say("   it saw: " + str(_report))
		_check(int(_report.stage) == S.DARK and float(_report.power) == 0.0, "it sees phase 2 in the dark")
		_check(absf(float(_report.clock) - _fight.clock) < 3.0, "its scoreboard agrees (%.0f / %.0f)" % [float(_report.clock), _fight.clock])
		_check(str(_report.line) == "Lights Out" and _report.boss_near, "it sees him where he is, bar '%s'" % str(_report.line))
		_check(int(_report.covers) == Array(_fight.covers).reduce(func(a: int, b: int) -> int: return a + b, 0), "the same cover stands")
		_check(bool(_report.bar), "it has the boss bar too")
		_check(int(_report.lamps_on) == 0, "its lamps are out")
	if OS.is_process_running(pid):
		OS.kill(pid)
	Engine.time_scale = float(_speed())


@rpc("any_peer", "call_remote", "reliable")
func _tell(what: Dictionary) -> void:
	_report = what


func _run_client() -> void:
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", PORT)
	multiplayer.multiplayer_peer = peer
	multiplayer.server_disconnected.connect(func() -> void: get_tree().quit())
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit())
	await _world()
	await _until(func() -> bool: return _fight.boss != null and _fight.stage != S.WAIT, 30.0)
	await _wait(2.5)
	var on := 0
	for l in _fight._looks.lights._main:
		on += 1 if l.visible else 0
	_tell.rpc_id(1, {"stage": _fight.stage, "power": _fight.power, "clock": _fight.clock, "covers": Array(_fight.covers).reduce(func(a: int, b: int) -> int: return a + b, 0),
		"line": _fight.boss.boss_line if _fight.boss else "", "lamps_on": on, "bar": _fight.boss != null and _fight.boss.is_in_group("bosses"), "boss_near": _fight.boss != null and _fight.inside(_fight.boss.global_position), "effects": _seen.keys()})
	await _wait(60.0)
	get_tree().quit()


func _speed() -> float:
	return 1.0


# --- report -----------------------------------------------------------------------------------------------------------

func _finish() -> void:
	_say("%d failure(s)" % _fails)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_say(("PASS " if ok else "FAIL ") + what)


func _say(s: String) -> void:
	print("HUNTER: " + s)
	_log.append(s)
