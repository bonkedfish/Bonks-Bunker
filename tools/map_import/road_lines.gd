# RoadLines - every road of the map as segments in a grid: which road is under a point? The same roads and widths as the map build.
# Used by clear_roads.gd and tests/road_things.gd. Depends on: RoadNet, MapProjection, data/map/import_config.json, data/map/source/*.osm.json.
extends RefCounted

const RoadNet := preload("res://tools/map_import/road_net.gd")
const GRID := 16.0
const REACH := 2.0  # room is asked for up to this far

var _hash := {}


func _init() -> void:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	for w: Dictionary in RoadNet.read(_source(), MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))):
		for i: int in w.pts.size() - 1:
			_add(w.pts[i], w.pts[i + 1], float(w.half), w)


# The road whose carriageway, grown by `room`, holds the point; {} = none.
func at(p: Vector2, room := 0.0) -> Dictionary:
	for e: Array in _hash.get(Vector2i(floori(p.x / GRID), floori(p.y / GRID)), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) < float(e[2]) + room:
			return e[3]
	return {}


func on(p: Vector2, room := 0.0) -> bool:
	return not at(p, room).is_empty()


func _source() -> Dictionary:
	var out := {"elements": []}
	var had := {}
	for f in DirAccess.get_files_at("res://data/map/source"):
		if f.ends_with(".osm.json") and not f.contains("elevators"):
			for el: Dictionary in DataLoader.load_json("res://data/map/source/" + f).get("elements", []):
				if not had.has(el.get("id")):
					had[el.get("id")] = true
					out.elements.append(el)
	return out


func _add(a: Vector2, b: Vector2, half: float, w: Dictionary) -> void:
	var lo := (a.min(b) - Vector2.ONE * (half + REACH)) / GRID
	var hi := (a.max(b) + Vector2.ONE * (half + REACH)) / GRID
	for gz in range(floori(lo.y), floori(hi.y) + 1):
		for gx in range(floori(lo.x), floori(hi.x) + 1):
			_hash.get_or_add(Vector2i(gx, gz), []).append([a, b, half, w])
