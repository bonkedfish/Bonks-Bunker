# YardsLook — D-149 yards and fences: wood / chain-link / picket fences (some panels missing or leaning), hoses,
# bikes, toys, grills, lawn chairs and laundry lines round the generated houses. Before (the new pieces hidden) /
# after in a street, the downtown block and the middle of the map, with perf; a back yard and a front yard up close.
# Results: tests/_look/yards_result.txt (ends with the failure count); yards_*.png.
# Depends on: tests/look_bench.gd, the D-149 cell bake.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const NEW := ["fence_wood", "fence_picket", "fence_chain", "yard_", "laundry_line"]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz yards", "yards")
	b.hour(11.0)
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		var counts := {}
		for p: String in NEW:
			counts[p] = b.count_named([p])
		b.lines.append("%s: %s" % [spot, counts])
		var fwd: Vector3 = (v[1] - v[0]).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		var yard_view := [v[0] + Vector3.UP * 4.0 - side * 3.0, v[0] + side * 22.0 + fwd * 8.0 + Vector3.DOWN * 1.5]
		b.set_named(NEW, false)
		await b.shot(spot + "_before", yard_view[0], yard_view[1])
		b.look(v[0], v[1])
		var p0: Dictionary = await b.perf("%s before (high)" % spot)
		b.set_named(NEW, true)
		await b.shot(spot + "_after", yard_view[0], yard_view[1])
		b.look(v[0], v[1])
		var p1: Dictionary = await b.perf("%s after (high)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc)])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: yards cost under 1 ms of GPU" % spot)
		if spot == "street":
			var total := 0
			for p: String in NEW:
				total += int(counts[p])
			b.check(int(counts["fence_wood"]) + int(counts["fence_chain"]) + int(counts["fence_picket"]) > 0 and int(counts["yard_"]) > 0,
				"fences and yard things near home (%d pieces)" % total)
			var leaning := 0
			for cell: Node in b.streamer.near_loaded.values():
				leaning += cell.find_children("fence_*_1_*", "MultiMeshInstance3D", true, false).size() + cell.find_children("fence_*_2_*", "MultiMeshInstance3D", true, false).size()
			b.check(leaning > 0, "some fence panels lean (%d leaning batches)" % leaning)
	for what: Array in [["fence_wood", "back"], ["yard_", "front"], ["laundry_line", "laundry"]]:
		var at := _nearest(str(what[0]), b.me.global_position)
		if at == Vector3.INF:
			continue
		await b.go(at + Vector3.UP * 20.0)
		b.set_named(NEW, false)
		await b.shot("close_" + str(what[1]) + "_before", at + Vector3(7.0, 6.0, 7.0), at + Vector3.UP * 0.6)
		b.set_named(NEW, true)
		await b.shot("close_" + str(what[1]), at + Vector3(7.0, 6.0, 7.0), at + Vector3.UP * 0.6)
	b.finish("yards_result.txt")


func _nearest(prefix: String, at: Vector3) -> Vector3:
	var best := Vector3.INF
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children(prefix + "*", "MultiMeshInstance3D", true, false):
			var mmi := g as MultiMeshInstance3D
			for i in mmi.multimesh.instance_count:
				var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
				if best == Vector3.INF or p.distance_to(at) < best.distance_to(at):
					best = p
	return best
