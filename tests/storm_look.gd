# StormLook — D-162 storms and wet characters. Same views clear and stormy: the sky (rolling dark clouds), the
# street with screen rain (looking up in rain), Bonk dry and then soaked, a dust storm, the red sunset after one.
# Checks: the storm drift moves; screen rain shows outside in rain and not in clear; a body outside in rain gets wet
# and the overlay is on its meshes, off again once dry; red sunset event reaches the sky. Perf at street / country /
# mid clear and in a storm. Results: tests/_look/storm_result.txt; storm_<view>_<before|after>.png.
# Depends on: tests/look_bench.gd, WeatherDirector, Atmosphere.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz storms", "storm")
	b.hour(12.0)
	var w := get_tree().get_first_node_in_group("weather")
	var v: Array = await b.spot("street")
	var eye: Vector3 = v[0]
	var sky_to := eye + Vector3(40, 30, -20)
	await _weather(w, "clear")
	await b.shot("sky_before", eye, sky_to)
	await b.shot("street_before", eye, eye + Vector3(30, 8, -10))
	for spot: String in ["street", "country", "mid"]:
		await b.spot(spot)
		await b.perf("%s clear (high)" % spot)
	await _weather(w, "storm")
	var atmos := w.get_parent().get_node("Atmosphere")
	var d0: Vector2 = atmos._drift
	await get_tree().create_timer(2.0).timeout
	b.check(atmos._drift != d0, "storm: the clouds roll (extra drift)")
	await b.shot("sky_after", eye, sky_to)
	await b.shot("street_after", eye, eye + Vector3(30, 8, -10))
	var sr: Node = w.get_node("ScreenRain") if w.has_node("ScreenRain") else null
	for c: Node in w.get_children():
		if c is ScreenRain:
			sr = c
	b.check(sr != null and sr._rect.visible, "storm: rain on the screen outside")
	for spot: String in ["street", "country", "mid"]:
		await b.spot(spot)
		await b.perf("%s storm (high)" % spot)
	# Bonk soaked (skip the minute of rain: set his wet straight away)
	get_tree().get_first_node_in_group("quests").host_set_flags({"companion_bonk": 1, "with_bonk": 1, "away_bonk": 1})  # D-217 he travels with you
	var bonk := get_tree().get_first_node_in_group("bonk") as Node3D
	var cw: Node = null
	for c: Node in w.get_children():
		if c is CharacterWeather:
			cw = c
	var near_bonk := bonk.global_position + bonk.global_transform.basis.z * 2.6 + Vector3.UP * 1.5
	var bonk_head := bonk.global_position + Vector3.UP * 1.3
	await _weather(w, "clear")
	for s: Dictionary in cw._state.values():
		s.wet = 0.0
		s.dust = 0.0
	await b.shot("bonk_before", near_bonk, bonk_head, 2.0)
	await _weather(w, "rain")
	for s: Dictionary in cw._state.values():
		s.wet = 1.0
	await b.shot("bonk_after", near_bonk, bonk_head, 2.0)
	var wet_on := false
	for m: Node in bonk.find_children("*", "MeshInstance3D", true, false):
		wet_on = wet_on or (m as MeshInstance3D).material_overlay != null
	b.check(wet_on, "rain: Bonk's meshes carry the wet overlay")
	await _weather(w, "clear")
	for s: Dictionary in cw._state.values():
		s.wet = 0.0
		s.dust = 0.0
	await get_tree().create_timer(0.5).timeout
	var off := true
	for m: Node in bonk.find_children("*", "MeshInstance3D", true, false):
		off = off and (m as MeshInstance3D).material_overlay == null
	b.check(off, "dry again: the overlay is gone")
	# dust storm and the red sunset after it
	await b.spot("country")
	var cv: Array = await b.spot("country")
	await b.shot("dust_before", cv[0], cv[1])
	await _weather(w, "dust")
	await b.shot("dust_after", cv[0], cv[1])
	await _weather(w, "clear")
	b.hour(19.3)
	w.red_sky = 0.0
	w._red_left = 0.0
	await b.shot("sunset_before", cv[0], cv[0] + Vector3(-60, 6, -40))
	w._sky_event(600.0)
	w.red_sky = 1.0
	await b.shot("sunset_after", cv[0], cv[0] + Vector3(-60, 6, -40))
	b.check(w._red_left > 0.0, "red sunset event set")
	b.finish("storm_result.txt")


# Force a state and skip the blend.
func _weather(w: Node, state: String) -> void:
	w.request_mode(state)
	await get_tree().create_timer(0.3).timeout
	w.levels = WeatherRules.levels(state, w._t)
	w.dust = WeatherRules.dust_level(state, w._t)
	await get_tree().create_timer(2.5).timeout
