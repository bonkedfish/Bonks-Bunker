# WornTrim - D-218: what turns a bare room into a building: skirting, cornices, chair rails, panelled wainscot, door frames and leaves, windows with frames
# and glazing bars, ceiling beams, pipes, ducts, lamps, boards over openings. Looks only (no collision) unless said. Everything goes into the kit's meshes
# per material, so nothing costs a draw call. Walls are given as a -> b with the ROOM ON THE LEFT when you walk from a to b seen from above
# (x east, z south: the room lies towards (dz, -dx)... use room_trim for rectangles and you need not care).
# Tool time only. Depends on: LandmarkKit, smooth_kit.gd.
class_name WornTrim
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const SKIRT := [[0.0, 0.0], [0.018, 0.0], [0.018, 0.10], [0.012, 0.115], [0.006, 0.14], [0.0, 0.14]]
const CORNICE := [[0.0, -0.13], [0.012, -0.13], [0.018, -0.115], [0.030, -0.10], [0.070, -0.045], [0.085, -0.03], [0.10, -0.02], [0.10, 0.0]]
const RAIL := [[0.0, -0.035], [0.016, -0.03], [0.026, -0.01], [0.026, 0.012], [0.012, 0.03], [0.0, 0.035]]
const COVE := [[0.0, 0.0], [0.006, 0.0], [0.006, 0.085], [0.0, 0.10]]  # rubber base of schools and shops


# A box drawn as a box (k.box turns some sizes of wood / steel boxes into library models). Size in xf's axes, centre at its origin.
static func bx(k: LandmarkKit, xf: Transform3D, size: Vector3, mat: String, solid := false) -> void:
	k._draw_box(xf, size, mat, [])
	if solid:
		k.box_xf(xf, size, "", true)


static func at(xf: Transform3D, x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return xf * Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


# A profile [[out, y], ...] run along a -> b at height y; out = towards the room.
static func profile(k: LandmarkKit, a: Vector2, b: Vector2, y: float, prof: Array, mat: String, s := 1.0) -> void:
	var d := (b - a).normalized()
	var o := Vector2(d.y, -d.x)
	for i in prof.size() - 1:
		var p := [prof[i], prof[i + 1]]
		var c := []
		for q: Array in p:
			c.append([a + o * float(q[0]) * s, b + o * float(q[0]) * s, y + float(q[1]) * s])
		k.quad(Vector3(c[0][0].x, c[0][2], c[0][0].y), Vector3(c[1][0].x, c[1][2], c[1][0].y), Vector3(c[1][1].x, c[1][2], c[1][1].y), Vector3(c[0][1].x, c[0][2], c[0][1].y), mat)


# Skirting, chair rail and cornice round a rectangle r = [x0, z0, x1, z1], left out at doors. opts: {skirt: mat, rail: mat, rail_y, cornice: mat, cove: mat, size (cornice scale),
# gaps: {"n"|"e"|"s"|"w": [[from, to], ...]}} gaps in x (n, s) or z (w, e); only the skirting and rail stop there.
static func room_trim(k: LandmarkKit, r: Array, y0: float, y1: float, opts: Dictionary) -> void:
	var x0 := float(r[0]); var z0 := float(r[1]); var x1 := float(r[2]); var z1 := float(r[3])
	var runs := {"n": [Vector2(x1, z0), Vector2(x0, z0)], "s": [Vector2(x0, z1), Vector2(x1, z1)], "w": [Vector2(x0, z0), Vector2(x0, z1)], "e": [Vector2(x1, z1), Vector2(x1, z0)]}
	for side: String in runs:
		var a: Vector2 = runs[side][0]
		var b: Vector2 = runs[side][1]
		var g0: Array = (opts.get("gaps", {}) as Dictionary).get(side, [])
		if opts.has("cornice") and not (g0.size() == 1 and float(g0[0][1]) - float(g0[0][0]) > a.distance_to(b) + 0.5):   # not along an open side
			profile(k, a, b, y1, CORNICE, str(opts.cornice), float(opts.get("size", 1.0)))
		for part: Array in pieces(a, b, (opts.get("gaps", {}) as Dictionary).get(side, []), side in ["n", "s"]):
			if opts.has("skirt"):
				profile(k, part[0], part[1], y0, SKIRT, str(opts.skirt))
			if opts.has("cove"):
				profile(k, part[0], part[1], y0, COVE, str(opts.cove))
			if opts.has("rail"):
				profile(k, part[0], part[1], y0 + float(opts.get("rail_y", 0.95)), RAIL, str(opts.rail))


# The pieces of a -> b outside the gaps [[from, to], ...] measured along x (or z).
static func pieces(a: Vector2, b: Vector2, gaps: Array, along_x: bool) -> Array:
	var axis := 0 if along_x else 1
	var lo := minf(a[axis], b[axis])
	var hi := maxf(a[axis], b[axis])
	var g := gaps.duplicate()
	g.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var out := []
	var at0 := lo
	for x: Array in g + [[hi, hi]]:
		if float(x[0]) > at0 + 0.02:
			var p := a
			var q := b
			p[axis] = at0 if a[axis] < b[axis] else float(x[0])
			q[axis] = float(x[0]) if a[axis] < b[axis] else at0
			out.append([p, q])
		at0 = maxf(at0, float(x[1]))
	return out


# Framed panels along a wall a -> b from y0 to y0 + h: stiles and rails standing 2 cm proud, raised fields. panel_m = width of one panel.
static func wainscot(k: LandmarkKit, a: Vector2, b: Vector2, y0: float, h: float, frame: String, field: String, panel_m := 0.8) -> void:
	var d := (b - a).normalized()
	var L := a.distance_to(b)
	var o := Vector2(d.y, -d.x)
	var xf := Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(a.x, y0, a.y))  # x along, y up, -z out
	if xf.basis.determinant() < 0.0:
		xf.basis.z = -xf.basis.z
	var out := 1.0 if xf.basis.z.dot(Vector3(o.x, 0, o.y)) > 0.0 else -1.0
	var n := maxi(1, roundi(L / panel_m))
	var w := L / n
	bx(k, at(xf, L * 0.5, h * 0.5, out * 0.004), Vector3(L, h, 0.008), field)
	bx(k, at(xf, L * 0.5, 0.09, out * 0.014), Vector3(L, 0.18, 0.024), frame)
	bx(k, at(xf, L * 0.5, h - 0.05, out * 0.014), Vector3(L, 0.10, 0.022), frame)
	bx(k, at(xf, L * 0.5, h + 0.012, out * 0.026), Vector3(L, 0.026, 0.052), frame)
	for i in n + 1:
		bx(k, at(xf, clampf(i * w, 0.045, L - 0.045), h * 0.5, out * 0.013), Vector3(0.09, h - 0.02, 0.022), frame)
	for i in n:
		var c := (i + 0.5) * w
		bx(k, at(xf, c, (0.18 + h - 0.10) * 0.5, out * 0.012), Vector3(w - 0.20, h - 0.28 - 0.10, 0.012), field)


# Frame round an opening. xf = middle of the opening on the floor, z through the wall (thickness t).
static func door_frame(k: LandmarkKit, xf: Transform3D, w: float, h: float, t: float, mat: String, trim := 0.09) -> void:
	for s: float in [-1.0, 1.0]:
		bx(k, at(xf, s * (w * 0.5 - 0.012), h * 0.5, 0), Vector3(0.024, h, t + 0.01), mat)                   # jamb lining
		for z: float in [-1.0, 1.0]:
			bx(k, at(xf, s * (w * 0.5 + trim * 0.5 - 0.02), h * 0.5, z * (t * 0.5 + 0.010)), Vector3(trim, h, 0.024), mat)
	bx(k, at(xf, 0, h - 0.012, 0), Vector3(w, 0.024, t + 0.01), mat)
	for z: float in [-1.0, 1.0]:
		bx(k, at(xf, 0, h + trim * 0.5 - 0.01, z * (t * 0.5 + 0.012)), Vector3(w + trim * 2.0 - 0.02, trim, 0.030), mat)
		bx(k, at(xf, 0, h + trim, z * (t * 0.5 + 0.018)), Vector3(w + trim * 2.0 + 0.03, 0.022, 0.044), mat)


# A door leaf hung at xf (the hinge on the floor; closed it reaches along +x), opened by yaw degrees. kind: "panel" (six fields), "half_glass", "flush", "steel".
# Looks only: keep it out of the way (open >= 85 degrees against a wall) or give the closed door its own collision.
static func door_leaf(k: LandmarkKit, xf: Transform3D, w: float, h: float, open_deg: float, mat: String, metal: String, kind := "panel", glass := "glass") -> void:
	var d := xf * Transform3D(Basis(Vector3.UP, deg_to_rad(open_deg)), Vector3.ZERO)
	var t := 0.044
	var c := w * 0.5
	if kind == "flush" or kind == "steel":
		bx(k, at(d, c, h * 0.5 + 0.005, 0), Vector3(w, h - 0.02, t), mat)
		if kind == "steel":
			for z: float in [-1.0, 1.0]:
				bx(k, at(d, c, 0.16, z * (t * 0.5 + 0.002)), Vector3(w - 0.10, 0.28, 0.004), metal)
				bx(k, at(d, c, 1.02, z * (t * 0.5 + 0.035)), Vector3(w * 0.72, 0.035, 0.05), metal)
	else:
		var stile := 0.115
		for s: float in [stile * 0.5, w - stile * 0.5]:
			bx(k, at(d, s, h * 0.5, 0), Vector3(stile, h - 0.02, t), mat)
		var rails := [[0.11, 0.22], [0.98, 0.14], [h - 0.07, 0.13]] if kind == "half_glass" else [[0.11, 0.22], [0.98, 0.14], [h - 0.55, 0.10], [h - 0.07, 0.13]]
		for r: Array in rails:
			bx(k, at(d, c, float(r[0]), 0), Vector3(w - stile * 2.0, float(r[1]), t), mat)
		for i in rails.size() - 1:
			var y0: float = float(rails[i][0]) + float(rails[i][1]) * 0.5
			var y1: float = float(rails[i + 1][0]) - float(rails[i + 1][1]) * 0.5
			if kind == "half_glass" and i == 1:
				bx(k, at(d, c, (y0 + y1) * 0.5, 0), Vector3(w - stile * 2.0, y1 - y0, 0.008), glass)
				continue
			bx(k, at(d, c, (y0 + y1) * 0.5, 0), Vector3(0.09, y1 - y0, t), mat)
			for s: float in [-1.0, 1.0]:
				var pw := (w - stile * 2.0 - 0.09) * 0.5
				bx(k, at(d, c + s * (0.045 + pw * 0.5), (y0 + y1) * 0.5, 0), Vector3(pw, y1 - y0, t * 0.45), mat)
				bx(k, at(d, c + s * (0.045 + pw * 0.5), (y0 + y1) * 0.5, 0), Vector3(pw - 0.09, y1 - y0 - 0.09, t * 0.72), mat)
	if kind != "steel":
		for z: float in [-1.0, 1.0]:
			var kn := at(d, w - 0.065, 1.0, z * t * 0.5) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * z), Vector3.ZERO)
			Smooth.lathe(k, kn, [[0.026, 0.0], [0.026, 0.006], [0.010, 0.012], [0.010, 0.035], [0.024, 0.045], [0.027, 0.058], [0.016, 0.070], [0.0, 0.072]], metal, 10)


# A framed window in an opening. xf = middle of the opening's sill, z through the wall. nx, ny = panes; missing = list of pane numbers without glass.
static func window(k: LandmarkKit, xf: Transform3D, w: float, h: float, t: float, mat: String, nx := 2, ny := 2, glass := "glass", missing: Array = [], sill := true) -> void:
	for s: float in [-1.0, 1.0]:
		bx(k, at(xf, s * (w * 0.5 - 0.03), h * 0.5, 0), Vector3(0.06, h, 0.09), mat)
		for z: float in [-1.0, 1.0]:
			bx(k, at(xf, s * (w * 0.5 + 0.03), h * 0.5, z * (t * 0.5 + 0.010)), Vector3(0.09, h + 0.02, 0.022), mat)
	bx(k, at(xf, 0, 0.03, 0), Vector3(w, 0.06, 0.09), mat)
	bx(k, at(xf, 0, h - 0.03, 0), Vector3(w, 0.06, 0.09), mat)
	for z: float in [-1.0, 1.0]:
		bx(k, at(xf, 0, h + 0.04, z * (t * 0.5 + 0.012)), Vector3(w + 0.17, 0.10, 0.028), mat)
		if sill:
			bx(k, at(xf, 0, -0.015, z * (t * 0.5 + 0.035)), Vector3(w + 0.20, 0.035, 0.11), mat)
	var iw := w - 0.12
	var ih := h - 0.12
	for i in range(1, nx):
		bx(k, at(xf, -iw * 0.5 + iw * i / nx, h * 0.5, 0), Vector3(0.028, ih, 0.045), mat)
	for j in range(1, ny):
		bx(k, at(xf, 0, 0.06 + ih * j / ny, 0), Vector3(iw, 0.028 if ny > 2 else 0.05, 0.05), mat)
	for i in nx:
		for j in ny:
			if not (j * nx + i) in missing:
				bx(k, at(xf, -iw * 0.5 + iw * (i + 0.5) / nx, 0.06 + ih * (j + 0.5) / ny, 0), Vector3(iw / nx - 0.02, ih / ny - 0.02, 0.006), glass)


# Boards nailed over an opening: n boards of about 18 cm, a little crooked, with gaps. xf = middle of the opening's bottom edge, on the face.
static func boards(k: LandmarkKit, xf: Transform3D, w: float, h: float, n: int, mat: String, seed := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for i in n:
		var y := h * (i + 0.5) / n + r.randf_range(-0.05, 0.05)
		var b := xf * Transform3D(Basis(Vector3.BACK, r.randf_range(-0.09, 0.09)) * Basis(Vector3.UP, r.randf_range(-0.015, 0.015)), Vector3(r.randf_range(-0.05, 0.05), y, 0.018 + 0.012 * (i % 2)))
		bx(k, b, Vector3(w + r.randf_range(0.10, 0.42), r.randf_range(0.14, 0.21), 0.026), mat)


# Beams under a ceiling, every step metres along x (or z), hung from y down.
static func beams(k: LandmarkKit, r: Array, y: float, step: float, size: Vector2, mat: String, along_x := true) -> void:
	var L := (float(r[3]) - float(r[1])) if along_x else (float(r[2]) - float(r[0]))
	var n := maxi(1, roundi(L / step))
	for i in n:
		var c := (float(r[1]) if along_x else float(r[0])) + L * (i + 0.5) / n
		if along_x:
			bx(k, Transform3D(Basis(), Vector3((float(r[0]) + float(r[2])) * 0.5, y - size.y * 0.5, c)), Vector3(float(r[2]) - float(r[0]), size.y, size.x), mat)
		else:
			bx(k, Transform3D(Basis(), Vector3(c, y - size.y * 0.5, (float(r[1]) + float(r[3])) * 0.5)), Vector3(size.x, size.y, float(r[3]) - float(r[1])), mat)


# Open web steel joists (gyms, shops, halls): two chords with zigzag rods.
static func joists(k: LandmarkKit, r: Array, y: float, step: float, depth: float, mat: String, along_x := true) -> void:
	var span := (float(r[2]) - float(r[0])) if along_x else (float(r[3]) - float(r[1]))
	var L := (float(r[3]) - float(r[1])) if along_x else (float(r[2]) - float(r[0]))
	var n := maxi(1, roundi(L / step))
	for i in n:
		var c := (float(r[1]) if along_x else float(r[0])) + L * (i + 0.5) / n
		var xf := Transform3D(Basis(), Vector3(r[0], y, c)) if along_x else Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(c, y, r[1]))
		bx(k, at(xf, span * 0.5, -0.03, 0), Vector3(span, 0.05, 0.10), mat)
		bx(k, at(xf, span * 0.5, -depth, 0), Vector3(span, 0.05, 0.08), mat)
		var m := maxi(2, roundi(span / (depth * 1.7)))
		for j in m * 2:
			var p := xf * Vector3(span * j / (m * 2.0), -0.04 if j % 2 == 0 else -depth, 0)
			var q := xf * Vector3(span * (j + 1) / (m * 2.0), -depth if j % 2 == 0 else -0.04, 0)
			Smooth.tube(k, p, q, 0.013, mat, 4)


# Pipe through points with sleeves at the corners and brackets every 2 m.
static func pipe(k: LandmarkKit, pts: PackedVector3Array, r: float, mat: String, sides := 8) -> void:
	for i in pts.size() - 1:
		Smooth.tube(k, pts[i], pts[i + 1], r, mat, sides)
		var d := (pts[i + 1] - pts[i])
		var u := d.normalized()
		for e: Vector3 in [pts[i], pts[i + 1] - u * r * 1.6]:
			Smooth.tube(k, e, e + u * r * 1.6, r * 1.25, mat, sides)


static func duct(k: LandmarkKit, a: Vector3, b: Vector3, w: float, h: float, mat: String) -> void:
	var L := a.distance_to(b)
	var xf := Transform3D(Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x)), a)
	bx(k, at(xf, L * 0.5, 0, 0), Vector3(L, h, w), mat)
	var x := 0.0
	while x <= L:
		bx(k, at(xf, minf(x, L - 0.02), 0, 0), Vector3(0.035, h + 0.03, w + 0.03), mat)
		x += 1.2


# Strip light: housing, two tubes (glow material), end caps, two chains up to the ceiling (drop m above).
static func tube_light(k: LandmarkKit, xf: Transform3D, L: float, housing: String, glow: String, drop := 0.0) -> void:
	bx(k, at(xf, 0, 0.03, 0), Vector3(L, 0.05, 0.16), housing)
	for s: float in [-1.0, 1.0]:
		bx(k, at(xf, 0, 0.0, s * 0.085), Vector3(L, 0.07, 0.012), housing)
		bx(k, at(xf, s * (L * 0.5 - 0.02), -0.01, 0), Vector3(0.035, 0.05, 0.15), housing)
		Smooth.tube(k, xf * Vector3(-L * 0.5 + 0.04, -0.015, s * 0.04), xf * Vector3(L * 0.5 - 0.04, -0.015, s * 0.04), 0.014, glow, 6)
		if drop > 0.05:
			Smooth.tube(k, xf * Vector3(s * L * 0.38, 0.05, 0), xf * Vector3(s * L * 0.38, drop, 0), 0.004, housing, 4)


# Shaded lamp on a cord: xf = the ceiling point, drop = cord length.
static func pendant(k: LandmarkKit, xf: Transform3D, drop: float, r: float, shade: String, glow: String) -> void:
	Smooth.tube(k, xf.origin, xf * Vector3(0, -drop, 0), 0.006, shade, 4)
	Smooth.lathe(k, xf, [[0.0, -0.03], [0.05, -0.028], [0.05, 0.0]], shade, 10)
	Smooth.lathe(k, at(xf, 0, -drop, 0), [[r, -r * 0.72], [r * 0.96, -r * 0.60], [r * 0.62, -r * 0.26], [r * 0.24, -0.05], [r * 0.17, 0.03], [0.0, 0.035]], shade, 16)
	Smooth.lathe(k, at(xf, 0, -drop - r * 0.62, 0), [[0.0, -0.045], [0.032, -0.030], [0.042, 0.0], [0.030, 0.035], [0.0, 0.05]], glow, 8)


# An omni lamp as every landmark uses it (fades with distance, no shadow).
static func lamp(k: LandmarkKit, p: Vector3, color: Color, energy: float, reach: float, node := "Lamp") -> OmniLight3D:
	var o := OmniLight3D.new()
	o.name = "%s_%d" % [node, k.root.get_child_count()]
	o.position = k.frame * p
	o.light_color = color
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.shadow_enabled = false
	o.distance_fade_enabled = true
	o.distance_fade_begin = 45.0
	o.distance_fade_length = 15.0
	k.root.add_child(o)
	return o


# Stairs that look like steps and walk like a ramp: the ramp (collision only, the one k.ramp would build) from a (bottom centre) to b (top centre), width w,
# real treads with nosings, closed risers and a stringer on each side.
static func stairs(k: LandmarkKit, a: Vector3, b: Vector3, w: float, tread: String, riser: String, stringer: String) -> void:
	var along := b - a
	var flat := Vector3(along.x, 0, along.z)
	var run := flat.length()
	var d := flat / run
	k.ramp(a, b, w, 0.3, "")
	var n := maxi(2, roundi(absf(along.y) / 0.175))
	var rise := along.y / n
	var go := run / n
	var yaw := atan2(d.x, d.z)
	for i in n:
		var c := a + d * go * (i + 0.5) + Vector3(0, rise * (i + 0.5), 0)
		var xf := Transform3D(Basis(Vector3.UP, yaw), c)
		bx(k, at(xf, 0, -0.02, -0.012), Vector3(w, 0.04, go + 0.03), tread)
		bx(k, at(xf, 0, -rise * 0.5 - 0.02, -go * 0.5 + 0.012), Vector3(w - 0.02, absf(rise), 0.02), riser)
	var side := Vector3(d.z, 0, -d.x)
	var basis := Basis(side, along.normalized().cross(side).normalized(), along.normalized())
	if basis.y.y < 0.0:
		basis.y = -basis.y
		basis.x = -basis.x
	for s: float in [-1.0, 1.0]:
		bx(k, Transform3D(basis, (a + b) * 0.5 + side * s * (w * 0.5 + 0.02) - basis.y * 0.10), Vector3(0.05, 0.34, along.length()), stringer)
	bx(k, Transform3D(basis, (a + b) * 0.5 - basis.y * 0.26), Vector3(w, 0.03, along.length()), stringer)


# A post-and-rope barrier through points on the floor.
static func ropes(k: LandmarkKit, pts: PackedVector3Array, metal: String, rope: String) -> void:
	for i in pts.size():
		Smooth.lathe(k, Transform3D(Basis(), pts[i]), [[0.15, 0.0], [0.15, 0.015], [0.05, 0.035], [0.018, 0.05], [0.018, 0.88], [0.032, 0.90], [0.032, 0.94], [0.0, 0.97]], metal, 12)
		if i == 0:
			continue
		var last := pts[i - 1] + Vector3(0, 0.86, 0)
		for j in range(1, 9):
			var t := j / 8.0
			var p := pts[i - 1].lerp(pts[i], t) + Vector3(0, 0.86 - 0.22 * 4.0 * t * (1.0 - t), 0)
			Smooth.tube(k, last, p, 0.018, rope, 6)
			last = p


# Indoor light for a box lo..hi: a reflection probe whose own warm ambient replaces the sky's, so floors indoors are not blue by day and lamps make pools.
# list = [{lo: [x, y, z], hi: [x, y, z], color?: [r, g, b], energy?}]; keep boxes a few cm inside the outer walls; one per hall or wing, not per room.
static func indoor(k: LandmarkKit, list: Array) -> void:
	for q: Dictionary in list:
		var lo := Vector3(q.lo[0], q.lo[1], q.lo[2])
		var hi := Vector3(q.hi[0], q.hi[1], q.hi[2])
		var c: Array = q.get("color", [0.36, 0.29, 0.23])
		var rp := ReflectionProbe.new()
		rp.name = "Indoor_%d" % k.root.get_child_count()
		rp.interior = true
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.size = hi - lo
		rp.position = (lo + hi) * 0.5
		var o: Array = q.get("eye", [0.0, 0.0, 0.0])
		rp.origin_offset = Vector3(o[0], o[1], o[2])
		rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		rp.ambient_color = Color(c[0], c[1], c[2])
		rp.ambient_color_energy = float(q.get("energy", 1.0))
		rp.intensity = float(q.get("intensity", 0.6))
		rp.blend_distance = 0.1
		rp.max_distance = 60.0
		k.root.add_child(rp)
