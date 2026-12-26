# Purpose: report what the downloaded hats / goggles / hair GLBs hold (meshes, triangles, size, materials, textures)
# so they can be fitted to the MakeHuman heads. Writes res://tests/_look/inspect_wear.txt.
# Depends on: the GLBs under res://assets/characters/wear/ and res://assets/characters/hair_cards/ (imported).
extends Node

const DIRS := ["res://assets/characters/wear/", "res://assets/characters/hair_cards/"]


func _ready() -> void:
	var out := PackedStringArray()
	for root: String in DIRS:
		for sub in DirAccess.get_directories_at(root):
			for f in DirAccess.get_files_at(root + sub):
				if not f.ends_with(".glb"):
					continue
				var path: String = root + sub + "/" + f
				var ps := load(path) as PackedScene
				if ps == null:
					out.append("%s: did not load" % path)
					continue
				var n := ps.instantiate()
				add_child(n)
				out.append("== %s" % path)
				var box := AABB()
				var first := true
				for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
					var tris := 0
					for s in mi.mesh.get_surface_count():
						var arr := mi.mesh.surface_get_arrays(s)
						var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
						tris += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
						var m := mi.get_active_material(s)
						var desc := str(m.resource_name) if m else "none"
						if m is BaseMaterial3D:
							var bm := m as BaseMaterial3D
							desc += " albedo %s tex %s normal %s rough %s alpha %d cull %d" % [bm.albedo_color,
								bm.albedo_texture.get_size() if bm.albedo_texture else "-",
								bm.normal_texture.get_size() if bm.normal_texture else "-",
								bm.roughness_texture.get_size() if bm.roughness_texture else "-",
								bm.transparency, bm.cull_mode]
						out.append("  surf %s/%d: %s" % [mi.name, s, desc])
					var gb := mi.global_transform * mi.mesh.get_aabb()
					box = gb if first else box.merge(gb)
					first = false
					out.append("  mesh %s tris %d xf %s" % [mi.name, tris, mi.global_transform])
				out.append("  bounds pos %s size %s" % [box.position, box.size])
				n.queue_free()
	var o := FileAccess.open("res://tests/_look/inspect_wear.txt", FileAccess.WRITE)
	o.store_string("\n".join(out))
	o.close()
	get_tree().quit()
