# ScreenRain — D-162 drops running down the screen while the camera is outside in rain (child of WeatherDirector,
# every peer, local only). A CanvasLayer with one full-screen ColorRect (shaders/screen_rain.gdshader); amount =
# rain x (0.35 + 0.65 x how far the camera looks up), bursts with a lightning flash, 0 indoors. Hidden when 0, and
# off unless the graphics tier's screen_rain is on (low tier: never). Depends on: WeatherDirector (parent),
# FlashSetting, Graphics, data/tuning/weather.json "screen_rain".
# D-224: green drops in acid rain, and noise over the whole picture in a radiation storm (a little; much with radiation in you, less under a roof; no slipping lines with "reduce flashing").
class_name ScreenRain
extends CanvasLayer

var _rect: ColorRect
var _mat: ShaderMaterial
var _on := false
var _max := 0.9
var _amount := 0.0
var _grain := 0.0
var _me: Node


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
	var noisy := float(w.air[1]) * (0.3 if w.indoors else 1.0) * (0.35 + 0.65 * _dose()) if _on else 0.0  # D-224 radiation: the picture breaks up
	_grain = move_toward(_grain, noisy, delta * 0.5)
	_rect.visible = _amount > 0.01 or _grain > 0.01
	if _rect.visible:
		_mat.set_shader_parameter("amount", _amount)
		_mat.set_shader_parameter("grain", _grain)
		_mat.set_shader_parameter("jump", 0.0 if FlashSetting.reduced() else 1.0)
		_mat.set_shader_parameter("drop_tint", Vector3.ONE.lerp(Vector3(0.75, 1.0, 0.15) * 1.6, w.air[0]))


# D-224 how much radiation is in the local player, 0..1 (three doses = 1): his eyes suffer with him.
func _dose() -> float:
	if not is_instance_valid(_me):
		_me = get_tree().get_first_node_in_group("local_player")
		if _me == null:
			return 0.0
	var left := float((_me.effects.net_effects as Dictionary).get("radiation", 0.0))
	return clampf(left / (float(EffectRules.defs().radiation.seconds) * 3.0), 0.0, 1.0)
