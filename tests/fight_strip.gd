# FightStrip - D-214 pictures of falls, hits and attacks: runs a scene of bodies with the real physics and saves a picture
# at each listed time. Called by tests/studio.gd for jobs with "fight": [{"name", "kind": fall | hit | strike | crawl | feign (real Zombie nodes, "rise": s it gets up at) | death_clip | attack_clip (the old way), "ground":
# flat | slope | wall | curb | stairs, "who": [...], "gap", "at": [seconds ...], "cam": [x,y,z], "look": [x,y,z], "fov",
# "from": front | back | left | right, "where": 0..1 height hit, "side": m, "with": shot | pellets | melee, "frac",
# "run": m/s, "strike": id, "windup": s, "miss": bool, "anim": clip key before}] (cam / look are relative to the spot). Depends on: tests/fall_yard.gd,
# Corpses, ZombieFight, CharacterAnimator, ZombieLook.
extends RefCounted

const Yard := preload("res://tests/fall_yard.gd")


func run(st: Node3D, job: Dictionary, out: String) -> void:
	var yard := Yard.new()
	st.add_child(yard)
	for c in st.get_children():  # the studio's own floor, wall and samples go
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	var corpses := Corpses.new()
	st.add_child(corpses)
	for i in 4:
		await st.get_tree().process_frame
	for s: Dictionary in job.fight:
		if str(s.kind) in ["crawl", "feign"]:
			await _zombie(st, yard, s, out)
			continue
		await _one(st, yard, corpses, s, out)


func _one(st: Node3D, yard: Node3D, corpses: Corpses, s: Dictionary, out: String) -> void:
	st.dn.set_meta("h", float(s.get("hour", 15.0)))
	(st.get_node("Sun") as Light3D).visible = true
	var spot: Vector3 = yard.ground(str(s.get("ground", "flat")))
	var who: Array = s.who
	var gap := float(s.get("gap", 2.2))
	var bt := ZombieGait.tuning()
	var list: Array[CharacterAnimator] = []
	for i in who.size():
		var a := CharacterAnimator.new()
		st.add_child(a)
		var id := str(who[i])
		a.set_model(id)
		a.set_proportions(bt.proportions)
		if not id.begins_with("raider"):
			ZombieLook.vary(ZombieLook.dress(a), 100 + i, [])
		a.fight = ZombieFight.make(a, bt)
		a.hit_clip_s = 0.0
		a.global_position = yard.ground(str(s.get("ground", "flat")), Vector3((i - (who.size() - 1) * 0.5) * gap, 0, float(s.get("z", 0.0))))
		a.rotation.y = PI + deg_to_rad(float(s.get("yaw", 0.0)))  # facing the camera's side (+z)
		a.loco_key = str(s.get("anim", "idle" if float(s.get("run", 0.0)) == 0.0 else "run"))
		list.append(a)
	var cm: Array = s.get("cam", [0, 1.4, 5.0])
	var lk: Array = s.get("look", [0, 0.8, 0])
	var cam: Camera3D = st.cam
	cam.fov = float(s.get("fov", 40.0))
	cam.look_at_from_position(spot + Vector3(cm[0], cm[1], cm[2]), spot + Vector3(lk[0], lk[1], lk[2]))
	for k in 26:
		for a in list:
			a.update(0.05, false, false, 100.0)
	for a in list:
		var size := a.height_m() / 1.8
		var fwd := -a.global_basis.z
		var dir: Vector3 = {"front": -fwd, "back": fwd, "left": a.global_basis.x, "right": -a.global_basis.x}[str(s.get("from", "front"))]
		var at: Vector3 = a.global_position + Vector3.UP * a.height_m() * float(s.get("where", 0.72)) - dir * 0.2 + a.global_basis.x * float(s.get("side", 0.0))
		match str(s.kind):
			"fall": corpses.fall(a, a.height_m(), fwd * float(s.get("run", 0.0)), at, dir, str(s.get("with", "shot")), float(s.get("frac", 0.25)), float(s.get("where", 0.72)) > 0.84)
			"hit": a.fight.hit(at, dir, float(s.get("frac", 0.15)), str(s.get("with", "shot")), size)
			"strike": a.fight.start(str(s.get("strike", "slam")), float(s.get("windup", 0.6)))
		if bool(s.get("stagger", false)):
			a.stagger(float(bt.hit.clip_s), float(bt.hit.clip_from_s))
	var t := 0.0
	var n := 0
	for want: float in s.at:
		RenderingServer.render_loop_enabled = false  # only the pictures are drawn
		while t < want - 0.001:
			var tick := 1.0 / 60.0
			await st.get_tree().physics_frame
			t += tick
			for a in list:
				a.update(tick, str(s.kind) == "attack_clip", str(s.kind) == "death_clip", 100.0)
				if a.limp < 1.0:
					a.basis = Basis(Vector3.UP, PI + deg_to_rad(float(s.get("yaw", 0.0))))
					a.basis = a.basis * a.fight.root(tick, a.height_m() / 1.8).basis
					if a.fight.contact and bool(s.get("miss", false)):
						a.fight.miss()
		RenderingServer.render_loop_enabled = true
		await st.get_tree().process_frame
		await RenderingServer.frame_post_draw
		st.get_viewport().get_texture().get_image().save_png(out.path_join("%s_%02d.png" % [s.name, n]))
		n += 1
	print("STRIP ", s.name)
	for a in list:
		corpses.let_go(a)
		a.queue_free()
	await st.get_tree().process_frame


# Real zombies ("who" = indexes into the shambler's models) of one scare role; a feigner drops at 0 and rises at "rise".
func _zombie(st: Node3D, yard: Node3D, s: Dictionary, out: String) -> void:
	var spot: Vector3 = yard.ground(str(s.get("ground", "flat")))
	ZombieScare.load_tuning()
	var list: Array[Node] = []
	for i in (s.who as Array).size():
		var z: Node = (load("res://scenes/zombie.tscn") as PackedScene).instantiate()
		z.name = "Zombie%d" % int(s.who[i])
		z.net_enemy = "zombie_shambler"
		st.add_child(z)
		z.frozen = true
		z.setup(EnemyDB.get_enemy("zombie_shambler"), 5.0, 100.0)
		z.activate(yard.ground(str(s.get("ground", "flat")), Vector3((i - ((s.who as Array).size() - 1) * 0.5) * float(s.get("gap", 1.8)), 0, 0)), PI)
		for n in range(i * 400, i * 400 + 400):
			var r := ScareRules.roles(n, ZombieScare.tuning.roles.zombie_shambler, ZombieScare.tuning)
			if bool(r.get("crawler" if str(s.kind) == "crawl" else "feigner", false)):
				z.net_style = n
				break
		list.append(z)
	var cm: Array = s.cam
	var lk: Array = s.look
	st.cam.fov = float(s.get("fov", 40.0))
	st.cam.look_at_from_position(spot + Vector3(cm[0], cm[1], cm[2]), spot + Vector3(lk[0], lk[1], lk[2]))
	RenderingServer.render_loop_enabled = false
	for i in 90:
		await st.get_tree().physics_frame
	if str(s.kind) == "feign":
		for z in list:
			z.health.down_once = true
			BloodFx.of(st.get_tree()).note_shot(z.global_position + Vector3(0, 1.5, 6), z.global_position + Vector3(0, 1.5, 0.33))
			z.health.apply_damage(9999.0, 1)
	var t := 0.0
	var n := 0
	for want: float in s.at:
		RenderingServer.render_loop_enabled = false
		while t < want - 0.001:
			await st.get_tree().physics_frame
			t += 1.0 / 60.0
			if s.has("rise") and t >= float(s.rise) and list[0].net_pose == ZombieScare.Pose.DOWN:
				for z in list:
					z.net_pose = ZombieScare.Pose.RISE
			if s.has("rise") and t >= float(s.rise) + float(ZombieScare.tuning.feign.rise_s) and list[0].net_pose == ZombieScare.Pose.RISE:
				for z in list:
					z.net_pose = ZombieScare.Pose.NORMAL
			if s.has("kill") and t >= float(s.kill):
				for z in list:
					z.health.apply_damage(9999.0, 1)
		RenderingServer.render_loop_enabled = true
		await st.get_tree().process_frame
		await RenderingServer.frame_post_draw
		st.get_viewport().get_texture().get_image().save_png(out.path_join("%s_%02d.png" % [s.name, n]))
		n += 1
	print("STRIP ", s.name)
	for z in list:
		z.queue_free()
	await st.get_tree().process_frame
