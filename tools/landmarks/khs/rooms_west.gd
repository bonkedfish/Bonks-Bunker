# RoomsWest - D-218 what is along the west hall: nurse, art, stage and dressing rooms, locker rooms, the shops: one function per room of the plan. x, z run from
# the room's north-west corner. Depends on: KhsCtx, KhsProps, KhsHalls, KhsStairs, the other room files (shared pieces).
extends RefCounted

const P := preload("res://tools/landmarks/khs/khs_props.gd")
const H := preload("res://tools/landmarks/khs/khs_halls.gd")
const N := preload("res://tools/landmarks/khs/rooms_north.gd")
const S := preload("res://tools/landmarks/khs/rooms_south.gd")
const B := preload("res://tools/landmarks/khs/rooms_hub.gd")
const Stairs := preload("res://tools/landmarks/khs/khs_stairs.gd")
const WARM := Color(1.0, 0.80, 0.52)
const TUBE := Color(1.0, 0.93, 0.78)
const COLD := Color(0.82, 0.93, 0.95)


# Two cots behind curtains, a scale, the eye chart, tongue depressors in a pistol holster.
static func nurse(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 3, Color(0.88, 1.0, 0.96), 1.3, 0.35)
	for i in 3:
		c.at(9.4, 2.0 + i * 3.4, -PI * 0.5)
		if i != 2:
			P.bed(c, Color(0.52, 0.64, 0.64) if i == 0 else Color(0.62, 0.60, 0.52), true)
		c.at(9.2, 3.8 + i * 3.4, 0.0, 0.4)
		m.col = Color(0.5, 0.5, 0.48)
		P.rod(c, Vector3(-1.4, 1.85, 0), Vector3(1.6, 1.85, 0), 0.014)
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-0.3 if i != 1 else 0.8, 0, 0))
		P.drape(c, 2.0 if i != 1 else 0.7, 1.85, Color(0.56, 0.66, 0.62), 0.3, 0.07)
	c.at(2.4, 10.4, 0.0)
	P.teacher_desk(c, 1.5, Color(0.58, 0.54, 0.44))
	c.model("pp_first_aid", Vector3(0.4, 0.77, 0), 0.3, 1.2, false)
	c.on("n", 3.0)
	P.counter(c, 4.4, 0.92, 0.55, Color(0.60, 0.62, 0.56), Color(0.70, 0.70, 0.64), "porcelain")
	P.sink(c, Vector3(1.2, 0.92, 0.3))
	for i in 10:
		P.bottle(c, Vector3(-1.9 + i * 0.22, 0.92, 0.16), c.pick([Color(0.42, 0.22, 0.10), Color(0.62, 0.62, 0.56), Color(0.26, 0.40, 0.44)]), c.rf(0.14, 0.24))
	P.claim(c, "n", 3.0, 4.8)
	c.on("n", 8.6)
	P.cupboard(c, 1.8, 2.0, 0.42, Color(0.70, 0.71, 0.66), "metal", true)
	for i in 18:
		P.bottle(c, Vector3(-0.72 + (i % 6) * 0.28, 0.085 + (i / 6) * 0.38, 0.2), c.pick([Color(0.42, 0.22, 0.10), Color(0.62, 0.62, 0.56), Color(0.44, 0.16, 0.14)]), 0.2)
	P.claim(c, "n", 8.6, 2.0)
	c.on("s", 6.6)  # the beam scale
	m.col = Color(0.70, 0.70, 0.64)
	m.box(Vector3(-0.22, 0, 0.1), Vector3(0.22, 0.08, 0.6), "metal")
	m.box(Vector3(-0.05, 0.08, 0.1), Vector3(0.05, 1.45, 0.17), "metal")
	m.col = Color(0.50, 0.50, 0.48)
	m.box(Vector3(-0.3, 1.4, 0.17), Vector3(0.3, 1.45, 0.2), "steel")
	m.box(Vector3(0.05, 1.38, 0.165), Vector3(0.1, 1.5, 0.21), "steel")
	P.claim(c, "s", 6.6, 0.8)
	c.on("w", 5.0, 1.75)
	P.poster(c, 25, 0.7)
	P.claim(c, "w", 5.0, 1.0)
	P.posters(c, [21, 26, 8], 0.5)
	c.at(3.4, 6.0, 0.7)
	m.col = Color(0.26, 0.06, 0.05)
	m.lathe(Vector3(0, 0.006, 0), PackedVector2Array([Vector2(0.55, 0), Vector2(0.001, 0.001)]), 10, "wet")
	P.litter(c, 8)


# Easels in a ring round a plaster torso, wheels and a kiln, paint to the ceiling. The unfinished self-portraits all look at the door.
static func art(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for z: float in [3.4, 8.8, 14.2]:
		P.pendant(c, 3.2, z, 0.5, Color(0.70, 0.66, 0.54), TUBE, 2.0, 7.5, 0.36)
		P.pendant(c, 8.2, z, 0.5, Color(0.70, 0.66, 0.54), TUBE, 1.8, 7.5, 0.36)
	c.at(5.4, 6.0)
	m.col = Color(0.48, 0.36, 0.24)
	m.box(Vector3(-0.7, 0, -0.7), Vector3(0.7, 0.4, 0.7), "wood")
	c.solid(Vector3(-0.7, 0, -0.7), Vector3(0.7, 0.4, 0.7))
	c.model("marble_bust_01", Vector3(0, 0.4, 0), 0.4, 1.7, false)
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		c.at(5.4 + sin(a) * 3.0, 6.0 + cos(a) * 3.0, a + PI + c.rf(-0.2, 0.2))
		if i == 5:
			m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(0, 0.1, 0))
		easel(c, i)
	for i in 34:  # drips and splashes
		c.at(c.rf(0.6, c.w - 0.6), c.rf(0.8, c.l - 0.8), c.rf(0, 6), 0.004 + i * 0.0002)
		m.col = c.pick([Color(0.60, 0.20, 0.14), Color(0.20, 0.36, 0.56), Color(0.68, 0.54, 0.18), Color(0.28, 0.46, 0.28), Color(0.74, 0.70, 0.62)])
		var r: float = c.rf(0.03, 0.22)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r, 0), Vector2(0.001, 0.0003)]), 8, "paint")
	for i in 3:  # throwing wheels
		c.at(2.0 + i * 2.2, 14.6, c.rf(-0.3, 0.3))
		m.col = Color(0.36, 0.40, 0.42)
		m.box(Vector3(-0.42, 0, -0.35), Vector3(0.42, 0.52, 0.5), "metal")
		m.col = Color(0.46, 0.34, 0.26)
		m.cyl(Vector3(0, 0.52, 0.08), 0.19, 0.03, "steel", 18)
		m.col = Color(0.56, 0.36, 0.26)
		m.lathe(Vector3(0, 0.55, 0.08), PackedVector2Array([Vector2(0.08, 0), Vector2(0.13, 0.08), Vector2(0.09, 0.18), Vector2(0.11, 0.24), Vector2(0.10, 0.24), Vector2(0.08, 0.17)]) if i != 1 else PackedVector2Array([Vector2(0.10, 0), Vector2(0.09, 0.05), Vector2(0.001, 0.08)]), 14, "plaster")
		c.solid(Vector3(-0.42, 0, -0.35), Vector3(0.42, 0.55, 0.5))
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.75))
		P.stool(c, 0.42)
	c.on("s", 1.5)  # kiln
	m.col = Color(0.46, 0.47, 0.46)
	m.cyl(Vector3(0, 0.12, 0.7), 0.52, 0.85, "steel", 10)
	m.cyl(Vector3(0, 0.99, 0.7), 0.54, 0.12, "steel", 10)
	m.tube(PackedVector3Array([Vector3(0, 1.1, 0.7), Vector3(0, 2.4, 0.7), Vector3(0, 2.6, 0.2), Vector3(0, 2.6, 0.0)]), 0.09, "steel", 8)
	c.solid(Vector3(-0.5, 0, 0.2), Vector3(0.5, 1.1, 1.2))
	P.claim(c, "s", 1.5, 1.4)
	c.on("s", 6.6)
	P.bookcase(c, 3.6, 2.0, 0.4, 0.0, Color(0.52, 0.40, 0.26))
	for i in 24:
		m.col = c.pick([Color(0.56, 0.36, 0.26), Color(0.30, 0.44, 0.46), Color(0.62, 0.52, 0.34), Color(0.26, 0.24, 0.22)])
		var s: float = c.rf(0.7, 1.1)
		m.lathe(Vector3(-1.6 + (i % 8) * 0.45, 0.112 + (i / 8) * 0.38, 0.2), PackedVector2Array([Vector2(0.05, 0) * s, Vector2(0.10, 0.08) * s, Vector2(0.06, 0.19) * s, Vector2(0.075, 0.24) * s, Vector2(0.001, 0.2) * s]), 10, "porcelain")
	P.claim(c, "s", 6.6, 3.8)
	c.on("n", 5.4)
	P.counter(c, 6.0, 0.9, 0.7, Color(0.50, 0.38, 0.24), Color(0.56, 0.54, 0.48), "stone")
	for i in 3:
		P.sink(c, Vector3(-1.8 + i * 1.8, 0.9, 0.36), 0.7, 0.45)
	for i in 12:
		P.bottle(c, Vector3(-2.8 + i * 0.5, 0.9, 0.12), Color.from_hsv(float(i) / 12.0, 0.65, 0.5), 0.24, 0.05)
	P.claim(c, "n", 5.4, 6.4)
	for i in 8:  # portraits
		m.frame = c.wall_xf("n") * Transform3D(Basis.IDENTITY, Vector3(2.0 + i * 0.95, 2.05 + 0.12 * (i % 2), 0))
		m.col = Color(0.20, 0.17, 0.14)
		P.picture_frame(c, 0.5, 0.66)
		_portrait(c, i)
	c.on("w", 9.0, 1.6)
	P.text(c, "MAKE SOMETHING. ANYTHING.", "pacifico", 0.42, Color(0.30, 0.36, 0.52), 0.004, "paint", 0.05)
	P.claim(c, "w", 9.0, 6.4)
	P.radiators(c, "e")
	P.litter(c, 14)


static func easel(c: RefCounted, i: int) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.54, 0.40, 0.25)
	for s: float in [-1.0, 1.0]:
		P.rod(c, Vector3(s * 0.32, 0, 0.12), Vector3(s * 0.05, 1.75, -0.12), 0.016, "wood_s", 5)
	P.rod(c, Vector3(0, 0, -0.55), Vector3(0, 1.6, -0.1), 0.016, "wood_s", 5)
	m.tbox(Vector3(0, 0.82, 0.03), Vector3(0.7, 0.035, 0.08), "wood")
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0, 1.22, 0.0))
	m.col = Color(0.74, 0.70, 0.60)
	m.box(Vector3(-0.3, -0.38, -0.02), Vector3(0.3, 0.38, 0.0), "card")
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.002))
	_portrait(c, i + 3)
	m.frame = keep
	c.solid(Vector3(-0.3, 0, -0.45), Vector3(0.3, 1.6, 0.12))


static func _portrait(c: RefCounted, i: int) -> void:  # flat shapes: a face, hair, shoulders, eyes that look at you
	var m: CasinoRoomMesh = c.m
	var back: Color = [Color(0.36, 0.44, 0.46), Color(0.58, 0.44, 0.24), Color(0.46, 0.28, 0.26), Color(0.32, 0.38, 0.28), Color(0.56, 0.52, 0.42)][i % 5]
	m.col = back
	m.quad(Vector3(-0.24, -0.32, 0.010), Vector3(0.24, -0.32, 0.010), Vector3(0.24, 0.32, 0.010), Vector3(-0.24, 0.32, 0.010), "paint")
	m.col = back.inverted() * 0.6
	m.quad(Vector3(-0.2, -0.32, 0.012), Vector3(0.2, -0.32, 0.012), Vector3(0.10, -0.12, 0.012), Vector3(-0.10, -0.12, 0.012), "paint")
	var keep := m.frame
	var rot := Basis(Vector3.RIGHT, PI * 0.5)
	m.frame = keep * Transform3D(rot * Basis.from_scale(Vector3(0.12, 1, 0.15)), Vector3(0, 0.04 + 0.03 * (i % 2), 0.013))
	m.col = Color(0.14, 0.10, 0.08) if i % 3 else Color(0.46, 0.24, 0.12)
	m.lathe(Vector3(0, 0, -0.22), PackedVector2Array([Vector2(1.12, 0), Vector2(0.001, 0.001)]), 14, "paint")
	m.col = [Color(0.70, 0.52, 0.40), Color(0.44, 0.29, 0.20), Color(0.62, 0.44, 0.32)][i % 3]
	m.lathe(Vector3(0, 0.002, 0), PackedVector2Array([Vector2(0.92, 0), Vector2(0.001, 0.001)]), 14, "paint")
	m.frame = keep
	m.col = Color(0.05, 0.05, 0.05)
	if i % 4 != 2:
		for s: float in [-0.042, 0.042]:
			m.tbox(Vector3(s, 0.07, 0.018), Vector3(0.028, 0.012, 0.002), "dark")
		m.tbox(Vector3(0, -0.03, 0.018), Vector3(0.05, 0.007, 0.002), "dark", 0.0, 0.0, 0.1)


# Racks by century, a cutting table, hat boxes, and the audience of dress forms facing the door.
static func costume(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 3.0, 3.6, 0.5, Color(0.40, 0.14, 0.14), WARM, 2.4, 8.0, 0.32)
	P.pendant(c, 8.0, 9.6, 0.5, Color(0.40, 0.14, 0.14), WARM, 2.6, 8.5, 0.32)
	P.pendant(c, 3.0, 11.0, 0.5, Color(0.40, 0.14, 0.14), WARM, 1.6, 7.0, 0.32)
	var pal := [[Color(0.46, 0.14, 0.14), Color(0.62, 0.48, 0.20), Color(0.24, 0.16, 0.30)], [Color(0.50, 0.44, 0.32), Color(0.32, 0.26, 0.20), Color(0.56, 0.52, 0.44)], [Color(0.16, 0.26, 0.40), Color(0.30, 0.42, 0.34), Color(0.10, 0.10, 0.12)]]
	for r in 3:
		c.at(7.6, 5.2 + r * 2.6)
		m.col = Color(0.42, 0.30, 0.18)
		for x: float in [-2.4, 2.4]:
			P.rod(c, Vector3(x, 0, 0), Vector3(x, 1.75, 0), 0.03, "wood_s")
			m.box(Vector3(x - 0.04, 0, -0.35), Vector3(x + 0.04, 0.06, 0.35), "wood")
		P.rod(c, Vector3(-2.5, 1.75, 0), Vector3(2.5, 1.75, 0), 0.02, "wood_s")
		for i in 24:
			if not c.chance(0.15):
				B.hanging(c, Vector3(-2.25 + i * 0.195, 1.72, 0), c.pick(pal[r]), c.rf(0.8, 1.35))
		c.solid(Vector3(-2.4, 0, -0.25), Vector3(2.4, 1.75, 0.25))
	c.at(3.0, 7.0, PI * 0.5)
	P.table(c, 2.8, 1.1, 0.9, Color(0.46, 0.32, 0.19))
	c.model("pp_sewing_machine", Vector3(-0.8, 0.9, 0), 0.2, 1.0, false)
	m.col = Color(0.46, 0.14, 0.14)
	m.tbox(Vector3(0.4, 0.92, 0), Vector3(1.2, 0.03, 0.7), "cloth", 0.15)
	m.quad(Vector3(0.0, 0.3, 0.56), Vector3(0.9, 0.35, 0.56), Vector3(0.9, 0.91, 0.555), Vector3(0.0, 0.91, 0.555), "cloth")
	for i in 5:
		c.at(3.6 + i * 1.1, 1.3 + 0.3 * (i % 2), -0.5 + 0.1 * i)
		S._dress_form(c, [Color(0.60, 0.56, 0.46), Color(0.46, 0.14, 0.14), Color(0.16, 0.24, 0.36), Color(0.56, 0.44, 0.20), Color(0.12, 0.12, 0.13)][i])
	c.on("s", 5.6)  # hat boxes
	P.bookcase(c, 4.6, 2.1, 0.45, 0.0, Color(0.40, 0.27, 0.16))
	for i in 24:
		m.col = c.pick([Color(0.52, 0.22, 0.22), Color(0.30, 0.40, 0.42), Color(0.62, 0.54, 0.38), Color(0.24, 0.20, 0.28)])
		m.cyl(Vector3(-2.05 + (i % 8) * 0.58, 0.112 + (i / 8) * 0.40, 0.23), c.rf(0.13, 0.19), c.rf(0.14, 0.26), "card", 12)
	P.claim(c, "s", 5.6, 4.9)
	c.on("w", 3.0, 0.9)  # a mirror in three wings
	for s in 3:
		var keep := m.frame
		m.frame = keep * Transform3D(Basis(Vector3.UP, (1 - s) * -0.4), Vector3((s - 1) * 0.72, 0.0, 0.05 + absf(s - 1) * 0.12))
		m.col = Color(0.56, 0.42, 0.18)
		m.box(Vector3(-0.36, -0.8, -0.03), Vector3(0.36, 1.2, 0.0), "wood_s")
		m.col = Color(0.36, 0.40, 0.40)
		m.quad(Vector3(-0.31, -0.74, 0.003), Vector3(0.31, -0.74, 0.003), Vector3(0.31, 1.14, 0.003), Vector3(-0.31, 1.14, 0.003), "mirror")
		m.frame = keep
	P.claim(c, "w", 3.0, 2.4)
	P.posters(c, [12, 38, 5], 0.55)
	P.litter(c, 8)


static func _benches(c: RefCounted, x: float, z: float, len_: float) -> void:
	c.at(x, z, PI * 0.5)
	H.bench(c, len_)


static func _shower_wall(c: RefCounted, side: String, u0: float, n: int) -> void:
	var m: CasinoRoomMesh = c.m
	for i in n:
		c.on(side, u0 + i * 1.1)
		m.col = Color(0.54, 0.54, 0.51)
		P.pipe(c, [Vector3(0, 1.05, 0.03), Vector3(0, 2.05, 0.03), Vector3(0, 2.15, 0.16)], 0.014)
		m.lathe(Vector3(0, 2.07, 0.19), PackedVector2Array([Vector2(0.06, 0), Vector2(0.02, 0.07)]), 10, "steel")
		m.cyl(Vector3(0, 1.05, 0.03), 0.035, 0.05, "steel", 8)
		m.col = Color(0.36, 0.40, 0.30)
		m.lathe(Vector3(0, 0.003, 0.5), PackedVector2Array([Vector2(0.09, 0), Vector2(0.001, 0.001)]), 10, "steel")


# Rows of lockers with team colours, a chalk play nobody finished, one shower that still drips.
static func boys_lockers(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 4, COLD, 1.15, 0.4)
	for r in 3:
		for f: float in [0.0, PI]:
			c.at(7.0, 3.4 + r * 3.0, f)
			m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-3.0, 0, 0.0))
			P.lockers(c, 15, Color(0.18, 0.28, 0.52) if r % 2 == 0 else Color(0.62, 0.48, 0.18), 1.85)
		c.at(6.6, 4.9 + r * 3.0)
		H.bench(c, 3.2)
	P.board(c, "w", 10.0, 14, 4.2)
	c.at(0, 13.2)  # the shower corner behind a tiled half wall
	m.col = Color(0.34, 0.48, 0.58)
	m.box(Vector3(3.0, 0, -0.08), Vector3(c.w - 3.4, 2.0, 0.08), "tile")
	c.solid(Vector3(3.0, 0, -0.08), Vector3(c.w - 3.4, 2.0, 0.08))
	_shower_wall(c, "s", 1.2, 9)
	m.col = Color(0.30, 0.34, 0.32)
	c.at(5.2, 16.0, 0.0, 0.004)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(2.4, 0), Vector2(0.001, 0.001)]), 14, "wet")
	c.at(1.2, 17.6, 0.5)
	m.col = Color(0.66, 0.64, 0.56)
	for i in 6:
		m.tbox(Vector3(c.rf(-0.4, 0.4), 0.05 + i * 0.035, c.rf(-0.4, 0.4)), Vector3(0.5, 0.05, 0.32), "cloth", c.rf(0, 3), c.rf(-0.2, 0.2))
	c.on("e", 2.4)
	for i in 3:  # helmets on hooks
		m.col = Color(0.62, 0.48, 0.18) if i != 1 else Color(0.70, 0.68, 0.60)
		m.lathe(Vector3(-0.6 + i * 0.6, 1.6, 0.16), PackedVector2Array([Vector2(0.13, 0), Vector2(0.15, 0.1), Vector2(0.12, 0.22), Vector2(0.001, 0.27)]), 14, "plastic")
	P.claim(c, "e", 2.4, 2.0)
	P.posters(c, [11, 0, 30], 0.5, 2.2)
	P.litter(c, 8)


# Hairdryers, a mirror wall with messages in lipstick, and a carefully stacked fort of kit bags.
static func girls_lockers(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 4, WARM, 1.2, 0.35)
	for u: float in [4.4, 9.6]:
		c.on("e", u - 2.2)
		P.lockers(c, 11, Color(0.62, 0.34, 0.26), 1.85)
		P.claim(c, "e", u, 4.6)
	for f: float in [0.0, PI]:
		c.at(6.4, 8.8, PI * 0.5 + f)
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-2.6, 0, 0))
		P.lockers(c, 13, Color(0.30, 0.42, 0.44), 1.85)
	_benches(c, 8.4, 4.2, 3.0)
	_benches(c, 8.4, 9.8, 3.0)
	_benches(c, 4.0, 9.2, 3.0)
	c.on("w", 8.0)  # vanity
	P.counter(c, 6.6, 0.85, 0.5, Color(0.58, 0.44, 0.34), Color(0.68, 0.60, 0.52), "stone")
	for i in 4:
		P.sink(c, Vector3(-2.5 + i * 1.65, 0.85, 0.26), 0.44, 0.3)
	m.col = Color(0.38, 0.41, 0.40)
	m.quad(Vector3(-3.2, 1.1, 0.012), Vector3(3.2, 1.1, 0.012), Vector3(3.2, 2.2, 0.012), Vector3(-3.2, 2.2, 0.012), "mirror")
	m.col = Color(1.0, 0.84, 0.62)
	for i in 14:
		m.lathe(Vector3(-3.1 + i * 0.477, 2.3, 0.05), PackedVector2Array([Vector2(0.001, -0.045), Vector2(0.045, 0), Vector2(0.001, 0.045)]), 8, "lamp" if i % 5 != 3 else "plastic")
	c.light(Vector3(0, 2.0, 0.9), WARM, 1.8, 6.0)
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(-1.0, 1.72, 0.014))
	P.text(c, "TINA WAS HERE. TINA GOT OUT.", "pacifico", 0.2, Color(0.60, 0.10, 0.16), 0.002, "dark", 0.04)
	P.claim(c, "w", 8.0, 7.0)
	c.at(6.6, 14.6)
	m.col = Color(0.70, 0.46, 0.36)
	m.box(Vector3(-3.0, 0, -0.08), Vector3(4.4, 2.0, 0.08), "tile")
	c.solid(Vector3(-3.0, 0, -0.08), Vector3(4.4, 2.0, 0.08))
	_shower_wall(c, "s", 0.8, 6)
	for i in 14:  # the fort
		c.at(2.0 + (i % 5) * 0.62 + c.rf(-0.05, 0.05), 17.8 + 0.28 * (i % 2), c.rf(-0.3, 0.3), (i / 5) * 0.3)
		m.col = [Color(0.18, 0.28, 0.52), Color(0.62, 0.48, 0.18), Color(0.30, 0.30, 0.32)][i % 3]
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.26, 0), Vector2(0.33, 0.08), Vector2(0.32, 0.24), Vector2(0.22, 0.32), Vector2(0.001, 0.32)]), 9, "cloth")
	c.at(3.2, 17.9)
	c.solid(Vector3(-1.5, 0, -0.4), Vector3(1.6, 0.8, 0.4))
	P.posters(c, [11, 20, 0], 0.5, 2.2)
	P.litter(c, 8)


# Coach never lost the plan: a desk under four championship pictures, then the training tables and the ice bath.
static func coach(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 4, TUBE, 1.25, 0.35)
	c.at(5.8, 7.0)  # partition with a big window between office and training room
	m.col = Color(0.46, 0.34, 0.21)
	for q: Array in [[-5.7, 0.0, -1.6, 1.0], [-5.7, 2.2, -1.6, 3.4], [1.2, 0.0, 5.55, 1.0], [1.2, 2.2, 5.55, 3.4], [-1.6, 2.4, 1.2, 3.4], [-5.7, 1.0, -5.3, 2.2], [-2.0, 1.0, -1.6, 2.2], [1.2, 1.0, 1.6, 2.2], [5.2, 1.0, 5.55, 2.2]]:
		m.box(Vector3(q[0], q[1], -0.06), Vector3(q[2], q[3], 0.06), "panel")
	m.quad(Vector3(-5.3, 1.0, 0), Vector3(-2.0, 1.0, 0), Vector3(-2.0, 2.2, 0), Vector3(-5.3, 2.2, 0), "glass")
	c.solid(Vector3(-5.7, 0, -0.06), Vector3(-1.6, 3.2, 0.06))
	c.solid(Vector3(1.2, 0, -0.06), Vector3(5.55, 3.2, 0.06))
	c.at(7.6, 2.8, -PI * 0.5)
	P.teacher_desk(c, 1.8, Color(0.44, 0.29, 0.17))
	H.trophy(c, Vector3(0.6, 0.77, 0.1), 1.4)
	c.model("Megaphone_01", Vector3(-0.5, 0.77, 0.0), 0.8, 1.0, false)
	c.at(9.0, 2.8, -PI * 0.5)
	c.model("pp_office_chair")
	P.board(c, "n", 5.6, 14, 4.4)
	for i in 4:
		c.on("e", 1.2 + i * 1.3, 2.3)
		if c.bare("e", 0.8 + i * 1.3, 1.6 + i * 1.3, 1.9, 2.7):
			m.col = Color(0.22, 0.17, 0.12)
			P.picture_frame(c, 0.7, 0.5)
			P.poster(c, 8, 0.36)
	c.at(3.0, 5.6, PI)
	c.model("sofa_02")
	for i in 3:  # treatment tables
		c.at(8.8, 9.2 + i * 2.6, PI * 0.5)
		P.table(c, 1.9, 0.75, 0.8, Color(0.18, 0.28, 0.52), P.WOOD, true, "leather")
		m.col = Color(0.66, 0.64, 0.56)
		m.lathe(Vector3(-0.7, 0.8, 0), PackedVector2Array([Vector2(0.1, 0), Vector2(0.12, 0.04), Vector2(0.001, 0.08)]), 10, "cloth")
	c.at(2.4, 15.0)  # ice bath
	m.col = Color(0.50, 0.51, 0.49)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.85, 0), Vector2(0.95, 0.8), Vector2(0.98, 0.82), Vector2(0.9, 0.82), Vector2(0.88, 0.6)]), 22, "steel")
	m.col = Color(0.14, 0.24, 0.26)
	m.lathe(Vector3(0, 0.62, 0), PackedVector2Array([Vector2(0.9, 0), Vector2(0.001, 0.001)]), 20, "wet")
	c.solid(Vector3(-0.8, 0, -0.8), Vector3(0.8, 0.8, 0.8))
	m.frame = m.frame * Transform3D(Basis(Vector3.UP, 0.8), Vector3(0.1, 0.34, -0.2))
	P.bones(c, Color(0.40, 0.14, 0.14))
	c.on("s", 6.0)
	P.cupboard(c, 2.4, 1.9, 0.45, Color(0.60, 0.61, 0.56), "metal", true)
	for i in 16:
		m.col = c.pick([Color(0.70, 0.68, 0.60), Color(0.60, 0.44, 0.32), Color(0.24, 0.34, 0.52)])
		m.cyl(Vector3(-1.0 + (i % 8) * 0.28, 0.085 + (i / 8) * 0.72, 0.2), 0.06, 0.09, "cloth", 10)
	P.claim(c, "s", 6.0, 2.6)
	P.posters(c, [30, 0, 11, 26], 0.55)
	P.litter(c, 8)


# Two old boilers with eyes of fire, pipes over everything, a cot and a calendar: somebody keeps the school warm.
static func boiler(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for i in 2:
		c.at(8.2, 5.0 + i * 5.4, -PI * 0.5)
		m.col = Color(0.36, 0.20, 0.14) if i == 0 else Color(0.28, 0.32, 0.30)
		var keep := m.frame
		m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.45, -1.6))
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0), Vector2(1.1, 0.0), Vector2(1.2, 0.1), Vector2(1.2, 3.1), Vector2(1.1, 3.2), Vector2(0.001, 3.2)]), 24, "metal")
		m.col = Color(0.20, 0.19, 0.17)
		for y: float in [0.5, 1.6, 2.7]:
			m.lathe(Vector3(0, y, 0), PackedVector2Array([Vector2(1.2, 0), Vector2(1.24, 0.02), Vector2(1.24, 0.1), Vector2(1.2, 0.12)]), 24, "rust")
		m.frame = keep
		for x: float in [-0.85, 0.85]:
			m.box(Vector3(x - 0.12, 0, -1.4), Vector3(x + 0.12, 0.8, 1.4), "metal")
		m.col = Color(0.12, 0.12, 0.12)  # the fire door with its slits
		m.box(Vector3(-0.42, 0.75, 1.58), Vector3(0.42, 1.45, 1.68), "metal")
		m.col = Color(1.0, 0.45, 0.12)
		for s in 5:
			m.box(Vector3(-0.3 + s * 0.13, 0.9, 1.679), Vector3(-0.22 + s * 0.13, 1.3, 1.69), "lamp" if i == 0 else "metal")
		m.col = Color(0.62, 0.50, 0.22)
		for s: float in [-0.4, 0.0, 0.4]:
			var k2 := m.frame
			m.frame = k2 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s, 1.95, 1.6))
			m.cyl(Vector3.ZERO, 0.13, 0.06, "brass", 14)
			m.col = Color(0.78, 0.76, 0.68)
			m.cyl(Vector3(0, 0.001, 0), 0.11, 0.062, "card", 14)
			m.col = Color(0.62, 0.50, 0.22)
			m.frame = k2
		if i == 0:
			c.light(Vector3(0, 1.1, 2.6), Color(1.0, 0.48, 0.16), 2.6, 7.0)
		c.solid(Vector3(-1.2, 0, -1.6), Vector3(1.2, 2.6, 1.6))
		m.col = Color(0.44, 0.40, 0.34)
		m.tube(PackedVector3Array([Vector3(0, 2.6, -0.6), Vector3(0, 3.35, -0.6), Vector3(0, 3.35, 3.4)]), 0.2, "steel", 10)
	for i in 6:  # pipes along the ceiling and down the walls
		var col: Color = [Color(0.46, 0.18, 0.12), Color(0.24, 0.36, 0.44), Color(0.56, 0.52, 0.42), Color(0.44, 0.40, 0.34), Color(0.56, 0.44, 0.16), Color(0.32, 0.40, 0.30)][i]
		c.at(0.5 + i * 0.32, 0.0)
		m.col = col
		m.tube(PackedVector3Array([Vector3(0, 0.0, 0.3 + i * 0.2), Vector3(0, 3.1 - (i % 2) * 0.25, 0.3 + i * 0.2), Vector3(0, 3.1 - (i % 2) * 0.25, c.l - 0.4)]), 0.055 + 0.03 * (i % 3), "metal", 8)
		var keep3 := m.frame
		m.frame = keep3 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.3, 0.36 + i * 0.2))
		m.col = Color(0.50, 0.12, 0.09)
		if i % 2 == 0:
			m.ring(Vector3(0, 0.12, 0), 0.11, 0.014, "metal", 14)
			P.rod(c, Vector3(-0.1, 0.12, 0), Vector3(0.1, 0.12, 0), 0.01)
		m.frame = keep3
	c.at(1.0, 18.5)
	P.bed(c, Color(0.42, 0.30, 0.22), true)
	P.pendant(c, 3.4, 16.0, 0.5, Color(0.24, 0.25, 0.24), WARM, 2.4, 8.0, 0.24)
	P.pendant(c, 3.0, 4.0, 0.5, Color(0.24, 0.25, 0.24), WARM, 1.6, 7.0, 0.24)
	c.on("s", 7.4)
	P.counter(c, 2.6, 0.9, 0.6, Color(0.42, 0.32, 0.22), Color(0.36, 0.27, 0.18), "wood")
	tools(c, 2.4, 1.2)
	P.claim(c, "s", 7.4, 2.8)
	c.on("s", 10.0, 1.7)
	P.poster(c, 19, 0.5)
	for i in 30:  # coal
		c.at(9.6 + c.rf(-0.9, 0.9), 14.6 + c.rf(-1.0, 1.0), c.rf(0, 6))
		m.col = Color(0.05, 0.05, 0.05) * c.rf(0.8, 1.6)
		m.tbox(Vector3(0, c.rf(0.05, 0.4), 0), Vector3(c.rf(0.12, 0.3), c.rf(0.1, 0.24), c.rf(0.12, 0.3)), "stone", c.rf(0, 3), c.rf(0, 1))
	c.at(9.6, 14.6)
	c.solid(Vector3(-1, 0, -1), Vector3(1, 0.5, 1))


# Pegboard with hand tools hung over a bench top at height y (the pen is at the bench's back).
static func tools(c: RefCounted, w: float, y: float) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.56, 0.44, 0.28)
	m.quad(Vector3(-w * 0.5, y, 0.02), Vector3(w * 0.5, y, 0.02), Vector3(w * 0.5, y + 0.95, 0.02), Vector3(-w * 0.5, y + 0.95, 0.02), "osb")
	var n := int(w / 0.2)
	for i in n:
		var x := -w * 0.5 + 0.12 + i * 0.2
		if c.chance(0.25):
			m.col = Color(0.80, 0.77, 0.66)  # only the painted outline is left
			m.tbox(Vector3(x, y + 0.5, 0.023), Vector3(0.03, 0.3, 0.002), "card")
			continue
		m.col = c.pick([Color(0.50, 0.16, 0.12), Color(0.48, 0.34, 0.20), Color(0.18, 0.28, 0.42)])
		m.tbox(Vector3(x, y + 0.38, 0.04), Vector3(0.035, 0.24, 0.03), "plastic")
		m.col = Color(0.46, 0.46, 0.44)
		match i % 4:
			0: m.tbox(Vector3(x, y + 0.53, 0.045), Vector3(0.14, 0.05, 0.04), "steel")
			1: m.tbox(Vector3(x, y + 0.62, 0.04), Vector3(0.012, 0.24, 0.012), "steel")
			2: m.tbox(Vector3(x, y + 0.62, 0.04), Vector3(0.05, 0.22, 0.012), "steel", 0.0, 0.0, 0.1)
			3: m.quad(Vector3(x - 0.06, y + 0.5, 0.04), Vector3(x + 0.06, y + 0.5, 0.04), Vector3(x + 0.03, y + 0.88, 0.04), Vector3(x - 0.03, y + 0.88, 0.04), "steel")


# Mr. Hale's kingdom, arranged by smell.
static func janitor(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 3.4, 3.6, 0.4, Color(0.26, 0.32, 0.26), WARM, 2.2, 7.5, 0.2)
	P.pendant(c, 8.6, 3.6, 0.4, Color(0.26, 0.32, 0.26), TUBE, 1.8, 7.0, 0.2)
	c.on("n", 5.4)  # shelves of cans
	for y in 4:
		m.col = Color(0.42, 0.42, 0.40)
		m.box(Vector3(-2.6, 0.2 + y * 0.55, 0.02), Vector3(2.6, 0.23 + y * 0.55, 0.48), "metal")
		for i in 14:
			if c.chance(0.2):
				continue
			var x := -2.4 + i * 0.36
			m.col = c.pick([Color(0.60, 0.50, 0.16), Color(0.24, 0.40, 0.34), Color(0.50, 0.18, 0.14), Color(0.62, 0.61, 0.55), Color(0.20, 0.30, 0.46)])
			if i % 3:
				m.cyl(Vector3(x, 0.23 + y * 0.55, 0.25), 0.11, 0.26, "metal", 10)
			else:
				m.box(Vector3(x - 0.13, 0.23 + y * 0.55, 0.1), Vector3(x + 0.13, 0.53 + y * 0.55, 0.36), "card")
	m.col = Color(0.42, 0.42, 0.40)
	for x: float in [-2.6, 0.0, 2.56]:
		m.box(Vector3(x, 0, 0.02), Vector3(x + 0.04, 2.2, 0.06), "metal", false)
		m.box(Vector3(x, 0, 0.44), Vector3(x + 0.04, 2.2, 0.48), "metal", false)
	c.solid(Vector3(-2.6, 0, 0), Vector3(2.6, 2.2, 0.5))
	P.claim(c, "n", 5.4, 5.4)
	for i in 5:  # brooms and mops
		c.on("s", 7.0 + i * 0.35)
		m.col = Color(0.56, 0.42, 0.25)
		P.rod(c, Vector3(0, 0.15, 0.3), Vector3(0.05, 1.6, 0.05), 0.014, "wood_s")
		m.col = Color(0.62, 0.54, 0.34) if i % 2 else Color(0.60, 0.59, 0.53)
		m.lathe(Vector3(0, 0.0, 0.32), PackedVector2Array([Vector2(0.16, 0), Vector2(0.10, 0.18), Vector2(0.03, 0.26)]), 8, "cloth")
	c.on("s", 4.4)  # floor sink
	m.col = Color(0.62, 0.61, 0.56)
	m.box(Vector3(-0.5, 0, 0), Vector3(0.5, 0.42, 0.7), "porcelain")
	m.col = Color(0.12, 0.11, 0.09)
	m.quad(Vector3(-0.42, 0.424, 0.62), Vector3(0.42, 0.424, 0.62), Vector3(0.42, 0.424, 0.08), Vector3(-0.42, 0.424, 0.08), "wet")
	m.col = Color(0.56, 0.50, 0.30)
	P.pipe(c, [Vector3(0, 1.2, 0.0), Vector3(0, 1.2, 0.25), Vector3(0, 1.0, 0.27)], 0.022, "brass", 6)
	c.solid(Vector3(-0.5, 0, 0), Vector3(0.5, 0.42, 0.7))
	P.claim(c, "s", 6.2, 5.2)
	c.at(8.4, 4.4, 0.6)  # mop bucket
	m.col = Color(0.66, 0.52, 0.12)
	m.lathe(Vector3(0, 0.08, 0), PackedVector2Array([Vector2(0.18, 0), Vector2(0.24, 0.32), Vector2(0.22, 0.32), Vector2(0.17, 0.04), Vector2(0.001, 0.04)]), 4, "plastic", 0.785, TAU + 0.785)
	c.at(9.4, 6.4, -PI * 0.5)
	c.model("ArmChair_01")
	c.at(8.6, 7.0)
	c.model("Television_01", Vector3(-0.8, 0, 0), 0.6)
	c.on("w", 6.2, 1.7)
	P.poster(c, 32, 0.45)
	P.claim(c, "w", 6.2, 0.8)
	P.litter(c, 4)


# Mats, a ring painted on them, champions on the wall. The last match is still being counted.
static func wrestling(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 2, 2, TUBE, 1.6, 0.25)
	c.at(5.9, 5.9)
	for i in 3:
		m.col = [Color(0.18, 0.28, 0.54), Color(0.20, 0.31, 0.58), Color(0.17, 0.27, 0.52)][i]
		m.box(Vector3(-4.4, 0.0, -4.4 + i * 2.95), Vector3(4.4, 0.045, -1.47 + i * 2.95), "mat")
	c.solid(Vector3(-4.4, 0, -4.4), Vector3(4.4, 0.045, 4.4))
	m.col = Color(0.72, 0.56, 0.20)
	for r: float in [4.0, 1.2]:
		m.lathe(Vector3(0, 0.048, 0), PackedVector2Array([Vector2(r, 0), Vector2(r - 0.09, 0.0002)]), 40, "paint")
	c.at(5.3, 5.8, 0.6, 0.05)
	P.bones(c, Color(0.18, 0.26, 0.48), true)
	c.at(6.5, 6.1, 2.4, 0.05)
	P.bones(c, Color(0.52, 0.16, 0.14), true)
	for i in 3:  # mats rolled up
		c.on("e", 2.0 + i * 1.3)
		m.col = Color(0.18, 0.28, 0.54)
		m.cyl(Vector3(0, 0, 0.6), 0.46, 1.9, "mat", 16)
		m.col = Color(0.60, 0.46, 0.18)
		for y: float in [0.4, 1.4]:
			m.lathe(Vector3(0, y, 0.6), PackedVector2Array([Vector2(0.47, 0), Vector2(0.47, 0.06)]), 16, "cloth")
		c.solid(Vector3(-0.4, 0, 0.2), Vector3(0.4, 1.9, 1.0))
	P.claim(c, "e", 3.3, 4.4)
	c.on("n", 5.6, 2.45)
	P.text(c, "PAIN IS JUST HOMEWORK", "anton", 0.42, Color(0.66, 0.51, 0.19), 0.004, "paint")
	for i in 6:
		c.on("s", 1.6 + i * 1.6, 2.4)
		m.col = [Color(0.18, 0.28, 0.54), Color(0.62, 0.48, 0.18)][i % 2]
		if c.bare("s", 1.1 + i * 1.6, 2.1 + i * 1.6, 1.9, 2.9):
			m.quad(Vector3(-0.4, -0.35, 0.01), Vector3(0.4, -0.35, 0.01), Vector3(0.4, 0.5, 0.01), Vector3(-0.4, 0.5, 0.01), "cloth")
			m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.015))
			P.text(c, "STATE\n%d" % (2014 + i), "oswald", 0.18, Color(0.74, 0.71, 0.62), 0.003, "paint")
	c.on("w", 9.6)
	c.model("pp_punching_bag", Vector3(0, 0.4, 1.0), 0.0, 1.0, true)
	P.posters(c, [30, 0], 0.55, 2.2)
	P.litter(c, 4)


# Bulbs round the mirrors, wigs, and a call sheet with one name left.
static func dressing(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for i in 5:
		c.on("n", 2.4 + i * 3.2)
		P.table(c, 2.4, 0.5, 0.75, Color(0.56, 0.42, 0.28))
		m.col = Color(0.36, 0.40, 0.40)
		m.quad(Vector3(-0.8, 0.95, 0.03), Vector3(0.8, 0.95, 0.03), Vector3(0.8, 1.95, 0.03), Vector3(-0.8, 1.95, 0.03), "mirror")
		m.col = Color(0.42, 0.26, 0.16)
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0))
		P.picture_frame(c, 1.6, 1.0)
		var lit := i != 3
		for b in 10:
			m.col = Color(1.0, 0.84, 0.58) if lit and b != 4 else Color(0.4, 0.38, 0.32)
			m.lathe(Vector3(-0.86 if b < 5 else 0.86, -0.42 + (b % 5) * 0.21, 0.07), PackedVector2Array([Vector2(0.001, -0.04), Vector2(0.04, 0), Vector2(0.001, 0.04)]), 7, "lamp" if lit and b != 4 else "plastic")
		if lit:
			c.light(Vector3(0, 0.1, 0.8), WARM, 1.1, 4.5)
		c.on("n", 2.4 + i * 3.2)
		m.col = [Color(0.44, 0.20, 0.10), Color(0.62, 0.52, 0.28), Color(0.10, 0.09, 0.09), Color(0.50, 0.50, 0.46), Color(0.46, 0.16, 0.30)][i]
		m.lathe(Vector3(-0.8, 0.75, 0.25), PackedVector2Array([Vector2(0.05, 0), Vector2(0.05, 0.12), Vector2(0.13, 0.14), Vector2(0.15, 0.26), Vector2(0.10, 0.38), Vector2(0.001, 0.42)]), 10, "cloth")
		for j in 5:
			m.col = c.pick([Color(0.62, 0.22, 0.24), Color(0.26, 0.26, 0.28), Color(0.62, 0.46, 0.32)])
			m.cyl(Vector3(-0.3 + j * 0.2, 0.75, 0.3 + 0.05 * (j % 2)), 0.025, c.rf(0.06, 0.13), "plastic", 7)
		c.on("n", 2.4 + i * 3.2 + c.rf(-0.3, 0.3))
		m.frame = m.frame * Transform3D(Basis(Vector3.UP, PI + c.rf(-0.4, 0.4)), Vector3(0, 0, 0.95))
		P.stool(c, 0.5, Color(0.44, 0.18, 0.18))
	P.claim(c, "n", c.w * 0.5, c.w)
	c.at(8.0, 4.9)
	m.col = Color(0.44, 0.44, 0.42)
	P.rod(c, Vector3(-2.6, 1.7, 0), Vector3(2.6, 1.7, 0), 0.018)
	for x: float in [-2.6, 2.6]:
		P.rod(c, Vector3(x, 0, 0), Vector3(x, 1.7, 0), 0.02)
	for i in 22:
		if not c.chance(0.2):
			B.hanging(c, Vector3(-2.4 + i * 0.22, 1.67, 0), c.pick([Color(0.46, 0.14, 0.14), Color(0.62, 0.48, 0.20), Color(0.16, 0.26, 0.40), Color(0.58, 0.55, 0.48)]), c.rf(0.8, 1.3))
	c.solid(Vector3(-2.6, 0, -0.25), Vector3(2.6, 1.7, 0.25))
	c.at(2.4, 5.0, PI + 0.3)
	c.model("ornate_mirror_01", Vector3(0, 0.0, -0.3), 0.0, 1.6, false)
	P.notices(c, "e", 2.6, 1.8, 1.1, [12, 12, 38, 47, 42])
	P.posters(c, [12, 38], 0.5)
	P.litter(c, 8)


# KBRC, the voice of the Bearcats: a desk behind glass, egg-box foam, and a tape that says it is still on air.
static func radio(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.pendant(c, 5.0, 2.6, 0.5, Color(0.42, 0.16, 0.13), WARM, 2.2, 7.0, 0.28)
	P.pendant(c, 11.4, 2.8, 0.5, Color(0.42, 0.16, 0.13), WARM, 2.0, 7.0, 0.28)
	P.pendant(c, 18.6, 2.8, 0.5, Color(0.42, 0.16, 0.13), WARM, 1.8, 7.0, 0.28)
	c.at(8.2, 0.0)  # the studio window wall, open at the south end
	m.col = Color(0.40, 0.27, 0.16)
	m.box(Vector3(-0.07, 0, 0), Vector3(0.07, 1.0, 3.4), "panel")
	m.box(Vector3(-0.07, 2.1, 0), Vector3(0.07, 3.4, 3.4), "panel")
	m.box(Vector3(-0.07, 1.0, 3.2), Vector3(0.07, 2.1, 3.4), "panel")
	m.quad(Vector3(0, 1.0, 0.0), Vector3(0, 1.0, 3.2), Vector3(0, 2.1, 3.2), Vector3(0, 2.1, 0.0), "glass")
	m.quad(Vector3(0, 1.0, 3.2), Vector3(0, 1.0, 0.0), Vector3(0, 2.1, 0.0), Vector3(0, 2.1, 3.2), "glass")
	c.solid(Vector3(-0.07, 0, 0), Vector3(0.07, 3.4, 3.4))
	c.at(5.0, 2.2, 0.0)
	P.table(c, 2.6, 1.0, 0.75, Color(0.44, 0.30, 0.18))
	for s: float in [-0.7, 0.7]:
		m.col = Color(0.12, 0.12, 0.13)
		P.pipe(c, [Vector3(s, 0.75, -0.2), Vector3(s, 1.15, -0.1), Vector3(s * 0.75, 1.2, 0.15)], 0.012, "metal")
		m.lathe(Vector3(s * 0.75, 1.10, 0.18), PackedVector2Array([Vector2(0.001, 0), Vector2(0.045, 0.03), Vector2(0.05, 0.12), Vector2(0.001, 0.16)]), 10, "rubber")
	for s: float in [-0.7, 0.7]:
		c.at(5.0 + s, 3.2, PI)
		c.model("pp_office_chair")
	c.at(9.1, 1.8, -PI * 0.5)
	mixer(c, 2.4)
	c.light(Vector3(0, 1.4, 0.2), Color(1.0, 0.35, 0.2), 0.8, 3.5)
	c.on("n", 14.4)
	P.bookcase(c, 5.0, 2.2, 0.35, 0.95, Color(0.40, 0.27, 0.16))
	P.claim(c, "n", 14.4, 5.2)
	c.on("n", 4.8, 2.62)  # ON AIR
	m.col = Color(0.12, 0.12, 0.12)
	m.box(Vector3(-0.5, -0.16, 0), Vector3(0.5, 0.18, 0.1), "metal")
	m.col = Color(0.75, 0.10, 0.07)
	m.quad(Vector3(-0.46, -0.13, 0.102), Vector3(0.46, -0.13, 0.102), Vector3(0.46, 0.15, 0.102), Vector3(-0.46, 0.15, 0.102), "lamp")
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0.104))
	P.text(c, "ON AIR", "oswald", 0.2, Color(1.0, 0.92, 0.8), 0.002, "lamp")
	c.at(12.4, 4.8, PI)
	c.model("sofa_02")
	c.at(18.4, 4.9, PI)
	P.table(c, 1.8, 0.7)
	c.model("boombox", Vector3(0.3, 0.75, 0), 0.0, 0.9, false)
	c.model("pp_record_player", Vector3(-0.4, 0.75, 0), 0.0, 1.3, false)
	c.on("s", 11.0, 2.35)
	P.text(c, "KBRC 88.1 - ALL STATIC, ALL THE TIME", "righteous", 0.26, Color(0.66, 0.51, 0.20), 0.02, "brass")
	P.posters(c, [38, 0, 45], 0.5)
	P.litter(c, 10)


static func mixer(c: RefCounted, w: float) -> void:
	var m: CasinoRoomMesh = c.m
	P.table(c, w, 0.8, 0.72, Color(0.30, 0.22, 0.15))
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.78, 0))
	m.col = Color(0.20, 0.21, 0.22)
	m.box(Vector3(-w * 0.45, -0.05, -0.33), Vector3(w * 0.45, 0.04, 0.33), "metal")
	var n := int(w * 0.86 / 0.085)
	for i in n:
		var x := -w * 0.43 + i * 0.085
		m.col = Color(0.07, 0.07, 0.07)
		m.box(Vector3(x + 0.035, 0.04, 0.02), Vector3(x + 0.045, 0.042, 0.28), "dark", false)
		m.col = Color(0.72, 0.70, 0.62) if i % 4 else Color(0.62, 0.16, 0.12)
		m.box(Vector3(x + 0.02, 0.04, c.rf(0.03, 0.2)), Vector3(x + 0.06, 0.06, c.rf(0.23, 0.25)), "plastic", false)
		for r in 3:
			m.col = [Color(0.18, 0.32, 0.50), Color(0.60, 0.48, 0.20), Color(0.40, 0.40, 0.40)][r]
			m.cyl(Vector3(x + 0.04, 0.04, -0.27 + r * 0.08), 0.014, 0.022, "plastic", 6)
		m.col = Color(0.4, 1.0, 0.4) if c.chance(0.5) else Color(1.0, 0.4, 0.2)
		m.box(Vector3(x + 0.034, 0.041, -0.32), Vector3(x + 0.046, 0.044, -0.305), "lamp" if c.chance(0.4) else "plastic", false)
	m.frame = keep


# Our Town, act three, forever: 260 red seats, a stage set of a painted street, spotlights, the Bearcat's throne of stolen seats.
static func auditorium(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	var zc: float = c.l * 0.5
	var red := Color(0.44, 0.12, 0.12)
	# stage: x 0 .. 13, 1 m high, with ramps down both sides
	c.at(0, 0)
	m.col = Color(0.46, 0.33, 0.21)
	m.flat(0, 0, 13.0, c.l, 1.0, "strip")
	m.col = Color(0.36, 0.23, 0.13)
	m.quad(Vector3(13.0, 0, c.l - 3.4), Vector3(13.0, 0, 3.4), Vector3(13.0, 1.0, 3.4), Vector3(13.0, 1.0, c.l - 3.4), "panel")
	m.col = Color(0.60, 0.46, 0.20)
	m.box(Vector3(12.95, 0.94, 3.4), Vector3(13.06, 1.02, c.l - 3.4), "brass")
	c.solid(Vector3(0, 0, 0), Vector3(13.0, 1.0, c.l))
	for z: float in [1.75, c.l - 1.75]:
		var kk: Transform3D = c.k.frame
		c.k.frame = m.frame
		c.k.ramp(Vector3(17.0, 0, z), Vector3(13.0, 1.0, z), 3.2, 0.3, "")
		c.k.frame = kk
		m.col = Color(0.40, 0.29, 0.19)
		m.quad(Vector3(17.0, 0.004, z + 1.6), Vector3(17.0, 0.004, z - 1.6), Vector3(13.0, 1.0, z - 1.6), Vector3(13.0, 1.0, z + 1.6), "strip")
		m.col = Color(0.36, 0.23, 0.13)
		var inner: float = 3.35 if z < 5.0 else c.l - 3.35
		var s := 1.0 if z < 5.0 else -1.0
		if s > 0.0:
			m.quad(Vector3(13.0, 0, inner), Vector3(17.0, 0, inner), Vector3(17.0, 0.02, inner), Vector3(13.0, 1.0, inner), "panel")
		else:
			m.quad(Vector3(17.0, 0, inner), Vector3(13.0, 0, inner), Vector3(13.0, 1.0, inner), Vector3(17.0, 0.02, inner), "panel")
	# proscenium
	c.at(13.2, 0)
	m.col = Color(0.42, 0.27, 0.15)
	for z: Array in [[3.5, 5.3], [c.l - 5.3, c.l - 3.5]]:
		m.box(Vector3(-0.4, 1.0, z[0]), Vector3(0.5, 7.4, z[1]), "panel")
		m.col = Color(0.62, 0.48, 0.20)
		m.box(Vector3(-0.45, 1.0, z[0] - 0.06), Vector3(0.56, 1.35, z[1] + 0.06), "brass")
		m.box(Vector3(-0.45, 7.2, z[0] - 0.06), Vector3(0.56, 7.5, z[1] + 0.06), "brass")
		m.col = Color(0.42, 0.27, 0.15)
		c.solid(Vector3(-0.4, 0, z[0]), Vector3(0.5, 7.4, z[1]))
	m.box(Vector3(-0.4, 7.4, 3.5), Vector3(0.5, 9.2, c.l - 3.5), "panel")
	for q: Array in [[0.0, 3.5], [c.l - 3.5, c.l]]:
		m.col = Color(0.46, 0.20, 0.16)
		m.box(Vector3(-0.2, 3.6, q[0]), Vector3(0.2, 9.2, q[1]), "paint")
	c.at(13.72, zc, PI * 0.5, 8.15)
	P.text(c, "KEARNEY PLAYERS", "playfair", 0.85, Color(0.66, 0.50, 0.21), 0.06, "brass")
	# curtains: main drape half open, one side fallen; borders
	c.at(12.6, 7.8, PI * 0.5, 1.02)
	P.drape(c, 5.0, 6.6, red, 0.55, 0.22)
	c.at(12.6, c.l - 8.4, PI * 0.5, 1.02)
	P.drape(c, 6.2, 6.6, red * 0.92, 0.55, 0.22)
	c.at(12.8, zc, PI * 0.5, 6.4)
	P.drape(c, 27.0, 1.2, red * 1.1, 0.7, 0.16)
	for x: float in [4.0, 8.4]:
		for z: float in [2.6, c.l - 2.6]:
			c.at(x, z, PI * 0.5, 1.02)
			P.drape(c, 3.4, 7.0, Color(0.10, 0.10, 0.11), 0.6, 0.14)
	# the set: a painted street with three house fronts and a moon
	c.at(0.5, zc, PI * 0.5, 1.0)
	m.col = Color(0.16, 0.22, 0.34)
	m.quad(Vector3(-13, 0, 0), Vector3(13, 0, 0), Vector3(13, 7.4, 0), Vector3(-13, 7.4, 0), "cloth")
	m.col = Color(0.80, 0.74, 0.54)
	var B1 := Basis(Vector3.RIGHT, PI * 0.5)
	var keep := m.frame
	m.frame = keep * Transform3D(B1, Vector3(5.6, 5.6, 0.05))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.95, 0), Vector2(0.001, 0.01)]), 26, "glow")
	m.frame = keep
	for i in 4:
		_house_flat(c, Vector3(-8.4 + i * 5.2, 0, 0.9 + 0.5 * (i % 2)), i)
	for i in 5:  # stage lamps on a bar
		c.at(11.0, 8.0 + i * 5.2, 0.0, 7.7)
		_spot(c, i != 3)
	c.at(11.0, zc, 0.0, 7.75)
	m.col = Color(0.2, 0.2, 0.2)
	P.rod(c, Vector3(0, 0.1, -13), Vector3(0, 0.1, 13), 0.04, "metal", 7)
	for q: Array in [[8.0, zc - 6.0, Color(1.0, 0.74, 0.42)], [7.0, zc + 5.0, Color(1.0, 0.62, 0.40)], [6.4, zc, Color(0.55, 0.66, 1.0)]]:
		c.at(q[0], q[1], 0.0, 5.4)
		c.light(Vector3.ZERO, q[2], 3.2, 10.0)
	c.at(5.6, zc - 8.8, 0.4, 1.0)  # a ladder and two chairs: the whole play
	for i in 9:
		m.col = Color(0.56, 0.42, 0.26)
		P.rod(c, Vector3(-0.22 + i * 0.008, 0.3 + i * 0.3, 0.6 - i * 0.065), Vector3(0.22 - i * 0.008, 0.3 + i * 0.3, 0.6 - i * 0.065), 0.014, "wood_s")
	for s: float in [-0.25, 0.25]:
		P.rod(c, Vector3(s, 0, 0.68), Vector3(s * 0.7, 2.9, 0.0), 0.022, "wood_s")
		P.rod(c, Vector3(s, 0, -0.68), Vector3(s * 0.7, 2.9, 0.0), 0.022, "wood_s")
	for i in 2:
		c.at(7.4, zc - 7.0 + i * 1.2, 1.8 + i * 0.5, 1.0)
		P.chair(c, Color(0.40, 0.27, 0.16))
	# the Bearcat's nest: seats torn out and piled
	for i in 16:
		var a := PI * 0.25 + PI * 1.5 * i / 15.0
		c.at(4.0 + cos(a) * 2.3, zc + sin(a) * 2.3 + 0.2, -a + c.rf(-0.6, 0.6), 1.0 + 0.45 * (i % 3) * 0.8)
		m.frame = m.frame * Transform3D(Basis.from_euler(Vector3(c.rf(-0.7, 0.7), 0, c.rf(-0.5, 0.5))), Vector3.ZERO)
		P.seat(c, red, c.chance(0.5))
	c.at(2.0, zc + 0.2, 0.0, 1.0)
	c.solid(Vector3(-0.6, 0, -1.6), Vector3(0.2, 1.4, 1.6))
	# seats: two blocks, centre aisle at zc, rows from x 19
	var rows := 10
	for r in rows:
		var x := 19.4 + r * 2.35
		for blk: Array in [[2.4, zc - 1.7], [zc + 1.7, c.l - 2.4]]:
			var n := int((float(blk[1]) - float(blk[0])) / 0.56)
			for i in n:
				if c.chance(0.13):
					continue
				c.at(x, float(blk[0]) + (i + 0.5) * 0.56, -PI * 0.5)
				P.seat(c, red * c.rf(0.85, 1.12), c.chance(0.12))
			c.at(x, 0)
			c.solid(Vector3(-0.3, 0, blk[0]), Vector3(0.26, 0.95, blk[1]))
			m.col = Color(0.34, 0.22, 0.13)
			for z: float in [blk[0] - 0.06, blk[1]]:
				m.box(Vector3(-0.26, 0, z), Vector3(0.28, 0.9, z + 0.05), "wood")
	for i in 5:  # an audience that stayed
		c.at(19.5 + 2.35 * [1, 2, 4, 6, 8][i], [5.4, 26.0, 9.2, 29.4, 12.0][i], -PI * 0.5, 0.42)
		P.bones(c, c.pick([Color(0.30, 0.32, 0.42), Color(0.50, 0.44, 0.32), Color(0.26, 0.34, 0.26)]))
	# aisle carpet and lights, wall sconces, two chandeliers
	c.at(0, zc)
	m.col = Color(0.50, 0.16, 0.13)
	m.flat(17.4, -1.4, c.w - 0.4, 1.4, 0.008, "carpet")
	for u: float in [7.0, 14.0, 21.0, 28.0]:
		for sd: String in ["n", "s"]:
			if not c.bare(sd, u - 0.4, u + 0.4, 2.4, 3.6):
				continue
			c.on(sd, u if sd == "n" else c.w - 45.7 + u, 3.0)
			m.col = Color(0.62, 0.47, 0.20)
			m.lathe(Vector3(0, -0.35, 0.12), PackedVector2Array([Vector2(0.02, 0), Vector2(0.05, 0.3), Vector2(0.17, 0.5)]), 12, "brass", -PI * 0.5, PI * 0.5)
			m.col = Color(1.0, 0.78, 0.48)
			m.lathe(Vector3(0, 0.12, 0.12), PackedVector2Array([Vector2(0.15, 0), Vector2(0.001, 0.05)]), 12, "lamp")
			c.light(Vector3(0, 0.5, 0.7), WARM, 1.5, 8.0)
	for z: float in [zc - 8.0, zc + 8.0]:
		B.ring_lamp(c, 30.0, z, 2.2, 1.6, 3.0)
	for sd: String in ["n", "s"]:  # acoustic panels
		for i in 6:
			c.on(sd, 6.0 + i * 5.0, 4.4)
			m.col = Color(0.40, 0.26, 0.15)
			m.box(Vector3(-1.9, 0, 0), Vector3(1.9, 3.2, 0.09), "wood", true)
			m.col = Color(0.50, 0.18, 0.15)
			m.box(Vector3(-1.75, 0.12, 0.09), Vector3(1.75, 3.08, 0.13), "cloth", false)
	P.litter(c, 36)


static func _house_flat(c: RefCounted, p: Vector3, i: int) -> void:
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, p)
	var body: Color = [Color(0.60, 0.56, 0.44), Color(0.36, 0.46, 0.48), Color(0.58, 0.36, 0.28), Color(0.50, 0.50, 0.34)][i]
	var w := 3.8
	var h := 3.2 + 0.5 * (i % 2)
	m.col = body
	m.box(Vector3(-w * 0.5, 0, -0.03), Vector3(w * 0.5, h, 0.03), "wood")
	m.col = Color(0.32, 0.20, 0.16)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * (w * 0.5 + 0.2), h, 0.04)
		var b := Vector3(0, h + 1.4, 0.04)
		if s < 0.0:
			m.quad(a, Vector3(0, h, 0.04), b, b + Vector3(-0.01, 0, 0), "wood")
		else:
			m.quad(Vector3(0, h, 0.04), a, b + Vector3(0.01, 0, 0), b, "wood")
	m.col = Color(0.30, 0.18, 0.12)
	m.box(Vector3(-0.42, 0, 0.03), Vector3(0.42, 2.0, 0.05), "wood")
	for x: float in [-1.3, 1.3]:
		m.col = Color(0.70, 0.66, 0.54)
		m.box(Vector3(x - 0.42, 1.2, 0.03), Vector3(x + 0.42, 2.3, 0.05), "wood")
		m.col = Color(0.80, 0.58, 0.24) if i % 2 else Color(0.14, 0.18, 0.24)
		m.quad(Vector3(x - 0.34, 1.28, 0.052), Vector3(x + 0.34, 1.28, 0.052), Vector3(x + 0.34, 2.22, 0.052), Vector3(x - 0.34, 2.22, 0.052), "glow" if i % 2 else "pane")
	m.col = Color(0.50, 0.38, 0.24)
	m.tbox(Vector3(-1.2, 0.8, -0.6), Vector3(0.06, 0.08, 1.9), "wood", 0.0, 0.9)
	m.tbox(Vector3(1.2, 0.8, -0.6), Vector3(0.06, 0.08, 1.9), "wood", 0.0, 0.9)
	c.solid(Vector3(-w * 0.5, 0, -0.1), Vector3(w * 0.5, h, 0.1))
	m.frame = keep


static func _spot(c: RefCounted, lit: bool) -> void:
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.BACK, -0.9), Vector3(0, -0.2, 0))
	m.col = Color(0.10, 0.10, 0.10)
	m.lathe(Vector3(0, -0.5, 0), PackedVector2Array([Vector2(0.17, 0), Vector2(0.16, 0.1), Vector2(0.13, 0.45), Vector2(0.001, 0.5)]), 12, "metal")
	m.col = Color(1.0, 0.82, 0.55) if lit else Color(0.2, 0.2, 0.2)
	m.lathe(Vector3(0, -0.495, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(0.155, 0)]), 12, "lamp" if lit else "pane")
	m.frame = keep


# Flats, thrones, a paper moon and a dragon that needed two people. Narrow and deep: everything leans.
static func scene_dock(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for x: float in [6.0, 18.0, 30.0, 41.0]:
		P.pendant(c, x, 2.8, 0.6, Color(0.24, 0.25, 0.24), WARM, 2.0, 8.0, 0.24)
	for i in 9:
		c.on("n" if i % 3 else "s", 3.0 + i * 3.9)
		if i in [5, 6]:
			continue
		m.frame = m.frame * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0, 0.5))
		if i % 2 == 0:
			_house_flat(c, Vector3.ZERO, (i / 2) % 4)
		else:
			_tree_flat(c, i)
	c.at(12.0, 1.6, 0.5)  # throne
	m.col = Color(0.60, 0.46, 0.18)
	m.box(Vector3(-0.45, 0, -0.4), Vector3(0.45, 0.48, 0.4), "wood")
	m.box(Vector3(-0.45, 0.48, -0.4), Vector3(0.45, 1.8, -0.28), "wood")
	m.col = Color(0.46, 0.12, 0.13)
	m.box(Vector3(-0.36, 0.48, -0.28), Vector3(0.36, 0.56, 0.36), "cloth")
	m.box(Vector3(-0.34, 0.65, -0.28), Vector3(0.34, 1.6, -0.24), "cloth")
	c.solid(Vector3(-0.45, 0, -0.4), Vector3(0.45, 1.5, 0.4))
	c.at(25.6, 2.0, 0.3)  # the dragon: a head on a barrel, hoops and cloth behind
	var green := Color(0.24, 0.40, 0.22)
	for i in 9:
		m.col = green * (1.0 - 0.04 * i)
		var x := i * 0.62
		var y := 0.75 + 0.22 * sin(i * 0.9)
		m.ring(Vector3(x, y, 0), 0.52 - i * 0.035, 0.02, "wood_s", 16, Basis(Vector3.BACK, PI * 0.5), 4)
		if i < 8:
			var y2 := 0.75 + 0.22 * sin((i + 1) * 0.9)
			for q in 6:
				var a := PI * q / 6.0
				var a2 := PI * (q + 1) / 6.0
				var r := 0.52 - i * 0.035
				var r2 := r - 0.035
				m.quad(Vector3(x, y + sin(a) * r, cos(a) * r), Vector3(x + 0.62, y2 + sin(a) * r2, cos(a) * r2), Vector3(x + 0.62, y2 + sin(a2) * r2, cos(a2) * r2), Vector3(x, y + sin(a2) * r, cos(a2) * r), "cloth")
	m.col = green * 1.15
	m.box(Vector3(-1.15, 0.7, -0.32), Vector3(-0.1, 1.25, 0.32), "card")
	m.tbox(Vector3(-0.75, 0.58, 0), Vector3(0.8, 0.12, 0.5), "card", 0.0, 0.0, 0.2)
	m.col = Color(0.78, 0.74, 0.60)
	for i in 5:
		for s: float in [-0.24, 0.24]:
			m.lathe(Vector3(-1.05 + i * 0.16, 0.56, s), PackedVector2Array([Vector2(0.04, 0.14), Vector2(0.001, 0)]), 4, "card", 0.0, TAU, true)
	m.col = Color(1.0, 0.74, 0.2)
	for s: float in [-0.33, 0.33]:
		m.tbox(Vector3(-0.6, 1.12, s), Vector3(0.16, 0.12, 0.03), "glow")
	c.solid(Vector3(-1.1, 0, -0.5), Vector3(5.0, 1.2, 0.5))
	c.on("n", 38.4)  # paint shelf
	P.bookcase(c, 3.0, 1.8, 0.4, 0.0, Color(0.42, 0.30, 0.19))
	for i in 24:
		m.col = Color.from_hsv(c.rng.randf(), 0.5, 0.45)
		m.cyl(Vector3(-1.3 + (i % 8) * 0.37, 0.112 + (i / 8) * 0.34, 0.2), 0.10, 0.2, "metal", 10)
	H.barricade(c, 34.0, 5.0, 0.1, 2.0)
	P.litter(c, 14)


static func _tree_flat(c: RefCounted, i: int) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.34, 0.23, 0.14)
	m.box(Vector3(-0.22, 0, 0.0), Vector3(0.22, 1.9, 0.03), "wood")
	var B1 := Basis(Vector3.RIGHT, PI * 0.5)
	var keep := m.frame
	for q: Array in [[0.0, 2.6, 1.05], [-0.7, 2.1, 0.7], [0.75, 2.2, 0.72], [0.1, 3.0, 0.6]]:
		m.frame = keep * Transform3D(B1, Vector3(q[0], q[1], 0.03 + 0.01 * q[2]))
		m.col = [Color(0.28, 0.40, 0.22), Color(0.56, 0.36, 0.14)][i % 2 if i < 5 else 1] * c.rf(0.8, 1.1)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(q[2], 0), Vector2(0.001, 0.02)]), 11, "wood_s")
	m.frame = keep


# Iron that is still used every day: racks, benches, a tyre, and house rules written by a linebacker.
static func weights(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	P.panels(c, 4, 3, TUBE, 1.35, 0.35)
	var iron := Color(0.12, 0.12, 0.13)
	for i in 4:  # bench press row
		c.at(4.0 + i * 4.2, 13.2, c.rf(-0.05, 0.05))
		m.col = Color(0.44, 0.12, 0.11)
		m.box(Vector3(-0.15, 0.38, -0.7), Vector3(0.15, 0.48, 0.65), "leather")
		m.col = Color(0.32, 0.33, 0.33)
		m.box(Vector3(-0.06, 0, 0.45), Vector3(0.06, 0.38, 0.55), "metal")
		m.box(Vector3(-0.3, 0, 0.5), Vector3(0.3, 0.05, 0.58), "metal")
		for s: float in [-0.55, 0.55]:
			m.box(Vector3(s - 0.04, 0, -0.75), Vector3(s + 0.04, 1.15, -0.67), "metal")
			m.box(Vector3(s - 0.04, 0, -0.95), Vector3(s + 0.04, 0.05, -0.45), "metal")
		_bar(c, Vector3(0, 1.17, -0.68), [0.24, 0.24, 0.19][i % 3], iron)
		c.solid(Vector3(-0.6, 0, -0.8), Vector3(0.6, 1.2, 0.65))
	for i in 3:  # squat racks on platforms
		c.at(5.0 + i * 6.4, 5.2)
		m.col = Color(0.44, 0.33, 0.21)
		m.box(Vector3(-1.5, 0, -1.3), Vector3(1.5, 0.05, 1.3), "strip")
		m.col = Color(0.62, 0.48, 0.16) if i == 1 else Color(0.17, 0.26, 0.48)
		for x: float in [-0.62, 0.62]:
			for z: float in [-0.9, 0.3]:
				m.box(Vector3(x - 0.04, 0.05, z - 0.04), Vector3(x + 0.04, 2.35, z + 0.04), "metal")
			m.box(Vector3(x - 0.03, 2.28, -0.9), Vector3(x + 0.03, 2.35, 0.3), "metal")
		m.box(Vector3(-0.62, 2.28, 0.27), Vector3(0.62, 2.34, 0.33), "metal")
		_bar(c, Vector3(0, 1.42 if i != 2 else 0.29, 0.38), 0.24, iron)
		c.solid(Vector3(-0.66, 0, -0.95), Vector3(0.66, 2.3, 0.35))
	for u: float in [3.0, 15.6]:  # dumbbell racks on the hall wall
		if not c.bare("e", u - 1.6, u + 1.6):
			continue
		c.on("e", u)
		P.claim(c, "e", u, 3.4)
		m.col = Color(0.30, 0.31, 0.31)
		for y in 3:
			m.tbox(Vector3(0, 0.3 + y * 0.38, 0.42 - y * 0.13), Vector3(3.0, 0.05, 0.32), "metal", 0.0, 0.3)
			for j in 8:
				m.col = iron
				var r := 0.05 + 0.008 * j
				for s: float in [-0.12, 0.12]:
					var k := m.frame
					m.frame = k * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-1.32 + j * 0.37 + s + 0.04, 0.38 + y * 0.38, 0.42 - y * 0.13))
					m.cyl(Vector3.ZERO, r, 0.08, "rubber", 8)
					m.frame = k
				m.col = Color(0.5, 0.5, 0.48)
				P.rod(c, Vector3(-1.32 + j * 0.37 - 0.1, 0.38 + y * 0.38, 0.42 - y * 0.13), Vector3(-1.32 + j * 0.37 + 0.1, 0.38 + y * 0.38, 0.42 - y * 0.13), 0.016)
			m.col = Color(0.30, 0.31, 0.31)
		for x: float in [-1.5, 1.45]:
			m.box(Vector3(x, 0, 0.05), Vector3(x + 0.05, 1.25, 0.12), "metal")
			m.box(Vector3(x, 0, 0.05), Vector3(x + 0.05, 0.05, 0.6), "metal")
		c.solid(Vector3(-1.5, 0, 0), Vector3(1.5, 1.2, 0.55))
	c.at(21.6, 9.0, 0.4)  # the tyre
	m.col = Color(0.09, 0.09, 0.09)
	m.ring(Vector3(0, 0.24, 0), 0.62, 0.24, "rubber", 22, Basis(), 9)
	c.solid(Vector3(-0.8, 0, -0.8), Vector3(0.8, 0.45, 0.8))
	c.at(1.4, 8.6, 0.0)
	c.model("pp_punching_bag_b")
	c.at(1.6, 5.6, PI * 0.5)
	c.model("pp_treadmill")
	c.on("w", 9.8, 0.55)  # mirrors, two of them hit
	for i in 4:
		m.col = Color(0.36, 0.40, 0.41)
		m.quad(Vector3(-5.6 + i * 2.2, 0, 0.02), Vector3(-3.5 + i * 2.2, 0, 0.02), Vector3(-3.5 + i * 2.2, 1.9, 0.02), Vector3(-5.6 + i * 2.2, 1.9, 0.02), "mirror")
	c.on("n", 12.0, 2.55)
	P.text(c, "RULE 1: PUT IT BACK.  RULE 2: OR WE PUT YOU BACK.", "anton", 0.34, Color(0.66, 0.51, 0.19), 0.004, "paint")
	P.posters(c, [30, 11, 0], 0.6, 1.9)
	P.litter(c, 8)


static func _bar(c: RefCounted, p: Vector3, r: float, col: Color) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.52, 0.52, 0.50)
	P.rod(c, p + Vector3(-1.05, 0, 0), p + Vector3(1.05, 0, 0), 0.014, "steel", 6)
	for s: float in [-1.0, 1.0]:
		for j in 2:
			var keep := m.frame
			m.frame = keep * Transform3D(Basis(Vector3.BACK, PI * 0.5), p + Vector3(s * (0.80 + j * 0.06) + 0.025, 0, 0))
			m.col = col if j == 0 else Color(0.18, 0.28, 0.50)
			m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.02, 0), Vector2(r - j * 0.04, 0.0), Vector2(r - j * 0.04, 0.05), Vector2(0.02, 0.05)]), 18, "rubber")
			m.frame = keep


# Saws, a lathe, a half-built coffin rack marked "canoe", and a truck on blocks at the roll door.
static func shop(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	for x: float in [5.0, 15.0]:
		for z: float in [4.5, 14.5]:
			P.pendant(c, x, z, 0.7, Color(0.22, 0.34, 0.28), TUBE if x < 10.0 else WARM, 2.6, 10.0, 0.4)
	var grn := Color(0.28, 0.40, 0.33)
	c.at(6.0, 6.0, 0.1)  # table saw
	m.col = grn
	m.box(Vector3(-0.45, 0, -0.4), Vector3(0.45, 0.8, 0.4), "metal")
	m.col = Color(0.46, 0.47, 0.46)
	m.box(Vector3(-0.9, 0.8, -0.55), Vector3(0.9, 0.86, 0.55), "steel")
	m.box(Vector3(0.35, 0.86, -0.55), Vector3(0.41, 0.95, 0.55), "steel")
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.88, 0))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.14, 0), Vector2(0.001, 0.001)]), 24, "steel")
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, -0.001), Vector2(0.14, -0.001)]), 24, "steel")
	m.frame = keep
	c.solid(Vector3(-0.9, 0, -0.55), Vector3(0.9, 0.86, 0.55))
	c.at(10.2, 5.4, -0.2)  # drill press
	_drill(c, grn)
	c.at(13.0, 5.6, 0.0)  # lathe
	m.col = grn
	m.box(Vector3(-1.0, 0, -0.25), Vector3(-0.7, 0.8, 0.25), "metal")
	m.box(Vector3(0.7, 0, -0.25), Vector3(1.0, 0.8, 0.25), "metal")
	m.col = Color(0.46, 0.47, 0.46)
	m.box(Vector3(-1.1, 0.8, -0.2), Vector3(1.1, 0.9, 0.2), "steel")
	m.col = grn
	m.box(Vector3(-1.1, 0.9, -0.18), Vector3(-0.65, 1.3, 0.18), "metal")
	m.box(Vector3(0.75, 0.9, -0.12), Vector3(1.0, 1.2, 0.12), "metal")
	m.col = Color(0.62, 0.46, 0.28)
	var k2 := m.frame
	m.frame = k2 * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.75, 1.1, 0))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.05, 0), Vector2(0.05, 0.25), Vector2(0.03, 0.35), Vector2(0.06, 0.5), Vector2(0.06, 0.7), Vector2(0.04, 0.85), Vector2(0.05, 1.4)]), 12, "wood_s")
	m.frame = k2
	c.solid(Vector3(-1.1, 0, -0.25), Vector3(1.1, 1.2, 0.25))
	for i in 3:  # benches with vices
		c.at(4.4 + i * 4.6, 11.0, c.rf(-0.06, 0.06))
		m.col = Color(0.50, 0.36, 0.22)
		m.box(Vector3(-1.1, 0.78, -0.55), Vector3(1.1, 0.88, 0.55), "wood")
		m.box(Vector3(-1.0, 0.2, -0.45), Vector3(1.0, 0.24, 0.45), "wood")
		for x: float in [-1.0, 0.9]:
			for z: float in [-0.5, 0.4]:
				m.box(Vector3(x, 0, z), Vector3(x + 0.1, 0.78, z + 0.1), "wood", false)
		m.col = Color(0.30, 0.36, 0.40)
		m.box(Vector3(0.75, 0.88, 0.35), Vector3(1.0, 1.02, 0.62), "metal")
		P.rod(c, Vector3(0.87, 0.94, 0.62), Vector3(0.87, 0.94, 0.8), 0.018)
		for j in 5:
			m.col = Color(0.64, 0.48, 0.29) * c.rf(0.8, 1.1)
			m.tbox(Vector3(c.rf(-0.9, 0.5), 0.9 + j * 0.012, c.rf(-0.3, 0.3)), Vector3(c.rf(0.2, 0.7), 0.03, 0.09), "wood", c.rf(0, 3))
		c.solid(Vector3(-1.1, 0, -0.55), Vector3(1.1, 0.88, 0.55))
	c.at(15.6, 14.8, 0.35)  # the "canoe"
	m.col = Color(0.62, 0.47, 0.29)
	for s: float in [-1.0, 1.0]:
		m.tbox(Vector3(0, 0.75, s * 0.33), Vector3(2.0, 0.42, 0.03), "wood")
		m.tbox(Vector3(s * 0.98, 0.75, 0), Vector3(0.03, 0.42, 0.62), "wood")
		P.table(c, 0.1, 0.8, 0.54, P.WOOD, P.WOOD, false)
	m.box(Vector3(-0.98, 0.54, -0.32), Vector3(0.98, 0.57, 0.32), "wood")
	m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.68, 0.35))
	P.text(c, "CANOE", "stencil", 0.2, Color(0.12, 0.11, 0.10), 0.003, "dark")
	c.at(15.6, 14.8, 0.35)
	c.solid(Vector3(-1, 0, -0.35), Vector3(1, 0.95, 0.35))
	c.on("n", 6.0)
	tools(c, 5.0, 1.25)
	P.counter(c, 5.4, 0.92, 0.65, Color(0.46, 0.34, 0.21), Color(0.42, 0.31, 0.20), "wood")
	P.claim(c, "n", 6.0, 5.6)
	P.board(c, "n", 14.0, 13, 4.2)
	c.on("w", 3.4)  # lumber rack
	m.col = Color(0.34, 0.35, 0.35)
	for u: float in [-1.6, 0.0, 1.6]:
		m.box(Vector3(u - 0.04, 0, 0.0), Vector3(u + 0.04, 2.6, 0.08), "metal")
		for y in 4:
			m.box(Vector3(u - 0.03, 0.4 + y * 0.6, 0.08), Vector3(u + 0.03, 0.45 + y * 0.6, 0.7), "metal")
	for i in 26:
		m.col = Color(0.62, 0.47, 0.29) * c.rf(0.75, 1.15)
		m.tbox(Vector3(c.rf(-0.3, 0.3), 0.48 + (i % 4) * 0.6 + 0.045 * (i / 4 % 3), 0.18 + 0.12 * (i % 5)), Vector3(c.rf(3.0, 4.2), 0.04, 0.1), "wood")
	c.solid(Vector3(-1.8, 0, 0), Vector3(1.8, 2.4, 0.75))
	P.claim(c, "w", 3.4, 4.6)
	c.on("w", 13.5)  # the roll door
	m.col = Color(0.50, 0.52, 0.48)
	for i in 12:
		m.tbox(Vector3(0, 0.12 + i * 0.25, 0.06), Vector3(4.6, 0.235, 0.04), "metal", 0.0, 0.08)
	m.col = Color(0.24, 0.25, 0.25)
	m.box(Vector3(-2.5, 0, 0), Vector3(-2.3, 3.15, 0.14), "metal")
	m.box(Vector3(2.3, 0, 0), Vector3(2.5, 3.15, 0.14), "metal")
	m.box(Vector3(-2.5, 3.05, 0), Vector3(2.5, 3.4, 0.4), "metal")
	P.claim(c, "w", 13.5, 5.4)
	for i in 40:  # shavings
		c.at(c.rf(2, 19), c.rf(3, 18), c.rf(0, 6), 0.004)
		m.col = Color(0.66, 0.51, 0.32)
		m.tbox(Vector3.ZERO, Vector3(c.rf(0.05, 0.3), 0.008, 0.04), "card")
	P.posters(c, [6, 3, 36], 0.55)


static func _drill(c: RefCounted, grn: Color) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.30, 0.31, 0.31)
	m.box(Vector3(-0.25, 0, -0.35), Vector3(0.25, 0.08, 0.35), "metal")
	m.col = Color(0.48, 0.48, 0.46)
	P.rod(c, Vector3(0, 0.08, -0.2), Vector3(0, 1.75, -0.2), 0.04, "steel", 9)
	m.box(Vector3(-0.2, 0.85, -0.15), Vector3(0.2, 0.89, 0.25), "steel")
	m.col = grn
	m.box(Vector3(-0.14, 1.4, -0.35), Vector3(0.14, 1.75, 0.28), "metal")
	m.col = Color(0.48, 0.48, 0.46)
	m.cyl(Vector3(0, 1.22, 0.12), 0.03, 0.2, "steel", 8)
	P.rod(c, Vector3(0, 1.05, 0.12), Vector3(0, 1.22, 0.12), 0.008)
	for i in 3:
		P.rod(c, Vector3(0.16, 1.55, 0.1), Vector3(0.16, 1.55 + cos(i * 2.1) * 0.22, 0.1 + sin(i * 2.1) * 0.22), 0.009)
	c.solid(Vector3(-0.25, 0, -0.35), Vector3(0.25, 1.75, 0.35))
