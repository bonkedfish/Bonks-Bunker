# CreatorHitch — session 12-11 job 1a: how long one arrow press in the character creator stalls the game, per
# option type. Opens the creator on load-in (offline world), then for each key steps through every option twice
# (first pass = cold, second = what caching gives) and records the time the press itself takes (the synchronous
# rebuild) and the longest frame in the 4 frames after it. Results: tests/_look/creator_hitch.txt -
# per key: cold max / warm max / warm median press ms and the worst following frame; the target is <= 8 ms.
# After: the creator's preload time on open and the background warm-up time are logged first.
# The tag (before / after) comes from tests/_look/creator_hitch_tag.txt ("before done" -> after).
# Depends on: scenes/main.tscn, CharacterCreator (group "name_prompt"), AppearanceRules.
extends Node

const OUT := "res://tests/_look"
const TAG_FILE := "res://tests/_look/creator_hitch_tag.txt"
const KEYS := ["body", "outfit", "skin", "height", "hair", "hair_color", "hat", "extra", "accent"]

var _log := PackedStringArray()


func _ready() -> void:
	var tag := "before"
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.world_picker.choose_new("zz hitch")
	main.menu.play_offline.emit()
	await get_tree().create_timer(6.0).timeout
	var creator: Control = get_tree().get_first_node_in_group("name_prompt")
	_log.append("creator hitch (%s), ms per arrow press" % tag)
	if creator.get("prepare_ms") != null:  # after: the preload on open, then wait for the background warm-up
		var w0 := Time.get_ticks_msec()
		while not bool(creator.get("prepared")) and Time.get_ticks_msec() - w0 < 60000:  # 12-19: spread over frames
			await get_tree().process_frame
		_log.append("worst single prepare frame %d ms; warm-up finished %d ms after the test began waiting" % [int(creator.prepare_ms), Time.get_ticks_msec() - w0])
	var worst := 0.0
	for key: String in KEYS:
		var n: int = AppearanceRules.choices(key, creator.look).size()
		var cold := 0.0
		var warm := PackedFloat32Array()
		var frame_worst := 0.0
		for pass_i in 2:
			for i in n:
				var t0 := Time.get_ticks_usec()
				creator._step(key, 1)
				var ms := (Time.get_ticks_usec() - t0) / 1000.0
				var f_max := 0.0
				for k in 4:
					var f0 := Time.get_ticks_usec()
					await get_tree().process_frame
					f_max = maxf(f_max, (Time.get_ticks_usec() - f0) / 1000.0)
				if pass_i == 0:
					cold = maxf(cold, ms)
				else:
					warm.append(ms)
					frame_worst = maxf(frame_worst, f_max)
		warm.sort()
		var med := warm[warm.size() / 2] if warm.size() > 0 else 0.0
		var wmax := warm[warm.size() - 1] if warm.size() > 0 else 0.0
		worst = maxf(worst, wmax)
		_log.append("%-10s options %2d  cold max %7.1f  warm max %7.1f  warm median %6.1f  worst frame after %6.1f" % [key, n, cold, wmax, med, frame_worst])
	_log.append("worst warm press %.1f ms (target <= 8)" % worst)
	var f := FileAccess.open(OUT + "/creator_hitch_%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	SaveStore.delete(main.saves.world_slug)
	get_tree().quit()
