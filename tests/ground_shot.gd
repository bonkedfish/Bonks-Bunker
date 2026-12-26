# GroundShot - D-214: before / after pictures of feet on the road, the sidewalk and by a curb, in plain colours (works
# without the world textures). User args: --dirs=res://a,res://b (cell folders) --cell=cell_16_9 --out=/tmp/x
# A body is put down where a physics ray says the ground is, like the game does. Depends on: ground_tris.gd, CharacterAnimator.
extends Node3D

const GT := preload("res://tools/map_import/ground_tris.gd")

var cam := Camera3D.new()


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var dirs := ["res://world/generated/cells"]
	var cell := "cell_16_9"
	var out := "/tmp/ground"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dirs="):
			dirs = Array(a.trim_prefix("--dirs=").split(","))
		if a.begins_with("--cell="):
			cell = a.trim_prefix("--cell=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(900, 560)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.68, 0.74)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	we.environment.ambient_light_energy = 0.55
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 60, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	add_child(cam)
	cam.current = true
	var guy := CharacterAnimator.new()
	add_child(guy)
	guy.set_model("zombie_basic")
	for i in dirs.size():
		var r := (load("%s/%s.scn" % [dirs[i], cell]) as PackedScene).instantiate()
		for n in r.get_children():
			var nm := str(n.name)
			if nm.begins_with("Street_") or nm == "Terrain":
				var mi: MeshInstance3D = n if n is MeshInstance3D else n.get_node("Mesh")
				mi.material_override = _mat({"Terrain": Color(0.36, 0.38, 0.2), "Street_sidewalk": Color(0.62, 0.61, 0.58),
					"Street_concrete": Color(0.45, 0.44, 0.42)}.get(nm, Color(0.24, 0.24, 0.25)))
			elif nm != "Paving":
				n.free()
		add_child(r)
		for k in 3:
			await get_tree().physics_frame
		await _shots(r, guy, "%s/%d_" % [out, i])
		r.free()
	get_tree().quit()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var n := NoiseTexture2D.new()
	n.noise = FastNoiseLite.new()
	n.noise.frequency = 0.05
	n.seamless = true
	n.color_ramp = Gradient.new()
	n.color_ramp.set_color(0, c.darkened(0.35))
	n.color_ramp.set_color(1, c.lightened(0.15))
	m.albedo_texture = n
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.7
	m.roughness = 0.95
	return m


func _shots(cell: Node, guy: Node3D, prefix: String) -> void:
	var pav := GT.paving(cell)
	var v: PackedVector3Array = pav.curb
	var k := int(v.size() / 3 * 0.37) * 3
	var long := v[k + 1] - v[k]
	for e: Vector3 in [v[k + 2] - v[k + 1], v[k] - v[k + 2]]:
		if e.length() > long.length():
			long = e
	var along := Vector3(long.x, 0, long.z).normalized()
	var mid := (v[k] + v[k + 1] + v[k + 2]) / 3.0
	var side := along.cross(Vector3.UP)
	var look := GT.new()
	for kind: String in pav:
		look.add(pav[kind], kind)
	for t in range(3, 40):  # which way the sidewalk is
		var p := mid + side * t * 0.1
		var h := look.top(p.x, p.z)
		if h[1] >= 0 and look.kinds[h[1]] in ["asphalt", "concrete"]:
			side = -side
			break
	for s: Array in [["sidewalk", 2.8, 1.3, 0.35], ["curb", 0.0, 1.3, 0.35], ["road", -1.2, 1.3, 0.35], ["gutter", -0.12, 1.3, 0.3], ["street", 2.8, 5.0, 1.5]]:
		var at := mid + side * float(s[1])
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 5, at + Vector3.DOWN * 5, 1))
		guy.global_position = hit.position
		guy.rotation.y = atan2(along.x, along.z) + 0.5
		guy.update(0.016, false, false, 100.0, false, false)
		cam.global_position = hit.position + (along * 0.9 - side * (0.5 if s[0] != "street" else 1.2)).normalized() * float(s[2]) + Vector3.UP * float(s[3])
		cam.look_at(hit.position + Vector3.UP * (0.12 if s[0] != "street" else 0.7))
		cam.fov = 50
		for f in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(prefix + str(s[0]) + ".png")
