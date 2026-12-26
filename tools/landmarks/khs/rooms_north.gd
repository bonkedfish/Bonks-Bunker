# RoomsNorth - D-218 what is in the ground-floor rooms north of the north hall: one function per room of the plan. x, z run from the room's north-west corner;
# the hall is at the far end of z. Depends on: KhsCtx, KhsProps, KhsHalls (small shared pieces).
extends RefCounted

const P := preload("res://tools/landmarks/khs/khs_props.gd")
const H := preload("res://tools/landmarks/khs/khs_halls.gd")
const WARM := Color(1.0, 0.80, 0.52)
const TUBE := Color(1.0, 0.93, 0.78)
const COLD := Color(0.82, 0.93, 0.95)
const IRON := Color(0.24, 0.25, 0.26)


# Stepped risers, chairs and stands in arcs, brass and drums where the players dropped them. Story: they kept playing.
static func band(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 4, 2, TUBE, 1.25, 0.35)
	P.board(c, "e", 5.6, 11, 4.2)
	P.clock(c, "e", 1.2)
	for r in 3:  # curved risers round the conductor at (16.2, 5.6)
		var R := 5.2 + r * 2.5
		c.at(16.0, 5.6)
		m.col = Color(0.40, 0.30, 0.23)
		var y := 0.0
		for i in 9 - r:
			var a := -PI * 0.5 + (i - (8 - r) * 0.5) * 0.24
			var keep := m.frame
			m.frame = keep * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, y, R))
			var px: float = (m.frame.origin.x - c.x0)
			var pz: float = (m.frame.origin.z - c.z0)
			if px > 0.6 and pz > 0.6 and pz < c.l - 2.2:
				m.frame = m.frame * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
				if not c.chance(0.12):
					P.chair(c, Color(0.13, 0.13, 0.14))
				_stand(c, Vector3(c.rf(-0.1, 0.1), 0, 0.62), c.chance(0.15))
				if c.chance(0.4):
					_brass(c, Vector3(0.0, 0.47, -0.02), c.rng.randi_range(0, 2))
			m.frame = keep
	c.at(16.0, 5.6)
	m.col = Color(0.42, 0.30, 0.20)
	m.box(Vector3(-0.7, 0, -0.7), Vector3(0.7, 0.18, 0.7), "strip")
	_stand(c, Vector3(-0.35, 0.18, 0), false)
	for a: Array in [[2.0, 1.6, 0.42, 0.34, 0], [3.2, 1.3, 0.24, 0.22, 1], [2.5, 2.7, 0.30, 0.60, 2], [0.95, 2.9, 0.55, 0.45, 0], [1.2, 9.6, 0.36, 0.70, 2], [2.2, 9.2, 0.36, 0.66, 2]]:
		c.at(a[0], a[1], c.rf(0, 3))
		_drum(c, a[2], a[3], a[4])
	c.at(0.35, 6.0, PI * 0.5)  # instrument shelves
	_cases(c)
	c.on("w", 1.3, 2.3)
	P.text(c, "PLAY LOUDER THAN THEY SCREAM", "marker", 0.22, Color(0.10, 0.08, 0.07), 0.004, "dark")
	P.radiators(c, "n")
	P.posters(c, [38, 0, 12, 19], 0.55)
	P.litter(c, 16)


static func _stand(c: RefCounted, p: Vector3, fallen: bool) -> void:
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.48) if fallen else Basis.IDENTITY, p + (Vector3(0, 0.05, 0.3) if fallen else Vector3.ZERO))
	m.col = Color(0.11, 0.11, 0.12)
	P.rod(c, Vector3(0, 0.05, 0), Vector3(0, 1.02, 0), 0.012, "metal")
	for i in 3:
		P.rod(c, Vector3(0, 0.14, 0), Vector3(cos(i * 2.1) * 0.25, 0, sin(i * 2.1) * 0.25), 0.008, "metal", 4)
	m.tbox(Vector3(0, 1.12, 0.0), Vector3(0.5, 0.34, 0.012), "metal", 0.0, 0.5)
	if c.chance(0.6):
		m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, 0.5 - PI * 0.5 + PI * 0.5), Vector3(0, 1.12, -0.012)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		m.col = Color(0.82, 0.79, 0.68)
		m.quad(Vector3(-0.2, -0.14, 0), Vector3(0.2, -0.14, 0), Vector3(0.2, 0.14, 0), Vector3(-0.2, 0.14, 0), "card")
	m.frame = keep


static func _brass(c: RefCounted, p: Vector3, kind: int) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.76, 0.58, 0.24)
	var s: float = [0.55, 1.0, 1.7][kind]
	var pts := [Vector3(-0.22, 0.05, 0), Vector3(0.12, 0.05, 0), Vector3(0.17, 0.09, 0), Vector3(0.12, 0.13, 0), Vector3(-0.12, 0.13, 0), Vector3(-0.16, 0.09, 0), Vector3(-0.10, 0.06, 0.03), Vector3(0.2, 0.10, 0.03)]
	P.pipe(c, pts.map(func(q: Vector3) -> Vector3: return p + q * s), 0.010 * s, "brass", 5)
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.BACK, -PI * 0.5), p + Vector3(0.2, 0.10, 0.03) * s)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.012, 0) * s, Vector2(0.02, 0.08) * s, Vector2(0.04, 0.14) * s, Vector2(0.09, 0.19) * s]), 12, "brass")
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.012, 0) * s, Vector2(0.02, 0.08) * s, Vector2(0.04, 0.14) * s, Vector2(0.088, 0.189) * s]), 12, "brass", 0.0, TAU, true)
	m.frame = keep


static func _drum(c: RefCounted, r: float, h: float, kind: int) -> void:  # 0 bass on its side, 1 snare on a stand, 2 floor drum
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	if kind == 0:
		m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, r, -h * 0.5))
	elif kind == 1:
		m.col = Color(0.5, 0.5, 0.48)
		for i in 3:
			P.rod(c, Vector3(cos(i * 2.1) * 0.28, 0, sin(i * 2.1) * 0.28), Vector3(-cos(i * 2.1) * 0.12, 0.62, -sin(i * 2.1) * 0.12), 0.011)
		m.frame = keep * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.62, 0))
	m.col = [Color(0.50, 0.12, 0.11), Color(0.16, 0.26, 0.46), Color(0.62, 0.50, 0.24)][kind]
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r, 0), Vector2(r, h)]), 20, "plastic")
	m.col = Color(0.60, 0.60, 0.56)
	for y: float in [0.0, h - 0.03]:
		m.lathe(Vector3(0, y, 0), PackedVector2Array([Vector2(r + 0.012, 0), Vector2(r + 0.012, 0.03)]), 20, "steel")
	m.col = Color(0.80, 0.76, 0.64)
	m.lathe(Vector3(0, h - 0.005, 0), PackedVector2Array([Vector2(r, 0), Vector2(0.001, 0)]), 20, "card")
	if kind == 0:
		m.lathe(Vector3(0, 0.005, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(r, 0)]), 20, "card")
	m.frame = keep
	c.solid(Vector3(-r * 0.8, 0, -r * 0.8), Vector3(r * 0.8, h if kind else r * 2.0, r * 0.8))


static func _cases(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for i in 3:
		m.col = Color(0.42, 0.29, 0.18)
		m.box(Vector3(-2.2, 0.1 + i * 0.72, -0.3), Vector3(2.2, 0.14 + i * 0.72, 0.35), "wood")
		var x := -2.0
		while x < 1.7:
			var w: float = c.rf(0.35, 0.95)
			if x + w < 2.1 and not c.chance(0.2):
				m.col = c.pick([Color(0.12, 0.11, 0.11), Color(0.28, 0.19, 0.13), Color(0.20, 0.22, 0.26)])
				var h: float = c.rf(0.2, 0.48)
				m.box(Vector3(x, 0.14 + i * 0.72, -0.2), Vector3(x + w, 0.14 + i * 0.72 + h, 0.3), "leather")
				m.col = Color(0.62, 0.52, 0.28)
				for s: float in [0.25, 0.75]:
					m.box(Vector3(x + w * s - 0.025, 0.14 + i * 0.72 + h * 0.55, 0.3), Vector3(x + w * s + 0.025, 0.14 + i * 0.72 + h * 0.7, 0.315), "brass")
			x += w + 0.06
	m.col = Color(0.42, 0.29, 0.18)
	for x: float in [-2.2, -0.02, 2.16]:
		m.box(Vector3(x, 0, -0.3), Vector3(x + 0.04, 2.0, 0.35), "wood")
	c.solid(Vector3(-2.2, 0, -0.3), Vector3(2.2, 2.0, 0.35))


# Coffee, sagging sofas and passive-aggressive notes; a card game stopped at the good part.
static func lounge(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 4.2, 4.6, 0.7, Color(0.62, 0.34, 0.16), WARM, 2.6, 8.5, 0.3)
	P.pendant(c, 11.6, 4.0, 0.7, Color(0.62, 0.34, 0.16), WARM, 2.2, 8.0, 0.3)
	P.troffer(c, 8.0, 9.4, true, 0, TUBE, 1.0)
	c.at(3.0, 4.4)
	m.col = Color(0.50, 0.24, 0.16)
	m.box(Vector3(-1.9, 0.006, -1.5), Vector3(2.7, 0.012, 2.0), "carpet")
	c.at(1.2, 4.4, PI * 0.5)
	c.model("sofa_03", Vector3.ZERO, 0.0, 0.95)
	c.at(3.4, 6.6, PI)
	c.model("Sofa_01", Vector3.ZERO, 0.12)
	c.at(3.6, 2.4, 0.3)
	c.model("ArmChair_01")
	c.at(3.3, 4.4, 0.2)
	c.model("CoffeeTable_01")
	P.sheet(c, Vector3(-0.3, 0.54, 0.1), 28, 0.24, 0.4)
	_mug(c, Vector3(0.2, 0.52, 0.1), Color(0.70, 0.68, 0.60))
	_mug(c, Vector3(0.45, 0.52, -0.2), Color(0.45, 0.16, 0.13))
	c.at(11.8, 4.0, 0.2)  # the card table
	c.model("round_wooden_table_01", Vector3.ZERO, 0.0, 0.85)
	for i in 4:
		c.at(11.8 + sin(i * 1.57 + 0.4) * 1.15, 4.0 + cos(i * 1.57 + 0.4) * 1.15, i * 1.57 + 0.4 + PI)
		P.chair(c, Color(0.44, 0.28, 0.17))
		if i == 2:
			P.bones(c, Color(0.40, 0.34, 0.24))
	c.at(11.8, 4.0)
	for i in 22:
		m.col = Color(0.84, 0.81, 0.70) if i % 3 else Color(0.55, 0.12, 0.10)
		m.tbox(Vector3(c.rf(-0.45, 0.45), 0.862 + i * 0.0006, c.rf(-0.45, 0.45)), Vector3(0.058, 0.001, 0.085), "card", c.rf(0, 3))
	c.on("e", c.l * 0.5 - 0.8)  # kitchenette
	P.counter(c, 3.6, 0.9, 0.6, Color(0.56, 0.44, 0.28), Color(0.50, 0.42, 0.30), "lino1")
	P.sink(c, Vector3(-0.9, 0.9, 0.32))
	m.col = Color(0.14, 0.14, 0.14)
	m.box(Vector3(0.1, 0.9, 0.12), Vector3(0.42, 1.26, 0.46), "plastic")
	m.col = Color(0.25, 0.13, 0.07)
	m.cyl(Vector3(0.26, 0.93, 0.36), 0.075, 0.12, "plastic", 10)
	m.col = Color(0.72, 0.70, 0.62)
	m.box(Vector3(0.75, 0.9, 0.1), Vector3(1.28, 1.2, 0.48), "metal")
	m.col = Color(0.04, 0.05, 0.05)
	m.quad(Vector3(0.79, 0.94, 0.483), Vector3(1.12, 0.94, 0.483), Vector3(1.12, 1.16, 0.483), Vector3(0.79, 1.16, 0.483), "pane")
	for i in 6:
		_mug(c, Vector3(-0.35 + i * 0.09, 0.9, 0.18 + 0.05 * (i % 2)), c.pick(P.PLASTICS))
	m.col = Color(0.60, 0.48, 0.30)
	for x: float in [-1.2, 0.0, 1.2]:
		m.box(Vector3(x - 0.58, 1.55, 0), Vector3(x + 0.58, 2.25, 0.32), "wood")
		m.box(Vector3(x - 0.56, 1.57, 0.32), Vector3(x - 0.01, 2.23, 0.335), "wood")
		if x != 0.0:
			m.box(Vector3(x + 0.01, 1.57, 0.32), Vector3(x + 0.56, 2.23, 0.335), "wood")
	P.claim(c, "e", c.l * 0.5 - 0.8, 4.0)
	c.on("e", 9.0, 1.7)
	P.poster(c, 41, 0.3)
	c.on("n", 7.9, 0.0)
	P.notices(c, "w", 9.5, 1.6, 1.0, [28, 13, 37, 36, 45, 47])
	c.on("s", 9.3)
	fridge(c, Color(0.70, 0.66, 0.50))
	P.claim(c, "s", 9.3, 1.0)
	c.on("s", 9.3, 1.35)
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0.05, 0, 0.73))
	P.poster(c, 45, 0.2)
	P.clock(c, "n", 7.95, 2.6, 3.4)
	P.radiators(c, "n")
	P.posters(c, [1, 20, 32], 0.45)
	P.litter(c, 7)


static func _mug(c: RefCounted, p: Vector3, col: Color) -> void:
	c.m.col = col
	c.m.lathe(p, PackedVector2Array([Vector2(0.036, 0), Vector2(0.04, 0.09), Vector2(0.034, 0.09), Vector2(0.03, 0.03)]), 9, "porcelain")
	P.pipe(c, [p + Vector3(0.04, 0.075, 0), p + Vector3(0.066, 0.055, 0), p + Vector3(0.04, 0.025, 0)], 0.006, "porcelain", 4)


static func fridge(c: RefCounted, color: Color) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = color
	m.box(Vector3(-0.38, 0.05, 0.02), Vector3(0.38, 1.75, 0.66), "metal")
	m.box(Vector3(-0.375, 0.08, 0.66), Vector3(0.375, 1.22, 0.72), "metal")
	m.box(Vector3(-0.375, 1.24, 0.66), Vector3(0.375, 1.74, 0.72), "metal")
	m.col = Color(0.6, 0.6, 0.57)
	for y: Array in [[0.8, 1.15], [1.3, 1.55]]:
		m.box(Vector3(-0.33, y[0], 0.72), Vector3(-0.30, y[1], 0.76), "steel")
	c.solid(Vector3(-0.38, 0, 0), Vector3(0.38, 1.75, 0.72))


# A painted road course through cones, a golf cart that failed, two simulators and the wall of signs.
static func drivers_ed(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 4, 2, TUBE, 1.3, 0.3)
	c.world()
	var cx: float = c.x0 + 13.4
	var cz: float = c.z0 + 5.3
	var last := PackedVector3Array()
	for i in 41:  # the course: an oval with a dashed middle line
		var a := TAU * i / 40.0
		var row := PackedVector3Array([Vector3(cx + cos(a) * 8.6, c.fy + 0.006, cz + sin(a) * 4.3), Vector3(cx + cos(a) * 8.45, c.fy + 0.006, cz + sin(a) * 4.15),
			Vector3(cx + cos(a) * 7.2, c.fy + 0.006, cz + sin(a) * 3.0), Vector3(cx + cos(a) * 7.08, c.fy + 0.006, cz + sin(a) * 2.9), Vector3(cx + cos(a) * 5.8, c.fy + 0.006, cz + sin(a) * 1.7), Vector3(cx + cos(a) * 5.65, c.fy + 0.006, cz + sin(a) * 1.55)])
		if i > 0:
			for j: int in [0, 2, 4]:
				if j == 2 and i % 2:
					continue
				m.col = Color(0.74, 0.72, 0.64) if j != 2 else Color(0.76, 0.58, 0.14)
				m.quad(last[j], last[j + 1], row[j + 1], row[j], "trim")
		last = row
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var x: float = 13.4 + cos(a) * 5.0
		var z: float = 5.3 + sin(a) * 1.2
		c.at(x, z, c.rf(0, 3))
		cone(c, i == 2 or i == 6)
	c.at(18.6, 2.2, 0.9)
	c.model("pp_golf_cart")
	c.at(17.4, 1.2, 0.0)
	cone(c, true)
	for i in 3:  # simulators facing a screen on the west wall
		c.at(3.4, 2.4 + i * 1.9, -PI * 0.5)
		if i == 1:
			m.frame = m.frame * Transform3D(Basis(Vector3.UP, 0.25), Vector3.ZERO)
		_sim(c)
	c.on("w", c.l - 4.3, 0.9)
	m.col = Color(0.78, 0.76, 0.68)
	m.quad(Vector3(-1.9, 0, 0.03), Vector3(1.9, 0, 0.03), Vector3(1.9, 1.8, 0.03), Vector3(-1.9, 1.8, 0.03), "cloth")
	m.col = Color(0.15, 0.15, 0.15)
	m.box(Vector3(-2.0, 1.8, 0), Vector3(2.0, 1.92, 0.1), "metal")
	P.claim(c, "w", c.l - 4.3, 4.2)
	for i in 6:  # road signs
		c.on("e", 1.2 + i * 1.5, 1.75 + 0.15 * (i % 2))
		if c.bare("e", 0.7 + i * 1.5, 1.7 + i * 1.5):
			_road_sign(c, i)
	P.claim(c, "e", 5.0, 9.5)
	c.on("s", 10.6)
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.0))
	P.teacher_desk(c)
	P.board(c, "s", 19.5, 10, 4.0)
	P.radiators(c, "n")
	P.posters(c, [7, 23, 6], 0.55)
	P.litter(c, 14)


static func cone(c: RefCounted, fallen := false) -> void:
	var m: CasinoRoomMesh = c.m
	if fallen:
		m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(0, 0.13, 0))
	m.col = Color(0.72, 0.28, 0.08)
	m.box(Vector3(-0.17, 0, -0.17), Vector3(0.17, 0.025, 0.17), "rubber")
	m.lathe(Vector3(0, 0.025, 0), PackedVector2Array([Vector2(0.125, 0), Vector2(0.085, 0.18)]), 12, "rubber")
	m.col = Color(0.78, 0.76, 0.68)
	m.lathe(Vector3(0, 0.205, 0), PackedVector2Array([Vector2(0.085, 0), Vector2(0.06, 0.12)]), 12, "rubber")
	m.col = Color(0.72, 0.28, 0.08)
	m.lathe(Vector3(0, 0.325, 0), PackedVector2Array([Vector2(0.06, 0), Vector2(0.025, 0.16), Vector2(0.001, 0.16)]), 12, "rubber")


static func _sim(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.20, 0.34, 0.44)
	m.box(Vector3(-0.55, 0, 0.35), Vector3(0.55, 0.72, 0.8), "plastic")
	m.tbox(Vector3(0, 0.80, 0.55), Vector3(1.1, 0.06, 0.5), "plastic", 0.0, 0.25)
	m.col = Color(0.08, 0.08, 0.08)
	m.tbox(Vector3(-0.2, 0.90, 0.42), Vector3(0.36, 0.12, 0.02), "pane", 0.0, -0.4)
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0, 0.80, 0.18))
	m.ring(Vector3.ZERO, 0.19, 0.016, "rubber", 20)
	for i in 3:
		P.rod(c, Vector3.ZERO, Vector3(sin(i * 2.09) * 0.18, 0, cos(i * 2.09) * 0.18), 0.012, "rubber")
	m.frame = keep
	m.col = Color(0.30, 0.20, 0.14)
	m.box(Vector3(-0.27, 0.12, -0.62), Vector3(0.27, 0.40, -0.1), "leather")
	m.tbox(Vector3(0, 0.72, -0.66), Vector3(0.52, 0.72, 0.13), "leather", 0.0, -0.18)
	c.solid(Vector3(-0.55, 0, -0.7), Vector3(0.55, 0.85, 0.8))


static func _road_sign(c: RefCounted, i: int) -> void:
	var m: CasinoRoomMesh = c.m
	var B := Basis(Vector3.RIGHT, PI * 0.5)
	var keep := m.frame
	var sides: int = [8, 4, 3, 24, 4, 5][i]
	var col: Color = [Color(0.62, 0.10, 0.08), Color(0.78, 0.60, 0.12), Color(0.80, 0.78, 0.70), Color(0.80, 0.78, 0.70), Color(0.16, 0.36, 0.22), Color(0.78, 0.60, 0.12)][i]
	m.frame = keep * Transform3D(B * Basis(Vector3.UP, PI / 8.0 if sides == 8 else (PI if sides == 3 else 0.0)), Vector3.ZERO)
	m.col = Color(0.74, 0.72, 0.64)
	m.cyl(Vector3.ZERO, 0.40, 0.018, "metal", sides)
	m.col = col
	m.cyl(Vector3.ZERO, 0.365, 0.022, "metal", sides)
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0.024))
	P.text(c, ["STOP", "RUN", "YIELD", "5", "SAFE\nZONE", "KIDS"][i], "oswald", [0.2, 0.2, 0.11, 0.34, 0.11, 0.17][i], Color(0.86, 0.84, 0.76) if i in [0, 4] else Color(0.08, 0.08, 0.08), 0.004, "dark")
	m.frame = keep


# Hunter's holding cell: Wren sits behind the bars at the window end; the counter in front is where names are written down.
static func front_office(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.troffer(c, 3.6, 8.6, true, 0, TUBE, 1.6)
	P.troffer(c, 10.2, 8.6, true, 1)
	P.troffer(c, 10.2, 3.0, true, 2)
	P.pendant(c, 6.6, 3.0, 0.5, IRON, Color(1.0, 0.62, 0.38), 2.4, 8.5, 0.2)
	var zc := 5.2
	c.at(0.0, zc)
	m.col = IRON
	var x := 0.12
	while x < c.w - 0.05:
		if absf(x - c.w * 0.5) > 0.98:
			P.rod(c, Vector3(x, 0, 0), Vector3(x, 2.75, 0), 0.014, "steel", 6)
		x += 0.125
	for y: float in [0.05, 1.1, 2.3, 2.75]:
		for s: Array in [[0.0, c.w * 0.5 - 0.95], [c.w * 0.5 + 0.95, c.w]]:
			m.box(Vector3(s[0], y - 0.02, -0.03), Vector3(s[1], y + 0.03, 0.03), "steel")
	m.box(Vector3(c.w * 0.5 - 0.95, 2.3, -0.03), Vector3(c.w * 0.5 + 0.95, 2.36, 0.03), "steel")
	c.solid(Vector3(0, 0, -0.08), Vector3(c.w * 0.5 - 0.95, 2.8, 0.08))
	c.solid(Vector3(c.w * 0.5 + 0.95, 0, -0.08), Vector3(c.w, 2.8, 0.08))
	c.at(c.w * 0.5 + 0.95, zc, 2.0)  # the open cell door
	for i in 13:
		P.rod(c, Vector3(-i * 0.14, 0.05, 0), Vector3(-i * 0.14, 2.25, 0), 0.013, "steel", 5)
	for y: float in [0.05, 1.1, 2.25]:
		m.box(Vector3(-1.7, y - 0.02, -0.025), Vector3(0, y + 0.03, 0.025), "steel")
	m.box(Vector3(-1.75, 0.95, -0.05), Vector3(-1.5, 1.25, 0.05), "steel")
	for a: Array in [[1.2, 1.3, 0.05, Color(0.34, 0.38, 0.42)], [3.4, 1.35, -0.08, Color(0.46, 0.30, 0.22)], [10.2, 1.3, 0.1, Color(0.30, 0.36, 0.28)], [12.6, 1.4, 0.0, Color(0.42, 0.40, 0.34)]]:
		c.at(a[0], a[1], a[2])
		P.bed(c, a[3], false, false)
	c.at(13.2, 4.4)  # bucket
	m.col = Color(0.42, 0.43, 0.42)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.12, 0), Vector2(0.16, 0.3), Vector2(0.15, 0.3), Vector2(0.11, 0.02)]), 12, "steel")
	for j in 7:  # days scratched on the wall
		for i in 5:
			c.on("w", c.l - 1.2 - j * 0.32 - i * 0.045, 1.35 + 0.02 * (j % 2))
			m.col = Color(0.80, 0.77, 0.68)
			m.tbox(Vector3(0, 0, 0.003), Vector3(0.010, 0.2, 0.004) if i < 4 else Vector3(0.24, 0.010, 0.004), "card", 0.0, 0.0, 0.12 if i < 4 else 0.35)
	P.claim(c, "w", c.l - 2.2, 3.0)
	c.at(8.8, 7.6, PI)  # the counter where the taken are signed in
	P.counter(c, 4.4, 1.05, 0.6, Color(0.44, 0.31, 0.19), Color(0.32, 0.22, 0.14), "wood")
	P.sheet(c, Vector3(-1.2, 1.053, 0.35), 7, 0.24, 0.2)
	P.sheet(c, Vector3(-0.7, 1.054, 0.3), 28, 0.24, -0.3)
	P.sheet(c, Vector3(0.2, 1.053, 0.3), 17, 0.2, 0.1)
	P.screen(c, Vector3(1.4, 1.05, 0.3), PI, true, Color(0.9, 0.55, 0.2))
	c.on("e", 9.0)
	P.cupboard(c, 1.2, 1.5, 0.5, Color(0.36, 0.38, 0.35))
	P.claim(c, "e", 9.0, 1.4)
	c.on("e", 2.4, 1.9)
	P.text(c, "COLLECTION: THURSDAY", "stencil", 0.26, Color(0.50, 0.08, 0.06), 0.004, "dark", 0.02)
	P.claim(c, "e", 2.4, 4.4)
	P.notices(c, "w", 2.1, 1.8, 1.1, [17, 18, 17, 18, 28, 16])
	P.clock(c, "s", 2.4, 2.65, 4.2)
	P.litter(c, 14)


# Wood, leather and a portrait of himself. The putting mat is not a metaphor.
static func principal(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 5.0, 3.4, 0.55, Color(0.16, 0.32, 0.22), WARM, 2.6, 8.0, 0.32)
	P.pendant(c, 5.0, 8.6, 0.55, Color(0.16, 0.32, 0.22), WARM, 1.6, 7.0, 0.32)
	c.at(5.0, 3.6)
	m.col = Color(0.46, 0.34, 0.18)
	m.box(Vector3(-2.4, 0.005, -1.6), Vector3(2.4, 0.010, 1.9), "carpet")
	m.col = Color(0.30, 0.10, 0.10)
	m.box(Vector3(-2.2, 0.010, -1.4), Vector3(2.2, 0.014, 1.7), "carpet")
	c.at(5.0, 3.0)
	P.teacher_desk(c, 2.1, Color(0.36, 0.21, 0.11))
	m.col = Color(0.12, 0.22, 0.16)
	m.box(Vector3(-0.4, 0.77, -0.2), Vector3(0.4, 0.776, 0.24), "leather")
	m.col = Color(0.72, 0.55, 0.22)
	P.pipe(c, [Vector3(0.75, 0.77, 0), Vector3(0.75, 1.1, -0.02), Vector3(0.62, 1.16, -0.02)], 0.012, "brass")
	m.col = Color(0.14, 0.34, 0.22)
	m.tbox(Vector3(0.58, 1.15, 0), Vector3(0.32, 0.07, 0.12), "plastic", 0.0, 0.0, 0.05)
	m.col = Color(0.74, 0.58, 0.24)
	m.tbox(Vector3(-0.6, 0.81, 0.22), Vector3(0.36, 0.08, 0.03), "brass", 0.1, -0.4)
	c.at(5.1, 2.0, 0.15)
	c.model("pp_office_chair")
	for s: float in [-1.0, 1.0]:
		c.at(5.0 + s * 0.8, 4.9, PI + s * 0.25)
		c.model("GreenChair_01")
	c.on("w", c.l - 2.6)
	P.bookcase(c, 2.6, 2.3, 0.36, 0.8, Color(0.36, 0.21, 0.11))
	c.on("w", c.l - 5.5)
	P.bookcase(c, 2.2, 2.3, 0.36, 0.6, Color(0.36, 0.21, 0.11))
	P.claim(c, "w", c.l - 3.9, 6.0)
	c.on("e", 5.2, 1.0)  # the portrait
	m.col = Color(0.70, 0.52, 0.20)
	P.picture_frame(c, 1.2, 1.55)
	P.poster(c, 5, 1.05)
	P.claim(c, "e", 5.2, 1.6)
	c.at(8.7, 8.0, -0.1)  # putting mat
	m.col = Color(0.20, 0.38, 0.20)
	m.box(Vector3(-0.22, 0, -1.6), Vector3(0.22, 0.012, 1.6), "carpet")
	m.col = Color(0.05, 0.05, 0.05)
	m.cyl(Vector3(0, 0.012, -1.4), 0.055, 0.002, "dark", 12)
	m.col = Color(0.85, 0.84, 0.78)
	for i in 3:
		m.lathe(Vector3(c.rf(-0.15, 0.15), 0.012, -0.9 + i * 0.5), PackedVector2Array([Vector2(0.001, 0), Vector2(0.021, 0.021), Vector2(0.001, 0.042)]), 6, "porcelain")
	c.at(8.6, 10.5, PI)
	c.model("ClassicConsole_01")
	c.model("marble_bust_01", Vector3(0, 0.95, 0), 0.0, 1.0, false)
	c.at(9.3, 1.0)
	H.planter(c, 0.26, false)
	P.clock(c, "s", 5.6, 2.6, 2.0)
	c.on("s", 3.2, 1.7)
	P.poster(c, 32, 0.4)
	P.litter(c, 5)


# Rows of single desks bolted facing a line on the floor, one lamp, one board: Hunter's rules.
static func detention(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 5.9, 4.0, 1.0, IRON, Color(1.0, 0.72, 0.42), 3.2, 10.0, 0.3)
	P.troffer(c, 3.0, 9.0, true, 0, COLD, 1.2)
	P.troffer(c, 9.0, 8.4, true, 2)
	P.board(c, "w", 4.6, 9, 4.4)
	for r in 3:
		for i in 4:
			P.place_set(c, 4.4 + r * 1.9, 1.6 + i * 1.9, -PI * 0.5, Color(0.22, 0.23, 0.24), 0.12)
			c.at(4.4 + r * 1.9, 1.6 + i * 1.9)
			m.col = Color(0.62, 0.50, 0.14)
			for a: Array in [[-0.6, -0.6, 0.6, -0.55], [-0.6, 0.55, 0.6, 0.6], [-0.6, -0.6, -0.55, 0.6], [0.55, -0.6, 0.6, 0.6]]:
				m.flat(a[0], a[1], a[2], a[3], 0.005, "trim")
	c.at(1.9, 8.2, PI * 0.5)
	P.teacher_desk(c, 1.4, Color(0.30, 0.31, 0.30))
	m.col = Color(0.50, 0.10, 0.08)
	m.box(Vector3(-0.5, 0.77, -0.1), Vector3(-0.2, 0.84, 0.12), "leather")
	P.sheet(c, Vector3(0.2, 0.773, 0), 7, 0.24)
	for i in 12:  # lines, written on the wall
		c.on("e", 4.4 + 1.5 * (i / 6), 2.35 - 0.19 * (i % 6))
		P.text(c, "I will not run.", "marker", 0.12, Color(0.12, 0.11, 0.12), 0.002, "dark", c.rf(-0.02, 0.02))
	P.claim(c, "e", 5.5, 3.6)
	c.at(10.9, 10.2, -0.8)
	P.bones(c, Color(0.24, 0.30, 0.44))
	P.clock(c, "w", 9.9, 2.6, 9.05)
	for a: Array in c.plan.windows(c.id, "n"):  # shutters welded over the windows, light through the gaps
		c.on("n", c.to_u("n", a[0]) - 1.3, 1.0)
		m.col = Color(0.32, 0.33, 0.32)
		for i in 6:
			m.box(Vector3(0, 0.08 + i * 0.32, 0.02), Vector3(2.6, 0.30 + i * 0.32, 0.05), "rust" if i == 3 else "metal")
	P.posters(c, [39, 6, 16], 0.5)
	P.litter(c, 8)


# Twelve people lived here for two months: bunks from desks, a kitchen corner, a rota, a birthday.
static func camp(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.troffer(c, 4.0, 3.0, true, 2)
	P.troffer(c, 13.0, 8.0, true, 1)
	P.troffer(c, 5.0, 8.0, true, 1)
	c.at(0.0, 5.6, 0.0, 2.75)  # string lights across the room
	m.col = Color(0.08, 0.08, 0.08)
	for s: Array in [[Vector3(0, 0.3, -5), Vector3(9, 0.3, 4.5)], [Vector3(9, 0.3, 4.5), Vector3(17.6, 0.3, -5)], [Vector3(0, 0.3, 4.8), Vector3(17.6, 0.3, 3.2)]]:
		m.col = Color(0.08, 0.08, 0.08)
		var line: PackedVector3Array = m.swag(s[0], s[1], 0.45, 22)
		m.tube(line, 0.006, "rubber", 4)
		for i in line.size():
			m.col = Color(1.0, 0.70, 0.34) if i % 5 else Color(0.25, 0.20, 0.15)
			m.lathe(line[i] + Vector3(0, -0.07, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(0.022, 0.02), Vector2(0.012, 0.06)]), 6, "lamp" if i % 5 else "plastic")
	for p: Vector3 in [Vector3(4.5, -0.4, -1.5), Vector3(12.8, -0.4, -1.5), Vector3(9, -0.4, 3)]:
		c.light(p, Color(1.0, 0.72, 0.40), 1.9, 7.5)
	var cols := [Color(0.44, 0.22, 0.18), Color(0.24, 0.32, 0.42), Color(0.30, 0.38, 0.24), Color(0.52, 0.42, 0.22), Color(0.40, 0.28, 0.40)]
	for i in 5:  # beds under the windows, curtains between them
		c.at(1.4 + i * 2.5, 1.3, c.rf(-0.06, 0.06))
		P.bed(c, cols[i], i % 2 == 1, true)
		c.at(2.65 + i * 2.5, 1.35, PI * 0.5, 0.35)
		if i < 4:
			P.drape(c, 2.2, 1.6, cols[(i + 2) % 5] * 1.1, 0.5, 0.05)
			m.col = Color(0.1, 0.1, 0.1)
			P.rod(c, Vector3(-1.3, 1.6, 0), Vector3(1.3, 1.6, 0), 0.008, "rubber", 4)
	c.at(14.6, 2.4, 0.3)  # a tent of blankets over two desks: the children's
	m.col = Color(0.58, 0.40, 0.20)
	for s: float in [-1.0, 1.0]:
		m.quad(Vector3(-1.2 * s, 0, 1.1 * s), Vector3(1.2 * s, 0, 1.1 * s), Vector3(1.2 * s, 1.35, 0), Vector3(-1.2 * s, 1.35, 0), "cloth")
		m.quad(Vector3(1.2 * s, 0, 1.1 * s), Vector3(-1.2 * s, 0, 1.1 * s), Vector3(-1.2 * s, 1.35, 0), Vector3(1.2 * s, 1.35, 0), "cloth")
	m.col = Color(0.42, 0.18, 0.16)
	m.lathe(Vector3(0.9, 0.0, 0.3), PackedVector2Array([Vector2(0.10, 0), Vector2(0.12, 0.10), Vector2(0.07, 0.18), Vector2(0.09, 0.24), Vector2(0.07, 0.32), Vector2(0.001, 0.34)]), 9, "cloth")
	c.solid(Vector3(-1.2, 0, -0.9), Vector3(1.2, 1.0, 0.9))
	c.at(9.2, 6.2, 0.1)  # the long table, laid
	P.table(c, 3.4, 0.9, 0.75, Color(0.50, 0.36, 0.22))
	for i in 6:
		var x := -1.4 + i * 0.56
		m.col = Color(0.62, 0.60, 0.52)
		m.cyl(Vector3(x, 0.75, 0.22 if i % 2 else -0.22), 0.10, 0.012, "porcelain", 12)
	_cake(c, Vector3(0.2, 0.75, 0.0))
	for i in 5:
		c.at(7.8 + i * 0.75, 7.1 if i % 2 else 5.2, PI if i % 2 else 0.1)
		P.chair(c, c.pick(P.PLASTICS))
	c.on("w", 3.4)  # kitchen corner on the west wall
	P.table(c, 1.8, 0.65)
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0))
	m.col = Color(0.20, 0.32, 0.26)
	m.box(Vector3(-0.7, 0, -0.2), Vector3(-0.1, 0.12, 0.2), "metal")
	m.col = Color(0.35, 0.35, 0.35)
	m.cyl(Vector3(-0.4, 0.12, 0), 0.14, 0.18, "steel", 14)
	for i in 9:
		m.col = c.pick([Color(0.56, 0.20, 0.14), Color(0.62, 0.52, 0.24), Color(0.30, 0.40, 0.46)])
		m.cyl(Vector3(0.15 + (i % 5) * 0.12, 0.0 if i < 5 else 0.11, -0.1), 0.042, 0.11, "steel", 9)
	c.on("w", 5.6)
	for i in 5:
		m.col = Color(0.24, 0.38, 0.52)
		m.cyl(Vector3(-0.3 + i * 0.3, 0.0, 0.25 + 0.15 * (i % 2)), 0.13, 0.42, "plastic", 12)
	P.board(c, "e", 9.1, 3, 3.6)
	P.claim(c, "w", 4.4, 5.0)
	c.on("s", 11.0, 1.35)  # height marks on the wall by the door
	for i in 7:
		m.col = Color(0.12, 0.10, 0.09)
		m.box(Vector3(-0.12, -0.5 + i * 0.13 + 0.03 * (i % 3), 0.0), Vector3(0.12, -0.49 + i * 0.13 + 0.03 * (i % 3), 0.004), "dark")
	P.notices(c, "s", 7.0, 2.2, 1.1, [42, 44, 46, 47, 17, 18, 45])
	P.litter(c, 14)


static func _cake(c: RefCounted, p: Vector3) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.55, 0.36, 0.26)
	m.cyl(p, 0.16, 0.10, "plaster", 16)
	m.col = Color(0.80, 0.74, 0.62)
	m.lathe(p + Vector3(0, 0.10, 0), PackedVector2Array([Vector2(0.17, -0.03), Vector2(0.17, 0.01), Vector2(0.001, 0.015)]), 16, "plaster")
	for i in 7:
		m.col = Color(0.62, 0.24, 0.28) if i % 2 else Color(0.24, 0.40, 0.52)
		P.rod(c, p + Vector3(cos(i * 0.9) * 0.1, 0.1, sin(i * 0.9) * 0.1), p + Vector3(cos(i * 0.9) * 0.1, 0.18, sin(i * 0.9) * 0.1), 0.005, "card", 4)


# Everything in the room is against the door, except the hole somebody blew through the wall from the camp.
static func barricade(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 2, COLD, 1.5, 0.4)
	P.board(c, "e", 5.0, 4, 4.4)
	c.world()
	for i in 14:  # the pile, west of the door so that the doorway itself is free again
		var x: float = 6.4 + (i % 5) * 0.85 + c.rf(-0.2, 0.2) - 4.6 * 0.5
		c.at(x + 0.4, 9.9 - 0.75 * (i % 2) + c.rf(-0.15, 0.15), c.rf(0, 6))
		c.m.frame = c.m.frame * Transform3D(Basis.from_euler(Vector3(c.rf(-0.5, 0.5), 0, c.rf(-0.8, 0.8) + (PI if i % 4 == 0 else 0.0))), Vector3(0, (0.0 if i < 5 else (0.65 if i < 10 else 1.3)) + (0.7 if i % 4 == 0 else 0.0), 0))
		P.desk(c, P.WOOD * c.rf(0.8, 1.15), false)
	c.at(6.2, 9.6)
	c.solid(Vector3(-2.2, 0, -0.9), Vector3(2.0, 1.9, 1.3))
	c.at(3.7, 9.4, 0.5)
	P.cupboard(c, 1.0, 1.9, 0.45, Color(0.36, 0.40, 0.42))
	for i in 6:
		P.place_set(c, 3.4 + (i % 3) * 3.4, 2.0 + (i / 3) * 2.4, -PI * 0.5, Color(0.30, 0.40, 0.50), 0.9)
	for a: Array in [[11.4, 2.2, -1.9, Color(0.44, 0.20, 0.17)], [12.4, 3.6, -1.5, Color(0.26, 0.32, 0.24)], [11.9, 4.6, -1.7, Color(0.50, 0.44, 0.30)]]:
		c.at(a[0], a[1], a[2])
		P.bones(c, a[3])
	c.at(11.0, 3.4)
	for i in 14:
		m.col = Color(0.66, 0.50, 0.20)
		m.tbox(Vector3(c.rf(-1.0, 0.8), 0.008, c.rf(-1.2, 1.2)), Vector3(0.012, 0.012, 0.034), "brass", c.rf(0, 6))
	c.on("s", 9.6, 1.4)
	for i in 7:  # shots through the wall
		m.col = Color(0.05, 0.05, 0.05)
		m.tbox(Vector3(c.rf(-1.2, 1.2), c.rf(-0.4, 0.7), 0.003), Vector3(0.035, 0.035, 0.003), "dark", 0.0, 0.0, c.rf(0, 1.5))
	c.at(1.2, 5.6)
	m.col = Color(0.16, 0.15, 0.14)
	m.flat(-0.9, -1.4, 1.2, 1.3, 0.006, "dark")
	P.radiators(c, "n")
	P.posters(c, [2, 23, 1], 0.5)
	P.litter(c, 26)


# Maps, a globe, the presidents turned to the wall, a trench the class dug out of tables for a lesson that became useful.
static func history(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 3, 2, TUBE, 1.35, 0.3)
	P.board(c, "w", 6.2, 0, 4.6)
	for r in 4:
		for i in 3:
			P.place_set(c, 5.0 + r * 2.0, 2.0 + i * 1.9, -PI * 0.5, Color(0.52, 0.26, 0.17), 0.3)
	c.on("e", 5.6, 0.85)  # the old world on a roller
	m.col = Color(0.62, 0.66, 0.60)
	m.quad(Vector3(-1.9, 0, 0.03), Vector3(1.9, 0, 0.03), Vector3(1.9, 2.0, 0.03), Vector3(-1.9, 2.0, 0.03), "cloth")
	for a: Array in [[-1.25, 1.35, 0.95, 0.55, Color(0.66, 0.52, 0.30)], [-0.85, 0.6, 0.42, 0.75, Color(0.58, 0.58, 0.32)], [0.25, 1.45, 0.5, 0.4, Color(0.56, 0.40, 0.36)], [0.35, 0.75, 0.6, 0.85, Color(0.66, 0.56, 0.30)], [1.05, 1.3, 1.1, 0.6, Color(0.44, 0.54, 0.40)], [1.5, 0.5, 0.42, 0.3, Color(0.64, 0.42, 0.30)]]:
		m.col = a[4]
		for q in 5:
			var t := q / 5.0
			var sw: float = a[2] * (0.6 + 0.4 * sin(t * PI + 0.3)) * 0.5
			var y0: float = a[1] - a[3] * 0.5 + a[3] * t
			var sx := 0.08 * sin(q * 2.3 + a[0])
			m.quad(Vector3(a[0] - sw + sx, y0, 0.034), Vector3(a[0] + sw + sx, y0, 0.034), Vector3(a[0] + sw + sx, y0 + a[3] / 5.0, 0.034), Vector3(a[0] - sw + sx, y0 + a[3] / 5.0, 0.034), "cloth")
	for i in 9:
		m.col = Color(0.55, 0.08, 0.06)
		m.tbox(Vector3(c.rf(-1.6, 1.6), c.rf(0.4, 1.7), 0.038), Vector3(0.12, 0.016, 0.003), "dark", 0.0, 0.0, 0.8)
	m.col = Color(0.30, 0.20, 0.12)
	m.box(Vector3(-1.98, 2.0, 0.0), Vector3(1.98, 2.08, 0.08), "wood_s")
	P.claim(c, "e", 5.6, 4.3)
	c.at(14.6, 9.6, 0.4)  # the globe, on fire once
	m.col = Color(0.40, 0.26, 0.14)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.24, 0), Vector2(0.05, 0.08), Vector2(0.04, 0.7)]), 10, "wood_s")
	m.col = Color(0.28, 0.42, 0.48)
	m.lathe(Vector3(0, 0.72, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(0.16, 0.06), Vector2(0.27, 0.2), Vector2(0.29, 0.3), Vector2(0.27, 0.4), Vector2(0.16, 0.54), Vector2(0.001, 0.6)]), 18, "plaster")
	m.col = Color(0.70, 0.54, 0.24)
	m.ring(Vector3(0, 1.02, 0), 0.33, 0.014, "brass", 28, Basis(Vector3.BACK, 1.2))
	c.solid(Vector3(-0.3, 0, -0.3), Vector3(0.3, 1.3, 0.3))
	for i in 6:  # presidents, some facing the wall
		var u := 1.0 + i * 0.8
		if c.bare("s", u - 0.35, u + 0.35, 1.3, 2.4):
			c.on("s", u, 1.95)
			m.col = Color(0.30, 0.19, 0.10)
			P.picture_frame(c, 0.46, 0.58)
			if i % 3 != 1:
				P.poster(c, [5, 32, 26, 36][i % 4], 0.4)
	P.claim(c, "s", 3.0, 5.4)
	c.on("s", 9.4)
	P.bookcase(c, 2.2, 1.9)
	P.claim(c, "s", 9.4, 2.4)
	P.clock(c, "w", 9.8, 2.6, 10.6)
	P.radiators(c, "n")
	P.posters(c, [33, 4], 0.5)
	P.litter(c, 14)


# Numbers everywhere: the solver never stopped. Strings between pins, a proof of distance, wooden solids overhead.
static func math(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 3, 2, COLD, 1.35, 0.35)
	P.board(c, "e", 5.0, 10, 4.6)
	P.board(c, "w", 5.6, 2, 4.6)
	for r in 4:
		for i in 4:
			P.place_set(c, 4.2 + r * 2.2, 1.7 + i * 1.75, PI * 0.5, Color(0.26, 0.42, 0.50), 0.25)
	for i in 6:  # solids on strings
		var x := 2.5 + i * 2.4
		c.at(x, 2.2 + 3.0 * (i % 2), c.rf(0, 3), c.ceil_y)
		m.col = Color(0.2, 0.2, 0.2)
		var L: float = c.rf(0.5, 0.95)
		P.rod(c, Vector3.ZERO, Vector3(0, -L, 0), 0.003, "rubber", 3)
		m.col = c.pick([Color(0.62, 0.28, 0.18), Color(0.24, 0.42, 0.52), Color(0.68, 0.54, 0.22), Color(0.30, 0.46, 0.32)])
		var r := 0.17
		match i % 4:
			0: m.lathe(Vector3(0, -L - 2 * r, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(r, r), Vector2(0.001, 2 * r)]), 4, "wood_s")
			1: m.lathe(Vector3(0, -L - 2 * r, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(r, 0), Vector2(0.001, 2 * r)]), 16, "wood_s")
			2: m.lathe(Vector3(0, -L - 2 * r, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(r * 0.8, r * 0.35), Vector2(r * 0.8, r * 1.65), Vector2(0.001, 2 * r)]), 6, "wood_s")
			3: m.tbox(Vector3(0, -L - r, 0), Vector3(r, r, r) * 1.5, "wood", 0.5, 0.6)
	c.on("s", 9.0, 1.6)  # the counting covers the wall
	for i in 60:
		m.col = Color(0.10, 0.12, 0.20) if i % 7 else Color(0.5, 0.1, 0.08)
		m.tbox(Vector3(-4.0 + (i % 20) * 0.13 + (i % 20) / 5 * 0.1, 0.55 - (i / 20) * 0.38, 0.003), Vector3(0.014, 0.24, 0.003) if i % 5 != 4 else Vector3(0.5, 0.012, 0.004), "dark", 0.0, 0.0, 0.06 if i % 5 != 4 else 0.3)
	P.claim(c, "s", 6.6, 4.0)
	c.on("s", 12.4)
	P.bookcase(c, 1.8, 1.4, 0.32, 0.6)
	P.claim(c, "s", 12.4, 2.0)
	P.clock(c, "e", 9.4, 2.6, 5.2)
	P.radiators(c, "n")
	P.posters(c, [35, 22, 45], 0.5)
	P.litter(c, 20)


# 114-120: concrete, stencils and a stack of crackers that outlived everybody they were for.
static func shelter(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 2.85, 3.0, 0.25, IRON, Color(1.0, 0.82, 0.50), 2.2, 7.0, 0.16)
	P.pendant(c, 2.85, 8.2, 0.25, IRON, Color(1.0, 0.82, 0.50), 1.5, 6.5, 0.16)
	for i in 3:  # triple bunks on the west wall
		c.on("w", c.l - 1.6 - i * 2.2)
		m.col = Color(0.32, 0.36, 0.28)
		for y in 3:
			m.box(Vector3(-0.98, 0.35 + y * 0.85, 0.02), Vector3(0.98, 0.39 + y * 0.85, 0.78), "metal")
			m.col = [Color(0.40, 0.42, 0.32), Color(0.46, 0.38, 0.26), Color(0.34, 0.38, 0.42)][(y + i) % 3]
			m.box(Vector3(-0.95, 0.39 + y * 0.85, 0.05), Vector3(0.95, 0.49 + y * 0.85, 0.75), "cloth")
			m.col = Color(0.32, 0.36, 0.28)
		for x: float in [-0.98, 0.95]:
			for z: float in [0.02, 0.75]:
				m.box(Vector3(x, 0, z), Vector3(x + 0.04, 2.5, z + 0.04), "metal", false)
		c.solid(Vector3(-1, 0, 0), Vector3(1, 2.4, 0.8))
	P.claim(c, "w", c.l - 3.8, 6.8)
	c.on("e", 5.2)  # barrels and tins
	for i in 6:
		m.col = Color(0.20, 0.30, 0.40) if i % 3 else Color(0.62, 0.52, 0.18)
		m.lathe(Vector3(-1.9 + i * 0.66, 0, 0.36), PackedVector2Array([Vector2(0.27, 0), Vector2(0.29, 0.02), Vector2(0.28, 0.3), Vector2(0.295, 0.32), Vector2(0.28, 0.34), Vector2(0.28, 0.6), Vector2(0.295, 0.62), Vector2(0.28, 0.64), Vector2(0.29, 0.88), Vector2(0.001, 0.87)]), 16, "metal")
	for i in 15:
		m.col = Color(0.44, 0.45, 0.30) * c.rf(0.85, 1.1)
		var y := 0.88 + (i / 6) * 0.32
		m.tbox(Vector3(-1.85 + (i % 6) * 0.62 + c.rf(-0.04, 0.04), y + 0.16, 0.34), Vector3(0.42, 0.3, 0.42), "metal", c.rf(-0.15, 0.15))
	c.solid(Vector3(-2.2, 0, 0), Vector3(2.0, 1.5, 0.66))
	P.claim(c, "e", 5.2, 4.6)
	c.on("e", 5.2, 2.35)
	P.text(c, "CIVIL COMFORT - 50 PERSONS - 14 DAYS", "stencil", 0.13, Color(0.10, 0.10, 0.09), 0.003, "dark")
	c.on("n", 2.0, 0.0)
	c.at(1.2, 0.75, 0.0)
	P.table(c, 1.4, 0.6, 0.75, Color(0.36, 0.38, 0.32))
	m.col = Color(0.26, 0.30, 0.22)
	m.box(Vector3(-0.45, 0.75, -0.18), Vector3(0.15, 1.1, 0.16), "metal")
	m.col = Color(1.0, 0.55, 0.15)
	m.quad(Vector3(-0.38, 0.95, 0.165), Vector3(-0.12, 0.95, 0.165), Vector3(-0.12, 1.04, 0.165), Vector3(-0.38, 1.04, 0.165), "lamp")
	m.col = Color(0.12, 0.12, 0.12)
	for i in 3:
		m.cyl(Vector3(0, 0, 0) + Vector3(-0.05 + i * 0.08, 0.82, 0.16), 0.02, 0.02, "plastic", 8)
	c.on("s", 4.6, 1.2)
	P.poster(c, 2, 0.6)
	c.on("n", 4.2, 1.7)
	m.col = Color(0.78, 0.60, 0.12)
	m.box(Vector3(-0.5, -0.5, 0), Vector3(0.5, 0.5, 0.01), "metal")
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.012))
	m.col = Color(0.08, 0.08, 0.08)
	m.cyl(Vector3.ZERO, 0.42, 0.004, "dark", 24)
	m.col = Color(0.78, 0.60, 0.12)
	for i in 3:
		m.lathe(Vector3(0, 0.006, 0), PackedVector2Array([Vector2(0.40, 0), Vector2(0.10, 0.0)]), 6, "metal", i * TAU / 3.0, i * TAU / 3.0 + 1.05)
	m.frame = keep
	P.litter(c, 5)
