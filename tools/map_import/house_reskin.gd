# HouseReskin - D-218: puts freshly built house meshes (walls, pitched roofs, trim, boards, store signs) into a map cell that
# is saved already; everything else in the cell - ground, roads, plants, props, loot, flat roofs, collision, navmesh - stays
# as saved. A copy of each old cell goes to <cells>_before_houses/ (delete it when all is well; put its files back to undo).
# Used by build_cells.gd (houses_only) for tools/map_import/reskin_houses.tscn. Offline only. Depends on: nothing.
extends RefCounted

const PARTS := ["Walls_", "PitchedRoofs", "Trim", "Boards"]
const META := "house_look"

static var version := 2      # cells carrying this number are done already (reskin_houses.gd skips them)
static var again := false    # do cells that are done already once more (new house code)
static var dry := false      # only compare with what is saved (tests)

var log := PackedStringArray()
var n := {"cells": 0, "missing": 0, "failed": 0, "skipped": 0, "far": 0, "far_failed": 0}
var tris := {"before": 0, "after": 0}
var bytes := {"before": 0, "after": 0}


static func triangles(mesh: Mesh) -> int:
	var t := 0
	for s in mesh.get_surface_count():
		var ix := (mesh as ArrayMesh).surface_get_array_index_len(s)
		t += (ix if ix > 0 else (mesh as ArrayMesh).surface_get_array_len(s)) / 3
	return t


# What the mesh takes in video memory, by the renderer's own stored buffers.
static func size(mesh: Mesh) -> int:
	var b := 0
	for s in mesh.get_surface_count():
		var d := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
		for k in ["vertex_data", "attribute_data", "index_data"]:
			b += (d.get(k, PackedByteArray()) as PackedByteArray).size()
	return b


# The houses' blocks in a saved far shell, swapped for the new ones: they lie in it as one unbroken run of corners, which is found by the
# old blocks' corners (cell.far_old) or, when it was done before, by the new ones. Everything else in the shell stays; one mesh, one draw.
func far(cell: Dictionary, key: String, dir: String) -> void:
	var path := "%s/cell_%s_far.scn" % [dir, key]
	var old: PackedVector3Array = cell.far_old
	if old.is_empty() or dry or not FileAccess.file_exists(path):
		return
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var root := ps.instantiate() as Node3D if ps else null
	var shell := root.get_node_or_null("Shell") as MeshInstance3D if root else null
	if shell == null or shell.mesh == null:
		n.far_failed += 1
		log.append("FAIL %s has no shell" % path)
		if root:
			root.free()
		return
	var fresh: Array = (cell.far_st as SurfaceTool).commit().surface_get_arrays(0)
	var saved: Array = shell.mesh.surface_get_arrays(0)
	var count := old.size()
	var at := _find(saved[Mesh.ARRAY_VERTEX], old) if saved[Mesh.ARRAY_INDEX] == null else -1
	if at < 0:
		count = (fresh[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		at = _find(saved[Mesh.ARRAY_VERTEX], fresh[Mesh.ARRAY_VERTEX]) if saved[Mesh.ARRAY_INDEX] == null else -1
	if at < 0:
		n.far_failed += 1
		log.append("FAIL %s: its houses were not found, left as it is" % path)
		root.free()
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		arrays[k] = saved[k].slice(0, at)
		arrays[k].append_array(fresh[k])
		arrays[k].append_array(saved[k].slice(at + count))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shell.mesh = mesh
	_save(root, path)
	root.free()
	n.far += 1


static func _find(all: PackedVector3Array, run: PackedVector3Array) -> int:
	if run.is_empty():
		return -1
	for i in all.size() - run.size() + 1:
		if all[i].is_equal_approx(run[0]) and all[i + run.size() - 1].is_equal_approx(run[run.size() - 1]):
			var ok := true
			for k in run.size():
				if all[i + k].distance_squared_to(run[k]) > 0.0001:
					ok = false
					break
			if ok:
				return i
	return -1


static func is_part(node: Node) -> bool:
	for p: String in PARTS:
		if str(node.name).begins_with(p):
			return true
	return false


# built: this cell's new meshes, taken over here. cell: build_cells' dictionary (its root holds the new store signs).
func cell(cell: Dictionary, key: String, dir: String, built: Array[MeshInstance3D]) -> void:
	var path := "%s/cell_%s.scn" % [dir, key]
	if not FileAccess.file_exists(path):
		n.missing += 1
		_drop(built)
		return
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var root := ps.instantiate() as Node3D if ps else null
	if root == null:
		n.failed += 1
		log.append("FAIL %s does not load" % path)
		_drop(built)
		return
	if int(root.get_meta(META, 0)) == version and not dry and not again:
		n.skipped += 1
		root.free()
		_drop(built)
		return
	var body := root.get_node_or_null("Buildings")
	var before := [0, 0]
	var after := [0, 0]
	if body:
		for old in body.get_children():
			if old is MeshInstance3D and is_part(old):
				before[0] += triangles(old.mesh)
				before[1] += size(old.mesh)
				body.remove_child(old)
				old.free()
		for i in built.size():
			after[0] += triangles(built[i].mesh)
			after[1] += size(built[i].mesh)
			body.add_child(built[i])
			body.move_child(built[i], i)
			built[i].owner = root
		for s in root.get_children():
			if str(s.name).begins_with("StoreSign_"):
				root.remove_child(s)
				s.free()
		for s in (cell.root as Node).get_children():
			if str(s.name).begins_with("StoreSign_"):
				(cell.root as Node).remove_child(s)
				root.add_child(s)
				s.owner = root
	else:
		_drop(built)
	tris.before += before[0]
	tris.after += after[0]
	bytes.before += before[1]
	bytes.after += after[1]
	log.append("%s: house triangles %d -> %d, %.2f -> %.2f MB" % [key, before[0], after[0], before[1] / 1048576.0, after[1] / 1048576.0])
	if not dry:
		root.set_meta(META, version)
		_save(root, path)
	root.free()
	n.cells += 1


# Written beside the old file and loaded back before it takes its place.
func _save(root: Node3D, path: String) -> void:
	var keep := path.get_base_dir() + "_before_houses"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(keep))
	if not FileAccess.file_exists(keep + "/.gdignore"):
		FileAccess.open(keep + "/.gdignore", FileAccess.WRITE).close()
	var packed := PackedScene.new()
	var fresh := path.trim_suffix(".scn") + "_new.scn"
	if packed.pack(root) != OK or ResourceSaver.save(packed, fresh, ResourceSaver.FLAG_COMPRESS) != OK \
			or ResourceLoader.load(fresh, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) == null:
		n.failed += 1
		log.append("FAIL saving %s" % path)
		return
	var old := keep + "/" + path.get_file()
	if not FileAccess.file_exists(old):  # a second run keeps the first original
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(old))
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(fresh), ProjectSettings.globalize_path(path)) != OK:
		n.failed += 1
		log.append("FAIL replacing %s" % path)


func _drop(built: Array[MeshInstance3D]) -> void:
	for mi in built:
		mi.free()


func finish(seconds: float, examples: Dictionary) -> String:
	var msg := "DONE in %.0f s: %d cells changed, %d done before, %d not on disk, %d failed; far shells %d, %d failed; house triangles %d -> %d, mesh memory %.1f -> %.1f MB" % [
		seconds, n.cells, n.skipped, n.missing, n.failed, n.far, n.far_failed, tris.before, tris.after, bytes.before / 1048576.0, bytes.after / 1048576.0]
	log.append("examples %s" % JSON.stringify(examples))
	log.append(msg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/reskin_houses.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	return msg
