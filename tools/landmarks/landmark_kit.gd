# LandmarkKit — geometry helpers for generated landmark scenes (D-047): collects boxes, cylinders, roofs, ramps,
# flower clumps and swept profiles into ONE mesh per material (built at tool time, so the landmark costs a handful
# of draw calls) plus one StaticBody with box/trimesh collision. Materials come from the landmark's data file:
# photo textures from assets/textures/<id>/ (world triplanar, so no UVs are needed) or flat colours (+ optional "emission"; D-205:
# flat walls / ceilings / floors named in data/art/surface_textures.json "kit" get a photo texture tinted by the colour); "visible_m"
# sets a visibility range on that material's mesh. place() adds scene instances (loot, NPCs). save() writes the scene.
# 12-12: boxes whose material is a furniture material (data/art/interior_props.json box_roles) are not drawn: touching
# boxes of the same role are grouped and save() puts real models (data/art/prop_catalog.json) of that role there,
# turned and sized to the group, tiled along long ones; the boxes' collision stays.
# D-218: every plain material is one of the worn looks of WornMaterials (data/art/worn_materials.json) in the landmark's own colour; quads carry their size so
# the shader can round and rub edges. "floors" (storey heights), "wear" (strength) and "cell_m" (> 0: meshes split into blocks that size, so a big place culls)
# may be set before building. Landmarks in the library's "skip" list are built as before.
# Depends on: WornMaterials, PropFit (tool-time only); scripts/world/prop_lod.gd on the placed models.
class_name LandmarkKit
extends RefCounted

const TEXTURES_DIR := "res://assets/textures"

var root := Node3D.new()
var body := StaticBody3D.new()
var frame := Transform3D.IDENTITY  # applied to everything added (place/rotate a sub-part of the landmark)
var _defs: Dictionary
var _mats: Dictionary = {}  # id -> Material
var _sts: Dictionary = {}   # id -> SurfaceTool
var _tris := 0
var _furn_n := 0
var _furn: Array = []  # 12-12: [role, Transform3D (frame applied), size] of furniture boxes, placed as models in save()
var _tops: Dictionary = {}  # D-191: flat faces drawn (floors, counters, ...) by 4 m bucket - what furniture can stand on
var _big_tops: Array[AABB] = []  # ... and the ones too big to bucket
var floors: Array = [0.0]   # D-218 heights of the storeys' floors, lowest first (at most 4): wear knows how high above the floor it is
var wear := 1.0             # D-218 0 = as new, 1 = worn, up to 2
var cell_m := 0.0           # D-218 block size of the meshes, 0 = one mesh per material. Keep it big: every mesh costs 3 x 64 KB of video memory, however small it is
var dress := false          # D-218 true: boxes with a rule in worn_materials.json "shapes" are drawn as counters, shelves, curtains ... (WornDress)
var room_middles: Array[Vector3] = []  # D-218 shelves turn their open side towards the nearest of these
var piece := -1.0           # D-218 >= 0: number of the piece being drawn (its shade and grain offset); boxes set their own
var _worn: Dictionary = {}  # material id -> its worn look ("" = old material)
var _left: Dictionary = {}  # 12-12 survey: material -> [count, sample size] of furniture-sized boxes still drawn as boxes


func _init(scene_name: String, material_defs: Dictionary) -> void:
	root.name = scene_name
	body.name = "Collision"
	root.add_child(body)
	_defs = material_defs


# --- solids ------------------------------------------------------------------------------

# Box of `size` centred at `xf.origin`, rotated by xf.basis. collide adds a matching BoxShape3D.
func box_xf(xf: Transform3D, size: Vector3, mat: String, collide := true, skip_faces: Array = []) -> void:
	if dress and mat != "" and WornDress.shape(self, xf, size, mat):  # D-218
		if collide:
			_add_box(xf, size)
		return
	var rule := _box_rule(mat, size)
	if not rule.is_empty():
		# [role, world xf, size, mat, xf, frame, skip_faces, ids]; drawn as a box after all if nothing holds it up (D-191)
		_furn.append([str(rule.role), frame * xf, size, mat, xf, frame, skip_faces, rule.get("ids", [])])
		if collide:
			var fs := CollisionShape3D.new()
			var fb := BoxShape3D.new()
			fb.size = size
			fs.shape = fb
			fs.transform = frame * xf
			body.add_child(fs)
		return
	_draw_box(xf, size, mat, skip_faces)
	if collide:
		_add_box(xf, size)


func _add_box(xf: Transform3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.transform = frame * xf
	body.add_child(shape)


func _draw_box(xf: Transform3D, size: Vector3, mat: String, skip_faces: Array) -> void:
	if size.y >= 0.3 and size.y <= 2.2 and maxf(size.x, size.z) <= 5.0 and minf(size.x, size.z) >= 0.25:
		var e: Array = _left.get(mat, [0, size])
		e[0] = int(e[0]) + 1
		_left[mat] = e
	var h := size * 0.5
	var c := []
	for i in 8:
		c.append(xf * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	var faces := {"top": [2, 6, 7, 3], "bottom": [0, 1, 5, 4], "north": [0, 2, 3, 1], "south": [4, 5, 7, 6],
		"west": [0, 4, 6, 2], "east": [1, 3, 7, 5]}
	var keep := piece
	if piece < 0.0:
		piece = _seed(xf.origin)
	for f: String in faces:
		if f in skip_faces:
			continue
		var q: Array = faces[f]
		quad(c[q[0]], c[q[1]], c[q[2]], c[q[3]], mat)
	piece = keep


# A number 0..1 that stays the same for a place, so a rebuild looks the same.
func _seed(p: Vector3) -> float:
	return fposmod(sin(p.x * 12.9898 + p.y * 37.719 + p.z * 78.233) * 43758.5453, 1.0)


# The worn look of a material (D-218), "" when it keeps its old one.
func worn_look(mat: String) -> String:
	if not _worn.has(mat):
		_worn[mat] = WornMaterials.look_for(str(root.name), mat, _defs.get(mat, {}))
	return _worn[mat]


func _add_top(a: AABB) -> void:
	if a.size.x > 40.0 or a.size.z > 40.0:
		_big_tops.append(a)
		return
	for x in range(floori(a.position.x / 4.0), floori(a.end.x / 4.0) + 1):
		for z in range(floori(a.position.z / 4.0), floori(a.end.z / 4.0) + 1):
			var k := Vector2i(x, z)
			if not _tops.has(k):
				_tops[k] = []
			(_tops[k] as Array).append(a)


# World-space AABB of a (possibly rotated) box.
func _world_box(wxf: Transform3D, size: Vector3) -> AABB:
	var h := size * 0.5
	var a := AABB(wxf.origin, Vector3.ZERO)
	for i in 8:
		a = a.expand(wxf * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	return a


func box(center: Vector3, size: Vector3, mat: String, yaw := 0.0, collide := true) -> void:
	box_xf(Transform3D(Basis(Vector3.UP, yaw), center), size, mat, collide)


# Box spanning lo..hi (axis aligned).
func block(lo: Vector3, hi: Vector3, mat: String, collide := true) -> void:
	box((lo + hi) * 0.5, hi - lo, mat, 0.0, collide)


# Walkable ramp of width w from a (bottom centre of the start edge) to b (top centre of the end edge).
func ramp(a: Vector3, b: Vector3, w: float, thick: float, mat: String) -> void:
	var along := b - a
	var fwd := along.normalized()
	var side := Vector3(fwd.z, 0, -fwd.x).normalized()
	var up := fwd.cross(side).normalized()
	if up.y < 0:
		up = -up
		side = -side
	var basis := Basis(side, up, fwd)
	box_xf(Transform3D(basis, (a + b) * 0.5 - up * thick * 0.5), Vector3(w, thick, along.length()), mat)


# Vertical post/cylinder (sides segments), no caps underneath.
func cylinder(base: Vector3, radius: float, height: float, mat: String, sides := 8, collide := false) -> void:
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var p0 := base + Vector3(cos(a0), 0, sin(a0)) * radius
		var p1 := base + Vector3(cos(a1), 0, sin(a1)) * radius
		quad(p0, p0 + Vector3.UP * height, p1 + Vector3.UP * height, p1, mat)
		tri(base + Vector3.UP * height, p1 + Vector3.UP * height, p0 + Vector3.UP * height, mat)
	if collide:
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = height
		shape.shape = cyl
		shape.transform = frame * Transform3D(Basis(), base + Vector3.UP * height * 0.5)
		body.add_child(shape)


# Disc (flat, facing up) of radius at centre, e.g. flower heads, pads.
func disc(centre: Vector3, radius: float, mat: String, sides := 12, normal := Vector3.UP) -> void:
	var t := normal.cross(Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP).normalized()
	var b := normal.cross(t)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		tri(centre, centre + (t * cos(a1) + b * sin(a1)) * radius, centre + (t * cos(a0) + b * sin(a0)) * radius, mat)


# Four-sided (hip) roof: eave rectangle lo..hi (x, z) at height y, rising `rise` to a ridge of length ridge_x.
func hip_roof(lo: Vector2, hi: Vector2, y: float, rise: float, mat: String, ridge_x := 0.0) -> void:
	var c := (lo + hi) * 0.5
	var r0 := Vector3(c.x - ridge_x * 0.5, y + rise, c.y)
	var r1 := Vector3(c.x + ridge_x * 0.5, y + rise, c.y)
	var a := Vector3(lo.x, y, lo.y)
	var b := Vector3(hi.x, y, lo.y)
	var cc := Vector3(hi.x, y, hi.y)
	var d := Vector3(lo.x, y, hi.y)
	quad(a, r0, r1, b, mat)   # north slope
	quad(cc, r1, r0, d, mat)  # south slope
	tri(b, r1, cc, mat)
	tri(d, r0, a, mat)
	quad(a, b, cc, d, mat)    # soffit


# Thin railing along a polyline at height h above each point (top rail + posts every `post_m`).
func railing(pts: PackedVector3Array, h: float, mat: String, post_m := 1.5, collide := true) -> void:
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var d := b - a
		var len_h := Vector2(d.x, d.z).length()
		var yaw := atan2(d.x, d.z)
		var mid := (a + b) * 0.5
		var tilt := atan2(d.y, len_h)
		var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -tilt), mid + Vector3.UP * h)
		box_xf(xf, Vector3(0.06, 0.06, d.length()), mat, false)
		box_xf(Transform3D(xf.basis, mid + Vector3.UP * h * 0.5), Vector3(0.03, 0.03, d.length()), mat, false)
		var n := maxi(1, ceili(len_h / post_m))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			box(p + Vector3.UP * h * 0.5, Vector3(0.06, h, 0.06), mat, 0.0, false)
		if collide:
			box_xf(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -tilt), mid + Vector3.UP * h * 0.5),
				Vector3(0.1, h, d.length()), "", true)


# A clump of wild flowers / tall grass: n crossed vertical quads on material `mat` (shaders/wild_flowers.gdshader
# cuts stems and petal heads out of each quad: COLOR = petal colour, UV = quad 0..1, UV2.x = per-quad seed).
func flowers(centre: Vector3, radius: float, n: int, colors: Array, rng: RandomNumberGenerator, mat: String,
		height := Vector2(0.35, 0.9)) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var p := centre + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * radius
		var h := rng.randf_range(height.x, height.y)
		var w := h * rng.randf_range(0.9, 1.3)
		var col: Color = colors[rng.randi_range(0, colors.size() - 1)]
		col = col * rng.randf_range(0.8, 1.1)
		var yaw := rng.randf() * PI
		for k in 2:
			var e := Vector3(cos(yaw + k * PI * 0.5), 0, sin(yaw + k * PI * 0.5)) * w * 0.5
			var sd := Vector2(rng.randf() * 100.0, 0.0)
			_vert(p - e, col, mat, Vector2(0, 0), sd)
			_vert(p + e + Vector3.UP * h, col, mat, Vector2(1, 1), sd)
			_vert(p + e, col, mat, Vector2(1, 0), sd)
			_vert(p - e, col, mat, Vector2(0, 0), sd)
			_vert(p - e + Vector3.UP * h, col, mat, Vector2(0, 1), sd)
			_vert(p + e + Vector3.UP * h, col, mat, Vector2(1, 1), sd)


# Surface swept around `centre` from angle a0 to a1 (radians, 0 = +x, PI/2 = +z) through a radial profile of
# (radius, height) points; tread_mat on flat parts, riser_mat on steep parts. Adds trimesh collision.
func sweep(centre: Vector3, profile: PackedVector2Array, a0: float, a1: float, segs: int, tread_mat: String,
		riser_mat: String) -> void:
	var faces := PackedVector3Array()
	for s in segs:
		var t0 := lerpf(a0, a1, float(s) / segs)
		var t1 := lerpf(a0, a1, float(s + 1) / segs)
		var d0 := Vector3(cos(t0), 0, sin(t0))
		var d1 := Vector3(cos(t1), 0, sin(t1))
		for i in range(profile.size() - 1):
			var p := profile[i]
			var q := profile[i + 1]
			var mat := riser_mat if absf(q.y - p.y) > (q.x - p.x) * 0.6 else tread_mat
			var v := [centre + d0 * p.x + Vector3.UP * p.y, centre + d1 * p.x + Vector3.UP * p.y,
				centre + d1 * q.x + Vector3.UP * q.y, centre + d0 * q.x + Vector3.UP * q.y]
			quad(v[0], v[1], v[2], v[3], mat)
			faces.append_array(PackedVector3Array([v[0], v[1], v[2], v[0], v[2], v[3]]))
	trimesh(faces)


func trimesh(faces: PackedVector3Array) -> void:
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	var world := PackedVector3Array()
	for v in faces:
		world.append(frame * v)
	concave.set_faces(world)
	shape.shape = concave
	body.add_child(shape)


# --- placed scenes ----------------------------------------------------------------------------

# Instances `scene` (e.g. a loot container or an NPC) at xf (under `frame`) with property overrides; saved with
# the landmark as an instance, so the scene's own script runs in game.
func place(scene: PackedScene, xf: Transform3D, props: Dictionary = {}, node_name := "") -> Node3D:
	var n := scene.instantiate() as Node3D
	if node_name != "":
		n.name = node_name
	for key: String in props:
		n.set(key, props[key])
	n.transform = frame * xf
	root.add_child(n)
	return n


# --- raw triangles ---------------------------------------------------------------------------

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: String) -> void:
	if mat != "" and worn_look(mat) != "":  # D-218: with its size, so the shader finds the edges
		var w := a.distance_to(b)
		var h := a.distance_to(d)
		_size = Vector2(w, h)
		_tan = (frame.basis * (b - a)).normalized()
		_quv = [Vector2.ZERO, Vector2(w, 0), Vector2(w, h)]
		tri(a, b, c, mat)
		_quv = [Vector2.ZERO, Vector2(w, h), Vector2(0, h)]
		tri(a, c, d, mat)
		_quv = []
		return
	tri(a, b, c, mat)
	tri(a, c, d, mat)


var _size := Vector2.ZERO
var _tan := Vector3.RIGHT
var _quv: Array = []


# Vertex data of a worn material: uv = metres in the piece, size = the piece (zero = edges unknown), tangent = direction of uv.x, box = has real edges.
func worn_vertex(st: SurfaceTool, uv := Vector2.ZERO, size := Vector2.ZERO, tangent := Vector3.RIGHT, n := Vector3.UP, side := 1.0, box := false) -> void:
	st.set_uv(uv)
	st.set_uv2(size)
	st.set_color(Color(maxf(piece, 0.0), 0.0, 0.0, 1.0 if box else 0.0))
	st.set_tangent(Plane(tangent, side))


func tri(a: Vector3, b: Vector3, c: Vector3, mat: String) -> void:
	if absf(a.y - b.y) < 0.01 and absf(a.y - c.y) < 0.01:  # D-191: flat faces (floors, slabs, tops) can hold furniture
		_add_top(AABB(frame * a, Vector3.ZERO).expand(frame * b).expand(frame * c))
	if mat == "":
		return
	var worn := worn_look(mat) != ""
	var st := _st(mat, (a + b + c) / 3.0)
	var n := frame.basis * (b - a).cross(c - a).normalized()
	var order := [a, c, b]  # Godot's front faces wind clockwise; n is the counter-clockwise (outward) normal
	var ids := [0, 2, 1]
	if n.y < -0.7 and not (worn and piece >= 0.0):  # flat pieces given in either winding: always face up (D-218: a box knows its underside)
		n = -n
		order = [a, b, c]
		ids = [0, 1, 2]
	var sg := 1.0
	if worn and not _quv.is_empty():
		sg = 1.0 if n.cross(_tan).dot(frame.basis * ((c - b) if (_quv[2] as Vector2).x > 0.0 else (c - a))) > 0.0 else -1.0
	for i in 3:
		if worn:
			if _quv.is_empty():
				worn_vertex(st)
			else:
				worn_vertex(st, _quv[ids[i]], _size, _tan, n, sg, piece >= 0.0)
		st.set_normal(n)
		st.add_vertex(frame * order[i])
	_tris += 1


func _vert(v: Vector3, col: Color, mat: String, uv := Vector2.ZERO, uv2 := Vector2.ZERO) -> void:
	var st := _st(mat)
	st.set_color(col)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.set_normal(Vector3.UP)
	st.add_vertex(frame * v)


# at = where the piece is (local to the frame): with cell_m the mesh of that block is used.
func _st(mat: String, at := Vector3.INF) -> SurfaceTool:
	var key := mat
	if cell_m > 0.0 and at != Vector3.INF:
		var w := frame * at
		key = "%s@%d_%d_%d" % [mat, floori(w.x / cell_m), _storey(w.y), floori(w.z / cell_m)]
	if not _sts.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sts[key] = st
	return _sts[key]


func _storey(y: float) -> int:
	var s := 0
	for i in floors.size():
		if y >= float(floors[i]) - 0.6:
			s = i
	return s


# --- output ------------------------------------------------------------------------------------

func save(path: String) -> String:
	var placed := _furnish()
	var ids: Array = _sts.keys()
	ids.sort()
	for key: String in ids:
		var id := key.get_slice("@", 0)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + key.replace("@", "_").replace("-", "n")
		if worn_look(id) != "":
			(_sts[key] as SurfaceTool).index()
		mi.mesh = (_sts[key] as SurfaceTool).commit()
		mi.material_override = _material(id)
		var def: Dictionary = _defs.get(id, {})
		if def.has("visible_m"):
			mi.visibility_range_end = float(def.visible_m)
			mi.visibility_range_end_margin = 10.0
		if not bool(def.get("shadows", true)):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	_own(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
	var msg := "%s: %d meshes, %d tris, %d collision shapes, %d furniture models -> %s (err %d)" % [root.name, ids.size(), _tris,
		body.get_child_count(), placed, path, err]
	var lk: Array = _left.keys()
	lk.sort_custom(func(a: String, b: String) -> bool: return int(_left[a][0]) > int(_left[b][0]))
	var ls := PackedStringArray()
	for m: String in lk.slice(0, 12):
		var sz: Vector3 = _left[m][1]
		ls.append("%s x%d (%.1fx%.1fx%.1f)" % [m, _left[m][0], sz.x, sz.y, sz.z])
	msg += " | box-shaped: " + ", ".join(ls)
	root.free()
	return msg


func _material(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	var def: Dictionary = _defs.get(id, {})
	if worn_look(id) != "":  # D-218
		_mats[id] = WornMaterials.make(worn_look(id), def, floors, wear)
		return _mats[id]
	if def.has("shader"):
		var sm := ShaderMaterial.new()
		sm.shader = load(str(def.shader))
		_mats[id] = sm
		return sm
	var tint: Array = def.get("color", [1.0, 1.0, 1.0])
	if not def.has("texture") and float(def.get("alpha", 1.0)) >= 1.0 and not def.has("emission") \
			and not bool(def.get("vertex_color", false)):
		var e := SurfaceTextures.entry(id, "kit")  # D-205: walls / ceilings / floors that were flat colours
		if not e.is_empty():
			var tm := SurfaceTextures.make(e, Color(tint[0], tint[1], tint[2]))
			if tm:
				tm.cull_mode = BaseMaterial3D.CULL_BACK if bool(def.get("cull_back", false)) else BaseMaterial3D.CULL_DISABLED
				_mats[id] = tm
				return tm
	var m := ORMMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(tint[0], tint[1], tint[2], float(def.get("alpha", 1.0)))
	if def.has("texture"):
		var dir := "%s/%s" % [TEXTURES_DIR, def.texture]
		m.albedo_texture = load(dir + "/albedo.jpg")
		m.normal_enabled = true
		m.normal_texture = load(dir + "/normal.jpg")
		m.orm_texture = load(dir + "/arm.jpg")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / float(def.get("tile_m", 2.0))
	else:
		m.roughness = float(def.get("roughness", 0.9))
		m.metallic = float(def.get("metallic", 0.0))
	if bool(def.get("vertex_color", false)):
		m.vertex_color_use_as_albedo = true
	if bool(def.get("cull_back", false)):
		m.cull_mode = BaseMaterial3D.CULL_BACK
	if float(def.get("alpha", 1.0)) < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if def.has("emission"):  # glowing bits (grow lights, string lights): [r, g, b, energy]
		var e: Array = def.emission
		m.emission_enabled = true
		m.emission = Color(e[0], e[1], e[2])
		m.emission_energy_multiplier = float(e[3]) if e.size() > 3 else 1.0
	_mats[id] = m
	return m


func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":  # instanced scenes keep their own children
			_own(c, owner_node)


# --- 12-12 furniture models ------------------------------------------------------------------------------

# The box_roles rule a furniture box matches (its material, height and footprint in range), or {} (drawn as a box).
func _box_rule(mat: String, size: Vector3) -> Dictionary:
	var br: Dictionary = PropFit.cfg().get("box_roles", {})
	if not br.has(mat) or PropFit.catalog().is_empty():
		return {}
	var rules: Array = br[mat] if br[mat] is Array else [br[mat]]
	for r: Dictionary in rules:
		if size.y < float(r.get("min_h", 0.2)) or size.y > float(r.get("max_h", 2.4)):
			continue
		if minf(size.x, size.z) < float(r.get("min_xz", 0.0)) or maxf(size.x, size.z) > float(r.get("max_xz", 99.0)):
			continue
		return r
	return {}


# D-191 gravity: a furniture box only becomes a model if its bottom rests on something (a floor, a counter, another
# furniture box) - a scoreboard or sign hung on a wall is drawn as the box it was instead of a floating model.
func _grounded(i: int) -> bool:
	var me := _world_box(_furn[i][1], _furn[i][2])
	var foot := Vector2(me.get_center().x, me.get_center().z)
	var tol := float(PropFit.cfg().get("ground_tol_m", 0.06))
	if absf(me.position.y) < maxf(tol, 0.15):
		return true  # on the ground the landmark stands on (terrain sits within a few cm of y 0)
	var near: Array = _big_tops.duplicate()
	near.append_array(_tops.get(Vector2i(floori(foot.x / 4.0), floori(foot.y / 4.0)), []))
	for t: AABB in near:
		if absf(t.end.y - me.position.y) < tol and Rect2(t.position.x, t.position.z, t.size.x, t.size.z).grow(0.05).has_point(foot):
			return true
	for j in _furn.size():
		if j == i:
			continue
		var o := _world_box(_furn[j][1], _furn[j][2])
		if absf(o.end.y - me.position.y) < tol and Rect2(o.position.x, o.position.z, o.size.x, o.size.z).grow(0.05).has_point(foot):
			return true
	return false


# Groups touching furniture boxes of one role, then plans models for each group (PropFit) into a PropStream "Props". Returns how many.
func _furnish() -> int:
	if _furn.is_empty():
		return 0
	var used := {}
	var placed := 0
	var stream: Node3D = null  # D-189: models are kept as data and built near a camera (PropStream)
	var keep := frame
	for i in _furn.size():
		if not _grounded(i):
			used[i] = true
			frame = _furn[i][5]
			_draw_box(_furn[i][4], _furn[i][2], _furn[i][3], _furn[i][6])
	frame = keep
	for i in _furn.size():
		if used.has(i):
			continue
		used[i] = true
		var role: String = _furn[i][0]
		var ids: Array = _furn[i][7]
		var xf0: Transform3D = _furn[i][1]
		var ax := xf0.basis.x.normalized()
		var az := xf0.basis.z.normalized()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var group := [i]
		var k := 0
		while k < group.size():
			var g: Array = _furn[group[k]]
			var b := PropFit.local_box(xf0.origin, ax, az, g[1], g[2])
			lo = lo.min(b[0])
			hi = hi.max(b[1])
			for j in _furn.size():
				if used.has(j) or str(_furn[j][0]) != role or _furn[j][7] != ids:
					continue
				var bj := PropFit.local_box(xf0.origin, ax, az, _furn[j][1], _furn[j][2])
				if AABB(b[0], b[1] - b[0]).grow(0.12).intersects(AABB(bj[0], bj[1] - bj[0])):
					used[j] = true
					group.append(j)
			k += 1
		var sz: Vector3 = _furn[i][2]  # one box that is itself a long row (theatre seating), not separate chairs
		if role in PropFit.cfg().get("no_row_roles", []) and maxf(sz.x, sz.z) > float(PropFit.cfg().get("row_ratio", 3.0)) * maxf(minf(sz.x, sz.z), 0.1):
			for gi: int in group:  # D-191: a theatre / stadium row of seats stays as built (no dining chairs in a row)
				frame = _furn[gi][5]
				_draw_box(_furn[gi][4], _furn[gi][2], _furn[gi][3], _furn[gi][6])
			frame = keep
			continue
		var plan := PropFit.plan(role, xf0.origin, ax, az, lo, hi, ids)
		if plan.is_empty():  # D-194: no model fits - keep the boxes rather than leave an invisible solid
			for gi: int in group:
				frame = _furn[gi][5]
				_draw_box(_furn[gi][4], _furn[gi][2], _furn[gi][3], _furn[gi][6])
			frame = keep
			continue
		for p: Array in plan:
			if stream == null:
				stream = Node3D.new()
				stream.name = "Props"
				stream.set_script(load("res://scripts/world/prop_stream.gd"))
				root.add_child(stream)
			stream.call("add", str(p[0]), p[1], p[2], p[3])
			placed += 1
	return placed
