# PlaceFar - D-227 the plain double of a row of houses or a street's things (plan key "far_mesh"): everything outside of it that is bigger than a hand, in one mesh with one plain material that shows
# the vertex colours. Used twice: from near_end on it stands in for the 20 meshes of the real one (one draw instead of twenty; window rows, sills, cornices and signs stay), and close up it alone
# throws the shadow (one draw a cascade). What glows (lamps, neon, bulbs) keeps its own meshes. Depends on: nothing. Used by place_mesh.gd (finish_place).
extends RefCounted

const MAT := "res://world/landmarks/places/mats/far_plain.res"
const LEAST := 0.012         # m2: smaller triangles are left out
const GLOWS := ["lamp", "bulbs", "neon", "glow", "tube", "screen", "lit_prints"]
const SKIP := ["glass", "marks", "prints", "bprints", "goods", "bottles", "art", "hprints"]
const OWN := {"glass_dark": Color(0.045, 0.05, 0.055), "black": Color(0.03, 0.028, 0.03), "iron": Color(0.16, 0.15, 0.15)}   # materials with a colour of their own
const TONES := {"brick": 0.62, "stone": 0.85, "stucco": 0.86, "cloth": 0.92, "wood": 0.94, "plank": 0.81, "asphalt": 0.84, "walltile": 0.89, "concrete": 0.66, "corrugated": 0.82, "block": 0.93, "rust": 0.48, "carpet": 0.91, "shingle": 0.86}   # the photo's mean light x gain, some dirt (place_materials.json)
const TONE := 0.88           # paint and the rest


static func add(root: Node3D, near_end: float, far_end: float) -> int:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
	for mi: MeshInstance3D in root.find_children("Mesh_*_out", "MeshInstance3D", false, false):
		var id := str(mi.name).trim_prefix("Mesh_").trim_suffix("_out")
		if id in GLOWS:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = near_end
		mi.visibility_range_end_margin = 2.0
		if id in SKIP:
			continue
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ac: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(av.size()))
			for t in range(0, ix.size() - 2, 3):
				var p := av[ix[t]]
				if (av[ix[t + 1]] - p).cross(av[ix[t + 2]] - p).length() * 0.5 < LEAST:
					continue
				for k in 3:
					var i := ix[t + k]
					var col: Color = ac[i] if ac.size() > i else Color.WHITE
					if OWN.has(id):
						col = Color(col.r * OWN[id].r, col.g * OWN[id].g, col.b * OWN[id].b)
					else:
						var f: float = TONES.get(id, TONE)
						col = Color(col.r * f, col.g * f, col.b * f)
					v.append(mi.transform * av[i]); n.append(an[i]); c.append(col)
	if v.is_empty():
		return 0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat())
	for q: Array in [["FarHouse", near_end, far_end, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF], ["ShadowHouse", 0.0, near_end + 40.0, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY]]:
		var m := MeshInstance3D.new()
		m.name = q[0]
		m.mesh = mesh
		m.visibility_range_begin = q[1]
		m.visibility_range_begin_margin = 2.0 if float(q[1]) > 0.0 else 0.0
		m.visibility_range_end = q[2]
		m.cast_shadow = q[3]
		root.add_child(m)
	return v.size() / 3


static func _mat() -> Material:
	if ResourceLoader.exists(MAT):
		return load(MAT)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.take_over_path(MAT)
	ResourceSaver.save(m, MAT, ResourceSaver.FLAG_COMPRESS)
	return m
