# VehicleLook — D-163 worn cars (faded paint, dirt, dents, smashed glass; vines, open trunks with spilled things).
# Phase "after" when index.json has "vehicles" (VehicleWear's first vine / trunk car), else "before". The views are
# the first few cars the street spot's loaded cells hold (same placements before and after - only their variant
# changes), plus, after, the first car with vines and the first open trunk. Perf at street / country / mid.
# Results: tests/_look/vehicle_result_<phase>.txt; vehicle_<n>_<phase>.png. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	var ex: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json").get("vehicles", {})
	var phase := "after" if not ex.is_empty() else "before"
	await b.start("zz vehicles " + phase, "vehicle")
	b.hour(11.0)
	b.lines.append("phase " + phase)
	await b.spot("street")
	var cars: Array = []  # world transforms of the first cars found, nearest blocks first
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children("car_*", "MultiMeshInstance3D", true, false):
			var mmi := g as MultiMeshInstance3D
			for i in mini(mmi.multimesh.instance_count, 2):
				cars.append(mmi.global_transform * mmi.multimesh.get_instance_transform(i))
	cars.sort_custom(func(x: Transform3D, y: Transform3D) -> bool: return x.origin.x + x.origin.z * 0.001 < y.origin.x + y.origin.z * 0.001)
	b.lines.append("cars found: %d" % cars.size())
	for i in mini(cars.size(), 4):
		var t: Transform3D = cars[i]
		var fwd := t.basis.z.normalized()
		var side := t.basis.x.normalized()
		var from := t.origin + fwd * 3.5 + side * 3.5 + Vector3.UP * 1.6
		await b.go(from)
		await b.shot("%d_%s" % [i, phase], from, t.origin + Vector3.UP * 0.7)
	if phase == "after":
		b.lines.append("examples %s" % JSON.stringify(ex))
		for k: String in ["vines", "trunk"]:
			if not ex.has(k):
				b.lines.append("no example of %s" % k)
				continue
			var p := Vector3(ex[k][0], ex[k][1], ex[k][2])
			var back := Vector3(ex[k][3], 0.0, ex[k][4])  # toward the car's rear for the trunk, its side for vines
			var from := p + back * 4.5 + back.cross(Vector3.UP) * 2.0 + Vector3.UP * 1.7
			await b.go(from)
			await b.shot("%s_after" % k, from, p + Vector3.UP * 0.6)
	for spot: String in ["street", "country", "mid"]:
		await b.spot(spot)
		await b.perf("%s %s (high)" % [spot, phase])
	b.finish("vehicle_result_%s.txt" % phase)
