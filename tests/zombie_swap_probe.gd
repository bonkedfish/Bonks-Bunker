# ZombieSwapProbe - how long each zombie / enemy type takes to put its model on: loading the file, building it the first
# time, and building it again, after CharacterAnimator.warm_clips made them ready (D-213; 190 ms without it). Result: tests/_look/zombie_swap.txt. Depends on: EnemyDB, Zombie.pick_model, CharacterAnimator.
extends Node3D

const ZombieBody := preload("res://scripts/ai/zombie.gd")
var _log := PackedStringArray()


func _ready() -> void:
	var defs: Dictionary = DataLoader.load_json("res://data/enemies/enemies.json")
	var seen := {}
	for id: String in defs.get("enemies", defs):
		var def := EnemyDB.get_enemy(id)
		if def.is_empty():
			continue
		for seed_n in 24:
			var m: String = ZombieBody.pick_model(def, seed_n)
			if m != "":
				seen[m] = id
	var w := Time.get_ticks_msec()
	CharacterAnimator.warm_clips(seen.keys(), true)
	var longest := 0.0
	while CharacterAnimator.warming():
		await get_tree().process_frame
		longest = maxf(longest, get_process_delta_time() * 1000.0)
	_log.append("warm-up took %d ms on its thread, longest frame meanwhile %.1f ms" % [Time.get_ticks_msec() - w, longest])
	for m: String in seen:
		var d := CharacterAnimator.model_def(m)
		var v0 := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
		var t := Time.get_ticks_usec()
		var ps: Resource = load(str(d.path)) if d.has("path") else null
		var t_load := Time.get_ticks_usec() - t
		var a := CharacterAnimator.new()
		add_child(a)
		t = Time.get_ticks_usec()
		a.set_model(m)
		var t_first := Time.get_ticks_usec() - t
		await get_tree().process_frame
		var b := CharacterAnimator.new()
		add_child(b)
		t = Time.get_ticks_usec()
		b.set_model(m)
		var t_again := Time.get_ticks_usec() - t
		_log.append("%-26s %-20s load %6.1f ms, first build %6.1f ms, again %5.1f ms, video +%.0f MB" % [m, seen[m], t_load / 1000.0,
			t_first / 1000.0, t_again / 1000.0, (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) - v0) / 1048576.0])
		a.queue_free()
		b.queue_free()
		await get_tree().process_frame
		ps = null
	var f := FileAccess.open("res://tests/_look/zombie_swap.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	CharacterAnimator.release_caches()
	get_tree().quit()
