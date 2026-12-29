# HousePen - D-224: draws in one house's own frame (x to the side, z to the street, y up from its ground) into its map cell's meshes:
#   trim    everything of wood, metal, stone and glass that is seen from afar      fine  the small things, one mesh per quarter of the
#   boards  planks and plywood                                                             cell, drawn only near (building_looks.json)
#   wall()  walls by material (shaders/building_wall.gdshader)      roof()  pitched roofs (house_roof.gdshader)      solid()  colliders
# Offline only. Depends on: trim_mesh.gd, HouseStyle.
extends RefCounted

const T := preload("res://tools/map_import/trim_mesh.gd")

var cell: Dictionary
var origin: Vector3
var r: Vector3      # local x
var o: Vector3      # local z
var trim: SurfaceTool
var fine: SurfaceTool
var boards: SurfaceTool
var cover: SurfaceTool   # open houses: what fills their openings while the inside is not there
var faces := PackedVector3Array()   # solid triangles of this house (walkable tops and walls)
var burn := 0.0
var wall_v0 := 0.0  # height above the house's ground where the wall shader's metres start
var centre: Vector2


func _init(the_cell: Dictionary, plan: Dictionary, ground: float, quarter: int) -> void:
	cell = the_cell
	origin = Vector3(plan.origin.x, ground, plan.origin.y)
	r = Vector3(plan.right.x, 0.0, plan.right.y)
	o = Vector3(plan.out.x, 0.0, plan.out.y)
	trim = cell.trim_st
	boards = cell.boards_st
	fine = cell.fine_st[quarter]
	cover = SurfaceTool.new()
	cover.begin(Mesh.PRIMITIVE_TRIANGLES)
	cover.set_uv(Vector2.ZERO)
	centre = plan.centre
	wall_v0 = float(plan.floor) - 0.65 if plan.type != "trailer" else -0.35


func at(x: float, y: float, z: float) -> Vector3:
	return origin + r * x + o * z + Vector3.UP * y


func at2(p: Vector2, y: float) -> Vector3:
	return origin + r * p.x + o * p.y + Vector3.UP * y


func dir(v: Vector2) -> Vector3:
	return r * v.x + o * v.y


func wall_st(look: String) -> SurfaceTool:
	if not cell.walls.has(look):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.walls[look] = st
	return cell.walls[look]


# An upright rectangle of wall. a = left end on the ground line (seen from outside), t0..t1 along it, y0..y1; top = the wall's full height.
func wall(look: String, number: int, a: Vector3, right: Vector3, out: Vector3, t0: float, t1: float, y0: float, y1: float, top: float, along := 0.0) -> void:
	if t1 - t0 < 0.005 or y1 - y0 < 0.005:
		return
	var st := wall_st(look)
	st.set_color(Color(maxf(top - wall_v0, 0.1) / 64.0, HouseStyle.green(number), burn, 1.0))
	st.set_normal(out)
	st.set_uv2(Vector2(-(t1 + 1.0), t0))
	var p := [[t0, y0], [t1, y0], [t1, y1], [t0, y1]]
	var ix := [0, 1, 2, 0, 2, 3]
	if right.cross(Vector3.UP).dot(out) > 0.0:
		ix = [0, 2, 1, 0, 3, 2]
	for i: int in ix:
		st.set_uv(Vector2(along + float(p[i][0]), float(p[i][1]) - wall_v0))
		var v := a + right * float(p[i][0])
		st.add_vertex(Vector3(v.x, origin.y + float(p[i][1]), v.z))


# A wall polygon that is not a rectangle (gables, cheeks): points = [Vector2(along, y)...] convex, in order.
func wall_shape(look: String, number: int, a: Vector3, right: Vector3, out: Vector3, points: Array, along := 0.0, raise := 0.0) -> void:
	var st := wall_st(look)
	st.set_color(Color(0.0, HouseStyle.green(number), burn, 1.0))
	st.set_normal(out)
	st.set_uv2(Vector2.ZERO)
	for k in range(1, points.size() - 1):
		var tri := [points[0], points[k], points[k + 1]]
		var v: Array = tri.map(func(p: Vector2) -> Vector3: return Vector3(a.x, origin.y, a.z) + right * p.x + Vector3.UP * p.y)
		var ix := [0, 1, 2] if (v[1] - v[0]).cross(v[2] - v[0]).dot(out) < 0.0 else [0, 2, 1]
		for i: int in ix:
			st.set_uv(Vector2(along + tri[i].x, tri[i].y - wall_v0 + raise))
			st.add_vertex(v[i])


# A piece of roof: high edge a, b, low edge c (below b), d (below a). solid = it holds you up.
func roof(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, solid := true, down := 0.0, along := 0.0) -> void:
	cell.pitched_used = true
	var st: SurfaceTool = cell.pitched_st
	var n := (b - a).cross(d - a).normalized()
	if n.length_squared() < 0.5:
		n = (c - a).cross(d - a).normalized()
	if n.y < 0.0:
		n = -n
	var u := (b - a).normalized() if a.distance_squared_to(b) > 0.01 else (c - d).normalized()
	var v := n.cross(u)
	if v.y > 0.0:
		v = -v
	st.set_color(col)
	st.set_normal(n)
	var p := [a, b, c, d]
	for t: Array in ([[0, 1, 2], [0, 2, 3]] if a.distance_squared_to(b) > 0.0001 else [[0, 2, 3]]):
		var ix := t if (p[t[1]] - p[t[0]]).cross(p[t[2]] - p[t[0]]).dot(n) < 0.0 else [t[0], t[2], t[1]]
		for i: int in ix:
			var q: Vector3 = p[i] - a
			st.set_uv(Vector2(along + q.dot(u), down + q.dot(v)))
			st.add_vertex(p[i])
			if solid:
				faces.append(p[i])


func solid(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	faces.append_array([a, b, c, a, c, d])


func solid_wall(a: Vector3, right: Vector3, t0: float, t1: float, y0: float, y1: float) -> void:
	var p := Vector3(a.x, origin.y, a.z)
	solid(p + right * t0 + Vector3.UP * y0, p + right * t1 + Vector3.UP * y0, p + right * t1 + Vector3.UP * y1, p + right * t0 + Vector3.UP * y1)


func solid_box(c: Vector3, right: Vector3, out: Vector3, half: Vector3) -> void:
	var a := right * half.x
	var u := Vector3.UP * half.y
	var f := out * half.z
	solid(c - a + u - f, c + a + u - f, c + a + u + f, c - a + u + f)
	solid(c - a - u + f, c + a - u + f, c + a + u + f, c - a + u + f)
	solid(c - a - u - f, c + a - u - f, c + a + u - f, c - a + u - f)
	solid(c + a - u - f, c + a - u + f, c + a + u + f, c + a + u - f)
	solid(c - a - u - f, c - a - u + f, c - a + u + f, c - a + u - f)
