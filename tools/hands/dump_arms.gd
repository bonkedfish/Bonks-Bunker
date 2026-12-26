# dump_arms - D-213: writes the arm meshes (skin + sleeves, rest pose, skeleton space scaled to metres) and skeleton of
# the player bodies as raw json for tools/hands/*.py (grip solver, hand detail texture). Run headless:
#   Godot --headless --path . res://tools/hands/dump_arms.tscn -- --out=<dir>
# Depends on: CharacterAnimator, AppearanceRules.
extends Node3D


func _ready() -> void:
	var out := "/tmp/arms"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	for body: String in AppearanceRules.data().bodies:
		for outfit: String in AppearanceRules.data().bodies[body].outfits:
			var look := AppearanceRules.default_look()
			look.body = body
			look.outfit = outfit
			var a := CharacterAnimator.new()
			add_child(a)
			a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
			_dump(a, out.path_join("%s_%s.json" % [body, outfit]))
			a.free()
	get_tree().quit()


func _dump(a: CharacterAnimator, path: String) -> void:
	var sk := a.skeleton()
	var d := {"scale": sk.global_basis.get_scale().x, "bones": [], "meshes": []}
	for i in sk.get_bone_count():
		var g := sk.get_bone_global_rest(i)
		d.bones.append([str(sk.get_bone_name(i)), sk.get_bone_parent(i), [g.basis.x.x, g.basis.x.y, g.basis.x.z, g.basis.y.x,
			g.basis.y.y, g.basis.y.z, g.basis.z.x, g.basis.z.y, g.basis.z.z, g.origin.x, g.origin.y, g.origin.z]])
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue
		var binds := []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			var p := mi.skin.get_bind_pose(b)
			binds.append([bi, [p.basis.x.x, p.basis.x.y, p.basis.x.z, p.basis.y.x, p.basis.y.y, p.basis.y.z, p.basis.z.x,
				p.basis.z.y, p.basis.z.z, p.origin.x, p.origin.y, p.origin.z]])
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var m := mi.get_active_material(s)
			d.meshes.append({"name": str(mi.name), "s": s, "binds": binds, "v": Array(v.to_byte_array().to_float32_array()),
				"uv": Array(uv.to_byte_array().to_float32_array()), "i": Array(arr[Mesh.ARRAY_INDEX]),
				"b": Array(arr[Mesh.ARRAY_BONES]), "w": Array(arr[Mesh.ARRAY_WEIGHTS]),
				"mat": (m as ShaderMaterial).shader.resource_path if m is ShaderMaterial else str(m)})
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	print("DUMP ", path)
