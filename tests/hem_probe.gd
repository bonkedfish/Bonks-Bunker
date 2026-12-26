# HemProbe — D-169: the pale band under the heavy body's shorts. Shoots the hips as built, without the shorts mesh,
# and with the body's own (not rebuilt) normals, under the sky light the band shows in. Results: tests/_look/hem_<n>.png.
# Depends on: AppearanceRules, CharacterAnimator.
extends Node3D


func _ready() -> void:
	get_window().size = Vector2i(800, 600)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 35.0
	add_child(cam)
	var look := AppearanceRules.sanitize({"body": "female_heavy", "outfit": "shorts", "hair": "none"})
	var a := CharacterAnimator.new()
	add_child(a)
	a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
	for k in 30:
		a.update(1.0 / 60.0, false, false, 100.0, false, false)
		await get_tree().process_frame
	var hp := Vector3(0, 1.65 * 0.42, 0)
	var from := hp + Vector3(0.3, 0.05, -0.8)
	cam.transform = Transform3D(Basis.looking_at(hp - from), from)
	cam.current = true
	var meshes := a.find_children("*", "MeshInstance3D", true, false)
	var info := PackedStringArray(["dress keys: " + str(AppearanceRules.dress(look).keys())])
	for mi: MeshInstance3D in meshes:
		info.append("%s %s aabb %s dropped %s" % [mi.name, mi.mesh.get_class() if mi.mesh else "-",
			mi.mesh.get_aabb() if mi.mesh else AABB(), mi.has_meta("hem_dropped")])
	var fi := FileAccess.open("res://tests/_look/hem_probe.txt", FileAccess.WRITE)
	fi.store_string("\n".join(info))
	fi.close()
	var orig := (load(str(AppearanceRules.dress(look).path)) as PackedScene).instantiate()
	var raw: Mesh = null
	for m: MeshInstance3D in orig.find_children("outfit_*", "MeshInstance3D", true, false):
		raw = m.mesh
	for n in 3:  # 0 as built, 1 without the shorts, 2 the body with the export's own normals (no fix_normals)
		for mi: MeshInstance3D in meshes:
			var nm := str(mi.name)
			mi.visible = mi.skin != null and not (n == 1 and nm.contains("suit"))
			if n == 2 and nm.begins_with("outfit_"):
				mi.mesh = raw
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://tests/_look/hem_%d.png" % n)
	get_tree().quit()
