# Whitlock & Nobody (D-222, Lamar, Kearney High): what was left of the drama club. A stage curtain on a pipe frame, a pinstriped awning, a cutting
# table with a sewing machine, a rail of jackets, two dress forms in armor, a trunk, bolts of cloth, a cracked mirror. Tool time only.
# Depends on: StandMesh, StandParts.
extends RefCounted

const P := preload("res://tools/vendors/stand_parts.gd")
const W := 1.75
const D := 1.4
const WINE := Color(0.42, 0.07, 0.1)
const GOLD := Color(0.72, 0.54, 0.22)
const IVORY := Color(0.84, 0.78, 0.65)


static func build(m: P.M) -> void:
	_stage(m)
	_table(m)
	_rail(m)
	_form(m, Vector3(-2.1, 0, -1.35), 16.0, 0)
	_form(m, Vector3(1.3, 0, 0.85), -20.0, 1)
	_trunk(m)


static func _stage(m: P.M) -> void:
	for x: float in [-W, W]:
		for z: float in [-D, D]:
			m.tint(P.DARK * 1.4)
			m.pipe(Vector3(x, -0.3, z), Vector3(x, 2.55 if z < 0.0 else 2.6, z), 0.03, "metal", 10)
			m.turned(Vector3(x, 0, z), [[0.17, 0.0], [0.17, 0.02], [0.05, 0.045], [0.035, 0.12]], "metal", 16)
			m.tint(GOLD)
			m.turned(Vector3(x, 2.55, z), [[0.03, 0.0], [0.055, 0.04], [0.045, 0.08], [0.012, 0.11], [0.0, 0.13]], "metal", 12)
			m.solid(Vector3(x, 1.25, z), Vector3(0.12, 2.5, 0.12))
	for z: float in [-D, D]:
		m.tint(P.DARK * 1.4)
		m.pipe(Vector3(-W, 2.5, z), Vector3(W, 2.5, z), 0.022, "metal", 8)
	for x: float in [-W, W]:
		m.pipe(Vector3(x, 2.5, -D), Vector3(x, 2.5, D), 0.022, "metal", 8)
	# canopy: pinstriped, sagging like a bedspread
	m.cloth(func(u: float, v: float) -> Vector3:
		var sag := 0.17 * sin(PI * u) * sin(PI * v)
		return Vector3((u - 0.5) * 2.0 * (W + 0.06), 2.56 - sag + 0.01 * sin(u * 40.0) * sin(PI * v), lerpf(-D - 0.05, D + 0.05, v)), 35, 12, "cloth",
		func(u: float, v: float) -> Color: return P.soiled(IVORY if int(floor(u * 35.0)) % 5 != 0 else Color(0.25, 0.26, 0.34), u, v, 1.2, 0.05))
	for i in 2:  # front and sides of the awning, scalloped with a gold hem
		m.cloth(func(u: float, v: float) -> Vector3:
			var drop := 0.3 - 0.07 * absf(sin(u * PI * 7.0))
			return Vector3((u - 0.5) * 2.0 * (W + 0.06), 2.56 - v * drop, (-1.0 if i == 0 else 1.0) * (D + 0.05 + 0.03 * v + 0.012 * sin(u * 50.0) * v)), 70, 5, "velvet",
			func(u: float, v: float) -> Color: return P.soiled(GOLD if v > 0.8 else WINE, u, v, i * 4.0, 0.1))
	for sx: float in [-1.0, 1.0]:
		m.cloth(func(u: float, v: float) -> Vector3:
			var drop := 0.3 - 0.07 * absf(sin(u * PI * 6.0))
			return Vector3(sx * (W + 0.06 + 0.03 * v), 2.56 - v * drop, (u - 0.5) * 2.0 * (D + 0.05)), 48, 5, "velvet", func(u: float, v: float) -> Color: return P.soiled(GOLD if v > 0.8 else WINE, u, v, sx, 0.1))
	# the stage curtain behind, drawn open on the left
	for part: Array in [[-W + 0.04, -0.62, 11.0, 0.13], [-0.1, W - 0.04, 13.0, 0.055]]:
		m.cloth(func(u: float, v: float) -> Vector3:
			var gather := 1.0 - 0.28 * sin(PI * clampf((v - 0.35) * 1.4, 0.0, 1.0)) * (1.0 if part[3] > 0.1 else 0.0)
			var x := lerpf(part[0], part[1], u)
			x = lerpf(part[0], x, gather)
			return Vector3(x, 2.48 - v * 2.42, D - 0.05 + float(part[3]) * 0.55 * sin(u * TAU * float(part[2]) * 0.6) * (0.55 + 0.45 * v)), 80, 9, "velvet",
			func(u: float, v: float) -> Color: return P.soiled(GOLD if v > 0.965 else WINE.lerp(Color(0.5, 0.2, 0.16), 0.3 * v), u, v, float(part[2]), 0.2))
	m.tint(GOLD)
	m.tube(PackedVector3Array([Vector3(-W + 0.02, 1.25, D - 0.2), Vector3(-1.45, 1.12, D - 0.24), Vector3(-1.1, 1.22, D - 0.12)]), 0.016, "velvet", 6)
	m.solid(Vector3(0.75, 1.2, D), Vector3(2.0, 2.4, 0.12))
	m.solid(Vector3(-1.4, 1.2, D), Vector3(0.7, 2.4, 0.16))
	# sign: dark board, gold letters
	m.push(Vector3(0, 2.79, -D - 0.06), 0, 4)
	m.tint(Color(0.1, 0.13, 0.12), 0.0)
	m.box(Vector3(-1.3, -0.2, -0.012), Vector3(1.3, 0.2, 0.012), "painted")
	for y: float in [-0.2, 0.2]:
		m.tint(GOLD, 0.02)
		m.box(Vector3(-1.33, y - 0.02, -0.022), Vector3(1.33, y + 0.02, 0.016), "wood")
	for x: float in [-1.31, 1.31]:
		m.box(Vector3(x - 0.02, -0.2, -0.022), Vector3(x + 0.02, 0.2, 0.016), "wood")
	m.col = Color(0.86, 0.7, 0.34)
	m.words("Whitlock & Nobody", "playfair", 0.16, Vector3(0, 0.045, -0.0135))
	m.words("FINE TAILORING AND BALLISTICS", "oswald", 0.06, Vector3(0, -0.12, -0.0135))
	m.pop()
	m.lights(Vector3(-W, 2.24, -D + 0.04), Vector3(W, 2.24, -D + 0.04), 0.06, 9)
	m.lamp(Vector3(0, 2.15, -0.3))


static func _table(m: P.M) -> void:
	var z := -1.0
	m.tint(P.WOOD * 0.62)
	m.bx(Vector3(0, 0.86, z), Vector3(2.7, 0.045, 0.74), "wood")
	for x: float in [-1.2, 1.2]:
		for q: float in [-0.29, 0.29]:
			m.tint(P.WOOD * 0.55)
			m.turned(Vector3(x, -0.1, z + q), [[0.03, 0.0], [0.045, 0.16], [0.028, 0.2], [0.045, 0.3], [0.05, 0.6], [0.03, 0.66], [0.05, 0.72], [0.05, 0.94]], "wood", 10)
	m.tint(P.WOOD * 0.55)
	m.bx(Vector3(0, 0.79, z - 0.31), Vector3(2.45, 0.1, 0.025), "wood")
	m.solid(Vector3(0, 0.44, z), Vector3(2.7, 0.88, 0.74))
	# half of the front is a length of tweed thrown over it
	m.cloth(func(u: float, v: float) -> Vector3:
		var k := clampf(v * 2.2, 0.0, 1.0)
		return Vector3(-0.95 + u * 1.05 + 0.05 * v, 0.886 if v < 0.45 else 0.884 - (v - 0.45) * 1.25, z + 0.24 - k * 0.63 - (0.02 + 0.018 * sin(u * 26.0)) * smoothstep(0.45, 0.7, v)), 30, 20, "velvet",
		func(u: float, v: float) -> Color:
			var a := int(u * 12.0) % 3 == 0
			var b := int(v * 18.0) % 3 == 0
			return P.soiled(Color(0.33, 0.37, 0.3) if a == b else Color(0.46, 0.42, 0.32), u, v, 3.0, 0.1))
	var y := 0.884
	m.prop("pp_sewing_machine", Vector3(0.42, y, z + 0.06), 172.0, 1.0, 32.0)
	# scissors, chalk, pins, spools
	for i in 9:
		m.tint([WINE, Color(0.2, 0.35, 0.55), GOLD, Color(0.25, 0.45, 0.3), IVORY][i % 5])
		m.turned(Vector3(0.72 + (i % 5) * 0.055, y, z - 0.2 + (i / 5) * 0.06), [[0.018, 0.0], [0.018, 0.004], [0.0135, 0.006], [0.0145, 0.02], [0.0135, 0.036], [0.018, 0.038], [0.018, 0.043], [0.0, 0.043]], "velvet", 10)
	m.tint(P.GREY)
	for sg: float in [-1.0, 1.0]:
		m.bx(Vector3(-0.1, y + 0.012, z - 0.1), Vector3(0.24, 0.006, 0.018), "steel", 25.0 + sg * 9.0)
		m.ring(Vector3(-0.21 - sg * 0.004, y + 0.01, z - 0.05 - sg * 0.035), 0.024, 0.005, "rubber", 12)
	m.tint(Color(0.86, 0.72, 0.2))
	m.tube(PackedVector3Array([Vector3(-0.5, y + 0.012, z + 0.2), Vector3(-0.3, y + 0.013, z + 0.1), Vector3(-0.05, y + 0.004, z + 0.22), Vector3(0.12, y + 0.004, z + 0.1), Vector3(0.1, y + 0.004, z - 0.25), Vector3(0.14, y - 0.02, z - 0.38), Vector3(0.13, y - 0.36, z - 0.385)]), 0.006, "rubber", 4)
	m.goods("helmet_hockey", Vector3(-0.72, y + 0.01, z - 0.1), 185.0, 1.0)
	m.goods("helmet_moto", Vector3(-1.1, y, z - 0.02), 200.0, 1.0)
	m.goods("legs_jeans", Vector3(-0.42, y + 0.014, z - 0.02), 95.0)
	P.till(m, Vector3(1.12, y, z + 0.1), 170.0)
	m.col = IVORY
	m.words("we also do\nbullet holes", "marker", 0.055, Vector3(-0.44, 0.52, z - 0.425), 180, 0, 3)


# A jacket on a hanger (sleeves, collar), facing -x or +x on the rail.
static func _jacket(m: P.M, at: Vector3, c: Color, mat: String, yaw: float, long := 0.72) -> void:
	m.push(at, yaw)
	m.tint(P.GREY)
	m.tube(PackedVector3Array([Vector3(0, 0.02, 0), Vector3(0.02, 0.05, 0), Vector3(0, 0.07, 0), Vector3(-0.02, 0.05, 0)]), 0.003, "steel", 4)
	m.tint(P.WOOD)
	m.bar(Vector3(-0.2, -0.05, 0), Vector3(0, 0.01, 0), 0.016, "wood")
	m.bar(Vector3(0.2, -0.05, 0), Vector3(0, 0.01, 0), 0.016, "wood")
	for sg: float in [-1.0, 1.0]:
		m.cloth(func(u: float, v: float) -> Vector3:
			var w := lerpf(0.21, 0.24, v) + 0.02 * smoothstep(0.7, 1.0, v)
			var thick := 0.062 * sin(PI * clampf(u, 0.02, 0.98)) + 0.012
			var y := -0.045 - 0.06 * pow(absf(u - 0.5) * 2.0, 1.4) * (1.0 - v) - v * long
			return Vector3((u - 0.5) * 2.0 * w, y, sg * (thick + 0.01 * sin(u * 21.0 + sg) * v)), 14, 8, mat,
			func(u: float, v: float) -> Color: return P.soiled(c.darkened(0.55) if sg < 0.0 and absf(u - 0.5) < 0.036 else c, u, v, at.x * 9.0, 0.12))
		m.tint(c)
		m.tube(PackedVector3Array([Vector3(sg * 0.19, -0.1, 0), Vector3(sg * 0.255, -0.3, 0.01), Vector3(sg * 0.262, -0.5, -0.015), Vector3(sg * 0.25, -0.64, -0.03)]), 0.05, mat, 8)
	m.tint(c * 0.8)
	m.ring(Vector3(0, -0.035, 0), 0.066, 0.02, mat, 14, Basis(Vector3.RIGHT, 0.25))
	m.pop()


static func _rail(m: P.M) -> void:
	m.push(Vector3(-1.05, 0, 0.62), 8.0)
	for x: float in [-0.62, 0.62]:
		m.tint(P.GREY)
		m.pipe(Vector3(x, 0.08, 0), Vector3(x, 1.62, 0), 0.014, "steel", 8)
		m.pipe(Vector3(x, 0.08, -0.24), Vector3(x, 0.08, 0.24), 0.014, "steel", 8)
		for z: float in [-0.22, 0.22]:
			m.tint(P.DARK)
			m.push(Vector3(x, 0.035, z), 0, 0, 90)
			m.turned(Vector3(0, -0.012, 0), [[0.0, 0.0], [0.035, 0.0], [0.035, 0.024], [0.0, 0.024]], "rubber", 12)
			m.pop()
	m.pipe(Vector3(-0.62, 1.62, 0), Vector3(0.62, 1.62, 0), 0.014, "steel", 8)
	var cols := [[Color(0.3, 0.18, 0.1), "leather"], [Color(0.16, 0.17, 0.2), "velvet"], [Color(0.6, 0.12, 0.1), "velvet"], [Color(0.36, 0.38, 0.27), "velvet"], [Color(0.12, 0.1, 0.1), "leather"], [Color(0.75, 0.68, 0.52), "velvet"], [Color(0.2, 0.28, 0.42), "velvet"]]
	for i in 7:
		_jacket(m, Vector3(-0.5 + i * 0.165, 1.565, 0), cols[i][0], cols[i][1], 90.0 + m.rng.randf_range(-9, 9), 0.62 + 0.16 * (i % 3))
	m.solid(Vector3(0, 0.8, 0), Vector3(1.35, 1.6, 0.5))
	m.pop()


# A dress form on a turned stand. kind 0: police vest and riot helmet; 1: leather jacket and cape.
static func _form(m: P.M, at: Vector3, yaw: float, kind: int) -> void:
	m.push(at, yaw)
	m.tint(P.WOOD * 0.6)
	for i in 3:
		var a := TAU * i / 3.0
		m.tube(PackedVector3Array([Vector3(0, 0.2, 0), Vector3(sin(a) * 0.13, 0.13, cos(a) * 0.13), Vector3(sin(a) * 0.25, 0.012, cos(a) * 0.25)]), 0.016, "wood", 7)
	m.turned(Vector3(0, 0.14, 0), [[0.02, 0.0], [0.035, 0.05], [0.02, 0.09], [0.022, 0.6], [0.04, 0.66]], "wood", 10)
	var c := Color(0.72, 0.64, 0.5)
	var prof := [[0.0, 0.0], [0.13, 0.0], [0.17, 0.05], [0.172, 0.14], [0.14, 0.3], [0.15, 0.42], [0.18, 0.54], [0.175, 0.62], [0.09, 0.7], [0.055, 0.73], [0.052, 0.8], [0.0, 0.81]]
	m.push(Vector3(0, 0.78, 0))
	var keep := m.frame
	m.frame = m.frame * Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.66)), Vector3.ZERO)
	m.tint(c)
	m.turned(Vector3.ZERO, prof, "velvet", 22)
	if kind == 0:  # a plate carrier
		m.tint(Color(0.16, 0.18, 0.2))
		m.turned(Vector3.ZERO, [[0.158, 0.16], [0.163, 0.3], [0.176, 0.42], [0.2, 0.52], [0.19, 0.6]], "velvet", 22)
		m.frame = keep
		for sg: float in [-1.0, 1.0]:
			m.tint(Color(0.14, 0.16, 0.18))
			m.soft(Vector3(0, 0.38, sg * 0.125), Vector3(0.26, 0.34, 0.05), 0.018, "velvet", 0, 0, 0, 2)
			m.bx(Vector3(sg * 0.1, 0.62, 0), Vector3(0.06, 0.018, 0.25), "velvet")
		for i in 3:
			m.tint(Color(0.2, 0.22, 0.22))
			m.soft(Vector3(-0.085 + i * 0.085, 0.27, -0.165), Vector3(0.072, 0.12, 0.05), 0.012, "velvet", 0, 0, 0, 1)
		m.col = Color(0.86, 0.84, 0.76)
		m.words("PRETTY SURE\nIT'S FINE", "stencil", 0.026, Vector3(0, 0.45, -0.1515))
	else:
		m.tint(Color(0.26, 0.15, 0.09))
		m.turned(Vector3.ZERO, [[0.185, -0.08], [0.182, 0.1], [0.155, 0.3], [0.165, 0.42], [0.196, 0.54], [0.188, 0.62], [0.1, 0.705]], "leather", 22)
		m.frame = keep
		for sg: float in [-1.0, 1.0]:
			m.tint(Color(0.24, 0.14, 0.08))
			m.tube(PackedVector3Array([Vector3(sg * 0.16, 0.58, 0), Vector3(sg * 0.235, 0.42, 0), Vector3(sg * 0.25, 0.18, -0.03), Vector3(sg * 0.24, 0.02, -0.07)]), 0.05, "leather", 9)
		m.tint(GOLD)
		m.bx(Vector3(0, 0.3, -0.118), Vector3(0.012, 0.62, 0.006), "steel")
	m.pop()
	if kind == 0:
		m.goods("helmet_riot", Vector3(0, 1.48, 0), 180.0, 1.0)
	else:
		m.tint(P.WOOD)
		m.turned(Vector3(0, 1.58, 0), [[0.05, 0.0], [0.03, 0.03], [0.036, 0.06], [0.0, 0.1]], "wood", 10)
	m.solid(Vector3(0, 0.8, 0), Vector3(0.45, 1.6, 0.35))
	m.pop()


static func _trunk(m: P.M) -> void:
	# a steamer trunk full of cloth, bolts standing in a barrel, a mirror that tells you two things at once
	m.push(Vector3(2.25, 0, -0.55), -72.0)
	var c := Color(0.2, 0.24, 0.2)
	m.tint(c)
	m.box(Vector3(-0.45, 0.02, -0.26), Vector3(0.45, 0.42, 0.26), "painted")
	m.push(Vector3(0, 0.42, 0.26), 0, 78)
	m.box(Vector3(-0.45, 0, -0.52), Vector3(0.45, 0.16, 0), "painted")
	m.pop()
	for x: float in [-0.45, -0.16, 0.16, 0.45]:
		m.tint(P.WOOD * 0.8)
		m.box(Vector3(x - 0.02, 0.0, -0.275), Vector3(x + 0.02, 0.43, -0.258), "wood")
	for x: float in [-0.44, 0.44]:
		for y: float in [0.04, 0.4]:
			m.tint(GOLD)
			m.bx(Vector3(x, y, -0.265), Vector3(0.07, 0.06, 0.03), "steel")
	m.bx(Vector3(0, 0.38, -0.272), Vector3(0.09, 0.08, 0.016), "steel")
	for i in 6:
		m.tint([WINE, Color(0.25, 0.33, 0.5), IVORY, Color(0.3, 0.4, 0.28), GOLD, Color(0.35, 0.2, 0.4)][i])
		m.soft(Vector3(-0.3 + (i % 3) * 0.3, 0.42 + (i / 3) * 0.04, -0.1 + (i / 3) * 0.16), Vector3(0.32, 0.1, 0.22), 0.045, "velvet", m.rng.randf_range(-25, 25), 0, 0, 2)
	m.solid(Vector3(0, 0.3, 0.05), Vector3(0.95, 0.6, 0.6))
	m.pop()
	m.push(Vector3(1.5, 0, -0.35))
	m.tint(P.WOOD * 0.7)
	m.turned(Vector3.ZERO, [[0.16, 0.0], [0.2, 0.2], [0.2, 0.32], [0.165, 0.5], [0.15, 0.49], [0.15, 0.3]], "wood", 18)
	for y: float in [0.08, 0.42]:
		m.tint(P.GREY * 0.6)
		m.turned(Vector3(0, y, 0), [[0.183, 0.0], [0.187, 0.035]], "steel", 18)
	for i in 6:
		var a := i * 1.05
		m.tint([Color(0.25, 0.33, 0.5), GOLD, WINE, IVORY, Color(0.3, 0.4, 0.28), Color(0.55, 0.3, 0.2)][i])
		m.pipe(Vector3(cos(a) * 0.08, 0.1, sin(a) * 0.08), Vector3(cos(a) * 0.17, 0.85 + 0.12 * (i % 3), sin(a) * 0.17), 0.042, "velvet", 10)
	m.solid(Vector3(0, 0.45, 0), Vector3(0.42, 0.9, 0.42))
	m.pop()
	m.prop("ornate_mirror_01", Vector3(0.35, 1.25, D - 0.14), 180.0, 1.25, 32.0)
	m.prop("metal_stool_02", Vector3(0.55, 0, 0.1), 0.0)
	m.tint(Color(0.38, 0.12, 0.13))
	m.bx(Vector3(-0.05, 0.01, -0.05), Vector3(2.5, 0.014, 1.0), "rug", 1)
	m.tint(GOLD)
	for x: float in [-1.24, 1.14]:
		m.bx(Vector3(x, 0.013, -0.05), Vector3(0.05, 0.014, 1.0), "rug", 1)
