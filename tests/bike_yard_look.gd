# BikeYardLook - D-223: the real BikeRider in the net tests' small world (no map, no menu): a bot gets on, rides off, turns, brakes, looks through the first-person view, stops and gets off,
# with a picture of the player's own camera at each step, and what the bike costs (draw calls, triangles, script time). User args: --bikes=, --out=<dir>.
# Prints and ends with "N failure(s)". Depends on: NetYard, BikeRider, tests/bike_showroom.gd.
extends Node3D

const Room := preload("res://tests/bike_showroom.gd")

var _out := "res://tests/_look"
var _fails := 0
var _yard: NetYard
var _me: Node3D


func check(ok: bool, what: String) -> void:
	_fails += int(not ok)
	print(("ok   " if ok else "FAIL ") + what)


func _ready() -> void:
	var ids := ["dirt_250", "bagger_1700"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bikes="):
			ids = Array(a.trim_prefix("--bikes=").split(","))
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	get_window().size = Vector2i(960, 540)
	Engine.max_fps = 60
	_yard = NetYard.new()
	add_child(_yard)
	_yard.build()
	Room.stage(self)
	_me = _yard.spawn_player(multiplayer.get_unique_id(), Vector3.ZERO)
	for i in 30:
		await get_tree().process_frame
	var z := 0.0
	for id: String in ids:
		await _ride(id, z)
		z += 60.0
	print("%d failure(s)" % _fails)
	get_tree().quit()


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name_: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/yard_%s.png" % [_out, name_])


func _ride(id: String, z: float) -> void:
	var bike: BikeRider = _me.bike
	var b := BikeRules.bike(id)
	_me.velocity = Vector3.ZERO
	bike.third_person = true
	bike.host_mount("y1", {"model": id, "scheme": 0, "fuel": float(b.tank_l), "pos": [0, 0.05, z], "yaw": 0.0})
	bike.look_rel = 0.0
	await _ticks(2)
	bike.look_rel = 0.9
	await _ticks(26)
	await _shot(id + "_1_mount")
	await _ticks(50)
	check(bike._seat.on >= 1.0, "%s: seated" % id)
	var seen := 0
	var tris := 0
	for mi: MeshInstance3D in bike._look.find_children("*", "MeshInstance3D", true, false):
		if mi.visibility_range_begin <= 0.0:
			seen += 1
			tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	check(seen <= 12 and tris <= 40000, "%s: near %d draw calls (one more each in the shadow pass), %d triangles" % [id, seen, tris])
	_me.bot_flags = 2
	await _ticks(10)
	bike.want_gear = 1
	await _ticks(10)
	_me.bot_move = Vector2(0, -1)
	await _ticks(12)
	_me.bot_flags = 0
	await _ticks(100)
	bike.look_rel = 0.5
	await _shot(id + "_2_gas")
	var worst: float = _me.body.ride_error
	_me.bot_move = Vector2(1, -0.6)
	await _ticks(70)
	bike.look_rel = 0.0
	await _ticks(2)
	await _shot(id + "_3_turn")
	worst = maxf(worst, _me.body.ride_error)
	check(absf(bike._s.lean) > deg_to_rad(12.0) and bike.mounted, "%s: turns, leaning %.0f deg at %.0f km/h" % [id, rad_to_deg(bike._s.lean), float(bike._s.speed) * 3.6])
	bike.third_person = false
	_me.pitch = -deg_to_rad(bike._seat.fp_down_deg())
	_me.head.rotation.x = _me.pitch
	await _ticks(20)
	await _shot(id + "_4_eyes")
	_me.bot_move = Vector2(0, 1)
	_me.bot_flags = 2
	bike.third_person = true
	bike.look_rel = -1.3
	await _ticks(28)
	await _shot(id + "_5_brake")
	worst = maxf(worst, _me.body.ride_error)
	_me.bot_move = Vector2(0, 0.4)
	for i in 400:
		await get_tree().physics_frame
		if absf(bike._s.speed) < 0.2:
			break
	_me.bot_move = Vector2.ZERO
	await _ticks(50)
	await _shot(id + "_6_stop")
	worst = maxf(worst, _me.body.ride_error)
	check(worst < 0.035, "%s: hands and feet in place all the way (worst %.3f m, body %s)" % [id, worst, _me.body.skeleton() != null])
	var t0 := Time.get_ticks_usec()
	for i in 200:
		bike._process(1.0 / 60.0)
	print("     %s: BikeRider._process %.3f ms with the body's pose" % [id, (Time.get_ticks_usec() - t0) / 200000.0])
	bike.want_gear = 0
	bike.host_dismount(false)
	_me.bot_flags = 0
	await _ticks(20)
	check(not bike.mounted and not _me.body.on_bike and _me.camera.position.length() < 0.2, "%s: off again" % id)
