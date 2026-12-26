# PierceRay - D-219 how far a shot that goes through things gets (weapons.json "pierce": {wall_m, walls, wall_keep}). It passes walls no
# thicker than wall_m, at most `walls` of them, and keeps wall_keep of its damage behind each; the ground and anything thicker stop it.
# Bodies never stop it. Used by CombatWorld on the host (hits) and by the shooter's own peer (looks), always with the same result.
# Depends on: the physics space only.
class_name PierceRay
extends RefCounted

const WORLD_MASK := 1


# {end: Vector3, dist, marks: PackedVector3Array [place, normal, ...] of every hole, walls: PackedFloat32Array distances of the walls passed}
static func cast(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float, p: Dictionary) -> Dictionary:
	var marks := PackedVector3Array()
	var walls := PackedFloat32Array()
	var at := 0.0
	var thick := float(p.get("wall_m", 0.4))
	var left := int(p.get("walls", 3))
	while at < reach:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + dir * at, from + dir * reach, WORLD_MASK))
		if hit.is_empty():
			return {"end": from + dir * reach, "dist": reach, "marks": marks, "walls": walls}
		var d := from.distance_to(hit.position)
		marks.append(hit.position)
		marks.append(hit.normal)
		if left <= 0:
			return {"end": hit.position, "dist": d, "marks": marks, "walls": walls}
		# the far side: look back from wall_m behind the entry. Nothing on the way back but the entry itself = too thick (or one-sided, like the ground)
		var back := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + dir * (d + thick), from + dir * (d + 0.004), WORLD_MASK))
		if back.is_empty() or (back.normal as Vector3).dot(dir) < 0.0:
			return {"end": hit.position, "dist": d, "marks": marks, "walls": walls}
		marks.append(back.position)
		marks.append(back.normal)
		walls.append(d)
		left -= 1
		at = maxf(from.distance_to(back.position), d) + 0.01
	return {"end": from + dir * reach, "dist": reach, "marks": marks, "walls": walls}
