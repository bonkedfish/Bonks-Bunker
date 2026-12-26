# HouseWindows - D-218: the windows of generated houses and shops as geometry: casing, head, sill, shutters and one quad of glass that
# shaders/house_common.gdshaderinc window_look() turns into sash, muntins, curtains, blinds, broken panes and the room behind.
# Every window keeps the middle of the grid that D-118 gave it; type, size and state differ. Offline only.
# Depends on: trim_mesh.gd, HouseStyle, BuildingLooks (rand01).
extends RefCounted

const T := preload("res://tools/map_import/trim_mesh.gd")
const STATES := {"clear": 0, "curtains": 1, "blinds": 2, "broken": 3, "cracked": 4, "papered": 5, "shop": 6, "lace": 7}


# Size of the window in this place, or {} where this house has none. near_door: beside the front door.
static func size(style: Dictionary, front: bool, near_door: bool, n: int, key: Vector2) -> Dictionary:
	var d := HouseStyle.data
	var r := BuildingLooks.rand01(key, 220)
	if front and near_door and style.win != "slider" and BuildingLooks.rand01(key, 221) < float(d.picture_window.chance):
		return {"w": float(d.picture_window.w), "h": float(d.picture_window.h), "bars": 3 if style.bars != 2 else 2}
	if r < float(d.no_window.front if front else d.no_window.side) and n > (4 if front else 1):
		return {}
	if not front and r > 1.0 - float(d.small_window.chance):
		return {"w": float(d.small_window.w), "h": float(d.small_window.h), "bars": 3}
	var t: Dictionary = d.window_types[style.win]
	return {"w": float(t.w), "h": float(t.h), "bars": style.bars}


static func state(key: Vector2, burned: bool, boarded: bool) -> int:
	if burned or boarded:
		return STATES.broken
	var x := BuildingLooks.rand01(key, 222)
	for id: String in HouseStyle.data.window_states:
		x -= float(HouseStyle.data.window_states[id])
		if x <= 0.0:
			return STATES[id]
	return 0


# c = middle of the glass on the wall. Glass sits on the wall, the casing stands depth off it.
static func glass(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, w: float, h: float, state_id: int, bars: int, key: Vector2) -> void:
	var code := state_id + 8 * bars + 32 * int(BuildingLooks.rand01(key, 223) * 7.99)
	var hs := Vector2(w, h) * 0.5
	T.plate(st, c + out * 0.012, right, Vector3.UP, out, hs, T.paint(Color(w / 4.0, h / 4.0, (code + 0.25) / 255.0), T.WINDOW), -hs, hs)


static func casing(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, w: float, h: float, col: Color, depth: float, wide: float, head: bool) -> void:
	var x := w * 0.5
	var y := h * 0.5
	var f := out * depth
	var u := Vector3.UP
	for s: float in [-1.0, 1.0]:
		var i := right * s * x
		var o := right * s * (x + wide)
		T.quad(st, c + i - u * y + f, c + o - u * y + f, c + o + u * (y + wide) + f, c + i + u * y + f, out, col)
		T.quad(st, c + i - u * y, c + i - u * y + f, c + i + u * y + f, c + i + u * y, -right * s, col)  # inner edge
		T.quad(st, c + o - u * y, c + o - u * y + f, c + o + u * (y + wide) + f, c + o + u * (y + wide), right * s, col)
	T.quad(st, c - right * x + u * y + f, c + right * x + u * y + f, c + right * (x + wide) + u * (y + wide) + f, c - right * (x + wide) + u * (y + wide) + f, out, col)
	T.quad(st, c - right * x + u * y, c + right * x + u * y, c + right * x + u * y + f, c - right * x + u * y + f, -u, col)
	if head:  # a small cap that throws a shadow
		T.box(st, c + u * (y + wide + 0.025) + out * (depth + 0.03) * 0.5, right, out, Vector3(x + wide + 0.05, 0.025, (depth + 0.03) * 0.5), col, T.FRONT | T.TOP | T.BOTTOM)
	T.box(st, c - u * (y + 0.03) + out * 0.065, right, out, Vector3(x + wide * 1.4, 0.03, 0.065), col, T.ALL)  # sill


static func shutters(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, w: float, h: float, wide: float, col: Color, key: Vector2) -> void:
	for s: float in [-1.0, 1.0]:
		if BuildingLooks.rand01(key + Vector2(s, 0.0), 224) < 0.13:
			continue  # fallen off
		var hang := 0.0 if BuildingLooks.rand01(key + Vector2(s, 0.0), 225) > 0.1 else 0.09 * s  # hanging by one hinge
		var up := (Vector3.UP + right * hang).normalized()
		var side := out.cross(up).normalized()
		var m := c + right * s * (w * 0.5 + wide + 0.24) + out * 0.03
		var hs := Vector2(0.21, h * 0.5 + 0.04)
		T.plate(st, m, side, up, out, hs, T.paint(col, T.LOUVRE), -hs, hs)
		T.quad(st, m + side * s * hs.x - up * hs.y - out * 0.03, m + side * s * hs.x - up * hs.y, m + side * s * hs.x + up * hs.y, m + side * s * hs.x + up * hs.y - out * 0.03, side * s, T.paint(col, T.WOOD))
