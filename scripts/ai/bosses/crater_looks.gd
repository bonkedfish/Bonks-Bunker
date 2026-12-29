# CraterLooks - D-224 C: what every peer sees and hears of The Yield's fight, from CraterFight's state and signals: warnings on the ground before a blow lands (laid
# over the uneven floor), the ground breaking open, boulders in the air, the wave from the pool, crystals growing out of him, sounds, the shaking. Decides
# nothing. Everything is made once when a camera first comes near and is off while nobody fights. The boulder and the crystals are meshes of the landmark's own scene
# (nodes "ThrownRock", "Crystals"). Depends on: CraterFight, CraterFightRules, CraterPlace, ZombieLook, Sfx, shaders/fight_tell.gdshader.
class_name CraterLooks
extends Node3D

const TELL := preload("res://shaders/fight_tell.gdshader")
const TELLS := 14
const ROCKS := 3
const BURSTS := 10
const GRID := 12
const RED := Color(1.0, 0.16, 0.04)
const GREEN := Color(0.55, 1.0, 0.12)

var f: CraterFight
var _tells: Array = []        # [MeshInstance3D, ShaderMaterial, age, seconds]
var _rocks: Array = []        # [MeshInstance3D, from, to, seconds, age]
var _bursts: Array[GPUParticles3D] = []
var _next_burst := 0
var _ring: MeshInstance3D
var _wave_at := -INF          # seconds until (< 0: since) the wave breaks loose; -INF = none
var _held: MeshInstance3D
var _held_left := 0.0
var _flash: OmniLight3D
var _worn: Array = []         # [BoneAttachment3D, ...] on the body that is him now
var _on: Node3D               # that body
var _due: Array = []          # [seconds left, points] eruptions
var _made := false
var _stars_left := 0.0


func setup(fight: CraterFight) -> void:
	f = fight
	f.effect.connect(_on_effect)
	f.spots.connect(_on_spots)
	f.stage_changed.connect(_dress)
	set_process(false)


func _near() -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(global_position) < float(f.t.looks.active_m)


func _make() -> void:
	if _made:
		return
	_made = true
	for i in TELLS:
		var m := ShaderMaterial.new()
		m.shader = TELL
		_tells.append([_mesh(null, m), m, 0.0, 0.0])
	for i in ROCKS:
		_rocks.append([_mesh(null, null), Vector3.ZERO, Vector3.ZERO, 0.0, 0.0])
	_held = _mesh(null, null)
	for i in BURSTS:
		_bursts.append(_fountain())
	_ring = _mesh(_ring_mesh(), _glow())
	_flash = OmniLight3D.new()
	_flash.light_color = Color(0.55, 1.0, 0.25)
	_flash.omni_range = 26.0
	_flash.light_energy = 0.0
	_flash.visible = false
	add_child(_flash)


func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


static func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	return m


# The wave: a low wall of light, radius 1, bright at the ground, two folds.
static func _ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.86, 0.0, 0.0], [0.97, 0.10, 0.25], [1.0, 0.35, 0.85], [1.0, 1.4, 0.45], [0.985, 3.4, 0.0]]   # share of the radius, height, light
	for i in 72:
		for k in rows.size() - 1:
			for c: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var a := TAU * int(c[0]) / 72.0
				var r: Array = rows[c[1]]
				var v := float(r[2]) * (0.75 + 0.25 * sin(a * 11.0))
				st.set_color(Color(0.42 * v, v, 0.16 * v, 1.0))
				st.add_vertex(Vector3(cos(a) * float(r[0]), float(r[1]) * (0.8 + 0.35 * sin(a * 7.0 + 1.0)), sin(a) * float(r[0])))
	return st.commit()


func _fountain() -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.1
	pm.direction = Vector3.UP
	pm.spread = 16.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 17.0
	pm.gravity = Vector3(0, -17.0, 0)
	pm.scale_min = 0.35
	pm.scale_max = 1.25
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 1.0, 0.35, 0.95))
	g.set_color(1, Color(0.2, 0.55, 0.08, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var p := GPUParticles3D.new()
	p.amount = 30
	p.lifetime = 1.5
	p.one_shot = true
	p.explosiveness = 0.86
	p.emitting = false
	p.process_material = pm
	p.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 14, 12))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.5
	var m := StandardMaterial3D.new()   # as CraterPlace's sparks
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = CraterPlace._puff()
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	return p


# --- him -----------------------------------------------------------------------------------------------------------

# Crystals of fused sand on his back, shoulder and head, and a stronger glow with every phase; off again when the pooled body is somebody else.
func _dress() -> void:
	if f.boss != _on:
		for a: Variant in _worn:
			if is_instance_valid(a):
				(a as Node).queue_free()
		_worn.clear()
		_on = f.boss
	if _on == null:
		return
	var phase := clampi({CraterFight.S.GERMINATION: 1, CraterFight.S.ROOTING: 1, CraterFight.S.HARVEST: 2, CraterFight.S.RISING: 2}.get(f.stage, 0), 0, 2)
	ZombieLook.glow(_on._look, float(f.t.looks.glow[phase]))
	if _worn.is_empty():
		dress_body(_on.body)


func dress_body(body: Node3D) -> void:
	var proto := get_node_or_null("../../Crystals") as MeshInstance3D
	if proto == null or proto.mesh == null:
		return
	var skel: Skeleton3D = null
	for s: Node in body.find_children("*", "Skeleton3D", true, false):
		if not s.is_queued_for_deletion():
			skel = s
	if skel == null:
		return
	for w: Array in [["Spine2", 1.0, Vector3(-0.35, 0.12, -0.55), Vector3(-0.9, 0.0, 0.15)], ["Spine1", 0.8, Vector3(0.2, 0.05, -0.6), Vector3(-1.25, 0.3, -0.2)], ["RightShoulder", 0.85, Vector3(0.0, 0.3, 0.0), Vector3(0.1, 0.8, 0.3)],
			["Head", 0.5, Vector3(0.05, 0.35, -0.1), Vector3(-0.3, 0.2, 0.25)], ["LeftForeArm", 0.55, Vector3(0.0, 0.1, 0.0), Vector3(0.2, 1.9, 0.8)]]:
		var bone := -1
		for i in skel.get_bone_count():
			if skel.get_bone_name(i).ends_with(str(w[0])):
				bone = i
				break
		if bone < 0:
			continue
		var a := BoneAttachment3D.new()
		skel.add_child(a)
		a.bone_idx = bone
		var mi := MeshInstance3D.new()
		mi.mesh = proto.mesh
		mi.material_override = proto.material_override
		a.add_child(mi)
		# metres as he stands: undo the skeleton's own scale, keep the body's
		var k := 1.0 / maxf(skel.global_basis.get_scale().x, 0.0001)
		var up := skel.get_bone_global_rest(bone).basis.orthonormalized().inverse()
		mi.transform = Transform3D((up * Basis.from_euler(w[3])).scaled(Vector3.ONE * k * float(w[1])), up * (w[2] as Vector3) * k * 0.9)
		_worn.append(a)
	_ember(skel, "Spine2", Vector3(0.0, -0.05, 0.42), 1.5, true)
	_ember(skel, "Head", Vector3(0.0, 0.02, 0.34), 0.6, false)


# The one light he has comes from inside: a glow in the chest that shines on his own arms and the ground, and one in the maw.
func _ember(skel: Skeleton3D, bone_name: String, at: Vector3, size: float, shines: bool) -> void:
	for i in skel.get_bone_count():
		if not skel.get_bone_name(i).ends_with(bone_name):
			continue
		var a := BoneAttachment3D.new()
		skel.add_child(a)
		a.bone_idx = i
		var k := 1.0 / maxf(skel.global_basis.get_scale().x, 0.0001)
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size
		var m := _glow()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_color = Color(0.42, 1.0, 0.16)
		m.albedo_texture = CraterPlace._spark()
		q.material = m
		var mi := _mesh_on(a, q)
		mi.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), skel.get_bone_global_rest(i).basis.orthonormalized().inverse() * at * k)
		if shines:
			var l := OmniLight3D.new()
			l.light_color = Color(0.5, 1.0, 0.25)
			l.light_energy = 2.2
			l.omni_range = 7.0
			l.distance_fade_enabled = true
			l.distance_fade_begin = 60.0
			l.distance_fade_length = 15.0
			mi.add_child(l)
		_worn.append(a)
		return


static func _mesh_on(parent: Node3D, m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# --- warnings ------------------------------------------------------------------------------------------------------

func _tell(kind: float, at: Vector3, yaw: float, size: Vector2, seconds: float, tint: Color, half_arc := 1.05) -> void:
	var pick: Array = _tells[0]
	for e: Array in _tells:
		if not (e[0] as MeshInstance3D).visible:
			pick = e
			break
		if float(e[2]) / maxf(float(e[3]), 0.01) > float(pick[2]) / maxf(float(pick[3]), 0.01):
			pick = e
	var mi: MeshInstance3D = pick[0]
	mi.mesh = _laid(at, yaw, size)
	mi.position = Vector3.ZERO
	mi.visible = true
	var m: ShaderMaterial = pick[1]
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("half_arc", half_arc)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("fade", 0.0)
	pick[2] = 0.0
	pick[3] = seconds
	set_process(true)


# A sheet laid over the uneven ground, UV as a plane's.
func _laid(at: Vector3, yaw: float, size: Vector2) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var b := Basis(Vector3.UP, yaw)
	for i in GRID + 1:
		for j in GRID + 1:
			var u := Vector2(float(j) / GRID, float(i) / GRID)
			var p := at + b * Vector3((u.x * 2.0 - 1.0) * size.x, 0.0, (u.y * 2.0 - 1.0) * size.y)
			v.append(Vector3(p.x, f.ground(Vector2(p.x, p.z)) + 0.12, p.z))
			uv.append(u)
	for i in GRID:
		for j in GRID:
			var a := i * (GRID + 1) + j
			idx.append_array([a, a + 1, a + GRID + 2, a, a + GRID + 2, a + GRID + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _shake(at: Vector3, power: float, reach: float) -> void:
	var dread := get_tree().get_first_node_in_group("dread")
	var cam := get_viewport().get_camera_3d()
	if dread and cam:
		dread.add_trauma(power * clampf(1.0 - cam.global_position.distance_to(at) / reach, 0.0, 1.0))


func _on_spots(points: PackedVector2Array, seconds: float) -> void:
	if not _near():
		return
	_make()
	for p in points:
		_tell(2.0, Vector3(p.x, 0, p.y), 0.0, Vector2.ONE * float(f.t.erupt.radius), seconds, GREEN)
	_due.append([seconds, points])
	Sfx.play_at("crater_boil", global_transform * f.spot(points[0]), 1.0)


func _on_effect(kind: String, a: Vector3, b: Vector3, seconds: float, who: int) -> void:
	var place := get_tree().get_first_node_in_group("crater_place")
	if kind == "calm" or kind == "over":
		_wave_at = -INF
		_held_left = 0.0
		_due.clear()
		if place:
			place.set_boil(0.0)
		if kind == "over":
			Sfx.play_at("yield_roar", global_transform * f.spot(Vector2.ZERO, 3.0), 0.55)
		return
	if not _near():
		return
	_make()
	set_process(true)
	var at := global_transform * a
	match kind:
		"swing":
			_tell(0.0, a, atan2(-b.x, -b.z), Vector2.ONE * Vector2(b.x, b.z).length(), seconds, RED, deg_to_rad(float(f.t.arc_deg)) * 0.5)
			_strike(["slam"], seconds)
			Sfx.play_at("zombie_attack", at + Vector3.UP * 4.0, 0.45, 4.0)
		"slam":
			_tell(2.0, a, 0.0, Vector2.ONE * b.x, seconds, RED)
			_strike(["slam"], seconds)
			Sfx.play_at("yield_roar", at + Vector3.UP * 4.0, 1.25, -4.0)
		"blow":
			Sfx.play_at("fists_hit" if who > 0 else "zombie_swipe", at + Vector3.UP * 1.5, 0.6, 4.0)
		"slammed":
			Sfx.play_at("boulder_land", at, 0.75, 2.0)
			_burst(a, 0.55)
			_shake(at, 0.7, 45.0)
		"lift":
			_held_left = seconds
			Sfx.play_at("yield_roar", at + Vector3.UP * 4.0, 1.5, -8.0)
		"throw":
			_held_left = 0.0
			for r: Array in _rocks:
				if not (r[0] as MeshInstance3D).visible:
					_look_like_rock(r[0], 1.0)
					r[1] = a
					r[2] = b
					r[3] = seconds
					r[4] = 0.0
					break
			_tell(2.0, b, 0.0, Vector2.ONE * float(f.t.throw.radius), seconds, RED)
			Sfx.play_at("ball_throw", at, 0.5, 4.0)
			_strike(["slam"], 0.15)
		"charge":
			var way := Vector2(b.x - a.x, b.z - a.z)
			_tell(1.0, (a + b) * 0.5, atan2(way.x, way.y), Vector2(float(f.t.charge.half_width), way.length() * 0.5), seconds + way.length() / float(f.t.charge.speed), RED)
			Sfx.play_at("yield_roar", at + Vector3.UP * 4.0, 1.1)
		"crash":
			_stars_left = seconds
			Sfx.play_at("boulder_land", at, 0.9, 4.0)
			_shake(at, 0.8, 50.0)
			_burst(a, 0.4)
		"roar":
			Sfx.play_at("yield_roar", at + Vector3.UP * 4.0, 0.9, 3.0)
			_shake(at, 0.5, 80.0)
			if place:
				place.set_boil(0.6)
		"call":
			Sfx.play_at("yield_roar", global_transform * f.spot(Vector2.ZERO, 3.0), 0.7, 0.0)
		"wave":
			_wave_at = seconds
			Sfx.play_at("crater_wave_warn", global_transform * f.spot(Vector2.ZERO, 2.0))
			if place:
				place.set_boil(1.0)


# The blow of his body comes when the host lets it land (ZombieFight); a body without that clip plays its attack.
func _strike(only: Array, windup: float) -> void:
	if f.boss == null:
		return
	var body: CharacterAnimator = f.boss.body
	if body.fight and body.fight.has(str(only[0])):
		body.fight.start(str(only[0]), windup)
	else:
		body.one_shot("attack", windup + 0.4)


func _look_like_rock(mi: MeshInstance3D, size: float) -> void:
	var proto := get_node_or_null("../../ThrownRock") as MeshInstance3D
	if proto == null or proto.mesh == null:
		return
	mi.mesh = proto.mesh
	mi.material_override = proto.material_override
	mi.scale = Vector3.ONE * size
	mi.visible = true


func _burst(at: Vector3, size: float) -> void:
	var p := _bursts[_next_burst]
	_next_burst = (_next_burst + 1) % BURSTS
	p.position = Vector3(at.x, f.ground(Vector2(at.x, at.z)), at.z)
	p.scale = Vector3.ONE * size
	p.restart()
	p.emitting = true


# --- per frame, only while something is going on -------------------------------------------------------------------

func _process(delta: float) -> void:
	var busy := false
	for e: Array in _tells:
		var mi: MeshInstance3D = e[0]
		if not mi.visible:
			continue
		busy = true
		e[2] = float(e[2]) + delta
		var k := float(e[2]) / maxf(float(e[3]), 0.01)
		(e[1] as ShaderMaterial).set_shader_parameter("progress", clampf(k, 0.0, 1.0))
		(e[1] as ShaderMaterial).set_shader_parameter("fade", smoothstep(0.0, 0.1, float(e[2])) * (1.0 - smoothstep(1.0, 1.2, k)))
		mi.visible = k < 1.2
	for r: Array in _rocks:
		var mi: MeshInstance3D = r[0]
		if not mi.visible:
			continue
		busy = true
		r[4] = float(r[4]) + delta
		mi.position = CraterFightRules.boulder_at(r[1], r[2], minf(float(r[4]) / float(r[3]), 1.0))
		mi.rotation += Vector3(3.1, 1.3, 2.2) * delta
		if float(r[4]) >= float(r[3]):
			mi.visible = false
			var at := global_transform * (r[2] as Vector3)
			Sfx.play_at("boulder_land", at)
			_shake(at, 0.6, 40.0)
			_burst(r[2], 0.7)
	for i in range(_due.size() - 1, -1, -1):
		busy = true
		_due[i][0] = float(_due[i][0]) - delta
		if float(_due[i][0]) <= 0.0:
			var mid := Vector2.ZERO
			for p: Vector2 in _due[i][1]:
				_burst(Vector3(p.x, 0, p.y), 1.0)
				mid += p / (_due[i][1] as PackedVector2Array).size()
			var at := global_transform * f.spot(mid, 2.0)
			_light(at, 5.0)
			Sfx.play_at("crater_burst", global_transform * f.spot((_due[i][1] as PackedVector2Array)[0], 1.0))
			_shake(at, 0.35, 60.0)
			_due.remove_at(i)
	busy = _wave(delta) or busy
	_held_left = maxf(_held_left - delta, 0.0)
	if _held_left > 0.0 and f.boss:
		busy = true
		if not _held.visible:
			_look_like_rock(_held, 1.0)
		var top: float = f.boss._height
		_held.global_position = f.boss.global_position + f.boss.global_basis * Vector3(0.3, top + 0.4, -0.6)
	elif _held.visible:
		_held.visible = false
	if _flash.visible:
		busy = true
		_flash.light_energy = move_toward(_flash.light_energy, 0.0, delta * 9.0)
		_flash.visible = _flash.light_energy > 0.0
	if not busy:
		set_process(false)


func _light(at: Vector3, power: float) -> void:
	_flash.global_position = at
	_flash.light_energy = power
	_flash.visible = true


# True while there is a wave to draw.
func _wave(delta: float) -> bool:
	if _wave_at == -INF:
		return false
	var before := _wave_at
	_wave_at -= delta
	if _wave_at >= 0.0:
		return true
	if before >= 0.0:
		_ring.visible = true
		Sfx.play_at("crater_wave", global_transform * f.spot(Vector2.ZERO, 2.0))
		_light(global_transform * f.spot(Vector2.ZERO, 6.0), 8.0)
		_shake(global_position + Vector3(0, -25, 0), 0.75, 90.0)
	var r := CraterFightRules.wave_r(-_wave_at, f.t.wave)
	var k := r / float(f.t.wave.to_r)
	_ring.position = Vector3(0, float(f.arena.floor_y) - 0.3 + 1.1 * smoothstep(0.6, 1.0, k), 0)
	_ring.scale = Vector3(r, 1.0 - 0.45 * k, r)
	_ring.transparency = smoothstep(0.75, 1.05, k)
	if r > float(f.t.wave.to_r) * 1.05:
		_ring.visible = false
		_wave_at = -INF
		var place := get_tree().get_first_node_in_group("crater_place")
		if place:
			place.set_boil(0.35 if f.stage == CraterFight.S.HARVEST else 0.0)
	return true
