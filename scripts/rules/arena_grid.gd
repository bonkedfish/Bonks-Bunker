# ArenaGrid - ways across one room for a boss who has to get round things that come and go (D-218): an AStarGrid2D of half-metre
# squares. Pure. rebuild() with the boxes that stand there now; path() goes round them, and straight ahead where nothing is in the way.
# Boxes: [centre Vector2, half size Vector2, yaw rad]. Depends on: nothing.
class_name ArenaGrid
extends RefCounted

const CELL := 0.5

var _g := AStarGrid2D.new()
var _origin := Vector2.ZERO


func _init(room: Array) -> void:
	_origin = Vector2(room[0], room[1])
	_g.region = Rect2i(0, 0, int((float(room[2]) - _origin.x) / CELL), int((float(room[3]) - _origin.y) / CELL))
	_g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_g.update()


func rebuild(boxes: Array, body_r: float) -> void:
	_g.fill_solid_region(_g.region, false)
	for b: Array in boxes:
		var half: Vector2 = (b[1] as Vector2) + Vector2.ONE * body_r
		var reach := half.length()
		var lo := _cell((b[0] as Vector2) - Vector2.ONE * reach)
		var hi := _cell((b[0] as Vector2) + Vector2.ONE * reach)
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				var q := (_centre(Vector2i(x, y)) - (b[0] as Vector2)).rotated(float(b[2]))
				if absf(q.x) <= half.x and absf(q.y) <= half.y:
					_g.set_point_solid(Vector2i(x, y))


func is_free(p: Vector2) -> bool:
	return not _g.is_point_solid(_cell(p))


# The nearest free place to p.
func nearest_free(p: Vector2) -> Vector2:
	var c := _cell(p)
	if not _g.is_point_solid(c):
		return p
	for r in range(1, 14):
		var best := Vector2.INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and _g.region.has_point(q) and not _g.is_point_solid(q):
					var w := _centre(q)
					if best == Vector2.INF or w.distance_squared_to(p) < best.distance_squared_to(p):
						best = w
		if best != Vector2.INF:
			return best
	return p


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	from = nearest_free(from)
	to = nearest_free(to)
	if clear(from, to):
		return PackedVector2Array([to])
	var ids := _g.get_id_path(_cell(from), _cell(to))
	var out := PackedVector2Array()
	var at := from
	for i in range(1, ids.size()):  # corners only
		if not clear(at, _centre(ids[i])):
			at = _centre(ids[i - 1])
			out.append(at)
	if not ids.is_empty():
		out.append(to)
	return out


# Nothing solid on the straight line?
func clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / (CELL * 0.5))
	for i in n + 1:
		if _g.is_point_solid(_cell(a.lerp(b, float(i) / maxi(n, 1)))):
			return false
	return true


func _cell(p: Vector2) -> Vector2i:
	var q := Vector2i(((p - _origin) / CELL).floor())
	return q.clamp(Vector2i.ZERO, _g.region.size - Vector2i.ONE)


func _centre(c: Vector2i) -> Vector2:
	return _origin + (Vector2(c) + Vector2(0.5, 0.5)) * CELL
