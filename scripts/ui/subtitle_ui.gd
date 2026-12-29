# SubtitleUI — NPC barks and conversation lines as Fallout-style captions (D-034, style D-036):
# speaker name on top, line underneath, centred low on screen, white text with a dark outline on a soft dark box as
# big as the text (D-221, CaptionBox). Roboto Condensed
# Bold, Fallout 4's subtitle font (D-211). Captions slide up above whatever prompt or panel is under them: nodes in
# group "bottom_prompts" give prompt_rects() -> Array[Rect2] (screen space, only what shows now).
# One speaker at a time: a player's reply shows first, then the NPC's answer.
# Everyone within the speaking NPC's subtitle_range (sent with each line) sees them (the talker always does). Only the talker gets the
# reply options; while choosing, the mouse is free and Esc leaves the conversation.
# Builds its controls in code. Group "subtitles". Depends on: DialogueDirector (group "dialogue"),
# local Player (group "local_player"), CaptionBox.
extends Control

const MIN_SHOW := 3.0
const SECONDS_PER_CHAR := 0.05
const REPLY_MIN_SHOW := 1.2
const REPLY_SECONDS_PER_CHAR := 0.035
const TEXT_SIZE := 17  # D-211 (was 22)
const OUTLINE_SIZE := 5
const FONT := preload("res://assets/fonts/roboto_condensed.ttf")
const REST_BOTTOM := 90.0   # px up from the bottom edge with nothing in the way
const PROMPT_GAP := 10.0
const SLIDE_PX_S := 1400.0
const TEXT_COLOR := Color(1, 1, 1)
const OUTLINE_COLOR := Color(0, 0, 0, 0.85)
const CHOICE_COLOR := Color(0.85, 0.85, 0.85)
const CHOICE_HOVER := Color(1.0, 0.82, 0.35)
const MAX_WIDTH := 760.0

var choosing := false

var _root: PanelContainer  # the box; its rows are in _rows
var _rows: VBoxContainer
var _free_at := 0.0        # next look at the prompts below (10 a second is plenty)
var _goal := 0.0
var _font := FontVariation.new()
var _name: Label
var _label: Label
var _choices: VBoxContainer
var _hide_at := 0.0
# Bonk's line waiting while the player's reply is on screen.
var _pending := false
var _pending_at := 0.0
var _pending_speaker := ""
var _pending_text := ""
var _pending_choices := PackedStringArray()
var _pending_is_talker := false


func _ready() -> void:
	add_to_group("subtitles")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font.base_font = FONT
	_font.variation_opentype = {"wght": 700}
	_root = PanelContainer.new()
	_root.add_theme_stylebox_override("panel", CaptionBox.style(Vector2i(14, 6)))
	_root.anchor_left = 0.5
	_root.anchor_right = 0.5
	_root.anchor_top = 1.0
	_root.anchor_bottom = 1.0
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH  # as wide as the text
	_root.offset_top = -REST_BOTTOM
	_root.offset_bottom = -REST_BOTTOM
	_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_rows = VBoxContainer.new()
	_rows.alignment = BoxContainer.ALIGNMENT_END
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", 2)
	_root.add_child(_rows)
	_name = _caption_label()
	_rows.add_child(_name)
	_label = _caption_label()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(_label)
	_choices = VBoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices.add_theme_constant_override("separation", 0)
	_rows.add_child(_choices)
	_root.hide()


func show_line(speaker: String, text: String, reply: String, choices: PackedStringArray, talker: int,
		at: Vector3, heard_m: float) -> void:
	var is_talker := talker == multiplayer.get_unique_id()
	if not is_talker and not _near(at, heard_m):
		return
	_clear_choices()
	if reply != "":
		_show_caption("You" if is_talker else "Friend", reply)
		_hide_at = INF
		_pending = true
		_pending_at = _now() + maxf(REPLY_MIN_SHOW, reply.length() * REPLY_SECONDS_PER_CHAR)
		_pending_speaker = speaker
		_pending_text = text
		_pending_choices = choices
		_pending_is_talker = is_talker
		return
	_show_bonk_line(speaker, text, choices, is_talker)


func show_bark(speaker: String, text: String, at: Vector3, heard_m: float) -> void:
	if choosing or _pending or not _near(at, heard_m):
		return
	_clear_choices()
	_show_caption(speaker, text)
	_hide_at = _now() + maxf(MIN_SHOW, text.length() * SECONDS_PER_CHAR)


func end_conversation() -> void:
	_clear_choices()
	if choosing:
		_set_choosing(false)
	if _pending:  # the conversation ended on a reply: still show Bonk's last word
		_pending_choices = PackedStringArray()
	else:
		_hide_at = minf(_hide_at, _now() + 1.0)


func _show_bonk_line(speaker: String, text: String, choices: PackedStringArray, is_talker: bool) -> void:
	_show_caption(speaker, text)
	if is_talker and not choices.is_empty():
		for i in choices.size():
			_choices.add_child(_choice_button(i, choices[i]))
		_set_choosing(true)
		_hide_at = INF
	else:
		if is_talker and choosing:
			_set_choosing(false)  # final line: back to playing
		_hide_at = _now() + maxf(MIN_SHOW, text.length() * SECONDS_PER_CHAR)


func _show_caption(speaker: String, text: String) -> void:
	_name.text = speaker
	_name.visible = speaker != ""
	_label.text = text
	# D-221 the line is as wide as it needs, up to MAX_WIDTH, then it wraps: the box follows
	_label.custom_minimum_size.x = minf(ceilf(_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x) + 2.0, MAX_WIDTH)
	_free_at = 0.0
	if not _root.visible:
		_root.show()
		_set_bottom(_free_bottom())


# Screen y the caption block's bottom edge should sit at: the rest line, moved above every prompt it would cover.
func _free_bottom() -> float:
	var h := _root.get_combined_minimum_size().y
	var half := MAX_WIDTH * 0.5
	var bottom := size.y - REST_BOTTOM
	var rects: Array[Rect2] = []
	for n in get_tree().get_nodes_in_group("bottom_prompts"):
		if (n as CanvasItem).is_visible_in_tree():
			rects.append_array(n.prompt_rects())
	rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.end.y > b.end.y)  # lowest first
	for r: Rect2 in rects:
		if r.position.x > size.x * 0.5 + half or r.end.x < size.x * 0.5 - half:
			continue
		if r.position.y < bottom + PROMPT_GAP and r.end.y > bottom - h - PROMPT_GAP:
			bottom = r.position.y - PROMPT_GAP
	return maxf(bottom, h + 8.0)


func _set_bottom(y: float) -> void:
	_root.offset_bottom = y - size.y
	_root.offset_top = _root.offset_bottom - _root.get_combined_minimum_size().y


func _caption_label() -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", TEXT_SIZE)
	l.add_theme_color_override("font_color", TEXT_COLOR)
	l.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	l.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# Reply options: plain outlined text like the captions, highlighted on hover.
func _choice_button(index: int, text: String) -> Button:
	var b := Button.new()
	b.text = "%d.  %s" % [index + 1, text]
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", TEXT_SIZE - 1)
	b.add_theme_color_override("font_color", CHOICE_COLOR)
	b.add_theme_color_override("font_hover_color", CHOICE_HOVER)
	b.add_theme_color_override("font_pressed_color", CHOICE_HOVER)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.5))
	b.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	b.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	b.pressed.connect(_choose.bind(index))
	return b


func _clear_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()


func _choose(index: int) -> void:
	for c in _choices.get_children():
		(c as Button).disabled = true
	var dialogue := get_tree().get_first_node_in_group("dialogue")
	if dialogue:
		dialogue.request_choice.rpc_id(1, index)


func _set_choosing(value: bool) -> void:
	choosing = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if choosing and event.is_action_pressed("ui_cancel"):
		var dialogue := get_tree().get_first_node_in_group("dialogue")
		if dialogue:
			dialogue.request_leave.rpc_id(1)
		end_conversation()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _pending and _now() >= _pending_at:
		_pending = false
		_show_bonk_line(_pending_speaker, _pending_text, _pending_choices, _pending_is_talker)
	elif _root.visible and not choosing and not _pending and _now() >= _hide_at:
		_root.hide()
	if _root.visible:
		var now := _now()
		if now >= _free_at:
			_free_at = now + 0.1
			_goal = _free_bottom()
		var bottom := size.y + _root.offset_bottom
		if absf(bottom - _goal) > 0.5 or absf(_root.offset_bottom - _root.offset_top - _root.get_combined_minimum_size().y) > 0.5:
			_set_bottom(move_toward(bottom, _goal, SLIDE_PX_S * delta))


func _near(at: Vector3, heard_m: float) -> bool:
	var me := get_tree().get_first_node_in_group("local_player")
	return me != null and me.global_position.distance_to(at) <= heard_m


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
