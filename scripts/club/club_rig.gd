# ClubRig - D-216 the lamps of the club as cheap geometry: moving-head bodies and their beams, laser lines (one MultiMesh each).
# Only draws what it is told: aim(i, target, colour, strength), laser(i, from, to, colour). Positions are the club's local space.
# Depends on: shaders/club_beam.gdshader, club_laser.gdshader.
class_name ClubRig
extends Node3D

const SPREAD := 0.075          # beam radius per metre

var heads: PackedVector3Array = []
var _dir: PackedVector3Array = []
var _beams: MultiMesh
var _cans: MultiMesh
var _lens: MultiMesh
var _lasers: MultiMesh
var _room := AABB()
var _laser_room := AABB()


func setup(points: Array, lasers: int, room: AABB, laser_room: AABB) -> void:
	_room = room
	_laser_room = laser_room
	for p: Array in points:
		heads.append(Vector3(p[0], p[1], p[2]))
		_dir.append(Vector3.DOWN)
	var add := ShaderMaterial.new()
	add.shader = load("res://shaders/club_beam.gdshader")
	_beams = _multi(_cone(), add, heads.size())
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.03, 0.03, 0.035)
	black.roughness = 0.45
	_cans = _multi(_can(), black, heads.size())
	var bulb := StandardMaterial3D.new()
	bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.vertex_color_use_as_albedo = true
	_lens = _multi(_disc(), bulb, heads.size())
	var ray := ShaderMaterial.new()
	ray.shader = load("res://shaders/club_laser.gdshader")
	_lasers = _multi(_ribbon(), ray, lasers)
	for i in lasers:
		no_laser(i)


func _multi(mesh: Mesh, mat: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = _room.merge(_laser_room).grow(1.0)
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	return mm


# Unit cone along -Z: radius 1 at z -1 (plus a small mouth), UV.y along.
func _cone() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 20
	for i in sides:
		var v := []
		for a: float in [TAU * i / sides, TAU * (i + 1) / sides]:
			var o := Vector3(cos(a), sin(a), 0)
			v.append([o * 0.09, o, 0.0])
			v.append([o + Vector3(0, 0, -1), o, 1.0])
		for j: int in [0, 1, 3, 0, 3, 2]:
			st.set_normal(v[j][1])
			st.set_uv(Vector2(0, v[j][2]))
			st.add_vertex(v[j][0])
	return st.commit()


func _can() -> Mesh:
	var c := CylinderMesh.new()  # its axis along Z after the turn below
	c.top_radius = 0.09
	c.bottom_radius = 0.13
	c.height = 0.32
	c.radial_segments = 12
	c.rings = 1
	var st := SurfaceTool.new()
	st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.05)))
	var y := BoxMesh.new()
	y.size = Vector3(0.36, 0.05, 0.07)
	st.append_from(y, 0, Transform3D(Basis(), Vector3(0, 0, 0.12)))
	return st.commit()


func _disc() -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.1
	c.bottom_radius = 0.1
	c.height = 0.01
	c.radial_segments = 12
	c.rings = 1
	var st := SurfaceTool.new()
	st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.115)))
	return st.commit()


func _ribbon() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(v.x * 0.5 + 0.5, v.y))
		st.add_vertex(Vector3(v.x, 0, -v.y))
	return st.commit()


# Metres from `from` along `dir` to a box's shell.
static func reach(from: Vector3, dir: Vector3, box: AABB) -> float:
	var t := 60.0
	for a in 3:
		if absf(dir[a]) > 0.0001:
			var wall := box.end[a] if dir[a] > 0.0 else box.position[a]
			t = minf(t, maxf((wall - from[a]) / dir[a], 0.0))
	return t


static func _face(dir: Vector3) -> Basis:
	return Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)


# Turns head i towards a point (at most as fast as `ease` allows) and gives it light. Returns the direction it has now.
func aim(i: int, target: Vector3, col: Color, strength: float, ease: float) -> Vector3:
	var want := (target - heads[i]).normalized()
	var d := (_dir[i].lerp(want, ease)).normalized()
	_dir[i] = d
	var b := _face(d)
	var l := reach(heads[i], d, _room)
	_beams.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(l * SPREAD, l * SPREAD, l)), heads[i] + d * 0.12))
	_beams.set_instance_color(i, Color(col.r * strength, col.g * strength, col.b * strength))
	_cans.set_instance_transform(i, Transform3D(b, heads[i]))
	_lens.set_instance_transform(i, Transform3D(b, heads[i]))
	var g := 0.3 + strength * 3.0
	_lens.set_instance_color(i, Color(col.r * g, col.g * g, col.b * g))
	return d


func laser(i: int, from: Vector3, dir: Vector3, col: Color) -> void:
	var l := reach(from, dir, _laser_room)
	_lasers.set_instance_transform(i, Transform3D(_face(dir).scaled_local(Vector3(1, 1, l)), from))
	_lasers.set_instance_color(i, col)


func no_laser(i: int) -> void:
	_lasers.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
