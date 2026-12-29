# MaskLooks - D-227 what one sees of the fight with Old Flux: a welding hood on his head that he drops and lifts, the rod in his fist, the arc (a hard blue light, sparks, a white core),
# the lamp on the diesel set, the buzz. Every peer, presentation only; the fight decides. "Reduce flashing lights" (FlashSetting): the arc burns steady and dim.
# Depends on: MaskFight, GymLook (materials, small meshes), FlashSetting, Sfx.
class_name MaskLooks
extends Node3D

const FAR := 70.0
const UP_DEG := -82.0

var f: MaskFight
var _hinge: Node3D
var _worn: Array[Node] = []
var _dressed: Node3D
var _light: OmniLight3D
var _core: MeshInstance3D
var _sparks: CPUParticles3D
var _lamp: OmniLight3D
var _buzz := 0.0
var _open := 0.0
static var _mask_mesh: ArrayMesh
static var _strap_mesh: ArrayMesh


func setup(fight: MaskFight) -> void:
	f = fight
	f.changed.connect(_on_changed)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.5, 0.12)
	_lamp.omni_range = 5.0
	_lamp.light_energy = 0.9
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 35.0
	_lamp.position = Vector3(f.t.engine.lamp[0], f.t.engine.lamp[1], f.t.engine.lamp[2])
	add_child(_lamp)


func _on_changed() -> void:
	_lamp.visible = not f.stalled() and not f.over
	if f.boss != _dressed:
		for n in _worn:
			if is_instance_valid(n):
				n.queue_free()
		_worn.clear()
		_hinge = null
		_dressed = f.boss
	if f.boss and f.step == MaskFightRules.Step.WINDUP:
		Sfx.play_at("laser_charge", f.boss.global_position + Vector3.UP, 0.55, -4.0)
	if f.boss and f.step == MaskFightRules.Step.LOOK:
		Sfx.play_at("revolver_open", f.boss.global_position + Vector3.UP * 1.8, 0.6, -6.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or f.boss == null or cam.global_position.distance_to(f.boss.global_position) > FAR:
		if _light:
			_burning(false)
		return
	if _hinge == null or not is_instance_valid(_hinge):
		_dress(f.boss)
	if _hinge and is_instance_valid(_hinge):
		_open = move_toward(_open, 1.0 if f.step == MaskFightRules.Step.LOOK else 0.0, delta * 3.2)
		_hinge.rotation.x = deg_to_rad(UP_DEG) * smoothstep(0.0, 1.0, _open)
	var on: bool = f.step == MaskFightRules.Step.BURN and not f.boss.health.is_dead()
	if on or _light:
		_burning(on)
	if on:
		_arc(delta)


# The hood on a hinge at his ears, the band round the skull. Head bones of all bodies end in "Head" / "head".
func _dress(body: Node3D) -> void:
	var skel: Skeleton3D = null
	for s: Node in body.find_children("*", "Skeleton3D", true, false):
		if not s.is_queued_for_deletion():
			skel = s
	if skel == null:
		return
	var bone := -1
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).to_lower().ends_with("head"):
			bone = i
			break
	if bone < 0:
		return
	var a := BoneAttachment3D.new()
	skel.add_child(a)
	a.bone_idx = bone
	var k := 1.0 / maxf(skel.global_basis.get_scale().x, 0.0001)
	var rest := skel.get_bone_global_rest(bone).basis.orthonormalized().inverse()
	# in the skeleton's own rest frame the face looks to +z (all bodies are turned by yaw_offset_deg 180)
	var root := Node3D.new()
	root.transform = Transform3D(rest.scaled(Vector3.ONE * k), rest * Vector3(0, 0.10, 0.012) * k)
	a.add_child(root)
	if _mask_mesh == null:
		_make_meshes()
	var strap := MeshInstance3D.new()
	strap.mesh = _strap_mesh
	root.add_child(strap)
	_hinge = Node3D.new()
	_hinge.position = Vector3(0, 0.03, 0)
	root.add_child(_hinge)
	var m := MeshInstance3D.new()
	m.mesh = _mask_mesh
	_hinge.add_child(m)
	_worn.append(a)


static func _make_meshes() -> void:
	var skin := GymLook.mat("w_metal", Color(0.16, 0.15, 0.14), 1.2, 0.7, 0.3, true)
	var glass := GymLook.mat("", Color(0.02, 0.07, 0.04), 1.0, 0.08, 0.2)
	var trim := GymLook.mat("", Color(0.42, 0.40, 0.36), 1.0, 0.45, 0.7)
	var paint := GymLook.mat("", Color(0.62, 0.44, 0.06), 1.0, 0.7)
	# a bent shell in nine flat strips from behind one ear to the other, longer at the chin, close to the cheeks
	var p := GymLook.Parts.new()
	for i in 9:
		var u := deg_to_rad(-104.0 + 26.0 * i)
		var side := clampf((absf(i - 4.0) - 2.0) * 0.5, 0.0, 1.0)  # the strips past the cheeks are short
		var at := Vector3(sin(u) * 0.131, -0.045 + 0.055 * side * side, cos(u) * 0.150)
		p.box(at, Vector3(0.072, (0.30 - 0.021 * absf(i - 4.0)) * (1.0 - 0.45 * side * side), 0.007), skin, Vector3(0, rad_to_deg(u), 0))
		p.box(Vector3(sin(u) * 0.114, 0.115, cos(u) * 0.131), Vector3(0.070, 0.055, 0.007), skin, Vector3(-38, rad_to_deg(u), 0))
		if i in range(1, 8):
			p.box(Vector3(sin(u) * 0.111, -0.205 + 0.03 * side, cos(u) * 0.131), Vector3(0.060, 0.05, 0.007), skin, Vector3(34, rad_to_deg(u), 0))
	p.box(Vector3(0, 0.02, 0.163), Vector3(0.128, 0.072, 0.022), trim)
	p.box(Vector3(0, 0.02, 0.175), Vector3(0.108, 0.052, 0.006), glass)
	p.box(Vector3(0.0, -0.085, 0.1575), Vector3(0.10, 0.012, 0.003), paint)
	p.box(Vector3(0.0, -0.110, 0.1575), Vector3(0.06, 0.012, 0.003), paint)
	_mask_mesh = p.mesh()
	var q := GymLook.Parts.new()
	for i in 10:
		var u := TAU * i / 10.0
		q.box(Vector3(sin(u) * 0.112, 0.045, cos(u) * 0.128), Vector3(0.076, 0.022, 0.006), trim, Vector3(0, rad_to_deg(u), 0))
	for s: float in [-1.0, 1.0]:
		q.tube(Vector3(s * 0.118, 0.03, 0.0), Vector3(s * 0.141, 0.03, 0.0), 0.022, trim, 10)
	_strap_mesh = q.mesh()


# --- the arc ------------------------------------------------------------------------------------------------------------

func _burning(on: bool) -> void:
	if _light == null:
		if not on:
			return
		_light = OmniLight3D.new()
		_light.light_color = Color(0.62, 0.78, 1.0)
		_light.omni_range = 26.0
		_light.shadow_enabled = false
		add_child(_light)
		_core = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.07
		s.height = 0.14
		s.radial_segments = 10
		s.rings = 5
		_core.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.92, 0.97, 1.0)
		_core.material_override = m
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_core)
		_sparks = CPUParticles3D.new()
		_sparks.amount = 60
		_sparks.lifetime = 0.8
		_sparks.direction = Vector3(0, 1, 0)
		_sparks.spread = 70.0
		_sparks.initial_velocity_min = 2.0
		_sparks.initial_velocity_max = 6.0
		_sparks.gravity = Vector3(0, -9.8, 0)
		_sparks.scale_amount_min = 0.5
		_sparks.scale_amount_max = 1.2
		var b := BoxMesh.new()
		b.size = Vector3(0.018, 0.018, 0.05)
		b.material = m.duplicate()
		(b.material as StandardMaterial3D).albedo_color = Color(1.0, 0.72, 0.30)
		_sparks.mesh = b
		add_child(_sparks)
	_light.visible = on
	_core.visible = on
	_sparks.emitting = on


func _arc(delta: float) -> void:
	var at := f.arc_at()
	_light.global_position = at + Vector3.UP * 0.25
	_core.global_position = at
	_sparks.global_position = at
	var calm := FlashSetting.reduced()
	_light.light_energy = 2.2 if calm else randf_range(5.0, 9.0)
	_core.scale = Vector3.ONE * (1.0 if calm else randf_range(0.7, 1.7))
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = 0.42
		Sfx.play_at("breaker_buzz", at, 1.25, -2.0)
