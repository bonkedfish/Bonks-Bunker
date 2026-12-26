# WeaponWear — D-146 the wear overlay material for a held weapon, by weapon id from data/art/weapon_wear.json
# (scratches, grime, tape bands, a mismatched part; shaders/weapon_wear.gdshader). One shared material per id,
# built on first use. Presentation only. Depends on: DataLoader.
class_name WeaponWear
extends RefCounted

const DATA_PATH := "res://data/art/weapon_wear.json"

static var _data: Dictionary = {}
static var _mats: Dictionary = {}  # weapon id -> ShaderMaterial


static func material(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	var w: Dictionary = _data.get("weapons", {}).get(id, _data.get("default", {}))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/weapon_wear.gdshader")
	m.set_shader_parameter("scratches", float(w.get("scratches", 0.45)))
	m.set_shader_parameter("grime", float(w.get("grime", 0.4)))
	var tape: Array = w.get("tape", [])
	for i in mini(tape.size(), 2):
		m.set_shader_parameter("tape_a" if i == 0 else "tape_b", Vector2(float(tape[i][0]), float(tape[i][1])))
	if w.has("tape_color"):
		m.set_shader_parameter("tape_color", _c(w.tape_color))
	if w.has("part"):
		m.set_shader_parameter("part", Vector2(float(w.part[0]), float(w.part[1])))
		m.set_shader_parameter("part_color", _c(w.part_color))
	_mats[id] = m
	return m


static func _c(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))
