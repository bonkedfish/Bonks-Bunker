# DamageLook — D-157 building damage states (wall holes, burned shells, caved porches; boarded / burned / caved
# roofs were already there). Two phases on the same buildings:
#   after  (index.json house_examples has shell / holed / porch_caved): a shot of each, the positions saved to
#          tests/_look/damage_examples.json; checks - no roof over a shell (a ray from above reaches the ground
#          inside), the wall behind a hole still blocks (collision unchanged), the door front of a caved-porch house
#          is still on the navmesh; perf at street / country / mid.
#   before (the bake with the new states off, damage_examples.json present and no examples in the index): the same
#          shots + perf.
# Results: tests/_look/damage_result_<phase>.txt; damage_<kind>_<phase>.png.
# Depends on: tests/look_bench.gd, the D-157 bake (index.json house_examples).
extends Node

const Bench := preload("res://tests/look_bench.gd")
const KINDS := ["shell", "holed", "porch_caved"]
const SAVED := "res://tests/_look/damage_examples.json"

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	var ex: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json").get("house_examples", {})
	var phase := "after" if ex.has("shell") or ex.has("holed") or ex.has("porch_caved") else "before"
	await b.start("zz damage " + phase, "damage")
	b.hour(11.0)
	b.lines.append("phase " + phase)
	var spots := {}
	if phase == "after":
		for k: String in KINDS:
			if ex.has(k):
				spots[k] = ex[k]
		var f := FileAccess.open(SAVED, FileAccess.WRITE)
		f.store_string(JSON.stringify(spots))
		f.close()
	else:
		spots = DataLoader.load_json(SAVED)
	b.check(spots.size() >= 2, "examples of the new states (%s)" % [spots.keys()])
	for k: String in KINDS:
		if not spots.has(k):
			continue
		var e: Array = spots[k]
		var p := Vector3(e[0], e[1], e[2])
		var out := Vector3(e[3], 0.0, e[4])
		await b.go(p + out * 6.0 + Vector3.UP * 3.0)
		var high := k == "shell"
		var from := p + out * (9.0 if high else 6.0) + out.cross(Vector3.UP) * (3.0 if k == "holed" else 1.5) + Vector3.UP * (7.0 if high else 1.8)
		var to := p - out * (3.0 if high else 0.0) + Vector3.UP * (0.5 if high else 1.3)
		var view := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			to + out * 0.4, from, 1))
		if not high and not view.is_empty():  # something (a neighbour's wall, a tree) between: stand just in front of it
			from = (view.position as Vector3) + (to - from).normalized() * 0.4
		await b.shot("%s_%s" % [k, phase], from, to)
		if phase != "after":
			continue
		var space := get_viewport().world_3d.direct_space_state
		match k:
			"shell":
				var inside := p - out * 3.0
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(inside + Vector3.UP * 30.0, inside + Vector3.DOWN * 5.0, 1))
				b.check(not hit.is_empty() and float(hit.position.y) < p.y + 1.5, "shell: no roof - a ray from above lands inside at %.1f m (ground %.1f)" % [float(hit.get("position", Vector3.ZERO).y), p.y])
			"holed":
				var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + out * 2.0 + Vector3.UP * 1.3, p - out * 2.0 + Vector3.UP * 1.3, 1))
				b.check(not wall.is_empty(), "holed: the wall still collides")
			"porch_caved":
				var map := get_viewport().world_3d.navigation_map
				var front := p + out * 4.0
				var q := NavigationServer3D.map_get_closest_point(map, front)
				b.check(q.distance_to(front) < 2.5, "caved porch: the ground in front of the door is still on the navmesh (%.2f m)" % q.distance_to(front))
	for spot: String in ["street", "country", "mid"]:
		var v: Array = await b.spot(spot)
		await b.perf("%s %s (high)" % [spot, phase])
		await b.shot("%s_%s" % [spot, phase], v[0], v[1])
	b.finish("damage_result_%s.txt" % phase)
