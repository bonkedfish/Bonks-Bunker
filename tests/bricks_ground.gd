# BricksGround - D-227: the brick streets of downtown without a whole map build: runs the real road, ground and solid steps of build_cells.gd on the cells round Central
# Avenue (no plants, cars, houses) and saves them as one scene for pictures: tests/_look/bricks_ground.scn (origin = map origin). Heights at the points of
# tests/_look/want.json [[x, z], ...] go to tests/_look/heights.json (tools/places/bricks_plan.py). Lines "BRICKS ...", "N failure(s)".
# Run: res://tests/bricks_ground.tscn. Depends on: tools/map_import/build_cells.gd, main_street.gd.
extends "res://tools/map_import/build_cells.gd"

const ROWS := Vector2i(3, 5)
const COLS := Vector2i(21, 22)


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_cfg = DataLoader.load_json(CONFIG_PATH)
	only_rows = ROWS
	only_cols = COLS
	_landmarks = DataLoader.load_json(LANDMARKS_PATH)
	_landmarks.merge(DataLoader.load_json(POIS_PATH).get("pois", {}))
	var src := DataLoader.load_json(str(_cfg.source_path))
	_proj = MapProjection.new(float(_cfg.center_lat), float(_cfg.center_lon))
	_load_heights()
	_grid = CellGrid.from_config(_cfg)
	_rail_line = RailLine.new(func(x: float, z: float) -> float: return _field.raw(x, z) - _field.datum, _proj, _grid.area_rect())
	for b: Dictionary in _rail_line.cfg.bridges:
		_field.add_pad(Rect2(b.dig[0], b.dig[1], b.dig[2] - b.dig[0], b.dig[3] - b.dig[1]), float(b.dig_y), float(b.dig_blend_m))
	ViaductPlan.retag(src)
	_streets = StreetLooks.new()
	if _streets.error != "":
		print("BRICKS " + _streets.error)
	var keys := _landmarks.keys()
	keys.sort()
	for key: String in keys:
		for r: Array in _landmarks[key].get("lot_pads", []):
			_field.add_pad(_landmark_rect(r, _at(key), deg_to_rad(float(_landmarks[key].get("rotation_deg", 0.0)))), float(_landmarks[key].terrain_y), float(_landmarks[key].get("terrain_pad_blend_m", 10.0)))
	var holes: Array[Rect2] = []
	for key: String in keys:
		var lm: Dictionary = _landmarks[key]
		var pos := _at(key)
		var rot := deg_to_rad(float(lm.get("rotation_deg", 0.0)))
		var pads: Array = lm.get("terrain_pads", []).duplicate()
		if lm.has("terrain_pad"):
			pads.push_front(lm.terrain_pad)
		for h in lm.get("ground_holes", []):
			holes.append(_landmark_rect(h, pos, rot))
		for r: Array in pads:
			_field.add_pad(_landmark_rect(r, pos, rot), float(lm.terrain_y) if lm.has("terrain_y") else _field.sample(pos.x, pos.y), float(lm.get("terrain_pad_blend_m", 10.0)))
	var halves := {}
	for k: String in DRIVABLE:
		halves[k] = float(ROAD_WIDTHS[k]) * 0.5
	_plan = ViaductPlan.new(RoadNet.read(src, _proj), _field)
	_field.works = _plan
	_water = WaterBuilder.new(src, _proj, _field, halves, _part().grow(300.0))
	var walks: Dictionary = _streets.data.sidewalk
	var ways := RoadNet.read(src, _proj)
	var walk_m := float(walks.parkway_m) + float(walks.width_m)
	_decks = BridgeDecks.new(ways, _field.sample, _streets.data.bridges, ROAD_STEP, _streets.data.sidewalk_kinds, walk_m, _plan, RoadNet.foot_bridges(src, _proj))
	_field.grade = RoadGrade.new(ways + _lots.bed(), _field.sample, _streets.data.grade, _streets.data.sidewalk_kinds, walk_m, _part(), _decks)
	_decks.fit_ends(_field.grade)
	_rail_line.set_roads(ways, _streets.data.sidewalk_kinds, walk_m)
	_field.rails = _rail_line
	_rails = RailBuilder.new(_rail_line, self)
	print("BRICKS heights ready %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var want := "res://tests/_look/want.json"
	if FileAccess.file_exists(want):
		var out: Array = []
		for p: Array in JSON.parse_string(FileAccess.get_file_as_string(want)):
			out.append(snappedf(_field.sample(float(p[0]), float(p[1])), 0.001))
		var f := FileAccess.open("res://tests/_look/heights.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
	if "--heights" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	_reset_batch()
	var batch: Array[Vector2i] = []
	for z in range(ROWS.x - 1, ROWS.y + 2):
		for x in range(COLS.x - 1, COLS.y + 2):
			_cells[Vector2i(x, z)] = _new_cell(Vector2i(x, z))
			if z >= ROWS.x and z <= ROWS.y and x >= COLS.x and x <= COLS.y:
				batch.append(Vector2i(x, z))
	_build_roads(src)
	print("BRICKS roads %.0f s, crossings %d" % [(Time.get_ticks_msec() - t0) / 1000.0, _bricks.crossings.size()])
	for id in _streets.surface_ids():
		_mats["street_" + id] = _streets.make_surface_material(id)
	_mats.ground = _streets.make_ground_material()
	for c: Vector2i in _cells:
		_build_terrain(c, holes)
		var cell: Dictionary = _cells[c]
		var terrain := StaticBody3D.new()
		terrain.name = "Terrain"
		cell.root.add_child(terrain)
		cell.terrain_st.generate_tangents()
		_add_mesh(terrain, "Mesh", cell.terrain_st, _mats.ground)
		_add_trimesh(terrain, cell.terrain_faces)
		for id: String in cell.streets:
			cell.streets[id].generate_tangents()
			_add_mesh(cell.root, "Street_" + id, cell.streets[id], _mats["street_" + id], false)
	var paving := {}
	for c: Vector2i in _cells:
		paving[c] = GroundTris.paving(_cells[c].root)
	var all := Node3D.new()
	all.name = "BricksGround"
	var bad := 0
	for c: Vector2i in batch:
		var around: Array = []
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if (dx != 0 or dz != 0) and paving.has(c + Vector2i(dx, dz)):
					around.append(paving[c + Vector2i(dx, dz)])
		if not SolidGround.new().apply(_cells[c].root, _grid.rect_of(c), float(_cfg.terrain_step_m), around, _streets.data.solid):
			bad += 1
		var tris := 0
		for id: String in ["brick", "downtown_walk", "sidewalk"]:
			var mi := (_cells[c].root as Node).get_node_or_null("Street_" + id) as MeshInstance3D
			if mi:
				tris += mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3
		print("BRICKS cell %s: %d triangles of ours" % [c, tris])
		all.add_child(_cells[c].root)
	_dress(batch, all)
	_set_owner(all, all)
	var ps := PackedScene.new()
	ps.pack(all)
	ResourceSaver.save(ps, "res://tests/_look/bricks_ground.scn", ResourceSaver.FLAG_COMPRESS)
	print("BRICKS saved, %.0f s; %d failure(s)" % [(Time.get_ticks_msec() - t0) / 1000.0, bad])
	get_tree().quit()


func _dress(_batch: Array[Vector2i], _all: Node3D) -> void:  # the things on the sidewalks (main_street_things.gd)
	pass


func _at(key: String) -> Vector2:
	return _proj.to_local(float(_landmarks[key].lat), float(_landmarks[key].lon))
