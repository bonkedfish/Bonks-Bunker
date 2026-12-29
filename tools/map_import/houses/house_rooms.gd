# HouseRooms (tool side) - D-224: builds the inside of one open house from floor_plan.gd and room_furnish.gd:
#   shell()   floors, ceilings, inner walls with doorways and windows, casings, stairs, doors on their hinges, furniture: one mesh per material and storey, in a
#             scene of its own (world/generated/house_rooms/<id>.scn, loaded near the house by scripts/world/house_rooms.gd)
#   solids    colliders of walls, floors, stairs and furniture (they stay in the map cell)     walk  floor pieces for the walk map
#   note()    what the cell keeps of it: loot containers, light boxes, where it stands
# Space: X to the left seen from the street, Y up from the house's ground, Z to the street. Offline only.
# Depends on: floor_plan.gd, room_furnish.gd, house_furniture.gd, khs_mesh.gd, WornMaterials, prop catalog.
extends RefCounted

const FloorPlan := preload("res://tools/map_import/houses/floor_plan.gd")
const Furnish := preload("res://tools/map_import/houses/room_furnish.gd")
const Tiles := preload("res://tools/map_import/houses/walk_tiles.gd")
const Things := preload("res://tools/map_import/houses/house_furniture.gd")
const Mesh_ := preload("res://tools/landmarks/khs/khs_mesh.gd")
const DATA := "res://data/art/house_rooms.json"

static var data: Dictionary = {}
static var catalog: Dictionary = {}
static var mats: Dictionary = {}

var plan: Dictionary
var fp: FloorPlan
var fit: Furnish
var faces := PackedVector3Array()    # solid, in room space
var props: Array = []                # [path, Transform3D, shadows, visible_m]
var loot: Array = []                 # [{name, table, kind, size, at, yaw}]
var labels: Array = []               # [text, Transform3D]
var rng := RandomNumberGenerator.new()
var left_out: Array[int] = []        # rooms nothing leads to, whatever is moved (should be none)
var trim_c: Color
var wood_c: Color
var _m: Array = []                   # Mesh_ per storey


static func load_data() -> Dictionary:
	if data.is_empty():
		data = DataLoader.load_json(DATA)
		catalog = DataLoader.load_json("res://data/art/prop_catalog.json").models
	return data


# The shared materials, saved once beside the scenes so that every house uses the same ones.
static func materials(dir: String) -> Dictionary:
	if not mats.is_empty():
		return mats
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for id: String in load_data().materials:
		var d: Dictionary = data.materials[id]
		var m: Material
		if d.has("worn"):
			m = WornMaterials.make(str(d.worn), d, [0.0], 1.0)
			(m as ShaderMaterial).shader = load("res://shaders/worn_tint_cloth.gdshader" if bool(d.get("both", false)) else "res://shaders/worn_tint.gdshader")
		elif d.has("glass"):
			m = WornMaterials.make("glass", d, [0.0], 1.0)
		else:
			var s := StandardMaterial3D.new()
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = true
			s.roughness = float(d.get("rough", 0.8))
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = s
		ResourceSaver.save(m, "%s/%s.tres" % [dir, id], ResourceSaver.FLAG_CHANGE_PATH)
		mats[id] = m
	return mats


func _init(p: Dictionary, floor_plan: FloorPlan) -> void:
	plan = p
	fp = floor_plan
	load_data()
	rng.seed = int(p.seed) + 9
	trim_c = HouseStyle.pick(data.trim, rng.randf())
	wood_c = HouseStyle.pick(data.woods, rng.randf())
	fit = Furnish.new(plan, fp, data)
	_make_way()
	var storeys := 1
	for r: Dictionary in fp.rooms:
		storeys = maxi(storeys, int(r.level) + 1)
	for k in storeys:
		var m := Mesh_.new()
		_m.append(m)
	for i in fp.rooms.size():
		_shell(i)
	for g: Dictionary in fp.gaps:
		_gap(g)
	if not fp.stairs.is_empty():
		_stairs()
	for t: Dictionary in fit.things:
		_thing(t)
	_story()
	_litter()


# Furniture that shuts off a room goes: first what stands nearest to its doors.
func _make_way() -> void:
	for round in 12:
		var off := Tiles.cut_off(fp, fit.things)
		if off.is_empty():
			return
		var room: int = off[0]
		var best := INF
		var out := {}
		for g: Dictionary in fp.gaps:
			if int(g.a) != room and int(g.b) != room or g.kind in ["window", "picture", "bath", "garage"]:
				continue
			for t: Dictionary in fit.things:
				if (int(t.room) == int(g.a) or int(t.room) == int(g.b)) and float(t.h) > 0.3 and float(t.y) < 0.5 and not t.id in ["picture", "chair"]:
					var r: Rect2 = t.area
					var d := (g.at as Vector2).distance_to((g.at as Vector2).clamp(r.position, r.end)) + (1.5 if t.kind == "loot" or t.id == "counter" else 0.0)
					if d < best:
						best = d
						out = t
		if out.is_empty():
			left_out = off
			return
		fit.things.erase(out)
	left_out = Tiles.cut_off(fp, fit.things)


func _level_y(level: int) -> float:
	return float(plan.levels[level].y)


# Drawing at a place: y counts from the storey's floor (so that wear knows where the floor is), the mesh node stands at the floor.
func _at(level: int, at: Vector3, yaw := 0.0) -> Mesh_:
	var m: Mesh_ = _m[level]
	m.frame = Transform3D(Basis(Vector3.UP, yaw), at - Vector3.UP * _level_y(level))
	return m


func _solid(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	faces.append_array([a, b, c, a, c, d])


func _solid_box(at: Vector3, yaw: float, lo: Vector3, hi: Vector3) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), at)
	var p := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), hi, Vector3(lo.x, hi.y, hi.z)]
	for i in 8:
		p[i] = t * (p[i] as Vector3)
	for q: Array in [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		_solid(p[q[0]], p[q[1]], p[q[2]], p[q[3]])


func _shell(i: int) -> void:
	var room: Dictionary = fp.rooms[i]
	var r: Rect2 = room.rect
	var y := float(room.y)
	var h := float(room.h)
	var look: Dictionary = fit.looks[i]
	var m := _at(room.level, Vector3(0, y, 0))
	var hole := Rect2()
	if not fp.stairs.is_empty() and i == int(fp.stairs.top):
		hole = fp.stairs.rect
	m.col = _c(look.floor[1])
	for q: Rect2 in _cut(r.grow(0.0), hole):
		_flat(m, q, 0.0, str(look.floor[0]), false)
		_solid(Vector3(q.position.x, y, q.position.y), Vector3(q.end.x, y, q.position.y), Vector3(q.end.x, y, q.end.y), Vector3(q.position.x, y, q.end.y))
	var up := Rect2()
	if not fp.stairs.is_empty() and i == int(fp.stairs.room):
		up = fp.stairs.rect
	m.col = Color(0.72, 0.7, 0.64) if room.kind != "garage" else Color(0.55, 0.53, 0.48)
	for q: Rect2 in _cut(r, up):
		_flat(m, q, h, "ceiling", true)
		_solid(Vector3(q.position.x, y + h, q.position.y), Vector3(q.end.x, y + h, q.position.y), Vector3(q.end.x, y + h, q.end.y), Vector3(q.position.x, y + h, q.end.y))
	for s: Array in Furnish.sides(r):
		var holes := fit.openings(i, s)
		var a: Vector2 = s[0]
		var along: Vector2 = s[1]
		var long: float = s[3]
		var ts: Array[float] = [0.0, long]
		for o: Array in holes:
			ts.append(clampf(o[0], 0.0, long))
			ts.append(clampf(o[1], 0.0, long))
		ts.sort()
		for k in ts.size() - 1:
			if ts[k + 1] - ts[k] < 0.01:
				continue
			var mid := (ts[k] + ts[k + 1]) * 0.5
			var at := 0.0
			var over: Array = holes.filter(func(o: Array) -> bool: return mid > float(o[0]) and mid < float(o[1]))
			over.sort_custom(func(p: Array, q: Array) -> bool: return float(p[2]) < float(q[2]))
			for o: Array in over + [[0, 0, h, h]]:
				if float(o[2]) > at + 0.01:
					var p := a + along * ts[k]
					var q := a + along * ts[k + 1]
					m.col = _c(look.wall[1])
					m.quad(Vector3(p.x, at, p.y), Vector3(q.x, at, q.y), Vector3(q.x, o[2], q.y), Vector3(p.x, o[2], p.y), str(look.wall[0]))
					_solid(Vector3(p.x, y + at, p.y), Vector3(q.x, y + at, q.y), Vector3(q.x, y + float(o[2]), q.y), Vector3(p.x, y + float(o[2]), p.y))
					if at == 0.0 and room.kind != "garage" and float(o[2]) > 0.15:  # skirting board
						m.col = trim_c
						var n: Vector2 = s[2] * 0.014
						m.quad(Vector3(p.x + n.x, 0, p.y + n.y), Vector3(q.x + n.x, 0, q.y + n.y), Vector3(q.x + n.x, 0.1, q.y + n.y), Vector3(p.x + n.x, 0.1, p.y + n.y), "paint")
						m.quad(Vector3(p.x + n.x, 0.1, p.y + n.y), Vector3(q.x + n.x, 0.1, q.y + n.y), Vector3(q.x, 0.1, q.y), Vector3(p.x, 0.1, p.y), "paint")
				at = maxf(at, float(o[3]))


func _flat(m: Mesh_, q: Rect2, y: float, mat: String, down: bool) -> void:
	var a := Vector3(q.position.x, y, q.end.y)
	var b := Vector3(q.end.x, y, q.end.y)
	var c := Vector3(q.end.x, y, q.position.y)
	var d := Vector3(q.position.x, y, q.position.y)
	if down:
		m.quad(d, c, b, a, mat)
	else:
		m.quad(a, b, c, d, mat)


static func _cut(r: Rect2, hole: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var h := r.intersection(hole) if hole.size != Vector2.ZERO else Rect2()
	if h.get_area() < 0.01:
		out.append(r)
		return out
	for q: Rect2 in [Rect2(r.position.x, r.position.y, r.size.x, h.position.y - r.position.y), Rect2(r.position.x, h.end.y, r.size.x, r.end.y - h.end.y),
			Rect2(r.position.x, h.position.y, h.position.x - r.position.x, h.size.y), Rect2(h.end.x, h.position.y, r.end.x - h.end.x, h.size.y)]:
		if q.size.x > 0.01 and q.size.y > 0.01:
			out.append(q)
	return out


static func _c(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


# How far the faces of the two sides of an opening lie from its middle line: [toward -normal, toward +normal].
func _depths(g: Dictionary) -> Vector2:
	var n := Vector2(0, 1) if int(g.ax) == 0 else Vector2(1, 0)
	var lo := 0.0
	var hi := 0.0
	for i: int in [g.a, g.b]:
		if i < 0:
			continue
		var r: Rect2 = fp.rooms[i].rect
		var a := (r.position - (g.at as Vector2)).dot(n)
		var b := (r.end - (g.at as Vector2)).dot(n)
		if a > -0.3:
			hi = a
		else:
			lo = b
	return Vector2(lo, hi)


# An opening: lining through the wall, casing on both sides, then what is in it: a window, a door on its hinges, nothing.
func _gap(g: Dictionary) -> void:
	if g.kind == "garage":
		return  # the outside draws it closed
	var n := Vector2(0, 1) if int(g.ax) == 0 else Vector2(1, 0)
	var level := int(g.level)
	var yaw := atan2(n.x, n.y)
	var dp := _depths(g)
	var outer := int(g.b) < 0
	var y0 := float(g.y0)
	var h := float(g.y1) - y0
	var hw := float(g.w) * 0.5
	if outer and dp.x == 0.0 and dp.y == 0.0:
		return
	var m := _at(level, Vector3(g.at.x, y0, g.at.y), yaw)
	var glass: bool = g.kind in ["window", "picture", "bath"]
	m.col = trim_c
	# lining
	m.quad(Vector3(-hw, 0, dp.y), Vector3(-hw, 0, dp.x), Vector3(-hw, h, dp.x), Vector3(-hw, h, dp.y), "paint")
	m.quad(Vector3(hw, 0, dp.x), Vector3(hw, 0, dp.y), Vector3(hw, h, dp.y), Vector3(hw, h, dp.x), "paint")
	m.quad(Vector3(-hw, h, dp.x), Vector3(hw, h, dp.x), Vector3(hw, h, dp.y), Vector3(-hw, h, dp.y), "paint")
	if glass or y0 > 0.02:
		m.quad(Vector3(-hw, 0, dp.y), Vector3(hw, 0, dp.y), Vector3(hw, 0, dp.x), Vector3(-hw, 0, dp.x), "paint" if glass else str(fit.looks[g.a].floor[0]))
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(g.at.x, y0, g.at.y))
	if not glass:
		_solid(t * Vector3(-hw, 0, dp.x), t * Vector3(hw, 0, dp.x), t * Vector3(hw, 0, dp.y), t * Vector3(-hw, 0, dp.y))
		_solid(t * Vector3(-hw, 0, dp.x), t * Vector3(-hw, 0, dp.y), t * Vector3(-hw, h, dp.y), t * Vector3(-hw, h, dp.x))
		_solid(t * Vector3(hw, 0, dp.x), t * Vector3(hw, 0, dp.y), t * Vector3(hw, h, dp.y), t * Vector3(hw, h, dp.x))
	else:
		_solid(t * Vector3(-hw, 0, dp.x), t * Vector3(hw, 0, dp.x), t * Vector3(hw, 0, dp.y), t * Vector3(-hw, 0, dp.y))
	# casings
	for side: float in [-1.0, 1.0]:
		var z := dp.x if side < 0.0 else dp.y
		if z == 0.0:
			continue  # outside: house_build.gd
		var z1 := z + 0.016 * side
		var w := 0.075
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(minf(s * hw, s * (hw + w)), (0.0 if not glass else -0.02), minf(z, z1)), Vector3(maxf(s * hw, s * (hw + w)), h, maxf(z, z1)), "paint", false)
		m.box(Vector3(-hw - w - 0.01, h, minf(z, z1)), Vector3(hw + w + 0.01, h + w + 0.015, maxf(z, z1)), "paint")
		if glass:
			m.box(Vector3(-hw - w - 0.02, -0.03, minf(z, z + 0.05 * side)), Vector3(hw + w + 0.02, 0.0, maxf(z, z + 0.05 * side)), "paint")
	if glass:
		_sash(m, g, hw, h, dp)
	elif g.kind == "inner":
		if rng.randf() < 0.8:
			_leaf(level, g, dp, y0, h, wood_c if rng.randf() < 0.6 else trim_c)
	if g.get("step", false):  # two steps down into the garage
		var gz := dp.y if fp.rooms[g.b].rect.get_center().dot(n) > (g.at as Vector2).dot(n) else dp.x
		var sgn := signf(gz)
		var drop := y0 - float(fp.rooms[g.b].y)
		m.col = Color(0.5, 0.48, 0.44)
		m.box(Vector3(-hw - 0.05, -drop, minf(gz, gz + 0.3 * sgn)), Vector3(hw + 0.05, -drop * 0.5, maxf(gz, gz + 0.3 * sgn)), "concrete", false)
		var a := t * Vector3(-hw - 0.05, 0.0, gz)
		var b := t * Vector3(hw + 0.05, 0.0, gz)
		var c := t * Vector3(hw + 0.05, -drop, gz + 0.62 * sgn)
		var d := t * Vector3(-hw - 0.05, -drop, gz + 0.62 * sgn)
		_solid(a, b, c, d)


# Sash, bars and what is left of the panes. The state is the one the closed look of this window has from afar (house_build.gd).
func _sash(m: Mesh_, g: Dictionary, hw: float, h: float, dp: Vector2) -> void:
	var out := 1.0 if dp.x < 0.0 else -1.0   # outside is where the depth is 0
	var z := -0.055 * out
	m.col = [Color(0.6, 0.58, 0.52), Color(0.3, 0.22, 0.15), Color(0.62, 0.6, 0.55)][int(plan.seed) % 3]
	var f := 0.045
	m.box(Vector3(-hw, 0, z - 0.02), Vector3(-hw + f, h, z + 0.02), "paint")
	m.box(Vector3(hw - f, 0, z - 0.02), Vector3(hw, h, z + 0.02), "paint")
	m.box(Vector3(-hw + f, 0, z - 0.02), Vector3(hw - f, f, z + 0.02), "paint")
	m.box(Vector3(-hw + f, h - f, z - 0.02), Vector3(hw - f, h, z + 0.02), "paint")
	var bars := int(plan.bars) if g.kind == "window" else 3
	var panes: Array = [[-hw + f, f, hw - f, h - f]]
	if bars != 3:
		m.box(Vector3(-hw + f, h * 0.5 - 0.022, z - 0.025), Vector3(hw - f, h * 0.5 + 0.022, z + 0.025), "paint")
		panes = [[-hw + f, f, hw - f, h * 0.5 - 0.022], [-hw + f, h * 0.5 + 0.022, hw - f, h - f]]
		var many := (1 if bars == 0 else (2 if bars == 1 else 3)) * (2 if hw > 0.7 else 1)
		for k in range(1, many):
			var x := lerpf(-hw + f, hw - f, float(k) / many)
			m.box(Vector3(x - 0.011, f, z - 0.012), Vector3(x + 0.011, h - f, z + 0.012), "paint", false)
	elif hw > 0.6:
		m.box(Vector3(-0.022, f, z - 0.02), Vector3(0.022, h - f, z + 0.02), "paint", false)
		panes = [[-hw + f, f, -0.022, h - f], [0.022, f, hw - f, h - f]]
	var t := Transform3D(Basis(Vector3.UP, atan2(Vector2(0, 1).x if int(g.ax) == 0 else 1.0, 1.0 if int(g.ax) == 0 else 0.0)), Vector3(g.at.x, float(g.y0), g.at.y))
	for p: Array in panes:
		if rng.randf() < 0.42:  # broken: a few teeth along the frame, nothing to stop you or a shot
			m.col = Color(0.75, 0.8, 0.78)
			for k in 5:
				var x := lerpf(p[0], p[2], rng.randf())
				var up := rng.randf() < 0.65
				var y: float = p[1] if up else p[3]
				var l := rng.randf_range(0.05, 0.2) * (1.0 if up else -1.0)
				var a := Vector3(maxf(x - rng.randf_range(0.04, 0.1), p[0]), y, z)
				var b := Vector3(minf(x + rng.randf_range(0.04, 0.1), p[2]), y, z)
				m.quad(a, b, Vector3(x + 0.004, y + l, z), Vector3(x - 0.004, y + l, z), "glass")
			continue
		m.col = Color(0.75, 0.8, 0.78)
		m.quad(Vector3(p[0], p[1], z), Vector3(p[2], p[1], z), Vector3(p[2], p[3], z), Vector3(p[0], p[3], z), "glass")
		_solid(t * Vector3(p[0], p[1], z), t * Vector3(p[2], p[1], z), t * Vector3(p[2], p[3], z), t * Vector3(p[0], p[3], z))
	if g.kind != "bath" and rng.randf() < 0.55:  # curtains on a rod, some torn down
		var zi := (dp.x if dp.x < 0.0 else dp.y) - 0.06 * out
		m.col = Color(0.25, 0.2, 0.14)
		m.tube(PackedVector3Array([Vector3(-hw - 0.2, h + 0.12, zi), Vector3(hw + 0.2, h + 0.12, zi)]), 0.011, "steel")
		m.col = HouseStyle.pick([[0.5, 0.45, 0.36], [0.42, 0.22, 0.18], [0.3, 0.36, 0.36], [0.46, 0.4, 0.24], [0.54, 0.52, 0.48]], rng.randf())
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.2:
				continue
			var x0 := s * (hw + 0.17)
			var x1 := s * hw * rng.randf_range(0.35, 0.85)
			var low := -0.12 if rng.randf() < 0.7 else -float(g.y0) + _level_y(int(g.level)) + 0.05
			var folds := maxi(4, int(absf(x1 - x0) / 0.06))
			for k in folds:
				var a := lerpf(x0, x1, float(k) / folds)
				var b := lerpf(x0, x1, float(k + 1) / folds)
				var za := zi + (0.022 if k % 2 == 0 else -0.022)
				var zb := zi - (0.022 if k % 2 == 0 else -0.022)
				m.quad(Vector3(a, low, za), Vector3(b, low, zb), Vector3(b, h + 0.11, zb), Vector3(a, h + 0.11, za), "paper")


# A door leaf standing open in its frame, back against the wall or half way; you can walk past it (no collider).
func _leaf(level: int, g: Dictionary, dp: Vector2, y0: float, h: float, c: Color) -> void:
	var room: int = g.b if rng.randf() < 0.75 and fp.rooms[g.b].kind != "hall" else g.a
	var n := Vector2(0, 1) if int(g.ax) == 0 else Vector2(1, 0)
	var side := 1.0 if ((fp.rooms[room].rect as Rect2).get_center() - (g.at as Vector2)).dot(n) > 0.0 else -1.0
	var hw := float(g.w) * 0.5
	var across := Vector2(1, 0) if int(g.ax) == 0 else Vector2(0, -1)   # local x of the opening
	var r: Rect2 = fp.rooms[room].rect
	var free_plus := absf((r.end if across.x + across.y > 0.0 else r.position).dot(across.abs()) - (g.at as Vector2).dot(across.abs()))
	var free_minus := absf((r.position if across.x + across.y > 0.0 else r.end).dot(across.abs()) - (g.at as Vector2).dot(across.abs()))
	var hinge := 1.0 if free_plus > free_minus else -1.0   # it opens toward the longer wall
	var open := deg_to_rad(rng.randf_range(84.0, 104.0) if maxf(free_plus, free_minus) > hw * 3.0 + 0.1 else rng.randf_range(80.0, 88.0))
	var m := _at(level, Vector3(g.at.x, y0, g.at.y), atan2(n.x, n.y))
	var z := (dp.y if side > 0.0 else dp.x) + 0.012 * side
	# closed, the leaf reaches from the hinge to the other jamb along -hinge x; it turns into the room
	m.frame = m.frame * Transform3D(Basis(Vector3.UP, open * side * hinge), Vector3(hinge * hw, 0.0, z))
	leaf_mesh(m, -hinge, hw * 2.0 - 0.02, h - 0.015, c)


# One panelled leaf from x = 0 (hinge) to way * w, 4 cm thick, with stiles, two fields, knobs and hinges.
static func leaf_mesh(m: Mesh_, way: float, w: float, h: float, c: Color) -> void:
	var b := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: String) -> void:
		m.box(Vector3(minf(x0 * way, x1 * way), y0, z0), Vector3(maxf(x0 * way, x1 * way), y1, z1), mat)
	m.col = c
	b.call(0.0, 0.11, 0.01, h, -0.02, 0.02, "paint")
	b.call(w - 0.11, w, 0.01, h, -0.02, 0.02, "paint")
	for q: Array in [[0.01, 0.22], [0.88, 1.02], [h - 0.13, h]]:
		b.call(0.11, w - 0.11, q[0], q[1], -0.02, 0.02, "paint")
	m.col = c.darkened(0.06)
	for q: Array in [[0.22, 0.88], [1.02, h - 0.13]]:
		b.call(0.11, w - 0.11, q[0], q[1], -0.009, 0.009, "paint")
		m.col = c.lightened(0.04)
		b.call(0.17, w - 0.17, float(q[0]) + 0.06, float(q[1]) - 0.06, -0.015, 0.015, "paint")
	m.col = Color(0.5, 0.42, 0.28)
	for s: float in [-1.0, 1.0]:
		b.call(w - 0.085, w - 0.035, 0.93, 0.98, minf(s * 0.02, s * 0.07), maxf(s * 0.02, s * 0.07), "steel")
	for y: float in [0.2, h * 0.5, h - 0.25]:
		b.call(-0.012, 0.012, y, y + 0.09, -0.026, 0.026, "steel")


func _stairs() -> void:
	var s: Dictionary = fp.stairs
	var r: Rect2 = s.rect
	var y0 := float(s.y0)
	var y1 := float(s.y1)
	var n := 16
	var rise := (y1 - y0) / n
	var tread := r.size.y / n
	var m := _at(0, Vector3(r.position.x, y0, r.position.y))
	var w := r.size.x
	var inner := 1.0 if float(s.side) > 0.0 else 0.0   # which x is the open side: 0 = low x
	for k in n:
		m.col = wood_c.lerp(Color(0.5, 0.45, 0.36), 0.2)
		m.box(Vector3(0.0, rise * (k + 1) - 0.035, tread * k - 0.02), Vector3(w, rise * (k + 1), tread * (k + 1)), "strip")
		m.col = trim_c
		m.quad(Vector3(w, rise * k, tread * k), Vector3(0, rise * k, tread * k), Vector3(0, rise * (k + 1) - 0.03, tread * k), Vector3(w, rise * (k + 1) - 0.03, tread * k), "paint")
		# closed below on the open side
		var x := 0.0 if inner == 1.0 else w
		var a := Vector3(x, 0, tread * k)
		var b := Vector3(x, 0, tread * (k + 1))
		var top := Vector3.UP * rise * (k + 1)
		if inner == 1.0:
			m.quad(a, b, b + top, a + top, "plaster")
		else:
			m.quad(b, a, a + top, b + top, "plaster")
		if k % 2 == 0:
			m.col = trim_c
			m.tbox(Vector3(absf(x - 0.04), rise * (k + 1) + 0.42, tread * (k + 0.5)), Vector3(0.03, 0.84, 0.03), "paint")
	var rail := 0.04 if inner == 1.0 else w - 0.04
	m.col = wood_c
	m.tube(PackedVector3Array([Vector3(rail, rise + 0.86, 0.0), Vector3(rail, y1 - y0 + 0.86, r.size.y)]), 0.028, "wood")
	# the well upstairs: a rail round its open sides
	var u := _at(1, Vector3(r.position.x, y1, r.position.y))
	u.col = trim_c
	for k in 13:
		u.tbox(Vector3(rail, 0.44, r.size.y * k / 12.0), Vector3(0.03, 0.88, 0.03), "paint")
	for k in 4:
		u.tbox(Vector3(w * (k + 0.5) / 4.0, 0.44, 0.02), Vector3(0.03, 0.88, 0.03), "paint")
	u.col = wood_c
	u.box(Vector3(rail - 0.03, 0.86, 0.0), Vector3(rail + 0.03, 0.91, r.size.y), "wood")
	u.box(Vector3(0.0, 0.86, -0.01), Vector3(w, 0.91, 0.05), "wood")
	u.col = Color(0.62, 0.6, 0.54)   # the floor's edge in the well
	var hz := y1 - (float(plan.levels[0].y) + float(plan.levels[0].h))
	var edge := 0.0 if inner == 1.0 else w
	u.box(Vector3(minf(edge, edge + (0.03 if inner == 1.0 else -0.03)), -hz, 0.0), Vector3(maxf(edge, edge + (0.03 if inner == 1.0 else -0.03)), 0.0, r.size.y), "plaster")
	u.box(Vector3(0.0, -hz, -0.01), Vector3(w, 0.0, 0.02), "plaster")
	var a := Vector3(r.position.x, y0, r.position.y - 0.02)
	var b := Vector3(r.end.x, y0, r.position.y - 0.02)
	var up := Vector3(0, y1 - y0, r.size.y + 0.02)
	_solid(a, b, b + up, a + up)
	var open_x := r.position.x if inner == 1.0 else r.end.x
	_solid(Vector3(open_x, y0, r.position.y), Vector3(open_x, y0, r.end.y), Vector3(open_x, y1, r.end.y), Vector3(open_x, y0, r.position.y))
	_solid(Vector3(open_x, y1, r.position.y), Vector3(open_x, y1, r.end.y), Vector3(open_x, y1 + 0.9, r.end.y), Vector3(open_x, y1 + 0.9, r.position.y))
	_solid(Vector3(r.position.x, y1, r.position.y), Vector3(r.end.x, y1, r.position.y), Vector3(r.end.x, y1 + 0.9, r.position.y), Vector3(r.position.x, y1 + 0.9, r.position.y))


func _thing(t: Dictionary) -> void:
	var room: Dictionary = fp.rooms[t.room]
	var y := float(room.y)
	var at := Vector3(t.at.x, y + float(t.y), t.at.y)
	var w := float(t.w)
	var level := int(room.level)
	if t.kind == "loot":
		var c := at + Basis(Vector3.UP, t.yaw) * Vector3(0, 0, float(t.d) * 0.5 + 0.01)
		loot.append({"name": t.name, "table": t.table, "kind": t.look, "size": Vector3(w, t.h, t.d), "at": c, "yaw": t.yaw})
		if float(t.y) == 0.0:
			_solid_box(at, t.yaw, Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, t.h, t.d))
		if t.name == "Fridge" and rng.randf() < 0.7:
			labels.append([str(data.fridge_notes[rng.randi() % data.fridge_notes.size()]), Transform3D(Basis(Vector3.UP, t.yaw) * Basis(Vector3.BACK, 0.06), at + Basis(Vector3.UP, t.yaw) * Vector3(-0.05, 1.32, float(t.d) + 0.035))])
		return
	var tint := RandomNumberGenerator.new()
	tint.seed = int(t.pick)
	if t.kind == "mesh":
		var m := _at(level, at, t.yaw)
		var enamel: Color = HouseStyle.pick([[0.72, 0.71, 0.66], [0.72, 0.71, 0.66], [0.6, 0.66, 0.58], [0.7, 0.56, 0.52]], rng.randf())
		match str(t.id):
			"rug": Things.rug(m, w, t.d, HouseStyle.pick([[0.42, 0.16, 0.12], [0.18, 0.24, 0.32], [0.3, 0.28, 0.16], [0.45, 0.35, 0.22]], tint.randf()), tint)
			"tub":
				Things.tub(m, w, enamel)
				if tint.randf() < 0.7:
					Things.shower_curtain(m, w, HouseStyle.pick([[0.62, 0.6, 0.52], [0.4, 0.55, 0.56], [0.62, 0.5, 0.42]], tint.randf()), tint)
			"toilet": Things.toilet(m, enamel, tint)
			"basin": Things.basin(m, enamel, trim_c)
			"bed": Things.bed(m, w, wood_c, HouseStyle.pick([[0.6, 0.57, 0.48], [0.5, 0.52, 0.54], [0.62, 0.55, 0.5]], tint.randf()), HouseStyle.pick([[0.3, 0.2, 0.16], [0.22, 0.28, 0.36], [0.36, 0.34, 0.2], [0.42, 0.24, 0.26], [0.26, 0.34, 0.28]], tint.randf()), tint)
			"counter": Things.counter(m, w, trim_c if tint.randf() < 0.5 else wood_c.lightened(0.05), HouseStyle.pick([[0.5, 0.46, 0.38], [0.36, 0.38, 0.34], [0.55, 0.42, 0.3], [0.6, 0.58, 0.52]], tint.randf()), t.sink, t.uppers, tint)
			"workbench": Things.workbench(m, w, tint)
			"washer": Things.washer(m, false)
			"dryer": Things.washer(m, true)
			"floor_lamp": Things.floor_lamp(m, Color(0.6, 0.54, 0.4), 0.0)
			"tyres": Things.tyres(m, 2 + tint.randi() % 3, tint)
			"bin": Things.bin(m, Color(0.3, 0.32, 0.3))
		_on_top(t, at, 0.885 if t.id == "counter" else (0.9 if t.id == "workbench" else 0.92), w * 0.5 - 0.3, 0.06)
		if float(t.h) > 0.3:
			_solid_box(at, t.yaw, Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, t.h if t.id != "bed" else 0.5, t.d))
		return
	if t.id == "tv":
		Things.tv_bench(_at(level, at, t.yaw), w, wood_c)
		_model("tv_set", at + Vector3.UP * 0.5, t.yaw + tint.randf_range(-0.2, 0.2), 0.62, 0.44, 0.5, t.pick, 0.04)
		_solid_box(at, t.yaw, Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0.5, t.d))
		return
	if t.id == "picture":
		_model("picture", at, t.yaw, w, 0.05, t.h, t.pick, 0.012, float(t.tilt))
		return
	if t.get("fallen", false):
		var c := at + Basis(Vector3.UP, t.yaw) * Vector3(0, 0.22, 0.26)
		_model("chair", c, t.yaw, w, t.d, t.h, t.pick, 0.0, 0.0, Basis(Vector3.RIGHT, PI * 0.5))
		return
	var top := _model(t.id, at, t.yaw, w, t.d, t.h, t.pick)
	_on_top(t, at, top, w * 0.3, float(t.d) * 0.15)
	if t.id != "chair" and t.id != "bike":
		_solid_box(at, t.yaw, Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, minf(t.h, 2.0), t.d))


# A catalogue model filling w x d x h, its back at the place, scaled as a whole. lie = turned over.
func _model(role: String, at: Vector3, yaw: float, w: float, d: float, h: float, pick: int, off := 0.0, roll := 0.0, lie := Basis()) -> float:
	var list: Array = data.models[role]
	var e: Array = list[absi(pick) % list.size()]
	return _place(str(e[0]), at, yaw + deg_to_rad(float(e[1])), Vector3(w, h, d), off, roll, lie)


func _place(id: String, at: Vector3, yaw: float, fill: Vector3, off := 0.0, roll := 0.0, lie := Basis()) -> float:
	if id.begins_with("own_"):   # drawn, not a model
		var level := 1 if _m.size() > 1 and at.y > _level_y(1) - 0.3 else 0
		return Things.small(_at(level, at, yaw), id, rng)
	var c: Dictionary = catalog.get(id, {})
	if c.is_empty():
		push_warning("house rooms: no model %s" % id)
		return 0.0
	var s: Array = c.size
	var k := minf(minf(fill.x / float(s[0]), fill.y / maxf(float(s[1]), 0.02)), fill.z / maxf(float(s[2]), 0.02)) if fill != Vector3.ZERO else 1.0
	k = clampf(k, 0.7, 1.3) if fill != Vector3.ZERO else 1.0
	var mid := Vector3(c.centre[0], c.centre[1], c.centre[2]) * k
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * lie
	var deep := float(s[2]) * k
	var o := at + Basis(Vector3.UP, yaw) * Vector3(0, 0, off + deep * 0.5) - b * mid if lie == Basis() else at - b * (mid + Vector3.UP * float(s[1]) * k * 0.5)
	props.append([str(c.path), Transform3D(b.scaled(Vector3.ONE * k * float(c.get("base", 1.0))), o), maxf(float(s[0]), float(s[1])) * k > 0.6, 26.0 if maxf(float(s[0]), float(s[1])) > 0.5 else 14.0])
	return float(s[1]) * k


# Small things left on a worktop, a table, a nightstand. y = its top, x and z = the free half widths round the middle of it.
func _on_top(t: Dictionary, at: Vector3, y: float, x: float, z: float) -> void:
	if not data.on_top.has(t.id) or y < 0.2:
		return
	var set: Array = data.on_top[t.id]
	var had: Array[float] = []
	for k in rng.randi_range(0, int(set[0])):
		var px := rng.randf_range(-x, x)
		if had.any(func(q: float) -> bool: return absf(q - px) < 0.4) or (t.has("sink") and absf(px - float(t.sink)) < 0.55):
			continue
		had.append(px)
		var id: String = set[1][rng.randi() % set[1].size()]
		var deep := float(Things.OWN[id][2] if Things.OWN.has(id) else catalog[id].size[2])
		_place(id, at + Basis(Vector3.UP, t.yaw) * Vector3(px, y, float(t.d) * 0.5 - deep * 0.5 + rng.randf_range(-z, z)), float(t.yaw), Vector3.ZERO)


func _story() -> void:
	if fit.story.is_empty():
		return
	var s: Dictionary = fit.story.def
	var room: Dictionary = fp.rooms[fit.story.room]
	var c := Vector3(fit.story.at.x, float(room.y), fit.story.at.y)
	var b := Basis(Vector3.UP, float(fit.story.yaw))
	if s.has("bedroll"):
		Things.bedroll(_at(room.level, c + b * Vector3(-0.55, 0, -0.95), fit.story.yaw), Color(0.24, 0.28, 0.2))
	if s.has("blood"):
		var m := _at(room.level, c, fit.story.yaw)
		m.col = Color(0.11, 0.025, 0.02)
		var last := Vector3(0.55, 0.006, 0.0)
		for k in 14:
			var a := TAU * (k + 1) / 14.0
			var r := 0.3 + 0.28 * rng.randf()
			var p := Vector3(cos(a) * r * 1.3, 0.006, -sin(a) * r)
			m.quad(Vector3(0, 0.006, 0), last, p, Vector3(0, 0.006, 0.0001), "dark")
			last = p
	for p: Array in s.props:
		var q := c + b * Vector3(p[1], float(p[4]) if p.size() > 4 else 0.0, p[2])
		_place(p[0], q, float(fit.story.yaw) + deg_to_rad(float(p[3])), Vector3.ZERO)
	# the note, on the nearest wall
	var r: Rect2 = room.rect
	var best := INF
	var at := Transform3D()
	for w: Array in Furnish.sides(r):
		var holes := fit.openings(fit.story.room, w)
		for k in 12:
			var t: float = lerpf(0.4, w[3] - 0.4, k / 11.0)
			if holes.any(func(o: Array) -> bool: return t > float(o[0]) - 0.35 and t < float(o[1]) + 0.35):
				continue
			var p: Vector2 = (w[0] as Vector2) + (w[1] as Vector2) * t
			var d := p.distance_to(fit.story.at)
			var hidden: bool = fit.things.any(func(q: Dictionary) -> bool: return int(q.room) == int(fit.story.room) and (float(q.h) > 1.1 or float(q.y) > 0.5) and (q.area as Rect2).grow(0.3).has_point(p + (w[2] as Vector2) * 0.1))
			if d < best and not hidden:
				best = d
				at = Transform3D(Basis(Vector3.UP, atan2((w[2] as Vector2).x, (w[2] as Vector2).y)) * Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1)), Vector3(p.x, float(room.y) + 1.5, p.y) + Vector3((w[2] as Vector2).x, 0, (w[2] as Vector2).y) * 0.02)
	if best < INF:
		labels.append([str(s.note), at])


# Papers, plaster and shards on the floors.
func _litter() -> void:
	for i in fp.rooms.size():
		var room: Dictionary = fp.rooms[i]
		var r: Rect2 = (room.rect as Rect2).grow(-0.15)
		var m := _at(room.level, Vector3(0, float(room.y), 0))
		var n := int(r.get_area() * rng.randf_range(0.25, 0.9))
		for k in n:
			var p := r.position + Vector2(rng.randf(), rng.randf()) * r.size
			if not fp.stairs.is_empty() and (fp.stairs.rect as Rect2).grow(0.1).has_point(p):
				continue
			var a := rng.randf() * TAU
			var x := Vector3(cos(a), 0, sin(a))
			var z := Vector3(-sin(a), 0, cos(a))
			var c := Vector3(p.x, 0.008 + 0.0004 * (k % 8), p.y)
			if rng.randf() < 0.55:
				m.col = Color(0.56, 0.54, 0.47).darkened(rng.randf() * 0.35)
				var w := rng.randf_range(0.08, 0.15)
				var h := w * 1.35
				var lift := Vector3.UP * rng.randf_range(0.0, 0.03)
				m.quad(c - x * w + z * h, c + x * w + z * h + lift, c + x * w - z * h, c - x * w - z * h + lift * 0.4, "paper")
			else:
				m.col = Color(0.5, 0.47, 0.4).darkened(rng.randf() * 0.5)
				var s := rng.randf_range(0.02, 0.06)
				m.tbox(c + Vector3.UP * s * 0.4, Vector3(s * 2.2, s * 0.8, s * 1.4), "plaster", a, rng.randf() * 0.4)


# The scene with everything that is only drawn. Returns its triangle count.
func shell(path: String, dir: String) -> int:
	var root := Node3D.new()
	root.name = "Rooms"
	var tris := 0
	for k in _m.size():
		var holder := Node3D.new()
		holder.name = "Storey%d" % k
		holder.position.y = _level_y(k)
		root.add_child(holder)
		var m: Mesh_ = _m[k]
		var all := materials(dir + "/materials")
		var ids := m.sts.keys()
		ids.sort()
		for id: String in ids:
			var st: SurfaceTool = m.sts[id]
			st.index()
			var mi := MeshInstance3D.new()
			mi.name = "Mesh_" + id
			mi.mesh = st.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)   # half the size, 0.3 mm over a house
			mi.material_override = all[id]
			mi.visibility_range_end = 30.0 if id in ["paper", "rug", "dark"] else 60.0
			if id in ["glass", "carpet", "paper", "rug", "lino", "strip", "tile", "steel"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mi)
		tris += m.tris
	var stream := PropStream.new()
	stream.name = "Props"
	stream.props = props
	root.add_child(stream)
	for l: Array in labels:
		var note := Label3D.new()
		note.text = l[0]
		note.font = SignMaker.font("marker")
		note.font_size = 40
		note.pixel_size = 0.0011
		note.outline_size = 0
		note.modulate = Color(0.12, 0.1, 0.09)
		note.shaded = true
		note.double_sided = false
		note.width = 330.0
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.visibility_range_end = 12.0
		note.transform = (l[1] as Transform3D).translated_local(Vector3(0, 0, 0.004))
		root.add_child(note)
		var sheet := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 0.3)
		sheet.mesh = q
		sheet.material_override = _sheet()
		sheet.visibility_range_end = 25.0
		sheet.transform = l[1]
		root.add_child(sheet)
	for n in root.find_children("*", "", true, false):
		n.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	root.free()
	return tris


static var _paper: StandardMaterial3D

static func _sheet() -> Material:
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_color = Color(0.62, 0.58, 0.45)
		_paper.roughness = 1.0
	return _paper


# [kind, box (in room space), daylight 0..1 by the size of its windows] of every room.
func boxes() -> Array:
	var out: Array = []
	for i in fp.rooms.size():
		var r: Dictionary = fp.rooms[i]
		var q: Rect2 = r.rect
		var glass := 0.0
		for g: Dictionary in fp.gaps:
			if int(g.a) == i and int(g.b) < 0 and not g.shut and g.kind != "garage":
				glass += float(g.w) * (float(g.y1) - float(g.y0))
			elif (int(g.a) == i or int(g.b) == i) and g.kind == "arch":
				glass += 0.9   # light from the next room
		out.append([r.kind, AABB(Vector3(q.position.x, r.y, q.position.y), Vector3(q.size.x, r.h, q.size.y)), clampf(glass / maxf(q.get_area(), 4.0) * 5.0, 0.0, 1.0)])
	return out
