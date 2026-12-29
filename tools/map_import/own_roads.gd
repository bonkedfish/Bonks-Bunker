# OwnRoads - D-227: drives that belong to a landmark ("roads": [{"line": [[x, z], ...] in the landmark's metres, "tags": {"highway": ..., "surface": ...}}] in data/map/landmarks.json).
# They become ways of the map's source like those of OpenStreetMap, so they get the same bed, surface, collider, walk map and place on the players' map. Pure. Depends on: MapProjection.
extends RefCounted


# The worn strip of gravel and trod dirt beside a drive of a landmark is this much narrower than beside a street, metres.
static func edge(way_id: int) -> Array:
	return [1.1] if way_id <= -900000 and way_id > -910000 else []


static func add(src: Dictionary, landmarks: Dictionary, proj: MapProjection) -> void:
	var keys := landmarks.keys()
	keys.sort()
	var n := 0
	for key: String in keys:
		var lm: Dictionary = landmarks[key]
		var pos := proj.to_local(float(lm.lat), float(lm.lon))
		var rot := deg_to_rad(float(lm.get("rotation_deg", 0.0)))
		for q: Dictionary in lm.get("roads", []):
			n += 1
			var line: Array = []
			for p: Array in q.line:
				var ll := proj.to_lat_lon((Vector2(p[0], p[1]).rotated(-rot) + pos).x, (Vector2(p[0], p[1]).rotated(-rot) + pos).y)
				line.append({"lat": ll.x, "lon": ll.y})
			src.elements.append({"type": "way", "id": -900000 - n, "tags": q.tags, "geometry": line})
