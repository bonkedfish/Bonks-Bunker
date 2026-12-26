# CasinoHud - D-200 the panel a seated casino player uses (bottom of the screen): one flat bar - the game's name, a line of status
# and your chips over the bet stepper and the action buttons (the first one is the gold one) - and, for roulette, a grid of bet spots
# above it. Kept low so the table stays in view (D-216); captions stay above keep_clear (share of the screen from the bottom), so
# nothing is written over your own cards. The table sets it every
# frame with show_panel(); it only rebuilds buttons when their ids / labels / enabled change. Emits pressed(id):
# "leave", "bet-" / "bet+", or the table's own button ids.
# Depends on: nothing (the table node owns it).
class_name CasinoHud
extends Control

signal pressed(id: String)

var bet := 0
var keep_clear := 0.0
var _more: Label
var _panel: PanelContainer
var _title: Label
var _lines: Label
var _chips: Label
var _bet_row: HBoxContainer
var _bet_label: Label
var _buttons: HBoxContainer
var _grid: GridContainer
var _sig := ""
var _grid_sig := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)  # sized to the screen in show_panel (the HUD parent may have no size)
	size = get_viewport().get_visible_rect().size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("bottom_prompts")  # D-211 captions move above it
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -345
	panel.offset_right = 345
	panel.offset_bottom = -6
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.03, 0.025, 0.78), Color(0.8, 0.62, 0.28, 0.8), 1, 8, 5))
	add_child(panel)
	_panel = panel
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	_title = _label(16, Color(0.93, 0.76, 0.4))
	top.add_child(_title)
	_lines = _label(15, Color(0.95, 0.92, 0.85))
	_lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(_lines)
	_chips = _label(16, Color(0.97, 0.94, 0.88))
	top.add_child(_chips)
	_more = _label(13, Color(0.8, 0.76, 0.68))
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_more)
	_grid = GridContainer.new()
	_grid.columns = 13
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 2)
	_grid.add_theme_constant_override("v_separation", 2)
	_grid.visible = false
	v.add_child(_grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	_bet_row = HBoxContainer.new()
	row.add_child(_bet_row)
	_bet_row.add_child(_button("bet-", "-"))
	_bet_label = _label(16, Color(0.97, 0.94, 0.88))
	_bet_row.add_child(_bet_label)
	_bet_row.add_child(_button("bet+", "+"))
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 6)
	row.add_child(_buttons)


func _label(size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	return l


static func _style(bg: Color, edge: Color, line: int, round_px: int, pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(line)
	sb.set_corner_radius_all(round_px)
	sb.set_content_margin_all(pad)
	sb.content_margin_left = pad * 1.5
	sb.content_margin_right = pad * 1.5
	return sb


func _button(id: String, text: String, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	var gold := Color(0.82, 0.62, 0.26)
	b.add_theme_stylebox_override("normal", _style(gold if main else Color(0.15, 0.09, 0.07, 0.9), Color(gold, 0.6), 1, 5, 3))
	b.add_theme_stylebox_override("hover", _style(gold.lightened(0.2) if main else Color(0.28, 0.17, 0.12, 0.95), gold, 1, 5, 3))
	b.add_theme_stylebox_override("pressed", _style(gold.darkened(0.25), gold, 1, 5, 3))
	b.add_theme_stylebox_override("disabled", _style(Color(0.1, 0.08, 0.07, 0.6), Color(gold, 0.15), 1, 5, 3))
	if main:
		for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color(0.12, 0.06, 0.03))
	b.pressed.connect(func() -> void: pressed.emit(id))
	return b


# title, status lines, chips held, bet (-1 = no stepper), buttons = [[id, label, enabled], ...] ("leave" is added).
func show_panel(title: String, lines: String, chips: int, bet_value: int, buttons: Array) -> void:
	var vs := get_viewport().get_visible_rect().size
	if size != vs:
		position = Vector2.ZERO
		size = vs
	_title.text = title
	var cut := lines.find("\n")
	_lines.text = lines if cut < 0 else lines.left(cut)
	_more.text = "" if cut < 0 else lines.substr(cut + 1)
	_more.visible = cut >= 0
	_chips.text = "%d chips" % chips
	_bet_row.visible = bet_value >= 0
	if bet_value >= 0:
		bet = bet_value
		_bet_label.text = " %d " % bet_value
	var all := buttons + [["leave", "Leave", true]]
	var sig := str(all)
	if sig == _sig:
		return
	_sig = sig
	for c in _buttons.get_children():
		c.queue_free()
	for b: Array in all:
		var btn := _button(str(b[0]), str(b[1]), b == all[0] and all.size() > 1 and bool(b[2]))
		btn.disabled = not bool(b[2])
		_buttons.add_child(btn)


# Roulette's board: cells = [[id, label, color, marked], ...] in rows of `columns` (empty = hide the grid).
func show_grid(cells: Array, columns: int) -> void:
	var sig := str(cells)
	if sig == _grid_sig:
		return
	_grid_sig = sig
	_grid.visible = not cells.is_empty()
	_grid.columns = columns
	for c in _grid.get_children():
		c.queue_free()
	for cell: Array in cells:
		var b := _button(str(cell[0]), str(cell[1]))
		b.custom_minimum_size = Vector2(40, 23)
		b.add_theme_font_size_override("font_size", 14)
		var col: Color = cell[2]
		var st := StyleBoxFlat.new()
		st.bg_color = col
		st.border_color = Color(1, 0.85, 0.3) if bool(cell[3]) else Color(1, 1, 1, 0.35)
		st.set_border_width_all(3 if bool(cell[3]) else 1)
		b.add_theme_stylebox_override("normal", st)
		var hv := st.duplicate() as StyleBoxFlat
		hv.bg_color = col.lightened(0.25)
		b.add_theme_stylebox_override("hover", hv)
		_grid.add_child(b)


func prompt_rects() -> Array[Rect2]:
	var r := _panel.get_global_rect()
	var top := minf(r.position.y, size.y * (1.0 - keep_clear))
	return [Rect2(r.position.x, top, r.size.x, r.end.y - top)]
