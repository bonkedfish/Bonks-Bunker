# Purpose (D-170): builds the skin and cloth ShaderMaterials (pores + subsurface; woven fabric detail) from a
# character's own material and a data rule, and shares them, so every player in the same outfit / skin draws with
# one material. Gameplay-free; looks only.
# Depends on: shaders/cloth_detail.gdshader, shaders/skin_detail.gdshader, assets/characters/cloth/<fabric>/ (Poly
# Haven CC0), assets/characters/skin/skin_pores_nrm.png; rules: character_models.json "cloth_detail",
# appearance.json "skin_look"; CharacterShading (normal maps; it also sets the final numbers per surface kind).
class_name SurfaceDetail
extends RefCounted

const FABRIC := "res://assets/characters/cloth/%s/%s_%s_1k.jpg"
const PORES := "res://assets/characters/skin/skin_pores_nrm.png"
static var _mats := {}


# The fabrics of these "cloth_detail" rules (LookFiles).
static func files(rules: Array) -> Array:
	var out := []
	for r: Dictionary in rules:
		for layer: String in ["a", "b"]:
			var fab := str(r.get(layer, r.a))
			for kind: String in ["nor_gl", "rough", "diff"]:
				out.append(FABRIC % [fab, fab, kind])
	return out


# The first rule whose "tex_re" matches the material's colour texture path, or {}.
static func rule_for(src: BaseMaterial3D, rules: Array) -> Dictionary:
	if src == null or src.albedo_texture == null:
		return {}
	var path := src.albedo_texture.resource_path
	for r: Dictionary in rules:
		if RegEx.create_from_string(str(r.tex_re)).search(path):
			return r
	return {}


static func cloth(src: BaseMaterial3D, rule: Dictionary, look: Dictionary) -> ShaderMaterial:
	var key := "cloth|%d|%s|%s" % [src.get_instance_id(), str(rule), str(look)]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cloth_detail.gdshader")
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("albedo_tint", src.albedo_color)
	# D-212: the MakeHuman FBX lost its normal maps (folds, seams, pockets): taken from the file beside the colour
	var nrm := src.normal_texture if src.normal_texture else CharacterShading.normal_beside(src.albedo_texture)
	m.set_shader_parameter("has_normal", nrm != null)
	m.set_shader_parameter("normal_tex", nrm)
	for layer: String in ["a", "b"]:
		var fab := str(rule.get(layer, rule.a))
		m.set_shader_parameter(layer + "_normal", LookFiles.fetch(FABRIC % [fab, fab, "nor_gl"]))
		m.set_shader_parameter(layer + "_rough", LookFiles.fetch(FABRIC % [fab, fab, "rough"]))
		m.set_shader_parameter(layer + "_diff", LookFiles.fetch(FABRIC % [fab, fab, "diff"]))
		m.set_shader_parameter(layer + "_tile", float(rule.get(layer + "_tile", rule.get("tile", 6.0))))
	if rule.has("b_rect"):
		var r: Array = rule.b_rect
		m.set_shader_parameter("b_rect", Vector4(r[0], r[1], r[2], r[3]))
	for k: String in ["detail_strength", "albedo_detail", "rough_detail"]:
		if rule.has(k):
			m.set_shader_parameter(k, float(rule[k]))
	m.set_shader_parameter("roughness", float(look.get("roughness", 0.95)))
	m.set_shader_parameter("specular", float(look.get("specular", 0.2)))
	_mats[key] = m
	return m


static func skin(tex: Texture2D, tint: Color, look: Dictionary) -> ShaderMaterial:
	var key := "skin|%d|%s|%s" % [tex.get_instance_id(), tint, str(look)]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/skin_detail.gdshader")
	m.set_shader_parameter("albedo_tex", tex)
	m.set_shader_parameter("albedo_tint", tint)
	m.set_shader_parameter("pores", LookFiles.fetch(str(look.get("pores", PORES))))
	for k: String in ["pore_tile", "pore_strength", "pore_rough", "roughness", "specular", "sss"]:
		if look.has(k):
			m.set_shader_parameter(k, float(look[k]))
	_mats[key] = m
	return m
