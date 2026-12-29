# The Cabinet of Reasonable Prices (D-222, Professor Quill, the university): a small round-topped show tent in plum and gold, a lecture desk under a
# fringed carpet, glass jars that glow, shelves of heads, busts, dolls and dead televisions, a mannequin at the door. Tool time only.
# Depends on: StandMesh, StandParts.
extends RefCounted

const P := preload("res://tools/vendors/stand_parts.gd")
const PLUM := Color(0.34, 0.13, 0.3)
const GOLD := Color(0.76, 0.56, 0.2)
const R := 1.75
const D := 1.45


static func build(m: P.M) -> void:
	_tent(m)
	_desk(m)
	_cabinet(m)
	_door(m)


static func _tent(m: P.M) -> void:
	var c := [Vector3(-R, 0, -D), Vector3(R, 0, -D), Vector3(R, 0, D), Vector3(-R, 0, D)]
	for i in 4:
		var p: Vector3 = c[i]
		for k in 9:  # barber poles
			m.tint(GOLD if k % 2 == 0 else PLUM, 0.03)
			m.pipe(p + Vector3(0, -0.3 + k * 0.3, 0), p + Vector3(0, k * 0.3, 0), 0.032, "painted", 10)
		m.tint(GOLD)
		m.turned(p + Vector3(0, 2.4, 0), [[0.032, 0.0], [0.06, 0.03], [0.065, 0.07], [0.03, 0.12], [0.012, 0.2], [0.0, 0.26]], "metal", 12)
		m.solid(p + Vector3(0, 1.2, 0), Vector3(0.1, 2.4, 0.1))
		var out := Vector3(signf(p.x), 0, signf(p.z))  # guy ropes and pegs
		m.tint(P.CREAM)
		m.pipe(p + Vector3(0, 2.3, 0), p + out * 0.62 + Vector3(0, 0.05, 0), 0.006, "rubber", 4)
		m.tint(P.WOOD)
		m.bar(p + out * 0.62 + Vector3(0, -0.1, 0), p + out * 0.66 + Vector3(0, 0.12, 0), 0.03, "wood")
	# the roof swings up to its peak like an onion, in stripes
	var top := Vector3(0, 3.45, 0)
	for i in 4:
		var a: Vector3 = c[i] + Vector3(0, 2.36, 0)
		var b: Vector3 = c[(i + 1) % 4] + Vector3(0, 2.36, 0)
		m.cloth(func(u: float, v: float) -> Vector3:
			var e := a.lerp(b, u)
			var y := lerpf(top.y, e.y, 1.0 - pow(1.0 - v, 2.1)) if v < 1.0 else e.y
			var p := Vector3(e.x * v, y, e.z * v)
			p.y -= 0.06 * sin(PI * u) * sin(PI * v)
			return p + Vector3(0, 0.007 * sin(u * 28.0) * v, 0), 24, 14, "cloth",
			func(u: float, v: float) -> Color: return P.soiled(PLUM if int(floor(u * 8.0)) % 2 == 0 else Color(0.8, 0.68, 0.42), u, v, i * 2.0, 0.12))
		m.cloth(func(u: float, v: float) -> Vector3:
			var e := a.lerp(b, u)
			var n := Vector3(e.x, 0, e.z).normalized()
			return e + Vector3(0, -v * (0.34 - 0.12 * absf(sin(u * PI * 8.0))), 0) + n * (0.02 + 0.02 * v + 0.012 * sin(u * 44.0) * v), 64, 5, "velvet",
			func(u: float, v: float) -> Color: return P.soiled(GOLD if v > 0.8 else (PLUM if int(floor(u * 8.0)) % 2 == 1 else Color(0.62, 0.42, 0.16)), u, v, i, 0.1))
		for k in 9:  # tassels
			var e := a.lerp(b, k / 8.0)
			var n := Vector3(e.x, 0, e.z).normalized()
			m.tint(GOLD)
			m.turned(e + n * 0.035 + Vector3(0, -0.45, 0), [[0.0, 0.0], [0.02, 0.0], [0.014, 0.05], [0.007, 0.06], [0.012, 0.075], [0.0, 0.1]], "velvet", 7)
	m.tint(GOLD)
	m.turned(top + Vector3(0, -0.05, 0), [[0.05, 0.0], [0.07, 0.06], [0.03, 0.12], [0.06, 0.17], [0.0, 0.26]], "metal", 14)
	# flag
	m.pipe(top + Vector3(0, 0.15, 0), top + Vector3(0, 0.75, 0), 0.01, "metal", 6)
	m.cloth(func(u: float, v: float) -> Vector3: return top + Vector3(u * 0.55, 0.73 - v * 0.26 * (1.0 - u * 0.75) - 0.06 * u + 0.035 * sin(u * 8.0), 0.05 * sin(u * 9.0)), 14, 3, "velvet", func(u: float, v: float) -> Color: return P.soiled(GOLD, u, v, 1.0, 0.1))
	# curtains tied back at the front, a back wall with stars
	for sx: float in [-1.0, 1.0]:
		m.cloth(func(u: float, v: float) -> Vector3:
			var tie := smoothstep(0.0, 0.5, v) * (1.0 - 0.45 * smoothstep(0.55, 1.0, v))
			var w := lerpf(0.72, 0.16, tie)
			return Vector3(sx * (R - 0.03 - u * w), 2.3 - v * 2.24, -D + 0.03 + 0.05 * sin(u * 30.0) * (0.4 + 0.6 * v)), 34, 14, "velvet",
			func(u: float, v: float) -> Color: return P.soiled(GOLD if u > 0.94 else PLUM, u, v, sx * 3.0, 0.2))
		m.tint(GOLD)
		m.ring(Vector3(sx * (R - 0.12), 1.2, -D + 0.03), 0.1, 0.018, "velvet", 14, Basis(), 6)
	m.cloth(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 2.0 * (R - 0.04), 2.34 - v * 2.28, D - 0.02 + 0.035 * sin(u * 42.0) * (0.3 + 0.7 * v)), 80, 8, "velvet",
		func(u: float, v: float) -> Color: return P.soiled(Color(0.14, 0.13, 0.27) if v < 0.95 else GOLD, u, v, 7.0, 0.2))
	for i in 26:
		m.col = Color(0.82, 0.7, 0.36)
		m.push(Vector3(m.rng.randf_range(-1.6, 1.6), m.rng.randf_range(1.0, 2.2), D - 0.066), 0, 0, m.rng.randf_range(0, 90))
		var s := m.rng.randf_range(0.012, 0.034)
		for q in 2:
			m.bx(Vector3(0, 0, -0.001 * q), Vector3(s * 2.4, s * 0.5, 0.001), "ink", 0, 0, q * 90.0)
		m.pop()
	m.solid(Vector3(0, 1.1, D), Vector3(2.0 * R, 2.2, 0.12))
	m.lights(Vector3(-R, 2.05, -D + 0.1), Vector3(R, 2.05, -D + 0.1), 0.13, 9)
	m.lights(Vector3(-R, 2.05, -D + 0.1), Vector3(-R, 2.05, D - 0.1), 0.1, 5)
	m.lights(Vector3(R, 2.05, -D + 0.1), Vector3(R, 2.05, D - 0.1), 0.1, 5)
	m.lamp(Vector3(0, 2.0, -0.3))
	P.plank_sign(m, Vector3(0, 2.26, -D - 0.13), 2.2, 0.4, Color(0.2, 0.1, 0.17), "The Cabinet", "rye", 0.17, Color(0.88, 0.7, 0.3), "OF REASONABLE PRICES", 0.0, 4.0)


static func _desk(m: P.M) -> void:
	var z := -1.0
	m.tint(P.WOOD * 0.55)
	m.bx(Vector3(0, 0.42, z), Vector3(2.45, 0.82, 0.6), "wood")
	m.bx(Vector3(0, 0.86, z), Vector3(2.6, 0.05, 0.74), "wood")
	m.solid(Vector3(0, 0.44, z), Vector3(2.6, 0.88, 0.74))
	# a carpet over it with a fringe, a medallion pattern of small knots
	m.cloth(func(u: float, v: float) -> Vector3:
		var k := clampf(v / 0.52, 0.0, 1.0)
		return Vector3((u - 0.5) * 2.0, 0.89 if v < 0.52 else 0.888 - (v - 0.52) * 1.36, z + 0.28 - 0.66 * k - (0.012 + 0.014 * sin(u * 23.0)) * smoothstep(0.52, 0.7, v)), 80, 44, "velvet",
		func(u: float, v: float) -> Color:
			var x := absf(u - 0.5) * 2.0
			var y := absf(v - 0.74) * 4.2
			var c := Color(0.45, 0.1, 0.09)
			if x > 0.9 or v > 0.95 or v < 0.04:
				c = Color(0.13, 0.16, 0.26) if int(u * 80.0 + v * 44.0) % 3 != 0 else GOLD
			elif absf(fposmod(x * 3.0 + y, 1.0) - 0.5) < 0.12:
				c = Color(0.72, 0.58, 0.36)
			elif absf(fposmod(x * 3.0 - y, 1.0) - 0.5) < 0.12:
				c = Color(0.16, 0.24, 0.3)
			return P.soiled(c, u, v, 2.0, 0.1))
	for i in 70:
		m.tint(P.CREAM)
		var x := -0.98 + i * 0.0284
		m.pipe(Vector3(x, 0.236, z - 0.4), Vector3(x + m.rng.randf_range(-0.008, 0.008), 0.18, z - 0.405), 0.003, "velvet", 3)
	var y := 0.896
	# jars of what he will not explain
	P.jar(m, Vector3(-1.14, y - 0.008, z - 0.12), 0.075, 0.25, Color(0.36, 0.85, 0.35), GOLD, 0.72, true)
	P.jar(m, Vector3(-0.96, y, z + 0.1), 0.06, 0.2, Color(0.72, 0.5, 0.2), P.GREY, 0.8)
	P.jar(m, Vector3(-0.83, y, z - 0.14), 0.05, 0.17, Color(0.45, 0.4, 0.9), GOLD, 0.66, true)
	m.goods("col_mannequin_head", Vector3(-0.5, y, z + 0.06), 180.0)
	m.goods("col_garden_gnome", Vector3(-0.22, y, z - 0.06), 180.0)
	m.goods("col_rubber_duck", Vector3(0.02, y, z - 0.16), 215.0)
	m.goods("col_trophy", Vector3(0.24, y, z + 0.08), 0.0)
	m.goods("col_model_car", Vector3(0.2, y, z - 0.16), 60.0)
	m.goods("col_flip_phone", Vector3(0.42, y, z - 0.12), 30.0)
	m.goods("magic_mushrooms", Vector3(0.58, y, z + 0.02), 0.0)
	for i in 3:
		m.goods("col_vhs", Vector3(0.7, y + i * 0.034, z - 0.14), 85.0 + i * 11.0)
	m.prop("brass_goblets", Vector3(0.95, y - 0.008, z + 0.1), 10.0, 0.8)
	P.till(m, Vector3(1.12, 0.885, z - 0.12), 165.0)
	for q: Array in [[-0.5, "NOT HAUNTED"], [0.2, "MAYBE HAUNTED"], [0.72, "OSCAR-WORTHY"]]:
		m.tint(Color(0.92, 0.87, 0.74))
		m.bx(Vector3(q[0], y + 0.035, z - 0.31), Vector3(0.2, 0.06, 0.003), "paper", 0, -18, m.rng.randf_range(-3, 3))
		m.col = Color(0.15, 0.1, 0.14)
		m.words(q[1], "typewriter", 0.022, Vector3(q[0], y + 0.035, z - 0.3135), 180, -18, 0, 0.17)


static func _cabinet(m: P.M) -> void:
	# dark shelves full of company
	var z := 1.12
	P.rack(m, Vector3(-0.7, 0, z), Vector3(1.75, 2.0, 0.42), [0.12, 0.66, 1.2, 1.72], 0.0, P.WOOD * 0.6, "wood")
	m.prop("marble_bust_01", Vector3(-1.3, 0.66, z), 180.0, 0.85)
	m.prop("Television_01", Vector3(-0.72, 0.66, z), 176.0, 0.8)
	m.prop("horse_statue_01", Vector3(-0.2, 0.66, z - 0.03), 150.0, 1.3)
	m.prop("brass_vase_01", Vector3(-1.38, 1.2, z), 0.0, 0.62)
	m.prop("lion_head", Vector3(-1.0, 1.21, z), 180.0, 0.85)
	m.prop("pp_record_player", Vector3(-0.55, 1.2, z - 0.05), 180.0, 1.6)
	m.prop("boombox", Vector3(-0.68, 0.12, z - 0.02), 182.0, 0.9)
	m.prop("bull_head", Vector3(0.62, 1.55, D - 0.14), 180.0, 1.35)
	var small := ["col_bowling_pin", "col_garden_gnome", "col_lunchbox", "col_plunger", "col_trophy", "col_rubber_duck", "col_mannequin_head", "col_bowling_pin", "col_garden_gnome"]
	for i in 9:
		m.goods(small[i], Vector3(-1.42 + i * 0.18, 1.72, z + m.rng.randf_range(-0.08, 0.05)), m.rng.randf_range(150, 210), 0.95)
	for i in 4:
		P.jar(m, Vector3(-0.28 + i * 0.12 - (0.02 if i > 2 else 0.0), 1.2, z - 0.06 + (i % 2) * 0.1), 0.045, 0.14 + 0.03 * (i % 2), [Color(0.9, 0.45, 0.2), Color(0.35, 0.8, 0.75), Color(0.6, 0.2, 0.2), Color(0.8, 0.75, 0.4)][i], GOLD if i % 2 else P.GREY, 0.7, i == 1)
	for i in 12:  # books
		m.tint([PLUM, Color(0.2, 0.28, 0.2), Color(0.42, 0.14, 0.1), Color(0.24, 0.2, 0.14)][i % 4])
		m.box(Vector3(-1.5 + i * 0.045, 0.12, z - 0.1), Vector3(-1.46 + i * 0.045, 0.12 + 0.2 + 0.05 * (i % 3), z + 0.1), "leather")
	m.prop("pp_safe", Vector3(0.72, 0, 0.98), 182.0, 0.72)
	m.solid(Vector3(0.72, 0.33, 0.98), Vector3(0.66, 0.66, 0.7))
	m.prop("Megaphone_01", Vector3(0.72, 0.65, 0.92), 200.0)


static func _door(m: P.M) -> void:
	# a shop dummy in a top hat holds the price list; a chess-board floor
	m.push(Vector3(-2.2, 0, -1.55), 18.0)
	var skin := Color(0.82, 0.7, 0.58)
	m.tint(P.DARK)
	m.turned(Vector3.ZERO, [[0.2, 0.0], [0.2, 0.025], [0.02, 0.035]], "metal", 18)
	m.tint(skin)
	for x: float in [-0.085, 0.085]:
		m.turned(Vector3(x, 0.03, 0), [[0.04, 0.0], [0.045, 0.1], [0.055, 0.34], [0.05, 0.44], [0.07, 0.7], [0.075, 0.82]], "plastic", 12)
	var keep := m.frame
	m.frame = m.frame * Transform3D(Basis().scaled(Vector3(1, 1, 0.68)), Vector3(0, 0.8, 0))
	m.turned(Vector3.ZERO, [[0.1, 0.0], [0.165, 0.05], [0.16, 0.12], [0.13, 0.26], [0.155, 0.42], [0.185, 0.54], [0.16, 0.61], [0.06, 0.66], [0.05, 0.74]], "plastic", 18)
	m.tint(Color(0.12, 0.11, 0.13))
	m.turned(Vector3.ZERO, [[0.19, 0.02], [0.172, 0.14], [0.142, 0.27], [0.167, 0.42], [0.197, 0.54], [0.17, 0.62], [0.09, 0.655]], "velvet", 18)
	m.frame = keep
	m.tint(skin)
	m.turned(Vector3(0, 1.52, 0), [[0.05, 0.0], [0.078, 0.05], [0.092, 0.12], [0.088, 0.19], [0.05, 0.25], [0.0, 0.262]], "plastic", 16)
	m.tint(Color(0.1, 0.09, 0.1))
	m.turned(Vector3(0, 1.7, 0), [[0.165, 0.0], [0.17, 0.012], [0.098, 0.018], [0.092, 0.05], [0.104, 0.23], [0.0, 0.232]], "velvet", 20)
	m.tint(GOLD)
	m.turned(Vector3(0, 1.722, 0), [[0.0975, 0.0], [0.096, 0.035]], "velvet", 20)
	for sg: float in [-1.0, 1.0]:
		m.tint(Color(0.12, 0.11, 0.13))
		m.tube(PackedVector3Array([Vector3(sg * 0.17, 1.38, 0), Vector3(sg * 0.25, 1.17, -0.03), Vector3(sg * 0.17, 1.08, -0.22)]), 0.042, "velvet", 9)
		m.tint(skin)
		m.soft(Vector3(sg * 0.155, 1.08, -0.25), Vector3(0.06, 0.05, 0.09), 0.02, "plastic", 0, 0, 0, 1)
	m.tint(P.WOOD * 0.7)
	m.bx(Vector3(0, 1.08, -0.3), Vector3(0.5, 0.6, 0.02), "wood", 0, -8)
	m.tint(Color(0.93, 0.89, 0.77))
	m.bx(Vector3(0, 1.08, -0.313), Vector3(0.45, 0.55, 0.002), "paper", 0, -8)
	m.col = Color(0.2, 0.08, 0.16)
	m.words("TODAY", "rye", 0.05, Vector3(0, 1.27, -0.342), 180, -8)
	m.words("one (1) legend\nassorted gnomes\nadvice: free\nsilence: 5 caps", "typewriter", 0.03, Vector3(0, 1.07, -0.3155), 180, -8, 0, 0.4)
	m.solid(Vector3(0, 0.9, 0), Vector3(0.45, 1.8, 0.4))
	m.pop()
	for x in 6:
		for z in 4:
			m.tint(Color(0.2, 0.12, 0.17) if (x + z) % 2 == 0 else Color(0.7, 0.62, 0.45))
			m.bx(Vector3(-1.25 + x * 0.5, 0.007, -0.6 + z * 0.5), Vector3(0.49, 0.012, 0.49), "rug", m.rng.randf_range(-0.6, 0.6))
	m.prop("GreenChair_01", Vector3(1.15, 0, 0.1), 215.0, 0.95)
	P.crate(m, Vector3(2.15, 0, -1.0), Vector3(0.62, 0.5, 0.5), -14.0, P.WOOD, "DO NOT")
	m.solid(Vector3(2.15, 0.25, -1.0), Vector3(0.7, 0.5, 0.55), -14)
	m.goods("col_traffic_cone", Vector3(2.12, 0.42, -0.98), 30.0)
