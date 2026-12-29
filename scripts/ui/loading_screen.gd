# LoadingScreen — D-195 a Fallout 4 style loading screen: black, one model from the prop catalog turning slowly under
# a soft key light (its own little 3D world in a SubViewport), colour muted, a tip at the bottom, a spinner bottom
# right, a thin bar with what is being loaded (D-221); on a first start it says that shaders are being made. The mouse turns (drag) and zooms (wheel) the model. show_until(done) keeps it up at least min_s and until
# done() is true (or max_s), then fades out and frees itself. Tuning + models + tips: data/art/loading_screen.json.
# Depends on: DataLoader, PropFit (catalog).
class_name LoadingScreen
extends CanvasLayer

const SHADER := """
shader_type canvas_item;
uniform float saturation = 0.35;
uniform vec3 tint = vec3(0.93, 1.0, 0.88);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(vec3(g), c.rgb, saturation) * tint;
	float v = smoothstep(0.95, 0.35, distance(UV, vec2(0.5)));  // vignette
	COLOR = vec4(col * v, 1.0);
}
"""

var _cfg: Dictionary = {}
var _root := Control.new()
var _vp := SubViewport.new()
var _pivot := Node3D.new()
var _cam := Camera3D.new()
var _tip := Label.new()
var _spin := Control.new()
var _yaw := 0.0
var _pitch := -0.15
var _dist := 1.0
var _base_dist := 1.0
var _drag := false
var _t := 0.0
var _bounds_root: Node = null
var fading := false
var _done := Callable()
var progress := Callable()  # D-221 -> [0..1, what is being loaded]; a thin bar and a line under the tip
var _bar := ColorRect.new()
var _what := Label.new()
var _shown := 0.0


func _ready() -> void:
	add_to_group("loading_screen")  # the character creator works faster while this hides it (D-204)
	layer = 50
	_cfg = DataLoader.load_json("res://data/art/loading_screen.json")
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHADER
	mat.set_shader_parameter("saturation", float(_cfg.get("saturation", 0.35)))
	var tn: Array = _cfg.get("tint", [0.93, 1.0, 0.88])
	mat.set_shader_parameter("tint", Vector3(tn[0], tn[1], tn[2]))
	box.material = mat
	_root.add_child(box)
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(_vp)
	_build_stage()
	_tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_tip.offset_top = -120
	_tip.offset_bottom = -60
	_tip.offset_left = -520
	_tip.offset_right = 520
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_theme_font_size_override("font_size", 20)
	_tip.add_theme_color_override("font_color", Color(0.86, 0.9, 0.82))
	var tips: Array = _cfg.get("tips", [])
	_tip.text = str(tips.pick_random()) if not tips.is_empty() else ""
	var plate := Panel.new()  # the dark band behind the tip
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.border_color = Color(0.86, 0.9, 0.82, 0.35)
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	plate.add_theme_stylebox_override("panel", sb)
	plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	plate.offset_top = -130
	plate.offset_bottom = -50
	plate.offset_left = -560
	plate.offset_right = 560
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(plate)
	_root.add_child(_tip)
	_spin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_spin.offset_left = -90
	_spin.offset_top = -90
	_spin.offset_right = -40
	_spin.offset_bottom = -40
	_spin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spin.draw.connect(_draw_spinner)
	_root.add_child(_spin)
	_what.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_what.offset_left = -300
	_what.offset_right = 300
	_what.offset_top = -44
	_what.offset_bottom = -22
	_what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_what.add_theme_font_size_override("font_size", 14)
	_what.add_theme_color_override("font_color", Color(0.86, 0.9, 0.82, 0.7))
	_root.add_child(_what)
	_bar.color = Color(0.86, 0.9, 0.82, 0.8)
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bar.anchor_left = 0.5
	_bar.anchor_right = 0.5
	_bar.offset_top = -48
	_bar.offset_bottom = -46
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar)
	_root.gui_input.connect(_on_input)


# Keeps the screen up until done() is true (at least min_s, at most max_s), then fades out and frees itself.
# Called again before that: it stays up for the new reason instead (D-221: Play pressed while the first start is still at it).
func show_until(done: Callable) -> void:
	var running := _done.is_valid()
	_done = done
	if running:
		return
	var t0 := Time.get_ticks_msec()
	while is_inside_tree():
		var s := (Time.get_ticks_msec() - t0) / 1000.0
		if s >= float(_cfg.get("max_s", 25.0)) or (s >= float(_cfg.get("min_s", 3.0)) and _done.call()):
			break
		await get_tree().process_frame
	fading = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, float(_cfg.get("fade_s", 0.6)))
	await tw.finished
	queue_free()


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.015, 0.016, 0.014)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.12, 0.13, 0.12)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_vp.add_child(env)
	var key := DirectionalLight3D.new()  # soft key from above-front-left, rim from behind
	key.rotation_degrees = Vector3(-40, -35, 0)
	key.light_energy = 1.6
	key.shadow_enabled = true
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.9
	rim.light_color = Color(0.85, 0.95, 1.0)
	_vp.add_child(rim)
	_vp.add_child(_pivot)
	_cam.fov = 35.0
	_vp.add_child(_cam)
	var cat := PropFit.catalog()
	var ids: Array = (_cfg.get("models", []) as Array).filter(func(i: String) -> bool: return cat.has(i))
	if ids.is_empty():
		return
	var m: Dictionary = cat[ids.pick_random()]
	var ps := load(str(m.path)) as PackedScene
	if ps == null:
		return
	var model := ps.instantiate() as Node3D
	_bounds_root = model
	var box := _bounds(model, Transform3D.IDENTITY)  # measured, not the catalog's: catalogs place the centre differently
	var size := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var sc := 1.0 / maxf(size, 0.01)  # every model shown at the same size: about one unit across
	model.scale = Vector3.ONE * sc
	model.position = -box.get_center() * sc
	_pivot.add_child(model)
	_base_dist = 2.7
	_dist = _base_dist


# The model's mesh bounds in its own space (before it is added to the tree).
func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var here := xf * (n as Node3D).transform if n is Node3D and n != _bounds_root else xf
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = here * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		var cb := _bounds(c, here)
		if cb.size != Vector3.ZERO:
			out = cb if first else out.merge(cb)
			first = false
	return out


func _process(delta: float) -> void:
	_t += delta
	if not _drag:
		_yaw += deg_to_rad(float(_cfg.get("spin_deg_s", 12.0))) * delta
	_pivot.rotation = Vector3(0, _yaw, 0)
	_cam.position = Vector3(0, -sin(_pitch), cos(_pitch)) * _dist
	_cam.look_at(Vector3.ZERO)
	_spin.queue_redraw()
	if progress.is_valid():
		var p: Array = progress.call()
		_shown = maxf(_shown, lerpf(_shown, float(p[0]), minf(1.0, delta * 6.0)))  # never backwards
		_bar.offset_left = -560.0
		_bar.offset_right = -560.0 + 1120.0 * _shown
		_what.text = str(p[1])
	if FirstStart.needed():
		_tip.text = FirstStart.TEXT
		if not FirstStart.calm():
			_what.text = "Preparing shaders: %d so far" % FirstStart.compiled()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			_drag = b.pressed
		elif b.button_index == MOUSE_BUTTON_WHEEL_UP and b.pressed:
			_dist = maxf(_base_dist * 0.55, _dist * 0.92)
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN and b.pressed:
			_dist = minf(_base_dist * 1.6, _dist * 1.08)
	elif e is InputEventMouseMotion and _drag:
		var m := e as InputEventMouseMotion
		_yaw += m.relative.x * 0.01
		_pitch = clampf(_pitch - m.relative.y * 0.006, -1.2, 0.9)


func _draw_spinner() -> void:
	var c := _spin.size * 0.5
	var r := minf(c.x, c.y) - 3.0
	_spin.draw_arc(c, r, 0.0, TAU, 48, Color(0.86, 0.9, 0.82, 0.15), 3.0, true)
	_spin.draw_arc(c, r, _t * 4.0, _t * 4.0 + 1.6, 24, Color(0.86, 0.9, 0.82, 0.9), 3.0, true)
