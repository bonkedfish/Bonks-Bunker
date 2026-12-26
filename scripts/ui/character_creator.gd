# CharacterCreator — "Your survivor" (D-096), opened by the host on the owner's screen every time they load into a
# world (Player.ask_name), filled in with the character's name and look. Left: a turntable preview of the look
# (its own small 3D world in a SubViewport, idle animation, drag to spin). Right: the name, and < > pickers for
# body, outfit, skin, height, hair, hair colour, hat, extra and accent colour (MakeHuman bodies, D-131), Randomize
# and Play.
# Play (or Enter in the name field) sends both to the host (Player.submit_look), which cleans and saves them. A
# blank name keeps it open. Esc can't skip it. Builds its controls in code; added under $UI by Main as "Creator".
# Group "name_prompt" (tests call submit("Name")). Depends on: AppearanceRules, CharacterAnimator, NameTag.
extends Control

const NameTag := preload("res://scripts/player/name_tag.gd")
const ROWS := [["body", "Body"], ["outfit", "Outfit"], ["skin", "Skin"], ["height", "Height"], ["hair", "Hair"],
	["hair_color", "Hair colour"], ["hat", "Hat"], ["extra", "Extra"], ["accent", "Hat / extra colour"]]
const SPIN_SPEED := 0.6

var look: Dictionary = {}

var _player: Node
var _field: LineEdit
var _values: Dictionary = {}  # key -> Label
var _swatches: Dictionary = {}  # key -> ColorRect
var _viewport: SubViewport
var _pivot: Node3D
var _preview: CharacterAnimator
var _warm_task := -2  # session 12-11: -2 = not prepared yet, -1 = started (12-12: on the main thread, a body a frame)
var prepare_ms := 0  # the longest single frame of _prepare so far (tests)
var prepared := false  # every body built + the shown body's fits warmed (the loading screen waits for this; tests too)
var bodies_built := false  # every body x outfit made
var fit_ms := 0  # the longest single warm fit (tests)
var _tried_body := false
var _last_press := 0
var _dragging := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("name_prompt")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.04, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	center.add_child(row)
	row.add_child(_build_preview())
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	row.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := Label.new()
	title.text = "YOUR SURVIVOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	box.add_child(title)
	var note := Label.new()
	note.text = "Saved with this world. Other players see your look and the name over your head."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	box.add_child(note)
	_field = LineEdit.new()
	_field.placeholder_text = "Name"
	_field.max_length = int(NameTag.load_tuning().get("max_length", 20))
	_field.custom_minimum_size = Vector2(0, 34)
	_field.text_submitted.connect(func(_t: String) -> void: submit())
	box.add_child(_field)
	for r: Array in ROWS:
		box.add_child(_picker(str(r[0]), str(r[1])))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	var rand := Button.new()
	rand.text = "Randomize"
	rand.custom_minimum_size = Vector2(0, 36)
	rand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rand.pressed.connect(func() -> void: _set_look(AppearanceRules.random_look(_rng)))
	buttons.add_child(rand)
	var play := Button.new()
	play.text = "Play"
	play.custom_minimum_size = Vector2(0, 36)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.pressed.connect(submit)
	buttons.add_child(play)
	hide()


func _build_preview() -> Control:
	var frame := SubViewportContainer.new()
	frame.custom_minimum_size = Vector2(340, 520)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.gui_input.connect(_on_preview_input)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	frame.add_child(_viewport)
	var env := WorldEnvironment.new()  # D-168: daylight-like (sky ambient, filmic, key + cool fill + rim), not flat
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.95, 0.88)
	_viewport.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -60, 0)
	fill.light_energy = 0.35
	fill.light_color = Color(0.75, 0.82, 1.0)
	_viewport.add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 170, 0)
	rim.light_energy = 0.6
	_viewport.add_child(rim)
	var cam := Camera3D.new()
	var eye := Vector3(0, 1.05, 3.1)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.95, 0) - eye), eye)  # look_at needs the tree; this doesn't
	cam.fov = 38.0
	_viewport.add_child(cam)
	_pivot = Node3D.new()
	_pivot.rotation.y = PI  # face the camera to start with (models face -Z)
	_viewport.add_child(_pivot)
	_preview = CharacterAnimator.new()
	_preview.keep_models = true  # session 12-11: arrow presses swap only what changed
	_pivot.add_child(_preview)
	return frame


func _picker(key: String, title: String) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	var name_label := Label.new()
	name_label.text = title
	name_label.custom_minimum_size = Vector2(140, 0)
	line.add_child(name_label)
	var left := Button.new()
	left.text = "<"
	left.custom_minimum_size = Vector2(32, 28)
	left.pressed.connect(func() -> void: _step(key, -1))
	line.add_child(left)
	if AppearanceRules.COLOR_KEYS.has(key):
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(28, 24)
		line.add_child(sw)
		_swatches[key] = sw
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(value)
	_values[key] = value
	var right := Button.new()
	right.text = ">"
	right.custom_minimum_size = Vector2(32, 28)
	right.pressed.connect(func() -> void: _step(key, 1))
	line.add_child(right)
	return line


func open(player: Node, char_name := "", start_look := {}) -> void:
	_player = player
	_field.text = char_name
	_set_look(AppearanceRules.sanitize(start_look) if not start_look.is_empty() else AppearanceRules.random_look(_rng))
	_prepare()
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_field.grab_focus()


# Sends the name + look (tests call this with a name). A blank name keeps the creator open.
func submit(typed := "") -> void:
	var t := (typed if typed != "" else _field.text).strip_edges()
	if t == "" or not is_instance_valid(_player):
		return
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_player.submit_look.rpc_id(1, t, look)


func _step(key: String, dir: int) -> void:
	_last_press = Time.get_ticks_msec()
	if key == "body" or key == "outfit":
		_tried_body = true  # D-204: now warm the other bodies' fits (_prepare)
	var opts := AppearanceRules.choices(key, look)
	var i := opts.find(look[key])
	var next := look.duplicate()
	next[key] = opts[posmod(i + dir, opts.size())]
	_set_look(next)


func _set_look(new_look: Dictionary) -> void:
	look = AppearanceRules.sanitize(new_look)
	for key: String in _values:
		(_values[key] as Label).text = AppearanceRules.label(key, look[key]) if not AppearanceRules.COLOR_KEYS.has(key) else ""
		if _swatches.has(key):
			(_swatches[key] as ColorRect).color = AppearanceRules.color_of(key, int(look[key]))
	_preview.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))


func _process(delta: float) -> void:
	if not visible:
		return
	if not _dragging:
		_pivot.rotation.y += SPIN_SPEED * delta
	_preview.update(delta, false, false, 100.0, false, false)


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
	elif event is InputEventMouseMotion and _dragging:
		_pivot.rotation.y += (event as InputEventMouseMotion).relative.x * 0.01


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()  # no pause menu over the creator


# Session 12-11: everything an arrow press can ask for, made once when the creator first opens - every body x
# outfit built and kept (the preview swaps between them), the hair sources read, and the hair / hat / extra fits
# computed. 12-12: no longer on a worker thread - it held CharacterFit.mutex while loading hat / goggle models, and a
# player being dressed on the main thread meanwhile waited on that mutex: joining clients froze for seconds or for
# good (D-186). 12-19: spread over frames - one body a frame (the preview put straight back to the current look in
# the same frame, so nothing flickers), then the fits a dress at a time in a 4 ms budget - and only while the creator
# is open (it opens under the loading screen, where building it all at once froze the screen for ~5 s; the loading
# screen now stays up until the bodies are built and - D-204 - the shown body's fits warmed, so the creator spins
# smoothly; other bodies' fits wait until the player tries another body).
func _prepare() -> void:
	if _warm_task != -2:
		return
	_warm_task = -1
	var start: Dictionary = look.duplicate()
	prepare_ms = 0
	var looks: Array = []
	for b: Variant in AppearanceRules.choices("body", start):
		var l: Dictionary = start.duplicate()
		l.body = b
		for o: Variant in AppearanceRules.choices("outfit", l):
			l.outfit = o
			looks.append(l.duplicate())
	for l: Dictionary in looks:
		await get_tree().process_frame
		if not visible:
			return
		var t0 := Time.get_ticks_msec()
		_preview.set_model(AppearanceRules.model_of(l), false, AppearanceRules.dress(l))
		_set_look(look)  # back to what is on show (a kept body: a cheap swap)
		prepare_ms = maxi(prepare_ms, Time.get_ticks_msec() - t0)  # tests: the worst single frame
	bodies_built = true
	var dresses: Array = []
	for h: Variant in AppearanceRules.choices("hair", start):
		for k: String in ["hat", "extra"]:
			for v: Variant in AppearanceRules.choices(k, start):
				var l: Dictionary = start.duplicate()
				l.hair = h
				l[k] = v
				dresses.append(AppearanceRules.dress(l))
	await get_tree().process_frame
	if not visible:
		return
	_preview.load_parts(dresses)
	# D-204: the body on show first, behind the loading screen (the loading screen waits for this much: `prepared`);
	# the other bodies' fits only once the player tries another body - warming all eight added ~5 s to every load-in.
	var t := Time.get_ticks_usec()
	var m0: Node3D = _preview._model
	for d: Dictionary in dresses:
		var budget := 30000 if get_tree().get_first_node_in_group("loading_screen") else 4000
		if Time.get_ticks_usec() - t > budget:
			await get_tree().process_frame
			t = Time.get_ticks_usec()
		if not visible or not is_instance_valid(m0):
			return
		var f0 := Time.get_ticks_msec()
		CharacterAnimator.warm_fits(m0, [d])
		fit_ms = maxi(fit_ms, Time.get_ticks_msec() - f0)
	prepared = true
	while visible and not _tried_body:
		await get_tree().process_frame
	for m: Node3D in _preview.kept_models():
		for d: Dictionary in dresses:
			# a single fit can take 250 ms: only while the player isn't pressing anything (idle 1.5 s)
			while visible and (Time.get_ticks_usec() - t > 4000 or Time.get_ticks_msec() - _last_press < 1500):
				await get_tree().process_frame
				t = Time.get_ticks_usec()
			if not visible or not is_instance_valid(m):
				return
			CharacterAnimator.warm_fits(m, [d])
