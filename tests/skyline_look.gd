# SkylineLook — D-159 landmark silhouettes (steeples, bell tower, silos, water towers, masts) on real OSM features.
# One run on the D-159 bake: each view twice, "before" with every Skyline / SkylineFar mesh hidden and "after" with
# them shown. For each spot: a far shot from ~400 m (the target cell is a far shell there - the cheap version) and a
# near shot from ~60 m, from the sun's side (the game's sun sits in the north-west); the spots are the real OSM
# features the D-159 rules match.
# Checks (after): every rule that made a piece has an example; the near piece collides (a ray down hits above the
# ground) for silo / water tower / mast. Perf at street / country / mid.
# Results: tests/_look/skyline_result.txt; skyline_<spot>_<far|near>_<before|after>.png.
# Depends on: tests/look_bench.gd, the D-159 bake (index.json "skyline").
extends Node

const Bench := preload("res://tests/look_bench.gd")
# name: [x, z, look-at height above ground, view direction (from the target toward the camera)]
const SPOTS := {
	"carillon": [653.0, -1995.0, 16.0, Vector2(-0.4, -1.0)],
	"campus_churches": [849.0, -2306.0, 12.0, Vector2(-0.8, -0.6)],
	"big_church": [2279.0, -1949.0, 12.0, Vector2(-0.5, -1.0)],
}

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	var ex: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json").get("skyline", {})
	await b.start("zz skyline", "skyline")
	b.hour(13.0)
	if true:
		b.lines.append("examples %s" % JSON.stringify(ex))
		b.check(ex.has("church_steeple") and ex.has("bell_tower"), "examples of steeples and the bell tower")
		var space_ok := true
		for id: String in ex:
			var e: Array = ex[id]
			if id in ["silo", "water_tower", "mast", "communication_tower"]:
				await b.go(Vector3(e[0], e[1] + 2.0, e[2] + 15.0))
				var hit := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
					Vector3(e[0], e[1] + 60.0, e[2]), Vector3(e[0], e[1] - 2.0, e[2]), 1))
				space_ok = space_ok and not hit.is_empty() and float(hit.position.y) > float(e[1]) + 2.0
		b.check(space_ok, "silos / water towers / masts collide")
	for spot: String in SPOTS:
		var s: Array = SPOTS[spot]
		await b.go(Vector3(s[0], 30.0, s[1]) + Vector3((s[3] as Vector2).normalized().x, 0.0, (s[3] as Vector2).normalized().y) * 30.0)  # its cells loaded, for the ground height
		var d: Vector2 = (s[3] as Vector2).normalized()
		var g: float = b.ground_y(Vector3(s[0] + d.x * 30.0, 0.0, s[1] + d.y * 30.0))  # beside it, not on its roof / steeple
		var to := Vector3(s[0], g + float(s[2]), s[1])
		for range_m: float in [400.0, 60.0]:
			var from := Vector3(s[0] + d.x * range_m, 0.0, s[1] + d.y * range_m)
			await b.go(from + Vector3.UP * 2.0)
			from.y = b.ground_y(from) + (22.0 if range_m > 100.0 else 2.0)  # far: over the trees, as from a roof
			var view := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				to + (from - to).normalized() * 12.0, from, 1))
			if not view.is_empty():
				from = (view.position as Vector3) + (to - from).normalized() * 0.5
			for phase: String in ["before", "after"]:
				for n: Node in get_tree().root.find_children("Skyline*", "MeshInstance3D", true, false):
					(n as MeshInstance3D).visible = phase == "after"
				await b.shot("%s_%s_%s" % [spot, "far" if range_m > 100.0 else "near", phase], from, to, 2.0)
	for spot: String in ["street", "country", "mid"]:
		await b.spot(spot)
		for phase: String in ["before", "after"]:
			for n: Node in get_tree().root.find_children("Skyline*", "MeshInstance3D", true, false):
				(n as MeshInstance3D).visible = phase == "after"
			await b.perf("%s %s (high)" % [spot, phase])
	b.finish("skyline_result.txt")
