# BikeShowroom - D-223: pictures of the motorcycles without the game: a low sun, sky and asphalt, one bike after the other.
# User args: --bikes=<id,id>, --views=<side,front34,...>, --out=<dir>, --scheme=<n>, --seed=<text>, --ride, --steer=<rad>, --tipped, --lod=mid|far, --tag=<file prefix>, --size=<w>x<h>, --cam=<eye x,y,z,look x,y,z,fov>.
# Writes <out>/<tag><bike>_<view>.png and prints what each picture costs. Depends on: BikeRules, BikeModel.
extends Node3D

const VIEWS := {
	"side": [3.6, 0.75, 0.0, 0.0, 0.55, 0.0, 26.0], "left": [-3.6, 0.75, 0.0, 0.0, 0.55, 0.0, 26.0],
	"front34": [2.1, 1.15, -2.5, 0.0, 0.52, 0.0, 30.0], "rear34": [-2.1, 1.15, 2.5, 0.0, 0.52, 0.0, 30.0],
	"engine": [1.35, 0.55, -0.35, 0.0, 0.42, -0.05, 38.0], "engine_l": [-1.35, 0.55, -0.35, 0.0, 0.42, -0.05, 38.0],
	"bars": [0.0, 1.62, 0.55, 0.0, 0.92, -0.6, 55.0], "front": [0.35, 0.8, -3.0, 0.0, 0.55, 0.0, 26.0],
	"rear": [0.35, 0.9, 3.0, 0.0, 0.55, 0.0, 26.0], "wheel": [1.1, 0.45, -1.15, 0.0, 0.35, -0.7, 36.0],
}
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var wh := str(_args.get("size", "960x540")).split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	stage(self)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var out := str(_args.get("out", "res://tests/_look"))
	var ids: Array = Array(str(_args.bikes).split(",")) if _args.has("bikes") else BikeRules.data().bikes.keys()
	for id: String in ids:
		var bike := make_bike(id, int(_args.get("scheme", 0)), str(_args.get("seed", "c1_1")))
		add_child(bike)
		for v: String in str(_args.get("views", "side")).split(","):
			var c: Array = Array(str(_args.cam).split_floats(",")) if v == "cam" else VIEWS[v]
			cam.position = Vector3(c[0], c[1], c[2])
			cam.look_at(Vector3(c[3], c[4], c[5]))
			cam.fov = c[6]
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [out, _args.get("tag", ""), id, v])
		print("%s draws %d tris %d" % [id, RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		remove_child(bike)
		bike.queue_free()
	get_tree().quit()


func make_bike(id: String, scheme: int, seed_text: String) -> Node3D:
	var b := BikeModel.new()
	b.setup(id, scheme, seed_text)
	if _args.has("ride"):
		b.pose(0.0, 0.0, float(_args.get("steer", 0.0)))
		b.stand(0.0)
		b.gauges(62.0, 4200.0)
		b.lamps(true, false)
	else:
		b.park(_args.has("tipped"))
	if _args.has("lod"):  # judge a far mesh from near
		for c in b.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).visible = (c as MeshInstance3D).mesh == BikeMesh.part(id, str(_args.lod))
			(c as MeshInstance3D).visibility_range_begin = 0.0
			(c as MeshInstance3D).visibility_range_end = 0.0
	return b


# Sun, sky and an asphalt floor (shared with the other bike pictures).
static func stage(root: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.30, 0.42, 0.58)
	pm.sky_horizon_color = Color(0.72, 0.68, 0.60)
	pm.ground_horizon_color = Color(0.50, 0.45, 0.38)
	pm.ground_bottom_color = Color(0.16, 0.14, 0.12)
	sky.sky_material = pm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	we.environment = e
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_color = Color(1.0, 0.92, 0.80)
	sun.light_energy = 1.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	floor_mi.mesh = pl
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/asphalt_b/albedo.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/asphalt_b/normal.jpg")
	m.uv1_scale = Vector3(20, 20, 20)
	m.albedo_color = Color(0.8, 0.78, 0.74)
	m.roughness = 0.95
	floor_mi.material_override = m
	root.add_child(floor_mi)
