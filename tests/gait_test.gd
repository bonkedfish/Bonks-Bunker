# Gait test - D-214: do walking and standing bodies keep their feet on the ground? Real zombies and people walked over
# flat ground, a slope and curbs (GaitProbe), turned on the spot, stopped; the head following a player, arms reaching,
# habits the same from the same seed, the planting cap, `limp`, and what a body costs near and far. Prints
# "gait_test: N failure(s)". Run: Godot --headless --fixed-fps 60 --path . res://tests/gait_test.tscn
# Works without the Mixamo files too (then only on the people). Depends on: GaitProbe, Zombie, CharacterAnimator.
extends Node3D

const Probe := preload("res://tests/gait_probe.gd")
const DT := 1.0 / 60.0

var fails := 0


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	Probe.build_floors(self)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	await get_tree().physics_frame
	var mixamo := ResourceLoader.exists("res://assets/characters/mixamo/animations/Zombie Walk.fbx")
	var zeds := []
	if mixamo:
		for id: String in CharacterAnimator.model_def("mx_ch10").keys().slice(0, 0) + CharacterAnimator._data.models.keys():
			if str(CharacterAnimator.model_def(id).get("anim_set", "")) == "mixamo_zombie":
				zeds.append(id)
	var quick := "--quick" in OS.get_cmdline_user_args()  # only the turning, looking and cost parts
	for id: String in [] if quick else zeds:
		await _walks(id, true, [1.0, 1.9, 4.4])
	for id: String in [] if quick else ["raider_gunner_m", "mh_human"]:
		await _walks(id, false, [1.4, 3.4, 6.0])
	for way: float in [90.0, 180.0]:  # people strafe and back away with the same clips
		var r: Dictionary = await Probe.walk(self, "raider_gunner_m", false, 1.4, "flat", 5.0, 7, way)
		ok(r.slide50 < 0.05 and r.slide90 < 0.3, "walking %.0f deg off its facing: standing foot %.1f / %.1f cm/s" % [way, r.slide50 * 100, r.slide90 * 100])
	await _turns("raider_gunner_m", false)
	if not zeds.is_empty():
		await _turns(zeds[0], true)
		await _looks(zeds[0])
		for fl: String in ["flat", "slope"]:
			await _fight_feet(zeds[0], fl)
		await _hunt(zeds[0])
		await _cost(zeds[0])
	print("  slowest clip read: %.1f ms (once a clip and body kind)" % (StrideClip.read_us / 1000.0))
	print("gait_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
	print("  %s %s" % ["ok  " if good else "FAIL", what])


func _walks(id: String, zombie: bool, speeds: Array) -> void:
	for v: float in speeds:
		for fl: String in ["flat", "curb", "slope"]:
			var r: Dictionary = await Probe.walk(self, id, zombie, v, fl, 5.0, 7)
			var most := 0.04 if v < 2.5 else 0.16
			ok(r.slide50 <= (most if fl == "flat" else most * 1.6) and r.low > (-0.012 if fl == "flat" else (-0.05 if v < 2.5 else -0.13))
				and absf(r.went - v) < v * 0.06 and r.jump < 0.25,
				"%s %.1f m/s %s: standing foot %.1f cm/s, lowest %.1f cm, went %.2f m/s, worst jump %.1f cm" % [id, v, fl, r.slide50 * 100, r.low * 100, r.went, r.jump * 100])


# Turns on the spot at a zombie's turn speed, then stands: no foot may skate, and both end up under the body.
func _turns(id: String, zombie: bool) -> void:
	var b := Probe.spawn(self, id, zombie, "flat", 7)
	var body := b.get_node("Body") as CharacterAnimator
	var j := Probe.joints(body.skeleton())
	var last := {}
	var skate := 0.0
	var steps := 0
	var was := [false, false]
	for k in 260:
		await get_tree().physics_frame
		get_viewport().get_camera_3d().global_position = b.global_position + Vector3(4, 1.5, 0)
		if not zombie:
			body.update(DT, false, false, 100.0)
		for i in 2:
			var n: String = ["ball_l", "ball_r"][i]
			var at := (body.skeleton().global_transform * body.skeleton().get_bone_global_pose(j[n])).origin
			var stood: bool = body._plant != null and body._plant.feet[i].step < 0.0 and body._plant.weight > 0.99
			if stood and was[i] and k > 30:
				var v := Vector2(at.x - last[n].x, at.z - last[n].z).length() / DT
				if v > skate:
					skate = v
					print("  %s %d: %.2f off %.2f yaw %.2f err %.3f" % [n, k, v, body._plant.feet[i].off.length(), body._plant.feet[i].yaw, body._plant.debug_error])
			was[i] = stood
			last[n] = at
		if body._plant and body._plant.landed:
			steps += 1
		if k >= 40 and k < 100:
			b.rotation.y += 3.0 * DT
	ok(steps >= 4, "%s turned 172 deg in 1 s with %d steps" % [id, steps])
	ok(skate < 0.6, "%s: a standing foot moved at most %.2f m/s while it turned" % [id, skate])
	var off := maxf(body._plant.feet[0].off.length(), body._plant.feet[1].off.length()) if body._plant else 9.0
	ok(off < 0.12, "%s: both feet back under it (%.0f cm off)" % [id, off * 100])
	b.queue_free()


# The head goes to a player beside it, the hands come up when it hunts; the same seed is the same body; limp lets go.
func _looks(id: String) -> void:
	var mark := Node3D.new()
	mark.set_script(load("res://tests/gait_mark.gd"))
	add_child(mark)
	mark.add_to_group("players")
	var b := Probe.spawn(self, id, true, "flat", 21)
	var body := b.get_node("Body") as CharacterAnimator
	b._scare = null
	b._apply_posture()
	mark.global_position = b.global_position + Vector3(3.0, 0.0, -3.0)
	for k in 200:
		await get_tree().physics_frame
		get_viewport().get_camera_3d().global_position = b.global_position + Vector3(4, 1.5, 0)
	var p: ZombiePosture = b._posture
	print("  watch %s at %s, wants %s, look %.2f, near %.1f" % [p.watch, p.watch_at - b.global_position, p._to, p._look, get_viewport().get_camera_3d().global_position.distance_to(b.global_position)])
	ok(p._yaw < -0.35 and p._yaw > -1.4, "its head turned to a player 45 deg to the right (%.0f deg)" % rad_to_deg(-p._yaw))
	var q := ZombiePosture.new()
	q.setup(body.skeleton(), body, 21, ZombieGait.tuning().posture)
	var o := ZombiePosture.new()
	o.setup(body.skeleton(), body, 22, ZombieGait.tuning().posture)
	ok(q._stoop == p._stoop and q._tilt == p._tilt and q.phase == p.phase and o._stoop != p._stoop, "habits come from the seed")
	mark.global_position = b.global_position + Vector3(0.0, 0.0, -40.0)
	for k in 160:
		await get_tree().physics_frame
		b.velocity = Vector3(0, 0, -1.9)
		b.move_and_slide()
		mark.global_position = b.global_position + Vector3(0, 0, -4.0)
		get_viewport().get_camera_3d().global_position = b.global_position + Vector3(4, 1.5, 0)
	ok(maxf(p._up[0], p._up[1]) > 0.3, "hunting and close: an arm is up (%.2f / %.2f)" % [p._up[0], p._up[1]])
	body.limp = 1.0
	var sk := body.skeleton()
	var thigh: int = Probe.joints(sk).thigh_l
	sk.set_bone_pose_rotation(thigh, Quaternion(Vector3.RIGHT, 1.0))
	for k in 5:
		await get_tree().physics_frame
	ok(sk.get_bone_pose_rotation(thigh).is_equal_approx(Quaternion(Vector3.RIGHT, 1.0)), "limp 1: nobody touches the bones")
	b.queue_free()
	mark.queue_free()


# Walk -> strike -> walk, a stagger while walking, down as a feigner -> up -> walk: feet out of the ground, nothing jumps.
func _fight_feet(id: String, fl: String) -> void:
	ZombieScare.roles_off = true
	var b := Probe.spawn(self, id, true, fl, 7)
	var body := b.get_node("Body") as CharacterAnimator
	var j := Probe.joints(body.skeleton())
	var rest := {}
	for n: String in ["foot_l", "foot_r", "ball_l", "ball_r"]:
		rest[n] = (body.skeleton().global_transform * body.skeleton().get_bone_global_rest(j[n])).origin.y - body.global_position.y
	var ht: Dictionary = ZombieGait.tuning().hit
	# [name, from s, to s]
	var parts := [["walk", 1.0, 2.0], ["strike", 2.0, 3.6], ["walk again", 3.6, 4.6], ["stagger", 4.6, 6.0], ["lying", 6.0, 8.5], ["getting up", 8.5, 10.7], ["on its feet", 10.7, 13.5]]
	var worst := {}
	var low := {}
	var last := {}
	for k in int(13.5 * 60):
		var t := k * DT
		await get_tree().physics_frame
		get_viewport().get_camera_3d().global_position = b.global_position + Vector3(4, 1.5, 0)
		var part := ""
		for p: Array in parts:
			if t >= float(p[1]) and t < float(p[2]):
				part = p[0]
		if part != "" and part != "lying":
			for n: String in j:
				var at := (body.skeleton().global_transform * body.skeleton().get_bone_global_pose(j[n])).origin
				if rest.has(n):
					low[part] = minf(low.get(part, INF), at.y - Probe.ground(self, at) - float(rest[n]))
				if last.has(n):
					var d: float = (at - last[n][0] - last[n][1]).length()
					if d > float(worst.get(part, [0.0])[0]):
						worst[part] = [d, "%s at %.2f s" % [n, t]]
				last[n] = [at, at - last[n][0] if last.has(n) else Vector3.ZERO]
		else:
			last.clear()
		if k == 120:
			b.net_attacking = true
			body.fight.start("slam", 0.6)
			b._swung = true
		if k == 160:
			b.net_attacking = false
		if k == 276:
			body.stagger(float(ht.clip_s), float(ht.clip_from_s))
		if k == 360:
			b.net_pose = ZombieScare.Pose.DOWN
		if k == 510:
			b.net_pose = ZombieScare.Pose.RISE
		if k == 666:
			b.net_pose = ZombieScare.Pose.NORMAL
		var v := 1.2 if t > 0.3 and not b.net_attacking and b.net_pose == ZombieScare.Pose.NORMAL else 0.0
		b.velocity = Vector3(0, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 * DT, -move_toward(-b.velocity.z, v, 5.0 * DT))
		b.move_and_slide()
	for p: String in worst:
		ok(worst[p][0] < 0.16 and (low[p] > -0.05 or p == "getting up"), "%s, %s: biggest jump %.1f cm (%s), lowest sole %.1f cm" % [fl, p, worst[p][0] * 100, worst[p][1], low[p] * 100])
	b.queue_free()
	ZombieScare.roles_off = false


# The host's own zombie, brain and all: sees a player 20 m off, comes for them at its chase speed on average (surging
# within its steps), slows down into the attack and hits.
func _hunt(id: String) -> void:
	await get_tree().physics_frame  # the last body is gone
	var region := NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.vertices = PackedVector3Array([Vector3(-18, 0, 20), Vector3(18, 0, 20), Vector3(18, 0, -50), Vector3(-18, 0, -50)])
	nm.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	region.navigation_mesh = nm
	add_child(region)
	var mark := Node3D.new()
	mark.set_script(load("res://tests/gait_mark.gd"))
	add_child(mark)
	mark.add_to_group("players")
	ZombieScare.roles_off = true
	var b := Probe.spawn(self, id, true, "flat", 7)
	mark.global_position = b.global_position + Vector3(0, 0, -20.0)
	var clock := NetClock.new()
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	clock.add_child(sync)
	add_child(clock)
	b._clock = clock
	(b.get_script() as GDScript).set("frozen", false)
	var speeds: Array[float] = []
	var began := -1
	var hit_at := -1
	var from := Vector3.ZERO
	var avg := 0.0
	for k in 60 * 22:
		await get_tree().physics_frame
		get_viewport().get_camera_3d().global_position = b.global_position + Vector3(4, 1.5, 0)
		var v := Vector2(b.velocity.x, b.velocity.z).length()
		if began < 0 and b.brain.state == ZombieBrain.State.CHASE:
			began = k
		if began >= 0 and k == began + 60:
			from = b.global_position
		if began >= 0 and k > began + 60 and k <= began + 60 * 8 and b.brain.state == ZombieBrain.State.CHASE and b.global_position.distance_to(mark.global_position) > 3.0:
			speeds.append(v)
			avg = (b.global_position - from).length() / ((k - began - 60) * DT)
		if hit_at < 0 and mark.health.hurt > 0.0:
			hit_at = k
			break
	speeds.sort()
	var chase := float(b._def.chase_speed) * float(b._scare.roles.get("speed", 1.0) if b._scare else 1.0)
	ok(absf(avg - chase) < chase * 0.05, "hunts at %.2f m/s on average (its chase speed is %.2f)" % [avg, chase])
	ok(speeds.size() > 10 and speeds[int(speeds.size() * 0.95)] - speeds[int(speeds.size() * 0.05)] > 0.15, "surges and drags within its steps (%.2f .. %.2f m/s)" % [speeds[int(speeds.size() * 0.05)] if speeds.size() else 0.0, speeds[int(speeds.size() * 0.95)] if speeds.size() else 0.0])
	ok(hit_at > 0, "gets there and hits (%.1f s)" % (hit_at * DT))
	ZombieScare.roles_off = false
	(b.get_script() as GDScript).set("frozen", true)
	for n: Node in [b, mark, clock, region]:
		n.queue_free()


# Milliseconds a body's visuals take near and far, and no more than the cap planted at once.
func _cost(id: String) -> void:
	var all: Array = []
	for i in 30:
		var b := Probe.spawn(self, id, true, "flat", 100 + i)
		b.global_position.x += (i % 6) * 1.5 - 4.0
		b.global_position.z -= (i / 6) * 1.5
		b.set_physics_process(false)
		all.append(b)
	for d: float in [6.0, 30.0, 60.0]:
		var spent := 0
		var planted := 0
		var plain := 0
		for k in 120:
			await get_tree().physics_frame
			get_viewport().get_camera_3d().global_position = Vector3(0, 1.5, 6.0 + d - k * DT)
			for b: Node3D in all:
				b.global_position.z -= 1.0 * DT
			var t0 := Time.get_ticks_usec()
			for b: Node3D in all:
				b._update_visuals(DT)
			spent += Time.get_ticks_usec() - t0
			for b: Node3D in all:
				(b.get_node("Body") as CharacterAnimator).plant_feet = false
				(b.get_node("Body") as CharacterAnimator).body_pose = null
			t0 = Time.get_ticks_usec()
			for b: Node3D in all:
				b._update_visuals(DT)
			plain += Time.get_ticks_usec() - t0
			for b: Node3D in all:
				(b.get_node("Body") as CharacterAnimator).plant_feet = true
				(b.get_node("Body") as CharacterAnimator).body_pose = b._posture
		for b: Node3D in all:
			var pl: FootPlant = (b.get_node("Body") as CharacterAnimator)._plant
			planted += 1 if pl and pl.weight > 0.0 else 0
		print("  cost at %.0f m: %.3f ms a zombie, %.3f without planting and posture (30 bodies, %d planted)" % [d, spent / 120.0 / 30.0 / 1000.0, plain / 120.0 / 30.0 / 1000.0, planted])
		ok(planted <= int(CharacterAnimator._data.foot_plant.max_bodies) + 4, "no more than the cap planted")
	var body := all[14].get_node("Body") as CharacterAnimator  # the two new parts alone
	get_viewport().get_camera_3d().global_position = all[14].global_position + Vector3(0, 1.5, 4)
	var base: Transform3D = all[14].global_transform
	var t1 := Time.get_ticks_usec()
	for k in 1000:
		body.body_pose.apply(body.skeleton(), body, DT, 4.0)
	var t2 := Time.get_ticks_usec()
	for k in 1000:
		base.origin.z -= 1.0 * DT
		body._plant.apply(body.skeleton(), base, DT, 1.0 if k % 60 < 35 else 0.0, 1.0 if k % 60 > 25 else 0.0, 1.0, 0.0, 1.0)
	var t3 := Time.get_ticks_usec()
	print("  alone: posture %.3f ms, planting %.3f ms" % [(t2 - t1) / 1e6, (t3 - t2) / 1e6])
	for b: Node3D in all:
		b.queue_free()
