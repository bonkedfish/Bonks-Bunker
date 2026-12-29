# PlaceTour - D-218: pictures and costs of any list of views in the running game, for before / after pairs of a rebuilt place.
# Job: tests/_look/tour_in.json {"out": folder-less file prefix, "hour": 13, "shots": [{"name", "cam": [x, y, z], "look": [x, y, z],
#   "landmark"? (cam / look in its local metres), "house"? (kind in the cell index "house_examples": cam / look from its front),
#   "find"? (node name start, with "tries": [[cell x, z]], "walk"? steps, "blast"? m: plants, cam / look from the plant),
#   "spot"? (a LookBench spot), "ground"? (cam / look y above the ground), "hour"?, "fov"?, "tier"? (stays on), "wait"? s,
#   "weather"? (state id, stays on; "lie"? 0..1 snow / ash on the ground, "tornado"? [x, z] where the funnel starts)}]}
# Pictures tests/_look/<out>_<name>.png, one PERF line each in <out>.txt. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")


func _ready() -> void:
	var job := DataLoader.load_json("res://tests/_look/tour_in.json")
	var out := str(job.get("out", "tour"))
	var b := Bench.new()
	add_child(b)
	await b.start("zz tour", out)
	b.main.get_node("UI").visible = false
	b.me.visible = false
	for n: Node in b.me.find_children("*", "Node3D", true, false):  # the hands and the gun
		if n.name.to_lower().contains("viewmodel"):
			(n as Node3D).visible = false
	var idx := DataLoader.load_json("res://world/generated/cells/index.json")
	for s: Dictionary in job.shots:
		b.me.visible = false
		_progress(out, b, "next " + str(s.name))
		b.hour(float(s.get("hour", job.get("hour", 13.0))))
		if s.has("tier"):  # tried on here, not saved in the player's settings
			Graphics.choice = str(s.tier)
			Graphics._apply()
		b.cam.fov = float(s.get("fov", 75.0))
		if s.has("weather"):
			await _weather(s)
		if s.has("spot"):
			var v: Array = await b.spot(str(s.spot))
			await b.shot(str(s.name), v[0], v[1], float(s.get("wait", 2.5)))
			await b.perf(str(s.name))
			continue
		if s.has("find"):
			var at := await _find(b, str(s.find), s.tries)
			if at == Vector3.INF:
				b.check(false, "%s found" % s.find)
				continue
			var way := Vector3(_v(s.look).x - _v(s.cam).x, 0, _v(s.look).z - _v(s.cam).z).normalized()
			for i in int(s.get("walk", 0)):  # someone went through here
				PlantReactor.disturb(at + way * (i * 0.4), 0.6, 1.0)
			if s.has("blast"):
				PlantReactor.blast(at + way * 6.0, float(s.blast))
			var g0 := Vector3(at.x, 0, at.z)
			var eye0 := g0 + _v(s.cam)
			var to0 := g0 + _v(s.look)
			eye0.y = b.ground_y(at) + float(s.cam[1])
			to0.y = b.ground_y(at) + float(s.look[1])
			await b.shot(str(s.name), eye0, to0, float(s.get("wait", 2.5)))
			await b.perf(str(s.name))
			continue
		var x := Transform3D.IDENTITY
		if s.has("landmark"):
			var lm := get_tree().root.find_child(str(s.landmark), true, false) as Node3D
			if lm == null:
				b.check(false, "landmark %s is there" % s.landmark)
				continue
			x = lm.global_transform
		var eye := x * _v(s.cam)
		var to := x * _v(s.look)
		await b.go(eye)
		if bool(s.get("ground", false)):
			eye.y = b.ground_y(eye) + float(s.cam[1])
			to.y = b.ground_y(to) + float(s.look[1])
		await b.shot(str(s.name), eye, to, float(s.get("wait", 2.5)))
		await b.perf(str(s.name))
	_textures(out)
	b.finish(out + ".txt") if b.has_method("finish") else null


# D-224 the weather at once, without the warning and the blend.
func _weather(s: Dictionary) -> void:
	var w := get_tree().get_first_node_in_group("weather")
	w.request_mode(str(s.weather))
	await get_tree().create_timer(0.3).timeout
	w.levels = WeatherRules.levels(str(s.weather), w._t)
	w.dust = WeatherRules.dust_level(str(s.weather), w._t)
	w.air = w._air_to.duplicate()
	w.wet = Vector2.ONE * minf(w.levels.x * 2.0, 1.0)
	w.acid_ground = w.air[0]
	w.fallen_snow = float(s.get("lie", 0.0)) if str(s.weather) == "snow" else 0.0
	w.fallen_ash = float(s.get("lie", 0.0)) if str(s.weather) == "ash" else 0.0
	if s.has("tornado"):  # stands about here when the picture is taken
		var speed := float(HazardRules.tuning().tornado.speed_mps)
		w._tornado_go(PackedFloat32Array([float(s.tornado[0]) - speed * 38.0, float(s.tornado[1]), 0.0, 0.0]), 30.0)
	await get_tree().create_timer(4.0).timeout


# Written after every shot, so a crash shows where it stopped.
func _progress(out: String, b: Node, what: String) -> void:
	var f := FileAccess.open("res://tests/_look/%s_progress.txt" % out, FileAccess.WRITE)
	var i := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0
	var j := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0
	f.store_string("\n".join(b.lines) + "\nMEM textures %.0f MB, buffers %.0f MB\n" % [i, j] + what)
	f.close()


# D-219 "find": first plant of a MultiMesh whose node name starts so, in the loaded cells; "tries" = grid cells [x, z] to go to.
func _find(b: Node, prefix: String, tries: Array) -> Vector3:
	for c: Array in tries:
		var g: Object = b.streamer.grid
		await b.go(Vector3(g.origin.x + float(c[0]) * g.cell_size, 60.0, g.origin.y + float(c[1]) * g.cell_size))
		var eye: Vector3 = b.cam.global_position
		var best := Vector3.INF
		for n: Node in b.streamer.find_children(prefix + "*", "MultiMeshInstance3D", true, false):
			var mm := (n as MultiMeshInstance3D).multimesh
			for i in range(0, mm.instance_count, 7):
				var p: Vector3 = (n as Node3D).global_transform * mm.get_instance_transform(i).origin
				if p.distance_squared_to(eye) < best.distance_squared_to(eye):
					best = p
		if best != Vector3.INF:
			return best
	return Vector3.INF


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


# D-218: the textures on every material in the tree and the mesh buffers, summed by folder, for "where did the memory go".
func _textures(out: String) -> void:
	var tex := {}
	var mats := {}
	var meshes := {}
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		_mat(g.material_override, mats, tex)
		_mat(g.material_overlay, mats, tex)
		var m: Mesh = null
		if g is MeshInstance3D:
			m = g.mesh
			for i in g.get_surface_override_material_count():
				_mat(g.get_surface_override_material(i), mats, tex)
		elif g is MultiMeshInstance3D and g.multimesh:
			m = g.multimesh.mesh
		if m == null or meshes.has(m):
			continue
		var bytes := 0
		for i in m.get_surface_count():
			_mat(m.surface_get_material(i), mats, tex)
			if m is ArrayMesh:
				bytes += m.surface_get_array_len(i) * 40 + m.surface_get_array_index_len(i) * 4
		var top := g as Node
		while top.get_parent() and top.get_parent().get_parent() and top.get_parent().get_parent() != get_tree().root and not top.get_parent().name in ["Landmarks", "LandmarkLoader", "WorldStreamer"]:
			top = top.get_parent()
		meshes[m] = [str(top.name).left(18), bytes]
	var dirs := {}
	for r: RID in tex:
		dirs[tex[r][0]] = float(dirs.get(tex[r][0], 0.0)) + float(tex[r][1])
	var groups := {}
	var count := {}
	for m: Mesh in meshes:
		count[meshes[m][0]] = int(count.get(meshes[m][0], 0)) + 1
		groups["MESH " + meshes[m][0]] = float(groups.get("MESH " + meshes[m][0], 0.0)) + float(meshes[m][1])
	var t := PackedStringArray(["%d materials, %d textures, %d meshes" % [mats.size(), tex.size(), meshes.size()]])
	for part: Dictionary in [dirs, groups]:
		var ks := part.keys()
		ks.sort_custom(func(a: String, b: String) -> bool: return part[a] > part[b])
		for k: String in ks.slice(0, 40):
			t.append("%.0f MB %s" % [part[k] / 1048576.0, k])
	t.append("meshes per place: " + str(count))
	var f := FileAccess.open("res://tests/_look/%s_textures.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(t))
	f.close()


func _mat(m: Material, mats: Dictionary, tex: Dictionary) -> void:
	if m == null or mats.has(m):
		return
	mats[m] = true
	for p: Dictionary in m.get_property_list():
		if p.type != TYPE_OBJECT:
			continue
		var t := m.get(p.name) as Texture2D
		if t == null or tex.has(t.get_rid()):
			continue
		var fm := RenderingServer.texture_get_format(t.get_rid())
		var bpp := 4.0
		if fm in [Image.FORMAT_DXT1, Image.FORMAT_RGTC_R]:
			bpp = 0.5
		elif fm in [Image.FORMAT_DXT3, Image.FORMAT_DXT5, Image.FORMAT_RGTC_RG, Image.FORMAT_BPTC_RGBA, Image.FORMAT_BPTC_RGBF, Image.FORMAT_BPTC_RGBFU]:
			bpp = 1.0
		var path := t.resource_path.trim_prefix("res://").get_base_dir()
		var key := "/".join(path.split("/").slice(0, 4)) + (" RAW" if bpp > 2.0 else "")
		tex[t.get_rid()] = [key, t.get_width() * t.get_height() * bpp * 1.33]
	if m.next_pass:
		_mat(m.next_pass, mats, tex)
