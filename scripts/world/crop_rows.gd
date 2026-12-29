# CropRows - D-219 the corn close to the camera. The finished cells hold corn as cheap strips (corn_0..2, 64 m blocks); this
# puts real stalks (assets/plants/corn_near_*.res: jointed stem, leaves, ears, tassel) on the same rows, in squares of
# chunk_m, and the two shaders swap plant by plant at near_m (assets/plants/corn.tres "swap" -1, corn_near.tres "swap" 1), so
# nothing pops. A block's squares are made when the camera comes within reach (one block a frame) and hidden by their own
# visibility range; they are children of the block, so they go when its cell goes. Child of GrassField's parent in main.
# Looks only. Depends on: data/tuning/grass.json "corn", WorldStreamer (group), Graphics, assets/plants.
class_name CropRows
extends Node3D

const BUDGET_US := 1000
var _busy := false  # D-221 F
var made := 0        # blocks done (tests)
var near_m := 22.0

var _t: Dictionary
var _streamer: Node
var _meshes: Array[Mesh] = []
var _strip: ShaderMaterial
var _stalks: ShaderMaterial
var _blocks: Array[MultiMeshInstance3D] = []   # corn blocks of loaded cells not done yet
var _done: Array[MultiMeshInstance3D] = []
var _look_in := 0.0


func _ready() -> void:
	_t = DataLoader.load_json("res://data/tuning/grass.json").corn
	for p: String in _t.meshes:
		if ResourceLoader.exists(p):
			_meshes.append(load(p))
	_strip = load("res://assets/plants/corn.tres")
	_stalks = load("res://assets/plants/corn_near.tres")
	var g := get_node_or_null("/root/Graphics")
	if g:
		g.tier_changed.connect(_apply_tier)
	_apply_tier(str(g.tier) if g else "high")


func _apply_tier(tier: String) -> void:
	near_m = float(_t.near_m.get(tier, 16.0)) if not _meshes.is_empty() else 0.0
	_strip.set_shader_parameter("near_m", near_m)
	_stalks.set_shader_parameter("near_m", near_m)
	for b in _done:
		if is_instance_valid(b):
			for c in b.get_children():
				c.visibility_range_end = _reach()
				c.visible = near_m > 0.0


func _reach() -> float:
	return near_m + float(_t.chunk_m) * 0.75


func _process(delta: float) -> void:
	if near_m <= 0.0:
		return
	if _streamer == null:
		_streamer = get_tree().get_first_node_in_group("world_streamer")
		if _streamer == null or _streamer.get("grid") == null:
			_streamer = null
			return
		_streamer.cell_loaded.connect(_on_cell)
		for c: Vector2i in _streamer.near_loaded:
			_on_cell(c)
	_look_in -= delta
	if _look_in > 0.0 or _blocks.is_empty() or _busy:
		return
	_look_in = 0.1
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var reach := _reach() + 50.0  # a block is 64 m: its far corner is 45 m from its middle
	for i in range(_blocks.size() - 1, -1, -1):
		var b := _blocks[i]
		if not is_instance_valid(b):
			_blocks.remove_at(i)
		elif b.global_position.distance_squared_to(cam.global_position) < reach * reach:
			_blocks.remove_at(i)
			_plant(b)
			return


func _on_cell(c: Vector2i) -> void:
	var cell: Node = _streamer.near_loaded.get(c)
	if cell == null:
		return
	for i in range(_done.size() - 1, -1, -1):
		if not is_instance_valid(_done[i]):
			_done.remove_at(i)
	for holder in cell.get_children():
		for n in holder.get_children():
			if n is MultiMeshInstance3D and str(n.name).begins_with("corn_") and not str(n.name).begins_with("corn_far"):
				_blocks.append(n)


# D-221 F: a full field is thousands of strips: a millisecond's worth a frame (it was one frame of 30-70 ms on every ride).
# The strips of one block, sorted into squares, each a MultiMesh of real stalks.
func _plant(b: MultiMeshInstance3D) -> void:
	_busy = true
	await _plant_slowly(b)
	_busy = false


func _plant_slowly(b: MultiMeshInstance3D) -> void:
	var t0 := Time.get_ticks_usec()
	var size := float(_t.chunk_m)
	var squares := {}
	var mm := b.multimesh
	while not MeshPlaces.known(mm):  # D-227
		await get_tree().process_frame
		if not is_instance_valid(b):
			return
	t0 = Time.get_ticks_usec()
	for i in mm.instance_count:
		if i % 32 == 31 and Time.get_ticks_usec() - t0 > BUDGET_US:
			await get_tree().process_frame
			if not is_instance_valid(b):
				return
			t0 = Time.get_ticks_usec()
		var xf := MeshPlaces.at(mm, i)
		var mid := xf * Vector3(0, 0, 4)
		var key := Vector2i(floori(mid.x / size), floori(mid.z / size))
		if not squares.has(key):
			squares[key] = []
		squares[key].append(xf)
	for key: Vector2i in squares:
		if Time.get_ticks_usec() - t0 > BUDGET_US:
			await get_tree().process_frame
			if not is_instance_valid(b):
				return
			t0 = Time.get_ticks_usec()
		var xfs: Array = squares[key]
		var at := Vector3((key.x + 0.5) * size, (xfs[0] as Transform3D).origin.y, (key.y + 0.5) * size)
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = _meshes[posmod(key.x + key.y, _meshes.size())]
		m.instance_count = xfs.size()
		for i in xfs.size():
			var xf: Transform3D = xfs[i]
			xf.origin -= at
			m.set_instance_transform(i, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = m
		mmi.position = at
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = _reach()
		mmi.visibility_range_end_margin = 2.0
		mmi.layers = b.layers
		b.add_child(mmi)
	_done.append(b)
	made += 1
