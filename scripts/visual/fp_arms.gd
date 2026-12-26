# FpArms - D-213 the local player's own forearms and hands in first person. build() turns a freshly dressed MakeHuman
# body (CharacterAnimator, first person) into arms only: skin and sleeves keep their vertices (so baked shading tables
# still fit) but only the triangles from mid upper arm to fingertips are drawn, without shadows; everything else is
# hidden; the skin gets the close-up hand detail map. pose() then places both hands on the weapon each frame:
# grip data (HandPose) -> hand -> forearm coming from an "elbow anchor" off the lower corner of the view -> upper arm.
# The forearm takes the hand's whole roll, so nothing twists at the wrist. Hands blend to a free pose (left 0..1), to
# what a reload holds (grab names -> hand_grips.json "grabs"), and to fists. Space: metres, the animator's own node (camera).
# Numbers: data/weapons/hand_grips.json "fp". No per-frame allocation. Depends on: HandPose, ArmIK, CharacterShading.
class_name FpArms
extends RefCounted

const HAND_SHADER := "res://shaders/skin_hands.gdshader"

static var _cuts: Dictionary = {}  # source mesh id -> arms-only mesh

var _skel: Skeleton3D
var _sides: Array[ArmSide] = []
var open_right := 0.0  # 1 = the right hand has let go (a thrown disc): fingers open where they are


class ArmSide:
	extends RefCounted
	var name := ""
	var hand: HandPose
	var upper := -1
	var lower := -1
	var upper_len := 0.0
	var lower_len := 0.0
	var upper_rest := Basis.IDENTITY   # lower arm / hand rest basis in their parents, and the way to the child
	var lower_rest := Basis.IDENTITY
	var hand_rest := Basis.IDENTITY
	var to_lower := Vector3.UP
	var to_hand := Vector3.UP
	var anchor := Vector3.ZERO         # hand near / far from the eye
	var anchor_far := Vector3.ZERO
	var shoulder := Vector3.ZERO
	var cur := HandPose.Grip.new()     # what the hand does this frame (weapon space)
	var free := HandPose.Grip.new()
	var grab: HandPose.Grip            # last thing grabbed
	var grab_t := 0.0


static func numbers() -> Dictionary:
	return HandPose.data().get("fp", {})


# Null when the model has no MakeHuman hands (kit survivors keep the old way).
static func build(model: Node3D, skel: Skeleton3D) -> FpArms:
	if skel == null or skel.find_bone("index_01_r") < 0 or HandPose.data().is_empty():
		return null
	var a := FpArms.new()
	a._skel = skel
	for s: String in ["right", "left"]:
		var side := ArmSide.new()
		side.name = s
		side.hand = HandPose.find(skel, s)
		side.lower = skel.get_bone_parent(side.hand.hand)
		side.upper = skel.get_bone_parent(side.lower)
		var lo := skel.get_bone_rest(side.lower)
		var hr := skel.get_bone_rest(side.hand.hand)
		side.lower_rest = lo.basis.orthonormalized()
		side.hand_rest = hr.basis.orthonormalized()
		side.to_lower = lo.origin.normalized()
		side.to_hand = hr.origin.normalized()
		side.upper_len = lo.origin.length()
		side.lower_len = hr.origin.length()
		side.anchor = GunPose._v3(numbers().get("anchor_" + s, [0.3, -0.4, 0.1]))
		side.anchor_far = GunPose._v3(numbers().get("anchor_%s_far" % s, [0.3, -0.5, 0.0]))
		side.shoulder = GunPose._v3(numbers().get("shoulder_" + s, [0.2, -0.3, 0.2]))
		a._sides.append(side)
	model.scale = Vector3.ONE
	model.scale = Vector3.ONE * (float(numbers().get("palm_m", 0.108)) / (a._sides[0].hand.palm * _scale_to(model, skel)))
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("gear") or mi.skin == null:
			continue
		var cut := _cut(mi, skel)
		mi.visible = cut != null
		if cut == null:
			continue
		var mats: Array[Material] = []
		for i in mi.mesh.get_surface_count():
			mats.append(mi.get_active_material(i))
		mi.mesh = cut
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)  # posed away from the body: never culled
		for i in cut.get_surface_count():
			mi.set_surface_override_material(i, _hand_material(mats[int(cut.get_meta("src")[i])]))
	return a


# The skeleton's scale under `model` (the FBX carries centimetres in a parent).
static func _scale_to(model: Node3D, skel: Skeleton3D) -> float:
	var s := 1.0
	var n: Node = skel
	while n != null and n != model:
		s *= (n as Node3D).scale.x
		n = n.get_parent()
	return s


static func _hand_material(m: Material) -> Material:
	if not (m is ShaderMaterial and (m as ShaderMaterial).shader.resource_path.ends_with("skin_detail.gdshader")) \
			or not ResourceLoader.exists(HAND_SHADER):
		return m
	var h := m.duplicate() as ShaderMaterial
	h.shader = load(HAND_SHADER)
	h.set_shader_parameter("hand_detail", load(str(numbers().detail)))
	for k: String in numbers().get("skin", {}):
		h.set_shader_parameter(k, float(numbers().skin[k]))
	return h


# The mesh with only the triangles beyond arm_from (0 shoulder .. 1 elbow) of either upper arm; null if none.
static func _cut(mi: MeshInstance3D, skel: Skeleton3D) -> ArrayMesh:
	var src := mi.mesh
	var key := src.get_instance_id()
	if _cuts.has(key):
		return _cuts[key]
	var kind := PackedInt32Array()  # per bind: 0 no arm, 1 / 2 right / left upper arm, 3 beyond the elbow
	for b in mi.skin.get_bind_count():
		var bone := mi.skin.get_bind_bone(b)
		if bone < 0:
			bone = skel.find_bone(mi.skin.get_bind_name(b))
		var k := 0
		while bone >= 0:
			var n := skel.get_bone_name(bone)
			if n.begins_with("lowerarm"):
				k = 3
				break
			if n.begins_with("upperarm"):
				k = 1 if n.ends_with("_r") else 2
				break
			bone = skel.get_bone_parent(bone)
		kind.append(k)
	var from := float(numbers().get("arm_from", 0.5))
	var ends := [_along(skel, "_r"), _along(skel, "_l")]
	var out := ArrayMesh.new()
	var srcs := []
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / maxi(v.size(), 1)
		var keep := PackedByteArray()
		keep.resize(v.size())
		for i in v.size():
			var best := 0.0
			var bk := 0
			var bind := 0
			var body := 0.0  # weight on bones that stay with the hidden body: such a vertex would trail behind as a spike
			for j in per:
				if kind[bones[i * per + j]] == 0:
					body += w[i * per + j]
				if w[i * per + j] > best:
					best = w[i * per + j]
					bind = bones[i * per + j]
					bk = kind[bind]
			if bk == 1 or bk == 2:
				var bone := mi.skin.get_bind_bone(bind)
				if bone < 0:
					bone = skel.find_bone(mi.skin.get_bind_name(bind))
				var p := skel.get_bone_global_rest(bone) * (mi.skin.get_bind_pose(bind) * v[i])
				var e: Array = ends[bk - 1]
				if (p - (e[0] as Vector3)).dot(e[1]) < from:
					bk = 0
			keep[i] = 1 if bk > 0 and body < 0.02 else 0
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if keep[idx[t]] + keep[idx[t + 1]] + keep[idx[t + 2]] == 3:
				kept.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if kept.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		srcs.append(s)
	out.set_meta("src", srcs)
	_cuts[key] = out if not srcs.is_empty() else null
	return _cuts[key]


# [shoulder, direction to the elbow / length] in skeleton space at rest.
static func _along(skel: Skeleton3D, side: String) -> Array:
	var a := skel.get_bone_global_rest(skel.find_bone("upperarm" + side)).origin
	var b := skel.get_bone_global_rest(skel.find_bone("lowerarm" + side)).origin
	return [a, (b - a) / (b - a).length_squared()]


# Triangles drawn (tests).
func triangles() -> int:
	var n := 0
	for mi: MeshInstance3D in _skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin and mi.visible:
			for s in mi.mesh.get_surface_count():
				n += (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
	return n


# Both hands on weapon `id` whose mesh sits at `held` (unit scale). left: 0 on it .. 1 free; left_at / right_at: metres in
# weapon axes from the support point / the grip; grab names say what the hand is on there; trigger 0..1.
func pose(delta: float, node_to_skel: Transform3D, held: Transform3D, id: String, left: float, support: Vector3,
		left_at: Vector3, right_at: Vector3, left_grab: String, right_grab: String, trigger: float) -> void:
	var w := Transform3D(held.basis.orthonormalized(), held.origin)
	var r := _sides[0]
	var l := _sides[1]
	var gr := HandPose.grip(id, "right")
	if gr == null:
		gr = HandPose.grip("pose:fist", "right")
	r.cur.set_from(gr)
	r.cur.at += right_at
	if open_right > 0.0:
		var relaxed := HandPose.grip("pose:relaxed", "right")
		for i in 25:
			r.cur.curl[i] = lerpf(r.cur.curl[i], relaxed.curl[i], open_right)
	_grab(r, right_grab, right_at, delta)
	var gl := HandPose.grip(id, "left")
	if gl != null:
		l.cur.set_from(gl)
		l.cur.at += left_at
	_grab(l, left_grab, support + left_at, delta)
	_free(l, w)
	if gl == null:
		l.cur.set_from(l.free)
	elif left > 0.0:
		l.cur.blend(l.free, clampf(left, 0.0, 1.0))
	_place(r, node_to_skel, w * Transform3D(Basis(r.cur.rot), r.cur.at), trigger)
	_place(l, node_to_skel, w * Transform3D(Basis(l.cur.rot), l.cur.at), 0.0)


# Two fists at the given places (camera space): origin = middle of the fist, -Z the way it punches, +Y back of the hand.
func pose_fists(node_to_skel: Transform3D, fist_r: Transform3D, fist_l: Transform3D) -> void:
	for s in _sides:
		var g := HandPose.grip("pose:fist", s.name)
		s.cur.set_from(g)
		var f := fist_r if s.name == "right" else fist_l
		var b := f.basis.orthonormalized()
		b = Basis(-b.x, -b.z, -b.y)
		_place(s, node_to_skel, Transform3D(b, f.origin - b * g.hold), 0.0, float(numbers().get("fist_follow", 0.8)))


# The hand moves onto the thing it grabs (its "hold" point there) and back off it over grab_s.
func _grab(s: ArmSide, what: String, at: Vector3, delta: float) -> void:
	var pose_id := str(numbers().get("grabs", {}).get(what, "")) if what != "" else ""
	var g: HandPose.Grip = HandPose.grip("pose:" + pose_id, s.name) if pose_id != "" else null
	if g != null:
		s.grab = g
	s.grab_t = move_toward(s.grab_t, 1.0 if g != null else 0.0, delta / maxf(float(numbers().get("grab_s", 0.12)), 0.01))
	if s.grab_t <= 0.0 or s.grab == null:
		return
	var e := s.grab_t * s.grab_t * (3.0 - 2.0 * s.grab_t)
	s.grab.at = at - s.grab.rot * s.grab.hold
	s.cur.blend(s.grab, e)


# The left hand let go: lowered out of view in camera space, written in weapon space for the blend.
func _free(s: ArmSide, w: Transform3D) -> void:
	var g := HandPose.grip("pose:relaxed", s.name)
	s.free.set_from(g)
	var inv := w.affine_inverse()
	s.free.at = inv * GunPose._v3(numbers().get("free_" + s.name, [-0.2, -0.45, -0.25]))
	s.free.rot = inv.basis.get_rotation_quaternion() * g.rot


func _place(s: ArmSide, n2s: Transform3D, hand_frame: Transform3D, trigger: float, follow := -1.0) -> void:
	var at := Transform3D((n2s.basis * hand_frame.basis).orthonormalized(), n2s * hand_frame.origin)
	var h := s.hand.wrist(at)
	var span: Array = numbers().get("near_far_m", [0.25, 0.6])
	var far := smoothstep(float(span[0]), float(span[1]), hand_frame.origin.length())
	var dir := (h.origin - n2s * s.anchor.lerp(s.anchor_far, far)).normalized()
	if follow < 0.0:
		follow = lerpf(float(numbers().get("forearm_follow", 0.35)), float(numbers().get("forearm_follow_far", 0.2)), far)
	dir = dir.slerp(at.basis.y, follow).normalized()
	var elbow := h.origin - dir * s.lower_len
	var lb := h.basis * s.hand_rest.inverse()  # the forearm as it would be with a straight wrist (all roll taken along)
	lb = Basis(Quaternion(lb * s.to_hand, dir)) * lb
	var up := (elbow - n2s * s.shoulder).normalized()
	var ub := lb * s.lower_rest.inverse()
	ub = ArmIK._arc(ub * s.to_lower, up) * ub
	_set_global(s.upper, _skel.get_bone_global_pose(_skel.get_bone_parent(s.upper)), Transform3D(ub, elbow - up * s.upper_len))
	_set_global(s.lower, Transform3D(ub, elbow - up * s.upper_len), Transform3D(lb, elbow))
	_set_global(s.hand.hand, Transform3D(lb, elbow), h)
	var tc: Array = numbers().get("trigger_deg", [3, 10, 6])
	s.hand.curl(_skel, s.cur, trigger, Vector3(float(tc[0]), float(tc[1]), float(tc[2])) * (PI / 180.0))


func _set_global(b: int, parent: Transform3D, want: Transform3D) -> void:
	var l := parent.affine_inverse() * want
	_skel.set_bone_pose_position(b, l.origin)
	_skel.set_bone_pose_rotation(b, l.basis.orthonormalized().get_rotation_quaternion())
