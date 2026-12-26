# FightFire - the burning court of Hunter's fight (D-218), on every peer from DetentionFight's patches: one MultiMesh for the wave, one for
# the little fires of the dodgeballs (shader court_fire moves them), a few lamps and crackling sounds that follow the biggest patches.
# Depends on: DetentionFight, HunterFightRules, Sfx, shaders/court_fire.gdshader.
class_name FightFire
extends Node3D

const FLAMES := 7       # cards per patch
const SMALL := 12

var f: DetentionFight
var _wave: MultiMeshInstance3D
var _wave_mat: ShaderMaterial
var _small: MultiMeshInstance3D
var _small_mat: ShaderMaterial
var _small_t := 0.0
var _small_i := 0
var _lamps: Array[OmniLight3D] = []
var _lamp_at: Array[Vector3] = []    # patch each lamp stands on
var _sounds: Array[AudioStreamPlayer3D] = []
var _of := PackedVector3Array()


func setup(fight: DetentionFight) -> void:
	f = fight
	_wave_mat = _material(float(f.t.fire.warn_s), float(f.t.fire.burn_s))
	_wave = _multi(int(f.t.fire.max_patches) * (FLAMES + 1), _wave_mat)
	_small_mat = _material(0.01, float(f.t.brawl.balls.burn_s))
	_small = _multi(SMALL * 4, _small_mat)
	for i in _small.multimesh.instance_count:
		_small.multimesh.set_instance_custom_data(i, Color(1e6, 0, 0, 0))
	for i in int(f.t.looks.fire_lights):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.45, 0.14)
		l.omni_range = 11.0
		l.omni_attenuation = 1.2
		l.visible = false
		add_child(l)
		_lamps.append(l)
		if i < 3:
			var s := AudioStreamPlayer3D.new()
			s.stream = Sfx.pick("fire_loop")
			s.volume_db = -2.0
			s.max_distance = 30.0
			s.bus = "SFX"
			s.finished.connect(s.play)
			l.add_child(s)
			_sounds.append(s)


func _material(warn: float, burn: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/court_fire.gdshader")
	m.set_shader_parameter("warn_s", warn)
	m.set_shader_parameter("burn_s", burn)
	m.set_shader_parameter("out_s", float(f.t.fire.out_s))
	return m


func _multi(n: int, m: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = n
	var a: Array = f.gym.room
	mm.custom_aabb = AABB(Vector3(a[0], -1.0, a[1]), Vector3(float(a[2]) - float(a[0]), 8.0, float(a[3]) - float(a[1])))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


# One patch: a glow on the floor and some flames round it. Returns the next free instance.
func _plant(mm: MultiMesh, i: int, at: Vector3, r: float, starts: float, flames: int) -> int:
	mm.set_instance_transform(i, Transform3D(Basis(Vector3(r * 2.7, 0, 0), Vector3(0, 0, -r * 2.7), Vector3(0, 1, 0)), at + Vector3.UP * 0.035))
	mm.set_instance_custom_data(i, Color(starts, fposmod(at.x * 0.37 + at.z * 0.71, 1.0), 1.0, 1.0))
	for k in flames:
		var a := TAU * k / flames + at.x
		var d := r * (0.25 + 0.55 * fposmod(sin(k * 12.9 + at.z) * 437.5, 1.0))
		mm.set_instance_transform(i + 1 + k, Transform3D(Basis(), at + Vector3(cos(a) * d, 0.02, sin(a) * d)))
		mm.set_instance_custom_data(i + 1 + k, Color(starts + 0.12 * k, fposmod(k * 0.37 + at.x * 0.13, 1.0), 0.0, r * (0.75 + 0.6 * fposmod(sin(k * 7.7 + at.x) * 91.7, 1.0))))
	return i + 1 + flames


func state_changed() -> void:
	if f.patches == _of:
		return
	_of = f.patches
	_wave.visible = not _of.is_empty()
	var y := float(f.gym.floor_y)
	var i := 0
	for s in _of:
		i = _plant(_wave.multimesh, i, Vector3(s.x, y, s.y), float(f.t.fire.patch_r), s.z, FLAMES)
	_wave.multimesh.visible_instance_count = i
	_lamp_at.clear()
	var n := _lamps.size()
	for k in mini(n, _of.size()):  # spread out: each on the patch farthest from the ones before
		var best := 0
		var best_d := -1.0
		for j in _of.size():
			var near := 1e9
			for p in _lamp_at:
				near = minf(near, Vector2(p.x, p.y).distance_to(Vector2(_of[j].x, _of[j].y)))
			if near > best_d:
				best_d = near
				best = j
		_lamp_at.append(_of[best])
		_lamps[k].position = Vector3(_of[best].x, y + 1.3, _of[best].y)
	if not _of.is_empty() and f.fire_age < 1.0:
		Sfx.play_at("fire_catch", f.to_world(Vector3(f.centre().x, 1.0, f.centre().y)))


func small(at: Vector3) -> void:
	if at.y > float(f.gym.floor_y) + 0.6:
		return
	_small.visible = true
	_plant(_small.multimesh, (_small_i % SMALL) * 4, Vector3(at.x, float(f.gym.floor_y), at.z), float(f.t.brawl.balls.burn_r), _small_t, 3)
	_small_i += 1


func _process(delta: float) -> void:
	if f == null:
		return
	_small_t += delta
	if _small.visible:
		_small_mat.set_shader_parameter("age", _small_t)
	_wave_mat.set_shader_parameter("age", f.fire_age)
	for i in _lamps.size():
		var heat := maxf(HunterFightRules.patch_heat(f.fire_age, _lamp_at[i].z, f.t.fire), 0.0) if i < _lamp_at.size() and not _of.is_empty() else 0.0
		var l := _lamps[i]
		l.visible = heat > 0.01
		if l.visible:
			var t := Time.get_ticks_msec() * 0.001 + i * 3.7
			l.light_energy = heat * (2.6 + 0.5 * sin(t * 7.0) + 0.35 * sin(t * 11.3))
		if i < _sounds.size() and _sounds[i].playing != l.visible:
			if l.visible:
				_sounds[i].play()
			else:
				_sounds[i].stop()
