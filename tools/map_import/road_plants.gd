# RoadPlants - D-221/D-224: takes the trees and bushes that stand on a carriageway out of a cell: the near trees, their lighter middle
# version, the far cards, and the trunk's collider. A trunk has to stand ROOM_M clear of the kerb. Used by road_relay.gd and clear_roads.gd.
# Depends on: nothing (`on_road` is (point, room) -> bool).
extends RefCounted

const ROOM_M := 0.5
const PLANTS := ["tree_", "mid_tree_", "FarTrees", "shrub_", "stump_", "mid_stump_", "dead_trunk_", "mid_dead_trunk_"]


# How many plants went (each counted once, however many versions of it there are).
static func clear(root: Node3D, on_road: Callable) -> int:
	var gone := {}
	for node: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh == null or not PLANTS.any(func(s: String) -> bool: return str(mmi.name).begins_with(s)):
			continue
		var buf := mmi.multimesh.buffer
		var size: int = buf.size() / maxi(mmi.multimesh.instance_count, 1)
		var hit := false
		for i: int in (mmi.multimesh.instance_count if size >= 12 else 0):
			var k: int = i * size
			if absf(buf[k]) + absf(buf[k + 1]) + absf(buf[k + 2]) < 0.05:
				continue  # gone already
			var p := mmi.transform * Vector3(buf[k + 3], buf[k + 7], buf[k + 11])
			if on_road.call(Vector2(p.x, p.z), ROOM_M):
				for j: int in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
					buf[k + j] *= 0.001
				gone[Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))] = true
				hit = true
		if hit:
			var copy: MultiMesh = mmi.multimesh.duplicate()
			copy.buffer = buf
			mmi.multimesh = copy
	if not gone.is_empty():
		_trunks(root, gone)
	return gone.size()


static func _trunks(root: Node3D, gone: Dictionary) -> void:
	var plants := root.get_node_or_null("Vegetation")
	if plants == null:
		return
	for node: Node in plants.find_children("*", "CollisionShape3D", true, false):
		var at := Vector3.ZERO
		var up: Node = node
		while up != root and up is Node3D:
			at += (up as Node3D).position  # nothing here is turned
			up = up.get_parent()
		var key := Vector2i(roundi(at.x * 2.0), roundi(at.z * 2.0))
		for dx: int in [-1, 0, 1]:
			for dz: int in [-1, 0, 1]:
				if gone.has(key + Vector2i(dx, dz)):
					(node as CollisionShape3D).disabled = true
