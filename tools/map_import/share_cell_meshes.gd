# ShareCellMeshes - D-213: many saved cells (world/generated/cells/*.scn) hold their own copy of every plant and prop mesh
# instead of a link to one shared file: ~4 of 5 MB per cell, the same again in video memory. This finds embedded meshes in
# the cells' MultiMeshes, saves each different one once (same vertices, same materials = same file) in <cells>/shared/ and
# links the cells to it. Looks the same; run again after any cell build (cells already done are skipped quickly).
# Each cell is written beside the old one, loaded back and compared before it replaces it. Optional prefix of the cell
# files to do in tests/_look/share_cells_in.txt (empty = all). Log: tests/_look/share_cells.txt.
# Depends on: data/map/import_config.json (cells_dir).
extends Node

var _dir := ""
var _shared := {}   # content hash -> Mesh with its own file
var _log := PackedStringArray()


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	_dir = str((DataLoader.load_json("res://data/map/import_config.json") as Dictionary).cells_dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir + "/shared"))
	var prefix := FileAccess.get_file_as_string("res://tests/_look/share_cells_in.txt").strip_edges() \
		if FileAccess.file_exists("res://tests/_look/share_cells_in.txt") else ""
	var before := 0
	var after := 0
	var changed := 0
	var failed := 0
	var links := 0
	var seen := 0
	for f in DirAccess.get_files_at(_dir):
		if not f.ends_with(".scn") or not f.begins_with(prefix):
			continue
		seen += 1
		if seen % 4 == 0:  # let the renderer free what was loaded: 500 cells in one frame crashed it (D-226)
			await get_tree().process_frame
		var path := _dir + "/" + f
		var size0 := _size(path)
		before += size0
		_save("working: %s" % f)
		var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var n := _link(ps)
		if n > 0:
			var tmp := "%s/tmp_%s" % [_dir, f]
			var err := ResourceSaver.save(ps, tmp, ResourceSaver.FLAG_COMPRESS)
			if err == OK and _same(ps, ResourceLoader.load(tmp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene):
				DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
				changed += 1
				links += n
			else:
				failed += 1
				_log.append("FAIL %s (%s), left as it was" % [f, error_string(err)])
				DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		after += _size(path)
		if (changed + failed) % 25 == 0:
			_save("working: %s" % f)
			await get_tree().process_frame
	var sh := 0
	for f in DirAccess.get_files_at(_dir + "/shared"):
		sh += _size(_dir + "/shared/" + f)
	_save("DONE in %.0f s: %d cells changed, %d failed, %d meshes linked to %d shared files (%.1f MB); cells %.0f MB -> %.0f MB" % [
		(Time.get_ticks_msec() - t0) / 1000.0, changed, failed, links, _shared.size(), sh / 1048576.0, before / 1048576.0, after / 1048576.0])
	get_tree().quit()


# Points every embedded MultiMesh mesh of the scene at its shared file; how many. The scene's own MultiMesh resources are
# changed (instances share them with the PackedScene), so nothing is re-packed.
func _link(ps: PackedScene) -> int:
	var root := ps.instantiate()
	var n := 0
	for node: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := node.multimesh
		if mm == null or mm.mesh == null or not mm.mesh is ArrayMesh:
			continue
		var p := mm.mesh.resource_path
		if p != "" and not p.contains("::"):
			continue  # linked already
		mm.mesh = _shared_mesh(mm.mesh, str(node.name))
		n += 1
	root.free()
	return n


func _shared_mesh(mesh: Mesh, node_name: String) -> Mesh:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	_feed(h, mesh, 0)
	var key := h.finish().hex_encode()
	if not _shared.has(key):
		var path := "%s/shared/%s_%s.res" % [_dir, node_name.validate_filename().to_lower().left(24).rstrip("_0123456789-"), key.left(12)]
		if not ResourceLoader.exists(path):
			ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		_shared[key] = ResourceLoader.load(path)
	return _shared[key]


# The content of a resource: every stored property, nested resources by path when they have their own file.
func _feed(h: HashingContext, r: Resource, depth: int) -> void:
	h.update(r.get_class().to_utf8_buffer())
	for p in r.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and not p.name in ["resource_path", "resource_name", "resource_local_to_scene", "resource_scene_unique_id"]:
			h.update(str(p.name).to_utf8_buffer())
			_feed_value(h, r.get(p.name), depth)


func _feed_value(h: HashingContext, v: Variant, depth: int) -> void:
	if v is Resource:
		var path: String = v.resource_path
		if path != "" and not path.contains("::"):
			h.update(path.to_utf8_buffer())
		elif depth < 6:
			_feed(h, v, depth + 1)
	elif v is Dictionary:
		for k: Variant in v:
			h.update(var_to_bytes(k))
			_feed_value(h, v[k], depth)
	elif v is Array:
		h.update(var_to_bytes((v as Array).size()))
		for x: Variant in v:
			_feed_value(h, x, depth)
	elif not v is Object:
		h.update(var_to_bytes(v))


# Same nodes, same instance counts, every mesh there with as many surfaces.
func _same(a: PackedScene, b: PackedScene) -> bool:
	if a == null or b == null:
		return false
	return _sum(a) == _sum(b)


func _sum(ps: PackedScene) -> String:
	var root := ps.instantiate()
	var nodes := root.find_children("*", "", true, false)
	var inst := 0
	var surf := 0
	for n in nodes:
		if n is MultiMeshInstance3D and n.multimesh:
			inst += n.multimesh.instance_count
			surf += n.multimesh.mesh.get_surface_count() if n.multimesh.mesh else -1000
		elif n is MeshInstance3D and n.mesh:
			surf += n.mesh.get_surface_count()
	root.free()
	return "%d %d %d" % [nodes.size(), inst, surf]


func _size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f else 0


func _save(last: String) -> void:
	var f := FileAccess.open("res://tests/_look/share_cells.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n" + last)
	f.close()
