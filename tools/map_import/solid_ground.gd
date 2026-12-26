# SolidGround - D-214: makes a finished map cell solid exactly where it is drawn. Used by build_cells.gd (every new cell,
# just before it is saved) and solidify_cells.gd (the cells that exist already), so both give the same result.
# Before: only the bare 4 m terrain had a collider; roads (6-10 cm), sidewalks (10 cm), curbs (21-25 cm) and painted
# surfaces (3-11 cm) were drawn over it, so feet sank in; and the drawn ground dips 22 cm in 4 m wide steps round all
# paving (D-134), so feet hung over the grass there. What apply() does to a cell:
#   1. Terrain/Mesh: back at its true height everywhere and cut out exactly under roads / curbs / sidewalks / paths
#      (nothing left that could show through them, D-134), with earth banked up against the outer edges. Indexed: smaller.
#   2. body "Paving" (new, layer 1): every road, slab, curb, painted surface and corner ramp as it is drawn, with a ramp at
#      every edge (`run` metres per metre of height) because a CharacterBody3D can't step up: curbs, slab ends, crossings.
#      Zombie spawn markers that ended up inside a curb are lifted out.
#   3. body "Terrain": a height map (a 30th of the old triangle collider's cost) + triangles where that can't be used
#      (shores, landmark holes, spots where the ground stands higher than the road over it) + the earth banks. Grass
#      (GrassField) still finds only this body under it, never "Paving".
# Tuning: data/art/streets.json "solid". Offline only. Depends on: ground_tris.gd.
extends RefCounted

const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const VERSION := 1
const META := "solid_ground"
const MM := 1000.0         # vertices closer than 1 mm are one
const COVER := 0.012       # m, an edge whose outside is at most this much lower needs no ramp
const REACH := 14.0        # m, how far a neighbour cell's paving can hang over the border

var _run := 3.0
var _paint_run := 10.0
var _max_run := 1.2
var _bank_drop := 0.015
var _look: GroundTris       # what is drawn: paving of this cell and its neighbours, and the true ground
var _pav: GroundTris        # the same without the ground
var _cut := {}              # Vector2i (4 m) -> Array of [polygon, Rect2] that the ground is cut by
var stats := {}
var wanted := Callable()    # optional (edge a, edge b, foot a, foot b) -> bool: which ramps _ramps() makes


# Changes the cell in place. rect / step: the cell on the map and its terrain grid; around: GroundTris.paving() of
# the cells next to it. False when the cell was done before or has no terrain.
func apply(cell: Node3D, rect: Rect2, step: float, around: Array, tuning: Dictionary) -> bool:
	var terrain := cell.get_node_or_null("Terrain") as StaticBody3D
	var mi := cell.get_node_or_null("Terrain/Mesh") as MeshInstance3D
	if cell.has_meta(META) or terrain == null or mi == null:
		return false
	_run = float(tuning.run)
	_paint_run = float(tuning.paint_run)
	_max_run = float(tuning.max_run_m)
	_bank_drop = float(tuning.bank_drop_m)
	var land := _faces(terrain)
	var heights := {}  # true height of every ground vertex, from the colliders (the drawn mesh was sunk)
	for v in land:
		heights[_key(v)] = v.y
	for v in _faces(cell.get_node_or_null("WaterBed")):
		heights[_key(v)] = v.y
	var own := GroundTris.paving(cell)
	_look = GroundTris.new()
	_pav = GroundTris.new()
	_cut.clear()
	_add_paving(own, Rect2())
	for p: Dictionary in around:
		_add_paving(p, rect.grow(REACH))
	_look.add(land, "terrain")

	var ground := _cut_ground(mi.mesh, heights, land, rect, step)
	var ramps := _ramps(own)
	_commit_mesh(mi, ground, ramps.drawn)
	_commit_terrain(terrain, ground, ramps.bank, heights, rect, step)
	var solid := PackedVector3Array()
	for kind: String in own:
		solid.append_array(own[kind])
	solid.append_array(ramps.hard)
	if not solid.is_empty():
		var body := StaticBody3D.new()
		body.name = "Paving"
		cell.add_child(body)
		cell.move_child(body, terrain.get_index() + 1)
		_add_shape(body, "Shape", _trimesh(solid, rect)).position = _middle(rect)
	stats.paving_tris = solid.size() / 3
	_lift_spawns(cell)
	cell.set_meta(META, VERSION)
	return true


# Zombie spawn markers stand 10 cm over the bare ground: where a curb or sidewalk crosses there, that is inside it now.
func _lift_spawns(cell: Node) -> void:
	var holder := cell.get_node_or_null("ZombieSpawns")
	if holder == null:
		return
	for m: Node3D in holder.get_children():
		var top := _look.top(m.position.x, m.position.z, m.position.y + 0.4)
		if top[1] >= 0:
			m.position.y = maxf(m.position.y, top[0] + 0.03)


# For _ramps() alone, on surfaces that are no map cell's (landmark_floors.gd): look knows what lies round the edges.
func set_up(look: GroundTris, tuning: Dictionary) -> void:
	_look = look
	_pav = look
	_run = float(tuning.run)
	_paint_run = float(tuning.paint_run)
	_max_run = float(tuning.max_run_m)


func _add_paving(p: Dictionary, only: Rect2) -> void:
	for kind: String in p:
		var v: PackedVector3Array = p[kind]
		if only.has_area():
			var part := PackedVector3Array()
			for i in range(0, v.size(), 3):
				if only.has_point(Vector2(v[i].x, v[i].z)) or only.has_point(Vector2(v[i + 1].x, v[i + 1].z)):
					part.append_array([v[i], v[i + 1], v[i + 2]])
			v = part
		_look.add(v, kind)
		_pav.add(v, kind)
		if kind != "paint" and kind != "curb_ramp":  # paint lies on the ground's own planes and fades into it
			_add_cutters(v)


# --- 1. the drawn ground -------------------------------------------------------------------------------------------

# The paving as polygons, two triangles that belong together (a strip piece) joined into one.
func _add_cutters(v: PackedVector3Array) -> void:
	var i := 0
	while i < v.size():
		var a := [_xz(v[i]), _xz(v[i + 1]), _xz(v[i + 2])]
		i += 3
		if i < v.size():
			var b := [_xz(v[i]), _xz(v[i + 1]), _xz(v[i + 2])]
			var joined := _join(a, b)
			if not joined.is_empty():
				a = joined
				i += 3
		var poly := PackedVector2Array(a)
		var r := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			r = r.expand(p)
		for gz in range(floori(r.position.y / 4.0), floori(r.end.y / 4.0) + 1):
			for gx in range(floori(r.position.x / 4.0), floori(r.end.x / 4.0) + 1):
				var k := Vector2i(gx, gz)
				if not _cut.has(k):
					_cut[k] = []
				_cut[k].append([poly, r])


static func _join(a: Array, b: Array) -> Array:
	var loose := -1
	var shared := 0
	for k in 3:
		if a.has(b[k]):
			shared += 1
		else:
			loose = k
	if shared != 2:
		return []
	for k in 3:  # the edge of a that b hangs on: put b's own corner between its ends
		if b.has(a[k]) and b.has(a[(k + 1) % 3]):
			var out := a.duplicate()
			out.insert(k + 1, b[loose])
			return out
	return []


# {verts: [[Vector3, normal, colour], ...], index: PackedInt32Array, quads: {Vector2i: PackedInt32Array of index
# positions, null = water}, full: {Vector2i: m2 of ground before the cut}, poke: {Vector2i: true}}: the ground at its true height, cut round the paving.
func _cut_ground(mesh: Mesh, heights: Dictionary, land: PackedVector3Array, rect: Rect2, step: float) -> Dictionary:
	var arr := mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var is_land := {}
	for i in range(0, land.size(), 3):
		is_land[_key((land[i] + land[i + 1] + land[i + 2]) / 3.0)] = true
	var g := {"verts": [], "index": PackedInt32Array(), "quads": {}, "full": {}, "poke": {}, "seen": {}}
	for i in range(0, pos.size(), 3):
		var tri: Array = []
		for k in 3:
			var v := pos[i + k]
			tri.append([Vector3(v.x, heights.get(_key(v), v.y), v.z), nrm[i + k], col[i + k]])
		var mid: Vector3 = (tri[0][0] + tri[1][0] + tri[2][0]) / 3.0
		var quad := Vector2i(floori((mid.x - rect.position.x) / step), floori((mid.z - rect.position.y) / step))
		var here := is_land.has(_key(mid))
		var flat := PackedVector2Array([_xz(tri[0][0]), _xz(tri[1][0]), _xz(tri[2][0])])
		var cutters: Array = _cutters_near(flat) if here else []
		if not g.quads.has(quad):
			g.quads[quad] = PackedInt32Array() if here else null
		g.full[quad] = float(g.full.get(quad, 0.0)) + absf((flat[1] - flat[0]).cross(flat[2] - flat[0])) * 0.5
		if cutters.is_empty():
			_emit(g, quad, [tri[0], tri[1], tri[2]])
			continue
		if _pokes(tri):
			g.poke[quad] = true
		for piece: PackedVector2Array in _clip([flat], cutters, 0):
			var idx := Geometry2D.triangulate_polygon(piece)
			for k in range(0, idx.size(), 3):
				var out: Array = []
				for j in 3:
					out.append(_blend(tri, piece[idx[k + j]]))
				if ((out[1][0] as Vector3) - (out[0][0] as Vector3)).cross((out[2][0] as Vector3) - (out[0][0] as Vector3)).y > 0.0:
					out.reverse()
				_emit(g, quad, out)
	return g


func _cutters_near(flat: PackedVector2Array) -> Array:
	var r := Rect2(flat[0], Vector2.ZERO).expand(flat[1]).expand(flat[2])
	var out: Array = []
	var seen := {}
	for gz in range(floori(r.position.y / 4.0), floori((r.end.y - 0.001) / 4.0) + 1):
		for gx in range(floori(r.position.x / 4.0), floori((r.end.x - 0.001) / 4.0) + 1):
			for e: Array in _cut.get(Vector2i(gx, gz), []):
				if (e[1] as Rect2).intersects(r) and not seen.has(e[0]):
					seen[e[0]] = true
					out.append(e[0])
	return out


# The pieces with every cutter taken out. A cutter wholly inside a piece would leave a hole: that piece is halved first.
func _clip(pieces: Array, cutters: Array, depth: int) -> Array:
	for c: PackedVector2Array in cutters:
		var next: Array = []
		for p: PackedVector2Array in pieces:
			var res := Geometry2D.clip_polygons(p, c)
			var hole := false
			for q in res:
				hole = hole or Geometry2D.is_polygon_clockwise(q) != Geometry2D.is_polygon_clockwise(p)
			if not hole:
				for q in res:
					if not _sliver(q):
						next.append(q)
				continue
			if depth > 4:
				continue
			var mid := Vector2.ZERO
			for v in c:
				mid += v / c.size()
			var big := 50.0
			for s: float in [-1.0, 1.0]:
				var half := PackedVector2Array([mid + Vector2(-big, 0), mid + Vector2(big, 0), mid + Vector2(big, s * big), mid + Vector2(-big, s * big)])
				next.append_array(_clip(Geometry2D.intersect_polygons(p, half), [c], depth + 1))
		pieces = next
	return pieces


static func _sliver(p: PackedVector2Array) -> bool:
	var area := 0.0
	var edge := 0.0
	for i in p.size():
		var b := p[(i + 1) % p.size()]
		area += p[i].cross(b) * 0.5
		edge += p[i].distance_to(b)
	return absf(area) < 0.0005 or absf(area) / edge < 0.002


# Does the ground stand higher than paving somewhere in this triangle?
func _pokes(tri: Array) -> bool:
	for u: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
		for w: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
			if u + w > 1.0001:
				continue
			var p: Vector3 = (tri[0][0] as Vector3) * (1.0 - u - w) + (tri[1][0] as Vector3) * u + (tri[2][0] as Vector3) * w
			var top := _pav.top(p.x, p.z)
			if top[1] >= 0 and top[0] < p.y - 0.002 and _pav.kinds[top[1]] != "curb_ramp":
				return true
	return false


# [position, normal, colour] at a point of the triangle, straight between its corners.
static func _blend(tri: Array, p: Vector2) -> Array:
	var a := _xz(tri[0][0])
	var b := _xz(tri[1][0])
	var c := _xz(tri[2][0])
	var d := (b - a).cross(c - a)
	var u := (p - a).cross(c - a) / d
	var w := (b - a).cross(p - a) / d
	var y: float = tri[0][0].y * (1.0 - u - w) + tri[1][0].y * u + tri[2][0].y * w
	var n: Vector3 = tri[0][1] * (1.0 - u - w) + tri[1][1] * u + tri[2][1] * w
	return [Vector3(p.x, y, p.y), n.normalized(), tri[0][2] * (1.0 - u - w) + tri[1][2] * u + tri[2][2] * w]


func _emit(g: Dictionary, quad: Vector2i, tri: Array) -> void:
	var id: Array = [0, 0, 0]
	for k in 3:
		var key := _key(tri[k][0])
		if not g.seen.has(key):
			g.seen[key] = g.verts.size()
			g.verts.append(tri[k])
		id[k] = g.seen[key]
	if id[0] == id[1] or id[1] == id[2] or id[0] == id[2]:
		return
	if g.quads[quad] != null:
		g.quads[quad].append(g.index.size())
	g.index.append_array(id)


func _commit_mesh(mi: MeshInstance3D, g: Dictionary, bank: PackedVector3Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in g.verts:
		st.set_normal(v[1])
		st.set_uv(_xz(v[0]))
		st.set_color(v[2])
		st.add_vertex(v[0])
	for i: int in g.index:
		st.add_index(i)
	var n: int = g.verts.size()
	for i in range(0, bank.size(), 3):  # the earth against the slab: same look as the ground right at the paving edge
		var nrm := -(bank[i + 1] - bank[i]).cross(bank[i + 2] - bank[i]).normalized()
		for k in 3:
			var v := bank[i + k]
			st.set_normal(nrm.lerp(Vector3.UP, 0.6).normalized())
			st.set_uv(_xz(v))
			st.set_color(Color(0.5, 1.0, 1.0))
			st.add_vertex(v)
			st.add_index(n)
			n += 1
	st.generate_tangents()
	mi.mesh = st.commit()
	stats.ground_tris = g.index.size() / 3
	stats.bank_tris = bank.size() / 3


# --- 2. ramps at every edge of the paving --------------------------------------------------------------------------

# {hard: triangles for the Paving body, bank: triangles on open ground for the Terrain body, drawn: the bank as it shows}
func _ramps(own: Dictionary) -> Dictionary:
	var edges := {}  # both end keys -> [a, b, the triangle's third corner] while only one triangle has the edge
	for kind: String in own:
		var v: PackedVector3Array = own[kind]
		for i in range(0, v.size(), 3):
			for k in 3:
				var a := v[i + k]
				var b := v[i + (k + 1) % 3]
				var ka := Vector3i((a * MM).round())
				var kb := Vector3i((b * MM).round())
				if ka == kb:
					continue
				var key := [ka, kb] if ka < kb else [kb, ka]
				edges[key] = null if edges.has(key) else [a, b, v[i + (k + 2) % 3], ka, kb, _paint_run if kind == "paint" else _run]
	var open: Array = []
	var out_dir := {}  # vertex key -> summed outward direction
	for key: Array in edges:
		var e: Variant = edges[key]
		if e == null:
			continue
		var a2 := _xz(e[0])
		var b2 := _xz(e[1])
		var n := (b2 - a2).orthogonal().normalized()
		if n.dot(_xz(e[2]) - a2) > 0.0:
			n = -n
		var free := _free_parts(e[0], e[1], n)
		if free.is_empty():
			continue
		open.append([e[0], e[1], e[3], e[4], e[5], n, free])
		for k in [e[3], e[4]]:
			if not out_dir.has(k):
				out_dir[k] = []
			out_dir[k].append(n)
	var foot := {}  # vertex key -> _foot() shared by the edges that meet there, so their ramps join
	var res := {"hard": PackedVector3Array(), "bank": PackedVector3Array(), "drawn": PackedVector3Array()}
	for e: Array in open:
		var n: Vector2 = e[5]
		for part: Vector2 in e[6]:
			var ends: Array = []
			var feet: Array = []
			for k in 2:
				var v: Vector3 = (e[0] as Vector3).lerp(e[1], part[k])
				ends.append(v)
				if part[k] == float(k):
					if not foot.has(e[2 + k]):
						foot[e[2 + k]] = _foot(v, out_dir[e[2 + k]], e[4])
					if foot[e[2 + k]][2] > 0.07:
						feet.append(foot[e[2 + k]])
						continue
				# between two corners, or at a corner that something else covers: straight out, seen from a little inside
				var inside: Vector3 = (e[0] as Vector3).lerp(e[1], clampf(part[k], 0.02, 0.98)) - v
				var f := _foot(v + inside, [n], e[4])
				feet.append([f[0] - inside, f[1], f[2]])
			_add_ramp(res, ends[0], ends[1], feet)
	stats.open_edges = open.size()
	return res


func _add_ramp(res: Dictionary, a: Vector3, b: Vector3, feet: Array) -> void:
	if wanted.is_valid() and not wanted.call(a, b, feet[0][0], feet[1][0]):
		return
	var c: Vector3 = feet[1][0]
	var d: Vector3 = feet[0][0]
	var is_bank: bool = feet[0][1] and feet[1][1]
	if is_bank:
		var mid := (a + b + c + d) * 0.25
		is_bank = _pav.top(mid.x, mid.z)[1] < 0
	for t: Array in [[a, b, c], [a, c, d]]:
		var up: float = ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).y
		if absf(up) <= 0.0002:
			continue
		var tri: Array = t if up < 0.0 else [t[0], t[2], t[1]]
		res["bank" if is_bank else "hard"].append_array(tri)
		if is_bank:  # drawn a little lower than it is solid: a lip in the collider would stop a capsule on the slope
			for v: Vector3 in tri:
				res.drawn.append(v - Vector3(0, _bank_drop, 0) if v == a or v == b else v)


# The parts of an edge [from, to] (0..1) with nothing as high right outside it: [] where the next strip piece, a crossing
# road or a curb is there.
func _free_parts(a: Vector3, b: Vector3, n: Vector2) -> Array[Vector2]:
	var m := clampi(ceili(a.distance_to(b) / 0.4), 1, 12)
	var out: Array[Vector2] = []
	var from := -1
	for i in m + 1:
		var free := false
		if i < m:
			var p := a.lerp(b, (i + 0.5) / m) + Vector3(n.x, 0, n.y) * 0.03
			free = _look.top(p.x, p.z)[0] < p.y - COVER
		if free and from < 0:
			from = i
		elif not free and from >= 0:
			out.append(Vector2(float(from) / m, float(i) / m))
			from = -1
	return out


# [where the ramp from this corner meets the surface below it, is that open ground, how long it is].
func _foot(v: Vector3, dirs: Array, per_m: float) -> Array:
	var dir := Vector2.ZERO
	for n: Vector2 in dirs:
		dir += n
	dir = dir.normalized() if dir.length() > 0.2 else (dirs[0] as Vector2)
	var stretch := 1.0 / clampf(dir.dot(dirs[0]), 0.6, 1.0)
	var low := _look.top(v.x + dir.x * 0.05, v.z + dir.y * 0.05)
	var y: float = minf(low[0], v.y) if low[1] >= 0 else v.y - 0.1
	var at := v
	var run := 0.0
	for i in 6:  # the slope of the ground changes how far the ramp has to go
		var want := clampf((v.y - y) * per_m, 0.06, _max_run) * stretch
		if want < run + 0.01 and i > 0:
			break
		run = maxf(run, want)
		at = v + Vector3(dir.x, 0, dir.y) * run
		low = _look.top(at.x, at.z)
		if low[1] < 0:
			break
		y = minf(low[0], v.y)
	at.y = minf(y, v.y) - 0.006
	return [at, low[1] >= 0 and _look.kinds[low[1]] == "terrain", run]


# --- 3. colliders --------------------------------------------------------------------------------------------------

func _commit_terrain(body: StaticBody3D, g: Dictionary, bank: PackedVector3Array, heights: Dictionary, rect: Rect2,
		step: float) -> void:
	for c in body.get_children():
		if c is CollisionShape3D:
			body.remove_child(c)
			c.free()
	var n := roundi(rect.size.x / step)
	var at := {}  # grid corner -> height
	for z in n + 1:
		for x in n + 1:
			var h: Variant = heights.get(_key(Vector3(rect.position.x + x * step, 0.0, rect.position.y + z * step)))
			if h != null:
				at[Vector2i(x, z)] = h
	var bad := {}
	for z in n + 1:
		for x in n + 1:
			if not at.has(Vector2i(x, z)):
				bad[Vector2i(x, z)] = true
	for z in n:
		for x in n:
			var q := Vector2i(x, z)
			if g.quads.get(q) == null or g.poke.has(q) or float(g.full[q]) < step * step * 0.999:  # water / a spot over the road / a landmark's hole
				for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
					bad[q + o] = true
	var extra := bank.duplicate()
	var covered := 0
	for z in n:
		for x in n:
			var q := Vector2i(x, z)
			if not (bad.has(q) or bad.has(q + Vector2i(1, 0)) or bad.has(q + Vector2i(0, 1)) or bad.has(q + Vector2i.ONE)):
				covered += 1
				continue
			var idx: Variant = g.quads.get(q)
			if idx != null:
				for i: int in idx:
					for k in 3:
						extra.append(g.verts[g.index[i + k]][0])
	if covered > 0:
		var hm := HeightMapShape3D.new()
		hm.map_width = n + 1
		hm.map_depth = n + 1
		var data := PackedFloat32Array()  # turned a quarter: Jolt splits its squares along the other diagonal than ours
		for x in n + 1:
			for z in range(n, -1, -1):
				data.append(NAN if bad.has(Vector2i(x, z)) else float(at[Vector2i(x, z)]) / step)
		hm.map_data = data
		var c := _add_shape(body, "HeightMap", hm)
		c.transform = Transform3D(Basis(Vector3(0, 0, -step), Vector3(0, step, 0), Vector3(step, 0, 0)),
			Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	if not extra.is_empty():
		_add_shape(body, "Shape", _trimesh(extra, rect)).position = _middle(rect)
	stats.height_quads = covered
	stats.terrain_tris = extra.size() / 3


# Corners measured from the cell's middle in steps of 1/1024 m: a third smaller on disk than map coordinates.
static func _trimesh(faces: PackedVector3Array, rect: Rect2) -> ConcavePolygonShape3D:
	var mid := _middle(rect)
	var near := PackedVector3Array()
	for v in faces:
		near.append(((v - mid) * 1024.0).round() / 1024.0)
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(near)
	return s


static func _middle(rect: Rect2) -> Vector3:
	return Vector3(rect.get_center().x, 0.0, rect.get_center().y)


static func _add_shape(body: Node, nm: String, shape: Shape3D) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.name = nm
	c.shape = shape
	body.add_child(c)
	return c


static func _faces(body: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	if body:
		for c in body.get_children():
			if c is CollisionShape3D and c.shape is ConcavePolygonShape3D:
				out.append_array((c.shape as ConcavePolygonShape3D).get_faces())
	return out


static func _key(v: Vector3) -> Vector2i:
	return Vector2i(roundi(v.x * MM), roundi(v.z * MM))


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
