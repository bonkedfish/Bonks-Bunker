# ClubNotes - D-216 banknotes thrown at the stage: one MultiMesh of paper slips that arc, flutter down and lie there for a while.
# Looks only (nobody can pick them up). throw(from, to) in the club's local space. Depends on: nothing.
class_name ClubNotes
extends MultiMeshInstance3D

const N := 48
const LIE_S := 24.0

var _pos: PackedVector3Array = []
var _vel: PackedVector3Array = []
var _spin: PackedFloat32Array = []
var _age: PackedFloat32Array = []     # < 0 = unused
var _floor: PackedFloat32Array = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.156, 0.066)
	q.orientation = PlaneMesh.FACE_Y
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = q
	multimesh.instance_count = N
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.5, 0.36)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-6, 0, -4), Vector3(12, 4, 13))
	for i in N:
		_pos.append(Vector3(0, -50, 0))
		_vel.append(Vector3.ZERO)
		_spin.append(0.0)
		_age.append(-1.0)
		_floor.append(0.0)
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -50, 0)))


func throw(from: Vector3, to: Vector3, n := 5) -> void:
	for k in n:
		var i := _next
		_next = (_next + 1) % N
		var t := _rng.randf_range(0.7, 1.0)
		var goal := to + Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6))
		_pos[i] = from
		_vel[i] = (goal - from) / t + Vector3.UP * _rng.randf_range(1.6, 2.8)
		_spin[i] = _rng.randf_range(4.0, 11.0)
		_age[i] = 0.0
		_floor[i] = to.y + 0.008 + k * 0.001


func tick(delta: float) -> void:
	for i in N:
		var a := _age[i]
		if a < 0.0:
			continue
		a += delta
		_age[i] = a
		if a > LIE_S:
			_age[i] = -1.0
			multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -50, 0)))
			continue
		if _pos[i].y <= _floor[i] and a > 0.2:
			continue  # lies there
		var v := _vel[i]
		v += Vector3.DOWN * 4.0 * delta
		v *= 1.0 - minf(1.0, delta * (1.2 if v.y > -0.6 else 4.5))  # paper: it stalls and rocks
		_vel[i] = v
		_pos[i] += (v + Vector3(sin(a * _spin[i]), 0, cos(a * _spin[i] * 0.8)) * 0.35) * delta
		_pos[i].y = maxf(_pos[i].y, _floor[i])
		var down := _pos[i].y <= _floor[i]
		var tilt := 0.0 if down else sin(a * _spin[i]) * 1.1
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _spin[i] * 3.0 + a * (0.0 if down else 2.0)) * Basis(Vector3.RIGHT, tilt), _pos[i]))
