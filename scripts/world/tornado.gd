# Tornado — D-224 W the one tornado (child "Tornado" of WeatherDirector, every peer). The host draws a plan (TornadoRules.plan) and every PC runs it by itself: the
# funnel stands where TornadoRules.at says after `elapsed` seconds. Here: the funnel's mesh (one draw, shaders/tornado.gdshader) and the things flying round it (one
# MultiMesh, shaders/tornado_debris.gdshader), seen from anywhere on the map (beyond the camera's reach they are drawn nearer and smaller); push_on(body): the wind on
# a player, used by the host and by the owner's prediction alike (Player._simulate); the camera shake. The roar is StormSound's, what it breaks WeatherHazards'.
# Static `active` is null while there is none, so asking costs nothing. Depends on: TornadoRules, HazardRules, WeatherDirector (parent), Atmosphere (haze, lit), Dread.
class_name Tornado
extends Node3D

const SEGMENTS := 36
const CLOUDS := 34            # soft cards: where it hangs from the sky, along its edge, dirt at its foot
const SCRAPS := 70
const DIRT := 95
const FAR_SHARE := 0.8        # drawn at most this far out (share of the camera's reach)
const DEBRIS := 150
const DEBRIS_SEEN_M := 900.0
const SHELTER_MS := 300
const NEVER := -1.0e9

static var active: Tornado = null

var plan := PackedFloat32Array()
var elapsed := 0.0
var power := 0.0
var here := Vector2.ZERO      # map (x, z)
var ground := 0.0
var _lift := NEVER            # seconds until it is up again, once lift() was called
var _t: Dictionary
var _funnel: MeshInstance3D
var _mat: ShaderMaterial
var _bits: MultiMeshInstance3D
var _bits_mat: ShaderMaterial
var _safe := {}               # body instance id -> [ms, sheltered]
var _ground_in := 0.0
var _ground_known := false
var _shake_in := 0.0
var _q := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_t = HazardRules.tuning().tornado
	_q.collision_mask = 1
	set_process(false)
	visible = false
	top_level = true


func _exit_tree() -> void:
	if active == self:
		active = null


func is_going() -> bool:
	return active == self


func begin(new_plan: PackedFloat32Array, seconds: float) -> void:
	if new_plan.size() != 4:
		return
	plan = new_plan
	elapsed = seconds
	_lift = NEVER
	if _funnel == null:
		_build()
	active = self
	visible = true
	_ground_in = 0.0
	set_process(true)
	_process(0.0)


# Its weather is over: it goes on its way and back up while it does.
func lift() -> void:
	if active == self and _lift < 0.0:
		_lift = float(_t.fade_s) * power


func _process(delta: float) -> void:
	elapsed += delta
	if _lift >= 0.0:
		_lift -= delta
	if elapsed >= TornadoRules.seconds(_t) or (_lift < 0.0 and _lift > NEVER):
		active = null
		visible = false
		power = 0.0
		set_process(false)
		_safe.clear()
		return
	here = TornadoRules.at(plan, elapsed, _t)
	power = TornadoRules.strength(elapsed, _t)
	if _lift >= 0.0:
		power = minf(power, _lift / float(_t.fade_s))
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_ground_in -= delta
	if _ground_in <= 0.0:
		_ground_in = 0.25
		_find_ground(cam)
	var foot := Vector3(here.x, ground, here.y)
	var eye := cam.global_position
	var far := Vector2(foot.x - eye.x, foot.z - eye.z).length()
	var most := cam.far * FAR_SHARE - 150.0
	var k := maxf(far / maxf(most, 50.0), 1.0)  # 1 = where it is; else k times nearer and k times smaller
	global_transform = Transform3D(Basis.from_scale(Vector3.ONE / k), eye + (foot - eye) / k)
	_mat.set_shader_parameter("power", power)
	_mat.set_shader_parameter("true_scale", k)
	_mat.set_shader_parameter("cam_m", far)
	_bits.visible = far < DEBRIS_SEEN_M and power > 0.15
	var a := get_node_or_null("../../Atmosphere")
	if a:
		var sun := get_node_or_null("../../Sun") as Node3D
		var from := sun.global_basis.z if sun else Vector3(0.4, 0.5, 0.3)
		for m: ShaderMaterial in [_mat, _bits_mat]:
			m.set_shader_parameter("haze", a.haze)
			m.set_shader_parameter("lit", float(a.lit) + (get_parent().flash_level() as float) * 0.6)
			m.set_shader_parameter("sun_dir", from)
	if _bits.visible:
		_bits_mat.set_shader_parameter("power", power)
		_bits_mat.set_shader_parameter("true_scale", k)
	_shake_in -= delta
	if _shake_in <= 0.0 and far < float(_t.reach_m) * 1.6:
		_shake_in = 0.3
		var dread := get_tree().get_first_node_in_group("dread")
		if dread:
			dread.add_trauma(0.16 * power * clampf(1.0 - far / (float(_t.reach_m) * 1.6), 0.0, 1.0) * (0.35 if get_parent().indoors else 1.0))


func _find_ground(cam: Camera3D) -> void:
	_q.from = Vector3(here.x, 200.0, here.y)
	_q.to = Vector3(here.x, -80.0, here.y)
	var hit := get_world_3d().direct_space_state.intersect_ray(_q)
	var y: float = hit.position.y if not hit.is_empty() else (ground if _ground_known else cam.global_position.y - 2.0)
	ground = lerpf(ground, y, 0.35) if _ground_known else y  # over a roof it rises a little, never a jump
	_ground_known = true


# The wind's push on this player, m/s (x, up, z); zero for whoever is far off or behind walls. Host and owner ask every tick.
func push_on(body: Node3D) -> Vector3:
	var off := Vector2(body.global_position.x - here.x, body.global_position.z - here.y)
	if off.length_squared() > float(_t.reach_m) * float(_t.reach_m) or sheltered(body):
		return Vector3.ZERO
	var gale := TornadoRules.wind(off, power, _t)
	gale.y *= clampf(1.0 - (body.global_position.y - ground) / float(_t.lift_top_m), 0.0, 1.0)
	return gale


# A roof and walls round this body, looked at a few times a second.
func sheltered(body: Node3D) -> bool:
	var now := Time.get_ticks_msec()
	var id := body.get_instance_id()
	var was: Array = _safe.get(id, [])
	if was.size() == 2 and now - int(was[0]) < SHELTER_MS:
		return was[1]
	var from := body.global_position + Vector3.UP * 1.1
	var walls := 0
	var roof: bool = not get_parent().is_outside(body.global_position)
	if roof:
		var space := get_world_3d().direct_space_state
		for i in 8:
			_q.from = from
			_q.to = from + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * float(_t.wall_m)
			walls += 0 if space.intersect_ray(_q).is_empty() else 1
	var safe := TornadoRules.sheltered(roof, walls, _t)
	_safe[id] = [now, safe]
	return safe


# --- what it looks like ------------------------------------------------------------------------------------------------

func _build() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/tornado.gdshader")
	_mat.set_shader_parameter("noise_tex", tex)
	_funnel = MeshInstance3D.new()
	_funnel.mesh = funnel_mesh()
	_funnel.material_override = _mat
	_funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_funnel.custom_aabb = AABB(Vector3(-650, -20, -650), Vector3(1300, 520, 1300))
	add_child(_funnel)
	_bits_mat = ShaderMaterial.new()
	_bits_mat.shader = load("res://shaders/tornado_debris.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = DEBRIS
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var kinds := [[Vector3(2.4, 0.04, 0.14), Color(0.42, 0.33, 0.23)], [Vector3(1.2, 0.015, 0.9), Color(0.45, 0.46, 0.46)], [Vector3(0.35, 0.02, 0.25), Color(0.16, 0.15, 0.15)],
		[Vector3(1.6, 0.05, 0.05), Color(0.2, 0.15, 0.1)], [Vector3(1.0, 0.03, 0.6), Color(0.36, 0.22, 0.16)], [Vector3(0.28, 0.02, 0.2), Color(0.62, 0.6, 0.55)]]
	for i in DEBRIS:
		var k: Array = kinds[i % kinds.size()]
		var far := pow(rng.randf(), 1.6)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale((k[0] as Vector3) * rng.randf_range(0.6, 1.5)), Vector3.ZERO))
		mm.set_instance_color(i, (k[1] as Color) * rng.randf_range(0.6, 1.1))
		var r := lerpf(8.0, 62.0, far)
		mm.set_instance_custom_data(i, Color(r, rng.randf_range(4.0, 60.0) * (1.0 - far * 0.6), rng.randf(), -rng.randf_range(2.2, 3.4) / r * 1.9))
	_bits = MultiMeshInstance3D.new()
	_bits.multimesh = mm
	_bits.material_override = _bits_mat
	_bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bits.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 90, 180))
	add_child(_bits)


# One surface, drawn in this order: the ceiling, the cone, the sleeve round it, the puffs (see the shader for what the numbers in them mean).
static func funnel_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for part: Array in [[0.66, 9], [0.0, 40], [0.33, 24]]:
		var rows := int(part[1])
		var first := verts.size()
		for y in rows + 1:
			for x in SEGMENTS + 1:
				var a := TAU * x / SEGMENTS
				verts.append(Vector3(cos(a), float(y) / rows, sin(a)))
				normals.append(Vector3(cos(a), 0.0, sin(a)))
				uvs.append(Vector2(float(x) / SEGMENTS, float(y) / rows))
				cols.append(Color(float(part[0]), 0.0, 0.0))
		for y in rows:
			for x in SEGMENTS:
				var i := first + y * (SEGMENTS + 1) + x
				idx.append_array([i, i + 1, i + SEGMENTS + 1, i + 1, i + SEGMENTS + 2, i + SEGMENTS + 1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	for i in CLOUDS + SCRAPS + DIRT:
		var kind := 1.0
		var at := Vector3(rng.randf_range(90.0, 330.0), rng.randf_range(0.93, 1.05), rng.randf_range(70.0, 130.0))  # radius m, height share, size m
		if i >= CLOUDS + SCRAPS:
			kind = 0.0
			var far := rng.randf()
			at = Vector3(lerpf(8.0, 64.0, far), rng.randf_range(3.0, 26.0) * (1.0 - far * 0.55), rng.randf_range(8.0, 15.0))  # radius m, height m, size m
		elif i >= CLOUDS:
			kind = 0.5
			var h := rng.randf_range(0.03, 0.9)
			at = Vector3(rng.randf(), h, lerpf(6.0, 30.0, h) * rng.randf_range(0.7, 1.3))
		var c := Color(1.0, rng.randf(), kind)
		var first := verts.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			verts.append(at)
			normals.append(Vector3.UP)
			uvs.append(q)
			cols.append(c)
		idx.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
