# KhsMaterials - D-218 the school's materials from data/landmarks/kearney_high_looks.json: worn looks of WornMaterials with the tinting shader, glass, atlases of
# pictures and glowing lamps, one shared set for the whole building. Depends on: WornMaterials, shaders/worn_tint.gdshader, assets/khs.
extends RefCounted


static func make(defs: Dictionary) -> Dictionary:
	var out := {}
	for id: String in defs:
		var d: Dictionary = defs[id]
		if d.has("worn"):
			var m := WornMaterials.make(str(d.worn), d, [0.12, 4.32], 1.0)
			m.shader = load("res://shaders/worn_tint.gdshader")
			out[id] = m
		elif d.has("glass"):
			out[id] = WornMaterials.make("glass", d, [0.12, 4.32], 1.0)
		else:
			var s := StandardMaterial3D.new()
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = true
			s.roughness = float(d.get("rough", 0.85))
			s.metallic = float(d.get("metal", 0.0))
			if d.has("flat"):
				s.albedo_color = Color(d.flat[0], d.flat[1], d.flat[2])
			if d.has("atlas"):
				s.albedo_texture = load("res://assets/" + str(d.atlas))
				s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
			if d.has("blend"):
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				s.cull_mode = BaseMaterial3D.CULL_BACK
			if d.has("lamp"):
				s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				s.albedo_color = Color.WHITE * float(d.lamp)
				s.albedo_color.a = 1.0
			out[id] = s
	return out
