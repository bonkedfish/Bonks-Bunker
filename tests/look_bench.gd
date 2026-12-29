# LookBench — shared helper for the D-135..D-139 look tests: starts an offline throwaway world, forces the high
# tier for the run (Graphics.choice is not saved), clear weather, no zombie spawns; teleports a free camera; takes
# screenshots; and measures a settled scene: GPU and CPU render time (RenderingServer measured times, averaged over
# 120 frames), frame time from delta (vsync can cap it), draw calls, primitives, video memory.
# Fixed spots: "street" (the street in front of bonk_house, eye level), "mid" (the middle of the map grid) and
# "interior" (D-141: inside bonk_house, eye level, from its origin toward one side of the room) and "downtown"
# (D-147: a street beside the brix landmark, the dense downtown block) and "country" (D-157: farmland east of town).
# Depends on: scenes/main.tscn, Graphics, DayNight, WeatherDirector, ZombieDirector, WorldStreamer.
extends Node

const OUT_DIR := "res://tests/_look"

var main: Node
var me: Node3D
var cam: Camera3D
var streamer: Node
var lines := PackedStringArray()
var fails := 0
var prefix := "look"


func start(world: String, file_prefix: String) -> void:
	prefix = file_prefix
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	Graphics.choice = "high"
	Graphics._apply()
	main = load("res://scenes/main.tscn").instantiate()
	get_parent().add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.world_picker.choose_new(world)
	main.menu.play_offline.emit()
	await get_tree().create_timer(5.0).timeout
	var prompt := get_tree().get_first_node_in_group("name_prompt")
	if prompt and prompt.visible:
		prompt.submit("Bonk")
	me = get_tree().get_first_node_in_group("local_player")
	me.health.invulnerable = true
	streamer = get_tree().get_first_node_in_group("world_streamer")
	weather("clear", true)
	var zd := get_tree().get_first_node_in_group("zombie_director")
	if zd:
		zd.set("_spawn_timer", 1.0e9)
	var pm := get_tree().get_first_node_in_group("pause_menu")
	if pm:
		pm.set_process_unhandled_input(false)  # a key press on the PC mid-run must not pause the screenshots
	cam = Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


# Forces a weather state; instant = skip the blend (levels jump straight there).
func weather(state: String, instant := false) -> void:
	var w := get_tree().get_first_node_in_group("weather")
	if w == null:
		return
	w.request_mode(state)
	if instant:
		var st: Dictionary = WeatherRules.tuning().states[state]
		w.levels = Vector3(float(st.rain), float(st.storm), float(st.fog))
		w.air = WeatherRules.air_levels(state, w._t)  # D-224
		w._look = w.air.duplicate()


func hour(h: float) -> void:
	var dn := get_tree().get_first_node_in_group("daynight")
	if dn:
		dn.hour = h


# [eye, look_at] for a named spot; the camera is put there too, so a perf() right after measures that view.
func spot(spot_name: String) -> Array:
	var v: Array = await _spot(spot_name)
	look(v[0], v[1])
	return v


func _spot(spot_name: String) -> Array:
	if spot_name == "mid":
		var g: Object = streamer.grid
		var c := Vector3(g.origin.x + g.cells_x * g.cell_size * 0.5, 0.0, g.origin.y + g.cells_z * g.cell_size * 0.5)
		await go(c + Vector3(0, 60, 0))
		var p := Vector3(c.x, ground_y(c) + 1.7, c.z)
		return [p, p + Vector3(60, -1.0, -40)]
	if spot_name == "country":  # D-157: farmland out east of town, eye level, looking across the fields
		var gc: Object = streamer.grid
		var cc := Vector3(gc.origin.x + 33.5 * gc.cell_size, 0.0, gc.origin.y + 14.5 * gc.cell_size)
		await go(cc + Vector3(0, 60, 0))
		var pc := Vector3(cc.x, ground_y(cc) + 1.7, cc.z)
		return [pc, pc + Vector3(70, -2.0, 30)]
	if spot_name == "downtown":
		var dt := (get_tree().root.find_child("brix", true, false) as Node3D).global_position
		await go(dt + Vector3(0, 30, 0))
		var rd := road_near(dt)
		if rd.is_empty():
			return [dt + Vector3(0, 1.7, 25), dt + Vector3(40, 0, 25)]
		return [rd[0] + Vector3.UP * 1.7, rd[1] + Vector3.UP * 1.2]
	var house := get_tree().root.find_child("bonk_house", true, false) as Node3D
	var home := house.global_position
	if spot_name == "interior":
		await go(house.global_transform * Vector3(0, 0.2, 0))
		return _room_view(house)
	await go(home + Vector3(0, 30, 0))
	var r := road_near(home)
	if r.is_empty():
		return [home + Vector3(0, 1.7, 20), home + Vector3(60, 0, 20)]
	return [r[0] + Vector3.UP * 1.7, r[1] + Vector3.UP * 1.2]


# [eye, target] in a room of `house`: the first spot on a 1.5 m grid round its origin with a ceiling above and 1.5 m
# clear all round, looking down its longest free direction.
func _room_view(house: Node3D) -> Array:
	var space := me.get_world_3d().direct_space_state
	var dirs := [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3(1, 0, 1).normalized(), Vector3(-1, 0, 1).normalized()]
	for r in 6:
		for gx in range(-r, r + 1):
			for gz in range(-r, r + 1):
				if maxi(absi(gx), absi(gz)) != r:
					continue
				var eye := house.global_transform * Vector3(gx * 1.5, 1.6, gz * 1.5)
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + Vector3.UP * 3.5, 1)).is_empty():
					continue  # no ceiling: outside
				var best := Vector3.ZERO
				var best_d := 0.0
				var ok := true
				for d: Vector3 in dirs:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + d * 30.0, 1))
					var dist := 30.0 if hit.is_empty() else eye.distance_to(hit.position)
					if dist < 1.5:
						ok = false
						break
					if dist > best_d and dist < 30.0:
						best_d = dist
						best = d
				if ok and best_d > 2.5:
					return [eye, eye + best * best_d + Vector3.DOWN * 0.4]
	return [house.global_transform * Vector3(0, 1.6, 0), house.global_transform * Vector3(4, 1.3, 3)]


# Two asphalt points near `p` ~25 m apart along a street (world space), or [] if none loaded.
func road_near(p: Vector3) -> Array:
	var best := Vector3.INF
	var pts := PackedVector3Array()
	for cell: Node in streamer.near_loaded.values():
		var mi := cell.get_node_or_null("Street_asphalt") as MeshInstance3D
		if mi == null:
			continue
		for v: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var w := mi.global_transform * v
			pts.append(w)
			var d := w.distance_to(p)
			if d > 25.0 and d < 120.0 and (best == Vector3.INF or d < best.distance_to(p)):
				best = w
	if best == Vector3.INF:
		return []
	var far := Vector3.INF
	for w in pts:
		var d := w.distance_to(best)
		if d > 40.0 and d < 50.0 and absf(w.y - best.y) < 2.0:
			far = w
			break
	return [best, far] if far != Vector3.INF else []


func go(p: Vector3) -> void:
	me.global_position = p
	me.velocity = Vector3.ZERO
	await get_tree().create_timer(4.0).timeout


func look(from: Vector3, to: Vector3) -> void:
	me.global_position = from + Vector3.UP * 0.5
	me.velocity = Vector3.ZERO
	cam.make_current()
	cam.global_position = from
	cam.look_at(to)


func shot(shot_name: String, from: Vector3, to: Vector3, settle := 3.0) -> void:
	look(from, to)
	await get_tree().create_timer(settle).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s_%s.png" % [OUT_DIR, prefix, shot_name]))
	lines.append("shot %s_%s.png" % [prefix, shot_name])


# Measures the current view; returns {gpu, cpu, frame, dc, prims_k, vram_mb} and logs one line.
func perf(label: String) -> Dictionary:
	var rid := get_viewport().get_viewport_rid()
	for i in 20:
		await get_tree().process_frame
	var gpu := 0.0
	var cpu := 0.0
	var frame := 0.0
	var n := 120
	for i in n:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		frame += get_process_delta_time() * 1000.0
	var r := {"gpu": gpu / n, "cpu": cpu / n, "frame": frame / n,
		"dc": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"prims_k": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
		"vram_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0}
	lines.append("PERF %s: GPU %.2f ms, render CPU %.2f ms, frame %.2f ms, %d draw calls, %d k primitives, %.0f MB video memory"
		% [label, r.gpu, r.cpu, r.frame, r.dc, r.prims_k, r.vram_mb])
	return r


# D-147: shows / hides every geometry node in the loaded near cells whose name starts with one of `prefixes`
# (before / after shots of baked content); returns how many nodes matched.
func set_named(prefixes: Array, on: bool) -> int:
	var n := 0
	for cell: Node in streamer.near_loaded.values():
		for g: Node in cell.find_children("*", "GeometryInstance3D", true, false):
			for p: String in prefixes:
				if str(g.name).begins_with(p):
					(g as GeometryInstance3D).visible = on
					n += 1
					break
	return n


# Instances of MultiMeshes named with one of `prefixes` in the loaded near cells.
func count_named(prefixes: Array) -> int:
	var n := 0
	for cell: Node in streamer.near_loaded.values():
		for g: Node in cell.find_children("*", "MultiMeshInstance3D", true, false):
			for p: String in prefixes:
				if str(g.name).begins_with(p):
					n += (g as MultiMeshInstance3D).multimesh.instance_count
					break
	return n


func ground_y(p: Vector3) -> float:
	var hit := me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 200.0, p + Vector3.DOWN * 200.0, 17))
	return (hit.position as Vector3).y if not hit.is_empty() else p.y


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	lines.append(("PASS " if ok else "FAIL ") + what)


func finish(result_name: String) -> void:
	lines.append("%d failure(s)" % fails)
	var f := FileAccess.open("%s/%s" % [OUT_DIR, result_name], FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	SaveStore.delete(main.saves.world_slug)
	get_tree().quit()
