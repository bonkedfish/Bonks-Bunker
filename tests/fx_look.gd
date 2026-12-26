# FxLook — D-154 fire, steam and water: at street / downtown / mid, how many fires / steam vents / drips are running
# near the camera and what they cost (Fx hidden vs shown); at dusk, a barrel fire (or a burned house) with its
# flickering light, a steam vent and a dripping gutter in the rain, before (Fx hidden) / after.
# Results: tests/_look/fx_result.txt (ends with the failure count); fx_*.png.
# Depends on: tests/look_bench.gd, FxDirector ("Fx"), the D-154 cell bake (FxSpots).
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var fx: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz fx", "fx")
	b.hour(20.5)
	fx = get_tree().root.find_child("Fx", true, false)
	b.check(fx != null, "FxDirector is in the world")
	if fx == null:
		b.finish("fx_result.txt")
		return
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		await get_tree().create_timer(1.5).timeout
		b.lines.append("%s: fires %d (spots %d), steam spots %d, drip spots %d" % [spot, fx.lit, fx._fire_spots.size(), fx._steam_spots.size(), fx._drip_spots.size()])
		b.look(v[0], v[1])
		fx.visible = false
		var p0: Dictionary = await b.perf("%s fx hidden (high)" % spot)
		fx.visible = true
		var p1: Dictionary = await b.perf("%s fx shown (high)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc)])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: fire / steam / drips cost under 1 ms of GPU" % spot)
		b.check(fx.lit <= fx.fires.size(), "%s: fires within the tier cap (%d / %d)" % [spot, fx.lit, fx.fires.size()])
	var found := 0
	for what: String in ["fire", "steam", "drip"]:
		var at := _find(what)
		if at == Vector3.INF:
			b.lines.append("no %s spot in the loaded cells" % what)
			continue
		await b.go(at + Vector3.UP * 20.0)
		b.hour(20.5 if what == "fire" else 11.0)  # fire glow at dusk, steam / drips by day
		if what == "drip":
			b.weather("rain", true)
		var from := _clear_view(at, 3.5) if what != "drip" else at + Vector3(1.8, -1.5, 1.8)
		b.look(from, at)  # FxDirector works round the camera
		await get_tree().create_timer(1.5).timeout
		var running: int = fx.lit if what == "fire" else (fx._steam_spots.size() if what == "steam" else fx._drip_spots.size())
		b.lines.append("%s at %s: %d running near it" % [what, at, running])
		if running > 0:
			found += 1
		fx.visible = false
		await b.shot("before_" + what, from, at, 1.0)
		fx.visible = true
		await b.shot("after_" + what, from, at, 1.5)
		b.weather("clear", true)
	b.check(found >= 2, "fire / steam / drip running at a spot found in the loaded cells (%d of 3)" % found)
	b.finish("fx_result.txt")


# A camera spot `dist` out and a little up with a clear line to the target.
func _clear_view(target: Vector3, dist: float) -> Vector3:
	var space := get_viewport().world_3d.direct_space_state
	for i in 8:
		var a := i * TAU / 8.0
		var from := target + Vector3(cos(a) * dist, 1.2, sin(a) * dist)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(target + Vector3.UP * 0.3, from, 1)).is_empty() \
				and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, target + Vector3.UP * 0.3, 1)).is_empty():
			return from
	return target + Vector3(dist * 0.7, 1.2, dist * 0.7)


# The nearest spot of a kind in the loaded cells: a lit barrel (the burned-house fires sit inside walls), a steaming
# manhole, a drip.
func _find(what: String) -> Vector3:
	var best := Vector3.INF
	var me: Vector3 = b.me.global_position
	for cell: Node in b.streamer.near_loaded.values():
		var pts: Array[Vector3] = []
		var holder := cell.get_node_or_null("FxSpots")
		if holder:
			for sp: Array in holder.get_meta("spots", []):
				if what == "drip" and sp[0] == "drip":
					pts.append(sp[1])
		if what != "drip":
			var pattern := "barrel_*" if what == "fire" else "manhole_*"
			var chance := float(fx.c.barrel_lit_chance) if what == "fire" else float(fx.c.manhole_steam_chance)
			for g: Node in cell.find_children(pattern, "MultiMeshInstance3D", true, false):
				var mmi := g as MultiMeshInstance3D
				for i in mmi.multimesh.instance_count:
					var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
					if fx._hash01(p) <= chance:
						pts.append(p)
		for p in pts:
			if best == Vector3.INF or p.distance_to(me) < best.distance_to(me):
				best = p
	return best
