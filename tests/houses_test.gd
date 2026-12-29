# HousesTest - D-224: (1) every footprint of the town gets a sound plan (parts inside the outline, a front door, openings that don't overlap, about 1 in 6
# open); (2) in the finished cells: no loose door panels, loot boxes with their own ids, the inside file is there, the walk map leads from the street into
# every room, and a body the size of a player walks there; nothing but houses changed against the cells before. Needs a window (MultiMesh), not --headless.
# Args: --dir=<cells> (default: the real ones, compared with <cells>_before_rebuild), --cells=<n> at most, --plans=<every nth footprint>.
# Result: tests/_look/houses_test.txt, last line "N failure(s)". Depends on: house_maker.gd and what it uses, house_swap.gd.
extends Node3D

const Maker := preload("res://tools/map_import/houses/house_maker.gd")
const Swap := preload("res://tools/map_import/houses/house_swap.gd")

var log := PackedStringArray()
var fails := 0
var walk := true   # --nowalk: only the walk map, no body walks (much quicker)


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var dir := "res://world/generated/cells"
	var most := 40
	var nth := 3
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--dir="):
			dir = v
		elif a.begins_with("--cells="):
			most = int(v)
		elif a.begins_with("--plans="):
			nth = int(v)
		elif a == "--nowalk":
			walk = false
		elif a.begins_with("--raster="):
			NavigationServer3D.map_set_merge_rasterizer_cell_scale(get_world_3d().navigation_map, float(v))
	_plans(nth)
	_far_shell()
	var files: Array = Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.begins_with("cell_") and f.ends_with(".scn") and not f.ends_with("_far.scn"))
	var open := _with_open_houses(files)   # most cells of the whole map have none: look at those that do, and at a few others
	var plain := files.filter(func(f: String) -> bool: return not f in open)
	files = _some(open, most) + _some(plain, maxi(1, most / 4))
	var sum := {"houses": 0, "rooms": 0, "reached": 0, "walked": 0, "tried": 0}
	for f: String in files:
		await _cell(dir, f, sum)
	_check(open.is_empty() or sum.tried > 0 or not walk, "open houses were looked at (%d cells have some)" % open.size())
	log.append("open houses %d, rooms %d, on the walk map %d; walked to %d of %d rooms" % [sum.houses, sum.rooms, sum.reached, sum.walked, sum.tried])
	_check(sum.reached >= sum.rooms * 0.97, "97 %% of the rooms can be reached by zombies (%d of %d)" % [sum.reached, sum.rooms])
	_check(sum.walked >= sum.tried * 0.95, "95 %% of the tried rooms can be walked to (%d of %d)" % [sum.walked, sum.tried])
	log.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var out := FileAccess.open("res://tests/_look/houses_test.txt", FileAccess.WRITE)
	out.store_string("\n".join(log))
	out.close()
	print("\n".join(log.slice(maxi(0, log.size() - 60))))
	get_tree().quit()


# At most this many of a list, spread over all of it.
func _some(list: Array, most: int) -> Array:
	return list if list.size() <= most else range(most).map(func(i: int) -> String: return list[i * list.size() / most])


# The cells for which there are insides on disk (their files are named by the house's place on the map).
func _with_open_houses(files: Array) -> Array:
	var grid := CellGrid.from_config(DataLoader.load_json("res://data/map/import_config.json"))
	var out := {}
	for f in DirAccess.get_files_at(Maker.rooms_dir):
		if f.begins_with("h_") and f.ends_with(".scn"):
			var at := f.trim_prefix("h_").trim_suffix(".scn").split("_")
			out["cell_%s.scn" % grid.key(grid.cell_of(Vector3(float(at[0]), 0.0, float(at[1]))))] = true
	return files.filter(func(f: String) -> bool: return out.has(f))


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		log.append("FAIL " + what)
	elif log.size() < 400:
		log.append("ok   " + what)


func _plans(nth: int) -> void:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	Maker.Plan.load_data()
	var kinds := {}
	var houses := 0
	var open := 0
	var bad := {"door": 0, "outside": 0, "overlap": 0, "height": 0}
	var all: Array = DataLoader.load_json(str(cfg.buildings_path)).buildings
	for i in range(0, all.size(), nth):
		var poly := PackedVector2Array()
		for pt in all[i].coords:
			poly.append(proj.to_local(float(pt[1]), float(pt[0])))
		if poly[0].distance_to(poly[-1]) < 0.01:
			poly.remove_at(poly.size() - 1)
		var area := FootprintShape.area(poly)
		if area < 46.0 or area > 600.0:
			continue
		var c := Vector2.ZERO
		for p in poly:
			c += p / poly.size()
		var plan := Maker.Plan.make(poly, c, maxf(float(all[i].height), 3.0), "", c + Vector2(20, 3), 0)
		if plan.is_empty():
			bad.door += 1
			continue
		houses += 1
		kinds[plan.type] = int(kinds.get(plan.type, 0)) + 1
		if int(plan.door.wall) < 0:
			bad.door += 1
		var hull := poly
		for w: Dictionary in plan.wings:
			var m: Vector2 = plan.origin + plan.right * w.rect.get_center().x + plan.out * w.rect.get_center().y
			if not Geometry2D.is_point_in_polygon(m, hull):
				bad.outside += 1
			if float(w.eave) < 1.9 or float(w.eave) > 10.5 or float(w.rise) > 5.5 or not is_finite(float(w.rise)):
				bad.height += 1
		for w: Dictionary in plan.walls:
			for a in w.holes.size():
				for b in range(a + 1, w.holes.size()):
					var p: Dictionary = w.holes[a]
					var q: Dictionary = w.holes[b]
					if absf(float(p.t) - float(q.t)) < (float(p.w) + float(q.w)) * 0.5 and absf(float(p.y) - float(q.y)) < (float(p.h) + float(q.h)) * 0.5:
						bad.overlap += 1
		if not plan.type in ["split", "flats", "duplex"] and area >= float(Maker.Plan.data.open_min_area_m2) and BuildingLooks.rand01(c, 640) < float(Maker.Plan.data.open_share) and Maker.Rooms.FloorPlan.new(plan).ok:
			open += 1
	log.append("%d houses: %s" % [houses, kinds])
	_check(bad.door == 0, "every house has a plan and a front door (%d without)" % bad.door)
	_check(bad.outside <= houses / 100, "their parts stand on the footprint (%d do not)" % bad.outside)
	_check(bad.overlap == 0, "no two openings overlap (%d)" % bad.overlap)
	_check(bad.height == 0, "eaves and roofs of sensible height (%d not)" % bad.height)
	var share := float(open) / maxi(houses, 1)
	_check(share > 0.13 and share < 0.2, "about 1 in 6 is open: 1 in %.1f" % (1.0 / maxf(share, 0.001)))


# The old far houses go and the new ones come, whether the shell shares its corners (the crater's four, D-227) or not; ground and trees stay.
func _far_shell() -> void:
	var where := "user://houses_test_far"
	DirAccess.make_dir_recursive_absolute(where)
	var hut := PackedVector2Array([Vector2(10, 10), Vector2(20, 10), Vector2(20, 18), Vector2(10, 18)])
	var made: Array = []
	for shared: bool in [false, true]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Array in [[Color(0.3, 0.4, 0.2, 1.0), Rect2(0, 0, 60, 60), 0.0], [Color(0.5, 0.4, 0.4, 0.0), Rect2(10, 10, 10, 8), 5.0], [Color(0.2, 0.3, 0.1, 1.0), Rect2(12, 12, 4, 4), 9.0], [Color(0.5, 0.5, 0.5, 0.0), Rect2(40, 40, 8, 8), 12.0]]:
			_quad(st, q[1], q[2], q[0])   # ground, the old house, a tree over it, another building (no house) that stays
		if shared:
			st.index()
		var root := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.name = "Shell"
		mi.mesh = st.commit()
		root.add_child(mi)
		mi.owner = root
		var ps := PackedScene.new()
		ps.pack(root)
		root.free()
		ResourceSaver.save(ps, where + "/cell_%d_far.scn" % int(shared))
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		_quad(fresh, Rect2(11, 11, 7, 6), 4.0, Color(0.6, 0.6, 0.6, 0.0))
		var swap := Swap.new()
		swap.far({"far_st": fresh, "far_polys": [hut], "solids": []}, str(int(shared)), where)
		var done := Swap._open(where + "/cell_%d_far.scn" % int(shared))
		var heights := {}
		for v: Vector3 in ((done.get_node("Shell") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			heights[roundi(v.y)] = int(heights.get(roundi(v.y), 0)) + 1
		done.free()
		made.append([swap.n.far, swap.n.far_failed, heights])
	_check(made[0] == made[1] and made[0][0] == 1 and made[0][2] == {0: 6, 9: 6, 12: 6, 4: 6}, "far shells get their new houses, with shared corners too: %s" % [made])
	for f in DirAccess.get_files_at(where):
		DirAccess.remove_absolute(where + "/" + f)


func _quad(st: SurfaceTool, r: Rect2, y: float, c: Color) -> void:
	for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, r.position, r.end, Vector2(r.position.x, r.end.y)]:
		st.set_color(c)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(p.x, y, p.y))


func _cell(dir: String, file: String, sum: Dictionary) -> void:
	var cell := Swap._open(dir + "/" + file)
	if cell == null:
		_check(false, file + " loads")
		return
	if not cell.has_meta(Swap.META):
		cell.free()
		return
	for c in cell.get_node("Clutter").get_children() if cell.has_node("Clutter") else []:
		if str(c.name).begins_with("door_ajar"):
			_check(false, "%s: a loose door panel is left (%s)" % [file, c.name])
	var ids := {}
	var twice := 0
	for l in cell.get_node("LootSpots").get_children() if cell.has_node("LootSpots") else []:
		var id := str(l.get("container_id"))
		twice += 1 if ids.has(id) else 0
		ids[id] = true
	_check(twice == 0, "%s: %d loot boxes, each with its own id" % [file, ids.size()])
	var before := Swap._open(dir + "_before_rebuild/" + file) if FileAccess.file_exists(dir + "_before_rebuild/" + file) else null
	if before:
		_check(Swap.rest(before) == Swap.rest(cell), "%s: ground, roads, signs, water as before (built anew since? build_cells drops the old copy; one from before D-227 has to be deleted: %s_before_rebuild/%s)" % [file, dir, file])
		before.free()
	if not cell.has_node("OpenHouses"):
		cell.free()
		return
	add_child(cell)
	var houses: Array = cell.get_node("OpenHouses").houses
	var map := get_world_3d().navigation_map
	var probe: Vector3 = (houses[0].at as Transform3D) * Vector3((houses[0].box as AABB).get_center().x, 0.0, (houses[0].box as AABB).end.z + 6.0)
	for i in 400:   # the walk map is taken in by a thread of its own
		await get_tree().physics_frame
		if NavigationServer3D.map_get_closest_point(map, probe).distance_to(probe) < 4.0:
			break
	for i in 40:
		await get_tree().physics_frame
	for k in houses.size():
		var h: Dictionary = houses[k]
		sum.houses += 1
		_check(ResourceLoader.exists(str(h.file)), "%s house %d has its rooms on disk" % [file, k]) if not ResourceLoader.exists(str(h.file)) else null
		var box: AABB = h.box
		var t: Transform3D = h.at
		var start := Vector3.ZERO   # the nearest place on a road where zombies appear
		var best := INF
		for m in cell.get_node("ZombieSpawns").get_children():
			if not m.has_meta("house") and (m as Node3D).position.distance_to(t.origin) < best:
				best = (m as Node3D).position.distance_to(t.origin)
				start = NavigationServer3D.map_get_closest_point(map, (m as Node3D).position)
		var missed := PackedStringArray()
		for r: Array in h.rooms:
			sum.rooms += 1
			var b: AABB = r[1]
			var path := PackedVector3Array()
			var got := false
			for q: Array in [[0.5, 0.5], [0.3, 0.3], [0.7, 0.7], [0.3, 0.7], [0.7, 0.3], [0.5, 0.2], [0.5, 0.8]]:
				path = NavigationServer3D.map_get_path(map, start, t * (b.position + b.size * Vector3(q[0], 0.0, q[1])), true)
				got = not path.is_empty() and b.grow(0.1).has_point(t.affine_inverse() * path[-1] + Vector3.UP * 0.2)
				if got:
					break
			if got:
				sum.reached += 1
			else:
				missed.append(str(r[0]))
			if got and walk and k % 4 == 0:
				sum.tried += 1
				var where := await _walk(path)
				if where == Vector3.INF:
					sum.walked += 1
				else:
					log.append("     %s house %d %s: stuck at %.1v" % [file, k, r[0], where])
		if not missed.is_empty():
			log.append("     %s house %d at %.0v: no way to %s" % [file, k, t.origin, ", ".join(missed)])
	remove_child(cell)
	cell.free()
	for i in 40:   # until the walk map forgot it
		await get_tree().physics_frame


# A player-sized body along the path: Vector3.INF when it gets there, else where it stuck.
func _walk(path: PackedVector3Array) -> Vector3:
	var body := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.9
	body.add_child(shape)
	body.floor_snap_length = 0.35
	body.collision_mask = 1
	add_child(body)
	body.global_position = path[0] + Vector3.UP * 0.6
	var at := 1
	var stuck := 0
	var res := Vector3.INF
	Engine.max_physics_steps_per_frame = 40
	for i in 4000:
		if at >= path.size():
			break
		var to := path[at] - body.global_position
		to.y = 0.0
		if to.length() < 0.2:
			at += 1
			stuck = 0
			continue
		var was := body.global_position
		body.velocity = to.normalized() * 4.0 + Vector3.DOWN * (0.5 if body.is_on_floor() else 6.0)
		body.move_and_slide()
		stuck = stuck + 1 if Vector2(body.global_position.x - was.x, body.global_position.z - was.z).length() < 0.01 else 0
		if stuck > 45:
			res = body.global_position
			break
		if i % 8 == 0:
			await get_tree().physics_frame
	body.queue_free()
	return res
