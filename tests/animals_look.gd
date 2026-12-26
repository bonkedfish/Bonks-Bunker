# AnimalsLook — D-152 decorative animals: after a while near home there are ground animals and birds on the wires
# round the camera; a shot of a group (before = Animals hidden / after); walking up spooks them (birds fly off,
# strays run); a gunshot scare() spooks everything in range; the cost with them on vs off at street / downtown / mid;
# draw calls stay at one per kind.
# Results: tests/_look/animals_result.txt (ends with the failure count); animals_*.png.
# Depends on: tests/look_bench.gd, AnimalDirector ("Animals" under Main).
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var an: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz animals", "animals")
	b.hour(11.0)
	an = get_tree().get_first_node_in_group("animals")
	b.check(an != null, "AnimalDirector is in the world")
	if an == null:
		b.finish("animals_result.txt")
		return
	for spot: String in ["street", "downtown", "mid"]:
		var v: Array = await b.spot(spot)
		await get_tree().create_timer(25.0).timeout  # let them come out
		b.look(v[0], v[1])
		var c := _census()
		b.lines.append("%s: %s" % [spot, c])
		an.visible = false
		var p0: Dictionary = await b.perf("%s animals off (high)" % spot)
		an.visible = true
		var p1: Dictionary = await b.perf("%s animals on (high)" % spot)
		b.lines.append("%s cost: GPU %+.2f ms, %+d draw calls, active %d" % [spot, float(p1.gpu) - float(p0.gpu), int(p1.dc) - int(p0.dc), an.active])
		b.check(float(p1.gpu) - float(p0.gpu) < 1.0, "%s: animals cost under 1 ms of GPU" % spot)
		b.check(an.active <= an._slots, "%s: within the pool (%d / %d)" % [spot, an.active, an._slots])
		if spot == "street":
			b.check(int(c.ground) > 0, "animals on the ground near home (%d)" % int(c.ground))
	# Close look at a ground group, then walk up to it.
	var i := _first(1)  # IDLE
	if i >= 0:
		var at: Vector3 = an._pos[i]
		var kind: String = an.kinds[an._kind[i]]
		an.set_process(false)  # hold them still for the before / after pair
		var from := _clear_view(at + Vector3.UP * 0.2, 11.0)
		an.visible = false
		await b.shot("before_ground", from, at)
		an.visible = true
		await b.shot("after_ground_" + kind, from, at, 0.5)
		an.set_process(true)
		b.look(at + Vector3(0.6, 1.2, 0.6), at)
		await get_tree().create_timer(0.6).timeout
		b.check(an._state[i] == 2 or an._state[i] == 0, "the %s spooked when the player walked up (state %d)" % [kind, an._state[i]])
		await b.shot("spooked_" + kind, at + Vector3(4.0, 1.6, 4.0), at + Vector3.UP * 1.5, 0.5)
	else:
		b.check(false, "a ground animal to look at")
	var w := _first(3)  # PERCH
	if w >= 0:
		var at2: Vector3 = an._pos[w]
		await b.shot("wire_birds", at2 + Vector3(5.0, -3.0, 5.0), at2, 0.5)
		an.scare(at2, 40.0)
		await get_tree().create_timer(0.3).timeout
		b.check(an._state[w] != 3, "wire birds fly at a gunshot (state %d)" % an._state[w])
		await b.shot("wire_birds_scared", at2 + Vector3(5.0, -3.0, 5.0), at2 + Vector3.UP * 2.0, 0.6)
	else:
		b.lines.append("no birds on the wires yet")
	b.finish("animals_result.txt")


# A camera spot `dist` out and 2 m up with a clear line to the target.
func _clear_view(target: Vector3, dist: float) -> Vector3:
	var space := get_viewport().world_3d.direct_space_state
	for i in 8:
		var a := i * TAU / 8.0
		var from := target + Vector3(cos(a) * dist, 2.0, sin(a) * dist)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(target, from)).is_empty() \
				and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, target)).is_empty():
			return from
	return target + Vector3(dist * 0.7, 2.0, dist * 0.7)


func _census() -> Dictionary:
	var c := {"ground": 0, "wires": 0, "fleeing": 0}
	for k: String in an.kinds:
		c[k] = 0
	for i in an._slots:
		var s: int = an._state[i]
		if s == 0:
			continue
		c[an.kinds[an._kind[i]]] += 1
		c["ground" if s == 1 else ("wires" if s == 3 else "fleeing")] += 1
	return c


func _first(state: int) -> int:
	var best := -1
	var eye: Vector3 = b.cam.global_position
	for i in an._slots:
		if an._state[i] == state and (best < 0 or (an._pos[i] as Vector3).distance_to(eye) < (an._pos[best] as Vector3).distance_to(eye)):
			best = i
	return best
