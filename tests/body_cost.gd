# BodyCost - D-227: what putting a person's body together costs: for every model of the enemies, vendors and residents the first body of its kind and the third one, each
# in one frame, main thread only (files and clips are prepared before, as in the game). Runs --headless (sums only) or in a window (with the graphics card's part).
# Args: --only=<words in model ids, with commas>, --limit=<ms, default 8>. Result: tests/_look/body_cost.txt, last line "N failure(s)" = later bodies over the limit
# + files that LookFiles did not know of.
# Depends on: CharacterAnimator, LookFiles, ZombieLook, RideCost.cpu_ms.
extends Node3D

const RideCost := preload("res://tests/ride_cost.gd")


func _ready() -> void:
	var only := PackedStringArray()
	var limit := 8.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.get_slice("=", 1).split(",")
		elif a.begins_with("--limit="):
			limit = float(a.get_slice("=", 1))
	var ids := {}
	for e: String in EnemyDB.all_ids():
		for m: String in EnemyDB.get_enemy(e).get("models", []):
			ids[m] = true
	for f in DirAccess.get_files_at("res://data/npcs"):
		var m := str(DataLoader.load_json("res://data/npcs/" + f).get("model", ""))
		if m != "":
			ids[m] = true
	LookFiles.late.clear()
	var log := PackedStringArray(["first  third  add   model"])
	var bad := 0
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.5, 6)
	for id: String in ids:
		if not only.is_empty() and not Array(only).any(func(w: String) -> bool: return id.contains(w)):
			continue
		CharacterAnimator.warm_clips([id], false)
		CharacterAnimator.warm_next(id)
		LookFiles.prepare(id)
		var t0 := Time.get_ticks_msec()
		while (not CharacterAnimator.is_warm(id) or not LookFiles.is_ready(id)) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		var took := []
		var bodies := []
		for i in 3:
			var a := CharacterAnimator.new()
			add_child(a)
			a.position.x = i
			var t := RideCost.cpu_ms()
			a.set_model(id)
			if str(CharacterAnimator.model_def(id).get("anim_set", "")) == "mixamo_zombie":
				ZombieLook.dress(a)
			a.set_weapon_slot(0)
			took.append(RideCost.cpu_ms() - t)
			bodies.append(a)
			for k in 3:
				await get_tree().process_frame
		log.append("%5.1f  %5.1f   %s%s" % [took[0], took[2], id, "" if CharacterAnimator.is_warm(id) else "  (not prepared in time)"])
		bad += 1 if float(took[2]) > limit else 0
		for a: Node in bodies:
			a.queue_free()
		await get_tree().process_frame
	for l in LookFiles.late:
		log.append("read on the spot  " + l)
	log.append("%d failure(s)" % (bad + LookFiles.late.size()))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/body_cost.txt", FileAccess.WRITE).store_string("\n".join(log))
	print("\n".join(log))
	CharacterAnimator.release_caches()
	get_tree().quit()
