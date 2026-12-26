# GroundNavTest - D-214: the navmesh was baked on the bare terrain; the ground is now up to 25 cm higher on paving. Bodies
# with the zombie's collider, agent settings and movement (Zombie._move) walk between zombie spawn markers of a cell: they
# must arrive (is_navigation_finished) as before. Also: spawn markers must not be under the ground, and the time a cell's
# ground costs when it is added. Args --dir= --cells= as in ground_gap_test. Writes tests/_look/ground_nav.txt, "N failure(s)".
# Depends on: map cells (Terrain, Paving, Buildings, Navigation, ZombieSpawns), scenes/zombie.tscn numbers.
extends Node3D

const WALKS := 10
var _dir := "res://world/generated/cells"
var _cells := "cell_16_"


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var args := Array(OS.get_cmdline_user_args())
	args.append_array(FileAccess.get_file_as_string("res://tests/_look/ground_nav_in.txt").split("\n", false))  # the same, a line each
	for a: String in args:
		if a.begins_with("--cells="):
			_cells = a.trim_prefix("--cells=")
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
	Engine.time_scale = 1.0
	var out := PackedStringArray(["GROUND NAV (%s, %s*)" % [_dir, _cells]])
	var fails := 0
	var sum := [0, 0, 0, 0]
	for f in DirAccess.get_files_at(_dir):
		if not f.begins_with(_cells) or not f.ends_with(".scn") or f.ends_with("_far.scn"):
			continue
		var r: Array = await _cell(_dir + "/" + f, out)
		for i in 4:
			sum[i] += r[i]
	fails += int(sum[0] < sum[1] * 0.9) + int(sum[2] > 0)
	out.append("%d of %d walks arrived, %d of %d spawn markers more than 3 cm under the ground" % sum)
	out.append("%d failure(s)" % fails)
	print("\n".join(out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var log_file := FileAccess.open("res://tests/_look/ground_nav.txt", FileAccess.WRITE)
	log_file.store_string("\n".join(out))
	log_file.close()
	get_tree().quit()


func _cell(path: String, out: PackedStringArray) -> Array:
	var cell := (ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() as Node3D
	var cost := 0.0
	for n in cell.get_children():
		if not str(n.name) in ["Terrain", "Paving", "Buildings", "Navigation", "ZombieSpawns"]:
			n.free()
	for b in ["Terrain", "Paving"]:  # what adding the ground's colliders costs on the main thread
		var body := cell.get_node_or_null(b)
		if body:
			var i := body.get_index()
			cell.remove_child(body)
			body.owner = null
			var t := Time.get_ticks_usec()
			add_child(body)
			cost += (Time.get_ticks_usec() - t) / 1000.0
			remove_child(body)
			cell.add_child(body)
			cell.move_child(body, i)
	add_child(cell)
	for i in 40:  # the navigation map is built on a thread
		await get_tree().process_frame
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var marks := cell.get_node("ZombieSpawns").get_children()
	var under := 0
	for m: Node3D in marks:
		var at := m.global_position
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.5, 1))
		if not hit.is_empty() and hit.position.y > at.y + 0.03:
			under += 1
	var arrived := 0
	var walks := 0
	var map := get_world_3d().navigation_map
	var agents: Array = []
	for i in marks.size():
		if walks >= WALKS:
			break
		var from: Vector3 = marks[i].global_position
		for j in range(i + 1, marks.size()):
			var to: Vector3 = marks[(j * 7) % marks.size()].global_position
			var d := from.distance_to(to)
			if d < 25.0 or d > 70.0:
				continue
			var path_pts := NavigationServer3D.map_get_path(map, from, to, true)
			if path_pts.is_empty() or path_pts[-1].distance_to(to) > 1.5:
				continue
			agents.append(_walker(from, to))
			walks += 1
			break
	for tick in 60 * 45:
		var left := 0
		for a: Dictionary in agents:
			if a.done:
				continue
			left += 1
			var b: CharacterBody3D = a.body
			var nav: NavigationAgent3D = a.nav
			var v := Vector3.ZERO
			if tick > 2:
				if nav.is_navigation_finished():
					a.done = true
					var gap: Vector3 = b.global_position - (a.to as Vector3)
					if Vector2(gap.x, gap.z).length() < 1.6:
						arrived += 1
					continue
				var to_next := NavStep.to_next(nav, b.global_position)
				if to_next.length_squared() > 0.0001:
					v = to_next.normalized() * 3.0
			b.velocity = Vector3(v.x, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 / 60.0, v.z)
			b.move_and_slide()
		if left == 0:
			break
		if tick % 20 == 0:
			await get_tree().physics_frame
	for a: Dictionary in agents:
		if not a.done:
			var g: Vector3 = a.body.global_position
			out.append("  not there after 45 s: %s, at x %.1f z %.1f y %.2f, wanted x %.1f z %.1f; touches %s" % [path.get_file(), g.x, g.z, g.y, a.to.x, a.to.z, _touches(a.body) + "; next corner %s" % ((a.nav as NavigationAgent3D).get_next_path_position() - g).snappedf(0.01)])
		a.body.free()
	out.append("%s: %d of %d walks arrived, %d of %d markers under the ground, colliders added in %.2f ms" % [path.get_file(), arrived, walks, under, marks.size(), cost])
	cell.free()
	await get_tree().physics_frame
	return [arrived, walks, under, marks.size()]


func _walker(from: Vector3, to: Vector3) -> Dictionary:
	var b := CharacterBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 1
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	c.shape = cap
	c.position.y = 0.9
	b.add_child(c)
	var nav := NavigationAgent3D.new()  # as scenes/zombie.tscn
	nav.path_desired_distance = 0.6
	nav.target_desired_distance = 0.8
	nav.height = 1.8
	nav.radius = 0.4
	b.add_child(nav)
	add_child(b)
	b.global_position = from
	nav.target_position = to
	return {"body": b, "nav": nav, "to": to, "done": false}


# What a body that did not arrive pushes against: name of the collider, the height of the contact over its feet, the slope.
func _touches(b: CharacterBody3D) -> String:
	var said := PackedStringArray()
	for i in b.get_slide_collision_count():
		var c := b.get_slide_collision(i)
		said.append("%s %.2f m up, %.0f deg" % [(c.get_collider() as Node).name, c.get_position().y - b.global_position.y, rad_to_deg(c.get_angle())])
	return ", ".join(said) if said else "nothing"
