# StreetLook — D-147 utility and street objects: power lines between the poles (near + far), a fallen span,
# mailboxes, stop signs, bus benches, parking meters and newspaper boxes from the map import. Before (the new
# pieces hidden) / after in a street, the dense downtown block and the middle of the map, with perf for each.
# Results: tests/_look/street_result.txt (ends with the failure count); street_*.png.
# Depends on: tests/look_bench.gd, the D-147 cell bake (rebuild_home_mid + rebuild_downtown or a full build).
extends Node

const Bench := preload("res://tests/look_bench.gd")
const NEW := ["mailbox_", "stop_sign_", "bus_bench_", "parking_meter_", "news_box_", "PowerLines"]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz street", "street")
	b.hour(10.5)
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		var counts := {}
		for p: String in NEW:
			counts[p] = b.count_named([p])
		b.lines.append("%s: %s" % [spot, counts])
		b.set_named(NEW, false)
		await b.shot(spot + "_before", v[0], v[1])
		var p0: Dictionary = await b.perf("%s before (high)" % spot)
		b.set_named(NEW, true)
		await b.shot(spot + "_after", v[0], v[1])
		var p1: Dictionary = await b.perf("%s after (high)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls, %+.0f MB" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc), float(p1.vram_mb) - float(p0.vram_mb)])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: street objects cost under 1 ms of GPU" % spot)
		if spot == "street":
			b.check(int(counts["PowerLines"]) > 0, "power line spans near home (%d)" % counts["PowerLines"])
			b.check(int(counts["mailbox_"]) > 0, "mailboxes near home (%d)" % counts["mailbox_"])
			var up := [v[0], v[0] + (v[1] - v[0]).normalized() * 20.0 + Vector3.UP * 7.0]
			await b.shot("wires_up", up[0], up[1])
			var side: Vector3 = (v[1] - v[0]).cross(Vector3.UP).normalized()
			await b.shot("curb", v[0] + side * 2.0 + Vector3.DOWN * 0.3, v[0] + side * 7.0 + (v[1] - v[0]).normalized() * 6.0 + Vector3.DOWN * 1.2)
		if spot == "downtown":
			b.check(int(counts["parking_meter_"]) + int(counts["news_box_"]) > 0, "meters / news boxes downtown (%d / %d)" % [counts["parking_meter_"], counts["news_box_"]])
			var side: Vector3 = (v[1] - v[0]).cross(Vector3.UP).normalized()
			await b.shot("downtown_curb", v[0] + side * 1.0, v[0] + side * 8.0 + (v[1] - v[0]).normalized() * 8.0 + Vector3.DOWN * 1.3)
	var stop := _nearest_instance("stop_sign_", b.me.global_position)
	if stop != Vector3.INF:
		await b.go(stop + Vector3.UP * 20.0)
		await b.shot("stop_sign", stop + Vector3(3.0, 1.8, 3.0), stop + Vector3.UP * 1.8)
	var fallen := _fallen_span()
	b.lines.append("fallen span at %s" % fallen)
	if fallen != Vector3.INF:
		await b.go(fallen + Vector3.UP * 20.0)
		await b.shot("fallen_line", fallen + Vector3(8.0, 4.0, 8.0), fallen + Vector3.DOWN * 3.0)
	Graphics.choice = "low"
	Graphics._apply()
	var v2: Array = await b.spot("downtown")
	await b.shot("downtown_low", v2[0], v2[1])
	await b.perf("downtown (low)")
	b.finish("street_result.txt")


func _nearest_instance(prefix: String, at: Vector3) -> Vector3:
	var best := Vector3.INF
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children(prefix + "*", "MultiMeshInstance3D", true, false):
			var mmi := g as MultiMeshInstance3D
			for i in mmi.multimesh.instance_count:
				var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
				if best == Vector3.INF or p.distance_to(at) < best.distance_to(at):
					best = p
	return best


# World start of the first fallen span in the loaded cells (custom data g = 1).
func _fallen_span() -> Vector3:
	for cell: Node in b.streamer.near_loaded.values():
		var mmi := cell.get_node_or_null("PowerLines") as MultiMeshInstance3D
		if mmi == null:
			continue
		for i in mmi.multimesh.instance_count:
			if mmi.multimesh.get_instance_custom_data(i).g > 0.5:
				return mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
	return Vector3.INF
