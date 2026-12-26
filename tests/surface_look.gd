# SurfaceLook — D-141 surfaces and materials, before / after in the live world: fine detail grain (global
# detail_quality off vs on), the baked map decals (tire marks, oil, scorch; hidden vs shown), the worn gravel / dirt
# edge of the ground beside paving (shoulder_m 0 vs on), crack weeds (baked: compare with a pre-bake run), and pooled
# bullet holes on a house wall (per-cell cap). Before / after shots and perf in a street, an interior and the middle
# of the map; the low tier hides the decals and the grain.
# Results: tests/_look/surface_result.txt (ends with the failure count); surface_*.png.
# Depends on: tests/look_bench.gd, Graphics, BulletHoles, combat_world (_hole_at), the D-141 cell bake.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz surface", "surface")
	for t: String in ["low", "medium", "high"]:
		var tier: Dictionary = GraphicsRules.load_data().tiers[t]
		b.lines.append("tier %s: detail_grain %s, map_decal_m %.0f, bullet_holes %.0f" % [t, tier.detail_grain, tier.map_decal_m, tier.bullet_holes])
	b.check(not bool(GraphicsRules.load_data().tiers.low.detail_grain) and float(GraphicsRules.load_data().tiers.low.map_decal_m) == 0.0,
		"low tier: no grain, no map decals")
	b.hour(11.0)

	var st: Array = await b.spot("street")
	var decals := get_tree().get_nodes_in_group("map_decals")
	b.check(decals.size() > 0, "map decals baked into the loaded cells (%d)" % decals.size())
	var worst := 0
	var kinds := {}
	for cell: Node in b.streamer.near_loaded.values():
		var h := cell.get_node_or_null("Decals")
		if h:
			worst = maxi(worst, h.get_child_count())
			for d: Node in h.get_children():
				kinds[str(d.name).get_slice("_", 0)] = int(kinds.get(str(d.name).get_slice("_", 0), 0)) + 1
	var cap := int(DataLoader.load_json("res://data/art/decals.json").max_per_cell)
	b.check(worst <= cap, "no cell over max_per_cell (%d, worst %d) - kinds %s" % [cap, worst, kinds])
	var close := [st[0] + Vector3.UP * -0.6, st[0] + (st[1] - st[0]).normalized() * 4.0 + Vector3(0, -1.7, 0)]
	var perp: Vector3 = (st[1] - st[0]).cross(Vector3.UP).normalized()  # across the street: kerb, parkway, sidewalk, lawn
	var edge := [st[0] + perp * 2.0 + (st[1] - st[0]).normalized() * -3.0, st[0] + perp * 10.0 + Vector3(0, -1.7, 0)]
	var kerb := [st[0] + perp * 3.0 + Vector3.UP * 0.5, st[0] + perp * 6.5 + Vector3.DOWN * 1.7]  # kerb, parkway, sidewalk
	var dec: Node3D = null
	for d: Node in decals:
		if dec == null or (d as Node3D).global_position.distance_to(st[0]) < dec.global_position.distance_to(st[0]):
			dec = d as Node3D
	var dview := [dec.global_position + Vector3(2.0, 2.2, 2.0), dec.global_position] if dec else []

	_toggle(false)
	await b.shot("street_before", st[0], st[1])
	await b.shot("close_before", close[0], close[1])
	await b.shot("edge_before", edge[0], edge[1])
	await b.shot("kerb_before", kerb[0], kerb[1])
	if dec:
		await b.shot("decal_before", dview[0], dview[1])
	b.look(st[0], st[1])
	var s0: Dictionary = await b.perf("street before (high)")
	_toggle(true)
	await b.shot("street_after", st[0], st[1])
	await b.shot("close_after", close[0], close[1])
	await b.shot("edge_after", edge[0], edge[1])
	await b.shot("kerb_after", kerb[0], kerb[1])
	if dec:
		await b.shot("decal_after", dview[0], dview[1])
		b.lines.append("nearest decal: %s size %s at %s, cam %.1f m away" % [dec.name, (dec as Decal).size, dec.global_position, dview[0].distance_to(dec.global_position)])
		for kind in ["tire", "scorch"]:
			var best: Node3D = null
			for d: Node in decals:
				if str(d.name).begins_with(kind) and (best == null or (d as Node3D).global_position.distance_to(st[0]) < best.global_position.distance_to(st[0])):
					best = d as Node3D
			if best:
				await b.go(best.global_position + Vector3.UP * 20.0)
				await b.shot("decal_" + kind, best.global_position + Vector3(1.5, 6.0, 1.5), best.global_position)
				b.lines.append("nearest %s: %s size %s" % [kind, best.name, (best as Decal).size])
		await b.go(st[0] + Vector3.UP * 30.0)
	b.look(st[0], st[1])
	var s1: Dictionary = await b.perf("street after (high)")
	b.lines.append("street cost: GPU %+.2f ms, %+d draw calls" % [float(s1.gpu) - float(s0.gpu), int(s1.dc) - int(s0.dc)])
	b.check(float(s1.gpu) - float(s0.gpu) < 1.0, "surfaces cost under 1 ms of GPU in the street")

	var home := (get_tree().root.find_child("bonk_house", true, false) as Node3D).global_position
	var wall := _wall_view(home)
	if wall.is_empty():
		b.check(false, "found a generated house wall near home")
	else:
		await b.shot("wall_before", wall[0], wall[1])
		var cw := get_tree().get_first_node_in_group("combat_world")
		var space: PhysicsDirectSpaceState3D = b.me.get_world_3d().direct_space_state
		var aim: Vector3 = wall[1]
		for i in 70:  # a long burst at the wall, more than per_cell
			var to := aim + Vector3(randf_range(-1.5, 1.5), randf_range(-0.8, 0.8), randf_range(-1.5, 1.5))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(wall[0], wall[0] + (to - wall[0]) * 3.0, 1))
			if not hit.is_empty():
				cw._hole_at(wall[0], hit.position)
		var bh := BulletHoles.of(get_tree())
		var per := int(DataLoader.load_json("res://data/art/decals.json").bullet_holes.per_cell)
		b.check(bh.live_in(aim) > 0 and bh.live_in(aim) <= per, "bullet holes on the wall, capped per cell (%d of %d)" % [bh.live_in(aim), per])
		await b.shot("wall_after", wall[0], wall[1])
		await b.shot("holes_close", wall[0].lerp(aim, 0.75), aim)

	var room: Array = await b.spot("interior")
	_toggle(false)
	await b.shot("interior_before", room[0], room[1])
	var i0: Dictionary = await b.perf("interior before (high)")
	_toggle(true)
	await b.shot("interior_after", room[0], room[1])
	var i1: Dictionary = await b.perf("interior after (high)")
	b.lines.append("interior cost: GPU %+.2f ms" % (float(i1.gpu) - float(i0.gpu)))

	var mid: Array = await b.spot("mid")
	_toggle(false)
	await b.shot("mid_before", mid[0], mid[1])
	var m0: Dictionary = await b.perf("mid-map before (high)")
	_toggle(true)
	await b.shot("mid_after", mid[0], mid[1])
	var m1: Dictionary = await b.perf("mid-map after (high)")
	b.lines.append("mid-map cost: GPU %+.2f ms" % (float(m1.gpu) - float(m0.gpu)))
	b.check(float(m1.gpu) - float(m0.gpu) < 1.0, "surfaces cost under 1 ms of GPU mid-map")

	Graphics.choice = "low"
	Graphics._apply()
	await b.go(st[0] + Vector3(0, 30, 0))
	var shown := 0
	for d: Node in get_tree().get_nodes_in_group("map_decals"):
		if (d as Decal).visible:
			shown += 1
	b.check(shown == 0, "low tier: map decals hidden")
	await b.shot("street_low", st[0], st[1])
	await b.perf("street (low)")
	b.finish("surface_result.txt")


# Before (false) / after (true): the grain global, the map decals and the ground's worn edge (shared ground
# material's shoulder_m); the baked weeds stay.
func _toggle(on: bool) -> void:
	RenderingServer.global_shader_parameter_set("detail_quality", 1.0 if on else 0.0)
	for cell: Node in b.streamer.near_loaded.values():
		var t := cell.get_node_or_null("Terrain/Mesh") as MeshInstance3D
		if t and t.material_override is ShaderMaterial:
			var sh: Dictionary = DataLoader.load_json("res://data/art/streets.json").ground.shoulder
			(t.material_override as ShaderMaterial).set_shader_parameter("shoulder_m", float(sh.width_m) if on else 0.0)
			break
	for d: Node in get_tree().get_nodes_in_group("map_decals"):
		(d as Decal).visible = on


# [eye, target] 7 m in front of the nearest generated wall to `p` (a ray sweep for the Buildings collider).
func _wall_view(p: Vector3) -> Array:
	var space: PhysicsDirectSpaceState3D = b.me.get_world_3d().direct_space_state
	for i in 36:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 36.0)
		var from := p + Vector3.UP * 1.6 + dir * 30.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 60.0, 1))
		if not hit.is_empty() and str((hit.collider as Node).name) == "Buildings":
			var hp: Vector3 = hit.position
			var n: Vector3 = hit.normal
			return [hp + n * 7.0 + Vector3.UP * 0.2, hp + Vector3.UP * 1.2]
	return []
