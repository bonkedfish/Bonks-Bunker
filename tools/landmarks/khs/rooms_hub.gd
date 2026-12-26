# RoomsHub - D-218 lobby, cafeteria, kitchen and the small rooms west of the hall beside them: one function per room of the plan. x, z run from the room's
# north-west corner. Depends on: KhsCtx, KhsProps, KhsHalls, KhsStairs, RoomsNorth, RoomsSouth (shared pieces).
extends RefCounted

const P := preload("res://tools/landmarks/khs/khs_props.gd")
const H := preload("res://tools/landmarks/khs/khs_halls.gd")
const N := preload("res://tools/landmarks/khs/rooms_north.gd")
const S := preload("res://tools/landmarks/khs/rooms_south.gd")
const Stairs := preload("res://tools/landmarks/khs/khs_stairs.gd")
const WARM := Color(1.0, 0.80, 0.52)
const TUBE := Color(1.0, 0.93, 0.78)
const COLD := Color(0.82, 0.93, 0.95)
const BLUE := Color(0.16, 0.25, 0.50)
const GOLD := Color(0.70, 0.54, 0.20)


# Two storeys of light: the grand stair to the gallery, the paw in the terrazzo, class banners, the reception desk, Hunter's welcome.
static func lobby(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var U := 4.2
	var zc: float = -25.0 - c.z0
	# the stair: 2 flights west to the gallery at x 0
	var top := 1.6
	c.at(0, zc)
	Stairs.flight(c, Vector3(12.6, 0, 0), Vector3(8.6, 2.1, 0), 4.6, "terrazzo", Color(0.74, 0.68, 0.57), "stone", Color(0.70, 0.64, 0.54))
	Stairs.flight(c, Vector3(5.7, 2.1, 0), Vector3(top, U, 0), 4.6, "terrazzo", Color(0.74, 0.68, 0.57), "stone", Color(0.70, 0.64, 0.54))
	m.col = Color(0.70, 0.64, 0.54)
	m.box(Vector3(5.6, 1.8, -2.36), Vector3(8.6, 2.09, 2.36), "stone")
	m.box(Vector3(-0.15, U - 0.3, -2.36), Vector3(top, U - 0.01, 2.36), "stone")
	m.col = Color(0.74, 0.68, 0.57)
	m.flat(5.6, -2.36, 8.6, 2.36, 2.1, "terrazzo")
	m.flat(-0.15, -2.36, top, 2.36, U, "terrazzo")
	c.solid(Vector3(5.3, 1.8, -2.35), Vector3(8.95, 2.1, 2.35))
	c.solid(Vector3(-0.15, U - 0.3, -2.35), Vector3(top + 0.34, U, 2.35))
	for s: float in [-1.0, 1.0]:  # side walls below, brass rail above, lamps on the newels
		m.col = BLUE.lerp(Color(0.6, 0.6, 0.6), 0.2)
		m.box(Vector3(5.7, 0, s * 2.3 - 0.06), Vector3(8.5, 1.8, s * 2.3 + 0.06), "tile", false)
		m.box(Vector3(top, 0, s * 2.3 - 0.06), Vector3(5.7, 1.75, s * 2.3 + 0.06), "tile", false)
		c.solid(Vector3(top, 0, s * 2.3 - 0.06), Vector3(8.5, 1.8, s * 2.3 + 0.06))
		Stairs.handrail(c, PackedVector3Array([Vector3(12.5, 0.05, s * 2.25), Vector3(8.6, 2.1, s * 2.25), Vector3(5.7, 2.1, s * 2.25), Vector3(top, U, s * 2.25), Vector3(0.0, U, s * 2.25)]), 1.0, Color(0.66, 0.50, 0.22))
		m.col = Color(0.70, 0.64, 0.54)
		m.box(Vector3(12.5, 0, s * 2.45 - 0.2), Vector3(12.9, 1.15, s * 2.45 + 0.2), "stone")
		c.solid(Vector3(12.5, 0, s * 2.45 - 0.2), Vector3(12.9, 1.15, s * 2.45 + 0.2))
		m.col = Color(0.30, 0.26, 0.18)
		P.rod(c, Vector3(12.7, 1.15, s * 2.45), Vector3(12.7, 1.75, s * 2.45), 0.03, "brass", 8)
		m.col = Color(1.0, 0.84, 0.56)
		m.lathe(Vector3(12.7, 1.72, s * 2.45), PackedVector2Array([Vector2(0.05, 0), Vector2(0.15, 0.08), Vector2(0.17, 0.18), Vector2(0.11, 0.3), Vector2(0.001, 0.33)]), 14, "lamp")
		c.light(Vector3(12.9, 2.2, s * 2.6), WARM, 1.6, 7.0)
	m.col = Color(0.12, 0.12, 0.12)
	m.box(Vector3(5.64, 0, -0.9), Vector3(5.72, 1.7, 0.9), "metal")
	floor_bands(c, [[14.5, 2.2, c.w - 1.6, c.l - 1.6], [18.6, 6.2, c.w - 5.6, c.l - 5.6]], BLUE * 1.1, GOLD)
	c.at(c.w - 2.4, zc)  # mats, two metal detectors, the search table and what it found
	m.col = Color(0.13, 0.13, 0.14)
	m.box(Vector3(-1.9, 0, -2.5), Vector3(1.9, 0.014, 2.5), "rubber")
	for z: float in [-1.5, 1.5]:
		c.at(38.6, zc + z)
		m.col = Color(0.56, 0.55, 0.50)
		for s: float in [-0.62, 0.62]:
			m.box(Vector3(-0.3, 0, s - 0.09), Vector3(0.3, 2.15, s + 0.09), "plastic")
			c.solid(Vector3(-0.3, 0, s - 0.09), Vector3(0.3, 2.15, s + 0.09))
		m.box(Vector3(-0.3, 2.15, -0.71), Vector3(0.3, 2.42, 0.71), "plastic")
		m.col = Color(1.0, 0.2, 0.12) if z > 0.0 else Color(0.3, 1.0, 0.4)
		m.box(Vector3(0.3, 2.22, -0.2), Vector3(0.31, 2.34, 0.2), "lamp")
	c.at(38.4, zc + 4.2, PI * 0.5)
	P.table(c, 2.4, 0.9, 0.85, Color(0.44, 0.45, 0.43), Color(0.36, 0.36, 0.36), true, "steel")
	c.model("pp_backpack", Vector3(-0.7, 0.85, 0), 0.5, 0.9, false)
	for i in 9:
		P.box_card(c, Vector3(-1.0 + (i % 4) * 0.62, 0.0 if i < 8 else 0.85, 1.0 + 0.55 * (i / 4)), Vector3(0.5, 0.36, 0.42), c.rf(-0.2, 0.2))
	c.solid(Vector3(-1.3, 0, 0.7), Vector3(1.2, 0.4, 1.9))
	for i in 4:  # the queue to reception
		for j in 5:
			c.at(24.6 + j * 1.9, 21.2 + i * 1.3)
			m.col = Color(0.20, 0.20, 0.21)
			m.cyl(Vector3.ZERO, 0.17, 0.03, "metal", 10)
			P.rod(c, Vector3.ZERO, Vector3(0, 0.98, 0), 0.022, "steel", 6)
			if j < 4 and not (i == 1 and j == 2):
				m.col = Color(0.44, 0.13, 0.11)
				m.tube(m.swag(Vector3(0, 0.92, 0), Vector3(1.9, 0.92, 0), 0.14, 6), 0.02, "cloth", 5)
	for a: Array in [[17.6, 6.4, 0.0], [31.4, 6.0, PI]]:  # sofas on rugs
		c.at(a[0] + 1.6, a[1], a[2])
		m.col = Color(0.40, 0.17, 0.14)
		m.box(Vector3(-2.4, 0, -1.5), Vector3(2.4, 0.012, 1.7), "carpet")
		c.model("sofa_02", Vector3(0, 0, -0.9))
		c.model("CoffeeTable_01", Vector3(0, 0, 0.5))
	# the emblem in the floor
	c.at(25.0, zc)
	for r: Array in [[3.4, GOLD, "terrazzo", 0.003], [3.2, BLUE, "terrazzo", 0.005], [2.45, Color(0.78, 0.72, 0.60), "terrazzo", 0.007], [2.35, BLUE * 0.9, "terrazzo", 0.009]]:
		m.col = r[1]
		m.lathe(Vector3(0, r[3], 0), PackedVector2Array([Vector2(r[0], 0), Vector2(0.001, 0.0005)]), 40, r[2])
	m.col = GOLD * 1.15
	for q: Array in [[0.0, 0.45, 1.05, 0.80], [-1.15, -0.55, 0.36, 0.50], [-0.42, -1.10, 0.38, 0.54], [0.42, -1.10, 0.38, 0.54], [1.15, -0.55, 0.36, 0.50]]:
		var keep := m.frame
		m.frame = keep * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(q[2], 1, q[3])), Vector3(q[1], 0.012, -q[0]))
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.0, 0), Vector2(0.001, 0.001)]), 20, "terrazzo")
		m.frame = keep
	# reception: a curved counter under the sign
	c.at(17.5, c.l - 3.6)
	for i in 7:
		var a := -0.75 + i * 0.25
		var keep2 := m.frame
		m.frame = keep2 * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 3.4, 0, cos(a) * 3.4 - 3.2) * Vector3(1, 1, -1)) * Transform3D(Basis(Vector3.UP, PI - 2.0 * a), Vector3.ZERO)
		m.col = Color(0.46, 0.31, 0.18)
		m.box(Vector3(-0.44, 0, -0.25), Vector3(0.44, 1.02, 0.25), "panel")
		m.col = Color(0.62, 0.56, 0.46)
		m.box(Vector3(-0.47, 1.02, -0.32), Vector3(0.47, 1.07, 0.32), "stone")
		c.solid(Vector3(-0.44, 0, -0.25), Vector3(0.44, 1.05, 0.25))
		if i == 2:
			P.sheet(c, Vector3(0, 1.072, 0), 16, 0.24, 0.3)
		if i == 4:
			m.col = Color(0.70, 0.54, 0.22)
			m.lathe(Vector3(0, 1.07, 0.1), PackedVector2Array([Vector2(0.06, 0), Vector2(0.05, 0.03), Vector2(0.02, 0.05), Vector2(0.001, 0.06)]), 12, "brass")
		m.frame = keep2
	for x: float in [21.0, 30.0]:  # benches and planters round the emblem
		for z: float in [5.0, c.l - 7.2]:
			c.at(x, z, 0.0 if z < 9.0 else PI)
			H.bench(c, 2.4)
			c.at(x + 1.75, z)
			H.planter(c, 0.32, x > 25.0)
	# hanging class banners
	var cols := [BLUE, GOLD, Color(0.48, 0.18, 0.20), Color(0.20, 0.36, 0.30)]
	for i in 4:
		H.banner(c, 17.0 + i * 6.2, 9.0, 0.06 * (i - 1.5), 1.5, 2.6, cols[i], [0, 11, 30, 33][i])
	# Hunter's additions
	c.at(37.4, 4.6, -0.5)
	P.barrier(c, 2.4, 5)
	c.at(39.4, 7.0, -1.2)
	P.barrier(c, 2.0, 4)
	c.at(38.0, c.l - 5.0, -2.4)
	P.barrier(c, 2.4, 5)
	c.on("n", 38.0, 2.0)
	P.text(c, "ALL VISITORS MUST\nBE COLLECTED", "stencil", 0.42, Color(0.48, 0.08, 0.06), 0.004, "dark")
	P.claim(c, "n", 38.0, 6.0)
	P.notices(c, "n", 11.0, 3.0, 1.3)
	H.trophy_case(c, "n", 5.6, 3.6)
	P.clock(c, "n", 30.6, 3.2, 8.2)
	# columns and big lamps
	for x: float in [14.5, 29.5, 44.0]:
		for z: float in [2.2, c.l - 1.6]:
			if z > 20.0 and x > 40.0:
				continue
			column(c, x, z, c.ceil_y)
	for x: float in [20.0, 33.0]:
		for z: float in [9.0, 22.5]:
			ring_lamp(c, x, z, 2.2, 1.5)
	c.at(4.0, 6.0, 0.0, 6.0)
	c.light(Vector3.ZERO, TUBE, 1.4, 9.0)
	c.at(4.0, c.l - 6.0, 0.0, 6.0)
	c.light(Vector3.ZERO, TUBE, 1.4, 9.0)
	P.litter(c, 40)
	P.posters(c, [0, 19, 36, 17, 18], 0.6)


# Coloured bands let into a floor: a double line round each rectangle [x0, z0, x1, z1].
static func floor_bands(c: RefCounted, rects: Array, a: Color, b: Color) -> void:
	c.at(0, 0)
	for r: Array in rects:
		for l: Array in [[0.0, 0.42, a], [0.52, 0.12, b]]:
			var o: float = l[0]
			var w: float = l[1]
			c.m.col = l[2]
			for q: Array in [[r[0] + o, r[1] + o, r[2] - o, r[1] + o + w], [r[0] + o, r[3] - o - w, r[2] - o, r[3] - o], [r[0] + o, r[1] + o + w, r[0] + o + w, r[3] - o - w], [r[2] - o - w, r[1] + o + w, r[2] - o, r[3] - o - w]]:
				c.m.flat(q[0], q[1], q[2], q[3], 0.004, "terrazzo")


static func column(c: RefCounted, x: float, z: float, h: float) -> void:
	var m: CasinoRoomMesh = c.m
	c.at(x, z)
	m.col = BLUE.lerp(Color(0.6, 0.6, 0.6), 0.15)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.34, 0), Vector2(0.34, 0.25), Vector2(0.30, 0.30), Vector2(0.30, 2.5)]), 18, "tile")
	m.col = Color(0.78, 0.73, 0.62)
	m.lathe(Vector3(0, 2.5, 0), PackedVector2Array([Vector2(0.32, 0), Vector2(0.32, 0.1), Vector2(0.28, 0.12), Vector2(0.28, h - 3.1), Vector2(0.42, h - 2.7), Vector2(0.44, h - 2.5)]), 18, "paint")
	c.solid(Vector3(-0.3, 0, -0.3), Vector3(0.3, h, 0.3))


# A hoop of milk-glass globes on rods.
static func ring_lamp(c: RefCounted, x: float, z: float, drop: float, r: float, energy := 2.6) -> void:
	var m: CasinoRoomMesh = c.m
	c.at(x, z, 0.0, c.ceil_y - drop)
	m.col = Color(0.62, 0.47, 0.20)
	m.ring(Vector3.ZERO, r, 0.035, "brass", 32)
	for i in 3:
		P.rod(c, Vector3(cos(i * 2.094) * r, 0, sin(i * 2.094) * r), Vector3(0, drop - 0.05, 0), 0.010, "brass", 4)
	for i in 8:
		var a := TAU * i / 8
		var dead := i == 3 or i == 6
		m.col = Color(1.0, 0.86, 0.60) if not dead else Color(0.42, 0.40, 0.34)
		m.lathe(Vector3(cos(a) * r, -0.26, sin(a) * r), PackedVector2Array([Vector2(0.001, 0), Vector2(0.10, 0.05), Vector2(0.13, 0.13), Vector2(0.09, 0.22), Vector2(0.03, 0.26)]), 10, "lamp" if not dead else "plastic")
	c.light(Vector3(0, -0.7, 0), Color(1.0, 0.86, 0.62), energy, 12.0)


# Folding tables with round stools in two seas, the food fight that became a barricade, a stage for announcements, daylight from the east.
static func cafeteria(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for x: float in [8.0, 23.0, 38.0]:
		for z: float in [8.5, 24.5]:
			ring_lamp(c, x, z, 2.4, 1.9, 3.0)
	floor_bands(c, [[2.6, 5.0, c.w - 2.6, c.l - 3.6]], Color(0.22, 0.30, 0.46), Color(0.58, 0.45, 0.18))
	for r in 5:
		for i in 6:
			var x: float = 5.4 + i * 7.0
			var z: float = 6.6 + r * 5.0
			if (r in [1, 2] and i in [2, 3]) or (r == 4 and i == 0) or (r == 2 and i == 5):
				continue
			c.at(x + c.rf(-0.4, 0.4), z + c.rf(-0.3, 0.3), c.rf(-0.12, 0.12) if c.chance(0.75) else c.rf(-0.5, 0.5))
			lunch_table(c, [Color(0.24, 0.36, 0.56), Color(0.66, 0.52, 0.22), Color(0.56, 0.26, 0.18)][(i + r) % 3])
	for i in 4:  # the barricade in the middle: tables on end
		c.at(21.5 + i * 1.6, 15.4 + 0.5 * (i % 2), c.rf(-0.25, 0.25))
		m.frame = m.frame * Transform3D(Basis(Vector3.BACK, PI * 0.5 + c.rf(-0.08, 0.08)), Vector3(0, 1.25, 0))
		m.col = [Color(0.24, 0.36, 0.56), Color(0.66, 0.52, 0.22)][i % 2]
		m.box(Vector3(-1.25, -0.02, -0.4), Vector3(1.25, 0.02, 0.4), "plastic")
	c.at(23.9, 15.6)
	c.solid(Vector3(-3.2, 0, -0.5), Vector3(3.2, 2.2, 0.6))
	for i in 3:
		c.at(21.2 + i * 1.9, 17.0, c.rf(-0.4, 0.4))
		P.bones(c, c.pick([Color(0.44, 0.20, 0.17), Color(0.26, 0.32, 0.44), Color(0.50, 0.44, 0.30)]))
	for x: float in [-9.0, -6.6, 7.4, 9.8]:  # tray racks and bins at the lobby wall
		c.at(23.0 + x, c.l - 0.7)
		m.col = Color(0.34, 0.28, 0.20)
		m.box(Vector3(-0.45, 0, -0.35), Vector3(0.45, 1.15, 0.35), "panel")
		m.col = Color(0.14, 0.14, 0.14)
		m.box(Vector3(-0.3, 0.8, -0.36), Vector3(0.3, 1.0, -0.33), "metal")
		m.col = Color(0.56, 0.34, 0.18)
		for t in 5:
			m.box(Vector3(-0.24, 1.15 + t * 0.022, -0.17), Vector3(0.24, 1.168 + t * 0.022, 0.17), "plastic")
		c.solid(Vector3(-0.45, 0, -0.35), Vector3(0.45, 1.15, 0.35))
	c.on("n", 23.0, 0.0)  # the serving line: hoods and menu boards over the counter opening
	m.col = Color(0.52, 0.53, 0.51)
	m.box(Vector3(-13.0, 1.03, 0.0), Vector3(13.0, 1.07, 0.75), "steel")
	for i in 3:
		P.rod(c, Vector3(-13.0, 0.92, 0.55 + i * 0.12), Vector3(13.0, 0.92, 0.55 + i * 0.12), 0.018, "steel", 6)
	for i in 9:
		m.box(Vector3(-13.0 + i * 3.2, 0.0, 0.6), Vector3(-12.92 + i * 3.2, 1.03, 0.68), "steel", false)
	c.solid(Vector3(-13.0, 0.85, 0.0), Vector3(13.0, 1.07, 0.85))
	for i in 5:
		c.on("n", 23.0 - 10.0 + i * 5.0, 2.75)
		m.col = Color(0.10, 0.10, 0.11)
		m.box(Vector3(-2.1, -0.1, 0.0), Vector3(2.1, 1.05, 0.08), "metal")
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.082))
		m.quad(Vector3(-2.0, 0, 0), Vector3(2.0, 0, 0), Vector3(2.0, 0.98, 0), Vector3(-2.0, 0.98, 0), "boards", c.cell([5, 12, 5, 4, 15][i], 2, 8))
	P.claim(c, "n", 23.0, 28.0)
	c.on("s", 9.0, 4.6)
	P.text(c, "EAT  LEARN  REPEAT", "righteous", 0.75, Color(0.68, 0.52, 0.20), 0.05, "paint")
	c.on("s", 36.0, 4.6)
	P.text(c, "CLASS OF 2021", "alfa_slab", 0.6, BLUE * 1.3, 0.05, "paint")
	H.fountain(c, "w", 13.0)
	for x: float in [15.5, 30.5]:
		for z: float in [11.5, 21.5]:
			column(c, x, z, c.ceil_y)
	P.notices(c, "s", 5.0, 3.0, 1.3)
	P.clock(c, "s", 21.0, 3.6, 11.9)
	P.posters(c, [13, 27, 37, 21, 1, 15, 34], 0.7)
	for x: float in [15.6, 30.4]:  # salad bars, long past salad
		c.at(x, 3.4)
		m.col = Color(0.42, 0.29, 0.18)
		m.box(Vector3(-1.5, 0, -0.5), Vector3(1.5, 0.85, 0.5), "panel")
		m.col = Color(0.50, 0.51, 0.49)
		m.box(Vector3(-1.6, 0.85, -0.6), Vector3(1.6, 0.9, 0.6), "steel")
		for i in 8:
			m.col = c.pick([Color(0.24, 0.30, 0.13), Color(0.36, 0.22, 0.10), Color(0.12, 0.11, 0.09)])
			m.box(Vector3(-1.45 + (i % 4) * 0.74, 0.885, -0.42 + (i / 4) * 0.44), Vector3(-0.83 + (i % 4) * 0.74, 0.91, -0.04 + (i / 4) * 0.44), "soil")
		m.quad(Vector3(-1.6, 1.15, 0.55), Vector3(1.6, 1.15, 0.55), Vector3(1.6, 1.5, 0.15), Vector3(-1.6, 1.5, 0.15), "glass")
		for s: float in [-1.55, 1.55]:
			P.rod(c, Vector3(s, 0.9, 0), Vector3(s, 1.55, 0), 0.02)
		m.box(Vector3(-1.6, 1.52, -0.2), Vector3(1.6, 1.56, 0.2), "steel")
		c.solid(Vector3(-1.6, 0, -0.6), Vector3(1.6, 0.9, 0.6))
	for i in 3:
		c.on("e", 6.4 + i * 1.5)
		c.model("pp_vending" if i % 2 else "pp_vending_b", Vector3(0, 0, 0.4))
	c.light(Vector3(-1.5, 1.4, 1.4), Color(0.6, 0.8, 1.0), 1.0, 5.0)
	for i in 4:  # house banners from the ceiling
		H.banner(c, 4.0 + i * 12.4, 17.0, PI * 0.5, 2.2, 1.5, [BLUE, GOLD, Color(0.46, 0.17, 0.18), Color(0.19, 0.34, 0.28)][i], [0, 13, 30, 33][i])
	for i in 40:  # trays and what was on them
		c.at(c.rf(2, c.w - 2), c.rf(3, c.l - 3), c.rf(0, 6), 0.008)
		m.col = c.pick([Color(0.56, 0.34, 0.18), Color(0.30, 0.40, 0.34)])
		m.box(Vector3(-0.2, 0, -0.15), Vector3(0.2, 0.02, 0.15), "plastic")
		m.col = Color(0.46, 0.30, 0.18)
		m.box(Vector3(-0.1, 0.02, -0.08), Vector3(0.02, 0.05, 0.04), "plaster")
	P.litter(c, 40)


static func lunch_table(c: RefCounted, col: Color) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.62, 0.58, 0.48)
	m.box(Vector3(-1.8, 0.72, -0.38), Vector3(1.8, 0.755, 0.38), "lino1")
	m.col = Color(0.10, 0.10, 0.10)
	m.box(Vector3(-1.82, 0.715, -0.40), Vector3(1.82, 0.745, 0.40), "rubber")
	m.col = Color(0.36, 0.37, 0.37)
	for x: float in [-1.35, -0.45, 0.45, 1.35]:
		P.pipe(c, [Vector3(x, 0.05, -0.72), Vector3(x, 0.10, 0), Vector3(x, 0.05, 0.72)], 0.022, "steel", 4)
		P.rod(c, Vector3(x, 0.08, 0), Vector3(x, 0.72, 0), 0.026, "steel", 4)
		for z: float in [-0.7, 0.7]:
			P.rod(c, Vector3(x, 0.08, z), Vector3(x, 0.44, z), 0.02, "steel", 4)
	m.col = col
	for x: float in [-1.35, -0.45, 0.45, 1.35]:
		for z: float in [-0.7, 0.7]:
			m.lathe(Vector3(x, 0.43, z), PackedVector2Array([Vector2(0.17, 0), Vector2(0.17, 0.03), Vector2(0.001, 0.035)]), 9, "plastic")
	if c.chance(0.6):
		m.col = Color(0.56, 0.34, 0.18)
		m.tbox(Vector3(c.rf(-1.2, 1.2), 0.765, 0.15), Vector3(0.4, 0.02, 0.3), "plastic", 0.2)
	if c.chance(0.5):
		P.bottle(c, Vector3(c.rf(-1.4, 1.4), 0.755, c.rf(-0.2, 0.2)), Color(0.50, 0.20, 0.12), 0.2)
	c.solid(Vector3(-1.8, 0, -0.38), Vector3(1.8, 0.75, 0.38))
	c.solid(Vector3(-1.5, 0, -0.85), Vector3(1.5, 0.45, 0.85))


# Big Darlene's kitchen: ranges under a hood, a row of kettles still on, meat hooks, and the clean-plate club on the wall.
static func kitchen(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for x: float in [6.0, 15.0, 24.0, 33.0, 41.0]:
		P.troffer(c, x, 9.4, true, 1 if x == 24.0 else 0, Color(0.90, 1.0, 0.84), 1.7, 9.0)
	for x: float in [13.0, 31.0]:
		P.troffer(c, x, 3.2, true, 0, Color(1.0, 0.75, 0.45), 1.6, 8.0)
	for h in 2:  # two hot lines, back to back, with a hood over each
		var cx := 14.6 + h * 16.6
		c.at(cx, 5.2)
		for i in 4:
			var keep := m.frame
			for f: float in [0.0, 1.0]:
				m.frame = keep * Transform3D(Basis(Vector3.UP, PI * f), Vector3(-2.7 + i * 1.8, 0, 0.0))
				if (i + h) % 3 == 1:
					_kettle(c, f == 0.0)
				else:
					_range(c)
			m.frame = keep
		m.col = Color(0.50, 0.51, 0.49)
		for z: float in [-1.0, 1.0]:
			m.quad(Vector3(-3.9 * z, 2.1, z * 1.15), Vector3(3.9 * z, 2.1, z * 1.15), Vector3(3.6 * z, 2.95, z * 0.5), Vector3(-3.6 * z, 2.95, z * 0.5), "steel")
		m.box(Vector3(-3.9, 2.0, -1.15), Vector3(3.9, 2.1, 1.15), "steel")
		m.box(Vector3(-3.6, 2.9, -0.5), Vector3(3.6, 3.4, 0.5), "steel")
		m.col = Color(1.0, 0.62, 0.30)
		m.box(Vector3(-3.0, 1.98, -0.08), Vector3(3.0, 2.0, 0.08), "lamp")
		for i in 12:  # pans on a rail
			m.col = c.pick([Color(0.44, 0.44, 0.42), Color(0.52, 0.32, 0.20), Color(0.18, 0.18, 0.18)])
			var x := -3.6 + i * 0.64
			P.rod(c, Vector3(x, 1.98, 1.2), Vector3(x, 1.72, 1.2), 0.012)
			var k2 := m.frame
			m.frame = k2 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 1.56, 1.17))
			m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0), Vector2(0.14, 0.0), Vector2(0.17, 0.06)]), 14, "steel")
			m.frame = k2
	for i in 4:  # prep tables behind the serving opening
		c.at(9.0 + i * 8.0, 9.7)
		P.table(c, 2.6, 0.8, 0.9, Color(0.50, 0.51, 0.49), Color(0.4, 0.4, 0.4), true, "steel")
		m.box(Vector3(-1.25, 0.25, -0.35), Vector3(1.25, 0.28, 0.35), "steel")
		for j in 3:
			m.col = c.pick([Color(0.44, 0.44, 0.42), Color(0.56, 0.36, 0.22)])
			var r: float = c.rf(0.12, 0.2)
			m.lathe(Vector3(-0.9 + j * 0.8, 0.9 if j != 1 else 0.28, 0), PackedVector2Array([Vector2(r, 0), Vector2(r, r * 1.3), Vector2(r * 0.9, r * 1.3), Vector2(r * 0.88, 0.02), Vector2(0.001, 0.02)]), 14, "steel")
		if i == 1:
			m.col = Color(0.42, 0.11, 0.09)
			for j in 5:
				m.tbox(Vector3(0.3 + j * 0.18, 0.94, c.rf(-0.2, 0.2)), Vector3(0.22, 0.08, 0.14), "leather", c.rf(0, 3))
			m.col = Color(0.52, 0.52, 0.50)
			m.tbox(Vector3(-0.35, 1.0, 0.1), Vector3(0.05, 0.22, 0.30), "steel", 0.3, 0.0, 0.2)
	c.on("e", 6.0)
	P.counter(c, 5.0, 0.9, 0.7, Color(0.44, 0.45, 0.43), Color(0.50, 0.51, 0.49), "steel")
	for i in 3:
		P.sink(c, Vector3(-1.6 + i * 1.3, 0.9, 0.36), 1.0, 0.5)
	P.claim(c, "e", 6.0, 5.4)
	c.on("w", 6.0, 0.0)  # the freezer door
	m.col = Color(0.56, 0.58, 0.56)
	m.box(Vector3(-1.2, 0, 0), Vector3(1.2, 2.3, 0.12), "steel")
	m.box(Vector3(0.6, 0.9, 0.12), Vector3(0.9, 1.3, 0.2), "steel")
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.6, 0.122))
	P.text(c, "DARLENE'S\nDO NOT", "marker", 0.18, Color(0.50, 0.08, 0.06), 0.003, "dark")
	P.claim(c, "w", 6.0, 3.0)
	c.at(5.4, 3.4, 0.0, 3.3)  # hooks on a track
	m.col = Color(0.4, 0.4, 0.4)
	P.rod(c, Vector3(-3.6, 0, 0), Vector3(3.6, 0, 0), 0.03, "steel", 6)
	for i in 6:
		var x := -3.0 + i * 1.2
		m.col = Color(0.42, 0.42, 0.40)
		P.pipe(c, [Vector3(x, 0, 0), Vector3(x, -0.4, 0), Vector3(x + 0.07, -0.5, 0), Vector3(x + 0.12, -0.42, 0)], 0.012)
		if i % 3 == 1:
			m.col = Color(0.44, 0.15, 0.11)
			m.lathe(Vector3(x + 0.05, -1.5, 0), PackedVector2Array([Vector2(0.08, 0), Vector2(0.18, 0.2), Vector2(0.16, 0.6), Vector2(0.09, 0.95), Vector2(0.001, 1.05)]), 10, "leather")
	for u: float in [12.0, 17.0, 29.0, 34.0]:  # racks of pots, sacks and tins along the hall wall
		c.on("n", u)
		m.col = Color(0.46, 0.46, 0.44)
		for y in 4:
			m.box(Vector3(-1.9, 0.18 + y * 0.55, 0.02), Vector3(1.9, 0.21 + y * 0.55, 0.6), "steel")
		for s: float in [-1.9, 1.86]:
			for z: float in [0.02, 0.56]:
				m.box(Vector3(s, 0, z), Vector3(s + 0.04, 2.1, z + 0.04), "steel", false)
		for i in 20:
			if c.chance(0.15):
				continue
			var p := Vector3(-1.6 + (i % 5) * 0.8, 0.21 + (i / 5) * 0.55, 0.31)
			if i % 3 == 0:
				m.col = Color(0.54, 0.47, 0.34)
				m.lathe(p, PackedVector2Array([Vector2(0.2, 0), Vector2(0.25, 0.1), Vector2(0.2, 0.3), Vector2(0.06, 0.36), Vector2(0.001, 0.4)]), 8, "cloth")
			else:
				m.col = c.pick([Color(0.46, 0.46, 0.44), Color(0.46, 0.20, 0.13), Color(0.50, 0.42, 0.20)])
				m.cyl(p, 0.17, 0.3, "steel", 11)
		c.solid(Vector3(-1.9, 0, 0), Vector3(1.9, 2.1, 0.6))
		P.claim(c, "n", u, 4.0)
	c.on("n", 23.0, 1.3)  # ladle wall
	for i in 16:
		m.col = Color(0.50, 0.50, 0.48)
		P.rod(c, Vector3(-2.4 + i * 0.32, 0.7, 0.04), Vector3(-2.4 + i * 0.32, 0.2, 0.04), 0.010)
		m.tbox(Vector3(-2.4 + i * 0.32, 0.14, 0.05), Vector3(0.10, 0.12, 0.04), "steel")
	P.claim(c, "n", 23.0, 5.6)
	for i in 8:
		c.at(c.rf(4, 42), c.rf(1.5, 11.5), c.rf(0, 6), 0.005 + i * 0.0008)
		m.col = Color(0.24, 0.05, 0.04)
		var r2: float = c.rf(0.3, 0.9)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r2, 0), Vector2(0.001, 0.0005)]), 11, "wet")
	P.posters(c, [21, 27, 13], 0.6)


static func _range(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.34, 0.35, 0.34)
	m.box(Vector3(-0.85, 0.1, 0.02), Vector3(0.85, 0.9, 0.85), "steel")
	m.col = Color(0.08, 0.08, 0.08)
	m.box(Vector3(-0.83, 0.9, 0.05), Vector3(0.83, 0.93, 0.82), "metal")
	for i in 3:
		for z: float in [0.25, 0.62]:
			m.ring(Vector3(-0.55 + i * 0.55, 0.94, z), 0.13, 0.014, "metal", 10, Basis(), 4)
	for x: float in [-0.42, 0.42]:
		m.box(Vector3(x - 0.38, 0.22, 0.85), Vector3(x + 0.38, 0.70, 0.88), "metal")
		m.col = Color(0.56, 0.56, 0.53)
		m.box(Vector3(x - 0.3, 0.72, 0.87), Vector3(x + 0.3, 0.745, 0.93), "steel")
		m.col = Color(0.08, 0.08, 0.08)
	for i in 7:
		m.box(Vector3(-0.72 + i * 0.22, 0.80, 0.85), Vector3(-0.66 + i * 0.22, 0.86, 0.90), "plastic")
	if c.chance(0.6):
		m.col = Color(0.42, 0.42, 0.40)
		m.lathe(Vector3(c.pick([-0.55, 0.0, 0.55]), 0.95, 0.62), PackedVector2Array([Vector2(0.17, 0), Vector2(0.18, 0.28), Vector2(0.17, 0.28), Vector2(0.001, 0.22)]), 14, "steel")
	c.solid(Vector3(-0.85, 0, 0.0), Vector3(0.85, 0.93, 0.88))


static func _kettle(c: RefCounted, glows: bool) -> void:  # a tilting soup kettle
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.50, 0.51, 0.49)
	m.lathe(Vector3(0, 0.28, 0.45), PackedVector2Array([Vector2(0.10, 0), Vector2(0.34, 0.12), Vector2(0.42, 0.35), Vector2(0.42, 0.66), Vector2(0.45, 0.68), Vector2(0.39, 0.68), Vector2(0.38, 0.58)]), 18, "steel")
	m.col = Color(0.34, 0.40, 0.14) if glows else Color(0.30, 0.16, 0.09)
	m.lathe(Vector3(0, 0.84, 0.45), PackedVector2Array([Vector2(0.39, 0), Vector2(0.001, 0.01)]), 16, "wet")
	m.col = Color(0.30, 0.30, 0.29)
	for s: float in [-0.55, 0.55]:
		m.box(Vector3(s - 0.05, 0, 0.36), Vector3(s + 0.05, 0.75, 0.54), "metal")
	m.box(Vector3(-0.55, 0.0, 0.3), Vector3(0.55, 0.06, 0.6), "metal")
	c.solid(Vector3(-0.6, 0, 0.0), Vector3(0.6, 0.95, 0.9))


# Prom is still on: crepe paper, a balloon arch, a ballot box, and the shortlist for queen crossed down to one name.
static func prom(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var pink := Color(0.62, 0.34, 0.42)
	var violet := Color(0.40, 0.28, 0.52)
	for z: float in [4.0, 16.0]:
		P.pendant(c, 4.3, z, 0.6, violet, Color(1.0, 0.62, 0.70), 2.2, 8.0, 0.3)
	P.troffer(c, 4.3, 10.0, false, 0, TUBE, 1.3)
	c.at(4.3, 7.0, 0.0, c.ceil_y)  # crepe garlands to the corners
	for i in 10:
		var a := TAU * i / 10
		var e := Vector3(clampf(cos(a) * 9.0, -4.1, 4.1), -0.25, clampf(sin(a) * 9.0, -6.6, 9.0))
		m.col = pink if i % 2 else violet
		var line: PackedVector3Array = m.swag(Vector3(0, -0.05, 0), e, 0.35, 12)
		for j in line.size() - 1:
			var tw := Vector3(0, cos(j * 1.2), 0) * 0.05 + Vector3(sin(j * 1.2) * 0.05, 0, 0)
			m.quad(line[j] - tw, line[j + 1] - tw, line[j + 1] + tw, line[j] + tw, "leaf")
			m.quad(line[j + 1] - tw, line[j] - tw, line[j] + tw, line[j + 1] + tw, "leaf")
	c.at(4.3, 0.9)  # the arch at the north end, a throne under it
	for i in 26:
		var a := PI * i / 25.0
		m.col = [pink, violet, Color(0.72, 0.68, 0.60)][i % 3]
		var p := Vector3(cos(a) * 1.7, 0.2 + sin(a) * 2.5, c.rf(-0.08, 0.08))
		var r: float = c.rf(0.13, 0.2) if i % 5 else 0.05
		m.lathe(p, PackedVector2Array([Vector2(0.001, -r), Vector2(r * 0.8, -r * 0.6), Vector2(r, 0), Vector2(r * 0.75, r * 0.65), Vector2(0.001, r)]), 9, "balloon")
	c.at(4.3, 1.0)
	c.model("ArmChair_01", Vector3.ZERO, 0.0, 1.1)
	c.at(4.4, 8.0, PI * 0.5)
	P.table(c, 3.0, 1.0, 0.75, Color(0.56, 0.44, 0.30))
	m.col = Color(0.72, 0.68, 0.60)
	m.box(Vector3(-0.9, 0.75, -0.2), Vector3(-0.45, 1.1, 0.25), "card")
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-0.67, 0.93, 0.252))
	P.text(c, "VOTE", "alfa_slab", 0.13, pink * 0.8, 0.003, "dark")
	c.at(4.4, 8.0, PI * 0.5)
	for i in 9:
		m.col = [pink, violet, GOLD][i % 3]
		m.tbox(Vector3(c.rf(-0.3, 1.4), 0.76, c.rf(-0.4, 0.4)), Vector3(0.2, 0.004, 0.14), "card", c.rf(0, 3))
	for i in 3:
		c.at(3.2 if i % 2 else 5.6, 7.0 + i * 1.0, PI * 0.5 if i % 2 else -PI * 0.5)
		P.chair(c, violet)
	for i in 3:  # dresses and one suit on a rail
		c.at(1.0, 14.0 + i * 0.6, PI * 0.5)
		S._dress_form(c, [pink, Color(0.24, 0.38, 0.44), Color(0.12, 0.12, 0.14)][i])
	P.board(c, "w", 5.6, 15, 4.0)
	c.on("s", 3.0, 1.5)
	P.text(c, "QUEEN:\nASHLEY\nJADEN\nMRS. PELL\nTINA", "marker", 0.27, violet * 0.7, 0.004, "dark")
	for i in 3:
		m.col = Color(0.55, 0.08, 0.06)
		m.tbox(Vector3(0, 0.12 - i * 0.29, 0.006), Vector3(1.5, 0.03, 0.003), "dark", 0.0, 0.0, 0.05 - i * 0.04)
	P.claim(c, "s", 3.0, 2.4)
	P.posters(c, [15, 15, 38, 5], 0.55)
	P.litter(c, 14)


# Hunter's eyes: a wall of screens, a key cabinet and the shelves of things nobody will ask for again.
static func security(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.troffer(c, 4.3, 17.0, false, 0, COLD, 1.4)
	P.troffer(c, 4.3, 10.5, false, 0, COLD, 1.2)
	c.on("n", 4.3)
	P.table(c, 5.4, 0.8, 0.75, Color(0.30, 0.30, 0.31))
	for i in 12:
		var x := -2.1 + (i % 6) * 0.84
		var y := 1.25 + (i / 6) * 0.62
		var on: bool = i in [1, 3, 4, 7, 10]
		m.col = Color(0.14, 0.14, 0.15)
		m.box(Vector3(x - 0.38, y - 0.27, 0.05), Vector3(x + 0.38, y + 0.27, 0.42), "plastic")
		m.col = Color(0.42, 0.62, 0.66) * (0.7 + 0.3 * float(i % 3)) if on else Color(0.05, 0.06, 0.06)
		m.quad(Vector3(x - 0.32, y - 0.21, 0.423), Vector3(x + 0.32, y - 0.21, 0.423), Vector3(x + 0.32, y + 0.21, 0.423), Vector3(x - 0.32, y + 0.21, 0.423), "glow" if on else "pane")
		if on:  # a hall, drawn in perspective, with somebody in it
			m.col = Color(0.10, 0.16, 0.17)
			for s: float in [-1.0, 1.0]:
				m.tbox(Vector3(x + s * 0.2, y, 0.425), Vector3(0.012, 0.42, 0.001), "dark", 0.0, 0.0, s * 0.55)
			if i % 2:
				m.box(Vector3(x - 0.02, y - 0.14, 0.4245), Vector3(x + 0.03, y + 0.02, 0.4255), "dark")
	c.light(Vector3(0, 1.4, 1.4), Color(0.55, 0.82, 0.90), 1.6, 5.0)
	P.claim(c, "n", 4.3, 6.0)
	c.at(4.3, 2.0, PI)
	c.model("pp_office_chair")
	c.at(3.4, 0.6)
	N._mug(c, Vector3(0, 0.75, 0.15), Color(0.6, 0.58, 0.5))
	c.on("w", c.l - 4.4, 1.3)  # keys
	m.col = Color(0.34, 0.36, 0.34)
	m.box(Vector3(-0.8, -0.3, 0), Vector3(0.8, 0.8, 0.06), "metal")
	for i in 36:
		if c.chance(0.3):
			continue
		m.col = Color(0.62, 0.50, 0.24)
		m.tbox(Vector3(-0.7 + (i % 9) * 0.17, 0.62 - (i / 9) * 0.26, 0.075), Vector3(0.035, 0.10, 0.012), "brass", 0.0, 0.0, c.rf(-0.2, 0.2))
	P.claim(c, "w", c.l - 4.4, 1.8)
	for i in 3:  # lost property, sorted by hope
		c.on("w", c.l - 9.0 - i * 3.2)
		m.col = Color(0.40, 0.40, 0.38)
		for y in 4:
			m.box(Vector3(-1.4, 0.15 + y * 0.6, 0.02), Vector3(1.4, 0.18 + y * 0.6, 0.55), "metal")
			for j in 5:
				var x := -1.15 + j * 0.56
				var q: float = c.rng.randf()
				var py := 0.18 + y * 0.6
				if q < 0.3:
					P.box_card(c, Vector3(x, py, 0.28), Vector3(0.42, 0.3, 0.4), c.rf(-0.1, 0.1))
				elif q < 0.55:
					m.col = c.pick(P.PLASTICS)
					m.lathe(Vector3(x, py, 0.28), PackedVector2Array([Vector2(0.14, 0), Vector2(0.18, 0.1), Vector2(0.16, 0.32), Vector2(0.05, 0.42)]), 8, "cloth")
				elif q < 0.75:
					m.col = c.pick([Color(0.6, 0.3, 0.16), Color(0.3, 0.3, 0.32)])
					for s: float in [-0.06, 0.06]:
						m.tbox(Vector3(x + s, py + 0.05, 0.3), Vector3(0.09, 0.09, 0.27), "leather")
				m.col = Color(0.40, 0.40, 0.38)
		for x: float in [-1.4, 1.36]:
			for z: float in [0.02, 0.51]:
				m.box(Vector3(x, 0, z), Vector3(x + 0.04, 2.1, z + 0.04), "metal", false)
		c.solid(Vector3(-1.4, 0, 0), Vector3(1.4, 2.1, 0.55))
	P.claim(c, "w", c.l - 12.2, 9.8)
	c.on("w", c.l - 12.2, 2.5)
	P.text(c, "LOST PROPERTY.  LOST OWNERS ->", "typewriter", 0.17, Color(0.12, 0.12, 0.12), 0.004, "dark")
	c.at(7.2, 12.0)
	P.table(c, 1.4, 0.8, 0.75)
	c.model("pp_backpack", Vector3(0, 0.75, 0), 0.4, 0.9, false)
	c.at(5.4, 20.4, 0.1)
	c.model("pp_bicycle")
	for i in 4:
		c.at(1.0 + i * 0.7, 20.9, c.rf(-0.3, 0.3))
		P.box_card(c, Vector3.ZERO, Vector3(0.5, 0.4, 0.4))
	c.solid(Vector3(-2.4, 0, -0.25), Vector3(0.3, 0.4, 0.25))
	P.posters(c, [17, 18, 9, 28], 0.4)
	P.litter(c, 10)


# Bearcat Den: hoodies, pennants, a till with one cap in it. Everything must go; everybody did.
static func store(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 4.3, 4.5, 0.6, BLUE, WARM, 2.4, 8.0, 0.32)
	P.pendant(c, 4.3, 9.0, 0.6, BLUE, WARM, 2.0, 8.0, 0.32)
	P.pendant(c, 4.3, 14.0, 0.6, BLUE, WARM, 2.2, 8.0, 0.32)
	c.at(6.2, 13.8, -PI * 0.5)
	P.counter(c, 3.4, 1.0, 0.7, BLUE * 1.2, Color(0.60, 0.46, 0.26), "wood")
	c.model("CashRegister_01", Vector3(-0.8, 1.0, 0.3), 0.0, 0.8, false)
	for i in 6:
		P.bottle(c, Vector3(0.1 + i * 0.12, 1.0, 0.3), Color(0.42, 0.20, 0.10), 0.18)
	for i in 3:  # rails of jackets
		c.at(2.4, 2.6 + i * 2.5)
		m.col = Color(0.45, 0.45, 0.43)
		for x: float in [-1.0, 1.0]:
			P.rod(c, Vector3(x, 0, 0), Vector3(x, 1.5, 0), 0.02)
			P.rod(c, Vector3(x, 0.02, -0.3), Vector3(x, 0.02, 0.3), 0.02)
		P.rod(c, Vector3(-1.0, 1.5, 0), Vector3(1.0, 1.5, 0), 0.018)
		for j in 11:
			if c.chance(0.3):
				continue
			hanging(c, Vector3(-0.85 + j * 0.17, 1.47, 0), [BLUE, GOLD, Color(0.62, 0.60, 0.54)][j % 3], 0.75)
		c.solid(Vector3(-1, 0, -0.25), Vector3(1, 1.5, 0.25))
	c.on("w", 4.0)
	P.bookcase(c, 3.0, 2.1, 0.35, 0.3, Color(0.50, 0.36, 0.20))
	for i in 14:  # cups and caps
		m.col = [BLUE * 1.2, GOLD, Color(0.68, 0.66, 0.60)][i % 3]
		m.lathe(Vector3(-1.35 + (i % 7) * 0.44, 0.115 + (i / 7) * 0.70, 0.05), PackedVector2Array([Vector2(0.05, 0), Vector2(0.055, 0.12), Vector2(0.05, 0.12), Vector2(0.001, 0.02)]), 9, "porcelain")
	P.claim(c, "w", 4.0, 3.2)
	for i in 9:  # pennants
		c.on("n", 0.9 + i * 0.85, 2.2 + 0.3 * (i % 2))
		m.col = [BLUE, GOLD, Color(0.55, 0.16, 0.14)][i % 3]
		m.quad(Vector3(-0.35, -0.16, 0.006), Vector3(0.45, -0.005, 0.02), Vector3(0.45, 0.005, 0.02), Vector3(-0.35, 0.16, 0.006), "cloth")
	c.on("s", 4.0, 1.9)
	P.text(c, "BEARCAT DEN", "alfa_slab", 0.55, GOLD, 0.05, "wood")
	P.claim(c, "s", 4.0, 4.6)
	c.at(5.8, 5.0, 0.2)
	P.table(c, 1.5, 0.9, 0.7, Color(0.56, 0.42, 0.24))
	for i in 8:
		m.col = [BLUE, GOLD, Color(0.60, 0.58, 0.52), Color(0.42, 0.16, 0.15)][i % 4]
		m.tbox(Vector3(-0.5 + (i % 4) * 0.33, 0.73 + (i / 4) * 0.06, c.rf(-0.1, 0.1)), Vector3(0.28, 0.055, 0.34), "cloth", c.rf(-0.1, 0.1))
	c.at(6.6, 8.2, 0.7)
	P.bones(c, BLUE)
	P.posters(c, [0, 31, 11, 13], 0.55)
	P.litter(c, 8)


# A shirt or jacket on a hanger, seen edge-on along x.
static func hanging(c: RefCounted, p: Vector3, col: Color, len_ := 0.75) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = col * c.rf(0.85, 1.1)
	var t: float = c.rf(-0.25, 0.25)
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.UP, t), p)
	m.quad(Vector3(0.03, -len_, 0.24), Vector3(0.03, -len_, -0.24), Vector3(0.012, -0.08, -0.22), Vector3(0.012, -0.08, 0.22), "cloth")
	m.quad(Vector3(-0.03, -len_, -0.24), Vector3(-0.03, -len_, 0.24), Vector3(-0.012, -0.08, 0.22), Vector3(-0.012, -0.08, -0.22), "cloth")
	m.quad(Vector3(-0.03, -len_, 0.24), Vector3(0.03, -len_, 0.24), Vector3(0.012, -0.08, 0.22), Vector3(-0.012, -0.08, 0.22), "cloth")
	m.quad(Vector3(0.03, -len_, -0.24), Vector3(-0.03, -len_, -0.24), Vector3(-0.012, -0.08, -0.22), Vector3(0.012, -0.08, -0.22), "cloth")
	m.quad(Vector3(-0.012, -0.08, 0.22), Vector3(0.012, -0.08, 0.22), Vector3(0.012, -0.08, -0.22), Vector3(-0.012, -0.08, -0.22), "cloth")
	m.frame = keep


# Beanbags, tissues and a wall of kind sentences with one honest one. The counsellor's last appointment never ended.
static func guidance(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 4.3, 5.0, 0.5, Color(0.62, 0.56, 0.42), WARM, 2.6, 8.5, 0.34)
	P.pendant(c, 4.3, 13.0, 0.5, Color(0.62, 0.56, 0.42), WARM, 2.4, 8.5, 0.34)
	c.at(4.3, 5.0)
	m.col = Color(0.52, 0.42, 0.28)
	m.lathe(Vector3(0, 0.006, 0), PackedVector2Array([Vector2(2.3, 0), Vector2(0.001, 0.001)]), 30, "carpet")
	m.col = Color(0.36, 0.48, 0.46)
	m.lathe(Vector3(0, 0.010, 0), PackedVector2Array([Vector2(1.7, 0), Vector2(0.001, 0.001)]), 30, "carpet")
	for i in 5:
		var a := TAU * i / 5 + 0.3
		c.at(4.3 + cos(a) * 1.9, 5.0 + sin(a) * 1.9, -a)
		m.col = [Color(0.56, 0.28, 0.20), Color(0.30, 0.42, 0.50), Color(0.58, 0.48, 0.22), Color(0.34, 0.44, 0.30), Color(0.46, 0.32, 0.44)][i]
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.38, 0), Vector2(0.46, 0.12), Vector2(0.40, 0.30), Vector2(0.22, 0.44), Vector2(0.10, 0.5), Vector2(0.001, 0.48)]), 14, "leather")
		c.solid(Vector3(-0.35, 0, -0.35), Vector3(0.35, 0.45, 0.35))
		if i == 1 or i == 3:
			m.frame = m.frame * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.30, 0))
			P.bones(c, Color(0.52, 0.50, 0.42) if i == 1 else Color(0.32, 0.26, 0.36))
	c.at(2.2, 13.2, PI * 0.5)
	P.teacher_desk(c, 1.7)
	m.col = Color(0.70, 0.66, 0.60)
	m.box(Vector3(-0.1, 0.77, 0.0), Vector3(0.14, 0.85, 0.13), "card")
	c.at(1.1, 13.2, PI * 0.5)
	c.model("mid_century_lounge_chair", Vector3.ZERO, 0.0, 0.85)
	c.at(5.0, 13.4, -PI * 0.5 + 0.2)
	c.model("Sofa_01")
	var lines := ["YOU ARE ENOUGH", "BREATHE", "TOMORROW IS A DAY", "IT IS OK TO HIDE", "NOBODY IS COMING"]
	for i in 5:
		c.on("w", c.l - 3.2, 2.55 - i * 0.30)
		P.text(c, lines[i], "pacifico" if i < 4 else "marker", 0.2, [Color(0.60, 0.32, 0.22), Color(0.24, 0.40, 0.46), Color(0.54, 0.42, 0.16), Color(0.32, 0.44, 0.28), Color(0.10, 0.09, 0.09)][i], 0.004, "dark")
	P.claim(c, "w", c.l - 3.2, 3.4)
	c.on("n", 4.4)
	P.bookcase(c, 2.4, 1.3, 0.34, 0.6)
	c.model("horse_statue_01", Vector3(0.6, 1.33, 0), 0.4, 1.0, false)
	P.claim(c, "n", 4.4, 2.6)
	for x: float in [0.7, 7.8]:
		c.at(x, c.l - 0.8)
		H.planter(c, 0.3, x < 1.0)
	P.clock(c, "e", 9.0, 2.5, 1.0)
	P.posters(c, [1, 20, 36], 0.5)
	P.litter(c, 6)
