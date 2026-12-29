# FutsalHud - the futsal player's picture on top of the picture (D-198, D-226), added to the HUD by FutsalMatch: score and clock at the top, his two stamina
# bars, a dot in the middle with the power of a held kick round it, a small arrow at the edge when the ball is out of sight, a radar at the bottom right,
# big words for goals and the end, and short hints for the first matches (each goes away once he has done it; what he knows is kept in
# user://futsal_hints.cfg). Draws by itself, sizes itself to the screen. Presentation only. Depends on: FutsalState, FutsalRunner, FutsalCamera, ControlsList.
class_name FutsalHud
extends Control

const ControlsList := preload("res://scripts/ui/controls_list.gd")
const HINTS_PATH := "user://futsal_hints.cfg"
const RADAR_W := 78.0
# id, when, [action, text] ...
const HINTS := [
	["pass", "ball", [["futsal_pass", "pass where you look"], ["futsal_shoot", "hold and let go: shoot"]]],
	["push", "ball", [["futsal_push", "push the ball ahead and run"], ["futsal_stance", "hold + push + a direction: dribble move"]]],
	["lob", "ball", [["futsal_lob", "lob"], ["futsal_flick", "over his head"]]],
	["tackle", "off", [["futsal_tackle", "tackle (sprinting: slide)"], ["futsal_stance", "hold: stand in the way of shots"]]],
	["dash", "off", [["futsal_push", "dash"], ["futsal_call", "call for the ball"]]],
	["extra", "off", [["sprint", "twice, keep holding: extra effort"], ["futsal_look", "hold: look at the ball"]]],
]

var _t: Dictionary
var _score: Label
var _line: Label
var _banner: Label
var _banner_sub: Label
var _banner_left := 0.0
var _hint: Label
var _hint_id := ""
var _hint_t := 0.0
var _known := {}
var _last := ""
var _me := -1
var _run: FutsalRunner
var _dots := PackedVector2Array()
var _calls := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _ball := Vector2.ZERO
var _arrow := Vector2.INF
var _arrow_a := 0.0
var _leave := 0.0
var _under := Vector2.INF  # beside his feet, where the stamina bars go
var _up := 1.0        # +1: he attacks +z, the radar shows his way up
var _crosshair: CanvasItem = null


func setup(t: Dictionary) -> void:
	_t = t


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)  # sized to the screen every frame (the HUD parent may have no size)
	_score = _label(30, Vector2(0, 14), 0.5)
	_line = _label(17, Vector2(0, 52), 0.5)
	_line.add_theme_color_override("font_color", Color(0.9, 0.9, 0.85))
	_banner = _label(54, Vector2(0, -150), 0.5, 0.5)
	_banner_sub = _label(22, Vector2(0, -86), 0.5, 0.5)
	_banner.visible = false
	_banner_sub.visible = false
	_hint = _label(15, Vector2(0, -32), 0.5, 1.0)
	_hint.add_theme_color_override("font_color", Color(0.95, 0.93, 0.8))
	_hint.visible = false
	_dots.resize(6)
	var cfg := ConfigFile.new()
	if cfg.load(HINTS_PATH) == OK:
		for k: String in cfg.get_section_keys("known") if cfg.has_section("known") else PackedStringArray():
			_known[k] = int(cfg.get_value("known", k, 0))
	_crosshair = get_parent().get_node_or_null("Crosshair") as CanvasItem
	if _crosshair:
		_crosshair.visible = false
	add_to_group("bottom_prompts")  # D-211 captions move above it


func _exit_tree() -> void:
	if _crosshair and is_instance_valid(_crosshair):
		_crosshair.visible = true


func show_state(s: FutsalState, shown: Array[FutsalRunner], me: int, mine: FutsalRunner, ball: Vector3, _ball_v: Vector3, cam: Camera3D, delta: float) -> void:
	_me = me
	_run = mine
	var vs := get_viewport_rect().size
	if size != vs:
		position = Vector2.ZERO
		size = vs
	_up = FutsalRules.attack(shown[me].team)
	for i in mini(shown.size(), 6):
		_dots[i] = shown[i].p
		_calls[i] = maxf(0.0, _calls[i] - delta)
	_ball = Vector2(ball.x, ball.z)
	_text(s)
	_banner_left -= delta
	if _banner_left <= 0.0 and _banner.visible:
		_banner.visible = false
		_banner_sub.visible = false
	_edge_arrow(cam, ball, vs, delta)
	_hints(s, mine, delta)
	var sport: Node = get_tree().get_first_node_in_group("local_player").sport
	_leave = sport.leave_share
	var to := Vector2(vs.x * 0.25, vs.y * 0.9)
	if cam and cam.current:
		var feet: Vector3 = (cam.get_parent() as Node3D).to_global(Vector3(shown[me].p.x, 0.0, shown[me].p.y))
		if not cam.is_position_behind(feet):
			to = cam.unproject_position(feet) - Vector2(vs.y * 0.115 + 74.0, 0.0)
	to = Vector2(clampf(to.x, 90.0, vs.x - 90.0), clampf(to.y, vs.y * 0.6, vs.y - 40.0))
	_under = to if _under == Vector2.INF else _under.lerp(to, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _text(s: FutsalState) -> void:
	var names: Array = _t.match.team_names
	var key := "%s  %d - %d  %s" % [names[0], int(s.score[0]), int(s.score[1]), names[1]]
	var line := "%d:%02d" % [int(s.clock) / 60, int(s.clock) % 60]
	match s.phase:
		"wait":
			line = "starting..."
		"kickoff":
			line = "%s kick off in %d" % [names[s.kick_team] if s.kick_team >= 0 else "", ceili(maxf(s.timer, 0.0))]
		"over":
			line = "full time"
		_:
			if s.golden:
				line = "GOLDEN GOAL"
			elif s.last_team >= 0:
				line = "LAST ATTACK: %s" % names[s.last_team]
	if key + line != _last:
		_last = key + line
		_score.text = key
		_line.text = line


func event(e: Array, names: Array, s: FutsalState) -> void:
	var slot := int(e[1])
	var teams: Array = _t.match.team_names
	var colors: Array = _t.match.team_colors
	match str(e[0]):
		"goal":
			var team := int(e[3])
			var who := _who(slot, names)
			if slot >= 0 and s.run[slot].team != team:
				who = "own goal" if who == "" else who + ", into his own net"
			elif int(e[4]) >= 0 and _who(int(e[4]), names) != "":
				who += "  (pass: %s)" % _who(int(e[4]), names)
			banner("GOAL!  %s" % str(teams[team]), who, colors[team])
		"win":
			var tw := int(e[3])
			banner("%s WIN  %d - %d" % [str(teams[tw]), int(s.score[0]), int(s.score[1])], "golden goal" if s.golden else "full time", colors[tw], 6.0)
		"golden":
			banner("GOLDEN GOAL", "the next goal wins", [1.0, 0.85, 0.3])
		"last":
			banner("LAST ATTACK", str(teams[int(e[3])]), [1.0, 0.85, 0.3], 2.0)
		"start":
			banner("KICK-OFF", "the others: %s" % str(_t.bots.levels[clampi(int(e[2]), 0, 2)].name), [0.95, 0.95, 0.9], 2.4)
		"call":
			if slot >= 0:
				_calls[slot] = 1.6


static func _who(slot: int, names: Array) -> String:
	return str(names[slot]) if slot >= 0 and slot < names.size() else ""


func banner(text: String, sub: String, color: Array, secs := 3.2) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", Color(color[0], color[1], color[2]).lightened(0.25))
	_banner_sub.text = sub
	_banner.visible = true
	_banner_sub.visible = sub != ""
	_banner_left = secs


# --- hints ------------------------------------------------------------------------------------------------------------------

func _hints(s: FutsalState, r: FutsalRunner, delta: float) -> void:
	if _hint_id != "":
		_hint_t -= delta
		_hint.modulate.a = clampf(_hint_t * 2.0, 0.0, 1.0)
		if _hint_t <= 0.0 or s.phase != "play":
			_hint.visible = false
			_hint_id = ""
			_hint_t = -6.0  # a pause before the next one
		return
	_hint_t += delta
	if _hint_t < 0.0 or s.phase != "play":
		return
	var now := "ball" if r.has else "off"
	for h: Array in HINTS:
		if int(_known.get(h[0], 0)) >= 2 or str(h[1]) != now:
			continue
		var parts := PackedStringArray()
		for p: Array in h[2]:
			parts.append("[%s]  %s" % [ControlsList.keys_for(str(p[0])), str(p[1])])
		_hint.text = "        ".join(parts)
		_hint.visible = true
		_hint_id = h[0]
		_hint_t = 6.0
		_known[h[0]] = int(_known.get(h[0], 0)) + 1
		var cfg := ConfigFile.new()
		for k: String in _known:
			cfg.set_value("known", k, _known[k])
		cfg.save(HINTS_PATH)
		return


# --- drawing ------------------------------------------------------------------------------------------------------------------

func _edge_arrow(cam: Camera3D, ball: Vector3, vs: Vector2, delta: float) -> void:
	var to := 0.0
	if cam and cam.current:
		var world: Vector3 = (cam.get_parent() as Node3D).to_global(ball)
		var on := cam.unproject_position(world)
		var behind := cam.is_position_behind(world)
		if behind or on.x < 20.0 or on.y < 20.0 or on.x > vs.x - 20.0 or on.y > vs.y - 20.0:
			var local := cam.global_transform.affine_inverse() * world
			var way := Vector2(local.x, -local.y * 0.4 + (0.6 * absf(local.x) if behind else 0.0) + (1.0 if behind else 0.0)).normalized()
			_arrow = vs * 0.5 + Vector2(way.x * vs.x * 0.42, way.y * vs.y * 0.36)
			to = 0.75
	_arrow_a = move_toward(_arrow_a, to, delta * 5.0)


func _draw() -> void:
	if _run == null:
		return
	var mid := size * 0.5
	# the dot you aim with, and the power round it
	draw_circle(mid, 3.2, Color(0, 0, 0, 0.55))
	draw_circle(mid, 2.1, Color(1, 1, 1, 0.95))
	if _run.wind != "" or _run.want != "":
		var full := float(_t.feel.shot_full_s if _run.wind != "pass" else _t.feel.pass_full_s)
		var k: float = clampf((_run.wind_t - (0.1 if _run.wind == "pass" else 0.0)) / full, 0.0, 1.0) if _run.wind != "" else _run.want_power
		draw_arc(mid, 17.0, -PI * 0.5, PI * 1.5, 40, Color(0, 0, 0, 0.4), 5.0, true)
		draw_arc(mid, 17.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(k, 0.02), 40, Color(1.0, 0.95 - k * 0.55, 0.85 - k * 0.65), 3.6, true)
	# stamina: the long bar, and the small one for extra effort beside it
	var w := 112.0
	var x := _under.x - w * 0.5 - 16.0
	var y := _under.y
	_bar(Rect2(x, y, w, 5.0), _run.st, Color(0.9, 0.3, 0.2) if _run.tired else Color(0.45, 0.85, 0.4))
	_bar(Rect2(x + w + 5.0, y, 30.0, 5.0), _run.ex, Color(1.0, 0.75, 0.2) if not _run.burst else Color(1.0, 0.95, 0.6))
	if _leave > 0.25:
		_bar(Rect2(mid.x - 60.0, mid.y + 60.0, 120.0, 5.0), _leave, Color(0.9, 0.9, 0.9))
		draw_string(ThemeDB.fallback_font, Vector2(mid.x - 60.0, mid.y + 54.0), "leaving...", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14)
	if _arrow_a > 0.02:
		var way := (_arrow - mid).normalized()
		var side := way.orthogonal()
		var c := Color(1, 1, 1, _arrow_a)
		draw_colored_polygon(PackedVector2Array([_arrow + way * 15.0, _arrow - way * 7.0 + side * 11.0, _arrow - way * 7.0 - side * 11.0]), Color(0, 0, 0, _arrow_a * 0.6))
		draw_colored_polygon(PackedVector2Array([_arrow + way * 11.0, _arrow - way * 5.0 + side * 8.0, _arrow - way * 5.0 - side * 8.0]), c)
	_radar()


func _bar(r: Rect2, k: float, c: Color) -> void:
	draw_rect(r.grow(1.5), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), r.size.y)), c)


func _radar() -> void:
	var cw := float(_t.court.width)
	var cl := float(_t.court.length)
	var h := RADAR_W * cl / cw
	var o := Vector2(size.x - RADAR_W - 24.0, size.y - h - 64.0)
	draw_rect(Rect2(o, Vector2(RADAR_W, h)), Color(0.05, 0.2, 0.08, 0.5))
	draw_rect(Rect2(o, Vector2(RADAR_W, h)), Color(1, 1, 1, 0.6), false, 1.5)
	draw_line(o + Vector2(0, h * 0.5), o + Vector2(RADAR_W, h * 0.5), Color(1, 1, 1, 0.4), 1.0)
	var gw := float(_t.court.goal_w) / cw * RADAR_W
	draw_rect(Rect2(o + Vector2((RADAR_W - gw) * 0.5, -3), Vector2(gw, 3)), Color(1, 1, 1, 0.9))
	draw_rect(Rect2(o + Vector2((RADAR_W - gw) * 0.5, h), Vector2(gw, 3)), Color(1, 1, 1, 0.9))
	var n := int(_t.match.team_size)
	for i in _dots.size():
		var at := o + _on_radar(_dots[i], cw, cl, h)
		var c: Array = _t.match.team_colors[i / n]
		draw_circle(at, 3.4, Color(c[0], c[1], c[2]).lightened(0.15))
		if i == _me:
			draw_arc(at, 5.4, 0.0, TAU, 16, Color(1, 1, 1), 1.5)
		if _calls[i] > 0.0:
			draw_arc(at, 6.0 + (1.6 - _calls[i]) * 6.0, 0.0, TAU, 20, Color(1, 1, 0.6, _calls[i] / 1.6), 1.5)
	draw_circle(o + _on_radar(_ball, cw, cl, h), 2.6, Color(1, 1, 1))


# The way he attacks is up, whichever side he plays for.
func _on_radar(p: Vector2, cw: float, cl: float, h: float) -> Vector2:
	return Vector2((-p.x * _up / cw + 0.5) * RADAR_W, (0.5 - p.y * _up / cl) * h)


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
	CaptionBox.fit(l, 0, false, Vector2i(12, 0))  # D-221
	add_child(l)
	return l


func prompt_rects() -> Array[Rect2]:
	return [Rect2(size.x * 0.5 - 330.0, size.y - 34.0, 660.0, 30.0)]
