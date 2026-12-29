# SolidifyCells - D-214: makes the ground of the map cells that are already built solid as it is drawn (solid_ground.gd:
# roads, sidewalks, curbs, paint, crossings) and gives the houses' front steps a ramp (porch_steps.gd), without a map rebuild. build_cells.gd does the same to every new cell.
# Each cell is written beside the old one, loaded back and compared before it replaces it; the old one is kept in
# <cells>_before_solid/ (delete that folder when all is well; put its files back to undo). Resumable: cells done already
# (each of the two has its own marker) are skipped, so just start it again. Optional prefix of the cells to do in tests/_look/solidify_in.txt (empty = all).
# Log: tests/_look/solidify.txt, last line "DONE ...". Far cells need nothing.
# Depends on: data/map/import_config.json, data/art/streets.json "solid", solid_ground.gd, porch_steps.gd, ground_tris.gd.
extends Node

const SolidGround := preload("res://tools/map_import/solid_ground.gd")
const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const PorchSteps := preload("res://tools/map_import/porch_steps.gd")

static var keep_old := true   # false: relay_roads.gd kept the cells already (<cells>_before_roads)

var _dir := ""
var _keep := ""
var _paving := {}   # Vector2i -> GroundTris.paving() of cells near the one being done
var _log := PackedStringArray()


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var cfg: Dictionary = DataLoader.load_json("res://data/map/import_config.json")
	var tuning: Dictionary = DataLoader.load_json("res://data/art/streets.json").solid
	_dir = str(cfg.cells_dir)
	var prefix := FileAccess.get_file_as_string("res://tests/_look/solidify_in.txt").strip_edges() \
		if FileAccess.file_exists("res://tests/_look/solidify_in.txt") else ""
	for a in OS.get_cmdline_user_args():  # --dir=res://... for a try on copies
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
			ResourceLoader.set_abort_on_missing_resources(false)
	_keep = _dir + "_before_solid"
	if keep_old:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_keep))
		FileAccess.open(_keep + "/.gdignore", FileAccess.WRITE).close()  # not scanned, imported or exported
	var grid := CellGrid.from_config(cfg)
	var todo: Array[Vector2i] = []
	for f in DirAccess.get_files_at(_dir):
		if f.begins_with("cell_") and f.ends_with(".scn") and not f.ends_with("_far.scn") and f.begins_with(prefix):
			var p := f.trim_prefix("cell_").trim_suffix(".scn").split("_")
			todo.append(Vector2i(int(p[0]), int(p[1])))
	todo.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var n := {"changed": 0, "skipped": 0, "failed": 0, "before": 0, "after": 0, "paving": 0, "ground": 0, "terrain": 0,
		"stairs": 0, "steps_only": 0}
	for c in todo:
		var path := _path(c)
		var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if ps == null:
			n.failed += 1
			_log.append("FAIL %s does not load" % path)
			continue
		var cell := ps.instantiate() as Node3D
		if cell.has_meta(SolidGround.META) and cell.has_meta(PorchSteps.META):
			n.skipped += 1
			cell.free()
			continue
		_paving[c] = GroundTris.paving(cell)
		var around: Array = []
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx != 0 or dz != 0:
					around.append(_paving_of(c + Vector2i(dx, dz)))
		var solid := SolidGround.new()
		var t := Time.get_ticks_msec()
		var ground_done := not solid.apply(cell, grid.rect_of(c), float(cfg.terrain_step_m), around, tuning)
		var stairs := maxi(0, PorchSteps.apply(cell, around))
		var ms := Time.get_ticks_msec() - t
		var size0 := _size(path)
		var err := _replace(cell, c, not ground_done and keep_old)
		cell.free()
		if err != "":
			n.failed += 1
			_log.append("FAIL %s: %s, left as it was" % [path, err])
		else:
			n.changed += 1
			n.before += size0
			n.after += _size(path)
			n.stairs += stairs
			if ground_done:
				n.steps_only += 1
			else:
				n.paving += solid.stats.paving_tris
				n.ground += solid.stats.ground_tris + solid.stats.bank_tris
				n.terrain += solid.stats.terrain_tris
			_log.append("%s %d ms, %d -> %d KB, %d stairs%s" % [path.get_file(), ms, size0 / 1024, _size(path) / 1024, stairs,
				"" if ground_done else ", %s" % solid.stats])
		for k: Vector2i in _paving.keys():
			if k.y < c.y - 1:
				_paving.erase(k)
		if (n.changed + n.failed) % 10 == 0:
			_save("working: %s, %.0f s" % [path.get_file(), (Time.get_ticks_msec() - t0) / 1000.0])
			await get_tree().process_frame
	var d := maxi(1, n.changed - n.steps_only)
	_save("DONE in %.0f s: %d cells changed (%d of them only the front steps), %d house stairs got a ramp, %d cells were done before, %d failed; %.0f MB -> %.0f MB; ground per cell: %d paving triangles, %d ground triangles drawn, %d in the terrain collider" % [
		(Time.get_ticks_msec() - t0) / 1000.0, n.changed, n.steps_only, n.stairs, n.skipped, n.failed, n.before / 1048576.0, n.after / 1048576.0,
		n.paving / d, n.ground / d, n.terrain / d])
	get_tree().quit()


func _path(c: Vector2i) -> String:
	return "%s/cell_%d_%d.scn" % [_dir, c.x, c.y]


# A neighbour's paving never changes when a cell is made solid, so it doesn't matter which was done first.
func _paving_of(c: Vector2i) -> Dictionary:
	if not _paving.has(c):
		_paving[c] = {}
		if ResourceLoader.exists(_path(c)):
			var ps := ResourceLoader.load(_path(c), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
			if ps:
				var cell := ps.instantiate()
				_paving[c] = GroundTris.paving(cell)
				cell.free()
	return _paving[c]


# "" when the new cell is in place, else what went wrong. keep: put the old one aside (not for the front steps alone).
func _replace(cell: Node3D, c: Vector2i, keep: bool) -> String:
	var path := _path(c)
	var tmp := "%s/tmp_%s" % [_dir, path.get_file()]
	_own(cell, cell)
	var packed := PackedScene.new()
	var err := packed.pack(cell)
	if err == OK:
		err = ResourceSaver.save(packed, tmp, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		return "saving: " + error_string(err)
	var back := ResourceLoader.load(tmp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var same := back != null
	if back:
		var again := back.instantiate()
		same = _sum(again) == _sum(cell)
		again.free()
	if not same:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "came back different"
	var old := ProjectSettings.globalize_path("%s/%s" % [_keep, path.get_file()])
	if keep and not FileAccess.file_exists(old):  # never overwrite a kept original
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(path), old)
		if err != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
			return "keeping the old one: " + error_string(err)
	err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	return "" if err == OK else "replacing: " + error_string(err)


func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		if node == root or node.owner == root or c.owner == null:
			c.owner = root
		_own(c, root)


# Nodes, instances, surfaces and collider sizes: equal before saving and after loading back.
func _sum(root: Node) -> String:
	var nodes := root.find_children("*", "", true, false)
	var inst := 0
	var surf := 0
	var faces := 0
	for n in nodes:
		if n is MultiMeshInstance3D and n.multimesh:
			inst += n.multimesh.instance_count
			surf += n.multimesh.mesh.get_surface_count() if n.multimesh.mesh else -1000
		elif n is MeshInstance3D and n.mesh:
			surf += n.mesh.get_surface_count()
		elif n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
			faces += n.shape.get_faces().size()
		elif n is CollisionShape3D and n.shape is HeightMapShape3D:
			faces += n.shape.map_data.size()
	return "%d %d %d %d" % [nodes.size(), inst, surf, faces]


func _size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f else 0


func _save(last: String) -> void:
	var f := FileAccess.open("res://tests/_look/solidify.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n" + last)
	f.close()
