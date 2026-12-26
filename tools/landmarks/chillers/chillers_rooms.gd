# ChillersRooms - D-218: what the Chillers made of the student union. Lounge: a tent of bedsheets and tapestries hung between the columns over islands of dead
# sofas, the dining line, the wall of notices. Grow room: raised beds under chained lamps in the old ballroom. Throne room: Meekachu's hubcap sun.
# NPC and loot places are free. Depends on: LandmarkKit, WornTrim, WornFurniture, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const F := 0.05
const CLOTHS := ["tapestry", "tapestry_b", "sheet_teal", "sheet_cream", "couch_a"]


# A cloth hung by its corners (y at the corners, sagging in the middle), with a hem.
static func canopy(k: LandmarkKit, x0: float, z0: float, x1: float, z1: float, y: Array, sag: float, mat: String) -> void:
	var n := 10
	var g := []
	for i in n + 1:
		for j in n + 1:
			var u := float(i) / n
			var v := float(j) / n
			var h := lerpf(lerpf(y[0], y[1], u), lerpf(y[3], y[2], u), v)
			var edge := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
			var pull := 0.35 * sin(PI * u) * sin(PI * v)
			h -= sag * (0.55 * (sin(PI * u) + sin(PI * v)) * 0.5 + pull) + 0.05 * sin(u * 17.0 + v * 9.0) * edge * 2.0
			g.append(Vector3(lerpf(x0, x1, u), h, lerpf(z0, z1, v)))
	for i in n:
		for j in n:
			var a := i * (n + 1) + j
			var q := [g[a], g[a + 1], g[a + n + 2], g[a + n + 1]]
			var nn: Array = []
			for id: int in [a, a + 1, a + n + 2, a + n + 1]:
				var ii := id / (n + 1)
				var jj := id % (n + 1)
				var du: Vector3 = g[mini(ii + 1, n) * (n + 1) + jj] - g[maxi(ii - 1, 0) * (n + 1) + jj]
				var dv: Vector3 = g[ii * (n + 1) + mini(jj + 1, n)] - g[ii * (n + 1) + maxi(jj - 1, 0)]
				nn.append(dv.cross(du).normalized() * -1.0)
			Smooth.quad(k, q, nn, mat)


# Bulbs on a sagging wire.
static func string_lights(k: LandmarkKit, a: Vector3, b: Vector3, sag: float, n: int) -> void:
	var last := a
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		if i > 0:
			Smooth.tube(k, last, p, 0.006, "trim_dark", 3)
			Smooth.lathe(k, Transform3D(Basis(), p + Vector3(0, -0.075, 0)), [[0.0, -0.035], [0.026, -0.018], [0.032, 0.006], [0.018, 0.036], [0.014, 0.07], [0.0, 0.072]], "bulbs", 6)
		last = p


static func lounge(k: LandmarkKit, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var hz := float(b.half_z) - float(b.wall_m)
	# --- the tent: sheets between the columns
	var xs := [-20.0, -9.0, 4.0]
	var zs := [-11.5, 0.0, 12.5]
	var m := 0
	for i in 2:
		for j in 2:
			canopy(k, xs[i], zs[j], xs[i + 1], zs[j + 1], [4.05, 3.95, 4.1, 3.9], 0.85, CLOTHS[m % 4])
			m += 1
	canopy(k, 4.0, 0.0, 13.6, 12.5, [4.0, 4.1, 4.0, 4.05], 0.55, "couch_a")
	canopy(k, -25.7, -11.5, -20.0, 0.0, [4.0, 4.0, 4.05, 4.0], 0.45, "sheet_teal")
	for x: float in xs:
		string_lights(k, Vector3(x + 0.35, 3.75, -11.5), Vector3(x + 0.35, 3.75, 0.0), 0.28, 12)
		string_lights(k, Vector3(x + 0.35, 3.75, 0.0), Vector3(x + 0.35, 3.75, 12.5), 0.28, 12)
	string_lights(k, Vector3(-9, 3.7, -11.1), Vector3(4, 3.7, -11.1), 0.3, 13)
	string_lights(k, Vector3(-20, 3.7, 12.1), Vector3(-9, 3.7, 12.1), 0.3, 12)
	# --- three islands of sofas
	var mats := ["couch_a", "couch_b", "couch_c"]
	var isl := 0
	for c: Vector3 in [Vector3(-14, F, 4), Vector3(0, F, 8), Vector3(-6, F, -6)]:
		var rg := "rug" if isl % 2 == 0 else "rug_b"
		for q: Array in [[0.0, 0.0, 6.4, 4.4, 0.03], [0.9, 0.5, 3.2, 2.2, -0.25]]:   # rugs over rugs
			k._draw_box(Transform3D(Basis(Vector3.UP, q[4]), c + Vector3(q[0], 0.008 + 0.006 * float(q[0]), q[1])), Vector3(q[2], 0.012, q[3]), rg if float(q[0]) == 0.0 else ("rug_b" if rg == "rug" else "rug"), [])
		WornFurniture.table(k, Transform3D(Basis(Vector3.UP, 0.12 * (isl - 1)), c), Vector3(1.5, 0.42, 0.85), "wood", "trim_wood", "turned" if isl == 0 else "square")
		WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, PI + 0.05), c + Vector3(0, 0, 2.1)), 2.3, mats[isl], "trim_wood", 1.0)
		WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, -0.06), c + Vector3(0.1, 0, -2.1)), 2.1, mats[(isl + 1) % 3], "trim_wood", 0.4 * isl)
		WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.1), c + Vector3(2.75, 0, 0)), 0.98, mats[(isl + 2) % 3], "trim_wood")
		for i in 5:
			var a := rng.randf() * TAU
			WornFurniture.bottle(k, Transform3D(Basis(), c + Vector3(cos(a) * 0.5, 0.42, sin(a) * 0.25)), rng.randf_range(0.20, 0.29), ["glass_green", "glass_amber"][i % 2])
		WornFurniture.books(k, Transform3D(Basis(Vector3.UP, 0.5), c + Vector3(-0.55, 0.42, 0.2)), 3, 0.24, ["book", "tapestry_b"], rng)
		isl += 1
	# beanbags
	for i in 6:
		var p := Vector3(rng.randf_range(-22.0, 8.0), F, rng.randf_range(14.4, 17.6))
		_beanbag(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), ["beanbag", "couch_b", "sheet_teal"][i % 3])
	# fire barrel with a hood and flue up through the tent
	var fb := Vector3(-2, F, 0)
	WornFurniture.barrel(k, Transform3D(Basis(), fb), "rust", 0.33, 0.88, false)
	k.disc(fb + Vector3(0, 0.80, 0), 0.30, "fire", 12)
	Smooth.lathe(k, Transform3D(Basis(), fb + Vector3(0, 2.15, 0)), [[0.62, 0.0], [0.60, 0.04], [0.16, 0.42], [0.13, 0.5], [0.13, 2.3]], "duct", 14)
	for i in 3:
		Smooth.tube(k, fb + Vector3(cos(i * 2.1) * 0.55, 2.2, sin(i * 2.1) * 0.55), fb + Vector3(cos(i * 2.1) * 0.3, 4.4, sin(i * 2.1) * 0.3), 0.006, "steel", 4)
	for i in 5:
		WornFurniture.carton(k, Transform3D(Basis(Vector3.UP, i * 1.9), fb + Vector3(cos(i * 1.257 + 0.4) * 1.15, 0, sin(i * 1.257 + 0.4) * 1.15)), Vector3(0.36, 0.34, 0.36), "crate_milk")
	# --- north wall: the dining line under its menu boards, stools, trays; the bookstore corner
	WornFurniture.counter(k, Transform3D(Basis(Vector3.UP, 0.0), Vector3(-15, F, -17.9)), 18.0, 0.95, 1.0, "tile_teal", "steel", "steel", 1.2)
	for i in 3:
		k.box(Vector3(-19.5 + i * 4.6, 3.05, -17.95), Vector3(3.9, 0.85, 0.08), "menu_board", 0.0, false)
		for e: float in [-1.7, 1.7]:
			Smooth.tube(k, Vector3(-19.5 + i * 4.6 + e, 3.45, -17.95), Vector3(-19.5 + i * 4.6 + e, 4.5, -17.95), 0.008, "steel", 4)
	k.box(Vector3(-15, 1.42, -18.15), Vector3(9.0, 0.03, 0.42), "glass_shelf", 0.0, false)   # sneeze guard
	for i in 7:
		Smooth.tube(k, Vector3(-19.4 + i * 1.46, 1.0, -18.3), Vector3(-19.4 + i * 1.46, 1.44, -18.2), 0.012, "steel", 6)
	for i in 6:
		WornFurniture.stool(k, Transform3D(Basis(), Vector3(-22.4 + i * 2.9, F, -16.7)), "couch_a", "steel", 0.72)
	for i in 8:
		WornFurniture.bottle(k, Transform3D(Basis(), Vector3(-10.5 + i * 0.17, 1.0, -17.7 + 0.1 * (i % 2))), 0.26, ["glass_green", "glass_amber"][i % 2])
	WornFurniture.shelves(k, Transform3D(Basis(), Vector3(8.2, F, -20.2)), Vector3(2.4, 2.1, 0.42), 5, "wood", "wood", {"books": ["book", "tapestry_b", "sheet_teal", "couch_b", "couch_a"]}, 0.8, 5)
	WornFurniture.shelves(k, Transform3D(Basis(), Vector3(11.2, F, -20.2)), Vector3(2.4, 2.1, 0.42), 5, "wood", "wood", {"books": ["book", "tapestry_b", "sheet_teal", "couch_b", "couch_a"]}, 0.6, 9)
	WornFurniture.shelves(k, Transform3D(Basis(Vector3.UP, 0.12), Vector3(8.6, F, -15.2)), Vector3(3.0, 1.35, 0.7), 3, "wood", "wood", {"books": ["book", "tapestry_b", "sheet_teal", "couch_b"], "boxes": ["crate_milk"]}, 0.55, 14)
	WornFurniture.papers(k, Vector3(8.5, F, -17.5), 1.6, 22, "paper", 4)
	# --- south side: a stage of pallets, a notice wall, table football made of a door
	for i in 3:
		for j in 2:
			_pallet(k, Transform3D(Basis(), Vector3(9.2 + i * 1.22, F, 6.0 + j * 1.05)))
	k.box_xf(Transform3D(Basis(), Vector3(10.4, F + 0.07, 6.5)), Vector3(3.7, 0.14, 2.1), "", true)
	WornFurniture.chair(k, Transform3D(Basis(Vector3.UP, -2.0), Vector3(10.6, F + 0.14, 6.4)), "wood", "trim_wood", "ladder")
	for i in 2:   # speakers
		WornTrim.bx(k, Transform3D(Basis(Vector3.UP, -1.4), Vector3(12.6, F + 0.62, 4.6 + i * 3.6)), Vector3(0.62, 1.24, 0.5), "trim_dark", true)
		for y: float in [0.38, 0.92]:
			var sp := Transform3D(Basis(Vector3.UP, -1.4) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(12.6, F + y, 4.6 + i * 3.6) + Basis(Vector3.UP, -1.4) * Vector3(0, 0, 0.255))
			Smooth.lathe(k, sp, [[0.21, 0.0], [0.21, 0.015], [0.18, 0.02], [0.06, -0.05], [0.05, -0.02], [0.0, -0.01]], "steel", 16)
	k.box(Vector3(13.80, 1.9, -8.5), Vector3(0.05, 1.9, 6.4), "cork", 0.0, false)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(13.78, 1.9, -8.5 + s * 3.2), Vector3(0.09, 2.0, 0.09), "trim_wood", 0.0, false)
		k.box(Vector3(13.78, 1.9 + s * 0.98, -8.5), Vector3(0.09, 0.09, 6.5), "trim_wood", 0.0, false)
	for i in 34:
		k.box(Vector3(13.77, rng.randf_range(1.1, 2.7), rng.randf_range(-11.5, -5.5)), Vector3(0.006, rng.randf_range(0.2, 0.34), rng.randf_range(0.16, 0.26)), ["paper", "paper", "tapestry_b", "sheet_teal"][i % 4], 0.0, false)
	# tapestries on the walls and over windows
	for i in 5:
		var pts := PackedVector2Array([Vector2(-2.0, 0), Vector2(2.0, 0)])
		Smooth.sweep(k, Transform3D(Basis(Vector3.UP, 0.0), Vector3(-22.5 + i * 7.6, 1.0, hz - 0.12)), pts, [[0.02, 0.0], [0.0, 1.4], [0.0, 2.9]], CLOTHS[i % 4], 0.08, 0.42, 0.09)
	# ping-pong with a plank for a net, a quarter pipe of chipboard, a mattress fort
	WornFurniture.table(k, Transform3D(Basis(Vector3.UP, 0.12), Vector3(-15.5, F, 15.2)), Vector3(2.74, 0.76, 1.52), "door_paint", "steel", "steel")
	WornTrim.bx(k, Transform3D(Basis(Vector3.UP, 0.12), Vector3(-15.5, F + 0.85, 15.2)), Vector3(0.03, 0.16, 1.6), "wood")
	var qp := Transform3D(Basis(Vector3.UP, PI), Vector3(-23.2, F, 8.0))
	var last := Vector2(1.6, 0.0)
	for i in range(1, 9):
		var a := PI * 0.5 * i / 8.0 * 0.86
		var q := Vector2(1.6 - sin(a) * 1.7, (1.0 - cos(a)) * 1.7)
		for s: float in [-0.61, 0.61]:
			k.quad(qp * Vector3(last.x, last.y, s + 0.605), qp * Vector3(last.x, last.y, s - 0.605), qp * Vector3(q.x, q.y, s - 0.605), qp * Vector3(q.x, q.y, s + 0.605), "osb")
		for s: float in [-1.22, 1.22]:
			k.tri(qp * Vector3(-0.1, 0, s), qp * Vector3(last.x, last.y, s), qp * Vector3(q.x, q.y, s), "osb")
			k.tri(qp * Vector3(-0.1, 0, s), qp * Vector3(q.x, q.y, s), qp * Vector3(-0.1, q.y, s), "osb")
		last = q
	Smooth.tube(k, qp * Vector3(last.x, last.y, -1.22), qp * Vector3(last.x, last.y, 1.22), 0.025, "steel", 8)
	k.box_xf(qp * Transform3D(Basis(Vector3.BACK, -0.72), Vector3(0.62, 0.36, 0)), Vector3(2.2, 0.1, 2.44), "", true)
	k.box_xf(qp * Transform3D(Basis(), Vector3(0.0, 0.6, 0)), Vector3(0.3, 1.2, 2.44), "", true)
	for i in 3:
		Smooth.soft_box(k, Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(-7.0, F + 0.11 + i * 0.2, 18.9)), Vector3(1.9, 0.2, 0.95), 0.07, ["sheet_cream", "couch_b", "sheet_cream"][i])
	k.box_xf(Transform3D(Basis(), Vector3(-7.0, F + 0.3, 18.9)), Vector3(1.9, 0.6, 0.95), "", true)
	# planters by the south door, litter
	for x: float in [-3.6, 3.6]:
		_planter(k, Vector3(x, F, hz - 1.0), rng)
	WornFurniture.papers(k, Vector3(-3, F, 14), 8.0, 40, "paper", 8)
	WornFurniture.papers(k, Vector3(-14, F, -13.5), 6.0, 24, "paper", 9)
	WornFurniture.rubble(k, Vector3(-24.4, F, 9.0), 1.1, 26, 0.24, ["ceiling_lounge", "wall_lounge"], 3)
	for i in 14:
		var p := Vector3(rng.randf_range(-25.0, 13.0), F, rng.randf_range(12.0, 19.0))
		Smooth.lathe(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 0.034, 0)), [[0.0, 0.0], [0.033, 0.0], [0.033, 0.12], [0.0, 0.12]], ["steel", "couch_a"][i % 2], 8)


static func _beanbag(k: LandmarkKit, xf: Transform3D, mat: String) -> void:
	Smooth.lathe(k, xf, [[0.34, 0.0], [0.47, 0.05], [0.53, 0.15], [0.53, 0.27], [0.47, 0.40], [0.36, 0.50], [0.21, 0.58], [0.09, 0.62], [0.05, 0.68], [0.0, 0.69]], mat, 18)
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.25, 0)), Vector3(0.8, 0.5, 0.8), "", true)


static func _pallet(k: LandmarkKit, xf: Transform3D) -> void:
	for i in 7:
		k._draw_box(xf * Transform3D(Basis(), Vector3(-0.54 + i * 0.18, 0.13, 0)), Vector3(0.14, 0.02, 1.0), "wood", [])
	for z: float in [-0.45, 0.0, 0.45]:
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.06, z)), Vector3(1.2, 0.12, 0.09), "wood", [])


static func _planter(k: LandmarkKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, 0.1), p), Vector3(1.3, 0.55, 0.7), "wood")
	k.flowers(p + Vector3(0, 0.5, 0), 0.5, 12, [Color(0.25, 0.42, 0.18), Color(0.35, 0.5, 0.2)], rng, "plants", Vector2(0.5, 1.0))


static func grow_room(k: LandmarkKit, b: Dictionary, pal: Array, rng: RandomNumberGenerator) -> void:
	var cols: Array = []
	for c: Array in pal:
		cols.append(Color(c[0], c[1], c[2]))
	var x0 := float(b.grow_x) + 2.0
	var x1 := float(b.half_x) - 3.0
	var z := -17.0
	var row := 0
	while z <= 15.0:
		# a raised bed of boards on posts, heaped with soil
		k.box_xf(Transform3D(Basis(), Vector3((x0 + x1) * 0.5, 0.225, z + 0.7)), Vector3(x1 - x0, 0.45, 1.4), "", true)
		k.block(Vector3(x0 + 0.04, 0.30, z + 0.04), Vector3(x1 - 0.04, 0.44, z + 1.36), "soil", false)
		var n := 9
		for i in n:
			var bx0 := x0 + (x1 - x0) * i / n
			var bw := (x1 - x0) / n
			for y: float in [0.14, 0.34]:
				for e: float in [0.0, 1.4]:
					WornTrim.bx(k, Transform3D(Basis(), Vector3(bx0 + bw * 0.5, y, z + e)), Vector3(bw - 0.015, 0.185, 0.035), "wood")
			for e: float in [0.05, 1.35]:
				WornTrim.bx(k, Transform3D(Basis(), Vector3(bx0 + 0.03, 0.26, z + e)), Vector3(0.07, 0.52, 0.07), "trim_wood")
		for e: float in [x0, x1]:
			for y: float in [0.14, 0.34]:
				WornTrim.bx(k, Transform3D(Basis(), Vector3(e, y, z + 0.7)), Vector3(0.035, 0.185, 1.4), "wood")
		for i in 24:
			Smooth.lathe(k, Transform3D(Basis(), Vector3(x0 + 0.5 + i * (x1 - x0 - 1.0) / 23.0, 0.40, z + 0.7 + 0.3 * sin(i * 2.4))), [[0.22, 0.0], [0.15, 0.07], [0.0, 0.10]], "soil", 7)
		var x := x0 + 0.6
		while x < x1:
			k.flowers(Vector3(x, 0.45, z + 0.7), 0.5, 4, cols, rng, "plants", Vector2(0.8, 1.5))
			x += 1.2
		# irrigation pipe with taps, lamps on chains: hooded housings with the tubes under them
		WornTrim.pipe(k, PackedVector3Array([Vector3(x0, 0.62, z + 0.12), Vector3(x1, 0.62, z + 0.12)]), 0.018, "pipe_white", 6)
		var lamps := 8
		for i in lamps:
			var c := Vector3(x0 + (x1 - x0) * (i + 0.5) / lamps, 3.05 + 0.06 * sin(i * 3.0 + row), z + 0.7)
			WornTrim.bx(k, Transform3D(Basis(), c + Vector3(0, 0.10, 0)), Vector3(2.6, 0.06, 0.22), "steel")
			for e: float in [-1.0, 1.0]:
				WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, e * 0.6), c + Vector3(0, 0.05, e * 0.19)), Vector3(2.6, 0.015, 0.22), "steel")
				Smooth.tube(k, c + Vector3(e * 1.1, 0.12, 0), c + Vector3(e * 1.1, 1.42, 0), 0.006, "steel", 4)
			if (i + row * 3) % 7 != 0:
				for e: float in [-0.07, 0.07]:
					Smooth.tube(k, c + Vector3(-1.22, 0.02, e), c + Vector3(1.22, 0.02, e), 0.018, "grow_light", 6)
		z += 4.0
		row += 1
	# drying lines and work corner along the east wall
	for i in 4:
		var zz := -13.0 + i * 7.5
		Smooth.tube(k, Vector3(44.2, 2.4, zz - 3.0), Vector3(44.2, 2.4, zz + 3.0), 0.008, "steel", 4)
		k.flowers(Vector3(44.2, 1.55, zz), 0.1, 2, cols, rng, "plants", Vector2(0.7, 0.8))
	for p: Array in [[44.6, -9.0], [44.7, -8.2], [44.5, 7.6]]:
		WornFurniture.barrel(k, Transform3D(Basis(Vector3.UP, float(p[1])), Vector3(p[0], F, p[1])), "barrel_blue")
	WornFurniture.table(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(45.2, F, 0.5)), Vector3(2.4, 0.88, 0.8), "wood", "trim_wood", "square")
	for i in 9:
		Smooth.lathe(k, Transform3D(Basis(), Vector3(45.2 + 0.2 * sin(i * 2.0), F + 0.88, -0.4 + i * 0.22)), [[0.05, 0.0], [0.075, 0.13], [0.082, 0.13], [0.082, 0.15], [0.07, 0.15], [0.06, 0.11], [0.0, 0.11]], "clay", 10)
	for i in 6:
		k._draw_box(Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(14.62, F + 0.09 + (i % 3) * 0.17, 4.0 + (i / 3) * 0.7)), Vector3(0.45, 0.17, 0.62), "sack", [])
	k.box_xf(Transform3D(Basis(), Vector3(14.62, 0.3, 4.35)), Vector3(0.45, 0.55, 1.4), "", true)
	# two dead chandeliers still hang from the ballroom's glory
	for c: Vector2 in [Vector2(24.0, -2.0), Vector2(36.0, -2.0)]:
		_chandelier(k, Vector3(c.x, 4.45, c.y + 0.7))
	WornFurniture.papers(k, Vector3(20, F, -1), 5.0, 14, "paper", 21)


static func _chandelier(k: LandmarkKit, p: Vector3) -> void:
	var c := Transform3D(Basis(Vector3.BACK, 0.06), p + Vector3(0, -0.95, 0))
	Smooth.tube(k, p, c.origin, 0.012, "gold", 5)
	Smooth.lathe(k, c, [[0.0, -0.22], [0.05, -0.18], [0.09, -0.08], [0.05, 0.0], [0.09, 0.10], [0.03, 0.2], [0.0, 0.21]], "gold", 12)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		Smooth.tube(k, c * (d * 0.05 + Vector3(0, -0.06, 0)), c * (d * 0.34 + Vector3(0, -0.15, 0)), 0.011, "gold", 5)
		Smooth.tube(k, c * (d * 0.34 + Vector3(0, -0.15, 0)), c * (d * 0.52 + Vector3(0, 0.02, 0)), 0.011, "gold", 5)
		Smooth.lathe(k, c * Transform3D(Basis(), d * 0.52), [[0.045, 0.02], [0.05, 0.03], [0.014, 0.035], [0.014, 0.12], [0.0, 0.13]], "gold", 8)


static func throne_room(k: LandmarkKit, b: Dictionary) -> void:
	var hx := float(b.half_x)
	var hz := float(b.half_z) - float(b.wall_m)
	# dais: boards over a frame, two carpeted runners; the ramp and heights are the old ones
	k.box_xf(Transform3D(Basis(), Vector3((-hx + 0.4 - 37.0) * 0.5, 0.3, 0)), Vector3(hx - 0.4 - 37.0, 0.6, 10.0), "", true)
	k.block(Vector3(-hx + 0.4, 0.0, -4.95), Vector3(-37.05, 0.56, 4.95), "trim_dark", false)
	for i in 34:
		WornTrim.bx(k, Transform3D(Basis(), Vector3((-hx + 0.4 - 37.0) * 0.5, 0.58, -4.85 + i * 0.294)), Vector3(hx - 0.4 - 37.0 + 0.06, 0.04, 0.285), "wood")
	k.block(Vector3(-37.03, 0.44, -5.0), Vector3(-36.97, 0.56, 5.0), "gold", false)
	for i in 8:
		WornFurniture.frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-36.99, 0.25, -4.4 + i * 1.257)), 1.1, 0.34, "trim_wood", "panel_wood")
	k.ramp(Vector3(-35.0, 0.0, 0.0), Vector3(-37.0, 0.6, 0.0), 6.0, 0.3, "wood")
	k.block(Vector3(-41.0, 0.60, -1.1), Vector3(-37.0, 0.612, 1.1), "carpet_red", false)
	k._draw_box(Transform3D(Basis(Vector3.BACK, -atan2(0.6, 2.0)), Vector3(-36.0, 0.312, 0)), Vector3(2.09, 0.012, 2.2), "carpet_red", [])
	k.block(Vector3(-35.1, 0.05, -1.1), Vector3(-26.4, 0.062, 1.1), "carpet_red", false)
	# the throne: an armchair crowned by a sun of hubcaps, antlers of car aerials, trophies at its feet
	var t := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-42.0, 0.6, 0.0))
	WornFurniture.sofa(k, t * Transform3D(Basis(), Vector3(0, 0.12, 0)), 1.35, "beanbag", "gold")
	WornTrim.bx(k, t * Transform3D(Basis(), Vector3(0, 0.06, 0.05)), Vector3(1.7, 0.13, 1.25), "trim_wood")
	k.box_xf(Transform3D(Basis(), Vector3(-42.9, 1.9, 0.0)), Vector3(0.3, 2.4, 2.4), "", true)
	var sun := Vector3(-43.0, 2.35, 0.0)
	for i in 16:   # rays: boards and pipes
		var a := TAU * i / 16.0
		var r := 1.75 if i % 2 == 0 else 1.35
		WornTrim.bx(k, Transform3D(Basis(Vector3.RIGHT, a), sun + Vector3(0.02, cos(a) * r * 0.55, sin(a) * r * 0.55)), Vector3(0.04, r, 0.13), "gold" if i % 2 == 0 else "wood")
	for i in 13:
		var a := TAU * i / 12.0
		var c := sun + (Vector3.ZERO if i == 12 else Vector3(0.05, cos(a) * 0.86, sin(a) * 0.86)) + Vector3(0.06, 0, 0)
		var big := 0.42 if i == 12 else 0.215
		var hub := Transform3D(Basis(Vector3.BACK, -PI * 0.5), c)
		Smooth.lathe(k, hub, [[big, 0.0], [big, 0.02], [big * 0.86, 0.045], [big * 0.55, 0.03], [big * 0.42, 0.055], [big * 0.2, 0.085], [0.0, 0.09]], "gold" if i % 3 == 0 or i == 12 else "chrome", 18)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var h := 0.32 + 0.12 * ((i + 1) % 3)
			var c := Vector3(-41.0 - i * 0.42, 0.6, s * (1.35 + 0.18 * i))
			Smooth.lathe(k, Transform3D(Basis(), c), [[0.08, 0.0], [0.08, 0.04], [0.02, 0.06], [0.018, h * 0.45], [0.075, h * 0.6], [0.09, h * 0.95], [0.082, h], [0.06, h * 0.7], [0.0, h * 0.65]], "gold", 14)
		# curtains behind, a lamp tower and speakers on either side
		Smooth.sweep(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-hx + 0.62, 0.6, s * 4.2)), PackedVector2Array([Vector2(-2.6, 0), Vector2(2.6, 0)]), [[0.06, 0.0], [0.0, 1.2], [0.0, 3.75]], "tapestry", 0.06, 0.30, 0.13)
		Smooth.sweep(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-hx + 0.55, 0.06, s * 9.6)), PackedVector2Array([Vector2(-1.6, 0), Vector2(1.6, 0)]), [[0.04, 0.0], [0.0, 1.2], [0.0, 3.9]], "tapestry_b", 0.06, 0.26, 0.10)
		for y in 3:
			WornTrim.bx(k, Transform3D(Basis(Vector3.UP, PI * 0.5 + s * 0.2 - 0.06 * y), Vector3(-38.2, 0.6 + 0.36 + y * 0.72, s * 4.1)), Vector3(0.7, 0.70, 0.55), "trim_dark", y == 0)
			Smooth.lathe(k, Transform3D(Basis(Vector3.UP, PI * 0.5 + s * 0.2 - 0.06 * y) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(-38.2, 0.6 + 0.36 + y * 0.72, s * 4.1) + Basis(Vector3.UP, PI * 0.5 + s * 0.2 - 0.06 * y) * Vector3(0, 0, 0.28)), [[0.26, 0.0], [0.26, 0.015], [0.22, 0.02], [0.08, -0.05], [0.07, -0.02], [0.0, -0.01]], "steel", 18)
	# string lights fan out from the sun to the walls
	for i in 7:
		var a := -0.9 + 1.8 * i / 6.0
		ChillersLights(k, sun + Vector3(0.1, 1.9, 0), Vector3(-26.4, 4.0, a * 18.0))
	# court: sofas, cushions, crates of tribute
	WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.15), Vector3(-30.0, F, -6.0)), 2.2, "couch_b", "trim_wood", 0.8)
	WornFurniture.sofa(k, Transform3D(Basis(Vector3.UP, -PI * 0.5 - 0.15), Vector3(-30.0, F, 6.0)), 2.2, "couch_c", "trim_wood", 0.3)
	for i in 5:
		_beanbag(k, Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(-33.0 + 0.4 * sin(i * 2.0), F, [-4.4, -7.6, 4.6, 7.7, 9.6][i])), ["beanbag", "sheet_teal", "couch_a", "couch_b", "beanbag"][i])
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.1), Vector3(-32.0, F + 0.008, -6.2)), Vector3(4.2, 0.014, 3.0), "rug", [])
	k._draw_box(Transform3D(Basis(Vector3.UP, -0.08), Vector3(-32.0, F + 0.008, 6.4)), Vector3(4.2, 0.014, 3.0), "rug_b", [])
	for c: Array in [[-44.4, -12.8, 0.9], [-43.3, -12.6, 0.7], [-44.3, 13.4, 0.8], [-27.2, -14.0, 0.8], [-27.3, 15.0, 0.9]]:
		WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, float(c[0])), Vector3(c[0], F, c[1])), Vector3(c[2], float(c[2]) * 0.8, c[2]), "wood")
	WornFurniture.shelves(k, Transform3D(Basis(Vector3.UP, PI), Vector3(-34.0, F, hz - 0.25)), Vector3(2.6, 2.0, 0.42), 4, "wood", "wood", {"bottles": ["glass_green", "glass_amber"], "cans": ["steel", "gold"], "boxes": ["crate_milk"]}, 0.7, 31)
	WornFurniture.shelves(k, Transform3D(Basis(Vector3.UP, PI), Vector3(-37.0, F, hz - 0.25)), Vector3(2.6, 2.0, 0.42), 4, "wood", "wood", {"cans": ["gold", "chrome"], "books": ["book", "tapestry_b"]}, 0.6, 37)
	WornFurniture.papers(k, Vector3(-31, F, 0), 5.0, 18, "paper", 33)


static func ChillersLights(k: LandmarkKit, a: Vector3, b: Vector3) -> void:
	string_lights(k, a, b, 0.22, 20)
