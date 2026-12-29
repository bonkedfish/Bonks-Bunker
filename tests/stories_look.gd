# StoriesLook — D-150 abandoned stories (car with open doors and bags, barricaded house with a note, picnic, burned
# camp, blood trail): before (pieces hidden) / after perf in a street, the downtown block and the middle of the map,
# and a close shot of each kind of scene found near the player. Story decals are counted by name (blood_drag_*).
# Results: tests/_look/stories_result.txt (ends with the failure count); stories_*.png.
# Depends on: tests/look_bench.gd, the D-150 cell bake.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const KINDS := [["story_suitcase", "car"], ["story_sandbags", "barricade"], ["story_blanket", "picnic"], ["story_fire_ring", "camp"], ["blood_drag_", "trail"]]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz stories", "stories")
	b.hour(11.0)
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		var counts := {}
		counts["story_"] = b.count_named(["story_"])
		counts["notes"] = _nodes("StoryNote_").size()
		counts["blood_drag"] = _nodes("blood_drag_").size()
		b.lines.append("%s: %s" % [spot, counts])
		_show(false)
		var p0: Dictionary = await b.perf("%s before (high)" % spot)
		_show(true)
		var p1: Dictionary = await b.perf("%s after (high)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc)])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: stories cost under 1 ms of GPU" % spot)
		if spot == "street":
			b.check(int(counts["story_"]) > 0, "story scenes near home (%d prop batches)" % int(counts["story_"]))
	var found := 0
	for k: Array in KINDS:
		var at := _nearest(str(k[0]), b.me.global_position)
		if at == Vector3.INF:
			b.lines.append("no %s scene loaded near the player" % k[1])
			continue
		found += 1
		await b.go(at + Vector3.UP * 20.0)
		var from := _clear_view(at + Vector3.UP * 0.5)
		_show(false)
		await b.shot("before_" + str(k[1]), from, at + Vector3.UP * 0.5)
		_show(true)
		await b.shot("after_" + str(k[1]), from, at + Vector3.UP * 0.5)
	b.check(found >= 3, "at least 3 kinds of scene found (%d)" % found)
	b.finish("stories_result.txt")


# A camera spot 7 m out and 3.5 m up with nothing between it and the target (not inside the house a door scene is on).
func _clear_view(target: Vector3) -> Vector3:
	var space := get_viewport().world_3d.direct_space_state
	for a in 8:
		var from := target + Vector3(cos(a * TAU / 8.0) * 7.0, 3.5, sin(a * TAU / 8.0) * 7.0)
		var q := PhysicsRayQueryParameters3D.create(target, from, 1)
		if space.intersect_ray(q).is_empty():
			return from
	return target + Vector3(5.0, 3.0, 5.0)


func _nodes(prefix: String) -> Array[Node]:
	var out: Array[Node] = []
	for cell: Node in b.streamer.near_loaded.values():
		out.append_array(cell.find_children(prefix + "*", "VisualInstance3D", true, false))
	return out


func _show(on: bool) -> void:
	b.set_named(["story_"], on)
	for prefix: String in ["StoryNote_", "blood_drag_"]:
		for n: Node in _nodes(prefix):
			(n as VisualInstance3D).visible = on


func _nearest(prefix: String, at: Vector3) -> Vector3:
	var best := Vector3.INF
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children(prefix + "*", "", true, false):
			var pts: Array[Vector3] = []
			if g is MultiMeshInstance3D:
				var mmi := g as MultiMeshInstance3D
				for i in mmi.multimesh.instance_count:
					pts.append(mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin)
			elif g is Node3D:
				pts.append((g as Node3D).global_position)
			for p in pts:
				if best == Vector3.INF or p.distance_to(at) < best.distance_to(at):
					best = p
	return best
