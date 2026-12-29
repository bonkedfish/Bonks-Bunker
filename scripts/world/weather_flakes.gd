# WeatherFlakes — D-224 W what falls slowly: snow, ash and the fallout of a radiation storm, and the steam of acid rain on the ground (child of WeatherDirector, every
# peer, presentation only). One cloud of flakes round the camera (one draw; colour, size, fall and drift by whichever weather is strongest) and one of steam at ground
# height, both only while needed and never under a roof. They use the same kinds of particle and material as AmbientParticles, so no new shaders for the flakes.
# Amounts x the graphics tier's ambient_particles (never under low_share). Numbers: data/tuning/weather.json "flakes", "steam". Depends on: WeatherDirector (parent),
# WeatherRules, Graphics, Atmosphere (lit).
class_name WeatherFlakes
extends Node3D

const KINDS := {4: "snow", 3: "ash", 1: "rad"}  # index in WeatherRules.AIR -> its numbers

var flakes: GPUParticles3D
var steam: GPUParticles3D
var _t: Dictionary
var _w: WeatherDirector
var _mat: StandardMaterial3D
var _pm: ParticleProcessMaterial
var _smat: StandardMaterial3D
var _kind := ""
var _slow := 0.0
var _soft: Texture2D      # snow, fallout
var _torn: Texture2D      # ash
var _q := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_t = WeatherRules.tuning()
	_w = get_parent()
	_q.collision_mask = 17


func _process(delta: float) -> void:
	var best := 0
	var level := 0.0
	for i: int in KINDS:
		if _w.air[i] > level:
			level = _w.air[i]
			best = i
	var acid := _w.air[0]
	var out: bool = not _w.indoors
	var cam := get_viewport().get_camera_3d()
	if cam == null or (level <= 0.01 and acid <= 0.05):
		_rest(flakes)
		_rest(steam)
		return
	_slow -= delta
	var refresh := _slow <= 0.0
	if refresh:
		_slow = 0.5
	if level > 0.01:
		if flakes == null:
			_make_flakes()
		var k: Dictionary = _t.flakes[KINDS[best]]
		if _kind != KINDS[best]:
			_kind = KINDS[best]
			_dress(k)
		flakes.visible = out
		flakes.emitting = out
		flakes.global_position = cam.global_position + Vector3.UP * float(_t.flakes.box_m[1]) * 0.18
		flakes.amount_ratio = clampf(level * float(k.share), 0.02, 1.0)
		if refresh:
			_blow(k)
	else:
		_rest(flakes)
	if acid > 0.05:
		if steam == null:
			_make_steam()
		steam.visible = out
		steam.emitting = out
		steam.amount_ratio = clampf(acid, 0.05, 1.0)
		if refresh:
			_q.from = cam.global_position
			_q.to = cam.global_position + Vector3.DOWN * 12.0
			var hit := get_world_3d().direct_space_state.intersect_ray(_q)
			var y: float = hit.position.y if not hit.is_empty() else cam.global_position.y - 1.6
			steam.global_position = Vector3(cam.global_position.x, y + 0.3, cam.global_position.z) - cam.global_basis.z * Vector3(1, 0, 1) * 6.0
			var c: Array = _t.steam.color
			var l := _lit()
			_smat.albedo_color = Color(float(c[0]) * l, float(c[1]) * l, float(c[2]) * l, 1.0)
	else:
		_rest(steam)


func _rest(p: GPUParticles3D) -> void:
	if p and p.visible:
		p.visible = false
		p.emitting = false


func _lit() -> float:
	var a := get_node_or_null("../../Atmosphere")
	return lerpf(0.12, 1.0, float(a.lit)) if a else 1.0


func _dress(k: Dictionary) -> void:
	var s := float(k.size_m)
	(flakes.draw_pass_1 as QuadMesh).size = Vector2(s, s)
	if _torn == null:
		_torn = _torn_flake()
	_mat.albedo_texture = _torn if _kind == "ash" else _soft
	_blow(k)
	flakes.restart()


# Colour by the light outside, drift by the wind (twice a second).
func _blow(k: Dictionary) -> void:
	var c: Array = k.color
	var l := 1.3 if bool(k.get("glows", false)) else _lit()
	_mat.albedo_color = Color(float(c[0]) * l, float(c[1]) * l, float(c[2]) * l, float(c[3]))
	var dir := WeatherRules.wind_dir(_w._clock_s, _t)
	var speed := float(k.wind_mps) * (0.5 + maxf(_w._wind_sent.x, 0.0))
	_pm.gravity = Vector3.ZERO
	_pm.direction = Vector3(dir.x * speed, -float(k.fall_mps), dir.y * speed).normalized()
	var v := Vector2(speed, float(k.fall_mps)).length()
	_pm.initial_velocity_min = v * 0.75
	_pm.initial_velocity_max = v * 1.25


func _make_flakes() -> void:
	var f: Dictionary = _t.flakes
	flakes = GPUParticles3D.new()
	flakes.amount = maxi(200, int(float(f.amount) * maxf(float(Graphics.setting("ambient_particles", 1.0)), float(f.low_share))))
	flakes.lifetime = float(f.life_s)
	flakes.preprocess = float(f.life_s) * 0.7
	flakes.fixed_fps = 30
	flakes.top_level = true
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flakes.visibility_aabb = AABB(Vector3(-30, -25, -30), Vector3(60, 50, 60))
	_pm = ParticleProcessMaterial.new()
	_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm.emission_box_extents = Vector3(f.box_m[0], f.box_m[1], f.box_m[2]) * 0.5
	_pm.spread = 12.0
	_pm.turbulence_enabled = true
	_pm.turbulence_noise_strength = 0.9
	_pm.turbulence_noise_scale = 2.5
	_pm.turbulence_influence_min = 0.03
	_pm.turbulence_influence_max = 0.09
	_pm.angle_max = 360.0
	_pm.angular_velocity_min = -90.0
	_pm.angular_velocity_max = 90.0
	_pm.scale_min = 0.45
	_pm.scale_max = 1.3
	flakes.process_material = _pm
	_mat = AmbientParticles.puff_material()
	_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER  # none right on the lens
	_mat.distance_fade_min_distance = 0.4
	_mat.distance_fade_max_distance = 1.5
	_soft = _mat.albedo_texture
	var q := QuadMesh.new()
	q.material = _mat
	flakes.draw_pass_1 = q
	add_child(flakes)


func _make_steam() -> void:
	var s: Dictionary = _t.steam
	steam = GPUParticles3D.new()
	steam.amount = maxi(12, int(float(s.amount) * maxf(float(Graphics.setting("ambient_particles", 1.0)), 0.3)))
	steam.lifetime = float(s.life_s)
	steam.top_level = true
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.visibility_aabb = AABB(Vector3(-22, -3, -22), Vector3(44, 9, 44))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(float(s.radius_m), 0.1, float(s.radius_m))
	m.direction = Vector3.UP
	m.spread = 25.0
	m.initial_velocity_min = float(s.rise_mps) * 0.6
	m.initial_velocity_max = float(s.rise_mps) * 1.3
	m.gravity = Vector3(0.25, 0.1, 0.1)
	m.angle_min = -25.0
	m.angle_max = 25.0
	var c := Curve.new()
	c.add_point(Vector2(0.0, float(s.size_m[0]) / float(s.size_m[1])))
	c.add_point(Vector2(1.0, 1.0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	m.color = Color(1, 1, 1, float(s.color[3]))
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	m.color_ramp = ft
	steam.process_material = m
	_smat = AmbientParticles.puff_material(_wisp())  # with the breath's soft edges: the same shader
	_smat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_smat.distance_fade_min_distance = 1.5
	_smat.distance_fade_max_distance = 4.0
	_smat.proximity_fade_enabled = true
	_smat.proximity_fade_distance = 0.25
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 1.0) * float(s.size_m[1])
	q.material = _smat
	steam.draw_pass_1 = q
	add_child(steam)


# A scrap of ash: a crooked flake with hard, burnt edges. 32 x 32 dots, made once.
static func _torn_flake() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 9
	n.frequency = 0.09
	var img := Image.create(32, 32, true, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var p := Vector2(x - 15.5, (y - 15.5) * 1.7) / 16.0
			var a := smoothstep(0.02, 0.2, 0.62 - p.length() + n.get_noise_2d(x * 2.0, y * 2.0) * 0.75)
			var c := 0.75 + n.get_noise_2d(x * 3.0 + 90.0, y * 3.0) * 0.9
			img.set_pixel(x, y, Color(c, c, c, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# A torn thread of steam (a soft round spot reads as a light out of focus): 48 x 64 dots, made once.
static func _wisp() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 3
	n.frequency = 0.045
	n.fractal_octaves = 3
	var img := Image.create(48, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		var up := 1.0 - y / 63.0
		for x in 48:
			var side := (x - 23.5) / 24.0 + n.get_noise_2d(0.0, y * 0.7) * 0.5
			var body := exp(-side * side * lerpf(9.0, 3.0, up)) * smoothstep(0.0, 0.12, up) * smoothstep(1.0, 0.55, up) * smoothstep(0.0, 0.25, 1.0 - absf((x - 23.5) / 24.0))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(body * (0.6 + n.get_noise_2d(x * 1.0 + 50.0, y * 0.8) * 1.1), 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
