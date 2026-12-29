# HitchSpot - D-226: what costs the pipelines at one place? Hosts a throwaway world, moves the player along a short line at 3 m/s and, for every frame in which
# the renderer compiled pipelines, lists the things that came into the picture (path, mesh, shader). Slow itself: only for finding names, not for times.
# With " fast" behind a line: 10 m/s and no lists, every frame over 30 ms with where its time went. " off=A,B" stops these nodes (names under Main) first. Lines "x z x z" in tests/_look/hitch_spot_in.txt. Writes tests/_look/hitch_spot.txt. Depends on: scenes/main.tscn, SaveStore.
extends Node

const KINDS := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

var _player: Node3D
var _out := PackedStringArray()
var _seen := {}
var _new := []
var _was := [0, 0, 0, 0, 0]
var _on := false
var _last := 0
var _fast := false
var _n := 0


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.world_picker.choose_new("zz hitch spot")
	main._on_host_pressed()
	await get_tree().create_timer(6.0).timeout
	for n: Node in get_tree().get_nodes_in_group("players"):
		if "water" in n:
			_player = n
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_say("Main: %s" % str(main.get_children().map(func(n: Node) -> String: return str(n.name))))
	_say("World: %s" % str(main.get_node("World").get_children().map(func(n: Node) -> String: return str(n.name))))
	for line in FileAccess.get_file_as_string("res://tests/_look/hitch_spot_in.txt").strip_edges().split("\n", false):
		var w := line.strip_edges().split_floats(" ", false)
		_fast = line.contains(" fast")
		if line.contains("off="):
			for n: String in line.get_slice("off=", 1).get_slice(" ", 0).split(","):
				for x: Node in main.find_children(n, "", true, false):
					x.process_mode = Node.PROCESS_MODE_DISABLED
					if "visible" in x:
						x.visible = false
					_say("off: %s" % x.get_path())
		var a := Vector2(w[0], w[1])
		var b := Vector2(w[2], w[3])
		_player.yaw = atan2(-(b - a).x, -(b - a).y)
		_put(a)
		await get_tree().create_timer(12.0).timeout
		_say("== %s" % line)
		_on = true
		var t := 0.0
		while t < 1.0:
			t += (10.0 if _fast else 3.0) / a.distance_to(b) / 60.0
			_put(a.lerp(b, t))
			await get_tree().physics_frame
		_on = false
	_say("DONE")
	SaveStore.delete(main.saves.world_slug)
	get_tree().quit()


func _put(p: Vector2) -> void:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 300, p.y), Vector3(p.x, -300, p.y), 17)
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
	_player.global_position = Vector3(p.x, (hit.position.y if hit else 5.0) + 0.1, p.y)
	_player.velocity = Vector3.ZERO


func _process(_delta: float) -> void:
	var now := []
	for k in KINDS:
		now.append(int(Performance.get_monitor(k)))
	var more := []
	for i in 5:
		more.append(now[i] - _was[i])
	_was = now
	var us := Time.get_ticks_usec()
	_n += 1
	if _fast:
		if _on and _delta > 0.03:
			var vp := get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(vp, true)
			_say("%d: %.0f ms (process %.1f physics %.1f, render cpu %.1f gpu %.1f, setup %.1f), %s pipelines, %d draws, %d nodes, %d orphans, %d resources at %.0f %.0f" % [_n, _delta * 1000.0,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.get_frame_setup_time_cpu(), str(more),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), get_tree().get_node_count(),
				int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), _player.global_position.x, _player.global_position.z])
		return
	if _on and (more[3] > 0 or more[0] > 0):
		_say("%d ms, canvas %d mesh %d surface %d DRAW %d special %d at %.0f %.0f" % ([(us - _last) / 1000] + more + [_player.global_position.x, _player.global_position.z]))
		for s: Array in _new.slice(-3):
			for l: String in s:
				_say("    " + l)
	_new.append(_fresh())
	if _new.size() > 3:
		_new.pop_front()
	_last = Time.get_ticks_usec()


# What is in the picture now and was not before.
func _fresh() -> Array:
	var cam := get_viewport().get_camera_3d()
	var res := []
	if cam == null:
		return res
	var at := cam.global_position
	var now := {}
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var box := g.global_transform * g.get_aabb()
		var c := box.get_center()
		var d := at.distance_to(c)
		if (g.visibility_range_end > 0.0 and d > g.visibility_range_end) or d < g.visibility_range_begin or not (d < box.size.length() or cam.is_position_in_frustum(c)):
			continue
		now[g] = true
		if not _seen.has(g) and _on:
			var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
			var mats := []
			if mesh:
				for i in mesh.get_surface_count():
					var m: Material = g.material_override if g.material_override else mesh.surface_get_material(i)
					if g is MeshInstance3D and g.get_surface_override_material(i):
						m = g.get_surface_override_material(i)
					mats.append("%s/%s" % [m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else (m.get_class() if m else "none"), m.resource_path.get_file() if m else ""])
			res.append("%s  %.0f m  %s  %s" % [str(g.get_path()).right(90), d, mesh.resource_path.get_file() if mesh else g.get_class(), str(mats).left(200)])
	_seen = now
	return res


func _say(s: String) -> void:
	_out.append(s)
	var f := FileAccess.open("res://tests/_look/hitch_spot.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out))
