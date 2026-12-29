# LateBody - D-221: gives a standing person (landmark residents, futsal players) his body only when a camera comes within NEAR_M, with files and clips prepared
# in the background first, at most one body a frame in the whole game. Before, all of them were built while the game started (futsal 2 s, Chillers HQ 0.7 s)
# and their textures stayed in video memory. Looks only: the node, its collider and its RPCs are there from the start. Frees itself when done.
# Depends on: CharacterAnimator (warm_clips, is_warm, set_model), LookFiles.
class_name LateBody
extends Node

const NEAR_M := 160.0
const CHECK_S := 0.3

static var _last_frame := -1

var _anim: CharacterAnimator
var _id := ""
var _extra: Dictionary = {}
var _done := Callable()
var _check_in := 0.0
var _asked := false


# done(ok: bool) is called once the body stands.
static func dress(anim: CharacterAnimator, id: String, extra := {}, done := Callable()) -> void:
	var l := LateBody.new()
	l._anim = anim
	l._id = id
	l._extra = extra
	l._done = done
	l._check_in = randf() * CHECK_S
	anim.add_child(l, false, INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	_check_in -= delta
	if not _asked:
		if _check_in > 0.0:
			return
		_check_in = CHECK_S
		var cam := get_viewport().get_camera_3d()
		if cam == null or cam.global_position.distance_squared_to(_anim.global_position) > NEAR_M * NEAR_M:
			return
		_asked = true
		CharacterAnimator.warm_clips([_id], false)
		CharacterAnimator.warm_next(_id)
		LookFiles.prepare(_id)
	if not CharacterAnimator.is_warm(_id) or not LookFiles.is_ready(_id) or _last_frame == Engine.get_process_frames():
		return
	_last_frame = Engine.get_process_frames()
	var ok := _anim.set_model(_id, false, _extra)
	if _done.is_valid():
		_done.call(ok)
	queue_free()
