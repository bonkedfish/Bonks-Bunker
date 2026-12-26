# BroadcastShow - D-219 what every peer sees and hears of a broadcast that has to be defended (QuestWaves "broadcast"): a bar at the top of
# the screen, the mast's voice, a lamp on top of it that turns red while the signal is jammed. Presentation only; goes away by itself.
# Depends on: assets/audio/broadcast_loop, HUD (group "hud", the bar hangs on it).
class_name BroadcastShow
extends Node3D

const STREAM := "res://assets/audio/broadcast_loop/broadcast_loop_0.ogg"
const SEEN_M := 160.0
const GONE_S := 2.5  # no news for this long: over

var share := -1.0
var jammed := false
var _age := 99.0
var _box: Control
var _fill: ColorRect
var _text: Label
var _voice: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _bulb: MeshInstance3D
var _mat: StandardMaterial3D
var _place := Vector3.ZERO
var _shown := 0.0


func _ready() -> void:
	top_level = true
	_voice = AudioStreamPlayer3D.new()
	if ResourceLoader.exists(STREAM):
		var s := load(STREAM) as AudioStreamOggVorbis
		s.loop = true
		_voice.stream = s
	_voice.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	_voice.max_distance = 140.0
	_voice.unit_size = 16.0
	_voice.volume_db = -4.0
	add_child(_voice)
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 26.0
	_lamp.shadow_enabled = false
	add_child(_lamp)
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	_mat.emission_energy_multiplier = 6.0
	var ball := SphereMesh.new()
	ball.radius = 0.14
	ball.height = 0.28
	ball.radial_segments = 12
	ball.rings = 6
	ball.material = _mat
	_bulb = MeshInstance3D.new()
	_bulb.mesh = ball
	add_child(_bulb)
	_show_all(false)


# The latest news: share 0..1 (< 0 = over), the mast's top and the place to hold.
func step(new_share: float, jam: bool, mast: Vector3, place: Vector3) -> void:
	share = new_share
	jammed = jam
	_age = 0.0 if new_share >= 0.0 else 99.0
	if mast != Vector3.INF:
		global_position = mast
	_place = place
	set_process(true)


func _process(delta: float) -> void:
	_age += delta
	var me := get_tree().get_first_node_in_group("local_player") as Node3D
	var on := _age < GONE_S and me != null and _place != Vector3.INF and me.global_position.distance_to(_place) < SEEN_M
	_show_all(on)
	if not on:
		if _age >= GONE_S:
			set_process(false)
		return
	if _voice.stream and not _voice.playing:
		_voice.play()
	_voice.pitch_scale = 0.55 if jammed else 1.0
	var t := Time.get_ticks_msec() * 0.001
	var c := Color(1.0, 0.16, 0.08) if jammed else Color(0.45, 0.8, 1.0)
	var beat := 0.35 + 0.65 * absf(sin(t * (5.0 if jammed else 2.2)))
	_lamp.light_color = c
	_lamp.light_energy = 3.0 * beat
	_mat.albedo_color = c
	_mat.emission = c * beat
	_shown = lerpf(_shown, share, minf(delta * 3.0, 1.0))
	if _box:
		_fill.size.x = 356.0 * _shown
		_fill.color = Color(0.85, 0.2, 0.12) if jammed else Color(0.42, 0.78, 0.95)
		_text.text = "SIGNAL JAMMED  -  clear the cable box" if jammed else ("WARMING UP" if share <= 0.0 else "ON THE AIR   %d%%" % int(share * 100.0))


func _show_all(on: bool) -> void:
	_lamp.visible = on
	_bulb.visible = on
	if not on and _voice.playing:
		_voice.stop()
	if on and _box == null:
		_make_bar()
	if _box:
		_box.visible = on


func _make_bar() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	_box = Control.new()
	_box.name = "BroadcastBar"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_box)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	var back := ColorRect.new()
	back.color = Color(0.0, 0.0, 0.0, 0.6)
	back.position = Vector2(-180, 92)
	back.size = Vector2(360, 14)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(back)
	_fill = ColorRect.new()
	_fill.position = Vector2(2, 2)
	_fill.size = Vector2(0, 10)
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_fill)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 17)
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.add_theme_constant_override("outline_size", 5)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.position = Vector2(-180, 108)
	_text.size = Vector2(360, 26)
	_box.add_child(_text)
