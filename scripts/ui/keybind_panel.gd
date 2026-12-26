# KeybindPanel — D-208 the "Change key bindings" screen (Settings): every action from ControlsList (general + futsal)
# with its key as a button; click one, press the new key or mouse button (Esc cancels) and it's bound and saved
# (Keybinds). A clash with another action is shown under the list. "Reset all" brings back the defaults; Back / Esc
# closes. Built in code. Depends on: Keybinds, ControlsList.
class_name KeybindPanel
extends Control

const ControlsList := preload("res://scripts/ui/controls_list.gd")
const FONT := 13

var _actions: Array = []           # [action, label]
var _buttons: Dictionary = {}      # action -> Button
var _listening := ""
var _note: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for c: Array in ControlsList.CONTROLS:
		_actions.append([str(c[0]), str(c[1])])
	var listed: Array = []
	for c: Array in ControlsList.CONTROLS:
		listed.append(str(c[0]))
	for c: Array in ControlsList.FUTSAL:  # the futsal-only actions (sprint / jump are already listed)
		if str(c[1]) != "" and not listed.has(str(c[1])):
			_actions.append([str(c[1]), "Futsal: " + str(c[0])])
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.07, 0.96)
	bg.set_corner_radius_all(6)
	bg.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", bg)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Key bindings - click one, then press the new key (Esc cancels)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	scroll.add_child(grid)
	for a: Array in _actions:
		var l := Label.new()
		l.text = str(a[1])
		l.add_theme_font_size_override("font_size", FONT)
		l.custom_minimum_size.x = 240
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(l)
		var b := Button.new()
		b.add_theme_font_size_override("font_size", FONT)
		b.custom_minimum_size = Vector2(120, 0)
		b.pressed.connect(_listen.bind(str(a[0])))
		grid.add_child(b)
		_buttons[str(a[0])] = b
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", FONT)
	_note.add_theme_color_override("font_color", Color(1.0, 0.75, 0.4))
	box.add_child(_note)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var reset := Button.new()
	reset.text = "Reset all"
	reset.pressed.connect(func() -> void:
		var ids: Array = []
		for a: Array in _actions:
			ids.append(a[0])
		Keybinds.reset_all(ids)
		_note.text = "Defaults back."
		_refresh())
	row.add_child(reset)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(queue_free)
	row.add_child(back)
	_refresh()


func _refresh() -> void:
	for action: String in _buttons:
		(_buttons[action] as Button).text = "press a key..." if action == _listening else ControlsList.keys_for(action)


func _listen(action: String) -> void:
	_listening = action
	_note.text = ""
	_refresh()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	var mb := event as InputEventMouseButton
	var pressed := (key != null and key.pressed and not key.echo) or (mb != null and mb.pressed)
	if not pressed:
		return
	if _listening == "":
		if key and key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			queue_free()
		return
	get_viewport().set_input_as_handled()
	if key and key.keycode == KEY_ESCAPE:
		_listening = ""
		_refresh()
		return
	var action := _listening
	_listening = ""
	Keybinds.rebind(action, event)
	var ids: Array = []
	for a: Array in _actions:
		ids.append(a[0])
	var clash := Keybinds.clashes(InputMap.action_get_events(action)[0], action, ids)
	_note.text = "" if clash.is_empty() else "Note: %s is also used for %s." % [ControlsList.keys_for(action), ", ".join(_labels(clash))]
	_refresh()


func _labels(ids: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for a: Array in _actions:
		if ids.has(str(a[0])):
			out.append(str(a[1]))
	return out
