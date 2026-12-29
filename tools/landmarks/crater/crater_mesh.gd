# CraterMesh - D-224 C: the shape tools for everything that stands or lies in the bomb crater (trucks, the bomber, camp, poles, trees): KhsMesh (worn
# materials, tint per piece) plus skins laid over ribs (loft), bent sheets, wheels, and boxes for the collider. One mesh per material and zone, so what
# is far from the camera is culled zone by zone. Tool time only. Depends on: KhsMesh, shaders/worn_tint.gdshader.
extends "res://tools/landmarks/khs/khs_mesh.gd"

var zone := ""                    # appended to the material's name
var body: StaticBody3D            # where solid() puts its shapes
var rng := RandomNumberGenerator.new()


func st(mat: String) -> SurfaceTool:
	return super(mat + "@" + zone if zone != "" and not mat.contains("@") else mat)


func place(xf: Transform3D) -> Transform3D:
	var was := frame
	frame = xf
	return was


func tint(r: float, g: float, b: float) -> void:
	col = Color(r, g, b)


# --- solids ---

func solid(xf: Transform3D, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.transform = frame * xf
	c.name = "S%d" % body.get_child_count()
	body.add_child(c)


func solid_box(lo: Vector3, hi: Vector3) -> void:
	solid(Transform3D(Basis(), (lo + hi) * 0.5), hi - lo)


func solid_hull(pts: PackedVector3Array) -> void:
	var c := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	var out := PackedVector3Array()
	for p in pts:
		out.append(frame * p)
	s.points = out
	c.shape = s
	c.name = "H%d" % body.get_child_count()
	body.add_child(c)


# --- skins ---

# A skin over ribs: rings = [[points...], ...] of equal length, each going round the same way (clockwise seen from the first ring towards the last). Smooth
# shaded along and round; skip(i, j) -> true leaves a pane out (windows, holes). both = also seen from inside.
func loft(rings: Array, mat: String, closed := true, both := false, skip := Callable()) -> void:
	var m: int = (rings[0] as PackedVector3Array).size()
	var n := rings.size()
	var nor := []
	for i in n:
		var row := PackedVector3Array()
		for j in m:
			var a: Vector3 = rings[i][(j + 1) % m if closed else mini(j + 1, m - 1)] - rings[i][(j - 1 + m) % m if closed else maxi(j - 1, 0)]
			var b: Vector3 = rings[mini(i + 1, n - 1)][j] - rings[maxi(i - 1, 0)][j]
			var v := b.cross(a)
			row.append(v.normalized() if v.length_squared() > 1e-10 else Vector3.UP)
		nor.append(row)
	var s := st(mat)
	_tan = Vector3.RIGHT
	for i in n - 1:
		for j in (m if closed else m - 1):
			if skip.is_valid() and skip.call(i, j):
				continue
			var k := (j + 1) % m
			var p := [rings[i][j], rings[i + 1][j], rings[i + 1][k], rings[i][k]]
			var q := [nor[i][j], nor[i + 1][j], nor[i + 1][k], nor[i][k]]
			_a = 0.51 + 0.49 * fposmod((i * 7 + j * 3) * 0.618034, 1.0)
			for t: int in [0, 2, 1, 0, 3, 2]:
				vert(s, p[t], q[t], Vector2.ZERO)
			if both:
				for t: int in [0, 1, 2, 0, 2, 3]:
					vert(s, p[t], -q[t], Vector2.ZERO)
			tris += 4 if both else 2
	_a = 0.0


# A bent sheet: grid[i][j] points; holes(i, j) leaves panes out. Seen from both sides.
func sheet(grid: Array, mat: String, holes := Callable()) -> void:
	var rows := []
	for r: Variant in grid:
		rows.append(PackedVector3Array(r))
	loft(rows, mat, false, true, holes)


# An ellipse with corners rounded by `square` (1 = ellipse, 4 = nearly a box), in the plane across +z at z.
static func oval(c: Vector3, rx: float, ry: float, n: int, square := 1.0, turn := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := -TAU * i / n + turn
		var x := cos(a)
		var y := sin(a)
		out.append(c + Vector3(signf(x) * pow(absf(x), 1.0 / square) * rx, signf(y) * pow(absf(y), 1.0 / square) * ry, 0.0))
	return out


# A flat cap over a ring (fan).
func cap(ring_: PackedVector3Array, mat: String, flip := false) -> void:
	var c := Vector3.ZERO
	for p in ring_:
		c += p / ring_.size()
	var s := st(mat)
	for i in ring_.size():
		var a := ring_[i]
		var b := ring_[(i + 1) % ring_.size()]
		var t := [c, b, a] if flip else [c, a, b]
		var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
		for p: Vector3 in t:
			vert(s, p, n, Vector2.ZERO)
		tris += 1


# A straight bar of rectangular section.
func bar(a: Vector3, b: Vector3, w: float, h: float, mat: String) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var z := d.normalized()
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.FORWARD).cross(z).normalized()
	var was := frame
	frame = frame * Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)
	box(Vector3(-w, -h, -d.length()) * 0.5, Vector3(w, h, d.length()) * 0.5, mat)
	frame = was


# A tapering, crooked stick: tree trunks, stumps of branches, torn pipes.
func stick(pts: PackedVector3Array, r0: float, r1: float, mat: String, sides := 6) -> void:
	var rings := []
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := u.cross(d)
		var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
		var ring_ := PackedVector3Array()
		for k in sides:
			var t := TAU * k / sides
			ring_.append(pts[i] + (u * cos(t) + w * sin(t)) * r * (1.0 + 0.14 * sin(k * 2.4 + i)))
		rings.append(ring_)
	loft(rings, mat)
	cap(rings[-1], mat)


# A lorry wheel standing upright, its axle along x, middle at c. flat_ = how far the tyre has sunk in (m).
func wheel(c: Vector3, r: float, w: float, mat: String, tyre: Color, rim: Color, burst := 0.0) -> void:
	var was := frame
	frame = frame * Transform3D(Basis(Vector3.FORWARD, PI * 0.5).rotated(Vector3.RIGHT, c.z * 3.1), c)
	if burst > 0.0:
		frame = was * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), c)
	var keep := col
	col = tyre
	var h := w * 0.5
	if burst < 0.9:
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(r * 0.60, -h * 0.75), Vector2(r * 0.86, -h), Vector2(r * 0.97, -h * 0.82), Vector2(r, -h * 0.45), Vector2(r, h * 0.45), Vector2(r * 0.97, h * 0.82), Vector2(r * 0.86, h), Vector2(r * 0.60, h * 0.75)]), 18, mat)
	col = rim
	lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -h * 0.25), Vector2(r * 0.22, -h * 0.3), Vector2(r * 0.24, -h * 0.62), Vector2(r * 0.40, -h * 0.5), Vector2(r * 0.56, -h * 0.78), Vector2(r * 0.62, -h * 0.8)]), 14, mat, 0.0, TAU, true)
	lathe(Vector3.ZERO, PackedVector2Array([Vector2(r * 0.62, h * 0.8), Vector2(r * 0.56, h * 0.78), Vector2(r * 0.40, h * 0.35), Vector2(r * 0.2, h * 0.42), Vector2(r * 0.12, h * 0.62), Vector2(0.001, h * 0.62)]), 14, mat)
	col = keep
	frame = was
