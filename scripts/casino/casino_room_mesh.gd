# RoomMesh - D-216 the shape tools of the casino builder: quads with UVs, turned (lathe) shapes, tubes, bulb rows, extruded letters and whole
# meshes, collected into ONE mesh per material and added to the landmark by finish() (nodes "Mesh_<material>"). Front faces outward, UV in metres
# unless given. Bulbs / neon / glow use the casino shaders' vertex data (see shaders/casino_*.gdshader). Depends on: nothing but Godot.
class_name CasinoRoomMesh
extends RefCounted

var frame := Transform3D.IDENTITY   # applied to everything added
var col := Color.WHITE              # vertex colour of everything added
var uv2 := Vector2.ZERO
var sts: Dictionary = {}            # material id -> SurfaceTool
var tris := 0
var bulb_n := 0
var edge_mats: Dictionary = {}      # D-217 materials whose quads carry their size in UV2 (casino_worn.gdshader finds the edges with it)
var dead_share := 0.0               # D-217 share of the chasing / twinkling bulbs that have gone
static var _bulb: ArrayMesh


func st(mat: String) -> SurfaceTool:
	if not sts.has(mat):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts[mat] = s
	return sts[mat]


func vert(s: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2) -> void:
	s.set_color(col)
	s.set_uv(uv)
	s.set_uv2(uv2)
	s.set_normal((frame.basis * n).normalized())
	s.add_vertex(frame * p)


# Corners seen from the front: bottom left, bottom right, top right, top left. uv: a Rect2 of the texture (y down), or none = metres.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: String, uv := Rect2()) -> void:
	var n := (b - a).cross(d - a).normalized()
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	var t := [Vector2(0, h), Vector2(w, h), Vector2(w, 0), Vector2(0, 0)]
	if uv.size != Vector2.ZERO:
		t = [Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position]
	var p := [a, b, c, d]
	var s := st(mat)
	var keep := uv2
	if edge_mats.has(mat):
		uv2 = Vector2(w, h) if uv.size == Vector2.ZERO else Vector2.ZERO
	for i: int in [0, 2, 1, 0, 3, 2]:
		vert(s, p[i], n, t[i])
	uv2 = keep
	tris += 2


# A flat piece facing up (or down) with UV = its x, z in metres.
func flat(x0: float, z0: float, x1: float, z1: float, y: float, mat: String, down := false) -> void:
	var s := st(mat)
	var p := [Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)]
	for i: int in ([0, 1, 2, 0, 2, 3] if down else [0, 2, 1, 0, 3, 2]):
		vert(s, p[i], Vector3.DOWN if down else Vector3.UP, Vector2(p[i].x, p[i].z))
	tris += 2


func box(lo: Vector3, hi: Vector3, mat: String, bottom := true) -> void:
	quad(Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), mat)
	quad(Vector3(hi.x, lo.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), mat)
	quad(Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), mat)
	quad(Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), mat)
	quad(Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), mat)
	if bottom:
		quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), mat)


# A box centred at c turned by yaw (radians).
func tbox(c: Vector3, size: Vector3, mat: String, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	var keep := frame
	frame = frame * Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), c)
	box(-size * 0.5, size * 0.5, mat)
	frame = keep


# Turned shape round the y axis at c: profile (radius, height) from bottom to top, outside faces out. smooth = rounded shading along the profile.
func lathe(c: Vector3, prof: PackedVector2Array, segs: int, mat: String, a0 := 0.0, a1 := TAU, inside := false) -> void:
	var s := st(mat)
	var v := 0.0
	for i in prof.size() - 1:
		var p := prof[i]
		var q := prof[i + 1]
		var L := p.distance_to(q)
		var nr := Vector2(q.y - p.y, -(q.x - p.x)).normalized() * (-1.0 if inside else 1.0)
		for k in segs:
			var t0 := lerpf(a0, a1, float(k) / segs)
			var t1 := lerpf(a0, a1, float(k + 1) / segs)
			var d0 := Vector3(sin(t0), 0, cos(t0))
			var d1 := Vector3(sin(t1), 0, cos(t1))
			var r := maxf(p.x, q.x)
			var pts := [c + d0 * p.x + Vector3.UP * p.y, c + d1 * p.x + Vector3.UP * p.y, c + d1 * q.x + Vector3.UP * q.y, c + d0 * q.x + Vector3.UP * q.y]
			var ns := [d0 * nr.x + Vector3.UP * nr.y, d1 * nr.x + Vector3.UP * nr.y, d1 * nr.x + Vector3.UP * nr.y, d0 * nr.x + Vector3.UP * nr.y]
			var uvs := [Vector2(t0 * r, -v), Vector2(t1 * r, -v), Vector2(t1 * r, -v - L), Vector2(t0 * r, -v - L)]
			for j: int in ([0, 1, 2, 0, 2, 3] if inside else [0, 2, 1, 0, 3, 2]):
				vert(s, pts[j], ns[j], uvs[j])
			tris += 2
		v += L


func cyl(base: Vector3, r: float, h: float, mat: String, segs := 12) -> void:
	lathe(base, PackedVector2Array([Vector2(r, 0), Vector2(r, h), Vector2(0.001, h)]), segs, mat)


# Round tube through points.
func tube(pts: PackedVector3Array, r: float, mat: String, sides := 6, closed := false) -> void:
	var s := st(mat)
	var n := pts.size()
	var rings := []
	for i in n:
		var a := pts[(i - 1 + n) % n] if closed or i > 0 else pts[0]
		var b := pts[(i + 1) % n] if closed or i < n - 1 else pts[n - 1]
		var d := (b - a).normalized()
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := u.cross(d)
		var ring := []
		for k in sides + 1:
			var t := TAU * k / sides
			ring.append([pts[i] + (u * cos(t) + w * sin(t)) * r, u * cos(t) + w * sin(t)])
		rings.append(ring)
	for i in (n if closed else n - 1):
		var A: Array = rings[i]
		var B: Array = rings[(i + 1) % n]
		for k in sides:
			var q := [A[k], B[k], B[k + 1], A[k + 1]]
			for j: int in [0, 2, 1, 0, 3, 2]:
				vert(s, q[j][0], q[j][1], Vector2(float(k) / sides, i))
			tris += 2


func ring(c: Vector3, r: float, tube_r: float, mat: String, segs := 48, basis := Basis(), sides := 6) -> void:
	var p := PackedVector3Array()
	for i in segs:
		var a := TAU * i / segs
		p.append(c + basis * Vector3(sin(a) * r, 0, cos(a) * r))
	tube(p, tube_r, mat, sides, true)


# Marquee bulbs at points (low sphere). pattern: 0 steady, 1 chase, 2 twinkle, 3 dead.
func bulbs(pts: PackedVector3Array, r: float, pattern := 1.0, color := Color(1.0, 0.72, 0.34), mat := "bulbs") -> void:
	if _bulb == null:
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 6
		sm.rings = 3
		_bulb = ArrayMesh.new()
		_bulb.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sm.get_mesh_arrays())
	var arr := _bulb.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var s := st(mat)
	var keep := col
	col = color
	for i in pts.size():
		var gone := pattern > 0.5 and fposmod(float(bulb_n + i) * 0.7548777, 1.0) < dead_share
		for j in I:
			vert(s, pts[i] + V[j] * r, V[j], Vector2(i, 3.0 if gone else pattern))
		tris += I.size() / 3
	col = keep
	bulb_n += pts.size()


func line(a: Vector3, b: Vector3, step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := maxi(1, roundi(a.distance_to(b) / step))
	for i in n + 1:
		out.append(a.lerp(b, float(i) / n))
	return out


func circle(c: Vector3, r: float, n: int, basis := Basis()) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		out.append(c + basis * Vector3(sin(TAU * i / n) * r, 0, cos(TAU * i / n) * r))
	return out


# A sagging cable from a to b.
func swag(a: Vector3, b: Vector3, sag: float, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		out.append(a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t))
	return out


# Every triangle of a mesh, placed (its own normals, UVs; vertex colours multiplied by col when tint).
func add_mesh(m: Mesh, xf: Transform3D, mat: String, own_colors := false) -> void:
	var s := st(mat)
	var keep := col
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var T: Variant = arr[Mesh.ARRAY_TEX_UV]
		var C: Variant = arr[Mesh.ARRAY_COLOR]
		var I: Variant = arr[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = I if I != null and (I as PackedInt32Array).size() > 0 else PackedInt32Array(range(V.size()))
		for j in idx:
			if own_colors and C != null:
				col = (C as PackedColorArray)[j] * keep
			vert(s, xf * V[j], xf.basis * N[j], T[j] if T != null and (T as PackedVector2Array).size() > 0 else Vector2(V[j].x, V[j].y))
		tris += idx.size() / 3
	col = keep


# Solid letters `h` metres tall standing at xf (front = +z), faces in one material and sides in another.
func letters(text: String, font: String, h: float, depth: float, xf: Transform3D, face: String, side: String) -> float:
	var tm := TextMesh.new()
	tm.text = text
	tm.font = load("res://assets/fonts/%s.ttf" % font)
	tm.font_size = 64
	tm.pixel_size = h / 46.0
	tm.depth = depth
	tm.curve_step = 1.5
	var w := tm.get_aabb().size.x
	var am := ArrayMesh.new()
	for si in tm.get_surface_count():
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tm.surface_get_arrays(si))
	if am.get_surface_count() == 0:
		push_warning("letters: no mesh for " + text)
		return 0.0
	var arr := am.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(V.size()))
	for t in I.size() / 3:
		var nz := N[I[t * 3]].z
		if nz < -0.5:
			continue
		var s := st(face if nz > 0.5 else side)
		for j in 3:
			vert(s, xf * V[I[t * 3 + j]], xf.basis * N[I[t * 3 + j]], Vector2(V[I[t * 3 + j]].x, V[I[t * 3 + j]].y))
		tris += 1
	return w


# The letters along a circle (radius r at c), reading from outside, centred at angle mid.
func letters_round(text: String, font: String, h: float, depth: float, c: Vector3, r: float, mid: float, face: String, side: String, spacing := 1.06, tilt := 0.0) -> void:
	var ws := []
	var total := 0.0
	for ch in text:
		var tm := TextMesh.new()
		tm.text = ch if ch != " " else "n"
		tm.font = load("res://assets/fonts/%s.ttf" % font)
		tm.font_size = 64
		tm.pixel_size = h / 46.0
		var w := (tm.font.get_string_size(tm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x) * h / 46.0 * spacing
		ws.append(w)
		total += w
	var a := mid - total * 0.5 / r
	for i in text.length():
		var am: float = a + ws[i] * 0.5 / r
		if text[i] != " ":
			letters(text[i], font, h, depth, Transform3D(Basis(Vector3.UP, am) * Basis(Vector3.RIGHT, tilt), c + Vector3(sin(am), 0, cos(am)) * r), face, side)
		a += ws[i] / r


# mats: id -> Material; opts: id -> {visible_m, shadows}. Adds the meshes to root.
func finish(root: Node3D, mats: Dictionary, opts: Dictionary) -> int:
	var ids := sts.keys()
	ids.sort()
	for id: String in ids:
		var m: Material = mats.get(id)
		if m == null:
			push_warning("casino: no material '%s'" % id)
		var s: SurfaceTool = sts[id]
		s.index()
		if (m is BaseMaterial3D and (m as BaseMaterial3D).normal_enabled) or (m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("use_normal") == true):
			s.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + id
		mi.mesh = s.commit()
		mi.material_override = m
		var o: Dictionary = opts.get(id, {})
		mi.visibility_range_end = float(o.get("visible_m", 60.0))
		mi.visibility_range_end_margin = 5.0
		if not bool(o.get("shadows", false)):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return ids.size()
