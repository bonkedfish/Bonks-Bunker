# SeasonLook — D-161 seasons. Same views in summer (the default, = the old look), autumn and winter: the street spot,
# the country spot, a tree close-up and a roof line. Checks: the default season is summer with every global at 0;
# the host's request_season reaches the season; in winter walking leaves footprints (decals visible) and the pitched
# roof material gets the snow overlay, which is gone again in summer. Perf at street / country / mid in summer and
# winter. Results: tests/_look/season_result.txt; season_<view>_<season>.png. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz seasons", "season")
	b.hour(11.0)
	var s := get_tree().get_first_node_in_group("season")
	b.check(s != null and s.season == "summer", "the default season is summer")
	var zero := true
	for k: String in SeasonDirector.KEYS:
		zero = zero and is_zero_approx(float(s.values[k]))
	b.check(zero, "summer = every season value 0 (the old look)")
	var views := []
	for spot: String in ["street", "country"]:
		var v: Array = await b.spot(spot)
		views.append([spot, v[0], v[1]])
	var home := (get_tree().root.find_child("bonk_house", true, false) as Node3D).global_position
	views.append(["roofs", home + Vector3(-25, 9, 30), home + Vector3(10, 2, 0)])
	for season: String in ["summer", "autumn", "winter"]:
		s.request_season(season)
		s.values = s._d.seasons[season].duplicate()  # skip the blend for the shots
		for k: String in SeasonDirector.KEYS:
			RenderingServer.global_shader_parameter_set(k, float(s.values[k]))
		s._apply_overlay()
		for v: Array in views:
			await b.go(v[1] + Vector3.UP)
			await b.shot("%s_%s" % [v[0], season], v[1], v[2], 4.0)
		if season == "winter":
			b.check(s._roof != null and s._roof.next_pass != null, "winter: the snow overlay is on the pitched roofs")
			var fp: Node = s.get_node("Footprints")
			var start: Vector3 = (views[0][1] as Vector3) + Vector3(0, -1.2, 0)
			for i in 14:  # walk the bench body 7 m along the street
				b.me.global_position = start + Vector3(0.5 * i, 0.3, 0)
				b.me.velocity = Vector3.ZERO
				await get_tree().create_timer(0.15).timeout
			var shown := 0
			for d: Node in fp.get_children():
				shown += int((d as Decal).visible)
			b.check(shown >= 4, "winter: walking leaves footprints (%d prints)" % shown)
			await b.shot("footprints_winter", start + Vector3(-1.5, 1.6, 2.5), start + Vector3(3.5, 0.0, 0))
		if season in ["summer", "winter"]:
			for spot: String in ["street", "country", "mid"]:
				await b.spot(spot)
				await b.perf("%s %s (high)" % [spot, season])
	s.request_season("summer")
	s.values = s._d.seasons.summer.duplicate()
	for k: String in SeasonDirector.KEYS:
		RenderingServer.global_shader_parameter_set(k, 0.0)
	s._apply_overlay()
	b.check(s._roof == null or s._roof.next_pass == null, "summer again: no snow overlay")
	b.finish("season_result.txt")
