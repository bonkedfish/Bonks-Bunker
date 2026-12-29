# CarFleet - D-225: the abandoned cars: which body, state, colour and wear a car gets, its three meshes (near with glass and inside, middle, far) and its collision boxes.
# Every car is one MultiMesh instance per distance, because the look (seed, colours, wear) travels in the instance's custom data: all cars share two materials.
# A look = {body, state, key, paint, paint2, mode, wear, seed}. Used by the map import (tools/map_import/car_planter.gd), landmark tools and EncounterSite.
# Depends on: DataLoader, data/vehicles/car_fleet.json, data/vehicles/car_shapes.json (written by tools/vehicles/bake_cars.tscn), assets/cars.
class_name CarFleet
extends RefCounted

const DATA := "res://data/vehicles/car_fleet.json"
const SHAPES := "res://data/vehicles/car_shapes.json"
const PARTS := ["near", "mid", "far"]

static var _data := {}
static var _shapes := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA)
	return _data


static func shapes() -> Dictionary:
	if _shapes.is_empty():
		_shapes = DataLoader.load_json(SHAPES)
	return _shapes


static func has(key: String) -> bool:
	return shapes().has(key)


static func length(key: String) -> float:
	return float(shapes()[key].length_m)


# Width, height and length of the closed car.
static func size(key: String) -> Vector3:
	var s: Dictionary = shapes()[key]
	return Vector3(float(s.max[0]) - float(s.min[0]), float(s.max[1]), float(s.max[2]) - float(s.min[2]))


static func file(key: String, part: String) -> String:
	return "res://assets/cars/%s_%s.res" % [key.replace(".", "_"), part]


static func files(key: String) -> PackedStringArray:
	return PackedStringArray(PARTS.map(func(p: String) -> String: return file(key, p)))


# A car for a place ("driveway", "parking", "traffic", "crashed", "lawn", "farm", "story"). not_bodies / not_paints: what already stands near. longest: metres.
static func pick(place: String, rng: RandomNumberGenerator, not_bodies: Array = [], not_paints: Array = [], longest := 99.0, state := "") -> Dictionary:
	var d := data()
	var pl: Dictionary = d.places[place]
	var use := str(pl.get("use", place))
	var weights := {}
	for id: String in d.bodies:
		var w := float(d.bodies[id].use.get(use, 0.0))
		if w > 0.0 and has(id + ".closed") and length(id + ".closed") <= longest and not states_of(id, pl, state).is_empty():
			weights[id] = w
	if weights.is_empty():
		return {}
	for id: String in not_bodies:
		if weights.size() > 1:
			weights.erase(id)
	var body := _weighted(weights, rng)
	return dress(body, _weighted(states_of(body, pl, state), rng), rng, pl.wear, not_paints)


# Which states of a place this body has, with their weights.
static func states_of(body: String, place: Dictionary, only := "") -> Dictionary:
	var out := {}
	for s: String in place.states:
		if has(body + "." + s) and (only == "" or only == s):
			out[s] = float(place.states[s])
	return out


# Colours, wear and seed for a chosen body and state.
static func dress(body: String, state: String, rng: RandomNumberGenerator, wear: Array = [0.4, 0.9], not_paints: Array = []) -> Dictionary:
	var b: Dictionary = data().bodies[body]
	var paint := int(b.paints[rng.randi() % (b.paints as Array).size()])
	for i in 6:
		if not paint in not_paints:
			break
		paint = int(b.paints[rng.randi() % (b.paints as Array).size()])
	var modes := {}
	for m: Array in b.modes:
		modes[str(m[0])] = float(m[1])
	var w := rng.randf_range(float(wear[0]), float(wear[1]))
	return {"body": body, "state": state, "key": body + "." + state, "paint": paint, "paint2": int(b.second[rng.randi() % (b.second as Array).size()]),
		"mode": int(_weighted(modes, rng)), "wear": maxf(w, 0.7) if state == "blocks" else w, "seed": rng.randf()}


# A look written down by hand (landmark data): [paint, second paint, mode, wear, seed].
static func fixed(v: Array, key: String) -> Dictionary:
	return {"body": key.get_slice(".", 0), "state": key.get_slice(".", 1), "key": key, "paint": int(v[0]), "paint2": int(v[1]), "mode": int(v[2]), "wear": float(v[3]), "seed": float(v[4])}


static func custom(look: Dictionary) -> Color:
	return Color(look.seed, float(int(look.paint) + 32 * int(look.paint2)), look.wear, float(int(look.mode) + (4 if look.state == "burned" else 0)))


# The nodes of a car: near, middle, far, and the middle one again as the near one's shadow; not added anywhere yet.
static func nodes(look: Dictionary, xf: Transform3D, label: String) -> Array[MultiMeshInstance3D]:
	var lod: Dictionary = data().lod
	var far := clampf(length(look.key) / 5.0, 1.0, 1.7)
	var ends := [float(lod.near_m) * sqrt(far), float(lod.mid_m) * far, float(lod.far_m) * far]
	var c := custom(look)
	var out: Array[MultiMeshInstance3D] = []
	for i in PARTS.size() + 1:
		var shade := i == PARTS.size()
		var part: String = "mid" if shade else PARTS[i]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = load(file(look.key, part))
		mm.instance_count = 1
		mm.buffer = PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, c.r, c.g, c.b, c.a])  # (as a whole: single transforms are lost with --headless)
		var n := MultiMeshInstance3D.new()
		n.name = "car_%s_%s" % ["shade" if shade else part, label]
		n.multimesh = mm
		n.transform = xf
		n.visibility_range_begin = 0.0 if i == 0 or shade else ends[i - 1]
		n.visibility_range_begin_margin = 0.0 if i == 0 or shade else float(lod.margin_m)
		n.visibility_range_end = ends[0] if shade else ends[i]
		n.visibility_range_end_margin = float(lod.margin_m)
		if shade:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif i != 1:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(n)
	return out


# Its boxes as shapes: body and cabin (low enough to stand on).
static func colliders(key: String, xf: Transform3D, label: String) -> Array[CollisionShape3D]:
	var out: Array[CollisionShape3D] = []
	for b: Array in shapes()[key].boxes:
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(b[1][0], b[1][1], b[1][2])
		s.name = "car_box_%s_%d" % [label, out.size()]
		s.shape = box
		s.transform = xf * Transform3D(Basis.IDENTITY, Vector3(b[0][0], b[0][1], b[0][2]))
		out.append(s)
	return out


static func _weighted(w: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: String in w:
		total += float(w[k])
	var r := rng.randf() * total
	for k: String in w:
		r -= float(w[k])
		if r <= 0.0:
			return k
	return str(w.keys()[0])
