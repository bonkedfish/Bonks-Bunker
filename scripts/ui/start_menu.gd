# StartMenu — the start screen (D-063), Main's $UI/Menu: "BONK'S BUNKER" with Singleplayer (offline, no lobby),
# Multiplayer (host a world with a lobby code, or join one), Settings (opens the shared SettingsMenu), Controls
# (every keybind, read live from the InputMap) and Quit. Singleplayer and Multiplayer share one WorldPicker
# (saved worlds, new world, delete). Main connects the play_offline / host / join signals and writes status_label.
# D-195: Fallout 4 look over the landmark cinematic (MenuCinematic): no backdrop, a dark fade on the left, title and a
# left-aligned list of flat uppercase options that fill pale green-white on hover. Builds its controls in code. Depends on: WorldPicker, ControlsList, SettingsMenu ($UI/Settings, group "settings_menu").
extends ColorRect

signal play_offline
signal host
signal join

const WorldPicker := preload("res://scripts/ui/world_picker.gd")
const ControlsList := preload("res://scripts/ui/controls_list.gd")

var world_picker: VBoxContainer
var code_field: LineEdit
var status_label: Label

var _pages: Dictionary = {}
var _title: Label


func _ready() -> void:
	color = Color(0, 0, 0, 0)  # the cinematic shows through
	var shade := TextureRect.new()  # dark on the left, clear by mid-screen, so the list reads over any shot
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.85))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.55, Color(0, 0, 0, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.anchor_right = 0.6
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.offset_right = 520
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_top", 110)
	margin.add_theme_constant_override("margin_bottom", 60)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	_title = Label.new()
	_title.text = "BONK'S BUNKER"
	_title.add_theme_font_size_override("font_size", 52)
	_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_title.add_theme_constant_override("outline_size", 8)
	box.add_child(_title)
	var sub := Label.new()
	sub.text = "Kearney, Nebraska  -  five years after"
	sub.add_theme_color_override("font_color", Color(0.78, 0.82, 0.72))
	box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 40)
	box.add_child(gap)
	world_picker = WorldPicker.new()
	code_field = LineEdit.new()
	code_field.placeholder_text = "Lobby code, e.g. K7QPX"
	code_field.max_length = 5
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Pages.
	var home := _page(box, "home")
	for spec: Array in [["Singleplayer", _show.bind("single")], ["Multiplayer", _show.bind("multi")],
			["Settings", _open_settings], ["Controls", _show.bind("controls")], ["Quit", func() -> void: get_tree().quit()]]:
		_button(home, str(spec[0]), spec[1])
	var single := _page(box, "single")
	_heading(single, "SINGLEPLAYER")
	_hint(single, "Plays offline: no lobby, no internet needed.")
	_button(single, "Play", func() -> void: play_offline.emit())
	_button(single, "Back", _show.bind("home"))
	var multi := _page(box, "multi")
	_heading(multi, "MULTIPLAYER")
	_hint(multi, "Host a world and share the lobby code (up to 6 players), or join a friend's code.")
	_button(multi, "Host", func() -> void: host.emit())
	var sep := HSeparator.new()
	multi.add_child(sep)
	multi.add_child(code_field)
	_button(multi, "Join", func() -> void: join.emit())
	_button(multi, "Back", _show.bind("home"))
	var controls := _page(box, "controls")
	_heading(controls, "CONTROLS")
	_button(controls, "Back", _show.bind("home"))  # above the list so it's always on screen; Esc goes back too
	controls.add_child(ControlsList.build())
	box.add_child(status_label)
	single.add_child(world_picker)  # in the tree from the start (tests pick a world before any page is shown)
	single.move_child(world_picker, 2)
	_show("home")


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and _pages.has("home") and not _pages.home.visible:
		var s := get_tree().get_first_node_in_group("settings_menu") as CanvasItem
		if s and s.visible:
			return  # Esc closes Settings first
		_show("home")
		get_viewport().set_input_as_handled()


func _show(page: String) -> void:
	for id: String in _pages:
		_pages[id].visible = id == page
	if page == "single" or page == "multi":  # both use the same world list, just above their buttons
		if world_picker.get_parent():
			world_picker.get_parent().remove_child(world_picker)
		var p: VBoxContainer = _pages[page]
		p.add_child(world_picker)
		p.move_child(world_picker, 2)
		world_picker.refresh()
	status_label.text = ""


func _open_settings() -> void:
	var s := get_tree().get_first_node_in_group("settings_menu")
	if s:
		s.open()


func _keys_for(action: String) -> String:
	return ControlsList.keys_for(action)


func _page(parent: Control, id: String) -> VBoxContainer:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 8)
	parent.add_child(p)
	_pages[id] = p
	return p


func _heading(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(0.86, 0.9, 0.82))
	parent.add_child(l)


func _hint(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	parent.add_child(l)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(300, 38)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 22)
	var pale := Color(0.86, 0.9, 0.82)
	b.add_theme_color_override("font_color", pale)
	b.add_theme_color_override("font_hover_color", Color(0.06, 0.07, 0.05))
	b.add_theme_color_override("font_focus_color", Color(0.06, 0.07, 0.05))
	b.add_theme_color_override("font_pressed_color", Color(0.06, 0.07, 0.05))
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0) if st == "normal" else pale
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		b.add_theme_stylebox_override(st, sb)
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
