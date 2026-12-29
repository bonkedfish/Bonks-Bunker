# BootFlow - D-221: the start as a player sees it: boot screen, start menu, Play, loading screen, in the world; seconds for each and a picture of each
# (tests/_look/boot_flow_*.png). Needs a window (the background loading is off in headless runs). Hands over to scenes/boot.tscn and watches from the tree's root.
# Log: tests/_look/boot_flow.txt. About 1 minute. Depends on: scenes/boot.tscn, Main, SaveStore.
extends Node

var _log := PackedStringArray()
var _t := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	if name != &"Watcher":
		var w := Node.new()
		w.set_script(get_script())
		w.name = "Watcher"
		get_tree().root.add_child.call_deferred(w)
		get_tree().change_scene_to_file.call_deferred("res://scenes/boot.tscn")
		return
	_t = Time.get_ticks_msec()
	await _frames(3)
	_say("boot screen up")
	await _shot("boot")
	while get_tree().current_scene == null or get_tree().current_scene.name != &"Main":
		await get_tree().process_frame
	var main := get_tree().current_scene
	await _frames(3)
	_say("start menu up; landmarks in the background: %s, there already: %s" % [main.get_node("Landmarks").background, main.get_node("Landmarks").is_settled()])
	await _shot("menu")
	if main.has_node("Loading"):  # a first start
		while main.has_node("Loading"):
			await get_tree().process_frame
		_say("first start: shaders made (%d), menu free" % FirstStart.compiled())
		await _shot("menu")
	main.world_picker.choose_new("zz boot flow")
	main._on_singleplayer_pressed()
	_say("Play pressed")
	var shots := 0
	while main.has_node("Loading") and Time.get_ticks_msec() - _t < 300000:
		await get_tree().process_frame
		if shots == 0 and main._load_progress()[0] > 0.3:
			shots = 1
			_say("bar at %.0f %%: %s" % [main._load_progress()[0] * 100.0, main._load_progress()[1]])
			await _shot("loading")
	_say("loading screen gone; player there: %s" % (get_tree().get_first_node_in_group("local_player") != null))
	await _shot("world")
	_say("0 failure(s)" if main.get_node("Landmarks").is_settled() and get_tree().get_first_node_in_group("local_player") else "1 failure(s)")
	SaveStore.delete(main.saves.world_slug)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_look/boot_flow_%s.png" % what)


func _say(s: String) -> void:
	_log.append("%6.1f s  %s" % [(Time.get_ticks_msec() - _t) / 1000.0, s])
	print("FLOW " + _log[-1])
	var f := FileAccess.open("res://tests/_look/boot_flow.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
