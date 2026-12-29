# ParkThings - D-227 what else stands in a town park: picnic shelter, tables, grills, benches, drinking fountain, half a basketball court, name sign, turned concrete paths, paper lanterns and a banner, a
# groundskeeper's cart and shed things. Pieces of the place builder (zone "out", y 0 = ground, front = -z). Depends on: PlaceMesh, park_shapes.gd.
extends RefCounted

const Shapes := preload("res://tools/landmarks/parks/park_shapes.gd")
const GREEN := Color(0.12, 0.24, 0.16)
const TIMBER := Color(0.36, 0.27, 0.18)
const PALE := Color(0.54, 0.52, 0.46)


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"shelter": _shelter(r, o)
		"picnic_table": _table(r, o)
		"park_grill": _grill(r)
		"park_bench": _bench(r, o)
		"drink_fountain": _fountain(r)
		"half_court": _court(r)
		"park_sign": _sign(r, o)
		"path": _path(r, o)
		"trash_barrel": _barrel(r, o)
		"sheet_banner": _banner(r, o)
		"bike_rack": _rack(r, o)
		"cooler": _cooler(r, o)
		"blanket": _blanket(r, o)
		_: return false
	return true


static func _path(r: PlaceMesh, o: Dictionary) -> void:   # slabs along a line [[x, z], ...], w wide; some have sunk or lifted
	var w := float(o.get("w", 1.8))
	var line: Array = o.line
	for i in line.size() - 1:
		var a := Vector3(line[i][0], 0, line[i][1])
		var b := Vector3(line[i + 1][0], 0, line[i + 1][1])
		var L := a.distance_to(b)
		var n := maxi(1, roundi(L / 1.7))
		var yaw := rad_to_deg(atan2((b - a).x, (b - a).z))
		for k in n:
			var tilt := r.rng.randf_range(-0.5, 0.5) * (4.0 if r.rng.randf() < 0.1 else 1.0)
			r.vary(PALE, 0.07)
			r.bx(a.lerp(b, (k + 0.5) / n) + Vector3(0, 0.0, 0), Vector3(w, 0.16, L / n - 0.012), "concrete", yaw, tilt * 0.4, tilt)
			if r.rng.randf() < 0.16:
				r.mark(a.lerp(b, (k + 0.5) / n) + Vector3(0, 0.084, 0), Vector3.UP, 1.2, 1.2, [6, 14, 6, 13][r.rng.randi() % 4], r.rng.randf() * 360)
		r.solid((a + b) * 0.5 + Vector3(0, -0.1, 0), Vector3(w, 0.36, L), yaw)
		r.vary(PALE, 0.05)
		if i > 0:   # the corner
			Shapes.blob(r, a + Vector3(0, 0.079, 0), w * 0.5, w * 0.5, 2.0, "concrete")


static func _shelter(r: PlaceMesh, o: Dictionary) -> void:   # timber posts on stone feet, gable roof along x, w x d
	var w := float(o.get("w", 12.0))
	var d := float(o.get("d", 7.5))
	var eave := 2.55
	var ridge := 4.3
	r.vary(PALE, 0.03)
	r.box(Vector3(-w * 0.5 - 0.4, -0.3, -d * 0.5 - 0.4), Vector3(w * 0.5 + 0.4, 0.09, d * 0.5 + 0.4), "concrete")
	r.solid(Vector3(0, -0.1, 0), Vector3(w + 0.8, 0.38, d + 0.8))
	for i in 5:
		r.tint(0.16, 0.155, 0.14)
		r.level([-w * 0.5 - 0.4 + (w + 0.8) * i / 4.0 - 0.006, -d * 0.5 - 0.4, -w * 0.5 - 0.4 + (w + 0.8) * i / 4.0 + 0.006, d * 0.5 + 0.4], 0.092, "concrete")
	for i in 9:
		r.mark(Vector3(r.rng.randf_range(-w, w) * 0.4, 0.092, r.rng.randf_range(-d, d) * 0.4), Vector3.UP, r.rng.randf_range(0.8, 2.4), r.rng.randf_range(0.8, 2.4), [14, 6, 2, 13, 10][i % 5], r.rng.randf() * 360)
	for x: float in [-w * 0.5 + 0.35, 0.0, w * 0.5 - 0.35]:
		for z: float in [-d * 0.5 + 0.35, d * 0.5 - 0.35]:
			r.vary(Color(0.48, 0.44, 0.38), 0.08)
			r.box(Vector3(x - 0.3, 0.09, z - 0.3), Vector3(x + 0.3, 0.95, z + 0.3), "ledgestone")
			r.vary(PALE, 0.05)
			r.soft(Vector3(x, 0.98, z), Vector3(0.7, 0.08, 0.7), 0.02, "concrete")
			r.vary(TIMBER, 0.08)
			r.turn = true
			r.box(Vector3(x - 0.1, 1.0, z - 0.1), Vector3(x + 0.1, eave, z + 0.1), "wood")
			r.turn = false
			r.solid(Vector3(x, 1.3, z), Vector3(0.6, 2.6, 0.6))
			for s: float in [-1.0, 1.0]:   # braces
				if absf(x + s * 0.8) < w * 0.5:
					r.vary(TIMBER, 0.1)
					r.bx(Vector3(x + s * 0.36, eave - 0.36, z), Vector3(0.95, 0.1, 0.09), "wood", 0, 0, s * 45)
	r.vary(TIMBER, 0.06)
	for z: float in [-d * 0.5 + 0.35, d * 0.5 - 0.35]:
		r.box(Vector3(-w * 0.5 - 0.3, eave, z - 0.09), Vector3(w * 0.5 + 0.3, eave + 0.24, z + 0.09), "wood")
	r.box(Vector3(-w * 0.5 - 0.3, ridge - 0.16, -0.07), Vector3(w * 0.5 + 0.3, ridge + 0.1, 0.07), "wood")
	for x: float in [-w * 0.5 + 0.35, 0.0, w * 0.5 - 0.35]:
		r.vary(TIMBER, 0.08)
		r.box(Vector3(x - 0.07, eave + 0.02, -d * 0.5 + 0.35), Vector3(x + 0.07, eave + 0.22, d * 0.5 - 0.35), "wood")
		r.box(Vector3(x - 0.06, eave + 0.2, -0.07), Vector3(x + 0.06, ridge - 0.1, 0.07), "wood")
	var over := 0.75
	var hz := d * 0.5 + over
	var slope := (ridge - eave - 0.24) / (d * 0.5 - 0.35)
	var low := ridge + 0.12 - slope * hz
	for s: float in [-1.0, 1.0]:
		var pitch := rad_to_deg(atan(slope))
		for i in 10:   # rafters
			r.vary(TIMBER, 0.1)
			var x := lerpf(-w * 0.5 - 0.5, w * 0.5 + 0.5, i / 9.0)
			r.bx(Vector3(x, (ridge + low) * 0.5 - 0.05, s * hz * 0.5), Vector3(0.06, 0.14, hz / cos(deg_to_rad(pitch))), "wood", 0, s * pitch)
		var sheets := 8
		for i in sheets:   # standing-seam sheets; one is gone, one has slid
			if s > 0.0 and i == 5:
				continue
			var x0 := lerpf(-w * 0.5 - 0.6, w * 0.5 + 0.6, float(i) / sheets)
			var x1 := lerpf(-w * 0.5 - 0.6, w * 0.5 + 0.6, float(i + 1) / sheets)
			var slip := 0.35 if s < 0.0 and i == 2 else 0.0
			var top := Vector3(0, ridge + 0.13 - slope * slip, s * slip)
			var bot := Vector3(0, low + 0.03 - slope * slip, s * (hz + slip))
			r.vary(GREEN, 0.07)
			var q := [Vector3(x0, top.y, top.z), Vector3(x1, top.y, top.z), Vector3(x1, bot.y, bot.z), Vector3(x0, bot.y, bot.z)]
			r.face(q if s < 0.0 else [q[1], q[0], q[3], q[2]], "seam", true)
		r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, s * atan(slope)), Vector3(0, (ridge + low) * 0.5 + 0.08, s * hz * 0.5)), Vector3(w + 1.2, 0.08, hz / cos(atan(slope))), "", true)
	r.vary(GREEN, 0.04)
	r.bx(Vector3(0, ridge + 0.17, 0), Vector3(w + 1.2, 0.05, 0.4), "seam")
	for s: float in [-1.0, 1.0]:   # boarded gables
		var x := s * (w * 0.5 + 0.28)
		for i in 9:
			var z := lerpf(-d * 0.42, d * 0.42, i / 8.0)
			var top := ridge - 0.05 - slope * absf(z) - 0.12
			if top > eave + 0.3 and not (s > 0.0 and i == 2):
				r.vary(Color(0.42, 0.40, 0.33), 0.1)
				r.box(Vector3(x - 0.015, eave + 0.2, z - d * 0.05), Vector3(x + 0.015, top, z + d * 0.05), "plank")


static func _table(r: PlaceMesh, o: Dictionary) -> void:   # planks on a frame of bent tube; tilt = lies on its side
	r.push(Vector3(0, 0.4 if o.has("tilt") else 0.0, 0), 0, 0, float(o.get("tilt", 0.0)))
	for i in 5:
		if i == int(o.get("gone", -1)):
			continue
		r.vary(TIMBER.lightened(0.08), 0.14)
		r.soft(Vector3(-0.31 + i * 0.155, 0.74, 0), Vector3(0.145, 0.04, 1.85), 0.008, "plank")
	for s: float in [-1.0, 1.0]:
		for i in 2:
			r.vary(TIMBER.lightened(0.08), 0.14)
			r.soft(Vector3(s * (0.62 + i * 0.15), 0.44, 0), Vector3(0.14, 0.04, 1.85), 0.008, "plank")
		r.vary(Color(0.32, 0.31, 0.29), 0.08)
		r.tube(PackedVector3Array([Vector3(-0.72, 0.42, s * 0.62), Vector3(-0.5, 0.42, s * 0.62), Vector3(-0.42, 0.03, s * 0.62), Vector3(0.42, 0.03, s * 0.62), Vector3(0.5, 0.42, s * 0.62), Vector3(0.72, 0.42, s * 0.62)]), 0.024, "paint", 7)
		r.pipe(Vector3(-0.3, 0.72, s * 0.62), Vector3(-0.46, 0.2, s * 0.62), 0.022, "paint", 6)
		r.pipe(Vector3(0.3, 0.72, s * 0.62), Vector3(0.46, 0.2, s * 0.62), 0.022, "paint", 6)
	r.solid(Vector3(0, 0.38, 0), Vector3(0.78, 0.76, 1.85))
	for s: float in [-1.0, 1.0]:
		r.solid(Vector3(s * 0.7, 0.23, 0), Vector3(0.3, 0.46, 1.85))
	r.pop()


static func _grill(r: PlaceMesh) -> void:   # the charcoal box on a post every park has
	r.vary(Color(0.14, 0.12, 0.11), 0.06)
	r.pipe(Vector3(0, -0.2, 0), Vector3(0, 0.75, 0), 0.04, "iron", 8)
	for q: Array in [[-0.25, 0.75, -0.2, 0.25, 0.77, 0.2], [-0.25, 0.77, 0.18, 0.25, 1.0, 0.2], [-0.25, 0.77, -0.2, -0.23, 1.0, 0.2], [0.23, 0.77, -0.2, 0.25, 1.0, 0.2]]:
		r.box(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), "iron")
	for i in 9:
		r.pipe(Vector3(-0.22 + i * 0.055, 0.95, -0.22), Vector3(-0.22 + i * 0.055, 0.95, 0.17), 0.006, "iron", 4)
	r.tint(0.10, 0.095, 0.09)
	r.level([-0.22, -0.17, 0.22, 0.17], 0.80, "stucco")
	r.solid(Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.4))


static func _bench(r: PlaceMesh, o: Dictionary) -> void:
	for x: float in [-0.7, 0.7]:
		r.vary(Color(0.16, 0.17, 0.16), 0.08)
		r.tube(PackedVector3Array([Vector3(x, 0, -0.2), Vector3(x, 0.43, -0.22), Vector3(x, 0.42, 0.2), Vector3(x, 0.9, 0.34)]), 0.022, "iron", 6)
		r.pipe(Vector3(x, 0, 0.26), Vector3(x, 0.42, 0.2), 0.022, "iron", 6)
	for i in 6:
		if i == int(o.get("gone", -1)):
			continue
		r.vary(TIMBER.lightened(0.04), 0.13)
		if i < 3:
			r.soft(Vector3(0, 0.45, -0.16 + i * 0.14), Vector3(1.7, 0.035, 0.12), 0.008, "plank")
		else:
			r.soft(Vector3(0, 0.56 + (i - 3) * 0.13, 0.235 + (i - 3) * 0.035), Vector3(1.7, 0.11, 0.032), 0.008, "plank", 0, -15)
	r.solid(Vector3(0, 0.25, 0.02), Vector3(1.7, 0.5, 0.5))


static func _fountain(r: PlaceMesh) -> void:
	r.vary(Color(0.47, 0.45, 0.40), 0.05)
	r.turned(Vector3.ZERO, [[0.22, 0.0], [0.2, 0.08], [0.15, 0.2], [0.14, 0.72], [0.22, 0.84], [0.24, 0.92], [0.21, 0.94]], "concrete", 16)
	r.turned(Vector3.ZERO, [[0.21, 0.94], [0.16, 0.88], [0.04, 0.86], [0.0, 0.86]], "steel", 16)
	r.vary(Color(0.42, 0.40, 0.36), 0.08)
	r.tube(PackedVector3Array([Vector3(0, 0.86, 0.13), Vector3(0, 0.99, 0.13), Vector3(0, 1.02, 0.09), Vector3(0, 0.99, 0.05)]), 0.012, "chrome", 6)
	r.solid(Vector3(0, 0.47, 0), Vector3(0.42, 0.94, 0.42))


static func _court(r: PlaceMesh) -> void:   # half a court 14 x 12 m, the hoop at the -z end
	r.vary(Color(0.27, 0.265, 0.25), 0.03)
	r.box(Vector3(-7.0, -0.25, -6.0), Vector3(7.0, 0.05, 6.0), "asphalt")
	r.solid(Vector3(0, -0.1, 0), Vector3(14.0, 0.3, 12.0))
	for i in 22:
		r.mark(Vector3(r.rng.randf_range(-6, 6), 0.052, r.rng.randf_range(-5, 5)), Vector3.UP, r.rng.randf_range(1.0, 3.0), r.rng.randf_range(1.0, 3.0), [6, 14, 6, 13, 6, 3][i % 6], r.rng.randf() * 360)
	var paint := func(a: Vector2, b: Vector2) -> void:
		var side := (b - a).normalized().orthogonal() * 0.025
		var n := maxi(1, ceili(a.distance_to(b) / 0.7))
		for i in n:
			if r.rng.randf() < 0.2:
				continue
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			r.vary(Color(0.58, 0.56, 0.48), 0.08)
			r._poly(r.st("paint"), [Vector3(p.x - side.x, 0.058, p.y - side.y), Vector3(p.x + side.x, 0.058, p.y + side.y), Vector3(q.x + side.x, 0.058, q.y + side.y), Vector3(q.x - side.x, 0.058, q.y - side.y)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], "paint")
	for l: Array in [[-6.8, -5.4, 6.8, -5.4], [-6.8, -5.4, -6.8, 5.8], [6.8, -5.4, 6.8, 5.8], [-2.45, -5.4, -2.45, 0.4], [2.45, -5.4, 2.45, 0.4], [-2.45, 0.4, 2.45, 0.4]]:
		paint.call(Vector2(l[0], l[1]), Vector2(l[2], l[3]))
	for q: Array in [[0.0, 0.4, 1.8, 0.0, PI], [0.0, -3.8, 6.2, 0.05, PI - 0.05]]:
		for i in 18:
			var a0 := lerpf(q[3], q[4], i / 18.0)
			var a1 := lerpf(q[3], q[4], (i + 1) / 18.0)
			paint.call(Vector2(q[0] + cos(a0) * q[2], q[1] + sin(a0) * q[2]), Vector2(q[0] + cos(a1) * q[2], q[1] + sin(a1) * q[2]))
	r.vary(Color(0.30, 0.29, 0.27), 0.05)
	r.tube(PackedVector3Array([Vector3(0, -0.3, -6.4), Vector3(0, 2.9, -6.4), Vector3(0, 3.25, -6.1), Vector3(0, 3.3, -5.0)]), 0.075, "paint", 10)
	r.solid(Vector3(0, 1.6, -6.4), Vector3(0.18, 3.2, 0.18))
	r.push(Vector3(0, 3.42, -4.92), 180, 0, 2.5)
	r.vary(Color(0.55, 0.54, 0.50), 0.04)
	r.soft(Vector3.ZERO, Vector3(1.75, 1.05, 0.05), 0.015, "paint")
	r.vary(Color(0.48, 0.14, 0.09), 0.05)
	for q: Array in [[-0.31, -0.32, 0.31, -0.28], [-0.31, 0.1, 0.31, 0.14], [-0.31, -0.32, -0.27, 0.14], [0.27, -0.32, 0.31, 0.14]]:
		r.box(Vector3(q[0], q[1], -0.031), Vector3(q[2], q[3], -0.024), "paint")
	r.push(Vector3(0, -0.36, -0.4), 0, -8)
	r.vary(Color(0.52, 0.20, 0.08), 0.05)
	r.ring(Vector3.ZERO, 0.228, 0.011, "paint", 24)
	r.box(Vector3(-0.07, -0.05, 0.2), Vector3(0.07, 0.02, 0.38), "paint")
	r.vary(Color(0.55, 0.53, 0.47), 0.1)
	for i in 5:   # what is left of the net
		var a := TAU * i / 9.0
		r.tube(PackedVector3Array([Vector3(cos(a) * 0.225, 0, sin(a) * 0.225), Vector3(cos(a + 0.2) * 0.18, -0.18, sin(a + 0.2) * 0.18), Vector3(cos(a) * 0.15, -0.36, sin(a) * 0.15)]), 0.004, "cloth", 4)
	r.pop()
	r.pop()


static func _sign(r: PlaceMesh, o: Dictionary) -> void:   # the name on a board between two stone piers
	for x: float in [-1.75, 1.75]:
		r.vary(Color(0.48, 0.44, 0.38), 0.06)
		r.box(Vector3(x - 0.28, -0.2, -0.28), Vector3(x + 0.28, 1.45, 0.28), "ledgestone")
		r.vary(PALE, 0.04)
		r.soft(Vector3(x, 1.49, 0), Vector3(0.7, 0.1, 0.7), 0.025, "concrete")
		r.solid(Vector3(x, 0.75, 0), Vector3(0.58, 1.5, 0.58))
	r.push(Vector3(0, 0.86, 0), 0, 0, float(o.get("tilt", -2.0)))
	r.vary(GREEN, 0.04)
	r.soft(Vector3.ZERO, Vector3(3.0, 0.92, 0.09), 0.02, "paint")
	r.vary(Color(0.52, 0.49, 0.41), 0.05)
	for q: Array in [[-1.45, 0.38, 1.45, 0.405], [-1.45, -0.405, 1.45, -0.38]]:
		r.box(Vector3(q[0], q[1], -0.052), Vector3(q[2], q[3], -0.044), "paint")
	r.fit = 2.7
	for s: float in [0.0, 180.0]:
		r.word(str(o.text), "oswald", 0.42, Vector3(0, 0.1, 0.048 * (1.0 if s == 0.0 else -1.0)), s, Color(0.64, 0.61, 0.52), -1.0, 0.012, 0.0)
		r.word(str(o.get("two", "")), "oswald", 0.14, Vector3(0, -0.24, 0.048 * (1.0 if s == 0.0 else -1.0)), s, Color(0.58, 0.55, 0.46), -1.0, 0.008, 0.0)
	r.fit = 0.0
	r.pop()
	r.solid(Vector3(0, 0.86, 0), Vector3(3.0, 0.92, 0.12))


static func _barrel(r: PlaceMesh, o: Dictionary) -> void:   # an oil drum with "PITCH IN" gone from it
	r.push(Vector3(0, 0.29 if o.has("down") else 0.0, 0), 0, 90.0 if o.has("down") else 0.0)
	var c: Array = o.get("color", [0.14, 0.25, 0.17])
	r.vary(Color(c[0], c[1], c[2]), 0.08)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.285, 0.0], [0.285, 0.28], [0.297, 0.29], [0.285, 0.30], [0.285, 0.58], [0.297, 0.59], [0.285, 0.60], [0.285, 0.86], [0.297, 0.87], [0.28, 0.88]], "paint", 18)
	r.turned(Vector3.ZERO, [[0.28, 0.88], [0.275, 0.6], [0.0, 0.58]], "paint", 18, true)
	r.pop()
	r.solid(Vector3(0, 0.44, 0), Vector3(0.55, 0.88, 0.55))


static func _banner(r: PlaceMesh, o: Dictionary) -> void:   # a bed sheet with painted words, tied by its corners at height y; w wide
	var w := float(o.get("w", 4.4))
	var h := 0.95
	var y := float(o.get("y", 2.3))
	var s := r.st("cloth")
	r.vary(Color(0.86, 0.83, 0.74), 0.04)
	var pt := func(i: int, j: int) -> Vector3:
		var t := i / 14.0
		return Vector3(-w * 0.5 + w * t, y - h * j / 3.0 - sin(t * PI) * 0.16 - (0.28 if i > 12 else 0.0) * (t - 0.85) * 6.0, sin(t * 11.0 + j) * 0.025 * j)
	for i in 14:
		for j in 3:
			var q := [pt.call(i, j + 1), pt.call(i + 1, j + 1), pt.call(i + 1, j), pt.call(i, j)]
			for back: bool in [false, true]:
				var n := Vector3(0, 0, 1.0 if back else -1.0)
				r._poly(s, q, [n, n, n, n], "cloth")
	r.fit = w * 0.9
	var rows: PackedStringArray = str(o.text).split("\n")
	for i in rows.size():
		r.word(rows[i], str(o.get("font", "marker")), float(o.get("size", 0.27)), Vector3(0, y - 0.16 - h * (i + 0.5) / rows.size(), -0.035), 180, Color(0.12, 0.20, 0.36) if i == 0 else Color(0.45, 0.12, 0.09), -1.0, 0.002, 0.0)
	r.fit = 0.0
	for sd: float in [-1.0, 1.0]:
		r.vary(Color(0.45, 0.42, 0.34), 0.1)
		r.pipe(Vector3(sd * w * 0.5, y - (0.25 if sd > 0.0 else 0.0), 0), Vector3(sd * (w * 0.5 + 0.7), y + 0.12, 0), 0.006, "cloth", 4)


static func _rack(r: PlaceMesh, o: Dictionary) -> void:
	r.vary(Color(0.30, 0.31, 0.29), 0.06)
	var p := PackedVector3Array()
	var n := int(o.get("n", 5))
	for i in n * 8 + 1:
		p.append(Vector3(-n * 0.3 + i * 0.075, 0.45 - cos(i * PI / 4.0) * 0.4, 0))
	r.tube(p, 0.024, "paint", 7)
	r.solid(Vector3(0, 0.42, 0), Vector3(n * 0.6, 0.84, 0.08))


static func _cooler(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.42, 0.13, 0.09])
	r.vary(Color(c[0], c[1], c[2]), 0.05)
	r.soft(Vector3(0, 0.19, 0), Vector3(0.62, 0.34, 0.36), 0.03, "plastic")
	r.vary(Color(0.56, 0.55, 0.50), 0.04)
	r.soft(Vector3(0, 0.385, 0.03), Vector3(0.65, 0.06, 0.39), 0.02, "plastic", 7)
	r.solid(Vector3(0, 0.2, 0), Vector3(0.62, 0.4, 0.36))


static func _blanket(r: PlaceMesh, o: Dictionary) -> void:   # a picnic blanket on the grass, checked, with plates
	var c: Array = o.get("color", [0.42, 0.12, 0.10])
	for i in 8:
		for j in 6:
			var dark := (i + j) % 2 == 0
			r.vary(Color(c[0], c[1], c[2]) if dark else Color(0.50, 0.48, 0.42), 0.06)
			var y := 0.035 + 0.012 * sin(i * 1.3) * cos(j * 1.7)
			r._poly(r.st("cloth"), [Vector3(i * 0.25 - 1.0, y, j * 0.25 - 0.75), Vector3(i * 0.25 - 0.75, y, j * 0.25 - 0.75), Vector3(i * 0.25 - 0.75, y, j * 0.25 - 0.5), Vector3(i * 0.25 - 1.0, y, j * 0.25 - 0.5)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], "cloth")
	for q: Vector2 in [Vector2(-0.4, -0.2), Vector2(0.35, 0.25), Vector2(0.1, -0.45)]:
		r.vary(Color(0.55, 0.54, 0.50), 0.05)
		r.turned(Vector3(q.x, 0.05, q.y), [[0.0, 0.0], [0.07, 0.0], [0.115, 0.018], [0.11, 0.02], [0.065, 0.006], [0.0, 0.006]], "plastic", 14)
