# FirstBodyBench - D-216: what the first and the second body of a model cost on the main thread after CharacterAnimator.warm_clips
# prepared it, and where. Result tests/_look/first_body.txt. Depends on: CharacterAnimator.
extends Node

const IDS := ["mx_dancer_1", "mx_dancer_2", "mx_dancer_3", "cas_guest_1", "cas_guest_4", "cas_dealer_m", "cas_server_f", "cas_dj"]
const EVENT_IDS := ["ev_wren", "ev_gus", "ev_skyler", "ev_drunk", "ev_tourist", "ev_driver"]  # every second one with AheadLoader


func _ready() -> void:
	var out := PackedStringArray()
	CharacterAnimator.warm_clips(IDS, true)
	await get_tree().process_frame
	while CharacterAnimator.warming():
		await get_tree().process_frame
	for i in 10:
		await get_tree().process_frame
	CharacterAnimator.warm_clips(EVENT_IDS, false)
	await get_tree().process_frame
	while CharacterAnimator.warming():
		await get_tree().process_frame
	for id: String in IDS + EVENT_IDS:
		var files: AheadLoader = null
		if id in ["ev_gus", "ev_drunk", "ev_driver"]:
			files = AheadLoader.new(CharacterAnimator.files_of(id))
			while not files.is_ready():
				await get_tree().process_frame
		if CharacterAnimator.model_def(id).is_empty():
			out.append("%s: no such model" % id)
			continue
		var ms := []
		for n in 2:
			var a := CharacterAnimator.new()
			add_child(a)
			var t := Time.get_ticks_usec()
			a.set_model(id)
			ms.append((Time.get_ticks_usec() - t) / 1000.0)
			await get_tree().process_frame
		out.append("%s: first %.0f ms, second %.0f ms, warm %s" % [id, ms[0], ms[1], CharacterAnimator._warm_scenes.has(id)])
	var f := FileAccess.open("res://tests/_look/first_body.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	print("BENCH\n", "\n".join(out))
	get_tree().quit()
