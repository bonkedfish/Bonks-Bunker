# menu_look — D-195 check: boots Main as a player would (start menu + MenuCinematic), takes three shots of the menu
# over the landmark tour and one of the loading screen, and measures the menu's frame cost.
# Writes tests/_look/menu_look_*.png and tests/_look/menu_look.txt. Depends on: scenes/main.tscn, LoadingScreen.
extends Node

const OUT := "res://tests/_look"
var lines: Array = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	lines.append("cinematic: %s" % [main.get_node_or_null("MenuCinematic") != null])
	var cin := main.get_node_or_null("MenuCinematic")
	var seen := {}
	var t0 := Time.get_ticks_msec()
	while seen.size() < 6 and Time.get_ticks_msec() - t0 < 200000:  # one shot from the middle of each of six landmarks
		await get_tree().create_timer(1.0).timeout
		var at: String = cin.current if cin else ""
		if at == "" or seen.has(at):
			continue
		seen[at] = true
		await get_tree().create_timer(8.0).timeout  # past the fade-in
		_shot("menu_%d" % (seen.size() - 1))
		lines.append("menu_%d = %s" % [seen.size() - 1, at])
		if seen.size() <= 3:
			await _perf("menu %s" % at)
	for i in 3:  # three random models
		var ls := LoadingScreen.new()
		add_child(ls)
		await get_tree().create_timer(2.5).timeout
		_shot("loading_%d" % i)
		if i == 0:
			await _perf("loading")
		ls.queue_free()
	FileAccess.open(OUT + "/menu_look.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	get_tree().quit()


func _shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/menu_look_%s.png" % [OUT, n]))


func _perf(label: String) -> void:
	var rid := get_viewport().get_viewport_rid()
	var gpu := 0.0
	var fr := 0.0
	for i in 60:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		fr += get_process_delta_time() * 1000.0
	lines.append("PERF %s: GPU %.2f ms, frame %.2f ms, %d draw calls, %.0f MB video memory" % [label, gpu / 60.0, fr / 60.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
