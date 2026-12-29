# CraterPlace - D-224 C: what goes on in the bomb crater besides the fight, a node of the landmark's scene ("bomb_crater/CraterPlace", on every peer).
#   Host: once a second every player's dose moves towards what his spot gives (RadiationRules, data/tuning/radiation.json): the same timed effect "radiation" as in
#     the radiation storm, with the same help from armor (weather_hazards.json rad.cover); the pool itself scalds; an enemy that "radiates" next to you counts too.
#   Every peer for itself: the column of steam (seen from the interstate), haze over the pool, sparks; bubbling, and the clicks of a Geiger counter by where
#     its own camera's player stands. All of it off and unprocessed when the camera is far. set_boil(): CraterFight works the pool up.
# Depends on: RadiationRules, HazardRules, EffectRules, ActiveEffects (player.effects), Sfx, Graphics (tier key fx_steam), group "players", EnemyDB fields.
class_name CraterPlace
extends Node3D

const TUNING := "res://data/tuning/radiation.json"
const NEAR_M := 1100.0         # beyond it nothing here runs
const HAZE_M := 230.0
const FOG_SINK_M := 34.0

var boil := 0.0
var _t: Dictionary
var _zone: Dictionary
var _cover: Dictionary       # weather_hazards.json: what armor keeps off
var _tick := 0.0
var _look_in := 0.0
var _near := false
var _plume: GPUParticles3D
var _haze: Array[GPUParticles3D] = []
var _bubbles: AudioStreamPlayer3D
var _click := 0.0
var _want_boil := 0.0
var _pool: ShaderMaterial
var _light: OmniLight3D
var _effect_s := 100.0
var _air: Node
var _night := 0.0
var _haze_mat: StandardMaterial3D
var _sky: MeshInstance3D       # by night a green shine in the air over the hole, seen from the fields and the interstate
var _sky_mat: StandardMaterial3D
var _far := 0.0                # 0 at the rim .. 1 out in the fields
static var _dot: ImageTexture


func _ready() -> void:
	add_to_group("crater_place")
	_t = DataLoader.load_json(TUNING)
	_zone = _t.get("zones", {}).get("bomb_crater", {})
	_cover = DataLoader.load_json("res://data/tuning/weather_hazards.json")
	_effect_s = float(EffectRules.defs().get("radiation", {}).get("seconds", 100.0))
	_light = get_node_or_null("../PoolLight")
	var mi := get_node_or_null("../Pool") as MeshInstance3D
	_pool = mi.material_override as ShaderMaterial if mi else null


# What a spot of the world gives (0 = nothing).
func dose_at(world: Vector3) -> float:
	return RadiationRules.dose_at(global_transform.affine_inverse() * world, _zone)


func set_boil(v: float) -> void:
	_want_boil = v


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = float(_t.check_s)
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_host_second()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.5
		_look()
	if not _near:
		return
	if absf(boil - _want_boil) > 0.004:
		boil = move_toward(boil, _want_boil, delta * 0.6)
		if _pool:
			_pool.set_shader_parameter("boil", boil)
		_night_glow()
	_geiger(delta)


# By night the hole is the lamp of the whole country: its light and its haze stand out more.
func _night_glow() -> void:
	var clock := get_tree().get_first_node_in_group("daynight")
	_night = clock.night() if clock else 0.0
	if _pool:
		_pool.set_shader_parameter("night", _night)
	if _light:
		_light.light_energy = lerpf(2.6, 34.0, _night) * (1.0 + 0.9 * boil)
	if _sky:
		_sky.visible = _night * _far > 0.01
		_sky_mat.albedo_color = Color(0.36, 1.0, 0.2) * (0.42 * _night * _far)
	if _haze_mat:
		_haze_mat.albedo_color = Color(1, 1, 1).lerp(Color(0.42, 0.62, 0.34), _night)


# --- host ----------------------------------------------------------------------------------------------------------

func _host_second() -> void:
	var here := global_position
	for p: Node3D in get_tree().get_nodes_in_group("players"):
		if p.peer_id <= 0 or p.health.is_dead() or p.global_position.distance_squared_to(here) > 200.0 * 200.0:
			continue
		var place := dose_at(p.global_position)
		if place <= 0.0:
			continue
		for z: Node3D in get_tree().get_nodes_in_group("hittable"):
			if "net_enemy" in z and float(z.def.get("radiates", 0.0)) > 0.0 and not z.health.is_dead() and z.global_position.distance_to(p.global_position) < float(_t.aura_m) * float(z.size):
				place = maxf(place, dose_at(p.global_position) + float(z.def.radiates))
		var through := HazardRules.exposure("rad", _worn(p), _cover)
		var more := RadiationRules.add(p.effects.host_level("radiation"), place, through, float(_t.check_s), _effect_s, _t)
		if more > 0.0:
			p.effects.host_add("radiation", more)
		var hurt := RadiationRules.scald(place, _t) * float(_t.check_s)
		if hurt > 0.0:
			p.health.apply_inner_damage(hurt)


# Item ids of the armor he wears.
static func _worn(p: Node) -> Array:
	var out: Array = []
	if "inventory" in p and p.inventory:
		for slot: String in ["head", "chest", "legs"]:
			var g: Dictionary = p.inventory.equipped(slot)
			if not g.is_empty():
				out.append(str(g.id))
	return out


# --- every peer ----------------------------------------------------------------------------------------------------

func _look() -> void:
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(global_position) if cam else INF
	_near = d < NEAR_M
	if _air == null:
		_air = get_tree().root.find_child("Atmosphere", true, false)
	if _air and "fog_sink" in _air:   # the haze that lies over the fields would stand 30 m deep in here
		_air.fog_sink = FOG_SINK_M * (1.0 - smoothstep(150.0, 340.0, d))
	if _near and _plume == null:
		_make()
	if _plume == null:
		return
	_far = smoothstep(125.0, 230.0, d)
	_night_glow()
	_plume.visible = _near
	_plume.emitting = _near
	for h in _haze:
		h.visible = d < HAZE_M
		h.emitting = h.visible
	if _bubbles.stream and _bubbles.playing != (d < 90.0):
		_bubbles.playing = d < 90.0


func _geiger(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 170.0:
		return
	var dose := dose_at(cam.global_position - Vector3.UP * 1.6)
	_click -= delta * RadiationRules.clicks(dose, _t)
	if _click <= 0.0 and dose > 0.05:
		_click = -log(maxf(randf(), 0.02))   # decays come at random
		Sfx.play_local("geiger_click")


func _make() -> void:
	var tier := float(Graphics.setting("fx_steam", 3.0))
	var share := 0.55 if tier < 2.0 else 1.0
	# the column: 95 m high, drifting with the wind, a breath of green at its foot
	_plume = _cloud(int(44 * share), 30.0, 30.0, Vector3(0, -23, 0), 13.0, [2.8, 4.4], Vector3(0.10, 0.02, 0.04), [0.5, 1.7],
		[Color(0.52, 0.66, 0.42, 0.0), Color(0.55, 0.66, 0.46, 0.55), Color(0.60, 0.62, 0.56, 0.46), Color(0.6, 0.6, 0.58, 0.0)])
	_plume.visibility_aabb = AABB(Vector3(-70, -6, -70), Vector3(170, 140, 170))
	# haze lying on the floor of the arena, and sparks that rise from the cracks
	_haze.append(_cloud(int(20 * share), 11.0, 15.0, Vector3(0, -24.2, 0), 34.0, [0.15, 0.45], Vector3(0.02, 0.01, 0), [0.8, 1.7],
		[Color(0.42, 0.62, 0.30, 0.0), Color(0.45, 0.66, 0.32, 0.075), Color(0.5, 0.6, 0.4, 0.0)]))
	_haze_mat = (_haze[0].draw_pass_1 as QuadMesh).material as StandardMaterial3D
	_haze_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sparks := _cloud(int(46 * share), 7.0, 0.09, Vector3(0, -24.8, 0), 30.0, [0.5, 1.5], Vector3(0.05, 0.12, 0.03), [0.5, 1.4],
		[Color(0.5, 1.0, 0.25, 0.0), Color(0.6, 1.0, 0.3, 1.0), Color(0.5, 1.0, 0.25, 0.0)], true)
	(sparks.process_material as ParticleProcessMaterial).turbulence_enabled = true
	(sparks.process_material as ParticleProcessMaterial).turbulence_noise_strength = 0.6
	_haze.append(sparks)
	_sky_mat = StandardMaterial3D.new()
	_sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sky_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sky_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_sky_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sky_mat.disable_fog = true
	_sky_mat.albedo_texture = _spark()
	var quad := QuadMesh.new()
	quad.size = Vector2(210.0, 110.0)
	quad.material = _sky_mat
	_sky = MeshInstance3D.new()
	_sky.mesh = quad
	_sky.position = Vector3(0, 8, 0)
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.visible = false
	add_child(_sky)
	_bubbles = AudioStreamPlayer3D.new()
	_bubbles.bus = "SFX"
	_bubbles.volume_db = 0.0
	_bubbles.unit_size = 14.0
	_bubbles.max_distance = 80.0
	_bubbles.position = Vector3(0, -25.0, 0)
	var s := Sfx.pick("crater_bubble_loop")
	if s is AudioStreamWAV:
		s = (s as AudioStreamWAV).duplicate()
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = (s as AudioStreamWAV).data.size() / 2
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_bubbles.stream = s
	add_child(_bubbles)


# One emitter = one draw. colours over its life; speed / size = [min, max].
func _cloud(amount: int, life: float, quad: float, at: Vector3, radius: float, speed: Array, pull: Vector3, size: Array, colours: Array, adds := false) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radius
	pm.emission_ring_inner_radius = 0.0
	pm.emission_ring_height = 0.6
	pm.direction = Vector3.UP
	pm.spread = 9.0
	pm.initial_velocity_min = speed[0]
	pm.initial_velocity_max = speed[1]
	pm.gravity = pull
	pm.scale_min = size[0]
	pm.scale_max = size[1]
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	var g := Gradient.new()
	g.set_color(0, colours[0])
	g.set_color(1, colours[-1])
	for i in range(1, colours.size() - 1):
		g.add_point([0.0, 0.2, 0.6][i], colours[i])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	if not adds:   # puffs grow as they rise
		var c := Curve.new()
		c.add_point(Vector2(0, 0.45))
		c.add_point(Vector2(1, 1.0))
		var ct := CurveTexture.new()
		ct.curve = c
		pm.scale_curve = ct
	var p := GPUParticles3D.new()
	p.amount = maxi(amount, 4)
	p.lifetime = life
	p.preprocess = life
	p.process_material = pm
	p.position = at
	p.visibility_aabb = AABB(Vector3(-radius - 10, -4, -radius - 10), Vector3(radius * 2 + 20, 20, radius * 2 + 20))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2.ONE * quad
	var m := StandardMaterial3D.new()   # as FxDirector's smoke and fire: no new shader
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if adds else BaseMaterial3D.SHADING_MODE_PER_VERTEX   # per pixel the pool's light makes a spot on every puff that drifts past it
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if adds else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _spark() if adds else _puff()
	q.material = m
	p.draw_pass_1 = q
	p.emitting = false
	add_child(p)
	return p


static var _spark_tex: ImageTexture

static func _spark() -> ImageTexture:
	if _spark_tex == null:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				img.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - Vector2(x - 7.5, y - 7.5).length() / 7.5, 0.0, 1.0), 2.0)))
		_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex


# A ragged puff (made once): a soft dot eaten by noise.
static func _puff() -> ImageTexture:
	if _dot == null:
		var n := FastNoiseLite.new()
		n.seed = 5
		n.frequency = 0.045
		n.fractal_octaves = 4
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
				var a := clampf(1.0 - d - (n.get_noise_2d(x, y) * 0.5 + 0.12) * smoothstep(0.0, 0.7, d) * 1.2, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 0.75, a)))
		_dot = ImageTexture.create_from_image(img)
	return _dot
