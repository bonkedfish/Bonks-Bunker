# RailLook - D-227: pictures of the railway's models and of built map cells with the game's own sky and light. Job file (--job=<path>, json):
# {"size": [w, h], "out": dir, "shots": [{"name", "cars": [[model, x, z, yaw_deg, seed, colour A + 32 B, wear, flags, roll_deg?, y?], ...], "lod": "near", "track": metres of plain track under them (0 = none),
#   "cells": [near cell files], "far": [far cell files], "scenes": [[scene, x, y, z, yaw]], "landmarks": [keys, set down as the game does with the index.json beside the first cell], "cam": [x, y, z], "look": [x, y, z], "fov", "hour"}]}. "map": true = cam and look are map coordinates.
# Depends on: Atmosphere, DayNight, Graphics, assets/rail.
extends Node3D

var cam := Camera3D.new()
var dn: DayNight
var things := Node3D.new()
var last := ""


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	add_child(cam); cam.current = true; cam.far = 1500.0
	add_child(things)
	var job_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job_path = a.trim_prefix("--job=")
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(job_path))
	get_window().size = Vector2i(job.size[0], job.size[1])
	DirAccess.make_dir_recursive_absolute(job.out)
	_raw_textures()
	for s: Dictionary in job.shots:
		await _shot(s, job.out)
	get_tree().quit()


# Before the import has run the new textures are read from their files.
func _raw_textures() -> void:
	var list := {"train": {"letters": "assets/rail/letters.png", "graffiti": "assets/rail/graffiti.png"}, "bed": {"stones": "assets/textures/ballast/albedo.jpg", "detail": "assets/textures/ballast/detail.png"}}
	for m: String in list:
		if not ResourceLoader.exists("res://assets/rail/%s.tres" % m):
			continue
		var mat: ShaderMaterial = load("res://assets/rail/%s.tres" % m)
		for k: String in list[m]:
			if mat.get_shader_parameter(k) == null:
				var img := Image.load_from_file(ProjectSettings.globalize_path("res://" + list[m][k]))
				img.generate_mipmaps()
				mat.set_shader_parameter(k, ImageTexture.create_from_image(img))


var _hour := 14.0


func _process(_dt: float) -> void:
	if dn:
		dn.hour = _hour


func _shot(s: Dictionary, out: String) -> void:
	_hour = float(s.get("hour", 14.0))
	dn.hour = _hour
	var key := JSON.stringify([s.get("cars"), s.get("cells"), s.get("far"), s.get("scenes"), s.get("landmarks"), s.get("lod"), s.get("track")])
	if key != last:
		last = key
		for c in things.get_children():
			c.free()
		if float(s.get("track", 0.0)) > 0.0:
			_track(float(s.track))
		for c: Array in s.get("cars", []):
			var mi := MeshInstance3D.new()
			mi.mesh = load("res://assets/rail/%s_%s.res" % [c[0], s.get("lod", "near")])
			mi.set_instance_shader_parameter("look_own", Vector4(c[4], c[5], c[6], c[7]))
			mi.position = Vector3(c[1], c[9] if c.size() > 9 else 0.0, c[2])
			mi.rotation = Vector3(0, deg_to_rad(c[3]), deg_to_rad(c[8] if c.size() > 8 else 0.0))
			things.add_child(mi)
		for f: String in s.get("cells", []) + s.get("far", []):
			things.add_child((load(f) as PackedScene).instantiate())
		for c: Array in s.get("scenes", []):
			var n := (load(c[0]) as PackedScene).instantiate() as Node3D
			n.position = Vector3(c[1], c[2], c[3])
			n.rotation.y = deg_to_rad(c[4])
			things.add_child(n)
		for k: String in s.get("landmarks", []):
			var lm: Dictionary = DataLoader.load_json("res://data/map/landmarks.json")[k]
			var c := DataLoader.load_json("res://data/map/import_config.json")
			var heights: Dictionary = DataLoader.load_json(str(s.cells[0]).get_base_dir() + "/index.json").landmarks
			var n := (load(lm.scene) as PackedScene).instantiate() as Node3D
			n.position = MapProjection.new(float(c.center_lat), float(c.center_lon)).to_world(float(lm.lat), float(lm.lon), float(heights.get(k, 0.0)))
			if not heights.has(k):  # (a later partial build left it out)
				n.position.y = load("res://tools/map_import/rail_line.gd").load_map().raw.call(n.position.x, n.position.z)
			n.rotation.y = deg_to_rad(float(lm.get("rotation_deg", 0.0)))
			things.add_child(n)
	cam.fov = float(s.get("fov", 55.0))
	cam.position = Vector3(s.cam[0], s.cam[1], s.cam[2])
	cam.look_at(Vector3(s.look[0], s.look[1], s.look[2]))
	for i in int(s.get("frames", 8)):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, s.name], 0.9)
	print("shot %s draws %d prims %d" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


# A plain piece of track along z for looking at models: ground, bed, ties, rails.
func _track(l: float) -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(120, l + 60); g.mesh = pm; g.position.y = -0.9
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.36, 0.33, 0.24); gm.roughness = 1.0; g.material_override = gm
	things.add_child(g)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[-3.4, -1.0, 1.0], [-1.9, -0.19, 0.0], [0.0, -0.195, 0.0], [1.9, -0.19, 0.0], [3.4, -1.0, 1.0]]
	var n := int(l / 2.0)
	for i in n:
		var z0 := -l * 0.5 + i * 2.0
		for k in 4:
			for v: Array in [[k, z0], [k + 1, z0], [k + 1, z0 + 2.0], [k, z0], [k + 1, z0 + 2.0], [k, z0 + 2.0]]:
				var p: Array = prof[v[0]]
				st.set_normal(Vector3.UP if p[2] < 0.5 else Vector3(signf(p[0]) * 0.45, 0.89, 0)); st.set_uv(Vector2(p[0], v[1])); st.set_uv2(Vector2(0, p[2])); st.set_color(Color(0.2, 0, 0)); st.add_vertex(Vector3(p[0], p[1], v[1]))
	var b := MeshInstance3D.new(); b.mesh = st.commit(); b.material_override = load("res://assets/rail/bed.tres"); things.add_child(b)
	var rb: GDScript = load("res://tools/map_import/rail_builder.gd")
	var rs := SurfaceTool.new(); rs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sg: float in [-0.7525, 0.7525]:
		rb._rail_piece(rs, [Vector2(0, -l * 0.5), Vector2(0, 1), 0.0], [Vector2(0, l * 0.5), Vector2(0, 1), 0.0], sg, 0.0, l)
	var r := MeshInstance3D.new(); r.mesh = rs.commit(); r.material_override = load("res://assets/rail/train.tres"); things.add_child(r)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = load("res://assets/rail/tie_concrete_near.res"); mm.instance_count = int(l / 0.61)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, 0, -l * 0.5 + (i + 0.5) * 0.61))); mm.set_instance_custom_data(i, Color(randf(), 0, 0.6, 0))
	var t := MultiMeshInstance3D.new(); t.multimesh = mm; things.add_child(t)
