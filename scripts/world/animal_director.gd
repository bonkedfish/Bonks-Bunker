# AnimalDirector — D-152 decorative animals near the local camera (every peer its own, never synced, no gameplay):
# crows / pigeons pecking on open ground and perched on the D-147 power lines, stray dogs and cats, squirrels. A
# fixed pool of slots (cap + wire_birds_max, x the graphics tier's "animals"), one MultiMeshInstance3D per kind (5
# draw calls at most), transforms and the shader's phase / mode written in place each frame - nothing allocated per
# frame. A spawn try every spawn_every_s puts a group of one kind on open ground (ray down: ground, not a roof) in a
# ring round the camera, or a few birds on a nearby wire. They peck / wander until the local player comes within
# spook_m or a gunshot goes off within scare_m (scare(), called from CombatWorld's shot effects on every peer): birds
# fly up and away and vanish after fly_s, the others run off and vanish once far. Past despawn_m they're freed.
# Decisions in AnimalRules; numbers in data/tuning/animals.json. Main adds it as "Animals" (group "animals").
# Depends on: AnimalRules, AnimalMesh, DataLoader, Graphics (setting "animals"), DayNight (night()), Player (group
# "players", is_local), world collision layer 1, the cells' "PowerLines" MultiMeshes.
class_name AnimalDirector
extends Node3D

const DATA_PATH := "res://data/tuning/animals.json"
const WORLD_MASK := 1
const BODY_SHADER := {"bird": [0.0, 0.05, 0.14], "dog": [0.36, 0.0, 0.0], "cat": [0.2, 0.0, 0.0], "squirrel": [0.07, 0.0, 0.0]}  # hip_y, wing_hinge_x, wing_y
enum { FREE, IDLE, FLEE, PERCH }

var t: Dictionary
var kinds: Array[String] = []
var active := 0
var _mm: Array[MultiMesh] = []
var _slots := 0
var _kind := PackedInt32Array()
var _state := PackedInt32Array()
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _timer := PackedFloat32Array()
var _ray_in := PackedFloat32Array()
var _tint: Array[Color] = []
var _rng := RandomNumberGenerator.new()
var _q := PhysicsRayQueryParameters3D.new()
var _spawn_in := 0.0
var _noise_at := Vector3.INF
var _noise_r := 0.0
var _mult := 1.0
var _cap := 0
var _wire_cap := 0
var _dn: Node
var _counts := PackedInt32Array()


func _ready() -> void:
	add_to_group("animals")
	t = DataLoader.load_json(DATA_PATH)
	_mult = float(Graphics.setting("animals", 1.0))
	if t.is_empty() or _mult <= 0.0:
		set_process(false)
		return
	_rng.randomize()
	_cap = maxi(1, roundi(float(t.cap) * _mult))
	_wire_cap = roundi(float(t.wire_birds_max) * _mult)
	_slots = _cap + _wire_cap
	for arr in [_kind, _state]:
		arr.resize(_slots)
	for arr in [_yaw, _phase, _timer, _ray_in]:
		arr.resize(_slots)
	_pos.resize(_slots)
	_vel.resize(_slots)
	_tint.resize(_slots)
	_state.fill(FREE)
	_q.collision_mask = WORLD_MASK
	for k: String in t.kinds:
		kinds.append(k)
		var body := str(t.kinds[k].body)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/animal.gdshader")
		var s: Array = BODY_SHADER[body]
		mat.set_shader_parameter("hip_y", float(s[0]))
		mat.set_shader_parameter("wing_hinge_x", float(s[1]))
		mat.set_shader_parameter("wing_y", float(s[2]))
		var mesh := AnimalMesh.build(body)
		mesh.surface_set_material(0, mat)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = _slots
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Animals_" + k
		mmi.multimesh = mm
		mmi.top_level = true
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if body != "squirrel" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_mm.append(mm)
	_counts.resize(kinds.size())


# A loud noise at `at` (gunshot): everything within `radius` (default scare_m) is spooked this frame.
func scare(at: Vector3, radius := -1.0) -> void:
	_noise_at = at
	_noise_r = float(t.get("scare_m", 40.0)) if radius < 0.0 else radius


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var me := _local_player()
	var threat: Vector3 = me.global_position if me else eye
	if _dn == null:
		_dn = get_tree().get_first_node_in_group("daynight")
	_spawn_in -= delta
	if _spawn_in <= 0.0:
		_spawn_in = float(t.spawn_every_s)
		_try_spawn(eye)
	var despawn := float(t.despawn_m)
	_counts.fill(0)
	for i in _slots:
		if _state[i] == FREE:
			continue
		var k: Dictionary = t.kinds[kinds[_kind[i]]]
		var p := _pos[i]
		if p.distance_to(eye) > despawn:
			_state[i] = FREE
			active -= 1
			continue
		match _state[i]:
			IDLE, PERCH:
				var nd := p.distance_to(_noise_at) if _noise_at != Vector3.INF else INF
				if AnimalRules.spooked(p.distance_to(threat), float(k.spook_m), nd, _noise_r):
					_flee(i, k, threat if p.distance_to(threat) < float(k.spook_m) else _noise_at)
				elif _state[i] == IDLE:
					_wander(i, k, delta)
				else:
					_phase[i] += delta * 2.0
			FLEE:
				_timer[i] -= delta
				if float(k.fly_mps) > 0.0:
					_vel[i] += Vector3.UP * delta * 1.5
					_pos[i] = p + _vel[i] * delta
					_phase[i] += delta * float(k.gait)
					if _timer[i] <= 0.0:
						_state[i] = FREE
						active -= 1
						continue
				else:
					_pos[i] = p + _vel[i] * delta
					_phase[i] += delta * _vel[i].length() * float(k.gait)
					_follow_ground(i, delta)
					if _timer[i] <= 0.0 and p.distance_to(eye) > 30.0:
						_state[i] = FREE
						active -= 1
						continue
		_draw(i, k)
	for j in _mm.size():
		_mm[j].visible_instance_count = _counts[j]
	_noise_at = Vector3.INF


func _draw(i: int, k: Dictionary) -> void:
	var j := _kind[i]
	var n := _counts[j]
	_counts[j] = n + 1
	var mode := 0.0
	if _state[i] == FLEE:
		mode = 1.0 if float(k.fly_mps) > 0.0 else 2.0
	elif _state[i] == IDLE and _vel[i].length_squared() > 0.001:
		mode = 2.0
	var s := float(k.scale)
	_mm[j].set_instance_transform(n, Transform3D(Basis(Vector3.UP, _yaw[i]).scaled(Vector3(s, s, s)), _pos[i]))
	_mm[j].set_instance_color(n, _tint[i])
	_mm[j].set_instance_custom_data(n, Color(fmod(_phase[i], TAU * 20.0), mode, 1.0, 0.0))


# Pecking about / ambling: short moves in a random direction every few seconds, standing still in between.
func _wander(i: int, k: Dictionary, delta: float) -> void:
	_timer[i] -= delta
	if _timer[i] <= 0.0:
		if _vel[i].length_squared() > 0.001 or _rng.randf() < 0.5:
			_vel[i] = Vector3.ZERO
			_timer[i] = _rng.randf_range(1.5, 5.0)
		else:
			var d := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
			_vel[i] = d * float(k.walk_mps)
			_yaw[i] = atan2(d.x, d.z)
			_timer[i] = _rng.randf_range(0.6, 2.5)
	if _vel[i].length_squared() > 0.001:
		_pos[i] += _vel[i] * delta
		_phase[i] += delta * float(k.walk_mps) * float(k.gait) * 3.0
		_follow_ground(i, delta)
	else:
		_phase[i] += delta * 3.0


func _flee(i: int, k: Dictionary, from: Vector3) -> void:
	_state[i] = FLEE
	if float(k.fly_mps) > 0.0:
		_vel[i] = AnimalRules.takeoff(_pos[i], from, float(k.fly_mps), _rng)
		_timer[i] = float(k.fly_s)
	else:
		_vel[i] = AnimalRules.flee_dir(_pos[i], from, _rng) * float(k.run_mps)
		_timer[i] = _rng.randf_range(3.0, 5.0)
	_yaw[i] = atan2(_vel[i].x, _vel[i].z)


# Keeps a walker on the ground (a ray every 0.25 s); a step up of more than 0.6 m is a wall - turn aside.
func _follow_ground(i: int, delta: float) -> void:
	_ray_in[i] -= delta
	if _ray_in[i] > 0.0:
		return
	_ray_in[i] = 0.25
	var p := _pos[i]
	var hit := _ray(p + Vector3.UP * 1.5, p + Vector3.DOWN * 2.0)
	if hit.is_empty():
		return
	var y: float = hit.position.y
	if y - p.y > 0.6:
		_vel[i] = _vel[i].rotated(Vector3.UP, PI * 0.5 if _rng.randf() < 0.5 else -PI * 0.5)
		_yaw[i] = atan2(_vel[i].x, _vel[i].z)
	else:
		_pos[i].y = y


func _try_spawn(eye: Vector3) -> void:
	var night: float = _dn.night() if _dn and _dn.has_method("night") else 0.0
	var wires := _rng.randf() < 0.35 and _wire_count() < _wire_cap
	var k := AnimalRules.pick_kind(t.kinds, night, float(t.day_max_night), wires, _rng)
	if k == "":
		return
	var kd: Dictionary = t.kinds[k]
	var n := _rng.randi_range(int(kd.flock[0]), int(kd.flock[1]))
	if wires:
		_spawn_on_wire(k, n, eye)
		return
	if active - _wire_count() + n > _cap:
		return
	var ring: Array = t.spawn_ring_m
	var a := _rng.randf() * TAU
	var c := eye + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(float(ring[0]), float(ring[1]))
	var hit := _ray(c + Vector3.UP * 60.0, c + Vector3.DOWN * 80.0)
	var bird := float(kd.fly_mps) > 0.0
	if hit.is_empty() or (hit.normal as Vector3).y < 0.85 or absf(hit.position.y - eye.y) > (12.0 if bird else 2.5):
		return  # a wall, a long way up / down, or (not a bird) up on a roof
	var probe := _ray(hit.position + Vector3.UP * 0.4, hit.position + Vector3.UP * 25.0)
	if not probe.is_empty():
		return  # under something (indoors, under a tree crown is fine but rare)
	for m in n:
		var off := Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-2.5, 2.5))
		_take(k, hit.position + off, IDLE)


func _spawn_on_wire(k: String, n: int, eye: Vector3) -> void:
	var reach := float(t.wire_reach_m)
	for cell: Node in _cells():
		var lines := cell.get_node_or_null("PowerLines") as MultiMeshInstance3D
		if lines == null or lines.global_position.distance_to(eye) > reach * 3.0:
			continue
		var mm := lines.multimesh
		if mm.instance_count == 0 or not MeshPlaces.known(mm):
			continue
		var found := false
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		var cd := Color()
		for tries in 8:  # a few random spans of this cell: one near enough, not fallen
			var j := _rng.randi_range(0, mm.instance_count - 1)
			cd = MeshPlaces.custom(mm, j)
			var xf := lines.global_transform * MeshPlaces.at(mm, j)
			var wire_z := (float(_rng.randi_range(0, 2)) - 1.0) * 0.7
			a = xf * Vector3(0.0, 0.0, wire_z)
			b = xf * Vector3(1.0, 0.0, wire_z)
			if cd.g < 0.5 and a.lerp(b, 0.5).distance_to(eye) < reach:
				found = true
				break
		if not found:
			continue
		var t0 := _rng.randf_range(0.2, 0.6)
		var yaw := atan2((b - a).x, (b - a).z) + PI * 0.5 * (1.0 if _rng.randf() < 0.5 else -1.0)
		for m in mini(n, _wire_cap - _wire_count()):
			var tt := clampf(t0 + m * 0.03, 0.05, 0.95)
			var i := _take(k, AnimalRules.wire_point(a, b, cd.r * 10.0, tt) + Vector3.DOWN * 0.01, PERCH)
			if i >= 0:
				_yaw[i] = yaw
		return


func _take(k: String, at: Vector3, state: int) -> int:
	for i in _slots:
		if _state[i] == FREE:
			_state[i] = state
			_kind[i] = kinds.find(k)
			_pos[i] = at
			_vel[i] = Vector3.ZERO
			_yaw[i] = _rng.randf() * TAU
			_phase[i] = _rng.randf() * TAU
			_timer[i] = _rng.randf_range(0.5, 3.0)
			_ray_in[i] = _rng.randf() * 0.25
			var cols: Array = t.kinds[k].colors
			var c: Array = cols[_rng.randi_range(0, cols.size() - 1)]
			var tr: Array = t.tint_range
			var b := _rng.randf_range(float(tr[0]), float(tr[1]))
			_tint[i] = Color(float(c[0]) * b, float(c[1]) * b, float(c[2]) * b)
			active += 1
			return i
	return -1


func _wire_count() -> int:
	var n := 0
	for i in _slots:
		if _state[i] == PERCH:
			n += 1
	return n


func _cells() -> Array:
	var streamer := get_tree().get_first_node_in_group("world_streamer")
	if streamer == null or not "near_loaded" in streamer:
		return []
	return streamer.near_loaded.values()


func _local_player() -> Node3D:
	for p in get_tree().get_nodes_in_group("players"):
		if p.get("is_local"):
			return p as Node3D
	return null


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	_q.from = from
	_q.to = to
	return get_world_3d().direct_space_state.intersect_ray(_q)
