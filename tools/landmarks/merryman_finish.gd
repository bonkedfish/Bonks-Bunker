# MerrymanFinish - D-218: the 1926 auditorium in its faded glory: a gilded proscenium, pilasters and damask panels, a painted coffered ceiling with a chandelier hanging
# by one chain, sconces, footlights - and the ghost light, the single bulb theatres leave burning on an empty stage. Plus flats, ropes, sandbags, dressing-table bulbs,
# lobby lamps. Depends on: LandmarkKit, WornTrim, WornFurniture, WornDress, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func build(k: LandmarkKit, d: Dictionary, fy: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1926
	_proscenium(k, fy)
	_house(k, fy, rng)
	_stage(k, fy, rng)
	_rooms(k, d, fy, rng)


static func _proscenium(k: LandmarkKit, fy: float) -> void:
	var x := -9.74   # house face of the proscenium wall
	k.block(Vector3(x - 0.01, -1.0, -15.6), Vector3(x, 13.4, -7.9), "house_wall", false)
	k.block(Vector3(x - 0.01, -1.0, 7.9), Vector3(x, 13.4, 11.6), "house_wall", false)
	k.block(Vector3(x - 0.01, 8.9, -7.9), Vector3(x, 13.4, 7.9), "house_wall", false)
	# three stepped gold bands round the arch with rosettes on the middle one
	for i in 3:
		var o := 0.16 + i * 0.30
		var t := [0.30, 0.18, 0.28][i] as float
		var out := [0.16, 0.10, 0.22][i] as float
		var m: String = ["gilt", "trim_cream", "gilt"][i]
		for s: float in [-1.0, 1.0]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(x + out * 0.5, 4.2, s * (7.0 + o))), Vector3(out, 8.2, t), m)
		WornTrim.bx(k, Transform3D(Basis(), Vector3(x + out * 0.5, 8.15 + o, 0)), Vector3(out, t, 14.0 + o * 2.0 + t), m)
	for i in 34:
		var a := i / 33.0
		var p := Vector3(x + 0.12, 8.61, lerpf(-7.2, 7.2, a))
		_rosette(k, p, Vector3.RIGHT, 0.10)
	for s: float in [-1.0, 1.0]:
		for i in 18:
			_rosette(k, Vector3(x + 0.12, 0.6 + i * 0.44, s * 7.46), Vector3.RIGHT, 0.10)
		# side columns with fluting and capitals
		var c := Transform3D(Basis(), Vector3(x + 0.30, 0.0, s * 8.7))
		Smooth.lathe(k, c, [[0.46, -0.9], [0.46, -0.35], [0.40, -0.28], [0.42, -0.15], [0.33, -0.05], [0.30, 7.6], [0.36, 7.7], [0.34, 7.85], [0.52, 8.45], [0.56, 8.6], [0.56, 8.75]], "trim_cream", 20)
		for i in 12:
			var a := TAU * i / 12.0
			Smooth.tube(k, c * Vector3(cos(a) * 0.315, 0.1, sin(a) * 0.315), c * Vector3(cos(a) * 0.302, 7.5, sin(a) * 0.302), 0.028, "gilt", 5)
			Smooth.soft_box(k, c * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.5), Vector3(cos(a) * 0.42, 8.15, sin(a) * 0.42)), Vector3(0.07, 0.5, 0.17), 0.03, "gilt")
	# cartouche over the arch: a sun with a mask on either side
	var m := Vector3(x + 0.20, 9.9, 0)
	Smooth.lathe(k, Transform3D(Basis(Vector3.BACK, -PI * 0.5), m), [[0.0, 0.22], [0.45, 0.18], [0.62, 0.05], [0.72, 0.08], [0.78, 0.0]], "gilt", 24)
	for i in 18:
		var a := TAU * i / 18.0
		WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, a), m + Vector3(-0.05, cos(a) * 1.15, sin(a) * 1.15)), Vector3(0.07, 0.75 if i % 2 == 0 else 0.45, 0.10), "gilt")
	for s: float in [-1.0, 1.0]:
		var f := Transform3D(Basis(Vector3.UP, PI * 0.5), m + Vector3(-0.02, -0.1, s * 2.4))
		Smooth.lathe(k, f * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.45, 1.35)), Vector3.ZERO), [[0.62, 0.0], [0.60, 0.12], [0.42, 0.36], [0.0, 0.5]], "trim_cream", 20)
		for e: float in [-1.0, 1.0]:
			WornTrim.bx(k, f * Transform3D(Basis(Vector3.BACK, e * s * 0.35), Vector3(e * 0.23, 0.18, 0.20)), Vector3(0.22, 0.09, 0.04), "wood_dark")
		for i in 7:
			var q := -0.30 + i * 0.10
			WornTrim.bx(k, f * Transform3D(Basis(Vector3.BACK, s * q * 2.0), Vector3(q, -0.33 + s * (q * q * 2.2 - 0.1), 0.17)), Vector3(0.11, 0.07, 0.05), "wood_dark")


static func _rosette(k: LandmarkKit, p: Vector3, n: Vector3, r: float) -> void:
	var y := n
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	Smooth.lathe(k, Transform3D(Basis(x, y, x.cross(y)), p), [[r, 0.0], [r * 0.9, r * 0.35], [r * 0.55, r * 0.22], [r * 0.4, r * 0.5], [0.0, r * 0.62]], "gilt", 8)


static func _house(k: LandmarkKit, fy: float, rng: RandomNumberGenerator) -> void:
	for s: float in [-1.0, 1.0]:
		var z := -15.64 if s < 0.0 else 11.64   # inner faces of the side walls
		var inw := -s
		k.block(Vector3(-9.7, -1.0, minf(z, z + inw * 0.01)), Vector3(32.6, 13.4, maxf(z, z + inw * 0.01)), "house_wall", false)
		for y: float in [1.55, 9.6]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(2.0, y, z + inw * 0.05)), Vector3(23.4, 0.16, 0.10), "gilt" if y > 5.0 else "trim_wood")
		k.block(Vector3(-9.7, -1.0, minf(z + inw * 0.01, z + inw * 0.03)), Vector3(13.6, 1.5, maxf(z + inw * 0.01, z + inw * 0.03)), "house_dado", false)
		for i in 6:
			var x := -9.0 + i * 4.5
			WornTrim.bx(k, Transform3D(Basis(), Vector3(x, 5.6, z + inw * 0.09)), Vector3(0.62, 8.0, 0.18), "trim_cream")
			WornTrim.bx(k, Transform3D(Basis(), Vector3(x, 1.1, z + inw * 0.12)), Vector3(0.74, 1.0, 0.24), "trim_cream")
			for q: float in [-0.18, 0.0, 0.18]:
				Smooth.tube(k, Vector3(x + q, 1.8, z + inw * 0.18), Vector3(x + q, 8.8, z + inw * 0.18), 0.03, "gilt", 5)
			Smooth.soft_box(k, Transform3D(Basis(), Vector3(x, 9.3, z + inw * 0.14)), Vector3(0.86, 0.55, 0.32), 0.10, "gilt")
			if i == 5:
				continue
			var c := x + 2.25   # damask panel in a gilt frame with an arched head, sconce in the middle
			k.block(Vector3(c - 1.35, 2.2, minf(z + inw * 0.012, z + inw * 0.03)), Vector3(c + 1.35, 7.6, maxf(z + inw * 0.012, z + inw * 0.03)), "damask", false)
			for e: float in [-1.0, 1.0]:
				WornTrim.bx(k, Transform3D(Basis(), Vector3(c + e * 1.38, 4.9, z + inw * 0.04)), Vector3(0.09, 5.4, 0.07), "gilt")
			WornTrim.bx(k, Transform3D(Basis(), Vector3(c, 2.18, z + inw * 0.04)), Vector3(2.85, 0.09, 0.07), "gilt")
			for j in 10:
				var a0 := PI * j / 10.0
				var a1 := PI * (j + 1) / 10.0
				var p0 := Vector3(c - cos(a0) * 1.38, 7.6 + sin(a0) * 0.85, z + inw * 0.045)
				var p1 := Vector3(c - cos(a1) * 1.38, 7.6 + sin(a1) * 0.85, z + inw * 0.045)
				Smooth.tube(k, p0, p1, 0.05, "gilt", 6)
				k.tri(Vector3(c, 7.6, z + inw * 0.02), p1 - Vector3(0, 0, inw * 0.02), p0 - Vector3(0, 0, inw * 0.02), "damask")
				k.tri(Vector3(c, 7.6, z + inw * 0.02), p0 - Vector3(0, 0, inw * 0.02), p1 - Vector3(0, 0, inw * 0.02), "damask")
			_sconce(k, Vector3(c, 4.3, z + inw * 0.05), inw, rng.randf() < 0.7)
	# back wall, balcony front: swags and lamps
	k.block(Vector3(32.62, 0.15, -15.6), Vector3(32.63, 13.4, 11.6), "house_wall", false)
	for i in 9:
		var z := -12.2 + i * 2.55
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(14.31, 5.25, z)), 2.3, 0.82, "gilt", "damask")
		_rosette(k, Vector3(14.29, 5.25, z + 1.275), Vector3.LEFT, 0.13)
	WornTrim.bx(k, Transform3D(Basis(), Vector3(14.36, 5.80, -2.0)), Vector3(0.34, 0.10, 23.2), "wood_dark")
	Smooth.tube(k, Vector3(14.30, 6.05, -13.4), Vector3(14.30, 6.05, 9.4), 0.022, "gilt", 7)
	for i in 5:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(18.0, 3.82, -11.0 + i * 4.5)), Vector3(7.8, 0.20, 0.24), "trim_cream")
	for z: float in [-9.0, -2.0, 5.0]:   # columns that carry the balcony stand behind the last row
		k.cylinder(Vector3(14.75, 0.15, z), 0.15, 3.75, "trim_cream", 14, true)
		Smooth.lathe(k, Transform3D(Basis(), Vector3(14.75, 0.15, z)), [[0.24, 0.0], [0.24, 0.16], [0.17, 0.22]], "gilt", 14)
		Smooth.lathe(k, Transform3D(Basis(), Vector3(14.75, 3.5, z)), [[0.15, 0.0], [0.20, 0.06], [0.18, 0.12], [0.30, 0.38]], "gilt", 14)
	# ceiling: a blue field in gilt coffers, cornice, dome ring and the chandelier
	k.block(Vector3(-9.7, 13.28, -15.6), Vector3(32.6, 13.30, 11.6), "ceil_house", false)
	for i in 9:
		for j in 5:
			var c := Vector3(-7.2 + i * 4.65, 13.24, -12.9 + j * 5.45)
			k.block(c - Vector3(1.75, 0.0, 2.1), c + Vector3(1.75, 0.02, 2.1), "ceil_blue", false)
			for e: float in [-1.0, 1.0]:
				WornTrim.bx(k, Transform3D(Basis(), c + Vector3(e * 1.8, -0.04, 0)), Vector3(0.12, 0.14, 4.4), "gilt")
				WornTrim.bx(k, Transform3D(Basis(), c + Vector3(0, -0.04, e * 2.15)), Vector3(3.7, 0.14, 0.12), "gilt")
			_rosette(k, c, Vector3.DOWN, 0.34)
	for i in 10:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(-9.5 + i * 4.65, 13.12, -2.0)), Vector3(0.7, 0.34, 27.2), "trim_cream")
	for j in 6:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(11.4, 13.14, -15.6 + j * 5.45)), Vector3(42.3, 0.30, 0.6), "trim_cream")
	WornTrim.room_trim(k, [-9.7, -15.62, 32.6, 11.62], fy, 13.0, {"cornice": "gilt", "size": 4.0})
	_chandelier(k, Vector3(1.8, 13.0, -2.0))
	# programmes, plaster, one seat torn out
	for i in 60:
		var p := Vector3(rng.randf_range(-6.0, 12.0), 0.0, rng.randf_range(-14.0, 10.0))
		p.y = -0.82 + (p.x + 6.5) * 0.0527 + 0.012
		k._draw_box(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Vector3(0.14, 0.003, 0.21), "paper", [])
	WornFurniture.rubble(k, Vector3(-7.6, -0.84, 8.8), 1.1, 34, 0.34, ["trim_cream", "house_wall", "gilt"], 61)


static func _sconce(k: LandmarkKit, p: Vector3, inw: float, lit: bool) -> void:
	Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * inw), p), [[0.16, 0.0], [0.13, 0.04], [0.05, 0.07], [0.0, 0.08]], "gilt", 14)
	for e: float in [-1.0, 0.0, 1.0]:
		var c := p + Vector3(e * 0.22, 0.05 + 0.10 * (1.0 - absf(e)), inw * 0.24)
		Smooth.tube(k, p + Vector3(0, 0, inw * 0.05), c - Vector3(0, 0.12, 0), 0.012, "gilt", 5)
		Smooth.tube(k, c - Vector3(0, 0.12, 0), c, 0.012, "gilt", 5)
		Smooth.lathe(k, Transform3D(Basis(), c), [[0.02, 0.0], [0.05, 0.02], [0.018, 0.03], [0.018, 0.12]], "trim_cream", 8)
		Smooth.lathe(k, Transform3D(Basis(), c), [[0.018, 0.12], [0.026, 0.15], [0.0, 0.21]], "bulb_warm" if lit else "trim_cream", 7)


static func _chandelier(k: LandmarkKit, top: Vector3) -> void:
	var c := Transform3D(Basis(Vector3.BACK, 0.17) * Basis(Vector3.RIGHT, 0.05), top - Vector3(0, 3.1, 0))
	Smooth.lathe(k, Transform3D(Basis(), top), [[0.0, -0.18], [0.25, -0.16], [0.9, -0.04], [1.0, 0.05]], "gilt", 24)
	Smooth.tube(k, top, c * Vector3(0, 1.2, 0), 0.03, "gilt", 6)
	Smooth.tube(k, top + Vector3(0.5, 0, 0), c * Vector3(0.9, 0.35, 0.3), 0.012, "gilt", 4)
	Smooth.lathe(k, c, [[0.0, -0.85], [0.08, -0.78], [0.16, -0.55], [0.10, -0.35], [0.22, -0.05], [0.12, 0.2], [0.18, 0.5], [0.08, 0.8], [0.05, 1.2], [0.0, 1.22]], "gilt", 16)
	for ring: Array in [[1.35, 0.0, 16], [0.85, 0.48, 10]]:
		var n := int(ring[2])
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var p0 := Vector3(cos(a0) * float(ring[0]), ring[1], sin(a0) * float(ring[0]))
			var p1 := Vector3(cos(a1) * float(ring[0]), ring[1], sin(a1) * float(ring[0]))
			Smooth.tube(k, c * p0, c * p1, 0.035, "gilt", 6)
			if i % 2 == 0:
				Smooth.tube(k, c * p0, c * Vector3(0, float(ring[1]) - 0.15, 0), 0.02, "gilt", 5)
			if (i * 5) % 7 != 0:
				Smooth.lathe(k, c * Transform3D(Basis(), p0), [[0.05, 0.02], [0.07, 0.05], [0.022, 0.06], [0.022, 0.20]], "trim_cream", 8)
				Smooth.lathe(k, c * Transform3D(Basis(), p0), [[0.022, 0.20], [0.032, 0.24], [0.0, 0.33]], "bulb_warm" if (i * 3) % 4 else "trim_cream", 7)
			for j in 3:   # strings of glass drops
				var t := (j + 0.5) / 3.0
				var p := p0.lerp(p1, t) - Vector3(0, 0.12 + 0.10 * sin(PI * t), 0)
				Smooth.lathe(k, c * Transform3D(Basis(), p), [[0.0, -0.07], [0.022, -0.02], [0.0, 0.05]], "mirror", 5)


static func _stage(k: LandmarkKit, fy: float, rng: RandomNumberGenerator) -> void:
	# the ghost light: cast foot, pole, wire cage, one bulb
	var g := Transform3D(Basis(), Vector3(-15.2, fy + 0.03, -2.0))
	Smooth.lathe(k, g, [[0.26, 0.0], [0.26, 0.025], [0.06, 0.06], [0.018, 0.09], [0.018, 1.75], [0.035, 1.76], [0.035, 1.84], [0.0, 1.85]], "steel", 16)
	WornDress.ball(k, g * Transform3D(Basis(), Vector3(0, 1.94, 0)), 0.055, "ghost", 7)
	for i in 6:
		var a := TAU * i / 6.0
		Smooth.tube(k, g * Vector3(cos(a) * 0.035, 1.80, sin(a) * 0.035), g * Vector3(cos(a) * 0.10, 1.94, sin(a) * 0.10), 0.0035, "steel", 3)
		Smooth.tube(k, g * Vector3(cos(a) * 0.10, 1.94, sin(a) * 0.10), g * Vector3(0, 2.10, 0), 0.0035, "steel", 3)
	# footlights along the apron, a prompt box, coils of rope, sandbags on the fly lines
	for i in 13:
		var c := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-7.22, fy + 0.02, -6.4 + i * 1.07 - 2.0 + 0.6))
		if absf(c.origin.z) < 9.0:
			Smooth.lathe(k, c, [[0.13, 0.0], [0.15, 0.05], [0.12, 0.16], [0.02, 0.22], [0.0, 0.22]], "gilt", 10)
	for i in 9:
		var z := -14.9
		var x := -23.6 + i * 1.35
		Smooth.tube(k, Vector3(x, fy + 1.1, z), Vector3(x, fy + 14.0, z), 0.014, "rope", 5)
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, rng.randf()), Vector3(x, fy + 1.5 + 0.7 * rng.randf(), z)), Vector3(0.30, 0.46, 0.24), 0.10, "rope")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(-18.2, fy + 1.05, -14.9)), Vector3(12.4, 0.10, 0.14), "wood")
	for e: float in [-24.2, -18.2, -12.2]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(e, fy + 0.52, -14.9)), Vector3(0.10, 1.04, 0.12), "wood")
	for i in 4:
		for j in 6:
			Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, 0.05 * j), Vector3(-22.6 + i * 2.9, fy + 0.04 + j * 0.03, -13.9)), [[0.22 + 0.02 * (j % 2), -0.016], [0.25 + 0.02 * (j % 2), 0.0], [0.22 + 0.02 * (j % 2), 0.016], [0.19, 0.0], [0.22 + 0.02 * (j % 2), -0.016]], "rope", 14)
	# a half-struck set: a moonlit town of flats at the back
	for i in 6:
		var h := 2.6 + 0.9 * absf(sin(i * 2.2))
		var c := Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.08 * sin(i * 3.0)), Vector3(-22.6, fy + 0.03, -5.8 + i * 1.75))
		WornTrim.bx(k, c * Transform3D(Basis(), Vector3(0, h * 0.5, 0)), Vector3(1.65, h, 0.03), "flat" if i % 2 else "w_recep")
		for e: float in [-1.0, 1.0]:
			WornTrim.bx(k, c * Transform3D(Basis(Vector3.BACK, e * -0.72), Vector3(e * 0.42, h + 0.32, 0)), Vector3(1.15, 0.07, 0.10), "wood_dark")
			for y: float in [1.2, 2.1]:
				WornTrim.bx(k, c * Transform3D(Basis(), Vector3(e * 0.40, y, 0.02)), Vector3(0.40, 0.52, 0.012), "bulb_warm" if (i + int(y)) % 3 == 0 and e > 0.0 else "ceil_blue")


static func _rooms(k: LandmarkKit, d: Dictionary, fy: float, rng: RandomNumberGenerator) -> void:
	# dressing rooms: bulbs round the mirrors, wigs and pots on the counters
	for x: float in [-8.0, 0.0, 18.0, 26.0]:
		for i in 15:
			var q := x - 3.5 + i * 0.5
			for y: float in [1.12, 2.10]:
				WornDress.ball(k, Transform3D(Basis(), Vector3(q, y, -24.18)), 0.035, "bulb_warm" if rng.randf() < 0.6 else "trim_cream", 5)
		for i in 9:
			var p := Vector3(x - 3.2 + i * 0.8 + rng.randf() * 0.2, fy + 0.86, -23.95 + rng.randf() * 0.2)
			match i % 3:
				0: Smooth.lathe(k, Transform3D(Basis(), p), [[0.0, 0.0], [0.035, 0.0], [0.035, 0.06], [0.03, 0.07], [0.0, 0.07]], ["gilt", "seat", "trim_cream"][(i + int(x)) % 3 if (i + int(x)) >= 0 else 0], 8)
				1: WornFurniture.bottle(k, Transform3D(Basis(), p), 0.16, "glass_amber")
				2:
					Smooth.lathe(k, Transform3D(Basis(), p), [[0.07, 0.0], [0.05, 0.04], [0.045, 0.12], [0.075, 0.18], [0.085, 0.28], [0.05, 0.36], [0.0, 0.38]], "trim_cream", 10)
					if i % 2 == 0:
						Smooth.lathe(k, Transform3D(Basis(), p + Vector3(0, 0.2, 0)), [[0.10, 0.0], [0.115, 0.10], [0.07, 0.20], [0.0, 0.215]], "costume", 10)
		k._draw_box(Transform3D(Basis(Vector3.UP, 0.12), Vector3(x, fy + 0.012, -21.6)), Vector3(3.0, 0.012, 1.9), "house_floor", [])
	# lobby: lamps on short chains, sofas, playbills in frames, velvet ropes to the doors
	for l: Dictionary in d.lights:
		var p: Array = l.pos
		if float(p[1]) > 2.9 and float(p[1]) < 3.3 and float(p[2]) > 12.0 and float(p[0]) > -28.0 and float(p[0]) < 33.0:
			WornTrim.pendant(k, Transform3D(Basis(), Vector3(p[0], 3.74, p[2])), 0.55, 0.30, "gilt", "bulb_warm")
		elif float(p[1]) > 2.9 and float(p[1]) < 3.3:
			WornTrim.tube_light(k, Transform3D(Basis(), Vector3(p[0], 3.66, p[2])), 1.24, "trim_cream", "bulb_warm" if rng.randf() < 0.8 else "trim_cream", 0.05)
	for i in 5:
		WornFurniture.frame(k, Transform3D(Basis(), Vector3(13.6 + i * 1.7, 1.95, 12.20)), 0.95, 1.35, "gilt", ["paper", "w_recep", "damask", "paper", "flat"][i])
	WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, PI), Vector3(7.0, fy, 21.4)), 2.2, "seat", "trim_wood", 0.6)
	WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, PI), Vector3(14.6, fy, 21.4)), 2.2, "seat", "trim_wood")
	WornTrim.ropes(k, PackedVector3Array([Vector3(20.2, fy, 18.4), Vector3(20.2, fy, 20.6), Vector3(20.2, fy, 22.8)]), "gilt", "curtain_red")
	WornTrim.ropes(k, PackedVector3Array([Vector3(26.8, fy, 18.4), Vector3(26.8, fy, 20.6)]), "gilt", "curtain_red")
	WornFurniture.papers(k, Vector3(10, fy, 17), 5.0, 40, "paper", 26)
	for i in 6:   # reception: round tables have chairs now, two of them down
		var t: Array = [[-24, 14.5], [-18, 17.5], [-12, 14.5], [-9, 18], [-24, 14.5], [-18, 17.5]][i]
		var a := i * 1.9
		var c := Transform3D(Basis(Vector3.UP, -a - PI * 0.5), Vector3(float(t[0]) + cos(a) * 1.25, fy, float(t[1]) + sin(a) * 1.25))
		if i % 3 == 2:
			WornFurniture.fallen_chair(k, c, "seat", "trim_wood")
		else:
			WornFurniture.chair(k, c, "seat", "trim_wood", "slat")
	WornFurniture.papers(k, Vector3(10, fy, -17.2), 4.0, 16, "paper", 27)
	for i in 5:   # scene shop: paint pots, flats stacked, sawdust
		Smooth.lathe(k, Transform3D(Basis(), Vector3(-37.8 + i * 0.7, fy + 0.83, 5.0 + 0.2 * sin(i * 3.0))), [[0.0, 0.0], [0.09, 0.0], [0.09, 0.18], [0.095, 0.19], [0.08, 0.19], [0.075, 0.12], [0.0, 0.12]], ["steel", "gilt", "seat", "ceil_blue", "steel"][i], 12)
