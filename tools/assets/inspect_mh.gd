# InspectMh — D-131 one-off look inside the MakeHuman part exports: node tree, skeleton bones (rest position in
# model space, parent), meshes (surfaces, materials, skin bind count, AABB) for one body, one outfit and one hair,
# plus the UAL animation source's bones for comparison. Log: tests/_look/inspect_mh.txt. Depends on: nothing.
extends Node

const FILES := ["res://assets/characters/makehuman_parts/outfit_work_male_avg.fbx"]

var _log := PackedStringArray()


func _ready() -> void:
	for path: String in FILES:
		_log.append("=== " + path)
		var scene := load(path) as PackedScene
		if scene == null:
			_log.append("  can't load")
			continue
		var root := scene.instantiate()
		add_child(root)
		_tree(root, root, 1)
		for sk: Skeleton3D in root.find_children("*", "Skeleton3D", true, false):
			var to_root := (root as Node3D).global_transform.affine_inverse() * sk.global_transform
			_log.append("  skeleton %s, %d bones, to-root %s" % [sk.name, sk.get_bone_count(), to_root])
			for i in sk.get_bone_count():
				var g := to_root * sk.get_bone_global_rest(i)
				_log.append("    %d %s parent %s at %s y-axis %s" % [i, sk.get_bone_name(i),
					sk.get_bone_name(sk.get_bone_parent(i)) if sk.get_bone_parent(i) >= 0 else "-",
					g.origin.snapped(Vector3.ONE * 0.001), g.basis.y.normalized().snapped(Vector3.ONE * 0.01)])
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var mats := []
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s)
				mats.append("%s(%s)" % [m.resource_name if m else "none",
					(m as BaseMaterial3D).albedo_texture.resource_path.get_file() if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture else "-"])
			_log.append("  mesh %s: %d surfaces %s, skin binds %d, skeleton %s, aabb %s" % [mi.name,
				mi.mesh.get_surface_count(), mats, mi.skin.get_bind_count() if mi.skin else -1, mi.skeleton,
				(mi.global_transform * mi.get_aabb())])
			if mi.skin and mi.skin.get_bind_count() > 0:
				_log.append("    bind 0 name '%s' bone %d" % [mi.skin.get_bind_name(0), mi.skin.get_bind_bone(0)])
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var m := mi.get_active_material(0) as BaseMaterial3D
			if m == null:
				continue
			_log.append("  mat %s: transp %d, cull %d, normal %s %s, rough %.2f %s, metal %.2f, spec %.2f, rim %s, clearcoat %s, uv1 %s, filter %d, shading %d, vcolor %s, alpha_tex %s, albedo %s, detail %s, heightmap %s, ao %s" % [
				mi.name, m.transparency, m.cull_mode, m.normal_enabled, m.normal_texture.resource_path if m.normal_texture else "-",
				m.roughness, m.roughness_texture.resource_path if m.roughness_texture else "-", m.metallic, m.metallic_specular,
				m.rim_enabled, m.clearcoat_enabled, m.uv1_scale, m.texture_filter, m.shading_mode, m.vertex_color_use_as_albedo,
				m.albedo_texture_force_srgb, m.albedo_color, m.detail_enabled, m.heightmap_enabled, m.ao_enabled])
			var arr := mi.mesh.surface_get_arrays(0)
			_log.append("    verts %d, has tangents %s, has uv2 %s, color %s" % [(arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
				arr[Mesh.ARRAY_TANGENT] != null, arr[Mesh.ARRAY_TEX_UV2] != null, arr[Mesh.ARRAY_COLOR] != null])
		for ap: AnimationPlayer in root.find_children("*", "AnimationPlayer", true, false):
			_log.append("  anims: %s" % ", ".join(ap.get_animation_list()))
		root.queue_free()
	var f := FileAccess.open("res://tests/_look/inspect_mh.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _tree(n: Node, root: Node, depth: int) -> void:
	if depth > 4:
		return
	_log.append("  %s%s [%s]" % ["  ".repeat(depth), n.name, n.get_class()])
	for c in n.get_children():
		if not (c is BoneAttachment3D):
			_tree(c, root, depth + 1)
