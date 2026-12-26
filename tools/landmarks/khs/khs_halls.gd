# KhsHalls - D-218 the corridors and stairwells: lockers in the class colours, notice boards, trophy cases, drinking fountains, lamps, banners, and one small
# story per stretch. Doorways stay free (KhsCtx.bare / clear). Depends on: KhsCtx, KhsProps, KhsStairs.
extends RefCounted

const P := preload("res://tools/landmarks/khs/khs_props.gd")
const Stairs := preload("res://tools/landmarks/khs/khs_stairs.gd")
const LOCK := {"hall_a0": Color(0.52, 0.20, 0.16), "hall_a1": Color(0.20, 0.33, 0.52), "hall_a2": Color(0.21, 0.40, 0.33), "hall_a3": Color(0.62, 0.46, 0.17), "hall_a4": Color(0.52, 0.24, 0.16),
	"hall_a5": Color(0.26, 0.29, 0.46), "hall_c0": Color(0.28, 0.41, 0.50), "hall_c2": Color(0.46, 0.18, 0.22), "hall_c3": Color(0.17, 0.26, 0.50), "hall_c4": Color(0.62, 0.47, 0.15),
	"up_a2": Color(0.42, 0.29, 0.42), "up_a3": Color(0.58, 0.36, 0.22), "up_a4": Color(0.28, 0.42, 0.29), "up_a5": Color(0.50, 0.46, 0.37)}


static func build(c: RefCounted) -> void:
	if c.room.kind == "stair":
		_stair(c)
		return
	var long: bool = c.w > c.l
	var n := maxi(2, int(maxf(c.w, c.l) / 5.2))
	for i in n:
		var u: float = maxf(c.w, c.l) * (i + 0.5) / n
		var s := 0 if i % 3 == 0 or c.chance(0.55) else (2 if c.chance(0.35) else 1)
		P.troffer(c, u if long else c.w * 0.5, c.l * 0.5 if long else u, long, s, Color(1.0, 0.92, 0.76) if i % 4 else Color(0.86, 0.94, 0.88), 1.5 if i % 3 == 0 else 0.0, 10.0)
	_special(c)
	if LOCK.has(c.id):
		for side: String in (["n", "s"] if long else ["e", "w"]):
			_run(c, side, LOCK[c.id])
	P.posters(c, _cells(c), 0.5, 2.25 if LOCK.has(c.id) else 1.7)
	P.litter(c, int(maxf(c.w, c.l) * 0.7))


static func _cells(c: RefCounted) -> Array:
	var out := []
	for i in 7:
		out.append((c.rng.randi_range(0, 39)))
	return out


# Lockers wherever the wall is free, in runs with gaps.
static func _run(c: RefCounted, side: String, color: Color) -> void:
	var L: float = c.wall_len(side)
	var u := 0.35
	while u < L - 1.2:
		var n: int = c.rng.randi_range(7, 13)
		while n >= 4 and not (c.bare(side, u, u + n * 0.38, 0.0, 1.9) and not _taken(c, side, u, u + n * 0.38)):
			n -= 1
		if n < 4:
			u += 0.3
			continue
		c.on(side, u, 0.0)
		P.lockers(c, n, color)
		u += n * 0.38 + (0.0 if c.chance(0.5) else c.rf(0.4, 1.6))


static func _taken(c: RefCounted, side: String, a: float, b: float) -> bool:
	for q: Array in c.room.get("_used", []):
		if q[0] == side and q[1] + q[2] * 0.5 > a and q[1] - q[2] * 0.5 < b:
			return true
	return false


static func fountain(c: RefCounted, side: String, u: float) -> void:
	P.claim(c, side, u, 1.5)
	c.on(side, u)
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.55, 0.62, 0.62)
	m.quad(Vector3(-0.7, 0, 0.012), Vector3(0.7, 0, 0.012), Vector3(0.7, 1.7, 0.012), Vector3(-0.7, 1.7, 0.012), "tile")
	for s: float in [-0.33, 0.33]:
		m.col = Color(0.50, 0.51, 0.50)
		var h := 0.92 if s < 0.0 else 0.78
		m.box(Vector3(s - 0.21, h - 0.38, 0), Vector3(s + 0.21, h, 0.36), "steel")
		m.col = Color(0.16, 0.16, 0.15)
		m.quad(Vector3(s - 0.17, h + 0.004, 0.32), Vector3(s + 0.17, h + 0.004, 0.32), Vector3(s + 0.17, h + 0.004, 0.06), Vector3(s - 0.17, h + 0.004, 0.06), "steel")
		m.col = Color(0.66, 0.65, 0.60)
		P.pipe(c, [Vector3(s - 0.1, h, 0.08), Vector3(s - 0.1, h + 0.07, 0.1), Vector3(s - 0.05, h + 0.09, 0.14)], 0.014)
	c.solid(Vector3(-0.55, 0.4, 0), Vector3(0.55, 0.95, 0.36))
	c.on(side, u + 0.0, 1.48)
	P.poster(c, 21, 0.26)


# Glazed case with cups, balls and a jersey, lit from inside.
static func trophy_case(c: RefCounted, side: String, u: float, w := 3.2, lit := true) -> void:
	P.claim(c, side, u, w + 0.3)
	c.on(side, u)
	var m: CasinoRoomMesh = c.m
	var h := 2.2
	var d := 0.42
	m.col = Color(0.40, 0.26, 0.15)
	m.box(Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0.55, d), "wood")
	m.box(Vector3(-w * 0.5 - 0.04, h, 0), Vector3(w * 0.5 + 0.04, h + 0.14, d + 0.05), "wood")
	for x: float in [-w * 0.5, 0.0 - 0.025, w * 0.5 - 0.05]:
		m.box(Vector3(x, 0.55, d - 0.05), Vector3(x + 0.05, h, d), "wood", false)
	for x: float in [-w * 0.5, w * 0.5 - 0.03]:
		m.box(Vector3(x, 0.55, 0), Vector3(x + 0.03, h, d - 0.05), "wood", false)
	m.col = Color(0.20, 0.28, 0.46)
	m.quad(Vector3(-w * 0.5, 0.55, 0.01), Vector3(w * 0.5, 0.55, 0.01), Vector3(w * 0.5, h, 0.01), Vector3(-w * 0.5, h, 0.01), "cloth")
	for y: float in [0.56, 1.10, 1.62]:
		m.col = Color(0.44, 0.29, 0.17)
		m.box(Vector3(-w * 0.5 + 0.03, y - 0.02, 0.02), Vector3(w * 0.5 - 0.03, y, d - 0.08), "wood")
		var x := -w * 0.5 + 0.2
		while x < w * 0.5 - 0.15:
			if not c.chance(0.2):
				var s: float = c.rf(0.6, 1.0)
				m.col = c.pick([Color(0.75, 0.58, 0.22), Color(0.66, 0.64, 0.58), Color(0.58, 0.36, 0.18)])
				if c.chance(0.2):
					m.col = Color(0.52, 0.27, 0.13)
					m.lathe(Vector3(x, y, 0.2), PackedVector2Array([Vector2(0.03, 0), Vector2(0.10, 0.04), Vector2(0.12, 0.12), Vector2(0.10, 0.20), Vector2(0.001, 0.24)]), 10, "leather")
				else:
					trophy(c, Vector3(x, y, 0.19), s)
			x += c.rf(0.2, 0.42)
	c.on(side, u, 1.0)
	if lit:
		m.col = Color(1.0, 0.86, 0.6)
		m.quad(Vector3(-w * 0.45, h - 1.03, d - 0.12), Vector3(w * 0.45, h - 1.03, d - 0.12), Vector3(w * 0.45, h - 1.03, 0.1), Vector3(-w * 0.45, h - 1.03, 0.1), "lamp")
		m.quad(Vector3(-w * 0.45, h - 1.035, 0.1), Vector3(w * 0.45, h - 1.035, 0.1), Vector3(w * 0.45, h - 1.035, d - 0.12), Vector3(-w * 0.45, h - 1.035, d - 0.12), "lamp")
		c.light(Vector3(0, 0.7, 0.75), Color(1.0, 0.82, 0.55), 0.9, 3.8)
	for x: float in [-w * 0.25, w * 0.25]:
		if c.chance(0.7):
			m.quad(Vector3(x - w * 0.24, -0.45, d - 0.03), Vector3(x + w * 0.24, -0.45, d - 0.03), Vector3(x + w * 0.24, h - 1.0, d - 0.03), Vector3(x - w * 0.24, h - 1.0, d - 0.03), "glass")
	c.solid(Vector3(-w * 0.5, -1, 0), Vector3(w * 0.5, 1.3, d))


static func trophy(c: RefCounted, p: Vector3, s: float) -> void:
	var m: CasinoRoomMesh = c.m
	var keep := m.col
	m.col = Color(0.14, 0.11, 0.09)
	m.box(p + Vector3(-0.055, 0, -0.055) * s, p + Vector3(0.055, 0.07, 0.055) * s, "stone")
	m.col = keep
	m.lathe(p + Vector3(0, 0.07 * s, 0), PackedVector2Array([Vector2(0.035, 0) * s, Vector2(0.012, 0.03) * s, Vector2(0.012, 0.12) * s, Vector2(0.05, 0.18) * s, Vector2(0.07, 0.30) * s, Vector2(0.06, 0.30) * s, Vector2(0.03, 0.2) * s]), 7, "brass")
	for x: float in [-1.0, 1.0]:
		P.pipe(c, [p + Vector3(x * 0.06, 0.34, 0) * s, p + Vector3(x * 0.11, 0.31, 0) * s, p + Vector3(x * 0.05, 0.25, 0) * s], 0.006 * s, "brass", 3)


static func banner(c: RefCounted, x: float, z: float, yaw: float, w: float, h: float, color: Color, cell := -1) -> void:  # cloth hanging from the ceiling
	c.at(x, z, yaw, c.ceil_y - h - 0.05)
	P.drape(c, w, h, color, 0.9, 0.03)
	c.m.col = Color(0.4, 0.3, 0.2)
	P.rod(c, Vector3(-w * 0.55, h, 0), Vector3(w * 0.55, h, 0), 0.015, "wood_s")
	if cell >= 0:
		c.m.frame = c.m.frame * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0.04))
		P.poster(c, cell, minf(w * 0.8, h * 0.68))


static func bench(c: RefCounted, w := 1.8) -> void:
	c.m.col = Color(0.50, 0.34, 0.20)
	for i in 3:
		c.m.box(Vector3(-w * 0.5, 0.42, -0.2 + i * 0.14), Vector3(w * 0.5, 0.46, -0.08 + i * 0.14), "wood")
	c.m.col = Color(0.25, 0.26, 0.27)
	for s: float in [-1.0, 1.0]:
		c.m.box(Vector3(s * w * 0.4 - 0.03, 0, -0.18), Vector3(s * w * 0.4 + 0.03, 0.42, 0.18), "metal")
	c.solid(Vector3(-w * 0.5, 0, -0.2), Vector3(w * 0.5, 0.46, 0.22))


static func wet_sign(c: RefCounted) -> void:
	for s: float in [-1.0, 1.0]:
		c.m.col = Color(0.80, 0.62, 0.10)
		c.m.tbox(Vector3(0, 0.3, s * 0.09), Vector3(0.28, 0.62, 0.012), "plastic", 0.0, s * -0.26)
	var keep: Transform3D = c.m.frame
	c.m.frame = keep * Transform3D(Basis(Vector3.RIGHT, -0.26), Vector3(0, 0.36, 0.09))
	P.poster(c, 6, 0.2)
	c.m.frame = keep


# Desks piled across part of a hall; the way past stays free on one side.
static func barricade(c: RefCounted, x: float, z: float, yaw: float, w := 2.2) -> void:
	for i in 5:
		c.at(x, z, yaw + c.rf(-0.3, 0.3))
		c.m.frame = c.m.frame * Transform3D(Basis.from_euler(Vector3(c.rf(-0.4, 0.4), 0, c.rf(-0.5, 0.5) + (PI if i == 3 else 0.0))), Vector3((i % 3 - 1) * w * 0.33, (0.02 if i < 3 else 0.75) + (0.75 if i == 3 else 0.0), c.rf(-0.15, 0.15)))
		P.desk(c, P.WOOD * c.rf(0.8, 1.1), false)
	c.at(x, z, yaw)
	c.solid(Vector3(-w * 0.5, 0, -0.45), Vector3(w * 0.5, 1.35, 0.45))
	for i in 3:
		c.m.col = Color(0.6, 0.48, 0.33) * c.rf(0.8, 1.1)
		c.m.tbox(Vector3(c.rf(-0.4, 0.4), 0.5 + i * 0.35, 0.42), Vector3(w * 1.05, 0.16, 0.035), "wood", 0.0, 0.0, c.rf(-0.3, 0.3))


# --- one thing each stretch is remembered for ------------------------------------------------------

static func _special(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	match c.id:
		"hall_a0":  # music end: a tuba that rolled out of the band room
			P.notices(c, "n", 22.0, 3.0)
			P.clock(c, "s", 6.0)
			c.at(3.5, 1.3, 0.7)
			P.bones(c, Color(0.45, 0.16, 0.14))
			fountain(c, "s", 29.5)
		"hall_a1":
			trophy_case(c, "s", 7.0, 3.4)
			P.notices(c, "n", 26.0, 2.6)
			c.at(18.0, 0.8, 0.1)
			bench(c)
			banner(c, 12.0, 2.35, PI * 0.5, 3.0, 0.9, Color(0.16, 0.25, 0.48), 0)
			P.clock(c, "n", 20.5)
		"hall_a2":  # Hunter's checkpoint: the line where hall passes were checked
			P.claim(c, "s", c.w - 7.0, 2.0)
			c.at(7.0, 4.1, PI)
			P.table(c, 1.6, 0.6)
			P.sheet(c, Vector3(-0.3, 0.752, 0), 16, 0.22, 0.2)
			P.sheet(c, Vector3(0.1, 0.752, 0.05), 28, 0.22, -0.3)
			P.box_card(c, Vector3(0.55, 0.752, 0), Vector3(0.3, 0.22, 0.24))
			for x: float in [5.5, 12.6]:
				c.at(x, 2.35)
				m.col = Color(0.22, 0.22, 0.23)
				for z: float in [-2.0, -0.95, 0.95, 2.0]:
					m.cyl(Vector3(0, 0, z), 0.16, 0.03, "metal", 12)
					P.rod(c, Vector3(0, 0, z), Vector3(0, 0.98, z), 0.02, "steel", 7)
				m.col = Color(0.48, 0.12, 0.10)
				for s: float in [-1.0, 1.0]:
					m.tube(m.swag(Vector3(0, 0.92, s * 0.95), Vector3(0, 0.92, s * 2.0), 0.16, 8), 0.022, "cloth", 6)
			fountain(c, "s", 16.8)
			P.clock(c, "n", 19.0)
			P.notices(c, "n", 12.3, 1.7, 1.2, [16, 28, 17, 18, 39, 7])
		"hall_a3":  # the survivors' last stand
			barricade(c, 12.5, 1.25, PI * 0.5, 2.3)
			c.at(14.2, 0.9, -1.4)
			P.bones(c, Color(0.34, 0.38, 0.24))
			P.clock(c, "s", 9.0, 2.55, 11.3)
			c.on("n", 24.4, 1.6)
			P.poster(c, 43, 0.4, 0.1)
		"hall_a4":
			trophy_case(c, "n", 11.5, 2.4, false)
			P.notices(c, "s", 14.0, 2.4)
			c.at(21.5, 3.4, 0.6)
			wet_sign(c)
			banner(c, 14.0, 2.35, PI * 0.5, 3.0, 0.9, Color(0.50, 0.20, 0.13), 30)
		"hall_a5":
			fountain(c, "s", 18.3)
			P.clock(c, "n", 7.0)
			P.claim(c, "s", c.w - 12.4, 1.8)
			c.at(12.0, 4.2, PI)
			P.box_card(c, Vector3.ZERO, Vector3(0.6, 0.45, 0.45), 0.2)
			P.box_card(c, Vector3(0.1, 0.46, 0.02), Vector3(0.45, 0.35, 0.4), -0.3)
			P.box_card(c, Vector3(-0.75, 0, 0.1), Vector3(0.5, 0.5, 0.5), 0.5)
			c.solid(Vector3(-1, 0, -0.3), Vector3(0.4, 0.8, 0.3))
		"hall_c0":  # the food queue
			c.at(0.62, 5.0, PI * 0.5)
			c.model("pp_vending")
			c.light(Vector3(0, 1.2, 0.9), Color(0.6, 0.8, 1.0), 0.6, 3.5)
			c.at(0.62, 6.6, PI * 0.5)
			c.model("pp_vending_b")
			P.claim(c, "w", c.l - 5.8, 3.4)
			P.notices(c, "w", 12.0, 2.6, 1.2, [13, 37, 27, 21, 13])
			P.clock(c, "w", 3.0)
			fountain(c, "w", 24.0)
		"hall_c1":  # beside the lobby
			trophy_case(c, "w", 12.4, 4.4)
			trophy_case(c, "w", 27.6, 3.0)
		"hall_c2":
			P.notices(c, "w", 24.0, 2.8, 1.2, [12, 12, 38, 15, 8])
			for u: float in [4.3, 9.3]:  # show posters in lit frames by the auditorium doors
				P.claim(c, "e", 0.0, 0.1)
				c.on("w", c.l - 15.0 + u - 6.3, 1.7)
				m.col = Color(0.62, 0.46, 0.18)
				m.box(Vector3(-0.42, -0.55, 0), Vector3(0.42, 0.55, 0.05), "brass")
				m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05))
				P.poster(c, 12, 0.72)
				P.claim(c, "w", c.l - 15.0 + u - 6.3, 1.0)
			fountain(c, "e", 12.5)
			c.at(4.0, 44.5, -1.2)
			wet_sign(c)
		"hall_c3":  # to the gym: footprints of a dragged line, Hunter's signs
			P.notices(c, "w", 9.0, 3.0, 1.2, [11, 30, 17, 18, 0])
			trophy_case(c, "w", 28.0, 3.6)
			c.on("w", 17.0, 2.0)
			P.text(c, "THIS WAY  >", "marker", 0.42, Color(0.52, 0.08, 0.06), 0.004, "dark", 0.04)
			P.claim(c, "w", 17.0, 2.6)
		"hall_c4":
			P.notices(c, "w", 34.5, 2.4, 1.2, [11, 30, 0, 6])
			c.on("w", 26.0, 1.95)
			P.text(c, "QUIET. HE COUNTS.", "marker", 0.30, Color(0.80, 0.78, 0.70), 0.004, "dark", -0.03)
			P.claim(c, "w", 26.0, 3.4)
			c.at(4.2, 30.0, -PI * 0.5)
			bench(c, 2.2)
			P.clock(c, "e", 10.0, 2.55, 3.0)
		"hall_c5":
			P.notices(c, "e", 24.6, 1.6)
		"voc_hall":
			P.notices(c, "n", 26.0, 3.0, 1.2, [32, 34, 36, 40, 45])
			c.at(12.0, 5.2, PI)
			P.cupboard(c, 1.2, 1.9, 0.45, Color(0.50, 0.40, 0.14))
			for i in 5:
				c.at(30.0 + i * 0.5, 5.3, 0.2)
				m.col = Color(0.62, 0.48, 0.32) * c.rf(0.8, 1.1)
				m.tbox(Vector3(0, 1.1, 0), Vector3(0.2, 2.3, 0.04), "wood", 0.0, 0.13, c.rf(-0.06, 0.06))
			c.solid(Vector3(-2.2, 0, -0.1), Vector3(0.2, 2, 0.3))
		"up_a0", "up_a1":  # the bridge over the hub: windows, benches, dead plants
			for x: float in [6.0, 13.0, 20.0]:
				if x < c.w - 2.0:
					c.at(x, 0.55 if int(x) % 2 else c.l - 0.55, 0.0 if int(x) % 2 else PI)
					bench(c, 2.2)
					c.at(x + 1.8, 0.45 if int(x) % 2 else c.l - 0.45)
					planter(c, 0.24, c.chance(0.4))
			P.radiators(c, "n")
			P.radiators(c, "s")
		"up_a2":
			P.notices(c, "s", 9.8, 2.4, 1.2, [17, 18, 28, 41, 46])
			P.clock(c, "n", 16.0)
			banner(c, 20.0, 2.35, PI * 0.5, 3.0, 0.9, Color(0.36, 0.20, 0.40), 15)
		"up_a3":
			fountain(c, "s", 26.0)
			P.notices(c, "n", 14.0, 2.2)
			c.at(8.0, 3.7, 2.6)
			P.bones(c, Color(0.52, 0.40, 0.16))
		"up_a4":
			barricade(c, 15.0, 3.45, PI * 0.5, 2.2)
			P.notices(c, "s", 9.0, 2.2)
			P.clock(c, "s", 19.0, 2.55, 9.4)
		"up_a5":
			trophy_case(c, "n", 7.0, 2.8, false)
			c.at(23.3, 2.35, -PI * 0.5)
			P.table(c, 1.4, 0.6)
			P.screen(c, Vector3(0, 0.75, 0), 0.2)
		"up_c1":  # the gallery over the lobby: the school's mural behind the stairs
			mural(c, "w", c.l - 15.0 - 0.0)
			c.at(0.55, 4.0, PI * 0.5)
			bench(c, 2.2)
			c.at(0.55, 27.5, PI * 0.5)
			bench(c, 2.2)
		"up_c0":
			for z: float in [10.0, 22.0, 34.0, 44.0]:
				c.at(0.55, z, PI * 0.5)
				bench(c, 2.0)
				c.at(0.45, z + 1.7)
				planter(c, 0.24, z > 30.0)
		"up_c2":
			P.notices(c, "w", 14.0, 2.8, 1.2, [38, 12, 10, 35])
			P.notices(c, "w", 28.0, 2.4)
			c.at(0.6, 33.0, PI * 0.5)
			P.table(c, 1.5, 0.6)
			P.box_card(c, Vector3(0.2, 0.75, 0), Vector3(0.4, 0.3, 0.3), 0.3)
		"up_s":
			c.at(0.5, 5.0, PI * 0.5)
			bench(c, 2.4)
			c.on("w", 7.5, 2.4)
			P.text(c, "PLANETARIUM", "oswald", 0.42, Color(0.72, 0.56, 0.24), 0.04, "brass")
			P.claim(c, "w", 7.5, 4.2)
			c.on("w", 7.5, 1.95)
			P.text(c, "THE SKY IS STILL ON", "typewriter", 0.16, Color(0.70, 0.68, 0.60), 0.01)
			c.at(4.2, 3.0)
			planter(c, 0.3, true)


static func planter(c: RefCounted, r: float, alive := false) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.58, 0.31, 0.20)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r * 0.7, 0), Vector2(r * 0.95, 0.42), Vector2(r * 1.05, 0.42), Vector2(r * 1.05, 0.5), Vector2(r * 0.9, 0.5), Vector2(r * 0.88, 0.42)]), 12, "plaster")
	m.col = Color(0.22, 0.17, 0.12)
	m.lathe(Vector3(0, 0.42, 0), PackedVector2Array([Vector2(r * 0.9, 0), Vector2(0.001, 0.02)]), 10, "soil")
	c.solid(Vector3(-r, 0, -r), Vector3(r, 0.5, r))
	leaves(c, Vector3(0, 0.44, 0), 9, 0.75 if alive else 0.55, alive)


# Arching leaves from a point: green or dry.
static func leaves(c: RefCounted, p: Vector3, n: int, h: float, alive: bool) -> void:
	var m: CasinoRoomMesh = c.m
	for i in n:
		var a: float = TAU * i / n + c.rf(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var s: Vector3 = Vector3(-d.z, 0, d.x) * c.rf(0.025, 0.05)
		var H: float = h * c.rf(0.6, 1.0)
		var R: float = H * c.rf(0.35, 0.7)
		m.col = (Color(0.26, 0.38, 0.16) if alive else Color(0.46, 0.35, 0.18)) * c.rf(0.7, 1.15)
		var pts := [p, p + d * R * 0.35 + Vector3.UP * H * 0.65, p + d * R * 0.75 + Vector3.UP * H * 0.9, p + d * R * 1.25 + Vector3.UP * H * (0.75 if alive else 0.45)]
		var ws := [0.5, 1.0, 0.8, 0.05]
		for j in 3:
			var u0: Vector3 = s * ws[j]
			var u1: Vector3 = s * ws[j + 1]
			m.quad(pts[j] - u0, pts[j] + u0, pts[j + 1] + u1, pts[j + 1] - u1, "leaf")
			m.quad(pts[j] + u0, pts[j] - u0, pts[j + 1] - u1, pts[j + 1] + u1, "leaf")


# Sun, prairie and the Bearcats' paw in flat painted shapes, 9 m wide, with the school's name.
static func mural(c: RefCounted, side: String, u: float) -> void:
	P.claim(c, side, u, 9.5)
	c.on(side, u, 0.0)
	var m: CasinoRoomMesh = c.m
	var W := 4.4
	m.col = Color(0.20, 0.30, 0.50)
	m.quad(Vector3(-W, 0.15, 0.006), Vector3(W, 0.15, 0.006), Vector3(W, 3.0, 0.006), Vector3(-W, 3.0, 0.006), "paint")
	for i in 13:  # rays
		var a := PI * (i + 0.5) / 13.0
		m.col = Color(0.78, 0.58, 0.22) if i % 2 else Color(0.70, 0.36, 0.18)
		var r := 2.15
		m.quad(Vector3(0, 0.9, 0.010), Vector3(cos(a - 0.09) * r, 0.9 + sin(a - 0.09) * r * 0.92, 0.010), Vector3(cos(a + 0.09) * r, 0.9 + sin(a + 0.09) * r * 0.92, 0.010), Vector3(0, 0.9, 0.010), "paint")
	for j in 3:  # hills
		m.col = [Color(0.44, 0.44, 0.22), Color(0.56, 0.46, 0.20), Color(0.66, 0.54, 0.26)][j]
		for i in 16:
			var x0 := -W + i * W / 8.0
			var x1 := x0 + W / 8.0
			var f := func(x: float) -> float: return 1.15 - j * 0.28 + 0.16 * sin(x * (1.1 + j * 0.3) + j * 2.0)
			m.quad(Vector3(x0, 0.15, 0.014 + j * 0.004), Vector3(x1, 0.15, 0.014 + j * 0.004), Vector3(x1, f.call(x1), 0.014 + j * 0.004), Vector3(x0, f.call(x0), 0.014 + j * 0.004), "paint")
	m.col = Color(0.12, 0.18, 0.36)
	var B := Basis(Vector3.RIGHT, PI * 0.5)
	var keep := m.frame
	for q: Array in [[0.0, 1.42, 0.40, 0.32], [-0.42, 1.88, 0.15, 0.2], [-0.15, 2.10, 0.15, 0.21], [0.15, 2.10, 0.15, 0.21], [0.42, 1.88, 0.15, 0.2]]:
		m.frame = keep * Transform3D(B.scaled(Vector3(q[2], q[3], 1.0)), Vector3(q[0], q[1], 0.02))
		m.cyl(Vector3.ZERO, 1.0, 0.012, "paint", 20)
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0.02))
	P.text(c, "HOME OF THE BEARCATS", "alfa_slab", 0.42, Color(0.84, 0.80, 0.68), 0.02, "paint")


static func _stair(c: RefCounted) -> void:
	var col: Color = {"stair_nw": Color(0.20, 0.36, 0.34), "stair_ne": Color(0.52, 0.26, 0.16), "stair_art": Color(0.44, 0.34, 0.52)}.get(c.id, Color(0.22, 0.24, 0.40))
	Stairs.well(c, col)
	var north: bool = c.w < c.l
	c.at(c.w * 0.5, c.l * 0.5, 0.0, 7.4)
	c.m.col = Color(1.0, 0.9, 0.7)
	c.light(Vector3(0, -0.6, 0), Color(1.0, 0.90, 0.70), 1.5, 9.0)
	c.m.lathe(Vector3(0, 0.3, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(0.16, 0.05), Vector2(0.2, 0.14), Vector2(0.2, 0.2)]), 12, "lamp")
	c.at(c.w * 0.5 if north else 1.6, c.l - 1.6 if north else c.l * 0.5, 0.0, 3.9)
	c.m.col = Color(0.95, 0.9, 0.75)
	c.m.box(Vector3(-0.3, -0.02, -0.1), Vector3(0.3, 0.02, 0.1), "lamp")
	c.light(Vector3(0, -0.4, 0), Color(0.95, 0.92, 0.80), 1.1, 6.0)
	P.posters(c, [6, 23, c.rng.randi_range(0, 39)], 0.5, 1.8)
	match c.id:
		"stair_ne":
			c.at(5.0, 1.0, PI + 0.4, 2.1)
			P.bones(c, Color(0.42, 0.20, 0.18))
		"stair_art":
			for i in 5:
				c.at(8.5 + i * 0.55, 0.35, 0.0, 2.1)
				P.box_card(c, Vector3.ZERO, Vector3(0.45, 0.35, 0.4), c.rf(-0.2, 0.2), i % 2 == 0)
		"stair_south":
			c.at(9.5, 5.0, 0.4, 2.1)
			P.bed(c, Color(0.30, 0.36, 0.42), false, false)
