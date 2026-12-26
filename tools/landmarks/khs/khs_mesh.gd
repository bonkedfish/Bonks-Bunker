# KhsMesh - D-218 the casino's shape tools (CasinoRoomMesh) writing the vertex data of the worn materials: UV = metres in the quad from its lower left corner,
# UV2 = its size, tangent along it, colour = the piece's own tint, alpha = its number (0 on walls: no edges). `soft` = turned / curved pieces without edges.
# Depends on: CasinoRoomMesh, shaders/worn_tint.gdshader.
extends CasinoRoomMesh

var _tan := Vector3.RIGHT
var _a := 0.0
var _n := 0


func vert(s: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2) -> void:
	s.set_color(Color(col.r, col.g, col.b, _a))
	s.set_uv(uv)
	s.set_uv2(uv2)
	s.set_tangent(Plane((frame.basis * _tan).normalized(), 1.0))
	s.set_normal((frame.basis * n).normalized())
	s.add_vertex(frame * p)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: String, uv := Rect2()) -> void:
	var n := (b - a).cross(d - a).normalized()
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	_tan = (b - a).normalized()
	var t := [Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
	if uv.size != Vector2.ZERO:
		t = [Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position]
	else:
		uv2 = Vector2(w, h)
		if _a == 0.0:
			_n += 1
			_a = 0.51 + 0.49 * fposmod(_n * 0.618034, 1.0)
	var p := [a, b, c, d]
	var s := st(mat)
	for i: int in [0, 2, 1, 0, 3, 2]:
		vert(s, p[i], n, t[i])
	uv2 = Vector2.ZERO
	_a = 0.0
	tris += 2


# All sides of one box share one piece number.
func box(lo: Vector3, hi: Vector3, mat: String, bottom := true) -> void:
	_n += 1
	var a := 0.51 + 0.49 * fposmod(_n * 0.618034, 1.0)
	var P := [lo, Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), hi, Vector3(lo.x, hi.y, hi.z)]
	for f: Array in ([[3, 2, 6, 7], [1, 0, 4, 5], [2, 1, 5, 6], [0, 3, 7, 4], [7, 6, 5, 4], [0, 1, 2, 3]] if bottom else [[3, 2, 6, 7], [1, 0, 4, 5], [2, 1, 5, 6], [0, 3, 7, 4], [7, 6, 5, 4]]):
		_a = a
		quad(P[f[0]], P[f[1]], P[f[2]], P[f[3]], mat)


# Solid letters with coarser curves than the casino's (there are many here).
func letters(text: String, font: String, h: float, depth: float, xf: Transform3D, face: String, side: String) -> float:
	var tm := TextMesh.new()
	tm.text = text
	tm.font = load("res://assets/fonts/%s.ttf" % font)
	tm.font_size = 32
	tm.pixel_size = h / 23.0
	tm.depth = depth
	tm.curve_step = 4.0
	var arr := tm.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(V.size()))
	for t in I.size() / 3:
		var nz := N[I[t * 3]].z
		if nz < -0.5:
			continue
		var s := st(face if nz > 0.5 else side)
		for j in 3:
			vert(s, xf * V[I[t * 3 + j]], xf.basis * N[I[t * 3 + j]], Vector2.ZERO)
		tris += 1
	return tm.get_aabb().size.x


func finish(root: Node3D, mats: Dictionary, opts: Dictionary) -> int:
	var ids := sts.keys()
	ids.sort()
	for id: String in ids:
		if mats.get(id) == null:
			push_warning("khs: no material '%s'" % id)
		var s: SurfaceTool = sts[id]
		s.index()
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + id
		mi.mesh = s.commit()
		mi.material_override = mats.get(id)
		var o: Dictionary = opts.get(id, opts.get("*", {}))
		mi.visibility_range_end = float(o.get("visible_m", 60.0))
		mi.visibility_range_end_margin = 4.0
		mi.visibility_range_begin = float(o.get("from_m", 0.0))
		if not bool(o.get("shadows", false)):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return ids.size()
