# TreePlanter - D-219: puts the trees, bushes, stumps, fallen trunks and limbs of assets/nature/trees/ into a map cell, the same way for
# a cell being built (VegetationBuilder) and for finished ones (reskin_trees.tscn). plants: [species id, variant, Transform3D in cell
# space, shade Color]. Nodes under the holder:
#   tree_<id>_<variant>_<bx>_<bz>      near mesh, per block_m block, no shadow (disc golf reads these: names and "tree_shape" stay)
#   mid_tree_<id>_...                  the lighter mesh further out; it casts the shadows of both
#   FarTrees                           one MultiMesh of cards for ALL trees of the cell (one draw)
# (stump_, dead_trunk_, branch_ without "tree_"). Who draws what at which distance is decided per tree in the shaders (tree_lod.gdshaderinc);
# the visibility ranges here only drop blocks that have nothing left to draw. Depends on: assets/nature/trees/trees.json + meshes.
class_name TreePlanter
extends RefCounted

const DIR := "res://assets/nature/trees"
const BLOCK := 64.0
const RANGE := {"tree": [95.0, 180.0], "bush": [70.0, 145.0], "ground": [70.0, 145.0]}  # near / mid mesh, metres to the block's middle
const NEEDLE := ["spruce", "pine", "cedar"]

static var _info := {}
static var _meshes := {}


static func info() -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/trees.json"))
	return _info


static func has(id: String) -> bool:
	return info().species.has(id)


static func mesh(id: String, variant: int, mid := false) -> ArrayMesh:
	var path := "%s/%s_%d%s.res" % [DIR, id, variant, "_mid" if mid else ""]
	if not _meshes.has(path):
		_meshes[path] = load(path)
	return _meshes[path]


# Which variant stands at p: any for a tree; bushes come in clumps, two variants a 64 m block (few draws), others in the next block.
static func pick(id: String, p: Vector3) -> int:
	var n := int(info().species[id].variants)
	if str(info().species[id].kind) == "tree":
		return absi(hash([id, roundi(p.x * 10.0), roundi(p.z * 10.0)])) % n
	var b := absi(hash([id, floori(p.x / BLOCK), floori(p.z / BLOCK)]))
	return (b + absi(hash(Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0)))) % 2) % n


# The shade of one tree, from its spot (rebuilds keep it).
static func shade(p: Vector3, amount := 0.14) -> Color:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))) + 77
	var v := r.randf_range(1.0 - amount, 1.0 + amount * 0.5)
	var warm := r.randf_range(-amount, amount) * 0.5
	return Color(v * (1.0 + warm), v, v * (1.0 - warm))


static func plant(holder: Node3D, plants: Array) -> int:
	var groups := {}
	var far: Array = []
	for t: Array in plants:
		var o: Vector3 = (t[2] as Transform3D).origin
		var key := "%s|%d|%d|%d" % [t[0], t[1], floori(o.x / BLOCK), floori(o.z / BLOCK)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
		if int(info().species[t[0]].tile) >= 0:
			far.append(t)
	var keys := groups.keys()
	keys.sort()
	for key: String in keys:
		var part := key.split("|")
		var kind := str(info().species[part[0]].kind)
		var name := ("" if kind == "ground" else "tree_") + key.replace("|", "_")
		for mid in [false, true]:
			var n := _multi(groups[key], mesh(part[0], int(part[1]), mid), Vector3((int(part[2]) + 0.5) * BLOCK, 0, (int(part[3]) + 0.5) * BLOCK))
			n.name = ("mid_" if mid else "") + name
			n.visibility_range_end = RANGE[kind][int(mid)]
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mid else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(n)
	if not far.is_empty():
		holder.add_child(far_node(far, false))
	return plants.size()


# The card layer of a cell; far_only = for the far shell (its trees are always cards).
static func far_node(trees: Array, far_only: bool) -> MultiMeshInstance3D:
	var c := Vector3.ZERO
	for t: Array in trees:
		c += (t[2] as Transform3D).origin
	var n := _multi(trees, load(DIR + ("/far_only.res" if far_only else "/far_card.res")), c / trees.size(), true)
	n.name = "FarTrees"
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _multi(trees: Array, m: Mesh, centre: Vector3, card := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = card
	mm.mesh = m
	mm.instance_count = trees.size()
	if not card:
		centre.y = 0.0
		for t: Array in trees:
			centre.y += (t[2] as Transform3D).origin.y / trees.size()
	var b := PackedFloat32Array()  # the whole buffer at once: also right without a renderer (headless), where single instances are not kept
	for t: Array in trees:
		var xf: Transform3D = t[2]
		var o := xf.origin - centre
		var q := xf.basis
		b.append_array([q.x.x, q.y.x, q.z.x, o.x, q.x.y, q.y.y, q.z.y, o.y, q.x.z, q.y.z, q.z.z, o.z, t[3].r, t[3].g, t[3].b, 1.0])
		if card:
			b.append_array([int(info().species[t[0]].tile) + int(t[1]) * 4, 1.0 if t[0] in NEEDLE else 0.0, 0.0, 0.0])
	mm.buffer = b
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = centre
	n.visibility_range_end_margin = 0.0 if card else 5.0
	return n


# The transforms of a MultiMesh out of its buffer (works headless too).
static func transforms(mm: MultiMesh) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var b := mm.buffer
	if mm.instance_count == 0 or b.is_empty():
		return out
	var w := b.size() / mm.instance_count
	for i in mm.instance_count:
		var k := i * w
		out.append(Transform3D(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10]), Vector3(b[k + 3], b[k + 7], b[k + 11])))
	return out


# A tree's own proportions, from its spot: up to 12 % slimmer or broader, the height stays (a second run gives the same).
static func proportions(xf: Transform3D) -> Transform3D:
	var h := xf.basis.y.length()
	var k := 0.9 + 0.22 * float(absi(hash(Vector2i(roundi(xf.origin.x * 10.0) + 31, roundi(xf.origin.z * 10.0)))) % 100) / 100.0
	return Transform3D(xf.basis.orthonormalized() * Basis.from_scale(Vector3(h * k, h, h * k)), xf.origin)
