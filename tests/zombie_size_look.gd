# ZombieSizeLook — D-140 zombie size, movement, sound and presence. Checks: model heights +20%, the new brute /
# heavy bloater / tall runner types, hit capsules matching the drawn size while the movement collider stays
# 1.8 x 0.35 (doorways, navmesh), slower step cadence for bigger bodies, sway / lurch / lean actually moving the
# body, footfalls and rumble sounds present and pitched lower for bigger bodies, a hit shoving the player and
# shaking the camera, rags and darker skin. Screenshots: a lineup (shambler, brute, heavy bloater, tall runner, a
# 1.8 m survivor) in front of a house's front door frame - third person, first person face to face, from 25 m, at
# noon, dawn and dusk - and a brute mid-stride. Perf: the street with 8 mixed zombies walking.
# Results: tests/_look/zombie_size_result.txt (ends with the failure count); zsize_*.png.
# Depends on: tests/look_bench.gd, ZombieDirector pool, Zombie, ZombieGait, CharacterAnimator, Sfx, the baked
# cells' index.json house_examples.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const TYPES := ["zombie_shambler", "zombie_brute", "zombie_bloater_heavy", "zombie_runner_tall"]

var b: Node
var lineup: Array = []  # physics is off on the lineup: the test drives their visuals (animation) itself
var surv: CharacterAnimator


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz zombie size", "zsize")
	var bt := ZombieGait.tuning()
	b.check(not bt.is_empty() and bt.has("gait") and bt.has("sound") and bt.has("attack"), "data/tuning/zombie_body.json loads")
	for t: String in ["zombie_brute", "zombie_bloater_heavy", "zombie_runner_tall"]:
		b.check(not EnemyDB.get_enemy(t).is_empty(), "%s is in enemies.json" % t)
	b.check(Sfx.pick("zombie_step") != null and Sfx.pick("zombie_rumble") != null, "zombie_step and zombie_rumble sounds load")
	b.hour(12.5)
	var ex: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json").get("house_examples", {})
	var door: Array = ex.get("porch", ex.get("house", []))
	b.check(not door.is_empty(), "a house front door to stand them by")
	var dp := Vector3(door[0], door[1], door[2]) if not door.is_empty() else Vector3.ZERO
	var out := Vector3(door[3], 0, door[4]).normalized() if not door.is_empty() else Vector3.BACK
	await b.go(dp + out * 6.0 + Vector3.UP * 3.0)
	var side := out.cross(Vector3.UP).normalized()
	var zd: Node = get_tree().get_first_node_in_group("zombie_director")
	var bodies: Array = []
	for i in TYPES.size():
		var z: Node = zd._pool[i]
		z.net_enemy = TYPES[i]
		var at: Vector3 = dp + out * 3.2 + side * (float(i) - 1.0) * 1.3
		at.y = b.ground_y(at)
		z.activate(at, atan2(-out.x, -out.z))  # facing out of the door, toward the camera
		z.set_physics_process(false)
		bodies.append(z)
	lineup = bodies.duplicate()
	surv = CharacterAnimator.new()
	add_child(surv)
	surv.set_model("mx_bonk")
	var sp: Vector3 = dp + out * 3.2 + side * 3.0  # clear of the porch roof (ground_y hits the first thing below)
	surv.global_position = Vector3(sp.x, b.ground_y(sp), sp.z)
	surv.rotation.y = atan2(-out.x, -out.z)
	await get_tree().create_timer(1.0).timeout
	var want := {"zombie_shambler": [2.0, 2.2], "zombie_brute": [2.25, 2.35], "zombie_bloater_heavy": [2.6, 2.75], "zombie_runner_tall": [2.4, 2.5]}
	for z: Node in bodies:
		var r: Array = want[z.net_enemy]
		b.check(z._height >= r[0] and z._height <= r[1], "%s hit capsule %.2f m tall (drawn height), radius %.2f" % [z.net_enemy, z._height, z.hit_radius])
		var cap := z.collider.shape as CapsuleShape3D
		b.check(is_equal_approx(cap.height, 1.8) and is_equal_approx(cap.radius, 0.35), "%s movement collider still 1.8 x 0.35 (doorways, navmesh)" % z.net_enemy)
	b.check(bodies[1].body.stride_mult > bodies[0].body.stride_mult, "the brute steps slower than a shambler (stride x%.2f vs x%.2f)" % [bodies[1].body.stride_mult, bodies[0].body.stride_mult])
	var look_at := dp + out * 3.2 + Vector3.UP * 1.3
	await b.shot("lineup_noon", dp + out * 9.0 + side * 1.0 + Vector3.UP * 1.7, look_at)
	b.hour(6.8)
	await b.shot("lineup_dawn", dp + out * 9.0 + side * 1.0 + Vector3.UP * 1.7, look_at)
	b.hour(19.2)
	await b.shot("lineup_dusk", dp + out * 9.0 + side * 1.0 + Vector3.UP * 1.7, look_at)
	b.hour(12.5)
	await b.shot("lineup_far", dp + out * 28.0 + Vector3.UP * 1.7, look_at)
	var brute: Node = bodies[1]
	await b.shot("first_person_brute", brute.global_position + out * 1.4 + Vector3.UP * 1.6, brute.global_position + Vector3.UP * 1.9)

	# gait: walk the brute and a shambler 6 m and watch the body move
	var walkers := [bodies[0], brute]
	var still := CharacterAnimator.new()  # no clip: an even pace
	var footfalls := [0, 0]  # over 10 m
	var max_roll := [0.0, 0.0]
	for k in 2:
		var g := ZombieGait.new()
		var steps := 0
		var roll := 0.0
		for f in 600:  # 10 s at 60 Hz, 1.0 m/s
			if g.step(1.0 / 60.0, 1.0, 0.0, walkers[k].size, bt.gait, still):
				steps += 1
			roll = maxf(roll, absf(g.roll))
		footfalls[k] = steps
		max_roll[k] = rad_to_deg(roll)
	b.check(footfalls[1] < footfalls[0], "bigger = fewer steps over the same 10 m (brute %d, shambler %d)" % [footfalls[1], footfalls[0]])
	b.check(max_roll[0] > 2.0, "the walk sways (%.1f deg)" % max_roll[0])
	var g2 := ZombieGait.new()
	for f in 60:
		g2.step(1.0 / 60.0, 1.2, 0.0, 1.2, bt.gait, still)
	var lean := 0.0
	for f in 20:
		g2.step(1.0 / 60.0, 1.2, f * 0.03, 1.2, bt.gait, still)
		lean = maxf(lean, absf(g2.roll))
	var kick := 0.0
	for f in 30:
		g2.step(1.0 / 60.0, 0.0, 0.6, 1.2, bt.gait, still)
		kick = maxf(kick, g2.pitch)
	still.free()
	b.check(rad_to_deg(lean) > 4.0 and rad_to_deg(kick) > 2.0, "weight shifts: leans %.1f deg into a turn, pitches %.1f deg on a stop" % [rad_to_deg(lean), rad_to_deg(kick)])
	b.check(pow(1.0 / brute.size, float(bt.sound.step_pitch_exp)) < pow(1.0 / bodies[0].size, float(bt.sound.step_pitch_exp)),
		"the brute's steps and groans are pitched lower")

	# a mid-stride shot: let the brute walk past
	lineup.erase(brute)
	brute.set_physics_process(true)
	brute.brain.state = ZombieBrain.State.WANDER
	brute._set_destination(brute.global_position + side * 6.0)
	await get_tree().create_timer(1.6).timeout
	await b.shot("brute_walking", brute.global_position + out * 5.0 + Vector3.UP * 1.6, brute.global_position + Vector3.UP * 1.3, 0.1)
	b.check(absf(brute.body.rotation.z) > 0.001 or absf(brute.body.rotation.x) > 0.001, "the walking brute's body sways / lurches")

	# a hit: shove + shake
	var me: Node3D = b.me
	me.global_position = brute.global_position + out * 1.2 + Vector3.UP * 0.2
	await get_tree().create_timer(0.6).timeout
	var before := me.global_position
	var dread := get_tree().get_first_node_in_group("dread")
	var trauma0: float = dread.trauma if dread else 0.0
	brute.look_at(Vector3(me.global_position.x, brute.global_position.y, me.global_position.z))
	brute._target = me
	me.health.invulnerable = false
	me.health.damage_mult = 0.0
	brute._resolve_swipe()
	var peak := 0.0
	for f in 30:  # the shake fades fast: keep the peak
		await get_tree().process_frame
		if dread:
			peak = maxf(peak, dread.trauma)
	var moved := Vector2(me.global_position.x - before.x, me.global_position.z - before.z).length()
	b.check(moved > 0.15, "a brute hit shoves the player back %.2f m" % moved)
	b.check(dread != null and peak > trauma0, "and shakes the camera (trauma peak %.2f)" % peak)
	me.health.invulnerable = true

	# perf: 8 mixed zombies walking on the street
	var st: Array = await b.spot("street")
	lineup.clear()  # from here on they run their own physics
	var mix := ["zombie_shambler", "zombie_brute", "zombie_bloater_heavy", "zombie_runner_tall", "zombie_shambler", "zombie_riot", "zombie_runner", "zombie_brute"]
	for i in 8:
		var z: Node = zd._pool[i]
		z.net_enemy = mix[i]
		var at: Vector3 = st[0] + (st[1] - st[0]).normalized() * (8.0 + i * 2.0) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		at.y = b.ground_y(at)
		z.activate(at, 0.0)
		z.set_physics_process(true)
	await b.shot("street_eight", st[0], st[1])
	await b.perf("street, 8 mixed zombies (high)")
	var mid: Array = await b.spot("mid")
	await b.perf("mid-map (high)")
	b.finish("zombie_size_result.txt")


func _process(delta: float) -> void:
	for z: Node in lineup:
		if is_instance_valid(z):
			z._update_visuals(delta)
	if surv:
		surv.update(delta, false, false, 100.0, false)
