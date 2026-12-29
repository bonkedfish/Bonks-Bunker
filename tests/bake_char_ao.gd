# Purpose (D-212): bakes the ambient occlusion of every person (and Mixamo zombie) standing in their idle pose - under
# the chin, armpits, collars, folds, between the legs, round the feet - by casting rays from each vertex against the
# whole dressed body and the ground. Saves one small per-vertex table per mesh surface (r = occlusion, gba = where the
# vertex is in the body / its height) to assets/characters/ao/ for CharacterShading.set_table.
# Run after changing any character mesh: godot --headless --path . res://tests/bake_char_ao.tscn [-- --ids=mx_bonk,mh,kit]
# (~3-10 s a body; existing tables are skipped unless --force). Then run --import once.
# Depends on: CharacterAnimator, CharacterShading, AppearanceRules.
extends Node3D

const RAYS := 40
const REACH := 0.4     # m: how far something can shade a point
const OFFSET := 0.004  # m off the surface

var _dirs := PackedVector3Array()
var _force := false


func _ready() -> void:
	var only := []
	var job := "res://tests/_look/bake_char_ao.txt"  # the same words, one per space, when it can't get arguments
	for a in OS.get_cmdline_user_args() + (FileAccess.get_file_as_string(job).strip_edges().split(" ", false) if FileAccess.file_exists(job) else PackedStringArray()):
		if a.begins_with("--ids="):
			only = Array(a.trim_prefix("--ids=").split(","))
		_force = _force or a == "--force"
	for i in RAYS:  # cosine-weighted spread over the half ball round +Z
		var u := (i + 0.5) / RAYS
		var ph := i * 2.399963
		_dirs.append(Vector3(sqrt(u) * cos(ph), sqrt(u) * sin(ph), sqrt(1.0 - u)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CharacterShading.TABLE_DIR))
	var d := AppearanceRules.data()
	if only.is_empty() or only.has("mh"):
		for b: String in d.bodies:
			for o: String in d.bodies[b].outfits:
				var look := AppearanceRules.default_look()
				look.body = b; look.outfit = o; look.hair = "none"
				_body("mh_human", AppearanceRules.dress(look))
				for hs: String in d.hair_styles:  # the MakeHuman hair, fitted to this head (hair cards ride a bone: none)
					look.hair = hs
					var over := AppearanceRules.dress(look)
					if not (over.parts as Array).is_empty():
						_body("mh_human", over, true)
	if only.is_empty() or only.has("kit"):  # D-226 the futsal kits, with every hair
		for b: String in d.bodies:
			if ResourceLoader.exists(FutsalFigure.KIT % b):
				for hs: String in d.hair_styles:
					var look := AppearanceRules.default_look()
					look.body = b; look.hair = hs
					var kit := AppearanceRules.dress(look)
					kit.path = FutsalFigure.KIT % b
					_body("mh_human", kit)
	var models: Dictionary = DataLoader.load_json(CharacterAnimator.DATA_PATH).models
	var done := {}
	for id: String in models:
		var path := str(models[id].get("path", ""))
		if path == "" or done.has(path) or id == "mh_human" or not ResourceLoader.exists(path) or not (only.is_empty() or only.has(id)):
			continue
		done[path] = true
		_body(id, {})
	get_tree().quit()


func _body(id: String, over: Dictionary, hair_only := false) -> void:
	var t0 := Time.get_ticks_msec()
	var a := CharacterAnimator.new()
	add_child(a)
	a.set_model(id, false, over)
	for i in 5:
		a.update(0.1, false, false, 100.0, false, false)
	var parts := []  # [mesh instance, posed surface arrays in world space]
	var faces := PackedVector3Array()
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.mesh is ArrayMesh:
			continue
		var posed := _posed(mi)
		parts.append([mi, posed])
		if not RegEx.create_from_string("(?i)lash|glass").search(str(mi.name)):
			for arr: Array in posed:
				for i in arr[Mesh.ARRAY_INDEX]:
					faces.append(arr[Mesh.ARRAY_VERTEX][i])
	var lo := INF
	var hi := -INF
	for v in faces:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	var h := hi - lo
	var g := Vector3(0, lo - 0.002, 0)
	faces.append_array([g + Vector3(-3, 0, -3), g + Vector3(3, 0, -3), g + Vector3(3, 0, 3), g + Vector3(-3, 0, -3), g + Vector3(3, 0, 3), g + Vector3(-3, 0, 3)])
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	var sum := 0.0
	var count := 0
	for p: Array in parts:
		if hair_only and not (p[0] as Node).has_meta("slot"):
			continue
		for s in (p[1] as Array).size():
			var key := CharacterShading.table_key(a._def, p[0], s)
			var file := CharacterShading.TABLE_DIR + key + ".res"
			if FileAccess.file_exists(file) and not _force:
				continue
			var r := _bake(p[1][s], tm, lo, h)
			for v: float in r[1]:
				sum += v
			count += (r[1] as PackedFloat32Array).size()
			var tex := ImageTexture.create_from_image(r[0])
			tex.set_meta("low", r[2])  # lowest point / body height (CharacterShading: where long hair ends)
			ResourceSaver.save(tex, file, ResourceSaver.FLAG_COMPRESS)
	print("BAKED %s %s: %d verts, mean open %.2f, h %.2f, %d ms" % [id, str(a._def.path).get_file(), count, sum / maxi(count, 1), h, Time.get_ticks_msec() - t0])
	a.free()


# The mesh skinned by hand to the skeleton's current pose, in world space (the engine's own bake needs a real renderer).
func _posed(mi: MeshInstance3D) -> Array:
	var sk := mi.get_node(mi.skeleton) as Skeleton3D
	var mats: Array[Transform3D] = []
	for b in mi.skin.get_bind_count():
		var bn := mi.skin.get_bind_name(b)
		var bi := sk.find_bone(bn) if bn != &"" else mi.skin.get_bind_bone(b)
		mats.append(sk.global_transform * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b))
	var out := []
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / vs.size()
		for i in vs.size():
			var p := Vector3.ZERO
			var n := Vector3.ZERO
			for j in per:
				var w := ws[i * per + j]
				if w > 0.0:
					var m := mats[bones[i * per + j]]
					p += m * vs[i] * w
					n += m.basis * ns[i] * w
			vs[i] = p
			ns[i] = n.normalized()
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		out.append(arr)
	return out


func _bake(arr: Array, tm: TriangleMesh, lo: float, h: float) -> Array:
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ao := PackedFloat32Array()
	ao.resize(vs.size())
	var pts := PackedVector3Array()
	pts.resize(vs.size())
	var seen := {}  # split vertices (UV seams) share one result, so no seams show
	for i in vs.size():
		var p := vs[i]
		pts[i] = p
		var n := ns[i]
		var k := Vector3i((p * 5000.0).round())
		if seen.has(k):
			ao[i] = seen[k]
			continue
		var t := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var b := n.cross(t)
		var o := p + n * OFFSET
		var open := 0.0
		for d in _dirs:
			var hit := tm.intersect_ray(o, t * d.x + b * d.y + n * d.z)
			if hit.is_empty():
				open += 1.0
			else:
				var x := clampf(o.distance_to(hit.position) / REACH, 0.0, 1.0)
				open += x * x * 0.4 + x * 0.6
		ao[i] = open / RAYS
		seen[k] = ao[i]
	ao = _smooth(ao, vs, arr[Mesh.ARRAY_INDEX])
	var rows := (vs.size() + 255) / 256
	var data := PackedByteArray()
	data.resize(rows * 256 * 4)
	var low := 1.0
	for i in vs.size():
		low = minf(low, (pts[i].y - lo) / h)
		data[i * 4] = clampi(roundi(ao[i] * 255.0), 0, 255)
		data[i * 4 + 1] = clampi(roundi((pts[i].x / h + 0.5) * 255.0), 0, 255)
		data[i * 4 + 2] = clampi(roundi((pts[i].y - lo) / h * 255.0), 0, 255)
		data[i * 4 + 3] = clampi(roundi((pts[i].z / h + 0.5) * 255.0), 0, 255)
	return [Image.create_from_data(256, rows, false, Image.FORMAT_RGBA8, data), ao, low]


# One pass of averaging with the triangle neighbours: takes out ray speckle.
func _smooth(ao: PackedFloat32Array, vs: PackedVector3Array, idx: PackedInt32Array) -> PackedFloat32Array:
	var sum := {}
	for i in range(0, idx.size() - 2, 3):
		var m := (ao[idx[i]] + ao[idx[i + 1]] + ao[idx[i + 2]]) / 3.0
		for j in 3:
			var k := Vector3i((vs[idx[i + j]] * 100000.0).round())
			var e: Vector2 = sum.get(k, Vector2.ZERO)
			sum[k] = e + Vector2(m, 1.0)
	var out := ao.duplicate()
	for i in ao.size():
		var e: Vector2 = sum.get(Vector3i((vs[i] * 100000.0).round()), Vector2.ZERO)
		if e.y > 0.0:
			out[i] = ao[i] * 0.4 + e.x / e.y * 0.6
	return out
