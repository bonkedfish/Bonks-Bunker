# ClubLights - D-216 the light show of Sweet Sensations, played by the music: every section of a track picks a picture for the LED
# floor and wall, a way for the moving heads to move and how much they breathe with the kick; lasers and a short white flash
# only in the drops (ClubSet.strobe: never above 3 a second, never with FlashSetting on - then everything only fades slowly).
# Also the mirror ball with its specks, the glowing strips built into the room (materials club_glow_*), a few real lamps without
# shadows and one reflection probe. Everything is made in setup(); tick() allocates nothing.
# Positions and palettes: data/club/<club id>.json "lights". Depends on: ClubSet, ClubRig, FlashSetting, Graphics, shaders/club_*.
class_name ClubLights
extends Node3D

const LASERS := 14

var strobe := 0.0          # last flash value (tests)
var _cfg: Dictionary
var _rig: ClubRig
var _spots: Array[SpotLight3D] = []   # follow the first heads listed in "real"
var _real: Array = []
var _keys: Array[SpotLight3D] = []
var _lamps: Array[OmniLight3D] = []
var _flash: OmniLight3D
var _door: OmniLight3D
var _floor: ShaderMaterial
var _wall: ShaderMaterial
var _dots: ShaderMaterial
var _ball: MeshInstance3D
var _ball_mat: ShaderMaterial
var _glow := {}             # role -> StandardMaterial of the room
var _glow_e := {}
var _pal: Array[Color] = [Color.RED, Color.BLUE, Color.CYAN]
var _want: Array[Color] = [Color.RED, Color.BLUE, Color.CYAN]
var _pattern := 0
var _key := -1
var _t := 0.0
var _p := 0.0
var _e := 0.5
var _haze: MultiMeshInstance3D


func setup(cfg: Dictionary, room_scene: Node) -> void:
	_cfg = cfg
	var low := Graphics.tier == "low"
	var room := _box(cfg.room)
	_rig = ClubRig.new()
	add_child(_rig)
	_rig.setup(cfg.heads, LASERS, room, _box(cfg.laser_room))
	_real = (cfg.real as Array).slice(0, 2 if low else 6)
	for i in _real.size():
		var s := _spot(_rig.heads[int(_real[i])], 14.0, 13.0)
		_spots.append(s)
	for k: Array in cfg.keys:  # [x, y, z, to x, y, z, energy, angle]
		var s := _spot(Vector3(k[0], k[1], k[2]), 12.0, float(k[7]))
		s.look_at_from_position(s.position, Vector3(k[3], k[4], k[5]), Vector3.UP if absf(k[0] - k[3]) + absf(k[2] - k[5]) > 0.1 else Vector3.RIGHT)
		s.light_energy = float(k[6])
		s.light_color = Color(1.0, 0.86, 0.82)
		s.shadow_enabled = not low and _keys.is_empty()
		_keys.append(s)
	for l: Dictionary in cfg.lamps:
		var o := OmniLight3D.new()
		o.position = Vector3(l.pos[0], l.pos[1], l.pos[2])
		o.omni_range = float(l.range)
		o.omni_attenuation = float(l.get("fall", 1.2))
		o.light_energy = float(l.energy)
		o.light_specular = float(l.get("spec", 0.4))
		add_child(o)
		_lamps.append(o)
	_flash = OmniLight3D.new()
	_flash.position = Vector3(cfg.flash[0], cfg.flash[1], cfg.flash[2])
	_flash.omni_range = 16.0
	_flash.light_color = Color(0.95, 0.95, 1.0)
	_flash.visible = false
	add_child(_flash)
	_floor = _screen(cfg.floor, true)
	_wall = _screen(cfg.wall, false)
	_mirror_ball(cfg.ball)
	for role: String in ["a", "b", "c", "warm", "lamp"]:
		var mi := room_scene.get_node_or_null("Mesh_club_glow_" + role) as MeshInstance3D if room_scene else null
		if mi and mi.material_override is BaseMaterial3D:
			mi.material_override = mi.material_override.duplicate()
			_glow[role] = mi.material_override
			_glow_e[role] = (mi.material_override as BaseMaterial3D).emission_energy_multiplier
	_smoke(room, low)
	if not low:
		var pr := ReflectionProbe.new()
		pr.position = Vector3(0, 3.0, -1.5)
		pr.size = Vector3(21.7, 15.2, 25.6)
		pr.box_projection = true
		pr.interior = true
		pr.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		pr.ambient_color = Color(0.32, 0.12, 0.38)
		pr.ambient_color_energy = float(cfg.get("ambient", 0.16))
		pr.intensity = 0.8
		pr.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(pr)


static func _box(r: Array) -> AABB:
	return AABB(Vector3(r[0], r[1], r[2]), Vector3(r[3] - r[0], r[4] - r[1], r[5] - r[2]))


func _spot(at: Vector3, reach: float, angle: float) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.position = at
	s.spot_range = reach
	s.spot_angle = angle
	s.spot_angle_attenuation = 0.7
	s.spot_attenuation = 0.8
	add_child(s)
	return s


func _sheet(size: Vector2, xf: Transform3D, mat: Material) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _screen(d: Dictionary, is_floor: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/club_led.gdshader")
	var s := Vector2(d.size[0], d.size[1])
	m.set_shader_parameter("floor_mode", is_floor)
	m.set_shader_parameter("cells", Vector2(d.cells[0], d.cells[1]))
	m.set_shader_parameter("aspect", Vector2(s.x / s.y, 1.0))
	var b := Basis(Vector3.RIGHT, -PI * 0.5) if is_floor else Basis(Vector3.UP, PI)
	_sheet(s, Transform3D(b, Vector3(d.pos[0], d.pos[1], d.pos[2])), m)
	return m


func _mirror_ball(d: Dictionary) -> void:
	var at := Vector3(d.pos[0], d.pos[1], d.pos[2])
	var s := SphereMesh.new()
	s.radius = float(d.r)
	s.height = s.radius * 2.0
	s.radial_segments = 40
	s.rings = 24
	_ball = MeshInstance3D.new()
	_ball.mesh = s
	_ball.position = at
	_ball_mat = ShaderMaterial.new()
	_ball_mat.shader = load("res://shaders/club_ball.gdshader")
	_ball.material_override = _ball_mat
	add_child(_ball)
	var rod := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.012
	c.height = float(d.rod)
	rod.mesh = c
	rod.position = at + Vector3.UP * (s.radius + c.height * 0.5)
	add_child(rod)
	_dots = ShaderMaterial.new()
	_dots.shader = load("res://shaders/club_dots.gdshader")
	_dots.set_shader_parameter("ball", global_transform * at)
	for w: Array in d.sheets:  # [centre x, y, z, width, height, facing "up" | "down" | "px" | "nx" | "pz" | "nz"]
		var b: Basis = {"up": Basis(Vector3.RIGHT, -PI * 0.5), "down": Basis(Vector3.RIGHT, PI * 0.5), "px": Basis(Vector3.UP, PI * 0.5),
			"nx": Basis(Vector3.UP, -PI * 0.5), "pz": Basis(), "nz": Basis(Vector3.UP, PI)}[str(w[5])]
		_sheet(Vector2(w[3], w[4]), Transform3D(b, Vector3(w[0], w[1], w[2])), _dots)


# A few big, very faint puffs under the trusses.
func _smoke(room: AABB, low: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(7.5, 4.2)
	mm.mesh = q
	mm.instance_count = 0 if low else 7
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(2.6, 5.6), lerpf(room.position.z + 3.0, room.end.z - 2.0, (i + 0.5) / 7.0))))
	_haze = MultiMeshInstance3D.new()
	_haze.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/club_haze.gdshader")
	_haze.material_override = m
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_haze)


# Every frame while the show can be seen. now: what the music does.
func tick(delta: float, now: ClubSet.Now) -> void:
	var calm := FlashSetting.reduced()
	_t += delta
	var key := now.track * 100 + now.section_i
	if key != _key:
		_key = key
		_new_section(now)
	var ease_c := 1.0 - exp(-delta * 1.8)
	for i in 3:
		_pal[i] = _pal[i].lerp(_want[i], ease_c)
	_e = lerpf(_e, now.energy, 1.0 - exp(-delta * 3.0))
	var beat_p := 0.0 if calm else ClubSet.pulse(now)
	_p = lerpf(_p, beat_p, 1.0 - exp(-delta * 40.0))
	strobe = ClubSet.strobe(now, calm)
	var build := clampf(1.0 - now.section_left / 16.0, 0.0, 1.0) if now.section == "build" else 0.0
	_screens(now, calm)
	_heads(delta, now, calm, build)
	_laser_fan(now, calm)
	_room_glow(now)
	_flash.visible = strobe > 0.01
	_flash.light_energy = strobe * float(_cfg.strobe_energy)
	_ball.rotation.y = _t * 0.35
	var ball := lerpf(1.0, 0.45, clampf((_e - 0.4) * 2.0, 0.0, 1.0))  # the ball owns the quiet parts
	_dots.set_shader_parameter("turn", _t * 0.35)
	_dots.set_shader_parameter("power", ball * float(_cfg.ball.power))
	_ball_mat.set_shader_parameter("power", 0.5 + ball)


func _new_section(now: ClubSet.Now) -> void:
	var pals: Array = _cfg.palettes[now.id]
	var c: Array = pals[now.section_i % pals.size()]
	for i in 3:
		_want[i] = Color(c[i])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(now.id) + now.section_i * 31
	var slow := now.energy < 0.5
	_pattern = 0 if now.style == "slow" else ([3, 0][rng.randi() % 2] if slow else 1 + rng.randi() % 5)
	if now.section == "build":
		_pattern = 6
	var floor_modes: Array = [0, 3, 2] if slow else [1, 2, 4, 1]
	var wall_modes: Array = [5, 3, 0] if slow else [1, 4, 5, 2, 1]
	_floor.set_shader_parameter("mode", floor_modes[rng.randi() % floor_modes.size()])
	_wall.set_shader_parameter("mode", wall_modes[rng.randi() % wall_modes.size()])


func _screens(now: ClubSet.Now, calm: bool) -> void:
	for m: ShaderMaterial in [_floor, _wall]:
		m.set_shader_parameter("beat", now.beat * (0.25 if calm else 1.0))
		m.set_shader_parameter("pulse", _p)
		m.set_shader_parameter("calm", 1.0 if calm else 0.0)
		m.set_shader_parameter("energy", 0.4 + 0.6 * _e)
		m.set_shader_parameter("col_a", _pal[0])
		m.set_shader_parameter("col_b", _pal[1])
		m.set_shader_parameter("col_c", _pal[2])
	_floor.set_shader_parameter("power", float(_cfg.floor.power) * (0.45 + 0.55 * _e))
	_wall.set_shader_parameter("power", float(_cfg.wall.power) * (0.55 + 0.45 * _e))
	for m: ShaderMaterial in [_dots, _ball_mat]:
		m.set_shader_parameter("col_a", _pal[0].lerp(Color.WHITE, 0.45))
		m.set_shader_parameter("col_b", _pal[2].lerp(Color.WHITE, 0.45))
	(_haze.material_override as ShaderMaterial).set_shader_parameter("tint", _pal[1].lerp(_pal[0], 0.5) * (0.5 + 0.5 * _e))


# Where head i looks, by pattern; b = beats, slow and big in every one of them.
func _target(i: int, b: float, build: float) -> Vector3:
	var n := _rig.heads.size()
	var h := _rig.heads[i]
	var side := 1.0 if i % 2 else -1.0
	var ph := float(i) / n * TAU
	match _pattern:
		0:  # slow wander over the room
			return Vector3(sin(b * 0.13 + ph * 2.0) * 7.0, 0.0, cos(b * 0.1 + ph) * 7.5 - 1.0)
		1:  # all sweep side to side together
			return Vector3(sin(b * PI / 4.0) * 8.0 + h.x * 0.4, 0.0, h.z - 3.0 + 2.0 * cos(b * PI / 8.0))
		2:  # fans open and close
			return Vector3(h.x * (1.0 + 1.6 * (0.5 + 0.5 * sin(b * PI / 4.0))), 0.0, h.z - 6.0 * cos(b * PI / 8.0))
		3:  # everything on the stage, breathing
			return Vector3(sin(ph + b * 0.2) * 1.6, 0.6, 3.5 + cos(ph + b * 0.2) * 3.0)
		4:  # neighbours cross
			return Vector3(h.x - side * 5.0 * sin(b * PI / 4.0), 0.0, h.z - 4.0 + side * 3.0)
		5:  # circles
			return h + Vector3(cos(b * PI / 4.0 + ph) * 4.5, -6.0, sin(b * PI / 4.0 + ph) * 4.5)
		_:  # the build: up off the floor, converging above the dance floor
			return Vector3(h.x * (1.0 - build), lerpf(0.0, 6.5, build), lerpf(h.z, -5.6, build) + 0.3 * side)


func _heads(delta: float, now: ClubSet.Now, calm: bool, build: float) -> void:
	var k := 1.0 - exp(-delta * (1.2 if calm or now.style == "slow" else 4.5))
	var on := 0.35 + 0.65 * _e
	for i in _rig.heads.size():
		var chase := 1.0
		if not calm and now.drop:  # half of them breathe on even beats, half on odd ones: the room's light stays level
			chase = 0.35 + 0.85 * (_p if (int(now.beat) + i) % 2 == 0 else 0.35)
		var col := _pal[(i / 2) % 3]
		var d := _rig.aim(i, _target(i, now.beat, build), col, on * chase * float(_cfg.beam), k)
		var r := _real.find(float(i))
		if r >= 0 and r < _spots.size():
			var s := _spots[r]
			s.basis = ClubRig._face(d)
			s.light_color = col
			s.light_energy = float(_cfg.spot_energy) * on * chase
	for i in _keys.size():
		_keys[i].light_energy = float(_cfg.keys[i][6]) * (0.8 + 0.2 * _p)


func _laser_fan(now: ClubSet.Now, calm: bool) -> void:
	var on := now.drop and not calm
	var fade := clampf(now.in_section * 0.5, 0.0, 1.0) * clampf(now.section_left * 0.5, 0.0, 1.0)
	for i in LASERS:
		if not on:
			_rig.no_laser(i)
			continue
		var s := 1.0 if i % 2 else -1.0
		var src: Array = _cfg.lasers[i % 2]
		var j := (i / 2) - (LASERS / 2 - 1) * 0.5
		var open := 0.05 + 0.1 * (0.5 + 0.5 * sin(now.beat * PI / 8.0))
		var yaw := j * open + 0.35 * sin(now.beat * PI / 16.0) * s
		var pitch := 0.03 * sin(now.beat * PI / 8.0 + s) + 0.003  # over the heads, under the balcony
		var dir := Vector3(sin(yaw), pitch, -cos(yaw)).normalized()
		_rig.laser(i, Vector3(src[0], src[1], src[2]), dir, _pal[2 if s > 0.0 else 0] * (float(_cfg.laser) * fade))


func _room_glow(now: ClubSet.Now) -> void:
	for i in _lamps.size():
		var l: Dictionary = _cfg.lamps[i]
		var o := _lamps[i]
		match str(l.get("role", "")):
			"a": o.light_color = _pal[0]
			"b": o.light_color = _pal[1]
			"c": o.light_color = _pal[2]
			_: o.light_color = Color(l.color[0], l.color[1], l.color[2])
		o.light_energy = float(l.energy) * (1.0 + float(l.get("pulse", 0.0)) * (_p - 0.35)) * lerpf(1.0, 0.55 + 0.45 * _e, float(l.get("show", 0.0)))
	for role: String in _glow:
		var m: BaseMaterial3D = _glow[role]
		var i := "abc".find(role)
		if i >= 0:
			m.emission = _pal[i]
			m.emission_energy_multiplier = float(_glow_e[role]) * (0.75 + 0.6 * _p * _e)
