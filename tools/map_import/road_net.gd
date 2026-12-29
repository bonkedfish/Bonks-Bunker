# RoadNet - D-221: the carriageways of the map as the cell builder draws them (same kinds, widths and lifts as
# build_cells.gd _build_roads), for tools that check or level roads.
# Pure. Depends on: build_cells.gd (constants), MapProjection.
extends RefCounted

const FOOT := ["footway", "path", "cycleway", "pedestrian"]
const BuildCells := preload("res://tools/map_import/build_cells.gd")


# [{id, kind, name, half, bridge, pts: PackedVector2Array}] of every drivable way.
static func read(src: Dictionary, proj: MapProjection) -> Array:
	var out: Array = []
	for el: Dictionary in src.get("elements", []):
		var tags: Dictionary = el.get("tags", {})
		var kind := str(tags.get("highway", ""))
		if not kind in BuildCells.DRIVABLE:
			continue
		var pts := PackedVector2Array()
		for g: Dictionary in el.get("geometry", []):
			var p := proj.to_local(float(g.lat), float(g.lon))
			if pts.is_empty() or pts[-1].distance_to(p) > 0.01:
				pts.append(p)
		if pts.size() < 2:
			continue
		out.append({"id": int(el.id), "kind": kind, "name": str(tags.get("name", tags.get("ref", ""))),
			"half": float(BuildCells.ROAD_WIDTHS[kind]) * 0.5, "bridge": tags.has("bridge"), "pts": pts})
	return load("res://tools/map_import/main_street.gd").split(out)  # D-227 the brick streets are wider


# D-227: foot and cycle ways that are bridges, in the same form (they are no carriageway: read() leaves them out).
static func foot_bridges(src: Dictionary, proj: MapProjection) -> Array:
	var out: Array = []
	for el: Dictionary in src.get("elements", []):
		var tags: Dictionary = el.get("tags", {})
		var kind := str(tags.get("highway", ""))
		if not kind in FOOT or not tags.has("bridge") or str(tags.get("footway", "")) == "crossing":
			continue
		var pts := PackedVector2Array()
		for g: Dictionary in el.get("geometry", []):
			var p := proj.to_local(float(g.lat), float(g.lon))
			if pts.is_empty() or pts[-1].distance_to(p) > 0.01:
				pts.append(p)
		if pts.size() > 1:
			out.append({"id": int(el.id), "kind": kind, "name": str(tags.get("name", kind)), "half": float(BuildCells.ROAD_WIDTHS[kind]) * 0.5, "bridge": true, "foot": true, "pts": pts})
	return out
