# GroundSnap - D-214: worlds saved before the roads were solid have bikes and dropped items on the bare ground, now up to
# 25 cm inside a road or sidewalk. up() gives the spot on top of the map's ground (bodies "Terrain" / "Paving" / "Bridges" / "CraterGround" / "RailBody" only, never
# furniture or roofs) when p is less than MOST under it, else p. Characters need nothing: physics lifts them out in a tick.
# Used by: BikeDirector, WorldDrops. Depends on: the body names of the map cells (build_cells, solid_ground).
extends RefCounted

const MOST := 0.4   # m


static func up(space: PhysicsDirectSpaceState3D, p: Vector3) -> Vector3:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * MOST, p, 1))
	if hit.is_empty() or not str((hit.collider as Node).name) in ["Terrain", "Paving", "Bridges", "CraterGround", "RailBody"]:
		return p
	return Vector3(p.x, hit.position.y, p.z)
