# KhsMerge - D-218: joins the room meshes of the school that share material, storey and block (BLOCK_M). Every mesh costs 3 x 64 KB of video memory on
# Windows, however small it is, and 80 rooms with 25 materials each made 2,000 of them. Lamps stay in their rooms. Depends on: nothing.
extends RefCounted

const BLOCK_M := 60.0


static func run(root: Node3D, upper_y: float) -> Vector2i:
	var groups := {}
	var before := 0
	for room: Node in root.find_children("Room_*", "Node3D", false, false):
		for n: Node in room.get_children():
			var mi := n as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			before += 1
			var c := mi.mesh.get_aabb().get_center()
			var key := "%s|%d|%d|%d|%d|%d" % [mi.name, floori(c.x / BLOCK_M), floori(c.z / BLOCK_M), 1 if c.y > upper_y else 0, int(mi.visibility_range_end), mi.cast_shadow]
			groups.get_or_add(key, []).append(mi)
	var i := 0
	for key: String in groups:
		var list: Array = groups[key]
		var first := list[0] as MeshInstance3D
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi: MeshInstance3D in list:
			st.append_from(mi.mesh, 0, mi.transform)
		var out := MeshInstance3D.new()
		out.name = "%s_%d" % [first.name, i]
		out.mesh = st.commit()
		out.material_override = first.material_override
		out.visibility_range_end = first.visibility_range_end + (BLOCK_M * 0.5 if list.size() > 1 else 0.0)
		out.visibility_range_end_margin = first.visibility_range_end_margin
		out.cast_shadow = first.cast_shadow
		root.add_child(out)
		for mi: MeshInstance3D in list:
			mi.free()
		i += 1
	return Vector2i(before, i)
