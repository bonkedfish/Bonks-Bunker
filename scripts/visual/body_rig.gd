# BodyRig - D-214 where a rig's body parts are: which bone is the pelvis, chest, head, upper arm ... of a Mixamo,
# MakeHuman or kit skeleton, which way each of them faces (from the rest pose, so any bone roll works), and the bones in
# between that share a bend (lower spine, neck). Read once per model and shared by every body of that model.
# Used by HitReact (springs), Ragdoll (falls) and the hit test part_at(). All vectors are in skeleton space.
# Part names, bone names and sizes: data/tuning/ragdoll.json "parts". Depends on: HumanoidRetarget.canon, DataLoader.
class_name BodyRig
extends RefCounted

const DATA_PATH := "res://data/tuning/ragdoll.json"

class Part:
	var name := ""
	var d: Dictionary           # its entry in ragdoll.json
	var bone := -1
	var tip := -1               # bone at its far end (-1: none)
	var mid := -1               # chest: the neck bone, its box reaches toward it
	var foot := -1              # calves: the foot bone, toe bone
	var toe := -1
	var parent := -1            # index in parts
	var between := PackedInt32Array()  # bones between the parent part and this one, parent first
	var rest_rot := Quaternion.IDENTITY  # bone rest, skeleton space
	var foot_limp := Quaternion.IDENTITY # foot's local rotation when it hangs loose

static var _t: Dictionary = {}
static var _rigs: Dictionary = {}  # model id -> BodyRig (null when the skeleton isn't a person)

var parts: Array[Part] = []
var by_name := {}              # part name -> index
var up := Vector3.UP
var right := Vector3.RIGHT
var fwd := Vector3.FORWARD


static func tuning() -> Dictionary:
	if _t.is_empty():
		_t = DataLoader.load_json(DATA_PATH)
	return _t


static func of(model_id: String, skel: Skeleton3D) -> BodyRig:
	if skel == null:
		return null
	var key := "%s:%d" % [model_id, skel.get_bone_count()]
	if not _rigs.has(key):
		var r := BodyRig.new()
		_rigs[key] = r if r._read(skel) else null
	return _rigs[key]


func _read(skel: Skeleton3D) -> bool:
	var ids := {}
	for i in skel.get_bone_count():
		var n := HumanoidRetarget.canon(skel.get_bone_name(i))
		if not ids.has(n):
			ids[n] = i
	var table: Dictionary = tuning().parts
	for key: String in table:
		var p := Part.new()
		p.name = key
		p.d = table[key]
		p.bone = _first(ids, p.d.bones)
		if p.bone < 0:
			return false
		p.tip = _first(ids, p.d.get("to", []))
		p.mid = _first(ids, p.d.get("mid", []))
		p.foot = _first(ids, p.d.get("foot", []))
		p.toe = _first(ids, p.d.get("toe", []))
		p.parent = int(by_name.get(str(p.d.get("parent", "")), -1))
		p.rest_rot = skel.get_bone_global_rest(p.bone).basis.orthonormalized().get_rotation_quaternion()
		for b: String in p.d.get("between", []):
			if ids.has(b):
				p.between.append(int(ids[b]))
		by_name[key] = parts.size()
		parts.append(p)
	var at := func(part: String) -> Vector3: return skel.get_bone_global_rest(parts[by_name[part]].bone).origin
	up = ((at.call("head") as Vector3) - (at.call("pelvis") as Vector3)).normalized()
	right = (at.call("thigh_r") as Vector3) - (at.call("thigh_l") as Vector3)
	right = (right - up * right.dot(up)).normalized()
	fwd = up.cross(right)
	for p in parts:
		if p.foot >= 0:
			var calf := skel.get_bone_global_rest(p.bone).basis.orthonormalized()
			var foot := skel.get_bone_global_rest(p.foot).basis.orthonormalized()
			var droop := Basis(right, -deg_to_rad(float(tuning().foot_droop_deg)))
			p.foot_limp = (calf.inverse() * droop * foot).get_rotation_quaternion()
	return true


static func _first(ids: Dictionary, names: Array) -> int:
	for n: String in names:
		if ids.has(n):
			return int(ids[n])
	return -1


func bone(part: String) -> int:
	return parts[by_name[part]].bone


# The part whose middle line passes nearest a shot that ended at `at` going along `dir` (both skeleton space).
func part_at(skel: Skeleton3D, at: Vector3, dir: Vector3) -> int:
	var best := 0
	var best_d := INF
	for i in parts.size():
		var p := parts[i]
		var pose := skel.get_bone_global_pose(p.bone)
		var a := pose.origin
		var b := a
		if p.tip >= 0:
			b = skel.get_bone_global_pose(p.tip).origin
		elif p.mid >= 0:  # the chest: up to the neck, however it stoops
			b = a.lerp(skel.get_bone_global_pose(p.mid).origin, 0.85)
		elif p.name == "head":
			b = a + (pose.basis.orthonormalized() * Basis(p.rest_rot).inverse()) * up * 0.12
		var thick: float = {"chest": 0.15, "pelvis": 0.13, "head": 0.1}.get(p.name, 0.04)
		for k in 4:
			var q := a.lerp(b, k / 3.0)
			var s := clampf((q - at).dot(dir), -0.4, 0.6)  # the shot ended on the hit capsule; a head can stick out of it
			var dist := (at + dir * s).distance_to(q) - thick
			if dist < best_d:
				best_d = dist
				best = i
	return best
