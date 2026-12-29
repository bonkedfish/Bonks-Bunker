# LandmarkCost - D-221: what each landmark costs to load, one after another as at the start of the game: ms for the file, ms to build and add it, nodes, colliders,
# video memory; dearest first. Then which textures are in memory, biggest first, with size, format and mipmaps. Nothing else of the game runs. About 1 minute.
# Log: tests/_look/landmark_cost.txt. Depends on: data/map/landmarks.json, pois.json, world/generated/landmark_floors.
extends Node3D

const MB := 1048576.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	lms.merge(DataLoader.load_json("res://data/map/pois.json").get("pois", {}))
	var rows: Array = []
	var sum := Vector3.ZERO
	for key: String in lms:
		if not lms[key] is Dictionary or not (lms[key] as Dictionary).has("scene"):
			continue
		var v0 := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
		var t := Time.get_ticks_usec()
		var ps := load(str(lms[key].scene)) as PackedScene
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ps == null:
			continue
		t = Time.get_ticks_usec()
		var n := ps.instantiate() as Node3D
		n.position = Vector3(rows.size() * 400.0, 0, 0)
		add_child(n)
		var ms2 := (Time.get_ticks_usec() - t) / 1000.0
		await get_tree().process_frame
		await get_tree().process_frame
		var v := (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) - v0) / MB
		sum += Vector3(ms, ms2, v)
		rows.append([ms + ms2, "%-22s file %6.0f ms, build %5.0f ms, video %+6.0f MB, %5d nodes, %4d colliders, %4d meshes, %3d lights" % [key, ms, ms2, v,
			n.find_children("*", "", true, false).size(), n.find_children("*", "CollisionShape3D", true, false).size(),
			n.find_children("*", "MeshInstance3D", true, false).size(), n.find_children("*", "Light3D", true, false).size()]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out := PackedStringArray(["%d landmarks: files %.0f ms, build %.0f ms, video %.0f MB" % [rows.size(), sum.x, sum.y, sum.z]])
	for r: Array in rows:
		out.append(r[1])
	out.append("--- textures on their materials (MB, size, path) ---")
	var tex := {}  # path -> [MB, w, h]
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [g.material_override, g.material_overlay]
		var m: Mesh = null
		if g is MeshInstance3D:
			m = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			m = g.multimesh.mesh
		if m:
			for i in m.get_surface_count():
				mats.append(m.surface_get_material(i))
		for mat: Material in mats:
			_textures_of(mat, tex)
	var total := 0.0
	var by_size := {}
	for k: String in tex:
		total += float(tex[k][0])
		var side := maxi(int(tex[k][1]), int(tex[k][2]))
		by_size[side] = roundf(float(by_size.get(side, 0.0)) + float(tex[k][0]))
	var ks := tex.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return tex[a][0] > tex[b][0])
	out.append("%d textures, %.0f MB; MB by longest side: %s" % [tex.size(), total, by_size])
	for k: String in ks.slice(0, 150):
		out.append("%6.1f  %dx%d  %s" % [tex[k][0], tex[k][1], tex[k][2], k])
	var f := FileAccess.open("res://tests/_look/landmark_cost.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	print("\n".join(out.slice(0, 20)))
	get_tree().quit()


var _seen := {}


func _textures_of(mat: Material, tex: Dictionary) -> void:
	if mat == null or _seen.has(mat):
		return
	_seen[mat] = true
	for p: Dictionary in mat.get_property_list():
		if int(p.type) != TYPE_OBJECT:
			continue
		var t := mat.get(p.name) as Texture2D
		if t == null or t.get_width() == 0:
			continue
		var img := RenderingServer.texture_2d_get(t.get_rid())
		var mb := img.get_data_size() / MB if img else 0.0
		tex[t.resource_path if t.resource_path != "" else str(t.get_rid())] = [mb, t.get_width(), t.get_height()]
