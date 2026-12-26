# StreetShots - D-218 H: renders real, saved map cells from a person's height under the game's own sky, sun and exposure,
# without the rest of the game: for judging houses, shops and streets. Job (--job=<json>): {"cells": [res paths], "size": [w, h],
# "out": dir, "hide": [node name prefixes], "shots": [{"name", "cam": [x, z], "look": [x, z], "eye": 1.7, "look_h": 2.0, "fov", "hour"}]}
# cam / look are map metres; heights are measured from the ground there (ray on the cell's own collision).
# Prints draw calls, triangles and buffer memory per shot. Run it like tests/studio.tscn. Depends on: Atmosphere, DayNight.
extends Node3D

var dn: DayNight


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 600.0
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	ResourceLoader.set_abort_on_missing_resources(false)
	DirAccess.make_dir_recursive_absolute(str(job.out))
	get_window().size = Vector2i(96, 54)
	for path: String in job.cells:
		var cell := (load(path) as PackedScene).instantiate() as Node3D
		for nd in cell.find_children("*", "Node3D", true, false):
			for h: String in job.get("hide", []):
				if str(nd.name).begins_with(h):
					nd.set("visible", false)
		add_child(cell)
		await get_tree().process_frame
	get_window().size = Vector2i(job.size[0], job.size[1])
	for i in 4:
		await get_tree().physics_frame
	for s: Dictionary in job.shots:
		dn.set_meta("h", float(s.get("hour", 10.5)))
		cam.fov = float(s.get("fov", 70.0))
		cam.look_at_from_position(_at(s.cam, float(s.get("eye", 1.7))), _at(s.look, float(s.get("look_h", 2.0))))
		for i in int(s.get("frames", 4)):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
		print("SHOT %s draws %d tris %d buffers %.1f MB  %d ms" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, Time.get_ticks_msec()])
	get_tree().quit()


# Map metres + a height over the lowest solid thing there (so a roof or tree above does not count).
func _at(p: Array, h: float) -> Vector3:
	if p.size() == 3:
		return Vector3(p[0], p[1], p[2])
	var y := 0.0
	var from := 60.0
	for i in 12:
		var q := PhysicsRayQueryParameters3D.create(Vector3(p[0], from, p[1]), Vector3(p[0], -60.0, p[1]))
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		y = hit.position.y
		from = y - 0.4
	return Vector3(p[0], y + h, p[1])


func _process(_delta: float) -> void:
	dn.hour = dn.get_meta("h", 10.5)
