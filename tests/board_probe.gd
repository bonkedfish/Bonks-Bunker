# BoardProbe - D-211: is the Meepo's deck above the ground you see? Rides across the road by Cope Stadium, stops, and
# logs the board's height over the physics ground plus a low side shot (board_probe_*.png).
# Results: tests/_look/board_probe.txt. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")


func _ready() -> void:
	var b := Bench.new()
	add_child(b)
	await b.start("zz board probe", "board_probe")
	b.hour(13.0)
	var me: Node = b.me
	me.net_look = AppearanceRules.default_look()
	var lm := get_tree().root.find_child("cope_stadium", true, false) as Node3D
	var home: Vector3 = lm.global_transform * Vector3(0, 0.0, -110)
	await b.go(home + Vector3.UP * 150.0)
	home.y = b.ground_y(home) + 1.0
	await b.go(home)
	me.inventory.host_add("meepo", 1)
	me.camera.make_current()
	me.meepo.net_riding = true
	var cam := Camera3D.new()
	add_child(cam)
	for i in 4:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		Input.action_press("move_forward")
		await get_tree().create_timer(0.45).timeout
		b.lines.append("rolling %d: board visible %s, on floor %s, speed %.1f" % [i, str(me.meepo._board.is_visible_in_tree()), str(me.is_on_floor()),
			Vector2(me.velocity.x, me.velocity.z).length()])
		me.pitch = deg_to_rad(-75.0)
		me.head.rotation.x = me.pitch
		await get_tree().create_timer(0.1).timeout
		await _save("roll_%d" % i)
		Input.action_release("move_forward")
		await get_tree().create_timer(1.6).timeout
		var hit: Dictionary = me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			me.global_position + Vector3.UP, me.global_position + Vector3.DOWN * 2.0, 0xFFFFFFFF, [me.get_rid()]))
		b.lines.append("stopped %d: board %.3f m over physics ground (%s)" % [i, me.meepo._board.global_position.y - float(hit.get("position", Vector3.ZERO).y),
			str(hit.collider.name) if hit else "none"])
		cam.global_position = me.global_position + me.global_basis * Vector3(1.4, 0.35, -0.6)
		cam.look_at(me.global_position + Vector3.UP * 0.2)
		cam.make_current()
		await get_tree().process_frame
		await _save("side_%d" % i)
		me.camera.make_current()
	b.finish("board_probe.txt")


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/board_probe_%s.png" % n))
