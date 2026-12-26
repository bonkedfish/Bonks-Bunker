# NatureLook — D-160 ground clutter and farmland: twigs, rocks, dead grass, leaf litter and fallen branches, crop
# rows (corn / soy) with far strips and weedy edges, windbreaks, center pivots, tractors, new tree species and dead
# trees, dead grass mixed into the 3D grass. Phase "after" when index.json has "nature", else "before"; the views
# are fixed (the country spot and points round it) so both phases frame the same ground; after also shoots the
# first pivot / tractor / corn / soy / branch the bake made.
# Checks (after): crops, edges and litter placed; a pivot tower and a tractor collide; corn instances in the loaded
# cells. Perf at street / country / mid.
# Results: tests/_look/nature_result_<phase>.txt; nature_<view>_<phase>.png. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	var ex: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json").get("nature", {})
	var phase := "after" if not ex.is_empty() else "before"
	await b.start("zz nature " + phase, "nature")
	b.hour(16.5)
	b.lines.append("phase " + phase)
	var v: Array = await b.spot("country")
	var eye: Vector3 = v[0]
	await b.shot("country_%s" % phase, eye, v[1])
	await b.shot("country_low_%s" % phase, eye + Vector3(0, -0.9, 0), eye + Vector3(-12, -1.6, 9))
	await b.shot("country_high_%s" % phase, eye + Vector3(0, 25, 0), eye + Vector3(90, -8, -60))
	if phase == "after":
		b.lines.append("examples %s" % JSON.stringify(ex))
		b.check(ex.has("corn") or ex.has("soy"), "crop rows placed")
		b.check(ex.has("twigs") and ex.has("rocks") and ex.has("dead_grass"), "twigs, rocks and dead grass placed")
		for k: String in ["corn", "soy", "pivot", "tractor", "branch", "leaf_litter", "windbreak_tree"]:
			if not ex.has(k):
				b.lines.append("no example of %s" % k)
				continue
			var p := Vector3(ex[k][0], 0.0, ex[k][1])
			await b.go(p + Vector3(0, 40, 0))
			p.y = b.ground_y(p + Vector3(6.0, 0.0, 6.0))  # beside it: a ray straight down would land on its top
			var far := k in ["pivot", "windbreak_tree"]
			var from := p + Vector3(9.0, 3.0, 11.0) * (2.5 if far else (0.5 if k in ["branch", "leaf_litter"] else 1.0))
			from.y = b.ground_y(from) + (4.0 if far else 1.6)
			await b.shot("%s_after" % k, from, p + Vector3.UP * (2.0 if far else 0.4))
			if k in ["pivot", "tractor"]:
				var hit := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
					p + Vector3(0, 0.8, 6.0), p + Vector3(0, 0.8, -6.0), 1))
				var hit2 := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
					p + Vector3(6.0, 1.2, 0), p + Vector3(-6.0, 1.2, 0), 1))
				b.check(not hit.is_empty() or not hit2.is_empty(), "%s collides" % k)
		await b.spot("country")
		b.lines.append("corn / soy strips in the loaded cells: %d" % b.count_named(["corn", "soy"]))
	for spot: String in ["street", "country", "mid"]:
		await b.spot(spot)
		await b.perf("%s %s (high)" % [spot, phase])
	b.finish("nature_result_%s.txt" % phase)
