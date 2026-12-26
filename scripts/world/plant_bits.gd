# PlantBits - D-219 small bits that fly off plants: leaves, husks, chaff, seeds, bark. One MultiMesh, a fixed number of
# places reused oldest first. A bit is written once when it is thrown (where, which way, when); shaders/plant_bits.gdshader
# works out its whole flight and fades it away, so nothing runs per frame. Looks only.
# throw(kind, pos, count, push, spread): push = metres a second they start with, spread = metres round pos.
# Depends on: shaders/plant_bits.gdshader.
class_name PlantBits
extends MultiMeshInstance3D

# kind -> [length m, width share, shape (0 leaf, 1 strip, 2 seed, 3 chip), seconds in the air at most, colours]
const KINDS := {
	&"leaf_green": [0.075, 0.55, 0, 5.0, [Color(0.25, 0.33, 0.11), Color(0.36, 0.4, 0.14), Color(0.5, 0.46, 0.17)]],
	&"leaf_dry": [0.07, 0.55, 0, 5.0, [Color(0.5, 0.36, 0.18), Color(0.6, 0.45, 0.22), Color(0.42, 0.28, 0.14)]],
	&"husk": [0.16, 0.22, 1, 4.0, [Color(0.68, 0.58, 0.36), Color(0.58, 0.5, 0.3), Color(0.76, 0.68, 0.46)]],
	&"chaff": [0.055, 0.12, 1, 2.6, [Color(0.6, 0.55, 0.32), Color(0.45, 0.46, 0.22), Color(0.72, 0.64, 0.42)]],
	&"seed": [0.022, 0.6, 2, 6.0, [Color(0.78, 0.7, 0.5), Color(0.66, 0.56, 0.36)]],
	&"bark": [0.05, 0.5, 3, 1.6, [Color(0.3, 0.24, 0.18), Color(0.4, 0.33, 0.26), Color(0.62, 0.5, 0.34)]],
}

var thrown := 0  # so far (tests)

var _cap := 0
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/plant_bits.gdshader")
	quad.material = mat
	multimesh.mesh = quad
	custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 2e4, 2e5))
	visible = false


func set_cap(n: int) -> void:
	_cap = n
	_next = 0
	multimesh.instance_count = n
	for i in n:
		multimesh.set_instance_custom_data(i, Color(-100.0, 0, 0, 0))
	visible = false


# The instance's basis carries numbers, not a turn: x = start speed, y = (length, width share, shape), z = (seconds, floor below, -).
func throw(kind: StringName, pos: Vector3, count: int, push: Vector3, spread: float) -> void:
	if _cap == 0:
		return
	var k: Array = KINDS[kind]
	var cols: Array = k[4]
	visible = true
	var now := Time.get_ticks_msec() / 1000.0
	RenderingServer.global_shader_parameter_set(&"bits_now", now)
	for i in mini(count, 24):
		var off := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 1), _rng.randf_range(-1, 1))
		var speed := push * _rng.randf_range(0.4, 1.3) + off * (0.5 + push.length() * 0.35)
		var size := float(k[0]) * _rng.randf_range(0.6, 1.3)
		multimesh.set_instance_transform(_next, Transform3D(speed, Vector3(size, k[1], k[2]), Vector3(float(k[3]) * _rng.randf_range(0.6, 1.0), 0, 0), pos + off * spread))
		multimesh.set_instance_color(_next, (cols[_rng.randi() % cols.size()] as Color) * _rng.randf_range(0.8, 1.15))
		multimesh.set_instance_custom_data(_next, Color(now, _rng.randf(), _rng.randf(), _rng.randf()))
		_next = (_next + 1) % _cap
	thrown += count
	_until = now + float(k[3])


var _until := 0.0


func _process(_delta: float) -> void:
	if not visible:
		return
	var now := Time.get_ticks_msec() / 1000.0
	RenderingServer.global_shader_parameter_set(&"bits_now", now)
	if now > _until:
		visible = false
