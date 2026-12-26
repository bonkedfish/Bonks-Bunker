# SurfaceTextures — D-205 photo textures for surfaces that were flat colours (interiors were "just 1 color"): looks up a
# material id in data/art/surface_textures.json and returns a world-triplanar textured material (no UVs needed)
# tinted by the old colour x the texture's gain. Used at load by StaticMeshMerger (hand-built landmark scenes, by the
# material's sub-resource id without "Mat_", per scene) and at tool time by LandmarkKit (kit landmarks, by material
# id). Pure data lookups + material building; one material per (scope, id, colour) is shared.
# D-218: an entry with "worn" is a look of WornMaterials instead.
# Depends on: DataLoader, WornMaterials, assets/textures/<texture>/albedo.jpg, normal.jpg, arm.jpg.
class_name SurfaceTextures
extends RefCounted

const DATA_PATH := "res://data/art/surface_textures.json"
const TEXTURES_DIR := "res://assets/textures"

static var _data: Dictionary = {}
static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	return _data


# The texture entry {texture, tile_m, gain} for material `id` in `scope` (a scene file name, or "kit"), or {}.
static func entry(id: String, scope: String) -> Dictionary:
	var d := data()
	var per: Dictionary = (d.get("scenes", {}) as Dictionary).get(scope, {})
	if per.has(id):
		return per[id]
	if scope == "kit":
		return (d.get("kit", {}) as Dictionary).get(id, {})
	return (d.get("houses", {}) as Dictionary).get(id, {})


# A textured stand-in for `base` (a flat-colour material), or `base` itself when it has no entry or isn't flat.
static func textured(base: Material, id: String, scope: String) -> Material:
	var sm := base as StandardMaterial3D
	if sm == null or sm.albedo_texture != null or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return base
	var e := entry(id, scope)
	if e.is_empty():
		return base
	var key := "%s|%s|%s" % [scope, id, sm.albedo_color.to_html()]
	if _cache.has(key):
		return _cache[key]
	if e.has("worn"):  # D-218 a look of the worn-material library in the scene's own colour (or the entry's)
		var def := e.duplicate()
		if not def.has("color"):
			def["color"] = [sm.albedo_color.r, sm.albedo_color.g, sm.albedo_color.b]
		if not def.has("roughness"):
			def["roughness"] = sm.roughness
		if not def.has("metallic"):
			def["metallic"] = sm.metallic
		_cache[key] = WornMaterials.make(str(e.worn), def, e.get("floors", [0.0]))
		return _cache[key]
	var m := make(e, sm.albedo_color)
	if m == null:
		return base
	m.cull_mode = sm.cull_mode
	_cache[key] = m
	return m


# The textured material for entry `e` tinted by `tint` (also LandmarkKit's path), null if the files are missing.
static func make(e: Dictionary, tint: Color) -> ORMMaterial3D:
	var dir := "%s/%s" % [TEXTURES_DIR, str(e.get("texture", ""))]
	if not ResourceLoader.exists(dir + "/albedo.jpg"):
		return null
	var m := ORMMaterial3D.new()
	var g := float(e.get("gain", 1.0))
	m.albedo_color = Color(tint.r * g, tint.g * g, tint.b * g, 1.0)
	m.albedo_texture = load(dir + "/albedo.jpg")
	if ResourceLoader.exists(dir + "/normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(dir + "/normal.jpg")
	if ResourceLoader.exists(dir + "/arm.jpg"):
		m.orm_texture = load(dir + "/arm.jpg")
	else:
		m.roughness = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / float(e.get("tile_m", 2.0))
	return m
