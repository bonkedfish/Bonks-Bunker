# MeshPlaces - D-227: where the copies of a MultiMesh stand, without stopping the game. A MultiMesh that came from a file lives on the graphics card only: the first
# get_instance_transform() or .buffer of each one waits until the card has finished everything it was given and brings it back (one long frame per plant
# group, hundreds of groups in a cell). Here it is asked for and arrives by itself a few frames later:
#   if not MeshPlaces.known(mm): <come back next frame>          (starts the reading; at most PER_FRAME are started in one frame)
#   MeshPlaces.at(mm, i), MeshPlaces.custom(mm, i)                (as get_instance_transform / get_instance_custom_data); MeshPlaces.move(mm, i, xf) to set one
# Kept as a meta of the MultiMesh, so it is read once for everybody and goes with it. Only for ones nobody moves afterwards (the map's). Without a rendering device
# (--headless, OpenGL) it is read on the spot. Depends on: nothing. Check: tests/mesh_places_test.tscn.
class_name MeshPlaces
extends RefCounted

const META := &"places"
const MOVED := &"places_now"
const PER_FRAME := 12

static var _asked := {}   # instance id of a MultiMesh on its way -> process frame
static var _frame := -1
static var _started := 0
static var waited := 0    # how often at() had to stop for the card after all (tests: 0)


static func known(mm: MultiMesh) -> bool:
	if mm == null or mm.instance_count == 0 or mm.has_meta(META):
		return true
	var rd := RenderingServer.get_rendering_device()
	var card := RenderingServer.multimesh_get_buffer_rd_rid(mm.get_rid()) if rd else RID()
	if not card.is_valid():
		mm.set_meta(META, mm.buffer)
		return true
	var id := mm.get_instance_id()
	var now := Engine.get_process_frames()
	if _asked.has(id) and now - int(_asked[id]) < 300:   # (never came back: ask again)
		return false
	if now != _frame:
		_frame = now
		_started = 0
	if _started >= PER_FRAME:
		return false
	_started += 1
	_asked[id] = now
	rd.buffer_get_data_async(card, _arrived.bind(id), 0, mm.instance_count * stride(mm) * 4)
	return false


static func _arrived(data: PackedByteArray, id: int) -> void:
	_asked.erase(id)
	var mm := instance_from_id(id) as MultiMesh
	if mm and not data.is_empty():
		mm.set_meta(META, data.to_float32_array())


# Numbers per copy: 3 rows of 4 for the transform, then colour, then custom data.
static func stride(mm: MultiMesh) -> int:
	return 12 + (4 if mm.use_colors else 0) + (4 if mm.use_custom_data else 0)


static func at(mm: MultiMesh, i: int) -> Transform3D:
	var b := _numbers(mm)
	var k := i * stride(mm)
	if b.size() < k + 12:   # (nothing on the card: a list that was saved empty)
		return Transform3D()
	return Transform3D(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10]), Vector3(b[k + 3], b[k + 7], b[k + 11]))


static func custom(mm: MultiMesh, i: int) -> Color:
	var b := _numbers(mm)
	var k := i * stride(mm) + (16 if mm.use_colors else 12)
	if b.size() < k + 4:
		return Color()
	return Color(b[k], b[k + 1], b[k + 2], b[k + 3])


# Puts one copy somewhere else (set_instance_transform would fetch the whole list from the card first). at() goes on saying where it stood on the map.
static func move(mm: MultiMesh, i: int, xf: Transform3D) -> void:
	var b: PackedFloat32Array = mm.get_meta(MOVED) if mm.has_meta(MOVED) else _numbers(mm).duplicate()
	var k := i * stride(mm)
	if b.size() < k + 12:
		return
	for row in 3:
		b[k + row * 4] = xf.basis.x[row]
		b[k + row * 4 + 1] = xf.basis.y[row]
		b[k + row * 4 + 2] = xf.basis.z[row]
		b[k + row * 4 + 3] = xf.origin[row]
	mm.set_meta(MOVED, b)
	mm.buffer = b


static func _numbers(mm: MultiMesh) -> PackedFloat32Array:
	if not mm.has_meta(META):
		waited += 1
		mm.set_meta(META, mm.buffer)
	return mm.get_meta(META)
