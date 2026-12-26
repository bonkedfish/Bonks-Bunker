# BarMesh - D-218 the shape tools of the four raider bars: CasinoRoomMesh (quads, turned shapes, tubes, bulbs, letters; one mesh per material) plus
# what a two-storey bar needs: a zone (street / ground / second floor) so each storey is its own set of meshes and culls, boxes that show their own
# piece of the wood, wall faces with holes, posters and stains from the atlases, cushions, and solids and library models beside the drawing.
# Tool time only. Depends on: CasinoRoomMesh, LandmarkKit (collision), PropStream, data/art/prop_catalog.json, assets/bars.
class_name BarMesh
extends CasinoRoomMesh

const UPRIGHT := true

var k: LandmarkKit
var props: PropStream
var rng: RandomNumberGenerator
var zone := "g"            # "out" | "g" | "s": suffix of the mesh names
var fy := 0.12             # floor of the storey being built
var turn := false          # the grain of wood runs upright
var _cut := 1.0
var _stack: Array[Transform3D] = []


func st(mat: String) -> SurfaceTool:
	return super.st(mat.trim_suffix("_out") + "_" + zone)  # the casino's own pieces ask for "x_out"


# --- where ------------------------------------------------------------------------------------------------------

# Everything until pop() is placed at p, turned by yaw degrees (0 = the thing's front looks to -z).
func push(p: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	_stack.append(frame)
	frame = frame * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll))), p)


func pop() -> void:
	frame = _stack.pop_back()


func tint(red: float, green := -1.0, blue := -1.0) -> void:
	col = Color(red, green if green >= 0.0 else red, blue if blue >= 0.0 else red)


func vary(c: Color, by := 0.12) -> void:
	var f := rng.randf_range(1.0 - by, 1.0 + by)
	col = Color(c.r * f, c.g * f, c.b * f)


func plain() -> void:
	col = Color.WHITE
	uv2 = Vector2.ZERO


# --- drawing ----------------------------------------------------------------------------------------------------

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: String, uv := Rect2()) -> void:
	if not edge_mats.has(mat) or uv.size != Vector2.ZERO:
		super.quad(a, b, c, d, mat, uv)
		return
	var n := (b - a).cross(d - a).normalized()
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	if w < 0.0005 or h < 0.0005:
		return
	var t := [Vector2(0, h), Vector2(w, h), Vector2(w, 0), Vector2(0, 0)]
	var p := [a, b, c, d]
	var s := st(mat)
	var keep := uv2
	var keep_a := col.a
	# the grain follows the long side of a piece unless told otherwise
	uv2 = Vector2(-w if (turn != (h > w * 1.6)) else w, h)
	col.a = _cut
	for i: int in [0, 2, 1, 0, 3, 2]:
		vert(s, p[i], n, t[i])
	uv2 = keep
	col.a = keep_a
	tris += 2


func box(lo: Vector3, hi: Vector3, mat: String, bottom := true) -> void:
	_cut = rng.randf()
	super.box(lo, hi, mat, bottom)
	_cut = 1.0


# A box by its middle, turned (degrees).
func bx(c: Vector3, size: Vector3, mat: String, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	tbox(c, size, mat, deg_to_rad(yaw), deg_to_rad(pitch), deg_to_rad(roll))


# A box with bevelled long edges (table tops, cushions, frames): 3 slabs that step in by e.
func soft(c: Vector3, size: Vector3, e: float, mat: String, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	var keep := frame
	frame = frame * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll))), c)
	var h := size * 0.5
	var i := h - Vector3.ONE * e
	var s := st(mat)
	_cut = rng.randf()
	# 6 faces + 12 bevels + 8 corners from the 24 inner points
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var q := []
			for m: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[ax] = sg * h[ax]
				p[u] = m.x * i[u]
				p[v] = m.y * i[v]
				q.append(p)
			var n := Vector3.ZERO
			n[ax] = sg
			_poly(s, q, [n, n, n, n], mat)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sv: float in [-1.0, 1.0]:
				var a := Vector3.ZERO; var b := Vector3.ZERO
				a[u] = su * h[u]; a[v] = sv * i[v]
				b[u] = su * i[u]; b[v] = sv * h[v]
				var na := Vector3.ZERO; var nb := Vector3.ZERO
				na[u] = su; nb[v] = sv
				var q := []
				for e2: Array in [[a, -1.0], [a, 1.0], [b, 1.0], [b, -1.0]]:
					var p: Vector3 = e2[0]
					p[ax] = float(e2[1]) * i[ax]
					q.append(p)
				_poly(s, q, [na, na, nb, nb], mat)
	for c8 in 8:
		var sg := Vector3(1 if c8 & 1 else -1, 1 if c8 & 2 else -1, 1 if c8 & 4 else -1)
		var q := [Vector3(sg.x * h.x, sg.y * i.y, sg.z * i.z), Vector3(sg.x * i.x, sg.y * h.y, sg.z * i.z), Vector3(sg.x * i.x, sg.y * i.y, sg.z * h.z)]
		_poly(s, q, [Vector3(sg.x, 0, 0), Vector3(0, sg.y, 0), Vector3(0, 0, sg.z)], mat)
	_cut = 1.0
	frame = keep


# A convex polygon with its own normals, winding put right; UV = flattened along the main axis, metres.
func _poly(s: SurfaceTool, p: Array, n: Array, _mat: String) -> void:
	var g: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3))
	var mid := Vector3.ZERO
	for q: Vector3 in n:
		mid += q
	var flip := g.dot(mid) > 0.0
	var ax := absf(mid.x) > maxf(absf(mid.y), absf(mid.z))
	var ay := absf(mid.y) >= absf(mid.z)
	var keep_a := col.a
	col.a = _cut
	for i in range(1, p.size() - 1):
		for j: int in ([0, i + 1, i] if flip else [0, i, i + 1]):
			var q: Vector3 = p[j]
			vert(s, q, n[j], Vector2(q.z, q.y) if ax else (Vector2(q.x, q.z) if ay else Vector2(q.x, q.y)))
		tris += 1
	col.a = keep_a


# Horizontal cylinder / pipe by its ends.
func pipe(a: Vector3, b: Vector3, rad: float, mat: String, sides := 8, caps := false) -> void:
	tube(PackedVector3Array([a, b]), rad, mat, sides)
	if caps:
		for e: Array in [[a, (a - b).normalized()], [b, (b - a).normalized()]]:
			var n: Vector3 = e[1]
			var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var w := n.cross(u)
			var s := st(mat)
			for i in sides:
				var t0 := TAU * i / sides
				var t1 := TAU * (i + 1) / sides
				_poly(s, [e[0], e[0] + (u * cos(t0) + w * sin(t0)) * rad, e[0] + (u * cos(t1) + w * sin(t1)) * rad], [n, n, n], mat)


# Turned shape given as [[r, y], ...].
func turned(c: Vector3, prof: Array, mat: String, segs := 14, inside := false) -> void:
	var p := PackedVector2Array()
	for q: Array in prof:
		p.append(Vector2(maxf(0.001, q[0]), q[1]))
	lathe(c, p, segs, mat, 0.0, TAU, inside)


# --- walls: a face runs along x or z at `at`, looking to dir (+1 / -1); s = the coordinate along it, d = metres out of the wall ------------------

static func wall_pt(axis: String, at: float, dir: float, s: float, y: float, d: float) -> Vector3:
	return Vector3(s, y, at + dir * d) if axis == "x" else Vector3(at + dir * d, y, s)


func wbox(w: Array, s0: float, s1: float, y0: float, y1: float, d0: float, d1: float, mat: String) -> void:
	var a := wall_pt(w[0], w[1], w[2], s0, y0, d0)
	var b := wall_pt(w[0], w[1], w[2], s1, y1, d1)
	box(a.min(b), a.max(b), mat)


func wquad(w: Array, s0: float, s1: float, y0: float, y1: float, d: float, mat: String, uv := Rect2()) -> void:
	# the viewer's right is +s for (x, +) and (z, -)
	var right := (str(w[0]) == "x") == (float(w[2]) > 0.0)
	var l := s0 if right else s1
	var e := s1 if right else s0
	quad(wall_pt(w[0], w[1], w[2], l, y0, d), wall_pt(w[0], w[1], w[2], e, y0, d), wall_pt(w[0], w[1], w[2], e, y1, d), wall_pt(w[0], w[1], w[2], l, y1, d), mat, uv)


# A big wall face with holes [s0, s1, y0, y1]; the picture runs on through it in metres.
func wface(w: Array, s0: float, s1: float, y0: float, y1: float, d: float, mat: String, holes: Array = []) -> void:
	var ys := [y0, y1]
	for h: Array in holes:
		for y: float in [float(h[2]), float(h[3])]:
			if y > y0 + 0.001 and y < y1 - 0.001:
				ys.append(y)
	ys.sort()
	for i in ys.size() - 1:
		var a := float(ys[i])
		var b := float(ys[i + 1])
		if b - a < 0.002:
			continue
		var cuts: Array = holes.filter(func(h: Array) -> bool: return float(h[2]) < b - 0.001 and float(h[3]) > a + 0.001 and float(h[1]) > s0 and float(h[0]) < s1)
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		var s := s0
		for h: Array in cuts + [[s1, s1]]:
			if float(h[0]) > s + 0.002:
				var e := minf(float(h[0]), s1)
				wquad(w, s, e, a, b, d, mat, Rect2(s, -b, e - s, b - a))
			s = maxf(s, float(h[1]))


# A run of trim along a wall, broken at the holes that cut its height.
func wtrim(w: Array, s0: float, s1: float, y0: float, y1: float, d0: float, d1: float, mat: String, holes: Array = []) -> void:
	var cuts: Array = holes.filter(func(h: Array) -> bool: return float(h[2]) < y1 - 0.001 and float(h[3]) > y0 + 0.001)
	cuts.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var s := s0
	for h: Array in cuts + [[s1, s1]]:
		var e := minf(float(h[0]), s1)
		if e > s + 0.02:
			wbox(w, s, e, y0, y1, d0, d1, mat)
		s = maxf(s, float(h[1]))


# A level face over rect [x0, z0, x1, z1] with holes (Rect2 x, z); down = seen from below.
func level(rect: Array, y: float, mat: String, holes: Array = [], down := false) -> void:
	var zs := [float(rect[1]), float(rect[3])]
	for h: Rect2 in holes:
		for z: float in [h.position.y, h.end.y]:
			if z > zs[0] and z < float(rect[3]):
				zs.append(z)
	zs.sort()
	for i in zs.size() - 1:
		var a := float(zs[i])
		var b := float(zs[i + 1])
		if b - a < 0.002:
			continue
		var cuts: Array = holes.filter(func(h: Rect2) -> bool: return h.position.y < b - 0.001 and h.end.y > a + 0.001)
		cuts.sort_custom(func(p: Rect2, q: Rect2) -> bool: return p.position.x < q.position.x)
		var x := float(rect[0])
		for h: Rect2 in cuts + [Rect2(float(rect[2]), 0, 0, 0)]:
			if h.position.x > x + 0.002:
				flat(x, a, minf(h.position.x, float(rect[2])), b, y, mat, down)
			x = maxf(x, h.end.x)


# --- pictures ---------------------------------------------------------------------------------------------------

# Poster `cell` (0..23) of assets/bars/art.png, w wide, middle at c on a surface looking to n; roll in degrees; frame = a material for a frame.
func art(c: Vector3, n: Vector3, w: float, cell: int, roll := 0.0, framed := "") -> void:
	var h := w * 1.5
	var x := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
	var keep := frame
	frame = keep * Transform3D(Basis(x, n.cross(x), n) * Basis(Vector3.BACK, deg_to_rad(roll)), c)
	var u := Rect2((cell % 6) * 341.0 / 2048.0 + 0.002, (cell / 6) * 0.25 + 0.002, 341.0 / 2048.0 - 0.004, 0.246)
	super.quad(Vector3(-w * 0.5, -h * 0.5, 0.012), Vector3(w * 0.5, -h * 0.5, 0.012), Vector3(w * 0.5, h * 0.5, 0.012), Vector3(-w * 0.5, h * 0.5, 0.012), "art", u)
	if framed != "":
		for e: Array in [[-w * 0.5 - 0.05, -h * 0.5 - 0.05, w * 0.5 + 0.05, -h * 0.5], [-w * 0.5 - 0.05, h * 0.5, w * 0.5 + 0.05, h * 0.5 + 0.05], [-w * 0.5 - 0.05, -h * 0.5, -w * 0.5, h * 0.5], [w * 0.5, -h * 0.5, w * 0.5 + 0.05, h * 0.5]]:
			box(Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.04), framed)
	frame = keep


# Stain `cell` (0..15) of assets/bars/marks.png: 0 water ring, 1 drips, 2 old splat, 3 scuffs, 4 bullet holes, 5 soot, 6 cracks, 7 tally, 8 X, 9 crown,
# 10 dust, 11 cobweb (corner top left), 12 arrow down, 13 boot prints, 14 grime, 15 scrawl.
func mark(c: Vector3, n: Vector3, w: float, h: float, cell: int, roll := 0.0, flip := false) -> void:
	var x := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
	var keep := frame
	var keep_c := col
	col = Color.WHITE
	frame = keep * Transform3D(Basis(x, n.cross(x), n) * Basis(Vector3.BACK, deg_to_rad(roll)), c)
	var u := Rect2((cell % 4) * 0.25 + 0.002, (cell / 4) * 0.25 + 0.002, 0.246, 0.246)
	if flip:
		u = Rect2(u.end.x, u.position.y, -u.size.x, u.size.y)
	var z := 0.004 + 0.0007 * (cell % 5)
	super.quad(Vector3(-w * 0.5, -h * 0.5, z), Vector3(w * 0.5, -h * 0.5, z), Vector3(w * 0.5, h * 0.5, z), Vector3(-w * 0.5, h * 0.5, z), "marks", u)
	col = keep_c
	frame = keep


# --- solid things and models --------------------------------------------------------------------------------------

func solid(c: Vector3, size: Vector3, yaw := 0.0) -> void:
	k.box_xf(frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), c), size, "", true)


func solid_round(base: Vector3, rad: float, h: float) -> void:
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = rad
	c.height = h
	cs.shape = c
	cs.transform = frame * Transform3D(Basis(), base + Vector3.UP * h * 0.5)
	k.body.add_child(cs)


# A model from data/art/prop_catalog.json standing at `at`, turned (degrees); tilt = [pitch, roll] degrees.
func prop(id: String, at: Vector3, yaw := 0.0, sc := 1.0, vis := 30.0, tilt := Vector2.ZERO, shadows := false) -> void:
	var m: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models.get(id, {})
	if m.is_empty():
		push_error("bars: no prop '%s'" % id)
		return
	var b := Basis.from_euler(Vector3(deg_to_rad(tilt.x), deg_to_rad(yaw), deg_to_rad(tilt.y))).scaled(Vector3.ONE * sc)
	var c: Array = m.centre
	props.add(str(m.path), frame * Transform3D(b.scaled(Vector3.ONE * float(m.get("base", 1.0))), at - b * Vector3(c[0], c[1], c[2])), shadows, vis)


# One of the game's own guns lying or hanging: at = its grip, aim (degrees) = where the muzzle points (0 = -z), roll 90 = flat on its side.
func gun(id: String, at: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0, vis := 26.0) -> void:
	var b := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll)))
	props.add("res://assets/weapons/real/%s.glb" % id, frame * Transform3D(b, at), false, vis)


# A sign from data (SignMaker), placed in the frame. s: text, style, size, sub ...
func put_sign(id: String, s: Dictionary, at: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	var d := s.duplicate()
	if not d.has("mount"):
		d["mount"] = "free"
	if not d.has("visible_m"):
		d["visible_m"] = 26.0
	d["pos"] = [0, 0, 0]
	var n := SignMaker.make(k.root, d, "Sign_" + id, str(d.get("style", "chalk")))
	n.transform = frame * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll))), at)
