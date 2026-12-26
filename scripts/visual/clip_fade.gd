# ClipFade - D-214: eases a body from the clip it leaves into the next one, bone by bone, the short way round. Godot's own
# cross-fade turned arms the long way (a hand jumped 30 cm in a frame, shuffle -> brisk walk) and did not fade at all from
# a clip that had ended (getting up -> walking: feet jumped half a metre). The pose left behind is read from the old clip
# once, at the change; while it fades every bone costs one slerp. CharacterAnimator owns one per body with human legs.
# Presentation only. Depends on: Skeleton3D, Animation.
class_name ClipFade
extends RefCounted

static var _tracks := {}  # animation id -> [rotation track per bone, position track per bone] (-1 none)

var _paths: Array[NodePath] = []
var _rot: Array[Quaternion] = []
var _last: Array[Quaternion] = []
var _has := PackedByteArray()
var _pelvis := -1
var _pos := Vector3.ZERO
var _left := 0.0
var _total := 0.2
var _fresh := false


func setup(skel: Skeleton3D, skel_path: String, pelvis: int) -> void:
	_pelvis = pelvis
	_left = 0.0
	_paths.clear()
	_rot.resize(skel.get_bone_count())
	_last.resize(skel.get_bone_count())
	_has.resize(skel.get_bone_count())
	for i in skel.get_bone_count():
		_paths.append(NodePath(skel_path + ":" + skel.get_bone_name(i)))


# Call at a change of clip, before the new one plays: `a` at `at` is what the body shows now.
func start(a: Animation, at: float, seconds: float) -> void:
	var tr := _tracks_of(a)
	var mid := _share() if _left > 0.0 and not _fresh else 1.0  # changed again half way: from where it had got to
	for i in _rot.size():
		var t: int = tr[0][i]
		var had := _has[i] == 1 and mid < 1.0
		_has[i] = 1 if t >= 0 else 0
		if t >= 0:
			var q := a.rotation_track_interpolate(t, at)
			_rot[i] = _rot[i].slerpni(same_side(_last[i], q), mid).normalized() if had else q
	if _pelvis >= 0 and tr[1] >= 0:
		var p := a.position_track_interpolate(tr[1], at)
		_pos = _pos.lerp(p, mid)
	_fresh = true
	_total = seconds
	_left = seconds


func stop() -> void:
	_left = 0.0


# Right after the new clip was sampled.
func apply(skel: Skeleton3D, delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		return
	var share := _share()
	for i in _rot.size():
		if _has[i] == 1:
			var now := skel.get_bone_pose_rotation(i)
			_last[i] = same_side(_rot[i] if _fresh else _last[i], now)
			skel.set_bone_pose_rotation(i, _rot[i].slerpni(_last[i], share).normalized())
	_fresh = false
	if _pelvis >= 0:
		skel.set_bone_pose_position(_pelvis, _pos.lerp(skel.get_bone_pose_position(_pelvis), share))


# `q` as the quaternion next to `near` (q and -q are the same turn). Followed frame by frame, a fade keeps the way round it
# set out on; picked anew each frame, an arm half a turn away flips over (a hand jumped 1 m).
static func same_side(near: Quaternion, q: Quaternion) -> Quaternion:
	return -q if near.dot(q) < 0.0 else q


func _share() -> float:
	return smoothstep(0.0, 1.0, 1.0 - _left / _total)


func _tracks_of(a: Animation) -> Array:
	var key := "%d:%s" % [a.get_instance_id(), _paths[0]]
	if not _tracks.has(key):
		var rot := PackedInt32Array()
		for p in _paths:
			rot.append(a.find_track(p, Animation.TYPE_ROTATION_3D))
		_tracks[key] = [rot, a.find_track(_paths[_pelvis], Animation.TYPE_POSITION_3D) if _pelvis >= 0 else -1]
	return _tracks[key]
