# NaturePushLook — D-174: (1) grass / crop rows bending round a player standing in them - the bench's country spot,
# the player put 4 m in front of the camera, a shot with the push off (PlantReactor paused, push globals zeroed) and
# on; (2) heat shimmer over the nearest burning barrel - a shot and the haze count. Results:
# tests/_look/nature_push_look.txt; nature_push_<off|on>.png, nature_heat.png. Depends on: tests/look_bench.gd,
# GrassField, FxDirector.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz nature push", "nature_push")
	b.hour(15.0)
	var v: Array = await b.spot("country")
	var fwd := ((v[1] as Vector3) - (v[0] as Vector3))
	fwd.y = 0.0
	fwd = fwd.normalized()
	var stand := (v[0] as Vector3) + fwd * 4.0
	var q := PhysicsRayQueryParameters3D.create(stand + Vector3.UP * 20.0, stand + Vector3.DOWN * 20.0, 1)
	var hit := (b.me as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		stand = hit.position
	b.me.global_position = stand + Vector3.UP * 0.1
	var eye := (v[0] as Vector3) + Vector3.UP * 0.3
	var react := get_tree().root.find_child("PlantReactor", true, false) as PlantReactor  # D-219
	react.set_process(false)
	for g: String in ["push_a", "push_b", "push_c", "push_d", "push_e", "push_f", "push_g", "push_h", "trample_info"]:
		RenderingServer.global_shader_parameter_set(g, Vector4.ZERO)
	await b.shot("off", eye, stand + Vector3.UP * 0.5, 3.0)
	react.set_process(true)
	await b.shot("on", eye, stand + Vector3.UP * 0.5, 1.0)
	b.check(react._near[0].w > 0.5, "the push global holds a player")
	var fx := get_tree().root.find_child("Fx", true, false) as FxDirector
	b.lines.append("haze pool %d (tier fx_heat %s)" % [fx.hazes.size(), str(Graphics.setting("fx_heat", -1))])
	for sp: String in ["street", "downtown", "mid", "interior"]:
		await b.spot(sp)
		await get_tree().create_timer(2.5).timeout
		if fx._fire_spots.size() > 0:
			break
	if fx._fire_spots.size() > 0:
		var fp: Vector3 = fx._fire_spots[0][0]
		b.me.global_position = fp + Vector3(4, 0.5, 0)
		await get_tree().create_timer(1.5).timeout
		await b.shot("heat", fp + Vector3(3.0, 1.2, 1.5), fp + Vector3.UP * 0.9, 2.0)
		var shown := 0
		for h in fx.hazes:
			shown += 1 if h.visible else 0
		b.check(shown <= fx.hazes.size() and (fx.hazes.is_empty() or shown > 0), "a fire near has its shimmer")
		await b.perf("by a fire, shimmer on")
	else:
		b.lines.append("no burning barrel near any bench spot")
	b.finish("nature_push_look.txt")
