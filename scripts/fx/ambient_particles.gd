# AmbientParticles — D-145 drifting leaves, dusk insects, far-off fire smoke and cold-weather breath, presentation
# only (every peer). Each kind is one GPUParticles3D (one draw call): leaves and insects follow the camera in world
# space, so their amount is the hard cap in the cell round the camera; smoke columns stand at the listed landmarks
# and draw only from min_m to visible_m; breath puffs from up to max_players heads. Amounts are x the graphics
# tier's ambient_particles (low 0 = none made). _process moves the emitters and switches them, and re-reads the
# wind every 2 s; nothing is allocated per frame. WeatherDirector adds it. Numbers: data/art/particles.json.
# Depends on: DataLoader, Graphics, WeatherDirector (levels, wind), DayNight (hour, tuning), DayNightRules,
#             WeatherRules (wind_dir).
class_name AmbientParticles
extends Node3D

const DATA_PATH := "res://data/art/particles.json"

var leaves: GPUParticles3D
var insects: GPUParticles3D
var smoke: Array[GPUParticles3D] = []
var breath: Array[GPUParticles3D] = []
var _breath_on := PackedFloat32Array()   # seconds left in the current puff
var _breath_in := PackedFloat32Array()   # seconds to the next puff
var _cfg: Dictionary
var _wd: Node
var _dn: Node
var _wind_in := 0.0
var _fade: Node        # D-216 L InteriorFade knows if there is a roof
var _mult := 1.0


func _ready() -> void:
	_cfg = DataLoader.load_json(DATA_PATH)
	_mult = float(Graphics.setting("ambient_particles", 1.0))
	if _cfg.is_empty() or _mult <= 0.0:
		set_process(false)
		return
	_wd = get_parent()
	leaves = _leaves(_cfg.leaves)
	insects = _insects(_cfg.insects)
	var b: Dictionary = _cfg.breath
	for i in int(b.max_players):
		breath.append(_breath(b))
		_breath_on.append(0.0)
		_breath_in.append(float(i) * 0.7)
	await get_tree().process_frame
	var places := get_tree().get_first_node_in_group("landmark_loader")
	if places and not places.is_settled():  # D-221 landmarks come in the background
		await places.settled
	var s: Dictionary = _cfg.smoke
	for id: String in s.landmarks:
		if smoke.size() >= int(s.max_columns):
			break
		var lm := get_tree().root.find_child(id, true, false) as Node3D
		if lm:
			var p := _smoke(s)
			p.global_position = lm.global_position + Vector3.UP * 3.0
			smoke.append(p)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _dn == null:
		_dn = get_tree().get_first_node_in_group("daynight")
	var rain: float = _wd.levels.x if "levels" in _wd else 0.0
	var fog: float = _wd.levels.z if "levels" in _wd else 0.0
	var hour: float = _dn.hour if _dn else 12.0
	leaves.global_position = cam.global_position + Vector3.UP * 2.0
	if _fade == null:  # D-216 L no leaves blowing about under a roof
		_fade = get_tree().root.find_child("InteriorFade", true, false)
	leaves.visible = _fade == null or not bool(_fade.get("indoors"))
	insects.visible = leaves.visible
	insects.global_position = cam.global_position + Vector3.DOWN * 0.9
	var dusk := DayNightRules.dusk_factor(hour, _dn.tuning) if _dn else 0.0
	insects.emitting = dusk > float(_cfg.insects.dusk_min) and rain < 0.05
	_wind_in -= delta
	if _wind_in <= 0.0:
		_wind_in = 2.0
		_wind(rain)
	var b: Dictionary = _cfg.breath
	var ch: Array = b.cold_hours
	var cold: bool = (hour >= float(ch[0]) or hour <= float(ch[1])) or rain >= float(b.cold_weather) or fog >= float(b.cold_weather) \
		or (_wd is WeatherDirector and _wd.air[4] > 0.3)  # D-224 snow
	var players := get_tree().get_nodes_in_group("players")
	for i in breath.size():
		var p := breath[i]
		if not cold or i >= players.size() or not players[i] is Node3D:
			p.emitting = false
			continue
		var who := players[i] as Node3D
		var mouth := who.global_position + Vector3.UP * (1.62 - float(b.get("mouth_down_m", 0.0))) \
			- who.global_basis.z * float(b.get("mouth_fwd_m", 0.22))
		p.global_transform = Transform3D(who.global_basis.orthonormalized(), mouth)
		_breath_in[i] -= delta
		if _breath_in[i] <= 0.0:
			_breath_in[i] = float(b.every_s) + randf_range(-1.0, 1.0) * float(b.get("jitter_s", 0.0))
			_breath_on[i] = float(b.puff_s)
		_breath_on[i] -= delta
		p.emitting = _breath_on[i] > 0.0


func _wind(rain: float) -> void:
	var l: Dictionary = _cfg.leaves
	var strength := 0.3
	var dir := Vector2(1, 0)
	if "_wind_sent" in _wd:
		strength = maxf(float(_wd._wind_sent.x), 0.0)
	if "_clock_s" in _wd:
		dir = WeatherRules.wind_dir(float(_wd._clock_s), WeatherRules.tuning())
	var m := leaves.process_material as ParticleProcessMaterial
	m.gravity = Vector3(dir.x, 0.0, dir.y) * float(l.wind_mps) * (0.4 + strength * 1.6) + Vector3.DOWN * float(l.fall_mps)
	leaves.emitting = rain < 0.6 and not (_wd is WeatherDirector and _wd.fallen_snow + _wd.fallen_ash > 0.1)  # wet leaves stay down, and those under snow


func _base(amount: int, life: float, visible_m: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.top_level = true  # placed in world space; the parent's transform must not drag them along
	p.amount = maxi(1, int(amount * _mult))
	p.lifetime = life
	p.local_coords = false
	p.visibility_range_end = visible_m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	add_child(p)
	return p


func _quad(size: float, mat: StandardMaterial3D) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	return q


static func _mat(unshaded: bool, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if tex:
		m.albedo_texture = tex
	return m


func _ramp(colors: Array) -> GradientTexture1D:
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colors.size():
		var c: Array = colors[i]
		offs.append(float(i) / maxf(colors.size() - 1, 1.0))
		cols.append(Color(c[0], c[1], c[2], c[3] if c.size() > 3 else 1.0))
	var g := Gradient.new()
	g.offsets = offs
	g.colors = cols
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _leaves(l: Dictionary) -> GPUParticles3D:
	var p := _base(int(l.amount), float(l.life_s), float(l.visible_m))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(l.box_m[0], l.box_m[1], l.box_m[2]) * 0.5
	m.gravity = Vector3.DOWN * float(l.fall_mps)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.6
	m.turbulence_noise_scale = 3.0
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -160.0
	m.angular_velocity_max = 160.0
	m.color_initial_ramp = _ramp(l.colors)
	p.process_material = m
	var mat := _mat(false, load("res://assets/plants/leaf_drift.png"))  # D-219 a leaf, not a square
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	mat.distance_fade_min_distance = 0.4
	mat.distance_fade_max_distance = 1.5
	p.draw_pass_1 = _quad(float(l.size_m) * 1.25, mat)
	return p


func _insects(s: Dictionary) -> GPUParticles3D:
	var p := _base(int(s.amount), float(s.life_s), float(s.visible_m))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(s.box_m[0], s.box_m[1], s.box_m[2]) * 0.5
	m.gravity = Vector3.ZERO
	m.initial_velocity_min = float(s.speed_mps) * 0.5
	m.initial_velocity_max = float(s.speed_mps)
	m.spread = 180.0
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 4.0
	m.turbulence_noise_scale = 0.6
	m.turbulence_noise_speed = Vector3(0.5, 0.3, 0.5)
	m.color = Color(s.color[0], s.color[1], s.color[2])
	p.process_material = m
	p.draw_pass_1 = _quad(float(s.size_m), _mat(true))
	p.emitting = false
	return p


# D-224: the unlit see-through billboard the smoke and the breath use, for whoever else needs soft specks (WeatherFlakes): the same shader.
static func puff_material(tex: Texture2D = null) -> StandardMaterial3D:
	return _mat(true, tex if tex else _puff_texture())


static func _puff_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _smoke(s: Dictionary) -> GPUParticles3D:
	var p := _base(int(s.amount), float(s.life_s), float(s.visible_m))
	p.visibility_range_begin = float(s.min_m)
	p.visibility_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 120, 120))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 8.0
	m.initial_velocity_min = float(s.rise_mps) * 0.8
	m.initial_velocity_max = float(s.rise_mps) * 1.2
	m.gravity = Vector3(0.6, 0.15, 0.2)  # leans downwind a little as it climbs
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 2.0
	var c := Curve.new()
	c.add_point(Vector2(0.0, float(s.size_m[0]) / float(s.size_m[1])))
	c.add_point(Vector2(1.0, 1.0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	m.color = Color(s.color[0], s.color[1], s.color[2], s.color[3])
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	m.color_ramp = ft
	p.process_material = m
	p.draw_pass_1 = _quad(float(s.size_m[1]), _mat(true, _puff_texture()))
	return p


func _breath(b: Dictionary) -> GPUParticles3D:
	var p := _base(int(b.amount), float(b.life_s), float(b.visible_m))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, -0.15, -1)  # D-166 pushed out and a little down, then the warm air rises and curls
	m.spread = 14.0
	m.initial_velocity_min = 0.45
	m.initial_velocity_max = 0.75
	m.gravity = Vector3(0, 0.22, 0)
	m.damping_min = 1.2
	m.damping_max = 1.8
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.02
	m.angle_min = 0.0
	m.angle_max = 360.0
	if float(b.get("turbulence", 0.0)) > 0.0:
		m.turbulence_enabled = true
		m.turbulence_noise_strength = float(b.turbulence)
		m.turbulence_noise_scale = 1.5
		m.turbulence_influence_min = 0.05
		m.turbulence_influence_max = 0.15
	var c := Curve.new()
	c.add_point(Vector2(0.0, float(b.size_m[0]) / float(b.size_m[1])))
	c.add_point(Vector2(1.0, 1.0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	m.color = Color(b.color[0], b.color[1], b.color[2], b.color[3])
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	m.color_ramp = ft
	p.process_material = m
	p.local_coords = false
	var tex: Texture2D = load(str(b.texture)) if b.has("texture") and ResourceLoader.exists(str(b.texture)) else _puff_texture()
	var mat := _mat(true, tex)
	if b.has("near_fade_m"):  # D-166 your own breath fades out right in front of the camera instead of covering it
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = float(b.near_fade_m[0])
		mat.distance_fade_max_distance = float(b.near_fade_m[1])
	mat.proximity_fade_enabled = true  # soft where it meets walls / the ground
	mat.proximity_fade_distance = 0.3
	p.draw_pass_1 = _quad(float(b.size_m[1]), mat)
	p.emitting = false
	return p
