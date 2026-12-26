# WindLook — D-151 wind motion: hanging blade signs, flags, chain-link (rattle), tarps on fences, ajar doors and loose
# papers / bags, all moved in shaders/wind_motion.gdshader by the weather wind. Checks: they move (frames 0.4 s
# apart differ more with the props' wind on than with only them frozen - the rest of the scene moves the same), they move more in a storm wind than in a calm one, and the
# cost per spot (street, downtown, mid) with the wind up. Before (props hidden) / after shots up close.
# Results: tests/_look/wind_result.txt (ends with the failure count); wind_*.png.
# Depends on: tests/look_bench.gd, the D-151 cell bake.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const FLAGS := ["flag_0_", "flag_1_", "flag_2_"]
const NEW := ["hanging_sign", "flag_0_", "flag_1_", "flag_2_", "fence_tarp", "door_ajar", "blowing_paper"]
# [name, name prefixes, camera distance, look-at offset from the instance origin]
const KINDS := [["hanging_sign", ["hanging_sign"], 3.5, Vector3(0, -0.4, 0.4)], ["flag", FLAGS, 6.0, Vector3(0, -0.45, 0)],
	["fence_tarp", ["fence_tarp"], 3.5, Vector3(0, 0.8, 0)], ["door_ajar", ["door_ajar"], 3.5, Vector3(0, 1.0, 0)],
	["blowing_paper", ["blowing_paper"], 1.8, Vector3(0, 0.05, 0)], ["fence_chain", ["fence_chain"], 2.5, Vector3(0, 0.8, 0)]]

var b: Node
var _focus := Vector2.ZERO  # screen point of the prop being measured


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz wind", "wind")
	b.hour(11.0)
	_wind(0.9, 0.6)
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		var counts := {}
		for p: String in NEW:
			counts[p] = b.count_named([p])
		b.lines.append("%s: %s" % [spot, counts])
		b.set_named(NEW, false)
		var p0: Dictionary = await b.perf("%s before (high, wind 0.9)" % spot)
		b.set_named(NEW, true)
		var p1: Dictionary = await b.perf("%s after (high, wind 0.9)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc)])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: wind props cost under 1 ms of GPU" % spot)
	await b.spot("downtown")  # the flags stand by the big downtown buildings
	var found := 0
	for k: Array in KINDS:
		var kname := str(k[0])
		var at := _nearest(k[1], b.me.global_position)
		if at == Vector3.INF:
			b.lines.append("no %s loaded near the player" % kname)
			continue
		found += 1
		await b.go(at + Vector3.UP * 20.0)
		var to: Vector3 = at + k[3]
		var from := _clear_view(to, float(k[2]))
		b.set_named(k[1], false)
		await b.shot("before_" + kname, from, to)
		b.set_named(k[1], true)
		await b.shot("after_" + kname, from, to)
		_wind(0.9, 0.6)
		_focus = b.cam.unproject_position(to)
		var grass := get_tree().root.find_child("Grass", true, false) as Node3D
		if grass:
			grass.visible = false  # blades round a ground-level paper would drown it out
		var storm := await _motion()
		_amount(k[1], 0.0)  # the same view with only these props frozen: the rest of the scene's motion is the baseline
		var still := await _motion()
		_amount(k[1], 1.0)
		_wind(0.03, 0.0)
		var calm := await _motion()
		_wind(0.9, 0.6)
		if grass:
			grass.visible = true
		b.lines.append("%s motion: storm %.4f, hidden %.4f, calm %.4f" % [kname, storm, still, calm])
		b.check(storm > still * 1.15 + 0.0003, "%s moves in the wind" % kname)
		if kname != "fence_chain":
			b.check(storm > calm, "%s moves more in a storm than in calm" % kname)
	b.check(found >= 4, "at least 4 kinds of wind prop found (%d)" % found)
	b.finish("wind_result.txt")


# Sets the wind straight on the globals (WeatherDirector only re-sends when the weather's wind changes).
func _wind(strength: float, gust: float) -> void:
	RenderingServer.global_shader_parameter_set("wind_strength", strength)
	RenderingServer.global_shader_parameter_set("wind_gust", gust)


# Freezes (0) / frees (1) the wind motion of the props named with these prefixes (their wind material's amount).
func _amount(prefixes: Array, a: float) -> void:
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children("*", "MultiMeshInstance3D", true, false):
			if prefixes.any(func(p: String) -> bool: return str(g.name).begins_with(p)):
				var m := (g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0) as ShaderMaterial
				if m:
					m.set_shader_parameter("amount", a)


# A camera spot `dist` out with a clear line to the target (not inside the building the prop is on).
func _clear_view(target: Vector3, dist: float) -> Vector3:
	var space := get_viewport().world_3d.direct_space_state
	for i in 8:
		var a := i * TAU / 8.0
		var from := target + Vector3(cos(a) * dist, 0.6, sin(a) * dist)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(target, from)).is_empty() \
				and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, target)).is_empty():
			return from
	return target + Vector3(dist * 0.7, 0.6, dist * 0.7)


# Mean absolute difference of a small box round the prop on screen (_focus) between frames 0.4 s apart (8 pairs).
func _motion() -> float:
	await get_tree().create_timer(0.5).timeout
	var total := 0.0
	for k in 8:
		await RenderingServer.frame_post_draw
		var a := _middle()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		var c := _middle()
		var sum := 0.0
		for i in range(0, a.size(), 12):
			sum += absf(float(a[i]) - float(c[i]))
		total += sum / (a.size() / 12.0) / 255.0
	return total / 8.0


func _middle() -> PackedByteArray:
	var img := get_viewport().get_texture().get_image()
	var w := img.get_width()
	var h := img.get_height()
	img.convert(Image.FORMAT_RGB8)
	var half := Vector2i(maxi(w / 16, 40), maxi(h / 16, 40))
	var c := Vector2i(clampi(int(_focus.x), half.x, w - half.x), clampi(int(_focus.y), half.y, h - half.y))
	return img.get_region(Rect2i(c - half, half * 2)).get_data()


func _nearest(prefixes: Array, at: Vector3) -> Vector3:
	var best := Vector3.INF
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children("*", "MultiMeshInstance3D", true, false):
			if not prefixes.any(func(p: String) -> bool: return str(g.name).begins_with(p)):
				continue
			var mmi := g as MultiMeshInstance3D
			for i in mmi.multimesh.instance_count:
				var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
				if best == Vector3.INF or p.distance_to(at) < best.distance_to(at):
					best = p
	return best
