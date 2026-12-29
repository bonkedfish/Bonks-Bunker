# Vance Used Everything (D-222, Jo, the south): a lean-to of car doors and road signs under a brown tarp, a steel bench with a vice, an engine on a
# chain hoist, towers of tyres, shelves of parts in milk crates, cans of fuel, a bicycle on hooks. Tool time only.
# Depends on: StandMesh, StandParts.
extends RefCounted

const P := preload("res://tools/vendors/stand_parts.gd")
const W := 1.8
const D := 1.4
const RUST := Color(0.5, 0.27, 0.14)
const BLUE := Color(0.18, 0.32, 0.46)


static func build(m: P.M) -> void:
	_roof(m)
	_bench(m)
	_shelves(m)
	_hoist(m)
	_piles(m)


static func _roof(m: P.M) -> void:
	for x: float in [-W, W]:  # guard rail posts at the front, round poles behind
		m.tint(Color(0.5, 0.48, 0.45))
		m.bx(Vector3(x, 1.12, -D), Vector3(0.09, 2.85, 0.055), "metal", 3)
		for k in 9:
			m.tint(P.DARK)
			m.bx(Vector3(x, 0.4 + k * 0.24, -D - 0.029), Vector3(0.018, 0.045, 0.003), "rubber")
		m.tint(RUST)
		m.pipe(Vector3(x, -0.3, D), Vector3(x, 2.15, D), 0.035, "metal", 9)
		m.solid(Vector3(x, 1.2, -D), Vector3(0.12, 2.4, 0.1))
		m.solid(Vector3(x, 1.1, D), Vector3(0.1, 2.2, 0.1))
	for e: Array in [[Vector3(-W - 0.1, 2.5, -D), Vector3(W + 0.1, 2.52, -D)], [Vector3(-W - 0.1, 2.12, D), Vector3(W + 0.1, 2.1, D)], [Vector3(-W, 2.5, -D), Vector3(-W, 2.12, D)], [Vector3(W, 2.52, -D), Vector3(W, 2.1, D)], [Vector3(0, 2.51, -D), Vector3(0, 2.11, D)]]:
		m.tint(RUST)
		m.pipe(e[0], e[1], 0.026, "metal", 8)
	m.cloth(func(u: float, v: float) -> Vector3:
		var over := maxf(v - 0.88, 0.0) / 0.12
		var z := lerpf(-D - 0.35, D + 0.18, minf(v / 0.88, 1.0)) + over * 0.05
		var y := lerpf(2.58, 2.16, minf(v / 0.88, 1.0)) - over * 0.5
		y -= 0.13 * absf(sin(PI * u * 2.0)) * sin(PI * minf(v / 0.88, 1.0)) + 0.01 * sin(u * 37.0 + v * 9.0)
		y -= 0.12 * smoothstep(0.1, 0.0, v)
		return Vector3((u - 0.5) * 2.0 * (W + 0.25), y, z + 0.03 * sin(u * 23.0) * over), 40, 20, "cloth",
		func(u: float, v: float) -> Color:
			var c := Color(0.42, 0.34, 0.23)
			if u > 0.14 and u < 0.3 and v > 0.3 and v < 0.55:
				c = Color(0.22, 0.36, 0.5)
			elif u > 0.7 and u < 0.78 and v > 0.1 and v < 0.32:
				c = Color(0.55, 0.55, 0.55)
			return P.soiled(c, u, v, 2.0, 0.2))
	# the name on a car bonnet
	m.push(Vector3(0, 2.52, -D - 0.33), 0, 10, 1.0)
	m.cloth(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 2.7 * (1.0 - 0.06 * v), 0.27 - v * 0.55, -0.07 * sin(PI * u) - 0.03 * sin(PI * v)), 22, 8, "iron", func(u: float, v: float) -> Color: return P.soiled(BLUE.lerp(RUST, smoothstep(0.55, 1.0, v + 0.3 * sin(u * 9.0))), u, v, 6.0, 0.1))
	m.col = Color(0.93, 0.88, 0.72)
	m.words("VANCE", "alfa_slab", 0.2, Vector3(0.66, 0.03, -0.14), 177, 0, 1, 1.05)
	m.words("USED EVERYTHING", "alfa_slab", 0.12, Vector3(-0.56, 0.03, -0.14), 183, 0, -1, 1.15)
	m.pop()
	m.lights(Vector3(-W, 2.3, -D), Vector3(W, 2.3, -D), 0.12, 8)
	m.lights(Vector3(W, 2.25, -D), Vector3(W, 2.0, D), 0.1, 6)
	m.lamp(Vector3(0, 2.05, -0.3))
	# wall behind: road signs and doors bolted together
	var signs := [[-1.2, 1.35, 0.95, 0.95, Color(0.18, 0.42, 0.25), "KEARNEY\n3 MI", 0.12], [-0.15, 1.05, 0.95, 1.2, Color(0.82, 0.62, 0.12), "BUMP", 0.2], [0.75, 1.4, 0.8, 0.85, Color(0.82, 0.8, 0.75), "SPEED\nLIMIT\n?", 0.13], [1.4, 0.9, 0.62, 1.2, Color(0.62, 0.12, 0.1), "WRONG\nWAY", 0.12]]
	for q: Array in signs:
		m.tint(q[4], 0.03)
		m.bx(Vector3(q[0], q[1], D - 0.05), Vector3(q[2], q[3], 0.012), "metal", 0, 0, m.rng.randf_range(-5, 5))
		m.col = P.DARK if (q[4] as Color).v > 0.75 else Color(0.92, 0.9, 0.84)
		m.words(q[5], "overpass", q[6], Vector3(q[0], float(q[1]) + 0.12, D - 0.0635), 180, 0, 0, float(q[2]) * 0.85)
	m.tint(P.OLD_WOOD)
	for y: float in [0.5, 1.75]:
		m.bx(Vector3(0, y, D), Vector3(2.0 * W, 0.09, 0.04), "wood")
	m.solid(Vector3(0, 1.0, D), Vector3(2.0 * W, 2.0, 0.1))


static func _bench(m: P.M) -> void:
	var z := -1.0
	m.tint(Color(0.42, 0.44, 0.45))
	m.bx(Vector3(0, 0.88, z), Vector3(2.9, 0.05, 0.74), "steel")
	m.bx(Vector3(0, 0.81, z - 0.34), Vector3(2.86, 0.1, 0.02), "metal")
	for x: float in [-1.35, -0.45, 0.45, 1.35]:
		for q: float in [-0.3, 0.3]:
			m.tint(Color(0.3, 0.34, 0.33))
			m.bx(Vector3(x, 0.39, z + q), Vector3(0.05, 0.9, 0.05), "metal")
	m.solid(Vector3(0, 0.45, z), Vector3(2.9, 0.9, 0.74))
	# car doors as the front
	for i in 2:
		var x0 := -0.98 + i * 1.32
		var c := [Color(0.62, 0.58, 0.45), Color(0.45, 0.13, 0.1)][i] as Color
		m.cloth(func(u: float, v: float) -> Vector3: return Vector3(x0 + (u - 0.5) * 1.22, 0.78 - v * 0.68, z - 0.37 - 0.055 * sin(PI * clampf(v * 0.9 + 0.1, 0.0, 1.0)) - 0.012 * smoothstep(0.36, 0.4, v) * smoothstep(0.46, 0.42, v)), 16, 18, "iron", func(u: float, v: float) -> Color: return P.soiled(c.lerp(RUST, smoothstep(0.75, 1.0, v + 0.1 * sin(u * 13.0))), u, v, i * 5.0, 0.1))
		m.tint(P.GREY)
		m.bx(Vector3(x0 + (0.42 if i == 0 else -0.42), 0.6, z - 0.43), Vector3(0.14, 0.025, 0.02), "steel")
	m.col = Color(0.95, 0.9, 0.75)
	m.words("PARTS. PARTS OF PARTS.", "marker", 0.085, Vector3(-0.98, 0.33, z - 0.434), 180, 0, 2, 1.05)
	m.words("IF IT CUTS YOU IT'S STEEL", "marker", 0.08, Vector3(0.34, 0.33, z - 0.434), 180, 0, -1, 1.05)
	var y := 0.906
	# a vice with something in it
	m.push(Vector3(-1.12, y, z - 0.08), 12.0)
	m.tint(Color(0.2, 0.32, 0.45))
	m.box(Vector3(-0.07, 0, -0.08), Vector3(0.07, 0.05, 0.1), "metal")
	m.box(Vector3(-0.055, 0.05, -0.02), Vector3(0.055, 0.15, 0.1), "metal")
	m.box(Vector3(-0.055, 0.05, -0.12), Vector3(0.055, 0.15, -0.055), "metal")
	m.tint(P.GREY)
	m.pipe(Vector3(0, 0.075, -0.24), Vector3(0, 0.075, 0.02), 0.013, "steel", 8)
	m.pipe(Vector3(-0.1, 0.075, -0.225), Vector3(0.1, 0.075, -0.225), 0.007, "steel", 6)
	m.tint(RUST)
	m.pipe(Vector3(0, 0.12, -0.038), Vector3(0, 0.4, -0.038), 0.017, "steel", 9)
	m.pop()
	# tools, a carburettor, spark plugs, a tray of bolts, the goods
	for i in 4:
		m.goods("wrench", Vector3(-0.75 + i * 0.09, y, z + 0.02 + i * 0.012), 86.0 + i * 5.0, 1.0 - i * 0.13)
	m.push(Vector3(-0.22, y, z - 0.08), 25)
	m.tint(Color(0.6, 0.58, 0.54))
	m.box(Vector3(-0.07, 0, -0.05), Vector3(0.07, 0.06, 0.05), "steel")
	m.turned(Vector3(0, 0.06, 0), [[0.045, 0.0], [0.04, 0.05], [0.055, 0.075], [0.047, 0.075], [0.03, 0.03]], "steel", 14)
	m.tint(Color(0.65, 0.5, 0.2))
	m.pipe(Vector3(0.07, 0.03, 0), Vector3(0.12, 0.035, 0.02), 0.012, "steel", 7)
	m.pop()
	m.tint(P.DARK * 1.6)
	m.box(Vector3(0.05, y, z - 0.2), Vector3(0.45, y + 0.018, z + 0.06), "metal")
	for i in 60:
		m.col = [Color(0.6, 0.58, 0.55), Color(0.5, 0.33, 0.2), Color(0.7, 0.62, 0.4)][i % 3]
		m.push(Vector3(m.rng.randf_range(0.07, 0.43), y + 0.024, z + m.rng.randf_range(-0.18, 0.04)), m.rng.randf_range(0, 360), 90)
		m.turned(Vector3.ZERO, [[0.0, 0.0], [0.008, 0.0], [0.008, 0.006], [0.0042, 0.006], [0.0042, 0.026], [0.0, 0.026]], "shiny", 6)
		m.pop()
	for i in 3:
		m.goods("duct_tape", Vector3(0.6 + (i % 2) * 0.13, y + (0.055 if i == 2 else 0.0), z - 0.12), i * 30.0)
	for i in 3:
		m.goods("scrap_metal", Vector3(0.62 + i * 0.15, y, z + 0.14), i * 70.0)
	P.till(m, Vector3(1.18, y, z + 0.12), 168.0)
	m.goods("car_battery", Vector3(1.08, y, z - 0.2), 12.0)


static func _shelves(m: P.M) -> void:
	P.rack(m, Vector3(-0.85, 0, 1.1), Vector3(1.7, 1.8, 0.42), [0.1, 0.62, 1.14, 1.66], 0.0, Color(0.36, 0.4, 0.38))
	for lv in 3:
		for i in 4:  # milk crates of parts
			var at := Vector3(-1.5 + i * 0.43, [0.1, 0.62, 1.14][lv], 1.08)
			var c := [Color(0.62, 0.2, 0.12), Color(0.2, 0.36, 0.52), Color(0.72, 0.56, 0.16), Color(0.28, 0.36, 0.3)][(i + lv) % 4] as Color
			for sg: float in [-1.0, 1.0]:
				for k in 3:
					m.tint(c, 0.04)
					m.box(at + Vector3(-0.17, 0.0 + k * 0.085, sg * 0.16 - 0.006), at + Vector3(0.17, 0.055 + k * 0.085, sg * 0.16 + 0.006), "plastic")
					m.box(at + Vector3(sg * 0.17 - 0.006, 0.0 + k * 0.085, -0.16), at + Vector3(sg * 0.17 + 0.006, 0.055 + k * 0.085, 0.16), "plastic")
			for k in 7:
				var p := at + Vector3(m.rng.randf_range(-0.12, 0.12), 0.17 + m.rng.randf_range(0, 0.06), m.rng.randf_range(-0.1, 0.1))
				m.tint([P.GREY, RUST, Color(0.6, 0.58, 0.54), P.DARK][m.rng.randi() % 4], 0.2)
				match m.rng.randi() % 4:
					0: m.pipe(p, p + Vector3(m.rng.randf_range(-0.15, 0.15), 0.14, m.rng.randf_range(-0.08, 0.08)), 0.014, "steel", 7)
					1: m.ring(p + Vector3(0, 0.03, 0), 0.06, 0.014, "steel", 14, Basis(Vector3(1, 0.3, 0).normalized(), m.rng.randf_range(0.4, 1.4)))
					2: m.bx(p, Vector3(0.12, 0.05, 0.07), "steel", m.rng.randf_range(0, 180), m.rng.randf_range(-40, 40))
					3: m.turned(p - Vector3(0, 0.05, 0), [[0.0, 0.0], [0.045, 0.0], [0.045, 0.09], [0.0, 0.09]], "steel", 12)
	for i in 3:
		P.tyre(m, Vector3(-1.42 + i * 0.56, 1.67, 1.1), 0.23, 0.12, 0, 0, i != 1)
	m.prop("pp_bicycle", Vector3(0.85, 0.95, 1.12), 4.0, 0.85, 34.0)


static func _hoist(m: P.M) -> void:
	# an A-frame with an engine block on a chain
	var at := Vector3(2.5, 0, 0.35)
	for x: float in [-0.62, 0.62]:
		for z: float in [-0.5, 0.5]:
			m.tint(Color(0.72, 0.5, 0.12))
			m.pipe(at + Vector3(x, -0.02, z), at + Vector3(x * 0.82, 1.98, 0), 0.028, "metal", 9)
			m.solid(at + Vector3(x * 0.95, 0.8, z * 0.65), Vector3(0.12, 1.6, 0.2))
		m.pipe(at + Vector3(x * 0.95, 0.62, -0.35), at + Vector3(x * 0.95, 0.62, 0.35), 0.018, "metal", 7)
	m.pipe(at + Vector3(-0.68, 2.0, 0), at + Vector3(0.68, 2.0, 0), 0.036, "metal", 10)
	for i in 15:
		m.tint(P.GREY * 0.8)
		m.push(at + Vector3(0, 1.94 - i * 0.043, 0), i % 2 * 90.0, 90)
		m.ring(Vector3.ZERO, 0.02, 0.0045, "steel", 8)
		m.pop()
	m.push(at + Vector3(0, 0.8, 0), 34, 0, 6)
	m.tint(Color(0.36, 0.33, 0.3))
	m.box(Vector3(-0.24, 0, -0.17), Vector3(0.24, 0.3, 0.17), "metal")
	m.tint(Color(0.45, 0.44, 0.42))
	m.box(Vector3(-0.23, 0.3, -0.15), Vector3(0.23, 0.42, 0.15), "steel")
	m.tint(Color(0.2, 0.3, 0.42))
	m.soft(Vector3(0, 0.45, 0), Vector3(0.42, 0.09, 0.2), 0.03, "metal", 0, 0, 0, 2)
	m.tint(P.DARK * 1.2)
	m.box(Vector3(-0.2, -0.09, -0.12), Vector3(0.16, 0.0, 0.12), "metal")
	for i in 4:
		m.tint(RUST)
		m.tube(PackedVector3Array([Vector3(-0.17 + i * 0.11, 0.33, -0.14), Vector3(-0.17 + i * 0.11, 0.31, -0.23), Vector3(-0.05 + i * 0.04, 0.15, -0.26)]), 0.019, "steel", 8)
	m.push(Vector3(-0.25, 0.1, 0), 0, 0, 90)
	m.tint(P.GREY)
	m.turned(Vector3.ZERO, [[0.0, 0.0], [0.09, 0.0], [0.09, 0.012], [0.075, 0.02], [0.09, 0.03], [0.09, 0.04], [0.0, 0.04]], "steel", 18)
	m.pop()
	m.pop()
	m.tint(Color(0.08, 0.075, 0.07))  # the puddle under it
	m.turned(at, [[0.34, 0.004], [0.0, 0.006]], "ink", 18)
	m.solid(at + Vector3(0, 1.05, 0), Vector3(0.6, 0.8, 0.5))


static func _piles(m: P.M) -> void:
	var stacks := [[Vector3(-2.3, 0, -1.15), 4], [Vector3(-2.42, 0, -0.42), 3], [Vector3(2.15, 0, -1.3), 2]]
	for q: Array in stacks:
		for i in int(q[1]):
			P.tyre(m, q[0] + Vector3(m.rng.randf_range(-0.04, 0.04), i * 0.19, m.rng.randf_range(-0.04, 0.04)), 0.32, 0.19, 0, 0, i % 2 == 0)
		m.solid(q[0] + Vector3(0, int(q[1]) * 0.095, 0), Vector3(0.6, int(q[1]) * 0.19, 0.6))
	P.tyre(m, Vector3(-2.02, 0.31, -1.62), 0.32, 0.19, 28, 78)
	for i in 5:
		m.goods("gas_can", Vector3(1.75 + (i % 3) * 0.24 - (0.12 if i > 2 else 0.0), 0, -1.86 + (i / 3) * 0.26), 80.0 + m.rng.randf_range(-20, 20), 1.0)
	m.solid(Vector3(1.98, 0.17, -1.75), Vector3(0.8, 0.34, 0.5))
	m.push(Vector3(1.98, 0.62, -2.08), 0, -8)
	m.tint(P.CREAM)
	m.bx(Vector3(0, 0, 0), Vector3(0.5, 0.22, 0.006), "paper", 0, 0, 3)
	m.col = Color(0.6, 0.1, 0.08)
	m.words("GAS. NO SMOKING.\nI MEAN IT, DWIGHT", "marker", 0.05, Vector3(0, 0, -0.005), 180, 0, 3, 0.45)
	m.pop()
	m.tint(P.OLD_WOOD)
	m.bar(Vector3(1.98, 0, -2.06), Vector3(1.98, 0.72, -2.07), 0.025, "wood")
	m.goods("cinder_block", Vector3(-1.75, 0, 0.3), 15.0)
	m.goods("cinder_block", Vector3(-1.72, 0.2, 0.3), 24.0)
	m.prop("pp_office_chair", Vector3(0.75, 0, 0.35), 200.0)
	m.tint(Color(0.24, 0.23, 0.22))
	m.bx(Vector3(0, 0.008, -0.1), Vector3(2.2, 0.012, 0.9), "rubber", -1.5)
