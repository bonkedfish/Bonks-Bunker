# StreetLightLook — D-173 street lamps at night and wires in wind: at the bench's street and downtown spots at
# 23:00, a shot with the StreetLights director hidden (before) and shown (after), plus perf; then a windy noon shot
# of the wires (sway is motion: two frames 0.6 s apart). Results: tests/_look/street_light_look.txt and
# street_light_<spot>_<before|after>.png, street_light_wind_a/_b.png. Depends on: tests/look_bench.gd,
# StreetLightDirector.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz street lights", "street_light")
	var sl := get_tree().root.find_child("StreetLights", true, false) as StreetLightDirector
	b.check(sl != null, "the street light director is in the world")
	for s: String in ["street", "downtown"]:
		var v: Array = await b.spot(s)
		b.hour(23.0)
		await get_tree().create_timer(2.5).timeout
		sl.visible = false
		await b.shot("%s_before" % s, v[0], v[1], 1.0)
		sl.visible = true
		await get_tree().create_timer(1.5).timeout
		await b.shot("%s_after" % s, v[0], v[1], 1.0)
		var dn := get_tree().get_first_node_in_group("daynight")
		var near_o := INF
		var box := AABB()
		for cell: Node in get_tree().get_first_node_in_group("world_streamer").near_loaded.values():
			var cl := cell.get_node_or_null("Clutter")
			if cl:
				for m: Node in cl.get_children():
					if m is MultiMeshInstance3D and str(m.name).begins_with("street_lamp"):
						box = (m as MultiMeshInstance3D).multimesh.mesh.get_aabb()
						for j in (m as MultiMeshInstance3D).multimesh.instance_count:
							var o := (m as MultiMeshInstance3D).global_transform * (m as MultiMeshInstance3D).multimesh.get_instance_transform(j).origin
							near_o = minf(near_o, o.distance_to(get_viewport().get_camera_3d().global_position))
		b.lines.append("nearest lamp base %.0f m, lamp mesh box %s" % [near_o, str(box)])
		var near := INF
		for lp in sl.lamps:
			near = minf(near, lp.distance_to(get_viewport().get_camera_3d().global_position))
		b.lines.append("%s: %d working lamps near (nearest %.0f m), %d lit; night %.2f, tier %s, cam %s" % [s, sl.lamps.size(), near, sl.lit,
			float(dn.night()) if dn else -1.0, str(Graphics.setting("street_lights", -1)), str(get_viewport().get_camera_3d())])
		b.check(sl.lit <= int(Graphics.setting("street_lights", 0)), "%s: lit lamps within the tier cap" % s)
		await b.perf("%s night, street lights" % s)
	b.hour(12.0)
	RenderingServer.global_shader_parameter_set("wind_strength", 0.9)
	RenderingServer.global_shader_parameter_set("wind_gust", 0.6)
	var w: Array = await b.spot("street")
	await b.shot("wind_a", w[0], w[1] + Vector3.UP * 5.0, 1.0)
	await b.shot("wind_b", w[0], w[1] + Vector3.UP * 5.0, 0.6)
	b.finish("street_light_look.txt")
