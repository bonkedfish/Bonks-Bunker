# TiredLamp - D-227 a lamp whose ballast is on its way out: steady for seconds, then it dips and stutters. Every PC for itself, nothing is sent. It only works while a
# camera is near and changes its light a few times a second at most. Depends on: nothing.
extends OmniLight3D

const NEAR_M := 90.0

var _full := 0.0
var _left := 0.0
var _stutter := 0


func _ready() -> void:
	_full = light_energy


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > NEAR_M * NEAR_M:
		_left = 1.0
		light_energy = _full
		return
	if _stutter > 0:
		_stutter -= 1
		light_energy = _full * (randf_range(0.45, 0.8) if light_energy > _full * 0.85 else 1.0)
		_left = randf_range(0.05, 0.16)
	else:
		light_energy = _full
		_stutter = randi_range(3, 7)
		_left = randf_range(4.0, 14.0)
