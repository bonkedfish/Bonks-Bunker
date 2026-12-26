# D211Look - D-211: captions, map icons and your own body in the character creator's look. Checks a caption never
# overlaps the prompt / panel under it (nothing, the E prompt, the disc golf bag, a casino table), every place has an
# icon, and shoots the full map and the body looking down (standing, walking, sprinting, longboard, bare hands).
# Results: tests/_look/d211_look.txt, shots d211_*.png. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var me: Node
var _hold := Callable()


func _process(_d: float) -> void:
	if _hold.is_valid():
		_hold.call()


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz d211 look", "d211_look")
	b.hour(13.0)
	me = b.me
	me.net_look = AppearanceRules.default_look()
	var lm := get_tree().root.find_child("cope_stadium", true, false) as Node3D
	var home: Vector3 = lm.global_transform * Vector3(0, 0.0, -110)
	await b.go(home + Vector3.UP * 150.0)
	home.y = b.ground_y(home) + 1.0
	await b.go(home)
	me.camera.make_current()
	await _wait(1.5)
	await _bodies(home)
	await _captions()
	await _map()
	_aim(-60.0)
	await b.perf("own body on")
	_hold = func() -> void: me.body.visible = false
	await b.perf("own body off")
	_hold = Callable()
	b.finish("d211_look.txt")


func _bodies(home: Vector3) -> void:
	await _snap("stand_down", -75.0, 0.6)
	for mode: String in ["walk", "sprint"]:
		me.global_position = home
		Input.action_press("move_forward")
		if mode == "sprint":
			Input.action_press("sprint")
		await _snap(mode + "_down", -70.0, 1.6)
		await _snap(mode + "_ahead", -5.0, 0.4)
		Input.action_release("move_forward")
		Input.action_release("sprint")
		await _wait(0.6)
	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	me.global_position = home
	me.inventory.host_add("meepo", 1)
	me.meepo.net_riding = true
	Input.action_press("move_forward")
	await _snap("board_down", -70.0, 1.0)
	await _snap("board_ahead", -45.0, 0.3)
	Input.action_release("move_forward")
	await _wait(1.5)
	await _snap("board_still", -75.0, 0.5)
	b.lines.append("board: gun arms shown %s, body arms hidden %s, yaw %.0f deg (draw calls %d)" % [str(me.viewmodel.shows_arms()),
		str(me.body.hide_arms), rad_to_deg(me.body.rotation.y), dc])
	b.check(not me.body.hide_arms, "on the board your own arms show")
	var cam := Camera3D.new()  # what the others see: the same body and board from outside
	add_child(cam)
	cam.global_position = me.global_position + me.global_basis * Vector3(1.8, 1.3, -2.2)
	cam.look_at(me.global_position + Vector3.UP * 0.9)
	cam.make_current()
	_hold = func() -> void:
		me.body.visible = true
		me.body.hide_head = false
		me.body.update(0.016, false, false, 100.0, false, false)
	await _wait(0.5)
	await _save("board_outside")
	_hold = Callable()
	me.meepo.net_riding = false
	me.camera.make_current()
	cam.queue_free()
	await _wait(1.0)


func _captions() -> void:
	var subs := get_tree().get_first_node_in_group("subtitles")
	var hud := get_tree().get_first_node_in_group("hud")
	var line := "Hey! Wait up! Some of us run on legs and beans! And I had the beans already, so it's mostly legs now."
	_aim(-5.0)
	subs.show_bark("Bonk", line, me.global_position, 50.0)
	await _wait(0.4)
	_caption_ok(subs, "nothing under it")
	await _save("caption_plain")
	var ch := CasinoHud.new()
	hud.add_child(ch)
	ch.show_panel("Blackjack", "Dealer shows 9. You have 14.\nHit or stand?", 250, 25, [["hit", "Hit", true], ["stand", "Stand", true]])
	subs.show_bark("Dealer", line, me.global_position, 50.0)
	await _wait(0.5)
	_caption_ok(subs, "casino table")
	await _save("caption_casino")
	ch.queue_free()
	hud.death_label.text = "E  Search Filing Cabinet"
	_hold = func() -> void: hud.death_label.show()
	subs.show_bark("Bonk", line, me.global_position, 50.0)
	await _wait(0.4)
	_caption_ok(subs, "E prompt")
	await _save("caption_prompt")
	_hold = Callable()
	hud.death_label.hide()
	subs.show_line("Bonk", line, "", PackedStringArray(["Sure.", "What's in it for me?", "I'd rather lick a battery.", "Bye."]),
		multiplayer.get_unique_id(), me.global_position, 50.0)
	await _wait(0.5)
	_caption_ok(subs, "four replies")
	await _save("caption_choices")
	subs.end_conversation()
	await _disc_round(subs, line)
	await _wait(1.2)


# A real round at Centennial: the hole line, hint and bag under the caption.
func _disc_round(subs: Node, line: String) -> void:
	var dg := get_tree().get_first_node_in_group("disc_golf")
	for l: Dictionary in MapPlaces.list():
		if str(l.id) == "centennial_dgc":
			await b.go(Vector3(float(l.x), me.global_position.y + 40.0, float(l.z)))
	var box: Node3D = null
	for n: Node3D in get_tree().get_nodes_in_group("course_boxes"):
		if str(n.get_meta("course_id", "")).begins_with("centennial"):
			box = n
	if box == null:
		b.check(false, "found the Centennial course box")
		return
	await b.go(box.global_position + Vector3(1.0, 1.0, 1.0))
	dg.request_start(str(box.get_meta("course_id")))
	await _wait(1.0)
	_aim(-5.0)
	subs.show_bark("Bonk", line, me.global_position, 50.0)
	await _wait(0.8)
	b.check(me.disc.active and dg.round_active, "in a round with a disc out")
	_caption_ok(subs, "disc golf round")
	await _save("caption_disc")


func _caption_ok(subs: Node, what: String) -> void:
	var r: Rect2 = subs._root.get_global_rect()
	var bad := ""
	for n in get_tree().get_nodes_in_group("bottom_prompts"):
		if n.is_visible_in_tree():
			for p: Rect2 in n.prompt_rects():
				if p.intersects(r):
					bad += " %s %s" % [n.name, str(p)]
	b.lines.append("caption (%s): y %.0f to %.0f" % [what, r.position.y, r.end.y])
	b.check(bad == "" and r.position.y >= 0.0, "caption clear: %s%s" % [what, bad])


func _map() -> void:
	var missing := PackedStringArray()
	var disc := get_tree().get_first_node_in_group("discoveries")
	var seen := {}
	for l: Dictionary in MapPlaces.list():
		var t := MapIcons.texture(str(l.id))
		if t == null:
			missing.append(str(l.id))
		else:
			seen[t.get_image().get_data().hex_encode().hash()] = true
	b.check(missing.is_empty(), "every place has an icon %s" % ", ".join(missing))
	b.check(seen.size() == MapPlaces.list().size(), "%d different icons for %d places" % [seen.size(), MapPlaces.list().size()])
	for l: Dictionary in MapPlaces.list():
		disc.found[str(l.id)] = true
	var was: Vector3 = me.global_position
	for l: Dictionary in MapPlaces.list():
		if str(l.id) == "downtown_kearney":
			me.global_position = Vector3(float(l.x), was.y + 60.0, float(l.z))
	await _wait(0.15)
	await _save("minimap")
	me.global_position = was
	var map := get_tree().get_first_node_in_group("world_map_ui")
	map.open()
	for z: float in [0.3, 0.9]:
		map._zoom = z
		map._offset = map.size * 0.5 - map._to_px(me.global_position) * z
		await _wait(0.3)
		await _save("map_%d" % int(z * 10.0))
	map.close()


func _aim(pitch_deg: float) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	me.pitch = deg_to_rad(pitch_deg)
	me.head.rotation.x = me.pitch


func _snap(shot_name: String, pitch_deg: float, wait_s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(wait_s * 1000.0):
		_aim(pitch_deg)
		await get_tree().process_frame
	await _save(shot_name)


func _save(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/d211_%s.png" % shot_name))


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
