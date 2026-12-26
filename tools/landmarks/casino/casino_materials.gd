# CasinoMaterials - D-216 the casino's materials from data/landmarks/casino.json "materials" (kinds explained there). An id ending in "_out"
# is the same material on a mesh seen from far away (outside pieces). D-217: with wear > 0 a material that has a
# "worn" block is drawn by shaders/casino_worn.gdshader instead (wear 0 = the plain material, exactly as before). Depends on: shaders/casino_*.gdshader, assets/casino, assets/textures.
extends RefCounted


static func make(defs: Dictionary, wear: float, floor_y: float) -> Dictionary:
	var out := {}
	var fn := FastNoiseLite.new()
	fn.frequency = 0.018
	fn.fractal_octaves = 4
	var noise := NoiseTexture2D.new()
	noise.noise = fn
	noise.seamless = true
	noise.width = 256
	noise.height = 256
	noise.generate_mipmaps = true
	for id: String in defs:
		if id != "_":
			out[id] = _worn(defs[id], wear, floor_y) if wear > 0.0 and defs[id].has("worn") else _one(defs[id], noise)
			if str(defs[id].get("shader", "")) in ["casino_carpet", "casino_path"]:
				(out[id] as ShaderMaterial).set_shader_parameter("wear", wear)
			out[id + "_out"] = out[id]
	return out


static func _tex(p: String) -> Texture2D:
	return load("res://assets/" + p)


static func _worn(d: Dictionary, wear: float, floor_y: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/casino_worn.gdshader")
	var c: Array = d.get("color", [1, 1, 1])
	m.set_shader_parameter("base", Color(c[0], c[1], c[2]))
	m.set_shader_parameter("mask", _tex("casino/wear_mask.png"))
	for k: String in ["albedo", "orm", "normal"]:
		if d.has(k):
			m.set_shader_parameter(k + "_tex", _tex(d[k]))
	m.set_shader_parameter("use_orm", d.has("orm"))
	m.set_shader_parameter("use_normal", d.has("normal"))
	m.set_shader_parameter("tex_scale", float(d.get("scale", 1.0)))
	m.set_shader_parameter("rough", float(d.get("rough", 0.8)))
	m.set_shader_parameter("metal", float(d.get("metal", 0.0)))
	m.set_shader_parameter("wear", wear)
	m.set_shader_parameter("floor_y", floor_y)
	for k: String in d.worn:
		var v: Variant = d.worn[k]
		m.set_shader_parameter(k, Color(v[0], v[1], v[2]) if v is Array else v)
	return m


static func _one(d: Dictionary, noise: Texture2D) -> Material:
	if d.kind == "shader":
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/%s.gdshader" % d.shader)
		for k: String in d.get("tex", {}):
			sm.set_shader_parameter(k, _tex(d.tex[k]))
		if d.has("noise"):
			sm.set_shader_parameter(str(d.noise), noise)
		for k: String in d.get("set", {}):
			sm.set_shader_parameter(k, d["set"][k])
		return sm
	var m: BaseMaterial3D = ORMMaterial3D.new() if d.has("orm") else StandardMaterial3D.new()
	var c: Array = d.get("color", [1, 1, 1])
	m.albedo_color = Color(c[0], c[1], c[2], float(d.get("alpha", 1.0)))
	if d.has("alpha"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = bool(d.get("vc", false))
	m.vertex_color_is_srgb = true
	if d.has("albedo"):
		m.albedo_texture = _tex(d.albedo)
	if d.has("normal"):
		m.normal_enabled = true
		m.normal_texture = _tex(d.normal)
	if d.has("orm"):
		m.orm_texture = _tex(d.orm)
	else:
		m.roughness = float(d.get("rough", 0.8))
		m.metallic = float(d.get("metal", 0.0))
	m.uv1_scale = Vector3.ONE * float(d.get("scale", 1.0))
	if bool(d.get("triplanar", false)):
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if d.has("emission"):
		var e: Array = d.emission
		m.emission_enabled = true
		m.emission = Color(e[0], e[1], e[2])
		m.emission_energy_multiplier = float(e[3])
	m.render_priority = int(d.get("priority", 0))
	if bool(d.get("two_sided", false)):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if d.has("unshaded"):  # a lit-from-behind picture: brightness = the number
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1, 1, 1) * float(d.unshaded)
		m.albedo_color.a = 1.0
		m.disable_fog = true
	if d.has("glow"):
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.BLACK
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		m.emission_energy_multiplier = float(d.glow)
	if d.has("vc_glow"):  # bottles: lit from behind, in their own colour
		m.rim_enabled = true
		m.rim = 0.6
		m.emission_enabled = true
		m.emission = Color(1.0, 0.55, 0.2) * 0.35
		m.emission_energy_multiplier = float(d.vc_glow)
	return m
