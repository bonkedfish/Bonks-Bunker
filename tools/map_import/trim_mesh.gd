# TrimMesh - D-218: shape tools for the generated houses' trim mesh (one per cell, shaders/house_trim.gdshader) and for extra pieces
# of wall. A colour made by paint() carries the material kind in its alpha. Offline only. Depends on: HouseStyle (green).
extends RefCounted

enum {WOOD, METAL, STONE, SHINGLE, DOOR_PANEL, DOOR_LITE, DOOR_SLAB, DOOR_SHOP, GARAGE, GARAGE_LITE, WINDOW, DARK, AWNING, DENTIL, LOUVRE, PRINT, LETTERS}

# Faces of a box to draw.
const FRONT := 1
const TOP := 2
const BOTTOM := 4
const SIDES := 8
const ALL := 15


static func paint(c: Color, kind: int) -> Color:
	return Color(c.r, c.g, c.b, (kind + 0.5) / 32.0)


# Four corners in order round the edge, n = the side it is seen from; uvs in the same order (or none).
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, uvs: Array = []) -> void:
	var p := [a, b, c, d]
	var ix := [0, 1, 2, 0, 2, 3] if (b - a).cross(c - a).dot(n) < 0.0 else [0, 2, 1, 0, 3, 2]
	st.set_color(col)
	st.set_normal(n)
	for i: int in ix:
		st.set_uv(uvs[i] if not uvs.is_empty() else Vector2.ZERO)
		st.add_vertex(p[i])


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	var p := [a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2.ZERO)
	for v: Vector3 in p:
		st.add_vertex(v)


# A panel standing on the wall: c = its middle, half = (along right, up).
static func plate(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, n: Vector3, half: Vector2, col: Color, uv0 := Vector2.ZERO, uv1 := Vector2.ZERO) -> void:
	var r := right * half.x
	var u := up * half.y
	quad(st, c - r - u, c + r - u, c + r + u, c - r + u, n, col, [uv0, Vector2(uv1.x, uv0.y), uv1, Vector2(uv0.x, uv1.y)])


# A box with only the faces that can be seen. half = (along right, up, along out).
static func box(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, half: Vector3, col: Color, faces := ALL) -> void:
	var r := right * half.x
	var u := out.cross(right).normalized() * half.y
	if u.y < 0.0:
		u = -u
	var o := out * half.z
	if faces & FRONT:
		quad(st, c + o - r - u, c + o + r - u, c + o + r + u, c + o - r + u, out, col, [Vector2.ZERO, Vector2(half.x * 2.0, 0), Vector2(half.x * 2.0, half.y * 2.0), Vector2(0, half.y * 2.0)])
	if faces & TOP:
		quad(st, c - o - r + u, c - o + r + u, c + o + r + u, c + o - r + u, u.normalized(), col)
	if faces & BOTTOM:
		quad(st, c - o - r - u, c - o + r - u, c + o + r - u, c + o - r - u, -u.normalized(), col)
	if faces & SIDES:
		quad(st, c - o + r - u, c - o + r + u, c + o + r + u, c + o + r - u, right, col)
		quad(st, c - o - r - u, c - o - r + u, c + o - r + u, c + o - r - u, -right, col)


# A post with n sides and no ends.
static func post(st: SurfaceTool, foot: Vector3, h: float, r0: float, r1: float, sides: int, col: Color, turn := Vector3.RIGHT) -> void:
	for i in sides:
		var a0 := turn.rotated(Vector3.UP, TAU * i / sides)
		var a1 := turn.rotated(Vector3.UP, TAU * (i + 1) / sides)
		quad(st, foot + a0 * r0, foot + a1 * r0, foot + a1 * r1 + Vector3.UP * h, foot + a0 * r1 + Vector3.UP * h, (a0 + a1).normalized(), col)


# An upright piece of wall in a wall mesh (building_wall.gdshader's contract; no window grid on it).
static func wall(st: SurfaceTool, a: Vector3, right: Vector3, out: Vector3, w: float, y0: float, y1: float, number: int, burn := 0.0) -> void:
	st.set_color(Color((y1 - y0) / 64.0, HouseStyle.green(number), burn, 1.0))
	st.set_normal(out)
	st.set_uv2(Vector2.ZERO)
	var u0 := fmod(absf(a.x + a.z), 50.0)
	var p := [[0.0, y0], [w, y0], [w, y1], [0.0, y1]]
	var flip := right.cross(Vector3.UP).dot(out) > 0.0
	for i: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		st.set_uv(Vector2(u0 + float(p[i][0]), float(p[i][1]) - y0))
		var v := a + right * float(p[i][0])
		st.add_vertex(Vector3(v.x, float(p[i][1]), v.z))
