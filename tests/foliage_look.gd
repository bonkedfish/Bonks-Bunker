# FoliageLook — D-137 foliage motion: the pure wind numbers per weather, the global uniforms WeatherDirector sends,
# and that grass and trees really move (two frames 0.4 s apart differ more in a storm than in calm fog) without
# adding draw calls. Screenshots the street in a storm; measures the street and the middle of the map calm vs storm.
# Results: tests/_look/foliage_result.txt (ends with the failure count); foliage_*.png.
# Depends on: tests/look_bench.gd, WeatherDirector, WeatherRules, shaders/wind.gdshaderinc.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz foliage", "foliage")
	var t := WeatherRules.tuning()
	var calm := WeatherRules.wind_for(Vector3(0, 0, 1), t)
	var clear := WeatherRules.wind_for(Vector3.ZERO, t)
	var storm := WeatherRules.wind_for(Vector3(1, 1, 0.1), t)
	b.check(calm.x < clear.x and clear.x < storm.x and storm.y > clear.y, "wind: fog %.2f < clear %.2f < storm %.2f, storm gustier" % [calm.x, clear.x, storm.x])
	b.check(WeatherRules.wind_dir(0.0, t).is_normalized() and WeatherRules.wind_dir(0.0, t) != WeatherRules.wind_dir(75.0, t), "the wind direction turns slowly")

	b.hour(12.5)
	var st: Array = await b.spot("street")
	var view := [st[0], st[0] + (st[1] - st[0]).normalized().rotated(Vector3.UP, 0.9) * 20.0 + Vector3(0, -0.6, 0)]
	b.weather("fog", true)
	await get_tree().create_timer(2.0).timeout
	var calm_move := await _motion(view)
	var calm_perf: Dictionary = await b.perf("street calm fog (high)")
	b.weather("storm", true)
	await get_tree().create_timer(2.0).timeout
	b.check(get_tree().get_first_node_in_group("weather")._wind_sent.x > 0.9, "storm: wind_strength sent to the shaders")
	var storm_move := await _motion(view)
	b.lines.append("frame-to-frame change: calm %.4f, storm %.4f" % [calm_move, storm_move])
	b.check(storm_move > calm_move * 1.3, "grass and trees move more in the storm")
	await b.shot("street_storm", view[0], view[1], 1.0)
	var storm_perf: Dictionary = await b.perf("street storm (high)")
	RenderingServer.global_shader_parameter_set("wind_strength", 0.0)  # same storm, wind off (not re-sent: _wind_sent unchanged)
	RenderingServer.global_shader_parameter_set("wind_gust", 0.0)
	var still: Dictionary = await b.perf("street storm, wind switched off (high)")
	b.check(absi(int(storm_perf.dc) - int(still.dc)) <= 4, "no extra draw calls for the wind (%d with, %d without)" % [storm_perf.dc, still.dc])
	b.lines.append("wind cost: GPU %+.2f ms (same storm, wind on vs off)" % (float(storm_perf.gpu) - float(still.gpu)))
	RenderingServer.global_shader_parameter_set("wind_strength", wd_wind().x)
	RenderingServer.global_shader_parameter_set("wind_gust", wd_wind().y)
	b.weather("clear", true)
	await b.shot("street_breeze", view[0], view[1])
	var mid: Array = await b.spot("mid")
	await b.perf("mid-map clear (high)")
	b.weather("storm", true)
	await b.shot("mid_storm", mid[0], mid[1])
	await b.perf("mid-map storm (high)")
	b.finish("foliage_result.txt")


func wd_wind() -> Vector2:
	return get_tree().get_first_node_in_group("weather")._wind_sent


# Mean absolute pixel change between two frames 0.4 s apart from a fixed camera (rain hidden).
func _motion(view: Array) -> float:
	var wd := get_tree().get_first_node_in_group("weather")
	var rain: Node3D = wd.get("_rain")
	if rain:
		rain.visible = false
	b.look(view[0], view[1])
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var a := get_viewport().get_texture().get_image()
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var c := get_viewport().get_texture().get_image()
	if rain:
		rain.visible = true
	a.resize(192, 108)
	c.resize(192, 108)
	var sum := 0.0
	for y in 108:
		for x in 192:
			var d := a.get_pixel(x, y) - c.get_pixel(x, y)
			sum += absf(d.r) + absf(d.g) + absf(d.b)
	return sum / (192.0 * 108.0 * 3.0)
