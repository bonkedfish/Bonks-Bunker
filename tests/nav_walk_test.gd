# NavWalkTest - D-227: 40 bodies walk to places on a real map cell with NavWalk and, beside them, with Godot's NavigationAgent3D: both get there. Then another cell comes into
# the walk map while they walk: NavWalk asks for no new path (the agents all do, in one tick), the bodies still arrive. A goal nobody can reach ends the walk.
# Runs --headless. Result: tests/_look/nav_walk_test.txt ("N failure(s)"). Depends on: NavWalk, NavStep, two map cells.
extends Node3D

const CELLS := ["cell_15_9", "cell_16_9"]
var log_ := PackedStringArray()
var fails := 0


class Walker extends Node3D:
	var nav: Object
	func step(d: float) -> void:
		if not nav.is_navigation_finished():
			var to := NavStep.to_next(nav, global_position)
			if to.length() > 0.001:
				global_position += to.normalized() * minf(6.0 * d, to.length())


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var regions: Array = CELLS.map(func(c: String) -> NavigationRegion3D:
		var r: Node = (load("res://world/generated/cells/%s.scn" % c) as PackedScene).instantiate()
		var n: Node = r.get_node("Navigation")
		r.remove_child(n)
		n.owner = null
		r.free()
		return n)
	add_child(regions[0])
	var map := get_world_3d().navigation_map
	for i in 60:
		await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var v: PackedVector3Array = regions[0].navigation_mesh.get_vertices()
	var pairs := []
	while pairs.size() < 40:
		var a := NavigationServer3D.map_get_closest_point(map, v[rng.randi() % v.size()])
		var b := NavigationServer3D.map_get_closest_point(map, v[rng.randi() % v.size()])
		var way := NavigationServer3D.map_get_path(map, a, b, true)
		if a.distance_to(b) > 15.0 and a.distance_to(b) < 60.0 and not way.is_empty() and way[-1].distance_to(b) < 0.3:
			pairs.append([a, b])
	for kind: String in ["agent", "NavWalk"]:
		var list: Array[Walker] = []
		for p: Array in pairs:
			var w := Walker.new()
			add_child(w)
			w.global_position = p[0]
			if kind == "agent":
				var n := NavigationAgent3D.new()
				n.path_desired_distance = 0.6
				n.target_desired_distance = 0.8
				w.add_child(n)
				w.nav = n
			else:
				w.nav = NavWalk.new(w)
			w.nav.path_search_max_polygons = 1500
			w.nav.target_position = p[1]
			list.append(w)
		NavWalk.asked = 0
		var changed := [0]
		if kind == "agent":
			for w in list:
				w.nav.path_changed.connect(func() -> void: changed[0] += 1)
		var before := 0
		var worst := 0
		for t in 1500:
			if t == 60:
				before = NavWalk.asked + int(changed[0])
				add_child(regions[1])
			await get_tree().physics_frame
			var t0 := Time.get_ticks_usec()
			for w in list:
				w.step(1.0 / 60.0)
			if t > 60:
				worst = maxi(worst, Time.get_ticks_usec() - t0)
		var there := 0
		for i in list.size():
			there += 1 if list[i].global_position.distance_to(pairs[i][1]) < 1.2 and list[i].nav.is_navigation_finished() else 0
		var more: int = NavWalk.asked + int(changed[0]) - before
		log_.append("%s: %d of 40 there, %d paths before, %d more after the map changed, longest tick %.1f ms" % [kind, there, before, more, worst / 1000.0])
		if kind == "NavWalk":
			_check(there >= 38, "they get where they want to go")
			_check(more <= 12, "a new map cell makes nobody ask again but those whose way did not reach the goal (%d)" % more)
			var w := list[0]
			w.nav.target_position = w.global_position + Vector3(0, 40, 0)   # up in the air
			for t in 900:
				await get_tree().physics_frame
				w.step(1.0 / 60.0)
			_check(w.nav.is_navigation_finished(), "a goal out of reach: he goes as near as he can and is done")
		for w in list:
			w.queue_free()
		remove_child(regions[1])
		for i in 30:
			await get_tree().physics_frame
	log_.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/nav_walk_test.txt", FileAccess.WRITE).store_string("\n".join(log_))
	print("\n".join(log_))
	regions[1].free()
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	fails += 0 if ok else 1
	log_.append(("ok   " if ok else "FAIL ") + what)
