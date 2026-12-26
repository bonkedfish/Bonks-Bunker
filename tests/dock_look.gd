# DockLook — session 12-11 job 3: the Meepo charging dock, close up, before / after its look (two boards docked).
# Shot tests/_look/dock_look_<tag>.png (tag file tests/_look/dock_look_tag.txt: "before done" -> after).
# Depends on: MeepoDock.
extends Node3D

const TAG_FILE := "res://tests/_look/dock_look_tag.txt"


func _ready() -> void:
	var tag := "before"
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	get_window().size = Vector2i(960, 720)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.26, 0.28)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.4, 0.4, 0.42)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 10)
	floor_mi.mesh = pm
	add_child(floor_mi)
	var dock := MeepoDock.new()
	add_child(dock)
	dock._sync([1, 0, 7, 0])
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0.9, 1.4, -2.2), Vector3(0, 0.6, 0))
	cam.current = true
	for f in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_look/dock_look_%s.png" % tag)
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	get_tree().quit()
