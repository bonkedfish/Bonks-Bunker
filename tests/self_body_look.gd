# SelfBodyLook - D-211: your own body in first person and the sprint gun. On the open field by Cope Stadium: looks
# down standing, walking, sprinting and on the Meepo (shots self_body_<name>.png), checks the body is shown with the
# head hidden and the arms hidden while the gun shows, and logs the viewmodel's sprint blend and the gun's pitch.
# Results: tests/_look/self_body_look.txt. Depends on: tests/look_bench.gd, Player, Viewmodel, CharacterAnimator.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var me: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz self body look", "self_body_look")
	b.hour(13.0)
	me = b.me
	var lm := get_tree().root.find_child("cope_stadium", true, false) as Node3D
	var home: Vector3 = lm.global_transform * Vector3(0, 0.0, -110)  # open ground past the stands
	await b.go(home + Vector3.UP * 150.0)
	home.y = b.ground_y(home) + 1.0
	await b.go(home)
	me.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await get_tree().create_timer(1.5).timeout
	var body: CharacterAnimator = me.body
	var sk: Skeleton3D = body.skeleton()
	if sk:
		var nk := ArmIK.bone(sk, "neck_01")
		if nk >= 0:
			var ng: Vector3 = sk.global_transform * sk.get_bone_global_pose(nk).origin
			b.lines.append("eye %.2f m above the feet, neck %.2f m, neck %.2f m behind the eye" % [me.camera.global_position.y - me.global_position.y,
				ng.y - me.global_position.y, (me.global_transform.affine_inverse() * ng).z])
	b.check(body.visible and body.hide_head and body.hide_arms, "own body shown, head hidden, arms hidden behind the gun arms")
	await _snap("stand_down", -70.0, 0.5)
	await _snap("stand_ahead", -25.0, 0.3)
	for mode: String in ["walk", "sprint"]:
		me.global_position = home
		me.velocity = Vector3.ZERO
		Input.action_press("move_forward")
		if mode == "sprint":
			Input.action_press("sprint")
		await _snap(mode + "_down", -65.0, 1.6)
		if mode == "sprint":
			var vm: Node = me.viewmodel
			var pl: Transform3D = vm.arms.fp_place
			b.lines.append("sprint: viewmodel sprint blend %.2f, speed %.2f m/s, gun pitch %.1f deg" % [float(vm.motion.sprint),
				float(vm.motion.speed), rad_to_deg(pl.basis.get_euler().x)])
			b.check(float(vm.motion.sprint) > 0.9, "gun lowered while sprinting")
			await _snap("sprint_gun", 0.0, 0.2)
		Input.action_release("move_forward")
		Input.action_release("sprint")
		await get_tree().create_timer(0.6).timeout
	# on the Meepo: hold the riding flag (no board in the test inventory) - the body stands on its idle
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 800:
		me.meepo.net_riding = true
		await get_tree().process_frame
	me.meepo.net_riding = true
	b.lines.append("meepo: viewmodel %s, arms hidden %s" % [str(me.viewmodel.visible), str(body.hide_arms)])
	await _snap("meepo_down", -60.0, 0.1)
	me.meepo.net_riding = false
	await b.perf("own body standing")
	b.finish("self_body_look.txt")


func _snap(shot_name: String, pitch_deg: float, wait_s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(wait_s * 1000.0):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED  # the window may not have focus: movement needs a captured mouse
		me.pitch = deg_to_rad(pitch_deg)
		me.head.rotation.x = me.pitch
		await get_tree().process_frame
	me.pitch = deg_to_rad(pitch_deg)
	me.head.rotation.x = me.pitch
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/self_body_%s.png" % shot_name))
	b.lines.append("shot self_body_%s.png" % shot_name)
