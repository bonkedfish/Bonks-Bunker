# ClipOverlay - D-214 plays one animation clip on top of whatever pose a skeleton already has, by hand: apply() reads the
# clip at a time and eases the upper body and the legs toward it by separate amounts, so an attack can swing the arms
# while the walk carries on underneath. Fingers are left to the clip below. One reader per clip, shared by every body of
# the model. No nodes, no allocation per call. Depends on: HumanoidRetarget.canon.
class_name ClipOverlay
extends RefCounted

const LEGS := ["pelvis", "hips", "thigh", "calf", "foot", "ball", "upperleg", "lowerleg"]
const SKIP := ["thumb", "index", "middle", "ring", "pinky", "eye", "jaw", "tongue", "headtop"]

static var _made: Dictionary = {}  # Animation -> ClipOverlay

var _anim: Animation
var _tracks := PackedInt32Array()
var _bones := PackedInt32Array()
var _leg := PackedByteArray()
var _pos_track := -1
var _pos_bone := -1


static func of(anim: Animation, skel: Skeleton3D) -> ClipOverlay:
	if not _made.has(anim):
		var o := ClipOverlay.new()
		o._anim = anim
		for t in anim.get_track_count():
			var bone := skel.find_bone(str(anim.track_get_path(t).get_concatenated_subnames()))
			if bone < 0:
				continue
			var n := HumanoidRetarget.canon(skel.get_bone_name(bone))
			if _starts(n, SKIP):
				continue
			if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				o._tracks.append(t)
				o._bones.append(bone)
				o._leg.append(1 if _starts(n, LEGS) else 0)
			elif anim.track_get_type(t) == Animation.TYPE_POSITION_3D and n in ["pelvis", "hips", "body"]:
				o._pos_track = t
				o._pos_bone = bone
		_made[anim] = o
	return _made[anim]


static func _starts(n: String, list: Array) -> bool:
	for s: String in list:
		if n.begins_with(s):
			return true
	return false


# Eases the pose toward the clip at time t: upper 0..1 for torso, head and arms, legs 0..1 for pelvis and legs.
func apply(skel: Skeleton3D, t: float, upper: float, legs: float) -> void:
	for i in _tracks.size():
		var w := legs if _leg[i] == 1 else upper
		if w <= 0.001:
			continue
		var q := _anim.rotation_track_interpolate(_tracks[i], t)
		skel.set_bone_pose_rotation(_bones[i], q if w >= 0.999 else skel.get_bone_pose_rotation(_bones[i]).slerp(q, w))
	if _pos_track >= 0 and legs > 0.001:
		var p := _anim.position_track_interpolate(_pos_track, t)
		skel.set_bone_pose_position(_pos_bone, skel.get_bone_pose_position(_pos_bone).lerp(p, legs))
