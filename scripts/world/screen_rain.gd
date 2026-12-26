# ScreenRain — D-162 drops running down the screen while the camera is outside in rain (child of WeatherDirector,
# every peer, local only). A CanvasLayer with one full-screen ColorRect (shaders/screen_rain.gdshader); amount =
# rain x (0.35 + 0.65 x how far the camera looks up), bursts with a lightning flash, 0 indoors. Hidden when 0, and
# off unless the graphics tier's screen_rain is on (low tier: never). Depends on: WeatherDirector (parent),
# Graphics, data/tuning/weather.json "screen_rain".
class_name ScreenRain
extends CanvasLayer

var _rect: ColorRect
var _mat: ShaderMaterial
var _on := false
var _max := 0.9
var _amount := 0.0


func _ready() -> void:
	layer = 1
	_max = float(WeatherRules.tuning().get("screen_rain", {}).get("max", 0.9))
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/screen_rain.gdshader")
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	add_child(_rect)
	var g := get_node_or_null("/root/Graphics")
	if g:
		g.tier_changed.connect(func(_t: String) -> void: _on = bool(g.setting("screen_rain", false)))
		_on = bool(g.setting("screen_rain", false))


func _process(delta: float) -> void:
	var w := get_parent()
	var cam := get_viewport().get_camera_3d()
	var want := 0.0
	if _on and cam and not w.indoors and float(w.levels.x) > 0.01:
		var up := clampf(-cam.global_transform.basis.z.y, 0.0, 1.0)
		want = clampf(float(w.levels.x) * (0.35 + up * 0.65) + float(w.flash_level()) * 0.3, 0.0, _max)
	_amount = move_toward(_amount, want, delta * (0.6 if want > _amount else 0.25))
	_rect.visible = _amount > 0.01
	if _rect.visible:
		_mat.set_shader_parameter("amount", _amount)
