# HouseSwap - D-224: puts freshly built houses and shops (houses/house_maker.gd, shops by build_cells) into a map cell that is saved
# already: walls, roofs, trim, small things, boards, store signs, colliders, effect spots, the walk map round new porches, loot and props that would stand
# in a new wall. Ground, roads, trees, plants and everything else stay as saved. What stood there before is known triangle by
# triangle (build_cells makes the old houses once more, cell.old) and is taken out of the shared collider and roof mesh.
# A copy of each cell as it was before the first time goes to <cells>_before_rebuild/ (put its files back to undo). Resumable, and
# can be run again on finished cells (again = true): then only its own work is replaced.
# Used by build_cells.gd (houses_only) for tools/map_import/rebuild_houses.tscn. Offline only. Depends on: cell_tidy.gd, nav_cut.gd, open_house.gd.
extends RefCounted

const Tidy := preload("res://tools/map_import/houses/cell_tidy.gd")
const Driveways := preload("res://tools/map_import/houses/driveways.gd")
const OpenHouse := preload("res://tools/map_import/houses/open_house.gd")
const PARTS := ["Walls_", "PitchedRoofs", "Trim", "Boards", "Fine", "FlatRoofs"]
const META := "house_build"

static var version := 2      # cells carrying this number are done already (rebuild_houses.gd skips them)
static var again := false    # do cells that are done already once more (new house code)
static var dry := false      # build and compare, save nothing

var log := PackedStringArray()
var road := {"moved back": 0, "left out": 0}   # houses whose porch or steps reached into a street (of the whole run, also of cells not on disk)
var on_road := PackedStringArray()   # new houses that touch a carriageway (none should)
var n := {"cells": 0, "missing": 0, "failed": 0, "skipped": 0, "far": 0, "far_failed": 0, "far_left": 0, "left": 0, "moved": 0, "gone": 0, "open": 0, "ways": 0, "drives": 0, "built": 0}
var tris := {"before": 0, "after": 0}
var bytes := {"before": 0, "after": 0}
var far_tris := {"out": 0, "into": 0}
var room_tris := 0
var room_bytes := 0
var files := {"before": 0, "after": 0}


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


static func is_part(node: Node) -> bool:
	return PARTS.any(func(p: String) -> bool: return str(node.name).begins_with(p))


# The buildings in a saved far shell, swapped for the new ones. They are known by their place: triangles painted with alpha 0 (only buildings
# are) that lie on the footprint of an old or a new one. So it does not matter what other tools did to the shell before, or in which order
# its triangles come. All else in it stays; one mesh, one draw.
func far(cell: Dictionary, key: String, dir: String) -> void:
	var path := "%s/cell_%s_far.scn" % [dir, key]
	if dry or not FileAccess.file_exists(path):
		return
	var root := _open(path)
	if root == null:
		n.far_failed += 1
		log.append("FAIL %s does not load" % path)
		return
	if int(root.get_meta(META, 0)) == version and not again:
		root.free()
		return
	var fresh: Array = _arrays(cell.far_st)
	var shell := root.get_node_or_null("Shell") as MeshInstance3D
	if shell == null or shell.mesh == null or shell.mesh.get_surface_count() == 0:
		if not (fresh[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			n.far_failed += 1
			log.append("FAIL %s has no shell for its houses" % path)
		root.free()
		return
	var saved: Array = _without_index(shell.mesh.surface_get_arrays(0))
	if saved[Mesh.ARRAY_COLOR] == null:
		n.far_failed += 1
		log.append("FAIL %s: an unknown kind of shell, left as it is" % path)
		root.free()
		return
	var polys: Array = (cell.old.far_polys if cell.has("old") else []) + cell.far_polys
	for p: Dictionary in cell.solids:
		for w: Dictionary in p.wings:
			var r: Rect2 = w.rect
			var poly := PackedVector2Array()
			for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				poly.append((p.origin as Vector2) + (p.right as Vector2) * q.x + (p.out as Vector2) * q.y)
			polys.append(poly)
	var corners: PackedVector3Array = saved[Mesh.ARRAY_VERTEX]
	var paint: PackedColorArray = saved[Mesh.ARRAY_COLOR]
	var on := _on_footprints(corners, paint, polys)
	var keep := PackedInt32Array()
	for t in range(0, corners.size(), 3):
		if on[t] == 0 or on[t + 1] == 0 or on[t + 2] == 0:
			keep.append_array([t, t + 1, t + 2])
			n.far_left += 1 if paint[t].a < 0.1 else 0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	var c := PackedColorArray()
	for i in keep:
		v.append(corners[i])
		norm.append(saved[Mesh.ARRAY_NORMAL][i])
		c.append(paint[i])
	v.append_array(fresh[Mesh.ARRAY_VERTEX])
	norm.append_array(fresh[Mesh.ARRAY_NORMAL])
	c.append_array(fresh[Mesh.ARRAY_COLOR])
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = norm
	arrays[Mesh.ARRAY_COLOR] = c
	far_tris.out += (corners.size() - keep.size()) / 3
	far_tris.into += (fresh[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	var mesh := ArrayMesh.new()
	if not v.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, shell.mesh.surface_get_material(0))
	shell.mesh = mesh
	if root.has_meta("houses_at"):
		root.remove_meta("houses_at")
	root.set_meta(META, version)
	_save(root, path)
	root.free()
	n.far += 1


# The four shells round the bomb crater share their corners (carve_crater.gd indexed them), all others have three of their own for each triangle (D-227).
static func _without_index(a: Array) -> Array:
	if a[Mesh.ARRAY_INDEX] == null:
		return a
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	var c := PackedColorArray()
	for i: int in a[Mesh.ARRAY_INDEX]:
		v.append(a[Mesh.ARRAY_VERTEX][i])
		norm.append(a[Mesh.ARRAY_NORMAL][i])
		if a[Mesh.ARRAY_COLOR] != null:
			c.append(a[Mesh.ARRAY_COLOR][i])
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = norm
	out[Mesh.ARRAY_COLOR] = c if not c.is_empty() else null
	return out


# 1 for every corner painted as a building that lies on one of these outlines (or up to 0.7 m beside it).
static func _on_footprints(corners: PackedVector3Array, paint: PackedColorArray, polys: Array) -> PackedByteArray:
	var on := PackedByteArray()
	on.resize(corners.size())
	var wide: Array = []
	for p: PackedVector2Array in polys:
		var ring := p.duplicate()
		if Geometry2D.is_polygon_clockwise(ring):
			ring.reverse()
		for q in Geometry2D.offset_polygon(ring, 0.7):
			var box := Rect2(q[0], Vector2.ZERO)
			for x in q:
				box = box.expand(x)
			wide.append([box, q])
	for i in corners.size():
		if paint[i].a > 0.1:
			continue
		var at := Vector2(corners[i].x, corners[i].z)
		for w: Array in wide:
			if (w[0] as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, w[1]):
				on[i] = 1
				break
	return on


static func _arrays(st: SurfaceTool) -> Array:
	var m := st.commit()
	if m.get_surface_count() > 0:
		return m.surface_get_arrays(0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	out[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	out[Mesh.ARRAY_COLOR] = PackedColorArray()
	return out


static func _open(path: String) -> Node3D:
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	return ps.instantiate() as Node3D if ps else null


# built: this cell's new meshes, taken over here. cell: build_cells' dictionary (its root holds the new store signs and effect spots).
func cell(cell: Dictionary, key: String, dir: String, built: Array[MeshInstance3D]) -> void:
	var path := "%s/cell_%s.scn" % [dir, key]
	var root := _open(path) if FileAccess.file_exists(path) else null
	if root == null:
		n["missing" if not FileAccess.file_exists(path) else "failed"] += 1
		_drop(built)
		cell.skipped = true
		return
	if int(root.get_meta(META, 0)) == version and not dry and not again:
		n.skipped += 1
		root.free()
		_drop(built)
		cell.skipped = true
		return
	var t := [0, 0]
	var b := [0, 0]
	var first := not root.has_meta(META)
	var body := root.get_node_or_null("Buildings") as StaticBody3D
	if body == null and not (built.is_empty() and (cell.b_faces as PackedVector3Array).is_empty()):
		body = StaticBody3D.new()
		body.name = "Buildings"
		root.add_child(body)
		body.owner = root
	if body:
		for old in body.get_children():
			if old is MeshInstance3D and is_part(old):
				t[0] += triangles(old.mesh)
				b[0] += size(old.mesh)
				body.remove_child(old)
				old.free()
		for i in built.size():
			t[1] += triangles(built[i].mesh)
			b[1] += size(built[i].mesh)
			body.add_child(built[i])
			body.move_child(built[i], i)
			built[i].owner = root
		if first and cell.has("old"):
			_take_out(body, cell.old)
		_colliders(body, cell.b_faces, root)
	_signs_and_spots(root, cell, first)
	if not first:   # start from the walk map of before the first time, if it was kept (else its pieces round the houses are cut out and laid again)
		_old_walk(root, path)
	var tidy := Tidy.new(root, cell.solids)
	tidy.run()
	var was_open: Array = root.get_node("OpenHouses").houses.map(func(h: Dictionary) -> String: return str(h.file)) if root.has_node("OpenHouses") else []
	OpenHouse.add(root, cell.open_houses, cell.trim_mat)
	n.drives += Driveways.lay(root, cell.solids, cell.drive_mat)
	n.ways += OpenHouse.walk(root, cell.solids, cell.open_houses)
	n.moved += tidy.moved
	n.gone += tidy.gone
	n.built += (cell.solids as Array).size()
	n.open += (cell.open_houses as Array).size()
	tris.before += t[0]
	tris.after += t[1]
	bytes.before += b[0]
	bytes.after += b[1]
	var was := FileAccess.get_file_as_bytes(path).size()
	if not dry:
		for o: Dictionary in cell.open_houses:
			if not o.rooms.left_out.is_empty():
				log.append("     house %s: no way to %s" % [o.id, ", ".join(o.rooms.left_out.map(func(i: int) -> String: return str(o.rooms.fp.rooms[i].kind)))])
			room_tris += o.rooms.shell(o.file, o.file.get_base_dir())
			room_bytes += FileAccess.get_file_as_bytes(o.file).size()
		for f: String in was_open:   # insides of houses that are closed now
			if not cell.open_houses.any(func(o: Dictionary) -> bool: return str(o.file) == f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		_own(root, root)
		root.set_meta(META, version)
		root.set_meta("porch_steps", 1)   # the ramps over the steps are in the colliders already
		_save(root, path)
	root.free()
	files.before += was
	files.after += FileAccess.get_file_as_bytes(path).size()
	log.append("%s: %d open, house triangles %d -> %d, %.2f -> %.2f MB, file %d -> %d KB, %d props moved, %d gone" % [key, (cell.open_houses as Array).size(), t[0], t[1], b[0] / 1048576.0,
		b[1] / 1048576.0, was / 1024, FileAccess.get_file_as_bytes(path).size() / 1024, tidy.moved, tidy.gone])
	n.cells += 1


func _old_walk(root: Node, path: String) -> void:
	var kept := _open(path.get_base_dir() + "_before_rebuild/" + path.get_file()) if FileAccess.file_exists(path.get_base_dir() + "_before_rebuild/" + path.get_file()) else null
	var now := root.get_node_or_null("Navigation") as NavigationRegion3D
	var was := kept.get_node_or_null("Navigation") as NavigationRegion3D if kept else null
	if now and was and rest(kept) == rest(root):   # (else that copy is from before the cell was built anew: its walk map leads through what stands there now)
		now.navigation_mesh = was.navigation_mesh
	if kept:
		kept.free()


# Everything in a cell that houses have nothing to do with, as text: it must be the same before and after a houses run (tests/houses_test).
static func rest(cell: Node) -> Array:
	var out: Array = []
	for n in cell.get_children():
		var name := str(n.name)
		if name in ["Buildings", "Clutter", "Vegetation", "LootSpots", "ZombieSpawns", "OpenHouses", "FxSpots", "WallArt", "Navigation", "PhysSpots", "Street_driveway"] or name.begins_with("StoreSign_"):
			continue
		var line := "%s %s %d" % [name, n.get_class(), n.get_child_count()]
		if n is MeshInstance3D and n.mesh:
			line += " %.2v" % n.mesh.get_aabb().size
		if n is Node3D:
			line += " %.2v" % (n as Node3D).position
		out.append(line)
	return out


# The old houses' triangles out of the body's shared collider and of the roof mesh they share with tractors and the like.
func _take_out(body: Node, old: Dictionary) -> void:
	for c in body.get_children():
		if c is CollisionShape3D and str(c.name) == "StepRamps":
			body.remove_child(c)
			c.free()
		elif c is CollisionShape3D and c.shape is ConcavePolygonShape3D:
			var kept := _without((c.shape as ConcavePolygonShape3D).get_faces(), old.b_faces)
			if kept.is_empty():
				body.remove_child(c)
				c.free()
			else:
				n.left += kept.size() / 3
				var s := ConcavePolygonShape3D.new()
				s.backface_collision = true
				s.set_faces(kept)
				c.shape = s
				c.name = "Kept"
	var roofs := body.get_node_or_null("Roofs") as MeshInstance3D
	if roofs:
		var a: Array = roofs.mesh.surface_get_arrays(0)
		var gone: PackedVector3Array = _arrays(old.roof_st)[Mesh.ARRAY_VERTEX]
		var keep := _keep(a[Mesh.ARRAY_VERTEX], gone)
		if a[Mesh.ARRAY_INDEX] != null:
			log.append("FAIL a roof mesh with an index, left as it is")
		elif keep.is_empty():
			body.remove_child(roofs)
			roofs.free()
		else:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in keep:
				for k in 3:
					st.set_color(a[Mesh.ARRAY_COLOR][i + k])
					st.set_normal(a[Mesh.ARRAY_NORMAL][i + k])
					st.add_vertex(a[Mesh.ARRAY_VERTEX][i + k])
			roofs.mesh = st.commit()


static func _name_of(a: Vector3, b: Vector3, c: Vector3) -> Vector3i:
	return Vector3i(((a + b + c) * 20.0).round())


# First corners of the triangles of all that are not in gone (compared by their middles, 2 cm).
static func _keep(all: PackedVector3Array, gone: PackedVector3Array) -> PackedInt32Array:
	var known := {}
	for i in range(0, gone.size(), 3):
		var q := _name_of(gone[i], gone[i + 1], gone[i + 2])
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					known[q + Vector3i(dx, dy, dz)] = true
	var out := PackedInt32Array()
	for i in range(0, all.size(), 3):
		if not known.has(_name_of(all[i], all[i + 1], all[i + 2])):
			out.append(i)
	return out


static func _without(all: PackedVector3Array, gone: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in _keep(all, gone):
		out.append_array([all[i], all[i + 1], all[i + 2]])
	return out


func _colliders(body: Node, faces: PackedVector3Array, root: Node) -> void:
	var old := body.get_node_or_null("Houses")
	if old:
		body.remove_child(old)
		old.free()
	if faces.is_empty():
		return
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	var c := CollisionShape3D.new()
	c.name = "Houses"
	c.shape = s
	body.add_child(c)
	c.owner = root


# Store signs and the houses' effect spots (doors a horde slams, smoke, dripping gutters).
func _signs_and_spots(root: Node, cell: Dictionary, first: bool) -> void:
	for s in root.get_children():
		if str(s.name).begins_with("StoreSign_"):
			root.remove_child(s)
			s.free()
	for s in (cell.root as Node).get_children():
		if str(s.name).begins_with("StoreSign_"):
			(cell.root as Node).remove_child(s)
			root.add_child(s)
			s.owner = root
	var mine: Array = _spots(cell.root)
	var gone: Array = root.get_meta("house_spots", [])
	if first and cell.has("old"):
		gone = _spots(cell.old.root)
	var holder := root.get_node_or_null("FxSpots")
	if holder == null:
		if mine.is_empty():
			return
		holder = Node3D.new()
		holder.name = "FxSpots"
		root.add_child(holder)
		holder.owner = root
	var names := {}
	for s: Array in gone:
		names["%s %.1v" % [s[0], s[1]]] = true
	var all: Array = (holder.get_meta("spots", []) as Array).filter(func(s: Array) -> bool: return not names.has("%s %.1v" % [s[0], s[1]]))
	holder.set_meta("spots", all + mine)
	root.set_meta("house_spots", mine)


static func _spots(root: Node) -> Array:
	var h := root.get_node_or_null("FxSpots")
	return h.get_meta("spots") if h else []


func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		if c.owner == null:
			c.owner = root
		_own(c, root)


# Written beside the old file and loaded back before it takes its place.
# The cell at this path was built anew: the copy of how it was before its houses came is of no more use (D-227).
static func forget(path: String) -> void:
	for f in [path.get_file(), path.get_file().replace(".scn", "_far.scn")]:
		var old := ProjectSettings.globalize_path(path.get_base_dir() + "_before_rebuild/" + f)
		if FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)


func _save(root: Node3D, path: String) -> void:
	var keep := path.get_base_dir() + "_before_rebuild"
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


func progress(row: int, of: int, seconds: float) -> void:
	_write("working: rows up to %d of %d, %.0f s, %s" % [row, of, seconds, n])


func finish(seconds: float, _examples: Dictionary) -> String:
	log.append("Porch or steps in a street: %s" % road)
	if not on_road.is_empty():
		log.append("On a carriageway: %d houses, at x, z: %s" % [on_road.size(), "; ".join(on_road)])
	var msg := "DONE in %.0f s: %d cells changed (%d open houses, %d ways in, %d drives and paths), %d done before, %d not on disk, %d failed; far shells %d (%d triangles out, %d in, %d of other buildings kept), %d failed; %d props moved, %d gone; triangles of other things kept %d; house triangles %d -> %d, mesh memory %.1f -> %.1f MB, files %.1f -> %.1f MB; insides: %d triangles, %.1f MB" % [
		seconds, n.cells, n.open, n.ways, n.drives, n.skipped, n.missing, n.failed, n.far, far_tris.out, far_tris.into, n.far_left, n.far_failed, n.moved, n.gone, n.left, tris.before, tris.after, bytes.before / 1048576.0, bytes.after / 1048576.0, files.before / 1048576.0, files.after / 1048576.0, room_tris, room_bytes / 1048576.0]
	if n.cells > 8 and n.built == 0:
		msg += "\nFAIL not one house of the new kind was built: look for SCRIPT ERROR in the output"
	_write(msg)
	return msg


func _write(last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/rebuild_houses.txt", FileAccess.WRITE)
	f.store_string("\n".join(log) + "\n" + last)
	f.close()
