# WarmProbe - D-221: does the shader warm-up do its job? After ShaderWarm it loads every vendor stand and landmark scene one by one and measures reading,
# instancing, adding and the frames after it, twice; and names the materials whose shader is not in scenes/warm. Window needed.
# Writes tests/_look/warm_probe.txt. Depends on: ShaderWarm, tools/shaders/collect_shaders.gd (its shader key).
extends Node3D

const Collect := preload("res://tools/shaders/collect_shaders.gd")

var _c: Node = Collect.new()
var _known := {}
var _log := PackedStringArray()


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 3, 12)
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var t := Time.get_ticks_msec()
	var warm := ShaderWarm.new()
	add_child(warm)
	while is_instance_valid(warm):
		await get_tree().process_frame
	_say("warmed in %d ms, worst frame in the console" % (Time.get_ticks_msec() - t))
	for f in ShaderWarm.files():
		var ws := (load(f) as PackedScene).instantiate()
		for m: Material in _materials(ws):
			_known[_c._code(m)] = true
		ws.free()
	_say("%d shaders known" % _known.size())
	# one new shader, one known one
	for i in 3:
		var sm := StandardMaterial3D.new()
		sm.rim_enabled = true
		sm.clearcoat_enabled = true
		sm.anisotropy_enabled = true
		sm.grow = i > 0
		sm.uv2_triplanar = i > 1
		var t0 := Time.get_ticks_usec()
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = sm
		add_child(mi)
		var a := Time.get_ticks_usec() - t0
		_say("a material with a new shader: %.1f ms, frames after it %s" % [a / 1000.0, await _frames()])
	var files := []
	for f in DirAccess.get_files_at("res://world/vendors"):
		if f.ends_with(".scn") and not f.contains("_solid"):
			files.append("res://world/vendors/" + f)
	for f in DirAccess.get_files_at("res://world/landmarks"):
		if f.ends_with(".scn") or f.ends_with(".tscn"):
			files.append("res://world/landmarks/" + f)
	for path: String in files:
		await _one(path, "first ")
	for path: String in files.slice(0, 12):
		await _one(path, "second")
	var out := FileAccess.open("res://tests/_look/warm_probe.txt", FileAccess.WRITE)
	out.store_string("\n".join(_log) + "\nDONE\n")
	out.close()
	_c.free()
	get_tree().quit()


func _one(path: String, what: String) -> void:
	ResourceLoader.load_threaded_request(path, "PackedScene")
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	var ps := ResourceLoader.load_threaded_get(path) as PackedScene
	var t1 := Time.get_ticks_usec()
	var n := ps.instantiate()
	var t2 := Time.get_ticks_usec()
	var was := _pipes()
	add_child(n)
	var t3 := Time.get_ticks_usec()
	var after := await _frames()
	var missing := {}
	for m: Material in _materials(n):
		if not _known.has(_c._code(m)):
			missing[_c._label(m)] = true
	_say("%s %-34s get %.1f, instance %.1f, add %.1f ms, frames %s, %d pipelines; %d unknown shaders: %s" % [what, path.get_file(), (t1 - t0) / 1000.0,
		(t2 - t1) / 1000.0, (t3 - t2) / 1000.0, after, _pipes() - was, missing.size(), " | ".join(PackedStringArray(missing.keys())).left(400)])
	n.queue_free()
	for i in 3:
		await get_tree().process_frame


func _frames() -> String:
	var out := PackedStringArray()
	for i in 6:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		out.append("%.0f" % ((Time.get_ticks_usec() - t) / 1000.0))
	return " ".join(out)


func _pipes() -> int:
	var n := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(k)
	return n


func _materials(root: Node) -> Array:
	var out := []
	for n: Node in [root] + root.find_children("*", "", true, false):
		if n is MeshInstance3D and n.mesh:
			for i in n.mesh.get_surface_count():
				out.append(n.get_active_material(i))
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			for i in n.multimesh.mesh.get_surface_count():
				out.append(n.material_override if n.material_override else n.multimesh.mesh.surface_get_material(i))
	return out.filter(func(m: Variant) -> bool: return m != null)


func _say(s: String) -> void:
	print("WARM: " + s)
	_log.append(s)
