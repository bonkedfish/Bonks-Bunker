# BigAppleFinish - D-218: the Big Apple Fun Center's own idea: New York as painted by people from Kearney - a plywood Manhattan with lit windows runs the whole width of
# the bowling centre over the pinsetters, a giant apple hangs in the middle, and the carpet is 1994. Plus open joists with ducts and lamps, the pinsetter mouths,
# stacks of tyres. Depends on: LandmarkKit, WornTrim, WornFurniture, WornDress, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const CONFETTI := ["conf_teal", "conf_pink", "conf_yellow", "conf_violet"]


static func build(k: LandmarkKit, d: Dictionary, fy: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1994
	for r: Dictionary in d.get("open_ceilings", []):   # {rect, y, step, depth, along_x}
		WornTrim.joists(k, r.rect, float(r.y), float(r.get("step", 3.6)), float(r.get("depth", 0.6)), "ceiling_steel", bool(r.get("along_x", true)))
		var q: Array = r.rect
		var z := lerpf(float(q[1]), float(q[3]), 0.3)
		WornTrim.duct(k, Vector3(float(q[0]) + 0.5, float(r.y) - 1.0, z), Vector3(float(q[2]) - 0.5, float(r.y) - 1.0, z), 0.8, 0.6, "duct")
	for r: Array in d.get("confetti", []):
		confetti(k, r, fy + 0.004, rng)
	for l: Array in d.get("hang_lamps", []):   # [x, ceiling y, z, drop, radius, shade, glow]
		WornTrim.pendant(k, Transform3D(Basis(), Vector3(l[0], l[1], l[2])), float(l[3]), float(l[4]), str(l[5]), str(l[6]))
	apple(k, Vector3(-38.0, 5.4, -14.0), 1.15)


# Squiggles, triangles and rings of a bowling alley carpet, flat on the floor.
static func confetti(k: LandmarkKit, r: Array, y: float, rng: RandomNumberGenerator) -> void:
	var n := int((float(r[2]) - float(r[0])) * (float(r[3]) - float(r[1])) * 0.9)
	for i in n:
		var c := Vector3(rng.randf_range(float(r[0]) + 0.5, float(r[2]) - 0.5), y, rng.randf_range(float(r[1]) + 0.5, float(r[3]) - 0.5))
		var a := rng.randf() * TAU
		var b := Basis(Vector3.UP, a)
		var s := rng.randf_range(0.10, 0.24)
		var m: String = CONFETTI[rng.randi() % 4]
		match i % 3:
			0: k.tri(c + b * Vector3(0, 0, -s), c + b * Vector3(-s * 0.8, 0, s * 0.6), c + b * Vector3(s * 0.8, 0, s * 0.6), m)
			1:
				for j in 5:   # a wave
					var x0 := -s * 1.6 + j * s * 0.64
					var z0 := s * 0.35 * sin(j * 1.9)
					var z1 := s * 0.35 * sin((j + 1) * 1.9)
					k.quad(c + b * Vector3(x0, 0, z0 - 0.022), c + b * Vector3(x0, 0, z0 + 0.022), c + b * Vector3(x0 + s * 0.64, 0, z1 + 0.022), c + b * Vector3(x0 + s * 0.64, 0, z1 - 0.022), m)
			2:
				for j in 8:
					var t0 := TAU * j / 8.0
					var t1 := TAU * (j + 1) / 8.0
					var p0 := Vector3(cos(t0), 0, sin(t0)) * s * 0.6
					var p1 := Vector3(cos(t1), 0, sin(t1)) * s * 0.6
					k.quad(c + p0 * 0.72, c + p0, c + p1, c + p1 * 0.72, m)


static func apple(k: LandmarkKit, p: Vector3, r: float) -> void:
	var xf := Transform3D(Basis(Vector3.BACK, 0.10), p)
	Smooth.lathe(k, xf, [[0.0, -0.80 * r], [0.22 * r, -0.90 * r], [0.52 * r, -0.86 * r], [0.82 * r, -0.50 * r], [1.0 * r, 0.05 * r], [0.94 * r, 0.50 * r], [0.66 * r, 0.80 * r], [0.34 * r, 0.80 * r], [0.10 * r, 0.62 * r], [0.0, 0.58 * r]], "apple_red", 26)
	Smooth.tube(k, xf * Vector3(0, 0.55 * r, 0), xf * Vector3(0.12 * r, 1.15 * r, 0), 0.05 * r, "wood", 7)
	for i in 6:
		var t0 := i / 6.0
		var t1 := (i + 1) / 6.0
		k.quad(xf * Vector3((0.14 + 0.75 * t0) * r, (1.0 + 0.25 * sin(PI * t0)) * r, -0.20 * r * sin(PI * t0)), xf * Vector3((0.14 + 0.75 * t0) * r, (1.0 + 0.25 * sin(PI * t0)) * r, 0.20 * r * sin(PI * t0)),
			xf * Vector3((0.14 + 0.75 * t1) * r, (1.0 + 0.25 * sin(PI * t1)) * r, 0.20 * r * sin(PI * t1)), xf * Vector3((0.14 + 0.75 * t1) * r, (1.0 + 0.25 * sin(PI * t1)) * r, -0.20 * r * sin(PI * t1)), "conf_teal")
	for i in 40:   # bulbs in two rings, half of them dead
		var a := TAU * i / 20.0
		var y := (0.05 if i < 20 else 0.5) * r
		var q := (1.02 if i < 20 else 0.96) * r
		WornDress.ball(k, xf * Transform3D(Basis(), Vector3(cos(a) * q, y, sin(a) * q)), 0.035, "bulb_warm" if (i * 7) % 5 < 3 else "duct", 4)
	for i in 3:
		Smooth.tube(k, xf * Vector3(cos(i * 2.1) * 0.5 * r, 0.8 * r, sin(i * 2.1) * 0.5 * r), Vector3(p.x + cos(i * 2.1) * 0.5, 7.6, p.z + sin(i * 2.1) * 0.5), 0.012, "steel", 5)


static func pinsetters(k: LandmarkKit, x0: float, x1: float, fy: float, zp: float, lanes: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 212
	var z := zp + 1.0
	var w := (x1 - x0) / lanes
	k.block(Vector3(x0, fy, z + 0.9), Vector3(x1, fy + 2.0, z + 0.95), "pit_black", false)
	for i in lanes + 1:   # division capping walls
		k.block(Vector3(maxf(x0, x0 + i * w - 0.13), fy, z - 0.25), Vector3(minf(x1, x0 + i * w + 0.13), fy + 1.0, z + 0.9), "ball_return", false)
	k.block(Vector3(x0, fy + 0.86, z - 0.05), Vector3(x1, fy + 2.0, z + 0.9), "machine", false)
	for i in lanes:
		var c := x0 + (i + 0.5) * w
		if rng.randf() < 0.75:   # sweep bar, some hang askew
			var t := rng.randf_range(-0.15, 0.15) if rng.randf() < 0.25 else 0.0
			WornTrim.bx(k, Transform3D(Basis(Vector3.BACK, t), Vector3(c, fy + 0.62, z - 0.15)), Vector3(w - 0.35, 0.11, 0.04), "conf_yellow" if i % 3 else "apple_red")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(c, fy + 0.93, z - 0.07)), Vector3(w - 0.3, 0.06, 0.03), "tube_white" if rng.randf() < 0.55 else "duct")
	# masking: night sky boards, three layers of plywood towers with lit windows, a bridge
	k.block(Vector3(x0, fy + 2.0, z - 0.16), Vector3(x1, fy + 5.2, z - 0.08), "sky_board", false)
	for layer in 3:
		var x := x0
		var zz := z - 0.20 - layer * 0.10
		while x < x1 - 0.4:
			var bw := minf(rng.randf_range(0.9, 2.3), x1 - x)
			var h := rng.randf_range(1.0, 2.7) * (1.0 - 0.22 * layer)
			var m: String = ["tower_far", "tower_mid", "tower_near"][layer]
			k.block(Vector3(x, fy + 2.0, zz - 0.03), Vector3(x + bw - 0.04, fy + 2.0 + h, zz), m, false)
			if rng.randf() < 0.4:
				k.block(Vector3(x + bw * 0.28, fy + 2.0 + h, zz - 0.03), Vector3(x + bw * 0.68, fy + 2.3 + h, zz), m, false)
				if rng.randf() < 0.5:
					k.block(Vector3(x + bw * 0.46, fy + 2.3 + h, zz - 0.02), Vector3(x + bw * 0.50, fy + 2.9 + h, zz), m, false)
			var cols := int(bw / 0.24)
			var rows := int(h / 0.27)
			for a in cols:
				for b in rows:
					if rng.randf() < 0.20 + 0.07 * layer:
						var p := Vector3(x + 0.14 + a * 0.24, fy + 2.16 + b * 0.27, zz - 0.034)
						k.quad(p, p + Vector3(0, 0.14, 0), p + Vector3(0.10, 0.14, 0), p + Vector3(0.10, 0, 0), "window_lit" if rng.randf() < 0.8 else "window_pink")
			x += bw
	k.block(Vector3(x0, fy + 1.94, z - 0.52), Vector3(x1, fy + 2.06, z - 0.05), "wood", false)


# Three or four tyres stacked a little out of line.
static func tyres(k: LandmarkKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	var n := rng.randi_range(2, 4)
	for i in n:
		var c := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(rng.randf_range(-0.05, 0.05), i * 0.19, rng.randf_range(-0.05, 0.05)))
		Smooth.lathe(k, c, [[0.18, 0.02], [0.27, 0.0], [0.32, 0.04], [0.32, 0.15], [0.27, 0.19], [0.18, 0.17]], "tyre" if (i + int(p.x)) % 4 else "conf_yellow", 9)
	k.box_xf(Transform3D(Basis(), p + Vector3(0, n * 0.095, 0)), Vector3(0.58, n * 0.19, 0.58), "", true)
