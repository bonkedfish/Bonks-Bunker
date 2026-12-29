# Purpose (D-170): real hats, goggles and hair from downloaded GLBs (Sketchfab CC-BY, see CREDITS.md) fitted to each
# player's own head. A GLB's parts are baked into one frame (turned so +Y is up and +Z faces forward), measured
# against the head they were made for (a reference head mesh in the file, or an ellipsoid given in data), and every
# vertex is carried across radially: same direction from the head centre, the same height over the scalp (scaled to
# this head's size) plus `clear` m - so the inside sits on this skull and the brim / strands keep their shape.
# Returns an ArrayMesh in head-bone space (ride it on the head bone). Looks only.
# Spec ("glb" in appearance.json wear_shapes / hair_styles): {path, parts_re, ref_re (reference head parts, never
# drawn), yaw_deg, fix_axis + fix_deg (stand a tilted scan upright), src_head {top: [x,y,z], size: [w,h,d]} (when there is no ref_re), clear, lift (m up), tip_back_deg, hair: true (hair_recolor
# shader in `tint`), tint_re (surfaces recoloured by the wear colour)}.
# Depends on: CharacterFit (HeadMap, head_map_from), shaders/hair_recolor.gdshader.
class_name WearImport
extends RefCounted

const HAIR_SHADER := preload("res://shaders/hair_recolor.gdshader")
static var _src := {}  # glb spec -> [surfaces: Array[[arrays, material]], source HeadMap]
static var _fit := {}  # target head + spec -> ArrayMesh (colour applied by CharacterAnimator._retint)


static func fit(spec: Dictionary, head: CharacterFit.HeadMap, tint: Color) -> ArrayMesh:
	if head == null:
		return null
	var g: Dictionary = spec.glb
	var key := "%d|%s" % [head.get_instance_id(), JSON.stringify(g)]  # session 12-11: colour is not part of the
	# shape - CharacterAnimator re-tints the surfaces (_retint) so a colour change doesn't refit
	if _fit.has(key):
		return _fit[key]
	var src := _source(g)
	if src.is_empty():
		return null
	var sh: CharacterFit.HeadMap = src[1]
	var k := _mean_r(head) / maxf(_mean_r(sh), 1e-6)  # this head's size over the reference head's
	var clear := float(g.get("clear", 0.004))
	var lift := Vector3(0, float(g.get("lift", 0.0)), 0)  # sit it higher on the head (crown rides over the top)
	var tip := Basis(Vector3.RIGHT, -deg_to_rad(float(g.get("tip_back_deg", 0.0))))  # brim up off the eyes
	var im := ImporterMesh.new()  # through ImporterMesh for distance LODs (the hair / scans are 13k-50k triangles)
	for surf: Array in src[0]:
		var arr: Array = (surf[0] as Array).duplicate(true)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var u := v[i] - sh.c
			var ln := u.length()
			if ln < 1e-6:
				continue
			var d := u / ln
			var over := ln - sh.radius(d)
			var on := d * (head.radius(d) + maxf(over * k, 0.0) + clear)  # never inside the skull / pressed hair
			v[i] = head.c + tip * on + lift
		arr[Mesh.ARRAY_VERTEX] = v
		var st := SurfaceTool.new()  # normals follow the reshaped surface; tangents for the normal maps
		st.create_from_arrays(arr)
		st.generate_normals()
		if arr[Mesh.ARRAY_TEX_UV] != null:
			st.generate_tangents()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, _material(surf[1], g, tint))
	im.generate_lods(60.0, 25.0, [])
	var out := im.get_mesh()
	_fit[key] = out
	return out


static func _mean_r(h: CharacterFit.HeadMap) -> float:
	var s := 0.0
	var n := 0
	for t in h.nt / 2:  # the upper skull, where hats and hair sit
		for q in h.np:
			s += h.r[t * h.np + q]
			n += 1
	return s / maxi(n, 1)


static func _material(m: Material, g: Dictionary, tint: Color) -> Material:
	var bm := m as BaseMaterial3D
	if g.get("hair", false) and bm and bm.albedo_texture:
		var sm := ShaderMaterial.new()
		sm.shader = HAIR_SHADER
		sm.set_shader_parameter("albedo_tex", bm.albedo_texture)
		sm.set_shader_parameter("tint", Color(tint.r, tint.g, tint.b))
		if bm.normal_texture:
			sm.set_shader_parameter("normal_tex", bm.normal_texture)
			sm.set_shader_parameter("has_normal", true)
		sm.set_shader_parameter("body_h", 100.0)  # no sway on bone-carried hair
		sm.set_shader_parameter("alpha_cut", float(g.get("alpha_cut", 0.45)))
		sm.set_meta("wear_hair", true)
		return sm
	if bm and g.has("tint_re") and RegEx.create_from_string(str(g.tint_re)).search(str(bm.resource_name)):
		bm = bm.duplicate() as BaseMaterial3D
		bm.albedo_color = Color(tint.r, tint.g, tint.b, bm.albedo_color.a)
		bm.set_meta("wear_tint", true)
		return bm
	return m


# The GLB's drawn surfaces and reference head, in one frame (+Y up, +Z front, the file's own units).
static func _source(g: Dictionary) -> Array:
	var key := JSON.stringify(g)
	if _src.has(key):
		return _src[key]
	var ps := LookFiles.fetch(str(g.path)) as PackedScene
	if ps == null:
		push_warning("WearImport: missing %s" % g.path)
		return []
	var root := ps.instantiate() as Node3D
	var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(float(g.get("yaw_deg", 0.0)))), Vector3.ZERO)
	if g.has("fix_axis"):  # a scan saved tilted: stood upright first
		var ax: Array = g.fix_axis
		turn = turn * Transform3D(Basis(Vector3(ax[0], ax[1], ax[2]).normalized(), deg_to_rad(float(g.fix_deg))), Vector3.ZERO)
	var parts_re := RegEx.create_from_string(str(g.get("parts_re", ".")))
	var ref_re := RegEx.create_from_string(str(g.ref_re)) if g.has("ref_re") else null
	var surfaces: Array = []
	var ref_pts := PackedVector3Array()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var xf := turn * _to_root(mi, root)
		var is_ref := ref_re != null and ref_re.search(str(mi.name)) != null
		if not is_ref and parts_re.search(str(mi.name)) == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES \
					or ((idx == null or (idx as PackedInt32Array).is_empty()) and v.size() % 3 != 0):
				continue  # not a triangle list (a stray strip in the ponytail file)
			for i in v.size():
				v[i] = xf * v[i]
			if is_ref:
				ref_pts.append_array(v)
				continue
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = null  # rebuilt after fitting
			arr[Mesh.ARRAY_TANGENT] = null
			surfaces.append([arr, mi.get_active_material(s)])
	root.free()
	if ref_pts.is_empty():  # no head in the file: an ellipsoid skull under the hat, from data
		var sh: Dictionary = g.src_head
		var top := Vector3(sh.top[0], sh.top[1], sh.top[2])
		var size := Vector3(sh.size[0], sh.size[1], sh.size[2])
		var ctr := top - Vector3(0, size.y * 0.5, 0)
		for a in 48:
			for b in 24:
				var th := PI * (b + 0.5) / 24.0
				var ph := TAU * a / 48.0
				ref_pts.append(ctr + Vector3(sin(th) * cos(ph) * size.x * 0.5, cos(th) * size.y * 0.5,
					sin(th) * sin(ph) * size.z * 0.5))
	var out := [surfaces, CharacterFit.head_map_from(ref_pts)]
	_src[key] = out
	return out


static func _to_root(n: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
