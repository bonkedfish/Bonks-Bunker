# PeopleStandLook - D-214: Bonk and the residents standing (and Bonk walking) beside the street with foot planting on, then with it
# off, side by side: knees and feet must look the same or better with it. Also the cost of 12 kills in 4 s with no pictures taken.
# Results: tests/_look/people_stand.txt, pstand_*.png. Depends on: tests/look_bench.gd, CharacterAnimator, ZombieDirector pool.
extends Node

const Bench := preload("res://tests/look_bench.gd")
var _slow := PackedFloat32Array()
var _on := false


func _process(delta: float) -> void:
	if _on and delta > 0.0205:
		_slow.append(delta * 1000.0)


func _ready() -> void:
	var b: Node = Bench.new()
	add_child(b)
	await b.start("zz stand", "pstand")
	b.hour(15.5)
	var v: Array = await b.spot("street")
	var eye: Vector3 = v[0]
	await get_tree().create_timer(5.0).timeout
	var bodies: Array[Node] = []
	for a: Node in get_tree().root.find_children("*", "", true, false):
		if a is CharacterAnimator and a.is_visible_in_tree() and a.global_position.distance_to(eye) < 40.0 and not b.me.is_ancestor_of(a):
			bodies.append(a)
	bodies.sort_custom(func(p: Node, q: Node) -> bool: return p.global_position.distance_to(eye) < q.global_position.distance_to(eye))
	for i in mini(3, bodies.size()):
		var a: CharacterAnimator = bodies[i]
		b.lines.append("%d: %s model %s clip %s, node y %.3f, ground %.3f, plant %s" % [i, a.get_parent().name, a._model_id, a._player.current_animation if a._player else "", a.global_position.y,
			b.ground_y(a.global_position), "weight %.2f hips %s" % [a._plant.weight, a._plant.get("_drop")] if a._plant else "none"])
		var at := a.global_position + Vector3.UP * 0.9
		var side := (eye - a.global_position).cross(Vector3.UP).normalized()
		for on: bool in [true, false]:
			a.plant_feet = on
			if not on and a._plant:
				a._plant.reset()
				a._plant.weight = 0.0
			await b.shot("%d_%s" % [i, "plant" if on else "off"], at + side * 2.4 + (eye - at).normalized() * 0.8, at, 0.8)
		a.plant_feet = true
	var ahead: Vector3 = ((v[1] - eye) * Vector3(1, 0, 1)).normalized()
	var zd: Node = get_tree().get_first_node_in_group("zombie_director")
	for round_n in 2:
		var zs := []
		for i in 12:
			var z: Node = zd._pool[i]
			var at: Vector3 = eye + ahead * (8.0 + 2.0 * floorf(i / 4.0)) + ahead.cross(Vector3.UP).normalized() * 2.0 * (i % 4 - 1.5)
			at.y = b.ground_y(at) + 0.05
			z.net_enemy = "zombie_shambler"
			z.activate(at, float(i))
			zs.append(z)
		await get_tree().create_timer(2.5).timeout
		_slow.clear()
		_on = true
		for z: Node in zs:
			BloodFx.of(get_tree()).note_shot(eye, z.global_position + Vector3.UP * 1.2)
			z.health.apply_damage(z.health.max_health * 3.0, 1)
			await get_tree().create_timer(0.33).timeout
		await get_tree().create_timer(3.0).timeout
		_on = false
		_slow.sort()
		b.lines.append("round %d: 12 kills in 4 s, no pictures: %d frames over 20.5 ms, longest %s" % [round_n + 1, _slow.size(), _slow.slice(-4)])
		await get_tree().create_timer(3.0).timeout
	b.finish("people_stand.txt")
