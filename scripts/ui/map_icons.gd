# MapIcons - D-211 the picture for each place on the map: assets/ui/map_icons/<place id>.svg (white with a dark
# outline, tinted when drawn; drawn for the game by tools/map_icons/build_map_icons.py). Used by WorldMapUI and
# Minimap. A place without a file gets a plain dot. Textures load the first time each is drawn.
# Depends on: nothing.
class_name MapIcons
extends RefCounted

const DIR := "res://assets/ui/map_icons/%s.svg"
const RED := Color(1.0, 0.5, 0.42)
const CREAM := Color(1.0, 0.92, 0.7)


# Icon and name colour: raider places red, everywhere else cream.
static func tint(place_name: String) -> Color:
	return RED if place_name.ends_with("(raiders)") else CREAM


static var _tex: Dictionary = {}  # place id -> Texture2D or null


static func texture(id: String) -> Texture2D:
	if not _tex.has(id):
		_tex[id] = load(DIR % id) if ResourceLoader.exists(DIR % id) else null
	return _tex[id]


# One icon `s` pixels across, centred on `p`. The canvas item should use a mipmapped texture filter.
static func draw(ci: CanvasItem, id: String, p: Vector2, s: float, tint: Color) -> void:
	var t := texture(id)
	if t:
		ci.draw_texture_rect(t, Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), false, tint)
	else:
		ci.draw_circle(p, s * 0.2, tint)
