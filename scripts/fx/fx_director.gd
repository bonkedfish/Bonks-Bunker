# FxDirector — D-154 fire, steam and water near the camera, presentation only (every peer its own, never synced):
# barrel fires (a seeded share of the barrel clutter), fires smouldering inside some burned houses (cells' FxSpots
# "burn"), steam from some manholes, drips off gutters and pipes (FxSpots "drip", faster the wetter it is). Every
# 0.5 s it gathers the spots of the loaded near cells and hands the nearest few (counts from the graphics tier:
# fx_fires, fx_lights, fx_smoke, fx_steam, fx_drips) to pooled emitters - one GPUParticles3D draw each, none past
# reach_m, nothing allocated per frame. Fire lights flicker (no shadows). One crackle loop follows the nearest
# fire, one hiss the nearest vent; drips tick near the camera. Numbers: data/art/fire_fx.json.
# D-174: heat shimmer (shaders/heat_haze.gdshader) over the nearest fx_heat fires (tier 0 / 1 / 2).
# Main adds it as "Fx". Depends on: DataLoader, Graphics, WorldStreamer (near_loaded), Sfx (drip),
# WeatherDirector (group "weather": wet.x, how wet things are).
class_name FxDirector
extends Node3D

const DATA_PATH := "res://data/art/fire_fx.json"

var c: Dictionary
var fires: Array[GPUParticles3D] = []
var smokes: Array[GPUParticles3D] = []
var lights: Array[OmniLight3D] = []
var hazes: Array[MeshInstance3D] = []  # D-174
var steams: Array[GPUParticles3D] = []
var drips: Array[GPUParticles3D] = []
var lit := 0                         # fires burning now (tests)
var _fire_spots: Array = []          # [position, kind] gathered this scan
var _steam_spots := PackedVector3Array()
var _drip_spots := PackedVector3Array()
var _light_base := PackedFloat32Array()
var _crackle: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _streamer: Node
var _scan_in := 0.0
var _drip_in := 1.0
var _wet := 0.0
var _t := 0.0


func _ready() -> void:
	add_to_group("fx")
	c = DataLoader.load_json(DATA_PATH)
	if c.is_empty():
		set_process(false)
		return
	var f: Dictionary = c.fire
	for i in int(Graphics.setting("fx_fires", 4.0)):
		fires.append(_fire_emitter(f))
		if bool(Graphics.setting("fx_smoke", true)):
			smokes.append(_smoke_emitter(f))
	for i in int(Graphics.setting("fx_lights", 2.0)):
		var l := OmniLight3D.new()
		l.light_color = Color(f.light_color[0], f.light_color[1], f.light_color[2])
		l.shadow_enabled = false
		l.visible = false
		l.top_level = true
		add_child(l)
		lights.append(l)
		_light_base.append(1.0)
	for i in int(Graphics.setting("fx_steam", 3.0)):
		steams.append(_steam_emitter(c.steam))
	for i in int(Graphics.setting("fx_drips", 4.0)):
		drips.append(_drip_emitter(c.drip))
	var haze_mat := ShaderMaterial.new()
	haze_mat.shader = preload("res://shaders/heat_haze.gdshader")
	var hq := QuadMesh.new()
	hq.size = Vector2(1.0, 1.6)
	hq.center_offset = Vector3(0.0, 0.8, 0.0)
	for i in int(Graphics.setting("fx_heat", 0.0)):
		var h := MeshInstance3D.new()
		h.mesh = hq
		h.material_override = haze_mat
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.top_level = true
		h.visible = false
		h.extra_cull_margin = 2.0
		add_child(h)
		hazes.append(h)
	_crackle = _loop("fire_loop", -4.0, 25.0)
	_hiss = _loop("steam_loop", -10.0, 15.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_t += delta
	var eye := cam.global_position
	_scan_in -= delta
	if _scan_in <= 0.0:
		_scan_in = 0.5
		var wd := get_tree().get_first_node_in_group("weather")
		_wet = float(wd.wet.x) if wd and "wet" in wd else 0.0
		_gather(eye)
		_assign(eye)
	for i in lights.size():  # flicker: a few sines, no allocation
		if lights[i].visible:
			var n := sin(_t * 13.0 + i * 1.7) * 0.5 + sin(_t * 7.3 + i) * 0.3 + sin(_t * 23.0 + i * 2.1) * 0.2
			lights[i].light_energy = _light_base[i] * (0.8 + 0.2 * n)
	_drip_in -= delta
	if _drip_in <= 0.0:
		_drip_in = 1.0 / (float(c.drip.dry_rate) + _wet * 2.0)
		for p in _drip_spots:
			if p.distance_to(eye) < float(c.drip.sound_m):
				Sfx.play_at("drip", p)
				break


# D-224: is a fire burning within `m` of this point (near this PC's camera: the only ones it knows)?
func fire_near(at: Vector3, m: float) -> bool:
	for s: Array in _fire_spots:
		if (s[0] as Vector3).distance_squared_to(at) < m * m:
			return true
	return false


func _gather(eye: Vector3) -> void:
	if _streamer == null:
		_streamer = get_tree().get_first_node_in_group("world_streamer")
		if _streamer == null:
			return
	_fire_spots.clear()
	_steam_spots.resize(0)
	_drip_spots.resize(0)
	var fr := float(c.fire.reach_m)
	for cell: Node in _streamer.near_loaded.values():
		var holder := cell.get_node_or_null("FxSpots")
		if holder:
			for s: Array in holder.get_meta("spots", []):
				var p: Vector3 = s[1]
				if s[0] == "burn" and p.distance_to(eye) < fr:
					_fire_spots.append([p, "burn"])
				elif s[0] == "drip" and p.distance_to(eye) < float(c.drip.reach_m):
					_drip_spots.append(p)
		for m: MultiMeshInstance3D in _groups_of(cell):
			if str(m.name).begins_with("barrel_"):
				_from_mm(m, eye, fr, float(c.barrel_lit_chance), true)
			else:
				_from_mm(m, eye, float(c.steam.reach_m), float(c.manhole_steam_chance), false)


# D-221 F a cell's barrels and manholes, looked for once (4-6 ms twice a second before). Clutter is put in with the cell and doesn't change.
func _groups_of(cell: Node) -> Array:
	if not cell.has_meta("fx_groups"):
		var found := []
		var clutter := cell.get_node_or_null("Clutter")
		for m: Node in clutter.get_children() if clutter else cell.find_children("*", "MultiMeshInstance3D", true, false):
			if m is MultiMeshInstance3D and (str(m.name).begins_with("barrel_") or str(m.name).begins_with("manhole_")):
				found.append(m)
		if clutter == null:
			return found
		cell.set_meta("fx_groups", found)
	return (cell.get_meta("fx_groups") as Array).filter(func(m: Variant) -> bool: return is_instance_valid(m))


func _from_mm(mmi: MultiMeshInstance3D, eye: Vector3, reach: float, chance: float, fire: bool) -> void:
	var mm := mmi.multimesh
	if not MeshPlaces.known(mm):  # D-227 looked at again in a moment
		return
	for i in mm.instance_count:
		var xf := mmi.global_transform * MeshPlaces.at(mm, i)
		var p := xf.origin
		if p.distance_to(eye) > reach or _hash01(p) > chance:
			continue
		if fire:
			_fire_spots.append([p + Vector3.UP * float(c.fire.barrel.lift_m) * xf.basis.get_scale().y, "barrel"])
		else:
			_steam_spots.append(p + Vector3.UP * 0.1)


func _hash01(p: Vector3) -> float:
	return fposmod(sin(floorf(p.x * 2.0) * 12.9898 + floorf(p.z * 2.0) * 78.233) * 43758.5453, 1.0)


func _assign(eye: Vector3) -> void:
	_fire_spots.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).distance_squared_to(eye) < (b[0] as Vector3).distance_squared_to(eye))
	lit = mini(fires.size(), _fire_spots.size())
	for i in fires.size():
		var on := i < lit
		fires[i].emitting = on
		fires[i].visible = on
		if i < smokes.size():
			smokes[i].emitting = on
			smokes[i].visible = on
		if on:
			var kind: String = _fire_spots[i][1]
			var f: Dictionary = c.fire[kind]
			var p: Vector3 = _fire_spots[i][0]
			fires[i].global_position = p
			fires[i].scale = Vector3.ONE * float(f.size)
			fires[i].amount_ratio = clampf(float(f.amount) / float(fires[i].amount), 0.1, 1.0)
			if i < smokes.size():
				smokes[i].global_position = p + Vector3.UP * float(f.size)
				smokes[i].scale = Vector3.ONE * float(f.size)
			if i < lights.size():
				lights[i].global_position = p + Vector3.UP * 0.6 * float(f.size)
				lights[i].omni_range = float(f.light_range)
				_light_base[i] = float(f.light_energy)
	for i in lights.size():
		lights[i].visible = i < lit
	for i in hazes.size():
		hazes[i].visible = i < lit
		if i < lit:
			var hs := float(c.fire[_fire_spots[i][1]].size)
			hazes[i].global_transform = Transform3D(Basis.from_scale(Vector3.ONE * hs), (_fire_spots[i][0] as Vector3) + Vector3.UP * 0.5 * hs)
	_crackle.global_position = _fire_spots[0][0] if lit > 0 else Vector3(0, -1000, 0)
	_playing(_crackle, lit > 0)
	var steam := _nearest(_steam_spots, eye, steams.size())
	for i in steams.size():
		var on := i < steam.size()
		steams[i].emitting = on
		steams[i].visible = on
		if on:
			steams[i].global_position = steam[i]
	_hiss.global_position = steam[0] if steam.size() > 0 else Vector3(0, -1000, 0)
	_playing(_hiss, steam.size() > 0)
	var drip := _nearest(_drip_spots, eye, drips.size())
	for i in drips.size():
		var on := i < drip.size()
		drips[i].emitting = on
		drips[i].visible = on
		if on:
			drips[i].global_position = drip[i]
			drips[i].amount_ratio = clampf(0.2 + _wet, 0.2, 1.0)


func _nearest(list: PackedVector3Array, eye: Vector3, n: int) -> PackedVector3Array:
	var arr := Array(list)
	arr.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	return PackedVector3Array(arr.slice(0, n))


func _playing(p: AudioStreamPlayer3D, on: bool) -> void:
	if p.stream == null:
		return
	if on and not p.playing:
		p.play()
	elif not on and p.playing:
		p.stop()


func _loop(event: String, db: float, reach: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.volume_db = db
	p.max_distance = reach
	p.top_level = true
	var s := Sfx.pick(event)
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / 2
		s = w
	p.stream = s
	add_child(p)
	return p


# --- emitters -----------------------------------------------------------------------

func _particles(amount: int, life: float, mat: ParticleProcessMaterial, quad: float, col: Color, additive: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.visible = false
	p.top_level = true
	p.process_material = mat
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(quad, quad)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if additive else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	m.albedo_texture = _soft_dot()
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	return p


func _fire_emitter(f: Dictionary) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0, 0.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.1
	pm.particle_flag_disable_z = false
	var g := Gradient.new()
	g.set_color(0, Color(f.colors[0][0], f.colors[0][1], f.colors[0][2], 1.0))
	g.set_color(1, Color(f.colors[2][0], f.colors[2][1], f.colors[2][2], 0.0))
	g.add_point(0.4, Color(f.colors[1][0], f.colors[1][1], f.colors[1][2], 0.8))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.6))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0.1))
	var st := CurveTexture.new()
	st.curve = sc
	pm.scale_curve = st
	return _particles(40, 0.9, pm, 0.5, Color.WHITE, true)


func _smoke_emitter(f: Dictionary) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3
	pm.direction = Vector3.UP
	pm.spread = 15.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.3, 0.2, 0)
	pm.scale_min = 1.0
	pm.scale_max = 2.0
	var g := Gradient.new()
	var sc: Array = f.smoke_color
	g.set_color(0, Color(sc[0], sc[1], sc[2], sc[3]))
	g.set_color(1, Color(sc[0], sc[1], sc[2], 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	return _particles(int(f.smoke_amount), 4.0, pm, 1.2, Color.WHITE, false)


func _steam_emitter(s: Dictionary) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = float(s.rise_mps) * 0.7
	pm.initial_velocity_max = float(s.rise_mps) * 1.3
	pm.gravity = Vector3(0.2, 0.1, 0)
	pm.scale_min = 0.8
	pm.scale_max = 1.8
	var g := Gradient.new()
	var col: Array = s.color
	g.set_color(0, Color(col[0], col[1], col[2], col[3]))
	g.set_color(1, Color(col[0], col[1], col[2], 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	return _particles(int(s.amount), 3.0, pm, 0.8, Color.WHITE, false)


func _drip_emitter(d: Dictionary) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.DOWN
	pm.spread = 0.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.2
	pm.gravity = Vector3(0, -9.8, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.05, 0.0, 0.05)
	var p := _particles(int(d.amount), 1.0, pm, 0.035, Color(d.color[0], d.color[1], d.color[2], d.color[3]), false)
	(p.draw_pass_1 as QuadMesh).size = Vector2(0.015, 0.06)
	return p


static var _dot: ImageTexture


# A soft round dot (built once) for the billboards.
static func _soft_dot() -> ImageTexture:
	if _dot:
		return _dot
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_dot = ImageTexture.create_from_image(img)
	return _dot
