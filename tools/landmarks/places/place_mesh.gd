# PlaceMesh - D-224 the pen of the places: BarMesh (boxes, cushions, turned shapes, wall faces, solids) plus printed things from assets/places (menu boards,
# posters, notices, packages, cans), letters of our own on buildings and poles, stainless boxes, and finish() with the shared materials and draw distances.
# Zones: "out" (seen from afar), "g" / "h" / "s" (inside: ground floor, tall hall, second storey), "far" (dark panes that stand in for the inside from afar).
# Depends on: BarMesh, PlaceMaterials, data/landmarks/place_prints.json.
class_name PlaceMesh
extends BarMesh

const Mats := preload("res://tools/landmarks/places/place_materials.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const NEAR := 75.0      # inside things are drawn up to here, the dark panes from here on
const FAR := {"out": 650.0, "g": NEAR, "h": NEAR, "s": NEAR, "far": 650.0, "d": 130.0, "c": 34.0}  # "d" = small things outside (D-227)
# the bars' pieces ask for their own materials: what they get here
const ALIAS := {"grille": "cloth", "walnut": "wood", "oak": "wood", "top": "wood", "leather": "vinyl", "barnwood": "plank", "brass": "chrome", "copper": "chrome", "gold_leaf": "chrome", "tin": "corrugated", "velvet": "cloth", "embers": "lamp", "lamp_soft": "lamp"}
var chunks: Array = []  # D-226 [[x0, z0, x1, z1, letter]]: parts of a big house whose insides are meshes of their own ("ga" = ground floor of part a)
const NO_SUN := ["chrome", "alum", "iron", "rubber", "prints", "walltile", "ceil_tile", "plastic"]  # D-226 insides of big houses: these throw no shadow, small or hidden behind what does
const LAYER := {"g": 14, "h": 14, "s": 15, "c": 15}  # render layers of the storeys (lamps light their own)

var n_sign := 0
var near_m := NEAR  # D-227 plan key "near": how far the inside of a small shop is drawn
const Far := preload("res://tools/landmarks/places/place_far.gd")
const LEAN_SUN := ["brick", "stucco", "stone", "walltile", "asphalt", "paint", "wood", "cloth", "rust"]  # D-227 plan key "lean" (a row of fronts, a street): what of the inside throws a shadow; outside PlaceFar does
var lean := false
var far_mesh := false   # D-227 plan key "far_mesh": one plain mesh stands in from afar and throws the shadow (place_far.gd)
var out_m := 0.0    # D-227 plan key "out_m": how far the outside of a small thing is drawn (0 = as ever)
var ghost := false  # D-226 option "ghost" of a piece: drawn, but nothing to bump into (added after the map cells were baked)
var as_zone := {}  # D-226 places with many storeys: "out" -> "o5", "far" -> "p2": pieces keep asking for the zones they know
var swap := {}    # D-227 material -> the one it is drawn with here: fewer meshes (the futsal arena)
var no_shade := []  # D-227 materials that throw no shadow here
var storeys := {}  # D-226 storey -> its meshes, taken out of the scene by finish_place (each storey becomes its own file)
static var _prints := {}
static var _glyph_ok := {}


func solid(c: Vector3, size: Vector3, yaw := 0.0) -> void:
	if not ghost:
		super.solid(c, size, yaw)


func setup(kit: LandmarkKit, random: RandomNumberGenerator) -> void:
	k = kit
	rng = random
	props = PropStream.new()
	props.name = "Props"
	for m: String in Mats.defs():
		if str(Mats.defs()[m].kind) == "worn":
			edge_mats[m] = true
	for a: String in ALIAS:
		if edge_mats.has(ALIAS[a]):
			edge_mats[a] = true


# "g" of the spot x, z -> "ga"; houses without parts keep their plain zones.
func zone_at(base: String, x: float, z: float) -> String:
	for q: Array in chunks:
		if x >= float(q[0]) and x <= float(q[2]) and z >= float(q[1]) and z <= float(q[3]):
			return base + str(q[4])
	return base


static func zone_base(z: String) -> String:
	if z.length() == 2 and z.left(1) in ["o", "f", "t", "p"] and z.right(1).is_valid_int():  # the storeys of a tall house
		return z
	return "out" if z.begins_with("out") else ("far" if z.begins_with("far") else z.left(1))


func st(mat: String) -> SurfaceTool:
	var m := mat.trim_suffix("_out")
	if far_mesh and zone == "d":  # D-227 a place with "far_mesh" ends as a whole: no meshes of their own for its small parts
		zone = "out"
		var q := super.st(ALIAS.get(m, m))
		zone = "d"
		return q
	if not swap.is_empty():
		m = ALIAS.get(m, m)
		m = swap.get(m, m)
	if not as_zone.has(zone):
		return super.st(ALIAS.get(m, m))
	var z := zone
	zone = as_zone[z]
	var s := super.st(ALIAS.get(m, m))
	zone = z
	return s


# How far a zone is drawn. o2..o5 = the outside of 2..5 storeys, p0.. = panes of a storey, f0.. = a storey (PlaceFloors shows it).
static func far_of(z: String) -> float:
	return float(FAR.get(z, 0.0 if z.begins_with("f") or z.begins_with("t") else FAR.out))


func c3(a: Array, by := 0.0) -> void:
	vary(Color(a[0], a[1], a[2]), by)


static func rect_of(name: String) -> Array:
	if _prints.is_empty():
		_prints = DataLoader.load_json("res://data/landmarks/place_prints.json").prints
	if not _prints.has(name):
		push_error("places: no print '%s'" % name)
		return [0, 0, 0.1, 0.1, 1.0]
	return _prints[name]


# A print w wide with its middle at c, facing n (h follows from the picture unless given); frame = material round it, lit = glowing board.
func pic(name: String, c: Vector3, n: Vector3, w: float, roll := 0.0, framed := "", lit := false, h := 0.0) -> void:
	var q := rect_of(name)
	if h <= 0.0:
		h = w / float(q[4])
	var x := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
	var keep := frame
	var kc := col
	frame = keep * Transform3D(Basis(x, n.cross(x), n) * Basis(Vector3.BACK, deg_to_rad(roll)), c)
	if framed != "":
		box(Vector3(-w * 0.5 - 0.035, -h * 0.5 - 0.035, -0.02), Vector3(w * 0.5 + 0.035, h * 0.5 + 0.035, 0.008), framed)
	col = Color.WHITE
	super.quad(Vector3(-w * 0.5, -h * 0.5, 0.012), Vector3(w * 0.5, -h * 0.5, 0.012), Vector3(w * 0.5, h * 0.5, 0.012), Vector3(-w * 0.5, h * 0.5, 0.012), "lit_prints" if lit else "prints", Rect2(q[0], q[1], q[2], q[3]))
	col = kc
	frame = keep


# A flat polygon (corners counter-clockwise seen from its front) whose picture lies level and runs up its slope, in metres.
func face(pts: Array, mat: String, both := false) -> void:
	var n: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).cross((pts[2] as Vector3) - (pts[0] as Vector3)).normalized()
	var u := Vector3.UP.cross(n)
	u = u.normalized() if u.length() > 0.05 else Vector3.RIGHT
	var v := n.cross(u)
	var s := st(mat)
	uv2 = Vector2.ZERO
	for i in range(1, pts.size() - 1):
		for j: int in [0, i + 1, i]:
			vert(s, pts[j], n, Vector2((pts[j] as Vector3).dot(u), -(pts[j] as Vector3).dot(v)))
		tris += 1
	if both:
		var back := pts.duplicate()
		back.reverse()
		face(back, mat)


# A cloth over something: its top is q = [x0, z0, x1, z1] at height y; drop = how far it hangs down at [-x, +x, -z, +z] (0 = its edge lies on top). Soft folds, uneven hems.
func drape(q: Array, y: float, drop: Array, mat := "cloth", lumps := 0.018) -> void:
	var xs: Array = _drape_line(float(q[0]), float(q[2]), float(drop[0]), float(drop[1]))
	var zs: Array = _drape_line(float(q[1]), float(q[3]), float(drop[2]), float(drop[3]))
	var ph := rng.randf() * 9.0
	var pt: Array = []
	for i in xs.size():
		var row := PackedVector3Array()
		for j in zs.size():
			var a: Vector2 = xs[i]
			var b: Vector2 = zs[j]
			var d := maxf(a.y, b.y)
			var p := Vector3(a.x, y - d, b.x)
			if d < 0.001:
				p.y += lumps * (sin(a.x * 9.0 + ph) * cos(b.x * 7.0 - ph) + 0.6 * sin(b.x * 15.0 + a.x * 6.0 + ph))
			else:  # folds in what hangs: in and out along the edge, the hem uneven
				var along := b.x if a.y >= b.y else a.x
				var out := sin(along * 13.0 + ph) * 0.022 * clampf(d * 5.0, 0.0, 1.0)
				p.y -= 0.03 * sin(along * 5.0 + ph * 2.0) * clampf(d * 4.0, 0.0, 1.0)
				if a.y >= b.y:
					p.x += out + (0.015 if i > xs.size() / 2 else -0.015)
				if b.y >= a.y:
					p.z += out + (0.015 if j > zs.size() / 2 else -0.015)
			row.append(p)
		pt.append(row)
	var s := st(mat)
	uv2 = Vector2.ZERO
	var nm := func(i: int, j: int) -> Vector3:
		var u: Vector3 = pt[mini(i + 1, pt.size() - 1)][j] - pt[maxi(i - 1, 0)][j]
		var v: Vector3 = pt[i][mini(j + 1, zs.size() - 1)] - pt[i][maxi(j - 1, 0)]
		return v.cross(u).normalized()
	for i in pt.size() - 1:
		for j in zs.size() - 1:
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				vert(s, pt[e[0]][e[1]], nm.call(e[0], e[1]), Vector2(e[0], e[1]) * 0.1)
			tris += 2


# A long soft shape lying on y 0 along z: rings [z, half width, height, (middle x)] as half ellipses, closed at both ends (somebody under a sheet, a bag).
func loft(rings: Array, mat := "cloth") -> void:
	var n := 10
	var pt: Array = []
	for q: Array in rings:
		var row := PackedVector3Array()
		for i in n + 1:
			var a := PI * i / n
			row.append(Vector3(cos(a) * float(q[1]) + (float(q[3]) if q.size() > 3 else 0.0), sin(a) * float(q[2]), float(q[0])))
		pt.append(row)
	var s := st(mat)
	uv2 = Vector2.ZERO
	var nm := func(j: int, i: int) -> Vector3:
		var u: Vector3 = pt[j][mini(i + 1, n)] - pt[j][maxi(i - 1, 0)]
		var v: Vector3 = pt[mini(j + 1, pt.size() - 1)][i] - pt[maxi(j - 1, 0)][i]
		return v.cross(u).normalized() if v.cross(u).y > -0.001 else -v.cross(u).normalized()
	for j in pt.size() - 1:
		for i in n:
			for e: Array in [[j, i], [j + 1, i + 1], [j, i + 1], [j, i], [j + 1, i], [j + 1, i + 1]]:
				vert(s, pt[e[0]][e[1]], nm.call(e[0], e[1]), Vector2(e[0], e[1]) * 0.1)
			tris += 2


func _drape_line(a: float, b: float, da: float, db: float) -> Array:  # [place, depth below the top] across the cloth
	var l: Array = []
	if da > 0.0:
		for k in [1.0, 0.66, 0.33]:
			l.append(Vector2(a, da * k))
	var n := maxi(3, int((b - a) / 0.16))
	for i in n + 1:
		l.append(Vector2(lerpf(a, b, float(i) / n), 0.0))
	if db > 0.0:
		for k in [0.33, 0.66, 1.0]:
			l.append(Vector2(b, db * k))
	return l


# A package of cell 0..127 of goods.png standing at p (middle of its foot), front to -z. Rows 0-3 boxes, 4-5 bags.
func pack(p: Vector3, size: Vector3, cell: int, yaw := 0.0) -> void:
	var u := Rect2((cell % 16) / 16.0 + 0.002, (cell / 16) / 8.0 + 0.002, 1.0 / 16.0 - 0.004, 1.0 / 8.0 - 0.004)
	var side := Rect2(u.position.x + u.size.x * 0.02, u.position.y, u.size.x * 0.10, u.size.y)
	var top := Rect2(u.position.x + u.size.x * 0.1, u.position.y + u.size.y * 0.01, u.size.x * 0.8, u.size.y * 0.05)
	var keep := frame
	var kc := col
	frame = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	col = Color.WHITE
	var x := size.x * 0.5
	var h := size.y
	var z := size.z * 0.5
	_q(Vector3(x, 0, -z), Vector3(-x, 0, -z), Vector3(-x, h, -z), Vector3(x, h, -z), u)
	_q(Vector3(-x, 0, -z), Vector3(-x, 0, z), Vector3(-x, h, z), Vector3(-x, h, -z), side)
	_q(Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(x, h, -z), Vector3(x, h, z), side)
	_q(Vector3(x, h, -z), Vector3(-x, h, -z), Vector3(-x, h, z), Vector3(x, h, z), top)
	col = kc
	frame = keep


func _q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: Rect2) -> void:
	super.quad(a, b, c, d, "goods", u)


# A can / bottle with the label of cell 0..31 of rows 6-7 round it.
func can(p: Vector3, rad: float, h: float, cell: int, yaw := 0.0, lid := true) -> void:
	var s := st("goods")
	var u0 := (cell % 16) / 16.0 + 0.002
	var v0 := (6 + (cell / 16) % 2) / 8.0 + 0.004
	var kc := col
	col = Color.WHITE
	var n := 8
	for i in n:
		var a0 := TAU * i / n + deg_to_rad(yaw)
		var a1 := TAU * (i + 1) / n + deg_to_rad(yaw)
		var d0 := Vector3(-sin(a0), 0, -cos(a0))
		var d1 := Vector3(-sin(a1), 0, -cos(a1))
		var f0 := float(i % 4) / 4.0
		var f1 := f0 + 0.25
		var q := [[p + d0 * rad, d0, Vector2(u0 + f0 * 0.0585, v0 + 0.117)], [p + d1 * rad, d1, Vector2(u0 + f1 * 0.0585, v0 + 0.117)], [p + d1 * rad + Vector3.UP * h, d1, Vector2(u0 + f1 * 0.0585, v0)], [p + d0 * rad + Vector3.UP * h, d0, Vector2(u0 + f0 * 0.0585, v0)]]
		for j: int in [0, 2, 1, 0, 3, 2]:
			vert(s, q[j][0], q[j][1], q[j][2])
		tris += 2
	if lid:
		col = Color(0.7, 0.7, 0.68)
		turned(p + Vector3.UP * h, [[rad, 0.0], [rad * 0.94, 0.003], [0.0, 0.0]], "chrome", 7)
	col = kc


# Letters of our own, h tall, standing `depth` out of the plane at c facing yaw (0 = towards +z). lit > 0: the faces glow (0 steady, 1 buzzes, 2 half dead); -1 = painted.
var fit := 0.0  # widest that letters() may get (0 = any): set by the sign that owns the board


func word(text: String, font: String, h: float, c: Vector3, yaw: float, face: Color, lit := -1.0, depth := 0.08, halo := 0.16) -> float:
	push(c, yaw)
	uv2 = Vector2(maxf(lit, 0.0), rng.randf() * 6.0)
	col = face
	var w := 0.0
	var mat := "neon" if lit >= 0.0 else "plastic"
	if mat == "plastic":
		uv2 = Vector2.ZERO
	w = letters(text, font, h, depth, Transform3D(Basis(), Vector3(0, 0, depth * 0.5)), mat, "black")
	uv2 = Vector2.ZERO
	if lit >= 0.0 and halo > 0.0:
		Glow.halo(self, Vector3(0, 0, 0.014), Vector3.RIGHT, w * 1.25 + h, h * 2.6, Color(face.r, face.g, face.b, halo if lit < 1.5 else halo * 0.3))
	plain()
	pop()
	return w


# As CasinoRoomMesh.letters, but TextMesh leaves some letters of some fonts out at some sizes (D-222): take the first size at which every letter has a mesh.
func letters(text: String, font: String, h: float, depth: float, xf: Transform3D, face_mat: String, side: String) -> float:
	var tm := TextMesh.new()
	tm.font = load("res://assets/fonts/%s.ttf" % font)
	tm.curve_step = 2.0
	var size := 0
	for s: int in [64, 48, 96, 128, 32]:
		var ok := true
		for ch in text:
			var key := "%s %d %s" % [font, s, ch]
			if ch != " " and not _glyph_ok.has(key):
				tm.text = ch
				tm.font_size = s
				_glyph_ok[key] = tm.get_faces().size() > 0
			ok = ok and (ch == " " or _glyph_ok[key])
		if ok:
			size = s
			break
	if size == 0:
		push_error("places: '%s' cannot be written in %s" % [text, font])
		size = 64
	tm.text = text
	tm.font_size = size
	tm.pixel_size = h / 46.0 * 64.0 / size
	tm.depth = depth
	if fit > 0.0 and tm.get_aabb().size.x > fit:  # too wide for its board: smaller letters
		tm.pixel_size *= fit / tm.get_aabb().size.x
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tm.surface_get_arrays(0))
	var arr := am.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(V.size()))
	for t in I.size() / 3:
		var nz := N[I[t * 3]].z
		if nz < -0.5 or (depth < 0.03 and nz < 0.5):  # no backs; thin ones are only faces
			continue
		var s := st(face_mat if nz > 0.5 else side)
		for j in 3:
			vert(s, xf * V[I[t * 3 + j]], xf.basis * N[I[t * 3 + j]], Vector2(V[I[t * 3 + j]].x, V[I[t * 3 + j]].y))
		tris += 1
	return tm.get_aabb().size.x


# A stainless box with a front of n doors (kitchen counters, cabinets), front -z, at p (middle of its foot).
func steel_unit(p: Vector3, size: Vector3, doors := 2, c := Color(0.74, 0.74, 0.73), mat := "steel") -> void:
	push(p)
	vary(c, 0.05)
	box(Vector3(-size.x * 0.5, 0.10, -size.z * 0.5), Vector3(size.x * 0.5, size.y - 0.03, size.z * 0.5), mat)
	soft(Vector3(0, size.y - 0.015, 0), Vector3(size.x + 0.03, 0.035, size.z + 0.03), 0.008, mat)
	tint(0.1)
	box(Vector3(-size.x * 0.5 + 0.03, 0, -size.z * 0.5 + 0.06), Vector3(size.x * 0.5 - 0.03, 0.10, size.z * 0.5 - 0.02), "paint")
	for i in doors:
		var w := size.x / doors
		var x := -size.x * 0.5 + w * (i + 0.5)
		vary(c, 0.07)
		soft(Vector3(x, size.y * 0.5 + 0.03, -size.z * 0.5 - 0.008), Vector3(w - 0.02, size.y - 0.20, 0.018), 0.005, mat)
		plain()
		pipe(Vector3(x + w * 0.5 - 0.06, size.y * 0.55, -size.z * 0.5 - 0.035), Vector3(x + w * 0.5 - 0.06, size.y * 0.8, -size.z * 0.5 - 0.035), 0.007, "chrome", 5)
	plain()
	solid(Vector3(0, size.y * 0.5, 0), size)
	pop()


# How far the inside of a part is drawn: half its size and 30 m (D-226); a house without parts: NEAR. The range counts from the middle of the mesh.
func _near(z: String) -> float:
	for q: Array in chunks:
		if z.ends_with(str(q[4])) and z.length() == zone_base(z).length() + 1:
			return Vector2(float(q[2]) - float(q[0]), float(q[3]) - float(q[1])).length() * 0.5 + 30.0
	return near_m


func finish_place(root: Node3D) -> int:
	var defs := Mats.defs()
	var mats := {}
	var opts := {}
	for mz: String in sts:
		var zone := mz.get_slice("_", mz.get_slice_count("_") - 1)
		var id := mz.trim_suffix("_" + zone)
		var df: Dictionary = defs.get(id, {})
		var near := _near(zone)
		zone = zone_base(zone)
		mats[mz] = Mats.get_mat(id, "out" if zone == "d" else zone)
		var quiet := (not chunks.is_empty() and zone in ["g", "h", "s", "c"] or zone.begins_with("f")) and id in NO_SUN
		var most := near if zone in ["g", "h", "s"] else far_of(zone)
		opts[mz] = {"visible_m": minf(most if most > 0.0 else 9999.0, float(df.get("visible_m", 9999.0)) * (3.0 if zone == "out" or zone == "d" or zone.begins_with("o") else 1.0)), "shadows": bool(df.get("shadows", true)) and not id in no_shade and zone != "far" and zone != "d" and not zone.begins_with("p") and not quiet}
		if far_mesh and zone in ["g", "h", "s"]:
			opts[mz].shadows = bool(opts[mz].shadows) and id in LEAN_SUN
		elif lean and zone in ["out", "d", "far"]:
			opts[mz].shadows = bool(opts[mz].shadows) and zone == "out" and id in LEAN_SUN
			if zone == "d":
				opts[mz].visible_m = minf(float(opts[mz].visible_m), 110.0)
		if out_m > 0.0 and zone == "out":
			opts[mz].visible_m = minf(float(opts[mz].visible_m), out_m)
		if float(opts[mz].visible_m) > 9000.0:
			opts[mz].visible_m = 0.0
	var n := finish(root, mats, opts)
	if far_mesh:
		var box := AABB()
		for mi: MeshInstance3D in root.find_children("Mesh_*_out", "MeshInstance3D", false, false):
			box = mi.get_aabb() if box.size == Vector3.ZERO else box.merge(mi.get_aabb())
		Far.add(root, clampf(Vector2(box.size.x, box.size.z).length() * 0.5 + 40.0, 80.0, 112.0), out_m if out_m > 0.0 else 650.0)
	for mi: MeshInstance3D in root.find_children("Mesh_*", "MeshInstance3D", false, false):
		var part := str(mi.name).get_slice("_", str(mi.name).get_slice_count("_") - 1)
		var zone := zone_base(part)
		if LAYER.has(zone):
			mi.layers = 1 << (int(LAYER[zone]) - 1)
		if zone == "far":
			mi.visibility_range_begin = _near(part) - (6.0 if chunks.is_empty() else 11.0)
		if (zone.begins_with("f") or zone.begins_with("t")) and zone != "far":  # storeys take turns with two sets of lamps, so a lamp does not shine through the floor
			var lv := int(zone.substr(1))
			mi.layers = 1 << (13 if lv % 2 == 0 else 14)
			root.remove_child(mi)
			storeys[lv] = (storeys.get(lv, []) as Array) + [mi]
	if props.props.is_empty():
		props.free()
	else:
		root.add_child(props)
	return n
