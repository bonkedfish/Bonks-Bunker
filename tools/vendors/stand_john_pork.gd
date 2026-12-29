# John Pork's Disc-Side Concessions (D-222, D-082): a worn red and white pop-up canopy at the first tee, a counter with a hot dog roller, two
# coolers (one open), a barrel smoker, crates of bottles, a patched tarp behind, chalkboard, string lights off a car battery, a plywood pig on
# the roof. Keeps the places of the old tent: records board right (its text is VendorCamp's), Meepo dock left (-2.75, -0.5), John at the origin.
# Tool time only. Depends on: StandMesh, StandParts.
extends RefCounted

const P := preload("res://tools/vendors/stand_parts.gd")
const RED := Color(0.72, 0.13, 0.1)
const WHITE := Color(0.88, 0.85, 0.77)
const PINK := Color(0.86, 0.55, 0.52)
const H := 1.6
const EAVE := 2.15
const BOARD := Vector2(2.3, 1.7)


static func build(m: P.M) -> void:
	P.canopy(m, H, H, EAVE, 2.85, _roof, _valance)
	_counter(m)
	_behind(m)
	_smoker(m, Vector3(2.35, 0, 0.95))
	_board(m)
	_bin(m, Vector3(2.0, 0, -2.2))
	_pig(m)
	P.chalkboard(m, Vector3(-2.0, 0, -2.1), 8.0, "TODAY", ["COLD BEER (warm)", "SELTZERS - SHOTS", "WATER", "HOT DOGS - CORN DOGS", "PORK RINDS", "*PARTY FAVORS", "", "SCRAP or CAPS", "*cheap!"], 0.72, 1.1)
	for i in 4:  # lights round the eaves
		var c := [Vector3(-H, 0, -H), Vector3(H, 0, -H), Vector3(H, 0, H), Vector3(-H, 0, H)]
		var y := Vector3(0, EAVE - 0.3, 0)
		m.lights(c[i] * 0.97 + y, c[(i + 1) % 4] * 0.97 + y, 0.09, 6)
	m.lamp(Vector3(0, EAVE - 0.25, -0.3))
	_battery(m, Vector3(-1.32, 0, 1.2))


static func _roof(side: int, u: float, v: float) -> Color:
	# stripes that run from the peak to the eave, sun-bleached toward the top; a patch of tape and blue tarp on the right panel
	var c := RED if int(floor(u * 9.0)) % 2 == 0 else WHITE
	c = c.lerp(Color(0.86, 0.74, 0.66), 0.22 * (1.0 - v) + (0.1 if side == 2 else 0.0))
	if side == 1 and u > 0.32 and u < 0.56 and v > 0.5 and v < 0.76:
		c = Color(0.2, 0.33, 0.5)
	return P.soiled(c, u, v, side * 2.3, 0.3)


static func _valance(side: int, u: float, v: float) -> Color:
	return P.soiled(RED if int(floor(u * 9.0)) % 2 == 0 else WHITE, u, v, side + 7.0, 0.34)


static func _counter(m: P.M) -> void:
	var gingham := func(u: float, v: float) -> Color:
		var a := int(floor(u * 32.0)) % 2 == 0
		var b := int(floor(v * 14.0)) % 2 == 0
		return P.soiled(PINK.darkened(0.12) if a and b else (PINK.lerp(WHITE, 0.45) if a or b else WHITE), u, v, 1.0, 0.45)
	P.table_cloth(m, Vector3(0, 0, -1.0), Vector3(2.6, 0.77, 0.7), gingham)
	# painted board hung on the cloth
	P.plank_sign(m, Vector3(0.05, 0.4, -1.47), 1.5, 0.3, Color(0.8, 0.72, 0.55), "DISC-SIDE CONCESSIONS", "bebas", 0.12, Color(0.5, 0.08, 0.07), "", 0.0, 6.0, -1.6)
	_roller(m, Vector3(-0.78, 0.775, -1.0))
	# sauces
	for i in 3:
		m.tint([Color(0.7, 0.08, 0.05), Color(0.9, 0.68, 0.08), Color(0.35, 0.18, 0.1)][i])
		m.turned(Vector3(-0.3 + i * 0.075, 0.777, -1.18 + i * 0.03), [[0.0, 0.0], [0.028, 0.0], [0.029, 0.1], [0.02, 0.125], [0.012, 0.13], [0.004, 0.175], [0.0, 0.176]], "plastic", 10)
	# paper boats with dogs, ready to go
	for i in 2:
		m.goods("gas_station_hot_dog", Vector3(-0.27 + i * 0.2, 0.778, -0.86), 80.0 + i * 14.0)
	m.goods("corn_dog", Vector3(0.02, 0.78, -0.92), 20.0)
	# a pyramid of cans, rinds, a jar of eggs
	var cans := ["beer_platte_light", "beer_sandhills_lager", "beer_crane_ipa", "seltzer_mango", "seltzer_lime", "beer_buffalo_stout"]
	for i in 6:
		m.goods(cans[i], Vector3(0.24 + (i % 3) * 0.082 + (0.0 if i < 3 else 0.0), 0.777, -1.2 + (0.0 if i < 3 else 0.09)), i * 40.0)
	for i in 2:
		m.goods(cans[i + 3], Vector3(0.28 + i * 0.082, 0.899, -1.16), i * 70.0)
	P.jar(m, Vector3(0.58, 0.777, -1.08), 0.075, 0.24, Color(0.82, 0.72, 0.5), RED, 0.75)
	for i in 6:
		m.col = Color(0.93, 0.88, 0.76)
		m.soft(Vector3(0.58 + sin(i * 2.1) * 0.035, 0.81 + (i / 3) * 0.06, -1.08 + cos(i * 2.1) * 0.035), Vector3(0.045, 0.058, 0.045), 0.022, "shiny", 0, 0, 0, 2)
	for i in 3:
		m.goods("pork_rinds", Vector3(0.74 + i * 0.1, 0.778, -1.16 + i * 0.02), 90.0 + i * 8.0, 1.0)
	P.till(m, Vector3(1.05, 0.777, -0.88), 172.0)
	m.tint(Color(0.9, 0.88, 0.8))  # price cards
	for i in 3:
		var at := Vector3([-0.78, 0.33, 0.85][i], 0.83, -1.3)
		m.bx(at, Vector3(0.15, 0.09, 0.003), "paper", 0.0, -14.0, m.rng.randf_range(-3, 3))
		m.col = Color(0.12, 0.1, 0.1)
		m.words(["DOGS", "COLD-ISH", "RINDS"][i], "marker", 0.03, at + Vector3(0, 0, -0.004), 180.0, -14.0)
		m.tint(Color(0.9, 0.88, 0.8))
	# bags of rinds on a strip from the lattice
	m.tint(P.GREY)
	m.pipe(Vector3(1.28, 1.98, -1.42), Vector3(1.28, 1.2, -1.42), 0.003, "steel", 4)
	for i in 4:
		m.hang("pork_rinds", Vector3(1.28 + (0.02 if i % 2 else -0.02), 1.26 + i * 0.21, -1.435), 1.0, m.rng.randf_range(-6, 6))


# The roller: steel box, seven bars, sausages that have been turning since before the war, a glass guard.
static func _roller(m: P.M, at: Vector3) -> void:
	m.push(at)
	m.tint(Color(0.72, 0.72, 0.72))
	m.box(Vector3(-0.31, 0.015, -0.2), Vector3(0.31, 0.115, 0.2), "steel")
	m.tint(P.DARK)
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.16, 0.16]:
			m.box(Vector3(x - 0.02, 0, z - 0.02), Vector3(x + 0.02, 0.016, z + 0.02), "rubber")
	m.box(Vector3(-0.29, 0.03, -0.206), Vector3(0.29, 0.1, -0.199), "plastic")
	for i in 3:
		m.tint([RED, Color(0.85, 0.85, 0.8), Color(0.85, 0.85, 0.8)][i])
		m.push(Vector3(0.24 - i * 0.07, 0.065, -0.206), 0.0, -90.0)
		m.turned(Vector3.ZERO, [[0.0, 0.02], [0.018, 0.018], [0.021, 0.0]], "plastic", 10)
		m.pop()
	m.tint(Color(0.8, 0.8, 0.8))
	for x: float in [-0.3, 0.3]:
		m.box(Vector3(x - 0.008, 0.11, -0.19), Vector3(x + 0.008, 0.17, 0.19), "steel")
	for i in 7:
		var z := -0.165 + i * 0.055
		m.tint(Color(0.8, 0.8, 0.8))
		m.pipe(Vector3(-0.3, 0.135, z), Vector3(0.3, 0.135, z), 0.016, "steel", 9)
	for i in 6:
		for k in 3:
			if (i * 3 + k) in [4, 11, 12]:  # sold
				continue
			var z := -0.1375 + i * 0.055
			var x := -0.19 + k * 0.19
			m.col = [Color(0.5, 0.2, 0.12), Color(0.42, 0.16, 0.09), Color(0.33, 0.12, 0.07)][(i + k) % 3]
			m.push(Vector3(x, 0.166, z), 0.0, 0.0, -90.0)
			m.turned(Vector3(0, -0.075, 0), [[0.0, 0.0], [0.01, 0.003], [0.0145, 0.014], [0.0148, 0.136], [0.01, 0.147], [0.0, 0.15]], "shiny", 9)
			m.pop()
	m.col = Color.WHITE
	m.bx(Vector3(0, 0.27, -0.19), Vector3(0.6, 0.22, 0.005), "clear", 0, 18)
	m.tint(P.GREY)
	for x: float in [-0.3, 0.3]:
		m.bar(Vector3(x, 0.15, -0.2), Vector3(x, 0.38, -0.145), 0.012, "steel")
	m.pop()


static func _behind(m: P.M) -> void:
	P.cooler(m, Vector3(-1.05, 0, 0.55), 7.0, Color(0.16, 0.34, 0.55), 0.0)
	P.cooler(m, Vector3(1.05, 0, 0.55), -8.0, Color(0.66, 0.16, 0.12), 82.0)
	for i in 10:  # bottles and cans in the open one
		m.goods(["beer_platte_light", "water_bottle", "seltzer_black_cherry", "beer_sandhills_lager"][i % 4], Vector3(0.8 + (i % 5) * 0.12, 0.33, 0.47 + (i / 5) * 0.16), i * 37.0, 1.0)
	m.col = Color(0.95, 0.95, 0.9)
	m.push(Vector3(-1.05, 0, 0.55), 7.0)
	m.words("JOHN'S", "marker", 0.07, Vector3(-0.12, 0.2, -0.223), 180.0, 0.0, 4.0)
	m.pop()
	# crates of bottles, one on the other
	P.crate(m, Vector3(-0.42, 0, 1.2), Vector3(0.5, 0.26, 0.36), 4.0, P.WOOD, "THIS SIDE UP")
	P.bottles(m, Vector3(-0.6, 0.05, 1.12), 5, 0.09)
	P.bottles(m, Vector3(-0.6, 0.05, 1.26), 5, 0.09)
	P.crate(m, Vector3(0.2, 0, 1.24), Vector3(0.5, 0.26, 0.36), -6.0, P.OLD_WOOD)
	P.crate(m, Vector3(0.18, 0.27, 1.23), Vector3(0.5, 0.26, 0.36), 5.0, P.WOOD, "RINDS")
	for i in 4:
		m.goods("pork_rinds", Vector3(0.02 + i * 0.11, 0.38, 1.22), 90.0 + i * 9.0, 1.0, -70.0)
	m.solid(Vector3(-0.1, 0.3, 1.22), Vector3(1.2, 0.6, 0.42))
	# tarp across the back, laced to the frame, patched
	var tarp := func(u: float, v: float) -> Vector3:
		var pull := 0.03 * absf(sin(u * PI * 5.0))
		return Vector3((u - 0.5) * 2.0 * (H - 0.05), lerpf(EAVE - 0.14 - pull * (1.0 - v) * 1.6, 0.16 + 0.05 * sin(u * 7.0), v), H - 0.02 + 0.05 * sin(u * 9.0 + v * 2.0) * v + 0.03 * sin(v * 8.0 + u * 14.0))
	m.cloth(tarp, 30, 14, "cloth", func(u: float, v: float) -> Color:
		var c := Color(0.27, 0.36, 0.4)
		if u > 0.62 and u < 0.8 and v > 0.3 and v < 0.55:
			c = Color(0.5, 0.42, 0.28)
		if u < 0.14 and v > 0.8:
			c = Color(0.55, 0.55, 0.56)
		return P.soiled(c, u, v, 4.4, 0.45))
	for i in 11:
		var x := lerpf(-H + 0.05, H - 0.05, i / 10.0)
		m.tint(P.CREAM)
		m.tube(PackedVector3Array([Vector3(x, EAVE - 0.2, H - 0.03), Vector3(x + 0.03, EAVE - 0.1, H + 0.02), Vector3(x + 0.05, EAVE - 0.17, H - 0.01)]), 0.004, "rubber", 4)
	m.solid(Vector3(0, 1.0, H), Vector3(3.1, 2.0, 0.08))
	# his stool, a mat of cardboard and carpet
	m.prop("metal_stool_02", Vector3(0.62, 0, 0.12), 20.0)
	m.tint(Color(0.36, 0.24, 0.2))
	m.bx(Vector3(0, 0.012, -0.15), Vector3(1.7, 0.016, 0.85), "rug", 2.0)
	m.tint(Color(0.55, 0.42, 0.28))
	m.bx(Vector3(-0.2, 0.024, -0.05), Vector3(0.8, 0.006, 0.5), "paper", 14.0)
	# paper towels and a fly swatter on the left post
	m.tint(WHITE)
	m.push(Vector3(-1.5, 1.35, -1.5), 0, 0, 90)
	m.turned(Vector3(0, -0.13, 0), [[0.018, 0.0], [0.058, 0.0], [0.058, 0.24], [0.018, 0.24]], "paper", 14)
	m.pop()


# A smoker made of an oil drum on its side, with a chimney and a fire box.
static func _smoker(m: P.M, at: Vector3) -> void:
	m.push(at, -52.0)
	var black := Color(0.15, 0.14, 0.135)
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.24, 0.24]:
			m.tint(P.GREY * 0.7)
			m.bar(Vector3(x, -0.05, z * 1.15), Vector3(x * 0.92, 0.66, z * 0.7), 0.028, "metal")
	m.push(Vector3(0, 0.82, 0), 0, 0, 90)
	m.tint(black)
	m.turned(Vector3(0, -0.45, 0), [[0.0, 0.0], [0.285, 0.0], [0.29, 0.02], [0.29, 0.3], [0.296, 0.31], [0.29, 0.32], [0.29, 0.58], [0.296, 0.59], [0.29, 0.6], [0.29, 0.88], [0.285, 0.9], [0.0, 0.9]], "metal", 22)
	m.pop()
	m.tint(black * 1.3)
	m.box(Vector3(-0.42, 0.81, -0.3), Vector3(0.42, 0.835, -0.286), "metal")
	for x: float in [-0.2, 0.2]:
		m.box(Vector3(x - 0.01, 0.86, -0.34), Vector3(x + 0.01, 0.88, -0.27), "steel")
	m.tint(P.WOOD)
	m.pipe(Vector3(-0.24, 0.87, -0.34), Vector3(0.24, 0.87, -0.34), 0.015, "wood")
	m.tint(black)
	m.pipe(Vector3(0.3, 1.0, 0.06), Vector3(0.3, 1.62, 0.06), 0.045, "metal", 12)
	m.turned(Vector3(0.3, 1.64, 0.06), [[0.08, 0.0], [0.02, 0.04], [0.0, 0.042]], "metal", 12)
	m.box(Vector3(-0.72, 0.5, -0.17), Vector3(-0.42, 0.82, 0.17), "metal")
	m.tint(P.OLD_WOOD)
	m.box(Vector3(-0.45, 0.66, -0.56), Vector3(0.45, 0.69, -0.33), "wood")
	m.tint(P.GREY)
	m.pipe(Vector3(0.05, 0.7, -0.44), Vector3(0.4, 0.7, -0.42), 0.006, "steel", 5)
	m.goods("corn_dog", Vector3(-0.2, 0.695, -0.45), 60.0)
	for i in 5:  # split wood under it
		m.tint(P.WOOD * 0.8, 0.2)
		m.push(Vector3(-0.2 + (i % 3) * 0.13, 0.05 + (i / 3) * 0.095, 0.02), m.rng.randf_range(-8, 8), 90)
		m.turned(Vector3(0, -0.2, 0), [[0.0, 0.0], [0.05, 0.0], [0.052, 0.4], [0.0, 0.4]], "wood", 7)
		m.pop()
	m.solid(Vector3(-0.1, 0.55, -0.05), Vector3(1.25, 1.1, 0.72))
	m.pop()


# The records board: posts, dark board, a shingled little roof. The text is a Label3D of VendorCamp.
static func _board(m: P.M) -> void:
	var y := 0.55
	for x: float in [2.75 - BOARD.x * 0.5 + 0.02, 2.75 + BOARD.x * 0.5 - 0.02]:
		m.tint(P.OLD_WOOD)
		m.box(Vector3(x - 0.05, -0.35, -0.72), Vector3(x + 0.05, 2.5, -0.62), "wood")
	m.tint(Color(0.12, 0.22, 0.16), 0.02)
	m.box(Vector3(2.75 - BOARD.x * 0.5, y, -0.745), Vector3(2.75 + BOARD.x * 0.5, y + BOARD.y, -0.72), "board")
	for e: Array in [[y - 0.03, 0.07], [y + BOARD.y, 0.07]]:
		m.tint(P.WOOD)
		m.box(Vector3(2.75 - BOARD.x * 0.5 - 0.05, e[0], -0.775), Vector3(2.75 + BOARD.x * 0.5 + 0.05, float(e[0]) + float(e[1]), -0.715), "wood")
	for x: float in [2.75 - BOARD.x * 0.5 - 0.05, 2.75 + BOARD.x * 0.5 - 0.02]:
		m.tint(P.WOOD)
		m.box(Vector3(x, y, -0.77), Vector3(x + 0.07, y + BOARD.y, -0.716), "wood")
	for sg: float in [-1.0, 1.0]:  # roof
		m.tint(Color(0.35, 0.3, 0.27))
		m.bx(Vector3(2.75, 2.47, -0.67 + sg * 0.15), Vector3(BOARD.x + 0.36, 0.025, 0.36), "wood", 0, sg * 28.0)
	m.goods("disc_golden_ace", Vector3(2.75, 2.35, -0.76), 0, 0.9, 80.0)
	m.solid(Vector3(2.75, 1.25, -0.7), Vector3(BOARD.x + 0.1, 2.5, 0.16))


# An old oil drum full of what people leave.
static func _bin(m: P.M, at: Vector3) -> void:
	m.tint(Color(0.24, 0.33, 0.27))
	m.turned(at, [[0.27, 0.0], [0.275, 0.02], [0.27, 0.04], [0.27, 0.27], [0.279, 0.285], [0.27, 0.3], [0.27, 0.56], [0.279, 0.575], [0.27, 0.59], [0.27, 0.84], [0.279, 0.85], [0.27, 0.86], [0.25, 0.85], [0.25, 0.7]], "metal", 22)
	m.tint(Color(0.12, 0.12, 0.13))
	m.turned(at, [[0.285, 0.78], [0.288, 0.865], [0.245, 0.87], [0.2, 0.74], [0.0, 0.72]], "plastic", 16)
	for i in 9:
		var a := i * 2.4
		var p := at + Vector3(cos(a) * 0.12, 0.74 + (i % 3) * 0.03, sin(a) * 0.12)
		if i % 3 == 0:
			m.goods(["beer_platte_light", "seltzer_mango", "beer_warm_tallboy"][i / 3], p, a * 57.0, 1.0, 70.0, 20.0)
		else:
			m.tint([WHITE, Color(0.6, 0.45, 0.3)][i % 2])
			m.soft(p, Vector3(0.13, 0.1, 0.12), 0.045, "paper", a * 40.0, 30.0, 15.0, 1)
	m.col = Color(0.86, 0.83, 0.75)
	m.words("PUTTERS\nONLY", "stencil", 0.05, at + Vector3(0, 0.44, -0.276), 180, 0, 0, 0.17)
	m.solid(at + Vector3(0, 0.44, 0), Vector3(0.52, 0.88, 0.52))


# The sign over the front: planks with his name, and a plywood pig that looks over it.
static func _pig(m: P.M) -> void:
	P.plank_sign(m, Vector3(0, EAVE + 0.04, -H - 0.1), 1.9, 0.38, Color(0.5, 0.11, 0.08), "John Pork's", "lobster", 0.22, Color(0.96, 0.9, 0.76), "", 0.0, 7.0)
	for x: float in [-0.7, 0.7]:
		m.tint(P.OLD_WOOD)
		m.bar(Vector3(x, EAVE - 0.12, -H - 0.05), Vector3(x, EAVE + 0.36, -H - 0.03), 0.03, "wood")
	m.push(Vector3(0.7, EAVE + 0.45, -H - 0.07), 0.0, 5.0, -5.0)
	var skin := Color(0.88, 0.58, 0.55)
	m.push(Vector3.ZERO, 0, -90)
	m.tint(skin, 0.0)
	m.turned(Vector3(0, -0.012, 0), [[0.0, 0.0], [0.25, 0.0], [0.25, 0.024], [0.0, 0.024]], "painted", 26)  # head
	m.tint(skin * 0.86, 0.0)
	m.push(Vector3(0, 0.03, 0.05))
	m.turned(Vector3.ZERO, [[0.105, -0.01], [0.105, 0.02], [0.0, 0.02]], "painted", 18)  # snout
	m.col = Color(0.35, 0.12, 0.12)
	for x: float in [-0.038, 0.038]:
		m.turned(Vector3(x, 0.02, 0), [[0.018, 0.0], [0.018, 0.003], [0.0, 0.003]], "ink", 10)
	m.pop()
	m.col = Color(0.08, 0.07, 0.07)
	for x: float in [-0.095, 0.095]:
		m.turned(Vector3(x, 0.012, -0.075), [[0.024, 0.0], [0.024, 0.004], [0.0, 0.004]], "ink", 12)
	m.col = Color(0.95, 0.93, 0.88)
	for x: float in [-0.088, 0.102]:
		m.turned(Vector3(x, 0.016, -0.083), [[0.008, 0.0], [0.008, 0.002], [0.0, 0.002]], "ink", 8)
	m.pop()
	for sg: float in [-1.0, 1.0]:  # ears
		m.tint(skin * 0.9, 0.0)
		m.bx(Vector3(sg * 0.17, 0.22, 0.0), Vector3(0.14, 0.14, 0.02), "painted", 0, 0, 45.0 + sg * 12.0)
	m.pop()


# A car battery that runs the lights.
static func _battery(m: P.M, at: Vector3) -> void:
	m.goods("car_battery", at, 20.0, 1.0)
	m.tint(P.DARK)
	m.tube(PackedVector3Array([at + Vector3(0.05, 0.2, 0), at + Vector3(-0.1, 0.4, 0.15), Vector3(-H + 0.02, 0.8, H - 0.04), Vector3(-H + 0.02, EAVE - 0.3, H - 0.05)]), 0.006, "rubber", 5)
