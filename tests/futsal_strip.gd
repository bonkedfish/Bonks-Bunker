# FutsalStrip - D-226 film strips of futsal: plays short scenes in the small test world with the real court, through the real input flags, and saves every n-th
# frame as seen by the player's own third-person camera (or a side camera) - put next to each other they show whether a move looks right.
# Usage (a window; --fixed-fps 60 makes every frame one tick): futsal_strip.tscn -- <scene> ...   scenes: see SCENES. Pictures: tests/_look/strip_<scene>_<n>.jpg. Depends on: FutsalYard.
extends Node

const SCENES := ["run", "dribble", "turn", "shot", "pass", "lob", "stance", "skill", "flick", "tackle", "slide", "volley", "header", "goal", "match"]

class Hud extends Control:  # stands in for the game's
	func show_toast(_text: String, _s: float) -> void:
		pass


var yard: FutsalYard
var g: FutsalMatch
var me: Node3D
var side_cam: Camera3D
var n := 0
var _name := ""


func _ready() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(1280, 720)
	for c in get_tree().root.get_children():
		if c.name.to_lower().contains("smooth"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	yard = FutsalYard.new()
	add_child(yard)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.9, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)
	var hud := Hud.new()
	hud.add_to_group("hud")
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	yard.make(true)
	g = yard.game
	yard.spawn_player(1, g.global_position + Vector3(0, 0.05, -8))
	await get_tree().create_timer(0.5).timeout
	me = get_tree().get_first_node_in_group("local_player")
	me.net_look = AppearanceRules.sanitize({"body": "male_avg", "outfit": "casual", "hair": "short", "hat": "none", "extra": "none"})
	yard.join(1, 0)
	side_cam = Camera3D.new()
	side_cam.fov = 40.0
	add_child(side_cam)
	for k in 400:  # all bodies there?
		await get_tree().process_frame
		if g.figures.all(func(f: FutsalFigure) -> bool: return f._own.skeleton() != null) and me.body.skeleton() != null:
			break
	var want := OS.get_cmdline_user_args()
	for s: String in (want if not want.is_empty() else SCENES):
		await call("_s_" + s)
	get_tree().quit()


func begin(what: String, slots: Array, ball: Vector2, at: Vector2, yaw := PI) -> void:
	_name = what
	n = 0
	me.bot_move = Vector2.ZERO
	me.bot_flags = 0
	yard.alone(slots, ball)
	yard.put(0, at)
	me.yaw = yaw
	me.pitch = -0.16
	await ticks(50)


func ticks(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


# `count` pictures, every `every` ticks. side: from the side of the player (relative place) instead of his own camera.
func film(count: int, every: int, side := Vector3.INF) -> void:
	for i in count:
		await ticks(every)
		await get_tree().process_frame
		if side != Vector3.INF:
			var at: Vector3 = g.to_global(Vector3(g.shown[0].p.x, 0.0, g.shown[0].p.y))
			side_cam.global_position = at + side
			side_cam.look_at(at + Vector3(0, 0.85, 0))
			g.cam.off = true
			side_cam.make_current()
		elif g.cam:
			g.cam.off = false
		await snap()


# Draws this one frame (nothing is drawn between pictures: software rendering is slow, the game is not).
func snap() -> void:
	RenderingServer.render_loop_enabled = true
	if n == 3:
		await RenderingServer.frame_pre_draw
		print("%s: body %.3f m from its ring" % [_name, me.body.global_position.distance_to(g.to_global(g.figures[0].at))])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://tests/_look/strip_%s_%d.jpg" % [_name, n]), 0.85)
	RenderingServer.render_loop_enabled = false
	n += 1


const SIDE := Vector3(4.6, 1.3, 0.6)


func _s_run() -> void:
	await begin("run", [0], Vector2(9, 9), Vector2(0, -14))
	me.bot_move = Vector2(0, -1)
	me.bot_flags = 2
	await ticks(30)
	await film(8, 4, SIDE)


func _s_dribble() -> void:
	await begin("dribble", [0], Vector2(0, -13.4), Vector2(0, -14))
	me.bot_move = Vector2(0, -1)
	await ticks(35)
	await film(8, 4, SIDE)


func _s_turn() -> void:
	await begin("turn", [0], Vector2(0, -13.4), Vector2(0, -14))
	me.bot_move = Vector2(0, -1)
	await ticks(60)
	me.bot_move = Vector2(1, 0)
	await film(8, 3)


func _s_shot() -> void:
	await begin("shot", [0], Vector2(0, -3.4), Vector2(0, -4))
	me.bot_move = Vector2(0, -1)
	await ticks(40)
	me.bot_flags = 2048
	await film(3, 8, SIDE)
	me.bot_flags = 0
	await film(9, 3, SIDE)


func _s_pass() -> void:
	await begin("pass", [0], Vector2(0, -3.4), Vector2(0, -4))
	me.bot_move = Vector2(0, -1)
	await ticks(40)
	me.bot_flags = 4096
	await ticks(5)
	me.bot_flags = 0
	await film(8, 2, SIDE)


func _s_lob() -> void:
	await begin("lob", [0], Vector2(0, -3.4), Vector2(0, -4))
	await ticks(20)
	me.bot_flags = 8192
	await ticks(18)
	me.bot_flags = 0
	await film(8, 7)


func _s_flick() -> void:
	await begin("flick", [0], Vector2(0, -7.4), Vector2(0, -8))
	me.bot_move = Vector2(0, -1)
	await ticks(35)
	me.bot_flags = 32768
	await film(8, 5, SIDE)


func _s_stance() -> void:
	await begin("stance", [0, 3], Vector2(0, 3), Vector2(0, -2))
	me.bot_flags = 4
	me.bot_move = Vector2(1, 0)
	await ticks(20)
	await film(8, 5, Vector3(0, 1.3, 4.6))


func _s_skill() -> void:
	await begin("skill", [0], Vector2(0, -7.4), Vector2(0, -8))
	me.bot_flags = 4
	await ticks(20)
	me.bot_move = Vector2(1, 0)
	me.bot_flags = 4 | 512
	await film(8, 3)


func _s_tackle() -> void:
	await begin("tackle", [0, 3], Vector2(0, -5), Vector2(0, -8))
	yard.put(3, Vector2(0, -4.6))
	g.s.run[3].peer = 99
	g.s.owner = 3
	await ticks(30)
	me.bot_move = Vector2(0, -1)
	await ticks(12)
	me.bot_flags = 16384
	await film(8, 4, SIDE)


func _s_slide() -> void:
	await begin("slide", [0, 3], Vector2(0, -2.6), Vector2(0, -12))
	yard.put(3, Vector2(0, -2))
	g.s.run[3].peer = 99
	g.s.run[3].face = PI
	me.bot_move = Vector2(0, -1)
	me.bot_flags = 2
	await ticks(62)
	me.bot_flags = 2 | 16384
	await film(12, 7, SIDE)


func _s_volley() -> void:
	await begin("volley", [0], Vector2(0, 2), Vector2(0, -4))
	g.s.ball.p = Vector3(0, 0.5, 1.6)
	g.s.ball.v = Vector3(0, 3.9, -7.6)
	g.s.last_touch = 5
	me.bot_flags = 2048
	await ticks(33)
	me.bot_flags = 0
	await film(9, 3, SIDE)


func _s_header() -> void:
	await begin("header", [0], Vector2(0, 2), Vector2(0, -4))
	g.s.ball.p = Vector3(0, 0.6, 4)
	g.s.ball.v = Vector3(0, 7.2, -7.6)
	await ticks(6)
	me.bot_flags = 2048
	await ticks(46)
	me.bot_flags = 0
	await film(9, 3, SIDE)


func _s_goal() -> void:
	await begin("goal", [0], Vector2(0, 11.4), Vector2(0, 11))
	me.bot_flags = 2048
	await ticks(26)
	me.bot_flags = 0
	await film(8, 4)
	await ticks(50)
	await film(8, 14)


# What a match costs on this PC: the host's tick and the picture of six bodies, ms (nothing is drawn meanwhile).
func _s_cost() -> void:
	await _s_match()
	g.cam.off = false
	var tick := 0
	var pic := 0
	var worst := 0
	g.set_process(false)
	g.set_physics_process(false)
	for i in 400:
		await get_tree().physics_frame
		var a := Time.get_ticks_usec()
		g._physics_process(1.0 / 60.0)
		var b := Time.get_ticks_usec()
		g._process(1.0 / 60.0)
		var c := Time.get_ticks_usec()
		tick += b - a
		pic += c - b
		worst = maxi(worst, c - a)
	print("cost: host tick %.2f ms, picture %.2f ms, worst both %.2f ms" % [tick / 400000.0, pic / 400000.0, worst / 1000.0])


func _s_match() -> void:
	_name = "match"
	n = 0
	for r in g.s.run:
		if r.peer == 99:
			r.peer = 0
	FutsalRules.start_match(g.s, g.t, 0)
	g._line_up()
	g._face_goal()
	await ticks(100)
	await film(1, 1)
	me.bot_move = Vector2(0.2, -1)
	for k in 7:
		await ticks(70)
		await film(1, 1)
	me.bot_move = Vector2.ZERO
	side_cam.global_position = g.to_global(Vector3(11.0, 5.0, -4))
	for k in 8:
		await ticks(40)
		side_cam.look_at(g.to_global(g.shown_ball))
		g.cam.off = true
		side_cam.make_current()
		await snap()
