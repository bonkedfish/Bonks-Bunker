# NavFaces - D-224 C: height-map colliders as triangles for baking a navmesh. Solid map cells and the bomb crater have empty corners (NAN) in their height maps where
# other shapes lie; Godot's own parser knows no empty corners. take_out() lifts those shapes out of a tree that is about to be parsed and gives back their
# faces, add() puts these into the source. Offline only. Depends on: nothing.
extends RefCounted


# The shapes are gone from the tree afterwards (the caller owns copies or throws the tree away).
static func take_out(root: Node, box := AABB()) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for n: Node in root.find_children("*", "CollisionShape3D", true, false):
		var c := n as CollisionShape3D
		if not c.shape is HeightMapShape3D:
			continue
		if not c.disabled:
			out.append(faces(c, box))
		c.get_parent().remove_child(c)
		c.free()
	return out


static func add(source: NavigationMeshSourceGeometryData3D, list: Array[PackedVector3Array]) -> void:
	for f in list:
		if not f.is_empty():
			source.add_faces(f, Transform3D.IDENTITY)


# Triangles of one height map in the world, only those inside box (if it has a size).
static func faces(c: CollisionShape3D, box := AABB()) -> PackedVector3Array:
	var h := c.shape as HeightMapShape3D
	var w := h.map_width
	var d := h.map_depth
	var data := h.map_data
	var xf := c.global_transform if c.is_inside_tree() else _place(c)
	var pts := PackedVector3Array()
	pts.resize(w * d)
	for z in d:
		for x in w:
			pts[z * w + x] = xf * Vector3(x - (w - 1) * 0.5, data[z * w + x], z - (d - 1) * 0.5)
	var out := PackedVector3Array()
	var flip := xf.basis.determinant() < 0.0
	for z in d - 1:
		for x in w - 1:
			var a := z * w + x
			for t: Array in [[a, a + 1, a + w], [a + 1, a + w + 1, a + w]]:
				if is_nan(data[t[0]]) or is_nan(data[t[1]]) or is_nan(data[t[2]]):
					continue
				if box.size != Vector3.ZERO and not (box.has_point(pts[t[0]]) or box.has_point(pts[t[1]]) or box.has_point(pts[t[2]])):
					continue
				out.append(pts[t[0]])
				out.append(pts[t[2 if flip else 1]])
				out.append(pts[t[1 if flip else 2]])
	return out


static func _place(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t
