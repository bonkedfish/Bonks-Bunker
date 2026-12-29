# CasinoRoom - D-216 keeps the hall of the Golden Loper alive (child "Room" of the casino landmark, put there by tools/landmarks/casino.gd): the
# turntable, the Wheel of Misfortune, ceiling fans, drum fires, the flickering corner, the piano's keys, idle machines spinning for attention, now and
# then one that pays out with bells and the neon herd running; ambience in place, muffled from outside. Looks and sound only: per peer, no game state,
# no traffic, nothing runs beyond near_m. Tuning: data/casino/room.json.
# For people nearby: signal jackpot(at, big) - or join group "casino_reactors" and have on_jackpot(at: Vector3, big: bool).
# celebrate(at, big) may be called for real wins too. Depends on: Sfx (one-shots), SlotCabinet, DataLoader.
class_name CasinoRoom
extends Node3D

signal jackpot(at: Vector3, big: bool)

var _c: Dictionary
var _on := false
var _files: AheadLoader
var _check := 0.0
var _probe: ReflectionProbe
var _turntable: Node3D
var _wheel: Node3D
var _fans: Array[Node3D] = []
var _fan_speed := PackedFloat32Array()
var _flicker: Light3D
var _flicker_base := 1.0
var _stage: Light3D
var _stage_base := 1.0
var _loops: Array[AudioStreamPlayer3D] = []
var _loop_inside := PackedByteArray()
var _loop_db := PackedFloat32Array()
var _piano: AudioStreamPlayer3D
var _notes: Array = []
var _next_note := 0
var _last_pos := 0.0
var _keys: MultiMeshInstance3D
var _key_down := PackedFloat32Array()
var _machines: Array[Node3D] = []
var _win: MeshInstance3D
var _win_t := 0.0
var _win_len := 1.0
var _win_big := false
var _win_light: OmniLight3D
var _bulbs: Array[ShaderMaterial] = []
var _herd: ShaderMaterial
var _wheel_v := 0.0
var _wheel_in := 10.0
var _jack_in := 20.0
var _attract_in := 3.0
var _shot_in := PackedFloat32Array()
var _t := 0.0
var _lamps: Array[Light3D] = []
var _lamp_base := PackedFloat32Array()
var _probe_base := 1.0
var _day_k := -1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("casino_room")
	_c = DataLoader.load_json("res://data/casino/room.json")
	_rng.randomize()
	var lm := get_parent()
	_probe = lm.get_node_or_null("HallProbe")
	_turntable = lm.get_node_or_null("Turntable")
	_wheel = lm.get_node_or_null("Wheel")
	for n in lm.get_children():
		if str(n.name).begins_with("Fan_"):
			_fans.append(n)
			_fan_speed.append(deg_to_rad(_rng.randf_range(_c.fan[0], _c.fan[1])))
		elif str(n.name).begins_with("SlotMachine"):
			_machines.append(n)
		elif str(n.name).begins_with("Fire_"):
			_fire(n)
	_flicker = lm.get_node_or_null(str(_c.flicker.light))
	_stage = lm.get_node_or_null("Light_stage")
	if _flicker:
		_flicker_base = _flicker.light_energy
	if _stage:
		_stage_base = _stage.light_energy
	looks_shown()
	for i in 2:  # the slot hospital's patients: dark
		var o := lm.get_node_or_null("OutOfOrder_%d" % i)
		if o:
			SlotCabinet.attach(o, ["twister", "stampede"][i]).set_instance_shader_parameter("power", 0.0)
	_win_light = OmniLight3D.new()
	_win_light.omni_range = 5.0
	_win_light.light_color = Color(1.0, 0.75, 0.35)
	_win_light.visible = false
	add_child(_win_light)
	for s: Dictionary in _c.shots:
		_shot_in.append(_rng.randf_range(s.every_s[0], s.every_s[1]))
	_set_on(false)


# D-221 also called by LandmarkLooks when the hall's meshes have (again) been loaded.
func looks_shown() -> void:
	_bulbs.clear()
	_herd = null
	for m: String in ["Mesh_bulbs", "Mesh_stampede"]:
		var mi := get_parent().get_node_or_null(m) as MeshInstance3D
		if mi and mi.material_override is ShaderMaterial:
			if m == "Mesh_bulbs":
				_bulbs.append(mi.material_override)
			else:
				_herd = mi.material_override


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.4
		var cam := get_viewport().get_camera_3d()
		var d := cam.global_position.distance_to(global_position) if cam else INF
		if _probe:
			_probe.visible = d < float(_c.probe_m)
		if _files == null and d < float(_c.near_m) + 50.0:
			_files = AheadLoader.new(_sound_files())  # D-216 read in the background while you come nearer
		_set_on(_files != null and _files.is_ready() and d < float(_c.near_m) + (6.0 if _on else 0.0))
		if _on:
			_hear(cam)
			_daylight()
	if not _on:
		return
	_t += delta
	if _turntable:
		_turntable.rotate_y(deg_to_rad(float(_c.turntable)) * delta)
	for i in _fans.size():
		_fans[i].rotate_y(_fan_speed[i] * delta)
	_turn_wheel(delta)
	if _flicker:
		var on := sin(_t * 1.1) + sin(_t * 2.7) > -0.2 and fmod(_t * 9.0, 1.0) > (0.45 if sin(_t * 0.9) > 0.6 else 0.02)
		_flicker.light_energy = lerpf(_flicker.light_energy, _flicker_base * (1.0 if on else float(_c.flicker.low)), 1.0 - exp(-delta * 30.0))
	_play_piano(delta)
	_attract(delta)
	_run_win(delta)
	for i in _shot_in.size():
		_shot_in[i] -= delta
		if _shot_in[i] <= 0.0:
			var s: Dictionary = _c.shots[i]
			_shot_in[i] = _rng.randf_range(s.every_s[0], s.every_s[1])
			var at: Array = s.at[_rng.randi() % (s.at as Array).size()]
			Sfx.play_at(str(s.stream), _place(at))


# The game's picture is brighter by day, indoors too: the hall's lamps and fill ease back then so faces, felt and brass keep their colour.
func _daylight() -> void:
	var dn := get_tree().get_first_node_in_group("daynight")
	var k := lerpf(float(_c.get("day_light", 0.7)), 1.0, float(dn.night()) if dn else 1.0)
	if absf(k - _day_k) < 0.01:
		return
	_day_k = k
	if _lamps.is_empty():
		for l in get_parent().find_children("Light_*", "Light3D", false, false):
			if l.is_in_group("casino_inside_lights"):
				_lamps.append(l)
				_lamp_base.append((l as Light3D).light_energy)
		_probe_base = _probe.ambient_color_energy if _probe else 1.0
	for i in _lamps.size():
		_lamps[i].light_energy = _lamp_base[i] * k
	if _flicker:
		_flicker_base = _lamp_base[_lamps.find(_flicker)] * k if _lamps.has(_flicker) else _flicker_base
	if _stage:
		_stage_base = _lamp_base[_lamps.find(_stage)] * k if _lamps.has(_stage) else _stage_base
	if _probe:
		_probe.ambient_color_energy = _probe_base * k


func _place(a: Array) -> Vector3:
	return (get_parent() as Node3D).to_global(Vector3(a[0], a[1], a[2]))


# --- the wins ----------------------------------------------------------------------------------------------------

# Bells, lights, coins at a machine; big = the neon herd and every bulb join in. People who listen turn round.
func celebrate(at: Vector3, big: bool, cabinet: MeshInstance3D = null) -> void:
	if not _on:
		return
	_end_win()
	_win = cabinet
	_win_big = big
	_win_len = _rng.randf_range(_c.jackpots.seconds[0], _c.jackpots.seconds[1])
	_win_t = _win_len
	_win_light.global_position = at + Vector3.UP * 0.9
	_win_light.visible = true
	Sfx.play_at("casino_jackpot" if big else "casino_win", at)
	Sfx.play_at("casino_coins", at - Vector3.UP * 0.6)
	jackpot.emit(at, big)
	get_tree().call_group("casino_reactors", "on_jackpot", at, big)


func _run_win(delta: float) -> void:
	_jack_in -= delta
	if _jack_in <= 0.0:
		_jack_in = _rng.randf_range(_c.jackpots.every_s[0], _c.jackpots.every_s[1])
		var m := _idle_machine()
		if m:
			celebrate(m.to_global(Vector3(0, 1.4, 0.3)), _rng.randf() < float(_c.jackpots.big), m.get_node_or_null("Cabinet"))
	if _win_t <= 0.0:
		return
	_win_t -= delta
	var k := clampf(_win_t / 0.8, 0.0, 1.0)
	_win_light.light_energy = 2.4 * k * (0.55 + 0.45 * sin(_t * 9.0))
	if is_instance_valid(_win):
		SlotCabinet.set_flash(_win, k)
	if _win_big:
		_rush(k)
	if _win_t <= 0.0:
		_end_win()


func _end_win() -> void:
	if is_instance_valid(_win):
		SlotCabinet.set_flash(_win, 0.0)
	_win = null
	_win_t = 0.0
	_win_light.visible = false
	_rush(0.0)


func _rush(k: float) -> void:
	if _herd:
		_herd.set_shader_parameter("rush", k)
	for b in _bulbs:
		b.set_shader_parameter("rush", k * 0.8)


func _idle_machine() -> Node3D:
	for i in 8:
		var m := _machines[_rng.randi() % _machines.size()] if not _machines.is_empty() else null
		if m and is_instance_valid(m) and _free(m):
			return m
	return null


func _free(m: Node3D) -> bool:
	var p: Variant = m.get("peers")
	var a: Variant = m.get("_anim")
	if "_guest" in m and int(m._guest) >= 0:  # one of the crowd is playing it
		return false
	return (p == null or (p as Array).max() in [0, null]) and (a == null or (a as Dictionary).is_empty())


# An idle machine rolls its own reels to where they already were: a show, no bet, no result.
func _attract(delta: float) -> void:
	_attract_in -= delta
	if _attract_in > 0.0:
		return
	_attract_in = _rng.randf_range(_c.attract.every_s[0], _c.attract.every_s[1])
	var m := _idle_machine()
	if m == null or not ("_anim" in m and "_pos" in m and "_reels" in m):
		return
	for k in 3:
		var from := float(m._pos[k])
		m._anim[k] = [from, from + 20.0 * (2 + k), 0.0, 1.6 + 0.6 * k]


# --- turning things --------------------------------------------------------------------------------------------------

func _turn_wheel(delta: float) -> void:
	if _wheel == null:
		return
	_wheel_in -= delta
	if _wheel_in <= 0.0:   # nobody is near it
		_wheel_in = _rng.randf_range(_c.wheel.spin_every_s[0], _c.wheel.spin_every_s[1])
		_wheel_v = _rng.randf_range(_c.wheel.push_deg_s[0], _c.wheel.push_deg_s[1])
	if _wheel_v < 0.5:
		return
	var a0 := fposmod(rad_to_deg(_wheel.rotation.z), 360.0)
	_wheel_v = maxf(_wheel_v * exp(-float(_c.wheel.drag) * delta) - 3.0 * delta, 0.0)
	var a1 := a0 + _wheel_v * delta
	_wheel.rotation.z = deg_to_rad(a1)
	if floori(a1 / 18.0) != floori(a0 / 18.0):
		Sfx.play_at("casino_wheel_tick", _wheel.global_position)


func _fire(n: Node3D) -> void:
	var l := OmniLight3D.new()
	l.name = "Glow"
	l.light_color = Color(1.0, 0.45, 0.15)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.position.y = 0.5
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	n.add_child(l)
	var p := CPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.14
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.75, 0.30, 0.06, 0.55), Color(0.55, 0.12, 0.02, 0.4), Color(0.3, 0.05, 0.02, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 0.34)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.6)
	gt.fill_to = Vector2(0.5, 0.05)
	var gg := Gradient.new()
	gg.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	gt.gradient = gg
	m.albedo_texture = gt
	q.material = m
	p.mesh = q
	p.visibility_range_end = 60.0
	n.add_child(p)


# --- sound ------------------------------------------------------------------------------------------------------------

func _sound_files() -> Array:
	var out := []
	for l: Array in (_c.loops as Array).map(func(x: Dictionary) -> Array: return [str(x.stream), int(x.file)]) + [["casino_piano", 0]]:
		for ext: String in ["ogg", "wav"]:
			out.append("res://assets/audio/%s/%s_%d.%s" % [l[0], l[0], l[1], ext])
	return out


func _set_on(on: bool) -> void:
	if on == _on and not _loops.is_empty():
		return
	_on = on
	for f in get_parent().find_children("Fire_*", "Node3D", false, false):
		for c in f.get_children():
			if c is CPUParticles3D:
				(c as CPUParticles3D).emitting = on
	if on and _loops.is_empty():
		for l: Dictionary in _c.loops:
			_loops.append(_loop(str(l.stream), int(l.file), l, "Ambience"))
			_loop_inside.append(1 if bool(l.get("inside", false)) else 0)
			_loop_db.append(float(l.db))
		_piano = _loop("casino_piano", 0, _c.piano, str(_c.piano.bus) if AudioServer.get_bus_index(str(_c.piano.bus)) >= 0 else "Ambience")
		_loops.append(_piano)
		_loop_inside.append(1)
		_loop_db.append(float(_c.piano.db))
		_notes = DataLoader.load_json("res://data/casino/piano_notes.json").notes
	for p in _loops:
		p.stream_paused = not on
	if not on:
		_end_win()


func _loop(event: String, file: int, l: Dictionary, bus: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s: AudioStream = null
	for ext: String in ["ogg", "wav"]:
		var path := "res://assets/audio/%s/%s_%d.%s" % [event, event, file, ext]
		if ResourceLoader.exists(path):
			s = load(path)
			break
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	p.stream = s
	p.bus = bus
	p.unit_size = float(l.unit)
	p.max_distance = float(l.range) * 1.8
	p.volume_db = float(l.db)
	p.attenuation_filter_cutoff_hz = 20500.0
	add_child(p)
	p.position = Vector3(l.at[0], l.at[1], l.at[2])
	if s:
		p.play(0.0 if event == "casino_piano" else _rng.randf() * s.get_length())
	return p


# Walls: from outside the hall comes dull and low, clearer near the open doors.
func _hear(cam: Camera3D) -> void:
	if cam == null:
		return
	var p := (get_parent() as Node3D).to_local(cam.global_position)
	var inside := absf(p.x) < 15.0 and absf(p.z) < 20.0 and p.y < 7.0
	var k := 1.0 if inside else clampf(1.0 - p.distance_to(Vector3(0, 1.6, -20)) / float(_c.outside.door_m), 0.0, 0.9)
	for i in _loops.size():
		if _loop_inside[i] == 1:
			_loops[i].volume_db = _loop_db[i] + lerpf(float(_c.outside.db), 0.0, k)
			_loops[i].attenuation_filter_cutoff_hz = lerpf(float(_c.outside.cutoff_hz), 20500.0, k * k)
			_loops[i].attenuation_filter_db = lerpf(-30.0, 0.0, k)


# The piano plays itself: each note pushes its key down and nudges the stage light.
func _play_piano(delta: float) -> void:
	if _piano == null or _notes.is_empty():
		return
	var pos := _piano.get_playback_position() + AudioServer.get_time_since_last_mix()
	if pos < _last_pos - 1.0:
		_next_note = 0
	_last_pos = pos
	if _keys == null:
		_make_keys()
	var hit := 0.0
	while _next_note < _notes.size() and float(_notes[_next_note][0]) <= pos:
		var n: Array = _notes[_next_note]
		_key_down[clampi(int(n[1]) - 28, 0, 71)] = maxf(float(n[2]), 0.12)
		hit = 1.0
		_next_note += 1
	if _keys.visible:
		for i in 72:
			if _key_down[i] > -0.1:
				_key_down[i] -= delta
				_keys.multimesh.set_instance_transform(i, _key_xf(i, _key_down[i] > 0.0))
	if _stage:
		_stage.light_energy = maxf(_stage.light_energy - _stage_base * delta * 1.2, _stage_base * 0.85) if hit == 0.0 else _stage_base * 1.12


func _key_xf(i: int, down: bool) -> Transform3D:
	var black := (i + 28) % 12 in [1, 3, 6, 8, 10]
	var x := (i - 35.5) * 0.0162
	var b := Basis(Vector3.RIGHT, 0.055 if down else 0.0)
	return Transform3D(b.scaled(Vector3(0.6, 1.0, 0.62) if black else Vector3(0.95, 0.8, 1.0)), Vector3(x, (0.012 if black else 0.0) - (0.007 if down else 0.0), -0.028 if black else 0.0))


func _make_keys() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(0.0155, 0.016, 0.135)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.25
	bm.material = m
	mm.mesh = bm
	mm.instance_count = 72
	_key_down.resize(72)
	_key_down.fill(-1.0)
	for i in 72:
		mm.set_instance_transform(i, _key_xf(i, false))
		mm.set_instance_color(i, Color(0.02, 0.02, 0.02) if (i + 28) % 12 in [1, 3, 6, 8, 10] else Color(0.86, 0.82, 0.72))
	_keys = MultiMeshInstance3D.new()
	_keys.name = "PianoKeys"
	_keys.multimesh = mm
	_keys.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keys.visibility_range_end = 14.0
	var piano := get_parent().get_node_or_null("Piano")   # keyboard end = its local +x
	(piano if piano else self).add_child(_keys)
	_keys.position = Vector3(0.648, 0.612, -0.03)
	_keys.rotation.y = PI * 0.5
