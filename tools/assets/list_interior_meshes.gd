# ListInteriorMeshes — 12-12 survey (read-only): for every landmark in data/art/interiors.json, loads its scene and
# writes each MeshInstance3D below 3.2 m (local) - name, parent, mesh class, size - to tests/_look/interior_meshes.txt,
# so the boxy furniture can be matched to real models. Depends on: DataLoader.
extends Node


func _ready() -> void:
	var cfg: Dictionary = DataLoader.load_json("res://data/art/interiors.json")
	var out := PackedStringArray()
	var keys: Array = cfg.get("buildings", {}).keys()
	out.append("interiors.json keys: %s; buildings: %s" % [cfg.keys(), keys])
	for key: String in keys:
		var path := "res://world/landmarks/%s.scn" % key
		if not ResourceLoader.exists(path):
			out.append("== %s: no %s" % [key, path])
			continue
		var root := (load(path) as PackedScene).instantiate() as Node3D
		var n := 0
		var names := {}
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			var xf := root.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else _local(mi, root)
			var box := xf * mi.mesh.get_aabb()
			if box.position.y > 3.2 or box.size.y > 4.0:
				continue
			n += 1
			var nm := str(mi.name).rstrip("0123456789_")
			names[nm] = int(names.get(nm, 0)) + 1
			if n <= 400:
				out.append("%s | %s / %s | %s | %s | surfaces %d" % [key, mi.get_parent().name, mi.name, mi.mesh.get_class(), box.size.snapped(Vector3.ONE * 0.01), mi.mesh.get_surface_count()])
		out.append("== %s: %d low meshes, by name: %s" % [key, n, names])
		root.free()
	var f := FileAccess.open("res://tests/_look/interior_meshes.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()


func _local(n: Node3D, root: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != root:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf
