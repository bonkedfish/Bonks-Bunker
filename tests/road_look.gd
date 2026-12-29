# RoadLook - D-222: the street materials on flat test strips (main road, residential street, concrete street) at eye height, from a bike and from
# above, without the map. Writes tests/_look/road_<name>.png and road_look.txt. Depends on: StreetLooks, data/art/streets.json.
extends Node3D

const Looks := preload("res://tools/map_import/street_looks.gd")
const SHOTS := [["main_eye", 0.0, Vector3(2.2, 1.7, 0), Vector3(1.0, 0.0, -14)], ["main_bike", 0.0, Vector3(1.8, 1.3, -60), Vector3(1.0, 0.9, -120)],
	["main_down", 0.0, Vector3(0, 9, -100), Vector3(0, 0, -108)], ["home_eye", 40.0, Vector3(1.5, 1.7, 0), Vector3(0.5, 0.0, -14)],
	["home_down", 40.0, Vector3(0, 9, -60), Vector3(0, 0, -68)], ["concrete_eye", 80.0, Vector3(1.5, 1.7, 0), Vector3(0.5, 0.0, -14)]]


func _ready() -> void:
	var looks = Looks.new()
	var err: String = looks.load_data() if looks.has_method("load_data") else ""
	print("looks: ", err)
	_strip(looks.make_surface_material("asphalt"), 0.0, 7.0, 1.0, 0.5)
	_strip(looks.make_surface_material("asphalt"), 40.0, 4.2, 0.0, 0.25)
	_strip(looks.make_surface_material("concrete"), 80.0, 4.2, 0.0, 0.25)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 50, 0)
	sun.light_energy = 1.6
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	var cam := Camera3D.new()
	cam.fov = 70
	add_child(cam)
	cam.make_current()
	for s: Array in SHOTS:
		cam.position = Vector3(s[1], 0, 0) + s[2]
		cam.look_at(Vector3(s[1], 0, 0) + s[3])
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://tests/_look/road_%s.png" % s[0])
	var f := FileAccess.open("res://tests/_look/road_look.txt", FileAccess.WRITE)
	f.store_string("DONE %d pictures" % SHOTS.size())
	f.close()
	get_tree().quit()


func _strip(mat: Material, x: float, half: float, line: float, lanes: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_tangent(Plane(1, 0, 0, 1))
	st.set_color(Color(line, lanes, half / 16.0, 1.0))
	for q: Vector2 in [Vector2(-half, 20), Vector2(-half, -300), Vector2(half, -300), Vector2(-half, 20), Vector2(half, -300), Vector2(half, 20)]:
		st.set_uv(Vector2(x + q.x, q.y))
		st.set_uv2(Vector2(q.x, 400.0 - q.y))
		st.add_vertex(Vector3(x + q.x, 0, q.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
