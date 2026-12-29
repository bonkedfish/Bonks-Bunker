# MendWalkMaps - D-227: puts the walk maps of the saved cells in order (houses/nav_cut.gd): corners that are nearly one become one, polygons that had the
# same edge twice are taken apart. Those left rooms and yards unjoined ("no way to kitchen") and wrote "region synchronization had N edge errors".
# Changes nothing else in the cells, needs no rebuild, can be run --headless and as often as you like. New cells come out right already.
# Afterwards: make_light_files. Args: --dir=<cells folder>. Log: tests/_look/mend_walk_maps.txt, last line "DONE ...".
# Depends on: data/map/import_config.json (cells_dir), nav_cut.gd. Check: tests/nav_edges_test.tscn, tests/houses_test.tscn.
extends Node

const NavCut := preload("res://tools/map_import/houses/nav_cut.gd")
const LOG := "res://tests/_look/mend_walk_maps.txt"

var _log := PackedStringArray()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MINIMIZED
	ResourceLoader.set_abort_on_missing_resources(false)
	var dir := str(DataLoader.load_json("res://data/map/import_config.json").cells_dir)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.get_slice("=", 1)
	var t0 := Time.get_ticks_msec()
	var n := {"changed": 0, "fine": 0, "failed": 0}
	for f in DirAccess.get_files_at(dir):
		if not f.begins_with("cell_") or not f.ends_with(".scn") or f.ends_with("_far.scn"):
			continue
		n[_cell(dir + "/" + f)] += 1
		if (int(n.changed) + int(n.fine)) % 20 == 0:
			_say("working: %s %s" % [f, n])
		await get_tree().process_frame
	_say("DONE in %.0f s: %d cells changed, %d fine already, %d failed\n%d failure(s)" % [(Time.get_ticks_msec() - t0) / 1000.0, n.changed, n.fine, n.failed, n.failed])
	get_tree().quit()


func _cell(path: String) -> String:
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if ps == null:
		_log.append("FAIL %s does not load" % path)
		return "failed"
	var root := ps.instantiate()   # its walk map is the very resource the scene is saved with: nothing has to be packed again
	var nav := root.get_node_or_null("Navigation") as NavigationRegion3D
	var changed := nav != null and nav.navigation_mesh != null and NavCut.mend(nav.navigation_mesh)
	root.free()
	if not changed:
		return "fine"
	var tmp := path.trim_suffix(".scn") + "_new.scn"
	if ResourceSaver.save(ps, tmp, ResourceSaver.FLAG_COMPRESS) != OK or ResourceLoader.load(tmp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) == null:
		_log.append("FAIL %s: not saved, left as it was" % path)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "failed"
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	return "changed"


func _say(last: String) -> void:
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n" + last)
	f.close()
	if last.begins_with("DONE"):
		print(last)
