# WornMaterials — D-218: the shared library of realistic, worn materials (data/art/worn_materials.json + shaders/worn_surface.gdshader / worn_glass.gdshader).
# A "look" (wood, plaster, tile, locker, leather ...) = a tiling texture set + how much of each kind of wear; the colour always comes from the place itself.
# look_for() picks the look of a landmark material: its own "worn": "<look>", else by its photo texture, else by its id ("match"), else the plain "paint" look.
# Used at tool time by LandmarkKit and at load by StaticMeshMerger (hand-built houses). One material per call; callers cache.
# Depends on: DataLoader, assets/textures/<set>/{albedo,normal,arm}.jpg, assets/textures/w_mask/mask.png.
class_name WornMaterials
extends RefCounted

const DATA_PATH := "res://data/art/worn_materials.json"
const DIR := "res://assets/textures"
const SHADER := "res://shaders/worn_surface.gdshader"
const SHADER_BACK := "res://shaders/worn_surface_back.gdshader"
const GLASS := "res://shaders/worn_glass.gdshader"
const AMOUNTS: PackedStringArray = ["relief", "grain", "fit", "tone", "edge", "scuff", "scratch", "peel", "rust", "drips", "rings", "cracks", "grime", "dust", "trod",
	"use_metal_tex", "checker_m", "checker_turn", "broad", "mono", "dado"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	return _data


# The look for material `id` with definition `def` in landmark `place` ("" = keep the old material).
static func look_for(place: String, id: String, def: Dictionary) -> String:
	var d := data()
	if def.has("shader") or def.has("emission") or bool(def.get("vertex_color", false)) or place in d.skip:
		return ""
	if def.has("worn"):
		var w := str(def.worn)
		if w != "" and w != "glass" and not (d.looks as Dictionary).has(w):
			push_error("worn_materials: no look '%s' (material %s of %s)" % [w, id, place])
			return "paint"
		return w
	if float(def.get("alpha", 1.0)) < 1.0:
		return "glass" if id.begins_with("glass") or id.begins_with("window") else ""
	if def.has("texture"):
		return str((d.by_texture as Dictionary).get(str(def.texture), ""))
	var by: Dictionary = d.match
	if by.has(id):
		return str(by[id])
	for k: String in by:  # "leather*" matches leather_red
		if k.ends_with("*") and id.begins_with(k.trim_suffix("*")):
			return str(by[k])
	return str(d.default)


# The material. def: {color, tile_m?, roughness?, metallic?, wear?, under?, color_b?, cull_back?, and any amount of the look to override}.
# floors = heights of the storeys (lowest first, at most 4), wear = strength of the whole place.
static func make(look: String, def: Dictionary, floors: Array = [0.0], wear := 1.0) -> ShaderMaterial:
	var d := data()
	var c: Array = def.get("color", [1.0, 1.0, 1.0])
	var lin := _lin(c)
	var m := ShaderMaterial.new()
	m.set_shader_parameter("mask", load(DIR + "/w_mask/mask.png"))
	var f := [0.0, 1000.0, 1000.0, 1000.0]
	for i in mini(4, floors.size()):
		f[i] = float(floors[i])
	m.set_shader_parameter("floors", Vector4(f[0], f[1], f[2], f[3]))
	if look == "glass":
		m.shader = load(GLASS)
		m.set_shader_parameter("wear", clampf(wear * float(def.get("wear", 1.0)), 0.0, 2.0))
		m.set_shader_parameter("tint", lin * 0.7)
		m.set_shader_parameter("alpha", float(def.get("alpha", 1.0)))
		for a in ["dirt", "broken"]:
			if def.has(a):
				m.set_shader_parameter(a, float(def[a]))
		return m
	var l: Dictionary = (d.looks as Dictionary).get(look, {})
	if l.is_empty():
		push_error("worn_materials: no look '%s'" % look)
		l = (d.looks as Dictionary).paint
	m.shader = load(SHADER_BACK if bool(def.get("cull_back", false)) else SHADER)
	var set_id := str(def.get("set", l.set))
	var info: Dictionary = (d.sets as Dictionary).get(set_id, {"mean": [0.5, 0.5, 0.5], "rough": 0.7})
	m.set_shader_parameter("albedo_tex", load("%s/%s/albedo.jpg" % [DIR, set_id]))
	m.set_shader_parameter("normal_tex", load("%s/%s/normal.jpg" % [DIR, set_id]))
	if ResourceLoader.exists("%s/%s/arm.jpg" % [DIR, set_id]):
		m.set_shader_parameter("arm_tex", load("%s/%s/arm.jpg" % [DIR, set_id]))
	# colour: a photo keeps its own colours under a tint ("tint": true or a def with "texture"); a drawn set is tinted so that its mean is the asked colour
	var tint := bool(def.get("tint", def.has("texture") or bool(l.get("tint", false))))
	var mean := Vector3(info.mean[0], info.mean[1], info.mean[2])
	if tint:
		mean = Vector3.ONE
	elif float(l.get("mono", 0.0)) > 0.0:
		mean = Vector3.ONE * mean.dot(Vector3(0.2126, 0.7152, 0.0722))
	elif bool(l.get("grey_mean", false)):  # keep the hue differences of the set
		mean = Vector3.ONE * (mean.x + mean.y + mean.z) / 3.0
	m.set_shader_parameter("base", lin / mean)
	if def.has("color_b"):
		m.set_shader_parameter("base_b", _lin(def.color_b) / mean)
	var t: Variant = def.get("tile_m", l.get("tile_m", 2.0))
	m.set_shader_parameter("tile_m", Vector2(t[0], t[1]) if t is Array else Vector2(t, t))
	var sh: Variant = def.get("shift", l.get("shift", null))
	if sh != null:
		m.set_shader_parameter("shift", Vector2(sh[0], sh[1]))
	if def.has("roughness") and not def.has("texture"):  # pull the set's roughness towards the asked one
		var want := lerpf(float(info.rough), float(def.roughness), float(l.get("obey_rough", 0.6)))
		m.set_shader_parameter("rough_mul", want / maxf(float(info.rough), 0.05))
	elif l.has("rough_mul"):
		m.set_shader_parameter("rough_mul", float(l.rough_mul))
	m.set_shader_parameter("metal", float(def.get("metallic", l.get("metallic", 0.0))) if not bool(l.get("no_metal", false)) else 0.0)
	var u: Variant = def.get("under", l.get("under", null))
	if u != null:
		m.set_shader_parameter("under", _lin(u))
	m.set_shader_parameter("wear", clampf(wear * float(def.get("wear", 1.0)), 0.0, 2.0))
	for a in AMOUNTS:
		if def.has(a) or l.has(a):
			m.set_shader_parameter(a, float(def.get(a, l.get(a, 0.0))))
	return m


static func _lin(c: Array) -> Vector3:
	var k := Color(c[0], c[1], c[2]).srgb_to_linear()
	return Vector3(k.r, k.g, k.b)
