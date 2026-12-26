# RainLook — D-142 wet and dirty, round 2: re-checks the D-136 wet surfaces (soaked street, wall, mud) and adds rain
# rings on standing water - street puddles and mud before (global rain 0) / after (rain 1) under the same storm
# light. Perf before / after in a street, an interior and the middle of the map; the low tier has no puddles and
# no rings. Results: tests/_look/rain_result.txt (ends with the failure count); rain_*.png.
# Depends on: tests/look_bench.gd, WeatherDirector (_rain_sent), the global shader uniforms in project.godot.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var wd: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz rain", "rain")
	wd = get_tree().get_first_node_in_group("weather")
	b.hour(13.0)
	var st: Array = await b.spot("street")
	b.weather("rain", true)
	wd.wet = Vector2.ONE
	await get_tree().create_timer(1.0).timeout
	var want := float(WeatherRules.tuning().states.rain.rain)
	b.check(absf(wd._rain_sent - want) < 0.02, "WeatherDirector sends the rain level to the shaders (%.2f)" % wd._rain_sent)
	b.check(wd._wet_sent.x > 0.95 and wd._wet_sent.y > 0.95, "D-136 still: soaked and puddled in rain")
	var close := [st[0] + Vector3.UP * -0.4, st[0] + (st[1] - st[0]).normalized() * 6.0 + Vector3(0, -1.6, 0)]
	_rings(false)
	await b.shot("puddles_before", close[0], close[1], 1.0)
	await b.shot("street_before", st[0], st[1], 1.0)
	var s0: Dictionary = await b.perf("street raining, no rings (high)")
	_rings(true)
	await b.shot("puddles_after", close[0], close[1], 1.0)
	await b.shot("street_after", st[0], st[1], 1.0)
	var s1: Dictionary = await b.perf("street raining + rings (high)")
	b.lines.append("rings cost in the street: GPU %+.2f ms" % (float(s1.gpu) - float(s0.gpu)))
	b.check(float(s1.gpu) - float(s0.gpu) < 1.0, "rain rings cost under 1 ms of GPU")
	var mud := [st[0] + Vector3(0, 0.5, 0), st[0] + (st[1] - st[0]).normalized().rotated(Vector3.UP, 1.2) * 10.0 + Vector3(0, -1.8, 0)]
	await b.shot("mud_after", mud[0], mud[1], 1.0)

	var room: Array = await b.spot("interior")
	b.look(room[0], room[1])
	_rings(false)
	var i0: Dictionary = await b.perf("interior raining, no rings (high)")
	_rings(true)
	await b.shot("interior_after", room[0], room[1], 1.0)
	var i1: Dictionary = await b.perf("interior raining + rings (high)")
	b.lines.append("interior: GPU %+.2f ms" % (float(i1.gpu) - float(i0.gpu)))

	var mid: Array = await b.spot("mid")
	b.look(mid[0], mid[1])
	_rings(false)
	var m0: Dictionary = await b.perf("mid-map raining, no rings (high)")
	_rings(true)
	await b.shot("mid_after", mid[0], mid[1], 1.0)
	var m1: Dictionary = await b.perf("mid-map raining + rings (high)")
	b.lines.append("mid-map: GPU %+.2f ms" % (float(m1.gpu) - float(m0.gpu)))

	Graphics.choice = "low"
	Graphics._apply()
	await b.go(st[0] + Vector3(0, 30, 0))
	b.check(not bool(Graphics.setting("wet_puddles", true)), "low tier: no puddles, so no rings")
	await b.shot("street_low", st[0], st[1], 1.0)
	await b.perf("street raining (low)")
	b.weather("clear", true)
	b.finish("rain_result.txt")


func _rings(on: bool) -> void:
	RenderingServer.global_shader_parameter_set("rain", 1.0 if on else 0.0)
