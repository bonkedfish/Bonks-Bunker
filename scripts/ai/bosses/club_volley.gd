# ClubVolley - D-227 what a volley of the country club's ball machine looks like: a red ring on the floor for every ball, closing until it lands, and the balls on their way (they
# bounce once and are gone). Every peer; the host judges the hits (ClubHearing). Two MultiMeshes made once, no allocation while they fly. Depends on: ClubHearingRules, Sfx.
class_name ClubVolley
extends Node3D

const MOST := 48                 # rings or balls at a time
const FLY_S := 0.75

var _t: Dictionary
var _rings: MultiMeshInstance3D
var _balls: MultiMeshInstance3D
var _at := PackedVector2Array()
var _left := PackedFloat32Array()
var _warn := 1.7
var _floor := 0.12
var _from := Vector3.ZERO
var _thud := 0.0


func setup(t: Dictionary) -> void:
	_t = t
	_floor = float(t.floor_y)
	_from = Vector3(t.muzzle[0], t.muzzle[1], t.muzzle[2])
	var ring := TorusMesh.new()
	ring.inner_radius = 0.90
	ring.outer_radius = 1.0
	ring.rings = 28
	ring.ring_segments = 3
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1.0, 0.16, 0.08)
	ring.material = red
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	ball.radial_segments = 8
	ball.rings = 4
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.9, 0.9, 0.86)
	white.roughness = 0.4
	ball.material = white
	_rings = _multi(ring)
	_balls = _multi(ball)
	_at.resize(MOST)
	_left.resize(MOST)
	_left.fill(-1.0)
	set_process(false)


func _multi(mesh: Mesh) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = mesh
	m.multimesh.instance_count = MOST
	m.multimesh.visible_instance_count = 0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(_t.room[0], _t.room[1], _t.room[2]), Vector3(_t.room[3] - _t.room[0], _t.room[4] - _t.room[1], _t.room[5] - _t.room[2]))
	m.add_to_group("no_merge")
	add_child(m)
	return m


func fire(spots: PackedVector2Array, warn: float) -> void:
	_warn = warn
	var k := 0
	for s in spots:
		while k < MOST and _left[k] > -0.5:
			k += 1
		if k >= MOST:
			break
		_at[k] = s
		_left[k] = warn
	set_process(true)


func _process(delta: float) -> void:
	var rings := _rings.multimesh
	var balls := _balls.multimesh
	var nr := 0
	var nb := 0
	var busy := false
	for i in MOST:
		if _left[i] <= -0.5:
			continue
		busy = true
		var was := _left[i]
		_left[i] -= delta
		var left := _left[i]
		if left > 0.0:
			var r := float(_t.volley.radius) * (0.45 + 0.55 * left / _warn)
			rings.set_instance_transform(nr, Transform3D(Basis.from_scale(Vector3(r, 0.12, r)), Vector3(_at[i].x, _floor + 0.03, _at[i].y)))
			nr += 1
			if left < FLY_S:
				balls.set_instance_transform(nb, Transform3D(Basis.IDENTITY, ClubHearingRules.flight(_from, _at[i], _floor + 0.05, 1.0 - left / FLY_S)))
				nb += 1
		else:
			if was > 0.0:
				_land(_at[i])
			var k := -left / 0.5
			balls.set_instance_transform(nb, Transform3D(Basis.IDENTITY, Vector3(_at[i].x + k * 0.5 * sin(i * 2.4), _floor + 0.05 + 2.2 * k * (1.0 - k), _at[i].y + k * 0.5 * cos(i * 2.4))))
			nb += 1
	rings.visible_instance_count = nr
	balls.visible_instance_count = nb
	if not busy:
		set_process(false)


# One knock for a volley, not twelve.
func _land(s: Vector2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _thud > 0.12:
		_thud = now
		Sfx.play_at("disc_thud", to_global(Vector3(s.x, _floor, s.y)), 1.0)
