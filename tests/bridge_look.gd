# BridgeLook - D-221: pictures of the bridges and level roads from the saved cells alone (no game running), with a plain sun.
# Writes tests/_look/bridge_<n>.png. Args: --dir=res://<cells>, --shots=<x,y,z,x2,y2,z2;...> (eye and target).
# Depends on: the map cells.
extends Node3D

var _dir := "res://world/generated/cells"
var _shots := "1390,1.8,1441,1500,2,1446;1487,8,1540,1488,3,1455;1420,12,1500,1490,0,1462;1500,6.7,1520,1499.5,5.2,1440;1470,0.3,1462,1500,4,1466"


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
	var grid := CellGrid.from_config(DataLoader.load_json("res://data/map/import_config.json"))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.7, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 1500.0
	cam.make_current()
	get_window().size = Vector2i(960, 540)
	var have := {}
	var n := 0
	for s in _shots.split(";"):
		var v := s.split_floats(",")
		cam.position = Vector3(v[0], v[1], v[2])
		cam.look_at(Vector3(v[3], v[4], v[5]))
		for p: Vector3 in [cam.position, Vector3(v[3], 0, v[5])]:
			var c := grid.cell_of(p)
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var path := "%s/cell_%d_%d.scn" % [_dir, c.x + dx, c.y + dz]
					if not have.has(path) and ResourceLoader.exists(path):
						have[path] = true
						add_child((load(path) as PackedScene).instantiate())
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://tests/_look/bridge_%d.png" % n)
		n += 1
	print("BRIDGE_LOOK done ", n)
	get_tree().quit()
