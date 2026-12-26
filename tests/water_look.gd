# WaterLook — D-143 rivers and lakes: the Cottonmill lake shore before (the D-047 look: no silt, sharp reflection,
# no close ripples, no foam - set on the shared material) / after (water.json), calm and in rain (rings); the low
# tier (no fine ripples, no foam). Perf at the shore before / after, then the street, an interior and the middle of
# the map. Foliage sway was D-137 (wind in the shaders, no extra draws) - re-checked here only by eye in the shots.
# Results: tests/_look/water_result.txt (ends with the failure count); water_*.png.
# Depends on: tests/look_bench.gd, the D-143 water material (world/generated/cells/materials/water.tres).
extends Node

const Bench := preload("res://tests/look_bench.gd")
const LAKE := Vector3(-3450.0, 0.0, -2450.0)  # Cottonmill lake east arm (water.json override rect)

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz water", "water")
	b.hour(16.5)
	await b.go(LAKE + Vector3(0, 80, 0))
	var view := _shore_view()
	b.check(not view.is_empty(), "found a lake shore near Cottonmill")
	if view.is_empty():
		b.finish("water_result.txt")
		return
	var mat := _water_material()
	b.check(mat != null, "water uses the shared ShaderMaterial")
	var after := {}
	var data: Dictionary = DataLoader.load_json("res://data/map/water.json").shader
	for k: String in ["turbidity", "reflect_rough", "fine_scale", "foam_depth_m", "specular"]:
		after[k] = float(data[k])
	b.lines.append("water material %s, turbidity in it: %s" % [mat.resource_path, mat.get_shader_parameter("turbidity")])
	b.check(mat.get_shader_parameter("turbidity") != null, "D-143 params reached the baked material")
	var low_view := [view[0] + Vector3.UP * 1.5, Vector3(view[2].x, view[1].y + 0.3, view[2].z)]  # down into the water 3 m out
	_old(mat, true)
	await b.shot("shore_before", view[0], view[1])
	await b.shot("near_before", low_view[0], low_view[1])
	var w0: Dictionary = await b.perf("lake shore before (high)")
	_old(mat, false, after)
	await b.shot("shore_after", view[0], view[1])
	await b.shot("near_after", low_view[0], low_view[1])
	var w1: Dictionary = await b.perf("lake shore after (high)")
	b.lines.append("water cost: GPU %+.2f ms" % (float(w1.gpu) - float(w0.gpu)))
	b.check(float(w1.gpu) - float(w0.gpu) < 1.0, "water look costs under 1 ms of GPU")
	b.weather("rain", true)
	await b.shot("shore_rain", low_view[0], low_view[1], 2.0)
	await b.perf("lake shore raining (high)")
	b.weather("clear", true)

	await b.spot("street")
	await b.perf("street (high)")
	await b.spot("interior")
	await b.perf("interior (high)")
	await b.spot("mid")
	await b.perf("mid-map (high)")

	Graphics.choice = "low"
	Graphics._apply()
	await b.go(LAKE + Vector3(0, 80, 0))
	await b.shot("shore_low", view[0], view[1])
	await b.perf("lake shore (low)")
	b.finish("water_result.txt")


func _old(mat: ShaderMaterial, before: bool, after := {}) -> void:
	mat.set_shader_parameter("turbidity", 0.0 if before else after.turbidity)
	mat.set_shader_parameter("reflect_rough", 0.08 if before else after.reflect_rough)
	mat.set_shader_parameter("fine_scale", 0.0 if before else after.fine_scale)
	mat.set_shader_parameter("foam_depth_m", 0.0 if before else after.foam_depth_m)
	mat.set_shader_parameter("specular", 0.6 if before else after.specular)


func _water_material() -> ShaderMaterial:
	for cell: Node in b.streamer.near_loaded.values():
		var w := cell.get_node_or_null("Water") as MeshInstance3D
		if w:
			return w.material_override as ShaderMaterial
	return null


# [eye, target]: a water point near LAKE (ray on the water layer, 32), then out along +x / -x / +z / -z until the
# water ends; the eye stands 4 m up the bank, 1.7 m up, looking back over the water.
func _shore_view() -> Array:
	var space: PhysicsDirectSpaceState3D = b.me.get_world_3d().direct_space_state
	for r in 12:
		for a in 8:
			var p := LAKE + Vector3.FORWARD.rotated(Vector3.UP, TAU * a / 8.0) * r * 15.0
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 200.0, p + Vector3.DOWN * 200.0, 32))
			if hit.is_empty():
				continue
			var w: Vector3 = hit.position
			for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				for k in 60:
					var q := w + d * (k * 1.0)
					if space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 50.0, q + Vector3.DOWN * 50.0, 32)).is_empty():
						var bank := q + d * 4.0
						bank.y = b.ground_y(bank) + 1.7
						return [bank, w + Vector3.DOWN * 0.3, q - d * 3.0]
	return []
