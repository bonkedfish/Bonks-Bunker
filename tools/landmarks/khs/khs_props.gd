# KhsProps - D-218 the school's furniture and small things, modelled piece by piece at the pen of a KhsCtx (front = +z, feet on y 0). `hard` pieces get a solid
# box. Atlases: posters 8 x 6 (0-39 printed, 40-47 notes), boards 2 x 8, books 4 rows. Depends on: KhsCtx, KhsMesh.
extends RefCounted

const WOOD := Color(0.58, 0.42, 0.26)
const STEEL := Color(0.42, 0.43, 0.43)
const PLASTICS := [Color(0.24, 0.36, 0.52), Color(0.60, 0.27, 0.17), Color(0.30, 0.44, 0.34), Color(0.62, 0.50, 0.24)]


static func rod(c: RefCounted, a: Vector3, b: Vector3, r := 0.013, mat := "steel", sides := 4) -> void:
	c.m.tube(PackedVector3Array([a, b]), r, mat, sides)


static func pipe(c: RefCounted, pts: Array, r := 0.013, mat := "steel", sides := 4) -> void:
	c.m.tube(PackedVector3Array(pts), r, mat, sides)


# Moulded school chair, bent back and seat on tube legs.
static func chair(c: RefCounted, color: Color, hard := true) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = STEEL
	for s: float in [-0.19, 0.19]:
		pipe(c, [Vector3(s * 1.1, 0, 0.21), Vector3(s, 0.43, 0.17), Vector3(s, 0.43, -0.17), Vector3(s * 1.1, 0, -0.23)], 0.012)
		rod(c, Vector3(s, 0.43, -0.17), Vector3(s * 0.9, 0.66, -0.23), 0.011)
	m.col = color
	var prof := [Vector2(0.23, 0.425), Vector2(0.20, 0.45), Vector2(-0.12, 0.44), Vector2(-0.19, 0.47), Vector2(-0.215, 0.56), Vector2(-0.235, 0.62), Vector2(-0.26, 0.82)]
	for i in prof.size() - 1:
		if i == 4:
			continue  # the gap under the back
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var w := 0.21 if i < 4 else 0.20
		m.quad(Vector3(-w, a.y, a.x), Vector3(w, a.y, a.x), Vector3(w, b.y, b.x), Vector3(-w, b.y, b.x), "plastic")
		m.quad(Vector3(w, a.y - 0.012, a.x), Vector3(-w, a.y - 0.012, a.x), Vector3(-w, b.y - 0.012, b.x), Vector3(w, b.y - 0.012, b.x), "plastic")
	if hard:
		c.solid(Vector3(-0.2, 0, -0.24), Vector3(0.2, 0.45, 0.2))


# Student desk: laminate top, open book box, bent tube legs. The pupil sits at -z facing +z ... the chair is separate.
static func desk(c: RefCounted, top := Color(0.66, 0.52, 0.34), hard := true) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = top
	m.box(Vector3(-0.32, 0.72, -0.23), Vector3(0.32, 0.745, 0.23), "wood")
	m.col = Color(0.33, 0.34, 0.35)
	m.box(Vector3(-0.28, 0.60, -0.20), Vector3(0.28, 0.62, 0.20), "metal")
	for x: float in [-0.28, 0.27]:
		m.box(Vector3(x, 0.61, -0.20), Vector3(x + 0.01, 0.72, 0.20), "metal")
	m.box(Vector3(-0.28, 0.61, 0.19), Vector3(0.28, 0.72, 0.20), "metal")
	m.col = STEEL
	for s: float in [-0.27, 0.27]:
		pipe(c, [Vector3(s, 0.02, 0.24), Vector3(s, 0.02, -0.2), Vector3(s, 0.05, 0.02), Vector3(s, 0.60, 0.02)], 0.014)
	if hard:
		c.solid(Vector3(-0.32, 0, -0.23), Vector3(0.32, 0.74, 0.23))


# Desk with its chair, jittered; sometimes knocked over; papers and a book on top. Faces the pupil's view to +z.
static func place_set(c: RefCounted, x: float, z: float, yaw: float, color: Color, mess := 0.3) -> void:
	if not c.clear(x, z, 0.45):
		return
	var y: float = yaw + c.rf(-0.12, 0.12)
	if c.chance(mess * 0.3):  # on its side
		c.at(x, z, y + c.rf(-1, 1))
		c.m.frame = c.m.frame * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.3, 0.32, 0))
		desk(c, WOOD, false)
		c.at(x + c.rf(-0.7, 0.7), z + c.rf(-0.5, 0.5), c.rf(0, 6))
		c.m.frame = c.m.frame * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.25, 0.3))
		chair(c, color, false)
		return
	c.at(x, z, y)
	desk(c, WOOD * c.rf(0.9, 1.15))
	if c.chance(0.4):
		sheet(c, Vector3(c.rf(-0.15, 0.1), 0.748, c.rf(-0.1, 0.05)), 40 + c.rng.randi_range(0, 7), 0.2, c.rf(-0.4, 0.4))
	if c.chance(0.25):
		book(c, Vector3(c.rf(-0.1, 0.15), 0.746, 0.02), c.rf(-0.5, 0.5))
	var keep: Transform3D = c.m.frame
	if c.chance(1.0 - mess * 0.5):
		c.m.frame = keep * Transform3D(Basis(Vector3.UP, c.rf(-0.35, 0.35)), Vector3(0, 0, -0.52 - c.rf(0, 0.18)))
		chair(c, color)


# A printed sheet lying flat (or standing when up = true is done by poster()).
static func sheet(c: RefCounted, p: Vector3, cell: int, w := 0.22, yaw := 0.0) -> void:
	var keep: Transform3D = c.m.frame
	c.m.frame = keep * Transform3D(Basis(Vector3.UP, yaw), p)
	c.m.col = Color.WHITE
	var h := w * 1.33
	c.m.quad(Vector3(-w * 0.5, 0, h * 0.5), Vector3(w * 0.5, 0, h * 0.5), Vector3(w * 0.5, 0, -h * 0.5), Vector3(-w * 0.5, 0, -h * 0.5), "posters", c.cell(cell, 8, 6))
	c.m.frame = keep


static func litter(c: RefCounted, n: int) -> void:
	for i in n:
		var x: float = c.rf(0.3, c.w - 0.3)
		var z: float = c.rf(0.3, c.l - 0.3)
		c.at(x, z, 0.0, 0.006 + 0.0007 * (i % 12))
		if i % 5 == 4:  # a crumpled ball
			c.m.col = Color(0.72, 0.69, 0.60)
			c.m.lathe(Vector3(0, 0.0, 0), PackedVector2Array([Vector2(0.01, 0), Vector2(0.045, 0.02), Vector2(0.04, 0.06), Vector2(0.005, 0.075)]), 5, "card")
		else:
			sheet(c, Vector3.ZERO, 40 + c.rng.randi_range(0, 7) if i % 3 else c.rng.randi_range(0, 39), c.rf(0.18, 0.28), c.rf(0, 6.2))


# A poster on the wall at the pen (its centre), with tape or a corner hanging.
static func poster(c: RefCounted, cell: int, w := 0.55, tilt := 0.0) -> void:
	var keep: Transform3D = c.m.frame
	c.m.frame = keep * Transform3D(Basis(Vector3.BACK, tilt), Vector3(0, 0, 0.008))
	c.m.col = Color.WHITE
	var h := w * 1.33
	c.m.quad(Vector3(-w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, h * 0.5, 0.0), Vector3(-w * 0.5, h * 0.5, 0.0), "posters", c.cell(cell, 8, 6))
	c.m.col = Color(0.72, 0.66, 0.48)
	for s: float in [-1.0, 1.0]:
		c.m.tbox(Vector3(s * w * 0.46, h * 0.47, 0.002), Vector3(0.07, 0.03, 0.003), "card", 0.0, 0.0, -s * 0.7)
	c.m.frame = keep


# Posters of `cells` on free parts of the walls, eye height.
static func posters(c: RefCounted, cells: Array, w := 0.5, v := 1.75) -> void:
	for i in cells.size():
		for t in 14:
			var side: String = c.pick(["n", "s", "w", "e"])
			var u: float = c.rf(0.4, maxf(0.5, c.wall_len(side) - 0.4))
			var y: float = v + c.rf(-0.12, 0.2)
			if c.bare(side, u - w * 0.6, u + w * 0.6, y - w * 0.8, y + w * 0.8) and not _taken(c, side, u, w):
				c.on(side, u, y)
				poster(c, cells[i], w * c.rf(0.85, 1.15), c.rf(-0.05, 0.05))
				break


static func _taken(c: RefCounted, side: String, u: float, w: float) -> bool:
	var used: Array = c.room.get_or_add("_used", [])
	for q: Array in used:
		if q[0] == side and absf(q[1] - u) < (q[2] + w) * 0.5 + 0.1:
			return true
	used.append([side, u, w])
	return false


static func claim(c: RefCounted, side: String, u: float, w: float) -> void:
	var at: float = u if u >= 0.0 else c.wall_len(side) + u
	c.room.get_or_add("_used", []).append([side, at, w])
	for h: Rect2 in c.holes(side, "doors"):
		if h.position.y < 1.0 and h.position.x < at + w * 0.5 - 0.1 and h.end.x > at - w * 0.5 + 0.1:
			print("KHS overlap: %s %s u %.1f w %.1f, door %.1f..%.1f" % [c.id, side, at, w, h.position.x, h.end.x])


# Chalkboard (kind "boards", writing = cell 0-15) or whiteboard frame with a tray, centred at u on a wall.
static func board(c: RefCounted, side: String, u: float, cell: int, w := 4.2) -> void:
	claim(c, side, u, w + 0.3)
	c.on(side, u, 1.0)
	var h := w * 0.25 + 0.05
	var m: CasinoRoomMesh = c.m
	m.quad(Vector3(-w * 0.5, 0, 0.025), Vector3(w * 0.5, 0, 0.025), Vector3(w * 0.5, h, 0.025), Vector3(-w * 0.5, h, 0.025), "boards", c.cell(cell, 2, 8))
	m.col = Color(0.55, 0.40, 0.24)
	for b: Array in [[-w * 0.5 - 0.06, -0.06, w * 0.5 + 0.06, 0.0], [-w * 0.5 - 0.06, h, w * 0.5 + 0.06, h + 0.06], [-w * 0.5 - 0.06, 0.0, -w * 0.5, h], [w * 0.5, 0.0, w * 0.5 + 0.06, h]]:
		m.box(Vector3(b[0], b[1], 0), Vector3(b[2], b[3], 0.045), "wood")
	m.box(Vector3(-w * 0.5, -0.08, 0.0), Vector3(w * 0.5, -0.06, 0.12), "wood")
	m.col = Color(0.85, 0.84, 0.78)
	for i in 4:
		m.tbox(Vector3(c.rf(-w * 0.4, w * 0.4), -0.053, 0.08), Vector3(0.07, 0.012, 0.012), "card", c.rf(-0.5, 0.5))
	m.col = Color(0.20, 0.18, 0.17)
	m.box(Vector3(w * 0.3, -0.06, 0.05), Vector3(w * 0.3 + 0.13, -0.02, 0.1), "cloth")


# Cork board full of notices.
static func notices(c: RefCounted, side: String, u: float, w := 2.4, h := 1.2, cells := range(48)) -> void:
	claim(c, side, u, w + 0.2)
	c.on(side, u, 1.05)
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.62, 0.45, 0.28)
	m.quad(Vector3(-w * 0.5, 0, 0.02), Vector3(w * 0.5, 0, 0.02), Vector3(w * 0.5, h, 0.02), Vector3(-w * 0.5, h, 0.02), "cork")
	m.col = Color(0.46, 0.32, 0.19)
	for b: Array in [[-w * 0.5 - 0.05, -0.05, w * 0.5 + 0.05, 0.0], [-w * 0.5 - 0.05, h, w * 0.5 + 0.05, h + 0.05], [-w * 0.5 - 0.05, 0.0, -w * 0.5, h], [w * 0.5, 0.0, w * 0.5 + 0.05, h]]:
		m.box(Vector3(b[0], b[1], 0), Vector3(b[2], b[3], 0.04), "wood")
	var base: Transform3D = m.frame
	var n := int(w / 0.36)
	for i in n * 2:
		if c.chance(0.18):
			continue
		m.frame = base * Transform3D(Basis.IDENTITY, Vector3(-w * 0.5 + (i % n + 0.5) * w / n + c.rf(-0.04, 0.04), h * (0.27 if i < n else 0.74) + c.rf(-0.04, 0.04), 0.016 + 0.002 * (i % 3)))
		poster(c, c.pick(cells), c.rf(0.2, 0.31), c.rf(-0.12, 0.12))
	m.frame = base


# A run of lockers against the wall at the pen (u .. u + n x 0.38), doors with louvres, some open with things inside, some gone.
static func lockers(c: RefCounted, n: int, color: Color, h := 1.85, hard := true) -> void:
	var m: CasinoRoomMesh = c.m
	var w := 0.38
	var d := 0.36
	m.col = Color(0.12, 0.12, 0.12)
	m.box(Vector3(0, 0, 0), Vector3(n * w, 0.08, d - 0.03), "metal", false)
	m.col = color * 0.8
	m.box(Vector3(0, h, 0), Vector3(n * w, h + 0.03, d + 0.01), "locker", false)
	m.quad(Vector3(0, 0, 0), Vector3(0, 0, d), Vector3(0, h, d), Vector3(0, h, 0), "locker")
	m.quad(Vector3(n * w, 0, d), Vector3(n * w, 0, 0), Vector3(n * w, h, 0), Vector3(n * w, h, d), "locker")
	for i in n:
		var x := i * w
		var r: float = c.rng.randf()
		var tint: Color = color * c.rf(0.86, 1.1)
		if r < 0.11:  # open: the inside, a shelf, something left behind
			m.col = color * 0.45
			m.quad(Vector3(x + 0.01, 0.08, 0.02), Vector3(x + w - 0.01, 0.08, 0.02), Vector3(x + w - 0.01, h, 0.02), Vector3(x + 0.01, h, 0.02), "locker")
			m.quad(Vector3(x + 0.01, 0.08, d), Vector3(x + 0.01, 0.08, 0), Vector3(x + 0.01, h, 0), Vector3(x + 0.01, h, d), "locker")
			m.quad(Vector3(x + w - 0.01, 0.08, 0), Vector3(x + w - 0.01, 0.08, d), Vector3(x + w - 0.01, h, d), Vector3(x + w - 0.01, h, 0), "locker")
			m.box(Vector3(x + 0.01, h - 0.36, 0.02), Vector3(x + w - 0.01, h - 0.35, d - 0.02), "locker")
			var keep := m.frame
			if r < 0.06:
				m.col = c.pick(PLASTICS)
				m.lathe(Vector3(x + w * 0.5, 0.08, d * 0.5), PackedVector2Array([Vector2(0.10, 0), Vector2(0.15, 0.08), Vector2(0.14, 0.30), Vector2(0.05, 0.42)]), 7, "cloth")  # a school bag
			m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, 1.15, 0.03))
			poster(c, c.rng.randi_range(0, 47), 0.2)
			m.frame = keep * Transform3D(Basis(Vector3.UP, -c.rf(1.3, 2.3)), Vector3(x + 0.01, 0, d))
			if r < 0.09:
				m.col = tint
				_locker_door(m, w, h)
			m.frame = keep
			continue
		var keep2 := m.frame
		m.frame = keep2 * Transform3D(Basis(Vector3.UP, -c.rf(0.03, 0.12) if r > 0.93 else 0.0), Vector3(x + 0.008, 0, d))
		m.col = tint
		_locker_door(m, w - 0.016, h, r > 0.4)
		if r > 0.975:
			m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(w * 0.5, 1.1, 0.012))
			poster(c, c.rng.randi_range(40, 47), 0.2, 0.1)
		m.frame = keep2
	if hard:
		c.solid(Vector3(0, 0, 0), Vector3(n * w, h, d))


static func _locker_door(m: CasinoRoomMesh, w: float, h: float, plain := false) -> void:
	m.box(Vector3(0, 0.09, -0.012), Vector3(w, h - 0.01, 0.004), "locker", false)
	var tint := m.col
	m.col = tint * 0.42
	for y: float in [0.24, h - 0.30]:
		for i in 4:
			m.quad(Vector3(w * 0.25, y + i * 0.04, 0.006), Vector3(w * 0.75, y + i * 0.04, 0.006), Vector3(w * 0.75, y + 0.014 + i * 0.04, 0.012), Vector3(w * 0.25, y + 0.014 + i * 0.04, 0.012), "locker")
	m.col = Color(0.42, 0.41, 0.38)
	m.box(Vector3(w - 0.07, 0.92, 0.004), Vector3(w - 0.03, 1.08, 0.018), "steel", false)
	if not plain:
		m.col = Color(0.16, 0.16, 0.17)
		m.cyl(Vector3(w - 0.05, 0.93, 0.02), 0.022, 0.04, "steel", 6)


# Shelf unit w x h x d with rows of books (fill 0..1).
static func bookcase(c: RefCounted, w: float, h: float, d := 0.32, fill := 0.85, wood := Color(0.46, 0.31, 0.19), both := false, hard := true) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = wood
	for x: float in [-w * 0.5, w * 0.5 - 0.03]:
		m.box(Vector3(x, 0, -d * 0.5), Vector3(x + 0.03, h, d * 0.5), "wood", false)
	m.box(Vector3(-w * 0.5, h, -d * 0.5 - 0.01), Vector3(w * 0.5, h + 0.03, d * 0.5 + 0.01), "wood")
	m.box(Vector3(-w * 0.5, 0, -d * 0.5 + 0.02), Vector3(w * 0.5, 0.09, d * 0.5 - 0.02), "wood", false)
	if not both:
		m.quad(Vector3(-w * 0.5, 0, -d * 0.5 + 0.01), Vector3(w * 0.5, 0, -d * 0.5 + 0.01), Vector3(w * 0.5, h, -d * 0.5 + 0.01), Vector3(-w * 0.5, h, -d * 0.5 + 0.01), "wood")
		m.quad(Vector3(w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5, h, -d * 0.5), Vector3(w * 0.5, h, -d * 0.5), "wood")
	var n := maxi(2, roundi((h - 0.1) / 0.36))
	for i in n:
		var y := 0.09 + i * (h - 0.09) / n
		m.col = wood
		m.box(Vector3(-w * 0.5 + 0.03, y, -d * 0.5 + 0.01), Vector3(w * 0.5 - 0.03, y + 0.022, d * 0.5 - 0.01), "wood")
		for s: float in ([1.0, -1.0] if both else [1.0]):
			var x := -w * 0.5 + 0.05
			while x < w * 0.5 - 0.15:
				var bw: float = minf(c.rf(0.3, 0.9), w * 0.5 - 0.05 - x)
				if c.chance(fill):
					var row: int = c.rng.randi_range(0, 3)
					var u: float = c.rf(0, 1.0 - bw * 0.62)
					var bh := 0.27
					m.col = Color.WHITE
					var z0: float = s * (d * 0.5 - c.rf(0.03, 0.06))
					var a := Vector3(x, y + 0.022, z0)
					var b := Vector3(x + bw, y + 0.022, z0)
					if s < 0.0:
						var t := a
						a = b
						b = t
					m.quad(a, b, b + Vector3.UP * bh, a + Vector3.UP * bh, "books", Rect2(u, row * 0.25 + 0.004, bw * 0.62, 0.244))
					m.col = Color(0.30, 0.26, 0.20)
					m.quad(Vector3(x, y + 0.20, z0 if s > 0.0 else 0.0), Vector3(x + bw, y + 0.20, z0 if s > 0.0 else 0.0), Vector3(x + bw, y + 0.20, 0.0 if s > 0.0 else z0), Vector3(x, y + 0.20, 0.0 if s > 0.0 else z0), "card")
				x += bw + 0.01
	if hard:
		c.solid(Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, h, d * 0.5))


static func book(c: RefCounted, p: Vector3, yaw := 0.0) -> void:
	c.m.col = c.pick([Color(0.32, 0.13, 0.11), Color(0.15, 0.20, 0.30), Color(0.17, 0.26, 0.18), Color(0.40, 0.32, 0.18)])
	c.m.tbox(p + Vector3(0, 0.017, 0), Vector3(0.17, 0.034, 0.24), "cloth", yaw)


static func table(c: RefCounted, w: float, d: float, h := 0.75, top := WOOD, legs := STEEL, hard := true, mat := "wood") -> void:
	var m: CasinoRoomMesh = c.m
	m.col = top
	m.box(Vector3(-w * 0.5, h - 0.035, -d * 0.5), Vector3(w * 0.5, h, d * 0.5), mat)
	m.col = legs
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.box(Vector3(x * (w * 0.5 - 0.06) - 0.02, 0, z * (d * 0.5 - 0.06) - 0.02), Vector3(x * (w * 0.5 - 0.06) + 0.02, h - 0.035, z * (d * 0.5 - 0.06) + 0.02), "metal", false)
	m.box(Vector3(-w * 0.5 + 0.05, h - 0.10, -d * 0.5 + 0.04), Vector3(w * 0.5 - 0.05, h - 0.035, -d * 0.5 + 0.06), "metal")
	m.box(Vector3(-w * 0.5 + 0.05, h - 0.10, d * 0.5 - 0.06), Vector3(w * 0.5 - 0.05, h - 0.035, d * 0.5 - 0.04), "metal")
	if hard:
		c.solid(Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, h, d * 0.5))


# Teacher's desk with drawers; the teacher sits at -z.
static func teacher_desk(c: RefCounted, w := 1.55, wood := Color(0.50, 0.34, 0.20)) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = wood
	m.box(Vector3(-w * 0.5, 0.73, -0.4), Vector3(w * 0.5, 0.77, 0.4), "wood")
	m.box(Vector3(-w * 0.5 + 0.03, 0.14, 0.33), Vector3(w * 0.5 - 0.03, 0.73, 0.36), "wood")
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.24)
		m.col = wood * 0.9
		m.box(Vector3(x - 0.21, 0.08, -0.36), Vector3(x + 0.21, 0.73, 0.34), "wood")
		for i in 3:
			m.col = wood * 1.08
			var out: float = 0.14 if c.chance(0.15) else 0.0
			m.box(Vector3(x - 0.19, 0.11 + i * 0.205, -0.38 - out), Vector3(x + 0.19, 0.30 + i * 0.205, -0.36), "wood")
			m.col = Color(0.5, 0.46, 0.36)
			m.box(Vector3(x - 0.05, 0.20 + i * 0.205, -0.395 - out), Vector3(x + 0.05, 0.215 + i * 0.205, -0.38 - out), "brass")
	c.solid(Vector3(-w * 0.5, 0, -0.4), Vector3(w * 0.5, 0.77, 0.4))


static func cupboard(c: RefCounted, w: float, h: float, d := 0.45, color := Color(0.42, 0.44, 0.40), mat := "metal", glazed := false) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = color
	if not glazed:
		m.box(Vector3(-w * 0.5, 0.06, 0), Vector3(w * 0.5, h, d), mat)
	else:
		m.box(Vector3(-w * 0.5, 0.06, 0), Vector3(w * 0.5, h, 0.03), mat)
		m.box(Vector3(-w * 0.5, 0.06, 0), Vector3(-w * 0.5 + 0.03, h, d), mat)
		m.box(Vector3(w * 0.5 - 0.03, 0.06, 0), Vector3(w * 0.5, h, d), mat)
		m.box(Vector3(-w * 0.5, h - 0.04, 0), Vector3(w * 0.5, h, d), mat)
		for i in 5:
			m.box(Vector3(-w * 0.5, 0.06 + i * (h - 0.1) / 5.0, 0.02), Vector3(w * 0.5, 0.08 + i * (h - 0.1) / 5.0, d - 0.03), mat)
	m.col = Color(0.10, 0.10, 0.10)
	m.box(Vector3(-w * 0.5 + 0.03, 0, 0.03), Vector3(w * 0.5 - 0.03, 0.06, d - 0.04), "metal", false)
	for s: float in [-1.0, 1.0]:
		var x0 := -w * 0.5 + 0.015 if s < 0.0 else 0.008
		var x1 := -0.008 if s < 0.0 else w * 0.5 - 0.015
		if glazed:
			m.col = color * 1.05
			for b: Array in [[x0, 0.09, x0 + 0.04, h - 0.03], [x1 - 0.04, 0.09, x1, h - 0.03], [x0, 0.09, x1, 0.14], [x0, h - 0.08, x1, h - 0.03]]:
				m.box(Vector3(b[0], b[1], d), Vector3(b[2], b[3], d + 0.02), mat)
			m.quad(Vector3(x0, 0.12, d + 0.01), Vector3(x1, 0.12, d + 0.01), Vector3(x1, h - 0.05, d + 0.01), Vector3(x0, h - 0.05, d + 0.01), "glass")
		else:
			m.col = color * 1.08
			m.box(Vector3(x0, 0.09, d), Vector3(x1, h - 0.03, d + 0.018), mat, false)
		m.col = Color(0.5, 0.48, 0.42)
		m.box(Vector3(s * 0.05 - 0.008, h * 0.48, d + 0.018), Vector3(s * 0.05 + 0.008, h * 0.58, d + 0.045), "steel")
	c.solid(Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, h, d))


# Counter run with doors under a stone / steel top, w along x, back at z 0.
static func counter(c: RefCounted, w: float, h := 0.9, d := 0.62, body := WOOD, top := Color(0.20, 0.21, 0.21), top_mat := "stone", hard := true) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.10, 0.09, 0.08)
	m.box(Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0.09, d - 0.07), "trim", false)
	m.col = body * 0.92
	m.box(Vector3(-w * 0.5, 0.09, 0), Vector3(w * 0.5, h - 0.04, d - 0.02), "wood", false)
	m.col = top
	m.box(Vector3(-w * 0.5 - 0.02, h - 0.04, 0), Vector3(w * 0.5 + 0.02, h, d + 0.02), top_mat)
	var n := maxi(1, roundi(w / 0.5))
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / n
		var hw := w / n * 0.5 - 0.012
		m.col = body * c.rf(0.95, 1.1)
		m.box(Vector3(x - hw, h - 0.22, d - 0.02), Vector3(x + hw, h - 0.06, d), "wood")
		if not c.chance(0.08):
			m.box(Vector3(x - hw, 0.11, d - 0.02), Vector3(x + hw, h - 0.24, d), "wood")
		m.col = Color(0.5, 0.48, 0.42)
		m.box(Vector3(x - 0.05, h - 0.145, d), Vector3(x + 0.05, h - 0.13, d + 0.025), "steel")
	if hard:
		c.solid(Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, h, d))


# Sink with a swan-neck tap set in a counter top at height h.
static func sink(c: RefCounted, p: Vector3, w := 0.5, d := 0.38) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.50, 0.51, 0.50)
	var keep := m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, p)
	m.box(Vector3(-w * 0.5, -0.004, -d * 0.5), Vector3(w * 0.5, 0.008, d * 0.5), "steel")
	m.col = Color(0.10, 0.10, 0.10)
	m.quad(Vector3(-w * 0.5 + 0.03, 0.01, d * 0.5 - 0.03), Vector3(w * 0.5 - 0.03, 0.01, d * 0.5 - 0.03), Vector3(w * 0.5 - 0.03, 0.01, -d * 0.5 + 0.03), Vector3(-w * 0.5 + 0.03, 0.01, -d * 0.5 + 0.03), "steel")
	m.col = Color(0.62, 0.62, 0.60)
	pipe(c, [Vector3(0, 0, -d * 0.5 - 0.05), Vector3(0, 0.24, -d * 0.5 - 0.05), Vector3(0, 0.30, -d * 0.5 + 0.02), Vector3(0, 0.27, -d * 0.5 + 0.10), Vector3(0, 0.22, -d * 0.5 + 0.11)], 0.012, "steel", 6)
	for s: float in [-0.09, 0.09]:
		m.cyl(Vector3(s, 0, -d * 0.5 - 0.05), 0.02, 0.06, "steel", 7)
	m.frame = keep


static func bottle(c: RefCounted, p: Vector3, col: Color, h := 0.22, r := 0.035) -> void:
	c.m.col = col
	c.m.lathe(p, PackedVector2Array([Vector2(r, 0), Vector2(r, h * 0.6), Vector2(r * 0.35, h * 0.78), Vector2(r * 0.4, h), Vector2(0.001, h)]), 8, "plastic")


# Laboratory glass: 0 flask, 1 beaker, 2 test tubes in a rack.
static func glassware(c: RefCounted, p: Vector3, kind: int, liquid: Color) -> void:
	var m: CasinoRoomMesh = c.m
	if kind == 2:
		m.col = Color(0.50, 0.36, 0.22)
		m.box(p + Vector3(-0.11, 0.0, -0.03), p + Vector3(0.11, 0.015, 0.03), "wood")
		m.box(p + Vector3(-0.11, 0.09, -0.03), p + Vector3(0.11, 0.10, 0.03), "wood")
		for i in 5:
			m.col = liquid if c.chance(0.6) else Color(0.7, 0.75, 0.72)
			m.cyl(p + Vector3(-0.08 + i * 0.04, 0.012, 0), 0.010, 0.13, "plastic", 5)
		return
	m.col = liquid
	var prof := PackedVector2Array([Vector2(0.075, 0), Vector2(0.07, 0.02), Vector2(0.035, 0.10), Vector2(0.001, 0.10)]) if kind == 0 else PackedVector2Array([Vector2(0.048, 0), Vector2(0.048, 0.06), Vector2(0.001, 0.06)])
	m.lathe(p, prof, 9, "plastic")
	m.col = Color.WHITE
	m.lathe(p, PackedVector2Array([Vector2(0.08, 0), Vector2(0.075, 0.02), Vector2(0.024, 0.15), Vector2(0.024, 0.20)]) if kind == 0 else PackedVector2Array([Vector2(0.052, 0), Vector2(0.052, 0.13)]), 9, "glass")


static func stool(c: RefCounted, h := 0.68, top := Color(0.40, 0.28, 0.17), hard := true) -> void:
	c.m.col = STEEL * 0.8
	for i in 4:
		var a := TAU * i / 4 + 0.785
		rod(c, Vector3(cos(a) * 0.20, 0, sin(a) * 0.20), Vector3(cos(a) * 0.12, h - 0.03, sin(a) * 0.12), 0.012)
	c.m.ring(Vector3(0, h * 0.35, 0), 0.165, 0.008, "steel", 12, Basis(), 4)
	c.m.col = top
	c.m.lathe(Vector3(0, h - 0.035, 0), PackedVector2Array([Vector2(0.14, 0), Vector2(0.165, 0.012), Vector2(0.16, 0.035), Vector2(0.001, 0.03)]), 14, "wood_s")
	if hard:
		c.solid(Vector3(-0.16, 0, -0.16), Vector3(0.16, h, 0.16))


# Ceiling lamp panels: a row along x or z; state 0 lit, 1 dead, 2 hanging on one chain. Adds real light under lit ones when `real`.
static func troffer(c: RefCounted, x: float, z: float, along_x := true, state := 0, tone := Color(1.0, 0.93, 0.78), real := 0.0, reach := 7.5) -> void:
	c.at(x, z, 0.0 if along_x else PI * 0.5, c.ceil_y)
	var m: CasinoRoomMesh = c.m
	if state == 2:
		m.frame = m.frame * Transform3D(Basis(Vector3.BACK, 0.42), Vector3(0.0, -0.33, 0))
		m.col = Color(0.25, 0.25, 0.25)
		rod(c, Vector3(0.55, 0.0, 0), Vector3(0.62, 0.25, 0), 0.006)
	m.col = Color(0.72, 0.71, 0.66)
	m.box(Vector3(-0.62, -0.07, -0.31), Vector3(0.62, -0.002, -0.25), "metal")
	m.box(Vector3(-0.62, -0.07, 0.25), Vector3(0.62, -0.002, 0.31), "metal")
	m.box(Vector3(-0.62, -0.07, -0.25), Vector3(-0.57, -0.002, 0.25), "metal")
	m.box(Vector3(0.57, -0.07, -0.25), Vector3(0.62, -0.002, 0.25), "metal")
	m.col = tone if state == 0 else Color(0.42, 0.42, 0.38)
	m.quad(Vector3(-0.57, -0.045, -0.25), Vector3(0.57, -0.045, -0.25), Vector3(0.57, -0.045, 0.25), Vector3(-0.57, -0.045, 0.25), "lamp" if state == 0 else "plastic")
	m.col = m.col * 0.7
	for i in 3:
		m.box(Vector3(-0.57, -0.06, -0.14 + i * 0.13), Vector3(0.57, -0.045, -0.12 + i * 0.13), "metal")
	if state == 0 and real > 0.0:
		c.light(Vector3(0, -0.5, 0), tone, real, reach)


# Bare bulb or pendant shade on a cord.
static func pendant(c: RefCounted, x: float, z: float, drop: float, shade: Color, tone := Color(1.0, 0.78, 0.48), energy := 1.6, reach := 7.0, r := 0.22) -> void:
	c.at(x, z, 0.0, c.ceil_y)
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.10, 0.10, 0.10)
	rod(c, Vector3.ZERO, Vector3(0, -drop, 0), 0.006, "rubber", 4)
	if r > 0.0:
		m.col = shade
		m.lathe(Vector3(0, -drop - r * 0.55, 0), PackedVector2Array([Vector2(r, 0), Vector2(r * 0.9, r * 0.2), Vector2(r * 0.3, r * 0.5), Vector2(r * 0.18, r * 0.7), Vector2(0.001, r * 0.72)]), 14, "metal")
		m.col = Color(0.8, 0.76, 0.66)
		m.lathe(Vector3(0, -drop - r * 0.55, 0), PackedVector2Array([Vector2(r * 0.98, 0), Vector2(r * 0.86, r * 0.18), Vector2(r * 0.25, r * 0.45)]), 14, "metal", 0.0, TAU, true)
	m.col = tone
	m.lathe(Vector3(0, -drop - r * 0.5 - 0.06, 0), PackedVector2Array([Vector2(0.001, 0), Vector2(0.03, 0.015), Vector2(0.038, 0.045), Vector2(0.02, 0.09)]), 8, "lamp")
	c.light(Vector3(0, -drop - 0.35, 0), tone, energy, reach)


# Standard room lighting: rows of panels, about half of them lit, every lit one with some real light.
static func panels(c: RefCounted, nx: int, nz: int, tone: Color, energy: float, dead := 0.3) -> void:
	var lit := 0
	for i in nx * nz:
		var x: float = c.w * (i % nx + 0.5) / nx
		var z: float = c.l * (i / nx + 0.5) / nz
		var s := 0
		if c.chance(dead) and (lit > 0 or i < nx * nz - 1):
			s = 2 if c.chance(0.3) else 1
		if i == nx * nz - 1 and lit == 0:
			s = 0
		if s == 0:
			lit += 1
		troffer(c, x, z, c.w >= c.l, s, tone, energy, 8.5)


static func clock(c: RefCounted, side: String, u: float, v := 2.55, hour := 9.05) -> void:
	c.on(side, u, v)
	var m: CasinoRoomMesh = c.m
	var B := Basis(Vector3.RIGHT, PI * 0.5)
	var keep := m.frame
	m.frame = keep * Transform3D(B, Vector3.ZERO)
	m.col = Color(0.12, 0.12, 0.12)
	m.cyl(Vector3.ZERO, 0.17, 0.05, "metal", 18)
	m.col = Color(0.88, 0.86, 0.78)
	m.cyl(Vector3(0, 0.001, 0), 0.15, 0.052, "card", 18)
	m.frame = keep
	m.col = Color(0.05, 0.05, 0.05)
	for a: Array in [[hour / 12.0 * TAU, 0.08, 0.016], [fposmod(hour, 1.0) * TAU, 0.125, 0.010]]:
		m.tbox(Vector3(sin(a[0]) * a[1] * 0.5, cos(a[0]) * a[1] * 0.5, 0.058), Vector3(a[2], a[1], 0.004), "dark", 0.0, 0.0, -a[0])
	for i in 12:
		m.tbox(Vector3(sin(TAU * i / 12) * 0.13, cos(TAU * i / 12) * 0.13, 0.054), Vector3(0.006, 0.022, 0.003), "dark", 0.0, 0.0, -TAU * i / 12)


# Low convector under windows.
static func radiators(c: RefCounted, side: String) -> void:
	for a: Array in c.plan.windows(c.id, side):
		if float(a[2]) - c.fy > 1.3 or float(a[2]) - c.fy < 0.75:
			continue
		c.on(side, c.to_u(side, a[0]))
		var m: CasinoRoomMesh = c.m
		m.col = Color(0.60, 0.58, 0.50) * c.rf(0.85, 1.05)
		m.box(Vector3(-0.95, 0.1, 0), Vector3(0.95, 0.68, 0.17), "metal")
		m.col = Color(0.14, 0.14, 0.13)
		for i in 14:
			m.quad(Vector3(-0.88 + i * 0.126, 0.52, 0.172), Vector3(-0.80 + i * 0.126, 0.52, 0.172), Vector3(-0.80 + i * 0.126, 0.63, 0.172), Vector3(-0.88 + i * 0.126, 0.63, 0.172), "metal")


static func box_card(c: RefCounted, p: Vector3, s: Vector3, yaw := 0.0, open := true) -> void:
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.UP, yaw), p)
	m.col = Color(0.60, 0.45, 0.29) * c.rf(0.8, 1.1)
	m.box(Vector3(-s.x * 0.5, 0, -s.z * 0.5), Vector3(s.x * 0.5, s.y, s.z * 0.5), "card")
	if open:
		for a: Array in [[Vector3(0, s.y, s.z * 0.5), 0.0], [Vector3(0, s.y, -s.z * 0.5), PI]]:
			m.frame = keep * Transform3D(Basis(Vector3.UP, yaw), p) * Transform3D(Basis(Vector3.UP, a[1]) * Basis(Vector3.RIGHT, c.rf(0.3, 1.0)), a[0])
			m.box(Vector3(-s.x * 0.5, 0, 0), Vector3(s.x * 0.5, 0.004, s.z * 0.45), "card")
	m.col = Color(0.75, 0.68, 0.48)
	m.frame = keep * Transform3D(Basis(Vector3.UP, yaw), p)
	m.box(Vector3(-0.03, 0, s.z * 0.5), Vector3(0.03, s.y, s.z * 0.5 + 0.002), "card", false)
	m.frame = keep


# Mattress with a blanket; bed frame when `frame`.
static func bed(c: RefCounted, blanket: Color, framed := false, hard := true) -> void:
	var m: CasinoRoomMesh = c.m
	var y := 0.0
	if framed:
		y = 0.36
		m.col = Color(0.32, 0.34, 0.33)
		for z: float in [-1.0, 1.0]:
			pipe(c, [Vector3(-0.44, 0, z), Vector3(-0.44, 0.75, z), Vector3(0.44, 0.75, z), Vector3(0.44, 0, z)], 0.018, "metal")
			for i in 4:
				rod(c, Vector3(-0.26 + i * 0.17, 0.36, z), Vector3(-0.26 + i * 0.17, 0.75, z), 0.008, "metal", 4)
		m.box(Vector3(-0.44, 0.30, -1.0), Vector3(0.44, 0.36, 1.0), "metal")
	m.col = Color(0.62, 0.58, 0.48)
	m.box(Vector3(-0.44, y, -0.97), Vector3(0.44, y + 0.17, 0.97), "cloth")
	m.col = blanket
	m.box(Vector3(-0.46, y + 0.1, -0.35), Vector3(0.46, y + 0.195, 0.99), "cloth")
	m.tbox(Vector3(0.05, y + 0.21, -0.32), Vector3(0.9, 0.05, 0.2), "cloth", 0.05)
	m.col = Color(0.74, 0.71, 0.62)
	m.lathe(Vector3(0, y + 0.17, -0.74), PackedVector2Array([Vector2(0.30, 0), Vector2(0.33, 0.05), Vector2(0.26, 0.10), Vector2(0.001, 0.12)]), 10, "cloth")
	if hard:
		c.solid(Vector3(-0.45, 0, -1.0), Vector3(0.45, y + 0.18, 1.0))


# What is left of somebody, sitting against something at -z, or lying. All in one: skull, ribs, bones, rags.
static func bones(c: RefCounted, cloth := Color(0.30, 0.34, 0.42), lying := false) -> void:
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	if lying:
		m.frame = keep * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.12, 0.3))
	var bone := Color(0.72, 0.66, 0.50)
	m.col = bone
	m.lathe(Vector3(0, 0.70, -0.02), PackedVector2Array([Vector2(0.045, 0), Vector2(0.075, 0.05), Vector2(0.088, 0.12), Vector2(0.06, 0.19), Vector2(0.001, 0.205)]), 9, "card")
	m.col = Color(0.06, 0.05, 0.04)
	for s: float in [-0.032, 0.032]:
		m.tbox(Vector3(s, 0.795, 0.066), Vector3(0.034, 0.034, 0.03), "dark")
	m.tbox(Vector3(0, 0.755, 0.068), Vector3(0.016, 0.025, 0.02), "dark")
	m.col = bone
	m.tbox(Vector3(0, 0.71, 0.045), Vector3(0.07, 0.03, 0.05), "card")
	pipe(c, [Vector3(0, 0.08, -0.05), Vector3(0, 0.40, -0.09), Vector3(0, 0.70, -0.03)], 0.02, "card")
	for i in 5:
		m.ring(Vector3(0, 0.36 + i * 0.055, -0.01), 0.125 - absf(i - 2.0) * 0.012, 0.009, "card", 7, Basis(), 3)
	m.col = cloth
	m.lathe(Vector3(0, 0.08, -0.02), PackedVector2Array([Vector2(0.17, 0), Vector2(0.16, 0.14), Vector2(0.14, 0.27), Vector2(0.15, 0.40)]), 9, "cloth", 0.9, TAU - 0.9)
	for s: float in [-1.0, 1.0]:
		m.col = cloth * 0.7
		var knee := Vector3(s * 0.16, 0.28 if not lying else 0.02, 0.38) if s < 0.0 else Vector3(0.22, 0.07, 0.42)
		if lying:
			knee = Vector3(s * 0.12, -0.35, 0.03)
		pipe(c, [Vector3(s * 0.09, 0.09, 0.02), knee], 0.055, "cloth", 5)
		pipe(c, [knee, knee + (Vector3(0.0, -0.22, 0.36) if not lying and s < 0.0 else (Vector3(0, -0.03, 0.42) if not lying else Vector3(0, -0.4, 0)))], 0.045, "cloth", 5)
		m.col = bone
		pipe(c, [Vector3(s * 0.16, 0.60, -0.02), Vector3(s * 0.25, 0.32, 0.04), Vector3(s * 0.18, 0.08, 0.2)], 0.016, "card")
	m.frame = keep


# Theatre / lecture seat, folded up or down.
static func seat(c: RefCounted, cloth: Color, down := false) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = Color(0.20, 0.16, 0.13)
	m.box(Vector3(-0.27, 0, -0.18), Vector3(-0.23, 0.62, 0.2), "metal", false)
	m.col = Color(0.42, 0.27, 0.15)
	m.box(Vector3(-0.285, 0.62, -0.2), Vector3(-0.215, 0.655, 0.22), "wood")
	m.col = cloth
	m.tbox(Vector3(0, 0.70, -0.24), Vector3(0.46, 0.58, 0.09), "cloth", 0.0, -0.18)
	if down:
		m.box(Vector3(-0.22, 0.38, -0.18), Vector3(0.22, 0.47, 0.26), "cloth")
	else:
		m.tbox(Vector3(0, 0.57, -0.12), Vector3(0.44, 0.42, 0.09), "cloth", 0.0, -0.14)


# A hanging cloth with folds, w wide and h high, bottom at the pen.
static func drape(c: RefCounted, w: float, h: float, color: Color, folds := 0.35, depth := 0.12, mat := "cloth") -> void:
	var m: CasinoRoomMesh = c.m
	var n := int(w / folds * 4.0)
	var pts := []
	for i in n + 1:
		pts.append(Vector3(-w * 0.5 + w * i / n, 0, sin(i * PI * 0.5) * depth * (0.7 + 0.3 * sin(i * 1.7))))
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		m.col = color * (1.0 if i % 2 else 0.86)
		m.quad(a, b, b + Vector3.UP * h, a + Vector3.UP * h, mat)
		m.quad(b, a, a + Vector3.UP * h, b + Vector3.UP * h, mat)


static func screen(c: RefCounted, p: Vector3, yaw := 0.0, on := false, tone := Color(0.25, 0.8, 0.4)) -> void:  # an old CRT monitor
	var m: CasinoRoomMesh = c.m
	var keep := m.frame
	m.frame = keep * Transform3D(Basis(Vector3.UP, yaw), p)
	m.col = Color(0.66, 0.62, 0.50)
	m.box(Vector3(-0.19, 0.06, -0.05), Vector3(0.19, 0.38, 0.14), "plastic")
	m.box(Vector3(-0.13, 0.10, -0.28), Vector3(0.13, 0.34, -0.05), "plastic")
	m.box(Vector3(-0.10, 0, -0.12), Vector3(0.10, 0.06, 0.08), "plastic")
	m.col = tone * 0.8 if on else Color(0.045, 0.055, 0.05)
	m.quad(Vector3(-0.155, 0.105, 0.143), Vector3(0.155, 0.105, 0.143), Vector3(0.155, 0.345, 0.143), Vector3(-0.155, 0.345, 0.143), "glow" if on else "pane")
	if on:
		m.col = Color(0.02, 0.06, 0.03)
		for i in 5:
			m.box(Vector3(-0.13, 0.13 + i * 0.04, 0.1435), Vector3(-0.13 + 0.05 + 0.04 * ((i * 7) % 5), 0.145 + i * 0.04, 0.1445), "dark")
	m.col = Color(0.60, 0.57, 0.47)
	m.box(Vector3(-0.21, 0, 0.22), Vector3(0.21, 0.025, 0.37), "plastic")
	m.col = Color(0.30, 0.29, 0.26)
	for i in 4:
		m.box(Vector3(-0.19, 0.025, 0.235 + i * 0.032), Vector3(0.19, 0.034, 0.257 + i * 0.032), "plastic")
	m.frame = keep


static var ink := {}      # "font|text" -> [u, v, w, h of assets/khs/ink.png, width / height in font pixels]
static var written := {}  # every flat text asked for: build_kearney_high.gd saves them for tools/khs/build_khs_ink.py


# Writing on the wall at the pen, centred: flat texts are pictures from ink.png (painted, scrawled, stencilled), thick ones solid letters.
static func text(c: RefCounted, s: String, font: String, h: float, color: Color, depth := 0.02, mat := "trim", tilt := 0.0) -> void:
	c.m.col = color
	if depth > 0.01:
		c.m.letters(s, font, h, depth, Transform3D(Basis(Vector3.BACK, tilt), Vector3(0, 0, depth * 0.5)), mat, mat)
		return
	if ink.is_empty():
		ink = DataLoader.load_json("res://tools/khs/ink.json")
	var key := font + "|" + s
	written[key] = true
	var r: Array = ink.get("rects", {}).get(key, [])
	if r.is_empty():
		return
	var w: float = r[4] * h / 46.0
	var hh: float = r[5] * h / 46.0
	var keep: Transform3D = c.m.frame
	c.m.frame = keep * Transform3D(Basis(Vector3.BACK, tilt), Vector3(0, 0, maxf(depth, 0.004)))
	c.m.quad(Vector3(-w * 0.5, -hh * 0.5, 0), Vector3(w * 0.5, -hh * 0.5, 0), Vector3(w * 0.5, hh * 0.5, 0), Vector3(-w * 0.5, hh * 0.5, 0), "ink", Rect2(r[0], r[1], r[2], r[3]))
	c.m.frame = keep



# A picture frame of w x h (the opening) centred at the pen, in the current colour.
static func picture_frame(c: RefCounted, w: float, h: float, mat := "wood_s") -> void:
	var m: CasinoRoomMesh = c.m
	var b := 0.07
	for q: Array in [[-w * 0.5 - b, -h * 0.5 - b, w * 0.5 + b, -h * 0.5], [-w * 0.5 - b, h * 0.5, w * 0.5 + b, h * 0.5 + b], [-w * 0.5 - b, -h * 0.5, -w * 0.5, h * 0.5], [w * 0.5, -h * 0.5, w * 0.5 + b, h * 0.5]]:
		m.box(Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.045), mat)
	m.quad(Vector3(-w * 0.5, -h * 0.5, 0.006), Vector3(w * 0.5, -h * 0.5, 0.006), Vector3(w * 0.5, h * 0.5, 0.006), Vector3(-w * 0.5, h * 0.5, 0.006), "wood")


# Sandbags (or toy crates) knee high: 2 m long.
static func barrier(c: RefCounted, w := 2.0, rows := 3) -> void:
	for r in rows:
		for i in int(w / 0.42) - r % 2:
			c.m.col = Color(0.52, 0.45, 0.31) * c.rf(0.85, 1.1)
			c.m.tbox(Vector3(-w * 0.5 + 0.21 + (r % 2) * 0.21 + i * 0.42, 0.09 + r * 0.165, c.rf(-0.02, 0.02)), Vector3(0.44, 0.18, 0.28), "cloth", c.rf(-0.06, 0.06), 0.0, c.rf(-0.04, 0.04))
	c.solid(Vector3(-w * 0.5, 0, -0.16), Vector3(w * 0.5, rows * 0.165, 0.16))


# Things that gather in a room nobody tidied: stacked chairs, boxes, plaster off the ceiling, books, bags, a fallen chair, a bin. Only on empty floor, with
# room to walk round the solid ones.
static func fill(c: RefCounted, kinds: Array, share := 1.0) -> void:
	var m: CasinoRoomMesh = c.m
	for i in int(c.w * c.l / 11.0 * share):
		var kind: String = kinds[i % kinds.size()]
		var solid: bool = kind in ["stack", "boxes", "bin", "crate"]
		var p: Vector2 = c.spot(1.15 if solid else 0.55, 1.3 if solid else 99.0)
		if p == Vector2.INF:
			continue
		c.at(p.x, p.y, c.rf(0, TAU) if not solid else (c.rng.randi_range(0, 3) * PI * 0.5 + c.rf(-0.25, 0.25)))
		var base: Transform3D = m.frame
		match kind:
			"stack":
				var tint: Color = c.pick(PLASTICS)
				for j in c.rng.randi_range(3, 5):
					m.frame = base * Transform3D(Basis(Vector3.UP, c.rf(-0.06, 0.06)), Vector3(0, j * 0.13, j * 0.012))
					chair(c, tint, false)
				m.frame = base
				c.solid(Vector3(-0.22, 0, -0.25), Vector3(0.22, 1.0, 0.24))
			"boxes":
				box_card(c, Vector3.ZERO, Vector3(0.62, 0.42, 0.5), 0.0, false)
				box_card(c, Vector3(0.06, 0.42, 0.0), Vector3(0.48, 0.34, 0.4), c.rf(-0.3, 0.3))
				box_card(c, Vector3(-0.72, 0, 0.08), Vector3(0.5, 0.36, 0.42), c.rf(-0.4, 0.4))
				c.solid(Vector3(-0.95, 0, -0.25), Vector3(0.31, 0.7, 0.28))
			"crate":
				m.col = Color(0.50, 0.38, 0.24) * c.rf(0.8, 1.1)
				for y in 4:
					for s: float in [-1.0, 1.0]:
						m.box(Vector3(-0.4, 0.03 + y * 0.17, s * 0.3 - 0.012), Vector3(0.4, 0.17 + y * 0.17, s * 0.3 + 0.012), "wood")
						m.box(Vector3(s * 0.4 - 0.012, 0.03 + y * 0.17, -0.3), Vector3(s * 0.4 + 0.012, 0.17 + y * 0.17, 0.3), "wood")
				m.box(Vector3(-0.38, 0.05, -0.28), Vector3(0.38, 0.45, 0.28), "osb")
				c.solid(Vector3(-0.41, 0, -0.31), Vector3(0.41, 0.7, 0.31))
			"bin":
				m.col = Color(0.32, 0.34, 0.33)
				m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.16, 0), Vector2(0.20, 0.55), Vector2(0.21, 0.57), Vector2(0.185, 0.57), Vector2(0.17, 0.3), Vector2(0.001, 0.3)]), 14, "metal")
				m.col = Color(0.70, 0.67, 0.58)
				for j in 6:
					m.tbox(Vector3(c.rf(-0.1, 0.1), 0.45 + j * 0.025, c.rf(-0.1, 0.1)), Vector3(0.16, 0.02, 0.12), "card", c.rf(0, 3), c.rf(-0.6, 0.6), c.rf(-0.6, 0.6))
				c.solid(Vector3(-0.18, 0, -0.18), Vector3(0.18, 0.55, 0.18))
			"plaster":
				for j in 11:
					m.col = Color(0.66, 0.63, 0.55) * c.rf(0.75, 1.05)
					var q: Vector2 = Vector2(c.rf(-1, 1), c.rf(-1, 1)) * c.rf(0.2, 0.75)
					m.tbox(Vector3(q.x, 0.02 + (0.05 if j < 4 else 0.0), q.y), Vector3(c.rf(0.08, 0.5), 0.03, c.rf(0.08, 0.36)), "plaster", c.rf(0, 3), c.rf(-0.15, 0.15), c.rf(-0.15, 0.15))
			"books":
				for j in 7:
					book(c, Vector3(c.rf(-0.1, 0.1) if j < 4 else c.rf(-0.6, 0.6), j * 0.034 if j < 4 else 0.0, c.rf(-0.06, 0.06) if j < 4 else c.rf(-0.6, 0.6)), c.rf(-0.3, 0.3) if j < 4 else c.rf(0, 6))
			"bag":
				m.col = c.pick(PLASTICS)
				m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 0), Vector2(0.20, 0.08), Vector2(0.17, 0.30), Vector2(0.06, 0.42), Vector2(0.001, 0.43)]), 9, "cloth")
				m.col = m.col * 0.6
				pipe(c, [Vector3(0.08, 0.4, 0.05), Vector3(0.26, 0.3, 0.14), Vector3(0.3, 0.03, 0.2), Vector3(0.14, 0.04, 0.2)], 0.012, "cloth", 4)
				for j in 3:
					sheet(c, Vector3(c.rf(-0.5, 0.5), 0.008 + j * 0.001, c.rf(0.2, 0.6)), 40 + c.rng.randi_range(0, 7), 0.2, c.rf(0, 6))
			"chair":
				m.frame = base * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) if i % 2 else Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.25, 0))
				chair(c, c.pick(PLASTICS), false)
			"papers":
				for j in 9:
					sheet(c, Vector3(c.rf(-0.6, 0.6), 0.007 + j * 0.0008, c.rf(-0.6, 0.6)), c.pick([40, 41, 42, 43, 44, 45, 46, 47, 7, 19, 28]), c.rf(0.18, 0.26), c.rf(0, 6))
