# QuickQuitTest - D-213: the game must close (and swap Main, as "back to menu" does) at any moment while CharacterAnimator
# is still fitting clips in the background. Opens Main and frees it again after 0..N frames, 14 times, then quits.
# "off" in tests/_look/quick_quit_in.txt: the same with no warm-up at all, to compare. Result: tests/_look/quick_quit.txt ("0 failure(s)"; a hang leaves "round n" as the last line). Depends on: scenes/main.tscn.
extends Node

const WAITS := [0, 1, 2, 3, 5, 8, 12, 20, 30, 45, 60, 90, 150, 240]


func _ready() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var off := FileAccess.get_file_as_string("res://tests/_look/quick_quit_in.txt").strip_edges() == "off"
	var text := "warm-up %s\n" % ("OFF" if off else "on")
	for i in WAITS.size():
		text += "round %d: Main for %d frames\n" % [i, WAITS[i]]
		_write(text)
		CharacterAnimator._warm_running = off  # true = "already running": nothing starts
		var main := scene.instantiate()
		add_child(main)
		for f: int in WAITS[i]:
			await get_tree().process_frame
		text += "  frames done, warming %s, task %d\n" % [CharacterAnimator.warming(), CharacterAnimator._warm_task]
		_write(text)
		var body := CharacterAnimator.new()  # the main thread needs the same files at the same moment
		add_child(body)
		body.set_model(["mx_parasite", "raider_boss", "mx_warrok", "suit_handler"][i % 4])
		body.queue_free()
		text += "  body built\n"
		_write(text)
		CharacterAnimator._warm_gen += 1
		CharacterAnimator._warm_queue.clear()
		CharacterAnimator._warm_clean()
		text += "  worker ended\n"
		_write(text)
		var t := Time.get_ticks_msec()
		main.free()
		text += "  closed in %d ms\n" % (Time.get_ticks_msec() - t)
	_write(text + "0 failure(s)")
	add_child(scene.instantiate())
	await get_tree().process_frame
	get_tree().quit()


func _write(t: String) -> void:
	var f := FileAccess.open("res://tests/_look/quick_quit.txt", FileAccess.WRITE)
	f.store_string(t)
	f.close()
