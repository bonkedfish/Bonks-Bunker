# Kettler's Lead Exchange (D-222, Roz, downtown): a stall of scaffold pipe under old roof sheets; a plank counter on steel drums with a plate in
# front, guns on a pegboard behind her, ammunition everywhere, sandbags, a paper target that has been answered. Tool time only.
# Depends on: StandMesh, StandParts.
extends RefCounted

const P := preload("res://tools/vendors/stand_parts.gd")
const W := 1.75
const D := 1.45
const PIPE := Color(0.62, 0.45, 0.16)


static func build(m: P.M) -> void:
	_frame(m)
	_counter(m)
	_wall(m)
	_around(m)


static func _frame(m: P.M) -> void:
	for x: float in [-W, 0.0, W]:
		for z: float in [-D, D]:
			if x == 0.0 and z < 0.0:
				continue
			var top := 2.62 if z < 0.0 else 2.3
			m.tint(PIPE)
			m.pipe(Vector3(x, -0.3, z), Vector3(x, top, z), 0.026, "metal", 9)
			m.tint(P.GREY * 0.8)
			m.bx(Vector3(x, 0.006, z), Vector3(0.17, 0.012, 0.17), "steel")
			m.solid(Vector3(x, 1.2, z), Vector3(0.09, 2.4, 0.09))
	for z: float in [-D, D]:
		m.tint(PIPE)
		m.pipe(Vector3(-W - 0.15, 2.55 if z < 0.0 else 2.23, z), Vector3(W + 0.15, 2.55 if z < 0.0 else 2.23, z), 0.026, "metal", 9)
	for x: float in [-W, W]:
		m.tint(PIPE)
		m.pipe(Vector3(x, 2.6, -D - 0.2), Vector3(x, 2.24, D + 0.2), 0.026, "metal", 9)
		m.pipe(Vector3(x, 1.05, -D), Vector3(x, 2.2, D), 0.02, "metal", 8)
		for q: Vector3 in [Vector3(x, 2.55, -D), Vector3(x, 2.23, D), Vector3(x, 1.05, -D)]:  # clamps
			m.tint(P.DARK)
			m.bx(q, Vector3(0.075, 0.075, 0.075), "steel", 10)
	# roof sheets, overlapping, one bent up by the wind
	for i in 5:
		var x0 := -W - 0.28 + i * 0.75
		var lift := 0.016 * (i % 2)
		var base := [Color(0.62, 0.6, 0.57), Color(0.5, 0.36, 0.27), Color(0.55, 0.57, 0.56), Color(0.45, 0.5, 0.47), Color(0.58, 0.44, 0.33)][i] as Color
		var sheet := func(u: float, v: float) -> Vector3:
			var x := x0 + u * 0.84
			var y := lerpf(2.66, 2.27, v) + lift + 0.011 * sin(u * TAU * 7.0)
			if i == 4:
				y += 0.16 * smoothstep(0.55, 1.0, u) * smoothstep(0.55, 0.0, v)
			return Vector3(x, y, lerpf(-D - 0.42, D + 0.3, v))
		m.cloth(sheet, 42, 4, "iron", func(u: float, v: float) -> Color: return P.soiled(base, u, v, i * 1.7, 0.1))
	for q: Vector3 in [Vector3(-1.2, 2.68, -0.9), Vector3(0.95, 2.6, -0.2)]:  # what keeps the roof down
		P.sandbag(m, q, m.rng.randf_range(0, 90), 0.46)
	P.tyre(m, Vector3(-0.2, 2.56, 0.1), 0.29, 0.17)
	P.plank_sign(m, Vector3(0, 2.42, -D - 0.14), 2.9, 0.42, Color(0.25, 0.27, 0.22), "KETTLER'S LEAD EXCHANGE", "stencil", 0.17, Color(0.93, 0.78, 0.3), "ALL SALES FINAL - SO ARE THE GOODS", 0.0, 4.0, -0.8)
	m.lights(Vector3(-W, 2.2, -D + 0.05), Vector3(W, 2.2, -D + 0.05), 0.1, 8)
	m.lights(Vector3(-W, 2.12, -D), Vector3(-W, 2.1, D), 0.1, 6)
	m.lamp(Vector3(0, 2.1, -0.4))


static func _counter(m: P.M) -> void:
	var z := -1.0
	for x: float in [-1.15, 1.15]:  # drums
		m.tint([Color(0.18, 0.3, 0.42), Color(0.5, 0.16, 0.1)][int(x > 0)])
		m.turned(Vector3(x, 0, z), [[0.28, 0.0], [0.286, 0.02], [0.28, 0.04], [0.28, 0.27], [0.29, 0.285], [0.28, 0.3], [0.28, 0.56], [0.29, 0.575], [0.28, 0.59], [0.28, 0.83], [0.287, 0.85], [0.0, 0.852]], "metal", 22)
	for i in 5:  # top planks
		m.tint(P.WOOD * 0.85, 0.12)
		m.bx(Vector3(m.rng.randf_range(-0.03, 0.03), 0.885, z - 0.3 + i * 0.15), Vector3(3.1, 0.055, 0.143), "wood", m.rng.randf_range(-0.3, 0.3))
	# plate in front with dents that did not go through
	m.tint(Color(0.36, 0.37, 0.36))
	m.bx(Vector3(0, 0.44, z - 0.335), Vector3(2.0, 0.78, 0.014), "metal", 0, 0, 0.6)
	m.col = Color(0.88, 0.85, 0.76)
	m.words("ROZ", "stencil", 0.27, Vector3(-0.56, 0.47, z - 0.344), 180, 0, 0, 0.72)
	m.words("GUNS  AMMO\nNO CREDIT\nNO TEST FIRES", "stencil", 0.09, Vector3(0.42, 0.47, z - 0.344), 180, 0, 0, 0.95)
	for i in 13:
		var p := Vector3(m.rng.randf_range(-0.95, 0.95), m.rng.randf_range(0.1, 0.78), z - 0.343)
		m.push(p, 0, -90)
		m.col = Color(0.62, 0.62, 0.62)
		m.turned(Vector3.ZERO, [[0.02, 0.0], [0.011, 0.002], [0.0, 0.0022]], "ink", 9)
		m.col = Color(0.12, 0.12, 0.12)
		m.turned(Vector3.ZERO, [[0.0105, 0.0024], [0.0, 0.0026]], "ink", 9)
		m.pop()
	m.solid(Vector3(0, 0.46, z), Vector3(3.1, 0.92, 0.72))
	var y := 0.915
	# a mat with a revolver being cleaned, a pistol for sale, boxes and loose rounds
	m.tint(Color(0.25, 0.32, 0.24))
	m.bx(Vector3(-0.62, y + 0.003, z - 0.04), Vector3(0.74, 0.006, 0.42), "rug", 3)
	m.gun("revolver_44", Vector3(-0.72, y + 0.03, z + 0.03), 100, 0, 90)
	m.gun("pistol_9mm", Vector3(-0.42, y + 0.03, z - 0.08), 70, 0, 90)
	m.tint(P.CREAM)
	m.soft(Vector3(-0.92, y + 0.02, z - 0.14), Vector3(0.14, 0.03, 0.12), 0.014, "velvet", 20, 0, 0, 1)
	m.tint(Color(0.55, 0.3, 0.12))
	m.pipe(Vector3(-0.98, y + 0.012, z + 0.1), Vector3(-0.66, y + 0.012, z + 0.16), 0.004, "wood", 5)
	for i in 9:  # boxes of cartridges
		m.goods(["ammo_9mm", "ammo_44", "ammo_shells", "ammo_556"][i % 4], Vector3(0.12 + (i % 5) * 0.17, y + (0.0 if i < 5 else 0.075), z - 0.16 + (i / 5) * 0.02), 90.0 + m.rng.randf_range(-9, 9), 1.0)
	for i in 16:
		m.col = Color(0.78, 0.58, 0.24)
		m.push(Vector3(m.rng.randf_range(0.1, 0.62), y + 0.006, z + m.rng.randf_range(0.02, 0.2)), m.rng.randf_range(0, 360), 90)
		m.turned(Vector3.ZERO, [[0.0055, 0.0], [0.0055, 0.022], [0.004, 0.03], [0.0, 0.034]], "shiny", 6)
		m.pop()
	P.till(m, Vector3(1.2, y, z + 0.12), 168.0)
	P.ammo_tin(m, Vector3(1.26, y, z - 0.18), 6.0, "CAL .44")


static func _wall(m: P.M) -> void:
	var z := D - 0.06
	for i in 3:  # three sheets of pegboard
		m.tint(Color(0.92, 0.8, 0.62), 0.06)
		m.bx(Vector3(-1.15 + i * 1.15, 1.42, z), Vector3(1.13, 1.42, 0.02), "wood", 0, 0, m.rng.randf_range(-0.5, 0.5))
	m.col = Color(0.2, 0.15, 0.1)
	for i in 21:
		for k in 8:
			m.push(Vector3(-1.6 + i * 0.16, 0.82 + k * 0.17, z - 0.0105), 0, -90)
			m.turned(Vector3.ZERO, [[0.006, 0.0], [0.0, 0.0004]], "ink", 5)
			m.pop()
	var hung := [["shotgun_pump", -0.55, 1.95], ["rifle_hunting", 0.72, 1.92], ["smg_9mm", -1.02, 1.62], ["shotgun_pump", 0.35, 1.6], ["rifle_ar", 1.18, 1.52], ["pistol_9mm", -0.42, 1.34], ["revolver_44", -0.86, 1.3], ["pistol_9mm", -1.32, 1.28]]
	for g: Array in hung:
		if ResourceLoader.exists("res://assets/weapons/real/%s.glb" % g[0]):
			m.gun(g[0], Vector3(g[1], g[2], z - 0.06), 90.0)
		m.tint(P.GREY)
		for dx: float in [-0.12, 0.05]:
			m.pipe(Vector3(g[1] + dx, float(g[2]) - 0.02, z), Vector3(g[1] + dx, float(g[2]) - 0.02, z - 0.09), 0.004, "steel", 4)
		m.tint(Color(0.92, 0.88, 0.75))
		m.bx(Vector3(float(g[1]) + 0.1, float(g[2]) - 0.15, z - 0.014), Vector3(0.09, 0.05, 0.002), "paper", 0, 0, m.rng.randf_range(-9, 9))
	m.col = Color(0.75, 0.12, 0.08)
	m.words("TOUCH = BUY", "marker", 0.09, Vector3(0.75, 1.24, z - 0.012), 180, 0, 3)
	m.solid(Vector3(0, 1.1, z), Vector3(3.5, 2.2, 0.1))
	# shelf under it with tins and crates
	m.tint(P.WOOD * 0.8)
	m.bx(Vector3(0, 0.62, z - 0.2), Vector3(3.3, 0.04, 0.36), "wood")
	for x: float in [-1.6, -0.5, 0.55, 1.6]:
		m.tint(P.OLD_WOOD)
		m.bx(Vector3(x, 0.3, z - 0.2), Vector3(0.05, 0.6, 0.32), "wood")
	for i in 7:
		if i != 3:
			P.ammo_tin(m, Vector3(-1.45 + i * 0.42, 0.64, z - 0.2), m.rng.randf_range(-12, 12), ["9 MM", "12 GA", ".308", "", "5.56", ".44", "MISC"][i], [P.OLIVE, P.OLIVE * 1.2, Color(0.38, 0.33, 0.22)][i % 3])
	P.crate(m, Vector3(-1.1, 0, z - 0.21), Vector3(0.62, 0.34, 0.32), 3, P.WOOD, "1000 RDS")
	P.crate(m, Vector3(0.05, 0, z - 0.21), Vector3(0.62, 0.34, 0.32), -2, P.OLD_WOOD, "FRAGILE-ISH")
	P.crate(m, Vector3(1.1, 0, z - 0.21), Vector3(0.62, 0.34, 0.32), 4, Color(0.42, 0.44, 0.3), "SHELLS")


static func _around(m: P.M) -> void:
	# sandbags at the front left corner, three rows
	for r in 3:
		for i in 4 - r:
			P.sandbag(m, Vector3(-W - 0.35 + i * 0.05 + r * 0.02, r * 0.14, -D - 0.15 + i * 0.44 + r * 0.22), 90.0, 0.48)
	m.solid(Vector3(-W - 0.3, 0.24, -0.95), Vector3(0.34, 0.48, 1.8))
	# a paper target on a stake
	m.push(Vector3(W + 0.55, 0, -D + 0.1), -24)
	m.tint(P.OLD_WOOD)
	m.bar(Vector3(0, -0.3, 0.02), Vector3(0, 1.75, 0.02), 0.045, "wood")
	m.tint(Color(0.7, 0.55, 0.36))
	m.bx(Vector3(0, 1.3, -0.01), Vector3(0.56, 0.82, 0.008), "paper", 0, 0, 1.5)
	m.tint(Color(0.9, 0.87, 0.78))
	m.bx(Vector3(0, 1.3, -0.016), Vector3(0.5, 0.74, 0.002), "paper", 0, 0, 1.5)
	m.push(Vector3(0, 1.33, -0.0185), 0, -90)
	for k in 4:
		m.col = Color(0.1, 0.1, 0.1) if k % 2 == 0 else Color(0.9, 0.87, 0.78)
		m.turned(Vector3(0, k * 0.0006, 0), [[0.2 - k * 0.05, 0.0], [0.0, 0.0002]], "ink", 28)
	m.col = Color(0.95, 0.93, 0.9)
	for i in 7:
		var a := i * 2.4
		m.turned(Vector3(cos(a) * 0.035 * (1 + i % 3), 0.003, sin(a) * 0.03 * (1 + i % 2)), [[0.0085, 0.0], [0.0, 0.0003]], "ink", 7)
	m.pop()
	m.col = Color(0.6, 0.1, 0.08)
	m.words("RAIDER (typical)", "marker", 0.04, Vector3(0, 0.98, -0.019), 180, 0, 1.5)
	m.solid(Vector3(0, 0.85, 0.02), Vector3(0.12, 1.7, 0.1))
	m.pop()
	# drum with rolled paper and an umbrella of cleaning rods; stool
	P.crate(m, Vector3(W + 0.12, 0, 0.45), Vector3(0.46, 0.4, 0.46), 12, P.WOOD, "SCRAP BRASS")
	m.solid(Vector3(W + 0.12, 0.2, 0.45), Vector3(0.5, 0.4, 0.5), 12)
	for i in 40:
		m.col = Color(0.75, 0.56, 0.24)
		m.push(Vector3(W + 0.12 + m.rng.randf_range(-0.17, 0.17), 0.36 + m.rng.randf_range(0, 0.03), 0.45 + m.rng.randf_range(-0.17, 0.17)), m.rng.randf_range(0, 360), m.rng.randf_range(40, 110))
		m.turned(Vector3.ZERO, [[0.0065, 0.0], [0.006, 0.035], [0.0, 0.035]], "shiny", 6)
		m.pop()
	m.prop("metal_stool_01", Vector3(-0.85, 0, 0.35), 30.0)
	m.tint(Color(0.3, 0.27, 0.22))
	m.bx(Vector3(0, 0.01, -0.05), Vector3(2.2, 0.014, 0.9), "rubber", 1)
