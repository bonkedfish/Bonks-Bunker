# TeeProbe — D-170: the women's blue tee "detached / not fitting". The female casual + shorts looks on both bodies,
# torso close-ups front / side / back, standing, mid-run, mid-throw and mid-swing (12-08), against magenta (a gap you can see through shows
# magenta). Results: tests/_look/tee_<body>_<outfit>_<pose>_<view>.png, tee_probe.txt (mesh / weight facts).
# Depends on: AppearanceRules, CharacterAnimator, CharacterFit.
extends Node3D

var lines := PackedStringArray()


func _ready() -> void:
	get_window().size = Vector2i(600, 600)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(1, 0, 1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 35.0
	add_child(cam)
	for b: String in ["female_avg", "female_heavy"]:
		for o: String in ["casual", "shorts"]:
			var look := AppearanceRules.sanitize({"body": b, "outfit": o, "hair": "ponytail"})
			var a := CharacterAnimator.new()
			add_child(a)
			a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
			_facts(b + "/" + o, a)
			for pose: String in ["idle", "run", "throw", "attack"]:  # 12-08: + an overhand throw and a swing
				if pose != "idle":
					a.one_shot(pose, 10.0 if pose == "run" else 1.5)
				for k in (24 if pose != "throw" and pose != "attack" else 20):
					a.update(1.0 / 60.0, false, false, 100.0, false, false)
					await get_tree().process_frame
				var hm := float(AppearanceRules.dress(look).height_m)
				var chest := Vector3(0, hm * 0.72, 0)
				for view: String in ["front", "side", "back"]:
					var off: Vector3 = {"front": Vector3(0.25, 0.05, -1.1), "side": Vector3(1.1, 0.05, 0.0),
						"back": Vector3(-0.25, 0.1, 1.1)}[view]
					cam.transform = Transform3D(Basis.looking_at(-off), chest + off)
					cam.current = true
					await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("res://tests/_look/tee_%s_%s_%s_%s.png" % [b, o, pose, view])
			a.free()
	lines.append_array(CharacterFit.report)
	var f := FileAccess.open("res://tests/_look/tee_probe.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()


func _facts(name_: String, a: CharacterAnimator) -> void:
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bo.size() / maxi(v.size(), 1)
		var used := {}
		var unweighted := 0
		for i in v.size():
			var tot := 0.0
			for j in per:
				tot += we[i * per + j]
				if we[i * per + j] > 0.2:
					used[str(mi.skin.get_bind_name(bo[i * per + j]))] = true
			if tot < 0.5:
				unweighted += 1
		var mat := mi.get_active_material(0)
		lines.append("%s %s: %d verts, %d with little weight, %d per vertex, binds %d, bones used %s, mat %s cull %s" % [
			name_, mi.name, v.size(), unweighted, per, mi.skin.get_bind_count(), str(used.keys()), mat.resource_name if mat else "-",
			(mat as BaseMaterial3D).cull_mode if mat is BaseMaterial3D else -1])
