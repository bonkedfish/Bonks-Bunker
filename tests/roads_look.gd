# RoadsLook — D-148 roads, curbs and buildings: crosswalks, manhole covers, storm drains, curb ramps, cracked and
# chipped lane paint, sidewalk-seam weeds; house numbers, doormats, window AC units, satellite dishes and storefront
# signs with missing letters. Run once on the old cells and once after the D-148 bake: shots are named _old / _new by
# whether storefront signs exist. In each run the toggleable pieces are also shot hidden (_off) / shown (_on).
# Perf (on vs off) in a street, the downtown block and the middle of the map.
# Results: tests/_look/roads_result_<old|new>.txt; roads_*.png. Depends on: tests/look_bench.gd, the D-148 bake.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const NEW := ["manhole_", "storm_drain_", "curb_ramp_", "crosswalk_", "StoreSign_"]

var b: Node
var tag := "old"


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz roads", "roads")
	b.hour(10.5)
	var st: Array = await b.spot("street")
	tag = "new" if _count_nodes("StoreSign_") + b.count_named(["manhole_"]) > 0 else "old"
	b.lines.append("phase %s" % tag)
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		var counts := {}
		for p: String in ["manhole_", "storm_drain_", "curb_ramp_"]:
			counts[p] = b.count_named([p])
		counts["crosswalk_"] = _count_nodes("crosswalk_")
		counts["StoreSign_"] = _count_nodes("StoreSign_")
		b.lines.append("%s: %s" % [spot, counts])
		_toggle(false)
		var p0: Dictionary = await b.perf("%s off (high)" % spot)
		_toggle(true)
		var p1: Dictionary = await b.perf("%s on (high)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc)])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: road / building details cost under 1 ms" % spot)
		var fwd: Vector3 = (v[1] - v[0]).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		await b.shot("%s_houses_%s" % [spot, tag], v[0] + Vector3.UP * 0.3 - side * 2.0, v[0] + side * 16.0 + fwd * 4.0 + Vector3.DOWN * 0.5)
		if spot == "street":
			await b.shot("paint_%s" % tag, v[0] + Vector3.DOWN * 0.2, v[0] + fwd * 7.0 + Vector3.DOWN * 1.6)
	if tag == "new":
		for what: Array in [["crosswalk_", 5.0], ["manhole_", 3.0], ["storm_drain_", 2.5], ["curb_ramp_", 2.5]]:
			var at := _nearest(str(what[0]), b.me.global_position)
			if at == Vector3.INF:
				b.check(false, "found a %s near the test spots" % what[0])
				continue
			await b.go(at + Vector3.UP * 20.0)
			var d: float = what[1]
			_toggle(false)
			await b.shot("%soff" % what[0], at + Vector3(d * 0.7, d * 0.8, d * 0.7), at)
			_toggle(true)
			await b.shot("%son" % what[0], at + Vector3(d * 0.7, d * 0.8, d * 0.7), at)
		var ex: Array = DataLoader.load_json("res://world/generated/cells/index.json").get("house_examples", {}).get("house", [])
		if ex.size() >= 5:
			var door := Vector3(ex[0], ex[1], ex[2])
			var out := Vector3(ex[3], 0.0, ex[4]).normalized()
			await b.go(door + Vector3.UP * 20.0)
			await b.shot("house_front", door + out * 5.5 + out.cross(Vector3.UP) * 1.5 + Vector3.UP * 1.6, door + Vector3.UP * 1.4)
			await b.shot("house_wall", door + out * 9.0 - out.cross(Vector3.UP) * 3.0 + Vector3.UP * 2.0, door + Vector3.UP * 2.0 - out.cross(Vector3.UP) * 3.0)
		var sign := _nearest_node("StoreSign_", b.me.global_position)
		if sign:
			await b.go(sign.global_position + Vector3.UP * 10.0)
			await b.shot("storefront", sign.global_position + sign.global_basis.z * 9.0 + Vector3.DOWN * 1.5, sign.global_position)
			b.lines.append("sign text '%s'" % (sign as Label3D).text)
	b.finish("roads_result_%s.txt" % tag)


func _toggle(on: bool) -> void:
	b.set_named(["manhole_", "storm_drain_", "curb_ramp_"], on)
	for cell: Node in b.streamer.near_loaded.values():
		for n: Node in cell.find_children("*", "", true, false):
			if (str(n.name).begins_with("crosswalk_") or str(n.name).begins_with("StoreSign_")) and n is Node3D:
				(n as Node3D).visible = on
	for cell: Node in b.streamer.near_loaded.values():
		for n in cell.get_children():
			if n is MeshInstance3D and str(n.name).begins_with("Street_") and (n as MeshInstance3D).material_override is ShaderMaterial:
				((n as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("paint_chips", 0.35 if on else 0.0)


func _count_nodes(prefix: String) -> int:
	var n := 0
	for cell: Node in b.streamer.near_loaded.values():
		n += cell.find_children(prefix + "*", "", true, false).size()
	return n


func _nearest_node(prefix: String, at: Vector3) -> Node3D:
	var best: Node3D = null
	for cell: Node in b.streamer.near_loaded.values():
		for n: Node in cell.find_children(prefix + "*", "Node3D", true, false):
			if best == null or (n as Node3D).global_position.distance_to(at) < best.global_position.distance_to(at):
				best = n
	return best


func _nearest(prefix: String, at: Vector3) -> Vector3:
	var nd := _nearest_node(prefix, at)
	var best := nd.global_position if nd and not nd is MultiMeshInstance3D else Vector3.INF
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children(prefix + "*", "MultiMeshInstance3D", true, false):
			var mmi := g as MultiMeshInstance3D
			for i in mmi.multimesh.instance_count:
				var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
				if best == Vector3.INF or p.distance_to(at) < best.distance_to(at):
					best = p
	return best
