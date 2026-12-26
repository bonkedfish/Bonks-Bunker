# Gait strip - D-214, for tests/studio: one picture = one body at `n` moments `dt` seconds apart, side on (each copy is
# the same walk stopped later). Job: {"walks": [{"name", "who", "speed", "floor": flat | slope | curb, "n", "dt", "from",
# "style", "gap" m between copies on the flat, "turn": deg/s, "attack": from s, "stop": s, "dist": camera distance,
# "yaw": camera yaw (0 = from its right side), "h": camera height, "target": [x, y, z] ahead of it (a player to look at), "person": true}]}.
# Depends on: GaitProbe, Zombie, CharacterAnimator.
extends RefCounted

const Probe := preload("res://tests/gait_probe.gd")
const DT := 1.0 / 60.0


func run(st: Node3D, job: Dictionary, out: String) -> void:
	Probe.build_floors(st)
	for w: String in ["Sun"]:
		(st.get_node(w) as DirectionalLight3D).directional_shadow_max_distance = 60.0
	for s: Dictionary in job.walks:
		await _strip(st, s, out)


func _strip(st: Node3D, s: Dictionary, out: String) -> void:
	st.dn.set_meta("h", float(s.get("hour", 12.5)))
	var n := int(s.get("n", 8))
	var dt := float(s.get("dt", 0.2))
	var fl := str(s.get("floor", "flat"))
	var zombie := not bool(s.get("person", false))
	var bodies: Array[Node3D] = []
	var mid := Vector3.ZERO
	var cam: Camera3D = st.cam
	var mark: Node3D = null
	if s.has("target"):
		mark = Node3D.new()
		mark.set_script(load("res://tests/gait_mark.gd"))
		st.add_child(mark)
		mark.add_to_group("players")
	for i in n:
		var who: String = str(s.who[i]) if s.who is Array else str(s.who)  # "who" / "styles" lists: different bodies
		var b := Probe.spawn(st, who, zombie, fl, int(s.styles[i]) if s.has("styles") else int(s.get("style", 7)))
		b.set_physics_process(false)
		var body := b.get_node("Body") as CharacterAnimator
		var at := b.global_position
		seed(int(s.styles[i]) * 7 if s.has("styles") else 5)
		body._current = ""
		body._play("idle", 1.0, false)
		var end := float(s.get("from", 2.0)) + dt * i
		var v := 0.0
		var steps := int(end / DT)
		for k in steps:
			var t := k * DT
			var want := 0.0 if t >= float(s.get("stop", INF)) or t < 0.3 else float(s.speed)
			v = move_toward(v, want, float(s.get("accel", 4.0)) * DT)
			b.rotation.y += deg_to_rad(float(s.get("turn", 0.0))) * DT
			if t >= float(s.get("attack", INF)) and t < float(s.get("attack_end", INF)):
				want = 0.0
			v = move_toward(v, want, 6.0 * DT) if want == 0.0 else v
			var pace := body.pace(float(ZombieGait.tuning().gait.surge)) if zombie else 1.0
			at += -b.global_basis.z * v * pace * DT
			var g := Probe.ground(st, at)
			at.y = move_toward(at.y, g, 2.0 * DT)
			b.global_position = at
			cam.global_position = at + Vector3(5, 1.5, 0)
			if mark:
				mark.global_position = at + Vector3(s.target[0], s.target[1], s.target[2])
			if zombie:
				b.set("net_attacking", t >= float(s.get("attack", INF)) and t < float(s.get("attack_end", INF)))
				if s.has("strike") and body.fight and k == int(float(s.attack) / DT):
					body.fight.start(str(s.strike), 0.6)
					b._swung = true
				if s.has("stagger") and k == int(float(s.stagger) / DT):
					var hd: Dictionary = ZombieGait.tuning().hit
					body.stagger(float(hd.clip_s), float(hd.clip_from_s))
				if s.has("rise") and k == int(float(s.rise) / DT):
					b._get_up(2.6)
				b.call("_update_visuals", DT)
			else:
				body.update(DT, false, false, 100.0)
		b.rotation.y -= deg_to_rad(float(s.get("face", 0.0)))  # turned toward the camera for the picture
		if fl == "flat":
			b.global_position = Vector3(0, 0, (float(n - 1) * 0.5 - i) * float(s.get("gap", 1.1)))
		mid += b.global_position / n
		bodies.append(b)
	if fl != "flat":
		mid = bodies[n / 2].global_position
	var yaw := deg_to_rad(float(s.get("yaw", 0.0)))
	var h := float(s.get("h", 1.2))
	cam.fov = float(s.get("fov", 28.0))
	cam.look_at_from_position(mid + Vector3(cos(yaw), 0, sin(yaw)) * float(s.get("dist", 14.0)) + Vector3.UP * h, mid + Vector3.UP * float(s.get("look_h", 1.05)))
	for x: Node3D in st.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D and absf((c as Node3D).position.x) <= 3.1):
		x.visible = false
	for i in 8:
		await st.get_tree().process_frame
	await RenderingServer.frame_post_draw
	st.get_viewport().get_texture().get_image().save_png(out.path_join(str(s.name) + ".png"))
	print("SHOT ", s.name)
	for b in bodies:
		b.free()
	if mark:
		mark.free()
