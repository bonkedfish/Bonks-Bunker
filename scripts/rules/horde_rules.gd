# HordeRules — D-155 pure crowd maths for zombie-driven motion: how many zombies stand within r of a point, where
# their middle is, and whether that's a horde pushing. HordeMotion and PhysPropDirector use it on the host.
class_name HordeRules
extends RefCounted


static func crowd(zombies: PackedVector3Array, at: Vector3, r: float) -> int:
	var n := 0
	var r2 := r * r
	for z in zombies:
		if Vector2(z.x - at.x, z.z - at.z).length_squared() < r2 and absf(z.y - at.y) < 2.5:
			n += 1
	return n


# The middle of the zombies within r of `at` (at itself when none).
static func centre(zombies: PackedVector3Array, at: Vector3, r: float) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	var r2 := r * r
	for z in zombies:
		if Vector2(z.x - at.x, z.z - at.z).length_squared() < r2:
			sum += z
			n += 1
	return at if n == 0 else sum / n


static func is_horde(count: int, horde_min: int) -> bool:
	return count >= horde_min
