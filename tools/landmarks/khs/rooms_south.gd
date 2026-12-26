# RoomsSouth - D-218 what is in the ground-floor rooms south of the north hall: one function per room of the plan. x, z run from the room's north-west corner;
# the hall is at z 0, windows at the far end. Depends on: KhsCtx, KhsProps, KhsHalls, KhsStairs, RoomsNorth (fridge, mug).
extends RefCounted

const P := preload("res://tools/landmarks/khs/khs_props.gd")
const H := preload("res://tools/landmarks/khs/khs_halls.gd")
const N := preload("res://tools/landmarks/khs/rooms_north.gd")
const Stairs := preload("res://tools/landmarks/khs/khs_stairs.gd")
const WARM := Color(1.0, 0.80, 0.52)
const TUBE := Color(1.0, 0.93, 0.78)
const COLD := Color(0.82, 0.93, 0.95)


# Rows of beige computers; one is still on, and it wants to play.
static func computer(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 3, 2, COLD, 1.2, 0.4)
	for r in 3:
		c.at(8.6, 3.0 + r * 2.7)
		P.table(c, 9.6, 0.75, 0.72, Color(0.56, 0.53, 0.44))
		for i in 6:
			var on := r == 1 and i == 4
			if c.chance(0.1) and not on:
				continue
			P.screen(c, Vector3(-4.0 + i * 1.6, 0.72, 0.0), c.rf(-0.12, 0.12), on, Color(0.30, 0.95, 0.50))
			if on:
				c.light(Vector3(-4.0 + i * 1.6, 1.1, 0.8), Color(0.35, 1.0, 0.55), 0.9, 3.2)
			m.col = Color(0.62, 0.59, 0.49)
			m.box(Vector3(-3.6 + i * 1.6, 0.0, -0.2), Vector3(-3.42 + i * 1.6, 0.42, 0.22), "plastic")
		m.col = Color(0.08, 0.08, 0.08)
		m.tube(m.swag(Vector3(-4.6, 0.60, -0.3), Vector3(4.6, 0.60, -0.3), 0.25, 14), 0.012, "rubber", 4)
		for i in 6:
			c.at(4.6 + i * 1.6 + c.rf(-0.15, 0.15), 3.85 + r * 2.7 + c.rf(-0.05, 0.12), PI + c.rf(-0.7, 0.7))
			if c.chance(0.85):
				P.chair(c, Color(0.20, 0.24, 0.32))
	c.at(1.3, 5.6, PI * 0.5)
	P.teacher_desk(c, 1.6)
	P.screen(c, Vector3(0.3, 0.77, 0), PI)
	c.at(1.0, 9.6, PI * 0.5)  # a tower of dead monitors
	for i in 8:
		P.screen(c, Vector3((i % 3) * 0.45 - 0.5, (i / 3) * 0.40, c.rf(-0.05, 0.05)), c.rf(-0.3, 0.3))
	c.solid(Vector3(-0.8, 0, -0.35), Vector3(0.8, 1.2, 0.35))
	c.on("w", c.l - 3.0, 1.9)
	P.text(c, "HAVE YOU TRIED TURNING\nTHE WORLD OFF AND ON", "typewriter", 0.17, Color(0.16, 0.18, 0.24), 0.004, "dark")
	P.claim(c, "w", c.l - 3.0, 3.6)
	P.notices(c, "e", 3.4, 2.0)
	P.clock(c, "e", 8.0, 2.55, 0.0)
	P.posters(c, [3, 7, 35], 0.5)
	P.litter(c, 12)


# Six little kitchens in six colours; station four won, by being the only one not on fire.
static func home_ec(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 2, WARM, 1.5, 0.25)
	var cols := [Color(0.62, 0.40, 0.18), Color(0.42, 0.50, 0.30), Color(0.60, 0.28, 0.18), Color(0.34, 0.48, 0.50), Color(0.62, 0.52, 0.28), Color(0.46, 0.32, 0.22)]
	for i in 6:
		var east := i >= 3
		c.on("e" if east else "w", 2.1 + (i % 3) * 3.1 + (0.9 if east else 0.0))
		var u: float = 2.1 + (i % 3) * 3.1 + (0.9 if east else 0.0)
		P.claim(c, "e" if east else "w", u, 3.0)
		P.counter(c, 1.4, 0.9, 0.62, cols[i], Color(0.62, 0.55, 0.42), "lino1")
		P.sink(c, Vector3(-0.2, 0.9, 0.33), 0.42)
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(1.08, 0, 0))
		stove(c, cols[i].lerp(Color(0.8, 0.77, 0.68), 0.6), i == 4)
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-1.0, 0, 0))
		m.col = cols[i] * 0.95
		m.box(Vector3(-0.75, 1.55, 0), Vector3(0.75, 2.2, 0.34), "wood")
		for x: float in [-0.74, 0.01]:
			m.box(Vector3(x, 1.57, 0.34), Vector3(x + 0.72, 2.18, 0.357), "wood")
		if i == 4:
			m.col = Color(0.05, 0.045, 0.04)
			m.quad(Vector3(0.45, 0.95, 0.004), Vector3(1.6, 0.95, 0.004), Vector3(1.35, 2.7, 0.004), Vector3(0.75, 2.7, 0.004), "dark")
	for i in 2:
		c.at(5.4 + i * 4.8, 5.4 + i * 1.0, 0.08 - i * 0.2)
		P.table(c, 2.0, 1.1, 0.75, Color(0.62, 0.48, 0.30))
		m.col = Color(0.72, 0.56, 0.36)
		m.box(Vector3(-1.0, 0.751, -0.35), Vector3(1.0, 0.754, 0.35), "cloth")
		_mix(c)
		for s in 4:
			c.at(5.4 + i * 4.8 + (-0.5 if s % 2 else 0.5), 5.4 + i * 1.0 + (0.95 if s < 2 else -0.95), PI if s < 2 else 0.0)
			P.stool(c, 0.5, cols[s])
	c.at(8.0, 9.6)  # the sewing corner under the windows
	P.table(c, 3.4, 0.7, 0.74, Color(0.50, 0.36, 0.22))
	for i in 3:
		c.model("pp_sewing_machine", Vector3(-1.2 + i * 1.2, 0.74, 0), PI, 1.0, false)
	m.col = Color(0.50, 0.24, 0.28)
	m.tbox(Vector3(0.6, 0.76, 0.1), Vector3(0.7, 0.03, 0.5), "cloth", 0.3)
	c.at(12.6, 1.4, -0.4)
	_dress_form(c, Color(0.44, 0.22, 0.26))
	c.on("n", 6.0)
	N.fridge(c, Color(0.55, 0.60, 0.46))
	P.claim(c, "n", 6.0, 1.0)
	P.board(c, "n", 8.9, 5, 3.6)
	P.clock(c, "n", 2.2, 2.55, 6.5)
	P.posters(c, [13, 27, 37], 0.5)
	P.litter(c, 9)


static func stove(c: RefCounted, color: Color, burnt := false) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = color if not burnt else Color(0.10, 0.09, 0.08)
	m.box(Vector3(-0.38, 0.05, 0), Vector3(0.38, 0.9, 0.62), "metal")
	m.box(Vector3(-0.38, 0.9, 0), Vector3(0.38, 1.12, 0.06), "metal")
	m.col = Color(0.09, 0.09, 0.09)
	m.box(Vector3(-0.33, 0.24, 0.62), Vector3(0.33, 0.68, 0.645), "metal")
	for x: float in [-0.18, 0.18]:
		for z: float in [0.18, 0.46]:
			m.ring(Vector3(x, 0.905, z), 0.085, 0.010, "metal", 12, Basis(), 4)
			m.ring(Vector3(x, 0.905, z), 0.045, 0.010, "metal", 10, Basis(), 4)
	m.col = Color(0.62, 0.61, 0.56)
	m.box(Vector3(-0.32, 0.72, 0.63), Vector3(0.32, 0.745, 0.68), "steel")
	for i in 5:
		m.cyl(Vector3(-0.28 + i * 0.14, 0.80, 0.62), 0.024, 0.03, "plastic", 8)
	c.solid(Vector3(-0.38, 0, 0), Vector3(0.38, 0.9, 0.64))


static func _mix(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for i in 3:
		m.col = [Color(0.66, 0.62, 0.52), Color(0.44, 0.52, 0.54), Color(0.62, 0.36, 0.22)][i]
		m.lathe(Vector3(-0.6 + i * 0.55, 0.755, c.rf(-0.15, 0.15)), PackedVector2Array([Vector2(0.06, 0), Vector2(0.13, 0.05), Vector2(0.155, 0.12), Vector2(0.145, 0.12), Vector2(0.11, 0.05), Vector2(0.001, 0.03)]), 14, "porcelain")
	m.col = Color(0.72, 0.68, 0.56)
	m.lathe(Vector3(0.7, 0.755, -0.3), PackedVector2Array([Vector2(0.09, 0), Vector2(0.10, 0.2), Vector2(0.07, 0.27), Vector2(0.001, 0.27)]), 9, "cloth")
	m.col = Color(0.50, 0.34, 0.20)
	m.tbox(Vector3(-0.3, 0.77, 0.4), Vector3(0.36, 0.03, 0.05), "wood", 0.4)


static func _dress_form(c: RefCounted, col: Color) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.30, 0.20, 0.13)
	for i in 3:
		P.rod(c, Vector3(0, 0.25, 0), Vector3(cos(i * 2.1) * 0.25, 0.02, sin(i * 2.1) * 0.25), 0.018, "wood_s")
	P.rod(c, Vector3(0, 0.2, 0), Vector3(0, 0.9, 0), 0.02, "wood_s")
	m.col = col
	m.lathe(Vector3(0, 0.45, 0), PackedVector2Array([Vector2(0.34, 0), Vector2(0.22, 0.38), Vector2(0.135, 0.56), Vector2(0.17, 0.78), Vector2(0.18, 0.88), Vector2(0.07, 0.98), Vector2(0.06, 1.05), Vector2(0.001, 1.06)]), 14, "cloth")


# Layout tables under the lamps and, behind a black partition, the darkroom: red light, trays and drying prints.
static func yearbook(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.troffer(c, 3.6, 3.0, true, 0, TUBE, 1.5)
	P.troffer(c, 3.6, 8.0, true, 0, TUBE, 1.3)
	var px := 8.4  # partition with a light trap at the hall end
	c.at(px, 0.0)
	m.col = Color(0.10, 0.10, 0.11)
	m.box(Vector3(-0.06, 0, 2.2), Vector3(0.06, c.ceil_y, c.l), "wood")
	c.solid(Vector3(-0.06, 0, 2.2), Vector3(0.06, 3, c.l))
	c.at(px + 1.0, 2.2)
	m.box(Vector3(-1.0, 0, -0.05), Vector3(0.1, c.ceil_y, 0.05), "wood")
	c.solid(Vector3(-1.0, 0, -0.05), Vector3(0.1, 3, 0.05))
	c.at(px + 3.4, 2.2, 0.0, 0.02)
	m.col = Color(0.07, 0.07, 0.08)
	P.drape(c, 1.6, 2.3, Color(0.08, 0.08, 0.09), 0.3, 0.06)
	c.at(px + 3.5, 6.8, 0.0, 2.7)
	m.col = Color(1.0, 0.13, 0.07)
	m.box(Vector3(-0.16, -0.08, -0.09), Vector3(0.16, 0.08, 0.09), "lamp")
	c.light(Vector3(0, -0.3, 0), Color(1.0, 0.14, 0.08), 3.4, 6.5)
	c.on("e", 7.6)
	P.counter(c, 5.6, 0.9, 0.7, Color(0.24, 0.22, 0.21), Color(0.16, 0.16, 0.17), "stone")
	P.claim(c, "e", 7.6, 6.0)
	for i in 4:
		m.col = [Color(0.62, 0.24, 0.18), Color(0.66, 0.64, 0.56), Color(0.24, 0.34, 0.46), Color(0.16, 0.16, 0.17)][i]
		m.box(Vector3(-2.3 + i * 0.95, 0.9, 0.12), Vector3(-1.65 + i * 0.95, 0.96, 0.6), "plastic")
		P.sheet(c, Vector3(-1.97 + i * 0.95, 0.964, 0.36), 8 + i % 2 * 23, 0.24, c.rf(-0.3, 0.3))
	m.col = Color(0.30, 0.30, 0.31)  # the enlarger
	m.box(Vector3(1.6, 0.9, 0.15), Vector3(2.1, 0.94, 0.6), "metal")
	P.rod(c, Vector3(1.85, 0.94, 0.2), Vector3(1.85, 1.75, 0.2), 0.022, "steel")
	m.lathe(Vector3(1.85, 1.25, 0.38), PackedVector2Array([Vector2(0.05, 0), Vector2(0.09, 0.12), Vector2(0.12, 0.2), Vector2(0.12, 0.42), Vector2(0.001, 0.5)]), 12, "metal")
	c.at(px + 3.4, 4.9, 0.0, 2.05)  # prints on lines: the same four students, fewer each time
	for r in 3:
		var a := Vector3(-3.1, 0, r * 1.5)
		var b := Vector3(3.0, 0, r * 1.5 + 0.2)
		m.col = Color(0.4, 0.4, 0.38)
		m.tube(m.swag(a, b, 0.12, 10), 0.004, "rubber", 3)
		for i in 7:
			var t := (i + 0.5) / 7.0
			var keep := m.frame
			m.frame = keep * Transform3D(Basis(Vector3.UP, c.rf(-0.3, 0.3)), a.lerp(b, t) - Vector3.UP * (0.12 * 4.0 * t * (1.0 - t) + 0.17))
			P.poster(c, 8 if i % 3 else 31, 0.24, c.rf(-0.06, 0.06))
			m.frame = keep
	c.at(4.0, 5.4, 0.1)  # the layout table
	P.table(c, 3.0, 1.4, 0.8, Color(0.62, 0.58, 0.48))
	for i in 11:
		P.sheet(c, Vector3(c.rf(-1.3, 1.3), 0.802 + i * 0.0006, c.rf(-0.5, 0.5)), c.pick([8, 31, 32, 40, 0, 5]), c.rf(0.2, 0.34), c.rf(-0.6, 0.6))
	c.model("boombox", Vector3(1.2, 0.8, -0.45), 0.4, 0.8, false)
	for i in 4:
		c.at(3.0 + (i % 2) * 2.0, 5.4 + (1.15 if i < 2 else -1.15), PI if i < 2 else 0.0)
		P.stool(c, 0.55, Color(0.55, 0.25, 0.18))
	c.on("w", 3.2, 0.9)  # faces with a cross on most of them
	for i in 40:
		var keep := m.frame
		m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(-1.8 + (i % 10) * 0.4, 0.2 + (i / 10) * 0.5, 0.0))
		P.poster(c, 17 if i % 3 else 5, 0.28, c.rf(-0.05, 0.05))
		if i % 7 != 3:
			m.col = Color(0.55, 0.07, 0.05)
			for s: float in [-0.8, 0.8]:
				m.tbox(Vector3(0, 0, 0.012), Vector3(0.36, 0.018, 0.002), "dark", 0.0, 0.0, s)
		m.frame = keep
	P.claim(c, "w", 3.2, 4.4)
	c.on("w", 8.6)
	P.cupboard(c, 1.6, 1.9, 0.5, Color(0.38, 0.30, 0.22), "wood", true)
	P.claim(c, "w", 8.6, 1.8)
	P.radiators(c, "s")
	P.litter(c, 14)


# Two storeys of books: a mezzanine on brick piers round three sides, a grand window, a reading circle and a fort of dictionaries.
static func library(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var k: LandmarkKit = c.k
	var U := 4.2
	var wood := Color(0.44, 0.28, 0.16)
	# mezzanine: a deck along the hall side (z 0..5.2) and down the west side (x 0..4.2)
	for q: Array in [[0.0, 0.0, c.w, 5.2], [0.0, 5.2, 4.2, 13.0]]:
		c.at(0, 0)
		c.solid(Vector3(q[0], U - 0.3, q[1]), Vector3(q[2], U, q[3]))
		m.col = Color(0.70, 0.66, 0.56)
		m.flat(q[0], q[1], q[2], q[3], U - 0.3, "plaster", true)
		m.col = Color(0.24, 0.34, 0.27)
		m.flat(q[0], q[1], q[2], q[3], U, "carpet")
	c.at(0, 0)
	m.col = wood
	for e: Array in [[Vector3(4.2, U - 0.34, 5.14), Vector3(c.w, U + 0.02, 5.24)], [Vector3(4.12, U - 0.34, 5.14), Vector3(4.22, U + 0.02, 13.0)], [Vector3(0, U - 0.34, 12.94), Vector3(4.2, U + 0.02, 13.04)]]:
		m.box(e[0], e[1], "wood")
	var rails := [[Vector3(4.17, U, 5.19), Vector3(c.w - 3.3, U, 5.19)], [Vector3(c.w - 0.85, U, 5.19), Vector3(c.w, U, 5.19)], [Vector3(4.17, U, 5.19), Vector3(4.17, U, 12.99)], [Vector3(4.17, U, 12.99), Vector3(0, U, 12.99)]]
	for r: Array in rails:
		Stairs.handrail(c, PackedVector3Array(r), 1.05, Color(0.62, 0.46, 0.20), false)
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		m.col = wood * 1.1
		for i in maxi(2, int(a.distance_to(b) / 0.16)):
			var p := a.lerp(b, (i + 0.5) / maxi(2, int(a.distance_to(b) / 0.16)))
			m.box(p + Vector3(-0.012, 0, -0.012), p + Vector3(0.012, 1.0, 0.012), "wood", false)
	for p: Vector2 in [Vector2(4.17, 5.19), Vector2(9.4, 5.19), Vector2(14.6, 5.19), Vector2(4.17, 12.99)]:
		m.col = Color(0.62, 0.40, 0.30)
		m.box(Vector3(p.x - 0.22, 0, p.y - 0.22), Vector3(p.x + 0.22, U - 0.3, p.y + 0.22), "brick", false)
		c.solid(Vector3(p.x - 0.22, 0, p.y - 0.22), Vector3(p.x + 0.22, U - 0.3, p.y + 0.22))
	c.at(c.w - 2.05, 13.2)  # stair up along the east side, arriving at the deck
	Stairs.flight(c, Vector3(0, 0, 0.0), Vector3(0, U, -8.0), 2.3, "wood", Color(0.50, 0.34, 0.20), "wood", wood)
	c.solid(Vector3(-1.15, U - 0.3, -8.05), Vector3(1.15, U, -7.6))
	Stairs.handrail(c, PackedVector3Array([Vector3(-1.2, 0.1, 0.0), Vector3(-1.2, U, -7.9)]), 1.0, Color(0.62, 0.46, 0.20))
	# stacks below the deck and on it, some leaning like dominoes
	for i in 5:
		c.at(1.55 + i * 2.05 if i < 3 else 13.0 + (i - 3) * 2.05, 2.9, PI * 0.5)
		if i == 2:
			continue
		P.bookcase(c, 2.6, 2.1, 0.5, 0.8, wood, true)
	for i in 4:
		c.at(1.4, 6.6 + i * 1.7)
		if i == 2:
			m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, -0.36), Vector3(0, 0.05, -0.1))
		P.bookcase(c, 2.2, 2.1, 0.5, 0.7, wood, true)
	for u: float in [1.6, 5.6, 14.6, 17.2, 19.8]:
		if c.bare("n", u - 1.2, u + 1.2, U, U + 2.2):
			c.on("n", u, U)
			P.bookcase(c, 2.4, 2.2, 0.34, 0.8, wood)
	for u: float in [6.0, 8.8, 11.6, 14.4]:
		if c.bare("w", u - 1.3, u + 1.3, U, U + 2.2):
			c.on("w", u, U)
			P.bookcase(c, 2.6, 2.2, 0.34, 0.75, wood)
	c.at(14.6, 3.9, PI, U)
	_reading_table(c)
	# the reading floor
	for a: Array in [[8.4, 8.6, 0.06], [13.4, 8.4, -0.1], [8.8, 12.6, 0.0]]:
		c.at(a[0], a[1], a[2])
		_reading_table(c)
	c.at(14.0, 13.6)  # a fort of dictionaries, still manned
	for i in 46:
		var a2 := PI * 1.5 * (i % 16) / 16.0 + 0.4
		var r2 := 1.25
		m.col = c.pick([Color(0.30, 0.13, 0.11), Color(0.15, 0.19, 0.27), Color(0.17, 0.24, 0.17), Color(0.36, 0.29, 0.17), Color(0.26, 0.20, 0.15)])
		m.tbox(Vector3(cos(a2) * r2, 0.11 + (i / 16) * 0.2, sin(a2) * r2), Vector3(0.42, 0.18, 0.28), "leather", -a2 + PI * 0.5 + c.rf(-0.15, 0.15))
	c.at(14.0, 13.6, -2.4)
	P.bones(c, Color(0.46, 0.38, 0.24))
	c.on("n", 6.4)  # the card catalogue
	m.col = Color(0.52, 0.35, 0.20)
	m.box(Vector3(-0.8, 0, 0), Vector3(0.8, 1.3, 0.45), "wood")
	for i in 40:
		var x := -0.76 + (i % 8) * 0.19
		var y := 0.28 + (i / 8) * 0.2
		m.col = Color(0.56, 0.39, 0.23) * c.rf(0.9, 1.1)
		var o := 0.14 if c.chance(0.06) else 0.0
		m.box(Vector3(x + 0.008, y, 0.45), Vector3(x + 0.182, y + 0.185, 0.462 + o), "wood")
		m.col = Color(0.66, 0.50, 0.22)
		m.box(Vector3(x + 0.07, y + 0.05, 0.462 + o), Vector3(x + 0.12, y + 0.08, 0.475 + o), "brass", false)
	c.solid(Vector3(-0.8, 0, 0), Vector3(0.8, 1.3, 0.46))
	P.claim(c, "n", 6.4, 2.0)
	for i in 70:  # books on the floor
		c.at(c.rf(4.6, c.w - 4.0), c.rf(5.8, c.l - 0.6))
		P.book(c, Vector3.ZERO, c.rf(0, 6))
	# lamps: brass pendants on long rods in the high part, tubes under the deck
	for x: float in [7.4, 12.6]:
		for z: float in [8.4, 13.0]:
			P.pendant(c, x, z, 2.7, Color(0.66, 0.50, 0.22), WARM, 2.4, 10.0, 0.42)
	for p: Array in [[4.0, 2.4], [11.6, 2.4], [18.0, 2.4]]:
		c.at(p[0], p[1], 0.0, U - 0.3)
		m.col = Color(1.0, 0.86, 0.62)
		m.box(Vector3(-0.6, -0.05, -0.09), Vector3(0.6, -0.002, 0.09), "lamp")
		c.light(Vector3(0, -0.5, 0), Color(1.0, 0.86, 0.62), 1.3, 7.0)
	for p: Array in [[5.0, 2.4], [16.0, 2.4]]:
		c.at(p[0], p[1], 0.0, 7.0)
		m.col = Color(1.0, 0.86, 0.62)
		m.box(Vector3(-0.6, -0.05, -0.09), Vector3(0.6, 0.0, 0.09), "lamp")
		c.light(Vector3(0, -0.5, 0), Color(1.0, 0.86, 0.62), 1.2, 7.5)
	c.on("e", 11.0, 4.6)
	P.text(c, "SILENCE IS SURVIVAL", "playfair", 0.42, Color(0.66, 0.50, 0.22), 0.03, "brass")
	P.posters(c, [29, 4, 24], 0.55)
	P.litter(c, 22)


static func _reading_table(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.table(c, 2.4, 1.1, 0.76, Color(0.46, 0.30, 0.17), Color(0.36, 0.23, 0.13))
	for s: float in [-0.55, 0.55]:
		m.col = Color(0.70, 0.54, 0.24)
		m.cyl(Vector3(s, 0.76, 0), 0.07, 0.02, "brass", 12)
		P.rod(c, Vector3(s, 0.78, 0), Vector3(s, 1.05, 0), 0.01, "brass")
		m.col = Color(0.16, 0.36, 0.24)
		m.tbox(Vector3(s, 1.09, 0), Vector3(0.34, 0.08, 0.16), "plastic")
	for i in 5:
		P.book(c, Vector3(c.rf(-1.0, 1.0), 0.76, c.rf(-0.42, 0.42)), c.rf(0, 6))
	var keep := m.frame
	for i in 4:
		m.frame = keep * Transform3D(Basis(Vector3.UP, (PI if i < 2 else 0.0) + c.rf(-0.3, 0.3)), Vector3(-0.6 if i % 2 else 0.6, 0, 0.95 if i < 2 else -0.95))
		if c.chance(0.85):
			P.chair(c, Color(0.42, 0.27, 0.16))
	m.frame = keep


# Jars that look back, a skeleton with a hall pass, and a vine that got out of its pot and took the east wall.
static func biology(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 3, 2, Color(0.88, 1.0, 0.84), 1.25, 0.35)
	P.board(c, "n", 9.4, 6, 4.6)
	for r in 2:
		for i in 3:
			c.at(3.4 + i * 4.0, 4.6 + r * 3.0)
			_lab_bench(c, 2.6, Color(0.44, 0.32, 0.20), r * 3 + i)
	c.at(9.4, 1.9, PI)
	P.counter(c, 3.0, 0.92, 0.75, Color(0.46, 0.34, 0.21), Color(0.13, 0.14, 0.14))
	P.sink(c, Vector3(0.9, 0.92, 0.4))
	c.on("w", 5.6)  # specimens
	P.cupboard(c, 3.6, 2.2, 0.45, Color(0.40, 0.29, 0.18), "wood", true)
	for i in 24:
		var p := Vector3(-1.6 + (i % 6) * 0.62, 0.09 + (i / 6) * 0.42, 0.24)
		m.col = c.pick([Color(0.62, 0.60, 0.30), Color(0.50, 0.58, 0.40), Color(0.66, 0.50, 0.28)])
		m.cyl(p, 0.085, 0.22, "plastic", 10)
		m.col = Color(0.14, 0.14, 0.13)
		m.cyl(p + Vector3(0, 0.22, 0), 0.088, 0.03, "metal", 10)
		m.col = Color(0.74, 0.64, 0.52)
		m.tbox(p + Vector3(0, 0.12, 0.082), Vector3(0.05, 0.10, 0.02), "cloth", 0.0, c.rf(-0.5, 0.5), c.rf(-0.6, 0.6))
	P.claim(c, "w", 5.6, 3.9)
	c.at(14.4, 1.5, -0.5)  # the class skeleton on its stand
	m.frame = m.frame * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.12), Vector3(0, 0.82, 0))
	P.bones(c, Color(0.70, 0.64, 0.50), true)
	c.at(14.4, 1.5, -0.5)
	m.col = Color(0.3, 0.3, 0.3)
	P.rod(c, Vector3(0, 0, -0.12), Vector3(0, 1.75, -0.12), 0.012)
	c.on("s", 5.0)  # terrariums on the sill counter
	for i in 3:
		m.col = Color(0.28, 0.20, 0.13)
		m.box(Vector3(-2.2 + i * 1.6, 0.92, 0.12), Vector3(-1.2 + i * 1.6, 1.02, 0.52), "soil")
		m.quad(Vector3(-2.2 + i * 1.6, 0.92, 0.53), Vector3(-1.2 + i * 1.6, 0.92, 0.53), Vector3(-1.2 + i * 1.6, 1.42, 0.53), Vector3(-2.2 + i * 1.6, 1.42, 0.53), "glass")
		H.leaves(c, Vector3(-1.7 + i * 1.6, 1.0, 0.32), 8, 0.4, i != 1)
	c.on("s", 5.0)
	P.counter(c, 6.4, 0.92, 0.6, Color(0.46, 0.34, 0.21), Color(0.13, 0.14, 0.14))
	c.on("e", 8.6)  # the vine
	for i in 9:
		var pts := []
		var u: float = c.rf(-0.3, 0.3)
		var v := 0.3
		while v < 3.1 and absf(u) < 2.4:
			pts.append(Vector3(u, v, 0.04 + 0.03 * sin(v * 5.0 + i)))
			u += c.rf(-0.32, 0.32) + (i - 4) * 0.05
			v += 0.24
		m.col = Color(0.28, 0.30, 0.14)
		m.tube(PackedVector3Array(pts), 0.016, "bark", 5)
		for p: Vector3 in pts:
			for j in 2:
				var q := p + Vector3(c.rf(-0.14, 0.14), c.rf(-0.08, 0.08), 0.03)
				var s: float = c.rf(0.06, 0.13)
				m.col = Color(0.24, 0.40, 0.14) * c.rf(0.7, 1.25)
				var a: float = c.rf(0, 6.2)
				m.quad(q, q + Vector3(cos(a - 0.6), sin(a - 0.6), 0.3) * s, q + Vector3(cos(a), sin(a), 0.1) * s * 1.7, q + Vector3(cos(a + 0.6), sin(a + 0.6), 0.3) * s, "leaf")
				m.quad(q, q + Vector3(cos(a + 0.6), sin(a + 0.6), 0.3) * s, q + Vector3(cos(a), sin(a), 0.1) * s * 1.7, q + Vector3(cos(a - 0.6), sin(a - 0.6), 0.3) * s, "leaf")
	c.at(-0.6, 8.6)
	m.col = Color(0.56, 0.30, 0.20)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.18, 0), Vector2(0.28, 0.36), Vector2(0.30, 0.36), Vector2(0.30, 0.42), Vector2(0.001, 0.38)]), 12, "plaster")
	c.light(Vector3(-0.5, 1.6, 0), Color(0.45, 1.0, 0.45), 0.9, 4.0)
	P.claim(c, "e", 8.8, 4.6)
	P.clock(c, "n", 13.4, 2.6, 4.0)
	P.posters(c, [26, 14, 1], 0.6)
	P.litter(c, 12)


static func _lab_bench(c: RefCounted, w: float, wood: Color, i: int) -> void:
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.55))
	P.counter(c, w, 0.92, 1.1, wood, Color(0.12, 0.13, 0.13))
	m.frame = keep
	if i % 2 == 0:
		P.sink(c, Vector3(w * 0.36, 0.92, 0.1), 0.4, 0.34)
	for s: float in [-0.7, 0.1]:  # gas taps
		m.col = Color(0.66, 0.52, 0.24)
		m.cyl(Vector3(s, 0.92, 0), 0.028, 0.10, "brass", 8)
		P.rod(c, Vector3(s - 0.07, 0.99, 0), Vector3(s + 0.07, 0.99, 0), 0.011, "brass")
	var liquids := [Color(0.24, 0.52, 0.34), Color(0.62, 0.40, 0.12), Color(0.22, 0.34, 0.60), Color(0.56, 0.16, 0.16), Color(0.60, 0.58, 0.24)]
	for j in 5:
		P.glassware(c, Vector3(c.rf(-w * 0.45, w * 0.2), 0.922, (0.3 if j % 2 else -0.32) + c.rf(-0.08, 0.08)), j % 3, c.pick(liquids))
	if i % 3 == 0:
		microscope(c, Vector3(-w * 0.3, 0.92, 0.3))
	for s: float in [-0.75, 0.55]:
		for z: float in [-0.95, 0.95]:
			if c.chance(0.75):
				m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(s + c.rf(-0.15, 0.15), 0, z))
				P.stool(c, 0.66)
	m.frame = keep


static func microscope(c: RefCounted, p: Vector3) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.12, 0.12, 0.13)
	m.box(p + Vector3(-0.07, 0, -0.10), p + Vector3(0.07, 0.03, 0.10), "metal")
	m.tbox(p + Vector3(0, 0.15, -0.08), Vector3(0.05, 0.26, 0.04), "metal", 0.0, 0.15)
	m.box(p + Vector3(-0.06, 0.12, -0.05), p + Vector3(0.06, 0.13, 0.07), "metal")
	m.col = Color(0.62, 0.60, 0.54)
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, -0.35), p + Vector3(0, 0.17, 0.03))
	m.cyl(Vector3.ZERO, 0.022, 0.2, "steel", 8)
	m.frame = keep


# Todd's bench is the crater. Fume hood, eye wash, reagents by colour and an experiment that is still running.
static func chemistry(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 4, 2, COLD, 1.25, 0.35)
	P.board(c, "n", 5.4, 8, 4.8)
	P.board(c, "n", 11.4, 7, 4.2)
	for i in 6:
		var x := 3.6 + (i % 3) * 5.0
		var z := 5.0 + (i / 3) * 3.0
		if i == 4:  # the crater
			c.at(x, z, 0.3)
			m.col = Color(0.15, 0.13, 0.11)
			for q in 14:
				var a := TAU * q / 14
				m.quad(Vector3(0, 0.007, 0), Vector3(cos(a), 0, sin(a)) * c.rf(1.3, 2.0) + Vector3.UP * 0.007, Vector3(cos(a + 0.45), 0, sin(a + 0.45)) * c.rf(1.2, 1.9) + Vector3.UP * 0.007, Vector3(0, 0.007, 0.001), "soil")
				m.quad(Vector3(0, 0.007, 0.001), Vector3(cos(a + 0.45), 0, sin(a + 0.45)) * 1.7 + Vector3.UP * 0.007, Vector3(cos(a), 0, sin(a)) * 1.7 + Vector3.UP * 0.007, Vector3(0, 0.007, 0), "soil")
			for q in 12:
				m.col = Color(0.14, 0.11, 0.09)
				m.tbox(Vector3(c.rf(-1.2, 1.2), 0.08, c.rf(-0.9, 0.9)), Vector3(c.rf(0.2, 0.8), 0.05, c.rf(0.08, 0.3)), "wood", c.rf(0, 3), c.rf(-0.3, 0.3))
			c.at(x + 1.1, z - 0.9, 0.6)
			m.col = Color(0.72, 0.42, 0.12)  # a pair of goggles
			m.tbox(Vector3(0, 0.03, 0), Vector3(0.16, 0.06, 0.05), "plastic", 0.4)
			continue
		c.at(x, z)
		_lab_bench(c, 3.2, Color(0.34, 0.30, 0.26), i)
	c.at(17.4, 5.4, PI * 0.5)  # the experiment that is still running
	_lab_bench(c, 2.6, Color(0.34, 0.30, 0.26), 3)
	m.col = Color(0.4, 0.4, 0.4)
	P.rod(c, Vector3(-0.9, 0.92, 0), Vector3(-0.9, 1.75, 0), 0.012)
	P.rod(c, Vector3(0.5, 0.92, 0), Vector3(0.5, 1.75, 0), 0.012)
	P.rod(c, Vector3(-0.9, 1.6, 0), Vector3(0.5, 1.6, 0), 0.010)
	var coil := PackedVector3Array()
	for i in 60:
		coil.append(Vector3(-0.35 + i * 0.011, 1.38, 0) + Vector3(0, sin(i * 0.7) * 0.06, cos(i * 0.7) * 0.06))
	m.col = Color(0.50, 0.86, 0.56)
	m.tube(coil, 0.010, "glow", 5)
	P.glassware(c, Vector3(-0.6, 1.0, 0), 0, Color(0.35, 0.95, 0.42))
	m.col = Color(0.35, 1.0, 0.45)
	m.lathe(Vector3(0.5, 0.96, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(0.09, 0.03), Vector2(0.10, 0.1), Vector2(0.03, 0.18), Vector2(0.03, 0.24)]), 12, "glow")
	c.light(Vector3(0.2, 1.7, 0.5), Color(0.40, 1.0, 0.50), 1.8, 5.5)
	c.on("w", 9.0)  # fume hood
	P.counter(c, 2.2, 0.92, 0.8, Color(0.40, 0.42, 0.40), Color(0.12, 0.13, 0.13))
	m.col = Color(0.56, 0.58, 0.54)
	for b: Array in [[-1.1, 0.92, -1.0, 2.5], [1.0, 0.92, 1.1, 2.5]]:
		m.box(Vector3(b[0], b[1], 0), Vector3(b[2], b[3], 0.8), "metal")
	m.box(Vector3(-1.1, 2.0, 0), Vector3(1.1, 2.55, 0.8), "metal")
	m.quad(Vector3(-1.0, 1.45, 0.76), Vector3(1.0, 1.45, 0.76), Vector3(1.0, 2.0, 0.76), Vector3(-1.0, 2.0, 0.76), "glass")
	m.tube(PackedVector3Array([Vector3(0, 2.55, 0.4), Vector3(0, 3.5, 0.4)]), 0.2, "steel", 12)
	for i in 4:
		P.bottle(c, Vector3(-0.8 + i * 0.2, 0.92, 0.3), c.pick([Color(0.40, 0.20, 0.08), Color(0.20, 0.30, 0.24)]))
	P.claim(c, "w", 9.0, 2.6)
	c.on("w", 1.6)  # emergency shower and eye wash
	m.col = Color(0.24, 0.48, 0.30)
	P.pipe(c, [Vector3(0, 0, 0.12), Vector3(0, 2.4, 0.12), Vector3(0, 2.4, 0.7), Vector3(0, 2.3, 0.7)], 0.025, "metal", 7)
	m.lathe(Vector3(0, 2.2, 0.7), PackedVector2Array([Vector2(0.16, 0), Vector2(0.05, 0.1)]), 12, "metal")
	m.lathe(Vector3(0, 0.95, 0.3), PackedVector2Array([Vector2(0.03, 0), Vector2(0.17, 0.08), Vector2(0.16, 0.08), Vector2(0.001, 0.02)]), 12, "steel")
	P.claim(c, "w", 1.6, 1.0)
	c.on("e", 3.4)  # reagents by colour
	P.cupboard(c, 3.0, 2.2, 0.42, Color(0.34, 0.36, 0.34), "metal", true)
	for i in 44:
		var hue := float(i % 11) / 11.0
		P.bottle(c, Vector3(-1.38 + (i % 11) * 0.27, 0.085 + (i / 11) * 0.42, 0.22), Color.from_hsv(hue, 0.6, 0.42), 0.27, 0.055)
	P.claim(c, "e", 3.4, 3.3)
	P.clock(c, "e", 9.8, 2.6, 0.07)
	c.on("s", 11.0)
	P.counter(c, 6.0, 0.92, 0.6, Color(0.34, 0.30, 0.26), Color(0.12, 0.13, 0.13))
	for i in 9:
		P.glassware(c, Vector3(-2.6 + i * 0.6, 0.922, 0.28), i % 3, c.pick([Color(0.24, 0.52, 0.34), Color(0.62, 0.40, 0.12), Color(0.56, 0.16, 0.16)]))
	P.posters(c, [24, 3, 21, 6], 0.55)
	P.litter(c, 14)


# Twelve flour-sack babies in cots, one missing. Everything knee-high and in primary colours; the best-defended room in the school.
static func child_dev(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 2, WARM, 1.4, 0.25)
	c.at(5.6, 5.4)
	var rug := [Color(0.60, 0.22, 0.18), Color(0.66, 0.52, 0.20), Color(0.24, 0.42, 0.50), Color(0.34, 0.48, 0.28)]
	for r in 4:
		m.col = rug[r]
		m.lathe(Vector3(0, 0.004 + r * 0.004, 0), PackedVector2Array([Vector2(2.6 - r * 0.6, 0), Vector2(0.001, 0.001)]), 28, "carpet")
	for i in 12:
		c.at(0.9 + (i % 6) * 1.35, 9.9 - (i / 6) * 1.5)
		if i == 8:
			m.frame = m.frame * Transform3D(Basis(Vector3.BACK, 1.3), Vector3(0.3, 0.3, 0))
		_cot(c, i != 8, rug[i % 4])
	for t in 2:  # tiny tables
		c.at(2.6 + t * 5.6, 2.6, 0.2 - t * 0.5)
		P.table(c, 1.3, 0.8, 0.5, rug[t], rug[t + 1])
		for i in 5:
			m.col = rug[i % 4]
			m.tbox(Vector3(c.rf(-0.4, 0.4), 0.54, c.rf(-0.25, 0.25)), Vector3(0.08, 0.08, 0.08), "wood", c.rf(0, 1))
		var keep := m.frame
		for i in 3:
			m.frame = keep * Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * 0.68), Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * -0.85)
			P.chair(c, rug[(i + t) % 4], false)
		m.frame = keep
	c.on("w", 4.6)
	P.bookcase(c, 2.6, 1.0, 0.35, 0.5, Color(0.62, 0.48, 0.28))
	P.claim(c, "w", 4.6, 2.8)
	for i in 3:
		m.frame = c.wall_xf("w") * Transform3D(Basis.IDENTITY, Vector3(3.8 + i * 0.7, 1.03, 0.2))
		_bear(c, [Color(0.44, 0.28, 0.16), Color(0.58, 0.46, 0.32), Color(0.30, 0.30, 0.34)][i])
	c.on("e", 5.0, 1.0)
	for i in 14:  # hand prints
		m.col = c.pick(rug)
		var p := Vector3(-2.0 + (i % 7) * 0.62, 0.2 + (i / 7) * 0.55 + c.rf(-0.08, 0.08), 0.004)
		m.tbox(p, Vector3(0.10, 0.10, 0.003), "paint")
		for f in 4:
			m.tbox(p + Vector3(-0.045 + f * 0.03, 0.085, 0), Vector3(0.018, 0.08, 0.003), "paint")
		m.tbox(p + Vector3(0.075, 0.02, 0), Vector3(0.06, 0.02, 0.003), "paint", 0.0, 0.0, 0.6)
	P.claim(c, "e", 5.0, 4.8)
	c.on("e", 5.0, 2.35)
	P.text(c, "MINE IS 5 LBS AND BRAVE", "marker", 0.2, Color(0.30, 0.18, 0.14), 0.004, "dark")
	c.at(10.4, 1.2, -0.6)
	P.barrier(c)
	P.posters(c, [20, 21, 1], 0.45)
	P.litter(c, 8)


static func _cot(c: RefCounted, baby: bool, col: Color) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.66, 0.54, 0.36)
	for x: float in [-0.5, 0.47]:
		for z: float in [-0.28, 0.25]:
			m.box(Vector3(x, 0, z), Vector3(x + 0.035, 0.72, z + 0.035), "wood", false)
	for z: float in [-0.265, 0.265]:
		m.box(Vector3(-0.5, 0.68, z - 0.015), Vector3(0.5, 0.71, z + 0.015), "wood")
		m.box(Vector3(-0.5, 0.30, z - 0.015), Vector3(0.5, 0.33, z + 0.015), "wood")
		for i in 8:
			m.box(Vector3(-0.42 + i * 0.12, 0.32, z - 0.007), Vector3(-0.405 + i * 0.12, 0.69, z + 0.007), "wood", false)
	m.col = Color(0.72, 0.68, 0.58)
	m.box(Vector3(-0.47, 0.33, -0.25), Vector3(0.47, 0.41, 0.25), "cloth")
	if baby:
		m.col = Color(0.74, 0.68, 0.54)
		m.tbox(Vector3(-0.05, 0.49, 0), Vector3(0.36, 0.15, 0.22), "cloth")
		m.col = col
		m.tbox(Vector3(0.08, 0.50, 0), Vector3(0.26, 0.17, 0.25), "cloth")
		m.col = Color(0.08, 0.07, 0.06)
		for z: float in [-0.04, 0.04]:
			m.tbox(Vector3(-0.17, 0.567, z), Vector3(0.018, 0.004, 0.018), "dark")
	c.solid(Vector3(-0.5, 0, -0.28), Vector3(0.5, 0.7, 0.28))


static func _bear(c: RefCounted, col: Color) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = col
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.06, 0), Vector2(0.10, 0.06), Vector2(0.09, 0.15), Vector2(0.05, 0.19), Vector2(0.075, 0.24), Vector2(0.07, 0.31), Vector2(0.001, 0.34)]), 10, "cloth")
	for s: float in [-1.0, 1.0]:
		m.tbox(Vector3(s * 0.055, 0.33, 0), Vector3(0.05, 0.05, 0.025), "cloth")
		m.tube(PackedVector3Array([Vector3(s * 0.07, 0.03, 0.04), Vector3(s * 0.10, 0.03, 0.17)]), 0.035, "cloth", 6)
		m.tube(PackedVector3Array([Vector3(s * 0.08, 0.16, 0.0), Vector3(s * 0.14, 0.08, 0.06)]), 0.025, "cloth", 6)
	m.col = Color(0.05, 0.05, 0.05)
	for s: float in [-0.025, 0.025]:
		m.tbox(Vector3(s, 0.27, 0.07), Vector3(0.014, 0.014, 0.01), "dark")
