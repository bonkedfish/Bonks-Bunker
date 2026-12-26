# SignMount - D-197 keeps a sign from floating. Child of a SignMaker sign (front = parent +Z). Once, on the first
# physics frames after load (the result is left as meta "mount" on the sign: wall / hang / posts / ground / none): if a wall is within reach_m behind the sign, the sign is pressed flat against it (moved
# along its own axis, never sideways); otherwise it gets two posts from its bottom edge down to the ground or floor
# below (none if it already sits on it; indoors, under a ceiling, it hangs from two rods instead; a sign more
# than 3 m up in open air is first brought down to 1.2 m). mode "hang": two rods from the top edge up to the ceiling instead. Same geometry on every peer, so the result is the same everywhere.
# Depends on: nothing.
class_name SignMount
extends Node3D

@export var mode := "auto"
@export var width := 1.0
@export var height := 0.5
@export var depth := 0.06
@export var reach_m := 3.0
@export var post_color := Color(0.25, 0.25, 0.27)


func _ready() -> void:
	var sign := get_parent() as Node3D
	if sign == null:
		return
	# Wait (up to ~4 s) for the ground under the sign to have collision: streamed cells and landmarks build theirs
	# a few frames after the sign appears.
	var space: PhysicsDirectSpaceState3D = null
	for i in 240:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		space = sign.get_world_3d().direct_space_state
		var a := sign.global_position
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * 40.0)).is_empty():
			break
	var fwd := sign.global_transform.basis.z.normalized()
	var at := sign.global_position
	if mode == "hang":
		var top := at + Vector3.UP * height * 0.5
		var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.UP * 6.0))
		if not up.is_empty():
			_rods(sign, (up.position as Vector3).y - top.y, 1.0)
		sign.set_meta("mount", "hang" if not up.is_empty() else "none")
		return
	var q := PhysicsRayQueryParameters3D.create(at + fwd * 0.3, at - fwd * reach_m)
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and absf((hit.normal as Vector3).dot(fwd)) > 0.6:
		sign.global_position = (hit.position as Vector3) + fwd * 0.012
		sign.set_meta("mount", "wall")
		return
	# No wall: indoors (a ceiling within 3 m above) it hangs; outdoors it stands on posts, brought down to a
	# monument height first when it was set more than 3 m up in thin air.
	var top := at + Vector3.UP * height * 0.5
	var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.UP * 3.0))
	if not up.is_empty():
		_rods(sign, (up.position as Vector3).y - top.y, 1.0)
		sign.set_meta("mount", "hang")
		return
	var bottom := at - sign.global_transform.basis.y.normalized() * height * 0.5
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(bottom, bottom + Vector3.DOWN * 30.0))
	if down.is_empty():
		sign.set_meta("mount", "none")
		return
	var gap := bottom.y - (down.position as Vector3).y
	if gap > 3.0:
		sign.global_position.y -= gap - 1.2
		gap = 1.2
	if gap < 0.25:
		sign.set_meta("mount", "ground")
		return
	_rods(sign, gap, -1.0)
	sign.set_meta("mount", "posts")


# Two posts (dir -1: down to the ground, length = gap + half the sign) or hanging rods (dir 1: up to the ceiling).
func _rods(sign: Node3D, gap: float, dir: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = post_color
	m.roughness = 0.6
	var thick := 0.08 if dir < 0.0 else 0.025
	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(thick, gap + height * 0.5, thick)
		post.mesh = b
		post.material_override = m
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign.add_child(post)
		post.position = Vector3(side * maxf(width * 0.5 - 0.15, 0.1), dir * (gap + height * 0.5) * 0.5, depth * 0.5)
