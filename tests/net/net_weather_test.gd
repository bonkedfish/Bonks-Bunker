# NetWeatherTest - D-224 W: weather between two copies of the game over ENet on one machine, headless. The host has a tornado under way and snow on the ground when the
# guest joins: the guest must have the same funnel in the same place, the same air, puddles and snow; then a warning, and the next weather, reach him too.
# Run: tests/net/net_weather_test.sh <godot>. Depends on: WeatherDirector, SeasonDirector, NetClock.
extends Node3D

const PORT := 47341

var w: WeatherDirector
var _bad := PackedStringArray()


func _ready() -> void:
	var peer := ENetMultiplayerPeer.new()
	var host := OS.get_cmdline_user_args().has("--host")
	if host:
		peer.create_server(PORT, 2)
	else:
		peer.create_client("127.0.0.1", PORT)
	multiplayer.multiplayer_peer = peer
	var clock := NetClock.new()
	clock.name = "NetClock"
	add_child(clock)
	var season := SeasonDirector.new()
	season.name = "Season"
	add_child(season)
	w = WeatherDirector.new()
	w.name = "Weather"
	add_child(w)
	var cam := Camera3D.new()
	add_child(cam)
	if host:
		w.request_mode("tornado")
		w.tornado.elapsed = 70.0
		w.air = WeatherRules.air_levels("tornado", w._t)
		w.levels = WeatherRules.levels("tornado", w._t)
		w.wet = Vector2(0.9, 0.4)
		w.fallen_snow = 0.3
		multiplayer.peer_connected.connect(_host_run)
	await get_tree().create_timer(40.0).timeout
	print("net_weather_test: 1 failure(s) - time ran out")
	get_tree().quit(1)


func _host_run(peer: int) -> void:
	await get_tree().create_timer(3.0).timeout
	_tell.rpc_id(peer)
	await get_tree().create_timer(1.0).timeout
	w.request_mode("auto")
	w._next = "radiation"
	w._left = 1.5
	await get_tree().create_timer(0.8).timeout
	_tell.rpc_id(peer)
	await get_tree().create_timer(2.0).timeout
	_tell.rpc_id(peer)
	await get_tree().create_timer(1.0).timeout
	print("net_weather_test: %d failure(s) %s" % [_bad.size(), ", ".join(_bad)])
	get_tree().quit(_bad.size())


@rpc("authority", "call_remote", "reliable")
func _tell() -> void:
	_answer.rpc_id(1, w.state, w.coming, w.mode, w.tornado.is_going(), w.tornado.here, w.air, Vector3(w.wet.x, w.wet.y, w.fallen_snow))


var _step := 0
@rpc("any_peer", "call_remote", "reliable")
func _answer(state: String, coming: String, mode: String, going: bool, here: Vector2, air: PackedFloat32Array, ground: Vector3) -> void:
	_step += 1
	print("guest %d: %s / %s / %s, funnel %s at %s (host %s), air %s, ground %s" % [_step, state, coming, mode, going, here, w.tornado.here, air, ground])
	_want("state", state == w.state)
	_want("warning", coming == w.coming)
	_want("mode", mode == w.mode)
	_want("funnel there", going == w.tornado.is_going())
	_want("funnel place", not going or here.distance_to(w.tornado.here) < 12.0)
	_want("ground", absf(ground.x - w.wet.x) < 0.05 and absf(ground.y - w.wet.y) < 0.05 and absf(ground.z - w.fallen_snow) < 0.02)
	_want("air", absf(air[2] - w.air[2]) < 0.05 and absf(air[1] - w.air[1]) < 0.05)
	if _step == 2:
		_want("told of the radiation storm", coming == "radiation")
	if _step == 3:
		_want("it came", state == "radiation" and coming == "")


func _want(what: String, ok: bool) -> void:
	if not ok:
		_bad.append("%d: %s" % [_step, what])
