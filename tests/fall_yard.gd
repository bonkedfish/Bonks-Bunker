# FallYard - D-214 the ground bodies fall on in the fight tests: a flat floor, a 25 deg slope, a wall, a 15 cm curb and
# four stairs, side by side along x, facing +z. ground(kind) = where a body stands on each. Depends on: nothing.
extends Node3D

const KINDS := ["flat", "slope", "wall", "curb", "stairs"]
const GAP := 9.0


func _ready() -> void:
	_box(Vector3(90, 1, 24), Transform3D(Basis.IDENTITY, Vector3(18, -0.5, 0)), Color(0.33, 0.32, 0.3))
	_box(Vector3(7.5, 1, 9), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(25)), Vector3(GAP, 0.6, 0)), Color(0.36, 0.34, 0.26))
	_box(Vector3(7.0, 3.2, 0.3), Transform3D(Basis.IDENTITY, Vector3(GAP * 2, 1.6, -1.0)), Color(0.5, 0.42, 0.34))
	_box(Vector3(7.5, 0.15, 3.0), Transform3D(Basis.IDENTITY, Vector3(GAP * 3, 0.075, -1.9)), Color(0.55, 0.54, 0.5))
	for i in 5:
		_box(Vector3(7.5, 0.18 * (i + 1), 0.3), Transform3D(Basis.IDENTITY, Vector3(GAP * 4, 0.09 * (i + 1), 0.6 - 0.3 * i)), Color(0.5, 0.48, 0.45))


# Standing point on a kind of ground.
func ground(kind: String, off := Vector3.ZERO) -> Vector3:
	var p := Vector3(GAP * KINDS.find(kind), 6.0, 0.0) + off
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 8.0, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position if not h.is_empty() else Vector3(p.x, 0, p.z)


func _box(size: Vector3, at: Transform3D, col: Color) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.95
	m.material_override = mat
	b.add_child(m)
	add_child(b)
	b.transform = at
