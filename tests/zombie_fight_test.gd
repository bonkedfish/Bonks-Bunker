# ZombieFightTest - D-214 real Zombie nodes in a small yard (headless, no map; also runs in the full game): a blow
# arrives when attack_windup ends, a hit moves the struck part the way of the shot, damage and stagger are as before, a
# killed zombie falls, its body stays lying when the host puts it back in the pool and the zombie wears a fresh one, a
# feigner falls the same way and gets back up, crawlers fall without legs, the limits on corpses and falling bodies
# hold, and what it all costs. Prints "N failure(s)"; writes tests/_look/zombie_fight_test.txt.
# Depends on: scenes/zombie.tscn, tests/fall_yard.gd, Corpses, BloodFx, NetClock, EnemyDB.
extends Node3D

const ZOMBIE := preload("res://scenes/zombie.tscn")
const Yard := preload("res://tests/fall_yard.gd")

class Target:  # stands in for a player
	extends Node3D
	var health := Health.new()
	var peer_id := 1
	var hit_radius := 0.35
	var team := &"players"
	var hurt_at := -1.0
	func _init() -> void:
		add_child(health)
		add_to_group("players")

var _log := PackedStringArray()
var _fails := 0
var _yard: Node3D
var _cam: Camera3D
var _me: Target


func _ready() -> void:
	ZombieScare.load_tuning()
	ZombieScare.roles_off = true
	_yard = Yard.new()
	add_child(_yard)
	var clock := NetClock.new()
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	sync.replication_config = SceneReplicationConfig.new()
	clock.add_child(sync)
	add_child(clock)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.position = Vector3(0, 1.7, 7)
	_cam.current = true
	_me = Target.new()
	add_child(_me)
	await _ticks(5)
	await _strikes()
	await _hits()
	await _death()
	await _feign()
	await _crawler()
	await _limits()
	_say("%d failure(s)" % _fails)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/zombie_fight_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	ZombieScare.roles_off = false
	get_tree().quit()


func _spawn(id: String, at: Vector3, yaw := 0.0, n := 0) -> Node:
	var z := ZOMBIE.instantiate()
	z.name = "Zombie%d" % n
	z.net_enemy = id
	add_child(z)
	z.setup(EnemyDB.get_enemy(id), 5.0, 1.0)
	z.activate(at, yaw)
	return z


func _strikes() -> void:
	for id: String in ["zombie_shambler", "zombie_runner", "zombie_brute"]:
		var z := _spawn(id, Vector3.ZERO)
		var def := EnemyDB.get_enemy(id)
		_me.position = Vector3(0, 0, -1.2)
		_me.health.reset()
		await _ticks(12)
		var seen := {}
		var worst := 0.0
		var blow := -1
		var hurt := -1
		var hp: float = _me.health.current
		for i in 60 * 9:
			await get_tree().physics_frame
			if z.body.fight.striking != "":
				seen[z.body.fight.striking] = true
			if z.body.fight.contact:
				blow = i
			if _me.health.current < hp - 0.01:
				hurt = i
				hp = _me.health.current
			if blow >= 0 and hurt >= 0 and absi(blow - hurt) < 12:
				worst = maxf(worst, absi(blow - hurt) / 60.0)
				blow = -1
				hurt = -1
			_me.health.current = maxf(_me.health.current, 60.0)
			hp = _me.health.current
		_check(seen.size() >= 2, "%s: varies its attacks (%s)" % [id, ", ".join(seen.keys())])
		_check(worst <= 0.034, "%s: the blow arrives with the damage (worst %.0f ms apart, windup %.2f s)" % [id, worst * 1000.0, float(def.attack_windup)])
		z.queue_free()
		await _ticks(2)
	_me.position = Vector3(0, 0, 500)


func _hits() -> void:
	var z := _spawn("zombie_shambler", Vector3.ZERO)
	z.set_physics_process(false)
	var skel: Skeleton3D = z.body.skeleton()
	var rig := BodyRig.of(z.body._model_id, skel)
	for t: Array in [["head", 0.92, 0.0], ["chest", 0.7, 0.12], ["pelvis", 0.52, 0.0], ["calf_l", 0.16, 0.12]]:
		z.activate(Vector3.ZERO, 0.0)
		for i in 30:
			z._update_visuals(1.0 / 60.0)
		var part := rig.parts[rig.by_name[t[0]]]
		var a := skel.global_transform * skel.get_bone_global_pose(part.bone).origin
		if part.tip >= 0:
			a = a.lerp(skel.global_transform * skel.get_bone_global_pose(part.tip).origin, 0.5)
		if t[0] == "head":  # the bone sits under the skull: aim at the middle of the head
			a += (skel.global_basis * skel.get_bone_global_pose(part.bone).basis * Basis(part.rest_rot).inverse() * rig.up).normalized() * 0.11
		if t[0] == "chest":
			a += Vector3(0.14, 0.05, 0)
		var dir := Vector3(0, 0, 1)  # from its front, going back
		BloodFx.of(get_tree()).note_shot(a - dir * 6.0, Vector3(a.x, a.y, -0.33))  # shots end on the hit capsule
		var before := _head(z)
		var pelvis := _at(z, "pelvis")
		z.health.apply_damage(20.0, 1)  # under stagger_from: springs only
		var moved := Vector3.ZERO
		var drop := 0.0
		var part_seen := ""
		for i in 24:
			z._update_visuals(1.0 / 60.0)
			part_seen = z.body.fight.react.last_part if part_seen == "" else part_seen
			var d := _head(z) - before
			if d.length() > moved.length():
				moved = d
			drop = maxf(drop, pelvis.y - _at(z, "pelvis").y)
		_check(part_seen.trim_suffix("_l").trim_suffix("_r").trim_prefix("thigh") == str(t[0]).trim_suffix("_l"), "a shot at the %s moves the %s" % [t[0], part_seen])
		match str(t[0]):
			"head", "chest": _check(moved.z > 0.05, "%s shot throws the head back %.2f m" % [t[0], moved.z])
			"pelvis": _check(moved.y < -0.03 or moved.z < -0.03, "belly shot folds it (head %.2f m forward, %.2f m down)" % [-moved.z, -moved.y])
			"calf_l": _check(drop > 0.02, "leg shot: the knees give %.2f m" % drop)
		_check(is_equal_approx(z.health.current, 180.0), "damage is what it was")
	z._stagger_left = 0.0
	z.health.reset()
	z._last_hp = z.health.current
	z.health.apply_damage(40.0, 1)
	z._update_visuals(1.0 / 60.0)
	var want := minf(0.2 * 2.5, 0.8) / float(z.size)
	_check(absf(z._stagger_left - want) < 0.02, "host stagger as D-175: %.2f s" % z._stagger_left)
	var t0 := Time.get_ticks_usec()
	for i in 300:
		z.body.fight.react.hit(skel, Vector3(0, 1.4, 0), Vector3(0, 0, -1), 0.4, ZombieGait.tuning().hit)
		z.body.fight.react.apply(skel, 1.0 / 60.0, ZombieGait.tuning().hit, true)
	_say("a reacting zombie: %.3f ms a step (springs + the hit itself)" % ((Time.get_ticks_usec() - t0) / 300000.0))
	t0 = Time.get_ticks_usec()
	z.body.fight.start("slam", 0.6)
	for i in 60:
		z.body.fight._step_strike(skel, 0.001)
	_say("a striking zombie: %.3f ms a step more" % ((Time.get_ticks_usec() - t0) / 60000.0))
	z.queue_free()
	await _ticks(2)


func _death() -> void:
	var c := Corpses.of(get_tree())
	for id: String in ["zombie_shambler", "zombie_runner", "zombie_bloater", "raider_gunner"]:
		var z := _spawn(id, Vector3.ZERO)
		await _ticks(20)
		var old: CharacterAnimator = z.body
		var n := c.lying.size()
		var looked := _look_of(old)
		z.health.apply_damage(z.health.max_health, 1)
		await _ticks(2)
		_check(old.limp >= 1.0 and c.ragdoll_of(old) != null, "%s: falls as a ragdoll" % id)
		_check(z.net_active and z.health.is_dead(), "%s: still the host's dead zombie for corpse_seconds" % id)
		z._life += 1  # its own timer off: put back by hand below, so the cost can be measured
		await _ticks(50)
		var t0 := Time.get_ticks_usec()
		z.deactivate()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		_check(c.lying.size() == n + 1 and old.is_visible_in_tree() and z.body != old, "%s: the body stays, the zombie wears another (%.1f ms)" % [id, ms])
		_check(z.body._model_id == old._model_id and z.body.name == "Body" and z.body.limp == 0.0, "%s: the same model, standing" % id)
		await _ticks(440)
		_check(c.ragdoll_of(old) == null, "%s: has settled" % id)
		z.activate(Vector3(3, 0, 0), 0.0)
		await _ticks(10)
		_check(_look_of(old) == looked, "%s: the corpse keeps its skin, hair, hat and hands" % id)
		_check(_head(z).y > _low_idle(z) and absf(_head(z).x - 3.0) < 1.0 and z.visible, "%s: back on its feet elsewhere (head at %.2f m, its idles %.2f)" % [id, _head(z).y, _low_idle(z)])
		z.queue_free()
		await _ticks(2)


func _feign() -> void:
	ZombieScare.roles_off = false
	var z := _spawn("zombie_shambler", Vector3.ZERO)
	for s in 500:
		var r := ScareRules.roles(s, ZombieScare.tuning.roles.zombie_shambler, ZombieScare.tuning)
		if r.get("feigner", false) and not r.get("crawler", false):
			z.net_style = s
			break
	z.health.down_once = true
	await _ticks(20)
	var body: CharacterAnimator = z.body
	z.health.apply_damage(500.0, 1)
	await _ticks(3)
	_check(z.net_pose == ZombieScare.Pose.DOWN and body.limp >= 1.0, "a feigner falls the same way")
	await _ticks(130)
	_check(_head(z).y < 0.7, "and lies there (head at %.2f m)" % _head(z).y)
	var t := 0
	while z.net_pose == ZombieScare.Pose.DOWN and t < 400:
		await get_tree().physics_frame
		t += 1
	var before := _head(z)
	await _ticks(2)
	_check(body.limp == 0.0 and _head(z).distance_to(before) < 0.25, "getting up starts from where it lay (jump %.2f m)" % _head(z).distance_to(before))
	await _ticks(200)
	_check(z.net_pose == ZombieScare.Pose.NORMAL and _head(z).y > _low_idle(z) and z.body == body, "it is up again (head at %.2f m, its idles %.2f)" % [_head(z).y, _low_idle(z)])
	z.queue_free()
	await _ticks(2)


func _crawler() -> void:
	var z := _spawn("zombie_shambler", Vector3.ZERO)
	for s in 500:
		if ScareRules.roles(s, ZombieScare.tuning.roles.zombie_shambler, ZombieScare.tuning).get("crawler", false):
			z.net_style = s
			break
	z.health.down_once = false
	await _ticks(30)
	var lying: CharacterAnimator = z.body
	_say("crawler: head at %.2f m before, roles %s, clip %s, hidden %s" % [_head(z).y, z._scare.roles.get("crawler"), z.body._current, z.body._hidden_bones])
	z.health.apply_damage(500.0, 1)
	await _ticks(90)
	var sk := lying.skeleton()
	var hy: float = (sk.global_transform * sk.get_bone_global_pose(BodyRig.of(lying._model_id, sk).bone("head")).origin).y
	_check(lying.limp >= 1.0 and hy < 0.6 and hy > -0.05, "a crawler dies lying (head at %.2f m)" % hy)
	z.queue_free()
	await _ticks(2)
	ZombieScare.roles_off = true


func _limits() -> void:
	var c := Corpses.of(get_tree())
	var pool: Array[Node] = []
	for i in 14:
		pool.append(_spawn("zombie_shambler", Vector3((i % 7) * 1.4 - 4.0, 0, -1.5 * floorf(i / 7.0)), 0.0, i))
	await _ticks(20)
	var tb := Time.get_ticks_usec()
	await _ticks(20)
	_say("14 zombies standing: %.1f ms for two frames" % ((Time.get_ticks_usec() - tb) / 10000.0))
	var peak := 0
	var worst := 0.0
	for round_i in 3:
		for z: Node in pool:
			z.health.apply_damage(9999.0, 1)
		var t0 := Time.get_ticks_usec()
		await get_tree().physics_frame
		await get_tree().physics_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		for i in 100:
			await get_tree().physics_frame
			var n := 0
			for r in c.falling:
				n += 1 if r.active else 0
			peak = maxi(peak, n)
		await _ticks(10)
		for z: Node in pool:
			_check(not z.net_active, "dead zombies go back to the pool after corpse_seconds") if z.net_active else null
			z.activate(Vector3((pool.find(z) % 7) * 1.4 - 4.0, 0, -1.5 * floorf(pool.find(z) / 7.0)), 0.0)
		await _ticks(10)
	_check(peak <= c.falling.size(), "at most %d bodies fall at once (saw %d)" % [c.falling.size(), peak])
	_check(c.lying.size() <= c._max + 4, "at most %d corpses (+4 sinking): %d" % [c._max, c.lying.size()])
	_say("14 killed in one step: %.1f ms for two frames" % worst)
	_check(c._spares.size() <= int(BodyRig.tuning().corpses.spares), "spare bodies are capped (%d)" % c._spares.size())
	for z in pool:
		z.queue_free()
	await _ticks(60 * 5)
	_check(c.lying.size() <= c._max, "after the sinking: %d corpses" % c.lying.size())


# Materials and per-body shader values of a body (its skin and cloth tone, blood, hair / hat / hands).
func _look_of(a: CharacterAnimator) -> Array:
	var out := []
	for m: Node in a.skeleton().find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.skin == null:
			continue
		for s in mi.get_surface_override_material_count():
			out.append(mi.get_surface_override_material(s))
		for p: String in ["parts", "skin_tint", "cloth_tint", "blood", "dust"]:
			out.append(mi.get_instance_shader_parameter(p))
	return out


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _at(z: Node, part: String) -> Vector3:
	var s: Skeleton3D = z.body.skeleton()
	return s.global_transform * s.get_bone_global_pose(BodyRig.of(z.body._model_id, s).bone(part)).origin


func _head(z: Node) -> Vector3:
	return _at(z, "head")


func _say(what: String) -> void:
	_log.append(what)
	print(what)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_say(("ok   " if ok else "FAIL ") + what)


# D-214 Z1: how high this model's head is at least in its own idle clips, three quarters of that (its habits: stoop, hanging head, lower hips) -
# the Warrok stands with its head at chest height, so no one number fits all.
func _low_idle(z: Node3D) -> float:
	var a := CharacterAnimator.new()
	add_child(a)
	a.set_model(z.body._model_id)
	a.scale = z.body.scale
	var low := INF
	for c: String in CharacterAnimator.IDLES:
		if a._player.has_animation(str(a._def.clips.get(c, ""))):
			a._player.play(str(a._def.clips[c]))
			for i in 4:
				a._player.seek(a._player.current_animation_length * i / 4.0, true)
				low = minf(low, (a.skeleton().global_transform * a.skeleton().get_bone_global_pose(ArmIK.bone(a.skeleton(), "Head"))).origin.y)
	a.free()
	return low * 0.75
