# BobProbe - D-205: does the first-person gun bob while walking? Walks the local player forward 3 s (then sprints 2 s)
# and logs the viewmodel's bob amount, the walk speed it sees and how far the gun moved on screen (camera space), with
# a shot mid-walk. Results: tests/_look/bob_probe.txt. Depends on: tests/look_bench.gd, Viewmodel.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz bob probe", "bob_probe")
	var me: Node = b.me
	var lm := get_tree().root.find_child("cope_stadium", true, false) as Node3D
	await b.go(lm.global_transform * Vector3(0, 1.0, -60))  # the open field: room to walk
	me.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await get_tree().create_timer(1.0).timeout
	var vm: Node = me.viewmodel
	for mode: String in ["walk", "sprint"]:
		Input.action_press("move_forward")
		if mode == "sprint":
			Input.action_press("sprint")
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var amt := 0.0
		var spd := 0.0
		me.global_position = lm.global_transform * Vector3(0, 1.0, -60)
		me.velocity = Vector3.ZERO
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 2500:
			await get_tree().process_frame
			var o: Vector3 = vm.arms.fp_place.origin
			if Time.get_ticks_msec() - t0 > 700:
				lo = Vector3(minf(lo.x, o.x), minf(lo.y, o.y), minf(lo.z, o.z))
				hi = Vector3(maxf(hi.x, o.x), maxf(hi.y, o.y), maxf(hi.z, o.z))
			amt = maxf(amt, float(vm.motion._amt))
			var v: Vector3 = me.velocity
			spd = maxf(spd, Vector2(v.x, v.z).length())
		b.lines.append("%s: speed seen %.2f m/s, viewmodel's speed %.2f, bob amount %.2f, gun moved x %.1f mm y %.1f mm, moved %.1f m" % [
			mode, spd, float(vm.motion.speed), amt, (hi.x - lo.x) * 1000.0, (hi.y - lo.y) * 1000.0,
			me.global_position.distance_to(lm.global_transform * Vector3(0, 1.0, -60))])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/bob_probe_%s.png" % mode))
		Input.action_release("move_forward")
		Input.action_release("sprint")
		await get_tree().create_timer(0.8).timeout
	b.finish("bob_probe.txt")
