# AccurateBuildings - D-196 buildings measured from USGS LiDAR for the map importer. Loads every site file listed in
# data/map/accurate_sites.json "outputs" (data/accurate/<site>.json, written by tools/map_import/accurate/measure_site.py):
# per building the OSM / Microsoft outline (game map coords), its roof - flat height tiers as rectangles (union them,
# clip to the outline) with parapets and rooftop units, or a pitched gable / hip with measured eave + ridge - and its
# wall look + storey height; per site the measured trees [x, z, height, crown radius]. build_cells asks covers() to
# skip the generic OSM / Microsoft building it replaces, then draws these through its own wall / roof helpers.
# Pure geometry + data, no nodes. Depends on: DataLoader.
class_name AccurateBuildings
extends RefCounted

const SITES_PATH := "res://data/map/accurate_sites.json"
const GRID := 64.0

var buildings: Array = []  # {poly PackedVector2Array, centre, data Dictionary}
var trees: Array = []  # [Vector2 pos, height m, crown radius m]
var site_rects: Array[Rect2] = []  # map rect of each site (random street / yard trees are left out inside)
var osm_ways := {}  # OSM way id -> true for every footprint drawn here
var _hash := {}  # Vector2i -> indices into buildings


func _init() -> void:
	var cfg := DataLoader.load_json(SITES_PATH)
	for path: String in cfg.get("outputs", []):
		if not FileAccess.file_exists(path):
			continue
		var d := DataLoader.load_json(path)
		var bb: Array = d.get("bbox_map", [])
		if bb.size() == 4:
			site_rects.append(Rect2(Vector2(bb[0], bb[1]), Vector2(float(bb[2]) - float(bb[0]), float(bb[3]) - float(bb[1]))))
		for t: Array in d.get("trees", []):
			trees.append([Vector2(t[0], t[1]), float(t[2]), float(t[3])])
		for b: Dictionary in d.get("buildings", []):
			if str(b.get("kind", "")) not in ["flat", "pitched"]:
				continue  # not in the 2018 LiDAR (built since): the generic builder keeps drawing it
			var poly := PackedVector2Array()
			for p: Array in b.footprint:
				poly.append(Vector2(p[0], p[1]))
			if Geometry2D.is_polygon_clockwise(poly):
				poly.reverse()
			var c := Vector2.ZERO
			for p in poly:
				c += p
			c /= poly.size()
			var i := buildings.size()
			buildings.append({"poly": poly, "centre": c, "data": b})
			if b.has("osm_way"):
				osm_ways[int(b.osm_way)] = true
			var lo := Vector2(INF, INF)
			var hi := -lo
			for p in poly:
				lo = lo.min(p)
				hi = hi.max(p)
			for gz in range(floori(lo.y / GRID), floori(hi.y / GRID) + 1):
				for gx in range(floori(lo.x / GRID), floori(hi.x / GRID) + 1):
					var k := Vector2i(gx, gz)
					if not _hash.has(k):
						_hash[k] = []
					_hash[k].append(i)


# True when a generic footprint is one of ours (same OSM way) or its centre lies inside one of ours.
func covers(centre: Vector2, osm_way := -1) -> bool:
	if osm_way >= 0 and osm_ways.has(osm_way):
		return true
	for i in _hash.get(Vector2i(floori(centre.x / GRID), floori(centre.y / GRID)), []):
		if Geometry2D.is_point_in_polygon(centre, buildings[i].poly):
			return true
	return false


func in_site(p: Vector2) -> bool:
	for r in site_rects:
		if r.has_point(p):
			return true
	return false


# Outline polygons of one flat roof tier: its rectangles unioned, then clipped to the building outline.
static func tier_outlines(rects: Array, outline: PackedVector2Array) -> Array:
	var merged: Array = []
	for r: Array in rects:
		var cur := PackedVector2Array()
		for p: Array in r:
			cur.append(Vector2(p[0], p[1]))
		var i := 0
		while i < merged.size():
			var m := Geometry2D.merge_polygons(cur, merged[i])
			var outers := _outers(m)
			if outers.size() == 1:
				cur = outers[0]
				merged.remove_at(i)
				i = 0
			else:
				i += 1
		merged.append(cur)
	var out: Array = []
	for m: PackedVector2Array in merged:
		for q in _outers(Geometry2D.intersect_polygons(m, outline)):
			if absf(_area(q)) > 1.0:
				out.append(q)
	return out


# Oriented rectangle round an outline along a given ridge axis: {centre, axis, length (along), width}.
static func rect_along(outline: PackedVector2Array, axis: Vector2) -> Dictionary:
	var u := axis.normalized()
	var v := Vector2(-u.y, u.x)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in outline:
		var q := Vector2(p.dot(u), p.dot(v))
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) * 0.5
	return {"centre": u * mid.x + v * mid.y, "axis": u, "length": hi.x - lo.x, "width": hi.y - lo.y}


static func _outers(polys: Array) -> Array:
	var out: Array = []
	for i in polys.size():
		var q: PackedVector2Array = polys[i]
		var hole := false
		for j in polys.size():
			if j != i and absf(_area(polys[j])) > absf(_area(q)) and Geometry2D.is_point_in_polygon(q[0], polys[j]):
				hole = true
				break
		if not hole:
			out.append(q)
	return out


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return a * 0.5
