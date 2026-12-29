# MakeLightFiles - D-221: writes the light version of every map cell and landmark (see scripts/world/light_files.gd), the last step after any cell or landmark build.
#   world/generated/cells_light/cell_x_z.scn: the cell without anything drawn - ground, walls, colliders, walk map, spawn markers, loot boxes, spots; trees and
#     loose clutter as invisible lists (disc flight and the physics props read their places). For the host under far players.
#   world/generated/landmark_shells/<file>.scn: the landmark with every node, but its own mesh nodes empty; meta "looks" lists them, "looks_box" is its size.
# Up to date ones are skipped (sizes of the originals in index.json); "again" in tests/_look/light_files_in.txt redoes all. Every file is loaded back and
# compared: same node paths, same colliders. Log: tests/_look/light_files.txt. About 3-5 minutes for 800 cells the first time.
# Depends on: LightFiles, the cell index, data/map/landmarks.json, pois.json, PropFit (name_roles), data/tuning/physics_props.json (from_clutter).
extends Node

const DRAWN := ["GeometryInstance3D", "Decal", "Light3D", "ReflectionProbe", "FogVolume"]
const VERSION := 2   # of the light cells: a new number does them all again once
const LOG := "res://tests/_look/light_files.txt"

var _log := PackedStringArray()
var _bad := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	if DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_MINIMIZED
	ResourceLoader.set_abort_on_missing_resources(false)  # a missing picture must not stop this: pictures are left out anyway
	await get_tree().process_frame
	var again := FileAccess.file_exists("res://tests/_look/light_files_in.txt") and FileAccess.get_file_as_string("res://tests/_look/light_files_in.txt").contains("again")
	var t0 := Time.get_ticks_msec()
	var idx: Dictionary = DataLoader.load_json(str(DataLoader.load_json("res://data/map/streaming.json").index_path))
	var cells: Array = idx.cells.keys().map(func(k: String) -> String: return str(idx.cells[k].get("near", "")))
	await _all(cells, LightFiles.CELLS, _light_cell, again)
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	lms.merge(DataLoader.load_json("res://data/map/pois.json").get("pois", {}))
	var paths := {}
	for key: String in lms:
		if lms[key] is Dictionary and str(lms[key].get("scene", "")).ends_with(".scn"):  # hand-made .tscn (bunker, house, courses) build themselves at load
			paths[str(lms[key].scene)] = true
	await _all(paths.keys(), LightFiles.LANDMARKS, _shell, again)
	_say("%s in %.0f s, %d failure(s)" % ["DONE", (Time.get_ticks_msec() - t0) / 1000.0, _bad])
	get_tree().quit()


func _all(files: Array, dir: String, make: Callable, again: bool) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var index: Dictionary = {}
	if FileAccess.file_exists(dir + "/index.json"):
		index = DataLoader.load_json(dir + "/index.json")
	if dir == LightFiles.CELLS and int(index.get("version", 0)) != VERSION:
		again = true   # made by an older way of this tool
	var done := 0
	var same := 0
	var before := 0.0
	var after := 0.0
	for full: String in files:
		if full == "" or not FileAccess.file_exists(full):
			continue
		var name := full.get_file()
		var size := LightFiles.size_of(full)
		if not again and int(index.get(name, -1)) == size and FileAccess.file_exists(dir + "/" + name):
			same += 1
			continue
		index.erase(name)
		var scene := ResourceLoader.load(full, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if scene == null:
			_fail("%s cannot be read" % full)
			continue
		var root := scene.instantiate() as Node3D
		if root == null:
			_fail("%s cannot be built" % full)
			continue
		var want := _facts(root)
		make.call(root)
		var ps := PackedScene.new()
		var err := ps.pack(root)
		if err == OK:
			err = ResourceSaver.save(ps, dir + "/" + name, ResourceSaver.FLAG_COMPRESS)
		var back := (ResourceLoader.load(dir + "/" + name, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() if err == OK else null
		var got := _facts(back) if back else {}
		if err != OK or got != want:
			_fail("%s: %s" % [name, error_string(err) if err != OK else _difference(want, got)])
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/" + name))
		else:
			index[name] = size
			done += 1
			before += size
			after += LightFiles.size_of(dir + "/" + name)
		if back:
			back.free()
		root.free()
		if done % 20 == 0:
			_save_index(dir, index)
			_say("working: %s %d of %d" % [dir.get_file(), done + same, files.size()], true)
			await get_tree().process_frame
	if dir == LightFiles.CELLS:
		index["version"] = VERSION
	_save_index(dir, index)
	_say("%s: %d made (%.1f MB from %.1f MB), %d were up to date" % [dir.get_file(), done, after / 1048576.0, before / 1048576.0, same])


# What must be the same in the light file: every scripted node and marker by path, every collision shape with its place.
func _facts(root: Node) -> Dictionary:
	var scripts := {}
	var shapes := {}
	var maps := 0
	for n: Node in root.find_children("*", "", true, false):
		var p := str(root.get_path_to(n))
		if n.get_script() or n is Marker3D or n.has_meta("spots"):
			scripts[p] = true
		if n is CollisionShape3D:
			var s := (n as CollisionShape3D).shape
			var kind := s.get_class() if s else "none"
			if s is ConcavePolygonShape3D:
				kind += str((s as ConcavePolygonShape3D).get_faces().size())
			shapes[p] = [kind, (n as Node3D).transform.origin.snapped(Vector3.ONE * 0.001)]
		if n is NavigationRegion3D:
			maps += 1
	return {"scripts": scripts, "shapes": shapes, "maps": maps}


func _difference(a: Dictionary, b: Dictionary) -> String:
	for part: String in ["scripts", "shapes"]:
		for k: String in a[part]:
			if not (b.get(part, {}) as Dictionary).has(k) or b[part][k] != a[part][k]:
				return "%s %s is missing or different" % [part, k]
	return "more or fewer things than the original"


func _light_cell(root: Node) -> void:
	var clutter: Array = (DataLoader.load_json("res://data/tuning/physics_props.json").get("from_clutter", {}) as Dictionary).keys()
	var gone: Array[Node] = []
	for n: Node in root.find_children("*", "", true, false):
		if not DRAWN.any(func(k: String) -> bool: return n.is_class(k)):
			continue
		var mmi := n as MultiMeshInstance3D
		var parent := str(n.get_parent().name)
		if mmi and mmi.multimesh and ((parent == "Vegetation" and str(n.name).begins_with("tree_"))
				or (parent == "Clutter" and clutter.any(func(p: String) -> bool: return str(n.name).begins_with(p)))):
			_only_places(mmi)
		elif n.get_script() == null and n.get_child_count() == 0:
			gone.append(n)
	for n in gone:
		n.free()
	for n: Node in root.get_children():  # holders with nothing left in them
		if n.get_class() == "Node3D" and n.get_child_count() == 0 and n.get_meta_list().is_empty() and n.get_script() == null:
			n.free()


# A MultiMesh keeps where its things stand, without the thing; a tree's outline for thrown discs is a note on its mesh.
func _only_places(mmi: MultiMeshInstance3D) -> void:
	var old := mmi.multimesh
	var mm := MultiMesh.new()
	mm.transform_format = old.transform_format
	mm.instance_count = old.instance_count
	var from := old.buffer   # as a whole: single transforms are lost with --headless (D-225), and so all light files made that way had their trees and cans nowhere (D-227)
	var wide := from.size() / maxi(old.instance_count, 1)
	if wide < 12:
		_fail("%s: no places to copy" % mmi.name)
	else:
		var places := PackedFloat32Array()
		for i in old.instance_count:
			places.append_array(from.slice(i * wide, i * wide + 12))
		mm.buffer = places
	if old.mesh and old.mesh.has_meta("tree_shape"):
		var empty := ArrayMesh.new()
		empty.set_meta("tree_shape", old.mesh.get_meta("tree_shape"))
		mm.mesh = empty
	mmi.multimesh = mm
	mmi.material_override = null
	mmi.visible = false


func _shell(root: Node) -> void:
	var roles: Dictionary = PropFit.cfg().get("name_roles", {})
	var looks := PackedStringArray()
	var box := AABB()
	var first := true
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var here := _in_root(root, g) * g.get_aabb()
		if here.size != Vector3.ZERO:
			box = here if first else box.merge(here)
			first = false
		if n.owner != root or n.get_script() or n.scene_file_path != "" or not (n is MeshInstance3D or n is MultiMeshInstance3D):
			continue
		var base := str(n.name)
		if base.rfind("_") > 0 and base.substr(base.rfind("_") + 1).is_valid_int():
			base = base.substr(0, base.rfind("_"))
		if roles.has(base) or n.is_in_group("no_shell"):
			continue
		if n is MeshInstance3D:
			for i in (n as MeshInstance3D).get_surface_override_material_count():
				(n as MeshInstance3D).set_surface_override_material(i, null)
			(n as MeshInstance3D).mesh = null
		else:
			(n as MultiMeshInstance3D).multimesh = null
		g.material_override = null
		g.material_overlay = null
		looks.append(str(root.get_path_to(n)))
	root.set_meta("looks", looks)
	root.set_meta("looks_box", box)


func _in_root(root: Node, n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p and p != root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _save_index(dir: String, index: Dictionary) -> void:
	var f := FileAccess.open(dir + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, "\t"))


func _fail(s: String) -> void:
	_bad += 1
	_say("FAIL " + s)


func _say(s: String, passing := false) -> void:
	print("LIGHT: " + s)
	if not passing:
		_log.append(s)
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	f.store_string("\n".join(_log) + ("\n" + s if passing else "") + "\n")
