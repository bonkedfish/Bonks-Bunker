# RailFx - D-219 the look of a railgun shot on every peer: the beam (shaders/rail_beam), a blue flash at the muzzle, sparks and a hole on
# both sides of every wall it went through. A few of each, made once and reused; nothing is allocated per shot. Presentation only.
# Depends on: BulletHoles, PlantReactor (if there), shaders/rail_beam.gdshader. RailFx.of(tree) makes it on first use.
class_name RailFx
extends Node3D

const BEAMS := 3
const SPARKS := 6
const BEAM_S := 0.75
const FLASH_S := 0.12
const PLANTS := "res://scripts/world/plant_reactor.gd"

static var _plants: GDScript

var _beam: Array[MeshInstance3D] = []
var _left := PackedFloat32Array()
var _light: Array[OmniLight3D] = []
var _spark: Array[CPUParticles3D] = []
var _next := 0
var _next_spark := 0


static func of(tree: SceneTree) -> RailFx:
	var fx := tree.get_first_node_in_group("rail_fx") as RailFx
	if fx == null and tree.current_scene:
		fx = RailFx.new()
		fx.name = "RailFx"
		tree.current_scene.add_child(fx)
	return fx


func _ready() -> void:
	add_to_group("rail_fx")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/rail_beam.gdshader")
	var strip := _strip(24)
	strip.surface_set_material(0, mat)
	_left.resize(BEAMS)
	for i in BEAMS:
		var m := MeshInstance3D.new()
		m.mesh = strip
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_beam.append(m)
		var l := OmniLight3D.new()
		l.light_color = Color(0.55, 0.8, 1.0)
		l.light_energy = 6.0
		l.omni_range = 11.0
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_light.append(l)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.82, 0.55)
	glow.vertex_color_use_as_albedo = true
	var bit := BoxMesh.new()
	bit.size = Vector3(0.008, 0.008, 0.05)
	bit.material = glow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.9, 0.97, 1.0))
	fade.set_color(1, Color(0.5, 0.12, 0.02))
	for i in SPARKS:
		var p := CPUParticles3D.new()
		p.mesh = bit
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 22
		p.lifetime = 0.55
		p.spread = 48.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 9.0
		p.gravity = Vector3(0, -9.0, 0)
		p.color_ramp = fade
		p.particle_flag_align_y = false
		p.local_coords = false
		p.direction = Vector3.FORWARD
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_spark.append(p)
	set_process(false)


# marks = [place, normal, ...] as PierceRay gives them.
func shot(from: Vector3, to: Vector3, marks: PackedVector3Array) -> void:
	var span := to - from
	var length := span.length()
	if length < 0.1:
		return
	var i := _next
	_next = (_next + 1) % BEAMS
	var up := Vector3.FORWARD if absf(span.y / length) > 0.99 else Vector3.UP
	_beam[i].global_transform = Transform3D(Basis.looking_at(span / length, up) * Basis.from_scale(Vector3(1.0, 1.0, length)), from)
	_beam[i].set_instance_shader_parameter("span", length)
	_beam[i].set_instance_shader_parameter("age", 0.0)
	_beam[i].visible = true
	_light[i].global_position = from
	_light[i].visible = true
	_left[i] = BEAM_S
	if _plants == null and ResourceLoader.exists(PLANTS):
		_plants = load(PLANTS)
	if _plants:
		_plants.shot(from, to)  # D-219 corn snaps, leaves fly
	var holes := BulletHoles.of(get_tree())
	for k in range(0, marks.size() - 1, 2):
		if holes:
			holes.add(marks[k], marks[k + 1])
		var p := _spark[_next_spark]
		_next_spark = (_next_spark + 1) % SPARKS
		var n := marks[k + 1]
		p.global_transform = Transform3D(Basis.looking_at(n, Vector3.FORWARD if absf(n.y) > 0.99 else Vector3.UP), marks[k] + n * 0.02)
		p.restart()
	set_process(true)


func beams_shown() -> int:
	var n := 0
	for b in _beam:
		n += int(b.visible)
	return n


func _process(delta: float) -> void:
	var any := false
	for i in BEAMS:
		if _left[i] <= 0.0:
			continue
		any = true
		_left[i] -= delta
		_light[i].light_energy = 6.0 * clampf((_left[i] - BEAM_S + FLASH_S) / FLASH_S, 0.0, 1.0)
		_beam[i].set_instance_shader_parameter("age", clampf(1.0 - _left[i] / BEAM_S, 0.0, 1.0))
		if _left[i] <= 0.0:
			_beam[i].visible = false
			_light[i].visible = false
	if not any:
		set_process(false)


# A strip from z 0 to -1 of no width yet (the shader spreads it towards the camera), cut into steps so that it can bend with the view.
static func _strip(steps: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps + 1:
		var f := pow(float(i) / steps, 2.0)  # finer near the gun
		for e in 2:
			st.set_uv(Vector2(float(e), f))
			st.add_vertex(Vector3(0.0, 0.0, -f))
	for i in steps:
		for k: int in [0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + k)
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 1))
	return m
