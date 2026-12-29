# GroundPaint — D-080: paints flat ground surfaces (golf greens, tees, fairways, bunkers, cart paths) onto the
# generated terrain. A landmark's "ground_paint" data file lists polygons and path lines in landmark-local metres;
# each is clipped to every terrain triangle it covers and laid on that triangle's plane, a few cm up (one lift per
# layer so overlapping layers never z-fight; paths go above sidewalk strips). One mesh per paint material per cell,
# no shadows; made solid with the streets by solid_ground.gd (D-214). Used only by the offline importer (build_cells).
# Paint file: {materials {id: {color, roughness?, texture?, tile_m?, edge_m?}}, layers [id, ...] (bottom to top),
#   polys [{mat, poly [[x, z], ...]}], paths [{mat, width, line [[x, z], ...]}]}
# lift_m (D-227): how high over the ground, instead of one step per layer.
# edge_m (D-129): the paint fades out over this far inside each shape's edge (distance to the edge per vertex in UV2 into
# shaders/ground_paint.gdshader: noise-broken, alpha-blended, layers ordered by render_priority; optional noise_m /
# breakup; mown turf D-227: stripe_* fringe_* dry* bare*, see the shader), so leaf litter / worn dirt blend into the grass instead of ending in a hard line (paths fade across
# their width, from the centre line out); a texture's normal.jpg
# is used too when it has one. lift_m: metres above the ground for this layer (soft layers never hide each other: render_priority orders them).
# Depends on: imported textures (assets/textures/<id>/albedo.jpg).
extends RefCounted

const LIFT_BASE := 0.03
const LIFT_STEP := 0.02
const TEXTURES_DIR := "res://assets/textures"
const TURF := ["stripe_m", "stripe_dir", "stripe_gain", "fringe_m", "fringe_tint", "dry", "dry_tint", "dry_m", "bare", "bare_col"]
const SOFT_SHADER := preload("res://shaders/ground_paint.gdshader")

var _mat_dir := ""
var _order: Array[String] = []    # material keys, bottom to top
var _mats: Dictionary = {}        # key -> Material
var _lift: Dictionary = {}        # key -> metres above the terrain
var _shapes: Array = []           # [key, PackedVector2Array map-space polygon, Rect2 bounds]
var _edge: Dictionary = {}        # key -> edge_m (0 = hard edge)


func _init(mat_dir: String) -> void:
	_mat_dir = mat_dir


# Adds one landmark's paint file; pos / rot place its local frame on the map (as LandmarkLoader does).
func add(paint: Dictionary, prefix: String, pos: Vector2, rot: float) -> void:
	var layers: Array = paint.get("layers", [])
	for i in layers.size():
		var id := str(layers[i])
		var key := prefix + "_" + id
		_order.append(key)
		_lift[key] = float(paint.materials[id].get("lift_m", LIFT_BASE + LIFT_STEP * i))  # D-227: under 1.2 cm = solid_ground.gd banks no earth up against it (hard strips beside a soft edge)
		_mats[key] = _material(key, paint.materials[id], i)
		_edge[key] = float(paint.materials[id].get("edge_m", 0.0))
	for p: Dictionary in paint.get("polys", []):
		var poly := PackedVector2Array()
		for v: Array in p.poly:
			poly.append(Vector2(v[0], v[1]).rotated(-rot) + pos)
		_add_shape(prefix + "_" + str(p.mat), poly)
	for p: Dictionary in paint.get("paths", []):  # each segment a rectangle, run on half a width past both ends
		var half := float(p.width) * 0.5
		var key := prefix + "_" + str(p.mat)
		var edge := minf(float(_edge.get(key, 0.0)), half)
		var line: Array = p.line
		for j in range(line.size() - 1):
			var a := Vector2(line[j][0], line[j][1]).rotated(-rot) + pos
			var b := Vector2(line[j + 1][0], line[j + 1][1]).rotated(-rot) + pos
			if a.distance_to(b) < 0.01:
				continue
			var d := (b - a).normalized() * half
			var s := d.orthogonal()
			if edge <= 0.0:
				_add_shape(key, PackedVector2Array([a - d - s, b + d - s, b + d + s, a - d + s]))
				continue
			# soft path (D-129): two halves split at the centre line, so there are vertices where the fade peaks; the
			# fade follows the distance to the centre line (rounded ends and bends)
			_add_shape(key, PackedVector2Array([a - d - s, b + d - s, b + d, a - d]), [a, b, half])
			_add_shape(key, PackedVector2Array([a - d, b + d, b + d + s, a - d + s]), [a, b, half])


# Paint meshes for one cell under `root`. ground(x, z) gives the terrain vertex heights on the `step` grid.
func add_cell(rect: Rect2, root: Node3D, ground: Callable, step: float) -> int:
	var tris := 0
	for key: String in _order:
		var st: SurfaceTool = null
		for sh: Array in _shapes:
			if sh[0] != key or not (sh[2] as Rect2).intersects(rect):
				continue
			if st == null:
				st = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tris += _paint_shape(st, sh[1], (sh[2] as Rect2).intersection(rect), rect.position, ground, step, float(_lift[key]),
				float(_edge.get(key, 0.0)), sh[3])
		if st == null:
			continue
		var mesh := st.commit()
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Paint_" + key
		mi.mesh = mesh
		mi.material_override = _mats[key]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return tris


# line = [a, b, half width] for a soft path band (its fade follows the centre line, not the band's own edges).
func _add_shape(key: String, poly: PackedVector2Array, line := []) -> void:
	if not _mats.has(key) or poly.size() < 3:
		return
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	_shapes.append([key, poly, r, line])


# Clip `poly` (a simple polygon, so no clipped piece has holes) to each terrain triangle of the quads covering
# `area` (grid anchored at `origin`) and lay the pieces on the triangles' planes. Terrain quads are
# a(x0,z0) b(x1,z0) c(x1,z1) d(x0,z1), split a-b-c / a-c-d (build_cells).
func _paint_shape(st: SurfaceTool, poly: PackedVector2Array, area: Rect2, origin: Vector2, ground: Callable, step: float,
		lift: float, edge := 0.0, line := []) -> int:
	var count := 0
	var i0 := floori((area.position.x - origin.x) / step)
	var i1 := ceili((area.end.x - origin.x) / step)
	var j0 := floori((area.position.y - origin.y) / step)
	var j1 := ceili((area.end.y - origin.y) / step)
	for j in range(j0, j1):
		for i in range(i0, i1):
			var x0 := origin.x + i * step
			var z0 := origin.y + j * step
			var a := Vector3(x0, ground.call(x0, z0), z0)
			var b := Vector3(x0 + step, ground.call(x0 + step, z0), z0)
			var c := Vector3(x0 + step, ground.call(x0 + step, z0 + step), z0 + step)
			var d := Vector3(x0, ground.call(x0, z0 + step), z0 + step)
			count += _clip_tri(st, poly, a, b, c, lift, edge, line)
			count += _clip_tri(st, poly, a, c, d, lift, edge, line)
	return count


func _clip_tri(st: SurfaceTool, poly: PackedVector2Array, a: Vector3, b: Vector3, c: Vector3, lift: float, edge := 0.0,
		line := []) -> int:
	var tri := PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)])
	var n := (b - a).cross(c - a)
	if absf(n.y) < 0.000001:
		return 0
	var up := n.normalized() * signf(n.y)
	var count := 0
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(poly, tri):
		var idx := Geometry2D.triangulate_polygon(piece)
		for k in range(0, idx.size(), 3):
			var p0 := piece[idx[k]]
			var p1 := piece[idx[k + 1]]
			var p2 := piece[idx[k + 2]]
			if (p1 - p0).cross(p2 - p0) < 0.0:  # same winding as the terrain triangles
				var t := p1
				p1 = p2
				p2 = t
			for p: Vector2 in [p0, p1, p2]:
				if edge > 0.0:  # metres inside the shape, NOT clamped: it interpolates exactly along straight edges,
					# the shader turns it into the fade per pixel (clamping here made the fade follow the triangles)
					var inside := _edge_dist(poly, p) if line.is_empty() \
						else float(line[2]) - p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[0], line[1]))
					st.set_uv2(Vector2(inside, 0.0))
				st.set_normal(up)
				st.set_uv(p)
				st.add_vertex(Vector3(p.x, a.y - (n.x * (p.x - a.x) + n.z * (p.y - a.z)) / n.y + lift, p.y))
			count += 1
	return count


# A fading paint layer (edge_m > 0): shaders/ground_paint.gdshader, alpha-blended, noise-broken edge, layers drawn
# bottom to top by render_priority.
func _soft_material(key: String, spec: Dictionary, layer: int) -> Material:
	var m := ShaderMaterial.new()
	m.shader = SOFT_SHADER
	m.render_priority = layer
	var col: Array = spec.get("color", [1, 1, 1])
	m.set_shader_parameter("tint", Color(col[0], col[1], col[2]))
	m.set_shader_parameter("tile_m", float(spec.get("tile_m", 2.0)))
	m.set_shader_parameter("edge_m", float(spec.get("edge_m", 1.0)))
	m.set_shader_parameter("noise_m", float(spec.get("noise_m", 7.0)))
	m.set_shader_parameter("breakup", float(spec.get("breakup", 0.9)))
	if spec.has("vary"):  # D-227
		m.set_shader_parameter("vary", float(spec.vary))
	for k: String in TURF:  # D-227 mown grass
		if spec.has(k):
			var v: Variant = spec[k]
			m.set_shader_parameter(k, v if v is float else (Vector2(v[0], v[1]) if v.size() == 2 else Color(v[0], v[1], v[2])))
	if spec.has("texture"):
		m.set_shader_parameter("albedo_tex", load("%s/%s/albedo.jpg" % [TEXTURES_DIR, spec.texture]))
		var nrm := "%s/%s/normal.jpg" % [TEXTURES_DIR, spec.texture]
		if ResourceLoader.exists(nrm):
			m.set_shader_parameter("normal_tex", load(nrm))
			m.set_shader_parameter("has_normal", true)
	m.set_shader_parameter("noise_tex", _noise())
	var path := "%s/paint_%s.tres" % [_mat_dir, key]
	ResourceSaver.save(m, path, ResourceSaver.FLAG_CHANGE_PATH)
	return m


# Shared seamless soft noise for the fading edges (saved next to the paint materials).
func _noise() -> Texture2D:
	var path := "%s/paint_edge_noise.tres" % _mat_dir
	if ResourceLoader.exists(path):
		return load(path)
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 3
	fn.seed = 129
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = fn
	await_noise(tex)
	ResourceSaver.save(tex, path, ResourceSaver.FLAG_CHANGE_PATH)
	return tex


# NoiseTexture2D builds its image on a thread; wait for it so the saved resource has the pixels.
static func await_noise(tex: NoiseTexture2D) -> void:
	var t0 := Time.get_ticks_msec()
	while tex.get_image() == null and Time.get_ticks_msec() - t0 < 5000:
		OS.delay_msec(10)


# Distance from p to the nearest edge of poly.
static func _edge_dist(poly: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best


func _material(key: String, spec: Dictionary, layer := 0) -> Material:
	if float(spec.get("edge_m", 0.0)) > 0.0:
		return _soft_material(key, spec, layer)
	var m := StandardMaterial3D.new()
	var col: Array = spec.get("color", [1, 1, 1])
	m.albedo_color = Color(col[0], col[1], col[2])
	m.roughness = float(spec.get("roughness", 1.0))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if spec.has("texture"):
		m.albedo_texture = load("%s/%s/albedo.jpg" % [TEXTURES_DIR, spec.texture])
		m.uv1_scale = Vector3.ONE / float(spec.get("tile_m", 2.0))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var nrm := "%s/%s/normal.jpg" % [TEXTURES_DIR, spec.texture]
		if ResourceLoader.exists(nrm):
			m.normal_enabled = true
			m.normal_texture = load(nrm)
	var path := "%s/paint_%s.tres" % [_mat_dir, key]
	ResourceSaver.save(m, path, ResourceSaver.FLAG_CHANGE_PATH)
	return m
