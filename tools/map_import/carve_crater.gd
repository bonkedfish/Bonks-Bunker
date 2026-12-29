# CarveCrater - D-224 C: puts the bomb crater into the finished map without a rebuild (a few minutes). Run it once after build_bomb_crater.tscn; it can be stopped at any
# time and started again (cells that are done carry a mark, the first version of each stays in <cells>_before_crater/; to undo, copy those back).
# In the map cells the crater touches: the ground inside its squares goes (drawn ground, collider), everything that stood there or was blown down near it goes
# (trees, crops, props with their colliders, loot spots), the 3D grass is taken off its mask, and the walk map is baked again with the crater's own ground
# in it. In the far shells: the same squares and the trees. index.json gets the crater's height. build_cells.gd does all this to new cells by itself.
# AFTER it: tools/map_import/make_light_files.tscn (only what changed), build_world_map.tscn. Args: --dir=<cells folder> (tests), --redo (start from the kept cells again).
# Log: tests/_look/carve_crater.txt, last line "N failure(s)". Depends on: CraterShape, build_cells.gd (nav_template), nav_faces.gd, CellGrid, landmarks.json.
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")
const NavFaces := preload("res://tools/map_import/nav_faces.gd")
const KEY := "bomb_crater"
const META := "crater"
const VERSION := 1
const STAY := ["Water", "WaterSurface", "WaterBed", "Navigation", "Boundary", "Paving", "Bridges"]

var _dir := ""
var _grid: CellGrid
var _shape: CraterShape
var _log := PackedStringArray()
var _bad := 0
var _n := {"ground": 0, "plants": 0, "shapes": 0, "spots": 0, "far": 0, "mask": 0}


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MINIMIZED
	ResourceLoader.set_abort_on_missing_resources(false)
	await get_tree().process_frame
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	_dir = str(cfg.cells_dir)
	var redo := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
		redo = redo or a == "--redo"
	_grid = CellGrid.from_config(cfg)
	var lm: Dictionary = DataLoader.load_json("res://data/map/landmarks.json").get(KEY, {})
	if lm.is_empty() or not ResourceLoader.exists(str(lm.get("scene", ""))):
		_say("FAIL no crater: run tools/landmarks/build_bomb_crater.tscn first")
		_bad += 1
		_end(t0)
		return
	_shape = CraterShape.new(DataLoader.load_json(str(lm.crater)))
	var y := _height(cfg, lm)
	_index(y)
	var reach := 214.0
	var c0 := _grid.cell_of(Vector3(_shape.map.x - reach, 0, _shape.map.y - reach))
	var c1 := _grid.cell_of(Vector3(_shape.map.x + reach, 0, _shape.map.y + reach))
	if redo:
		_put_back()
	for z in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			_cell(Vector2i(x, z), y, str(lm.scene))
			_far(Vector2i(x, z))
			await get_tree().process_frame
	_end(t0)


func _end(t0: int) -> void:
	_say("CRATER in %.0f s: %d ground triangles, %d plants and props, %d colliders, %d spots gone from the cells; %d far triangles, %d grass squares" % [(Time.get_ticks_msec() - t0) / 1000.0,
		_n.ground, _n.plants, _n.shapes, _n.spots, _n.far, _n.mask])
	_say("%d failure(s)" % _bad)
	get_tree().quit()


func _say(s: String) -> void:
	print("CARVE: " + s)
	_log.append(s)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/carve_crater.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()


func _height(cfg: Dictionary, lm: Dictionary) -> float:
	var path := str(cfg.elevation_path)
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(path))
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var field := HeightField.new(tif.width, tif.height, tif.values, DataLoader.load_json(path + ".json").bbox, proj)
	var p := proj.to_local(float(lm.lat), float(lm.lon))
	return snappedf(field.sample(p.x, p.y), 0.001)


# The loader puts a landmark at the height written here.
func _index(y: float) -> void:
	var path := _dir + "/index.json"
	var idx := DataLoader.load_json(path)
	if idx.is_empty() or (idx.landmarks as Dictionary).get(KEY, INF) == y:
		return
	idx.landmarks[KEY] = y
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	f.store_string(JSON.stringify(idx, "\t"))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".new"), ProjectSettings.globalize_path(path))
	_say("index.json: crater at %.3f m" % y)


# --- one near cell ---------------------------------------------------------------------------------------------------

func _cell(c: Vector2i, y: float, scene: String) -> void:
	var path := "%s/cell_%s.scn" % [_dir, _grid.key(c)]
	_heal(path)
	if not FileAccess.file_exists(path):
		_say("no cell %s" % _grid.key(c))
		return
	var root := _load(path)
	if root == null:
		return
	if int(root.get_meta(META, 0)) == VERSION:
		root.free()
		return
	var rect := _grid.rect_of(c)
	var owns := _owned(rect)
	if owns:
		_ground(root)
	for n: Node in root.get_children():
		if not str(n.name) in STAY and str(n.name) != "Terrain" and not str(n.name).begins_with("Street_"):
			_clear(n, Vector3.ZERO)
	_mask(c, rect)
	if owns and not _walk_map(root, c, y, scene):
		_bad += 1
		_say("FAIL %s: no walk map" % _grid.key(c))
		root.free()
		return
	root.set_meta(META, VERSION)
	var before := _facts(root)
	var err := _save(root, path, before)
	root.free()
	if err == "":
		_say("cell %s%s" % [_grid.key(c), "" if owns else " (only what stood there)"])
	else:
		_bad += 1
		_say("FAIL %s: %s, left as it was" % [_grid.key(c), err])


func _owned(rect: Rect2) -> bool:
	for r: Array in _shape.rects():
		if Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]).intersects(Rect2(rect.position - _shape.map, rect.size)):
			return true
	return false


func _local(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) - _shape.map


func _inside(p: Vector3) -> bool:
	var q := _local(p)
	return _shape.owns(q.x, q.y)


# Drawn ground and collider without the triangles that lie in the crater's squares.
func _ground(root: Node3D) -> void:
	var body := root.get_node_or_null("Terrain") as StaticBody3D
	if body == null:
		return
	for n: Node in body.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			_n.ground += _thin_mesh(n as MeshInstance3D, _inside)
		elif n is CollisionShape3D and (n as CollisionShape3D).shape is HeightMapShape3D:
			_thin_map(n as CollisionShape3D)
		elif n is CollisionShape3D and (n as CollisionShape3D).shape is ConcavePolygonShape3D:
			_thin_shape(n as CollisionShape3D)


# Leaves out every triangle whose middle is `gone`; the same vertices, normals, colours, tangents.
func _thin_mesh(mi: MeshInstance3D, gone: Callable) -> int:
	var out := ArrayMesh.new()
	var lost := 0
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			var mid := mi.position + (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
			if gone.call(mid):
				lost += 1
			else:
				keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		if keep.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mi.mesh.surface_get_material(s))
	if lost > 0:
		if out.get_surface_count() > 0:   # SurfaceTool drops the corners nobody uses any more
			var st := SurfaceTool.new()
			var clean := ArrayMesh.new()
			for s in out.get_surface_count():
				st.create_from(out, s)
				st.deindex()
				st.index()
				st.commit(clean)
				clean.surface_set_material(s, out.surface_get_material(s))
			out = clean
		mi.mesh = out
	return lost


# Corners all of whose squares belong to the crater become empty (SolidGround's way for holes). What is left of a square on the edge lies exactly on the crater's own ground.
func _thin_map(c: CollisionShape3D) -> void:
	var h := (c.shape as HeightMapShape3D).duplicate() as HeightMapShape3D
	var data := h.map_data
	var w := h.map_width
	var d := h.map_depth
	var changed := false
	for z in d:
		for x in w:
			var p := c.transform * Vector3(x - (w - 1) * 0.5, 0.0, z - (d - 1) * 0.5)
			var all := true
			for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				all = all and _inside(p + Vector3(o.x, 0, o.y))
			if all:
				data[z * w + x] = NAN
				changed = true
	if changed:
		h.map_data = data
		c.shape = h


func _thin_shape(c: CollisionShape3D) -> void:
	var f := (c.shape as ConcavePolygonShape3D).get_faces()
	var keep := PackedVector3Array()
	for i in range(0, f.size(), 3):
		if not _inside(c.position + (f[i] + f[i + 1] + f[i + 2]) / 3.0):
			keep.append_array([f[i], f[i + 1], f[i + 2]])
	if keep.size() == f.size():
		return
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(keep)
	c.shape = s


# What stood there. Instances become a crumb where they were (their numbers and the group's box stay, as RoadRelay does), colliders are switched off, spots go.
func _clear(n: Node, origin: Vector3) -> void:
	if not n is Node3D:
		return
	var at := origin + (n as Node3D).position
	if n is MultiMeshInstance3D:
		_clear_many(n as MultiMeshInstance3D)
		return
	var q := _local(at)
	var gone := at != Vector3.ZERO and _shape.clears(q.x, q.y)
	if n is CollisionShape3D:
		if gone and not (n as CollisionShape3D).disabled:
			(n as CollisionShape3D).disabled = true
			_n.shapes += 1
		return
	if gone and (n.get_script() != null or n is Marker3D or n is Decal or n is Label3D):   # loot and spawn spots, decals, signs
		n.get_parent().remove_child(n)
		n.free()
		_n.spots += 1
		return
	if n is MeshInstance3D and at == Vector3.ZERO and (n as MeshInstance3D).mesh:   # drawn in map coordinates: wires, painted ground
		_thin_mesh(n as MeshInstance3D, _inside)
	if n.has_meta("spots"):
		_clear_spots(n)
	for c: Node in n.get_children():
		_clear(c, at)


# Meta "spots" (FxSpots, PhysSpots): entries are dictionaries or arrays with a place in them; those inside go.
func _clear_spots(n: Node) -> void:
	var v: Variant = n.get_meta("spots")
	if not v is Array:
		return
	var keep := (v as Array).filter(func(e: Variant) -> bool:
		for x: Variant in (e if e is Array else (e as Dictionary).values() if e is Dictionary else []):
			var p: Variant = (x as Transform3D).origin if x is Transform3D else x
			if p is Vector3 and _inside(p):
				return false
		return true)
	_n.spots += (v as Array).size() - keep.size()
	n.set_meta("spots", keep)


func _clear_many(mmi: MultiMeshInstance3D) -> void:
	var mm := mmi.multimesh
	if mm == null:
		return
	var buf := mm.buffer
	var size := buf.size() / maxi(mm.instance_count, 1)
	var lost := 0
	for i in (mm.instance_count if size >= 12 else 0):
		var k := i * size
		var q := _local(mmi.transform * Vector3(buf[k + 3], buf[k + 7], buf[k + 11]))
		if absf(buf[k]) + absf(buf[k + 1]) + absf(buf[k + 2]) < 0.01 or not _shape.clears(q.x, q.y):
			continue
		for j in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
			buf[k + j] *= 0.001
		lost += 1
	if lost == 0:
		return
	_n.plants += lost
	if lost == mm.instance_count:
		mmi.visible = false
	var copy: MultiMesh = mm.duplicate()
	copy.buffer = buf
	mmi.multimesh = copy


# No 3D grass on burnt ground (world/generated/grass, build_grass_masks.gd does the same from landmarks.json grass_clear).
func _mask(c: Vector2i, rect: Rect2) -> void:
	var t := DataLoader.load_json("res://data/tuning/grass.json")
	var path := "%s/cell_%s.res" % [t.mask_dir, _grid.key(c)]
	if not ResourceLoader.exists(path) or not _dir.begins_with("res://world/generated"):
		return
	var img := (load(path) as Image).duplicate() as Image
	var m := float(t.mask_m)
	var none := Color8(int(t.mask_values.none), 0, 0)
	var lost := 0
	for y in img.get_height():
		for x in img.get_width():
			var q := rect.position + Vector2(x + 0.5, y + 0.5) * m - _shape.map
			if q.length() <= 128.0 and img.get_pixel(x, y).r8 != int(t.mask_values.none):
				img.set_pixel(x, y, none)
				lost += 1
	if lost > 0:
		_n.mask += lost
		ResourceSaver.save(img, path, ResourceSaver.FLAG_COMPRESS)


# --- the walk map ----------------------------------------------------------------------------------------------------

# Baked from this cell, its neighbours (2 m over the border, so that the tiles meet) and the crater.
func _walk_map(root: Node3D, c: Vector2i, y: float, scene: String) -> bool:
	var region := root.get_node_or_null("Navigation") as NavigationRegion3D
	if region == null:
		region = NavigationRegion3D.new()
		region.name = "Navigation"
		root.add_child(region)
	var world := Node3D.new()
	add_child(world)
	world.add_child(root.duplicate())
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var p := "%s/cell_%s.scn" % [_dir, _grid.key(c + Vector2i(dx, dz))]
			if (dx != 0 or dz != 0) and FileAccess.file_exists(p):
				var other := _load(p)
				if other:
					if int(other.get_meta(META, 0)) != VERSION and _owned(_grid.rect_of(c + Vector2i(dx, dz))):
						_ground(other)
					world.add_child(other)
	var lm := (load(scene) as PackedScene).instantiate() as Node3D
	for n: Node in lm.get_children():   # only what is solid
		if n.get_script() != null:
			lm.remove_child(n)
			n.free()
	lm.position = Vector3(_shape.map.x, y, _shape.map.y)
	world.add_child(lm)
	var r := _grid.rect_of(c)
	var b := BuildCells.NAV_BORDER
	var box := AABB(Vector3(r.position.x - b, -200.0, r.position.y - b), Vector3(r.size.x + b * 2.0, 400.0, r.size.y + b * 2.0))
	var nm := BuildCells.nav_template()
	var source := NavigationMeshSourceGeometryData3D.new()
	var maps := NavFaces.take_out(world, box)
	NavigationServer3D.parse_source_geometry_data(nm, source, world)
	NavFaces.add(source, maps)
	nm.border_size = b
	nm.edge_max_error = 1.0
	nm.filter_baking_aabb = box
	BuildCells.nav_rough(nm)
	NavigationServer3D.bake_from_source_geometry_data(nm, source)
	remove_child(world)
	world.free()
	if nm.get_polygon_count() == 0:
		return false
	region.navigation_mesh = nm
	print("CARVE: walk map %s: %d polygons" % [_grid.key(c), nm.get_polygon_count()])
	return true


# --- one far shell ---------------------------------------------------------------------------------------------------

func _far(c: Vector2i) -> void:
	var path := "%s/cell_%s_far.scn" % [_dir, _grid.key(c)]
	_heal(path)
	if not FileAccess.file_exists(path):
		return
	var root := _load(path)
	if root == null or int(root.get_meta(META, 0)) == VERSION:
		if root:
			root.free()
		return
	var lost := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		lost += _thin_mesh(mi, _inside)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			lost += _thin_mesh_high(mi)
	_n.far += lost
	root.set_meta(META, VERSION)
	var err := _save(root, path, _facts(root))
	root.free()
	if err != "":
		_bad += 1
		_say("FAIL far %s: %s, left as it was" % [_grid.key(c), err])


# Everything of the shell that stands up within 190 m: far trees (the ground is flat there, water and roads are too).
func _thin_mesh_high(mi: MeshInstance3D) -> int:
	var arr := mi.mesh.surface_get_arrays(0)
	var tall := {}
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	for i in range(0, idx.size(), 3):
		var p := v[idx[i]]
		var q := v[idx[i + 1]]
		var r := v[idx[i + 2]]
		var mid := (p + q + r) / 3.0
		if maxf(p.y, maxf(q.y, r.y)) - minf(p.y, minf(q.y, r.y)) > 0.9 and _local(mid).length() < 190.0 and maxf(p.distance_to(q), q.distance_to(r)) < 14.0:
			tall[Vector3i((mid * 100.0).round())] = true
	if tall.is_empty():
		return 0
	return _thin_mesh(mi, func(mid: Vector3) -> bool: return tall.has(Vector3i(((mid - mi.position) * 100.0).round())))


# --- files -----------------------------------------------------------------------------------------------------------

func _load(path: String) -> Node3D:
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var root := ps.instantiate() as Node3D if ps else null
	if root == null:
		_bad += 1
		_say("FAIL %s does not load" % path)
	return root


func _kept(path: String) -> String:
	return path.get_base_dir() + "_before_crater/" + path.get_file()


# Stopped between two renames: the first version is still there.
func _heal(path: String) -> void:
	if not FileAccess.file_exists(path) and FileAccess.file_exists(_kept(path)):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(_kept(path)), ProjectSettings.globalize_path(path))


func _put_back() -> void:
	var dir := _dir + "_before_crater"
	for f in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		if f.ends_with(".scn"):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(dir + "/" + f), ProjectSettings.globalize_path(_dir + "/" + f))


func _facts(root: Node) -> String:
	var faces := 0
	var tris := 0
	var all := root.find_children("*", "", true, false)
	for n in all:
		if n is CollisionShape3D and (n as CollisionShape3D).shape is ConcavePolygonShape3D:
			faces += ((n as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces().size()
		elif n is MeshInstance3D and (n as MeshInstance3D).mesh:
			tris += (n as MeshInstance3D).mesh.get_surface_count()
		elif n is NavigationRegion3D:
			tris += (n as NavigationRegion3D).navigation_mesh.get_polygon_count() if (n as NavigationRegion3D).navigation_mesh else 0
	return "%d %d %d" % [all.size(), faces, tris]


# "" when the new cell is in place: written beside the old one, read back and compared first.
func _save(root: Node3D, path: String, want: String) -> String:
	_own(root, root)
	var packed := PackedScene.new()
	var tmp := path.get_base_dir() + "/tmp_" + path.get_file()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, tmp, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		return "saving: " + error_string(err)
	var back := ResourceLoader.load(tmp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var again: Node = back.instantiate() if back else null
	var same := again != null and _facts(again) == want
	if again:
		again.free()
	if not same:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "came back different"
	var keep := _kept(path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(keep.get_base_dir()))
	if not FileAccess.file_exists(keep.get_base_dir() + "/.gdignore"):
		FileAccess.open(keep.get_base_dir() + "/.gdignore", FileAccess.WRITE).close()
	if not FileAccess.file_exists(keep):
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(keep))
	if err == OK:
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	return "" if err == OK else error_string(err)


func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		if node == root or node.owner == root or c.owner == null:
			c.owner = root
		_own(c, root)
