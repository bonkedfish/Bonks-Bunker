# ChillersCamp - D-218: the camp on the south lawn: ridge tents with poles and guy ropes, a stone fire ring with real logs, the van. Places from
# data/landmarks/chillers_hq.json "camp". Depends on: LandmarkKit, WornTrim, WornFurniture, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func build(k: LandmarkKit, c: Dictionary, rng: RandomNumberGenerator) -> void:
	for t: Array in c.tents:
		_tent(k, Vector3(t[0], 0, t[1]), float(t[2]), "canvas" if rng.randf() < 0.5 else "canvas_b")
	var f: Array = c.fire
	var fp := Vector3(f[0], 0, f[1])
	for i in 11:
		var a := TAU * i / 11.0
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, a + 0.3 * sin(i * 5.0)), fp + Vector3(cos(a), 0.11, sin(a)) * Vector3(0.92, 1, 0.92)), Vector3(0.38, 0.27, 0.30) * (0.85 + 0.3 * absf(sin(i * 3.3))), 0.10, "concrete")
	k.disc(fp + Vector3(0, 0.05, 0), 0.8, "ash", 14)
	k.disc(fp + Vector3(0, 0.10, 0), 0.42, "fire", 10)
	for i in 5:
		var a := TAU * i / 5.0
		log_piece(k, fp + Vector3(cos(a) * 0.5, 0.06, sin(a) * 0.5), fp + Vector3(cos(a) * -0.06, 0.42, sin(a) * -0.06), 0.055)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var m := fp + Vector3(cos(a), 0, sin(a)) * 3.0
		var d := Vector3(-sin(a), 0, cos(a))
		log_piece(k, m - d * 1.15 + Vector3(0, 0.25, 0), m + d * 1.15 + Vector3(0, 0.23, 0), 0.24)
		k.box_xf(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), m + Vector3(0, 0.23, 0)), Vector3(0.46, 0.46, 2.3), "", true)
	var v: Array = c.van
	_van(k, Transform3D(Basis(Vector3.UP, float(v[2])), Vector3(v[0], 0, v[1])))
	WornFurniture.table(k, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-9, 0, 34)), Vector3(1.9, 0.74, 0.8), "wood", "wood", "trestle")
	for s: float in [-1.0, 1.0]:
		WornFurniture.chair(k, Transform3D(Basis(Vector3.UP, 0.4 + (PI if s > 0.0 else 0.0)), Vector3(-9 + s * 0.35, 0, 34 + s * 0.75)), "couch_a", "steel", "shell")
	for p: Array in [[-6.4, 42.4], [5.0, 43.0]]:
		WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, float(p[0])), Vector3(p[0], 0, p[1])), Vector3(0.7, 0.55, 0.6), "wood")


# A length of trunk with bark and pale cut ends.
static func log_piece(k: LandmarkKit, a: Vector3, b: Vector3, r: float) -> void:
	Smooth.tube(k, a, b, r, "bark", 12)
	var d := (b - a).normalized()
	k.disc(b + d * 0.002, r * 0.98, "wood", 12, d)
	k.disc(a - d * 0.002, r * 0.98, "wood", 12, -d)


static func _tent(k: LandmarkKit, p: Vector3, yaw: float, mat: String) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	var hw := 1.3
	var hl := 1.6
	var h := 1.5
	var n := 8
	for s: float in [-1.0, 1.0]:   # sides sag between ridge and pegs
		for i in n:
			for j in 5:
				var q := []
				for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var u := float(c[0]) / n
					var v := float(c[1]) / 5.0
					var sag := 0.10 * sin(PI * v) * (0.6 + 0.4 * sin(PI * u)) + 0.03 * sin(u * 21.0) * v
					q.append(xf * Vector3(s * (hw * v - sag * 0.75), h * (1.0 - v) - sag * 0.6 - 0.06 * sin(PI * u) * (1.0 - v), -hl + 2.0 * hl * u))
				if s > 0.0:
					k.quad(q[0], q[1], q[2], q[3], mat)
				else:
					k.quad(q[3], q[2], q[1], q[0], mat)
	var back := [xf * Vector3(-hw, 0, -hl + 0.03), xf * Vector3(hw, 0, -hl + 0.03), xf * Vector3(0, h, -hl + 0.03)]
	k.tri(back[0], back[2], back[1], mat)
	for s: float in [-1.0, 1.0]:   # open flaps
		k.tri(xf * Vector3(s * hw, 0, hl), xf * Vector3(0, h, hl), xf * Vector3(s * (hw + 0.15), 0.0, hl + 0.62), mat)
	for z: float in [-hl, hl]:
		Smooth.tube(k, xf * Vector3(0, 0, z), xf * Vector3(0, h + 0.10, z), 0.02, "wood", 6)
		Smooth.tube(k, xf * Vector3(0, h + 0.06, z), xf * Vector3(0, 0, z + signf(z) * 1.3), 0.006, "sheet_cream", 3)
		for s: float in [-1.0, 1.0]:
			Smooth.tube(k, xf * Vector3(s * hw, 0.02, z), xf * Vector3(s * (hw + 0.55), 0, z + signf(z) * 0.3), 0.006, "sheet_cream", 3)
	Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, 0.08), Vector3(0.1, 0.08, 0.2)), Vector3(0.75, 0.14, 1.9), 0.06, "couch_b")
	Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.1, 0.18, -0.65)), Vector3(0.5, 0.12, 0.3), 0.05, "sheet_cream")
	var a := xf * Vector3(-hw, 0, -hl)
	var b2 := xf * Vector3(hw, 0, -hl)
	var c := xf * Vector3(hw, 0, hl)
	var dd := xf * Vector3(-hw, 0, hl)
	var r0 := xf * Vector3(0, h, -hl)
	var r1 := xf * Vector3(0, h, hl)
	k.trimesh(PackedVector3Array([a, dd, r1, a, r1, r0, b2, r0, r1, b2, r1, c, a, r0, b2, dd, c, r1]))


# The van: rounded lower body, narrower cabin with windows, bumpers, lamps, wheels in arches, a painted sun on each side, a rack with luggage.
static func _van(k: LandmarkKit, xf: Transform3D) -> void:
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, 1.1, 0)), Vector3(2.0, 1.5, 5.0), "", true)
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.92, 0)), Vector3(1.94, 0.98, 4.9), 0.20, "van")
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 1.66, -0.06)), Vector3(1.80, 0.86, 4.55), 0.24, "van_white")
	WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 1.36, 0)), Vector3(1.96, 0.05, 4.70), "chrome")
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var z := -1.72 + i * 1.06
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.895, 1.70, z)), Vector3(0.03, 0.44, 0.92), "glass_dark_pane")
			for e: float in [-1.0, 1.0]:
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.905, 1.70 + e * 0.235, z)), Vector3(0.03, 0.03, 0.98), "chrome")
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.905, 1.70, z + e * 0.475)), Vector3(0.03, 0.47, 0.03), "chrome")
		for z: float in [-1.62, 1.55]:
			var w := xf * Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * 0.74, 0.35, z))
			Smooth.lathe(k, w, [[0.20, 0.0], [0.34, 0.0], [0.355, 0.03], [0.355, 0.19], [0.335, 0.22], [0.22, 0.225]], "tyre", 20)
			Smooth.lathe(k, w, [[0.22, 0.20], [0.20, 0.22], [0.13, 0.205], [0.11, 0.235], [0.0, 0.24]], "chrome", 16)
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.93, 0.72, z)), Vector3(0.10, 0.07, 0.86), "van")
		var sun := Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), xf * Vector3(s * 0.972, 0.98, 0.0))
		sun.basis = xf.basis * Basis(Vector3.BACK, -s * PI * 0.5)
		k.disc(sun.origin, 0.30, "tapestry_b", 20, xf.basis * Vector3(s, 0, 0))
		for i in 12:
			var a := TAU * i / 12.0
			WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, a), Vector3(s * 0.972, 0.98 + cos(a) * 0.40, sin(a) * 0.40)), Vector3(0.006, 0.13, 0.045), "tapestry_b")
		for z: float in [2.36]:
			Smooth.lathe(k, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 0.66, 0.92, z)), [[0.13, 0.0], [0.13, 0.08], [0.11, 0.10], [0.0, 0.11]], "chrome", 14)
		WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s * 0.8, 0.95, -2.42)), Vector3(0.14, 0.3, 0.06), "couch_a")
		Smooth.tube(k, xf * Vector3(s * 0.7, 2.13, -1.7), xf * Vector3(s * 0.7, 2.13, 1.5), 0.02, "chrome", 6)
	WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 1.70, 2.17)), Vector3(1.50, 0.50, 0.04), "glass_dark_pane")
	for z: float in [-2.48, 2.48]:
		Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.50, z)), Vector3(1.90, 0.17, 0.14), 0.06, "chrome")
	for i in 5:
		Smooth.tube(k, xf * Vector3(-0.7, 2.13, -1.6 + i * 0.75), xf * Vector3(0.7, 2.13, -1.6 + i * 0.75), 0.014, "chrome", 5)
	for q: Array in [[-0.2, -1.0, 0.8, 0.3, 0.6, "couch_a"], [0.2, -0.2, 0.7, 0.22, 0.55, "trim_wood"], [-0.1, 0.6, 1.0, 0.26, 0.5, "canvas"]]:
		Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, float(q[1]) * 0.2), Vector3(q[0], 2.15 + float(q[3]) * 0.5, q[1])), Vector3(q[2], q[3], q[4]), 0.06, q[5])
