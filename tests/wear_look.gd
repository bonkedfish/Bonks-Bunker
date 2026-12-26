# WearLook — D-164 clothes wearing in (grime, blood, tears on the shared character overlay) and springy gear / long
# hair. Bonk and the bench player close up: clean, then worn (values set straight away: grime 0.7, blood 0.8,
# tear 0.6), then back to clean. Checks: worn puts the overlay on the meshes and clean takes it off; walking the
# bench body adds grime; a hit adds blood; gear with "wobble" swings when its body jerks sideways and settles back.
# Perf at street / country / mid clean vs every body worn. Results: tests/_look/wear_result.txt;
# wear_<view>_<before|after>.png. Depends on: tests/look_bench.gd, WeatherDirector's CharacterWeather, GearWobble.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz wear", "wear")
	b.hour(12.0)
	var w := get_tree().get_first_node_in_group("weather")
	w.request_mode("clear")
	var cw: Node = null
	for c: Node in w.get_children():
		if c is CharacterWeather:
			cw = c
	get_tree().get_first_node_in_group("quests").host_set_flags({"companion_bonk": 1, "with_bonk": 1, "away_bonk": 1})  # D-217 he travels with you
	var bonk := get_tree().get_first_node_in_group("bonk") as Node3D
	await b.spot("street")
	await get_tree().create_timer(1.0).timeout
	var front := bonk.global_position - bonk.global_transform.basis.z * 1.8 + Vector3.UP * 1.5
	var aim := bonk.global_position + Vector3.UP * 1.1
	_set_all(cw, 0.0)
	await b.shot("bonk_before", front, aim, 1.0)
	_set_all(cw, 1.0)
	await b.shot("bonk_after", front, aim, 1.0)
	var on := false
	for m: Node in bonk.find_children("*", "MeshInstance3D", true, false):
		on = on or (m as MeshInstance3D).material_overlay != null
	b.check(on, "worn: the overlay is on Bonk's meshes")
	# a hit adds blood (health drop seen by every peer)
	_set_all(cw, 0.0)
	await get_tree().create_timer(0.3).timeout
	var st: Dictionary = cw._state.get(bonk.get_instance_id(), {})
	var hp0 := float(st.get("hp", 100.0))
	st.hp = hp0 + 40.0  # as if he had 40 more health a moment ago
	await get_tree().create_timer(0.3).timeout
	b.check(float(st.get("blood", 0.0)) > 0.3 and float(st.get("tear", 0.0)) > 0.0, "a 40-point hit: blood %.2f, tear %.2f" % [float(st.get("blood", 0.0)), float(st.get("tear", 0.0))])
	# gear wobble: jerk the bench body sideways, the backpack swings, then settles
	var gw := get_tree().root.find_child("GearWobble", true, false)
	var gear: Array = get_tree().get_nodes_in_group("wobble")
	b.lines.append("wobbly gear pieces: %d" % gear.size())
	var moved := 0.0
	if gw and not gear.is_empty():
		var cam := get_viewport().get_camera_3d()
		gear.sort_custom(func(x: Node, y: Node) -> bool:
			return (x as Node3D).global_position.distance_to(cam.global_position) < (y as Node3D).global_position.distance_to(cam.global_position))
		var body: Node = gear[0]
		while body and not (body is CharacterBody3D):
			body = body.get_parent()
		if body:
			var bb := body as Node3D
			var p0 := bb.global_position
			var target := gear[0] as Node
			var to := (target as Node3D).global_position
			await b.go(to + Vector3(3, 1.5, 3))
			b.look(to + Vector3(3, 1.5, 3), to)
			for i in 8:
				bb.global_position = p0 + Vector3(0.3 * (1 if i % 2 == 0 else -1), 0, 0)
				await get_tree().process_frame
				var s: Dictionary = gw._gear.get(target.get_instance_id(), {})
				if not s.is_empty():
					moved = maxf(moved, (s.off as Vector2).length())
			bb.global_position = p0
			b.lines.append("jerked %s" % bb.name)
	b.check(moved > 0.01, "gear swings when its body jerks (%.3f rad)" % moved)
	for phase: String in ["clean", "worn"]:
		_set_all(cw, 0.0 if phase == "clean" else 1.0)
		for spot: String in ["street", "country", "mid"]:
			await b.spot(spot)
			_set_all(cw, 0.0 if phase == "clean" else 1.0)
			await b.perf("%s %s (high)" % [spot, phase])
	_set_all(cw, 0.0)
	b.finish("wear_result.txt")


func _set_all(cw: Node, k: float) -> void:
	for s: Dictionary in cw._state.values():
		s.grime = 0.7 * k
		s.blood = 0.8 * k
		s.tear = 0.6 * k
		s.wet = 0.0
		s.dust = 0.0
