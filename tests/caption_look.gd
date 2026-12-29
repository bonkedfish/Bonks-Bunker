# CaptionLook - D-221 U: the dark boxes behind text, as pictures and numbers (studio.gd job "captions": true, or on its own on the PC).
# Puts the real SubtitleUI and labels fitted by CaptionBox over a bright picture, with short, long and wrapped lines, and checks that
# every box is as big as its text and that captions keep clear of a prompt. Writes caption_<n>.png to the job's "out".
# Depends on: SubtitleUI, CaptionBox, StatusBar.
extends RefCounted


class Prompt:
	extends Label
	func prompt_rects() -> Array[Rect2]:
		return [get_global_rect()]


func run(room: Node3D, _job: Dictionary, out: String) -> void:
	var layer := CanvasLayer.new()
	room.add_child(layer)
	var subs: Control = load("res://scripts/ui/subtitle_ui.gd").new()
	subs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var prompt := Prompt.new()
	prompt.anchor_left = 0.5; prompt.anchor_right = 0.5; prompt.anchor_top = 1.0; prompt.anchor_bottom = 1.0
	prompt.offset_left = -250.0; prompt.offset_right = 250.0; prompt.offset_top = -130.0; prompt.offset_bottom = -60.0
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 28)
	prompt.text = "E  Search Kitchen Cabinet"
	CaptionBox.fit(prompt, 0, false, Vector2i(16, 4))
	prompt.add_to_group("bottom_prompts")
	layer.add_child(prompt)
	layer.add_child(subs)
	var right := Label.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.offset_top = 30.0; right.offset_right = -16.0
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_theme_font_size_override("font_size", 10)
	right.text = "The House Never Bleats\nLook for thrown-away cards by the Slot Hospital\n340 m"
	CaptionBox.fit(right, -1, false, Vector2i(8, 4))
	layer.add_child(right)
	var bar: Control = load("res://scripts/ui/status_bar.gd").new()
	bar.position = Vector2(16, room.get_viewport().get_visible_rect().size.y - 60); bar.size = Vector2(500, 46)
	layer.add_child(bar)
	bar.set_state(84.0, 40, 12, Vector2i(-1, -1), {}, "HUNGRY/THIRSTY - no sprint")
	var said := ["Lou: hm.", "I have seen a goat do this better, and the goat was in the pot.",
		"Listen. The Sandhills used to be the quiet part of the state, and then somebody put a transmitter on an elevator and now every dead thing between here and Grand Island thinks it has an appointment."]
	for i in said.size():
		subs._show_bonk_line("Colin \"McGoat\"" if i > 0 else "Dealer", said[i],
			PackedStringArray() if i < 2 else PackedStringArray(["Who built it?", "I'm not going up there."]), i == 2)
		for f in 30:
			await room.get_tree().process_frame
		await RenderingServer.frame_post_draw
		room.get_viewport().get_texture().get_image().save_png("%s/caption_%d.png" % [out, i])
		var r: Rect2 = subs._root.get_global_rect()
		var p := prompt.get_global_rect()
		print("caption %d: box %s, line width %.0f, prompt %s, clear of it: %s" % [i, r, subs._label.size.x, p, not r.intersects(p)])
	layer.queue_free()
