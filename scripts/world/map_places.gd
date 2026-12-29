# MapPlaces — D-208 the named places on the map (data/map/places.json): each one's world position (from its landmark
# in data/map/landmarks.json, its POI in data/map/pois.json, a vendor's stand (D-222, data/vendors/vendors.json), or its own lat / lon, through MapProjection), name,
# size, discovery radius and whether it's always shown. Pure lookups, cached after the first call.
# Depends on: DataLoader, MapProjection, data/map/import_config.json, landmarks.json, pois.json, VendorDB, VendorDirector.
class_name MapPlaces
extends RefCounted

const PATH := "res://data/map/places.json"

static var _list: Array = []   # [{id, name, size, x, z, radius, below, always}]
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(PATH)
	return _data


static func list() -> Array:
	if not _list.is_empty():
		return _list
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var pois: Dictionary = DataLoader.load_json("res://data/map/pois.json").get("pois", {})
	var places: Dictionary = data().get("places", {})
	for id: String in places:
		var p: Dictionary = places[id]
		var src: Dictionary = p
		if p.has("landmark"):
			src = lms.get(str(p.landmark), {})
		elif p.has("poi"):
			src = pois.get(str(p.poi), {})
		elif p.has("vendor"):  # D-222 where his stand is
			var v := VendorDB.get_vendor(str(p.vendor))
			var at := VendorDirector.place_of(v, lms.get(str(v.landmark), {}), cfg, 0.0).origin
			var ll := proj.to_lat_lon(at.x, at.z)
			src = {"lat": ll.x, "lon": ll.y}
		if not src.has("lat"):
			push_warning("MapPlaces: no position for '%s'" % id)
			continue
		var w := proj.to_world(float(src.lat), float(src.lon))
		_list.append({"id": id, "name": str(p.name), "size": str(p.get("size", "minor")), "x": w.x, "z": w.z,
			"radius": float(p.get("radius_m", 50.0)), "below": bool(p.get("below", false)),
			"always": bool(p.get("always", false))})
	return _list


static func known_at_start() -> Array:
	return data().get("known_at_start", [])
