# Boot - D-221: the first scene of the game: a black screen with the title and a bar, up as soon as the window is, while scenes/main.tscn with
# everything it needs is read in the background (it used to be a dead window for that long). Then Main takes its place. With command line arguments (release checks)
# Main is loaded at once. Depends on: scenes/main.tscn, FirstStart, Graphics.
extends Control

const MAIN := "res://scenes/main.tscn"

var _asked := false
var _shown := 0.0
var _bar := ColorRect.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "BONK'S BUNKER"
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.86, 0.9, 0.82))
	add_child(title)
	_bar.color = Color(0.86, 0.9, 0.82, 0.8)
	_bar.anchor_left = 0.5
	_bar.anchor_right = 0.5
	_bar.anchor_top = 0.5
	_bar.anchor_bottom = 0.5
	_bar.offset_top = 44
	_bar.offset_bottom = 46
	_bar.offset_left = -200
	_bar.offset_right = -200
	add_child(_bar)
	if FirstStart.needed():  # this picture also stays up while the first frame of the game is being prepared
		var note := Label.new()
		note.text = FirstStart.TEXT
		note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		note.offset_top = 180
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 16)
		note.add_theme_color_override("font_color", Color(0.86, 0.9, 0.82, 0.8))
		add_child(note)
	if not OS.get_cmdline_user_args().is_empty():
		set_process(false)
		_go.call_deferred(load(MAIN))


# One after the other: first the shaders (Graphics, with their own count on the screen), then the game's files. Both at once locked each other up in
# the exported game (D-221): the loader's threads wait for the renderer, which waits for them.
func _process(delta: float) -> void:
	if Graphics.warming():
		return
	if not _asked:
		_asked = true
		if ResourceLoader.load_threaded_request(MAIN, "PackedScene") != OK:
			set_process(false)
			_go(load(MAIN))
		return
	var part: Array = []
	var st := ResourceLoader.load_threaded_get_status(MAIN, part)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_shown = maxf(_shown, lerpf(_shown, float(part[0]) * 0.9, minf(1.0, delta * 5.0)))
		_bar.offset_right = -200.0 + 400.0 * _shown
		return
	set_process(false)
	_bar.offset_right = 160.0
	await get_tree().process_frame
	print("Boot: game files read %.1f s after the start, %d MB in memory" % [Time.get_ticks_msec() / 1000.0, OS.get_static_memory_usage() / 1048576])
	_go(ResourceLoader.load_threaded_get(MAIN) if st == ResourceLoader.THREAD_LOAD_LOADED else load(MAIN))


func _go(main: PackedScene) -> void:
	get_tree().change_scene_to_packed(main)
