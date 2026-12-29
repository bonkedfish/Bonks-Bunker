# RelayRoads - D-221: levels the roads of the finished map without a rebuild (a few minutes instead of hours): new road and ground
# meshes on an even bed in every saved cell (build_cells.gd "roads_only", road_relay.gd), then solidify_cells.tscn makes
# them solid. Resumable at any point: just start it again (cells that are done carry a mark; one that was lost in a power cut comes
# back from the backup). Originals: <cells>_before_roads/ (to undo: put the files back and delete done.txt there). Progress is written after every 3 rows.
# AFTER it: tools/map_import/landmark_floors.tscn. Args, all optional: --rows=<first>_<last> --cols=<first>_<last>
# --dir=<cells folder> --make (tests: also write cells that aren't there) --natural (tests: not levelled) --redo [--cells=17_2,21_5] (from the kept originals). Log: tests/_look/relay_roads.txt, then solidify.txt.
# Depends on: build_cells.gd, road_relay.gd, solidify_cells.gd.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")
const RoadRelay := preload("res://tools/map_import/road_relay.gd")
const SolidifyCells := preload("res://tools/map_import/solidify_cells.gd")


func _ready() -> void:
	var redo := false
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--rows="):
			BuildCells.only_rows = Vector2i(int(v.get_slice("_", 0)), int(v.get_slice("_", 1)))
		elif a.begins_with("--cols="):
			BuildCells.only_cols = Vector2i(int(v.get_slice("_", 0)), int(v.get_slice("_", 1)))
		elif a.begins_with("--dir="):
			BuildCells.cfg_override["cells_dir"] = v
			ResourceLoader.set_abort_on_missing_resources(false)
		elif a == "--natural":  # tests: the roads as before D-221
			BuildCells.cfg_override["natural_roads"] = true
		elif a == "--make":
			RoadRelay.make_missing = true
		elif a == "--redo":  # D-222 the tool got better: start from the originals again (after a stop: without it)
			redo = true
		elif a.begins_with("--cells="):
			only = v.split(",", false)
	if redo:
		_put_back(only)
	BuildCells.roads_only = true
	SolidifyCells.keep_old = false
	var builder := Node.new()
	builder.set_script(BuildCells)
	builder.roads_done.connect(func() -> void:
		var solid := Node.new()
		solid.set_script(SolidifyCells)
		add_child(solid))  # quits when it is done
	add_child(builder)


# --cells=17_2,21_5 : only these start from their originals again; without it all of them.
func _put_back(only: PackedStringArray) -> void:
	var cells := ProjectSettings.globalize_path(str(DataLoader.load_json("res://data/map/import_config.json").cells_dir))
	var kept := cells + "_before_roads"
	var names := PackedStringArray()
	for c in only:
		names.append("cell_%s.scn" % c)
	var count := 0
	for f in DirAccess.get_files_at(kept):
		if f.ends_with(".scn") and (names.is_empty() or names.has(f)) and DirAccess.copy_absolute(kept + "/" + f, cells + "/" + f) == OK:
			count += 1
	var done := PackedStringArray()
	if not names.is_empty() and FileAccess.file_exists(kept + "/done.txt"):
		for l in FileAccess.get_file_as_string(kept + "/done.txt").split("\n", false):
			if not names.has(l):
				done.append(l)
	var out := FileAccess.open(kept + "/done.txt", FileAccess.WRITE)
	out.store_string("\n".join(done) + "\n")
	out.close()
	print("RELAY: %d original cells put back" % count)
