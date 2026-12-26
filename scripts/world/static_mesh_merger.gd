# StaticMeshMerger — put on the root of a hand-built landmark. At load it merges every MeshInstance3D
# below it into one mesh per material, so a landmark made of many small editable boxes costs only a
# handful of draw calls. Collision is untouched. Skips anything inside a node in group "loot_containers"
# or "no_merge" (things that may change at runtime), and (D-192) furniture named in interior_props.json name_roles,
# which InteriorLook replaces with a model. Originals are freed after merging. D-205: flat colours listed in
# data/art/surface_textures.json (by the material's sub-resource id, per scene) get photo textures (SurfaceTextures).
# D-218: <scene>_dress.scn next to the scene is added as a child and its meta "replaces" names the boxes it takes over (their collision stays).
# Depends on: PropFit, SurfaceTextures.
extends Node3D


func _ready() -> void:
	var scene := scene_file_path.get_file().get_basename()
	var dress := scene_file_path.get_basename() + "_dress.scn"  # D-218 trim, windows, furniture shapes built by tools/landmarks/build_bonk_home.tscn
	if scene != "" and ResourceLoader.exists(dress):
		var d := (load(dress) as PackedScene).instantiate() as Node3D
		for base: String in d.get_meta("replaces", []):  # boxes the dress draws as real things
			for n in get_children():
				if n is Node3D and str(n.name).substr(0, str(n.name).rfind("_")) == base:
					for mi in ([n] if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)):
						(mi as MeshInstance3D).mesh = null
		d.add_to_group("no_merge")
		add_child(d)
	var originals: Array[MeshInstance3D] = []
	_collect(self, originals)
	var inverse := global_transform.affine_inverse()
	var by_material := {}  # Material -> SurfaceTool
	for mi in originals:
		if mi.mesh == null:
			continue
		var xf := inverse * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if not by_material.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_material[mat] = st
			by_material[mat].append_from(mi.mesh, s, xf)
	for mat in by_material:
		var merged := MeshInstance3D.new()
		merged.name = "Merged"
		merged.mesh = by_material[mat].commit()
		var scope := scene_file_path.get_file().get_basename() if scene_file_path != "" else str(name)  # "bonk_bunker"
		merged.material_override = SurfaceTextures.textured(mat, _mat_id(mat), scope)  # D-205 photo textures
		add_child(merged)
	for mi in originals:
		mi.queue_free()


func _collect(node: Node, out: Array[MeshInstance3D]) -> void:
	var swap: Dictionary = PropFit.cfg().get("name_roles", {}) if not PropFit.catalog().is_empty() else {}
	for child in node.get_children():
		if child.is_in_group("loot_containers") or child.is_in_group("no_merge"):
			continue
		var base := str(child.name)
		if base.rfind("_") > 0 and base.substr(base.rfind("_") + 1).is_valid_int():
			base = base.substr(0, base.rfind("_"))
		if swap.has(base):
			continue  # D-192: furniture InteriorLook swaps for a real model must stay its own mesh so it can be hidden
		if child is MeshInstance3D:
			out.append(child)
		_collect(child, out)


# The material's sub-resource id in the scene file without "Mat_" ("Mat_bunker_floor" -> "bunker_floor").
func _mat_id(mat: Material) -> String:
	if mat == null:
		return ""
	var id := str(mat.resource_scene_unique_id) if "resource_scene_unique_id" in mat else ""
	return id.trim_prefix("Mat_")

