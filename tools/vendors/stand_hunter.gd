# Dutch's Bait, Bullets & Regret (D-222, Dutch, by the grain elevator): a lean-to of rough poles under a camouflage net, a counter of split logs, a
# rack of long guns, antlers, a mounted fish, decoys, two buckets that must not be mixed up, a folding chair by a stove. Tool time only.
# Depends on: StandMesh, StandParts.
extends RefCounted

const P := preload("res://tools/vendors/stand_parts.gd")
const W := 1.85
const D := 1.4
const BARK := Color(0.4, 0.32, 0.24)
const ORANGE := Color(0.88, 0.36, 0.08)
const GOLDEN := Color(0.72, 0.56, 0.26)
const BONE := Color(0.82, 0.76, 0.62)


static func build(m: P.M) -> void:
	_shelter(m)
	_counter(m)
	_back(m)
	_camp(m)


static func _log(m: P.M, a: Vector3, b: Vector3, r: float) -> void:
	m.tint(BARK, 0.14)
	var mid := (a + b) * 0.5 + Vector3(m.rng.randf_range(-0.02, 0.02), 0, m.rng.randf_range(-0.02, 0.02))
	m.tube(PackedVector3Array([a, a.lerp(mid, 0.5), mid, mid.lerp(b, 0.5), b]), r, "wood", 9)
	m.tint(P.WOOD * 1.15)
	for e: Array in [[a, (a - b).normalized()], [b, (b - a).normalized()]]:  # cut ends
		var up: Vector3 = e[1]
		var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
		var keep := m.frame
		m.frame = m.frame * Transform3D(Basis(x, up, x.cross(up)), e[0])
		m.turned(Vector3.ZERO, [[r * 0.98, 0.0], [0.0, 0.003]], "wood", 9)
		m.frame = keep


static func _shelter(m: P.M) -> void:
	for x: float in [-W, W]:
		_log(m, Vector3(x, -0.35, -D), Vector3(x, 2.62, -D), 0.055)
		_log(m, Vector3(x, -0.35, D), Vector3(x, 2.05, D), 0.055)
		_log(m, Vector3(x, 2.66, -D - 0.45), Vector3(x, 2.02, D + 0.35), 0.045)
		_log(m, Vector3(x, 1.6, -D), Vector3(x * 0.72, 2.5, -D), 0.032)
		m.solid(Vector3(x, 1.2, -D), Vector3(0.13, 2.4, 0.13))
		m.solid(Vector3(x, 1.0, D), Vector3(0.13, 2.0, 0.13))
	_log(m, Vector3(-W - 0.3, 2.52, -D), Vector3(W + 0.3, 2.55, -D), 0.05)
	_log(m, Vector3(-W - 0.3, 2.07, D), Vector3(W + 0.3, 2.05, D), 0.05)
	for i in 4:
		var x := -1.1 + i * 0.75
		_log(m, Vector3(x, 2.68, -D - 0.4), Vector3(x, 2.1, D + 0.3), 0.03)
	for q: Vector3 in [Vector3(-W, 2.52, -D), Vector3(W, 2.55, -D), Vector3(-W, 2.07, D), Vector3(W, 2.05, D)]:  # rope lashings
		m.tint(Color(0.68, 0.58, 0.4))
		for k in 4:
			m.ring(q + Vector3(0, -0.05 + k * 0.028, 0), 0.07, 0.011, "velvet", 12)
	# tarp, then the net over it with rags tied in
	m.cloth(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 2.0 * (W + 0.18), lerpf(2.74, 2.14, v) - 0.055 * absf(sin(PI * u * 5.0)) * sin(PI * v), lerpf(-D - 0.4, D + 0.32, v)), 40, 10, "cloth",
		func(u: float, v: float) -> Color:
			var a := sin(u * 13.0 + 2.0 * sin(v * 7.0)) + sin(v * 11.0 + 2.0 * sin(u * 9.0))
			return P.soiled(Color(0.3, 0.33, 0.2) if a > 0.45 else (Color(0.42, 0.36, 0.23) if a > -0.55 else Color(0.2, 0.2, 0.14)), u, v, 1.0, 0.1))
	for i in 520:  # rags and leaves tied into a net along the front edge, thinner toward the bottom
		var x := m.rng.randf_range(-W - 0.28, W + 0.28)
		var low := 0.2 + 0.3 * (0.5 + 0.5 * sin(x * 3.1 + 1.0)) + (0.16 if absf(x) > 1.35 else 0.0)
		var at := Vector3(x, 2.76 - pow(m.rng.randf(), 1.5) * low, -D - 0.42 - m.rng.randf_range(0.0, 0.07))
		m.tint([Color(0.3, 0.34, 0.2), Color(0.43, 0.37, 0.23), Color(0.22, 0.24, 0.15), Color(0.36, 0.4, 0.24)][i % 4], 0.15)
		m.push(at, m.rng.randf_range(-40, 40), m.rng.randf_range(-25, 25), m.rng.randf_range(-180, 180))
		var l := m.rng.randf_range(0.05, 0.1)
		var w := l * m.rng.randf_range(0.22, 0.4)
		var c := m.col
		m.cloth(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 2.0 * w * (0.25 + 0.75 * sin(PI * clampf(v, 0.06, 0.94))), -v * l, 0.02 * sin(PI * v)), 1, 3, "cloth", func(_u: float, v: float) -> Color: return c.darkened(0.2 * v))
		m.pop()
	for i in 9:  # its cords
		m.tint(Color(0.3, 0.3, 0.2))
		var x := -W - 0.2 + i * (W + 0.2) / 4.0
		m.pipe(Vector3(x, 2.76, -D - 0.45), Vector3(x + 0.12, 2.42, -D - 0.47), 0.003, "rubber", 3)
	P.plank_sign(m, Vector3(0.0, 2.58, -D - 0.6), 2.5, 0.46, Color(0.5, 0.42, 0.32), "DUTCH'S", "alfa_slab", 0.2, Color(0.9, 0.38, 0.1), "BAIT (OUT) - BULLETS - REGRET", 0.0, 6.0, -1.2, "wood")
	_antlers(m, Vector3(0, 2.92, -D - 0.58), 1.0)
	m.lights(Vector3(-W, 2.2, -D + 0.05), Vector3(W, 2.2, -D + 0.05), 0.11, 7)
	m.lamp(Vector3(0, 2.05, -0.35))


static func _antlers(m: P.M, at: Vector3, sc: float) -> void:
	m.push(at)
	m.tint(BONE)
	m.soft(Vector3(0, 0, 0), Vector3(0.13, 0.1, 0.09) * sc, 0.03, "leather", 0, 0, 0, 1)
	for sg: float in [-1.0, 1.0]:
		var beam := PackedVector3Array()
		for i in 7:
			var t := i / 6.0
			beam.append(Vector3(sg * (0.04 + 0.36 * sin(t * 1.9)), 0.03 + 0.42 * t, -0.17 * sin(t * PI)) * sc)
		m.tint(BONE)
		m.tube(beam, 0.017 * sc, "leather", 7)
		for i in range(1, 6):
			m.tube(PackedVector3Array([beam[i], beam[i] + Vector3(sg * 0.02, 0.1, -0.03) * sc, beam[i] + Vector3(sg * 0.01, 0.2 - 0.02 * i, -0.02) * sc]), 0.0095 * sc, "leather", 5)
	m.pop()


static func _counter(m: P.M) -> void:
	var z := -1.0
	for x: float in [-1.15, 0.0, 1.15]:  # stumps
		m.tint(BARK)
		m.turned(Vector3(x, -0.05, z), [[0.25, 0.0], [0.22, 0.08], [0.2, 0.4], [0.21, 0.86]], "wood", 14)
	for i in 3:  # split logs, flat side up
		var q := z - 0.24 + i * 0.24
		m.tint(P.WOOD, 0.12)
		m.bx(Vector3(0, 0.87, q), Vector3(3.0, 0.035, 0.232), "wood", m.rng.randf_range(-0.4, 0.4))
		m.tint(BARK)
		m.tube(PackedVector3Array([Vector3(-1.5, 0.80, q), Vector3(0, 0.795, q), Vector3(1.5, 0.80, q)]), 0.075, "wood", 9)
	m.solid(Vector3(0, 0.44, z), Vector3(3.0, 0.89, 0.72))
	# hide thrown over the front
	m.cloth(func(u: float, v: float) -> Vector3:
		var w := 0.5 + 0.12 * sin(v * 9.0) + 0.05 * sin(v * 23.0)
		return Vector3(-0.72 + (u - 0.5) * 2.0 * w * 0.62, 0.893 if v < 0.4 else 0.89 - (v - 0.4) * 1.05, z + 0.12 - clampf(v / 0.4, 0.0, 1.0) * 0.52 - 0.02 * sin(u * 12.0) * v), 26, 20, "velvet",
		func(u: float, v: float) -> Color: return Color(0.52, 0.36, 0.22).lerp(Color(0.82, 0.74, 0.6), smoothstep(0.3, 0.5, absf(u - 0.5)) * 0.8).lerp(Color(0.32, 0.2, 0.12), 0.7 * smoothstep(0.08, 0.0, absf(u - 0.5))))
	P.plank_sign(m, Vector3(0.62, 0.45, z - 0.385), 1.15, 0.34, Color(0.62, 0.52, 0.38), ".308  5.56  12 GA", "stencil", 0.1, Color(0.16, 0.13, 0.1), "JERKY: DON'T ASK", 0, 0, 1.5, "wood")
	var y := 0.89
	m.gun("rifle_sniper", Vector3(-0.35, y + 0.045, z + 0.02), 78, 0, 90)
	for i in 8:
		m.goods(["ammo_308", "ammo_556", "ammo_shells"][i % 3], Vector3(0.12 + (i % 4) * 0.17, y + (0.0 if i < 4 else 0.075), z - 0.18), 90.0 + m.rng.randf_range(-10, 10))
	for i in 7:  # long cartridges standing in a row
		m.col = Color(0.76, 0.56, 0.24)
		m.turned(Vector3(0.16 + i * 0.03, y, z + 0.06), [[0.0, 0.0], [0.006, 0.0], [0.006, 0.042], [0.0042, 0.05], [0.004, 0.056], [0.0, 0.07]], "shiny", 7)
	for i in 4:
		m.goods("evans_jerky", Vector3(0.48 + i * 0.11, y, z + 0.08), 80.0 + i * 9.0)
	P.jar(m, Vector3(0.92, y, z + 0.02), 0.065, 0.2, Color(0.4, 0.2, 0.12), ORANGE, 0.8)
	P.till(m, Vector3(1.2, y, z + 0.1), 166.0)
	m.goods("mod_scope_4x", Vector3(-1.16, y, z - 0.14), 15.0, 1.1)
	m.goods("knife_combat", Vector3(-1.1, y + 0.01, z + 0.1), 100.0)
	P.lantern(m, Vector3(-1.32, y, z + 0.14), Color(0.3, 0.33, 0.22))


static func _back(m: P.M) -> void:
	# split rails behind him, the long guns in a rack, the fish, a calendar
	for i in 6:
		_log(m, Vector3(-W, 0.35 + i * 0.29, D - 0.01), Vector3(W, 0.36 + i * 0.29, D - 0.01), 0.034)
	m.solid(Vector3(0, 1.0, D), Vector3(2.0 * W, 2.0, 0.12))
	m.tint(P.WOOD * 0.75)
	m.bx(Vector3(-0.75, 0.42, D - 0.2), Vector3(1.5, 0.06, 0.26), "wood")
	m.bx(Vector3(-0.75, 1.32, D - 0.12), Vector3(1.5, 0.09, 0.06), "wood")
	for x: float in [-1.5, 0.0]:
		m.bx(Vector3(x, 0.8, D - 0.16), Vector3(0.05, 1.15, 0.2), "wood")
	var guns := ["rifle_hunting", "shotgun_pump", "rifle_ar", "rifle_hunting", "shotgun_pump"]
	for i in 5:
		m.gun(guns[i], Vector3(-1.3 + i * 0.28, 0.72, D - 0.24), 180.0, 82.0, 0.0)
		m.tint(P.DARK)
		m.bx(Vector3(-1.3 + i * 0.28, 1.32, D - 0.17), Vector3(0.02, 0.05, 0.06), "velvet")
	# the fish that did not get away
	m.push(Vector3(0.78, 1.55, D - 0.08))
	m.tint(P.WOOD * 0.6)
	m.soft(Vector3(0, 0, 0), Vector3(0.92, 0.34, 0.03), 0.014, "wood", 0, 0, 0, 1)
	m.push(Vector3(0.36, 0.0, -0.06), 0, 0, 90)
	var keep := m.frame
	m.frame = m.frame * Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.55)), Vector3.ZERO)
	m.col = Color(0.42, 0.46, 0.28)
	m.turned(Vector3.ZERO, [[0.0, 0.0], [0.045, 0.02], [0.085, 0.13], [0.1, 0.27], [0.082, 0.44], [0.035, 0.6], [0.03, 0.63], [0.0, 0.64]], "shiny", 16)
	m.frame = keep
	m.pop()
	m.col = Color(0.36, 0.38, 0.22)
	m.bx(Vector3(-0.33, 0.045, -0.06), Vector3(0.13, 0.05, 0.012), "shiny", 0, 0, -32)
	m.bx(Vector3(-0.33, -0.045, -0.06), Vector3(0.13, 0.05, 0.012), "shiny", 0, 0, 32)
	m.bx(Vector3(0.03, 0.11, -0.06), Vector3(0.22, 0.06, 0.01), "shiny", 0, 0, -6)
	m.col = Color(0.9, 0.85, 0.5)
	m.soft(Vector3(0.28, 0.022, -0.1), Vector3(0.022, 0.022, 0.014), 0.006, "shiny", 0, 0, 0, 1)
	m.tint(GOLDEN)
	m.bx(Vector3(0, -0.14, -0.02), Vector3(0.22, 0.035, 0.004), "steel")
	m.col = P.DARK
	m.words("REGRET No. 14", "typewriter", 0.02, Vector3(0, -0.14, -0.0235), 180, 0, 0, 0.19)
	m.pop()
	P.crate(m, Vector3(0.62, 0, D - 0.3), Vector3(0.62, 0.36, 0.36), 3, P.OLD_WOOD, "7.62 / .308")
	P.crate(m, Vector3(1.3, 0, D - 0.32), Vector3(0.56, 0.32, 0.36), -7, P.WOOD, "DECOYS")
	for i in 3:  # ducks
		m.push(Vector3(1.12 + i * 0.17, 0.33, D - 0.32), -70.0 + i * 25.0)
		m.tint([Color(0.35, 0.28, 0.2), Color(0.3, 0.32, 0.3), Color(0.42, 0.34, 0.22)][i])
		m.soft(Vector3(0, 0.05, 0), Vector3(0.13, 0.11, 0.26), 0.05, "painted", 0, 0, 0, 2)
		m.tint([Color(0.12, 0.3, 0.18), Color(0.4, 0.22, 0.12), Color(0.12, 0.3, 0.18)][i])
		m.soft(Vector3(0, 0.15, -0.11), Vector3(0.075, 0.085, 0.095), 0.034, "painted", 0, 0, 0, 2)
		m.tint(Color(0.75, 0.6, 0.2))
		m.bx(Vector3(0, 0.14, -0.175), Vector3(0.035, 0.012, 0.06), "painted")
		m.pop()
	m.solid(Vector3(0.95, 0.2, D - 0.3), Vector3(1.35, 0.4, 0.4))


static func _camp(m: P.M) -> void:
	P.bucket(m, Vector3(-1.95, 0, -1.85), Color(0.16, 0.4, 0.22))
	P.bucket(m, Vector3(-1.58, 0, -1.92), Color(0.16, 0.3, 0.52))
	for q: Array in [[-1.95, "BAIT?"], [-1.58, "LUNCH?"]]:
		m.col = Color(0.95, 0.93, 0.85)
		m.words(q[1], "marker", 0.045, Vector3(q[0], 0.17, -2.0 if q[0] < -1.7 else -2.07), 180, 0, 2, 0.17)
	m.solid(Vector3(-1.76, 0.15, -1.88), Vector3(0.7, 0.3, 0.32))
	# folding chair and a drum stove with a pot
	m.push(Vector3(2.45, 0, -0.55), 58.0)
	m.tint(P.GREY)
	for x: float in [-0.27, 0.27]:
		m.pipe(Vector3(x, 0, -0.24), Vector3(x, 0.44, 0.22), 0.012, "metal", 6)
		m.pipe(Vector3(x, 0, 0.26), Vector3(x, 0.44, -0.22), 0.012, "metal", 6)
		m.pipe(Vector3(x, 0.4, 0.2), Vector3(x, 0.92, 0.3), 0.012, "metal", 6)
		m.pipe(Vector3(x, 0.62, -0.22), Vector3(x, 0.62, 0.22), 0.014, "metal", 6)
		m.pipe(Vector3(x, 0.44, -0.22), Vector3(x, 0.62, -0.22), 0.01, "metal", 6)
	m.cloth(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.52, 0.42 - 0.05 * sin(PI * u) if v < 0.5 else 0.42 + (v - 0.5) * 0.95, lerpf(-0.22, 0.22, v * 2.0) if v < 0.5 else 0.22 + (v - 0.5) * 0.17 + 0.04 * sin(PI * u)), 12, 12, "cloth",
		func(u: float, v: float) -> Color: return P.soiled(ORANGE if int(u * 6.0) % 2 == 0 else Color(0.4, 0.32, 0.2), u, v, 3.0, 0.0))
	m.solid(Vector3(0, 0.45, 0.05), Vector3(0.6, 0.9, 0.55))
	m.pop()
	var s := Vector3(2.62, 0, 0.55)
	m.tint(Color(0.24, 0.18, 0.15))
	m.turned(s, [[0.24, 0.05], [0.245, 0.3], [0.25, 0.31], [0.24, 0.33], [0.24, 0.62], [0.0, 0.625]], "metal", 20)
	m.pipe(s + Vector3(0, 0.6, 0.12), s + Vector3(0, 1.95, 0.12), 0.05, "metal", 12)
	m.turned(s + Vector3(0, 1.97, 0.12), [[0.09, 0.0], [0.02, 0.05], [0.0, 0.052]], "metal", 12)
	for i in 3:
		var a := TAU * i / 3.0
		m.pipe(s + Vector3(cos(a) * 0.18, 0.06, sin(a) * 0.18), s + Vector3(cos(a) * 0.24, -0.04, sin(a) * 0.24), 0.014, "metal", 5)
	m.tint(P.DARK)
	m.bx(s + Vector3(0, 0.28, -0.245), Vector3(0.2, 0.17, 0.012), "steel")
	m.tint(Color(0.26, 0.33, 0.42))
	m.turned(s + Vector3(-0.06, 0.625, -0.06), [[0.0, 0.0], [0.085, 0.0], [0.09, 0.02], [0.07, 0.15], [0.05, 0.17], [0.012, 0.18], [0.012, 0.2], [0.0, 0.2]], "metal", 14)
	m.tube(PackedVector3Array([s + Vector3(-0.14, 0.7, -0.06), s + Vector3(-0.19, 0.76, -0.06)]), 0.013, "metal", 6)
	m.solid(s + Vector3(0, 0.5, 0), Vector3(0.52, 1.0, 0.52))
	for i in 6:  # firewood
		_log(m, Vector3(2.0 + (i % 3) * 0.1 - (0.0 if i < 3 else -0.05), 0.045 + (i / 3) * 0.085, 1.0), Vector3(2.0 + (i % 3) * 0.1 + (0.0 if i < 3 else 0.05), 0.045 + (i / 3) * 0.085, 1.42), 0.045)
	P.cooler(m, Vector3(1.05, 0, 0.42), -12.0, Color(0.3, 0.36, 0.26))
	m.prop("metal_stool_02", Vector3(-0.7, 0, 0.3), 0.0)
	m.tint(Color(0.45, 0.33, 0.22))
	m.bx(Vector3(0, 0.008, -0.15), Vector3(1.6, 0.012, 0.8), "rug", 3)
