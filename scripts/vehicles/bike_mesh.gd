# BikeMesh - D-223: the motorcycles' shared meshes (assets/bikes/<id>.res) and the points on them (data/vehicles/bike_points.json: axles, steering axis, grips,
# pegs, seat ...), loaded once and used by every bike of the kind. Metres in the bike's frame: ground under its middle at y 0, front = -Z.
# Replaces the boxes and beams of D-083 / D-124. The models are made by tools/vehicles (build_bikes.py, then bake_bikes.tscn).
# Presentation only. Depends on: BikeMeshes, BikeRules, DataLoader.
class_name BikeMesh
extends RefCounted

const POINTS_PATH := "res://data/vehicles/bike_points.json"

static var _sets: Dictionary = {}    # id -> BikeMeshes
static var _points: Dictionary = {}  # id -> {name: Vector3 or float}


static func meshes(id: String) -> BikeMeshes:
	if not _sets.has(id):
		_sets[id] = load("res://assets/bikes/%s.res" % id)
	return _sets[id]


# Every file a parked or ridden motorcycle needs, for reading ahead (BikeDirector): the first bike in sight must not stop the game for a moment.
static func files() -> Array:
	var out := ["res://shaders/bike.gdshader", "res://shaders/bike_glass.gdshader", "res://assets/bikes/decals.png", "res://assets/bikes/tread.png",
		"res://assets/textures/w_mask/mask.png", "res://assets/textures/w_leather/arm.jpg"]
	var engines := {}
	for id: String in BikeRules.data().get("bikes", {}):
		out.append("res://assets/bikes/%s.res" % id)
		engines[str(BikeRules.bike(id).engine)] = true
	for e: String in engines:
		for band: String in ["idle", "low", "mid", "high"]:
			for g: String in ["on", "off"]:
				out.append("res://assets/audio/bike_engine/%s_%s_%s.ogg" % [e, band, g])
	for l: String in ["road", "loose", "wind", "chain", "shaft", "skid_road", "skid_loose"]:
		out.append("res://assets/audio/bike_loop/%s.ogg" % l)
	return out


static func part(id: String, part_name: String) -> ArrayMesh:
	var s := meshes(id)
	return s.parts.get(part_name) if s else null


# All points of a bike, as vectors.
static func points(id: String) -> Dictionary:
	if not _points.has(id):
		var raw: Dictionary = DataLoader.load_json(POINTS_PATH).get(id, {})
		var out := {}
		for k: String in raw:
			var v: Variant = raw[k]
			out[k] = Vector3(v[0], v[1], v[2]) if v is Array else float(v)
		_points[id] = out
	return _points[id]


# Rear and front axle.
static func axles(id: String) -> Array[Vector3]:
	var p := points(id)
	return [p.axle_r, p.axle_f]


# Left and right grip, bars straight ahead.
static func grips(id: String) -> Array[Vector3]:
	var p := points(id)
	return [p.grip_l, p.grip_r]


# The top of the seat where the rider sits (D-204).
static func seat_point(id: String) -> Vector3:
	return points(id).seat


# Left and right foot peg.
static func pegs(id: String) -> Array[Vector3]:
	var r: Vector3 = points(id).peg_r
	return [Vector3(-r.x, r.y, r.z), r]
