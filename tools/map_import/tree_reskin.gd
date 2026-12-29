# TreeReskin - D-219: swaps every tree, bush, shrub, stump, fallen trunk and limb of one finished cell for the new ones: same spots, turns
# and heights; colliders, navmesh and everything else stay as saved. In the far shell the brown-green double cones go and the
# cards of the same trees come (so a far cell looks like the near one that replaces it). Offline only. Depends on: TreePlanter.
extends RefCounted

const META := "tree_look"
const VERSION := 1
const OLD := ["mid_tree_", "tree_", "shrub_a_", "shrub_b_", "shrub_c_", "mid_stump_", "stump_", "mid_dead_trunk_", "dead_trunk_", "mid_branch_", "branch_", "FarTrees"]
# old shrub models (Poly Haven heath plants) -> garden and hedge bushes gone wild: [ids, lowest, highest metres]
const SHRUBS := {"shrub_a": [["boxwood", "juniper"], 0.7, 1.3], "shrub_b": [["dogwood", "bush_round"], 0.9, 1.7], "shrub_c": [["bush_round", "lilac"], 0.9, 1.8]}
const FAR_TREE := [Color(0.36, 0.37, 0.24), Color(0.3, 0.27, 0.22)]  # build_cells COLOR_FAR_TREE / _BARE


# Everything that is to be replanted under `holder`, as TreePlanter plants; the old nodes are freed.
static func gather(holder: Node) -> Array:
	var out: Array = []
	for n in holder.get_children():
		var name := str(n.name)
		var old := ""
		for p: String in OLD:
			if name.begins_with(p):
				old = p
				break
		if old == "" or not n is MultiMeshInstance3D:
			continue
		if not old.begins_with("mid_") and old != "FarTrees" and n.multimesh:
			_read(n, out)
		holder.remove_child(n)
		n.free()
	return out


static func _read(n: MultiMeshInstance3D, out: Array) -> void:
	var part := str(n.name).split("_")  # <kind>_<variant>_<bx>_<bz>; kinds may contain "_"
	var kind := "_".join(part.slice(0, part.size() - 3))
	for own in TreePlanter.transforms(n.multimesh):
		var xf := n.transform * own
		var plant := swap(kind, xf)
		if plant.is_empty():
			push_warning("TreeReskin: no new plant for " + kind)
		else:
			out.append(plant)


# The new plant for one old instance (TreePlanter entry); [] if this kind is none of ours.
static func swap(kind: String, xf: Transform3D) -> Array:
	var id := kind.trim_prefix("tree_")
	if SHRUBS.has(kind):
		var s: Array = SHRUBS[kind]
		var h := absi(hash(Vector2i(roundi(xf.origin.x * 10.0), roundi(xf.origin.z * 10.0)) + Vector2i(5, 9)))
		var b := absi(hash([floori(xf.origin.x / TreePlanter.BLOCK), floori(xf.origin.z / TreePlanter.BLOCK)]))
		id = s[0][b % 2]
		xf.basis = xf.basis.orthonormalized().scaled(Vector3.ONE * lerpf(s[1], s[2], (h % 100) / 100.0) * (0.6 if id == "juniper" else 1.0))
	if not TreePlanter.has(id):
		return []
	if kind.begins_with("tree_"):
		xf = TreePlanter.proportions(xf)
	return [id, TreePlanter.pick(id, xf.origin), xf, TreePlanter.shade(xf.origin)]


# Without the old far trees (told by their colour); null if there was none.
static func clean_shell(mesh: Mesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var keep := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null or col.is_empty():
		return null
	for t in range(0, col.size(), 3):
		if col[t].a < 0.1 or not _is_tree(col[t]):   # alpha 0 = a building (D-218), some are painted like leaves
			keep.append_array([t, t + 1, t + 2])
	if keep.size() == col.size():
		return null
	var out := ArrayMesh.new()
	if keep.is_empty():
		return out
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		var src: PackedVector3Array = a[k]
		var dst := PackedVector3Array()
		dst.resize(keep.size())
		for i in keep.size():
			dst[i] = src[keep[i]]
		b[k] = dst
	var c := PackedColorArray()
	c.resize(keep.size())
	for i in keep.size():
		c[i] = col[keep[i]]
	b[Mesh.ARRAY_COLOR] = c
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out


static func _is_tree(c: Color) -> bool:
	for t: Color in FAR_TREE:
		var k := c.g / t.g
		if k > 0.6 and k < 1.15 and absf(c.r - t.r * k) < 0.009 and absf(c.b - t.b * k) < 0.009:
			return true
	return false
