# TreeHits - D-219 what a bullet does to a tree: chips of bark fly where it strikes the trunk, a shot through the crown tears leaves
# off, and the crown shivers. Looks only, on your own screen (called for every tracer that is drawn, TracerPool). Everything it throws
# comes from PlantReactor's pools. The trees of a cell are read once, on the first shot near them. Nothing runs per frame.
# Depends on: PlantReactor, group "world_streamer", the cells' "tree_<id>_<variant>_<bx>_<bz>" MultiMeshes (TreePlanter).
class_name TreeHits
extends RefCounted

const GAP_MS := 60
const EVERGREEN := ["tree_spruce", "tree_pine", "tree_cedar"]
const BUSH := ["tree_bush_round", "tree_juniper", "tree_lilac", "tree_dogwood", "tree_boxwood"]  # PlantReactor looks after those
const BARE := 2

static var hits := 0             # bark hits + torn crowns (tests)
static var _cells := {}          # cell node's instance id -> [PackedVector3Array foot, PackedVector2Array (height, trunk radius), PackedByteArray kind]
static var _last_ms := -1000


static func shot(tree: SceneTree, from: Vector3, to: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_ms < GAP_MS:
		return
	var streamer := tree.get_first_node_in_group("world_streamer")
	if streamer == null or streamer.get("near_loaded") == null:
		return
	_last_ms = now
	var way := to - from
	var length := minf(way.length(), 90.0)
	if length < 0.5:
		return
	way = way.normalized()
	var mid := from + way * length * 0.5
	for c: Vector2i in streamer.near_loaded:
		if not (streamer.grid.rect_of(c) as Rect2).grow(8.0 + length * 0.5).has_point(Vector2(mid.x, mid.z)):
			continue
		if _along(_trees(streamer.near_loaded[c]), from, way, length, to):
			return


# The first tree on the way that is struck; true if there was one.
static func _along(t: Array, from: Vector3, way: Vector3, length: float, to: Vector3) -> bool:
	var foot: PackedVector3Array = t[0]
	var size: PackedVector2Array = t[1]
	var kind: PackedByteArray = t[2]
	var torn := false
	for i in foot.size():
		var h := size[i].x
		var rel := foot[i] - from
		var s := rel.x * way.x + rel.z * way.z  # (nearly level shots: good enough for looks)
		if s < -h * 0.4 or s > length + h * 0.4:
			continue
		var side := absf(rel.x * way.z - rel.z * way.x)
		if side > h * 0.4:
			continue
		var flat := Vector2(to.x - foot[i].x, to.z - foot[i].z)
		var crown := foot[i] + Vector3.UP * h * 0.65
		if flat.length() < size[i].y * 1.25 + 0.2 and to.y > foot[i].y - 0.2 and to.y < foot[i].y + h * 0.55:
			var out := Vector3(flat.x, 0.0, flat.y).normalized()
			PlantReactor.bits(&"bark", to + out * 0.06, 7, out * 2.2 + Vector3.UP * 0.7, 0.05)
			PlantReactor.shake(crown, h * 0.45, 0.45)
			if kind[i] == 0:
				PlantReactor.bits(&"leaf_green", crown - Vector3.UP * h * 0.2, 5, Vector3.DOWN * 0.3, h * 0.16)
			hits += 1
			return true
		if torn or kind[i] == BARE:
			continue
		var p := from + way * clampf((crown - from).dot(way), 0.0, length)
		if ((p - crown) / Vector3(0.32, 0.36, 0.32)).length() < h:
			PlantReactor.bits(&"leaf_green" if kind[i] == 0 else &"leaf_dry", p, 6, way * 1.2 + Vector3.DOWN * 0.2, 0.7)
			PlantReactor.shake(p, 3.0, 0.9)
			hits += 1
			torn = true
	return torn


static func _trees(cell: Node3D) -> Array:
	var id := cell.get_instance_id()
	if _cells.has(id):
		return _cells[id]
	if _cells.size() > 24:
		_cells.clear()
	var foot := PackedVector3Array()
	var size := PackedVector2Array()
	var kind := PackedByteArray()
	var veg := cell.get_node_or_null("Vegetation")
	for n in (veg.get_children() if veg else []):
		var name := str(n.name)
		if not n is MultiMeshInstance3D or not name.begins_with("tree_") or BUSH.any(func(b: String) -> bool: return name.begins_with(b + "_")):
			continue
		var mm: MultiMesh = n.multimesh
		var shape: Dictionary = mm.mesh.get_meta("tree_shape", {}) if mm.mesh else {}
		var r := float((shape.trunk as Array)[2]) if shape.has("trunk") else 0.03
		var k := BARE if name.begins_with("tree_bare_") else int(EVERGREEN.any(func(b: String) -> bool: return name.begins_with(b + "_")))
		var base: Transform3D = n.global_transform
		MeshPlaces.known(mm)  # D-227 (PlantCover asked for them when the cell came)
		var b: PackedFloat32Array = mm.get_meta(MeshPlaces.META) if mm.has_meta(MeshPlaces.META) else mm.buffer  # 12 floats of transform first, then colour
		var w := b.size() / maxi(mm.instance_count, 1)
		for i in mm.instance_count:
			var o := i * w
			var h := Vector3(b[o + 1], b[o + 5], b[o + 9]).length()
			foot.append(base * Vector3(b[o + 3], b[o + 7], b[o + 11]))
			size.append(Vector2(h, r * h))
			kind.append(k)
	_cells[id] = [foot, size, kind]
	return _cells[id]
