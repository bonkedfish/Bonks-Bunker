# PlantLook - D-219 pictures of the ground plants without the map (tests/plant_field.gd): a corn field, a soy field, a meadow,
# reeds, flowers, litter under the game's sky, ground shader and graphics tier. Job (--job=<json>): {"size", "out", "tier",
# "shots": [{"name", "cam", "look", "hour", "fov", "act": "none" | "trails" | "horde" | "blast", "autumn", "snow"}]}. Prints
# draw calls, triangles and how long the grass took. Depends on: PlantField, PlantCards, StreetLooks, CropRows, Atmosphere, DayNight.
extends Node3D

const Field := preload("res://tests/plant_field.gd")

var f: Node3D
var cam: Camera3D
var dn: DayNight
var rows: CropRows
var hour := 15.0


func _ready() -> void:
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	var sz: Array = job.get("size", [960, 540])
	get_window().size = Vector2i(sz[0], sz[1])
	var out := str(job.get("out", "/tmp/plants"))
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = str(job.get("tier", "high")); Graphics._apply()
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 70.0
	PlantCards.materials()
	f = Field.new()
	add_child(f)
	f.build()
	var mask := PackedByteArray()
	mask.resize(512 * 512)
	mask.fill(255)
	f.grass._mask_n = 512
	for c: Vector2i in f.near_loaded:
		f.grass._masks[c] = mask
	_ground()
	_plants()
	rows = CropRows.new()
	add_child(rows)
	f.start_reactor()
	for s: Dictionary in job.get("shots", []):
		await _shot(s, out)
	get_tree().quit()


func _ground() -> void:
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector2 in [Vector2(-300, -300), Vector2(500, -300), Vector2(500, 500), Vector2(-300, -300), Vector2(500, 500), Vector2(-300, 500)]:
		st.set_uv(v)
		st.set_normal(Vector3.UP)
		st.set_tangent(Plane(1, 0, 0, 1))
		st.set_color(Color.WHITE)
		st.add_vertex(Vector3(v.x, 0, v.y))
	mi.mesh = st.commit()
	mi.material_override = StreetLooks.new().make_ground_material()
	add_child(mi)


func _build(id: String, i: int) -> Mesh:
	var p: Dictionary = DataLoader.load_json("res://data/art/vegetation.json").plants[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash() + i
	return PlantCards.build(rng, str(p.kind), p, i)


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for spec: Array in [["corn", "corn_far", 64, 0], ["corn", "corn_far", 128, 0], ["soy", "soy_far", 0, 0]]:
		var by := {}
		var far := []
		for r in 41:
			for q in 7:
				var xf := Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.95, 1.05)), Vector3(spec[2] + r * 1.5, 0, spec[3] + q * 8.0))
				var v := rng.randi() % 3
				if not by.has(v):
					by[v] = []
				by[v].append(xf)
				far.append(xf)
		for v: int in by:
			f.plants(spec[0], v, _build(spec[0], v), by[v], 0.0, 160.0)
		if spec[2] == 128:
			f.plants(spec[1], 0, _build(spec[1], 0), far.map(func(x: Transform3D) -> Transform3D: return x.translated(Vector3(0, 0, -64))), 0.0, 400.0)
	for spec: Array in [["tall_grass", 3, 40.0, 72.0, 34, 0.5, 1.1], ["dead_grass", 3, 52.0, 74.0, 20, 0.35, 0.8], ["wildflowers", 4, 46.0, 66.0, 26, 0.3, 0.6], ["reeds", 2, 66.0, 74.0, 22, 1.2, 2.0],
			["leaf_litter", 4, 33.0, 60.0, 30, 0.9, 1.4], ["twigs", 3, 33.0, 60.0, 9, 0.8, 1.3], ["rocks", 3, 33.0, 60.0, 8, 0.7, 1.5], ["branch", 3, 34.0, 61.0, 4, 1.5, 3.0]]:
		for v in int(spec[1]):
			var xfs := []
			for k in ceili(float(spec[4]) / float(spec[1])):
				var s := rng.randf_range(spec[5], spec[6])
				xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(spec[2] + rng.randfn(0, 3.0), 0, spec[3] + rng.randfn(0, 1.6))))
			f.plants(spec[0], v, _build(spec[0], v), xfs)


func _process(_d: float) -> void:
	dn.hour = hour


func _shot(s: Dictionary, out: String) -> void:
	hour = float(s.get("hour", 15.0))
	cam.fov = float(s.get("fov", 70.0))
	var c: Array = s.cam
	var l: Array = s.look
	cam.position = Vector3(c[0], c[1], c[2])
	cam.look_at(Vector3(l[0], l[1], l[2]))
	for g: String in ["autumn", "snow"]:
		RenderingServer.global_shader_parameter_set(g, float(s.get(g, 0.0)))
	RenderingServer.global_shader_parameter_set("wind_strength", float(s.get("wind", 0.3)))
	get_viewport().disable_3d = true
	for i in 600:
		await get_tree().process_frame
		if i > 12 and not f.grass.busy():
			break
	match str(s.get("act", "none")):
		"trails":
			await _walk([[Vector3(l[0], 0, l[2]) + Vector3(-3, 0, 3), Vector3(l[0], 0, l[2]) + Vector3(2, 0, -5)]], 0.08)
		"horde":
			var ways := []
			for k in 9:
				ways.append([Vector3(l[0] - 5 + k * 1.1, 0, l[2] + 6), Vector3(l[0] - 3 + k * 0.7, 0, l[2] - 8 - (k % 3))])
			await _walk(ways, 0.1)
		"blast":
			PlantReactor.blast(Vector3(l[0], 0, l[2]), 4.0)
	get_viewport().disable_3d = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s.name])
	print("%s: draw calls %d, triangles %.0f k, tufts %d chunks (last %.1f ms), corn blocks %d, reactor %d us, snaps %d" % [s.name,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, f.grass.active.size(), f.grass.build_ms, rows.made, f.reactor.cost_us, f.reactor.snaps])


# Bodies (capsules) walk these ways and stand at the end.
func _walk(ways: Array, step: float) -> void:
	var men := []
	for w: Array in ways:
		var b := Node3D.new()
		var m := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.24; cap.height = 1.75
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.24, 0.25, 0.28)
		cap.material = mat
		m.mesh = cap
		m.position.y = 0.88
		b.add_child(m)
		add_child(b)
		b.position = w[0]
		b.add_to_group("hittable" if ways.size() > 1 else "players")
		men.append(b)
	f.reactor._list_in = 0.0
	for i in 3:
		await get_tree().process_frame
	var n := int((ways[0][0] as Vector3).distance_to(ways[0][1]) / step)
	for i in n:
		for k in men.size():
			men[k].position = (ways[k][0] as Vector3).lerp(ways[k][1], float(i + 1) / n)
		await get_tree().process_frame
