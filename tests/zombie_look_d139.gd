# ZombieLookD139 — D-139 zombie look: every zombie-team body wears the zombie_skin shader, different activations
# roll different looks (the same seed gives the same look on every peer), blood spreads with hits, splatter decals
# land on the ground and walls, fade, stay inside the pool and the per-cell cap. Screenshots a lineup of zombies
# by day and at dusk, a hit zombie and the splatter; measures the street with 8 zombies and 40 live decals.
# Results: tests/_look/zombie_look_result.txt (ends with the failure count); zlook_*.png.
# Depends on: tests/look_bench.gd, ZombieDirector (pool), ZombieLook, BloodDecals.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var lineup: Array = []  # bodies whose physics is off: the test drives their visuals (animation) itself


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz zombie look", "zlook")
	b.hour(12.5)
	var st: Array = await b.spot("street")
	var zd: Node = get_tree().get_first_node_in_group("zombie_director")
	var forward: Vector3 = (st[1] - st[0]).normalized()
	var bodies: Array = []
	for n: Node in zd._pool:
		if bodies.size() < 8:
			bodies.append(n)
	b.check(bodies.size() == 8, "8 pooled zombie bodies to dress")
	var side := forward.cross(Vector3.UP).normalized()
	for i in bodies.size():
		var z: Node = bodies[i]
		var at: Vector3 = st[0] + forward * 7.0 + side * (float(i) - 3.5) * 1.1
		at.y = b.ground_y(at)
		z.activate(at, atan2(-forward.x, -forward.z))
		z.brain.state = ZombieBrain.State.WANDER
		z.set_physics_process(false)
	lineup = bodies
	await get_tree().create_timer(1.0).timeout
	var z0: Node = bodies[0]
	var shaded := 0
	for z: Node in bodies:
		if not z._look.is_empty() and (z._look[0] as MeshInstance3D).get_active_material(0) is ShaderMaterial:
			shaded += 1
	b.check(shaded == bodies.size(), "every zombie wears the zombie_skin look (%d / %d)" % [shaded, bodies.size()])
	var a: Vector3 = (z0._look[0] as MeshInstance3D).get_instance_shader_parameter("cloth_tint")
	var c: Vector3 = (bodies[1]._look[0] as MeshInstance3D).get_instance_shader_parameter("cloth_tint")
	b.check(a.distance_to(c) > 0.001, "two zombies roll different clothes (%s vs %s)" % [a, c])
	var keep: int = z0.net_style
	z0.net_style = keep + 1
	z0.net_style = keep
	b.check(a.is_equal_approx((z0._look[0] as MeshInstance3D).get_instance_shader_parameter("cloth_tint")), "the same seed gives the same look (every peer)")
	await b.shot("lineup_noon", st[0] + Vector3.UP * 0.1, st[0] + forward * 7.0 + Vector3.UP * 0.2)
	b.hour(19.2)
	await b.shot("lineup_dusk", st[0] + Vector3.UP * 0.1, st[0] + forward * 7.0 + Vector3.UP * 0.2)
	b.hour(12.5)
	for k in 3:
		z0.health.apply_damage(5.0, 0)
		await get_tree().create_timer(0.2).timeout
	var bd := BloodDecals.of(get_tree())
	b.check(bd != null and bd.live_count() >= 1, "hits leave splatter (%d decals)" % (bd.live_count() if bd else 0))
	await b.shot("hit_close", z0.global_position + forward * -2.6 + Vector3.UP * 1.6, z0.global_position + Vector3.UP * 0.9)
	var t: Dictionary = ZombieLook.data().decals
	for k in 80:
		bd.splat(z0.global_position + Vector3(randf_range(-0.5, 0.5), 0.05, randf_range(-0.5, 0.5)), Vector3.UP, 0.8)
	var in_cell: int = bd.live_in(z0.global_position)
	b.check(in_cell <= int(t.per_cell), "per-cell cap holds (%d live in this cell after 80 splats, cap %d)" % [in_cell, t.per_cell])
	b.check(bd.get_child_count() == int(t.pool_by_tier.high), "pool stays at %d decals (high tier)" % int(t.pool_by_tier.high))
	await b.shot("splatter", z0.global_position + forward * -3.0 + Vector3.UP * 2.2, z0.global_position)
	await b.perf("street, 8 zombies + %d decals (high)" % bd.live_count())
	bd._clock += float(t.life_s) + float(t.fade_s) + 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	b.check(bd.live_count() == 0, "splatter fades out after life_s + fade_s")
	b.finish("zombie_look_result.txt")


func _process(delta: float) -> void:
	for z: Node in lineup:
		z._update_visuals(delta)
