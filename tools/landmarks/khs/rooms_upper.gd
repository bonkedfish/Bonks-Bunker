# RoomsUpper - D-218 what is on the second floor: Hunter's trophy room, the TV studio, the monitors' dorm, the class with no roof, the greenhouse, the model
# town, the planetarium ... one function per room of the plan. x, z run from the room's north-west corner.
# Depends on: KhsCtx, KhsProps, KhsHalls, the other room files (shared pieces), KhsMesh.
extends RefCounted

const P := preload("res://tools/landmarks/khs/khs_props.gd")
const H := preload("res://tools/landmarks/khs/khs_halls.gd")
const N := preload("res://tools/landmarks/khs/rooms_north.gd")
const S := preload("res://tools/landmarks/khs/rooms_south.gd")
const W := preload("res://tools/landmarks/khs/rooms_west.gd")
const WARM := Color(1.0, 0.80, 0.52)
const TUBE := Color(1.0, 0.93, 0.78)
const COLD := Color(0.82, 0.93, 0.95)
const DAY := Color(0.86, 0.92, 1.0)


# The quota board, a map with strings, whistles in a frame, and forty confiscated hall passes on nails.
static func trophy(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 4.0, 4.0, 0.7, Color(0.44, 0.14, 0.11), WARM, 2.6, 9.0, 0.34)
	P.pendant(c, 10.4, 6.6, 0.7, Color(0.44, 0.14, 0.11), WARM, 2.6, 9.0, 0.34)
	c.on("w", 5.4, 0.95)  # the quota board
	m.col = Color(0.13, 0.12, 0.12)
	m.box(Vector3(-2.6, 0, 0), Vector3(2.6, 2.1, 0.05), "wood")
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.052))
	var keep := m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 1.78, 0))
	P.text(c, "QUOTA", "stencil", 0.42, Color(0.72, 0.12, 0.09), 0.003, "dark")
	for j in 5:
		for i in 9:
			if j * 9 + i > 37:
				continue
			for t in 5:
				m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(-2.35 + i * 0.52 + t * 0.075, 1.32 - j * 0.29, 0))
				m.col = Color(0.80, 0.77, 0.68)
				if t < 4:
					m.tbox(Vector3.ZERO, Vector3(0.016, 0.2, 0.003), "card", 0.0, 0.0, c.rf(-0.06, 0.06))
				else:
					m.tbox(Vector3(-0.19, 0, 0.002), Vector3(0.36, 0.016, 0.003), "card", 0.0, 0.0, 0.42)
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(1.2, 0.12, 0))
	P.text(c, "2 TO GO", "marker", 0.2, Color(0.80, 0.62, 0.16), 0.003, "dark", 0.05)
	c.on("w", 5.4, 2.0)
	c.light(Vector3(0, 0.5, 1.4), Color(1.0, 0.55, 0.40), 1.4, 5.0)
	P.claim(c, "w", 5.4, 5.6)
	c.on("e", 4.0, 0.9)  # the map of the town with strings
	m.col = Color(0.62, 0.55, 0.40)
	m.quad(Vector3(-1.7, 0, 0.02), Vector3(1.7, 0, 0.02), Vector3(1.7, 1.9, 0.02), Vector3(-1.7, 1.9, 0.02), "cork")
	m.col = Color(0.50, 0.48, 0.40)
	for i in 9:
		m.box(Vector3(-1.6, 0.12 + i * 0.2, 0.024), Vector3(1.6, 0.13 + i * 0.2 + 0.006 * (i % 3), 0.026), "card")
		m.box(Vector3(-1.5 + i * 0.36, 0.05, 0.024), Vector3(-1.49 + i * 0.36, 1.85, 0.026), "card")
	m.col = Color(0.26, 0.40, 0.48)
	m.tube(PackedVector3Array([Vector3(-1.65, 0.3, 0.026), Vector3(-0.6, 0.42, 0.026), Vector3(0.3, 0.24, 0.026), Vector3(1.65, 0.36, 0.026)]), 0.03, "card", 4)
	var pins := []
	for i in 13:
		pins.append(Vector3(c.rf(-1.4, 1.4), c.rf(0.3, 1.7), 0.05))
	for i in 13:
		m.col = Color(0.66, 0.12, 0.09)
		m.lathe(pins[i], PackedVector2Array([Vector2(0.001, -0.02), Vector2(0.022, 0), Vector2(0.001, 0.02)]), 6, "plastic")
		if i:
			m.tube(PackedVector3Array([pins[i], pins[(i * 5) % i]]), 0.004, "cloth", 3)
	P.claim(c, "e", 4.0, 3.8)
	c.on("e", 8.2, 1.4)  # passes on nails
	for i in 40:
		m.col = [Color(0.72, 0.56, 0.16), Color(0.64, 0.60, 0.48), Color(0.52, 0.22, 0.16)][i % 3]
		m.tbox(Vector3(-1.4 + (i % 10) * 0.31, 0.6 - (i / 10) * 0.3, 0.02), Vector3(0.2, 0.13, 0.008), "card", 0.0, 0.0, c.rf(-0.3, 0.3))
	P.claim(c, "e", 8.2, 3.4)
	c.at(6.6, 4.4, 0.15)  # his table
	P.table(c, 2.6, 1.2, 0.78, Color(0.34, 0.21, 0.12), Color(0.24, 0.15, 0.09))
	for i in 9:
		P.sheet(c, Vector3(c.rf(-1.1, 1.1), 0.782 + i * 0.0006, c.rf(-0.45, 0.45)), c.pick([7, 16, 17, 18, 19, 28]), 0.24, c.rf(-0.5, 0.5))
	m.col = Color(0.62, 0.48, 0.20)
	for i in 3:
		m.lathe(Vector3(0.5 + i * 0.12, 0.79, 0.3), PackedVector2Array([Vector2(0.001, 0), Vector2(0.022, 0.004), Vector2(0.022, 0.03), Vector2(0.001, 0.034)]), 8, "brass")
	c.at(6.6, 2.9, 0.1)
	c.model("ArmChair_01")
	for x: float in [3.4, 10.6]:
		c.at(x, 9.4)
		m.col = Color(0.34, 0.21, 0.12)
		m.box(Vector3(-0.25, 0, -0.25), Vector3(0.25, 1.0, 0.25), "panel")
		c.solid(Vector3(-0.25, 0, -0.25), Vector3(0.25, 1.0, 0.25))
		m.col = Color(0.72, 0.55, 0.22)
		H.trophy(c, Vector3(0, 1.0, 0), 1.7)
	c.on("s", 9.6, 1.3)  # jerseys of those he caught
	for i in 4:
		m.col = [Color(0.17, 0.26, 0.50), Color(0.60, 0.46, 0.17), Color(0.46, 0.14, 0.13), Color(0.60, 0.58, 0.50)][i]
		var x := -2.4 + i * 1.1
		m.quad(Vector3(x - 0.3, 0.1, 0.03), Vector3(x + 0.3, 0.1, 0.03), Vector3(x + 0.3, 0.95, 0.03), Vector3(x - 0.3, 0.95, 0.03), "cloth")
		for s: float in [-1.0, 1.0]:
			m.tbox(Vector3(x + s * 0.38, 0.8, 0.03), Vector3(0.3, 0.24, 0.012), "cloth", 0.0, 0.0, s * -0.5)
		var k2 := m.frame
		m.frame = k2 * Transform3D(Basis.IDENTITY, Vector3(x, 0.5, 0.04))
		P.text(c, str([12, 7, 33, 4][i]), "alfa_slab", 0.32, Color(0.78, 0.75, 0.64) if i != 3 else Color(0.17, 0.26, 0.5), 0.003, "dark")
		m.frame = k2
	P.claim(c, "s", 9.6, 5.4)
	P.litter(c, 8)


# Bearcat Morning News: a desk, a painted skyline, three cameras still looking, a teleprompter with the last line.
static func tv_studio(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	c.at(5.6, 5.6)  # stage
	m.col = Color(0.20, 0.21, 0.26)
	m.box(Vector3(-3.6, 0, -3.8), Vector3(1.4, 0.03, 3.8), "carpet")
	c.on("w", c.l * 0.5, 0.0)  # backdrop
	m.col = Color(0.15, 0.23, 0.44)
	m.quad(Vector3(-4.2, 0.2, 0.06), Vector3(4.2, 0.2, 0.06), Vector3(4.2, 3.0, 0.06), Vector3(-4.2, 3.0, 0.06), "cloth")
	for i in 16:  # the town as cut-outs with lit windows
		var h: float = c.rf(0.35, 1.0) + (0.7 if i == 11 else 0.0)
		m.col = Color(0.09, 0.12, 0.22)
		m.box(Vector3(-4.1 + i * 0.52, 0.2, 0.07), Vector3(-4.1 + i * 0.52 + 0.46, 0.7 + h, 0.09), "card")
		for q in 5:
			if c.chance(0.55):
				m.col = Color(0.95, 0.74, 0.34)
				var wx: float = -4.02 + i * 0.52 + 0.14 * (q % 3)
				var wy: float = 0.55 + 0.2 * (q / 3) + 0.1 * (i % 3)
				m.quad(Vector3(wx, wy, 0.092), Vector3(wx + 0.07, wy, 0.092), Vector3(wx + 0.07, wy + 0.1, 0.092), Vector3(wx, wy + 0.1, 0.092), "glow")
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.45, 0.09))
	P.text(c, "BEARCAT MORNING", "righteous", 0.5, Color(0.80, 0.62, 0.24), 0.06, "paint")
	P.claim(c, "w", c.l * 0.5, 9.0)
	c.at(3.0, 5.6, PI * 0.5)  # the anchor desk
	for i in 5:
		var a := -0.6 + i * 0.3
		var keep := m.frame
		m.frame = keep * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 2.2, 0, cos(a) * 2.2 - 1.7))
		m.col = Color(0.16, 0.24, 0.46) if i % 2 == 0 else Color(0.60, 0.46, 0.18)
		m.box(Vector3(-0.35, 0, -0.3), Vector3(0.35, 0.95, 0.0), "paint")
		m.col = Color(0.58, 0.55, 0.47)
		m.box(Vector3(-0.38, 0.95, -0.5), Vector3(0.38, 1.0, 0.05), "lino1")
		c.solid(Vector3(-0.35, 0, -0.4), Vector3(0.35, 1.0, 0.0))
		m.frame = keep
	for s: float in [-0.7, 0.7]:
		c.at(1.7, 5.6 + s, PI * 0.5)
		c.model("pp_office_chair")
	c.at(1.8, 6.3, PI * 0.5, 0.5)
	P.bones(c, Color(0.16, 0.18, 0.28))
	for i in 3:  # cameras
		c.at(9.2 + 0.5 * absf(i - 1), 2.8 + i * 2.8, -PI * 0.5 + (i - 1) * 0.35)
		m.col = Color(0.15, 0.15, 0.16)
		for q in 3:
			P.rod(c, Vector3(0, 0.9, 0), Vector3(cos(q * 2.1) * 0.5, 0.05, sin(q * 2.1) * 0.5), 0.022, "metal")
		P.rod(c, Vector3(0, 0.8, 0), Vector3(0, 1.3, 0), 0.04, "metal")
		m.col = Color(0.36, 0.37, 0.38)
		m.box(Vector3(-0.16, 1.3, -0.4), Vector3(0.16, 1.65, 0.25), "metal")
		m.col = Color(0.08, 0.08, 0.09)
		var k2 := m.frame
		m.frame = k2 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.47, 0.25))
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.08, 0), Vector2(0.08, 0.2), Vector2(0.11, 0.26), Vector2(0.09, 0.26), Vector2(0.001, 0.2)]), 14, "plastic")
		m.frame = k2
		m.col = Color(1.0, 0.12, 0.08)
		m.box(Vector3(-0.03, 1.65, 0.12), Vector3(0.03, 1.7, 0.2), "lamp" if i == 1 else "plastic")
		c.solid(Vector3(-0.3, 0, -0.3), Vector3(0.3, 1.6, 0.4))
	for i in 4:  # lamps on a grid
		c.at(5.0 + (i % 2) * 2.6, 2.6 + (i / 2) * 5.6, 0.0, c.ceil_y)
		W._spot(c, i != 2)
	for x in 3:
		c.at(3.6 + x * 2.4, 5.6, 0.0, c.ceil_y - 0.04)
		m.col = Color(0.12, 0.12, 0.12)
		P.rod(c, Vector3(0, 0, -5.2), Vector3(0, 0, 5.2), 0.03, "metal")
	c.at(5.2, 5.6, 0.0, 2.8)
	c.light(Vector3.ZERO, WARM, 3.2, 8.5)
	c.at(16.6, 3.0, 0.0)  # control room corner with a glass wall
	m.col = Color(0.28, 0.32, 0.42)
	m.box(Vector3(-0.05, 0, -3.0), Vector3(0.05, 1.0, 2.6), "paint")
	m.box(Vector3(-0.05, 2.2, -3.0), Vector3(0.05, 3.4, 2.6), "paint")
	m.quad(Vector3(0, 1.0, 2.6), Vector3(0, 1.0, -3.0), Vector3(0, 2.2, -3.0), Vector3(0, 2.2, 2.6), "glass")
	m.quad(Vector3(0, 1.0, -3.0), Vector3(0, 1.0, 2.6), Vector3(0, 2.2, 2.6), Vector3(0, 2.2, -3.0), "glass")
	c.solid(Vector3(-0.05, 0, -3.0), Vector3(0.05, 3.4, 2.6))
	c.at(17.4, 2.8, -PI * 0.5)
	W.mixer(c, 3.4)
	c.on("e", 4.0)
	for i in 6:
		m.col = Color(0.13, 0.13, 0.14)
		m.box(Vector3(-1.5 + (i % 3) * 1.0, 1.1 + (i / 3) * 0.7, 0.05), Vector3(-0.6 + (i % 3) * 1.0, 1.7 + (i / 3) * 0.7, 0.5), "plastic")
		var on: bool = i in [1, 3]
		m.col = Color(0.30, 0.50, 0.90) if on else Color(0.05, 0.06, 0.07)
		m.quad(Vector3(-1.43 + (i % 3) * 1.0, 1.17 + (i / 3) * 0.7, 0.503), Vector3(-0.67 + (i % 3) * 1.0, 1.17 + (i / 3) * 0.7, 0.503), Vector3(-0.67 + (i % 3) * 1.0, 1.63 + (i / 3) * 0.7, 0.503), Vector3(-1.43 + (i % 3) * 1.0, 1.63 + (i / 3) * 0.7, 0.503), "glow" if on else "pane")
	c.light(Vector3(0, 1.6, 1.4), Color(0.5, 0.65, 1.0), 1.4, 5.0)
	P.claim(c, "e", 4.0, 4.0)
	P.troffer(c, 19.6, 8.4, true, 0, TUBE, 1.7)
	P.troffer(c, 13.0, 8.4, true, 0, COLD, 1.4)
	c.at(13.4, 9.6, PI)
	c.model("sofa_02")
	c.on("s", 14.0, 1.8)
	P.text(c, "WE GO LIVE AT 7. WE GO AT ALL COSTS.", "oswald", 0.22, Color(0.72, 0.70, 0.62), 0.004, "paint")
	P.posters(c, [38, 45, 3], 0.5)
	P.litter(c, 12)


# Twelve bunks made with hospital corners, whistles on every post, a chore wheel, a wall of rules. The monitors never stopped being good.
static func dorm(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 4, 2, TUBE, 1.3, 0.4)
	for i in 8:
		var u := 1.6 + (i % 8) * 3.0
		if i == 7:
			continue
		c.at(u + 0.4, 1.4)
		bunk(c, [Color(0.17, 0.26, 0.46), Color(0.40, 0.36, 0.22)][i % 2])
		c.at(u + 1.6, 0.4)
		P.lockers(c, 2, Color(0.36, 0.42, 0.30), 1.2, true) if i % 2 else P.cupboard(c, 0.7, 0.9, 0.45, Color(0.36, 0.40, 0.30))
	for i in 4:
		c.at(13.6 + i * 2.6, 8.6, PI)
		if c.clear(13.6 + i * 2.6, 8.6, 1.3):
			bunk(c, [Color(0.17, 0.26, 0.46), Color(0.40, 0.36, 0.22)][i % 2])
	c.at(6.4, 7.0, 0.1)
	P.table(c, 3.0, 1.0, 0.75, Color(0.50, 0.36, 0.22))
	for i in 3:
		N._mug(c, Vector3(-1.0 + i * 0.9, 0.75, 0.2), Color(0.34, 0.38, 0.30))
	P.sheet(c, Vector3(0.2, 0.752, -0.2), 19, 0.3, 0.2)
	m.col = Color(0.62, 0.50, 0.20)
	for i in 5:
		m.tbox(Vector3(-0.4 + i * 0.25, 0.765, 0.33), Vector3(0.05, 0.025, 0.03), "brass", c.rf(0, 3))
	for i in 5:
		c.at(5.2 + i * 0.7 * 1.4, 8.0 if i % 2 else 6.0, PI if i % 2 else 0.0)
		P.chair(c, Color(0.26, 0.32, 0.24))
	c.on("w", 6.4, 1.5)  # chore wheel
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.35, 0.02))
	for i in 8:
		m.col = [Color(0.56, 0.20, 0.15), Color(0.66, 0.54, 0.20), Color(0.24, 0.38, 0.50), Color(0.32, 0.44, 0.26)][i % 4]
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.62, 0), Vector2(0.001, 0.004)]), 5, "card", TAU * i / 8.0, TAU * (i + 1) / 8.0)
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 1.15, 0))
	P.text(c, "PATROL  WASH  COOK  COLLECT", "typewriter", 0.12, Color(0.12, 0.12, 0.10), 0.003, "dark")
	P.claim(c, "w", 6.4, 2.4)
	var rules := ["1. NO RUNNING", "2. NO SHOUTING", "3. NO ONE LEAVES", "4. LIGHTS OUT AT 9", "5. SEE RULE 3"]
	for i in 5:
		c.on("e", 5.2, 2.5 - i * 0.32)
		P.text(c, rules[i], "stencil", 0.24, Color(0.14, 0.18, 0.12), 0.004, "dark")
	P.claim(c, "e", 5.2, 3.2)
	for i in 6:  # armbands and coats
		c.on("s", 13.4 + i * 0.5, 1.7)
		if c.bare("s", 13.2 + i * 0.5, 13.7 + i * 0.5):
			m.col = Color(0.42, 0.28, 0.16)
			m.box(Vector3(-0.03, 0, 0), Vector3(0.03, 0.05, 0.1), "wood")
			coat(c, [Color(0.30, 0.31, 0.24), Color(0.20, 0.22, 0.28), Color(0.36, 0.25, 0.17)][i % 3])
	P.posters(c, [16, 28, 6], 0.5)
	P.litter(c, 5)


static func coat(c: RefCounted, col: Color) -> void:
	c.m.col = col * c.rf(0.85, 1.1)
	c.m.lathe(Vector3(0, -1.0, 0.1), PackedVector2Array([Vector2(0.21, 0), Vector2(0.19, 0.4), Vector2(0.16, 0.8), Vector2(0.10, 0.96), Vector2(0.03, 1.02)]), 8, "cloth")
	c.m.col = Color(0.62, 0.13, 0.10)
	c.m.lathe(Vector3(0, -0.45, 0.1), PackedVector2Array([Vector2(0.196, 0), Vector2(0.19, 0.1)]), 8, "cloth")


static func bunk(c: RefCounted, blanket: Color) -> void:
	var m: CasinoRoomMesh = c.m
	P.bed(c, blanket, true)
	var keep := m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))
	P.bed(c, blanket * 1.1, false, false)
	m.frame = keep
	m.col = Color(0.32, 0.34, 0.33)
	m.box(Vector3(-0.46, 0.88, -1.0), Vector3(0.46, 0.95, 1.0), "metal")
	for x: float in [-0.45, 0.45]:
		for z: float in [-1.0, 1.0]:
			P.rod(c, Vector3(x, 0.6, z), Vector3(x, 1.75, z), 0.02, "metal")
	m.col = Color(0.62, 0.50, 0.20)
	m.tbox(Vector3(0.45, 1.6, 1.03), Vector3(0.05, 0.05, 0.03), "brass")
	c.solid(Vector3(-0.46, 0, -1.0), Vector3(0.46, 1.15, 1.0))


# The roof came down in the first winter and a cottonwood moved in: sky, rubble, rain-green desks, birds' nests in the projector.
static func collapsed(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var hole: Array = c.room.roof_hole
	c.world()
	var y: float = c.plan.top_of(c.id)
	# what is left of the ceiling, and the torn slab edge with bars
	m.col = Color(0.62, 0.60, 0.53)
	for q: Array in minus([c.x0, c.z0, c.x1, c.z1], hole):
		m.flat(q[0], q[1], q[2], q[3], y, "plaster", true)
	for s in 2:
		for i in 26:
			var t: float = (i + 0.5) / 26.0
			var x: float = lerpf(hole[0], hole[2], t)
			var z: float = hole[1] if s == 0 else hole[3]
			m.col = Color(0.50, 0.48, 0.43) * c.rf(0.85, 1.1)
			m.tbox(Vector3(x, y + 0.18, z + c.rf(-0.1, 0.25) * (1.0 if s == 0 else -1.0)), Vector3(0.62, 0.42, c.rf(0.3, 0.9)), "conc", c.rf(-0.2, 0.2))
			if i % 3 == 0:
				m.col = Color(0.36, 0.20, 0.12)
				m.tube(PackedVector3Array([Vector3(x, y + 0.15, z), Vector3(x + c.rf(-0.1, 0.1), y + 0.05, z + (0.7 if s == 0 else -0.7)), Vector3(x + c.rf(-0.3, 0.3), y - 0.5, z + (0.9 if s == 0 else -0.9))]), 0.012, "rust", 4)
	for s in 2:
		for i in 12:
			var z2: float = lerpf(hole[1], hole[3], (i + 0.5) / 12.0)
			m.col = Color(0.50, 0.48, 0.43) * c.rf(0.85, 1.1)
			m.tbox(Vector3(hole[0 if s == 0 else 2] + c.rf(-0.1, 0.25) * (1.0 if s == 0 else -1.0), y + 0.18, z2), Vector3(c.rf(0.3, 0.9), 0.42, 0.64), "conc", c.rf(-0.2, 0.2))
	# the heap under the hole: slabs, blocks, dust; low at the hall side so that you can walk round it
	c.at(13.0, 4.4)
	for i in 34:
		var r: float = c.rf(0.2, 3.6)
		var a: float = c.rf(0, TAU)
		var hgt: float = maxf(0.05, (3.6 - r) * 0.26)
		m.col = Color(0.54, 0.51, 0.45) * c.rf(0.8, 1.1)
		m.tbox(Vector3(cos(a) * r, hgt * c.rf(0.3, 0.9), sin(a) * r * 0.75), Vector3(c.rf(0.4, 1.6), c.rf(0.14, 0.34), c.rf(0.4, 1.1)), "conc" if i % 4 else "brick", c.rf(0, 3), c.rf(-0.4, 0.4), c.rf(-0.4, 0.4))
	m.col = Color(0.36, 0.30, 0.20)
	m.lathe(Vector3(0, -0.02, 0), PackedVector2Array([Vector2(4.2, 0), Vector2(3.0, 0.22), Vector2(1.6, 0.62), Vector2(0.001, 0.8)]), 18, "soil")
	c.solid(Vector3(-2.2, 0, -1.8), Vector3(2.2, 0.8, 1.8))
	tree(c, Vector3(0.3, 0.6, 0.0), 6.6)
	for i in 26:  # grass
		var a2: float = c.rf(0, TAU)
		var r2: float = c.rf(1.0, 4.0)
		H.leaves(c, Vector3(cos(a2) * r2, 0.02 + maxf(0.0, (3.4 - r2) * 0.2), sin(a2) * r2 * 0.8), 5, c.rf(0.25, 0.5), true)
	c.at(13.0, 4.4, 0.0, 3.0)
	c.light(Vector3.ZERO, DAY, 1.4, 9.0)
	P.pendant(c, 3.6, 7.0, 0.8, Color(0.3, 0.3, 0.3), WARM, 1.8, 8.0, 0.2)
	P.pendant(c, 27.0, 5.6, 0.8, Color(0.3, 0.3, 0.3), WARM, 2.2, 9.0, 0.2)
	for i in 14:
		var x: float = [2.4, 4.4, 22.4, 24.6, 26.8, 29.0, 31.2][i % 7]
		P.place_set(c, x, 3.0 + (i / 7) * 2.6 + c.rf(-0.4, 0.4), PI * 0.5 + c.rf(-0.5, 0.5), Color(0.34, 0.44, 0.30), 0.8)
	P.board(c, "e", 5.6, 15, 4.6)
	P.board(c, "w", 5.6, 1, 4.6)
	c.at(33.0, 9.0, -PI * 0.5)
	P.teacher_desk(c)
	P.posters(c, [14, 1], 0.5)
	P.litter(c, 26)


static func minus(a: Array, b: Array) -> Array:
	return preload("res://tools/landmarks/khs/khs_plan.gd").minus(a, [b])


static func tree(c: RefCounted, p: Vector3, h: float) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.40, 0.34, 0.26)
	var top := p + Vector3(0.3, h * 0.62, -0.2)
	m.tube(PackedVector3Array([p, p + Vector3(0.05, h * 0.2, 0.05), p + Vector3(0.2, h * 0.42, -0.1), top]), 0.13, "bark", 8)
	for i in 9:
		var a := TAU * i / 9.0 + 0.4
		var s := p + Vector3(0.15, h * (0.32 + 0.035 * i), -0.05)
		var d := Vector3(cos(a), 0.75, sin(a)).normalized()
		var L: float = h * c.rf(0.22, 0.34)
		m.col = Color(0.40, 0.34, 0.26)
		m.tube(PackedVector3Array([s, s + d * L * 0.5, s + d * L + Vector3.UP * 0.2]), 0.045, "bark", 5)
		for j in 34:
			var q: Vector3 = s + d * L * c.rf(0.35, 1.15) + Vector3(c.rf(-0.7, 0.7), c.rf(-0.35, 0.6), c.rf(-0.7, 0.7))
			var b := Basis.from_euler(Vector3(c.rf(-0.9, 0.9), c.rf(0, 6.2), c.rf(-0.6, 0.6)))
			var sz: float = c.rf(0.07, 0.15)
			m.col = Color(0.36, 0.42, 0.14).lerp(Color(0.62, 0.48, 0.14), c.rf(0, 0.7)) * c.rf(0.75, 1.15)
			var e1 := b.x * sz
			var e2 := b.z * sz * 1.3
			m.quad(q - e2, q + e1, q + e2, q - e1, "leaf")
			m.quad(q - e1, q + e2, q + e1, q - e2, "leaf")


# A nest of sandbags under the open hatch, a chair facing the highway, 214 cigarette ends and nobody.
static func lookout(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var hole: Array = c.room.roof_hole
	var y: float = c.plan.top_of(c.id)
	c.world()
	m.col = Color(0.55, 0.53, 0.47)
	for q: Array in minus([c.x0, c.z0, c.x1, c.z1], hole):
		m.flat(q[0], q[1], q[2], q[3], y, "plaster", true)
	m.col = Color(0.42, 0.42, 0.40)
	for e: Array in [[hole[0], hole[1], hole[2], hole[1] + 0.06], [hole[0], hole[3] - 0.06, hole[2], hole[3]], [hole[0], hole[1], hole[0] + 0.06, hole[3]], [hole[2] - 0.06, hole[1], hole[2], hole[3]]]:
		m.box(Vector3(e[0], y - 0.02, e[1]), Vector3(e[2], y + 0.75, e[3]), "metal")
	c.at(2.8, 2.2)
	m.col = Color(0.46, 0.46, 0.44)  # ladder up to the hatch
	for s: float in [-0.28, 0.28]:
		P.rod(c, Vector3(s, 0, 0.5), Vector3(s, 4.6, -0.6), 0.024, "metal")
	for i in 14:
		P.rod(c, Vector3(-0.28, 0.3 + i * 0.31, 0.43 - i * 0.074), Vector3(0.28, 0.3 + i * 0.31, 0.43 - i * 0.074), 0.016, "metal")
	c.on("e", 6.6)
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.6))
	P.barrier(c, 2.6, 5)
	c.at(3.6, 6.6, PI * 0.5)
	c.model("ArmChair_01")
	P.box_card(c, Vector3(0.9, 0, 0.1), Vector3(0.5, 0.4, 0.4), 0.2)
	c.model("cigarette_pack", Vector3(0.85, 0.4, 0.1), 0.4, 1.4, false)
	c.on("n", 2.8, 1.8)
	P.poster(c, 40, 0.4)
	c.on("w", 4.6, 1.9)
	P.text(c, "N 12   E 31\nS 9    W ???", "typewriter", 0.2, Color(0.12, 0.11, 0.10), 0.004, "dark")
	P.claim(c, "w", 4.6, 2.4)
	c.at(2.8, 4.2, 0.0, 2.8)
	c.light(Vector3.ZERO, DAY, 1.3, 6.5)
	P.pendant(c, 2.8, 8.6, 0.8, Color(0.2, 0.2, 0.2), WARM, 1.8, 6.5, 0.16)
	P.litter(c, 6)


# Whoever watched the front lawn from here had a rifle rest, a range card, twenty coffees and a very bad year.
static func sniper(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.troffer(c, 4.0, 3.0, true, 0, TUBE, 1.5)
	P.troffer(c, 11.6, 3.0, true, 2)
	P.troffer(c, 11.0, 7.6, true, 0, COLD, 1.3)
	for i in 3:
		c.at(3.0 + i * 4.4, c.l - 1.6)
		P.barrier(c, 2.6, 6)
	c.at(7.4, c.l - 3.0, PI + 0.3)
	P.stool(c, 0.5)
	c.at(8.6, c.l - 2.8, 0.3)
	P.box_card(c, Vector3.ZERO, Vector3(0.6, 0.45, 0.45), 0.0, false)
	for i in 7:
		N._mug(c, Vector3(c.rf(-0.22, 0.22), 0.45 if i < 4 else 0.0, c.rf(-0.15, 0.15) if i < 4 else 0.4 + 0.06 * i), c.pick(P.PLASTICS))
	c.at(7.0, c.l - 2.4)
	for i in 40:
		m.col = Color(0.66, 0.50, 0.20)
		m.tbox(Vector3(c.rf(-2.0, 2.0), 0.008, c.rf(-0.8, 0.5)), Vector3(0.012, 0.012, 0.045), "brass", c.rf(0, 6))
	c.on("w", 6.0, 1.0)  # the range card
	m.col = Color(0.60, 0.55, 0.42)
	m.quad(Vector3(-1.6, 0, 0.01), Vector3(1.6, 0, 0.01), Vector3(1.6, 1.6, 0.01), Vector3(-1.6, 1.6, 0.01), "card")
	m.col = Color(0.14, 0.13, 0.12)
	var keep := m.frame
	for r: float in [0.4, 0.8, 1.2]:
		var pts := PackedVector3Array()
		for i in 25:
			pts.append(Vector3(cos(PI * i / 24.0) * r * 1.2, 0.08 + sin(PI * i / 24.0) * r, 0.014))
		m.tube(pts, 0.008, "dark", 3)
	for a: Array in [["100", 0.0, 0.52], ["200", 0.0, 0.92], ["300", 0.0, 1.32], ["bus", -0.8, 0.5], ["FLAG", 0.7, 0.7], ["fence", -0.6, 1.15], ["DO NOT shoot gary", 0.65, 0.24]]:
		m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(a[1], a[2], 0.014))
		P.text(c, a[0], "marker", 0.12, Color(0.45, 0.08, 0.06) if a[1] else Color(0.14, 0.13, 0.12), 0.002, "dark")
	m.frame = keep
	P.claim(c, "w", 6.0, 3.6)
	P.board(c, "e", 5.8, 10, 4.4)
	c.at(12.8, 1.9, 0.2)
	P.bed(c, Color(0.32, 0.34, 0.24), false)
	for i in 5:
		P.place_set(c, 4.2 + i * 1.5, 1.4 + 0.5 * (i % 2), c.rf(0, 6), Color(0.40, 0.32, 0.22), 0.9)
	P.posters(c, [40, 2, 39], 0.5)
	P.litter(c, 12)


# Two rooms of tile back to back; the last stall is locked from the inside, and has been answered from the inside.
static func restrooms(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.troffer(c, 3.6, 3.4, false, 0, Color(0.88, 1.0, 0.92), 1.4)
	P.troffer(c, 12.0, 3.4, false, 0, WARM, 1.4)
	P.troffer(c, 7.6, 8.4, true, 0, COLD, 1.1)
	c.at(8.6, 0)  # the party wall, open at the window end
	m.col = Color(0.58, 0.62, 0.56)
	m.box(Vector3(-0.08, 0, 0), Vector3(0.08, c.ceil_y, 7.6), "tile")
	c.solid(Vector3(-0.08, 0, 0), Vector3(0.08, 3.3, 7.6))
	for side in 2:
		var s := "w" if side == 0 else "e"
		for i in 4:  # stalls along the outer walls
			c.on(s, (c.l - 2.6 - i * 1.25) if side == 0 else (2.6 + i * 1.25))
			toilet(c)
			var col := Color(0.24, 0.38, 0.40) if side == 0 else Color(0.54, 0.30, 0.24)
			m.col = col
			for u: float in [-0.62, 0.62]:
				m.box(Vector3(u - 0.015, 0.2, 0.0), Vector3(u + 0.015, 1.95, 1.5), "metal")
			var keep := m.frame
			var a: float = 0.0 if i == 3 else c.rf(0.5, 1.8)
			m.frame = keep * Transform3D(Basis(Vector3.UP, a), Vector3(-0.58, 0, 1.5))
			m.col = col * 1.08
			m.box(Vector3(0, 0.2, -0.015), Vector3(1.12 if i == 3 else 0.7, 1.95, 0.015), "metal")
			if i == 3:
				m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0.56, 1.35, 0.018))
				P.text(c, "NO", "marker", 0.2, Color(0.76, 0.72, 0.62), 0.002, "card")
			m.frame = keep
			c.solid(Vector3(-0.62, 0, 0), Vector3(0.62, 1.9, 0.75))
			if i == 3:
				c.solid(Vector3(-0.62, 0, 1.4), Vector3(0.62, 1.9, 1.55))
	for side in 2:  # basins on the party wall
		c.at(8.6 + (-0.08 if side == 0 else 0.08), 4.4, -PI * 0.5 if side == 0 else PI * 0.5)
		for i in 3:
			var u := -1.3 + i * 1.3
			m.col = Color(0.72, 0.72, 0.66)
			if side == 1 and i == 1:
				m.tbox(Vector3(u, 0.12, 0.4), Vector3(0.5, 0.18, 0.4), "porcelain", 0.4, 0.3)
			else:
				m.lathe(Vector3(u, 0.72, 0.24), PackedVector2Array([Vector2(0.09, 0), Vector2(0.24, 0.12), Vector2(0.25, 0.16), Vector2(0.21, 0.16), Vector2(0.10, 0.06), Vector2(0.001, 0.05)]), 14, "porcelain")
				m.col = Color(0.6, 0.6, 0.58)
				P.pipe(c, [Vector3(u, 0.88, 0.05), Vector3(u, 1.0, 0.05), Vector3(u, 1.0, 0.18)], 0.013)
				P.pipe(c, [Vector3(u, 0.72, 0.2), Vector3(u, 0.45, 0.2), Vector3(u, 0.45, 0.0)], 0.02)
			m.col = Color(0.36, 0.40, 0.40)
			m.quad(Vector3(u - 0.4, 1.2, 0.01), Vector3(u + 0.4, 1.2, 0.01), Vector3(u + 0.4, 2.0, 0.01), Vector3(u - 0.4, 2.0, 0.01), "mirror")
		c.solid(Vector3(-1.6, 0.5, 0), Vector3(1.6, 0.9, 0.48))
	c.at(5.4, 6.2, 0.0, 0.004)
	m.col = Color(0.26, 0.30, 0.28)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.4, 0), Vector2(0.001, 0.001)]), 12, "wet")
	P.posters(c, [21, 16], 0.4)
	P.litter(c, 9)


static func toilet(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.74, 0.74, 0.68)
	m.box(Vector3(-0.22, 0.42, 0.02), Vector3(0.22, 0.82, 0.2), "porcelain")
	m.box(Vector3(-0.24, 0.82, 0.01), Vector3(0.24, 0.86, 0.22), "porcelain")
	m.lathe(Vector3(0, 0, 0.42), PackedVector2Array([Vector2(0.12, 0), Vector2(0.11, 0.12), Vector2(0.20, 0.36), Vector2(0.21, 0.4), Vector2(0.15, 0.4), Vector2(0.06, 0.24), Vector2(0.001, 0.22)]), 14, "porcelain")
	if c.chance(0.7):
		m.col = Color(0.16, 0.15, 0.14)
		m.ring(Vector3(0, 0.415, 0.42), 0.18, 0.022, "plastic", 16, Basis(), 5)


# Thirty desks in perfect lines, thirty papers, twenty-two pupils. The clock stopped with four minutes left; nobody has looked up.
static func exam(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 3, 2, COLD, 1.25, 0.25)
	P.board(c, "e", 5.6, 7, 4.8)
	P.clock(c, "e", 5.6, 2.72, 10.93)
	var cloths := [Color(0.24, 0.32, 0.46), Color(0.46, 0.18, 0.16), Color(0.32, 0.40, 0.26), Color(0.52, 0.46, 0.32), Color(0.30, 0.24, 0.34)]
	for r in 5:
		for i in 5:
			var x := 2.0 + r * 2.0
			var z := 1.9 + i * 1.75
			if not c.clear(x, z, 0.5):
				continue
			c.at(x, z, PI * 0.5)
			P.desk(c, P.WOOD)
			P.sheet(c, Vector3(0.0, 0.748, 0.02), 47 if (r + i) % 9 else 41, 0.21)
			m.col = Color(0.70, 0.52, 0.14)
			m.tbox(Vector3(0.18, 0.752, 0.02), Vector3(0.008, 0.008, 0.17), "wood", 0.1)
			var keep := m.frame
			m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.55))
			P.chair(c, Color(0.28, 0.36, 0.46))
			if (r * 5 + i) % 7 != 3:
				m.frame = keep * Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0, 0.38, -0.5))
				P.bones(c, cloths[(r * 3 + i) % 5])
			m.frame = keep
	c.at(13.4, 5.6, -PI * 0.5)
	P.teacher_desk(c, 1.7)
	c.at(14.5, 5.6, -PI * 0.5)
	c.model("pp_office_chair")
	c.at(14.4, 5.6, -PI * 0.5, 0.45)
	P.bones(c, Color(0.40, 0.33, 0.24))
	c.on("w", 6.0, 2.5)
	P.text(c, "HONOR CODE: WE DO NOT LEAVE EARLY", "playfair", 0.24, Color(0.22, 0.16, 0.11), 0.004, "dark")
	c.on("n", 8.0)
	P.bookcase(c, 1.8, 1.5)
	P.claim(c, "n", 8.0, 2.0)
	P.radiators(c, "s")
	P.posters(c, [47, 4, 7], 0.5)


# Glass over beds of tomatoes that won: the only room in the building that smells good. Mist pipes, a scarecrow in a lab coat, honey.
static func greenhouse(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var hole: Array = c.room.roof_hole
	c.world()
	# a ridge of glass on steel ribs over the whole room
	var y0: float = c.plan.top_of(c.id)
	var zc: float = (hole[1] + hole[3]) * 0.5
	var yr := y0 + 2.3
	var steel := Color(0.62, 0.64, 0.58)
	for z: float in [hole[1], hole[3]]:
		var n := 12
		for i in n:
			var xa: float = lerpf(hole[0], hole[2], float(i) / n)
			var xb: float = lerpf(hole[0], hole[2], float(i + 1) / n)
			var a := Vector3(xa, y0 + 0.4, z)
			var b := Vector3(xb, y0 + 0.4, z)
			var t := Vector3(xb, yr, zc)
			var u := Vector3(xa, yr, zc)
			if not (i in [3, 8] and z < zc):
				if z < zc:
					m.quad(b, a, u, t, "roofglass")
				else:
					m.quad(a, b, t, u, "roofglass")
			m.col = steel
			m.tube(PackedVector3Array([a, u]), 0.045, "metal", 5)
		for h: float in [0.33, 0.66]:
			m.tube(PackedVector3Array([Vector3(hole[0], lerpf(y0 + 0.4, yr, h), lerpf(z, zc, h)), Vector3(hole[2], lerpf(y0 + 0.4, yr, h), lerpf(z, zc, h))]), 0.03, "metal", 4)
	m.tube(PackedVector3Array([Vector3(hole[0], yr, zc), Vector3(hole[2], yr, zc)]), 0.07, "metal", 6)
	for x: float in [hole[0], hole[2]]:  # brick gables and curbs
		m.col = Color(0.74, 0.56, 0.47)
		var s := 1.0 if x > hole[0] + 1.0 else -1.0
		m.quad(Vector3(x, y0, zc - s * -4.9), Vector3(x, y0, zc - s * 4.9), Vector3(x, yr, zc + 0.05 * -s), Vector3(x, yr, zc + 0.05 * s), "brick")
		m.quad(Vector3(x, y0, zc - s * 4.9), Vector3(x, y0, zc - s * -4.9), Vector3(x, yr, zc + 0.05 * s), Vector3(x, yr, zc + 0.05 * -s), "brick")
	m.col = steel
	for z: float in [hole[1], hole[3]]:
		m.box(Vector3(hole[0], y0 - 0.02, z - 0.08), Vector3(hole[2], y0 + 0.45, z + 0.08), "conc")
	for q: Array in minus([c.x0, c.z0, c.x1, c.z1], hole):
		m.flat(q[0], q[1], q[2], q[3], y0, "plaster", true)
	c.world()
	c.solid(Vector3(hole[0], y0 + 0.9, hole[1]), Vector3(hole[2], y0 + 1.2, hole[3]))
	# beds
	for r in 3:
		for i in 4:
			c.at(4.0 + i * 4.6, 4.0 + r * 2.4)
			bed(c, 3.4, 1.0, (r * 4 + i) % 5)
	for x: float in [6.4, 15.6]:  # mist pipes and grow lamps
		c.at(x, 6.4, 0.0, 2.9)
		m.col = Color(0.26, 0.26, 0.28)
		m.box(Vector3(-3.6, 0, -0.14), Vector3(3.6, 0.1, 0.14), "metal")
		m.col = Color(1.0, 0.62, 0.86)
		m.quad(Vector3(-3.5, -0.004, -0.1), Vector3(3.5, -0.004, -0.1), Vector3(3.5, -0.004, 0.1), Vector3(-3.5, -0.004, 0.1), "lamp")
		c.light(Vector3(0, -0.5, 0), Color(1.0, 0.66, 0.86), 1.9, 7.5)
		m.col = Color(0.3, 0.3, 0.3)
		for s: float in [-3.4, 3.4]:
			P.rod(c, Vector3(s, 0.1, 0), Vector3(s, 2.4, 0), 0.008, "metal", 4)
	c.at(11.0, 2.4, 0.0, 2.9)
	c.light(Vector3.ZERO, WARM, 1.4, 7.0)
	c.at(20.4, 2.2, -0.6)  # the scarecrow
	m.col = Color(0.54, 0.41, 0.26)
	P.rod(c, Vector3.ZERO, Vector3(0, 1.8, 0), 0.03, "wood_s")
	P.rod(c, Vector3(-0.75, 1.35, 0), Vector3(0.75, 1.35, 0), 0.025, "wood_s")
	m.col = Color(0.72, 0.71, 0.65)
	m.lathe(Vector3(0, 0.55, 0), PackedVector2Array([Vector2(0.30, 0), Vector2(0.24, 0.45), Vector2(0.20, 0.8), Vector2(0.07, 0.92)]), 10, "cloth")
	for s: float in [-1.0, 1.0]:
		m.tube(PackedVector3Array([Vector3(s * 0.12, 1.35, 0), Vector3(s * 0.7, 1.33, 0)]), 0.09, "cloth", 7)
	m.col = Color(0.60, 0.50, 0.32)
	m.lathe(Vector3(0, 1.48, 0), PackedVector2Array([Vector2(0.05, 0), Vector2(0.14, 0.08), Vector2(0.13, 0.24), Vector2(0.001, 0.3)]), 10, "cloth")
	m.col = Color(0.72, 0.42, 0.12)
	for s: float in [-0.055, 0.055]:
		m.tbox(Vector3(s, 1.65, 0.125), Vector3(0.07, 0.05, 0.02), "plastic")
	c.on("w", 6.0)
	P.counter(c, 4.4, 0.9, 0.6, Color(0.42, 0.45, 0.36), Color(0.50, 0.50, 0.46), "stone")
	P.sink(c, Vector3(-1.4, 0.9, 0.3), 0.6, 0.4)
	for i in 9:
		m.col = Color(0.72, 0.48, 0.12)
		m.cyl(Vector3(-0.6 + i * 0.28, 0.9, 0.25 + 0.12 * (i % 2)), 0.055, 0.13, "plastic", 9)
		m.col = Color(0.56, 0.20, 0.15)
		m.cyl(Vector3(-0.6 + i * 0.28, 1.03, 0.25 + 0.12 * (i % 2)), 0.058, 0.02, "metal", 9)
	P.claim(c, "w", 6.0, 4.8)
	c.on("w", 6.0, 1.9)
	P.text(c, "WATER US. WE REMEMBER.", "marker", 0.22, Color(0.20, 0.30, 0.16), 0.004, "dark")


static func bed(c: RefCounted, w: float, d: float, crop: int) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.48, 0.35, 0.22)
	for z: float in [-d * 0.5, d * 0.5]:
		m.box(Vector3(-w * 0.5, 0, z - 0.03), Vector3(w * 0.5, 0.55, z + 0.03), "wood")
	for x: float in [-w * 0.5, w * 0.5]:
		m.box(Vector3(x - 0.03, 0, -d * 0.5), Vector3(x + 0.03, 0.55, d * 0.5), "wood")
	m.col = Color(0.22, 0.16, 0.10)
	m.flat(-w * 0.5, -d * 0.5, w * 0.5, d * 0.5, 0.5, "soil")
	c.solid(Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0.55, d * 0.5))
	for i in 7:
		var p := Vector3(-w * 0.5 + (i + 0.5) * w / 7.0, 0.5, c.rf(-0.2, 0.2))
		match crop:
			0, 3:  # tomatoes / peppers on canes
				m.col = Color(0.52, 0.42, 0.26)
				P.rod(c, p, p + Vector3(0, 1.3, 0), 0.008, "wood_s", 3)
				for j in 5:
					H.leaves(c, p + Vector3(0, 0.15 + j * 0.22, 0), 4, 0.24, true)
				for j in 5:
					m.col = Color(0.62, 0.12, 0.08) if crop == 0 else Color(0.70, 0.48, 0.10)
					var q := p + Vector3(c.rf(-0.12, 0.12), c.rf(0.25, 1.0), c.rf(-0.12, 0.12))
					m.lathe(q, PackedVector2Array([Vector2(0.001, 0), Vector2(0.035, 0.03), Vector2(0.001, 0.06)]), 6, "balloon")
			1:  # cabbages
				m.col = Color(0.34, 0.46, 0.26)
				m.lathe(p, PackedVector2Array([Vector2(0.06, 0), Vector2(0.14, 0.08), Vector2(0.10, 0.18), Vector2(0.001, 0.2)]), 8, "balloon")
				H.leaves(c, p, 6, 0.2, true)
			2:
				H.leaves(c, p, 9, 0.7, true)
			4:  # sunflowers
				m.col = Color(0.30, 0.42, 0.18)
				P.rod(c, p, p + Vector3(0.05, 1.5, 0), 0.014, "leaf", 4)
				H.leaves(c, p + Vector3(0, 0.4, 0), 5, 0.35, true)
				var keep := m.frame
				m.frame = keep * Transform3D(Basis(Vector3.RIGHT, 0.5), p + Vector3(0.05, 1.5, 0))
				m.col = Color(0.78, 0.56, 0.10)
				for q2 in 10:
					var a := TAU * q2 / 10.0
					var e := Vector3(cos(a), 0, sin(a))
					var sd := Vector3(-e.z, 0, e.x) * 0.035
					m.quad(e * 0.07 + sd, e * 0.07 - sd, e * 0.19 - sd * 0.3, e * 0.19 + sd * 0.3, "leaf")
					m.quad(e * 0.07 - sd, e * 0.07 + sd, e * 0.19 + sd * 0.3, e * 0.19 - sd * 0.3, "leaf")
				m.col = Color(0.22, 0.13, 0.07)
				m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.09, 0), Vector2(0.07, 0.025), Vector2(0.001, 0.03)]), 10, "soil")
				m.frame = keep


# The town as the geography class left it, 1:300, kept up to date by someone: crosses, toy cows, a very small loper.
static func model_town(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 4, 2, TUBE, 1.2, 0.4)
	c.at(13.0, 5.8)
	var W2 := 8.0
	var D := 2.7
	m.col = Color(0.44, 0.31, 0.19)
	m.box(Vector3(-W2 - 0.08, 0.55, -D - 0.08), Vector3(W2 + 0.08, 0.86, D + 0.08), "wood")
	for x: float in [-7.4, -2.5, 2.5, 7.4]:
		for z: float in [-2.2, 2.2]:
			m.box(Vector3(x - 0.07, 0, z - 0.07), Vector3(x + 0.07, 0.55, z + 0.07), "wood")
	m.col = Color(0.44, 0.43, 0.24)
	m.flat(-W2, -D, W2, D, 0.87, "carpet")
	c.solid(Vector3(-W2, 0, -D), Vector3(W2, 0.95, D))
	m.col = Color(0.24, 0.38, 0.46)  # the river
	var pts := []
	for i in 21:
		pts.append(Vector3(-W2 + i * 0.8, 0.876, 1.9 + 0.35 * sin(i * 0.6)))
	for i in 20:
		m.quad(pts[i] + Vector3(0, 0, 0.22), pts[i + 1] + Vector3(0, 0, 0.22), pts[i + 1] - Vector3(0, 0, 0.22), pts[i] - Vector3(0, 0, 0.22), "wet")
	m.col = Color(0.30, 0.30, 0.29)
	for i in 12:
		m.box(Vector3(-W2 + 0.7 + i * 1.3, 0.87, -D), Vector3(-W2 + 0.79 + i * 1.3, 0.878, 1.35), "card")
	for i in 5:
		m.box(Vector3(-W2, 0.87, -2.4 + i * 0.85), Vector3(W2, 0.877, -2.32 + i * 0.85), "card")
	m.box(Vector3(-W2, 0.87, 1.36), Vector3(W2, 0.885, 1.5), "card")
	m.col = Color(0.50, 0.40, 0.30)  # the arch over the road
	m.box(Vector3(5.0, 0.87, 1.15), Vector3(5.16, 1.2, 1.3), "card")
	m.box(Vector3(5.0, 0.87, 1.56), Vector3(5.16, 1.2, 1.7), "card")
	m.box(Vector3(4.96, 1.2, 1.1), Vector3(5.2, 1.3, 1.75), "card")
	for i in 210:  # houses
		var x: float = -W2 + 0.95 + (i % 12) * 1.3 + c.rf(0.05, 1.0)
		var z: float = -2.4 + 0.85 * (i / 12 % 4) + (0.17 if i % 2 else 0.62) + c.rf(-0.05, 0.05)
		if x > W2 - 0.2 or z > 1.25:
			continue
		var h: float = c.rf(0.05, 0.10) if absf(x) > 2.0 else c.rf(0.08, 0.26)
		m.col = c.pick([Color(0.62, 0.57, 0.46), Color(0.46, 0.27, 0.20), Color(0.38, 0.44, 0.46), Color(0.56, 0.48, 0.34)])
		m.box(Vector3(x - 0.07, 0.87, z - 0.055), Vector3(x + 0.07, 0.87 + h, z + 0.055), "card", false)
		if absf(x) > 2.0:
			m.col = Color(0.28, 0.20, 0.17)
			var a := 0.87 + h
			m.quad(Vector3(x - 0.08, a, z + 0.065), Vector3(x + 0.08, a, z + 0.065), Vector3(x + 0.08, a + 0.05, z), Vector3(x - 0.08, a + 0.05, z), "card")
			m.quad(Vector3(x + 0.08, a, z - 0.065), Vector3(x - 0.08, a, z - 0.065), Vector3(x - 0.08, a + 0.05, z), Vector3(x + 0.08, a + 0.05, z), "card")
	for i in 60:  # trees and flags
		var x: float = c.rf(-W2 + 0.2, W2 - 0.2)
		var z: float = c.rf(-D + 0.1, 1.2)
		m.col = Color(0.30, 0.38, 0.16)
		m.lathe(Vector3(x, 0.87, z), PackedVector2Array([Vector2(0.01, 0), Vector2(0.01, 0.03), Vector2(0.04, 0.05), Vector2(0.001, 0.13)]), 5, "leaf")
		if i % 3 == 0:
			m.col = Color(0.62, 0.10, 0.08)
			P.rod(c, Vector3(x + 0.1, 0.87, z), Vector3(x + 0.1, 1.12, z), 0.003, "metal", 3)
			m.box(Vector3(x + 0.1, 1.07, z - 0.001), Vector3(x + 0.17, 1.12, z + 0.001), "cloth")
	P.board(c, "e", 5.6, 3, 4.6)
	c.on("w", 5.6, 1.1)
	P.text(c, "KEARNEY - POPULATION", "oswald", 0.3, Color(0.20, 0.22, 0.26), 0.02, "wood")
	c.on("w", 5.6, 0.62)
	P.text(c, "30,787   9,411   1,206   88   12 ?", "marker", 0.24, Color(0.42, 0.09, 0.07), 0.003, "dark")
	P.claim(c, "w", 5.6, 5.6)
	for i in 5:
		c.at(5.5 + i * 3.6, 9.4 if i % 2 else 2.0, PI if i % 2 else 0.0)
		P.stool(c, 0.5)
	P.radiators(c, "s")
	P.posters(c, [33, 34, 14], 0.55)
	P.litter(c, 8)


# Dice, dungeon screens and a throne of beanbags; the campaign notes predicted most of it. Purple lamp.
static func games_club(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 5.4, 6.2, 0.8, Color(0.24, 0.16, 0.32), Color(0.86, 0.66, 1.0), 2.8, 8.5, 0.4)
	P.pendant(c, 9.6, 2.4, 0.5, Color(0.24, 0.16, 0.32), WARM, 1.6, 6.0, 0.2)
	c.at(5.4, 6.2, 0.1)
	P.table(c, 2.6, 1.5, 0.76, Color(0.32, 0.20, 0.13), Color(0.22, 0.14, 0.09))
	m.col = Color(0.50, 0.46, 0.34)
	m.box(Vector3(-1.0, 0.761, -0.55), Vector3(0.9, 0.765, 0.55), "card")
	m.col = Color(0.30, 0.27, 0.22)
	for i in 12:
		m.box(Vector3(-1.0 + i * 0.16, 0.7655, -0.55), Vector3(-0.995 + i * 0.16, 0.766, 0.55), "dark")
	for i in 7:
		m.box(Vector3(-1.0, 0.7655, -0.55 + i * 0.18), Vector3(0.9, 0.766, -0.545 + i * 0.18), "dark")
	for i in 11:  # figures: a hall monitor, a cat, a very large lunch lady
		m.col = c.pick([Color(0.50, 0.20, 0.16), Color(0.26, 0.36, 0.48), Color(0.60, 0.52, 0.28), Color(0.40, 0.40, 0.38)])
		var s := 2.0 if i == 4 else 1.0
		m.lathe(Vector3(-0.85 + (i * 7 % 11) * 0.16, 0.766, -0.4 + (i % 5) * 0.2), PackedVector2Array([Vector2(0.022, 0), Vector2(0.012, 0.012), Vector2(0.02, 0.03), Vector2(0.008, 0.045), Vector2(0.012, 0.055), Vector2(0.001, 0.066)]) if s == 1.0 else PackedVector2Array([Vector2(0.05, 0), Vector2(0.03, 0.02), Vector2(0.05, 0.07), Vector2(0.02, 0.10), Vector2(0.03, 0.12), Vector2(0.001, 0.15)]), 7, "wood_s")
	m.col = Color(0.42, 0.16, 0.14)
	for i in 3:
		m.tbox(Vector3(1.15, 0.92, -0.4 + i * 0.36), Vector3(0.012, 0.32, 0.36), "card", (i - 1) * 0.35)
	for i in 6:
		m.col = c.pick([Color(0.6, 0.14, 0.12), Color(0.2, 0.4, 0.56), Color(0.72, 0.6, 0.2)])
		m.tbox(Vector3(c.rf(-0.8, 0.8), 0.775, c.rf(-0.5, 0.5)), Vector3(0.022, 0.022, 0.022), "plastic", c.rf(0, 3), 0.6)
	for i in 5:
		var a := TAU * i / 5.0 + 0.6
		c.at(5.4 + cos(a) * 1.9, 6.2 + sin(a) * 1.5, -a - PI * 0.5)
		if i == 0:
			c.model("ArmChair_01")
		else:
			P.chair(c, Color(0.32, 0.24, 0.40))
	c.on("n", 5.6)
	P.bookcase(c, 4.0, 2.0, 0.4, 0.45, Color(0.34, 0.22, 0.15))
	for i in 14:
		m.col = c.pick([Color(0.52, 0.18, 0.15), Color(0.22, 0.34, 0.50), Color(0.62, 0.50, 0.20), Color(0.30, 0.42, 0.28)])
		m.tbox(Vector3(-1.7 + (i % 7) * 0.55, 0.15 + (i / 7) * 0.38 + 0.03, 0.05), Vector3(0.42, 0.07, 0.3), "card", 0.05)
	P.claim(c, "n", 5.6, 4.2)
	c.on("e", 6.4)
	P.table(c, 1.8, 0.6, 0.6)
	c.model("Television_01", Vector3(0, 0.6, 0.3), 0.0, 1.2, false)
	P.claim(c, "e", 6.4, 2.0)
	for i in 3:
		c.at(8.6 + 0.3 * i, 7.4 + i * 1.1)
		m.col = [Color(0.40, 0.18, 0.40), Color(0.20, 0.34, 0.40), Color(0.52, 0.40, 0.16)][i]
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.36, 0), Vector2(0.45, 0.12), Vector2(0.36, 0.32), Vector2(0.10, 0.45), Vector2(0.001, 0.44)]), 12, "leather")
	c.on("s", 5.6, 2.2)
	P.text(c, "ROLL FOR INITIATIVE", "rye", 0.42, Color(0.66, 0.50, 0.22), 0.02, "wood")
	P.posters(c, [10, 10, 34, 43], 0.55)
	P.litter(c, 10)


# Wooden risers, a grand old upright, forty folders and one voice left on tape. The acoustics are excellent.
static func choir(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 4, WARM, 1.35, 0.3)
	for r in 3:  # risers along the window wall, facing west
		c.at(c.w - 1.0 - (2 - r) * 1.15, 12.0)
		m.col = Color(0.56, 0.40, 0.25)
		var h := 0.24 * (r + 1)
		m.box(Vector3(-0.575, 0, -7.4), Vector3(0.575 if r < 2 else 0.95, h, 7.4), "wood")
		c.solid(Vector3(-0.575, 0, -7.4), Vector3(0.95, h, 7.4))
		for i in 12:
			c.at(c.w - 1.0 - (2 - r) * 1.15, 5.2 + i * 1.2 + c.rf(-0.1, 0.1), -PI * 0.5 + c.rf(-0.15, 0.15), h)
			if c.chance(0.8):
				P.chair(c, Color(0.40, 0.15, 0.17), false)
			elif c.chance(0.5):
				P.bones(c, Color(0.18, 0.26, 0.46))
	c.at(3.0, 8.4, PI * 0.5 + 0.2)
	c.model("pp_piano")
	c.at(4.6, 8.7, -PI * 0.5 + 0.2)
	P.stool(c, 0.5, Color(0.14, 0.12, 0.11))
	c.at(5.0, 12.2, PI * 0.5)
	m.col = Color(0.44, 0.31, 0.20)
	m.box(Vector3(-0.6, 0, -0.6), Vector3(0.6, 0.2, 0.6), "strip")
	N._stand(c, Vector3(0, 0.2, 0.3), false)
	P.board(c, "w", 9.8, 11, 4.4)
	c.on("w", 5.0)
	P.bookcase(c, 3.0, 2.0, 0.4, 0.95, Color(0.42, 0.28, 0.16))
	P.claim(c, "w", 5.0, 3.2)
	for i in 12:  # robes on hooks
		c.on("s", 3.0 + i * 0.5, 1.95)
		if c.bare("s", 2.7 + i * 0.5, 3.3 + i * 0.5):
			robe(c)
	P.claim(c, "s", 5.8, 6.6)
	for i in 5:  # paper stars from the ceiling
		c.at(2.6 + 1.4 * i, 4.0 + 3.4 * i, 0.0, c.ceil_y)
		m.col = Color(0.4, 0.4, 0.4)
		P.rod(c, Vector3.ZERO, Vector3(0, -0.7, 0), 0.003, "rubber", 3)
		m.col = Color(0.68, 0.52, 0.22)
		for q in 5:
			var a := TAU * q / 5.0
			m.quad(Vector3(0, -0.9, 0.03), Vector3(cos(a - 0.5) * 0.09, -0.9 + sin(a - 0.5) * 0.09, 0), Vector3(cos(a) * 0.24, -0.9 + sin(a) * 0.24, 0), Vector3(cos(a + 0.5) * 0.09, -0.9 + sin(a + 0.5) * 0.09, 0), "leaf")
			m.quad(Vector3(0, -0.9, -0.03), Vector3(cos(a + 0.5) * 0.09, -0.9 + sin(a + 0.5) * 0.09, 0), Vector3(cos(a) * 0.24, -0.9 + sin(a) * 0.24, 0), Vector3(cos(a - 0.5) * 0.09, -0.9 + sin(a - 0.5) * 0.09, 0), "leaf")
	P.posters(c, [38, 12, 5], 0.55)
	P.litter(c, 16)


static func robe(c: RefCounted) -> void:
	c.m.col = Color(0.18, 0.26, 0.48) * c.rf(0.85, 1.1)
	c.m.lathe(Vector3(0, -1.5, 0.1), PackedVector2Array([Vector2(0.24, 0), Vector2(0.21, 0.5), Vector2(0.17, 1.2), Vector2(0.11, 1.4), Vector2(0.03, 1.46)]), 8, "cloth")
	c.m.col = Color(0.64, 0.50, 0.20)
	c.m.lathe(Vector3(0, -0.32, 0.1), PackedVector2Array([Vector2(0.18, 0), Vector2(0.12, 0.2)]), 8, "cloth")


# The desk that ran every school play, a followspot on the seat of honour, and a sleeping bag under the faders.
static func booth(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	c.at(1.4, 1.9, PI * 0.5)
	W.mixer(c, 2.8)
	c.light(Vector3(0, 1.6, 0), Color(1.0, 0.72, 0.44), 1.6, 5.5)
	c.at(2.5, 1.9, -PI * 0.5)
	c.model("pp_office_chair")
	c.at(1.4, 4.6, -PI * 0.5 + 0.2)  # followspot
	m.col = Color(0.14, 0.14, 0.15)
	for q in 3:
		P.rod(c, Vector3(0, 0.8, 0), Vector3(cos(q * 2.1) * 0.4, 0.02, sin(q * 2.1) * 0.4), 0.02, "metal")
	P.rod(c, Vector3(0, 0.7, 0), Vector3(0, 1.3, 0), 0.03, "metal")
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.2), Vector3(0, 1.4, -0.5))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0), Vector2(0.14, 0.02), Vector2(0.15, 0.6), Vector2(0.18, 0.75), Vector2(0.18, 1.0)]), 14, "metal")
	m.frame = keep
	c.on("e", 6.6)
	for i in 3:  # racks of amplifiers
		m.col = Color(0.16, 0.16, 0.17)
		m.box(Vector3(-1.0 + i * 0.66, 0, 0), Vector3(-0.4 + i * 0.66, 1.8, 0.5), "metal")
		for j in 9:
			m.col = Color(0.26, 0.27, 0.28) * c.rf(0.8, 1.2)
			m.box(Vector3(-0.96 + i * 0.66, 0.1 + j * 0.185, 0.5), Vector3(-0.44 + i * 0.66, 0.27 + j * 0.185, 0.515), "metal", false)
			m.col = c.pick([Color(0.4, 1.0, 0.5), Color(1.0, 0.45, 0.2), Color(0.2, 0.2, 0.2)])
			for q in 4:
				m.box(Vector3(-0.92 + i * 0.66 + q * 0.05, 0.17 + j * 0.185, 0.515), Vector3(-0.90 + i * 0.66 + q * 0.05, 0.19 + j * 0.185, 0.52), "lamp" if c.chance(0.35) else "plastic", false)
	c.solid(Vector3(-1.0, 0, 0), Vector3(1.0, 1.8, 0.5))
	P.claim(c, "e", 6.6, 2.4)
	c.at(1.4, 8.2)
	P.bed(c, Color(0.24, 0.30, 0.22), false)
	P.pendant(c, 2.6, 7.6, 0.4, Color(0.2, 0.2, 0.2), WARM, 1.6, 6.0, 0.16)
	for i in 5:
		m.col = Color(0.09, 0.09, 0.09)
		c.at(3.4, 9.0 - i * 0.3, 0.0)
		m.ring(Vector3(0, 0.03 + 0.03 * i, 0), 0.24, 0.022, "rubber", 16, Basis(), 5)
	P.posters(c, [12, 38], 0.45)
	P.litter(c, 6)


# A star ball that still turns its lamps on, rings of tilted seats, and a dome with the sky as it was the night before.
static func planetarium(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var ct := Vector3(-63.5 - c.x0, 0, 135.0 - c.z0)
	var y: float = c.plan.top_of(c.id) - c.fy
	c.world()
	m.col = Color(0.22, 0.22, 0.28)
	# flat ceiling round the dome: a square with a round hole
	var cx := -63.5
	var cz := 135.0
	var R := 9.6
	for q: Array in minus([c.x0, c.z0, c.x1, c.z1], [cx - 10.0, cz - 10.0, cx + 10.0, cz + 10.0]):
		m.flat(q[0], q[1], q[2], q[3], c.fy + y, "plaster", true)
	for i in 40:
		var a := TAU * i / 40.0
		var a2 := TAU * (i + 1) / 40.0
		var sq := func(t: float) -> Vector2:
			var v := Vector2(cos(t), sin(t))
			return v * 10.0 / maxf(absf(v.x), absf(v.y))
		var o1: Vector2 = sq.call(a)
		var o2: Vector2 = sq.call(a2)
		var q0 := [Vector3(cx + cos(a) * R, c.fy + y, cz + sin(a) * R), Vector3(cx + cos(a2) * R, c.fy + y, cz + sin(a2) * R), Vector3(cx + o2.x, c.fy + y, cz + o2.y), Vector3(cx + o1.x, c.fy + y, cz + o1.y)]
		m.quad(q0[0], q0[3], q0[2], q0[1], "plaster")
		m.quad(q0[0], q0[1], q0[2], q0[3], "plaster")
	c.at(ct.x, ct.z)
	m.col = Color(0.62, 0.48, 0.20)
	m.lathe(Vector3(0, y - 0.35, 0), PackedVector2Array([Vector2(R + 0.02, 0), Vector2(R - 0.15, 0.0), Vector2(R - 0.15, 0.35), Vector2(R, 0.42)]), 48, "brass", 0.0, TAU, true)
	var prof := PackedVector2Array()
	for i in 13:
		var t := PI * 0.5 * i / 12.0
		prof.append(Vector2(maxf(cos(t) * R, 0.001), sin(t) * 5.2))
	m.col = Color(0.040, 0.052, 0.105)
	m.lathe(Vector3(0, y, 0), prof, 48, "sky", 0.0, TAU, true)
	for i in 420:  # stars, a band of them denser: the Milky Way
		var az: float = c.rf(0, TAU)
		var el: float = c.rf(0.06, 1.0) * PI * 0.5
		if i % 2:
			var g: float = c.rf(-1.35, 1.35)
			az = 0.8 + (0.0 if g > 0.0 else PI) + c.rf(-0.16, 0.16) / maxf(0.25, sin(absf(g)))
			el = PI * 0.5 - absf(g) + c.rf(-0.05, 0.05)
		if el < 0.05:
			continue
		var p := Vector3(sin(az) * cos(el) * (R - 0.06), y + sin(el) * 5.14, cos(az) * cos(el) * (R - 0.06))
		var s: float = 0.016 + 0.030 * pow(c.rng.randf(), 4.0)
		var n := (Vector3(0, y, 0) - p).normalized()
		var u := n.cross(Vector3.UP).normalized() * s
		var v := u.normalized().cross(n) * s
		m.col = c.pick([Color(0.9, 0.93, 1.0), Color(1.0, 0.9, 0.74), Color(0.76, 0.86, 1.0)]) * c.rf(0.55, 1.0)
		m.quad(p - u, p - v, p + u, p + v, "lamp")
		m.quad(p - v, p - u, p + v, p + u, "lamp")
	# constellations: the loper, of course, and a plough
	var lope := [Vector2(-0.62, 0.70), Vector2(-0.50, 0.86), Vector2(-0.28, 0.84), Vector2(0.0, 0.80), Vector2(0.22, 0.86), Vector2(0.34, 1.02), Vector2(0.46, 1.16), Vector2(0.52, 1.02), Vector2(0.30, 0.66), Vector2(-0.36, 0.62)]
	var P3 := func(q: Vector2) -> Vector3:
		return Vector3(sin(q.x) * cos(q.y) * (R - 0.08), y + sin(q.y) * 5.1, cos(q.x) * cos(q.y) * (R - 0.08))
	for e: Array in [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [5, 7], [4, 8], [2, 9]]:
		m.col = Color(0.55, 0.66, 0.90)
		m.tube(PackedVector3Array([P3.call(lope[e[0]]), P3.call(lope[e[1]])]), 0.008, "glow", 3)
	# the projector: two star balls on a yoke
	m.col = Color(0.16, 0.17, 0.20)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.9, 0), Vector2(0.85, 0.5), Vector2(0.4, 0.62), Vector2(0.001, 0.62)]), 20, "metal")
	for s: float in [-0.75, 0.75]:
		m.box(Vector3(s - 0.07, 0.55, -0.12), Vector3(s + 0.07, 2.0, 0.12), "metal")
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 1.75, 0))
	m.cyl(Vector3(0, -0.5, 0), 0.24, 1.0, "metal", 14)
	for s: float in [-1.0, 1.0]:
		m.col = Color(0.12, 0.13, 0.16)
		m.lathe(Vector3(0, s * 0.85 - 0.42, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(0.28, 0.1), Vector2(0.42, 0.42), Vector2(0.28, 0.74), Vector2(0.001, 0.84)]), 18, "metal")
		for i in 40:
			var a: float = c.rf(0, TAU)
			var b: float = c.rf(-1.2, 1.2)
			m.col = Color(1.0, 0.95, 0.8)
			m.tbox(Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b)) * 0.41 + Vector3(0, s * 0.85, 0), Vector3(0.022, 0.022, 0.022), "lamp")
	m.frame = keep
	c.solid(Vector3(-0.85, 0, -0.85), Vector3(0.85, 2.4, 0.85))
	c.light(Vector3(0, 2.9, 0), Color(0.62, 0.74, 1.0), 2.6, 11.0)
	for r in 3:  # tilted seats in rings
		var rr := 3.4 + r * 1.75
		var n := 14 + r * 7
		for i in n:
			var a := TAU * i / n
			if fposmod(a + 0.20, PI * 0.5) < 0.40 + 0.10 / (r + 1) or c.chance(0.08):
				continue  # four aisles
			c.at(ct.x + sin(a) * rr, ct.z + cos(a) * rr, a + PI)
			m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3.ZERO)
			P.seat(c, Color(0.18, 0.24, 0.48) * c.rf(0.85, 1.1), true)
			c.solid(Vector3(-0.27, 0, -0.35), Vector3(0.27, 0.9, 0.28))
	for i in 6:  # steady blue lamps at the foot of the walls
		c.on(["n", "s", "e", "w", "n", "s"][i], [5.0, 5.0, 4.0, 13.0, 19.0, 19.0][i], 0.35)
		m.col = Color(0.35, 0.5, 1.0)
		m.box(Vector3(-0.2, 0, 0), Vector3(0.2, 0.08, 0.04), "lamp")
		c.light(Vector3(0, 0.3, 0.6), Color(0.45, 0.58, 1.0), 1.1, 5.0)
	c.on("s", 12.4, 1.3)  # the planets, to scale in opinion only
	for i in 9:
		var r3: float = [0.07, 0.11, 0.12, 0.09, 0.32, 0.27, 0.18, 0.17, 0.05][i]
		m.col = [Color(0.5, 0.46, 0.4), Color(0.7, 0.55, 0.28), Color(0.24, 0.42, 0.52), Color(0.56, 0.27, 0.17), Color(0.66, 0.52, 0.36), Color(0.70, 0.60, 0.38), Color(0.44, 0.62, 0.64), Color(0.24, 0.34, 0.62), Color(0.45, 0.42, 0.4)][i]
		var p2 := Vector3(-5.0 + i * 1.25, 0.6, 0.25)
		m.lathe(p2, PackedVector2Array([Vector2(0.001, -r3), Vector2(r3 * 0.7, -r3 * 0.7), Vector2(r3, 0), Vector2(r3 * 0.7, r3 * 0.7), Vector2(0.001, r3)]), 14, "wood_s")
		if i == 5:
			m.ring(p2, 0.42, 0.02, "wood_s", 24, Basis(Vector3.BACK, 0.4), 4)
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-2.5, -0.2, 0.0))
	P.text(c, "YOU ARE HERE (SORRY)", "typewriter", 0.13, Color(0.70, 0.66, 0.54), 0.004, "paint")
	P.claim(c, "s", 12.4, 11.6)
	P.posters(c, [3, 14], 0.55)
