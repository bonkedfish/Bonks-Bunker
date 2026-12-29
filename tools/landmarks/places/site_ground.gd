# SiteGround - D-227: the ground round a place as the map builder makes it (elevation, level pads of the landmarks near it, the even bed of the roads, a place's own drives), so that
# things of a place that stand far from its house ("on_ground" in a piece's options) meet a sloping site. Tool time only.
# Depends on: HeightField, TiffReader, MapProjection, own_roads.gd, road_net.gd, road_grade.gd, bridge_decks.gd, data/map/landmarks.json (run place_on_map.py first).
extends RefCounted

const RoadNet := preload("res://tools/map_import/road_net.gd")
const RoadGrade := preload("res://tools/map_import/road_grade.gd")
const BridgeDecks := preload("res://tools/map_import/bridge_decks.gd")
const OwnRoads := preload("res://tools/map_import/own_roads.gd")
const NEAR := 700.0

static var _field: HeightField
static var _at := Vector2.INF


# Height over the map's datum at map metres (x, z), for a place that stands at `at`.
static func height(at: Vector2, x: float, z: float) -> float:
	if _field == null or _at.distance_to(at) > 60.0:
		_load(at)
	return _field.sample(x, z)


static func _load(at: Vector2) -> void:
	_at = at
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var meta := DataLoader.load_json(str(cfg.elevation_path) + ".json")
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(str(cfg.elevation_path)))
	_field = HeightField.new(tif.width, tif.height, tif.values, meta.bbox, proj)
	var all := DataLoader.load_json("res://data/map/landmarks.json")
	var near := {}
	var gone := {}
	for k: String in all:
		var p := proj.to_local(float(all[k].lat), float(all[k].lon))
		if p.distance_to(at) < NEAR:
			near[k] = all[k]
			for id in all[k].get("replaces_roads", []):
				gone[int(id)] = true
	var keys := near.keys()
	keys.sort()
	for lots: bool in [true, false]:  # the order of build_cells.gd
		for k: String in keys:
			var lm: Dictionary = near[k]
			var p := proj.to_local(float(lm.lat), float(lm.lon))
			var pads: Array = lm.get("lot_pads", []) if lots else ([lm.terrain_pad] if lm.has("terrain_pad") else []) + lm.get("terrain_pads", [])
			for q: Array in pads:
				_field.add_pad(_rect(q, p, deg_to_rad(float(lm.get("rotation_deg", 0.0)))), float(q[4]) if q.size() > 4 else float(lm.terrain_y) if lm.has("terrain_y") else _field.sample(p.x, p.y), float(lm.get("terrain_pad_blend_m", 10.0)))
	var src := DataLoader.load_json(str(cfg.source_path))
	src.elements = (src.elements as Array).filter(func(e: Dictionary) -> bool: return not gone.has(int(e.id)))
	OwnRoads.add(src, near, proj)
	var streets := DataLoader.load_json("res://data/art/streets.json")
	var ways := RoadNet.read(src, proj)
	var walk_m := float(streets.sidewalk.parkway_m) + float(streets.sidewalk.width_m)
	var decks := BridgeDecks.new(ways, _field.sample, streets.bridges, 4.0, streets.sidewalk_kinds, walk_m)
	_field.grade = RoadGrade.new(ways, _field.sample, streets.grade, streets.sidewalk_kinds, walk_m, Rect2(at, Vector2.ZERO).grow(NEAR), decks)


static func _rect(r: Array, pos: Vector2, rot: float) -> Rect2:
	var out := Rect2(Vector2(r[0], r[1]).rotated(-rot) + pos, Vector2.ZERO)
	for c: Vector2 in [Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]:
		out = out.expand(c.rotated(-rot) + pos)
	return out
