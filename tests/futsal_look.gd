# FutsalLook - D-226 the futsal court in the real game (a window, on the PC): the local player joins BLUE at the gate, plays a minute with scripted keys against
# bots; checks that the arena stands in the park, the match runs, the camera stands behind him and goes back into his eyes after he leaves,
# goals are replayed, the soccer clips are there; takes pictures by day and at night and measures the frame. Results: tests/_look/futsal_look_result.txt,
# last line "N failure(s)" (look_bench), pictures futsal_look_*.png. Depends on: tests/look_bench.gd, FutsalMatch.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var g: FutsalMatch
var me: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz futsal look", "futsal_look")
	b.hour(16.0)
	b.weather("clear", true)
	await b.go(Vector3(-1519.0, 300.0, -1690.0))  # D-227 West Lincolnway Park
	await get_tree().create_timer(4.0).timeout
	g = get_tree().get_first_node_in_group("futsal_matches") as FutsalMatch
	b.check(g != null, "the futsal match node is in the world")
	if g == null:
		b.finish("futsal_look_result.txt")
		return
	me = get_tree().get_first_node_in_group("local_player")
	var at := func(x: float, y: float, z: float) -> Vector3: return g.global_transform * Vector3(x, y, z)
	b.check(g.global_position.distance_to(Vector3(-1519.0, g.global_position.y, -1668.5)) < 2.0, "the arena stands beside the car park of West Lincolnway Park (%s)" % g.global_position)
	await b.shot("overview", at.call(22.0, 14.0, -30.0), at.call(0.0, 0.0, 0.0), 4.0)
	await b.perf("overview")
	await b.go(at.call(0.0, 1.0, -8.0))
	g.request_use(0)
	await get_tree().create_timer(1.0).timeout
	b.check(g.my_slot() == 0 and g.cam != null and g.cam.current, "joined BLUE, the camera is behind him")
	await get_tree().create_timer(float(g.t.match.start_delay)).timeout
	var pictures := 0
	var changes := 0
	var last := -1
	for i in 120:
		await get_tree().create_timer(0.5).timeout
		_keys(i)
		if g.shown_owner >= 0 and g.shown_owner != last:
			changes += 1
			last = g.shown_owner
		if i % 14 == 13 or (g.replay.running() and pictures < 40):
			await _picture("play_%d" % pictures)
			pictures += 1
		if i == 60:
			b.hour(23.0)
		if i == 40:
			await b.perf("play")
		if i == 100:
			await b.perf("play at night")
	_let_go()
	b.lines.append("after a minute: %s, phase %s, possession changes %d" % [g.s.score, g.s.phase, changes])
	b.check(changes >= 10, "the ball changes hands (%d)" % changes)
	b.check(int(g.s.score[0]) + int(g.s.score[1]) == 0 or g.replay.shown >= 1, "goals are replayed: %d for %s" % [g.replay.shown, g.s.score])
	var clips := 0
	for k: String in ["futsal_shot_run", "futsal_shot_run_l", "futsal_tackle", "futsal_fall", "futsal_stand", "futsal_header", "futsal_ready", "futsal_strafe_l", "futsal_jog_b"]:
		clips += 1 if g.figures[1].anim.clip_length(k) > 0.0 else 0
	b.check(clips == 9, "soccer clips on the bodies: %d of 9" % clips)
	g.request_use(0)
	await get_tree().create_timer(0.6).timeout
	b.check(me.camera.current and me.sport.mode == "" and me.body.find_child("kit_cloth", true, false) == null, "after leaving: his own eyes and clothes again")
	b.finish("futsal_look_result.txt")


# Runs after the ball like somebody who has never played this.
func _keys(i: int) -> void:
	_let_go()
	var to := Vector2(g.shown_ball.x, g.shown_ball.z) - g.shown[0].p
	if g.shown_owner == 0:
		to = Vector2(0, 20) - g.shown[0].p
	var d := g.global_basis * Vector3(to.x, 0, to.y)
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = -0.1
	Input.action_press("move_forward")
	if i % 3 == 0:
		Input.action_press("sprint")
	if g.shown_owner == 0 and i % 2 == 0:
		Input.action_press(["futsal_shoot", "futsal_pass", "futsal_push"][i / 2 % 3])


func _let_go() -> void:
	for a: String in ["move_forward", "sprint", "futsal_shoot", "futsal_pass", "futsal_push"]:
		Input.action_release(a)


func _picture(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/futsal_look_%s.png" % what))
