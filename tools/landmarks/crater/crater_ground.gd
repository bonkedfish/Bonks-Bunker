# CraterGround - D-224 C: the ground of the bomb crater as meshes and colliders. Inside CraterShape.cut_r a grid of 1 m in the crater's own material (16 blocks with
# their own levels of detail, boulders in the same meshes); outside it, up to the line where the map's cells go on, the 4 m squares of the map in the
# map's own ground material with a soft scorched layer over them. On the outer line every corner has exactly the height the map cells have there.
# Colliders: body "CraterGround" (height map, 1 m) and body "Terrain" (the outer squares; the name lets 3D grass grow there). Tool time only.
# Depends on: CraterShape, rocks.gd, shaders crater_ground / ground_paint, the cells' ground.tres.
extends RefCounted

const Rocks := preload("res://tools/landmarks/crater/rocks.gd")
const STEP := 4
const BLOCK := 64
const GROUND_MAT := "res://world/generated/cells/materials/ground.tres"

var shape: CraterShape
var natural := Callable()     # (x, z) in the landmark's frame -> height of the field over the landmark's origin
var half := 120               # m: the 1 m grid reaches this far
var _h := PackedFloat32Array()
var _inner := {}              # Vector2i (4 m square) -> true
var _n := 0
var boulders: Array = []      # [xf, points, detail]
var stats := {}


func _init(s: CraterShape, field: Callable) -> void:
	shape = s
	natural = field
	half = ceili(s.cut_r / STEP) * STEP + STEP
	_n = half * 2 + 1
	for z in range(-half, half, STEP):
		for x in range(-half, half, STEP):
			if Vector2(x + 2, z + 2).length() < s.cut_r and s.owns(x + 2, z + 2):
				_inner[Vector2i(x / STEP, z / STEP)] = true
	_h.resize(_n * _n)
	for z in _n:
		for x in _n:
			_h[z * _n + x] = exact(x - half, z - half)
	# corners of the 1 m grid on the edge between fine and coarse squares lie on the coarse square's straight edge
	for q: Vector2i in _inner:
		for side: Array in [[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1)], [Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(0, -1), Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0)]]:
			if _inner.has(q + side[0]):
				continue
			var a: Vector2i = (q + side[1]) * STEP
			var b: Vector2i = a + side[2] * STEP
			for i in range(1, STEP):
				var p: Vector2i = a + side[2] * i
				_h[(p.y + half) * _n + p.x + half] = lerpf(at(a.x, a.y), at(b.x, b.y), float(i) / STEP)


func exact(x: float, z: float) -> float:
	return float(natural.call(x, z)) + shape.offset(x, z)


func at(x: int, z: int) -> float:
	return _h[clampi(z + half, 0, _n - 1) * _n + clampi(x + half, 0, _n - 1)]


# Height of the ground as it is drawn, anywhere near the crater.
func y(x: float, z: float) -> float:
	if absf(x) < half - 1 and absf(z) < half - 1:
		var x0 := floori(x)
		var z0 := floori(z)
		var u := x - x0
		var w := z - z0
		return lerpf(lerpf(at(x0, z0), at(x0 + 1, z0), u), lerpf(at(x0, z0 + 1), at(x0 + 1, z0 + 1), u), w)
	return exact(x, z)


func normal(x: float, z: float, r := 1.0) -> Vector3:
	return Vector3(y(x - r, z) - y(x + r, z), 2.0 * r, y(x, z - r) - y(x, z + r)).normalized()


# Standing on the ground at (x, z), turned by yaw; tilt 0..1 = how much it leans with the slope; r = its size.
func on(x: float, z: float, yaw := 0.0, tilt := 1.0, r := 1.5, lift := 0.0) -> Transform3D:
	var up := Vector3.UP.lerp(normal(x, z, r), tilt).normalized()
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var side := up.cross(f).normalized()
	return Transform3D(Basis(side, up, side.cross(up)), Vector3(x, y(x, z) + lift, z))


func boulder(xf: Transform3D, size: Vector3, seed_: int, detail: int, body: StaticBody3D = null) -> void:
	var pts := Rocks.points(size, seed_, detail)
	boulders.append([xf, pts, detail])
	if body:
		var c := CollisionShape3D.new()
		var s := ConvexPolygonShape3D.new()
		var out := PackedVector3Array()
		for p in Rocks.points(size, seed_, 1):
			out.append(xf * p)
		s.points = out
		c.shape = s
		c.name = "Rock%d" % body.get_child_count()
		body.add_child(c)


# --- building ------------------------------------------------------------------------------------------------------

func build(root: Node3D, paint: ShaderMaterial) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crater_ground.gdshader")
	for p: Array in [["dirt_tex", "dirt/albedo.jpg"], ["dirt_nrm", "dirt/normal.jpg"], ["gravel_tex", "gravel/albedo.jpg"], ["gravel_nrm", "gravel/normal.jpg"], ["mask", "w_mask/mask.png"]]:
		mat.set_shader_parameter(p[0], load("res://assets/textures/" + p[1]))
	mat.set_shader_parameter("middle", shape.map)
	mat.set_shader_parameter("edge_r", shape.cut_r)
	mat.set_shader_parameter("field_tint", paint.get_shader_parameter("tint"))
	var holder := Node3D.new()
	holder.name = "Ground"
	root.add_child(holder)
	var total := 0
	var n := ceili(float(half) / BLOCK)
	for bz in range(-n, n):
		for bx in range(-n, n):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var any := false
			for z in range(bz * BLOCK, (bz + 1) * BLOCK, STEP):
				for x in range(bx * BLOCK, (bx + 1) * BLOCK, STEP):
					if _inner.has(Vector2i(floori(float(x) / STEP), floori(float(z) / STEP))):
						any = true
						for dz in STEP:
							for dx in STEP:
								_square(st, x + dx, z + dz)
						_skirt(st, Vector2i(floori(float(x) / STEP), floori(float(z) / STEP)))
			var box := Rect2(bx * BLOCK, bz * BLOCK, BLOCK, BLOCK)
			for b: Array in boulders:
				var o: Vector3 = (b[0] as Transform3D).origin
				if box.has_point(Vector2(o.x, o.z)):
					any = true
					var s := shape.stuff(o.x, o.z)
					Rocks.add(st, b[1], b[2], b[0], Color(s.r, s.g * 0.8, 0.0, 0.35), shape.map)
			if not any:
				continue
			st.index()
			var mi := MeshInstance3D.new()
			mi.name = "Block_%d_%d" % [bx + n, bz + n]
			mi.mesh = _with_lods(st)
			mi.material_override = mat
			holder.add_child(mi)
			total += _tris(mi.mesh)
	stats.inner_tris = total
	_outer(root, holder, paint)
	_colliders(root)


func _square(st: SurfaceTool, x: int, z: int) -> void:
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		var p := Vector3(x + d.x, at(x + d.x, z + d.y), z + d.y)
		st.set_normal(_grid_normal(x + d.x, z + d.y))
		st.set_uv(Vector2(p.x, p.z) + shape.map)
		st.set_color(_stuff(x + d.x, z + d.y))
		st.add_vertex(p)


# Where the fine squares meet the coarse ones a strip hangs down, so no pixel of sky shows between their corners.
func _skirt(st: SurfaceTool, q: Vector2i) -> void:
	for side: Array in [[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1)], [Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(0, -1), Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0)]]:
		if _inner.has(q + side[0]):
			continue
		var c: Vector2i = (q + side[1]) * STEP
		for i in STEP:
			var a: Vector2i = c + side[2] * i
			var b: Vector2i = a + side[2]
			for v: Array in [[a, 0.0], [b, 0.0], [b, 0.4], [a, 0.0], [b, 0.4], [a, 0.4], [a, 0.0], [b, 0.4], [b, 0.0], [a, 0.0], [a, 0.4], [b, 0.4]]:
				var p: Vector2i = v[0]
				st.set_normal(_grid_normal(p.x, p.y))
				st.set_uv(Vector2(p) + shape.map)
				st.set_color(_stuff(p.x, p.y))
				st.add_vertex(Vector3(p.x, at(p.x, p.y) - float(v[1]), p.y))


var _stuff_memo := {}

func _stuff(x: int, z: int) -> Color:
	var k := Vector2i(x, z)
	if not _stuff_memo.has(k):
		_stuff_memo[k] = shape.stuff(x, z)
	return _stuff_memo[k]


func _grid_normal(x: int, z: int) -> Vector3:
	return Vector3(at(x - 1, z) - at(x + 1, z), 2.0, at(x, z - 1) - at(x, z + 1)).normalized()


static func _with_lods(st: SurfaceTool) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()


static func _tris(m: Mesh) -> int:
	return (m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3


# The 4 m squares round it: the field's own ground, and the scorched layer (ground_paint.gdshader fades it out towards UV2.x = 0).
func _outer(root: Node3D, holder: Node3D, paint: ShaderMaterial) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var over := SurfaceTool.new()
	over.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var reach := 176
	var memo := {}
	for z in range(-reach, reach, STEP):
		for x in range(-reach, reach, STEP):
			if not shape.owns(x + 2, z + 2) or _inner.has(Vector2i(x / STEP, z / STEP)):
				continue
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var k := Vector2i(x, z) + d * STEP
				if not memo.has(k):
					var px := float(k.x)
					var pz := float(k.y)
					var here := at(k.x, k.y) if absi(k.x) < half and absi(k.y) < half else exact(px, pz)
					var s := 2.0
					var r := Vector2(px, pz).length()
					memo[k] = [Vector3(px, here, pz), Vector3(exact(px - s, pz) - exact(px + s, pz), 2.0 * s, exact(px, pz - s) - exact(px, pz + s)).normalized(),
						minf(146.0 - r + 7.0 * sin(atan2(pz, px) * 7.0), shape.inside_m(px, pz, 40.0) * 1.3 - 1.0), 0.004 if _touches_inner(k) else 0.03]   # flat on the seam: nothing to look under
				var v: Array = memo[k]
				st.set_normal(v[1])
				st.set_uv(Vector2(k) + shape.map)
				st.set_color(Color.WHITE)   # ground.gdshader: 8 m from any road
				st.add_vertex(v[0])
				over.set_normal(v[1])
				over.set_uv(Vector2(k) + shape.map)
				over.set_uv2(Vector2(v[2], 0.0))
				over.add_vertex(v[0] + Vector3(0, v[3], 0))
				faces.append(v[0])
	for e: Array in [["Outer", st, load(GROUND_MAT) if ResourceLoader.exists(GROUND_MAT) else null], ["Scorched", over, paint]]:
		(e[1] as SurfaceTool).index()
		(e[1] as SurfaceTool).generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = (e[1] as SurfaceTool).commit()
		mi.material_override = e[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	stats.outer_tris = faces.size() / 3
	var body := StaticBody3D.new()
	body.name = "Terrain"
	root.add_child(body)
	var c := CollisionShape3D.new()
	c.name = "Shape"
	var t := ConcavePolygonShape3D.new()
	t.backface_collision = true
	t.set_faces(faces)
	c.shape = t
	body.add_child(c)


func _touches_inner(corner: Vector2i) -> bool:
	var q := corner / STEP
	return _inner.has(q) or _inner.has(q - Vector2i(1, 0)) or _inner.has(q - Vector2i(0, 1)) or _inner.has(q - Vector2i(1, 1))


func _colliders(root: Node3D) -> void:
	var on := PackedByteArray()   # corners of fine squares
	on.resize(_n * _n)
	for q: Vector2i in _inner:
		for z in STEP + 1:
			for x in STEP + 1:
				on[(q.y * STEP + z + half) * _n + q.x * STEP + x + half] = 1
	var hm := HeightMapShape3D.new()
	hm.map_width = _n
	hm.map_depth = _n
	var data := PackedFloat32Array()   # turned a quarter, as SolidGround: Jolt splits its squares along the other diagonal
	for x in _n:
		for z in range(_n - 1, -1, -1):
			data.append(_h[z * _n + x] if on[z * _n + x] == 1 else NAN)
	hm.map_data = data
	var body := StaticBody3D.new()
	body.name = "CraterGround"
	root.add_child(body)
	var c := CollisionShape3D.new()
	c.name = "HeightMap"
	c.shape = hm
	c.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3.ZERO)
	body.add_child(c)
