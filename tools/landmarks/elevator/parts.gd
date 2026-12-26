# ElevatorParts - D-219 the steel vocabulary of the Bunge elevator: blocks, pipes, railings with toe boards, lattice towers and bridges, corrugated bins.
# Everything lands in the LandmarkKit's meshes. Tool time only. Depends on: LandmarkKit, WornTrim, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const RAIL_H := 1.08
const RAIL_SOLID_H := 1.3


# Axis-aligned block, never a library model.
static func block(k: LandmarkKit, lo: Vector3, hi: Vector3, mat: String, solid_too := true, skip: Array = []) -> void:
	k._draw_box(Transform3D(Basis(), (lo + hi) * 0.5), hi - lo, mat, skip)
	if solid_too:
		solid(k, lo, hi)


static func solid(k: LandmarkKit, lo: Vector3, hi: Vector3) -> void:
	k._add_box(Transform3D(Basis(), (lo + hi) * 0.5), hi - lo)


# A bar of rectangular section from a to b (w across, h up).
static func bar(k: LandmarkKit, a: Vector3, b: Vector3, w: float, h: float, mat: String, collide := false) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var xf := Transform3D(_frame(d), (a + b) * 0.5)
	k._draw_box(xf, Vector3(w, h, d.length()), mat, [])
	if collide:
		k._add_box(xf, Vector3(w, h, d.length()))


static func _frame(d: Vector3) -> Basis:
	var z := d.normalized()
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.FORWARD).cross(z).normalized()
	return Basis(x, z.cross(x), z)


static func pipe(k: LandmarkKit, a: Vector3, b: Vector3, r: float, mat: String, sides := 8, collide := false) -> void:
	Smooth.tube(k, a, b, r, mat, sides)
	if collide:
		k._add_box(Transform3D(_frame(b - a), (a + b) * 0.5), Vector3(r * 1.8, r * 1.8, a.distance_to(b)))


# Straight railing a -> b (feet level): posts, two pipes, toe board, and a wall nobody falls over.
static func rail(k: LandmarkKit, a: Vector3, b: Vector3, mat: String, bent := -1) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 1.9))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		pipe(k, p, p + Vector3.UP * RAIL_H, 0.021, mat, 6)
	for h: float in [RAIL_H, RAIL_H * 0.53]:
		if bent < 0:
			pipe(k, a + Vector3.UP * h, b + Vector3.UP * h, 0.021, mat, 6)
			continue
		var p := a.lerp(b, float(bent) / n) + Vector3.UP * h
		var q := a.lerp(b, float(bent + 1) / n) + Vector3.UP * h
		var low := (p + q) * 0.5 - Vector3(0, 0.13, 0)  # one tired bay
		pipe(k, a + Vector3.UP * h, p, 0.021, mat, 6)
		pipe(k, p, low, 0.021, mat, 6)
		pipe(k, low, q, 0.021, mat, 6)
		pipe(k, q, b + Vector3.UP * h, 0.021, mat, 6)
	bar(k, a + Vector3.UP * 0.06, b + Vector3.UP * 0.06, 0.008, 0.11, mat)
	var d := b - a
	k._add_box(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), (a + b) * 0.5 + Vector3.UP * RAIL_SOLID_H * 0.5), Vector3(0.08, RAIL_SOLID_H, d.length()))


static func rails(k: LandmarkKit, pts: Array, mat: String) -> void:
	for i in pts.size() - 1:
		rail(k, pts[i], pts[i + 1], mat)


# Walkway of open grating with channel edges. rect [x0, z0, x1, z1], top at y.
static func grating(k: LandmarkKit, r: Array, y: float, grate: String, edge: String) -> void:
	var a := Vector3(r[0], y, r[1]); var b := Vector3(r[2], y, r[1]); var c := Vector3(r[2], y, r[3]); var d := Vector3(r[0], y, r[3])
	k.quad(a, d, c, b, grate)
	for e: Array in [[a, b], [b, c], [c, d], [d, a]]:
		bar(k, e[0] - Vector3.UP * 0.07, e[1] - Vector3.UP * 0.07, 0.05, 0.14, edge)
	solid(k, a - Vector3.UP * 0.12, c)


# Square lattice tower from y0 to y1 round (x, z), side s: four legs, girts and bracing.
static func tower(k: LandmarkKit, at: Vector2, s: float, y0: float, y1: float, bay: float, mat: String, leg := 0.14) -> void:
	var h := s * 0.5
	var c := [Vector3(at.x - h, 0, at.y - h), Vector3(at.x + h, 0, at.y - h), Vector3(at.x + h, 0, at.y + h), Vector3(at.x - h, 0, at.y + h)]
	for p: Vector3 in c:
		bar(k, p + Vector3.UP * y0, p + Vector3.UP * y1, leg, leg, mat, true)
	var n := maxi(1, roundi((y1 - y0) / bay))
	for i in n:
		var a := lerpf(y0, y1, float(i) / n)
		var b := lerpf(y0, y1, float(i + 1) / n)
		for j in 4:
			var p: Vector3 = c[j]
			var q: Vector3 = c[(j + 1) % 4]
			var up := (i + j) % 2 == 0
			bar(k, p + Vector3.UP * b, q + Vector3.UP * b, 0.08, 0.08, mat)
			bar(k, p + Vector3.UP * (a if up else b), q + Vector3.UP * (b if up else a), 0.05, 0.05, mat)


# Conveyor bridge: a truss with a covered belt in it from a to b, a walkway on its right when `walk` is a material.
static func bridge(k: LandmarkKit, a: Vector3, b: Vector3, w: float, h: float, mat: String, cover: String, walk := "") -> void:
	var d := b - a
	var f := _frame(d)
	var x := f.x
	var up := f.y
	var n := maxi(2, roundi(d.length() / (h * 1.5)))
	for s: float in [-0.5, 0.5]:
		var o := x * w * s
		bar(k, a + o, b + o, 0.09, 0.09, mat)
		bar(k, a + o + up * h, b + o + up * h, 0.09, 0.09, mat)
		for i in n:
			var p := a.lerp(b, float(i) / n) + o
			var q := a.lerp(b, float(i + 1) / n) + o
			bar(k, p, p + up * h, 0.06, 0.06, mat)
			bar(k, p if i % 2 == 0 else p + up * h, q + up * h if i % 2 == 0 else q, 0.05, 0.05, mat)
	var xf := Transform3D(f, (a + b) * 0.5 + up * h * 0.45)
	k._draw_box(xf, Vector3(w * 0.62, h * 0.55, d.length()), cover, [])
	k._add_box(xf, Vector3(w, h, d.length()))
	if walk != "":
		k._draw_box(Transform3D(f, (a + b) * 0.5 + x * (w * 0.5 + 0.35)), Vector3(0.6, 0.04, d.length()), walk, [])
		var o := x * (w * 0.5 + 0.64)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n) + o
			bar(k, p, p + Vector3.UP * 1.0, 0.04, 0.04, mat)
		bar(k, a + o + Vector3.UP, b + o + Vector3.UP, 0.04, 0.04, mat)


# Round corrugated steel bin with stiffeners, a cone roof and a cap.
static func bin(k: LandmarkKit, c: Vector3, r: float, eave: float, peak: float, mat: String, roof: String, dark: String, sides := 28) -> void:
	var prof := []
	var y := 0.0
	while y < eave - 0.01:  # rings of sheets: each laps over the one below
		var y2 := minf(y + 1.12, eave)
		prof.append([r + 0.018, y])
		prof.append([r, y2])
		y = y2
	var xf := Transform3D(Basis(), c)
	Smooth.lathe(k, xf, prof, mat, sides)
	Smooth.lathe(k, xf, [[r + 0.16, eave - 0.10], [r + 0.16, eave + 0.02], [0.55, peak]], roof, sides)
	Smooth.lathe(k, xf, [[0.55, peak - 0.1], [0.55, peak + 0.45], [0.0, peak + 0.62]], dark, 12)
	var n := sides / 2
	for i in n:
		var a := TAU * i / n
		var d := Vector3(cos(a), 0, sin(a))
		bar(k, c + d * (r + 0.04), c + d * (r + 0.04) + Vector3.UP * eave, 0.07, 0.07, mat)
		bar(k, c + d * r + Vector3.UP * (eave + 0.06), c + d * 0.6 + Vector3.UP * (peak + 0.05), 0.05, 0.05, roof)
	round_solid(k, c, r, eave)


static func round_solid(k: LandmarkKit, c: Vector3, r: float, h: float) -> void:
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	shape.shape = cyl
	shape.position = c + Vector3.UP * h * 0.5
	k.body.add_child(shape)
