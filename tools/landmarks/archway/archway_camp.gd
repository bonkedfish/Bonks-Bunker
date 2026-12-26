# ArchwayCamp - D-218: Evan Jerkin Jenkins' home in the south tower: walls papered with crumpled foil, the wall of connections with its red string, a bed on
# pallets, candles, radio desk, a colander antenna aimed at the interstate, his spoon pile and Gary the wagon wheel. Evan's place (2, 47.5) and the stashes are free.
# Depends on: LandmarkKit, WornTrim, WornFurniture, museum_figures.gd, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const Fig := preload("res://tools/landmarks/archway/museum_figures.gd")


static func build(k: LandmarkKit, tz: float, y: float, rng: RandomNumberGenerator) -> void:
	# foil: overlapping crooked sheets with folded edges, taped, a few hanging loose
	for w: Array in [[Vector3(-9.96, y, tz - 5.3), PI * 0.5, 10.7], [Vector3(9.96, y, tz + 5.4), -PI * 0.5, 10.7], [Vector3(9.9, y, tz + 5.46), PI, 19.8]]:
		var xf := Transform3D(Basis(Vector3.UP, w[1]), w[0])
		var right := -1.0 if float(w[1]) > 0.0 and float(w[1]) < 3.0 else 1.0
		var L := float(w[2])
		var n := int(L / 1.15)
		for i in n:
			for j in 4:
				if rng.randf() < 0.0:
					continue
				var c := Vector3(right * (0.6 + (L - 1.2) * i / (n - 1.0)), 0.72 + j * 1.36, 0.012 + 0.008 * rng.randf())
				k._draw_box(xf * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)) * Basis(Vector3.RIGHT, rng.randf_range(-0.012, 0.012)), c), Vector3(1.28, 1.48, 0.008), "foil" if (i + j) % 3 != 0 else "foil_b", [])
				if rng.randf() < 0.5:
					k._draw_box(xf * Transform3D(Basis(Vector3.BACK, rng.randf_range(0.6, 1.0)), c + Vector3(0.6 * (1.0 if rng.randf() < 0.5 else -1.0), 0.7, 0.012)), Vector3(0.26, 0.05, 0.004), "tape", [])
	k.block(Vector3(9.955, y, tz - 5.45), Vector3(9.965, y + 6.15, tz + 5.45), "skin_tower", false)
	WornTrim.beams(k, [-10.0, tz - 5.5, 10.0, tz + 5.5], y + 6.2, 2.7, Vector2(0.24, 0.30), "timber")
	# bed on pallets, quilt, a second-hand pillow
	for i in 2:
		for q in 7:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(-9.1 + i * 1.15, y + 0.13, tz + 2.75 + q * 0.33)), Vector3(1.1, 0.025, 0.26), "wagon_wood")
		for z: float in [2.7, 3.65, 4.7]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(-9.1 + i * 1.15, y + 0.06, tz + z)), Vector3(1.1, 0.12, 0.10), "wagon_wood")
	Smooth.soft_box(k, Transform3D(Basis(), Vector3(-8.5, y + 0.25, tz + 3.65)), Vector3(2.1, 0.22, 2.2), 0.09, "mattress")
	Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.1), Vector3(-8.4, y + 0.35, tz + 3.3)), Vector3(2.0, 0.12, 1.5), 0.05, "quilt")
	Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.2), Vector3(-8.7, y + 0.43, tz + 4.5)), Vector3(0.7, 0.16, 0.42), 0.07, "canvas")
	k.box_xf(Transform3D(Basis(), Vector3(-8.5, y + 0.15, tz + 3.65)), Vector3(2.2, 0.3, 2.3), "", true)
	# radio desk: receivers, dials, headphones, the colander antenna on a tripod
	WornFurniture.table(k, Transform3D(Basis(Vector3.UP, PI), Vector3(-5.6, y, tz + 4.85)), Vector3(1.7, 0.76, 0.72), "wagon_wood", "timber", "trestle")
	for q: Array in [[-6.05, 0.30, 0.42, 0.55], [-5.45, 0.22, 0.32, 0.44]]:
		var r := Transform3D(Basis(Vector3.UP, PI), Vector3(q[0], y + 0.76, tz + 4.95))
		WornTrim.bx(k, r * Transform3D(Basis(), Vector3(0, float(q[1]) * 0.5, 0)), Vector3(q[3], q[1], 0.3), "iron")
		for d in 3:
			var kn := r * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.16 + d * 0.13, float(q[1]) * 0.35, 0.15))
			Smooth.lathe(k, kn, [[0.028, 0.0], [0.025, 0.025], [0.0, 0.026]], "bronze", 10)
		k.disc(r * Vector3(0.12, float(q[1]) * 0.72, 0.153), 0.05, "lamp_glow", 12, r.basis * Vector3.BACK)
	var an := Vector3(-3.6, y, tz + 4.7)
	for i in 3:
		Smooth.tube(k, an + Vector3(cos(i * 2.1) * 0.45, 0, sin(i * 2.1) * 0.45), an + Vector3(0, 1.5, 0), 0.016, "iron", 6)
	Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, -1.0), an + Vector3(0, 1.62, 0)), [[0.0, 0.0], [0.12, 0.02], [0.22, 0.09], [0.27, 0.19], [0.29, 0.20]], "foil", 18)
	Smooth.tube(k, an + Vector3(0, 1.62, 0), an + Vector3(0, 1.85, -0.42), 0.008, "bronze", 5)
	# spoons
	for i in 70:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.42
		var p := Vector3(-3.0 + cos(a) * r, y + 0.02 + (0.42 - r) * 0.5 * rng.randf(), tz + 2.6 + sin(a) * r)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)), p)
		k._draw_box(xf, Vector3(0.012, 0.004, 0.13), "foil", [])
		Fig.egg(k, xf, Vector3(0, 0, 0.085), Vector3(0.018, 0.005, 0.028), "foil")
	# Gary leans on the wall, on his own rug, with a party hat's dignity
	Fig.wheel(k, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, -0.14), Vector3(-1.0, y + 0.70, tz + 5.18)), 0.70, "wagon_wood", "iron")
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.1), Vector3(-1.0, y + 0.008, tz + 4.8)), Vector3(1.7, 0.012, 1.0), "quilt", [])
	for s: float in [-1.0, 1.0]:
		Fig.egg(k, Transform3D(Basis(), Vector3(-1.0 + s * 0.17, y + 0.92, tz + 4.98)), Vector3.ZERO, Vector3(0.055, 0.055, 0.02), "paper")
		Fig.egg(k, Transform3D(Basis(), Vector3(-1.0 + s * 0.17, y + 0.92, tz + 4.965)), Vector3.ZERO, Vector3(0.022, 0.022, 0.012), "iron")
	# candles on crates and along the wall
	for q: Array in [[-6.9, 2.0], [3.6, 4.9], [-9.4, 0.6]]:
		WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, q[1]), Vector3(q[0], y, tz + float(q[1]))), Vector3(0.62, 0.42, 0.45), "wagon_wood")
		for i in 4:
			var h := rng.randf_range(0.06, 0.18)
			var c := Transform3D(Basis(), Vector3(float(q[0]) - 0.18 + i * 0.12, y + 0.44, tz + float(q[1]) + rng.randf_range(-0.12, 0.12)))
			Smooth.lathe(k, c, [[0.0, 0.0], [0.05, 0.0], [0.028, 0.012], [0.024, h], [0.0, h - 0.004]], "wax", 9)
			Smooth.lathe(k, c, [[0.0, h + 0.005], [0.011, h + 0.022], [0.0, h + 0.055]], "lamp_glow", 6)
	# the wall of connections
	var bx := 9.90
	WornTrim.bx(k, Transform3D(Basis(), Vector3(bx, y + 2.4, tz)), Vector3(0.04, 2.8, 7.0), "cork")
	for s: float in [-1.0, 1.0]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(bx, y + 2.4 + s * 1.42, tz)), Vector3(0.09, 0.09, 7.15), "timber")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(bx, y + 2.4, tz + s * 3.53)), Vector3(0.09, 2.9, 0.09), "timber")
	var pins: Array[Vector3] = []
	for i in 34:
		var p := Vector3(bx - 0.03, y + rng.randf_range(1.2, 3.6), tz + rng.randf_range(-3.2, 3.2))
		k._draw_box(Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.14, 0.14)), p), Vector3(0.006, rng.randf_range(0.16, 0.36), rng.randf_range(0.16, 0.30)), ["paper", "paper", "photo_0", "mustard", "photo_1"][i % 5], [])
		pins.append(p + Vector3(-0.012, 0.08, 0))
		Fig.egg(k, Transform3D(Basis(), pins[i]), Vector3.ZERO, Vector3(0.014, 0.014, 0.014), "string")
	for i in 30:
		var a := pins[rng.randi() % pins.size()]
		var b := pins[(i * 5) % pins.size()] if i % 3 == 0 else pins[9]
		if a.distance_to(b) > 0.3:
			Smooth.tube(k, a, b, 0.0045, "string", 4)
	# reading chair, lamp, towers of tapes and tins
	WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.3), Vector3(5.9, y, tz - 1.9)), 0.98, "quilt", "timber", 0.6)
	for i in 3:
		var base := Vector3([7.4, 6.9, -8.9][i], y, tz + [-4.6, -4.9, -4.7][i])
		for j in 5 + i * 2:
			WornFurniture.carton(k, Transform3D(Basis(Vector3.UP, 0.25 * sin(j * 3.0 + i)), base + Vector3(0, j * 0.10, 0)), Vector3(0.30, 0.095, 0.22), ["iron", "paper", "mustard"][(i + j) % 3])
	for i in 26:
		var p := Vector3(rng.randf_range(-6.0, 6.0), y, tz + rng.randf_range(-4.5, 4.5))
		if p.distance_to(Vector3(2.0, y, tz + 1.5)) < 1.2:
			continue
		var up := rng.randf() < 0.6
		Smooth.lathe(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * (Basis() if up else Basis(Vector3.RIGHT, PI * 0.5)), p + Vector3(0, 0.0 if up else 0.04, 0)), [[0.0, 0.0], [0.04, 0.0], [0.04, 0.11], [0.036, 0.11], [0.034, 0.02], [0.0, 0.02]], ["iron", "rust", "foil_b"][i % 3], 10)
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.8, y + 0.008, tz + 0.6)), Vector3(4.2, 0.012, 3.0), "rug", [])
	WornFurniture.papers(k, Vector3(6.5, y, tz + 0.5), 2.6, 40, "paper", 91)
	WornTrim.bx(k, Transform3D(Basis(), Vector3(0, y + 5.4, tz - 5.0)), Vector3(12.0, 0.05, 0.05), "iron")
	for i in 14:   # strings of tins hang in the opening like wind chimes
		var x := -5.6 + i * 0.86
		var l := 1.0 + 0.7 * absf(sin(i * 1.7))
		Smooth.tube(k, Vector3(x, y + 5.4, tz - 5.0), Vector3(x, y + 5.4 - l, tz - 5.0), 0.004, "string", 3)
		Smooth.lathe(k, Transform3D(Basis(), Vector3(x, y + 5.3 - l, tz - 5.0)), [[0.036, 0.0], [0.04, 0.004], [0.04, 0.11], [0.0, 0.11]], ["foil", "rust"][i % 2], 9)
