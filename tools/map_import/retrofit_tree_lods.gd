# RetrofitTreeLods — D-130: puts the textured trees into already-built cells without a full build_cells run (~80 min).
# Re-makes the vegetation assets (tree_<id>_<i>.res become the textured meshes at the same paths, *_mid.res the
# vertex-coloured ones - same rng draws, so they fit the trunk colliders and instance transforms already saved), then
# opens every world/generated/cells/cell_*.scn (not the far shells) and, for each "tree_..." MultiMeshInstance3D in its
# Vegetation, points it at the textured mesh (some cells had their tree meshes embedded, not linked to the .res) and
# gives it a "mid_" twin (VegetationBuilder.add_mid_lod; an existing twin just gets the mid mesh), then saves the cell.
# A later full build makes the same result. Optional: only_prefix limits it to cells whose file name starts with it (e.g. "cell_0_").
# Log: tests/_look/retrofit_tree_lods.txt. Depends on: VegetationBuilder, data/map/import_config.json (cells_dir).
extends Node

@export var only_prefix := ""

var _log := PackedStringArray()


func _ready() -> void:
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var veg := VegetationBuilder.new()
	if veg.error != "":
		_done("RETROFIT: " + veg.error)
		return
	veg.make_assets()
	_log.append("assets made in %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var cfg: Dictionary = DataLoader.load_json("res://data/map/import_config.json")
	var dir := str(cfg.cells_dir)
	var files := DirAccess.get_files_at(dir)
	var cells := 0
	var added := 0
	var errors := 0
	var embedded := 0
	for f: String in files:
		if not (f.begins_with("cell_") and f.ends_with(".scn")) or f.ends_with("_far.scn") or not f.begins_with(only_prefix if only_prefix != "" else "cell_"):
			continue
		var path := dir + "/" + f
		var root := (load(path) as PackedScene).instantiate()
		var holder := root.get_node_or_null("Vegetation")
		var n := 0
		if holder != null:
			for c in holder.get_children():
				var nm := str(c.name)
				if not (c is MultiMeshInstance3D and nm.begins_with("tree_")):
					continue
				var parts := nm.split("_")  # tree_<id>_<variant>_<bx>_<bz>; ids may contain "_"
				var kind := "_".join(parts.slice(0, parts.size() - 3))
				var variant := int(parts[parts.size() - 3])
				var k: Dictionary = veg.kinds.get(kind, {})
				var mids: Array = k.get("mid", [])
				if mids.is_empty() or variant >= mids.size():
					continue
				var mm: MultiMesh = c.multimesh
				var twin := holder.get_node_or_null("mid_" + nm) as MultiMeshInstance3D
				if mm.mesh == k.meshes[variant] and twin != null and twin.multimesh.mesh == mids[variant] \
						and is_equal_approx(c.visibility_range_end, float(k.near_m)):
					continue
				if mm.mesh != null and mm.mesh.resource_path.contains("::"):
					embedded += 1
				mm.mesh = k.meshes[variant]
				if twin == null:
					veg.add_mid_lod(holder, c, kind, variant)
				else:
					c.visibility_range_end = float(k.near_m)
					twin.visibility_range_begin = float(k.near_m)
					twin.multimesh.mesh = mids[variant]
				n += 1
		if n > 0:
			_own(root, root)
			var packed := PackedScene.new()
			var err := packed.pack(root)
			if err == OK:
				err = ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
			if err != OK:
				errors += 1
				_log.append("saving %s failed (%d)" % [path, err])
			cells += 1
			added += n
		root.free()
	var linked := 0
	for kind: String in veg.kinds:
		for m: Mesh in veg.kinds[kind].meshes:
			linked += int(m.resource_path.ends_with(".res"))
	_done("RETROFIT: %d cells changed, %d tree layers updated (%d had embedded meshes), %d errors, %.0f s; %d builder meshes linked to .res files" % [
		cells, added, embedded, errors, (Time.get_ticks_msec() - t0) / 1000.0, linked])


func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _done(msg: String) -> void:
	print(msg)
	_log.append(msg)
	var f := FileAccess.open("res://tests/_look/retrofit_tree_lods.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()
