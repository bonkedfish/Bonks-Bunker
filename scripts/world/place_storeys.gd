# PlaceStoreys - D-226 of a big house with parts (tools/landmarks/places, "rects") only the storey you stand on is drawn: the meshes "Mesh_<material>_g?" / "_s?" of the other one are off while
# the camera is inside, except in the parts that look into a tall hall (open_to_both: letters). From outside both are drawn, as far as their own draw distance goes. Lamps stay on: they
# light only their own storey's layer. Ten checks a second, nothing allocated. Child of the landmark. Looks only, every peer for itself. Depends on: PlaceMesh's names.
extends Node3D

@export var rects: Array = []
@export var open_to_both: Array = []   # letters of parts

const MID := 3.45
const EYE := 0.4

var _low: Array[VisualInstance3D] = []
var _high: Array[VisualInstance3D] = []
var _casters: Array[VisualInstance3D] = []   # insides that throw shadows: only while the camera is in the house, walls and roof do it for those outside
var _was := -1
var _in := 0.0


func _ready() -> void:
	for n in get_parent().get_children():
		if n is MeshInstance3D and str(n.name).begins_with("Mesh_"):
			var zone := str(n.name).get_slice("_", str(n.name).get_slice_count("_") - 1)
			if zone[0] in ["g", "h", "s"] and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				_casters.append(n)
			if zone.length() == 2 and zone[1] in open_to_both:
				continue
			if zone.begins_with("s"):
				_high.append(n)
			elif zone.begins_with("g"):
				_low.append(n)


func _process(delta: float) -> void:
	_in -= delta
	if _in > 0.0:
		return
	_in = 0.1
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := (get_parent() as Node3D).to_local(cam.global_position)
	var now := 0  # outside: both
	if p.y > -0.5 and p.y < 6.9:
		for q: Array in rects:
			if p.x > float(q[0]) and p.x < float(q[2]) and p.z > float(q[1]) and p.z < float(q[3]) and (int(q[4]) == 2 or p.y < 3.4):
				now = 1 if p.y < MID + EYE else 2
				break
	if now == _was:
		return
	if (now == 0) != (_was == 0):
		for n: GeometryInstance3D in _casters:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if now == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_was = now
	for n in _low:
		n.visible = now != 2
	for n in _high:
		n.visible = now != 1
