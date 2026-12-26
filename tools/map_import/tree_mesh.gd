# TreeMesh - D-219 (was a procedural Y-stick tree): turns what tools/trees/grow_trees.py grew (a work file, format in its header) into
# the game's tree meshes: one surface each, bark and leaf cards together (shaders/tree.gdshader), compressed, with "tree_shape"
# {trunk, limbs, blobs} as metadata (D-091: trunk colliders and disc golf read it). Offline only.
# Depends on: nothing (materials are given).
class_name TreeMesh
extends RefCounted


# [{id, variant, near: ArrayMesh, mid: ArrayMesh}] of a work file.
static func read(path: String) -> Array:
	var b := FileAccess.get_file_as_bytes(path)
	if b.is_empty():
		return []
	var n := b.decode_u32(0)
	var head: Array = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	var out := []
	for e: Dictionary in head:
		var shape := _shape(e.shape)
		var item := {"id": str(e.id), "variant": int(e.variant)}
		for part: String in ["near", "mid"]:
			var m := _mesh(b, 4 + n + int(e[part].at), int(e[part].verts), int(e[part].index))
			m.set_meta("tree_shape", shape)
			item[part] = m
		out.append(item)
	return out


static func _mesh(b: PackedByteArray, at: int, verts: int, index: int) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(at, at + verts * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = b.slice(at + verts * 12, at + verts * 24).to_vector3_array()
	var o := at + verts * 24
	a[Mesh.ARRAY_TANGENT] = b.slice(o, o + verts * 16).to_float32_array()
	o += verts * 16
	a[Mesh.ARRAY_COLOR] = b.slice(o, o + verts * 16).to_color_array()
	o += verts * 16
	a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + verts * 8).to_vector2_array()
	o += verts * 8
	a[Mesh.ARRAY_TEX_UV2] = b.slice(o, o + verts * 8).to_vector2_array()
	o += verts * 8
	a[Mesh.ARRAY_INDEX] = b.slice(o, o + index * 4).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return mesh


static func _shape(s: Dictionary) -> Dictionary:
	var limbs := []
	for l: Array in s.limbs:
		limbs.append([_v(l[0]), _v(l[1]), float(l[2]), float(l[3])])
	var blobs := []
	for q: Array in s.blobs:
		blobs.append([_v(q[0]), float(q[1])])
	return {"trunk": [_v(s.trunk[0]), _v(s.trunk[1]), float(s.trunk[2]), float(s.trunk[3])], "limbs": limbs, "blobs": blobs}


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
