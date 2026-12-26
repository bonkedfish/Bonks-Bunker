# PhysLook — D-153 physics props (offline host): bodies come up near the player within the caps; walking through a
# can kicks it (it moves, makes a noise zombies hear, then goes to sleep); a shot pushes a box; a shot breaks glass;
# cost with them shown vs hidden at street / downtown / mid; before (hidden) / after shots.
# Results: tests/_look/phys_result.txt (ends with the failure count); phys_*.png.
# Depends on: tests/look_bench.gd, PhysPropDirector ("PhysProps"), the D-153 cell bake (PhysSpots).
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var pp: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz phys", "phys")
	b.hour(11.0)
	pp = get_tree().get_first_node_in_group("phys_props")
	b.check(pp != null, "PhysPropDirector is in the world")
	if pp == null:
		b.finish("phys_result.txt")
		return
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		await get_tree().create_timer(2.0).timeout
		var kinds := {}
		var per_cell := {}
		for id: int in pp._bodies:
			kinds[pp._spots[id][0]] = int(kinds.get(pp._spots[id][0], 0)) + 1
			per_cell[pp._spot_cell[id]] = int(per_cell.get(pp._spot_cell[id], 0)) + 1
		var most := 0
		for c in per_cell:
			most = maxi(most, int(per_cell[c]))
		b.lines.append("%s: %d bodies %s, most in a cell %d, spots known %d" % [spot, pp._bodies.size(), kinds, most, pp._spots.size()])
		b.check(pp._bodies.size() <= int(pp.t.total_max) and most <= int(pp.t.per_cell_max), "%s: within the caps" % spot)
		b.look(v[0], v[1])
		pp.visible = false
		var p0: Dictionary = await b.perf("%s props hidden (high)" % spot)
		pp.visible = true
		var p1: Dictionary = await b.perf("%s props shown (high)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc)])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: props cost under 1 ms of GPU" % spot)
		if spot == "street":
			b.check(pp._bodies.size() > 0, "props near home (%d)" % pp._bodies.size())
	# Kick a can (or anything light) by walking through it.
	var id := _nearest_kind(["can", "bottle", "box"])
	if id >= 0:
		var body: RigidBody3D = pp._bodies[id]
		var at := body.global_position
		var kcam := _clear_view(at, 3.0)
		await b.shot("before_kick", kcam, at)
		var noise0: int = pp.noise_events
		var start := at + Vector3(-1.5, 0.0, 0.0)
		for k in 30:  # walk through it at ~6 m/s
			b.me.global_position = start + Vector3(0.1 * k, 0.05, 0.0)
			await get_tree().physics_frame
		await get_tree().create_timer(0.5).timeout
		var moved := body.global_position.distance_to(at) if is_instance_valid(body) else 99.0
		b.check(moved > 0.3, "walking through the %s kicked it %.2f m" % [pp._spots[id][0], moved])
		await b.shot("after_kick", kcam, at)
		await get_tree().create_timer(5.0).timeout
		b.check(not is_instance_valid(body) or body.sleeping, "it went to sleep once still")
		b.lines.append("noise events from the kick: %d" % (pp.noise_events - noise0))
	else:
		b.check(false, "a light prop to kick")
	# Shoot a box / chair, then glass.
	var sid := _nearest_kind(["box", "chair", "bike", "shelf"])
	if sid >= 0:
		var sb: RigidBody3D = pp._bodies[sid]
		var sat := sb.global_position
		pp.host_shot(sat + Vector3(0, 0.2, -6.0), sat)
		await get_tree().create_timer(1.0).timeout
		b.check(sb.global_position.distance_to(sat) > 0.05, "a shot pushed the %s %.2f m" % [pp._spots[sid][0], sb.global_position.distance_to(sat)])
	var gid := _nearest_kind(["glass_pane", "bottle"])
	if gid >= 0:
		var gb: RigidBody3D = pp._bodies[gid]
		var gat := gb.global_position
		var breaks0: int = pp.breaks
		var gcam := _clear_view(gat, 1.4)
		await b.shot("before_glass", gcam, gat)
		pp.host_shot(gat + Vector3(0, 0.1, -6.0), gat)
		await get_tree().create_timer(0.3).timeout
		b.check(pp.breaks == breaks0 + 1 and not pp._bodies.has(gid), "a shot broke the %s" % pp._spots[gid][0])
		await b.shot("after_glass", gcam, gat, 0.2)
	else:
		b.check(false, "glass to break")
	b.finish("phys_result.txt")


# A camera spot `dist` out and up a little with a clear line to the target (not inside the building it leans on).
func _clear_view(target: Vector3, dist: float) -> Vector3:
	var space := get_viewport().world_3d.direct_space_state
	for i in 8:
		var a := i * TAU / 8.0
		var from := target + Vector3(cos(a) * dist, dist * 0.5, sin(a) * dist)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(target + Vector3.UP * 0.1, from, 1)).is_empty() \
				and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, target + Vector3.UP * 0.1, 1)).is_empty():
			return from
	return target + Vector3(dist * 0.7, dist * 0.5, dist * 0.7)


func _nearest_kind(kinds: Array) -> int:
	var best := -1
	var at: Vector3 = b.me.global_position
	for id: int in pp._bodies:
		if not str(pp._spots[id][0]) in kinds:
			continue
		var p: Vector3 = (pp._bodies[id] as Node3D).global_position
		if best < 0 or p.distance_to(at) < (pp._bodies[best] as Node3D).global_position.distance_to(at):
			best = id
	return best
