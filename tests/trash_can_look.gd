# TrashCanLook — D-173 curbside trash cans, yard grills and toys as host physics props: finds the nearest clutter
# trash can spot to the bench's street spot, shoots before, knocks it over (impulse at its top), waits for it to
# settle and shoots after (static copy hidden, litter spilled). Results: tests/_look/trash_can_look.txt,
# trash_can_before.png / trash_can_after.png. Depends on: tests/look_bench.gd, PhysPropDirector.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz trash cans", "trash_can")
	b.hour(13.0)
	var pp := get_tree().root.find_child("PhysProps", true, false) as PhysPropDirector
	var v: Array = await b.spot("street")
	await get_tree().create_timer(2.0).timeout
	var kinds := {}
	for id: int in pp._clutter_src:
		kinds[pp._spots[id][0]] = int(kinds.get(pp._spots[id][0], 0)) + 1
	b.lines.append("clutter props near: %s" % str(kinds))
	var best := -1
	var best_d := INF
	for id: int in pp._clutter_src:
		if str(pp._spots[id][0]) != "trash_can":
			continue
		var d: float = (pp._spots[id][1] as Transform3D).origin.distance_to(v[0])
		if d < best_d:
			best_d = d
			best = id
	b.check(best >= 0, "a curbside trash can became a prop")
	if best < 0:
		b.finish("trash_can_look.txt")
		return
	var at: Vector3 = (pp._spots[best][1] as Transform3D).origin
	b.me.global_position = at + Vector3(3, 0.5, 0)
	await get_tree().create_timer(1.5).timeout
	var eye := at + Vector3(2.6, 1.4, 2.2)
	await b.shot("before", eye, at, 1.0)
	var body: RigidBody3D = pp._bodies.get(best)
	b.check(body != null, "the host made it a rigid body near the player")
	if body:
		body.sleeping = false
		body.apply_impulse(Vector3(-1, 0, -0.3) * body.mass * 2.5, Vector3.UP * 0.35)
		var t0 := Time.get_ticks_msec()
		while not body.sleeping and Time.get_ticks_msec() - t0 < 8000:
			await get_tree().physics_frame
		b.lines.append("settled after %.1f s, up-axis tilt %.0f deg" % [(Time.get_ticks_msec() - t0) / 1000.0, rad_to_deg(acos(clampf(body.global_basis.y.normalized().dot(Vector3.UP), -1.0, 1.0)))])
		await get_tree().create_timer(0.5).timeout
		b.check(pp._spilled.has(best), "tipped over, it spilled")
		var src: Array = pp._clutter_src[best]
		b.check((src[0] as MultiMeshInstance3D).multimesh.get_instance_transform(int(src[1])).basis.get_scale().x < 0.01, "the static copy is hidden")
		await b.shot("after", eye, body.global_position, 1.0)
		await b.perf("street, props awake")
	b.finish("trash_can_look.txt")
