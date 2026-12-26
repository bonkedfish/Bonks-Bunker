# PlantField - D-219 a small made-up piece of country for plant tests and pictures without the whole map: flat ground with
# the game's ground shader, a stand-in for WorldStreamer (grid, near_loaded, signals), GrassField and PlantReactor.
# plants(kind, spots) puts a cell-like MultiMesh of a finished plant there. Depends on: the classes named, CellGrid.
extends Node3D

signal cell_loaded(cell: Vector2i)
signal cell_unloaded(cell: Vector2i)

var grid := CellGrid.new(256.0, 4, 4, Vector2(-512, -512))
var near_loaded := {}
var grass: GrassField
var reactor: PlantReactor
var holder: Node3D


func build(mask := true) -> void:
	add_to_group("world_streamer")
	var body := StaticBody3D.new()
	body.name = "Terrain"
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	add_child(body)
	for c: Vector2i in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]:
		var cell := Node3D.new()
		add_child(cell)
		var h := Node3D.new()
		h.name = "Vegetation"
		cell.add_child(h)
		near_loaded[c] = cell
	holder = near_loaded[Vector2i(2, 2)].get_child(0)
	if mask:
		grass = GrassField.new()
		grass.name = "Grass"
		add_child(grass)


func start_reactor() -> void:
	reactor = PlantReactor.new()
	add_child(reactor)


func plants(kind: String, i: int, mesh: Mesh, xfs: Array, near := 0.0, far := 70.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	var mid := Vector3.ZERO  # the node stands in the middle, like a cell's 64 m block
	for xf: Transform3D in xfs:
		mid += xf.origin / xfs.size()
	for k in xfs.size():
		var xf: Transform3D = xfs[k]
		xf.origin -= mid
		mm.set_instance_transform(k, xf)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "%s_%d_0_%d" % [kind, i, holder.get_child_count()]
	mmi.multimesh = mm
	mmi.position = mid
	mmi.visibility_range_begin = near
	mmi.visibility_range_end = far
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mmi)
	return mmi
