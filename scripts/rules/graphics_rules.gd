# GraphicsRules — pure quality-tier logic (D-038): validate the tier data and pick a tier for a GPU.
# No nodes, no rendering calls (the Graphics autoload applies the numbers).
# Depends on: DataLoader, data/tuning/graphics.json.
class_name GraphicsRules
extends RefCounted

const DATA_PATH := "res://data/tuning/graphics.json"
const FILE_SCHEMA := {"note": TYPE_STRING, "tiers": TYPE_DICTIONARY, "auto": TYPE_DICTIONARY, "budgets": TYPE_DICTIONARY, "perf_log": TYPE_DICTIONARY, "smooth_guard": TYPE_DICTIONARY}
const TIER_SCHEMA := {
	"render_scale": TYPE_FLOAT, "shadows": TYPE_BOOL, "shadow_distance": TYPE_FLOAT, "shadow_atlas": TYPE_FLOAT,
	"msaa": TYPE_FLOAT, "fxaa": TYPE_BOOL, "ssao": TYPE_BOOL, "view_distance": TYPE_FLOAT, "max_fps": TYPE_FLOAT, "texture_max": TYPE_FLOAT,
	"shadow_splits": TYPE_FLOAT, "soft_shadows": TYPE_STRING, "light_shafts": TYPE_STRING,  # D-135
	"volumetric_size": TYPE_FLOAT, "volumetric_depth": TYPE_FLOAT,
	"wet_puddles": TYPE_BOOL, "foliage_flutter": TYPE_BOOL,  # D-136 / D-137
	"detail_grain": TYPE_BOOL, "map_decal_m": TYPE_FLOAT, "bullet_holes": TYPE_FLOAT,  # D-141
	"interior_probes": TYPE_BOOL, "ssao_quality": TYPE_STRING,  # D-144
	"ambient_particles": TYPE_FLOAT,  # D-145
	"animals": TYPE_FLOAT,  # D-152
	"wall_art_m": TYPE_FLOAT,  # D-158
	"footprints": TYPE_FLOAT,  # D-161
	"screen_rain": TYPE_BOOL,  # D-162
	"smooth_lod": TYPE_BOOL,  # D-165
	"contact_shadows": TYPE_FLOAT,  # D-165
	"interior_fade_s": TYPE_FLOAT,  # D-165
	"cloth_wobble": TYPE_BOOL,  # D-164
	"fx_fires": TYPE_FLOAT, "fx_lights": TYPE_FLOAT, "fx_smoke": TYPE_BOOL, "fx_steam": TYPE_FLOAT, "fx_drips": TYPE_FLOAT,  # D-154
	"light_shadows": TYPE_FLOAT, "light_shadow_atlas": TYPE_FLOAT, "light_soft_shadows": TYPE_STRING,  # D-171
	"smaa": TYPE_BOOL, "eye_adapt": TYPE_BOOL, "shadow_split_at": TYPE_ARRAY,  # D-172
	"street_lights": TYPE_FLOAT,  # D-173
	"fx_heat": TYPE_FLOAT,  # D-174
}
const TIER_ORDER := ["low", "medium", "high"]

static var _data: Dictionary = {}


static func load_data() -> Dictionary:
	if _data.is_empty():
		var d := DataLoader.load_validated(DATA_PATH, FILE_SCHEMA)
		var ok := not d.is_empty()
		for t: String in TIER_ORDER:
			ok = ok and d.tiers.has(t) and DataLoader.validate(d.tiers[t], TIER_SCHEMA, "%s:%s" % [DATA_PATH, t])
		_data = d if ok else {}
	return _data


# Integrated GPU -> integrated_tier; discrete GPU whose name has a high-end keyword -> high_tier;
# other discrete/unknown GPUs -> discrete_tier.
static func pick_tier(adapter_name: String, integrated: bool, auto: Dictionary) -> String:
	if integrated:
		return str(auto.get("integrated_tier", "low"))
	var upper := adapter_name.to_upper()
	for kw in auto.get("high_gpu_keywords", []):
		if upper.contains(str(kw).to_upper()):
			return str(auto.get("high_tier", "high"))
	return str(auto.get("discrete_tier", "medium"))
