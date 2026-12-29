# NavWalk - D-227: a zombie's path over the walk map, in place of a NavigationAgent3D, with the same names. The agent asks for a new path by itself whenever the map
# changed anywhere - so every map cell that came or went made all 48 zombies ask in the same tick (0.85 ms each: single frames of 30-83 ms on a ride).
# Here a path is asked for only when there is a new goal, when the body was pushed off its way, or when the map changed AND the path did not reach the goal;
# all bodies together for about BUDGET_US a tick, the rest in the next ones. Until the new path is there the body goes on along the old one.
# Depends on: NavigationServer3D (the world's default map). Used by Zombie; NavStep walks along it.
class_name NavWalk
extends RefCounted

const BUDGET_US := 1500
const AGAIN_MS := 400      # no way found: so long until the next try
const OFF_WAY_M := 5.0     # farther from the path than that: a new one

var target_position := Vector3.ZERO:
	set(value):
		target_position = value
		_wants = true
		_finished = false
		_at_end = false
var path_desired_distance := 0.6
var target_desired_distance := 0.8
var path_height_offset := 0.0
var path_search_max_polygons := 0:
	set(value):
		_ask.path_search_max_polygons = value

static var _tick := -1
static var _spent := 0
static var asked := 0      # paths so far (tests)

var _body: Node3D
var _path := PackedVector3Array()
var _i := 0
var _wants := false
var _finished := true
var _at_end := false
var _map_seen := 0
var _retry_ms := 0
var _ask := NavigationPathQueryParameters3D.new()
var _got := NavigationPathQueryResult3D.new()


func _init(body: Node3D) -> void:
	_body = body
	_ask.metadata_flags = NavigationPathQueryParameters3D.PATH_METADATA_INCLUDE_NONE


func get_navigation_map() -> RID:
	return _body.get_world_3d().navigation_map


func get_current_navigation_path() -> PackedVector3Array:
	return _path


func get_final_position() -> Vector3:
	return _path[-1] if not _path.is_empty() else _body.global_position


func is_navigation_finished() -> bool:
	_update()
	return _finished


func get_next_path_position() -> Vector3:
	_update()
	return _path[_i] - Vector3.UP * path_height_offset if not _path.is_empty() else _body.global_position


func _update() -> void:
	if _finished:
		return
	var at := _body.global_position
	if at.distance_squared_to(target_position) < target_desired_distance * target_desired_distance:
		_finished = true
		_wants = false
		return
	if not _wants:
		if _path.is_empty():
			_wants = Time.get_ticks_msec() >= _retry_ms
		elif _i > 0 and Geometry3D.get_closest_point_to_segment(at, _path[_i - 1], _path[_i]).distance_squared_to(at) > OFF_WAY_M * OFF_WAY_M:
			_wants = true
		elif _at_end or _path[-1].distance_squared_to(target_position) > target_desired_distance * target_desired_distance:
			_wants = NavigationServer3D.map_get_iteration_id(get_navigation_map()) != _map_seen
	if _wants:
		_find(at)
	if _path.is_empty():
		return
	while not _at_end and (_path[_i] - Vector3.UP * path_height_offset).distance_squared_to(at) < path_desired_distance * path_desired_distance:
		if _i >= _path.size() - 1:
			_at_end = true
		else:
			_i += 1
	if _at_end and not _wants and _path[-1].distance_squared_to(target_position) > target_desired_distance * target_desired_distance:
		_finished = true   # as far as one can get


func _find(at: Vector3) -> void:
	var now := Engine.get_physics_frames()
	if _tick != now:
		_tick = now
		_spent = 0
	if _spent >= BUDGET_US:
		return
	var t := Time.get_ticks_usec()
	_ask.map = get_navigation_map()
	_ask.start_position = at
	_ask.target_position = target_position
	NavigationServer3D.query_path(_ask, _got)
	_path = _got.path
	_i = 0
	_wants = false
	_at_end = false
	_map_seen = NavigationServer3D.map_get_iteration_id(_ask.map)
	_retry_ms = Time.get_ticks_msec() + AGAIN_MS
	asked += 1
	_spent += Time.get_ticks_usec() - t
