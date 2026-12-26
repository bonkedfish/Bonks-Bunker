# WetLook — D-136 wet and dirty surfaces: the pure wet / dry curve, then the live world - the street dry, soaked
# with puddles after rain, and drying; a house wall up close (cracks, sill stains, foot grime, wet darkening);
# open ground with mud. Measures the street and the middle of the map dry vs soaked, and the low tier (no puddles).
# Results: tests/_look/wet_result.txt (ends with the failure count); wet_*.png.
# Depends on: tests/look_bench.gd, WeatherDirector, WeatherRules, the global shader uniforms in project.godot.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz wet", "wet")
	var t := WeatherRules.tuning()
	var w := Vector2.ZERO
	for i in 120:  # two minutes of full rain
		w = WeatherRules.wet_step(w, 1.0, 1.0, 1.0, t)
	b.check(w.x > 0.99 and w.y > 0.2 and w.y < 0.6, "2 min of rain: soaked (%.2f), puddles filling (%.2f)" % [w.x, w.y])
	for i in 600:
		w = WeatherRules.wet_step(w, 1.0, 1.0, 1.0, t)
	var soaked := w
	for i in 300:  # five dry minutes in the sun
		w = WeatherRules.wet_step(w, 0.0, 1.0, 1.0, t)
	b.check(w.x < soaked.x and w.y < soaked.y and w.y > 0.5 and w.x >= w.y * 0.6, "5 dry min later: drying (%.2f), puddles linger (%.2f)" % [w.x, w.y])
	for i in 1200:
		w = WeatherRules.wet_step(w, 0.0, 1.0, 1.0, t)
	b.check(w == Vector2.ZERO, "25 dry min later: all dry")
	var night_w := Vector2.ONE
	var day_w := Vector2.ONE
	for i in 300:
		night_w = WeatherRules.wet_step(night_w, 0.0, 0.0, 1.0, t)
		day_w = WeatherRules.wet_step(day_w, 0.0, 1.0, 1.0, t)
	b.check(night_w.y > day_w.y, "drying is slower at night")

	var wd: Node = get_tree().get_first_node_in_group("weather")
	b.hour(12.5)
	var st: Array = await b.spot("street")
	await b.shot("street_dry", st[0], st[1])
	var dry: Dictionary = await b.perf("street dry (high)")
	wd.wet = Vector2.ONE
	await get_tree().create_timer(0.5).timeout
	b.check(wd._wet_sent.x > 0.95 and wd._wet_sent.y > 0.95, "WeatherDirector sends wetness and puddles to the shaders")
	await b.shot("street_soaked", st[0], st[1])
	await b.shot("puddles_close", st[0] + Vector3.UP * 0.2, st[0] + (st[1] - st[0]).normalized() * 9.0 + Vector3(0, -1.5, 0))
	var soaked_perf: Dictionary = await b.perf("street soaked + puddles (high)")
	b.lines.append("wet cost: GPU %+.2f ms" % (float(soaked_perf.gpu) - float(dry.gpu)))
	b.check(float(soaked_perf.gpu) - float(dry.gpu) < 1.0, "wet surfaces cost under 1 ms of GPU")
	wd.wet = Vector2(0.55, 0.35)
	await b.shot("street_drying", st[0], st[1])
	wd.wet = Vector2.ONE
	b.weather("rain", true)
	await b.shot("street_raining", st[0], st[1])
	b.weather("clear", true)
	wd.wet = Vector2.ONE
	var home := (get_tree().root.find_child("bonk_house", true, false) as Node3D).global_position
	var wall := _wall_view(home)
	if not wall.is_empty():
		await b.shot("wall_wet", wall[0], wall[1])
		wd.wet = Vector2.ZERO
		await b.shot("wall_dry", wall[0], wall[1])
	else:
		b.check(false, "found a generated house wall near home")
	wd.wet = Vector2.ONE
	await b.shot("ground_mud", st[0] + Vector3(0, 1.0, 0), st[0] + (st[1] - st[0]).normalized().rotated(Vector3.UP, 1.2) * 12.0 + Vector3(0, -1.6, 0))

	var mid: Array = await b.spot("mid")
	wd.wet = Vector2.ZERO
	await b.perf("mid-map dry (high)")
	wd.wet = Vector2.ONE
	await b.shot("mid_soaked", mid[0], mid[1])
	await b.perf("mid-map soaked (high)")
	Graphics.choice = "low"
	Graphics._apply()
	await b.go(st[0] + Vector3(0, 30, 0))
	b.check(not bool(Graphics.setting("wet_puddles", true)), "low tier: no puddles")
	await b.shot("street_soaked_low", st[0], st[1])
	await b.perf("street soaked (low)")
	b.finish("wet_result.txt")


# [eye, target] 7 m in front of the nearest generated wall to `p` (a ray sweep for the Buildings collider).
func _wall_view(p: Vector3) -> Array:
	var space: PhysicsDirectSpaceState3D = b.me.get_world_3d().direct_space_state
	for i in 36:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 36.0)
		var from := p + Vector3.UP * 1.6 + dir * 30.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 60.0, 1))
		if not hit.is_empty() and str((hit.collider as Node).name) == "Buildings":
			var hp: Vector3 = hit.position
			var n: Vector3 = hit.normal
			return [hp + n * 7.0 + Vector3.UP * 0.2, hp + Vector3.UP * 1.2]
	return []
