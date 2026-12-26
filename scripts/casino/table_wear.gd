# TableWear - D-218 the worn finish of the casino's card and roulette tables: takes a plain CasinoKit material and gives back the same look with
# five years of use on it (shaders/casino_table.gdshader). One shared copy per material; the strength is the casino's own (data/landmarks/casino.json
# "wear".strength: 0 = as new). Depends on: DataLoader, assets/casino/wear_mask.png.
class_name TableWear
extends RefCounted

const SHADER := preload("res://shaders/casino_table.gdshader")
const KIND := {"felt": 0, "print_blackjack": 0, "print_holdem": 0, "print_roulette": 0, "rail": 1, "leather": 1, "wood": 2, "brass": 3}
const FELT_Y := 0.86  # about the height of the tables' cloth: only the rail up there gets tape

static var _strength := -1.0


static func strength() -> float:
	if _strength < 0.0:
		_strength = clampf(float((DataLoader.load_json("res://data/landmarks/casino.json").get("wear", {}) as Dictionary).get("strength", 1.0)), 0.0, 2.0)
	return _strength


static func has(id: String) -> bool:
	return KIND.has(id)


static func worn(id: String, m: StandardMaterial3D) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = SHADER
	s.set_shader_parameter("kind", KIND[id])
	s.set_shader_parameter("base", m.albedo_color)
	if m.albedo_texture:
		s.set_shader_parameter("albedo_tex", m.albedo_texture)
	if m.normal_enabled:
		s.set_shader_parameter("normal_tex", m.normal_texture)
		s.set_shader_parameter("use_normal", true)
	s.set_shader_parameter("tri", m.uv1_triplanar)
	s.set_shader_parameter("uv_scale", Vector2(m.uv1_scale.x, m.uv1_scale.y))
	s.set_shader_parameter("uv_offset", Vector2(m.uv1_offset.x, m.uv1_offset.y))
	s.set_shader_parameter("rough", m.roughness)
	s.set_shader_parameter("metal", m.metallic)
	s.set_shader_parameter("spec", m.metallic_specular)
	s.set_shader_parameter("lift", 1.8 if id in ["print_blackjack", "print_holdem"] else 1.0)
	s.set_shader_parameter("mask", load("res://assets/casino/wear_mask.png"))
	s.set_shader_parameter("wear", strength())
	s.set_shader_parameter("felt_y", FELT_Y if id == "rail" else -1.0)
	return s
