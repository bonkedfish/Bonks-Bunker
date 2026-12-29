# CarShowroom - D-225: pictures of the cars without the game: sun, sky, asphalt.
# User args: --cars=<body.state[:paint_a[:paint_b[:mode[:wear[:seed]]]]],...>, --views=<front34,side,rear34,...> or --cam=<eye, look, fov>, --out=<dir>, --tag=, --size=<w>x<h>, --lod=near|mid|far.
# Writes <out>/<tag><car>_<view>.png. Depends on: assets/cars.
extends Node3D

const VIEWS := {"front34": [5.2, 1.75, 5.6, 0.0, 0.62, 0.0, 34.0], "rear34": [-5.0, 1.8, -5.8, 0.0, 0.62, 0.0, 34.0], "side": [9.0, 1.2, 0.0, 0.0, 0.68, 0.0, 34.0],
	"front": [1.2, 1.3, 8.0, 0.0, 0.68, 0.0, 28.0], "rear": [-1.2, 1.3, -8.0, 0.0, 0.68, 0.0, 28.0], "top": [3.5, 5.5, 4.0, 0.0, 0.5, 0.0, 40.0], "close": [2.6, 1.55, 2.6, 0.3, 0.75, 0.6, 45.0],
	"inside": [2.2, 1.5, 0.6, 0.0, 0.85, 0.2, 45.0], "bay": [1.6, 2.1, 3.9, 0.0, 0.85, 1.6, 42.0], "boot": [-1.7, 1.9, -4.2, 0.0, 0.65, -1.9, 42.0], "far34": [9.5, 3.0, 11.0, 0.0, 1.2, 0.0, 36.0], "farr": [-9.5, 3.0, -11.0, 0.0, 1.2, 0.0, 36.0]}
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var wh := str(_args.get("size", "960x540")).split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	stage()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var out := str(_args.get("out", "res://tests/_look"))
	var i := 0
	for spec: String in str(_args.cars).split(","):
		var p := spec.split(":")
		var car := make(p, str(_args.get("lod", "near")), i)
		if not _args.has("lod"):  # in the game the middle mesh throws the near one's shadow
			var shade := make(p, "mid", i)
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.add_child(shade)
		add_child(car)
		for v: String in str(_args.get("views", "front34")).split(","):
			var c: Array = Array(str(_args.cam).split_floats(",")) if v == "cam" else VIEWS[v]
			cam.position = Vector3(c[0], c[1], c[2])
			cam.look_at(Vector3(c[3], c[4], c[5]))
			cam.fov = c[6]
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [out, _args.get("tag", ""), p[0], v])
		remove_child(car)
		car.queue_free()
		i += 1
	get_tree().quit()


static func make(p: PackedStringArray, lod: String, i: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = load("res://assets/cars/%s_%s.res" % [p[0].replace(".", "_"), lod])
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var g := func(k: int, d: float) -> float: return float(p[k]) if p.size() > k and p[k] != "" else d
	mm.set_instance_custom_data(0, Color(g.call(5, fmod(0.137 + i * 0.381, 1.0)), g.call(1, 9.0) + 32.0 * g.call(2, 0.0), g.call(4, 0.4), g.call(3, 0.0) + (4.0 if p[0].ends_with("burned") else 0.0)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	return n


func stage() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.36, 0.46, 0.58)
	pm.sky_horizon_color = Color(0.74, 0.71, 0.64)
	pm.ground_horizon_color = Color(0.46, 0.42, 0.36)
	pm.ground_bottom_color = Color(0.16, 0.14, 0.12)
	sky.sky_material = pm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 52.0, 0.0)
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(80.0, 80.0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/asphalt_b/albedo.jpg") if ResourceLoader.exists("res://assets/textures/asphalt_b/albedo.jpg") else null
	m.albedo_color = Color(0.75, 0.73, 0.70)
	m.uv1_scale = Vector3(20.0, 20.0, 20.0)
	m.roughness = 0.95
	pl.material = m
	floor_.mesh = pl
	add_child(floor_)
