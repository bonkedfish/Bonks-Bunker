# BarMaterials - D-218 the bars' materials from data/landmarks/bar_materials.json, made once per zone ("_out", "_g", "_s") because wear counts from
# that storey's own floor. kind "worn" = shaders/bar_worn.gdshader; kind "kit" = a look of the shared worn-material library
# (WornMaterials) for big walls and ceilings; the other kinds are the casino's (casino_materials.gd). Depends on: all three.
extends RefCounted

const PATH := "res://data/landmarks/bar_materials.json"
const B := preload("res://tools/landmarks/bar_building.gd")
const Casino := preload("res://tools/landmarks/casino/casino_materials.gd")


static func defs() -> Dictionary:
	return DataLoader.load_json(PATH).materials


# floors: zone -> [floor y, ceiling y]
static func make(floors: Dictionary) -> Dictionary:
	var out := {}
	var all := defs()
	var other := {}
	for id: String in all:
		if not str(all[id].kind) in ["worn", "kit"]:
			other[id] = all[id]
	var plain: Dictionary = Casino.make(other, 0.0, 0.0)
	var storeys := [B.BASE, B.GROUND, B.UP]
	for id: String in all:
		if str(all[id].kind) == "kit":  # a look of the shared library (data/art/worn_materials.json)
			plain[id] = WornMaterials.make(str(all[id].worn), all[id], storeys)
		for z: String in floors:
			out[id + "_" + z] = _worn(all[id], floors[z]) if str(all[id].kind) == "worn" else plain[id]
	return out


static func _tex(p: String) -> Texture2D:
	return load("res://assets/" + p)


static func _worn(d: Dictionary, lv: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bar_worn.gdshader")
	var c: Array = d.get("color", [1, 1, 1])
	m.set_shader_parameter("base", Color(c[0], c[1], c[2]))
	m.set_shader_parameter("mask", _tex("casino/wear_mask.png"))
	if d.has("photo"):  # a folder of assets/textures
		for t: Array in [["albedo_tex", "albedo"], ["normal_tex", "normal"], ["orm_tex", "arm"]]:
			m.set_shader_parameter(t[0], _tex("textures/%s/%s.jpg" % [d.photo, t[1]]))
		m.set_shader_parameter("use_orm", true)
		m.set_shader_parameter("use_normal", true)
	for t: String in ["albedo", "normal", "orm"]:
		if d.has(t):
			m.set_shader_parameter(t + "_tex", _tex(d[t]))
			if t != "albedo":
				m.set_shader_parameter("use_" + t, true)
	m.set_shader_parameter("tex_scale", 1.0 / float(d.get("tile_m", 1.0)))
	m.set_shader_parameter("floor_y", float(lv[0]))
	m.set_shader_parameter("ceil_y", float(lv[1]))
	for key: String in d.get("set", {}):
		var v: Variant = d["set"][key]
		m.set_shader_parameter(key, Color(v[0], v[1], v[2]) if v is Array else v)
	return m
