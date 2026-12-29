# PlantCover - D-219 what grows at a spot of ground: NOTHING, LAWN (the 3D grass), TALL (tall / dead grass, flowers, reeds),
# SOY, CORN or BUSH. PlantReactor asks it for sounds, flying bits and breaking corn. Read from the loaded cells: each plant
# MultiMesh (node name = kind) near the camera is painted once into its cell's 1 m grid, a few hundred plants a frame; the
# lawn comes from GrassField's mask. Depends on: WorldStreamer (near_loaded, grid), GrassField.mask_at, MeshPlaces.
class_name PlantCover
extends RefCounted

enum { NOTHING, LAWN, TALL, SOY, CORN, BUSH }

const KINDS := {"corn": CORN, "soy": SOY, "tall_grass": TALL, "dead_grass": TALL, "wildflowers": TALL, "reeds": TALL,
	"grass_clump": TALL, "tree_lilac": BUSH, "tree_juniper": BUSH, "tree_bush_round": BUSH, "tree_dogwood": BUSH, "tree_boxwood": BUSH, "shrub_a": BUSH, "shrub_b": BUSH, "shrub_c": BUSH}
const NEAR_M := 60.0
const PER_FRAME := 120
const ROW_M := 8          # a corn / soy instance is a strip this long along its +Z

var streamer: Node
var grass: Node

var _grids := {}          # Vector2i cell -> PackedByteArray, 1 m squares
var _waiting: Array = []  # [cell, MultiMeshInstance3D, kind]
var _rest := 0            # D-221 F frames until the waiting list is looked through again (thousands of plant groups near fields)
var _trees: Array = []    # D-227 trees' MultiMeshes, asked for ahead (MeshPlaces): TreeHits needs them all at the first shot
var _todo: Array = []     # [cell, holder] whose plant groups are not listed yet
static var _kind_of := {} # name without its numbers -> kind
var _at := -1             # the one being painted, and how far
var _done := 0
var _size := 256


func add_cell(c: Vector2i) -> void:
	var cell: Node3D = streamer.near_loaded.get(c)
	if cell == null:
		return
	_size = int(streamer.grid.cell_size)
	for holder in cell.get_children():
		if holder.get_child_count() > 0:
			_todo.append([c, holder])


# D-221 F one holder of a new cell a frame.
func _note_holder(c: Vector2i, holder: Node) -> void:
	for n in holder.get_children():
		var mmi := n as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		var stem := str(mmi.name).rstrip("0123456789-_") + "_"
		if not _kind_of.has(stem):
			_kind_of[stem] = kind_of(stem)
		if stem.begins_with("tree_"):
			_trees.append(mmi)
		if _kind_of[stem] != NOTHING:
			_waiting.append([c, mmi, _kind_of[stem]])
	_rest = 0


# The plant a cell's MultiMesh node holds ("corn_0_12_-3" -> CORN). The far strips and mid copies don't count.
static func kind_of(node_name: String) -> int:
	if node_name.contains("_far"):
		return NOTHING
	for k: String in KINDS:
		if node_name.begins_with(k + "_"):
			return KINDS[k]
	return NOTHING


func drop_cell(c: Vector2i) -> void:
	_grids.erase(c)
	_at = -1
	for i in range(_todo.size() - 1, -1, -1):
		if _todo[i][0] == c:
			_todo.remove_at(i)
	for i in range(_waiting.size() - 1, -1, -1):
		if _waiting[i][0] == c:
			_waiting.remove_at(i)


func kind_at(x: float, z: float) -> int:
	if streamer != null:
		var c: Vector2i = streamer.grid.cell_of(Vector3(x, 0.0, z))
		if _grids.has(c):
			var o: Vector2 = streamer.grid.rect_of(c).position
			var i := clampi(int(z - o.y), 0, _size - 1) * _size + clampi(int(x - o.x), 0, _size - 1)
			var k: int = (_grids[c] as PackedByteArray)[i]
			if k != NOTHING:
				return k
	return LAWN if grass != null and grass.mask_at(x, z) > 0.2 else NOTHING


# Paints a little of the nearest waiting MultiMesh.
func step(eye: Vector3) -> void:
	for i in mini(4, _trees.size()):
		if not is_instance_valid(_trees[-1]) or MeshPlaces.known((_trees[-1] as MultiMeshInstance3D).multimesh):
			_trees.pop_back()
		else:
			break
	if not _todo.is_empty():
		var t: Array = _todo.pop_front()
		if is_instance_valid(t[1]):
			_note_holder(t[0], t[1])
		return
	if _waiting.is_empty():
		return
	if _at < 0:
		_rest -= 1
		if _rest > 0:
			return
		var best := INF
		for i in range(_waiting.size() - 1, -1, -1):
			if not is_instance_valid(_waiting[i][1]):  # its cell is gone. Ask before giving it a type: assigning a freed node is an error, every frame (D-221)
				_waiting.remove_at(i)
				if _at >= 0:
					_at -= 1
				continue
			var m: MultiMeshInstance3D = _waiting[i][1]
			var d := m.global_position.distance_squared_to(eye)
			if d < best:
				best = d
				_at = i
		_done = 0
		if best > NEAR_M * NEAR_M:
			_at = -1
			_rest = 30
			return
	var w: Array = _waiting[_at]
	if not is_instance_valid(w[1]):
		_waiting.remove_at(_at)
		_at = -1
		return
	var mmi: MultiMeshInstance3D = w[1]
	var c: Vector2i = w[0]
	if not MeshPlaces.known(mmi.multimesh):
		return
	if not _grids.has(c):
		var g := PackedByteArray()
		g.resize(_size * _size)
		_grids[c] = g
	var grid: PackedByteArray = _grids[c]
	_grids[c] = PackedByteArray()  # one owner while it is written: no copy
	var o: Vector2 = streamer.grid.rect_of(c).position
	var row: bool = w[2] == CORN or w[2] == SOY
	var base := mmi.global_transform
	var last := mini(_done + (PER_FRAME / 4 if row else PER_FRAME), mmi.multimesh.instance_count)
	for i in range(_done, last):
		var xf := base * MeshPlaces.at(mmi.multimesh, i)
		for k in ((ROW_M + 1) if row else 1):
			var p := xf * Vector3(0.0, 0.0, k)
			for side in (3 if row else 1):
				var q := p + xf.basis.x * (side - 1) * 0.6 if row else p
				var gx := int(q.x - o.x)
				var gz := int(q.z - o.y)
				if gx >= 0 and gz >= 0 and gx < _size and gz < _size:
					grid[gz * _size + gx] = maxi(grid[gz * _size + gx], w[2])
	_grids[c] = grid
	_done = last
	if _done >= mmi.multimesh.instance_count:
		_waiting.remove_at(_at)
		_at = -1
