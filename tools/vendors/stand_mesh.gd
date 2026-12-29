# StandMesh - D-222 the shape tools for the vendors' stands: KhsMesh (boxes, turned shapes, tubes, letters with the worn materials' vertex data,
# one mesh per material) plus places (push / pop), cloth with folds, bevelled boxes, the game's own item models as goods, library models, guns
# and solid boxes. Metres, y up, the stand's front looks to -z. Tool time only.
# Depends on: KhsMesh, StandMaterials, PropStream, ItemModel, data/art/prop_catalog.json.
extends "res://tools/landmarks/khs/khs_mesh.gd"

const Materials := preload("res://tools/vendors/stand_materials.gd")
const FAR := {"cloth": 170.0, "metal": 150.0, "iron": 170.0, "wood": 140.0, "painted": 140.0, "velvet": 140.0, "ink": 60.0, "paper": 60.0, "goods": 45.0,
	"shiny": 40.0, "clear": 40.0, "rubber": 90.0, "steel": 80.0, "plastic": 90.0, "leather": 60.0, "board": 90.0, "rug": 70.0, "glow": 60.0, "Bulbs": 110.0}
const SHADOWS := ["cloth", "iron", "wood", "painted", "velvet", "metal"]

var root := Node3D.new()
var body := StaticBody3D.new()
var props := PropStream.new()
var rng := RandomNumberGenerator.new()
var _stack: Array[Transform3D] = []
static var _catalog: Dictionary = {}


func _init(rng_seed := 7) -> void:
	rng.seed = rng_seed
	props.name = "Props"


# --- where and what colour --------------------------------------------------------------------------------------------

func push(p: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	_stack.append(frame)
	frame = frame * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll))), p)


func pop() -> void:
	frame = _stack.pop_back()


# The colour of what comes next, a little different every time (by = how much).
func tint(c: Color, by := 0.08) -> void:
	var f := rng.randf_range(1.0 - by, 1.0 + by)
	col = Color(clampf(c.r * f, 0, 1), clampf(c.g * f, 0, 1), clampf(c.b * f, 0, 1))


# --- shapes ------------------------------------------------------------------------------------------------------------

func bx(c: Vector3, size: Vector3, mat: String, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	tbox(c, size, mat, deg_to_rad(yaw), deg_to_rad(pitch), deg_to_rad(roll))


# A box with rounded edges (coolers, cushions, sacks): an ellipsoid-cornered shell. r = corner radius.
func soft(c: Vector3, size: Vector3, r: float, mat: String, yaw := 0.0, pitch := 0.0, roll := 0.0, n := 3) -> void:
	push(c, yaw, pitch, roll)
	var core := (size * 0.5 - Vector3.ONE * r).max(Vector3.ZERO)
	var s := st(mat)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var steps := 2 * n + 1
			var at := func(i: int, j: int) -> Array:
				var d := Vector3.ZERO
				d[ax] = sg
				d[u] = _corner(i, n)
				d[v] = _corner(j, n)
				var nn := d.normalized()
				var p := Vector3.ZERO
				p[ax] = sg * core[ax]
				p[u] = core[u] * (-1.0 if i <= n else 1.0)
				p[v] = core[v] * (-1.0 if j <= n else 1.0)
				return [p + nn * r, nn]
			for i in steps:
				for j in steps:
					var q := [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
					var order := [0, 2, 1, 0, 3, 2] if sg > 0.0 else [0, 1, 2, 0, 2, 3]
					for k: int in order:
						vert(s, q[k][0], q[k][1], Vector2.ZERO)
					tris += 2
	pop()


# tan of the corner angle for grid line i of 0..2n+1 (the two middle lines bound the flat part)
static func _corner(i: int, n: int) -> float:
	return -tan(PI / 4.0 * float(n - i) / n) if i <= n else tan(PI / 4.0 * float(i - n - 1) / n)


func pipe(a: Vector3, b: Vector3, r: float, mat: String, sides := 7) -> void:
	tube(PackedVector3Array([a, b]), r, mat, sides)


# Square section bar between two points.
func bar(a: Vector3, b: Vector3, w: float, mat: String, d := 0.0) -> void:
	var z := (b - a).normalized()
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).cross(z).normalized()
	var keep := frame
	frame = frame * Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)
	var h := Vector3(w, d if d > 0.0 else w, a.distance_to(b)) * 0.5
	box(-h, h, mat)
	frame = keep


func turned(c: Vector3, prof: Array, mat: String, segs := 14) -> void:
	var p := PackedVector2Array()
	for q: Array in prof:
		p.append(Vector2(maxf(0.0005, q[0]), q[1]))
	lathe(c, p, segs, mat)


# Cloth: at(u, v) for u, v in 0..1 -> place; paint(u, v) -> colour of each little square. Shaded round, seen from both sides.
func cloth(at: Callable, nu: int, nv: int, mat: String, paint: Callable) -> void:
	var s := st(mat)
	var e := 0.002
	var p := []
	var n := []
	for i in nu + 1:
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			p.append(at.call(u, v))
			var du: Vector3 = at.call(minf(u + e, 1.0), v) - at.call(maxf(u - e, 0.0), v)
			var dv: Vector3 = at.call(u, minf(v + e, 1.0)) - at.call(u, maxf(v - e, 0.0))
			var nn := du.cross(dv)
			n.append(nn.normalized() if nn.length() > 1e-9 else Vector3.UP)
	for i in nu:
		for j in nv:
			col = paint.call((i + 0.5) / nu, (j + 0.5) / nv)
			if col.a <= 0.0:   # a hole
				continue
			var a := i * (nv + 1) + j
			var b := a + nv + 1
			for k: int in [a, b + 1, b, a, a + 1, b + 1]:
				vert(s, p[k], n[k], Vector2.ZERO)
			tris += 2


# --- things ------------------------------------------------------------------------------------------------------------

# One of the game's items, as it lies on the inventory mat. at = where it stands, yaw in degrees.
func goods(id: String, at: Vector3, yaw := 0.0, sc := 1.0, pitch := 0.0, roll := 0.0) -> void:
	var m := ItemModel.build(id, str(ItemDB.get_item(id).category))
	push(at, yaw, pitch, roll)
	col = Color.WHITE
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != m:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		add_mesh(mi.mesh, Transform3D(Basis().scaled(Vector3.ONE * sc), Vector3.ZERO) * xf, "goods", true)
	pop()
	m.free()


# A library model standing at `at`; tilt = [pitch, roll].
func prop(id: String, at: Vector3, yaw := 0.0, sc := 1.0, vis := 32.0, tilt := Vector2.ZERO, shadows := false) -> void:
	if _catalog.is_empty():
		_catalog = DataLoader.load_json("res://data/art/prop_catalog.json").models
	var m: Dictionary = _catalog.get(id, {})
	if m.is_empty():
		push_error("stands: no prop '%s'" % id)
		return
	var b := Basis.from_euler(Vector3(deg_to_rad(tilt.x), deg_to_rad(yaw), deg_to_rad(tilt.y))).scaled(Vector3.ONE * sc)
	var c: Array = m.centre
	props.add(str(m.path), frame * Transform3D(b.scaled(Vector3.ONE * float(m.get("base", 1.0))), at - b * Vector3(c[0], c[1], c[2])), shadows, vis)


# One of the game's guns: at = its grip, yaw = where the muzzle points (0 = -z), roll 90 = flat on its side.
func gun(id: String, at: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0, vis := 32.0) -> void:
	var b := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll)))
	props.add("res://assets/weapons/real/%s.glb" % id, frame * Transform3D(b, at), false, vis)


# An item hung up: its long side upright, the face it shows on the mat to the front.
func hang(id: String, at: Vector3, sc := 1.0, roll := 0.0) -> void:
	var keep := frame
	frame = frame * Transform3D(Basis(Vector3.BACK, deg_to_rad(roll)) * Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT), at)
	goods(id, Vector3.ZERO, 0.0, sc)
	frame = keep


# Flat letters (painted): middle at `at`, read from the side yaw looks to (0 = from +z), h = height of a capital; smaller when wider than `most`.
func words(text: String, font: String, h: float, at: Vector3, yaw := 180.0, pitch := 0.0, roll := 0.0, most := 0.0, mat := "ink") -> void:
	push(at, yaw, pitch, roll)
	if most > 0.0:
		var f := load("res://assets/fonts/%s.ttf" % font) as Font
		h = minf(h, h * most / (f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * h / 23.0))
	letters(text, font, h, 0.0, Transform3D.IDENTITY, mat, mat)
	pop()


# As KhsMesh.letters, from a font twice as big: at 32 px Godot leaves out some letters (the T, 5 and 7 of rye).
func letters(text: String, font: String, h: float, depth: float, xf: Transform3D, face: String, side: String) -> float:
	var tm := TextMesh.new()
	tm.text = text
	tm.font = load("res://assets/fonts/%s.ttf" % font)
	tm.font_size = 64
	tm.pixel_size = h / 46.0
	tm.depth = depth
	tm.curve_step = 7.0
	var arr := tm.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(V.size()))
	for t in I.size() / 3:
		var nz := N[I[t * 3]].z
		if nz < -0.5:
			continue
		var s := st(face if nz > 0.5 else side)
		for j in 3:
			vert(s, xf * V[I[t * 3 + j]], xf.basis * N[I[t * 3 + j]], Vector2.ZERO)
		tris += 1
	return tm.get_aabb().size.x


func solid(c: Vector3, size: Vector3, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.transform = frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), c)
	body.add_child(cs)


# Where the night lamp hangs (StandLooks puts the light there).
func lamp(at: Vector3) -> void:
	var m := Marker3D.new()
	m.name = "Lamp"
	m.position = frame * at
	root.add_child(m)


# A string of bulbs between two points.
func lights(a: Vector3, b: Vector3, sag := 0.12, n := 7) -> void:
	var line_pts := swag(a, b, sag, n * 2)
	col = Color(0.08, 0.08, 0.08)
	tube(line_pts, 0.004, "rubber", 3)
	for i in range(1, line_pts.size() - 1, 2):
		var p := line_pts[i]
		col = Color(0.1, 0.1, 0.1)
		cyl(p - Vector3(0, 0.035, 0), 0.012, 0.035, "rubber", 5)
		turned(p - Vector3(0, 0.095, 0), [[0.0, 0.0], [0.02, 0.012], [0.027, 0.032], [0.018, 0.052], [0.011, 0.06]], "Bulbs", 7)


# Writes world/vendors/<id>.scn and <id>_solid.scn. Returns what it cost.
func save(id: String) -> String:
	var opts := {}
	for m: String in FAR:
		opts[m] = {"visible_m": FAR[m], "shadows": m in SHADOWS}
	var mats := Materials.make()
	var n := finish(root, mats, opts)
	root.name = "Look"
	if not props.props.is_empty():
		root.add_child(props)
	for c: Node in root.get_children():
		c.owner = root
	var a := PackedScene.new()
	a.pack(root)
	var e1 := ResourceSaver.save(a, "res://world/vendors/%s.scn" % id, ResourceSaver.FLAG_COMPRESS)
	body.name = "Solid"
	for c in body.get_children():
		c.owner = body
	var b := PackedScene.new()
	b.pack(body)
	var e2 := ResourceSaver.save(b, "res://world/vendors/%s_solid.scn" % id, ResourceSaver.FLAG_COMPRESS)
	var out := "STAND %s: %d triangles, %d meshes, %d models, %d solids%s" % [id, tris, n, props.props.size(), body.get_child_count(),
		"" if e1 == OK and e2 == OK else "  SAVE FAILED"]
	root.free()
	body.free()
	return out
