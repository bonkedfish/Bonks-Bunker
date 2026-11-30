# CottonmillLook — D-129 Cottonmill realism check in the real map: stands on the tee pads of holes 2, 3 and 4 (the
# user's photos) at eye height looking down the fairway, close-ups of a hole sign and the leaves round a tee; checks
# the leaf-litter / dirt paint and the 3D leaf drifts were baked into the loaded cells; frame time, draw calls,
# primitives and video memory standing on hole 4. Results: tests/_look/cottonmill_result.txt (ends with the failure
# count); screenshots tests/_look/cottonmill_*.png.
# Depends on: scenes/main.tscn, DiscCourse (group "disc_courses"), WorldStreamer, the rebuilt Cottonmill cells.
extends Node

const OUT_DIR := "res://tests/_look"

var _log := PackedStringArray()
var _fails := 0
var _me: Node3D
var _cam: Camera3D
var _streamer: Node
var _seen := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.world_picker.choose_new("zz cottonmill")
	main.menu.play_offline.emit()
	await get_tree().create_timer(5.0).timeout
	var prompt := get_tree().get_first_node_in_group("name_prompt")
	if prompt and prompt.visible:
		prompt.submit("Bonk")
	_me = get_tree().get_first_node_in_group("local_player")
	_me.health.invulnerable = true
	_streamer = get_tree().get_first_node_in_group("world_streamer")
	var grass := get_tree().get_first_node_in_group("grass")
	if grass:
		grass._apply_tier("high")
	var weather := get_tree().get_first_node_in_group("weather")
	if weather:
		weather.request_mode("clear")
	var dn := get_tree().get_first_node_in_group("daynight")
	if dn:
		dn.hour = 15.5
	var zd := get_tree().get_first_node_in_group("zombie_director")
	if zd:
		zd.set("_spawn_timer", 1.0e9)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	add_child(_cam)
	var course: DiscCourse = null
	for c: Node in get_tree().get_nodes_in_group("disc_courses"):
		if (c as DiscCourse).course_id == "cottonmill":
			course = c
	_check(course != null, "Cottonmill course in the world")
	if course == null:
		_finish(main)
		return
	_me.global_position = course.tee_position(3) + Vector3.UP * 2.0
	await get_tree().create_timer(8.0).timeout
	var paint := {"leaves": 0, "dirt": 0}
	var leaf_drifts := 0
	for cell: Node in _streamer.near_loaded.values():
		for k: String in paint:
			var mi := cell.find_child("Paint_cottonmill_dgc_" + k, true, false) as MeshInstance3D
			if mi:
				paint[k] += mi.mesh.get_faces().size() / 3
				if _seen < 12:
					_seen += 1
					var arr := mi.mesh.surface_get_arrays(0)
					var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
					var lo := 1.0
					var full := 0
					for cc in cols:
						lo = minf(lo, cc.a)
						full += 1 if cc.a > 0.99 else 0
					var mat := mi.material_override
					_log.append("  %s %s: %d verts, alpha min %.2f, %d at 1, material %s priority %d" % [cell.name, k, cols.size(), lo, full,
						mat.get_class() if mat else "none", mat.render_priority if mat else -99])
		for mmi: MultiMeshInstance3D in cell.find_children("*", "MultiMeshInstance3D", true, false):
			var label := "%s %s %s" % [mmi.name, mmi.multimesh.mesh.resource_path if mmi.multimesh and mmi.multimesh.mesh else "",
				mmi.multimesh.mesh.resource_name if mmi.multimesh and mmi.multimesh.mesh else ""]
			if label.contains("leaf_litter"):
				leaf_drifts += mmi.multimesh.instance_count
			elif _seen < 6:
				_seen += 1
				_log.append("  multimesh: " + label)
	_check(paint.leaves > 0, "leaf litter painted in the loaded cells (%d triangles)" % paint.leaves)
	_check(paint.dirt > 0, "dirt paths painted (%d triangles)" % paint.dirt)
	_check(leaf_drifts > 0, "3D leaf drifts baked in the loaded cells (%d)" % leaf_drifts)
	for i: int in [1, 2, 3]:  # holes 2, 3, 4
		var tee := course.tee_position(i)
		var h: Dictionary = course.course.holes[i]
		var next: Array = h.via[0] if h.has("via") else h.basket
		var look := Vector3(float(next[0]), tee.y, float(next[1]))
		var dir := (look - tee)
		dir.y = 0.0
		dir = dir.normalized()
		var eye := tee - dir * 1.6 + Vector3.UP * 1.65
		await _shot("hole%d" % (i + 1), eye, eye + dir * 30.0 + Vector3.DOWN * 3.0)
		if i == 3:
			await _perf("standing on hole 4's tee")
			var side := Vector3(-dir.z, 0, dir.x)
			await _shot("hole4_ground", tee + side * 1.5 + Vector3.UP * 1.2 - dir * 0.5, tee + side * 3.0 + dir * 2.0)
	var t3 := course.tee_position(2)  # debug views of hole 3's path from above: dirt only, leaves only
	var top := t3 + Vector3(0, 9, 0)
	var h3: Dictionary = course.course.holes[2]
	var n3: Array = h3.via[0] if h3.has("via") else h3.basket
	var d3 := (Vector3(float(n3[0]), t3.y, float(n3[1])) - t3).normalized()
	for show: String in ["dirt", "leaves"]:
		for cell: Node in _streamer.near_loaded.values():
			for k: String in ["leaves", "dirt"]:
				var mi := cell.find_child("Paint_cottonmill_dgc_" + k, true, false) as MeshInstance3D
				if mi:
					mi.visible = k == show
		await _shot("top_" + show, top + d3 * 4.0, t3 + d3 * 9.0)
	for cell: Node in _streamer.near_loaded.values():
		for k: String in ["leaves", "dirt"]:
			var mi := cell.find_child("Paint_cottonmill_dgc_" + k, true, false) as MeshInstance3D
			if mi:
				mi.visible = true
	await _shot("top_both", top + d3 * 4.0, t3 + d3 * 9.0)
	var t2 := course.tee_position(1)
	var h2: Dictionary = course.course.holes[1]
	var n2: Array = h2.via[0] if h2.has("via") else h2.basket
	var d2 := (Vector3(float(n2[0]), t2.y, float(n2[1])) - t2)
	d2.y = 0.0
	d2 = d2.normalized()
	var s2 := d2.cross(Vector3.UP).normalized()
	var sign_at := t2 - d2 * 3.1 + s2 * 1.45  # DiscCourse._add_tee: beside the back of the pad, on the right
	await _shot("sign_a", sign_at - d2 * 1.3 + Vector3.UP * 1.15, sign_at + Vector3.UP * 1.05)
	await _shot("sign_b", sign_at + d2 * 1.3 + Vector3.UP * 1.15, sign_at + Vector3.UP * 1.05)
	_finish(main)


func _finish(main: Node) -> void:
	_log.append("%d failure(s)" % _fails)
	var f := FileAccess.open(OUT_DIR + "/cottonmill_result.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	SaveStore.delete(main.saves.world_slug)
	get_tree().quit()


func _shot(shot_name: String, from: Vector3, to: Vector3) -> void:
	_me.global_position = from + Vector3.UP * 0.5
	_me.velocity = Vector3.ZERO
	_cam.make_current()
	_cam.global_position = from
	_cam.look_at(to)
	await get_tree().create_timer(3.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT_DIR + "/cottonmill_%s.png" % shot_name))
	_log.append("shot cottonmill_%s.png" % shot_name)


func _perf(label: String) -> void:
	await get_tree().create_timer(4.0).timeout
	var sum := 0.0
	for i in 90:
		await get_tree().process_frame
		sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_log.append("%s: frame %.1f ms, %d draw calls, %d k primitives, %.0f MB video memory" % [label, sum / 90.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_log.append(("PASS " if ok else "FAIL ") + what)
