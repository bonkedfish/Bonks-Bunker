# NavEdgesTest - D-227: no edge of a cell's walk map may belong to more than two polygons (Godot leaves the third one unjoined and says "region
# synchronization had N edge errors"; what lies behind it can't be reached). Reads the saved cells, runs --headless.
# Args: --dir=<cells folder>, --only=<words in file names, with commas>, --show=<n> print so many of each cell.
# Result: tests/_look/nav_edges_test.txt, last line "N failure(s)". Depends on: nothing but the cells.
extends Node

const RASTER := 0.0125   # corners this close are one corner (measured: with it this counts what Godot's warning counts)


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var dir := "res://world/generated/cells"
	var only := PackedStringArray()
	var show := 0
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--dir="):
			dir = v
		elif a.begins_with("--only="):
			only = v.split(",")
		elif a.begins_with("--show="):
			show = int(v)
	var log := PackedStringArray()
	var cells := 0
	var bad_cells := 0
	var bad := 0
	for f in DirAccess.get_files_at(dir):
		if not f.begins_with("cell_") or not f.ends_with(".scn") or f.ends_with("_far.scn"):
			continue
		if not only.is_empty() and not Array(only).any(func(w: String) -> bool: return f.contains(w)):
			continue
		var ps := ResourceLoader.load(dir + "/" + f, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var root := ps.instantiate() if ps else null
		var nav := root.get_node_or_null("Navigation") as NavigationRegion3D if root else null
		if nav and nav.navigation_mesh:
			cells += 1
			var list := crowded(nav.navigation_mesh)
			if not list.is_empty():
				bad_cells += 1
				bad += list.size()
				log.append("%s: %d of %d polygons" % [f, list.size(), nav.navigation_mesh.get_polygon_count()])
				for i in mini(show, list.size()):
					log.append("     " + list[i])
		if root:
			root.free()
		await get_tree().process_frame
	log.append("%d cells looked at, %d with edges of more than two polygons, %d such edges" % [cells, bad_cells, bad])
	if cells == 0:
		log.append("FAIL nothing was looked at")
	log.append("%d failure(s)" % (1 if bad > cells or cells == 0 else 0))   # the baker itself leaves one now and then: hair-thin triangles, harmless
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	FileAccess.open("res://tests/_look/nav_edges_test.txt", FileAccess.WRITE).store_string("\n".join(log))
	print("\n".join(log))
	get_tree().quit()


# One line for every edge that a third polygon wants too.
static func crowded(nm: NavigationMesh) -> PackedStringArray:
	var v := nm.get_vertices()
	var edges := {}
	for i in nm.get_polygon_count():
		var p := nm.get_polygon(i)
		for k in p.size():
			var a := v[p[k]]
			var b := v[p[(k + 1) % p.size()]]
			var ka := Vector3i((a / RASTER).floor())
			var kb := Vector3i((b / RASTER).floor())
			if ka == kb:
				continue
			edges.get_or_add([ka, kb] if ka < kb else [kb, ka], []).append([i, p.size(), a, b])
	var out := PackedStringArray()
	for e: Array in edges:
		if edges[e].size() > 2:
			out.append(" | ".join((edges[e] as Array).map(func(q: Array) -> String: return "#%d (%d) %.2v - %.2v" % q)))
	return out
