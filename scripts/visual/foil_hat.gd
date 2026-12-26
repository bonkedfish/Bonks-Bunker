# FoilHat - Evan's tinfoil hat (D-049): a crumpled foil cone at a fixed height on the body (the idle sway is small). Worn by the
# ResidentNpc in the Archway and by the travelling companion (D-217). Depends on: a def with hat_color [r, g, b] and hat_y.
class_name FoilHat
extends RefCounted


static func build(def: Dictionary) -> MeshInstance3D:
	var hat := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.19
	cone.height = 0.34
	cone.radial_segments = 7
	cone.rings = 1
	var c: Array = def.get("hat_color", [0.75, 0.76, 0.78])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(c[0], c[1], c[2])
	mat.metallic = 0.9
	mat.roughness = 0.35
	cone.material = mat
	hat.mesh = cone
	hat.position = Vector3(0, float(def.get("hat_y", 1.9)), 0)
	hat.rotation_degrees.z = 8.0
	return hat
