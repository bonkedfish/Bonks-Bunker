# HandPose - D-213 one hand's fingers and where it sits on the thing it holds, for any rig with finger bones
# (MakeHuman, Mixamo). data/weapons/hand_grips.json (fitted to the weapon meshes by tools/hands/solve_grips.py) gives per
# weapon and hand: "at" / "rot" = the hand frame in the weapon's space (metres, degrees; grip at 0, x right, y up,
# -z muzzle) and "curl" = finger angles. Hand frame: origin halfway wrist -> middle knuckle, Y toward the knuckles, Z out
# of the palm. Curl: [knuckle, middle, tip flex, spread], thumb [base, middle, tip, abduct, roll], degrees from rest.
# "poses" are free hands (relaxed, fist, what a reload grabs) with "hold" = the point between the fingers (hand frame).
# find() once per skeleton and side; then wrist() turns a hand frame into the hand bone's pose, curl() sets the fingers.
# Presentation only, no per-frame allocation. Depends on: DataLoader, ArmIK.bone.
class_name HandPose
extends RefCounted

const PATH := "res://data/weapons/hand_grips.json"
const FINGERS := ["thumb", "index", "middle", "ring", "pinky"]
const MIXAMO := ["Thumb", "Index", "Middle", "Ring", "Pinky"]


class Grip:
	extends RefCounted
	var at := Vector3.ZERO
	var rot := Quaternion.IDENTITY
	var hold := Vector3.ZERO
	var curl := PackedFloat32Array()  # radians, 5 per finger

	func _init() -> void:
		curl.resize(25)

	func set_from(o: Grip) -> void:
		at = o.at
		rot = o.rot
		hold = o.hold
		for i in 25:
			curl[i] = o.curl[i]

	func blend(o: Grip, t: float) -> void:
		at = at.lerp(o.at, t)
		rot = rot.slerp(o.rot, t)
		for i in 25:
			curl[i] = lerpf(curl[i], o.curl[i], t)


static var _data: Dictionary = {}
static var _grips: Dictionary = {}

var valid := false
var hand := -1
var frame := Transform3D.IDENTITY  # the hand frame in the hand bone's space (skeleton units)
var palm := 0.1                    # wrist -> middle knuckle, skeleton units
var _bones := PackedInt32Array()   # 5 x 3
var _rest: Array[Quaternion] = []
var _ax: Array[Basis] = []         # flex / along / spread axes in each finger bone's space


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(PATH)
		var bad := problems(_data)
		if not bad.is_empty():
			push_error("hand_grips.json: " + ", ".join(bad))
	return _data


static func problems(d: Dictionary) -> PackedStringArray:
	var bad := PackedStringArray()
	var all := {}
	for w: String in d.get("grips", {}):
		for s: String in d.grips[w]:
			all[w + "." + s] = d.grips[w][s]
	for p: String in d.get("poses", {}):
		all["poses." + p] = d.poses[p]
	for k: String in all:
		var g: Dictionary = all[k]
		for f: String in g.get("curl", {}):
			if not f in FINGERS or (g.curl[f] as Array).size() < 4:
				bad.append(k + ".curl." + f)
		if (g.get("rot", [0, 0, 0]) as Array).size() != 3 or (g.get("at", [0, 0, 0]) as Array).size() != 3:
			bad.append(k + " at / rot")
	for k: String in ["relaxed", "fist"]:
		if not d.get("poses", {}).has(k):
			bad.append("poses.%s missing" % k)
	return bad


# The grip of weapon `id` for "left" / "right", null if that hand doesn't hold it. "pose:<name>": a free hand.
static func grip(id: String, side: String) -> Grip:
	var key := id + "/" + side
	if not _grips.has(key):
		var d: Dictionary = data().poses.get(id.trim_prefix("pose:"), {}) if id.begins_with("pose:") \
			else data().grips.get(id, {}).get(side, {})
		_grips[key] = null if d.is_empty() else _read(d, side)
	return _grips[key]


static func _read(d: Dictionary, side: String) -> Grip:
	var g := Grip.new()
	g.at = GunPose._v3(d.get("at", [0, 0, 0]))
	g.rot = Basis.from_euler(GunPose._v3(d.get("rot_" + side, d.get("rot", [0, 0, 0]))) * (PI / 180.0)).get_rotation_quaternion()
	g.hold = GunPose._v3(d.get("hold", [0, 0, 0]))
	if side == "left":
		g.hold.x = -g.hold.x  # poses are written for the right hand
	for f in 5:
		var c: Array = d.get("curl", {}).get(FINGERS[f], [0, 0, 0, 0])
		for i in c.size():
			var mirror: bool = side == "left" and i > 2 and d.has("hold")
			g.curl[f * 5 + i] = deg_to_rad(float(c[i])) * (-1.0 if mirror else 1.0)
	return g


static func find(skel: Skeleton3D, side: String) -> HandPose:
	var p := HandPose.new()
	if skel == null:
		return p
	var mx := "Left" if side == "left" else "Right"
	var mh := "_l" if side == "left" else "_r"
	p.hand = ArmIK.bone(skel, "hand" + mh)
	var mixamo := p.hand < 0
	if mixamo:
		p.hand = ArmIK.bone(skel, mx + "Hand")
	if p.hand < 0:
		return p
	for f in 5:
		for j in 3:
			var b := ArmIK.bone(skel, "%sHand%s%d" % [mx, MIXAMO[f], j + 1] if mixamo else "%s_0%d%s" % [FINGERS[f], j + 1, mh])
			if b < 0:
				return p
			p._bones.append(b)
			p._rest.append(skel.get_bone_rest(b).basis.get_rotation_quaternion())
	var hg := skel.get_bone_global_rest(p.hand)
	var o := hg.origin
	var mid := skel.get_bone_global_rest(p._bones[6]).origin
	var y := (mid - o).normalized()
	var x := skel.get_bone_global_rest(p._bones[3]).origin - skel.get_bone_global_rest(p._bones[12]).origin
	if side == "left":
		x = -x
	x = (x - y * x.dot(y)).normalized()
	var z := x.cross(y)
	p.palm = o.distance_to(mid)
	p.frame = hg.affine_inverse() * Transform3D(Basis(x, y, z), (o + mid) * 0.5)
	p.frame.basis = p.frame.basis.orthonormalized()
	for i in 15:
		if not mixamo:  # MakeHuman: the bones' own X flexes, Z spreads
			p._ax.append(Basis.IDENTITY)
			continue
		var g := skel.get_bone_global_rest(p._bones[i])
		var along := skel.get_bone_global_rest(p._bones[i + 1]).origin - g.origin if i % 3 < 2 \
			else g.origin - skel.get_bone_global_rest(p._bones[i - 1]).origin
		along = along.normalized()
		var out := z if i > 2 else (z + x * (-0.8 if side == "right" else 0.8)).normalized()  # a thumb faces the fingers
		out = (out - along * out.dot(along)).normalized()
		p._ax.append(g.basis.orthonormalized().inverse() * Basis(along.cross(out), along, out))
	p.valid = true
	return p


# The hand bone's pose (skeleton space) that puts the hand frame at `at` (skeleton space, unit axes).
func wrist(at: Transform3D) -> Transform3D:
	return at * frame.affine_inverse()


# Sets all finger bones; `pull` 0..1 bends the index finger by `trigger` (radians: knuckle, middle, tip) on top.
func curl(skel: Skeleton3D, g: Grip, pull := 0.0, trigger := Vector3.ZERO) -> void:
	for i in 15:
		var f := i / 3
		var j := i % 3
		var a := g.curl[f * 5 + j]
		if f == 1 and pull > 0.0:
			a += trigger[j] * pull
		var q := Quaternion(Vector3.RIGHT, a)
		if j == 0:
			q = Quaternion(Vector3.BACK, g.curl[f * 5 + 3]) * q
			if f == 0:
				q = q * Quaternion(Vector3.UP, g.curl[4])
		var ax := _ax[i].get_rotation_quaternion()
		skel.set_bone_pose_rotation(_bones[i], _rest[i] * ax * q * ax.inverse())
