# CharacterWeather — D-162 soaked and dusty people (child of WeatherDirector, every peer, presentation only).
# For each body in group "players" plus Bonk: outside (no roof above, checked every roof_check_s) in rain it gets wet
# over wet_in_s and dries over dry_s anywhere; outside in clear or dust weather with wind it gathers dust over
# dust_in_s, which rain washes off. While wet or dusty its meshes carry the shared char_weather overlay with
# per-instance wet / dust values (no material copies; nothing at all when dry and clean). Wet hair drips: a small
# pooled drip emitter per body (graphics fx_drips > 0). Every peer works it out from what it sees, so it is the
# same everywhere without sending anything.
# D-164 wear on the same overlay: grime builds with distance walked outside (rain and dust storms add to it, rain
# rinses some off), blood when the body loses health (fades over blood_fade_s), tears with heavy hits (stay until
# the body is replaced - a respawn starts clean). Numbers: data/art/character_wear.json.
# Depends on: WeatherDirector (parent: levels, dust, wind), Graphics, data/tuning/weather.json "characters",
# data/art/character_wear.json, shaders/char_weather.gdshader.
class_name CharacterWeather
extends Node

const ROOF_MASK := 1

var _c: Dictionary
var _wear: Dictionary  # D-164
var _mat: ShaderMaterial
var _state := {}  # body instance id -> {wet, dust, out, check, meshes: Array[MeshInstance3D], drip: GPUParticles3D}
var _drips := true
var _ashen := false  # D-224
var _q := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_c = WeatherRules.tuning().get("characters", {})
	_wear = DataLoader.load_json("res://data/art/character_wear.json").get("wear", {})
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/char_weather.gdshader")
	_q.collision_mask = ROOF_MASK
	var g := get_node_or_null("/root/Graphics")
	if g:
		_drips = float(g.setting("fx_drips", 0.0)) > 0.0


func _process(delta: float) -> void:
	var w := get_parent()
	var rain := float(w.levels.x)
	var wind := float(w._wind_sent.x)
	var ash := float(w.air[3])  # D-224 ash settles on people like dust, grey
	var dusty := ash > 0.2 or ((str(w.state) == "clear" or float(w.dust) > 0.2) and wind >= float(_c.get("dust_wind_min", 0.4)))
	if (ash > 0.2) != _ashen and (ash > 0.2 or float(w.fallen_ash) <= 0.01):
		_ashen = ash > 0.2
		_mat.set_shader_parameter("dust_color", Color(0.4, 0.39, 0.38) if _ashen else Color(0.62, 0.52, 0.38))
	var bodies: Array = get_tree().get_nodes_in_group("players")
	for c in get_tree().get_nodes_in_group("companions"):
		if c.visible and not c.is_in_group("players"):  # at home (D-217)
			bodies.append(c)
	for body: Node in bodies:
		var b := body as Node3D
		if b == null or not b.is_inside_tree():
			continue
		var id := b.get_instance_id()
		if not _state.has(id):
			_state[id] = {"wet": 0.0, "dust": 0.0, "out": true, "check": 0.0, "meshes": [], "drip": null, "body": b,
				"grime": 0.0, "blood": 0.0, "tear": 0.0, "last": b.global_position, "hp": _hp(b), "h": 1.8}
		var s: Dictionary = _state[id]
		s.check -= delta
		if s.check <= 0.0:
			s.check = float(_c.get("roof_check_s", 0.5))
			_q.from = b.global_position + Vector3.UP * 2.2
			_q.to = b.global_position + Vector3.UP * 40.0
			s.out = get_viewport().world_3d.direct_space_state.intersect_ray(_q).is_empty()
		if s.out and rain > 0.05:
			s.wet = minf(1.0, s.wet + delta * rain / float(_c.get("wet_in_s", 60.0)))
			s.dust = maxf(0.0, s.dust - delta * rain / 20.0)
		else:
			s.wet = maxf(0.0, s.wet - delta / float(_c.get("dry_s", 300.0)))
		if s.out and dusty:
			s.dust = minf(float(_c.get("max_dust", 0.7)), s.dust + delta * (0.5 + float(w.dust)) / float(_c.get("dust_in_s", 240.0)))
		_wear_step(b, s, delta, rain)
		_apply(b, s)
	for id: int in _state.keys():  # bodies that left
		if not is_instance_valid(_state[id].body):
			if _state[id].drip and is_instance_valid(_state[id].drip):
				_state[id].drip.queue_free()
			_state.erase(id)


# D-164 grime from walking outside, blood and tears from losing health.
func _wear_step(b: Node3D, s: Dictionary, delta: float, rain: float) -> void:
	if _wear.is_empty():
		return
	var moved := Vector2(b.global_position.x - (s.last as Vector3).x, b.global_position.z - (s.last as Vector3).z).length()
	s.last = b.global_position
	if moved < 5.0 and s.out:  # (a teleport / respawn is not a walk)
		s.grime = minf(float(_wear.max_grime), s.grime + moved / float(_wear.grime_per_m_inv) * (1.0 + rain + float(get_parent().dust)))
	s.grime = maxf(0.0, s.grime - delta * rain / float(_wear.rinse_s))
	var hp := _hp(b)
	if hp < float(s.hp) - 0.5:
		var lost := (float(s.hp) - hp) / 100.0
		s.blood = minf(1.0, s.blood + lost * float(_wear.blood_per_hp))
		if lost >= float(_wear.tear_min_hit):
			s.tear = minf(float(_wear.max_tear), s.tear + lost * float(_wear.tear_per_hp))
	s.hp = hp
	s.blood = maxf(0.0, s.blood - delta / float(_wear.blood_fade_s))


func _hp(b: Node) -> float:
	var h: Variant = b.get("health")
	if h is Object and (h as Object).get("current") != null:
		return float((h as Object).get("current"))
	return 100.0


func _apply(b: Node3D, s: Dictionary) -> void:
	var on: bool = s.wet > 0.02 or s.dust > 0.02 or s.grime > 0.02 or s.blood > 0.02 or s.tear > 0.02
	var meshes: Array = s.meshes
	if on and meshes.is_empty():
		var top := 0.0
		for m: Node in b.find_children("*", "MeshInstance3D", true, false):
			meshes.append(m)
			if (m as MeshInstance3D).mesh and (m as MeshInstance3D).skin:
				top = maxf(top, (m as MeshInstance3D).mesh.get_aabb().end.y)
		s.h = top if top > 0.0 else 1.8
	for mv: Variant in meshes:  # untyped: a body re-dressed since the list was taken leaves freed meshes in it
		if not is_instance_valid(mv):
			s.meshes = []  # take the list again next frame
			continue
		var m := mv as MeshInstance3D
		if on:
			if m.material_overlay != _mat:
				m.material_overlay = _mat
			m.set_instance_shader_parameter("wet", s.wet)
			m.set_instance_shader_parameter("dust", s.dust)
			m.set_instance_shader_parameter("grime", s.grime)
			m.set_instance_shader_parameter("blood", s.blood)
			m.set_instance_shader_parameter("tear", s.tear)
			m.set_instance_shader_parameter("body_h", s.h)
		elif m.material_overlay == _mat:
			m.material_overlay = null
	if not on:
		meshes.clear()
	if _drips:
		var dripping: bool = s.wet >= float(_c.get("drip_wet", 0.4))
		if dripping and s.drip == null:
			s.drip = _make_drip()
			b.add_child(s.drip)
			(s.drip as Node3D).position = Vector3(0.0, 1.62, 0.0)
		if s.drip:
			(s.drip as GPUParticles3D).emitting = dripping


func _make_drip() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 10
	p.lifetime = 0.7
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.14
	pm.gravity = Vector3(0, -9.8, 0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.03)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.8, 0.85, 0.55)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p
