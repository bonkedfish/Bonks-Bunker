# LandmarkLooksTest - D-221: every landmark loaded in the background from its shell has the same nodes as the full scene (paths of everything with a script, all colliders);
# a camera that comes near gets exactly the original meshes and materials back, one that leaves empties them again and frees their memory. (needs make_light_files)
# Log: tests/_look/landmark_looks_test.txt ("N failure(s)"). About 1 minute. Depends on: LandmarkLoader, LandmarkLooks, LightFiles.
extends Node3D

var _log := PackedStringArray()
var _bad := 0
var _l: Node3D
var _cam := Camera3D.new()


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)  # the cloud copy lacks pictures
	add_child(_cam)
	_cam.current = true
	_cam.global_position = Vector3(0, 3000, 0)
	_l = Node3D.new()
	_l.set_script(load("res://scripts/world/landmark_loader.gd"))
	_l.name = "Landmarks"
	_l.background = true
	var t := Time.get_ticks_msec()
	add_child(_l)
	_check(not _l.is_settled(), "nothing is loaded in _ready")
	await _until(_l.is_settled, 90.0)
	_log.append("%d landmarks in %d ms" % [_l.get_child_count(), Time.get_ticks_msec() - t])
	var names: Array = _l.get_children().map(func(n: Node) -> String: return str(n.name))
	var sorted := names.duplicate()
	sorted.sort()
	_check(names == sorted, "in the same order on every peer")
	var shells := 0
	for lm: Node3D in _l.get_children():
		if not lm.has_meta("looks"):
			continue
		shells += 1
		var path := ""
		for p: Dictionary in _l.looks._places:
			if p.node == lm:
				path = p.path
		var full := (load(path) as PackedScene).instantiate()
		_check(LandmarkLooks.shown(lm) == false, "%s starts without pictures" % lm.name)
		var lost := ""
		for n: Node in full.find_children("*", "", true, false):
			if (n.get_script() or n is CollisionShape3D or n is Light3D) and lm.get_node_or_null(full.get_path_to(n)) == null:
				lost = str(full.get_path_to(n))
		_check(lost == "", "%s has every node %s" % [lm.name, lost])
		var box: AABB = lm.global_transform * (lm.get_meta("looks_box") as AABB)
		_cam.global_position = box.get_center()
		await _until(func() -> bool: return LandmarkLooks.shown(lm), 30.0)
		var wrong := ""
		var refs: Array = []
		for p: String in lm.get_meta("looks"):
			var a := full.get_node(p) as GeometryInstance3D
			var b := lm.get_node(p) as GeometryInstance3D
			if a is MeshInstance3D:
				if (a as MeshInstance3D).mesh and not _same((a as MeshInstance3D).mesh, (b as MeshInstance3D).mesh):
					wrong = p + " mesh"
				elif (b as MeshInstance3D).mesh:
					refs.append(weakref((b as MeshInstance3D).mesh))
			if (a.material_override == null) != (b.material_override == null):
				wrong = p + " material"
		_check(wrong == "", "%s looks as before (%d nodes) %s" % [lm.name, (lm.get_meta("looks") as PackedStringArray).size(), wrong])
		full.free()
		_cam.global_position = Vector3(0, 9000, 0)
		await _until(func() -> bool: return not LandmarkLooks.shown(lm) and _l.looks._places.all(func(p: Dictionary) -> bool: return int(p.state) == 0), 30.0)
		var left := refs.filter(func(r: WeakRef) -> bool: return r.get_ref() != null).size()
		_check(left == 0, "%s: %d of %d meshes still in memory after leaving" % [lm.name, left, refs.size()])
	_check(shells > 0, "%d landmarks came from shells" % shells)
	_log.append("%d failure(s)" % _bad)
	print("\n".join(_log))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/landmark_looks_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _same(a: Mesh, b: Mesh) -> bool:
	return b != null and a.get_surface_count() == b.get_surface_count() and a.get_aabb().is_equal_approx(b.get_aabb())


func _until(done: Callable, s: float) -> void:
	var t := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - t < s * 1000.0:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	_bad += 0 if ok else 1
	_log.append(("ok   " if ok else "FAIL ") + what)
