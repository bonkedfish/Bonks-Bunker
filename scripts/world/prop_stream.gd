# PropStream — 12-12 (D-189): holds a building's furniture / decor models as data (path, transform, shadows, visible_m)
# and only builds them while a camera is near the building: within load_m it loads the scenes on a background thread
# and adds a few models per frame (under PropLod); past unload_m it frees them all, so the textures of buildings
# nobody is in leave video memory. Visual only (collision stays with the landmark's boxes), so nothing is networked.
# Checks distance every check_s; nothing is allocated per frame while idle. Tuning: data/art/interior_props.json "stream".
# Depends on: PropFit (config), PropLod.
class_name PropStream
extends Node3D

const AHEAD_S := 4.0
const PROP_LOD := preload("res://scripts/world/prop_lod.gd")

@export var props: Array = []  # [path, Transform3D local to this node, shadows, visible_m]

var _box := AABB()
var _live: Array[Node3D] = []
var _next := 0            # next prop to add while loading in
var _wanted := false
var _cam_was := Vector3.INF
var _check_in := 0.0
var _scenes: Dictionary = {}  # path -> PackedScene, held only while built
var _cfg: Dictionary = {}


func add(path: String, t: Transform3D, shadows: bool, visible_m: float) -> void:
	props.append([path, t, shadows, visible_m])


func _ready() -> void:
	_cfg = PropFit.cfg().get("stream", {})
	_check_in = randf() * float(_cfg.get("check_s", 0.5))
	set_process(not props.is_empty())


func _process(delta: float) -> void:
	if _box.size == Vector3.ZERO and not props.is_empty():
		_box = AABB((props[0][1] as Transform3D).origin, Vector3.ZERO)
		for p: Array in props:
			_box = _box.expand((p[1] as Transform3D).origin)
	_check_in -= delta
	if _check_in <= 0.0:
		_check_in = float(_cfg.get("check_s", 0.5))
		var cam := get_viewport().get_camera_3d()
		var d := INF
		if cam:
			var at := cam.global_position
			d = _to_box(at)
			if _cam_was != Vector3.INF:  # D-221 on a motorcycle: where the camera will be in a few seconds counts too
				var v := (at - _cam_was) / float(_cfg.get("check_s", 0.5))
				if v.length() > 9.0 and v.length() < 90.0:
					d = minf(d, minf(_to_box(at + v * AHEAD_S * 0.5), _to_box(at + v * AHEAD_S)))
			_cam_was = at
		if not _wanted and d < float(_cfg.get("load_m", 45.0)):
			_wanted = true
			_next = 0
			for p: Array in props:
				var path := str(p[0])
				if not _scenes.has(path) and not ResourceLoader.has_cached(path):
					ResourceLoader.load_threaded_request(path)
				_scenes[path] = null
		elif _wanted and d > float(_cfg.get("unload_m", 70.0)):
			_unload()
	if _wanted and _next < props.size():
		_add_some(int(_cfg.get("per_frame", 6)))


func _to_box(at: Vector3) -> float:
	var lp := global_transform.affine_inverse() * at
	return lp.distance_to(lp.clamp(_box.position, _box.end))


func _add_some(n: int) -> void:
	while n > 0 and _next < props.size():
		var p: Array = props[_next]
		var ps := _scene(str(p[0]))
		if ps == null:
			return  # still loading: try again next frame
		_next += 1
		n -= 1
		var wrap := PROP_LOD.new()
		wrap.shadows = p[2]
		wrap.visible_m = p[3]
		wrap.transform = p[1]
		wrap.add_child(ps.instantiate())
		add_child(wrap)
		_live.append(wrap)


func _scene(path: String) -> PackedScene:
	var ps: PackedScene = _scenes.get(path)
	if ps:
		return ps
	if ResourceLoader.has_cached(path):
		ps = load(path) as PackedScene
	else:
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return null
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			ps = ResourceLoader.load_threaded_get(path) as PackedScene
		else:  # failed, or another streamer already took the result (then it's cached next frame)
			if ResourceLoader.has_cached(path):
				ps = load(path) as PackedScene
			elif st == ResourceLoader.THREAD_LOAD_FAILED:
				_next += 1  # skip a broken model rather than stall the rest
				return null
			else:
				ResourceLoader.load_threaded_request(path)
				return null
	_scenes[path] = ps
	return ps


func _unload() -> void:
	_wanted = false
	for n in _live:
		n.queue_free()
	_live.clear()
	_scenes.clear()
	_next = 0


# For tests: how many models are built right now.
func live_count() -> int:
	return _live.size()
