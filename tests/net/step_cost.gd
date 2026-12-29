# StepCost - D-221 N: what 48 awake zombies cost a physics step, cut into parts: whole step, running it (_run_step), its look (_update_visuals), and inside those
# sight, walking (_move), the body (CharacterAnimator.update). Solo, NetYard, headless is fine. Three distances from the camera: near 6-20 m, middle 45 m, far 110 m.
# Writes tests/_look/step_cost.txt. Numbers are this CPU's; compare before / after on the same one. Depends on: NetYard, Zombie.
extends Node

const N := 48
var _yard: Node
var _log := PackedStringArray()


func _ready() -> void:
	_yard = load("res://tests/net/net_yard.gd").new()
	add_child(_yard)
	_yard.build()
	var me: Node3D = _yard.spawn_player(1, Vector3.ZERO)
	me.health.max_health = 1e9
	me.health.current = 1e9
	for place: Array in [["near", 6.0, 20.0], ["middle", 42.0, 50.0], ["far", 105.0, 120.0]]:
		for i in N:
			var z: Node = _yard.get_node("Zombies/Zombie%d" % i)
			if z.net_active:
				z.deactivate()
		await _wait(0.5)
		for i in N:
			var a := TAU * i / N
			var z: Node = _yard.wake(i, ["zombie_shambler", "zombie_runner", "zombie_riot"][i % 3], Vector3(sin(a), 0.0, cos(a)) * lerpf(place[1], place[2], (i % 7) / 6.0) + Vector3.UP * 0.02)
			z.nav.target_position = Vector3.ZERO
			z.hear(Vector3.ZERO)
		await _wait(1.5)
		await _measure(str(place[0]))
	var f := FileAccess.open("res://tests/_look/step_cost.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	get_tree().quit()


func _measure(what: String) -> void:
	var zs: Array = _yard.get_node("Zombies").get_children().filter(func(z: Node) -> bool: return z.net_active)
	for z: Node in zs:
		z.set_physics_process(false)
	var sum := {}
	var steps := 90
	var worst := 0.0
	for s in steps:
		await get_tree().physics_frame
		var d := 1.0 / 60.0
		var whole := 0.0
		for z: Node in zs:
			var t0 := Time.get_ticks_usec()
			z._physics_process(d)  # as the engine would
			whole += Time.get_ticks_usec() - t0
		sum["whole"] = float(sum.get("whole", 0.0)) + whole
		worst = maxf(worst, whole)
	for part: String in ["run_step", "visuals", "perceive", "move", "body"]:
		for s in 30:
			await get_tree().physics_frame
			for z: Node in zs:
				var other := Time.get_ticks_usec()
				match part:
					"run_step":
						if z.has_method("_run_step"):  # beta2.0 calls it _host_step
							z._run_step(1.0 / 60.0)
						else:
							z._host_step(1.0 / 60.0)
					"visuals":
						z._update_visuals(1.0 / 60.0)
					"perceive":
						z._perceive()
					"move":
						z._move(1.0 / 60.0, 1.0)
					"body":
						z.body.update(1.0 / 60.0, false, false, z.health.current)
				sum[part] = float(sum.get(part, 0.0)) + (Time.get_ticks_usec() - other) * 3.0
	var t := "%-7s %d awake: step %.2f ms (worst %.2f)" % [what, zs.size(), sum.whole / steps / 1000.0, worst / 1000.0]
	for part: String in ["run_step", "visuals", "perceive", "move", "body"]:
		t += ", %s %.2f" % [part, sum[part] / steps / 1000.0]
	for off: String in ["feet", "posture", "fade", "clip alone"]:  # the body again, with one more thing left out each time
		for z: Node in zs:
			match off:
				"feet": z.body.plant_feet = false
				"posture": z.body.body_pose = null
				"fade": z.body._fade = null
				"clip alone": z.body.fight = null
		var us := 0.0
		for s in 30:
			await get_tree().physics_frame
			for z: Node in zs:
				var t0 := Time.get_ticks_usec()
				z.body.update(1.0 / 60.0, false, false, z.health.current)
				us += Time.get_ticks_usec() - t0
		t += ", without %s %.2f" % [off, us / 30000.0]
	print(t)
	_log.append(t)
	for z: Node in zs:
		z.set_physics_process(true)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
