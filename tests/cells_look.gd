# CellsLook - D-227: pictures of built map cells (any folder, see preview_cells) with the landmarks on them, under the game's own sky and sun. Job (--job=<json>):
# {"dir": res folder, "cells": ["15_2", ...], "far": ["16_2" ...] shells instead, "landmarks": [ids], "size": [w, h], "out": dir, "shots": [{"name", "cam": [x, eye, z], "look": [x, eye, z], "fov", "hour"}]}
# eye = metres over the ground there. Prints draw calls and triangles of every picture. Depends on: Atmosphere, DayNight, Graphics.
extends Node3D

var dn: DayNight


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 1500.0
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	DirAccess.make_dir_recursive_absolute(str(job.out))
	var dir := str(job.get("dir", "res://world/generated/cells"))
	for c: String in job.cells:
		_add("%s/cell_%s.scn" % [dir, c])
	for c: String in job.get("far", []):
		_add("%s/cell_%s_far.scn" % [dir, c])
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var idx := DataLoader.load_json(dir + "/index.json")
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	for id: String in job.get("landmarks", []):
		var n := _add(str(lms[id].scene))
		if n:
			var p := proj.to_local(float(lms[id].lat), float(lms[id].lon))
			n.position = Vector3(p.x, float(idx.landmarks.get(id, lms[id].get("terrain_y", 0.0))), p.y)
			n.rotation.y = deg_to_rad(float(lms[id].get("rotation_deg", 0.0)))
	get_window().size = Vector2i(job.size[0], job.size[1])
	for i in 3:
		await get_tree().physics_frame
	for s: Dictionary in job.shots:
		dn.set_meta("h", float(s.get("hour", 10.5)))
		cam.fov = float(s.get("fov", 70.0))
		cam.look_at_from_position(_over(s.cam), _over(s.look))
		for i in int(s.get("frames", 5)):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
		print("SHOT %s draws %d tris %d" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _add(path: String) -> Node3D:
	var ps := load(path) as PackedScene
	var n := ps.instantiate() as Node3D if ps else null
	if n == null:
		print("MISSING ", path)
		return null
	add_child(n)
	return n


func _over(p: Array) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p[0], 60, p[2]), Vector3(p[0], -60, p[2]), 1))
	return Vector3(p[0], (float(hit.position.y) if not hit.is_empty() else 0.0) + float(p[1]), p[2])


func _process(_d: float) -> void:
	if dn:
		dn.hour = float(dn.get_meta("h", 10.5))
