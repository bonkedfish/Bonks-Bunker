# PlantCards - D-219 builds the ground plants of the map cells from the plant atlas (assets/plants/ground_plants.png, places in
# data/art/plant_atlas.json): bent cards for tall grass, flowers, reeds, weeds and soy; corn with jointed stalks, arching
# leaves, husked ears and tassels (corn_near, drawn near the camera by CropRows), cheap corn strips for the rest; fallen
# leaves, twigs, branches, stones. Materials: assets/plants/<look>.tres (made here by materials()), shader plant_cards.
# Mesh contract: see the shader's header (UV2 = root of each plant, COLOR.a = flutter or break height).
# Sizes are the plants entries of data/art/vegetation.json. Deterministic from the RandomNumberGenerator passed in.
class_name PlantCards
extends RefCounted

const DIR := "res://assets/plants"
const KINDS := ["grass", "flowers", "reeds", "leaves", "twigs", "rocks", "branch", "corn", "soy", "crop_far", "corn_near"]
# look -> shader parameters
const LOOKS := {
	"grass": {"height_m": 0.9, "sway_m": 0.12, "push_m": 0.75},
	"reeds": {"height_m": 1.8, "sway_m": 0.16, "push_m": 0.8, "ground_mix": 0.2},
	"weeds": {"height_m": 0.32, "sway_m": 0.02, "push_m": 0.5, "ground_mix": 0.3},
	"flat": {"height_m": 0.9, "sway_m": 0.0, "flutter_m": 0.0, "push_m": 0.01, "push_most": 0.0, "ground_mix": 0.0, "foot_dark": 1.0, "glow": 0.0, "up_light": 0.75},
	"flat_autumn": {"height_m": 0.9, "sway_m": 0.0, "flutter_m": 0.0, "push_m": 0.01, "push_most": 0.0, "ground_mix": 0.0, "foot_dark": 1.0, "glow": 0.0, "up_light": 0.75, "season_only": 1},
	"solid": {"height_m": 0.9, "sway_m": 0.0, "flutter_m": 0.0, "push_m": 0.01, "push_most": 0.0, "ground_mix": 0.0, "foot_dark": 0.8, "glow": 0.0, "up_light": 0.15},
	"soy": {"height_m": 0.7, "sway_m": 0.05, "push_m": 0.7, "ground_mix": 0.15, "foot_dark": 0.4},
	"corn": {"height_m": 2.3, "sway_m": 0.14, "push_m": 0.7, "push_most": 0.4, "ground_mix": 0.1, "foot_dark": 0.22, "dark_to": 0.85, "dark_low": 0.62, "alpha_cut": 0.52, "swap": -1, "near_m": 0.0, "up_light": 0.85},
	"corn_far": {"height_m": 2.3, "sway_m": 0.14, "push_m": 0.01, "push_most": 0.0, "ground_mix": 0.1, "foot_dark": 0.22, "dark_to": 0.85, "dark_low": 0.62, "alpha_cut": 0.52, "up_light": 0.85},
	"corn_near": {"height_m": 2.3, "dark_low": 0.3, "sway_m": 0.14, "flutter_m": 0.035, "push_m": 0.65, "push_most": 0.4, "ground_mix": 0.1, "foot_dark": 0.4, "swap": 1, "near_m": 22.0, "breaks": true, "up_light": 0.5, "glow": 0.4},
}
const LOOK_OF := {"grass": "grass", "flowers": "grass", "reeds": "reeds", "leaves": "flat", "twigs": "solid", "rocks": "solid", "branch": "solid",
	"corn": "corn", "corn_near": "corn_near", "soy": "soy", "crop_far": "corn_far"}

static var _reg: Dictionary = {}
static var _size := 2048.0
static var _minor := false              # the quads drawn now go first when a plant is far (near corn)
static var _marks := PackedByteArray()  # one per quad


# Writes every look's material file. Meshes link to them, so a later change of numbers needs no new meshes.
static func materials() -> void:
	for look: String in LOOKS:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/plant_cards.gdshader")
		m.set_shader_parameter("atlas", load(DIR + "/ground_plants.png"))
		for k: String in LOOKS[look]:
			m.set_shader_parameter(k, LOOKS[look][k])
		ResourceSaver.save(m, "%s/%s.tres" % [DIR, look])


static func look_of(kind: String, p: Dictionary) -> String:
	if kind == "leaves" and int(p.get("season_only", 0)) == 1:
		return "flat_autumn"
	return LOOK_OF[kind]


# A mesh with its material. i = variant (decides the species, so the finished cells keep their mix).
static func build(rng: RandomNumberGenerator, kind: String, p: Dictionary, i := 0) -> ArrayMesh:
	build_ready()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_marks.clear()
	match kind:
		"grass": _grass(st, rng, p, i)
		"flowers": _flowers(st, rng, i)
		"reeds": _reeds(st, rng)
		"leaves": _leaves(st, rng, p)
		"twigs": _twigs(st, rng)
		"branch": _branch(st, rng)
		"rocks": _rocks(st, rng)
		"corn": _corn_strip(st, rng, p, true)
		"corn_near": _corn(st, rng, p)
		"crop_far":
			if float(p.plant_h_m[1]) < 1.2:
				_soy_far(st, p)
			else:
				_corn_strip(st, rng, p, false)
		"soy": _soy(st, rng, p)
	var mesh: ArrayMesh
	if kind == "corn_near":
		mesh = _with_lod(st)
	else:
		st.index()
		mesh = st.commit()
	var look := "soy" if kind == "crop_far" and float(p.plant_h_m[1]) < 1.2 else look_of(kind, p)
	mesh.surface_set_material(0, load("%s/%s.tres" % [DIR, look]))
	return mesh


# Weeds in a crack along local x, len_m long (data/art/decay.json crack_weeds).
static func weeds(rng: RandomNumberGenerator, len_m: float, h: float) -> ArrayMesh:
	build_ready()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(2, roundi(len_m / 0.22))
	for k in n:
		var at := Vector3((k + 0.5) / n * len_m - len_m * 0.5 + rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.03, 0.03))
		var hh := h * rng.randf_range(0.55, 1.0)
		var pic: String = ["short", "clover", "dead", "weed", "lush", "mixed"][rng.randi() % 6]
		_cross(st, rng, at, hh, pic, 2, _tint(rng), Vector2(at.x, at.z), 0.12)
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, load(DIR + "/weeds.tres"))
	return mesh


# D-227 a dusty tuft between the ties: thin dry stems and a few leaves, no wide green cards (data/art/decay.json rail_weeds).
static func rail_weeds(rng: RandomNumberGenerator, len_m: float, h: float) -> ArrayMesh:
	build_ready()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rng.randi_range(2, 3):
		var at := Vector3(rng.randf_range(-0.5, 0.5) * len_m, 0, rng.randf_range(-0.12, 0.12))
		var v := rng.randf_range(0.46, 0.64)
		_cross(st, rng, at, h * rng.randf_range(0.5, 1.0), ["dead", "weed", "dead", "seed", "weed"][rng.randi() % 5], 3, Color(v * 1.04, v * 0.92, v * 0.86), Vector2(at.x, at.z), 0.3)
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, load(DIR + "/weeds.tres"))
	return mesh


# The loose tuft of build_cells' "grass_clump" (scaled 4.5 to 7 there, so it is 0.13 m high here).
static func clump(rng: RandomNumberGenerator, i: int) -> ArrayMesh:
	build_ready()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := k * TAU / 4 + rng.randf()
		_cross(st, rng, Vector3(cos(a), 0, sin(a)) * 0.035 * k, 0.13 * rng.randf_range(0.6, 1.0), ["seed", "mixed", "lush", "wild", "dead"][(k + i) % 5], 2, _tint(rng), Vector2.ZERO)
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, load(DIR + "/grass.tres"))
	return mesh


# Four corners a quad and a second, lighter set of triangles without the minor quads for squares some metres away.
static func _with_lod(st: SurfaceTool) -> ArrayMesh:
	var a := st.commit_to_arrays()
	var all := PackedInt32Array()
	var few := PackedInt32Array()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for ch: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var from: Variant = a[ch]
		var to: Variant = from.duplicate()
		to.resize(_marks.size() * 4)
		for q in _marks.size():
			for k in 4:
				to[q * 4 + k] = from[q * 6 + [0, 1, 2, 5][k]]
		out[ch] = to
	for q in _marks.size():
		for k: int in [0, 1, 2, 0, 2, 3]:
			all.append(q * 4 + k)
			if _marks[q] == 0:
				few.append(q * 4 + k)
	out[Mesh.ARRAY_INDEX] = all
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {0.018: few})
	return mesh


static func build_ready() -> void:
	if _reg.is_empty():
		var d: Dictionary = DataLoader.load_json("res://data/art/plant_atlas.json")
		_reg = d.regions
		_size = float(d.size)


# --- pieces ---------------------------------------------------------------------------------------------------------------

static func _tint(rng: RandomNumberGenerator, by := 0.14) -> Color:
	var v := rng.randf_range(1.0 - by, 1.0 + by)
	return Color(v * rng.randf_range(0.95, 1.06), v, v * rng.randf_range(0.92, 1.04))


# A card standing at `at`, h high, picture `pic` (its own proportion), bowed: the middle stands out, the top leans by `lean`.
static func _card(st: SurfaceTool, at: Vector3, yaw: float, h: float, pic: String, lean: float, tint: Color, root: Vector2, segs := 3, loose := 1.0, flip := false) -> void:
	var r: Array = _reg[pic]
	var w := h * float(r[2]) / float(r[3])
	var side := Vector3(cos(yaw), 0, sin(yaw))
	var out := Vector3(-side.z, 0, side.x)
	for s in segs:
		var f0 := float(s) / segs
		var f1 := float(s + 1) / segs
		var a := at + out * lean * h * f0 * f0 + Vector3.UP * h * f0
		var b := at + out * lean * h * f1 * f1 + Vector3.UP * h * f1
		_quad(st, [a - side * w * 0.5, a + side * w * 0.5, b + side * w * 0.5, b - side * w * 0.5], r, f0, f1, tint, [loose * f0, loose * f1], root, out, flip)


static func _quad(st: SurfaceTool, c: Array, r: Array, f0: float, f1: float, tint: Color, loose: Array, root: Vector2, normal: Vector3, flip := false, normals := []) -> void:
	_marks.append(1 if _minor else 0)
	var u0 := (float(r[0]) + 1.0) / _size
	var u1 := (float(r[0]) + float(r[2]) - 1.0) / _size
	if flip:
		var t := u0
		u0 = u1
		u1 = t
	var y0 := (float(r[1]) + float(r[3]) - 1.0) / _size
	var hh := (float(r[3]) - 2.0) / _size
	var uvs := [Vector2(u0, y0 - hh * f0), Vector2(u1, y0 - hh * f0), Vector2(u1, y0 - hh * f1), Vector2(u0, y0 - hh * f1)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		tint.a = loose[0] if k < 2 else loose[1]
		st.set_color(tint)
		st.set_uv(uvs[k])
		st.set_uv2(root)
		st.set_normal(normal if normals.is_empty() else normals[k])
		st.add_vertex(c[k])


# n cards through one point, turned evenly.
static func _cross(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, h: float, pic: String, n: int, tint: Color, root: Vector2, lean := 0.2, segs := 3) -> void:
	var yaw := rng.randf() * TAU
	for k in n:
		_card(st, at + Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03)), yaw + k * PI / n + rng.randf_range(-0.2, 0.2), h * rng.randf_range(0.88, 1.0),
			pic, rng.randf_range(-lean, lean), tint, root, segs, 1.0, rng.randf() < 0.5)


# A round stick from a to b (3 sides) with bark.
static func _stick(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, tint: Color, pic := "bark") -> void:
	var along := (b - a).normalized()
	var x := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(along)
	var reg: Array = _reg[pic]
	for k in 4:
		var d0 := x * cos(k * TAU / 4) + y * sin(k * TAU / 4)
		var d1 := x * cos((k + 1) * TAU / 4) + y * sin((k + 1) * TAU / 4)
		var part := [float(reg[0]) + reg[2] * k / 8.0, reg[1], reg[2] / 8.0, reg[3]]
		var c := [a + d0 * r0, a + d1 * r0, b + d1 * r1, b + d0 * r1]
		_quad(st, c, part, 0.0, minf(a.distance_to(b) * 3.0, 1.0), tint, [0.0, 0.0], Vector2.ZERO, (d0 + d1).normalized())


# --- plants ---------------------------------------------------------------------------------------------------------------

static func _grass(st: SurfaceTool, rng: RandomNumberGenerator, p: Dictionary, i: int) -> void:
	var pics: Array = p.get("pics", ["mixed", "seed", "lush"])
	var main: String = pics[i % pics.size()]
	_cross(st, rng, Vector3.ZERO, 1.0, main, 3, _tint(rng, 0.08), Vector2.ZERO, 0.22)
	for k in 3:  # smaller neighbours round it
		var a := k * TAU / 3 + rng.randf()
		_card(st, Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.18, 0.3), a + PI * 0.5 + rng.randf_range(-0.4, 0.4), rng.randf_range(0.55, 0.8),
			pics[rng.randi() % pics.size()], rng.randf_range(0.05, 0.3), _tint(rng), Vector2.ZERO)


static func _flowers(st: SurfaceTool, rng: RandomNumberGenerator, i: int) -> void:
	var pic: String = ["goldenrod", "aster", "weed", "sunflower"][i % 4]
	for k in 2:
		var at := Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.16, 0.16)) * k * 1.5
		_cross(st, rng, at, 1.0 - k * 0.25, pic, 2, _tint(rng, 0.08), Vector2(at.x, at.z), 0.12)
	_cross(st, rng, Vector3.ZERO, 0.55, "wild", 2, _tint(rng, 0.1), Vector2.ZERO)


static func _reeds(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for k in 4:
		var a := k * TAU / 4 + rng.randf()
		_card(st, Vector3(cos(a), 0, sin(a)) * 0.07 * k, k * PI / 4 + rng.randf_range(-0.2, 0.2), rng.randf_range(0.78, 1.0), "reeds", rng.randf_range(-0.1, 0.1), _tint(rng, 0.1),
			Vector2.ZERO, 4, 1.0, rng.randf() < 0.5)


static func _leaves(st: SurfaceTool, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var n := rng.randi_range(int(p.blades[0]), int(p.blades[1]))
	var warm := int(p.get("season_only", 0)) == 1
	for k in n:
		var r := sqrt(rng.randf()) * 0.46
		var a := rng.randf() * TAU
		var c := Vector3(cos(a) * r, 0.006 + k * 0.0012, sin(a) * r)
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.045, 0.075) * (1.15 if warm else 1.0)
		var x := Vector3(cos(yaw), rng.randf_range(-0.12, 0.2), sin(yaw)) * s
		var y := Vector3(-sin(yaw), rng.randf_range(-0.05, 0.25), cos(yaw)) * s
		var tint := _tint(rng, 0.2)
		if warm:
			tint *= [Color(1.35, 0.8, 0.5), Color(1.3, 1.1, 0.6), Color(1.2, 0.55, 0.4)][rng.randi() % 3]
		c.y += s * 0.1
		_quad(st, [c - x - y, c + x - y, c + x + y, c - x + y], _reg["fallen_%d" % (rng.randi() % 6)], 0.0, 1.0, tint, [0.0, 0.0], Vector2.ZERO, Vector3.UP)


static func _twigs(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(4, 7):
		var a := rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 0.4 + Vector3.UP * 0.012
		var way := a + rng.randf_range(1.0, 2.2)
		var mid := at + Vector3(cos(way), rng.randf_range(0.0, 0.12), sin(way)) * rng.randf_range(0.1, 0.22)
		var end := mid + Vector3(cos(way + rng.randf_range(-0.5, 0.5)), rng.randf_range(-0.05, 0.1), sin(way + rng.randf_range(-0.5, 0.5))) * rng.randf_range(0.08, 0.2)
		var t := _tint(rng, 0.2)
		_stick(st, at, mid, 0.009, 0.007, t)
		_stick(st, mid, end, 0.007, 0.003, t)
		if rng.randf() < 0.6:
			_stick(st, mid, mid + Vector3(cos(way + 0.9), 0.1, sin(way + 0.9)) * 0.1, 0.005, 0.002, t)


static func _branch(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var at := Vector3(0, 0.045, 0)
	var r := 0.042
	var t := _tint(rng, 0.12)
	for k in 5:
		var to := at + Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.02, 0.05), 0.2)
		to.y = maxf(to.y, 0.02)
		_stick(st, at, to, r, r * 0.8, t)
		if k > 0:
			for s in 2:
				var side := (1.0 if (k + s) % 2 == 0 else -1.0)
				var a := to
				var rr := r * 0.5
				for q in 3:
					var b := a + Vector3(side * rng.randf_range(0.06, 0.13), rng.randf_range(-0.01, 0.09), rng.randf_range(0.03, 0.12)) * (1.0 - q * 0.2)
					_stick(st, a, b, rr, rr * 0.65, t)
					a = b
					rr *= 0.65
				if s == 0 and rng.randf() < 0.5:
					break
		at = to
		r *= 0.8


static func _rocks(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var reg: Array = _reg["stone"]
	for k in rng.randi_range(3, 6):
		var a := rng.randf() * TAU
		var c := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 0.45 if k > 0 else Vector3.ZERO
		var s := rng.randf_range(0.03, 0.1) * (2.0 if k == 0 else 1.0)
		var size := Vector3(s * rng.randf_range(0.9, 1.5), s * rng.randf_range(0.45, 0.75), s * rng.randf_range(0.8, 1.2))
		var tint := _tint(rng, 0.18) * Color(0.98, 0.88, 0.72)
		var rows := []
		for y in 4:  # a dented dome
			var row := []
			for x in 8:
				var up := y / 3.0
				var ang := x * TAU / 7.0 if x < 7 else 0.0
				var rad := cos(up * 1.45) * (0.8 + 0.4 * absf(sin(ang * 1.7 + k * 2.1)) * (1.0 - up))
				row.append(c + Vector3(cos(ang) * rad * size.x, (sin(up * 1.5) - 0.25) * size.y * (1.0 + 0.15 * sin(ang * 2.0 + k)), sin(ang) * rad * size.z))
			rows.append(row)
		for y in 3:
			for x in 7:
				var q := [rows[y][x], rows[y][x + 1], rows[y + 1][x + 1], rows[y + 1][x]]
				var ns := q.map(func(v: Vector3) -> Vector3: return ((v - c) / size).normalized())
				_quad(st, q, [reg[0] + reg[2] * x / 7.0, reg[1] + reg[3] * (2 - y) / 3.0, reg[2] / 7.0, reg[3] / 3.0], 0.0, 1.0, tint, [0.0, 0.0], Vector2.ZERO, Vector3.UP, false, ns)


# --- crops: one instance = row_m along +Z of TWO rows, row_gap apart (the finished fields have a strip every 1.5 m) ----------------

const ROW_X := 0.375


# The cheap corn: short row cards that never line up - turned a little, at different heights, some missing, the inner row
# darker - and cards across the rows. cross = the nearer version with more of them.
static func _corn_strip(st: SurfaceTool, rng: RandomNumberGenerator, p: Dictionary, cross: bool) -> void:
	var row := float(p.row_m)
	var h := (float(p.plant_h_m[0]) + float(p.plant_h_m[1])) * 0.5 * 1.22  # the picture has air above the tassels
	var r: Array = _reg["corn_row"]
	var n := 5 if cross else 3
	for x: float in [-ROW_X, ROW_X, 0.05]:
		for k in n:
			if rng.randf() < 0.08:
				continue  # a gap
			var len := row / n * rng.randf_range(0.95, 1.2)
			var at := Vector3(x + rng.randf_range(-0.12, 0.12), 0, row * (k + 0.5) / n)
			var yaw := PI * 0.5 + rng.randf_range(-0.22, 0.22)
			_row_card(st, rng, at, yaw, len, h * rng.randf_range(0.72, 1.14), r, 0.7 if x == 0.05 else 1.0)
	for k in (6 if cross else 4):
		var z := row * (k + rng.randf_range(0.2, 0.8)) / (6 if cross else 4)
		_row_card(st, rng, Vector3(rng.randf_range(-0.2, 0.2), 0, z), rng.randf_range(-0.6, 0.6), 1.9, h * rng.randf_range(0.7, 1.16), r, rng.randf_range(0.75, 1.0))
	for k in 2:  # a leafy layer, only seen from above
		var y := h * (0.5 + k * 0.13)
		_quad(st, [Vector3(-0.75, y, 0), Vector3(-0.75, y, row), Vector3(0.75, y, row), Vector3(0.75, y, 0)], [r[0], r[1] + r[3] * 0.25, r[2], r[3] * 0.4], 0.0, 1.0, _tint(rng, 0.06) * 0.85, [0.2, 0.2],
			Vector2(0, row * 0.5), Vector3.UP, k == 0)


# A piece of the corn row picture `len` metres wide, starting anywhere in it.
static func _row_card(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, yaw: float, len: float, h: float, r: Array, bright: float) -> void:
	var side := Vector3(cos(yaw), 0, sin(yaw)) * len * 0.5
	var share := minf(len / 3.4, 1.0)
	var part := [r[0] + r[2] * rng.randf_range(0.0, 1.0 - share), r[1], r[2] * share, r[3]]
	var lean := Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.05, 0.05))
	_quad(st, [at - side, at + side, at + side + lean + Vector3.UP * h, at - side + lean + Vector3.UP * h], part, 0.0, 1.0, _tint(rng, 0.13) * bright, [0.2, 0.2],
		Vector2(at.x, at.z), Vector3(-side.z, 0, side.x).normalized(), rng.randf() < 0.5)


static func _corn(st: SurfaceTool, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var row := float(p.row_m)
	for x: float in [-ROW_X, ROW_X]:
		var z := rng.randf_range(0.0, 0.2)
		while z < row:
			if rng.randf() > 0.06:  # a gap now and then
				_corn_plant(st, rng, Vector3(x + rng.randf_range(-0.05, 0.05), 0, z), rng.randf_range(float(p.plant_h_m[0]), float(p.plant_h_m[1])))
			z += rng.randf_range(0.3, 0.52)


static func _corn_plant(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, h: float) -> void:
	var root := Vector2(at.x, at.z)
	var dry := rng.randf()
	var tint := _tint(rng, 0.1)
	var snap := rng.randf_range(0.18, 0.62)
	var top := at + Vector3(rng.randf_range(-0.09, 0.09), h - 0.28, rng.randf_range(-0.09, 0.09))
	var stalk: Array = _reg["corn_stalk"]
	var ys := [0.0, snap / (h - 0.28), 1.0]
	var brk := snap / 2.0
	for s in 2:
		var a := at.lerp(top, ys[s])
		var b := at.lerp(top, ys[s + 1])
		var ra: float = 0.017 - 0.006 * ys[s]
		var rb: float = 0.017 - 0.008 * float(ys[s + 1])
		for k in 3:
			var d0 := Vector3(cos(k * TAU / 3), 0, sin(k * TAU / 3))
			var d1 := Vector3(cos((k + 1) * TAU / 3), 0, sin((k + 1) * TAU / 3))
			_quad(st, [a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb], [stalk[0] + k * 32.0, stalk[1], 32.0, stalk[3]], ys[s], ys[s + 1], tint, [brk, brk], root, (d0 + d1).normalized())
	var n := rng.randi_range(6, 8)
	var plane := rng.randf_range(-0.7, 0.7)  # corn leaves stand in one plane, left and right
	for k in n:
		var f := 0.17 + 0.78 * k / n
		var from := at.lerp(top, f)
		var yaw := plane + (PI if k % 2 == 0 else 0.0) + rng.randf_range(-0.35, 0.35)
		var out := Vector3(cos(yaw), 0, sin(yaw))
		var pic := 3 if f < 0.32 else (rng.randi_range(1, 3) if dry > 0.55 else rng.randi_range(0, 2))
		var length := rng.randf_range(0.6, 0.85) * (1.0 - 0.35 * absf(f - 0.5))
		var droop := rng.randf_range(1.5, 2.1) if pic < 3 else rng.randf_range(2.1, 2.7)
		var w := rng.randf_range(0.075, 0.1)
		var side := Vector3(-out.z, 0, out.x) * w * 0.5
		var twist := rng.randf_range(-0.5, 0.5)
		var pt := from
		var ang := rng.randf_range(0.35, 0.6)  # from upright
		_minor = k % 2 == 1
		var t := _tint(rng, 0.12)
		var reg: Array = _reg["corn_leaf_%d" % pic]
		for s in 4:
			var a2 := ang + droop / 4.0 * (s + 1) * 0.55
			var nx := pt + (out * sin(a2) + Vector3.UP * cos(a2)) * length / 4.0
			var s0 := side.rotated(out, twist * s / 4.0)
			var s1 := side.rotated(out, twist * (s + 1) / 4.0)
			_quad(st, [pt - s0, pt + s0, nx + s1, nx - s1], reg, s / 4.0, (s + 1) / 4.0, t, [brk, brk], root, (Vector3.UP * sin(a2) - out * cos(a2)).normalized())
			ang = a2
			pt = nx
	_minor = false
	if rng.randf() < 0.85:  # the ear, on a short shank half way up, hanging a little when ripe
		var from := at.lerp(top, rng.randf_range(0.4, 0.5))
		var yaw := plane + (0.0 if rng.randf() < 0.5 else PI)
		var out := Vector3(cos(yaw), 0, sin(yaw))
		var hang := rng.randf_range(0.35, 2.3) if rng.randf() < 0.5 else rng.randf_range(0.3, 0.6)
		var way := out * sin(hang) + Vector3.UP * cos(hang)
		var a := from + out * 0.012
		var b := a + way * rng.randf_range(0.25, 0.31)
		var s0 := Vector3(-out.z, 0, out.x) * 0.043
		var s1 := s0.rotated(way, PI * 0.5)
		var ear: Array = _reg["corn_ear_%d" % (1 if rng.randf() < 0.25 else 0)]
		_quad(st, [a - s0, a + s0, b + s0, b - s0], ear, 0.0, 1.0, tint, [brk, brk], root, (out + Vector3.UP * 0.4).normalized())
		_quad(st, [a - s1, a + s1, b + s1, b - s1], ear, 0.0, 1.0, tint, [brk, brk], root, (s0.normalized() + Vector3.UP * 0.4).normalized())
	var tas: Array = _reg["tassel"]
	for k in 2:
		var yaw := plane + k * PI * 0.5
		var s0 := Vector3(cos(yaw), 0, sin(yaw)) * 0.11
		var up := top + Vector3.UP * 0.42
		_quad(st, [top - s0, top + s0, up + s0, up - s0], tas, 0.0, 1.0, tint, [brk, brk], root, Vector3(-s0.z, 0, s0.x).normalized())


static func _soy(st: SurfaceTool, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var row := float(p.row_m)
	for x: float in [-ROW_X, ROW_X]:
		var z := rng.randf_range(0.05, 0.25)
		while z < row:
			var h := rng.randf_range(float(p.plant_h_m[0]), float(p.plant_h_m[1]))
			var at := Vector3(x + rng.randf_range(-0.05, 0.05), 0, z)
			var pic := "soy_%d" % (1 if rng.randf() < 0.35 else 0)
			var t := _tint(rng, 0.14)
			var yaw := rng.randf() * TAU
			for k in 2:
				_card(st, at, yaw + k * PI * 0.5, h, pic, rng.randf_range(-0.2, 0.2), t, Vector2(at.x, at.z), 1, 1.0, rng.randf() < 0.5)
			var top := Vector3(at.x, h * 0.72, at.z)  # leaves seen from above
			var s := Vector3(cos(yaw), 0.25, sin(yaw)) * h * 0.5
			var u := Vector3(-sin(yaw), -0.2, cos(yaw)) * h * 0.45
			_quad(st, [top - s - u, top + s - u, top + s + u, top - s + u], _reg[pic], 0.25, 1.0, t, [1.0, 1.0], Vector2(at.x, at.z), Vector3.UP)
			z += rng.randf_range(0.3, 0.42)


static func _soy_far(st: SurfaceTool, p: Dictionary) -> void:
	var row := float(p.row_m)
	var h := float(p.plant_h_m[1])
	var n := 8
	for x: float in [-ROW_X, ROW_X]:
		for k in n:
			var z0 := row * k / n
			var z1 := row * (k + 1) / n
			var t := Color(0.95 + 0.1 * (k % 3), 1.0, 0.95)
			_quad(st, [Vector3(x - 0.2, 0, z0), Vector3(x - 0.2, 0, z1), Vector3(x + 0.2, h, z1), Vector3(x + 0.2, h, z0)], _reg["soy_%d" % (k % 2)], 0.0, 1.0, t, [0.2, 0.2], Vector2(x, (z0 + z1) * 0.5), Vector3.UP)
