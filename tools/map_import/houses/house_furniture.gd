# HouseFurniture - D-224: things that belong to a house and have no good free model: kitchen counters with sink, stove and wall cabinets,
# bathtub, toilet, basin, beds with rumpled covers, a TV bench, workbench, washer, lamps, tyres, bins, cardboard boxes, books, radios. Each is drawn at the origin of m.frame:
# its back against a wall at z = 0, standing out to +z, x to the side, y up from the floor.
# Offline only. Depends on: khs_mesh.gd (worn-material mesh tools).
extends RefCounted

const M := preload("res://tools/landmarks/khs/khs_mesh.gd")
const OWN := {"own_box": [0.5, 0.42, 0.4], "own_box_big": [0.55, 0.6, 0.5], "own_books": [0.24, 0.17, 0.26], "own_radio": [0.34, 0.22, 0.16]}   # w, h, d of what small() draws


static func bed(m: M, w: float, wood: Color, sheet: Color, cover: Color, rng: RandomNumberGenerator) -> void:
	var l := 1.98
	m.col = wood
	m.box(Vector3(-w * 0.5 - 0.03, 0.0, 0.0), Vector3(w * 0.5 + 0.03, 0.95, 0.05), "wood")
	m.box(Vector3(-w * 0.5 - 0.03, 0.0, l), Vector3(w * 0.5 + 0.03, 0.42, l + 0.045), "wood")
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(minf(s * w * 0.5, s * (w * 0.5 + 0.03)), 0.14, 0.05), Vector3(maxf(s * w * 0.5, s * (w * 0.5 + 0.03)), 0.32, l), "wood")
	m.col = sheet
	_soft(m, Vector3(-w * 0.5, 0.26, 0.06), Vector3(w * 0.5, 0.5, l - 0.01), "cloth", 0.05)
	for k in (2 if w > 1.2 else 1):
		var x := 0.0 if w <= 1.2 else (k - 0.5) * w * 0.5
		m.col = sheet.lightened(0.08)
		var keep := m.frame
		m.frame = m.frame * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)), Vector3(x, 0.0, 0.0))
		_soft(m, Vector3(-0.3, 0.49, 0.1), Vector3(0.3, 0.62, 0.5), "cloth", 0.055)
		m.frame = keep
	if rng.randf() < 0.85:  # the cover, pulled half off to one side
		m.col = cover
		var n := 7
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var z0 := rng.randf_range(0.7, 1.0)
		var h := func(i: int, k: int) -> Vector3:
			var x := (float(i) / n - 0.5) * (w + 0.12) + side * 0.12 * float(k) / 5.0
			var z := lerpf(z0, l + 0.03, float(k) / 5.0)
			var y := 0.555 + 0.022 * sin(i * 2.1 + k * 1.3) + 0.015 * sin(k * 3.7 + i)
			var over := absf(x) - w * 0.5
			if over > 0.0:
				y -= over * 3.0
				x = signf(x) * (w * 0.5 + 0.035)
			return Vector3(x, y, z)
		for i in n:
			for k in 5:
				m.quad(h.call(i, k + 1), h.call(i + 1, k + 1), h.call(i + 1, k), h.call(i, k), "cloth")
		for i in n:
			var a: Vector3 = h.call(i, 0)
			var b: Vector3 = h.call(i + 1, 0)
			m.quad(b - Vector3.UP * 0.05, a - Vector3.UP * 0.05, a, b, "cloth")
		for s: float in [-1.0, 1.0]:
			for k in 5:
				var a: Vector3 = h.call(0 if s < 0.0 else n, k)
				var b: Vector3 = h.call(0 if s < 0.0 else n, k + 1)
				var fall := 0.24 + 0.1 * sin(k * 2.3) + (0.1 if s == side else 0.0)
				var c := Vector3(b.x + s * 0.02, b.y - fall, b.z)
				var d := Vector3(a.x + s * 0.02, a.y - fall - 0.03, a.z)
				if s < 0.0:
					m.quad(d, c, b, a, "cloth")
				else:
					m.quad(c, d, a, b, "cloth")


# A cushion: a box with its upper edges rounded off.
static func _soft(m: M, lo: Vector3, hi: Vector3, mat: String, r: float) -> void:
	var t := hi.y - r
	var a := [Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, lo.y, lo.z), Vector3(lo.x, lo.y, lo.z)]
	var i := [Vector3(lo.x + r, hi.y, hi.z - r), Vector3(hi.x - r, hi.y, hi.z - r), Vector3(hi.x - r, hi.y, lo.z + r), Vector3(lo.x + r, hi.y, lo.z + r)]
	for k in 4:
		var p: Vector3 = a[k]
		var q: Vector3 = a[(k + 1) % 4]
		m.quad(p, q, Vector3(q.x, t, q.z), Vector3(p.x, t, p.z), mat)
		m.quad(Vector3(p.x, t, p.z), Vector3(q.x, t, q.z), i[(k + 1) % 4], i[k], mat)
	m.quad(i[0], i[1], i[2], i[3], mat)


# A run of base cabinets w wide with a worktop, sink and stove where they fit; sink_x = where the window is (NAN = anywhere); uppers = [from x, to x] pieces of wall
# without a window. Returns the x where the stove stands.
static func counter(m: M, w: float, paint: Color, top: Color, sink_x: float, uppers: Array, rng: RandomNumberGenerator, stove := true) -> void:
	var d := 0.6
	var h := 0.88
	var x0 := -w * 0.5
	var sx := clampf(sink_x, x0 + 0.45, -x0 - 0.45)
	var st := INF
	if stove and w > 2.0:
		st = x0 + 0.42 if sx > 0.0 else -x0 - 0.42
		if absf(st - sx) < 0.86:
			st = INF
	var runs := [[x0, -x0]]
	if st != INF:
		runs = [[x0, st - 0.38], [st + 0.38, -x0]]
		_stove(m, st, rng)
	for r: Array in runs:
		var a: float = r[0]
		var b: float = r[1]
		if b - a < 0.12:
			continue
		m.col = Color(0.06, 0.05, 0.05)
		m.box(Vector3(a, 0.0, 0.0), Vector3(b, 0.1, d - 0.07), "paint", false)
		m.col = paint
		m.box(Vector3(a, 0.1, 0.0), Vector3(b, h - 0.04, d), "paint", false)
		var n := maxi(1, roundi((b - a) / 0.48))
		for k in n:
			var c0 := lerpf(a, b, float(k) / n) + 0.015
			var c1 := lerpf(a, b, float(k + 1) / n) - 0.015
			var gone := rng.randf() < 0.12
			if gone:  # a door is missing: dark inside
				m.col = Color(0.03, 0.025, 0.02)
				m.quad(Vector3(c0, 0.13, d + 0.002), Vector3(c1, 0.13, d + 0.002), Vector3(c1, 0.68, d + 0.002), Vector3(c0, 0.68, d + 0.002), "dark")
			else:
				_front(m, c0, c1, 0.13, 0.67, d, paint, true, rng.randf() < 0.16)
			_front(m, c0, c1, 0.7, h - 0.06, d, paint, false, false)
		m.col = top
		m.box(Vector3(a - 0.01, h - 0.04, 0.0), Vector3(b + 0.01, h, d + 0.03), "lino", true)
		m.box(Vector3(a, h, 0.0), Vector3(b, h + 0.1, 0.02), "lino", false)
	if absf(sx - st) >= 0.8 or st == INF:  # the sink
		m.col = Color(0.62, 0.62, 0.6)
		var y := h + 0.004
		for q: Array in [[-0.36, 0.1, 0.36, 0.14], [-0.36, 0.5, 0.36, 0.54], [-0.36, 0.14, -0.31, 0.5], [0.31, 0.14, 0.36, 0.5], [-0.02, 0.14, 0.02, 0.5]]:
			m.box(Vector3(sx + q[0], h, q[1]), Vector3(sx + q[2], y + 0.004, q[3]), "steel", false)
		m.col = Color(0.2, 0.2, 0.19)
		for s: float in [-1.0, 1.0]:
			var a := minf(s * 0.02, s * 0.31) + sx
			m.quad(Vector3(a, y - 0.002, 0.5), Vector3(a + 0.29, y - 0.002, 0.5), Vector3(a + 0.29, y - 0.002, 0.14), Vector3(a, y - 0.002, 0.14), "steel")
		m.col = Color(0.7, 0.7, 0.68)
		m.tube(PackedVector3Array([Vector3(sx, h, 0.08), Vector3(sx, h + 0.24, 0.08), Vector3(sx, h + 0.29, 0.14), Vector3(sx, h + 0.26, 0.26)]), 0.012, "steel")
	for u: Array in uppers:
		var a := maxf(float(u[0]), x0)
		var b := minf(float(u[1]), -x0)
		if b - a < 0.4:
			continue
		m.col = paint
		m.box(Vector3(a, 1.42, 0.0), Vector3(b, 2.1, 0.32), "paint")
		var n := maxi(1, roundi((b - a) / 0.42))
		for k in n:
			_front(m, lerpf(a, b, float(k) / n) + 0.012, lerpf(a, b, float(k + 1) / n) - 0.012, 1.44, 2.08, 0.32, paint, true, rng.randf() < 0.2)


# A cabinet door or drawer front with a raised field and a handle; open = the door hangs open.
static func _front(m: M, x0: float, x1: float, y0: float, y1: float, z: float, paint: Color, door: bool, open: bool) -> void:
	var keep := m.frame
	if open:
		m.frame = m.frame * Transform3D(Basis(Vector3.UP, -1.75), Vector3(x0, 0.0, z)) * Transform3D(Basis(), Vector3(-x0, 0.0, -z))
	m.col = paint.lightened(0.05)
	m.box(Vector3(x0, y0, z), Vector3(x1, y1, z + 0.018), "paint")
	if x1 - x0 > 0.2 and y1 - y0 > 0.2:
		m.col = paint.darkened(0.08)
		m.box(Vector3(x0 + 0.055, y0 + 0.055, z + 0.018), Vector3(x1 - 0.055, y1 - 0.055, z + 0.024), "paint", false)
	m.col = Color(0.4, 0.38, 0.34)
	if door:
		m.box(Vector3(x1 - 0.045, (y0 + y1) * 0.5 - 0.05, z + 0.018), Vector3(x1 - 0.03, (y0 + y1) * 0.5 + 0.05, z + 0.045), "steel")
	else:
		m.box(Vector3((x0 + x1) * 0.5 - 0.05, (y0 + y1) * 0.5 - 0.008, z + 0.018), Vector3((x0 + x1) * 0.5 + 0.05, (y0 + y1) * 0.5 + 0.008, z + 0.045), "steel")
	m.frame = keep


static func _stove(m: M, x: float, rng: RandomNumberGenerator) -> void:
	var c: Color = [Color(0.72, 0.71, 0.66), Color(0.5, 0.52, 0.42), Color(0.55, 0.4, 0.2), Color(0.16, 0.16, 0.16)][rng.randi() % 4]
	m.col = c
	m.box(Vector3(x - 0.37, 0.04, 0.02), Vector3(x + 0.37, 0.9, 0.64), "enamel", false)
	m.box(Vector3(x - 0.37, 0.9, 0.02), Vector3(x + 0.37, 1.1, 0.09), "enamel", false)
	m.col = Color(0.05, 0.05, 0.05)
	m.box(Vector3(x - 0.27, 0.36, 0.64), Vector3(x + 0.27, 0.68, 0.655), "enamel", false)
	for k in 4:
		m.cyl(Vector3(x + (0.17 if k & 1 else -0.17), 0.9, 0.2 + (0.26 if k & 2 else 0.0)), 0.085 if k & 1 else 0.1, 0.012, "dark", 12)
	m.col = Color(0.6, 0.6, 0.58)
	m.tube(PackedVector3Array([Vector3(x - 0.28, 0.76, 0.64), Vector3(x - 0.28, 0.76, 0.68), Vector3(x + 0.28, 0.76, 0.68), Vector3(x + 0.28, 0.76, 0.64)]), 0.011, "steel")
	for k in 5:
		m.col = Color(0.1, 0.1, 0.1)
		m.box(Vector3(x - 0.28 + k * 0.13, 0.98, 0.09), Vector3(x - 0.24 + k * 0.13, 1.02, 0.115), "enamel")


static func tub(m: M, w: float, c: Color) -> void:
	var d := 0.74
	var h := 0.52
	var x := w * 0.5
	m.col = c
	m.quad(Vector3(-x, 0, d), Vector3(x, 0, d), Vector3(x, h, d), Vector3(-x, h, d), "enamel")
	m.quad(Vector3(x, 0, d), Vector3(x, 0, 0), Vector3(x, h, 0), Vector3(x, h, d), "enamel")
	m.quad(Vector3(-x, 0, 0), Vector3(-x, 0, d), Vector3(-x, h, d), Vector3(-x, h, 0), "enamel")
	var o := [Vector3(-x, h, d), Vector3(x, h, d), Vector3(x, h, 0), Vector3(-x, h, 0)]
	var i := [Vector3(-x + 0.08, h, d - 0.07), Vector3(x - 0.1, h, d - 0.07), Vector3(x - 0.1, h, 0.07), Vector3(-x + 0.08, h, 0.07)]
	var b := [Vector3(-x + 0.2, 0.12, d - 0.16), Vector3(x - 0.16, 0.12, d - 0.16), Vector3(x - 0.16, 0.12, 0.16), Vector3(-x + 0.2, 0.12, 0.16)]
	for k in 4:
		m.quad(o[k], o[(k + 1) % 4], i[(k + 1) % 4], i[k], "enamel")
		m.quad(i[k], i[(k + 1) % 4], b[(k + 1) % 4], b[k], "enamel")
	m.col = c.darkened(0.45)
	m.quad(b[0], b[1], b[2], b[3], "enamel")
	m.col = Color(0.65, 0.65, 0.62)
	m.tube(PackedVector3Array([Vector3(x - 0.02, h + 0.16, d * 0.5), Vector3(x - 0.14, h + 0.16, d * 0.5), Vector3(x - 0.15, h + 0.08, d * 0.5)]), 0.018, "steel")
	m.tube(PackedVector3Array([Vector3(-x, 2.0, d), Vector3(x, 2.0, d)]), 0.012, "steel")


static func shower_curtain(m: M, w: float, c: Color, rng: RandomNumberGenerator) -> void:
	m.col = c
	var x := -w * 0.5 + 0.05
	var end := x + w * rng.randf_range(0.25, 0.55)
	var k := 0
	while x < end:
		var z := 0.74 + 0.05 * (1.0 if k % 2 == 0 else -1.0)
		var z1 := 0.74 - 0.05 * (1.0 if k % 2 == 0 else -1.0)
		m.quad(Vector3(x, 0.3, z), Vector3(x + 0.07, 0.3, z1), Vector3(x + 0.07, 1.97, z1), Vector3(x, 1.97, z), "paper")
		x += 0.07
		k += 1


static func toilet(m: M, c: Color, rng: RandomNumberGenerator) -> void:
	m.col = c
	m.box(Vector3(-0.21, 0.38, 0.01), Vector3(0.21, 0.76, 0.2), "enamel")
	m.box(Vector3(-0.225, 0.76, 0.0), Vector3(0.225, 0.8, 0.215), "enamel")
	var keep := m.frame
	m.frame = m.frame * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.28)), Vector3(0, 0, 0.44))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.11, 0.06), Vector2(0.11, 0.18), Vector2(0.17, 0.3), Vector2(0.185, 0.39), Vector2(0.185, 0.4), Vector2(0.125, 0.4), Vector2(0.09, 0.26), Vector2(0.001, 0.22)]), 14, "enamel")
	m.col = c.darkened(0.12)
	m.lathe(Vector3(0, 0.402, 0), PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.19, 0.02), Vector2(0.115, 0.02), Vector2(0.115, 0.0)]), 14, "enamel")
	m.frame = keep
	if rng.randf() < 0.6:  # lid up
		m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.42, 0.235))
		m.box(Vector3(-0.18, 0.0, 0.0), Vector3(0.18, 0.4, 0.018), "enamel")
		m.frame = keep


static func basin(m: M, c: Color, wood: Color) -> void:
	m.col = wood
	m.box(Vector3(-0.32, 0.0, 0.0), Vector3(0.32, 0.76, 0.46), "paint", false)
	for s: float in [-1.0, 1.0]:
		_front(m, minf(0.01 * s, 0.3 * s), maxf(0.01 * s, 0.3 * s), 0.1, 0.72, 0.46, wood, true, false)
	m.col = c
	m.box(Vector3(-0.35, 0.76, 0.0), Vector3(0.35, 0.82, 0.5), "enamel")
	m.col = c.darkened(0.35)
	m.lathe(Vector3(0, 0.822, 0.27), PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.18, 0.004), Vector2(0.001, 0.001)]), 14, "enamel")
	m.col = Color(0.66, 0.66, 0.63)
	m.tube(PackedVector3Array([Vector3(0, 0.82, 0.07), Vector3(0, 0.93, 0.07), Vector3(0, 0.94, 0.2)]), 0.012, "steel")


static func tv_bench(m: M, w: float, wood: Color) -> void:
	m.col = wood
	m.box(Vector3(-w * 0.5, 0.08, 0.02), Vector3(w * 0.5, 0.12, 0.45), "wood")
	m.box(Vector3(-w * 0.5, 0.46, 0.02), Vector3(w * 0.5, 0.5, 0.45), "wood")
	for x: float in [-w * 0.5, -0.02, w * 0.5 - 0.04]:
		m.box(Vector3(x, 0.0, 0.02), Vector3(x + 0.04, 0.46, 0.44), "wood", false)
	m.col = wood.darkened(0.3)
	m.box(Vector3(-w * 0.5, 0.12, 0.02), Vector3(w * 0.5, 0.46, 0.04), "wood", false)


static func workbench(m: M, w: float, rng: RandomNumberGenerator) -> void:
	m.col = Color(0.44, 0.32, 0.2)
	for k in 4:
		m.box(Vector3(-w * 0.5, 0.86, 0.02 + k * 0.155), Vector3(w * 0.5, 0.9, 0.165 + k * 0.155), "wood")
	for x: float in [-w * 0.5 + 0.05, w * 0.5 - 0.14]:
		for z: float in [0.04, 0.53]:
			m.box(Vector3(x, 0, z), Vector3(x + 0.09, 0.86, z + 0.09), "wood", false)
	m.box(Vector3(-w * 0.5 + 0.05, 0.22, 0.04), Vector3(w * 0.5 - 0.05, 0.25, 0.6), "wood")
	m.col = Color(0.5, 0.42, 0.3)
	m.box(Vector3(-w * 0.5, 1.05, 0.0), Vector3(w * 0.5, 1.85, 0.015), "wood")  # pegboard with tools on it
	for k in 7:
		var x := lerpf(-w * 0.45, w * 0.45, (k + rng.randf() * 0.5) / 7.0)
		m.col = [Color(0.3, 0.3, 0.3), Color(0.45, 0.15, 0.1), Color(0.35, 0.26, 0.16)][k % 3]
		var l := rng.randf_range(0.2, 0.42)
		m.box(Vector3(x, 1.7 - l, 0.015), Vector3(x + 0.035, 1.7, 0.035), "steel" if k % 3 == 0 else "wood")
		m.col = Color(0.32, 0.32, 0.32)
		m.box(Vector3(x - 0.04, 1.7 - l - 0.06, 0.015), Vector3(x + 0.075, 1.7 - l, 0.04), "steel")


static func washer(m: M, dryer: bool) -> void:
	m.col = Color(0.72, 0.72, 0.69)
	m.box(Vector3(-0.33, 0.02, 0.03), Vector3(0.33, 0.9, 0.68), "enamel", false)
	m.box(Vector3(-0.33, 0.9, 0.03), Vector3(0.33, 1.06, 0.13), "enamel", false)
	m.col = Color(0.12, 0.12, 0.12)
	if dryer:
		m.box(Vector3(-0.2, 0.3, 0.68), Vector3(0.2, 0.7, 0.7), "enamel")
	else:
		m.box(Vector3(-0.26, 0.9, 0.16), Vector3(0.26, 0.92, 0.62), "enamel")
	for k in 3:
		m.cyl(Vector3(-0.2 + k * 0.2, 0.98, 0.13), 0.03, 0.02, "steel", 8)


static func floor_lamp(m: M, shade: Color, tilt: float) -> void:
	var keep := m.frame
	m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, 0, 0.2))
	m.col = Color(0.35, 0.28, 0.16)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.14, 0.02), Vector2(0.02, 0.05), Vector2(0.012, 0.06), Vector2(0.012, 1.45)]), 10, "steel")
	m.col = shade
	m.lathe(Vector3(0, 1.32, 0), PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.12, 0.27)]), 12, "paper")
	m.frame = keep


static func tyres(m: M, n: int, rng: RandomNumberGenerator) -> void:
	for k in n:
		m.col = Color(0.05, 0.05, 0.05)
		var c := Vector3(rng.randf_range(-0.03, 0.03), 0.2 * k, 0.36 + rng.randf_range(-0.03, 0.03))
		m.lathe(c, PackedVector2Array([Vector2(0.2, 0.02), Vector2(0.29, 0.0), Vector2(0.32, 0.05), Vector2(0.32, 0.15), Vector2(0.29, 0.2), Vector2(0.2, 0.18), Vector2(0.19, 0.1), Vector2(0.2, 0.02)]), 14, "dark")


static func bin(m: M, c: Color) -> void:
	m.col = c
	m.lathe(Vector3(0, 0, 0.17), PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.15, 0.42), Vector2(0.155, 0.42), Vector2(0.135, 0.38), Vector2(0.001, 0.3)]), 12, "enamel")


static func rug(m: M, w: float, d: float, c: Color, rng: RandomNumberGenerator) -> void:
	var x := w * 0.5
	m.col = c
	m.quad(Vector3(-x, 0.012, d), Vector3(x, 0.012, d), Vector3(x, 0.012, 0), Vector3(-x, 0.012, 0), "rug")
	m.col = c.lerp(Color(0.6, 0.52, 0.38), 0.6)
	for q: Array in [[-x + 0.12, 0.12, x - 0.12, 0.17], [-x + 0.12, d - 0.17, x - 0.12, d - 0.12], [-x + 0.12, 0.17, -x + 0.17, d - 0.17], [x - 0.17, 0.17, x - 0.12, d - 0.17]]:
		m.quad(Vector3(q[0], 0.015, q[3]), Vector3(q[2], 0.015, q[3]), Vector3(q[2], 0.015, q[1]), Vector3(q[0], 0.015, q[1]), "rug")
	if rng.randf() < 0.4:  # a turned-up corner
		m.col = c.darkened(0.3)
		m.quad(Vector3(x - 0.35, 0.014, d), Vector3(x, 0.09, d - 0.35), Vector3(x - 0.2, 0.1, d - 0.25), Vector3(x - 0.35, 0.014, d), "rug")


static func bedroll(m: M, c: Color) -> void:
	m.col = c
	_soft(m, Vector3(-0.4, 0.0, 0.0), Vector3(0.4, 0.07, 1.9), "cloth", 0.03)
	m.col = c.lightened(0.25)
	_soft(m, Vector3(-0.24, 0.06, 0.06), Vector3(0.24, 0.17, 0.36), "cloth", 0.04)


# A thing from the lists in house_rooms.json that is drawn here (its name starts with own_). Returns its height.
static func small(m: M, id: String, rng: RandomNumberGenerator) -> float:
	var s := Vector3(OWN[id][0], OWN[id][1], OWN[id][2])
	match id:
		"own_books": return _books(m, s, rng)
		"own_radio": _radio(m, s, rng)
		_: _carton(m, s, rng)
	return s.y


# A brown cardboard box, taped shut or left open with its flaps out.
static func _carton(m: M, s: Vector3, rng: RandomNumberGenerator) -> void:
	var brown := Color(0.47, 0.34, 0.21).lerp(Color(0.38, 0.28, 0.18), rng.randf())
	var x := s.x * 0.5
	var keep := m.frame
	m.frame = m.frame * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), Vector3(0.0, 0.0, 0.02))
	m.col = brown
	if rng.randf() < 0.6:
		m.box(Vector3(-x, 0.0, 0.0), Vector3(x, s.y, s.z), "card", false)
		m.col = Color(0.55, 0.45, 0.3)
		var z := s.z * 0.5
		m.box(Vector3(-x - 0.002, s.y - 0.07, z - 0.026), Vector3(x + 0.002, s.y + 0.002, z + 0.026), "card", false)
	else:
		var h := s.y * 0.84
		m.box(Vector3(-x, 0.0, 0.0), Vector3(x, h, s.z), "card", false)
		m.col = Color(0.05, 0.04, 0.03)
		m.box(Vector3(-x + 0.012, h - 0.01, 0.012), Vector3(x - 0.012, h + 0.002, s.z - 0.012), "dark", false)
		m.col = brown.lightened(0.06)
		for side: Array in [[Vector3(-x, h, s.z), Vector3(x, h, s.z), Vector3(0, 0, 1)], [Vector3(x, h, 0), Vector3(-x, h, 0), Vector3(0, 0, -1)],
				[Vector3(x, h, s.z), Vector3(x, h, 0), Vector3(1, 0, 0)], [Vector3(-x, h, 0), Vector3(-x, h, s.z), Vector3(-1, 0, 0)]]:
			var lean := rng.randf_range(-0.5, 0.9)
			var flap: Vector3 = ((side[2] as Vector3) * cos(lean) + Vector3.UP * sin(lean)) * s.z * 0.42
			if (side[2] as Vector3).z < 0.0:   # there is a wall behind it
				flap = Vector3(0.0, s.z * 0.42, 0.0)
			m.quad(side[0], side[1], side[1] + flap, side[0] + flap, "card")
	m.frame = keep


static func _books(m: M, s: Vector3, rng: RandomNumberGenerator) -> float:
	var y := 0.0
	var keep := m.frame
	for k in rng.randi_range(2, 5):
		var t := rng.randf_range(0.022, 0.045)
		var w := rng.randf_range(0.14, 0.19) * 0.5
		var d := rng.randf_range(0.2, 0.25)
		m.frame = keep * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(0.0, y, 0.0))
		m.col = [Color(0.3, 0.12, 0.09), Color(0.13, 0.19, 0.26), Color(0.17, 0.24, 0.16), Color(0.36, 0.27, 0.15), Color(0.24, 0.2, 0.18)][rng.randi() % 5]
		m.box(Vector3(-w, 0.0, 0.0), Vector3(w, 0.004, d), "card", false)
		m.box(Vector3(-w, t - 0.004, 0.0), Vector3(w, t, d), "card")
		m.box(Vector3(-w, 0.0, 0.0), Vector3(-w + 0.004, t, d), "card", false)
		m.col = Color(0.56, 0.5, 0.38)
		m.box(Vector3(-w + 0.004, 0.004, 0.005), Vector3(w - 0.006, t - 0.004, d - 0.005), "card", false)
		y += t
	m.frame = keep
	return y


# A table radio of the fifties: a coloured case, cloth front, a round dial and two knobs.
static func _radio(m: M, s: Vector3, rng: RandomNumberGenerator) -> void:
	var x := s.x * 0.5
	m.col = [Color(0.2, 0.09, 0.06), Color(0.36, 0.42, 0.36), Color(0.5, 0.46, 0.36), Color(0.3, 0.2, 0.12)][rng.randi() % 4]
	m.box(Vector3(-x, 0.012, 0.0), Vector3(x, s.y, s.z), "enamel")
	m.col = Color(0.34, 0.29, 0.2)
	m.box(Vector3(-x + 0.02, 0.035, s.z - 0.01), Vector3(0.03, s.y - 0.025, s.z + 0.003), "cloth", false)
	var keep := m.frame
	m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x - 0.07, s.y * 0.62, s.z))
	m.col = Color(0.6, 0.55, 0.42)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.052, 0.0), Vector2(0.048, 0.008), Vector2(0.001, 0.008)]), 14, "enamel")
	m.frame = keep
	for k in 2:
		m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x - 0.1 + 0.06 * k, 0.05, s.z))
		m.col = Color(0.1, 0.08, 0.07)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.015, 0.0), Vector2(0.013, 0.018), Vector2(0.001, 0.018)]), 8, "enamel")
	m.frame = keep
