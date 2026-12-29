# BridgeTable - D-227: every bridge of the map in one table, from the source data alone (no cells): how long its deck is, how high it lies
# over the ground, the room under it where a road, a track or water passes below, its steepest slope and how it meets its road.
# Writes tests/_look/bridge_table.txt. Args: --tag=before. Depends on: build_cells.gd (constants), bridge_decks.gd, road_grade.gd, viaduct_plan.gd (when there).
extends Node

const BuildCells := preload("res://tools/map_import/build_cells.gd")
const RoadNet := preload("res://tools/map_import/road_net.gd")
const RoadGrade := preload("res://tools/map_import/road_grade.gd")
const BridgeDecks := preload("res://tools/map_import/bridge_decks.gd")
const CFG := "res://data/map/import_config.json"

var _out := PackedStringArray()
var _bad := 0


func _ready() -> void:
	var tag := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="):
			tag = "_" + a.trim_prefix("--tag=")
	var cfg := DataLoader.load_json(CFG)
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var meta := DataLoader.load_json(str(cfg.elevation_path) + ".json")
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(str(cfg.elevation_path)))
	var field := HeightField.new(tif.width, tif.height, tif.values, meta.bbox, proj)
	var marks := DataLoader.load_json("res://data/map/landmarks.json")
	for k: String in marks:
		var lm: Dictionary = marks[k]
		var pos := proj.to_local(float(lm.lat), float(lm.lon))
		var pads: Array = lm.get("terrain_pads", []).duplicate()
		if lm.has("terrain_pad"):
			pads.push_front(lm.terrain_pad)
		for r: Array in pads:
			var rot := deg_to_rad(float(lm.get("rotation_deg", 0.0)))
			var box := Rect2(Vector2(r[0], r[1]).rotated(-rot) + pos, Vector2.ZERO)
			for c: Vector2 in [Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]:
				box = box.expand(c.rotated(-rot) + pos)
			field.add_pad(box, float(lm.terrain_y) if lm.has("terrain_y") else field.sample(pos.x, pos.y), float(lm.get("terrain_pad_blend_m", 10.0)))
	var src := DataLoader.load_json(str(cfg.source_path))
	if ResourceLoader.exists("res://tools/map_import/viaduct_plan.gd"):
		load("res://tools/map_import/viaduct_plan.gd").retag(src)
	var st: Dictionary = DataLoader.load_json("res://data/art/streets.json")
	var halves := {}
	for k: String in BuildCells.DRIVABLE:
		halves[k] = float(BuildCells.ROAD_WIDTHS[k]) * 0.5
	var grid := CellGrid.from_config(cfg)
	var bare := func(x: float, z: float) -> float: return field.raw(x, z) - field.datum
	var ways := RoadNet.read(src, proj)
	var plan: RefCounted = null
	if ResourceLoader.exists("res://tools/map_import/viaduct_plan.gd"):
		plan = load("res://tools/map_import/viaduct_plan.gd").new(ways, field)
		field.set("works", plan)
	var water: WaterBuilder
	if plan == null:
		water = WaterBuilder.new(src, proj, field, halves, grid.area_rect())
	var walk := float(st.sidewalk.parkway_m) + float(st.sidewalk.width_m)
	if plan:
		bare = func(x: float, z: float) -> float: return plan.height(x, z, field.raw(x, z) - field.datum)  # with banks, cuts and dips
		water = WaterBuilder.new(src, proj, field, halves, grid.area_rect())
	var args: Array = [ways, field.sample, st.bridges, BuildCells.ROAD_STEP, st.sidewalk_kinds, walk]
	if plan:
		args.append_array([plan, RoadNet.foot_bridges(src, proj)])
	var decks: RefCounted = (BridgeDecks as GDScript).new.callv(args)
	field.grade = RoadGrade.new(ways, field.sample, st.grade, st.sidewalk_kinds, walk, grid.area_rect(300.0), decks)
	decks.fit_ends(field.grade)
	var low: Array = []  # [name, pts, kind, half]
	for w: Dictionary in ways:
		if not w.bridge:
			low.append([w.name if w.name != "" else str(w.kind), w.pts, "road", w.half, w.id])
	for el: Dictionary in DataLoader.load_json("res://data/map/source/kearney_rail_parking.osm.json").elements:
		if str(el.get("tags", {}).get("railway", "")) in ["rail", "disused"] and el.has("geometry") and not el.tags.has("bridge"):
			low.append(["track", _pts(el, proj), "track", 1.5, int(el.id)])
	for el: Dictionary in src.elements:
		var t: Dictionary = el.get("tags", {})
		if t.has("waterway") and el.has("geometry"):
			low.append([str(t.get("name", t.waterway)), _pts(el, proj), "water", 1.0, int(el.id)])
	for w: Dictionary in ways + (RoadNet.foot_bridges(src, proj) if plan else []):
		if not w.bridge or not grid.area_rect().has_point(w.pts[0]):
			continue
		_one(w, low, decks, field, bare, water)
	_out.append("%d failure(s): a road or a track with too little room under a deck, or a bridge without one" % _bad)
	print("\n".join(_out))
	var f := FileAccess.open("res://tests/_look/bridge_table%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	get_tree().quit()


func v_top(v: Dictionary, s: float) -> float:
	return load("res://tools/map_import/viaduct_plan.gd").top(v, s)


func _pts(el: Dictionary, proj: MapProjection) -> PackedVector2Array:
	var out := PackedVector2Array()
	for g: Dictionary in el.geometry:
		out.append(proj.to_local(float(g.lat), float(g.lon)))
	return out


func _near(d: Dictionary, x: Vector2) -> int:
	var best := 0
	for i in d.at.size():
		if d.at[i].distance_squared_to(x) < d.at[best].distance_squared_to(x):
			best = i
	return best


func _one(w: Dictionary, low: Array, decks: RefCounted, field: HeightField, bare: Callable, water: WaterBuilder) -> void:
	var mine: Array = decks.by_way.get(w.id, [])
	var length := 0.0
	var high := 0.0
	var steep := 0.0
	for v: Dictionary in decks._plan.by_way.get(w.id, []) if "_plan" in decks and decks._plan else []:
		for q in range(int(v.from), int(v.to)):
			steep = maxf(steep, absf(v_top(v, q + 1.0) - v_top(v, float(q))))
	var raw := func(p: Vector2) -> float: return decks._natural.call(p.x, p.y) if not "_plan" in decks or decks._plan == null else decks._plan._bare(p.x, p.y)
	for d: Dictionary in mine:
		length += d.s1 - d.s0
		for i in d.at.size():
			high = maxf(high, d.y[i] - raw.call(d.at[i]))
			if i > 0:
				steep = maxf(steep, absf(d.y[i] - d.y[i - 1]) / maxf(d.at[i].distance_to(d.at[i - 1]), 0.1))
	var room := PackedStringArray()
	for o: Array in low:
		for i in w.pts.size() - 1:
			for j in o[1].size() - 1:
				var x: Variant = Geometry2D.segment_intersects_segment(w.pts[i], w.pts[i + 1], o[1][j], o[1][j + 1])
				if x == null or minf(x.distance_to(w.pts[0]), x.distance_to(w.pts[-1])) < 1.0:
					continue
				var r: Variant = null
				for d: Dictionary in mine:
					var h: Array = decks.height(d, x)
					if h[2] <= 0.0:
						r = h[0] - float(decks.depth(d, _near(d, x)) if decks.has_method("depth") else decks.t.slab_m)
				var need := 4.8 if o[2] == "road" else (7.0 if o[2] == "track" else 0.8)
				var y: float = water._surface.get(Vector2i(roundi(x.x / 4.0), roundi(x.y / 4.0)), bare.call(x.x, x.y)) if o[2] == "water" else (bare.call(x.x, x.y) + (0.5 if o[2] == "track" else 0.06))
				var have: float = r - y if r != null else 0.0
				var bad: bool = have < need and o[2] != "water"
				_bad += int(bad)
				room.append("%s %.1f m%s" % [o[0], have, " <<" if bad else ""])
	_out.append("%-10d %-26s (%5.0f, %5.0f) way %3.0f m, deck %3.0f m, %4.1f m over the ground, slope %4.1f %% | %s" % [w.id, w.name, w.pts[0].x, w.pts[0].y,
		w.pts[0].distance_to(w.pts[-1]), length, high, steep * 100.0, "; ".join(room)])
