# RoadRelay - D-221: puts freshly built roads and ground (build_cells.gd "roads_only", on the bed of road_grade.gd) into a
# map cell that is saved already. Swapped: Street_* meshes, Terrain mesh and collider, WaterBed. Moved up or down by exactly as
# much as the ground under them: plants, props and their colliders, decals, signs, power lines, painted ground, loot and
# spawn spots, navmesh. Left alone: buildings, water, wall art. The old "Paving" goes; solidify_cells.gd makes the cell
# solid again afterwards (relay_roads.gd runs both). A copy of each old cell stays in <cells>_before_roads/.
# Bridges (bridge_decks.gd): a body "Bridges" with its own meshes; cars, lamps and litter that stood on the old dip go up on the
# deck, plants and mail boxes there are shrunk to nothing (their numbers stay the same). build_cells.gd uses these two as well.
# Offline only. Depends on: solid_ground.gd (its marker), HeightField.grade, bridge_decks.gd.
extends RefCounted

const SolidGround := preload("res://tools/map_import/solid_ground.gd")
const BridgeKit := preload("res://tools/map_import/bridge_kit.gd")  # D-227
const RoadPlants := preload("res://tools/map_import/road_plants.gd")
const META := "even_roads"
const VERSION := 1
const KEEP := ["Terrain", "WaterBed", "Water", "WaterSurface", "Buildings", "Paving", "WallArt", "Boundary", "Navigation", "Bridges", "Rail"]
const ON_DECK := ["car", "covered", "barrier", "lamp", "light", "debris", "litter", "trash", "rubble", "cone", "tire", "oil", "scorch", "decal", "crash"]
const AWAY := -60.0   # answer of _lift(): put this away

static var make_missing := false   # tests: also write cells that aren't there (roads and ground only)

var on_road := Callable()         # (point, r) -> bool: on a carriageway (build_cells._on_carriageway)
var before: HeightField            # its grade says how much every spot moves
var bridge_walls: Array = []      # D-227 of the cell bridges() did last: bridge_kit.gd walls
var decks: RefCounted             # BridgeDecks, null = none
var log := PackedStringArray()
var n := {"cells": 0, "skipped": 0, "missing": 0, "failed": 0, "moved": 0, "on_decks": 0, "ramps": 0, "trees": 0}
var most := 0.0
var most_at := ""


func cell(built: Dictionary, rect: Rect2, path: String, mats: Dictionary) -> void:
	var root: Node3D = null
	var kept := _kept(path)
	if not FileAccess.file_exists(path) and FileAccess.file_exists(kept):  # stopped between two renames
		DirAccess.copy_absolute(ProjectSettings.globalize_path(kept), ProjectSettings.globalize_path(path))
	if FileAccess.file_exists(path):
		var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		root = ps.instantiate() as Node3D if ps else null
		if root == null:
			n.failed += 1
			log.append("FAIL %s does not load" % path)
			return
		if int(root.get_meta(META, 0)) == VERSION:
			n.skipped += 1
			root.free()
			return
		if built.streets.is_empty() and not _touched(rect):
			n.skipped += 1  # no road near: nothing changes
			root.free()
			return
	elif make_missing:
		root = Node3D.new()
		root.name = path.get_file().get_basename()
	else:
		n.missing += 1
		return
	_ground(root, built, mats)
	_streets(root, built, mats)
	bridges(root, built, rect, mats)
	var moved := 0
	_trees_off_road(root)
	for c in root.get_children():
		if not str(c.name) in KEEP and not str(c.name).begins_with("Street_") and not str(c.name).begins_with("StoreSign"):
			moved += _move(c, Vector3.ZERO)
	_navigation(root)
	onto_decks(root)
	n.moved += moved
	if root.has_meta(SolidGround.META):
		root.remove_meta(SolidGround.META)
	var paving := root.get_node_or_null("Paving")
	if paving:
		root.remove_child(paving)
		paving.free()
	root.set_meta(META, VERSION)
	var err := _save(root, path)
	root.free()
	if err == "":
		n.cells += 1
	else:
		n.failed += 1
		log.append("FAIL %s: %s, left as it was" % [path, err])


# Were all of these cells finished by an earlier run? (<cells>_before_roads/done.txt; delete it to do everything again)
func all_done(paths: Array) -> bool:
	var list := FileAccess.get_file_as_string(_kept(paths[0]).get_base_dir() + "/done.txt").split("\n") \
		if FileAccess.file_exists(_kept(paths[0]).get_base_dir() + "/done.txt") else PackedStringArray()
	for path: String in paths:
		if not list.has(path.get_file()):
			return false
	n.skipped += paths.size()
	return true


func note_done(paths: Array) -> void:
	var dir := _kept(paths[0]).get_base_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + "/done.txt"
	var had := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(had + "\n".join(paths.map(func(p: String) -> String: return p.get_file())) + "\n")
	f.close()


func finish(seconds: float) -> String:
	log.append("ROADS in %.0f s: %d cells with new roads, %d without a road or done before, %d missing, %d failed; %d things moved along, the most %.2f m (%s); %d things on bridge decks; %d kerb ramps in the middle of a street and %d trees on the asphalt put away" % [
		seconds, n.cells, n.skipped, n.missing, n.failed, n.moved, most, most_at, n.on_decks, n.ramps, n.trees])
	print("\n".join(log))
	progress("")
	return log[-1]


func progress(last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/relay_roads.txt", FileAccess.WRITE)
	f.store_string("\n".join(log) + "\n" + last)
	f.close()


func _touched(rect: Rect2) -> bool:
	for z in range(0, int(rect.size.y) + 1, 8):
		for x in range(0, int(rect.size.x) + 1, 8):
			if absf(_lift(rect.position.x + x, rect.position.y + z)) > 0.005:
				return true
	return false


# How far the ground at (x, z) went up (+) or down.
func _lift(x: float, z: float) -> float:
	if _deck_pass:
		return _lift_onto_deck(x, z)
	var g: RefCounted = before.grade
	if g == null:
		return 0.0
	var r: Vector2 = g._road(x, z)
	if r.y <= 0.0:
		return 0.0
	return (r.x - _natural(x, z)) * r.y


func _natural(x: float, z: float) -> float:
	var g: RefCounted = before.grade
	before.grade = null
	var h := before.sample(x, z)
	before.grade = g
	return h


# --- bridges -------------------------------------------------------------------------------------------------------

func bridges(root: Node3D, built: Dictionary, rect: Rect2, mats: Dictionary) -> void:
	var old := root.get_node_or_null("Bridges")
	if old:
		root.remove_child(old)
		old.free()
	bridge_walls = []
	if (built.bridges as Dictionary).is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "Bridges"
	root.add_child(body)
	var hard := PackedVector3Array()
	var kit := BridgeKit.new(decks, func(x: float, z: float) -> float: return before.sample(x, z))
	for d: Dictionary in decks.all:
		if Array(d.at).any(func(p: Vector2) -> bool: return rect.grow(4.0).has_point(p)):
			kit.add(d, rect, _pier_clear)
	for id: String in built.bridges:  # the roads on them
		var st: SurfaceTool = built.bridges[id]
		st.generate_tangents()
		_mesh(body, "Bridge_" + id, st, mats["street_" + id], true)
	kit.finish(body, mats)
	hard.append_array(kit.hard)
	bridge_walls = kit.walls
	_shape(body, hard)


# D-227 the bridges in the far shell of a cell.
func far_bridges(st: SurfaceTool, rect: Rect2) -> void:
	if decks == null:
		return
	var kit := BridgeKit.new(decks, func(x: float, z: float) -> float: return before.sample(x, z))
	for d: Dictionary in decks.all:
		if Array(d.at).any(func(p: Vector2) -> bool: return rect.grow(4.0).has_point(p)):
			kit.far(st, d, rect, _pier_clear)


# D-227 metres from the ground up to the road of a bridge over p, 0 = none.
func road_over(p: Vector2) -> float:
	var d: Variant = decks.over(p) if decks else null
	return maxf(d[1] + float(d[0].get("lift", 0.06)) - before.sample(p.x, p.y), 0.0) if d != null and d[2] < float(d[0].half) + 0.2 else 0.0


var _deck_pass := false
var _kind := ""                  # what is being moved in the deck pass
var _gone: Array[Vector2] = []   # what was put away there


# After everything else is in the cell: what stands where a deck is now.
func onto_decks(root: Node3D) -> void:
	if decks == null or not root.has_node("Bridges"):
		return
	_deck_pass = true
	_gone.clear()
	for drawn: bool in [true, false]:  # the instances first: colliders and loot spots follow what they belong to
		for c in root.get_children():
			if str(c.name) in KEEP or str(c.name).begins_with("Street_") or str(c.name).begins_with("Paint_") \
					or str(c.name).begins_with("PowerLines") or str(c.name).begins_with("StoreSign"):
				continue
			_kind = "plant" if str(c.name) == "Vegetation" else ""
			if drawn:
				for m in c.find_children("*", "MultiMeshInstance3D", true, false):
					n.on_decks += _move_many(m as MultiMeshInstance3D)
			else:
				n.on_decks += _move(c, Vector3.ZERO)
	_deck_pass = false


func set_decks(d: RefCounted, ways: Array) -> void:
	decks = d
	for w: Dictionary in ways:
		if d.by_way.has(w.id):
			continue
		for i in w.pts.size() - 1:
			var box := Rect2(w.pts[i], Vector2.ZERO).expand(w.pts[i + 1]).grow(20.0)
			if d.all.any(func(k: Dictionary) -> bool: return box.intersects(Rect2(k.at[0], Vector2.ZERO).expand(k.at[-1]).grow(20.0))):
				lower_roads.append([w.pts[i], w.pts[i + 1], w.half])


# No carriageway below within r of p: room for a pier.
func _pier_clear(p: Vector2, r: float) -> bool:
	for w: Array in lower_roads:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) < float(w[2]) + r:
			return false
	return true


func _lift_onto_deck(x: float, z: float) -> float:
	var d: Variant = decks.over(Vector2(x, z), 0.3)
	if d == null:
		return 0.0
	var up: float = d[1] + 0.06 - before.sample(x, z)
	if d[0].get("v") != null and _kind == "plant" and up > 1.8:  # D-227 what grows under a high bridge stays there (no trees: viaduct_plan.gd refuses())
		return 0.0
	if _kind == "plant" or (_kind != "" and not ON_DECK.any(func(k: String) -> bool: return _kind.contains(k))):
		if up > 7.0:
			return 0.0
		_gone.append(Vector2(x, z))
		return AWAY
	if _gone.any(func(g: Vector2) -> bool: return g.distance_squared_to(Vector2(x, z)) < 0.4):
		return AWAY
	# on a road that passes under the bridge?
	for w: Array in lower_roads:
		if (Vector2(x, z)).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), w[0], w[1])) < w[2] + 1.0:
			return 0.0
	return up


var lower_roads: Array = []      # [a, b, half] of every carriageway piece that is no bridge and comes near a deck


# --- the new parts -------------------------------------------------------------------------------------------------

func _ground(root: Node3D, built: Dictionary, mats: Dictionary) -> void:
	var body := root.get_node_or_null("Terrain") as StaticBody3D
	var mat: Material = mats.ground
	if body == null:
		body = StaticBody3D.new()
		body.name = "Terrain"
		root.add_child(body)
	else:
		var old := body.get_node_or_null("Mesh") as MeshInstance3D
		if old and old.material_override:
			mat = old.material_override
		for c in body.get_children():
			body.remove_child(c)
			c.free()
	var st: SurfaceTool = built.terrain_st
	st.generate_tangents()
	_mesh(body, "Mesh", st, mat, true)
	_shape(body, built.terrain_faces)
	var bed := root.get_node_or_null("WaterBed") as StaticBody3D
	if bed:
		for c in bed.get_children():
			bed.remove_child(c)
			c.free()
	elif not built.bed_faces.is_empty():
		bed = StaticBody3D.new()
		bed.name = "WaterBed"
		bed.collision_layer = 16
		root.add_child(bed)
	if bed:
		_shape(bed, built.bed_faces)


func _streets(root: Node3D, built: Dictionary, mats: Dictionary) -> void:
	var old_mats := {}
	var at := -1
	for c in root.get_children():
		if str(c.name).begins_with("Street_"):
			old_mats[str(c.name)] = (c as MeshInstance3D).material_override
			at = c.get_index() if at < 0 else at
			root.remove_child(c)
			c.free()
	var ids: Array = built.streets.keys()
	ids.sort()
	for id: String in ids:
		var st: SurfaceTool = built.streets[id]
		st.generate_tangents()
		var mi := _mesh(root, "Street_" + id, st, old_mats.get("Street_" + id, mats["street_" + id]), false)
		if mi and at >= 0:
			root.move_child(mi, at)


func _mesh(parent: Node, nm: String, st: SurfaceTool, mat: Material, shadows: bool) -> MeshInstance3D:
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _shape(body: StaticBody3D, faces: PackedVector3Array) -> void:
	if faces.is_empty():
		return
	var c := CollisionShape3D.new()
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	c.shape = s
	body.add_child(c)


# --- what stands on them -------------------------------------------------------------------------------------------

func _move(node: Node, origin: Vector3) -> int:
	if not node is Node3D:
		return 0
	var n3 := node as Node3D
	var at := origin + n3.position  # nothing here is turned: cells sit at the map's origin
	if node is MultiMeshInstance3D:
		return 0 if _deck_pass else _move_many(n3 as MultiMeshInstance3D)
	if node is MeshInstance3D and at == Vector3.ZERO:  # drawn in map coordinates: painted ground, power lines
		return _bend(n3 as MeshInstance3D)
	if at.x != 0.0 or at.z != 0.0:
		var up := _lift(at.x, at.z)
		if absf(up) < 0.002:
			return 0
		if up == AWAY and node is CollisionShape3D:
			(node as CollisionShape3D).disabled = true
			return 1
		if not _deck_pass:
			_note_most(up, at.x, at.z, str(n3.name))
		n3.position.y += up
		return 1
	var moved := 0
	for c in node.get_children():
		moved += _move(c, at)
	return moved


# D-222: trees whose trunk stands on a carriageway are put away, with their colliders (divided streets had a row of them in a lane).
func _trees_off_road(root: Node3D) -> void:
	if on_road.is_valid():
		n.trees += RoadPlants.clear(root, on_road)


func _note_most(up: float, x: float, z: float, what: String) -> void:
	if absf(up) > most:
		most = absf(up)
		most_at = "%s at x %.0f z %.0f" % [what, x, z]


func _move_many(mmi: MultiMeshInstance3D) -> int:
	if mmi.multimesh == null:
		return 0
	var moved := 0
	var was := _kind
	if _kind != "plant":
		_kind = str(mmi.name).to_lower()
	var mm := mmi.multimesh
	var buf := mm.buffer  # read and written as a whole: right with --headless too, where the single transforms are lost
	var size := buf.size() / maxi(mm.instance_count, 1)
	var ramps := not _deck_pass and str(mmi.name).begins_with("curb_ramp") and on_road.is_valid()
	for i in (mm.instance_count if size >= 12 else 0):
		var k := i * size
		var p := mmi.transform * Vector3(buf[k + 3], buf[k + 7], buf[k + 11])
		if absf(buf[k]) + absf(buf[k + 1]) + absf(buf[k + 2]) < 0.01:
			continue  # put away before
		var up := _lift(p.x, p.z)
		if ramps:  # many stand in the middle of the street they meet: a 17 cm ledge for wheels
			var back := p + mmi.transform.basis * Vector3(buf[k + 2], buf[k + 6], buf[k + 10]) * -0.9
			if on_road.call(Vector2(p.x, p.z), -0.45) or on_road.call(Vector2(back.x, back.z), -0.45):
				up = AWAY
				n.ramps += 1
		if absf(up) < 0.002:
			continue
		if up > AWAY and not _deck_pass:
			_note_most(up, p.x, p.z, str(mmi.name))
		if up == AWAY:  # a crumb nobody sees, where it was: the group's box (culling, distance) stays as it is
			for j in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
				buf[k + j] *= 0.001
		else:
			buf[k + 7] += up / maxf(mmi.transform.basis.y.y, 0.001)
		moved += 1
	_kind = was
	if moved > 0:
		var copy: MultiMesh = mm.duplicate()  # the mesh in it stays shared
		copy.buffer = buf
		mmi.multimesh = copy
	return moved


func _bend(mi: MeshInstance3D) -> int:
	if mi.mesh == null:
		return 0
	var out := ArrayMesh.new()
	var moved := false
	var on_ground := str(mi.name).begins_with("Paint_")
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var up := _lift_ground(v[i].x, v[i].z) if on_ground else _lift(v[i].x, v[i].z)
			if absf(up) > 0.002:
				v[i].y += up
				moved = true
		a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(s), a)
		out.surface_set_material(s, mi.mesh.surface_get_material(s))
	if moved:
		mi.mesh = out
	return int(moved)


# Painted ground lies on the flat 4 m triangles of the terrain (a-b-c, a-c-d as build_cells cuts them), so it moves with their corners.
func _lift_ground(x: float, z: float) -> float:
	var x0 := floorf(x / 4.0) * 4.0
	var z0 := floorf(z / 4.0) * 4.0
	var u := (x - x0) / 4.0
	var w := (z - z0) / 4.0
	var a := _lift(x0, z0)
	var c := _lift(x0 + 4.0, z0 + 4.0)
	if u >= w:
		var b := _lift(x0 + 4.0, z0)
		return a + (b - a) * u + (c - b) * w
	var d := _lift(x0, z0 + 4.0)
	return a + (c - d) * u + (d - a) * w


func _navigation(root: Node3D) -> void:
	var region := root.get_node_or_null("Navigation") as NavigationRegion3D
	if region == null or region.navigation_mesh == null:
		return
	var v := region.navigation_mesh.get_vertices()
	for i in v.size():
		v[i].y += _lift(v[i].x + region.position.x, v[i].z + region.position.z)
	region.navigation_mesh.set_vertices(v)


# --- saving --------------------------------------------------------------------------------------------------------

func _save(root: Node3D, path: String) -> String:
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
	var same := again != null and again.find_children("*", "", true, false).size() == root.find_children("*", "", true, false).size()
	if again:
		again.free()
	if not same:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "came back different"
	var keep := _kept(path).get_base_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(keep))
	if not FileAccess.file_exists(keep + "/.gdignore"):
		FileAccess.open(keep + "/.gdignore", FileAccess.WRITE).close()
	var old := ProjectSettings.globalize_path(_kept(path))
	if FileAccess.file_exists(path) and not FileAccess.file_exists(old):
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(path), old)
	if err == OK:
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	return "" if err == OK else error_string(err)


static func _kept(path: String) -> String:
	return path.get_base_dir() + "_before_roads/" + path.get_file()


func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		if node == root or node.owner == root or c.owner == null:
			c.owner = root
		_own(c, root)
