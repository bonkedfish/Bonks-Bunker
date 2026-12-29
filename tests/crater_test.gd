# CraterTest - D-224 C: the bomb crater headless, without main.tscn: NetClock, CombatWorld, LairDirector, QuestDirector and the built landmark under the same names as in
# Main, stand-in players.
#   1 data: the squares it owns, loot tables, enemies, the reward gun known everywhere, quest places   2 rules: radiation, waves and boulders, eruptions
#   3 ground: no hole under 6000 rays, the outer line fits the field, a capsule walks down and up both ways, nobody climbs a wall
#   4 with --cells=<folder> (carved by carve_crater.tscn): the walk map leads from the field to the pool   5 the fight, phase by phase, reset, death
#   6 a second process joins over ENet in phase 2 and reports what it sees.
# Result: tests/_look/crater_result.txt, last line "N failure(s)". Args: --part=<numbers>, --role=client = the second process. Depends on: hunter_fight_test.gd (Dummy).
extends Node

const OUT := "res://tests/_look/crater_result.txt"
const PORT := 28431
const S := CraterFightRules.Stage
const HunterTest := preload("res://tests/hunter_fight_test.gd")

var _log := PackedStringArray()
var _fails := 0
var _main: Node3D
var _crater: Node3D
var _fight: CraterFight
var _me: Node3D
var _seen := {}
var _report := {}
var _client := false
var _d: Dictionary
var _t: Dictionary


class Body extends HunterTest.Dummy:   # with the timed effects a player has
	var effects := Fx.new()
	var inventory: Object = null
	class Fx extends RefCounted:
		var net_effects := {}
		var left := {}
		func host_add(id: String, doses := 1.0) -> void:
			var e: Dictionary = EffectRules.defs()[id]
			left[id] = minf(float(left.get(id, 0.0)) + float(e.seconds) * doses, float(e.seconds) * float(e.max_doses))
			net_effects[id] = ceili(float(left[id]))
		func host_level(id: String) -> float:
			return float(left.get(id, 0.0)) / float(EffectRules.defs()[id].seconds)
		func pass_(delta: float) -> void:
			for id: String in left.keys():
				left[id] = float(left[id]) - delta
				net_effects[id] = ceili(float(left[id]))
				if float(left[id]) <= 0.0:
					left.erase(id)
					net_effects.erase(id)
	func _physics_process(delta: float) -> void:
		effects.pass_(delta)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	_d = DataLoader.load_json("res://data/landmarks/bomb_crater.json")
	_t = DataLoader.load_json(CraterFight.TUNING_PATH)
	var parts := "123456"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			parts = a.trim_prefix("--part=")
	_client = "--role=client" in OS.get_cmdline_user_args()
	if _client:
		await _run_client()
		return
	if "1" in parts:
		_data()
	if "2" in parts:
		_rules()
	if "3" in parts or "5" in parts or "4" in parts or "6" in parts:
		var peer := ENetMultiplayerPeer.new()
		_check(peer.create_server(PORT, 3) == OK, "host listens")
		multiplayer.multiplayer_peer = peer
		await _world()
	if "3" in parts:
		await _ground()
	if "4" in parts:
		await _walk_map()
	if "5" in parts:
		await _fight_through("6" in parts)
	_finish()


func _check(ok: bool, what: String) -> void:
	_say(("ok    " if ok else "FAIL  ") + what)
	_fails += 0 if ok else 1


func _say(s: String) -> void:
	print(s)
	_log.append(s)


func _finish() -> void:
	_say("%d failure(s)" % _fails)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
	get_tree().quit(1 if _fails > 0 else 0)


# --- 1 ---------------------------------------------------------------------------------------------------------------

func _data() -> void:
	var shape := CraterShape.new(_d)
	var lm: Dictionary = DataLoader.load_json("res://data/map/landmarks.json").bomb_crater
	_check(preload("res://tools/landmarks/crater/crater_field.gd").check(lm, shape).is_empty(), "landmarks.json has the crater's place and squares")
	var bad := PackedStringArray()
	for l: Dictionary in _d.loot:
		if LootDB.get_table(str(l.table)).is_empty():
			bad.append(str(l.table))
	for s: Array in _d.spawns + [[0, _d.boss.enemy]]:
		var e := EnemyDB.get_enemy(str(s[1]))
		if e.is_empty():
			bad.append(str(s[1]))
		for i: String in e.get("drops", {}):
			if not ItemDB.has_item(i):
				bad.append(i)
	_check(bad.is_empty(), "loot tables, enemies and drops exist %s" % [bad])
	var gun := str((EnemyDB.get_enemy(str(_d.boss.enemy)).drops as Dictionary).keys()[0])
	var known := 0
	for p: String in ["weapons/weapon_anims", "weapons/hand_grips", "weapons/gun_parts", "weapons/gun_feel", "art/weapon_wear"]:
		known += 1 if FileAccess.get_file_as_string("res://data/%s.json" % p).contains("\"%s\"" % gun) else 0
	_check(not WeaponDB.get_weapon(gun).is_empty() and ItemDB.has_item(gun) and known == 5, "the reward %s is a weapon and known to hands, parts, feel and wear (%d of 5)" % [gun, known])
	_check(EffectRules.has_effect("radiation") and ItemDB.has_item("iodine_tablets"), "the radiation storm's effect and its tablets")
	for c: String in ["aggro", "root", "call", "enrage", "reset", "death"]:
		if DialogueDB.barks("yield_" + c).is_empty():
			_check(false, "no line yield_" + c)
	var q: Dictionary = QuestRules.defs().get("sq_yield", {})
	_check(q.has("objectives") and (q.objectives as Array).size() == 5, "quest The Yield")
	for id: String in QuestSites.defs():
		if id.begins_with("yield_"):
			_check(QuestSites.check(QuestSites.defs()[id]) == "", "quest site %s" % id)


# --- 2 ---------------------------------------------------------------------------------------------------------------

func _rules() -> void:
	var rt := DataLoader.load_json("res://data/tuning/radiation.json")
	var z: Dictionary = rt.zones.bomb_crater
	var rim := RadiationRules.dose_at(Vector3(100, 8, 0), z)
	var low := RadiationRules.dose_at(Vector3(62, -14, 0), z)
	var bottom := RadiationRules.dose_at(Vector3(38, -25, 0), z)
	var pool := RadiationRules.dose_at(Vector3(5, -27, 0), z)
	_check(rim < low and low < bottom and bottom < pool and RadiationRules.dose_at(Vector3(130, 2, 0), z) == 0.0, "radiation by depth: rim %.1f, low ledge %.1f, floor %.1f, pool %.1f, field 0" % [rim, low, bottom, pool])
	var defs := EffectRules.defs()
	var secs := float(defs.radiation.seconds)
	var a_min := func(place: float) -> float: return float(EffectRules.mods({"radiation": place}, defs).hurt_per_second) * 60.0 + RadiationRules.scald(place, rt) * 60.0
	_check(a_min.call(low) == 0.0 and a_min.call(bottom) > 4.0 and a_min.call(bottom) < 15.0 and a_min.call(pool) > 120.0, "health a minute, filled up: ledge %.0f, floor %.0f, pool %.0f" % [a_min.call(low), a_min.call(bottom), a_min.call(pool)])
	var have := 0.0
	var hurts := 0
	for i in 240:
		have = maxf(have + RadiationRules.add(have, bottom, 1.0, 1.0, secs, rt) - 1.0 / secs, 0.0)
		hurts += 1 if have <= 1.5 else 0
	_check(absf(have - bottom) < 0.05 and hurts > 25, "after four minutes on the floor a body holds what the floor gives (%.2f of %.2f); it starts to hurt after %d s" % [have, bottom, hurts])
	var haz := DataLoader.load_json("res://data/tuning/weather_hazards.json")
	var worn := HazardRules.exposure("rad", ["helmet_riot", "chest_kevlar", "legs_riot"], haz)
	_check(bottom * worn < 1.5, "in the best armor the floor does not hurt (%.2f doses)" % (bottom * worn))
	var covers: Array = []
	for c: Array in _d.arena.covers:
		covers.append([Vector2.from_angle(deg_to_rad(float(c[0]))) * float(c[1]), float(_t.wave.cover_half_m)])
	var c0: Vector2 = covers[0][0]
	_check(CraterFightRules.sheltered(c0 * 1.1, covers) and not CraterFightRules.sheltered(c0 * 0.8, covers) and not CraterFightRules.sheltered(c0.rotated(0.35), covers), "a wave does not get behind a boulder")
	var far := 0.0
	for i in 720:   # from everywhere on the floor somebody reaches shelter while the pool gathers itself
		var p := Vector2.from_angle(TAU * i / 720.0) * lerpf(22.0, 44.0, fposmod(i * 0.618, 1.0))
		var best := INF
		for c: Array in covers:
			best = minf(best, p.distance_to((c[0] as Vector2) + (c[0] as Vector2).normalized() * 2.4))
		far = maxf(far, best)
	var time := far / 6.5
	_check(time < float(_t.wave.warn_s) + 0.6, "the farthest way to shelter is %.0f m: %.1f s of running, the wave needs %.1f s and its way" % [far, time, float(_t.wave.warn_s)])
	var ok := true
	for s in 200:
		var pts := CraterFightRules.eruptions(s, PackedVector2Array([Vector2(30, 0)]), 10, Vector2(22, 44), _t.erupt)
		ok = ok and pts.size() == 10 and pts[0] == Vector2(30, 0) and pts == CraterFightRules.eruptions(s, PackedVector2Array([Vector2(30, 0)]), 10, Vector2(22, 44), _t.erupt)
		for i in range(1, pts.size()):
			for j in i:
				ok = ok and pts[i].distance_to(pts[j]) >= float(_t.erupt.radius) * 2.0 + float(_t.erupt.gap_m) - 0.01
	_check(ok, "200 eruptions: one under you, a way out between all of them, the same for everybody")
	var ph: Array = _t.phases
	_check(CraterFightRules.next_stage(S.PLANTING, 0.05, ph) == S.ROOTING and CraterFightRules.next_stage(S.GERMINATION, 0.05, ph) == S.RISING, "no phase is skipped")
	var hits := [_t.swing.damage, _t.slam.damage, _t.throw.damage, _t.charge.damage, _t.erupt.damage, _t.wave.damage]
	var warns := [_t.swing.windup_s, _t.slam.windup_s, _t.throw.windup_s, float(_t.charge.windup_s) * 0.5, _t.erupt.warn_s, _t.wave.warn_s]
	_check(hits.max() < 40.0 and warns.min() > 0.55, "the hardest blow takes %d of 100, every one is shown at least %.2f s before" % [int(hits.max()), warns.min()])


# --- the little world ------------------------------------------------------------------------------------------------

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
	_crater = (load(str(_d.out_path)) as PackedScene).instantiate() as Node3D
	_crater.name = "bomb_crater"
	_crater.position = Vector3(_d.map[0], -8.141, _d.map[1])
	for m: Node in _crater.get_children():   # only him: the others would come for the stand-in player
		if m.is_in_group("lair_spawns") and str(m.name) != str(_d.boss.marker):
			m.free()
	_fight = _crater.get_node("CraterFight")
	_fight.effect.connect(func(kind: String, _a: Vector3, _b: Vector3, _s: float, _w: int) -> void: _seen[kind] = int(_seen.get(kind, 0)) + 1)
	_fight.spots.connect(func(_p: PackedVector2Array, _s: float) -> void: _seen.erupt = int(_seen.get("erupt", 0)) + 1)
	lms.add_child(_crater)
	_main.add_child(lms)
	add_child(_main)
	if not _client:
		_me = Body.new()
		_me.name = "Me"
		_main.add_child(_me)
		_put(Vector2(0, 150))
	await _wait(1.0)


func _put(p: Vector2, lift := 0.2) -> void:
	_me.global_position = _crater.global_transform * Vector3(p.x, _hit_y(p) + lift, p.y)


# Local height of what a ray from above finds, -INF = nothing.
func _hit_y(p: Vector2, mask := 1) -> float:
	var from := _crater.global_transform * Vector3(p.x, 60.0, p.y)
	var hit := _main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 120.0, mask))
	return (_crater.global_transform.affine_inverse() * (hit.position as Vector3)).y if not hit.is_empty() else -INF


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(what: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		if what.call():
			return true
		await get_tree().physics_frame
	return what.call()


func _heal() -> void:
	_me.health.current = 100.0
	_me.effects.left.clear()
	_me.effects.net_effects.clear()


# --- 3 ---------------------------------------------------------------------------------------------------------------

func _ground() -> void:
	var shape := CraterShape.new(_d)
	var holes := 0
	var off := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 6000:
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 158.0
		if not shape.owns(p.x, p.y) or not shape.owns(p.x + 0.01, p.y + 0.01):
			continue
		var y := _hit_y(p)
		if y == -INF or y < -30.0:
			holes += 1
		elif p.length() < 100.0:
			off = maxf(off, _fight.ground(p) - y)
	_check(holes == 0, "6000 rays: the ground is closed (%d holes)" % holes)
	_check(off < 0.3, "the fight knows the ground's height (at most %.2f m over what a ray finds)" % off)
	for id: String in ["haul", "scramble"]:
		var pts := shape.track_points(id)
		var line := PackedVector2Array()
		for i in range(0, pts.size(), 3):
			line.append(Vector2(pts[i].x, pts[i].z))
		var down := await _walk(line)
		line.reverse()
		var up := await _walk(line)
		_check(down == "" and up == "", "the way '%s' (%.0f m) can be walked down and up %s%s" % [id, pts.size() * 0.8, down, up])
	var over := 0
	for i in 16:   # straight at the walls from the low ledge and the floor
		var a := TAU * i / 16.0
		_put(Vector2.from_angle(a) * 48.0)
		var top := await _push_out(a)
		if top > -3.0 and not (rad_to_deg(a) > 40.0 and rad_to_deg(a) < 100.0):
			over += 1
	_check(over == 0, "nobody walks straight up the walls (%d of 16 places)" % over)
	_put(Vector2(0, 150))
	_say("      (two minutes on the floor with him awake left the stand-in %.0f health)" % _me.health.current)


# "" = got there, else where it stopped.
func _walk(line: PackedVector2Array) -> String:
	_put(line[0], 0.1)
	_me.velocity = Vector3.ZERO
	var stuck := 0.0
	for goal in line:
		while true:
			var here := _fight.flat(_me.global_position)
			var to := goal - here
			if to.length() < 1.2:
				break
			var was := here
			_step(to.normalized() * 6.0)
			await get_tree().physics_frame
			stuck = stuck + 1.0 if _fight.flat(_me.global_position).distance_to(was) < 0.03 else 0.0
			if stuck > 45.0:
				var b := _me as CharacterBody3D
				for i in b.get_slide_collision_count():
					var c := b.get_slide_collision(i)
					_say("      against %s %s, normal %s" % [(c.get_collider() as Node).name, c.get_collider_shape().name if c.get_collider_shape() else "", c.get_normal().snapped(Vector3.ONE * 0.01)])
				return "- stuck at %s, height %.1f" % [here.round(), _fight.to_place(_me.global_position).y]
	return ""


func _push_out(a: float) -> float:
	var best := -INF
	for i in 420:
		_step(Vector2.from_angle(a) * 6.0)
		await get_tree().physics_frame
		best = maxf(best, _fight.to_place(_me.global_position).y)
	return best


func _step(v: Vector2) -> void:
	var b := _me as CharacterBody3D
	b.velocity = Vector3(v.x, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 / 60.0, v.y)
	b.move_and_slide()


# --- 4 ---------------------------------------------------------------------------------------------------------------

func _walk_map() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells="):
			dir = a.trim_prefix("--cells=")
	if dir == "":
		_say("      (no --cells: the walk map is not looked at)")
		return
	ResourceLoader.set_abort_on_missing_resources(false)
	var holder := Node3D.new()
	_main.add_child(holder)
	for k: String in ["36_13", "37_13", "36_14", "37_14"]:
		holder.add_child((load("%s/cell_%s.scn" % [dir, k]) as PackedScene).instantiate())
	await _wait(1.5)
	var map := _main.get_world_3d().navigation_map
	for b: Array in [["37_13 | 37_14", Vector2(150, -72), Vector2(150, -56)], ["36_13 | 37_13", Vector2(-72, -170), Vector2(-56, -170)], ["36_14 | 37_14", Vector2(-72, 165), Vector2(-56, 165)], ["haul at 37_13 | 37_14", Vector2(55, -68), Vector2(61, -59)]]:
		var u := _crater.global_transform * Vector3((b[1] as Vector2).x, _hit_y(b[1]), (b[1] as Vector2).y)
		var v := _crater.global_transform * Vector3((b[2] as Vector2).x, _hit_y(b[2]), (b[2] as Vector2).y)
		var way := NavigationServer3D.map_get_path(map, u, v, true)
		_check(not way.is_empty() and way[-1].distance_to(v) < 1.5, "walk maps join at %s (%.1f m off)" % [b[0], way[-1].distance_to(v) if not way.is_empty() else INF])
	for from: Array in [[Vector2(166, 74), "the road's end in the east"], [Vector2(40, 175), "the field in the south"], [Vector2(-150, -120), "the field in the north-west"]]:
		var a := _crater.global_transform * Vector3((from[0] as Vector2).x, 0.0, (from[0] as Vector2).y)
		var b := _crater.global_transform * Vector3(-21, -25.2, -12)
		var ask := NavigationPathQueryParameters3D.new()
		ask.map = map
		ask.start_position = a
		ask.target_position = b
		ask.path_search_max_polygons = 0
		var res := NavigationPathQueryResult3D.new()
		NavigationServer3D.query_path(ask, res)
		var way := res.path
		var end := way[-1].distance_to(b) if not way.is_empty() else INF
		var length := 0.0
		for i in range(1, way.size()):
			length += way[i].distance_to(way[i - 1])
		_check(end < 2.5, "from %s to the pool: %.0f m, %d corners, ends %.1f m off" % [from[1], length, way.size(), end])
	var gaps := 0
	var worst := 0.0
	var where_ := Vector2.ZERO
	for q in 720:
		var a := TAU * q / 720.0
		var last := INF
		for k in 160:
			var p := Vector2.from_angle(a) * (134.0 + k * 0.25)
			var from := _crater.global_transform * Vector3(p.x, 60.0, p.y)
			var hit := _main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 120.0, 1 | 16))
			if hit.is_empty():
				gaps += 1
				where_ = p
				last = INF
				continue
			var y: float = hit.position.y if str((hit.collider as Node).name) in ["Terrain", "CraterGround"] else INF
			if y != INF and last != INF and absf(y - last) > worst:
				worst = absf(y - last)
				where_ = p
			last = y
	_check(gaps == 0, "no gap where the crater meets the map (115200 rays across its line, %d misses, last at %s)" % [gaps, where_])
	_check(worst < 0.3, "and no step there: at most %.2f m on 25 cm, at %s" % [worst, where_.round()])
	var left := 0
	for n: Node in holder.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		var size := mm.buffer.size() / maxi(mm.instance_count, 1)
		for i in (mm.instance_count if size >= 12 else 0):
			var k := i * size
			if absf(mm.buffer[k]) + absf(mm.buffer[k + 1]) + absf(mm.buffer[k + 2]) > 0.1 and _fight.flat(Vector3(mm.buffer[k + 3], 0, mm.buffer[k + 11]) + (n as Node3D).global_position).length() < 130.0:
				left += 1
	_check(left == 0, "no plant or prop of the field stands in the crater (%d)" % left)
	holder.queue_free()


# --- 5 ---------------------------------------------------------------------------------------------------------------

func _fight_through(two: bool) -> void:
	var quests := _main.get_node("Quests")
	_heal()   # he may have beaten the stand-in to death while it tried the walls in part 3, and nobody wakes for the dead: that was "he is there ..." failing (D-227)
	_check(await _until(func() -> bool: return _fight.boss == null and _fight.stage == S.WAIT, 10.0), "from the field: nobody is awake down there")
	_put(Vector2(-22, -61))
	_check(await _until(func() -> bool: return _fight.boss != null, 25.0), "he is there when somebody comes to the ledges")
	var boss: Node3D = _fight.boss
	if boss == null:
		return
	_check(_me.health.current > 0.0 and _main.get_node("Lairs").host_body(str(_d.boss.marker)) == boss, "a living player woke him, at his own marker")
	_check(boss._height > 4.5, "he is %.1f m tall" % boss._height)
	boss.health.apply_damage(300.0, 1)
	await _wait(0.3)
	_check(boss.health.current == boss.health.max_health and _fight.stage == S.WAIT, "shooting him from the ledge while he sleeps does nothing")
	var g := _fight.ground(_fight.flat(boss.global_position))
	_check(absf(_fight.to_place(boss.global_position).y - g) < 0.4, "he stands on the ground (%.2f m over it)" % (_fight.to_place(boss.global_position).y - g))
	_put(Vector2(40, 10))
	_heal()
	_check(await _until(func() -> bool: return _fight.stage == S.PLANTING, 5.0) and boss.boss_line == "Planting", "on the floor: phase 1, the bar says '%s'" % boss.boss_line)
	var before := _fight.flat(boss.global_position)
	_check(await _until(func() -> bool: _heal(); return _fight.flat(boss.global_position).distance_to(before) > 3.0, 8.0), "he comes for you")
	# the ground breaks open under somebody who stands still
	await _until(func() -> bool: return _fight._mind._act == "" and _fight._mind._flying.is_empty(), 6.0)
	_fight._mind._rest = 6.0
	_fight._erupt_in = 0.05
	_seen.erase("erupt")
	await _until(func() -> bool: return _seen.has("erupt"), 3.0)
	_heal()
	await _wait(1.0)
	var early: float = _me.health.current
	await _wait(1.0)
	_check(early > 95.0 and _me.health.current < 90.0, "the ground breaks open under you after a warning: %d damage" % roundi(100.0 - _me.health.current))
	_check(_me.effects.net_effects.has("radiation"), "and leaves you irradiated")
	# each attack, asked for by distance
	for a: Array in [["throw", 22.0, "throw"], ["swing", 3.5, "blow"]]:
		_seen.erase(a[2])
		_heal()
		var hurt := false
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 25000 and not hurt:
			_fight._erupt_in = 9.0
			if _fight._mind._act == "" and _fight._mind._flying.is_empty():
				var at := _fight.flat(boss.global_position)
				_put((at + (Vector2(at.y, -at.x)).normalized() * float(a[1])).limit_length(43.0))
			hurt = _me.health.current < 88.0
			if not hurt:
				_heal()   # the pool beside him scalds a little: only a blow counts
			await get_tree().physics_frame
		_check(hurt and (_seen.has(a[2]) or _seen.has("slammed")), "%s lands on somebody who stands there: %d damage" % [a[0], roundi(100.0 - _me.health.current)])
	# leaving
	_put(Vector2(0, 150))
	_check(await _until(func() -> bool: return _fight.stage == S.WAIT, float(_t.reset_s) + 4.0) and boss.health.current == boss.health.max_health, "everybody gone: he starts over")
	_put(Vector2(40, 10))
	_heal()
	await _until(func() -> bool: return _fight.stage == S.PLANTING, 6.0)
	_me.health.current = 0.0
	_me.life.downed = true
	await _wait(float(_t.reset_s) + 2.0)
	_check(_fight.stage == S.PLANTING, "somebody lies there to be helped up: the fight goes on")
	_me.life.downed = false
	_heal()
	# phase 2
	boss.health.damage_mult = 1.0
	boss.health.apply_damage(boss.health.current - boss.health.max_health * 0.6, 1)
	_check(await _until(func() -> bool: return _fight.stage == S.ROOTING, 1.0), "at two thirds he goes to the pool")
	var hp: float = boss.health.current
	boss.health.apply_damage(200.0, 1)
	_check(boss.health.current == hp, "and cannot be hurt meanwhile")
	_put(Vector2.from_angle(deg_to_rad(48)) * 42.5)   # behind a boulder
	_check(await _until(func() -> bool: _heal(); return _seen.has("call") and _alive() >= int(_t.call.count_by_players[0]), 6.0), "he calls %d of the dead" % _alive())
	await _until(func() -> bool: return _fight._wave_age >= 0.0, 8.0)
	_put(Vector2.from_angle(deg_to_rad(48)) * 42.5)
	_heal()
	_kill_called()
	await _until(func() -> bool: return _fight._wave_age < 0.0, 6.0)
	_check(_me.health.current > 99.0, "behind a boulder the wave does nothing (health %d)" % roundi(_me.health.current))
	_check(await _until(func() -> bool: _heal(); return _fight.stage == S.GERMINATION, 12.0) and not boss.health.invulnerable, "phase 2: he can be hurt again")
	if two:
		await _two_peers()
	_kill_called()
	# a charge into a boulder
	var mind: CraterMind = _fight._mind
	var stunned := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not stunned:
		_heal()
		_fight._erupt_in = 9.0
		_fight._call_in = 60.0
		mind._cool.throw = 5.0
		if mind._act == "":
			mind._cool.charge = 0.0
			var c: Vector2 = _fight.covers[0][0]   # behind a boulder, seen from him
			var away := (c - mind.at()).normalized()
			_put(c + away * 4.0)
		stunned = mind.stunned()
		await get_tree().physics_frame
	await get_tree().physics_frame
	_check(stunned and _seen.has("crash") and boss.health.damage_mult > 1.2, "a charge into a boulder stuns him, he takes x%.1f" % boss.health.damage_mult)
	_check(boss._height > 0.0 and _fight.to_place(boss.global_position).y > -29.0 and mind.at().length() < 50.0, "he is still on the floor %s" % mind.at().round())
	# phase 3
	boss.health.damage_mult = 1.0
	boss.health.apply_damage(boss.health.current - boss.health.max_health * 0.3, 1)
	await _until(func() -> bool: return _fight.stage == S.RISING, 1.0)
	_check(await _until(func() -> bool: _heal(); return _fight.stage == S.HARVEST, 12.0) and boss.boss_line == "Harvest", "at one third: phase 3, '%s'" % boss.boss_line)
	_seen.erase("wave")
	_check(await _until(func() -> bool: _heal(); _fight._erupt_in = 5.0; return _seen.has("wave"), 12.0), "the pool gathers itself")
	_kill_called()
	await _until(func() -> bool: return _fight._wave_age >= 0.0, 5.0)
	_put(Vector2.from_angle(deg_to_rad(28)) * 40.0)
	_heal()
	await _until(func() -> bool: return _fight._wave_age < 0.0, 6.0)
	_check(_me.health.current < 80.0 and _me.health.current > 30.0, "in the open the wave takes %d" % roundi(100.0 - _me.health.current))
	# more players: tougher and quicker, never without warning
	_check(CraterFightRules.by_players(6, _t.toughness_by_players) < 0.5 and CraterFightRules.by_players(1, _t.toughness_by_players) == 1.0, "six players: a hit counts for %d %%" % roundi(CraterFightRules.by_players(6, _t.toughness_by_players) * 100.0))
	boss.health.damage_mult = 1.0
	boss.health.apply_damage(9000.0, 1)
	_check(await _until(func() -> bool: return _fight.stage == S.OVER, 2.0) and QuestRules.flag_met(quests.flags, CraterFight.DEAD_FLAG), "he falls: flag set, the fight is over")
	await _wait(1.0)
	_check(_alive() == 0, "the dead he called fall with him")
	_heal()
	await _wait(2.0)
	_check(_fight.stage == S.OVER, "and it stays over")


func _alive() -> int:
	var n := 0
	for z: Node in _main.get_node("Lairs").get_children():
		if "net_enemy" in z and z.net_active and z.net_enemy != CraterFight.ENEMY and not z.health.is_dead():
			n += 1
	return n


func _kill_called() -> void:
	for z: Node in _main.get_node("Lairs").get_children():
		if "net_enemy" in z and z.net_active and z.net_enemy != CraterFight.ENEMY and not z.health.is_dead():
			z.health.apply_damage(9999.0, 1)


# --- 6 ---------------------------------------------------------------------------------------------------------------

func _two_peers() -> void:
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy", "res://tests/crater_test.tscn", "--", "--role=client"])
	var t0 := Time.get_ticks_msec()
	while _report.is_empty() and Time.get_ticks_msec() - t0 < 90000:
		_heal()
		_fight._erupt_in = 5.0
		_fight.boss.health.current = maxf(_fight.boss.health.current, _fight.boss.health.max_health * 0.5)
		await get_tree().physics_frame
	_check(not _report.is_empty(), "a second peer joined in phase 2 and answered (%.0f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if not _report.is_empty():
		_say("      it saw: " + str(_report))
		_check(int(_report.stage) == S.GERMINATION and str(_report.line) == "Germination" and bool(_report.bar), "it sees phase 2 and the boss bar '%s'" % str(_report.line))
		_check(float(_report.off) < 3.0, "it sees him where he is (%.1f m off)" % float(_report.off))
	if OS.is_process_running(pid):
		OS.kill(pid)


@rpc("any_peer", "call_remote", "reliable")
func _tell(what: Dictionary) -> void:
	what["off"] = (what.at as Vector3).distance_to(_fight.boss.global_position) if _fight.boss else INF
	_report = what


func _run_client() -> void:
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", PORT)
	multiplayer.multiplayer_peer = peer
	multiplayer.server_disconnected.connect(func() -> void: get_tree().quit())
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit())
	await _world()
	await _until(func() -> bool: return _fight.boss != null and _fight.stage != S.WAIT, 40.0)
	await _wait(3.0)
	_tell.rpc_id(1, {"stage": _fight.stage, "line": _fight.boss.boss_line if _fight.boss else "", "bar": _fight.boss != null and _fight.boss.is_in_group("bosses"),
		"at": _fight.boss.global_position if _fight.boss else Vector3.ZERO, "effects": _seen.keys()})
	await _wait(60.0)
	get_tree().quit()
