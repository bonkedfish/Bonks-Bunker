# FutsalHud — the futsal player's overlay (D-198), added to the HUD by FutsalMatch: the score bar at the top
# (team names in their colours, the match clock or GOLDEN GOAL), your stamina bar (D-206), a FIFA-style radar of the court at the bottom (blue / red dots, you
# ringed, the ball white), the power bar under the crosshair while a shot or lob is charging, a kick-off / start
# countdown line, and big banners for goals and the win. Built in code; draws the radar itself (no per-frame
# allocation: positions are copied into a kept array). Presentation only. Depends on: nothing.
class_name FutsalHud
extends Control

const RADAR_W := 64.0   # court width on screen (px); the length follows the court's aspect

var _t: Dictionary
var _score: Label
var _line: Label
var _banner: Label
var _banner_sub: Label
var _banner_left := 0.0
var _bar_back: ColorRect
var _bar: ColorRect
var _st_back: ColorRect
var _st: ColorRect
var _radar: Control
var _dots := PackedVector2Array()
var _ball := Vector2.ZERO
var _me := -1
var _last := ""


func setup(t: Dictionary) -> void:
	_t = t


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)  # sized to the screen every frame (the HUD parent may have no size)
	size = get_viewport().get_visible_rect().size
	_score = _label(30, Vector2(0, 14), 0.5)
	_line = _label(17, Vector2(0, 52), 0.5)
	_line.add_theme_color_override("font_color", Color(0.9, 0.9, 0.85))
	_banner = _label(54, Vector2(0, -90), 0.5, 0.5)
	_banner_sub = _label(22, Vector2(0, -26), 0.5, 0.5)
	_banner.visible = false
	_banner_sub.visible = false
	_bar_back = ColorRect.new()
	_bar_back.color = Color(0, 0, 0, 0.55)
	_bar = ColorRect.new()
	_bar.color = Color(0.95, 0.8, 0.25)
	for r: ColorRect in [_bar_back, _bar]:
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_left = 0.5
		r.anchor_right = 0.5
		r.anchor_top = 0.5
		r.anchor_bottom = 0.5
		r.offset_left = -110.0
		r.offset_top = 46.0
		r.offset_bottom = 58.0
		add_child(r)
	_bar_back.offset_right = 110.0
	_st_back = ColorRect.new()
	_st_back.color = Color(0, 0, 0, 0.5)
	_st = ColorRect.new()
	for r: ColorRect in [_st_back, _st]:  # stamina: a thin bar at the bottom centre
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_left = 0.5
		r.anchor_right = 0.5
		r.anchor_top = 1.0
		r.anchor_bottom = 1.0
		r.offset_left = -90.0
		r.offset_top = -118.0
		r.offset_bottom = -112.0
		add_child(r)
	_st_back.offset_right = 90.0
	_radar = Control.new()
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar.anchor_left = 1.0  # bottom-right, above the weapon line
	_radar.anchor_right = 1.0
	_radar.anchor_top = 1.0
	_radar.anchor_bottom = 1.0
	var h := RADAR_W * float(_t.court.length) / float(_t.court.width)
	_radar.offset_left = -RADAR_W - 24.0
	_radar.offset_right = -24.0
	_radar.offset_top = -h - 64.0
	_radar.offset_bottom = -64.0
	_radar.draw.connect(_draw_radar)
	add_child(_radar)
	add_to_group("bottom_prompts")  # D-211 captions move above it


func show_state(view: Dictionary, me: int, players: PackedVector2Array, ball: Vector2, charge: float, charging: bool,
		_kind: String, delta: float) -> void:
	_me = me
	var vs := get_viewport().get_visible_rect().size
	if size != vs:
		position = Vector2.ZERO
		size = vs
	_dots = players
	_ball = ball
	var sc: Array = view.get("score", [0, 0])
	var names: Array = _t.match.team_names
	var key := "%s %d - %d %s" % [names[0], int(sc[0]), int(sc[1]), names[1]]
	var phase := str(view.get("phase", "wait"))
	var clock := maxf(0.0, float(view.get("clock", 0.0)))
	var line := "GOLDEN GOAL" if bool(view.get("golden", false)) else "%d:%02d" % [floori(clock / 60.0), int(clock) % 60]
	match phase:
		"wait":
			line = "match starting..."
		"kickoff":
			line = "kick-off"
		"over":
			line = "full time"
	if key + line != _last:
		_last = key + line
		_score.text = key
		_line.text = line
	var st: PackedByteArray = view.get("st", PackedByteArray())
	if me >= 0 and me < st.size():
		var v := int(st[me])
		_st.offset_right = -90.0 + 180.0 * float(v & 127) / 127.0
		_st.color = Color(0.9, 0.3, 0.2) if (v & 128) != 0 else Color(0.45, 0.85, 0.4)
	_bar.visible = charging
	_bar_back.visible = charging
	_bar.offset_right = -110.0 + 220.0 * clampf(charge, 0.0, 1.0)
	_bar.color = Color(0.95, 0.8, 0.25) if charge < float(_t.kick.over_from) else Color(0.95, 0.35, 0.2)
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left <= 0.0:
			_banner.visible = false
			_banner_sub.visible = false
	_radar.queue_redraw()


func banner(text: String, sub: String, color: Array) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", Color(color[0], color[1], color[2]))
	_banner_sub.text = sub
	_banner.visible = true
	_banner_sub.visible = sub != ""
	_banner_left = 3.5


func _draw_radar() -> void:
	var w := RADAR_W
	var h := _radar.size.y
	var cw := float(_t.court.width)
	var cl := float(_t.court.length)
	_radar.draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.05, 0.25, 0.08, 0.6))
	_radar.draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(1, 1, 1, 0.7), false, 1.5)
	_radar.draw_line(Vector2(0, h * 0.5), Vector2(w, h * 0.5), Color(1, 1, 1, 0.5), 1.0)
	var gw := float(_t.court.goal_w) / cw * w
	_radar.draw_rect(Rect2(Vector2((w - gw) * 0.5, -3), Vector2(gw, 3)), Color(1, 1, 1, 0.9))
	_radar.draw_rect(Rect2(Vector2((w - gw) * 0.5, h), Vector2(gw, 3)), Color(1, 1, 1, 0.9))
	var n := int(_t.match.team_size)
	# +z (where blue attacks) is drawn at the top
	for i in _dots.size():
		var p := _dots[i]
		var at := Vector2((p.x / cw + 0.5) * w, (0.5 - p.y / cl) * h)
		var c: Array = _t.match.team_colors[i / n]
		_radar.draw_circle(at, 3.0, Color(c[0], c[1], c[2]))
		if i == _me:
			_radar.draw_arc(at, 5.0, 0.0, TAU, 16, Color(1, 1, 1), 1.5)
	_radar.draw_circle(Vector2((_ball.x / cw + 0.5) * w, (0.5 - _ball.y / cl) * h), 2.5, Color(1, 1, 1))


func _label(font_size: int, pos: Vector2, ax: float, ay := 0.0) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_left = ax
	l.anchor_right = ax
	l.anchor_top = ay
	l.anchor_bottom = ay
	l.offset_left = -400.0
	l.offset_right = 400.0
	l.offset_top = pos.y
	l.offset_bottom = pos.y + font_size + 12
	add_child(l)
	return l


func prompt_rects() -> Array[Rect2]:
	return [_st_back.get_global_rect()]
