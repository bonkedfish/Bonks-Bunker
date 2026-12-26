# zombie_mesh_dump - D-212: writes each zombie model's rest-pose mesh (as Godot imports it) for bake_zombie_look.py:
# one json per model with, per surface: texture file names, vertices (m), normals, uvs, triangle indices and each
# vertex's strongest bone name. Run: Godot --headless --path . -s tools/characters/zombie_mesh_dump.gd -- --out=<dir>
# Depends on: tools/characters/zombie_look_bake.json (model list), MixamoRetarget.strip's bone prefix rule (copied).
extends SceneTree


func _init() -> void:
	var out := "user://zombie_bake"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/characters/zombie_look_bake.json"))
	for id: String in cfg.models:
		var root := (load(cfg.models[id].fbx) as PackedScene).instantiate()
		var surfaces := []
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var bones := PackedStringArray()
			var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
			for b in mi.skin.get_bind_count():
				var n := str(mi.skin.get_bind_name(b))
				if n.is_empty() and skel:
					n = skel.get_bone_name(mi.skin.get_bind_bone(b))
				bones.append(n.get_slice(":", 1) if ":" in n else n.trim_prefix("mixamorig").lstrip("0123456789_"))
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var per: int = (arr[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() / vs.size()
				var top := PackedInt32Array()
				for v in vs.size():
					var best := 0
					for k in per:
						if arr[Mesh.ARRAY_WEIGHTS][v * per + k] > arr[Mesh.ARRAY_WEIGHTS][v * per + best]:
							best = k
					top.append(arr[Mesh.ARRAY_BONES][v * per + best])
				surfaces.append({"mesh": str(mi.name), "surface": s, "albedo": m.albedo_texture.resource_path.get_file(),
					"normal": m.normal_texture.resource_path.get_file(), "cut": m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
					"v": _flat3(vs), "n": _flat3(arr[Mesh.ARRAY_NORMAL]), "uv": _flat2(arr[Mesh.ARRAY_TEX_UV]),
					"i": Array(arr[Mesh.ARRAY_INDEX]), "b": Array(top), "bones": Array(bones)})
		var f := FileAccess.open(out.path_join(id + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"surfaces": surfaces}))
		f.close()
		root.free()
		print("dumped ", id)
	quit()


func _flat3(a: PackedVector3Array) -> Array:
	var o := []
	for v in a:
		o.append_array([v.x, v.y, v.z])
	return o


func _flat2(a: PackedVector2Array) -> Array:
	var o := []
	for v in a:
		o.append_array([v.x, v.y])
	return o
