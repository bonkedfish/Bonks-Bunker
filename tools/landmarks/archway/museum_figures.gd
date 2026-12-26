# MuseumFigures - D-218: the stuffed animals and wagon of the Archway's dioramas, made of turned and soft shapes: ox, buffalo, raccoon, covered wagon, spoked wheel.
# Depends on: LandmarkKit, smooth_kit.gd, worn_trim.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


# An egg: a ball of radius r stretched by `s`, centred at c.
static func egg(k: LandmarkKit, xf: Transform3D, c: Vector3, s: Vector3, mat: String, tilt := 0.0) -> void:
	var p := []
	for i in 11:
		var a := -PI * 0.5 + PI * i / 10.0
		p.append([maxf(cos(a), 0.001), sin(a)])
	Smooth.lathe(k, xf * Transform3D(Basis(Vector3.RIGHT, tilt) * Basis.from_scale(s), c), p, mat, 16)


# Tapering limb through points [[pos, r], ...].
static func limb(k: LandmarkKit, xf: Transform3D, pts: Array, mat: String, sides := 9) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = xf * (pts[i][0] as Vector3)
		var b: Vector3 = xf * (pts[i + 1][0] as Vector3)
		var y := (b - a).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
		Smooth.lathe(k, Transform3D(Basis(x, y, x.cross(y)), a), [[float(pts[i][1]), 0.0], [float(pts[i + 1][1]), a.distance_to(b)]], mat, sides)


# Four-legged beast facing -z, about 1.5 m at the shoulder. hump 0 = ox, 1 = buffalo.
static func beast(k: LandmarkKit, xf: Transform3D, hump: float, hide: String, mane: String, horn: String) -> void:
	egg(k, xf, Vector3(0, 1.02, 0.30), Vector3(0.46, 0.44, 0.92), hide)
	egg(k, xf, Vector3(0, 1.08 + hump * 0.22, -0.42), Vector3(0.45 + hump * 0.08, 0.50 + hump * 0.26, 0.62), mane if hump > 0.0 else hide, 0.1)
	egg(k, xf, Vector3(0, 1.05, 0.98), Vector3(0.38, 0.40, 0.36), hide)
	var hy := 1.18 - hump * 0.22
	limb(k, xf, [[Vector3(0, 1.22, -0.72), 0.30 + hump * 0.10], [Vector3(0, hy + 0.05, -1.12), 0.23 + hump * 0.07], [Vector3(0, hy, -1.22), 0.21 + hump * 0.05]], mane if hump > 0.0 else hide, 14)
	egg(k, xf, Vector3(0, hy + 0.02, -1.22), Vector3(0.20 + hump * 0.05, 0.24, 0.24), mane if hump > 0.0 else hide)
	egg(k, xf, Vector3(0, hy - 0.16, -1.44), Vector3(0.13, 0.15, 0.22), hide, -0.5)
	if hump > 0.0:
		egg(k, xf, Vector3(0, hy - 0.42, -1.26), Vector3(0.11, 0.24, 0.12), mane)
	for s: float in [-1.0, 1.0]:
		limb(k, xf, [[Vector3(s * 0.17, hy + 0.17, -1.18), 0.045], [Vector3(s * 0.36, hy + 0.21, -1.20), 0.036], [Vector3(s * 0.44, hy + 0.36, -1.24), 0.020], [Vector3(s * 0.42, hy + 0.47, -1.27), 0.005]], horn, 8)
		egg(k, xf, Vector3(s * 0.25, hy + 0.06, -1.12), Vector3(0.10, 0.04, 0.06), hide)
		limb(k, xf, [[Vector3(s * 0.26, 0.95, -0.52), 0.17], [Vector3(s * 0.25, 0.50, -0.55), 0.085], [Vector3(s * 0.25, 0.12, -0.53), 0.055], [Vector3(s * 0.25, 0.0, -0.56), 0.075]], mane if hump > 0.0 else hide)
		limb(k, xf, [[Vector3(s * 0.25, 0.98, 0.98), 0.22], [Vector3(s * 0.25, 0.55, 1.10), 0.10], [Vector3(s * 0.25, 0.14, 1.02), 0.052], [Vector3(s * 0.25, 0.0, 0.99), 0.072]], hide)
	limb(k, xf, [[Vector3(0, 1.22, 1.28), 0.04], [Vector3(0, 0.95, 1.40), 0.022], [Vector3(0, 0.62, 1.38), 0.045], [Vector3(0, 0.5, 1.38), 0.01]], hide, 7)
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.9, 0)), Vector3(0.95, 1.3, 2.4), "", true)


# Spoked wooden wheel, axle along xf's x.
static func wheel(k: LandmarkKit, xf: Transform3D, r: float, wood: String, iron: String, spokes := 12) -> void:
	var n := 28
	for i in n:   # felloes and iron tyre
		var a := TAU * (i + 0.5) / n
		var seg := xf * Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a) * (r - 0.04), sin(a) * (r - 0.04)))
		k._draw_box(seg, Vector3(0.055, 0.07, TAU * r / n + 0.004), wood, [])
		k._draw_box(xf * Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a) * r, sin(a) * r)), Vector3(0.06, 0.014, TAU * r / n + 0.006), iron, [])
	for i in spokes:
		var a := TAU * i / spokes
		k._draw_box(xf * Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a) * r * 0.5, sin(a) * r * 0.5)), Vector3(0.035, r - 0.12, 0.045), wood, [])
	Smooth.lathe(k, xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.13, 0, 0)), [[0.0, 0.0], [0.05, 0.0], [0.07, 0.03], [0.10, 0.08], [0.10, 0.18], [0.07, 0.23], [0.05, 0.26], [0.0, 0.26]], wood, 14)


# Covered wagon, tongue towards -z, on the floor at xf.
static func wagon(k: LandmarkKit, xf: Transform3D, wood: String, iron: String, canvas: String) -> void:
	for i in 4:
		for s: float in [-1.0, 1.0]:
			k._draw_box(xf * Transform3D(Basis(Vector3.BACK, -s * 0.12), Vector3(s * (0.62 + i * 0.022), 0.92 + i * 0.17, 0)), Vector3(0.03, 0.165, 3.7 - 0.05 * i), wood, [])
	for i in 6:
		k._draw_box(xf * Transform3D(Basis(), Vector3(-0.52 + i * 0.21, 0.83, 0)), Vector3(0.20, 0.03, 3.6), wood, [])
	for z: float in [-1.83, 1.83]:
		for i in 4:
			k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.92 + i * 0.17, z)), Vector3(1.26 + i * 0.04, 0.165, 0.03), wood, [])
	for z: float in [-1.25, 1.25]:
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.62, z)), Vector3(1.9, 0.12, 0.14), wood, [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.74, z)), Vector3(1.1, 0.12, 0.16), wood, [])
		for s: float in [-1.0, 1.0]:
			wheel(k, xf * Transform3D(Basis(Vector3.BACK, s * 0.04), Vector3(s * 0.98, 0.56 if z < 0.0 else 0.66, z)), 0.56 if z < 0.0 else 0.66, wood, iron)
	k._draw_box(xf * Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.50, -2.9)), Vector3(0.09, 0.09, 2.5), wood, [])
	k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.42, -3.7)), Vector3(1.5, 0.08, 0.10), wood, [])
	# bonnet: canvas over five hoops, sagging between them, torn open at the back
	var n := 14
	var m := 20
	var g := []
	for j in m + 1:
		var v := float(j) / m
		var z := -1.95 + 3.9 * v
		var sag := 0.085 * absf(sin(PI * v * 5.0)) + (0.12 * v * v)
		for i in n + 1:
			var a := PI * i / n
			var r := 1.0 - sag * sin(a)
			g.append(Vector3(-cos(a) * 0.80 * (0.94 + 0.06 * r), 1.42 + pow(sin(a), 0.8) * 1.18 * r, z + 0.22 * cos(a) * cos(a) * (1.0 if v > 0.5 else -1.0) * -0.6))
	for j in m:
		for i in n:
			var a := j * (n + 1) + i
			var ids := [a, a + n + 1, a + n + 2, a + 1]
			var nn: Array = ids.map(func(q: int) -> Vector3: return xf.basis * Vector3((g[q] as Vector3).x, ((g[q] as Vector3).y - 1.42) * 0.8, 0).normalized())
			Smooth.quad(k, ids.map(func(q: int) -> Vector3: return xf * (g[q] as Vector3)), nn, canvas)
	for z: float in [-1.55, -0.78, 0.0, 0.78, 1.55]:
		for i in 10:
			var a0 := PI * i / 10.0
			var a1 := PI * (i + 1) / 10.0
			Smooth.tube(k, xf * Vector3(-cos(a0) * 0.77, 1.40 + pow(sin(a0), 0.8) * 1.12, z), xf * Vector3(-cos(a1) * 0.77, 1.40 + pow(sin(a1), 0.8) * 1.12, z), 0.018, wood, 5)
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, 1.0, 0)), Vector3(2.0, 1.3, 3.8), "", true)


static func raccoon(k: LandmarkKit, xf: Transform3D, fur: String, dark: String) -> void:
	egg(k, xf, Vector3(0, 0.17, 0.04), Vector3(0.13, 0.15, 0.20), fur)
	egg(k, xf, Vector3(0, 0.31, -0.17), Vector3(0.105, 0.095, 0.11), fur)
	egg(k, xf, Vector3(0, 0.285, -0.27), Vector3(0.045, 0.04, 0.06), fur)
	egg(k, xf, Vector3(0, 0.30, -0.325), Vector3(0.016, 0.014, 0.014), dark)
	for s: float in [-1.0, 1.0]:
		egg(k, xf, Vector3(s * 0.05, 0.325, -0.245), Vector3(0.042, 0.026, 0.03), dark)
		egg(k, xf, Vector3(s * 0.075, 0.41, -0.15), Vector3(0.034, 0.04, 0.02), fur)
		limb(k, xf, [[Vector3(s * 0.08, 0.16, -0.12), 0.045], [Vector3(s * 0.09, 0.02, -0.16), 0.03]], dark, 7)
		limb(k, xf, [[Vector3(s * 0.10, 0.12, 0.14), 0.06], [Vector3(s * 0.11, 0.02, 0.10), 0.035]], fur, 7)
	for i in 6:
		var a := 0.24 + i * 0.07
		egg(k, xf, Vector3(0.03 * i, 0.12 + 0.035 * i, a), Vector3(0.052, 0.052, 0.05), dark if i % 2 == 0 else fur)
