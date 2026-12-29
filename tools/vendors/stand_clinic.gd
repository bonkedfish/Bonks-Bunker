# Hot Beans & Bandages (D-222, Mai, Kenwood Elementary): a cream and teal canopy, a school lunch table with a soup kettle on a camp stove, steel
# shelves of tins and medicine, water jugs, a folding cot behind a sheet, crayon posters. Tool time only. Depends on: StandMesh, StandParts.
extends RefCounted

const P := preload("res://tools/vendors/stand_parts.gd")
const TEAL := Color(0.16, 0.42, 0.42)
const WHITE := Color(0.87, 0.86, 0.79)
const ROSE := Color(0.74, 0.24, 0.2)


static func build(m: P.M) -> void:
	P.canopy(m, 1.7, 1.5, 2.2, 2.85, func(side: int, u: float, v: float) -> Color:
		var c := WHITE if side % 2 == 0 else TEAL
		if v > 0.86:
			c = TEAL if side % 2 == 0 else WHITE
		if side == 0 and u > 0.12 and u < 0.27 and v > 0.45 and v < 0.7:
			c = Color(0.62, 0.55, 0.4)
		return P.soiled(c, u, v, side * 1.9, 0.24),
		func(side: int, u: float, v: float) -> Color: return P.soiled(TEAL if int(floor(u * 9.0)) % 2 == 0 else WHITE, u, v, side + 3.0, 0.3), false)
	_table(m)
	_shelves(m)
	_ward(m)
	_front(m)


static func _table(m: P.M) -> void:
	var z := -1.0
	# lunch table: moulded top, steel edge, tube legs with crossbars
	m.tint(Color(0.55, 0.62, 0.62))
	m.bx(Vector3(0, 0.775, z), Vector3(2.7, 0.035, 0.72), "plastic")
	m.tint(P.GREY)
	for e: Array in [[Vector3(0, 0.775, z - 0.365), Vector3(2.72, 0.045, 0.012)], [Vector3(0, 0.775, z + 0.365), Vector3(2.72, 0.045, 0.012)], [Vector3(-1.355, 0.775, z), Vector3(0.012, 0.045, 0.74)], [Vector3(1.355, 0.775, z), Vector3(0.012, 0.045, 0.74)]]:
		m.bx(e[0], e[1], "steel")
	for x: float in [-1.1, 1.1]:
		m.tint(Color(0.45, 0.46, 0.47))
		m.tube(PackedVector3Array([Vector3(x, 0.75, z - 0.3), Vector3(x, 0.02, z - 0.34), Vector3(x, 0.02, z + 0.34), Vector3(x, 0.75, z + 0.3)]), 0.016, "metal", 7)
		m.pipe(Vector3(x, 0.4, z - 0.32), Vector3(x, 0.4, z + 0.32), 0.012, "metal", 6)
	m.pipe(Vector3(-1.1, 0.4, z), Vector3(1.1, 0.4, z), 0.012, "metal", 6)
	m.solid(Vector3(0, 0.4, z), Vector3(2.72, 0.8, 0.74))
	# bed sheet banner on the table's front
	var sheet := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 2.05 + 0.02 * sin(v * 3.0), 0.76 - v * 0.6 - 0.02 * absf(sin(u * PI * 4.0)), z - 0.385 - 0.02 * v - 0.014 * sin(u * 24.0) * v)
	m.cloth(sheet, 44, 6, "cloth", func(u: float, v: float) -> Color: return P.soiled(WHITE, u, v, 8.0, 0.4))
	m.col = Color(0.55, 0.12, 0.1)
	m.words("HOT BEANS", "lilita", 0.17, Vector3(-0.04, 0.6, z - 0.42), 180, 0, 1)
	m.col = Color(0.1, 0.34, 0.34)
	m.words("& BANDAGES", "lilita", 0.13, Vector3(0.05, 0.38, z - 0.425), 180, 0, -1)
	var y := 0.793
	# camp stove with the kettle
	m.push(Vector3(-0.95, y, z))
	m.tint(Color(0.2, 0.36, 0.28))
	m.box(Vector3(-0.25, 0, -0.17), Vector3(0.25, 0.09, 0.17), "metal")
	m.push(Vector3(0, 0.09, 0.17), 0, 12)
	m.box(Vector3(-0.25, 0, 0), Vector3(0.25, 0.24, 0.012), "metal")
	m.pop()
	m.tint(P.DARK)
	for a in 4:
		m.bx(Vector3(-0.06, 0.1, 0), Vector3(0.3, 0.012, 0.012), "steel", a * 45.0)
	m.tint(Color(0.48, 0.5, 0.52))
	m.turned(Vector3(-0.06, 0.108, 0), [[0.0, 0.0], [0.15, 0.0], [0.165, 0.02], [0.168, 0.2], [0.176, 0.205], [0.176, 0.212], [0.16, 0.212], [0.158, 0.16]], "steel", 22)
	m.col = Color(0.42, 0.17, 0.08)
	m.turned(Vector3(-0.06, 0.108, 0), [[0.158, 0.165], [0.0, 0.17]], "shiny", 20)
	for i in 26:
		var r := sqrt(m.rng.randf()) * 0.135
		var a := m.rng.randf() * TAU
		m.col = Color(0.56, 0.26, 0.13).lerp(Color(0.35, 0.13, 0.07), m.rng.randf())
		m.soft(Vector3(-0.06 + cos(a) * r, 0.279, sin(a) * r), Vector3(0.026, 0.014, 0.017), 0.0065, "shiny", a * 60.0, 0, 0, 1)
	m.tint(P.GREY)
	m.pipe(Vector3(-0.02, 0.27, 0.03), Vector3(0.2, 0.46, 0.13), 0.006, "steel", 5)
	for x: float in [-0.235, 0.115]:
		m.tint(P.DARK)
		m.bx(Vector3(x, 0.27, 0), Vector3(0.03, 0.014, 0.09), "plastic")
	m.pop()
	# bowls and spoons
	for i in 5:
		m.tint([Color(0.72, 0.3, 0.18), Color(0.8, 0.66, 0.2), TEAL * 1.4][i % 3])
		m.turned(Vector3(-0.5, y + i * 0.018, z + 0.14), [[0.0, 0.0], [0.04, 0.0], [0.075, 0.045], [0.07, 0.045], [0.0, 0.012]], "plastic", 16)
	P.jar(m, Vector3(-0.52, y, z - 0.18), 0.045, 0.12, P.GREY, P.GREY, 0.1)
	for i in 6:
		m.tint(P.GREY)
		m.pipe(Vector3(-0.52 + m.rng.randf_range(-0.02, 0.02), y + 0.02, z - 0.18), Vector3(-0.52 + m.rng.randf_range(-0.05, 0.05), y + 0.2, z - 0.18 + m.rng.randf_range(-0.04, 0.04)), 0.0035, "steel", 4)
	# tins, bandages, pills, water
	for i in 7:
		m.goods("canned_beans", Vector3(-0.22 + (i % 4) * 0.085 + (0.04 if i > 3 else 0.0), y + (0.0 if i < 4 else 0.115), z - 0.12), i * 50.0)
	for i in 6:
		m.goods("bandage", Vector3(0.28 + (i % 3) * 0.12, y + (i / 3) * 0.055, z - 0.12 + (i / 3) * 0.03), 20.0 + i * 25.0)
	for i in 4:
		m.goods("painkillers", Vector3(0.3 + i * 0.075, y, z + 0.1 + (i % 2) * 0.03), i * 40.0)
	for i in 4:
		m.goods("water_bottle", Vector3(0.76 + (i % 2) * 0.09, y, z - 0.14 + (i / 2) * 0.09), i * 30.0)
	P.till(m, Vector3(1.12, y, z + 0.08), 170.0)
	m.prop("pp_first_aid", Vector3(1.12, y, z - 0.18), 175.0, 1.25)


static func _shelves(m: P.M) -> void:
	P.rack(m, Vector3(-0.95, 0, 1.12), Vector3(1.25, 1.85, 0.4), [0.12, 0.6, 1.08, 1.56], 0.0, Color(0.6, 0.62, 0.6))
	for i in 26:
		var lv: float = [0.12, 0.6, 1.08, 1.56][i % 4]
		var id: String = ["canned_beans", "water_bottle", "painkillers", "bandage", "toilet_paper", "canned_beans", "evans_jerky"][m.rng.randi() % 7]
		m.goods(id, Vector3(-1.48 + (i / 4) * 0.17 + m.rng.randf_range(-0.02, 0.02), lv, 1.05 + m.rng.randf_range(-0.05, 0.09)), m.rng.randf_range(0, 360))
	for i in 3:
		m.tint([Color(0.75, 0.66, 0.45), Color(0.82, 0.8, 0.74), Color(0.6, 0.48, 0.32)][i])
		m.bx(Vector3(-1.35 + i * 0.42, 1.68, 1.12), Vector3(0.34, 0.24, 0.3), "paper", m.rng.randf_range(-8, 8))
	m.col = Color(0.55, 0.15, 0.12)
	m.words("LOST TEETH", "marker", 0.05, Vector3(-0.93, 1.68, 0.96))
	# big water jugs
	for i in 3:
		var at := Vector3(-1.45 + i * 0.38, 0, 0.55)
		if i == 1:
			continue
		m.col = Color(0.4, 0.6, 0.72)
		m.turned(at, [[0.0, 0.0], [0.125, 0.0], [0.135, 0.02], [0.13, 0.14], [0.137, 0.16], [0.13, 0.18], [0.137, 0.32], [0.05, 0.42], [0.03, 0.44], [0.03, 0.48], [0.0, 0.485]], "shiny", 16)
	m.solid(Vector3(-1.07, 0.24, 0.55), Vector3(1.0, 0.48, 0.3))


static func _ward(m: P.M) -> void:
	# a cot with a wool blanket, half behind a sheet
	m.push(Vector3(1.02, 0, 0.72), 90.0)
	m.tint(Color(0.6, 0.6, 0.58))
	for x: float in [-0.62, 0.0, 0.62]:
		m.bar(Vector3(x - 0.1, -0.02, -0.3), Vector3(x + 0.1, 0.4, 0.3), 0.024, "metal")
		m.bar(Vector3(x + 0.1, -0.02, -0.3), Vector3(x - 0.1, 0.4, 0.3), 0.024, "metal")
	for z: float in [-0.32, 0.32]:
		m.tint(P.OLD_WOOD)
		m.pipe(Vector3(-0.74, 0.41, z), Vector3(0.74, 0.41, z), 0.02, "wood")
	m.cloth(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.46, 0.42 - 0.05 * sin(PI * v) * sin(PI * u), (v - 0.5) * 0.66), 14, 8, "cloth", func(u: float, v: float) -> Color: return P.soiled(P.OLIVE * 1.2, u, v, 2.0, 0.1))
	m.cloth(func(u: float, v: float) -> Vector3: return Vector3(-0.1 + u * 0.86, 0.425 - 0.045 * sin(PI * v) + 0.012 * sin(u * 19.0 + v * 7.0) - 0.22 * smoothstep(0.82, 1.0, v), (v - 0.5) * 0.76), 18, 14, "velvet", func(u: float, v: float) -> Color: return P.soiled(Color(0.5, 0.18, 0.15) if int(v * 14.0) % 5 != 0 else Color(0.75, 0.68, 0.5), u, v, 5.0, 0.1))
	m.tint(WHITE)
	m.soft(Vector3(-0.54, 0.46, 0), Vector3(0.3, 0.11, 0.48), 0.05, "velvet", 0, 0, 6)
	m.solid(Vector3(0, 0.24, 0), Vector3(1.5, 0.48, 0.68))
	m.pop()
	# the sheet on its line
	m.tint(P.CREAM)
	m.pipe(Vector3(0.1, 2.0, 1.44), Vector3(1.66, 2.0, 1.44), 0.004, "rubber", 4)
	m.cloth(func(u: float, v: float) -> Vector3: return Vector3(0.2 + u * 1.4, 2.0 - v * (1.55 + 0.03 * sin(u * 11.0)), 1.43 + 0.045 * sin(u * 26.0) * (0.35 + 0.65 * v)), 40, 10, "cloth", func(u: float, v: float) -> Color: return P.soiled(Color(0.83, 0.84, 0.8), u, v, 6.0, 0.35))
	# crayon drawings pinned to it, by the children she still has
	for i in 4:
		var at := Vector3(0.42 + i * 0.33, 1.52 + (i % 2) * 0.12, 1.37)
		m.tint(Color(0.94, 0.92, 0.84))
		m.bx(at, Vector3(0.24, 0.18, 0.002), "paper", 0, 0, [-5.0, 3.0, -2.0, 6.0][i])
		m.col = [Color(0.85, 0.25, 0.15), Color(0.15, 0.4, 0.7), Color(0.2, 0.55, 0.25), Color(0.75, 0.5, 0.1)][i]
		m.words([":)", "ME", "MOM", "Z >:("][i], "marker", 0.06, at + Vector3(0, 0, -0.003), 180, 0, [8.0, -6.0, 3.0, -4.0][i])
	m.prop("metal_stool_02", Vector3(0.28, 0, 0.55), 0.0)


static func _front(m: P.M) -> void:
	P.plank_sign(m, Vector3(0, 2.36, -1.6), 2.3, 0.4, Color(0.82, 0.79, 0.68), "  THE NURSE IS IN", "lilita", 0.16, Color(0.12, 0.36, 0.36), "", 0.0, 6.0, 0.7)
	m.push(Vector3(1.0, 2.36, -1.628), 0, 6, 0.7)  # a heart with a plaster on it
	for q: Array in [[-0.045, 0.02, 45.0], [0.045, 0.02, -45.0]]:
		m.tint(ROSE, 0.0)
		m.soft(Vector3(q[0], q[1], 0), Vector3(0.12, 0.19, 0.02), 0.009, "plastic", 0, 0, q[2], 2)
	m.tint(Color(0.86, 0.68, 0.5))
	m.soft(Vector3(0, 0.02, -0.014), Vector3(0.2, 0.05, 0.008), 0.004, "plastic", 0, 0, 24, 1)
	m.pop()
	P.chalkboard(m, Vector3(-2.15, 0, -1.35), 14.0, "RULES", ["1. Wash hands", "2. No biting", "3. No, really", "4. Finish your", "   beans", "", "*bitten? tell me"], 0.62, 0.98)
	P.cooler(m, Vector3(2.12, 0, -0.75), -78.0, Color(0.8, 0.8, 0.76))
	m.push(Vector3(2.12, 0, -0.75), -78.0)
	m.col = ROSE
	m.words("NOT LUNCH", "stencil", 0.08, Vector3(0, 0.2, -0.223))
	m.pop()
	# child sized chairs waiting in a row
	for i in 2:
		m.push(Vector3(1.55 + i * 0.42, 0, -1.95 - i * 0.05), 170.0 + i * 16.0)
		m.tint([Color(0.72, 0.4, 0.12), Color(0.18, 0.38, 0.55)][i])
		m.soft(Vector3(0, 0.33, 0), Vector3(0.31, 0.03, 0.3), 0.014, "plastic", 0, 0, 0, 1)
		m.soft(Vector3(0, 0.52, 0.15), Vector3(0.31, 0.2, 0.03), 0.014, "plastic", 0, -10, 0, 1)
		m.tint(P.GREY)
		for x: float in [-0.13, 0.13]:
			m.tube(PackedVector3Array([Vector3(x, 0.0, -0.15), Vector3(x, 0.32, -0.12), Vector3(x, 0.32, 0.13), Vector3(x, 0.58, 0.17)]), 0.009, "steel", 5)
			m.pipe(Vector3(x, 0.32, 0.1), Vector3(x * 1.1, 0.0, 0.18), 0.009, "steel", 5)
		m.solid(Vector3(0, 0.3, 0), Vector3(0.32, 0.6, 0.34))
		m.pop()
	for x: float in [-1.0, 1.0]:
		m.lights(Vector3(x * 1.62, 1.92, -1.42), Vector3(x * 1.62, 1.92, 1.42), 0.08, 5)
	m.lights(Vector3(-1.62, 1.92, -1.42), Vector3(1.62, 1.92, -1.42), 0.1, 7)
	m.lamp(Vector3(0, 1.98, -0.35))
	P.lantern(m, Vector3(-1.2, 0.793, -1.22), Color(0.2, 0.36, 0.36))
	m.tint(Color(0.3, 0.42, 0.4))
	m.bx(Vector3(-0.1, 0.012, -0.1), Vector3(1.9, 0.014, 0.8), "rug", -1)
