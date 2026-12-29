# NoteReader - D-226 what a note, clipboard, terminal or tape says, on a sheet (or a green screen) at the right of the picture. The game goes on and the mouse stays with it: it closes when
# you press E on the same thing again, walk away or die. Made by Main in code (group "note_reader"); opened by PlaceNote on the peer who reads. Depends on: SignMaker (fonts).
extends Control

const FAR_M := 4.2
const MAX_CHARS := 900

var _from: Node3D
var _panel: PanelContainer
var _title: Label
var _text: Label
var _foot: Label


func _ready() -> void:
	add_to_group("note_reader")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := MarginContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("margin_right", 70)
	add_child(side)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(430, 0)
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	_panel.add_child(rows)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override("font_size", 22)
	rows.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 17)
	rows.add_child(_text)
	_foot = Label.new()
	_foot.text = "E or walk away: put it down"
	_foot.add_theme_font_size_override("font_size", 13)
	rows.add_child(_foot)
	hide()


func open(from: Node3D, title: String, text: String, look: String) -> void:
	if visible and _from == from:
		hide()
		return
	_from = from
	var screen := look == "terminal"
	var ink := Color(0.45, 1.0, 0.60) if screen else (Color(0.92, 0.84, 0.66) if look == "tape" else Color(0.14, 0.12, 0.11))
	var paper := Color(0.015, 0.05, 0.03, 0.95) if screen else (Color(0.10, 0.08, 0.06, 0.95) if look == "tape" else Color(0.83, 0.79, 0.67, 0.98))
	var s := StyleBoxFlat.new()
	s.bg_color = paper
	s.border_color = ink * Color(1, 1, 1, 0.45)
	s.set_border_width_all(1)
	s.set_content_margin_all(24)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	_panel.add_theme_stylebox_override("panel", s)
	_title.add_theme_font_override("font", SignMaker.font("oswald"))
	_text.add_theme_font_override("font", SignMaker.font("roboto_condensed" if screen or look in ["tape", "wall"] else "typewriter"))
	for l: Label in [_title, _text, _foot]:
		l.add_theme_color_override("font_color", ink if l != _foot else ink * Color(1, 1, 1, 0.6))
	_title.text = title
	_text.text = text.left(MAX_CHARS)
	show()


func _process(_delta: float) -> void:
	if not visible:
		return
	var me := get_tree().get_first_node_in_group("local_player")
	if me == null or not is_instance_valid(_from) or me.health.is_dead() or me.global_position.distance_to(_from.global_position) > FAR_M:
		hide()
