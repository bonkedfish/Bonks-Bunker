# GymLook - materials and small mesh tools for the things in the gym that can change during Hunter's fight (D-218): photo textures by
# world or object position, boxes and tubes into one mesh per material. Depends on: assets/textures.
class_name GymLook
extends RefCounted

static var _mats := {}


# texture: a folder of assets/textures, or "" for plain colour. moves: the object moves, so the picture sticks to it.
static func mat(texture: String, color: Color, tile_m := 1.0, rough := 1.0, metal := 0.0, moves := false) -> StandardMaterial3D:
	var key := [texture, color, tile_m, rough, metal, moves]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = not moves
	m.uv1_scale = Vector3.ONE / tile_m
	var dir := "res://assets/textures/" + texture
	if texture != "" and ResourceLoader.exists(dir + "/albedo.jpg"):
		m.albedo_texture = load(dir + "/albedo.jpg")
		m.normal_enabled = true
		m.normal_texture = load(dir + "/normal.jpg")
		m.roughness_texture = load(dir + "/arm.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	_mats[key] = m
	return m


static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color * 0.4
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


# Parts of one object: add shapes per material, then mesh().
class Parts:
	var _st := {}

	func add(shape: PrimitiveMesh, xf: Transform3D, material: Material) -> void:
		if not _st.has(material):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st[material] = st
		(_st[material] as SurfaceTool).append_from(shape, 0, xf)

	# yaw etc. in degrees
	func box(at: Vector3, size: Vector3, material: Material, turn := Vector3.ZERO) -> void:
		var b := BoxMesh.new()
		b.size = size
		add(b, Transform3D(Basis.from_euler(turn * PI / 180.0), at), material)

	func tube(a: Vector3, b: Vector3, r: float, material: Material, sides := 8) -> void:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = a.distance_to(b)
		c.radial_segments = sides
		c.rings = 0
		var up := (b - a).normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
		add(c, Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5), material)

	func ball(at: Vector3, r: float, material: Material, squash := 1.0) -> void:
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = 14
		s.rings = 7
		add(s, Transform3D(Basis.from_scale(Vector3(1, squash, 1)), at), material)

	func mesh() -> ArrayMesh:
		var out := ArrayMesh.new()
		for m: Material in _st:
			(_st[m] as SurfaceTool).commit(out)
			out.surface_set_material(out.get_surface_count() - 1, m)
		return out
