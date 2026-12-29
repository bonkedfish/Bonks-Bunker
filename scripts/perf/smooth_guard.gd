# SmoothGuard - D-221 F: "Keep the game smooth". When the graphics card needs longer than its share of a 60 fps frame for a while, the 3D picture is drawn a
# step smaller (the HUD stays sharp). Comes back a step after a long calm stretch. Only the size changes: that needs no new shaders, a lower tier would.
# Only looks at GPU time: a busy processor is not helped by a smaller picture. Numbers: graphics.json "smooth_guard". Off in Settings
# (user://settings.cfg [graphics] keep_smooth). Child of the Graphics autoload. Pure: next_step(). Depends on: Graphics, group "hud" (toast), "local_player".
class_name SmoothGuard
extends Node

var step := 0  # 0 = the tier's own picture
var gpu_ms := 0.0

var _t: Dictionary = {}
var _on := true
var _sum := 0.0
var _n := 0
var _left := 1.0
var _bad := 0.0
var _good := 0.0
var _said := false


func _ready() -> void:
	_t = GraphicsRules.load_data().get("smooth_guard", {})
	var cfg := ConfigFile.new()
	if cfg.load(Graphics.SETTINGS_PATH) == OK:
		_on = bool(cfg.get_value("graphics", "keep_smooth", true))
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)
	Graphics.tier_changed.connect(func(_x: String) -> void: _reset())
	set_process(not _t.is_empty() and DisplayServer.get_name() != "headless")


func enabled() -> bool:
	return _on


func set_enabled(on: bool) -> void:
	_on = on
	var cfg := ConfigFile.new()
	cfg.load(Graphics.SETTINGS_PATH)
	cfg.set_value("graphics", "keep_smooth", on)
	cfg.save(Graphics.SETTINGS_PATH)
	if not on and step > 0:
		step = 0
		Graphics.apply_scale(1.0)


# Seconds with a slow / an easy card so far -> one step down (+1), up (-1) or stay (0).
static func next_step(now: int, bad_s: float, good_s: float, t: Dictionary) -> int:
	if bad_s >= float(t.down_after_s) and now < (t.steps as Array).size() - 1:
		return 1
	if good_s >= float(t.up_after_s) and now > 0:
		return -1
	return 0


func _process(delta: float) -> void:
	_sum += RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
	_n += 1
	_left -= delta
	if _left > 0.0:
		return
	_left = 1.0
	gpu_ms = _sum / _n
	_sum = 0.0
	_n = 0
	if not _on or get_tree().paused or get_tree().get_first_node_in_group("local_player") == null or not get_window().has_focus():
		_bad = 0.0
		return
	_bad = _bad + 1.0 if gpu_ms > float(_t.gpu_high_ms) else maxf(_bad - 2.0, 0.0)
	_good = _good + 1.0 if gpu_ms < float(_t.gpu_low_ms) else 0.0
	var by := next_step(step, _bad, _good, _t)
	if by == 0:
		return
	step += by
	_bad = 0.0
	_good = 0.0
	Graphics.apply_scale(float(_t.steps[step]))
	print("SmoothGuard: step %d, picture at %d %% (GPU %.1f ms)" % [step, roundi(float(_t.steps[step]) * 100.0), gpu_ms])
	if by > 0 and not _said:  # once a session is enough
		_said = true
		var hud := get_tree().get_first_node_in_group("hud")
		if hud:
			hud.show_toast("Softer picture to keep it smooth (Settings)", 4.0)


func _reset() -> void:
	step = 0
	_bad = 0.0
	_good = 0.0
