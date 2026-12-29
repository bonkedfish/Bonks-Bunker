# Purpose (D-212): makes the materials a person is drawn with sit in the game's light: turns the bare materials that
# come with an FBX into shaders/character_plain.gdshader (normal map on, roughness from the atlas' gloss map), sets
# the numbers of each surface kind (cloth / skin / hair / eye / mixed) from data, and hands every surface its baked
# occlusion table (assets/characters/ao, made by tests/bake_char_ao). Materials are shared: one per source material,
# mesh and kind. Zombies are skipped (ZombieLook dresses them; it can use set_table). Looks only.
# Depends on: DataLoader, SurfaceDetail, AppearanceRules (skin_look), data/art/character_shading.json, shaders/character_shading.gdshaderinc and its users.
class_name CharacterShading
extends RefCounted

const DATA_PATH := "res://data/art/character_shading.json"
const TABLE_DIR := "res://assets/characters/ao/"
const PLAIN := preload("res://shaders/character_plain.gdshader")
const HAIR := preload("res://shaders/hair_recolor.gdshader")
const KIND_KEYS := ["cloth", "skin", "hair", "eye", "lash", "mixed", "body"]
const SHADER_KIND := {"cloth_detail.gdshader": "cloth", "skin_detail.gdshader": "skin", "hair_recolor.gdshader": "hair",
	"outfit.gdshader": "body"}

static var _data: Dictionary = {}
static var _mats: Dictionary = {}
static var _kept: Array = []  # replaced materials: freeing one while its pipelines still compile locks Godot up
static var _tables: Dictionary = {}  # table key -> Texture2D or null


# The numbers, checked once: every kind there and numeric, every surface rule with a known kind.
static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
		var bad := problems(_data)
		if not bad.is_empty():
			push_error("character_shading.json: " + ", ".join(bad))
	return _data


static func problems(d: Dictionary) -> PackedStringArray:
	var bad := PackedStringArray()
	for k: String in KIND_KEYS:
		if not d.get("kinds", {}).has(k):
			bad.append("kinds.%s missing" % k)
	for k: String in d.get("kinds", {}):
		for p: String in d.kinds[k]:
			if not typeof(d.kinds[k][p]) in [TYPE_FLOAT, TYPE_INT, TYPE_ARRAY]:
				bad.append("kinds.%s.%s is not a number" % [k, p])
	for r: Dictionary in d.get("surfaces", []):
		if not d.get("kinds", {}).has(str(r.get("kind", ""))):
			bad.append("surface rule with unknown kind: %s" % r)
	return bad


# Every body surface and all hair under `model`. Runs again after a restyle: finished materials are left alone.
static func apply(model: Node3D, def: Dictionary) -> void:
	if str(def.get("anim_set", "")) == "mixamo_zombie" or not (def.has("path")):
		return  # ZombieLook's, or the cartoon stand-in kit
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.is_queued_for_deletion():
			continue
		if mi.material_override:
			var o := _finish(mi.material_override, mi, 0, def)
			if o:
				mi.material_override = o
			continue
		for s in mi.mesh.get_surface_count():
			var m := _finish(mi.get_active_material(s), mi, s, def)
			if m:
				mi.set_surface_override_material(s, m)


# The finished material for one surface, or null to leave it (hats, weapons, gear, already done).
static func _finish(src: Material, mi: MeshInstance3D, s: int, def: Dictionary) -> Material:
	if src == null or src.has_meta("cs"):
		return null
	var rule := {}
	var tint: Array = def.get("recolor", {}).get(str(mi.name), [])
	if src is ShaderMaterial:
		var f := (src as ShaderMaterial).shader.resource_path.get_file()
		if not SHADER_KIND.has(f):
			return null
		rule = {"kind": SHADER_KIND[f]}
	elif mi.skin != null and src is BaseMaterial3D:
		rule = _rule(str(mi.name), _tex_file((src as BaseMaterial3D).albedo_texture))
	else:
		return null
	var tk := table_key(def, mi, s) if mi.skin != null else ""
	var key := "%d|%s|%s" % [src.get_instance_id(), tk, tint]
	if _mats.has(key):
		return _mats[key]
	var m: ShaderMaterial
	if src is ShaderMaterial:
		m = src.duplicate() as ShaderMaterial
	else:
		m = _from_plain(src as BaseMaterial3D, rule, tint)
	_set_numbers(m, data().kinds[rule.kind])
	_set_numbers(m, rule)
	var file := _tex_file(m.get_shader_parameter("albedo_tex"))
	for g: Array in data().get("gains", []):
		if RegEx.create_from_string(str(g[0])).search(file):
			m.set_shader_parameter("gain", float(g[1]))
			break
	for l: Array in data().get("looks", []):  # D-216 P: other numbers for one picture (bright, printed clothes)
		if RegEx.create_from_string(str(l[0])).search(file):
			_set_numbers(m, l[1])
			break
	if tk != "" and set_table(m, tk) and str(rule.kind) == "hair" and RegEx.create_from_string("^(long|ponytail|braid)").search(str(mi.name)):
		m.set_shader_parameter("tip_low", maxf(float((_tables[tk] as Texture2D).get_meta("low", -1.0)), float(data().get("hair_tip_h", 0.0))))
	m.set_meta("cs", true)
	_mats[key] = m
	_kept.append(src)
	return m


# What apply() will read for this model (LookFiles).
static func files(model: Node, def: Dictionary) -> Array:
	var out := []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s) as BaseMaterial3D
			out.append(TABLE_DIR + table_key(def, mi, s) + ".res")
			if src and src.albedo_texture:
				var dir := src.albedo_texture.resource_path.get_base_dir()
				var file := _tex_file(src.albedo_texture)
				out.append(dir.path_join(str((data().get("normals", {}) as Dictionary).get(file, file.replace("_diffuse", "_normal")))))
				var rule := _rule(str(mi.name), file)
				if rule.has("gloss"):
					out.append(dir.path_join(str(rule.gloss)))
	return out


static func _from_plain(src: BaseMaterial3D, rule: Dictionary, tint: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var hair := str(rule.kind) == "hair"
	if str(rule.kind) == "skin" and src.normal_texture == null and src.albedo_texture:  # pores and light through skin
		return SurfaceDetail.skin(src.albedo_texture, Color.WHITE, AppearanceRules.data().get("skin_look", {})).duplicate() as ShaderMaterial
	m.shader = HAIR if hair else PLAIN
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	var nrm := src.normal_texture if src.normal_texture else normal_beside(src.albedo_texture)
	m.set_shader_parameter("normal_tex", nrm)
	if hair:
		m.set_shader_parameter("has_normal", nrm != null)
		if tint.size() < 3 and src.albedo_color != Color.WHITE and src.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			tint = [src.albedo_color.r, src.albedo_color.g, src.albedo_color.b]  # "hair_color" on the Quaternius hair
		m.set_shader_parameter("keep_color", tint.size() < 3)
		m.set_shader_parameter("alpha_cut", 0.0 if src.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED else 0.45)
		if tint.size() >= 3:
			m.set_shader_parameter("tint", Color(tint[0], tint[1], tint[2]))
		m.set_shader_parameter("body_h", 1000.0)  # no sway
		m.set_shader_parameter("hair_from", 0.0)
		m.set_shader_parameter("hair_to", -1.0)
		return m
	var c := src.albedo_color
	m.set_shader_parameter("albedo_tint", Color(tint[0], tint[1], tint[2]) if tint.size() >= 3 else Color(c.r, c.g, c.b))
	m.set_shader_parameter("recolor", tint.size() >= 3)
	m.set_shader_parameter("normal_scale", float(rule.get("normal", 1.0)) if nrm else 0.0)
	if rule.has("gloss") and src.albedo_texture:
		var g := src.albedo_texture.resource_path.get_base_dir().path_join(str(rule.gloss))
		if ResourceLoader.exists(g):
			m.set_shader_parameter("gloss_tex", LookFiles.fetch(g))
	if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		m.set_shader_parameter("alpha_cut", float(rule.get("alpha_cut", 0.4)))
	return m


# The normal map lying next to a colour texture that the FBX forgot to name ("x_diffuse.png" -> "x_normal.png").
static func normal_beside(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var names: Dictionary = data().get("normals", {})
	var file := _tex_file(tex)
	var want := str(names.get(file, file.replace("_diffuse", "_normal")))
	var p := tex.resource_path.get_base_dir().path_join(want)
	return LookFiles.fetch(p) as Texture2D if want != file and ResourceLoader.exists(p) else null


static func _rule(mesh_name: String, file: String) -> Dictionary:
	for r: Dictionary in data().surfaces:
		if r.has("mesh_re") and not RegEx.create_from_string(str(r.mesh_re)).search(mesh_name):
			continue
		if r.has("tex_re") and not RegEx.create_from_string(str(r.tex_re)).search(file):
			continue
		return r
	return {"kind": "cloth"}


static func _set_numbers(m: ShaderMaterial, nums: Dictionary) -> void:
	for k: String in nums:
		var v: Variant = nums[k]
		if v is Array and (v as Array).size() == 3:
			m.set_shader_parameter(k, Color(v[0], v[1], v[2]))
		elif v is Array and (v as Array).size() == 4:
			m.set_shader_parameter(k, Vector4(v[0], v[1], v[2], v[3]))
		elif v is float or v is int:
			m.set_shader_parameter(k, float(v))


static func _tex_file(t: Variant) -> String:
	return (t as Texture2D).resource_path.get_file() if t is Texture2D else ""


# --- baked occlusion tables ---------------------------------------------------------------------------------------

# One table per model file, mesh surface and vertex count (a changed mesh simply has none until it is baked again).
static func table_key(def: Dictionary, mi: MeshInstance3D, s: int) -> String:
	var src := str(def.get("path", def.get("gltf", ""))).get_file().get_basename()
	return ("%s__%s_%d_%d" % [src, mi.name, s, (mi.mesh as ArrayMesh).surface_get_array_len(s)]).validate_filename().replace(" ", "_") \
		if mi.mesh is ArrayMesh else ""


# Gives a material that includes character_shading.gdshaderinc its table. False = not baked (it draws without).
static func set_table(m: ShaderMaterial, key: String) -> bool:
	if not _tables.has(key):
		var p := TABLE_DIR + key + ".res"
		_tables[key] = LookFiles.fetch(p) if ResourceLoader.exists(p) else null
		if _tables[key] == null and OS.is_debug_build():
			print("CharacterShading: no occlusion table %s (run tests/bake_char_ao)" % key)
	m.set_shader_parameter("cs_baked", _tables[key] != null)
	if _tables[key] != null:
		m.set_shader_parameter("cs_table", _tables[key])
	return _tables[key] != null
