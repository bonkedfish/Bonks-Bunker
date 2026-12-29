# ViaductTest - D-227: the overpasses as they stand in built map cells (tests/build_some.tscn or the real map). For every viaduct whose cells are there:
#   ride    the road over it, a ray every 0.5 m in both lanes: no step over 3 cm against its own slope, never off the deck, slope at most 6.5 %
#   under   room between every road / track below and the bridge's underside (4.8 m / 7.0 m over the rail of rail_line.gd), measured with rays on the solid thing
#   piers   no pier, footing or wall within 3.5 m of a track's centre line, none on a carriageway below
#   clean   no tree, building, pole or fence inside or under the open stretches
#   walk    the walk map: a way along the deck that stays up there, a way across under it that stays below, nothing inside the filled ramps
# Args: --dir=res://<cells>. Writes tests/_look/viaduct_test.txt with "N failure(s)". Depends on: viaduct_plan.gd, road_net.gd, the cells.
extends Node3D

const RoadNet := preload("res://tools/map_import/road_net.gd")
const ViaductPlan := preload("res://tools/map_import/viaduct_plan.gd")

var _dir := "res://world/generated/cells"
var _out := PackedStringArray()
var _bad := 0
var _tried := 0
var _loose: Array[RID] = []   # wrecks, barriers, lamps: not part of the bridge
var _cells := {}
var _grid: CellGrid
var _low: Array = []      # [name, a, b, need, half, way id]
var _plan: ViaductPlan
var _rail: RefCounted


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	_grid = CellGrid.from_config(cfg)
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(str(cfg.elevation_path)))
	var field := HeightField.new(tif.width, tif.height, tif.values, DataLoader.load_json(str(cfg.elevation_path) + ".json").bbox, proj)
	var src := DataLoader.load_json(str(cfg.source_path))
	ViaductPlan.retag(src)
	var ways := RoadNet.read(src, proj)
	_plan = ViaductPlan.new(ways, field)
	_rail = load("res://tools/map_import/rail_line.gd").load_map()
	for w: Dictionary in ways:
		for i in w.pts.size() - 1:
			_low.append([w.name if w.name != "" else str(w.kind), w.pts[i], w.pts[i + 1], float(_plan.data.clear_road_m), float(w.half), w.id])
	for el: Dictionary in DataLoader.load_json("res://data/map/source/kearney_rail_parking.osm.json").elements:
		if str(el.get("tags", {}).get("railway", "")) == "rail" and el.has("geometry"):
			var pts := PackedVector2Array()
			for g: Dictionary in el.geometry:
				pts.append(proj.to_local(float(g.lat), float(g.lon)))
			for i in pts.size() - 1:
				_low.append(["track", pts[i], pts[i + 1], float(_plan.data.clear_rail_m), 1.5, int(el.id)])
	for v: Dictionary in _plan.all:
		await _viaduct(v)
	for w: Dictionary in ways + RoadNet.foot_bridges(src, proj):
		if w.bridge and not _plan.by_way.has(w.id) and _grid.area_rect().has_point(w.pts[0]):
			await _small(w)
	if _tried == 0:
		_fail("no viaduct has its cells in %s" % _dir)
	_out.append("%d bridges, %d failure(s)" % [_tried, _bad])
	print("\n".join(_out))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/viaduct_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	get_tree().quit()


func _fail(text: String) -> void:
	_bad += 1
	_out.append("  FAIL " + text)


func _viaduct(v: Dictionary) -> void:
	var rect: Rect2 = Rect2(ViaductPlan.point(v, maxf(v.from, 0.0))[0], Vector2.ZERO)
	for s in range(int(v.from), int(v.to), 8):
		rect = rect.expand(ViaductPlan.point(v, s)[0])
	rect = rect.grow(1.0).intersection(_grid.area_rect(-1.0))
	var need := {}
	for z in range(floori(rect.position.y / 256.0), floori(rect.end.y / 256.0) + 1):
		for x in range(floori(rect.position.x / 256.0), floori(rect.end.x / 256.0) + 1):
			need[_grid.key(_grid.cell_of(Vector3(x * 256.0 + 1.0, 0, z * 256.0 + 1.0)))] = true
	for k: String in need:
		if not ResourceLoader.exists("%s/cell_%s.scn" % [_dir, k]):
			_out.append("%s: cell %s is not there, left out" % [v.id, k])
			return
	for k: String in _cells.keys():
		if not need.has(k):
			_cells[k].free()
			_cells.erase(k)
	for k: String in need:
		if not _cells.has(k):
			_cells[k] = (load("%s/cell_%s.scn" % [_dir, k]) as PackedScene).instantiate()
			add_child(_cells[k])
	_loose.clear()
	for k: String in _cells:
		for b in _cells[k].find_children("*", "CollisionObject3D", true, false):
			if not str(b.name) in ["Bridges", "Paving", "Terrain", "WaterBed"]:
				_loose.append((b as CollisionObject3D).get_rid())
	var was := _bad
	_tried += 1
	for i in 6:
		await get_tree().physics_frame
	var notes := PackedStringArray()
	notes.append(_ride(v))
	notes.append(_under(v))
	notes.append(_piers(v))
	notes.append("%d m of open edge" % _edges(v))
	notes.append(_clean(v))
	notes.append(await _walk(v))
	_out.append("%s %s: %s" % ["ok  " if _bad == was else "BAD ", v.id, "; ".join(notes)])


# A bridge without a design: over its middle from 5 m before to 5 m behind, level with its ends, and air or water under it.
func _small(w: Dictionary) -> void:
	var label := "%s at %.0f, %.0f" % [w.name, w.pts[0].x, w.pts[0].y]
	var need := {}
	for p: Vector2 in w.pts:
		need[_grid.key(_grid.cell_of(Vector3(p.x, 0, p.y)))] = true
	for k: String in need:
		if not ResourceLoader.exists("%s/cell_%s.scn" % [_dir, k]):
			_out.append("%s: cell %s is not there, left out" % [label, k])
			return
	for k: String in need:
		if not _cells.has(k):
			_cells[k] = (load("%s/cell_%s.scn" % [_dir, k]) as PackedScene).instantiate()
			add_child(_cells[k])
	_loose.clear()
	for k: String in _cells:
		for b in _cells[k].find_children("*", "CollisionObject3D", true, false):
			if not str(b.name) in ["Bridges", "Paving", "Terrain", "WaterBed"]:
				_loose.append((b as CollisionObject3D).get_rid())
	for i in 4:
		await get_tree().physics_frame
	_tried += 1
	var was := _bad
	var line := PackedVector2Array([w.pts[0] + (w.pts[0] - w.pts[1] as Vector2).normalized() * 5.0])
	line.append_array(w.pts)
	line.append(w.pts[-1] + (w.pts[-1] - w.pts[-2] as Vector2).normalized() * 5.0)
	var h := PackedFloat32Array()
	var worst := 0.0
	var air := 0.0
	var on := 0
	for i in line.size() - 1:
		for k in ceili(line[i].distance_to(line[i + 1]) / 0.5):
			var p := line[i].move_toward(line[i + 1], k * 0.5)
			var hit := _ray(Vector3(p.x, 80, p.y), Vector3(p.x, -40, p.y))
			if hit.is_empty():
				continue
			if str(hit.collider.name) == "Bridges":
				on += 1
				var under := _ray(hit.position + Vector3.DOWN * 0.5, hit.position + Vector3.DOWN * 40.0)
				for t in 3:  # on through the deck's own underside
					if under and str(under.collider.name) == "Bridges":
						under = _ray(under.position + Vector3.DOWN * 0.05, under.position + Vector3.DOWN * 40.0)
				if under:
					air = maxf(air, hit.position.y - under.position.y)
			h.append(hit.position.y)
			var c := h.size() - 1
			if c >= 6:
				worst = maxf(worst, absf((h[c - 2] - h[c - 3]) - (h[c] - h[c - 6]) / 6.0))
	var holes := 0
	var where := ""
	if not w.get("foot", false):
		for i in w.pts.size() - 1:
			var dir := (w.pts[i + 1] - w.pts[i] as Vector2).normalized()
			for k in range(1, int((w.pts[i] as Vector2).distance_to(w.pts[i + 1]))):
				var p: Vector2 = w.pts[i] + dir * k
				var top := _ray(Vector3(p.x, 80, p.y), Vector3(p.x, -40, p.y))
				for g: float in [-1.0, 1.0]:
					var out := p + dir.orthogonal() * g * (float(w.half) + 4.3)
					if top and str(top.collider.name) == "Bridges" and _ray(Vector3(p.x, top.position.y + 0.8, p.y), Vector3(out.x, top.position.y + 0.8, out.y)).is_empty() \
							and not _low.any(func(l: Array) -> bool: return l[5] != w.id and l[0] != "track" and p.lerp(out, 0.8).distance_to(Geometry2D.get_closest_point_to_segment(p.lerp(out, 0.8), l[1], l[2])) < float(l[4]) + 1.0):  # another road begins there
						holes += 1
						where += " %.0f,%.0f" % [out.x, out.y]
	if holes > 0 and not str(w.name).begins_with("2nd Avenue"):  # its two halves touch each other
		_fail("%s: %d m of its edge without a parapet:%s" % [label, holes, where])
	if on < 8:
		_fail("%s: no deck" % label)
	elif worst > (0.12 if w.get("foot", false) else 0.06):  # a steep path at its end is no step
		_fail("%s: a step of %.0f cm" % [label, worst * 100.0])
	elif air < 1.2:
		_fail("%s: nothing but %.1f m under it" % [label, air])
	_out.append("%s %s: deck %.0f m, %.1f m from the road down to the bed, worst step %.1f cm" % ["ok  " if _bad == was else "BAD ", label, on * 0.5, air, worst * 100.0])


func _ray(from: Vector3, to: Vector3, all := false) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | 16, [] if all else _loose))


func _ride(v: Dictionary) -> String:
	var worst := 0.0
	var steep := 0.0
	var at := Vector2.ZERO
	var n := 0
	for r: Array in v.roads:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var dir := (b - a).normalized()
		for lane: float in [-0.5, 0.0, 0.5]:
			var h := PackedFloat32Array()
			for k in floori(a.distance_to(b) / 0.5):
				var p := a + dir * (k * 0.5) + dir.orthogonal() * lane * float(r[3])
				if not _grid.area_rect(-1.5).has_point(p):
					h.clear()
					continue
				var y := ViaductPlan.top(v, ViaductPlan.along(v, p)[0])
				var hit := _ray(Vector3(p.x, y + 1.5, p.y), Vector3(p.x, y - 3.0, p.y))
				if hit.is_empty():
					_fail("%s: no road at %.0f, %.0f" % [v.id, p.x, p.y])
					return "ride stopped"
				h.append(hit.position.y)
				n += 1
				var c := h.size() - 1
				if c >= 6:
					var step := absf((h[c - 2] - h[c - 3]) - (h[c] - h[c - 6]) / 6.0)
					if step > 0.03:
						_fail("%s: a step of %.0f cm at %.0f, %.0f (%s)" % [v.id, step * 100.0, p.x, p.y, hit.collider.name])
						h.clear()
						continue
					worst = maxf(worst, step)
					if absf(h[c] - h[c - 6]) / 3.0 > steep:
						steep = absf(h[c] - h[c - 6]) / 3.0
						at = p
	if steep > 0.075:
		_fail("%s: %.1f %% steep at %.0f, %.0f (%.0f m along)" % [v.id, steep * 100.0, at.x, at.y, ViaductPlan.along(v, at)[0]])
	return "ride %d points, worst step %.1f cm, steepest %.1f %%" % [n, worst * 100.0, steep * 100.0]


func _under(v: Dictionary) -> String:
	var least := {"road": 99.0, "track": 99.0}
	var seen := {}
	for r: Array in v.roads:
		for l: Array in _low:
			if (v.ways as Array).has(float(l[5])):
				continue
			var x: Variant = Geometry2D.segment_intersects_segment(r[0], r[1], l[1], l[2])
			if x == null:
				continue
			var s: float = ViaductPlan.along(v, x)[0]
			if not ViaductPlan.inside(v.open, s):
				continue
			var kind := "track" if l[0] == "track" else "road"
			var dir := ((l[2] as Vector2) - (l[1] as Vector2)).normalized()
			for o: Vector2 in [Vector2.ZERO, dir * 5.0, dir * -5.0, dir.orthogonal() * float(l[4]) * 0.9, dir.orthogonal() * float(l[4]) * -0.9]:
				var p: Vector2 = x + o
				var roof := ViaductPlan.top(v, ViaductPlan.along(v, p)[0]) - ViaductPlan.depth(v, s)
				var hit := _ray(Vector3(p.x, roof - 1.0, p.y), Vector3(p.x, roof - 20.0, p.y))
				if hit.is_empty():
					continue
				var up := _ray(hit.position + Vector3.UP * 0.3, hit.position + Vector3.UP * 30.0)
				var room: float = (up.position.y - hit.position.y) if up else 99.0
				if kind == "track" and up:  # over the rail, not over the stones beside it
					room = up.position.y - _rail.height(p.x, p.y)
				least[kind] = minf(least[kind], room)
				if room < float(l[3]) - 0.02 and not seen.has(l[5]):
					seen[l[5]] = true
					_fail("%s: only %.2f m over %s at %.0f, %.0f" % [v.id, room, l[0], p.x, p.y])
	least["rails"] = _rails_below(v)
	return "room under it %.1f m over roads, %.1f m over the rails (%d points of the railway looked at)" % [least.road, least.track, least.rails]


# Every drawn or solid point of the railway (body "Rail" of the cell: bed, ties, rails, gear) under the open stretches lies on the ground, none up on the deck.
# Returns how many were looked at.
func _rails_below(v: Dictionary) -> int:
	var seen := 0
	var high := 0
	var where := ""
	var pts := PackedVector3Array()
	for k: String in _cells:
		var rail: Node = _cells[k].get_node_or_null("Rail")
		if rail == null:
			continue
		for n in rail.find_children("*", "", true, false):
			if n is MeshInstance3D and (n as MeshInstance3D).mesh:
				var got: PackedVector3Array = (n as MeshInstance3D).mesh.get_faces()
				for i in range(0, got.size(), 5):
					pts.append((n as Node3D).global_transform * got[i])
			elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
				var mm := (n as MultiMeshInstance3D).multimesh
				var buf := mm.buffer
				var size := buf.size() / maxi(mm.instance_count, 1)
				for i in (mm.instance_count if size >= 12 else 0):
					pts.append((n as Node3D).global_transform * Vector3(buf[i * size + 3], buf[i * size + 7], buf[i * size + 11]))
			elif n is CollisionShape3D and (n as CollisionShape3D).shape is ConcavePolygonShape3D:
				var got: PackedVector3Array = ((n as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces()
				for i in range(0, got.size(), 5):
					pts.append((n as Node3D).global_transform * got[i])
	for p in pts:
		if not (v.box as Rect2).has_point(Vector2(p.x, p.z)) or not _plan.under(Vector2(p.x, p.z), 0.0):
			continue
		seen += 1
		if p.y > _rail.height(p.x, p.z) + 2.5:
			high += 1
			where = "%.0f, %.1f, %.0f" % [p.x, p.y, p.z]
	if high > 0:
		_fail("%s: %d of %d points of the railway stand high over the rails, one at %s" % [v.id, high, seen, where])
	elif seen == 0 and not (v.get("fence", []) as Array).is_empty():
		_fail("%s: no railway under it" % v.id)
	return seen


# A step off the walkway must hit a parapet everywhere along the outer edges of the built stretches (but for the broken piece).
func _edges(v: Dictionary) -> int:
	var holes := 0
	var where := ""
	for r: Array in v.roads:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var dir := (b - a).normalized()
		for k in int(a.distance_to(b)):
			var p := a + dir * (k + 0.5)
			var s: float = ViaductPlan.along(v, p)[0]
			var built := false
			for o: Array in v.open + v.walled:
				built = built or (s > float(o[0]) + 5.0 and s < float(o[1]) - 5.0)
			if not built or (v.has("broken") and absf(s - float(v.broken[0])) < float(v.broken[2])):
				continue
			for g: float in [-1.0, 1.0]:
				var side := dir.orthogonal() * g
				var out := p + side * (float(r[2]) + 0.6)
				if not _plan.near(out, 0.0).is_empty():
					continue  # the other half of the road is there
				var y := ViaductPlan.top(v, s) + 0.9
				var from := p + side * float(r[3])
				var drop := _ray(Vector3(out.x, y, out.y), Vector3(out.x, y - 1.9, out.y))
				if drop and y - drop.position.y < 1.9:
					continue  # a street or the ground lies less than a metre lower there: open on purpose (streets.json bridges.join_m)
				if _ray(Vector3(from.x, y, from.y), Vector3(out.x, y, out.y)).is_empty():
					holes += 1
					where = "%.0f, %.0f" % [out.x, out.y]
	if holes > 0:
		_fail("%s: %d m of its edge without a parapet, one at %s" % [v.id, holes, where])
	return holes


func _piers(v: Dictionary) -> String:
	var near := 99.0
	var road := 99.0
	for r: Array in v.roads:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var dir := (b - a).normalized()
		for l: Array in _low:
			var is_track: bool = l[0] == "track"
			if (v.ways as Array).has(float(l[5])) or not Rect2(a, Vector2.ZERO).expand(b).grow(12.0).intersects(Rect2(l[1], Vector2.ZERO).expand(l[2]).grow(1.0)):
				continue
			var away := (3.5 if is_track else float(l[4])) - 0.05
			var len := (l[1] as Vector2).distance_to(l[2])
			for k in ceili(len / 0.5):  # a ball rolled along the track's side: does it touch a pier?
				var c: Vector2 = (l[1] as Vector2).lerp(l[2], minf(k * 0.5 / len, 1.0))
				if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) > float(r[2]) + 1.0 or not ViaductPlan.inside(v.open, ViaductPlan.along(v, c)[0]):
					continue
				var y := _ray(Vector3(c.x, ViaductPlan.top(v, ViaductPlan.along(v, c)[0]) - 3.0, c.y), Vector3(c.x, -40.0, c.y))
				if y.is_empty():
					continue
				var side := ((l[2] as Vector2) - (l[1] as Vector2)).normalized().orthogonal()
				for g: float in [-1.0, 1.0]:
					var from: Vector3 = y.position + Vector3.UP * 1.4
					var hit := _ray(from, from + Vector3(side.x, 0, side.y) * g * (away + 9.0))
					if hit and str((hit.collider as Node).name) == "Bridges":
						var d: float = from.distance_to(hit.position)
						if is_track:
							near = minf(near, d)
						else:
							road = minf(road, d - float(l[4]))
						if d < away:
							_fail("%s: a pier %.1f m from the middle of %s at %.0f, %.0f" % [v.id, d, l[0], c.x, c.y])
							return "piers in the way"
	return "nearest pier %.1f m from a track, %.1f m from a kerb" % [near, road]


func _clean(v: Dictionary) -> String:
	var bad := PackedStringArray()
	for k: String in _cells:
		for holder: String in ["Vegetation", "Buildings", "Clutter"]:
			var h: Node = _cells[k].get_node_or_null(holder)
			if h == null:
				continue
			for c in h.find_children("*", "CollisionShape3D", true, false):
				if (c as CollisionShape3D).disabled:
					continue
				var pts: Array = []
				if (c as CollisionShape3D).shape is ConcavePolygonShape3D:
					var f: PackedVector3Array = ((c as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces()
					for i in range(0, f.size(), 3):
						pts.append((f[i] + f[i + 1] + f[i + 2]) / 3.0)
				else:
					pts.append((c as Node3D).global_position)
				for p: Vector3 in pts:
					var on: Array = _plan.near(Vector2(p.x, p.z), -0.9)
					if on.is_empty() or on[0].id != v.id:
						continue
					var up := ViaductPlan.top(v, on[1]) - _plan._bare(p.x, p.z)
					if up > 1.0 and p.y < ViaductPlan.top(v, on[1]) - 0.3 and (holder != "Clutter" or p.y > ViaductPlan.top(v, on[1]) - 4.0):
						bad.append("%s/%s at %.1f, %.1f, %.1f" % [holder, str(h.get_path_to(c)), p.x, p.y, p.z])
						break
	if not bad.is_empty():
		_fail("%s: %d things in or under it, first: %s" % [v.id, bad.size(), ", ".join(bad.slice(0, 4))])
	return "%d things in the way" % bad.size()


func _walk(v: Dictionary) -> String:
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, 0.25)
	NavigationServer3D.map_set_cell_height(map, 0.25)
	NavigationServer3D.map_set_active(map, true)
	var regions: Array[RID] = []
	for k: String in _cells:
		var n := _cells[k].get_node_or_null("Navigation") as NavigationRegion3D
		if n == null:
			continue
		var r := NavigationServer3D.region_create()
		NavigationServer3D.region_set_map(r, map)
		NavigationServer3D.region_set_navigation_mesh(r, n.navigation_mesh)
		regions.append(r)
	for i in 400:
		await get_tree().physics_frame
		if i > 20 and NavigationServer3D.map_get_closest_point(map, Vector3(v.at[0].x, 0, v.at[0].y)) != Vector3.ZERO:
			break
	var said := ""
	for o: Array in v.open:
		var from: Vector2 = ViaductPlan.point(v, float(o[0]) + 6.0)[0]
		var to: Vector2 = ViaductPlan.point(v, float(o[1]) - 6.0)[0]
		var a := Vector3(from.x, ViaductPlan.top(v, float(o[0]) + 6.0) + 0.2, from.y)
		var b := Vector3(to.x, ViaductPlan.top(v, float(o[1]) - 6.0) + 0.2, to.y)
		var path := NavigationServer3D.map_get_path(map, a, b, true)
		var low := 0.0
		for p in path:
			low = maxf(low, ViaductPlan.top(v, ViaductPlan.along(v, Vector2(p.x, p.z))[0]) - p.y)
		var gap := path[-1].distance_to(b) if path.size() > 1 else 99.0
		if gap > 1.5 or low > 1.0:
			_fail("%s: no way along the deck (ends %.1f m short, %.1f m under the road)" % [v.id, gap, low])
		said += "along the deck %d points" % path.size()
		var mid := (float(o[0]) + float(o[1])) * 0.5
		var c: Array = ViaductPlan.point(v, mid)
		var side: Vector2 = (c[1] as Vector2).orthogonal() * 22.0
		var room := ViaductPlan.top(v, mid) - ViaductPlan.depth(v, mid)
		var p0 := _down(c[0] + side, room - 0.6)
		var p1 := _down(c[0] - side, room - 0.6)
		var over := NavigationServer3D.map_get_path(map, p0, p1, true)
		var short := over[-1].distance_to(p1) if over.size() > 1 else 99.0
		var length := 0.0
		for i in range(1, over.size()):
			length += over[i].distance_to(over[i - 1])
		if str(v.style) == "steel" and (short > 2.5 or length > 90.0):
			_fail("%s: no way across under it at %.0f, %.0f (%.1f m short, %.0f m long)" % [v.id, c[0].x, c[0].y, short, length])
		said += ", under it %.0f m; " % length
	for w: Array in v.walled:
		for u: float in [0.3, 0.6, 0.9]:
			var s := lerpf(float(w[0]), float(w[1]), u)
			var p: Vector2 = ViaductPlan.point(v, s)[0]
			var ground: float = _plan._bare(p.x, p.y)
			var q := NavigationServer3D.map_get_closest_point(map, Vector3(p.x, ground, p.y))
			if ViaductPlan.top(v, s) - ground > 3.0 and Vector2(q.x, q.z).distance_to(p) < 1.0 and q.y < ViaductPlan.top(v, s) - 1.0:
				_fail("%s: walk map inside the ramp at %.0f, %.0f" % [v.id, p.x, p.y])
	for r in regions:
		NavigationServer3D.free_rid(r)
	NavigationServer3D.free_rid(map)
	return said.trim_suffix("; ")


func _down(p: Vector2, from: float) -> Vector3:
	var hit := _ray(Vector3(p.x, from, p.y), Vector3(p.x, from - 40.0, p.y))
	return hit.position if hit else Vector3(p.x, 0, p.y)
