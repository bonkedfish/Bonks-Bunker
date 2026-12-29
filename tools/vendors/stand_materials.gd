# StandMaterials - D-222 one set of materials for all vendors' stands, from data/vendors/stand_looks.json. Tool time only; the materials are
# saved inside the stand scenes. Depends on: WornMaterials, shaders/worn_tint.gdshader and worn_tint_cloth.gdshader.
extends RefCounted

const PATH := "res://data/vendors/stand_looks.json"


static func make() -> Dictionary:
	var out := {}
	var defs: Dictionary = DataLoader.load_json(PATH).materials
	for id: String in defs:
		var d: Dictionary = defs[id]
		if d.has("worn"):
			var m := WornMaterials.make(str(d.worn), d, [0.0], 1.0)
			m.shader = load("res://shaders/worn_tint_cloth.gdshader" if bool(d.get("both", false)) else "res://shaders/worn_tint.gdshader")
			out[id] = m
		elif d.has("clear"):
			var g := StandardMaterial3D.new()
			g.albedo_color = Color(0.8, 0.86, 0.84, float(d.clear))
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.roughness = float(d.get("rough", 0.1))
			out[id] = g
		else:
			var s := StandardMaterial3D.new()
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = true
			s.roughness = float(d.get("rough", 0.8))
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			if d.has("lamp"):
				s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				s.albedo_color = Color.WHITE * float(d.lamp)
				s.albedo_color.a = 1.0
			out[id] = s
	return out
