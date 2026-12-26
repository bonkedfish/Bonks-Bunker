# EyeShine — two small glints on a zombie's head that catch the light at night (D-114). Presentation only.
# One shared mesh per model (both eyes, one draw call per zombie; D-212: each on that model's own eye, facing the way
# the head does - as a billboard the pair hung beside a turned head) and one shared additive, unshaded, fog-free material;
# drawn only within range_m (visibility range) and only while it's night: Dread calls set_night() a couple of
# times a second and every eye is shown or hidden when night crosses night_above.
# attach() returns the per-zombie pivot, which the zombie hides while it's dead or lying down.
# Depends on: HumanoidRetarget (bone names), data/tuning/scare.json "eyes" ("at": model id -> head-bone offset).
class_name EyeShine
extends RefCounted

static var _meshes: Dictionary = {}  # half the eye distance -> ArrayMesh
static var _eyes: Array[MeshInstance3D] = []
static var _on := false


static func attach(skel: Skeleton3D, t: Dictionary, model_id := "") -> Node3D:
	var head := -1
	for i in skel.get_bone_count():
		if HumanoidRetarget.canon(skel.get_bone_name(i)) == "head":  # D-214 any rig
			head = i
			break
	if head < 0:
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = skel.get_bone_name(head)
	skel.add_child(att)
	var pivot := Node3D.new()
	att.add_child(pivot)
	var sc := skel.global_basis.get_scale().x if skel.is_inside_tree() else 1.0
	var o: Array = (t.get("at", {}) as Dictionary).get(model_id, t.get("head_offset_m", [0.032, 0.09, 0.1]))
	pivot.position = Vector3(0.0, float(o[1]), float(o[2])) / maxf(sc, 0.0001)
	var mi := MeshInstance3D.new()
	mi.mesh = _shared_mesh(t, float(o[0]))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(t.get("range_m", 45.0))
	mi.visible = _on
	pivot.add_child(mi)
	_eyes.append(mi)
	mi.tree_exiting.connect(_forget.bind(mi))
	return pivot


# night = DayNight.night() (0 day .. 1 deep night).
static func set_night(night: float, t: Dictionary) -> void:
	var on := night > float(t.get("night_above", 0.25))
	if on == _on:
		return
	_on = on
	for mi in _eyes:
		mi.visible = on


static func is_on() -> bool:
	return _on


static func _forget(mi: MeshInstance3D) -> void:
	_eyes.erase(mi)


# Both eyes as quads facing the way the head does, hidden from behind.
static func _shared_mesh(t: Dictionary, gap: float) -> ArrayMesh:
	if _meshes.has(gap):
		return _meshes[gap]
	var half := float(t.get("size_m", 0.03)) * 0.5
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for side in [-1.0, 1.0]:
		var base := verts.size()
		var cx: float = side * gap
		verts.append(Vector3(cx - half, -half, 0))
		verts.append(Vector3(cx + half, -half, 0))
		verts.append(Vector3(cx + half, half, 0))
		verts.append(Vector3(cx - half, half, 0))
		uvs.append(Vector2(0, 1))
		uvs.append(Vector2(1, 1))
		uvs.append(Vector2(1, 0))
		uvs.append(Vector2(0, 0))
		for k in [0, 1, 2, 0, 2, 3]:
			idx.append(base + int(k))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	_meshes[gap] = mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var c: Array = t.get("color", [1.0, 0.85, 0.45])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_FRONT  # the quads wind counter-clockwise seen from the front
	mat.disable_fog = true
	mat.albedo_color = Color(c[0], c[1], c[2])
	mat.albedo_texture = _dot()
	mesh.surface_set_material(0, mat)
	return mesh


static func _dot() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			var a := clampf((1.0 - d) * 1.8, 0.0, 1.0)  # bright core, soft edge
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
