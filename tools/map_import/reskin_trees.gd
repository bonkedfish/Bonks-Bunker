# ReskinTrees - D-219: gives every finished map cell the new trees, bushes, stumps and fallen wood without a map rebuild (tree_reskin.gd
# says what is swapped). Resumable: cells that are done are skipped; just start it again. Run it as a scene, no arguments needed.
# Args, optional: --dir=<cells folder> --only=<prefix> --again (or the word "again" in tests/_look/reskin_trees_in.txt).
# Old cells are kept once in <cells>_before_trees/ (delete it when all is well; put its files back to undo);
# the old mesh files in shared/ and world/generated/vegetation/ move there as well.
# Log: tests/_look/reskin_trees.txt, last line "DONE ...". Depends on: TreeReskin, TreePlanter, data/map/import_config.json.
extends Node

const TreeReskin := preload("res://tools/map_import/tree_reskin.gd")

var dir := ""
var keep := ""
var log := PackedStringArray()
var n := {"cells": 0, "far": 0, "skipped": 0, "failed": 0, "plants": 0, "nodes_before": 0, "nodes_after": 0}


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	dir = str((JSON.parse_string(FileAccess.get_file_as_string("res://data/map/import_config.json")) as Dictionary).cells_dir)
	var again := FileAccess.get_file_as_string("res://tests/_look/reskin_trees_in.txt").contains("again")
	var only := "cell_"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
		elif a == "--again":
			again = true
	ResourceLoader.set_abort_on_missing_resources(false)  # the old tree shaders are gone
	keep = dir + "_before_trees"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(keep))
	FileAccess.open(keep + "/.gdignore", FileAccess.WRITE).close()
	var i := 0
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(only) and f.ends_with(".scn") and not f.ends_with("_far.scn") and not f.ends_with("_new.scn"):
			_cell(f, again)
			i += 1
			if i % 10 == 0:
				_write("working: %s" % f)
				await get_tree().process_frame
	if n.failed == 0 and only == "cell_":
		_clear_old()
	_write("DONE in %.0f s: %d cells and %d far shells changed, %d done before, %d failed; %d plants; plant nodes %d -> %d" % [
		(Time.get_ticks_msec() - t0) / 1000.0, n.cells, n.far, n.skipped, n.failed, n.plants, n.nodes_before, n.nodes_after])
	print(log[log.size() - 1])
	get_tree().quit(1 if n.failed > 0 else 0)


func _cell(f: String, again: bool) -> void:
	var root := _open(dir + "/" + f)
	if root == null:
		n.failed += 1
		log.append("FAIL %s does not load" % f)
		return
	if int(root.get_meta(TreeReskin.META, 0)) == TreeReskin.VERSION and not again:
		n.skipped += 1
		root.free()
		return
	var all: Array = []
	for holder in _holders(root):
		var before := holder.get_child_count()
		var plants := TreeReskin.gather(holder)
		TreePlanter.plant(holder, plants)
		for c in holder.get_children():
			c.owner = root
		n.nodes_before += before
		n.nodes_after += holder.get_child_count()
		n.plants += plants.size()
		all.append_array(plants)
	root.set_meta(TreeReskin.META, TreeReskin.VERSION)
	if _save(root, f):
		n.cells += 1
		_far(f.trim_suffix(".scn") + "_far.scn", all)
	root.free()


# Nodes that hold plants (the cell's "Vegetation", and any other parent that has some).
func _holders(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	for m in root.find_children("*", "MultiMeshInstance3D", true, false):
		if m.get_parent() in out:
			continue
		for p: String in TreeReskin.OLD:
			if str(m.name).begins_with(p):
				out.append(m.get_parent())
				break
	return out


func _far(f: String, plants: Array) -> void:
	if not FileAccess.file_exists(dir + "/" + f):
		return
	var root := _open(dir + "/" + f)
	if root == null:
		n.failed += 1
		log.append("FAIL %s does not load" % f)
		return
	var shell := root.get_node_or_null("Shell") as MeshInstance3D
	var clean := TreeReskin.clean_shell(shell.mesh) if shell and shell.mesh and shell.mesh.get_surface_count() > 0 else null
	if clean:
		if clean.get_surface_count() > 0:
			shell.mesh = clean
		else:
			root.remove_child(shell)
			shell.free()
	var old := root.get_node_or_null("FarTrees")
	if old:
		root.remove_child(old)
		old.free()
	var trees := plants.filter(func(t: Array) -> bool: return int(TreePlanter.info().species[t[0]].tile) >= 0)
	if not trees.is_empty():
		var node := TreePlanter.far_node(trees, true)
		root.add_child(node)
		node.owner = root
	if _save(root, f):
		n.far += 1
	root.free()


# The old meshes (their shaders are gone) leave the export: moved into the backup folder.
func _clear_old() -> void:
	var moved := 0
	for from: String in [dir + "/shared", "res://world/generated/vegetation"]:
		if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(from)):
			continue
		for f in DirAccess.get_files_at(from):
			var old := f in ["tree.tres", "tree_bark_broad.tres", "tree_bark_needle.tres", "tree_leaves_broad.tres", "tree_leaves_needle.tres"]
			for p: String in TreeReskin.OLD:
				old = old or f.begins_with(p)
			if not old or (from.ends_with("vegetation") and not f.begins_with("tree_") and not f.begins_with("mid_") and f != "tree.tres"):
				continue  # (a full map build still makes its own shrub, stump and branch files there)
			var to := ProjectSettings.globalize_path(keep + "/" + from.get_file())
			DirAccess.make_dir_recursive_absolute(to)
			moved += int(DirAccess.rename_absolute(ProjectSettings.globalize_path(from + "/" + f), to + "/" + f) == OK)
	log.append("%d old mesh files moved to %s" % [moved, keep])


func _open(path: String) -> Node3D:
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	return ps.instantiate() as Node3D if ps else null


# Written beside the old file and loaded back before it takes its place.
func _save(root: Node3D, f: String) -> bool:
	var packed := PackedScene.new()
	var fresh := dir + "/" + f.trim_suffix(".scn") + "_new.scn"
	if packed.pack(root) != OK or ResourceSaver.save(packed, fresh, ResourceSaver.FLAG_COMPRESS) != OK \
			or ResourceLoader.load(fresh, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) == null:
		n.failed += 1
		log.append("FAIL saving %s" % f)
		return false
	var a := ProjectSettings.globalize_path(dir + "/" + f)
	var b := ProjectSettings.globalize_path(keep + "/" + f)
	if not FileAccess.file_exists(b):  # a second run keeps the first original
		DirAccess.copy_absolute(a, b)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(fresh), a) != OK:
		n.failed += 1
		log.append("FAIL replacing %s" % f)
		return false
	return true


func _write(last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	log.append(last)
	var f := FileAccess.open("res://tests/_look/reskin_trees.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	if last.begins_with("working"):
		log.remove_at(log.size() - 1)
