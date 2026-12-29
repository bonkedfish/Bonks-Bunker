# MovedPlaces - D-227 a place that stands somewhere else than in an older save (the futsal arena moved from downtown to West Lincolnway Park): whoever and whatever was saved
# inside its old walls comes along to the new gate, once per world (world.moved = the ids done; a new world has nothing to move). Data: data/map/moved_places.json
#   {places: {id: {landmark, from: [x, z] map metres, yaw_deg, half: [x, z], to: [x, y, z] in the landmark's frame}}}.
# Pure apart from the callable that says where a landmark stands now. Depends on: DataLoader.
class_name MovedPlaces
extends RefCounted

const PATH := "res://data/map/moved_places.json"


# where(landmark id) -> Transform3D, or null when it is not there (then it is tried again at the next start). Returns how many things were moved.
static func apply(world: Dictionary, where: Callable, data := {}) -> int:
	if data.is_empty():
		data = DataLoader.load_json(PATH)
	var done: Array = world.get("moved", []) if world.get("moved", []) is Array else []
	var n := 0
	for id: String in data.get("places", {}):
		if done.has(id):
			continue
		var p: Dictionary = data.places[id]
		var xf: Variant = where.call(str(p.landmark))
		if xf == null:
			continue
		var to: Vector3 = (xf as Transform3D) * Vector3(p.to[0], p.to[1], p.to[2])
		for who: Variant in (world.get("players", {}) as Dictionary).values() + [world.get("bonk", {})] + _values(world.get("companions", {})):
			if who is Dictionary and who.get("position") is Array and inside(p, who.position[0], who.position[2]):
				who.position = [snappedf(to.x + 0.7 * (n % 3), 0.01), snappedf(to.y, 0.01), snappedf(to.z, 0.01)]
				n += 1
		for d: Variant in (world.get("drops", []) if world.get("drops", []) is Array else []):
			if d is Array and d.size() >= 5 and inside(p, d[2], d[4]):
				d[2] = to.x + 0.4 * (n % 5)
				d[3] = to.y
				d[4] = to.z - 0.8
				n += 1
		done.append(id)
	world["moved"] = done
	return n


static func inside(p: Dictionary, x: float, z: float) -> bool:
	var q := Vector2(x - float(p.from[0]), z - float(p.from[1])).rotated(deg_to_rad(float(p.yaw_deg)))
	return absf(q.x) <= float(p.half[0]) and absf(q.y) <= float(p.half[1])


static func _values(v: Variant) -> Array:
	return (v as Dictionary).values() if v is Dictionary else []
