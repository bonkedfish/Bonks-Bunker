# RailLook - D-219 pictures of the railgun's beam at three ages through a thin wall, and a lit relay. Out: tests/_look/rail_*.png.
# Depends on: RailFx, PierceRay, assets/props/dorn/relay.glb. Needs a renderer.
extends Node3D


func _ready() -> void:
	get_window().size = Vector2i(900, 500)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.16, 0.2, 0.27)
	we.environment.ambient_light_color = Color(0.4, 0.45, 0.55)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment.glow_enabled = true
	add_child(we)
	for b: Array in [[Vector3(0, -0.5, 0), Vector3(60, 1, 60)], [Vector3(0, 1.5, -9), Vector3(5, 3, 0.2)]]:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = b[1]
		cs.shape = shape
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = b[1]
		mi.mesh = box
		body.add_child(mi)
		body.position = b[0]
		add_child(body)
	var relay := (load("res://assets/props/dorn/relay.glb") as PackedScene).instantiate() as Node3D
	relay.position = Vector3(-1.6, 0, -3.5)
	relay.rotation.y = 0.5
	add_child(relay)
	for g: MeshInstance3D in relay.find_children("*", "MeshInstance3D", true, false):
		CharacterAnimator.rail_glow(g, 1.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.65, 0), Vector3(0, 1.4, -8))
	for i in 6:
		await get_tree().physics_frame
	var ray := PierceRay.cast(get_world_3d().direct_space_state, cam.position, -cam.global_basis.z, 80.0, WeaponDB.get_weapon("railgun_dorn").pierce)
	print("holes %d, end %s" % [ray.marks.size() / 2, ray.end])
	for i in 3:
		RailFx.of(get_tree()).shot(Vector3(0.2, 1.45, -0.7), ray.end, ray.marks)
		for k: int in [1, 4, 9][i]:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://tests/_look/rail_%d.png" % i)
		for k in 20:
			await get_tree().process_frame
	get_tree().quit()
