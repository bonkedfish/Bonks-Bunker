# SettingsMenu — opened from the start screen (button or Esc) or the pause menu (D-068); Esc or Back closes it (D-038).
# Graphics: Auto (shows what it picked) / Low / Medium / High, applied at once and remembered per PC.
# Sound effects / Ambience volume sliders (D-077): applied while dragging, saved by Sfx when the panel closes.
# "Show performance stats" (the bottom-right debug readout, same as F3): saved by the DebugOverlay.
# D-208: "Camera bob when walking" (HeadBob, saved in user://settings.cfg) and "Change key bindings..." (KeybindPanel).
# D-221: "Dark box behind text" (CaptionBox strength).
# D-216: Music volume; "Reduce flashing lights" (FlashSetting).
# D-221 F: "Keep it smooth" (SmoothGuard), "Graphics driver" (RenderDriver, exported Windows game only), "Open crash notes" (SessionNote, once there is one).
# Doesn't pause (co-op). Leaves Esc alone while the inventory, a loot window or a dialogue choice is open.
# Builds its controls in code. Group "settings_menu". Depends on: Graphics autoload, groups
# "inventory_ui", "loot_ui", "subtitles", "debug_overlay"; Main's menu ($UI/Menu, read through the parent); Sfx autoload.
extends Control

const CHOICES := ["auto", "low", "medium", "high"]

var _graphics: OptionButton
var _gpu: Label
var _sfx: HSlider
var _amb: HSlider
var _music: HSlider  # D-216 L
var _stats: CheckButton


func _ready() -> void:
	add_to_group("settings_menu")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var label := Label.new()
	label.text = "Graphics quality"
	box.add_child(label)
	_graphics = OptionButton.new()
	_graphics.item_selected.connect(_on_graphics_selected)
	box.add_child(_graphics)
	_gpu = Label.new()
	_gpu.add_theme_font_size_override("font_size", 12)
	_gpu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_gpu)
	if Graphics.guard:  # D-221 F
		var smooth := CheckButton.new()
		smooth.text = "Keep it smooth (softer picture when slow)"
		smooth.button_pressed = Graphics.guard.enabled()
		smooth.toggled.connect(Graphics.guard.set_enabled)
		box.add_child(smooth)
	if RenderDriver.can_change():
		_driver_choice(box)
	_sfx = _volume_slider(box, "Sound effects", "SFX")
	_amb = _volume_slider(box, "Ambience", "Ambience")
	_music = _volume_slider(box, "Music", "Music")  # D-216 L
	_stats = CheckButton.new()
	_stats.text = "Show performance stats (F3)"
	_stats.toggled.connect(_on_stats_toggled)
	box.add_child(_stats)
	var bob := CheckButton.new()  # D-208
	bob.text = "Camera bob when walking"
	bob.button_pressed = HeadBob.enabled()
	bob.toggled.connect(func(on: bool) -> void: HeadBob.set_enabled(on))
	box.add_child(bob)
	var calm := CheckButton.new()  # D-216 L photosensitivity
	calm.text = "Reduce flashing lights"
	calm.button_pressed = FlashSetting.reduced()
	calm.toggled.connect(func(on: bool) -> void: FlashSetting.set_reduced(on))
	box.add_child(calm)
	var cap_label := Label.new()  # D-221
	cap_label.text = "Dark box behind text"
	box.add_child(cap_label)
	var cap := HSlider.new()
	cap.min_value = 0.0
	cap.max_value = 1.0
	cap.step = 0.05
	cap.value = CaptionBox.strength()
	cap.value_changed.connect(func(v: float) -> void: CaptionBox.set_strength(v, false))
	cap.drag_ended.connect(func(_c: bool) -> void: CaptionBox.set_strength(cap.value))
	box.add_child(cap)
	var keys := Button.new()  # D-208 rebind keys
	keys.text = "Change key bindings..."
	keys.pressed.connect(_open_keys)
	box.add_child(keys)
	if not SessionNote.crash_notes().is_empty():  # D-221 F
		var notes := Button.new()
		notes.text = "Open crash notes..."
		notes.pressed.connect(func() -> void: OS.shell_open(ProjectSettings.globalize_path(SessionNote.DIR)))
		box.add_child(notes)
	var resume := Button.new()
	resume.text = "Back"
	resume.pressed.connect(close)
	box.add_child(resume)
	Graphics.tier_changed.connect(func(_t: String) -> void: _refresh())
	_refresh()
	hide()


func open() -> void:
	_refresh()
	_sfx.set_value_no_signal(Sfx.get_volume("SFX"))
	_amb.set_value_no_signal(Sfx.get_volume("Ambience"))
	_music.set_value_no_signal(Sfx.get_volume("Music"))
	var overlay := get_tree().get_first_node_in_group("debug_overlay")
	_stats.set_pressed_no_signal(overlay != null and bool(overlay.shown))
	move_to_front()  # over the pause menu, which stays up behind it
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	hide()
	Sfx.save_volumes()
	var menu: Control = get_parent().get_node_or_null("Menu")
	var pause := get_tree().get_first_node_in_group("pause_menu") as Control
	if (menu == null or not menu.visible) and not (pause and pause.visible):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh() -> void:
	_graphics.clear()
	_graphics.add_item("Auto (%s)" % Graphics.auto_tier().capitalize())
	for t in ["Low", "Medium", "High"]:
		_graphics.add_item(t)
	_graphics.select(maxi(CHOICES.find(Graphics.choice), 0))
	_gpu.text = "GPU: %s   now: %s" % [Graphics.adapter_name, Graphics.tier.capitalize()]


# D-221 F Vulkan or Direct3D 12, from the next start on.
func _driver_choice(box: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = "Graphics driver"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var pick := OptionButton.new()
	for d: String in RenderDriver.CHOICES:
		pick.add_item(RenderDriver.NAMES[d])
	pick.select(RenderDriver.CHOICES.find(RenderDriver.choice()))
	pick.item_selected.connect(func(i: int) -> void:
		RenderDriver.set_choice(RenderDriver.CHOICES[i])
		label.text = "Graphics driver" if RenderDriver.CHOICES[i] == RenderDriver.used() else "Graphics driver (at the next start)")
	row.add_child(pick)
	box.add_child(row)


func _volume_slider(box: VBoxContainer, text: String, bus: String) -> HSlider:
	var label := Label.new()
	label.text = text
	box.add_child(label)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = Sfx.get_volume(bus)
	s.value_changed.connect(func(v: float) -> void: Sfx.set_volume(bus, v))
	box.add_child(s)
	return s


func _open_keys() -> void:
	var panel := KeybindPanel.new()
	add_child(panel)


func _on_stats_toggled(on: bool) -> void:
	var overlay := get_tree().get_first_node_in_group("debug_overlay")
	if overlay:
		overlay.set_shown(on)


func _on_graphics_selected(index: int) -> void:
	Graphics.set_choice(CHOICES[index])


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		close()
		get_viewport().set_input_as_handled()
		return
	var menu: Control = get_parent().get_node_or_null("Menu")
	if menu == null or not menu.visible or _other_ui_wants_esc():
		return  # in game, Esc belongs to the pause menu
	open()
	get_viewport().set_input_as_handled()


func _other_ui_wants_esc() -> bool:
	for group in ["inventory_ui", "loot_ui", "shop_ui"]:
		var ui := get_tree().get_first_node_in_group(group)
		if ui and ui.visible:
			return true
	var subs := get_tree().get_first_node_in_group("subtitles")
	return subs != null and subs.choosing
