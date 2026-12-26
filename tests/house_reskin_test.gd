# HouseReskinTest - D-218: compares cells before and after tools/map_import/reskin_houses.tscn: the front steps and porch decks are
# where they were (porch_steps.gd reads them from the mesh), collision, navmesh, loot, plants and props are untouched, doors
# keep their spots, and the houses cost no more than before. Args: --old=<dir> --new=<dir> (default: the real cells and
# <cells>_before_houses). Result: tests/_look/house_reskin_test.txt, last line "N failure(s)". Depends on: porch_steps.gd, house_reskin.gd.
extends Node

const PorchSteps := preload("res://tools/map_import/porch_steps.gd")
const HouseReskin := preload("res://tools/map_import/house_reskin.gd")

var log := PackedStringArray()
var fails := 0


func _ready() -> void:
	var new_dir := "res://world/generated/cells"
	var old_dir := new_dir + "_before_houses"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--old="):
			old_dir = a.trim_prefix("--old=")
		elif a.begins_with("--new="):
			new_dir = a.trim_prefix("--new=")
	ResourceLoader.set_abort_on_missing_resources(false)
	var tris := [0, 0]
	var bytes := [0, 0]
	var cells := 0
	for f in DirAccess.get_files_at(old_dir):
		if not f.ends_with(".scn") or f.ends_with("_far.scn") or not FileAccess.file_exists(new_dir + "/" + f):
			continue
		var o := _open(old_dir + "/" + f)
		var n := _open(new_dir + "/" + f)
		if o == null or n == null:
			_check(false, f + " loads")
			continue
		cells += 1
		_check(_steps(o) == _steps(n), "%s: %d steps and decks in the same places" % [f, _steps(n).size()])
		_check(_rest(o) == _rest(n), "%s: collision, navmesh, props, loot as before" % f)
		for k in 2:
			for mi in [o, n][k].get_node("Buildings").get_children() if [o, n][k].has_node("Buildings") else []:
				if mi is MeshInstance3D and HouseReskin.is_part(mi):
					tris[k] += HouseReskin.triangles(mi.mesh)
					bytes[k] += HouseReskin.size(mi.mesh)
					_check((mi as MeshInstance3D).material_override != null, "%s %s has a material" % [f, mi.name])
		o.free()
		n.free()
	log.append("%d cells: house triangles %d -> %d, memory %.1f -> %.1f MB" % [cells, tris[0], tris[1], bytes[0] / 1048576.0, bytes[1] / 1048576.0])
	_check(cells > 0, "cells to compare")
	_check(tris[1] <= tris[0] and bytes[1] <= bytes[0], "houses cost no more than before")
	log.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var out := FileAccess.open("res://tests/_look/house_reskin_test.txt", FileAccess.WRITE)
	out.store_string("\n".join(log))
	out.close()
	print("\n".join(log))
	get_tree().quit()


func _open(path: String) -> Node3D:
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	return ps.instantiate() as Node3D if ps else null


func _steps(cell: Node) -> Array:
	var out: Array = []
	var b := PorchSteps.boxes(cell)
	for kind: String in b:
		for s: Dictionary in b[kind]:
			out.append("%s %.2v" % [kind, s.c])
	return out


# Everything that is not a house mesh or a store sign, as text: name, class, place, size of its shape or mesh.
func _rest(cell: Node) -> Array:
	var out: Array = []
	for nd in cell.find_children("*", "Node", true, false):
		if HouseReskin.is_part(nd) and nd is MeshInstance3D or str(nd.name).begins_with("StoreSign_"):
			continue
		var line := "%s %s" % [nd.name, nd.get_class()]
		if nd is Node3D:
			line += " %.2v" % (nd as Node3D).position
		if nd is CollisionShape3D and nd.shape is ConcavePolygonShape3D:
			line += " %d" % (nd.shape as ConcavePolygonShape3D).get_faces().size()
		elif nd is NavigationRegion3D:
			line += " %d" % (nd as NavigationRegion3D).navigation_mesh.get_polygon_count()
		elif nd is MultiMeshInstance3D:
			line += " %d" % (nd as MultiMeshInstance3D).multimesh.instance_count
		out.append(line)
	return out


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		log.append("FAIL " + what)
