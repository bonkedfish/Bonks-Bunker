# PlaceMaterials - D-224 the materials all places share, from data/landmarks/place_materials.json. Wear counts from a storey's own floor and ceiling, so a worn
# material exists once per zone ("out" street side, "g" ground floor, "h" tall hall, "s" second storey); the others exist once. Each is saved as its own
# file in world/landmarks/places/mats and used by every scene from there: 25 places cost one set. build_places --mats writes them again.
# Depends on: bars' casino materials, WornMaterials, shaders/bar_worn.gdshader.
extends RefCounted

const PATH := "res://data/landmarks/place_materials.json"
const DIR := "res://world/landmarks/places/mats"
const Bars := preload("res://tools/landmarks/bars/bar_materials.gd")
const Casino := preload("res://tools/landmarks/casino/casino_materials.gd")
const LEVELS := {"c": [-3.4, -0.8], "out": [0.0, 5.0], "g": [0.12, 3.2], "h": [0.12, 6.0], "s": [3.6, 6.6],
	"f0": [0.12, 3.8], "f1": [4.32, 7.07], "f2": [7.52, 10.27], "f3": [10.72, 13.47], "f4": [13.92, 16.67],  # D-226 the hotels: all stand on the same floor heights
	"t0": [0.12, 7.0], "t1": [4.32, 11.0],  # their tall halls
	"o1": [0.0, 7.0], "o2": [0.0, 8.4], "o3": [0.0, 11.6], "o4": [0.0, 14.8], "o5": [0.0, 18.2]}

static var fresh := false       # write the files again
static var _defs := {}
static var _made := {}


static func defs() -> Dictionary:
	if _defs.is_empty():
		_defs = DataLoader.load_json(PATH).materials
	return _defs


# zone: "out" | "g" | "h" | "s" | "far"
static func get_mat(id: String, zone: String) -> Material:
	var d: Dictionary = defs().get(id, {})
	if d.is_empty():
		push_error("places: no material '%s'" % id)
		return null
	if zone == "d":  # D-227 small things outside share the street side's materials
		zone = "out"
	var worn := str(d.kind) == "worn"
	var key := "%s_%s" % [id, zone] if worn else id
	if _made.has(key):
		return _made[key]
	var file := "%s/%s.res" % [DIR, key]
	if not fresh and ResourceLoader.exists(file):
		_made[key] = load(file)
		return _made[key]
	var m: Material
	if worn:
		m = Bars._worn(d, LEVELS.get(zone, LEVELS.out))
	elif str(d.kind) == "net":  # D-227 N chain-link: the futsal cage's cord shader with diamond meshes of wire
		m = ShaderMaterial.new()
		m.shader = load("res://shaders/futsal_net.gdshader")
		for k: String in d.set:
			m.set_shader_parameter(k, Color(d.set[k][0], d.set[k][1], d.set[k][2]) if d.set[k] is Array else float(d.set[k]))
	elif str(d.kind) == "kit":
		m = WornMaterials.make(str(d.worn), d, [0.12, 3.6])
	else:
		m = Casino.make({id: d}, 0.0, 0.0)[id]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	m.take_over_path(file)
	ResourceSaver.save(m, file, ResourceSaver.FLAG_COMPRESS)
	_made[key] = m
	return m
