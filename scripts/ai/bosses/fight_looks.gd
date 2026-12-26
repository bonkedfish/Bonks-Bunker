# FightLooks - what every peer sees and hears of Hunter's fight (D-218), from DetentionFight's state and its `effect` signal: the laser, his
# torch, arcs / lines / rings on the floor before a blow lands, burning dodgeballs, sounds. Decides nothing. Lamps: FightLights, the
# burning court: FightFire (children). Everything is made once (pools) and off while nobody fights near this camera.
# Depends on: DetentionFight, HunterFightRules, FightLights, FightFire, Sfx, shaders fight_tell / fight_laser / club_beam.
class_name FightLooks
extends Node3D

const TELLS := 10
const BALLS := 4
const TELL := preload("res://shaders/fight_tell.gdshader")
const LASER := preload("res://shaders/fight_laser.gdshader")

var f: DetentionFight
var lights: FightLights
var fire: FightFire
var _tells: Array = []       # [MeshInstance3D, ShaderMaterial, age, seconds]
var _balls: Array = []       # [MeshInstance3D, from, to, seconds, age]
var _ray: MeshInstance3D
var _dot: MeshInstance3D
var _ray_mat: ShaderMaterial
var _dot_mat: ShaderMaterial
var _target: Node3D          # who the laser is on
var _aim := Vector3.ZERO
var _settle := 0.0           # 0 = no laser
var _laser_t := 0.0
var _locked := false
var _torch: SpotLight3D
var _cone: MeshInstance3D
var _torch_on := 0.0
var _stun := 0.0
var _stars: MeshInstance3D
var _held: MeshInstance3D    # the ball he is about to throw
var _held_left := 0.0
var _tick := 0.0


func setup(fight: DetentionFight) -> void:
	f = fight
	f.effect.connect(_on_effect)
	lights = FightLights.new()
	add_child(lights)
	lights.setup(f)
	fire = FightFire.new()
	add_child(fire)
	fire.setup(f)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 2.0
	for i in TELLS:
		var m := ShaderMaterial.new()
		m.shader = TELL
		_tells.append([_mesh(quad, m), m, 0.0, 0.0])
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 12
	ball.rings = 6
	var hot := GymLook.glow(Color(1.0, 0.27, 0.04), 2.2)
	for i in BALLS:
		_balls.append([_mesh(ball, hot), Vector3.ZERO, Vector3.ZERO, 0.0, 0.0])
	_held = _mesh(ball, hot)
	_ray_mat = _laser_mat(0.0)
	_dot_mat = _laser_mat(1.0)
	var thin := BoxMesh.new()
	thin.size = Vector3(1, 1, 1)
	_ray = _mesh(thin, _ray_mat)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_dot = _mesh(q, _dot_mat)
	_dot.extra_cull_margin = 2.0
	_make_torch()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.225
	ring.rings = 20
	ring.ring_segments = 5
	_stars = _mesh(ring, GymLook.glow(Color(1.0, 0.85, 0.3), 1.8))


func _laser_mat(kind: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LASER
	var c: Array = f.t.looks.laser_color
	m.set_shader_parameter("tint", Color(c[0], c[1], c[2]))
	m.set_shader_parameter("kind", kind)
	return m


func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


func _make_torch() -> void:
	_torch = SpotLight3D.new()
	var d: Dictionary = f.t.dark
	var c: Array = f.t.looks.beam_color
	_torch.light_color = Color(c[0], c[1], c[2])
	_torch.spot_range = float(d.beam_m) * 1.35
	_torch.spot_angle = float(d.beam_half_deg) + 3.0
	_torch.spot_attenuation = 0.7
	_torch.spot_angle_attenuation = 0.6
	_torch.shadow_blur = 1.5
	_torch.shadow_caster_mask = 0xFFFFF & ~1024  # as Flashlight: not the map cells
	_torch.visible = false
	add_child(_torch)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = tan(deg_to_rad(float(d.beam_half_deg))) * float(d.beam_m) * 0.62
	cone.height = float(d.beam_m) * 0.62
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 28
	cone.rings = 1
	var st := SurfaceTool.new()  # along -Z from the lamp, coloured for club_beam
	var arr := cone.get_mesh_arrays()
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(Color(c[0], c[1], c[2]) * 0.09)
	arr[Mesh.ARRAY_COLOR] = cols
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in uv.size():
		uv[i].y = 0.5 - vs[i].y / cone.height
	arr[Mesh.ARRAY_TEX_UV] = uv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.append_from(am, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -cone.height * 0.5)))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/club_beam.gdshader")
	_cone = _mesh(st.commit(), mat)


func school_ready() -> void:
	global_transform = f.school.global_transform  # children think in the school's frame
	lights.school_ready()


func state_changed() -> void:
	lights.state_changed()
	fire.state_changed()


func _show_tell(kind: float, at: Vector3, yaw: float, size: Vector2, seconds: float) -> void:
	var pick: Array = _tells[0]
	for e: Array in _tells:
		if not (e[0] as MeshInstance3D).visible:
			pick = e
			break
		if float(e[2]) / maxf(float(e[3]), 0.01) > float(pick[2]) / maxf(float(pick[3]), 0.01):
			pick = e
	var mi: MeshInstance3D = pick[0]
	mi.position = at + Vector3.UP * 0.045
	mi.basis = Basis(Vector3.UP, yaw).scaled_local(Vector3(size.x, 1.0, size.y))
	mi.visible = true
	(pick[1] as ShaderMaterial).set_shader_parameter("kind", kind)
	(pick[1] as ShaderMaterial).set_shader_parameter("half_arc", deg_to_rad(float(f.t.melee_arc_deg)) * 0.5)
	pick[2] = 0.0
	pick[3] = seconds


# Somewhere all of the gym hears it: the loudspeaker nearest to this peer.
func _speaker() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var best := Vector3.ZERO
	var best_d := INF
	for s: Array in f.gym.speakers:
		var p := f.to_world(Vector3(s[0], s[1], s[2]))
		var d := p.distance_to(cam.global_position) if cam else 0.0
		if d < best_d:
			best_d = d
			best = p
	return best


func _on_effect(kind: String, a: Vector3, b: Vector3, seconds: float, who: int) -> void:
	if f.school == null:
		return
	var at := f.to_world(a)
	match kind:
		"laser_on":
			_target = null
			for p: Node3D in get_tree().get_nodes_in_group("players"):
				if p.peer_id == who:
					_target = p
			_aim = a
			_settle = seconds
			_laser_t = 0.0
			_locked = false
			_tick = 0.0
			Sfx.play_at("laser_charge", f.to_world(b))
		"lock":
			_aim = a
			_locked = true
			_settle = maxf(_settle, 0.1)
			_laser_t = 0.0
			Sfx.play_at("laser_lock", f.to_world(b))
			Sfx.play_at("laser_lock", at)
		"laser_off":
			_settle = 0.0
		"flinch":
			if f.boss:
				f.boss.body.one_shot("hit", 0.5)
		"swing":
			var d := Vector2(b.x, b.z)
			_show_tell(0.0, a, atan2(-d.x, -d.y), Vector2.ONE * d.length(), seconds)
			Sfx.play_at("shoe_squeak", at)
			_swing_body(seconds)
		"blow":
			Sfx.play_at("bat_baseball_hit" if who > 0 and f.stage == HunterFightRules.Stage.DARK else ("fists_hit" if who > 0 else "zombie_swipe"), at + Vector3.UP * 1.3)
		"charge":
			var way := Vector2(b.x - a.x, b.z - a.z)
			var mid := (a + b) * 0.5
			mid.y = float(f.gym.floor_y)
			_show_tell(1.0, mid, atan2(way.x, way.y), Vector2(float(f.t.brawl.charge.half_width), way.length() * 0.5), seconds + way.length() / float(f.t.brawl.charge.speed))
			Sfx.play_at("shoe_squeak", at, 0.8)
			Sfx.play_at("hunter_roar", f.to_world(a + Vector3.UP * 1.7))
		"ball_up":
			_held_left = seconds + float(f.t.brawl.balls.gap_s) * (int(f.t.brawl.balls.count) - 1)
			Sfx.play_at("fire_catch", at + Vector3.UP * 1.8, 1.4)
		"ball":
			_throw_ball(a, b, seconds)
		"stun":
			_stun = seconds
			if f.stage == HunterFightRules.Stage.BRAWL:
				Sfx.play_at("board_down", at, 1.7, -8.0)
		"spot":
			Sfx.play_at("spot_sting", at)
		"torch_out":
			Sfx.play_at("laser_lock", at, 0.6)
		"whistle":
			Sfx.play_at("hunter_whistle", at + Vector3.UP * 1.7)
		"pa":
			Sfx.play_at("pa_click", _speaker())
		"flicker":
			lights.flicker(seconds)
			Sfx.play_at("breaker_buzz", _breaker())
		"power_down":
			Sfx.play_at("power_down", _breaker())
			Sfx.play_at("power_down", _speaker(), 0.8, -4.0)
		"power_up":
			Sfx.play_at("power_up", _breaker())
		"board_down":
			Sfx.play_at("board_down", f.to_world(Vector3(f.centre().x, 1.0, f.centre().y)))
			var dread := get_tree().get_first_node_in_group("dread")
			var cam := get_viewport().get_camera_3d()
			if dread and cam and cam.global_position.distance_to(f.to_world(Vector3(f.centre().x, 1.0, f.centre().y))) < 45.0:
				dread.add_trauma(0.6)


func _breaker() -> Vector3:
	var b: Array = f.gym.breaker.at
	return f.to_world(Vector3(b[0], b[1], b[2]))


# The blow of his body comes when the host lets it land (ZombieFight); a body without that clip plays its attack.
func _swing_body(windup: float) -> void:
	if f.boss == null:
		return
	var body: CharacterAnimator = f.boss.body
	if body.fight and body.fight.has("slam"):
		body.fight.start("slam", windup)
	else:
		body.one_shot("attack", windup + 0.35)


func _throw_ball(from: Vector3, to: Vector3, seconds: float) -> void:
	for b: Array in _balls:
		if not (b[0] as MeshInstance3D).visible:
			b[1] = from
			b[2] = to
			b[3] = seconds
			b[4] = 0.0
			(b[0] as MeshInstance3D).visible = true
			break
	_show_tell(2.0, to, 0.0, Vector2.ONE * float(f.t.brawl.balls.radius), seconds)
	Sfx.play_at("ball_throw", f.to_world(from))
	_swing_body(0.12)


# --- per frame --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if f == null or f.school == null:
		return
	for e: Array in _tells:
		var mi: MeshInstance3D = e[0]
		if mi.visible:
			e[2] = float(e[2]) + delta
			var k := float(e[2]) / maxf(float(e[3]), 0.01)
			(e[1] as ShaderMaterial).set_shader_parameter("progress", clampf(k, 0.0, 1.0))
			(e[1] as ShaderMaterial).set_shader_parameter("fade", smoothstep(0.0, 0.08, float(e[2])) * (1.0 - smoothstep(1.0, 1.25, k)))
			mi.visible = k < 1.25
	for b: Array in _balls:
		var mi: MeshInstance3D = b[0]
		if mi.visible:
			b[4] = float(b[4]) + delta
			mi.position = HunterFightRules.ball_at(b[1], b[2], minf(float(b[4]) / float(b[3]), 1.0))
			if float(b[4]) >= float(b[3]):
				mi.visible = false
				Sfx.play_at("ball_burst", mi.global_position)
				fire.small(b[2])
	_laser(delta)
	_light_torch(delta)
	_over_head(delta)


func _laser(delta: float) -> void:
	var on := _settle > 0.0 and f.boss != null and f.stage == HunterFightRules.Stage.SNIPE
	_ray.visible = on
	_dot.visible = on
	if not on:
		return
	_laser_t += delta
	var k := clampf(_laser_t / _settle, 0.0, 1.0)
	if not _locked and is_instance_valid(_target):
		var low: bool = "net_crouched" in _target and (_target.net_crouched or _target.crouched)
		_aim = HunterFightRules.aim_step(_aim, f.to_school(_target.global_position) + Vector3.UP * (0.75 if low else 1.1), k, delta, f.t.snipe)
		_tick -= delta
		if _tick <= 0.0:
			_tick = lerpf(0.34, 0.09, k)
			Sfx.play_at("laser_tick", f.to_world(_aim), 1.0 + k * 0.5)
	if _locked and _laser_t > float(f.t.snipe.lock_s) + 0.6:
		_settle = 0.0  # the shot's own event got lost
	var from := f.to_school(f.boss.global_position) + Vector3(0, 1.62, 0)
	var way := (_aim - from).normalized()
	from += way * 0.7
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(f.to_world(from), f.to_world(from + way * 95.0), 1))
	var end := f.to_school(hit.position) if not hit.is_empty() else from + way * 95.0
	if from.distance_to(_aim) < from.distance_to(end):
		end = _aim + way * minf(0.0 if is_instance_valid(_target) and not _locked else 20.0, from.distance_to(end) - from.distance_to(_aim))
	var w := 0.014 if _locked else lerpf(0.004, 0.008, k)
	_ray.transform = Transform3D(Basis.looking_at(end - from, Vector3.UP).scaled_local(Vector3(w, w, from.distance_to(end))), (from + end) * 0.5)
	_dot.position = end - way * 0.06
	_dot.scale = Vector3.ONE * (0.55 if _locked else 0.28)
	_ray_mat.set_shader_parameter("power", 1.0 if _locked else 0.3 + 0.4 * k)
	_dot_mat.set_shader_parameter("power", 1.2 if _locked else 0.8 + 0.3 * sin(_laser_t * 14.0))


func _light_torch(delta: float) -> void:
	_torch_on = move_toward(_torch_on, 1.0 if f.beam and f.boss != null else 0.0, delta / 0.12)
	var on := _torch_on > 0.01 and f.boss != null
	_torch.visible = on
	_cone.visible = on
	if not on:
		return
	_torch.shadow_enabled = int(Graphics.setting("light_shadows", 0)) > 0
	_torch.light_energy = float(f.t.looks.beam_energy) * _torch_on
	var b: Node3D = f.boss
	var from: Vector3 = b.global_position + Vector3.UP * 1.45 - b.global_basis.z * 0.45 + b.global_basis.x * 0.2
	var sway := sin(Time.get_ticks_msec() * 0.0021) * 0.06
	var way: Vector3 = (-b.global_basis.z * 9.0 + b.global_basis.x * sway * 9.0 + Vector3.DOWN * 0.9).normalized()
	_torch.global_transform = Transform3D(Basis.looking_at(way), from)
	_cone.global_transform = _torch.global_transform


func _over_head(delta: float) -> void:
	_stun = maxf(_stun - delta, 0.0)
	_held_left = maxf(_held_left - delta, 0.0)
	_stars.visible = _stun > 0.0 and f.boss != null
	_held.visible = _held_left > 0.0 and f.boss != null
	if f.boss == null:
		return
	var top := f.to_school(f.boss.global_position)
	if _stars.visible:
		_stars.position = top + Vector3.UP * 2.25
		_stars.rotation = Vector3(0.25 * sin(_stun * 5.0), 0, 0.25 * cos(_stun * 5.0))
	if _held.visible:
		_held.global_position = f.boss.global_position + f.boss.global_basis * Vector3(0.35, 2.15, -0.1)
