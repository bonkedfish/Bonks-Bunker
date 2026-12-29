# RailCellsTest - D-227: built map cells with the railway in them (tests/rail_cells.tscn builds some). Checks: nothing but the railway's own things stands on the tracks, every level crossing
# is smooth (a wheel over it never meets a step over 5 cm), rails can be walked over, the walk map runs across the tracks, meshes and draws stay few. Prints "N failure(s)".
# Args: --dir=<res folder with the cells>. Depends on: rail_line.gd, road_net.gd, ground_tris.gd (instance_xf).
extends Node3D

const RailLine := preload("res://tools/map_import/rail_line.gd")
const RoadNet := preload("res://tools/map_import/road_net.gd")
const GroundTris := preload("res://tools/map_import/ground_tris.gd")

var _bad := 0
var _line: RailLine
var _on := ""       # what the last _down() met


func _ready() -> void:
	var dir := "res://world/generated/cells"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
	_line = RailLine.load_map()
	var c := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(c.center_lat), float(c.center_lon))
	var streets := DataLoader.load_json("res://data/art/streets.json")
	_line.set_roads(RoadNet.read(DataLoader.load_json(str(c.source_path)), proj), streets.sidewalk_kinds, float(streets.sidewalk.parkway_m) + float(streets.sidewalk.width_m))
	var grid := CellGrid.from_config(c)
	var rects: Array[Rect2] = []
	for f in DirAccess.get_files_at(dir):
		if not f.begins_with("cell_") or f.ends_with("_far.scn") or not f.ends_with(".scn"):
			continue
		var p := f.get_basename().split("_")
		var rect := grid.rect_of(Vector2i(int(p[1]), int(p[2])))
		var root := (load(dir + "/" + f) as PackedScene).instantiate() as Node3D
		add_child(root)
		if root.get_node_or_null("Rail") == null:
			continue
		rects.append(rect)
		_clear_of_things(root, f)
		var n := root.get_node("Rail").find_children("*", "GeometryInstance3D", true, false).size()
		_check(n < 70, "%s: %d railway mesh nodes" % [f, n])
	_check(rects.size() > 0, "%d cells with railway loaded" % rects.size())
	for i in 4:
		await get_tree().physics_frame
	_crossings(rects)
	_over_rails(rects)
	_room(rects)
	await _walk(rects)
	print("%d failure(s)" % _bad)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print(("ok   " if ok else "FAIL ") + what)


# Plants, clutter, cars, walls: none nearer than 1.6 m to a track's middle (weeds may).
func _clear_of_things(root: Node3D, f: String) -> void:
	_on_height(root, f)
	var hits := {}
	for holder in root.get_children():
		if holder.name in ["Rail", "Terrain", "Navigation"] or str(holder.name).begins_with("Street_") or holder.name == "Paving":
			continue
		for n in ([holder] if holder is MultiMeshInstance3D else []) + holder.find_children("*", "", true, false):
			if n is MultiMeshInstance3D and n.multimesh:
				if "weed" in str(n.name) or "grass" in str(n.name) or "flowers" in str(n.name) or "bush" in str(n.name) or "litter" in str(n.name) or "paper" in str(n.name):
					continue
				for i in n.multimesh.instance_count:
					var o: Vector3 = (n as Node3D).global_transform * GroundTris.instance_xf(n.multimesh, i).origin
					if not _line.nearest(o.x, o.z, 1.6, false).is_empty():
						hits[str(holder.name) + "/" + str(n.name)] = o
			elif n is CollisionShape3D and n.shape is BoxShape3D:
				var o: Vector3 = (n as Node3D).global_position
				if not _line.nearest(o.x, o.z, 1.5, false).is_empty():
					hits[str(holder.name) + "/" + str(n.get_parent().name)] = o
	for tree in root.find_children("*", "MeshInstance3D", true, false):
		if tree.has_meta("tree") and not _line.nearest(tree.global_position.x, tree.global_position.z, 2.0, false).is_empty():
			hits["tree"] = tree.global_position
	var walls := root.get_node_or_null("Buildings")
	if walls:
		for s: CollisionShape3D in walls.find_children("*", "CollisionShape3D", true, false):
			if s.shape is ConcavePolygonShape3D:
				for v: Vector3 in (s.shape as ConcavePolygonShape3D).get_faces():
					var o := s.global_transform * v
					if not _line.nearest(o.x, o.z, 1.7, false).is_empty():
						hits["building"] = o
						break
	_check(hits.is_empty(), "%s: nothing on the tracks %s" % [f, hits if not hits.is_empty() else ""])


# Everything drawn of the tracks lies as high as RailLine says, under the overpasses too (D-221 onto_decks once put the rails on the deck of 30th Avenue).
func _on_height(root: Node3D, f: String) -> void:
	var worst := 0.0
	var at := Vector3.ZERO
	var n := 0
	for m: Node in root.get_node("Rail").get_children() if root.has_node("Rail") else []:
		var nm := str(m.name)
		var pts := PackedVector3Array()
		var lo := -0.2
		var hi := 0.02
		if m is MeshInstance3D and (nm.begins_with("Rails") or nm == "RailBed"):
			pts = (m as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			lo = -0.2 if nm != "RailBed" else -1.3
		elif m is MultiMeshInstance3D and (nm.begins_with("Ties_tie_wood") or nm.begins_with("Ties_tie_concrete") or nm.begins_with("Panels_") or nm == "Joints"):
			for i in (m as MultiMeshInstance3D).multimesh.instance_count:
				pts.append(m.position + GroundTris.instance_xf(m.multimesh, i).origin)
			hi = 0.2  # torn ties lie on the ballast
		for v in pts:
			var near: Array = _line.nearest(v.x, v.z, 9.0, false)
			if near.is_empty():
				continue
			n += 1
			var off := maxf(v.y - float(near[4]) - hi, float(near[4]) + lo - v.y)
			if off > worst:
				worst = off
				at = v
	_check(worst < 0.05, "%s: %d points of bed, ties and rails at their height, worst %.2f m off %s" % [f, n, worst, at.round() if worst >= 0.05 else ""])


func _down(x: float, z: float, from: float) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from + 6.0, z), Vector3(x, from - 6.0, z), 1))
	_on = str((hit.collider as Node).name) if hit else ""
	return hit.position.y if hit else NAN


# Along every road that crosses, in the lane middles: height every 10 cm; a wheel of 60 cm sees no step over 5 cm.
func _crossings(rects: Array[Rect2]) -> void:
	for c: Dictionary in _line.crossings:
		var in_cell := rects.any(func(r: Rect2) -> bool: return r.grow(-6.0).has_point(c.at))
		if not in_cell:
			continue
		var worst := 0.0
		var where := 0.0
		var steep := 0.0
		var top: float = _line.at(c.track, c.s)[2]
		for lane: float in [-0.5, 0.5]:
			var last := NAN
			var u := -14.0
			while u < 14.0:
				var p: Vector2 = c.at + c.dir * u + (c.dir as Vector2).orthogonal() * lane * float(c.half)
				var y := _down(p.x, p.y, top)
				if not is_nan(last) and absf(y - last) > worst:
					worst = absf(y - last)
					where = u
				last = y
				u += 0.1
		_check(worst < 0.05, "crossing %s over %s: worst step in 10 cm %.3f m at %.1f m" % [c.name, _line.tracks[c.track].id, worst, where])


# Away from crossings: from one side of the bed to the other no place is steeper than a body can walk (45 deg over 20 cm), no hole.
func _over_rails(rects: Array[Rect2]) -> void:
	var tried := 0
	var bad := 0
	for t in _line.tracks.size():
		if _line.tracks[t].kind == "old":
			continue
		var s := 13.0
		while s < _line.tracks[t].s[-1] - 5.0:
			var a: Array = _line.at(t, s)
			s += 37.0
			var p: Vector2 = a[0]
			if not rects.any(func(r: Rect2) -> bool: return r.grow(-9.0).has_point(p)) or not _line.bridge_at(p.x, p.y).is_empty() or not _line.bridge_at(p.x - 6.0, p.y).is_empty() or not _line.bridge_at(p.x + 6.0, p.y).is_empty():
				continue
			tried += 1
			var last := NAN
			var was := ""
			for k in range(-19, 20):
				var q: Vector2 = p + (a[1] as Vector2).orthogonal() * k * 0.2
				var y := _down(q.x, q.y, a[2])
				if _on in ["Buildings", "Colliders"]:  # a wall beside the bed is a wall
					break
				if is_nan(y) or (not is_nan(last) and absf(y - last) > 0.2):
					bad += 1
					print("     step at %s: %.2f (%s) -> %.2f (%s) on track %s" % [q, last, was, y, _on, _line.tracks[t].id])
					break
				last = y
				was = _on
	_check(tried > 0 and bad == 0, "walking over the rails: %d of %d places too steep" % [bad, tried])


# The room a train needs (3.4 m wide, from 0.35 to 6.0 m over the rail) is free every 4 m of every track that has rails: no pier, wall, pole, tree or low bridge.
func _room(rects: Array[Rect2]) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(3.4, 5.65, 3.6)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	var hits := {}
	var tried := 0
	for t in _line.tracks.size():
		if _line.tracks[t].kind == "old":
			continue
		var s := 4.0
		while s < _line.tracks[t].s[-1] - 4.0:
			var a: Array = _line.at(t, s)
			s += 4.0
			if not rects.any(func(r: Rect2) -> bool: return r.has_point(a[0])):
				continue
			tried += 1
			var z := Vector3(a[1].x, 0, a[1].y)
			q.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(a[0].x, float(a[2]) + 0.35 + 2.825, a[0].y))
			for h: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 4):
				var n := h.collider as Node
				var what := "%s/%s" % [n.get_parent().name, n.name]
				if n.name == "RailBody" and (n as CollisionObject3D).shape_owner_get_owner((n as CollisionObject3D).shape_find_owner(h.shape)).name.begins_with("bumper"):
					continue
				if n.name == "Boundary":  # the edge of the map
					continue
				if not hits.has(what):
					hits[what] = []
				if hits[what].size() < 6:
					hits[what].append((a[0] as Vector2).round())
	_check(hits.is_empty(), "room for a train at %d places %s" % [tried, hits if not hits.is_empty() else ""])


# A path of the walk map from one side of the main line to the other, every 60 m.
func _walk(rects: Array[Rect2]) -> void:
	var map := get_world_3d().navigation_map
	var where := Vector3(rects[0].get_center().x, 0, rects[0].get_center().y)
	for i in 300:  # the server builds its map on a thread
		await get_tree().create_timer(0.1).timeout
		if NavigationServer3D.map_get_closest_point(map, where) != Vector3.ZERO and i > 10:
			break
	var tried := 0
	var bad := 0
	var s := 20.0
	while s < _line.tracks[1].s[-1]:
		var a: Array = _line.at(1, s)
		s += 60.0
		var p: Vector2 = a[0]
		if not rects.any(func(r: Rect2) -> bool: return r.grow(-20.0).has_point(p)) or not _line.bridge_at(p.x, p.y).is_empty():
			continue
		tried += 1
		var n: Vector2 = (a[1] as Vector2).orthogonal()
		var from := NavigationServer3D.map_get_closest_point(map, Vector3(p.x + n.x * 11.0, a[2] - 0.5, p.y + n.y * 11.0))
		var to := NavigationServer3D.map_get_closest_point(map, Vector3(p.x - n.x * 11.0, a[2] - 0.5, p.y - n.y * 11.0))
		var path := NavigationServer3D.map_get_path(map, from, to, true)
		var l := 0.0
		for i in path.size() - 1:
			l += path[i].distance_to(path[i + 1])
		if path.is_empty() or path[-1].distance_to(to) > 2.5 or l > 400.0:  # (round a standing train)
			bad += 1
			print("     no way over the tracks at %s (%.0f m) from %s to %s, %d points, end %s" % [p, l, from, to, path.size(), path[-1] if not path.is_empty() else Vector3.INF])
	_check(tried > 0 and bad * 10 <= tried, "walk map over the main line: %d of %d places closed" % [bad, tried])
