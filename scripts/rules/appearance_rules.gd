# AppearanceRules — the character creator's looks (D-096; MakeHuman bodies D-131), pure (no nodes). A look is a small
# Dictionary saved with the character and synced as Player.net_look: {body, outfit, skin, height, hair, hair_color,
# hat, extra, accent} (keys or indexes into data/art/appearance.json). sanitize() turns anything (old saves, a
# client's request) into a valid look (an outfit the body doesn't have becomes its first); random_look() gives a new
# character a starting look; model_of() / dress() turn a look into the base model id and the CharacterAnimator
# overrides (the body + outfit export, skin texture, height, hair part + colour, gear pieces on bones).
# Depends on: DataLoader, data/art/appearance.json.
class_name AppearanceRules
extends RefCounted

const DATA_PATH := "res://data/art/appearance.json"
const COLOR_KEYS := {"hair_color": "hair_colors", "accent": "cloth_colors"}
const INDEX_KEYS := {"skin": "skins", "height": "heights_m"}
const PICK_KEYS := {"body": "bodies", "outfit": "outfits", "hair": "hair_styles", "hat": "hats", "extra": "extras"}

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataLoader.load_json(DATA_PATH)
	return _data


# Option keys for a pick in data order (outfit: the ones `look`'s body has), or the indexes for a colour / index key.
static func choices(key: String, look := {}) -> Array:
	var d := data()
	if key == "outfit":
		var body: Dictionary = d.bodies.get(str(look.get("body", "")), d.bodies.values()[0])
		return (body.outfits as Dictionary).keys()
	if PICK_KEYS.has(key):
		return (d[PICK_KEYS[key]] as Dictionary).keys()
	if COLOR_KEYS.has(key):
		return range((d[COLOR_KEYS[key]] as Array).size())
	if INDEX_KEYS.has(key):
		return range((d[INDEX_KEYS[key]] as Array).size())
	return []


static func color_of(key: String, index: int) -> Color:
	var list: Array = data()[COLOR_KEYS[key]]
	var c: Array = list[clampi(index, 0, list.size() - 1)]
	return Color(c[0], c[1], c[2])


# Display name of an option ("Ball cap", "Olive", "1.80 m").
static func label(key: String, value: Variant) -> String:
	var d := data()
	if PICK_KEYS.has(key):
		return str((d[PICK_KEYS[key]] as Dictionary).get(str(value), {}).get("name", str(value)))
	if key == "skin":
		return str(d.skins[clampi(int(value), 0, d.skins.size() - 1)].name)
	if key == "height":
		return "%.2f m" % float(d.heights_m[clampi(int(value), 0, d.heights_m.size() - 1)])
	return "%d" % (int(value) + 1)


static func default_look() -> Dictionary:
	return {"body": "male_avg", "outfit": "casual", "skin": 0, "height": 5, "hair": "short", "hair_color": 1,
		"hat": "none", "extra": "none", "accent": 4}


# Any Dictionary -> a valid look (unknown keys dropped, bad values back to the default).
static func sanitize(raw: Variant) -> Dictionary:
	var look := default_look()
	if typeof(raw) != TYPE_DICTIONARY:
		return look
	var r: Dictionary = raw
	for k: String in PICK_KEYS:
		if k != "outfit" and r.has(k) and (data()[PICK_KEYS[k]] as Dictionary).has(str(r[k])):
			look[k] = str(r[k])
	var outfits := choices("outfit", look)
	look.outfit = str(r.outfit) if r.has("outfit") and outfits.has(str(r.outfit)) else outfits[0]
	for k: String in COLOR_KEYS.keys() + INDEX_KEYS.keys():
		if r.has(k) and (typeof(r[k]) == TYPE_INT or typeof(r[k]) == TYPE_FLOAT):
			if int(r[k]) >= 0 and int(r[k]) < choices(k).size():
				look[k] = int(r[k])
	return look


static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var look := {}
	for k: String in PICK_KEYS:
		var opts := choices(k, look)
		look[k] = opts[rng.randi() % opts.size()]
	for k: String in COLOR_KEYS.keys() + INDEX_KEYS.keys():
		look[k] = rng.randi() % choices(k).size()
	var heights := choices("height").size()
	look.height = clampi(heights / 2 + rng.randi_range(-2, 2) - (1 if str(look.body).begins_with("female") else 0), 0, heights - 1)
	if rng.randf() < 0.5:
		look.hat = "none"
	if rng.randf() < 0.5:
		look.extra = "none"
	return sanitize(look)


static func model_of(_look: Dictionary) -> String:
	return str(data().model)


# CharacterAnimator overrides for a look: the body + outfit file, skin texture, height, hair part, gear pieces.
static func dress(look: Dictionary) -> Dictionary:
	var d := data()
	var l := sanitize(look)
	var out := {"path": str(d.bodies[l.body].outfits[l.outfit]), "skin_texture": str(d.skins[l.skin].texture),
		"skin_mesh_re": str(d.skin_mesh_re), "height_m": float(d.heights_m[l.height]), "parts": []}
	var hair: Dictionary = d.hair_styles[l.hair]
	if hair.has("from"):
		var hc := color_of("hair_color", int(l.hair_color))
		out.parts = [{"from": str(hair.from), "mesh_re": str(d.hair_mesh_re), "tint": [hc.r, hc.g, hc.b]}]
	var accent := color_of("accent", int(l.accent))
	var gear: Array = []
	for part: Dictionary in (d.hats[l.hat].parts as Array) + (d.extras[l.extra].parts as Array):
		var g := part.duplicate(true)
		match typeof(g.get("color")):
			TYPE_STRING:
				g.color = [accent.r, accent.g, accent.b] if str(g.color) == "accent" else d.dark
		gear.append(g)
	out.gear = gear
	return out
