# KhsSkin - D-218 the inside surfaces of one room: walls with holes, wainscot, rails and skirting, floor, ceiling with missing tiles, window frames with
# sills and blinds, door frames and leaves, the plate beside the door. Every room's own colours and materials: data/landmarks/kearney_high_looks.json.
# Depends on: KhsCtx, KhsPlan.
extends RefCounted


static func build(c: RefCounted, look: Dictionary) -> void:
	var top: float = c.ceil_y
	for s: String in ["n", "s", "w", "e"]:
		c.on(s, 0.0)
		var L: float = c.wall_len(s)
		var hs: Array[Rect2] = c.holes(s)
		if absf(_open_width(hs) - L) < 0.4:
			continue
		var dado: Array = look.get("dado", [])
		var v := 0.0
		if not dado.is_empty():  # [material, colour, height, rail colour]
			v = float(dado[2])
			c.m.col = col(dado[1])
			face(c.m, 0.0, L, 0.0, v, hs, dado[0])
			c.m.col = col(dado[3])
			rail(c.m, L, v - 0.03, 0.06, 0.03, hs, "wood" if str(dado[0]) == "panel" else "trim")
		c.m.col = col(look.wall[1])
		face(c.m, 0.0, L, v, top + 0.02, hs, look.wall[0])
		c.m.col = col(look.get("skirt", [0.10, 0.09, 0.08]))
		rail(c.m, L, 0.0, 0.11, 0.018, hs, "trim")
		_frames(c, s, look)
	_floor(c, look)
	_ceiling(c, look)


static func col(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


static func _open_width(hs: Array[Rect2]) -> float:
	var t := 0.0
	for h in hs:
		if h.size.y > 3.2:
			t += h.size.x
	return t


# A wall from u0..u1, v0..v1 in the pen's frame with rectangular holes.
static func face(m: CasinoRoomMesh, u0: float, u1: float, v0: float, v1: float, hs: Array[Rect2], mat: String, z := 0.0) -> void:
	var cuts := [u0, u1]
	for h in hs:
		for x: float in [h.position.x, h.end.x]:
			if x > u0 + 0.001 and x < u1 - 0.001 and not cuts.has(x):
				cuts.append(x)
	cuts.sort()
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.002:
			continue
		var spans := [[v0, v1]]
		for h in hs:
			if h.position.x < (a + b) * 0.5 and h.end.x > (a + b) * 0.5:
				var next := []
				for sp: Array in spans:
					if h.position.y > sp[0]:
						next.append([sp[0], minf(sp[1], h.position.y)])
					if h.end.y < sp[1]:
						next.append([maxf(sp[0], h.end.y), sp[1]])
				spans = next
		for sp: Array in spans:
			if sp[1] - sp[0] > 0.002:
				m.quad(Vector3(a, sp[0], z), Vector3(b, sp[0], z), Vector3(b, sp[1], z), Vector3(a, sp[1], z), mat, Rect2(a, -sp[1], b - a, sp[1] - sp[0]))


# A strip that stands out of the wall (skirting, chair rail), broken at holes.
static func rail(m: CasinoRoomMesh, L: float, v: float, h: float, out: float, hs: Array[Rect2], mat: String) -> void:
	var at := 0.0
	var hh := hs.filter(func(r: Rect2) -> bool: return r.position.y < v + h and r.end.y > v)
	hh.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	for r: Rect2 in hh + [Rect2(L, 0, 0.1, 1)]:
		var e := minf(r.position.x, L)
		if e - at > 0.02:
			m.quad(Vector3(at, v, out), Vector3(e, v, out), Vector3(e, v + h, out), Vector3(at, v + h, out), mat)
			m.quad(Vector3(at, v + h, out), Vector3(e, v + h, out), Vector3(e, v + h, 0), Vector3(at, v + h, 0), mat)
			if v > 0.3:
				m.quad(Vector3(at, v, 0), Vector3(e, v, 0), Vector3(e, v, out), Vector3(at, v, out), mat)
		at = maxf(at, r.end.x)


static func _frames(c: RefCounted, side: String, look: Dictionary) -> void:
	var line: Array = c.plan.line(c.id, side)
	var trim: Color = col(look.get("trim", [0.30, 0.31, 0.32]))
	for lv: String in ["G", "U"]:
		if not c.plan.has(c.id, lv):
			continue
		var y := (0.0 if lv == "G" else 4.2) if c.room.level == "GU" else 0.0
		for o: Array in c.plan.holes(line, lv):
			var kind := str(o[6])
			var w := float(o[3])
			var h := float(o[4])
			c.on(side, c.to_u(side, o[2]) - w * 0.5, y)
			c.m.col = trim
			if kind == "none":
				continue
			if kind == "hole":
				_blown(c, w, h)
				continue
			var v0 := 1.05 if kind in ["counter", "booth_window"] else 0.0
			reveal(c.m, w, h, v0, 0.15, "trim")
			casing(c.m, w, h, v0, 0.07, 0.025)
			if kind == "rail":
				_gallery_rail(c, w)
			if kind == "door" and c.room.kind != "hall":
				leaves(c, w, h, look.get("door", [0.46, 0.30, 0.17]))
				_plate(c)
			if kind == "gym" and c.room.kind == "hall":
				leaves(c, w, h, [0.16, 0.24, 0.46], 2.8)
	for a: Array in c.plan.windows(c.id, side):
		c.on(side, c.to_u(side, a[0]) - float(a[1]) * 0.5, float(a[2]) - c.fy)
		c.m.col = trim
		window(c, float(a[1]), float(a[3]) - float(a[2]))


# The inside faces of a hole through half the wall (depth d behind the face).
static func reveal(m: CasinoRoomMesh, w: float, h: float, v0: float, d: float, mat: String) -> void:
	m.quad(Vector3(0, v0, 0), Vector3(0, v0, -d), Vector3(0, h, -d), Vector3(0, h, 0), mat)
	m.quad(Vector3(w, v0, -d), Vector3(w, v0, 0), Vector3(w, h, 0), Vector3(w, h, -d), mat)
	m.quad(Vector3(0, h, 0), Vector3(0, h, -d), Vector3(w, h, -d), Vector3(w, h, 0), mat)
	m.quad(Vector3(0, v0 + 0.004, 0), Vector3(w, v0 + 0.004, 0), Vector3(w, v0 + 0.004, -d), Vector3(0, v0 + 0.004, -d), mat)


# Frame round a hole, standing `out` from the wall.
static func casing(m: CasinoRoomMesh, w: float, h: float, v0: float, b: float, out: float, mat := "trim") -> void:
	m.box(Vector3(-b, v0, 0), Vector3(0, h + b, out), mat, false)
	m.box(Vector3(w, v0, 0), Vector3(w + b, h + b, out), mat, false)
	m.box(Vector3(0, h, 0), Vector3(w, h + b, out), mat)
	if v0 > 0.0:
		m.box(Vector3(-b, v0 - b, 0), Vector3(w + b, v0, out * 2.0), mat)


# A window from inside: reveal, sill, aluminium bars, sometimes a blind (whole, crooked or down to a few slats), sometimes planks.
static func window(c: RefCounted, w: float, h: float) -> void:
	var m: CasinoRoomMesh = c.m
	reveal(m, w, h, 0.0, 0.1, "trim")
	m.box(Vector3(-0.06, -0.05, -0.02), Vector3(w + 0.06, 0.006, 0.12), "trim")
	m.col = Color(0.42, 0.42, 0.40)
	var n := maxi(1, roundi(w / 1.1))
	for i in n + 1:
		var x := clampf(w * i / n, 0.025, w - 0.025)
		m.box(Vector3(x - 0.025, 0, -0.1), Vector3(x + 0.025, h, -0.055), "metal", false)
	for y: float in ([0.0, h - 0.05] if h < 1.2 else [0.0, h * 0.36, h - 0.05]):
		m.box(Vector3(0, y, -0.1), Vector3(w, y + 0.05, -0.05), "metal")
	var r: float = c.rng.randf()
	if h > 3.0 or c.room.kind == "stair":
		return
	if r < 0.42:
		var drop: float = h * c.rf(0.15, 0.6)
		var tilt: float = c.rf(-0.02, 0.02) if r > 0.12 else c.rf(-0.16, 0.16)
		m.col = Color(0.70, 0.66, 0.54)
		m.box(Vector3(0.02, h - 0.06, -0.04), Vector3(w - 0.02, h, 0.02), "plastic")
		for i in int(drop / 0.055):
			if c.chance(0.07):
				continue
			var y := h - 0.09 - i * 0.055
			var s := tilt * w * 0.5 * float(i) / maxf(1.0, drop / 0.055)
			m.quad(Vector3(0.03, y - 0.028 - s, 0.0), Vector3(w - 0.03, y - 0.028 + s, 0.0), Vector3(w - 0.03, y + 0.012 + s, -0.03), Vector3(0.03, y + 0.012 - s, -0.03), "plastic")
	elif r > 0.88:
		planks(c, w, h, 3 + int(r * 100) % 2)
	m.col = Color.WHITE


static func planks(c: RefCounted, w: float, h: float, n: int, z := 0.035) -> void:
	for i in n:
		c.m.col = Color(0.62, 0.50, 0.36) * c.rf(0.7, 1.1)
		c.m.tbox(Vector3(w * 0.5 + c.rf(-0.1, 0.1), h * (i + 0.5) / n + c.rf(-0.08, 0.08), z), Vector3(w + c.rf(0.15, 0.5), 0.17, 0.03), "wood", 0.0, 0.0, c.rf(-0.12, 0.12))


# Two leaves of a door-and-a-half standing open into the room; the pen is at the hole's bottom left corner.
static func leaves(c: RefCounted, w: float, h: float, wood: Array, turn := 0.0) -> void:
	var keep: Transform3D = c.m.frame
	for s: float in [0.0, 1.0]:
		var lw := w * (0.5 if w > 2.2 else (0.58 if s == 0.0 else 0.42)) - 0.02
		var a: float = turn if turn > 0.0 else c.rf(1.9, 2.75)
		if turn == 0.0 and c.chance(0.12):
			continue  # this leaf is gone
		c.m.frame = keep * Transform3D(Basis(Vector3.UP, -a if s == 0.0 else a), Vector3(w * s, 0, 0.05))
		var d := 1.0 if s == 0.0 else -1.0
		var lo := Vector3(minf(0, d * lw), 0.01, -0.022)
		var hi := Vector3(maxf(0, d * lw), h - 0.02, 0.022)
		var x := d * lw
		c.m.col = col(wood)
		if lw > 0.85:  # glazed panel
			var gx0 := minf(x * 0.62, x * 0.86)
			var gx1 := maxf(x * 0.62, x * 0.86)
			c.m.box(lo, Vector3(hi.x, 1.15, hi.z), "wood")
			c.m.box(Vector3(lo.x, 1.95, lo.z), hi, "wood")
			c.m.box(Vector3(lo.x, 1.15, lo.z), Vector3(gx0, 1.95, hi.z), "wood", false)
			c.m.box(Vector3(gx1, 1.15, lo.z), Vector3(hi.x, 1.95, hi.z), "wood", false)
			c.m.quad(Vector3(gx0, 1.15, 0), Vector3(gx1, 1.15, 0), Vector3(gx1, 1.95, 0), Vector3(gx0, 1.95, 0), "glass")
		else:
			c.m.box(lo, hi, "wood")
		c.m.col = Color(0.55, 0.52, 0.45)
		c.m.box(Vector3(lo.x + 0.05, 0.05, -0.026), Vector3(hi.x - 0.05, 0.28, 0.026), "steel")
		for z: float in [-0.05, 0.05]:
			c.m.tbox(Vector3(x - d * 0.09, 1.02, z), Vector3(0.12, 0.022, 0.022), "steel")
			c.m.tbox(Vector3(x - d * 0.05, 1.02, z * 0.7), Vector3(0.05, 0.16, 0.03), "steel")
	c.m.frame = keep


# The room's plate, on the hall's wall beside the door (drawn by the room, facing the hall).
static func _plate(c: RefCounted) -> void:
	var i: int = c.plan.order.find(c.id)
	var keep: Transform3D = c.m.frame
	c.m.frame = keep * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.42, 1.62, -0.315))
	c.m.col = Color.WHITE
	c.m.quad(Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), Vector3(0.3, 0.15, 0), Vector3(-0.3, 0.15, 0), "signs", c.cell(i, 4, 24))
	c.m.frame = keep


static func _blown(c: RefCounted, w: float, h: float) -> void:
	c.m.col = Color(0.55, 0.52, 0.48)
	reveal(c.m, w, h, 0.0, 0.15, "conc")
	for i in 14:  # ragged block ends round the hole
		var f := (i % 5) / 5.0
		var p := Vector3(0, 0.3 + f * h, 0) if i < 5 else (Vector3(w, 0.3 + f * h, 0) if i < 10 else Vector3((i - 10) * w / 3.0, h, 0))
		c.m.tbox(p, Vector3(c.rf(0.14, 0.38), c.rf(0.12, 0.2), 0.28), "conc", 0.0, 0.0, c.rf(-0.3, 0.3))
	for i in 10:
		c.m.tbox(Vector3((-1.0 if i % 2 else 1.0) * c.rf(0.9, 1.5) + w * 0.5, 0.05, c.rf(0.15, 0.9)), Vector3(c.rf(0.1, 0.35), 0.1, c.rf(0.1, 0.2)), "conc", c.rf(0, 6))


static func _gallery_rail(c: RefCounted, w: float) -> void:
	if c.room.kind != "hall":
		return
	c.m.col = Color(0.16, 0.24, 0.46)
	c.m.box(Vector3(0, 1.05, -0.2), Vector3(w, 1.11, -0.1), "metal")
	c.m.box(Vector3(0, 0.08, -0.17), Vector3(w, 0.12, -0.13), "metal")
	var n := int(w / 0.14)
	for i in n:
		if c.chance(0.05):
			continue
		var x := w * (i + 0.5) / n
		c.m.box(Vector3(x - 0.009, 0.1, -0.16), Vector3(x + 0.009, 1.06, -0.142), "metal", false)


static func _floor(c: RefCounted, look: Dictionary) -> void:
	if not look.has("floor") or look.floor[0] == "none":
		return
	c.world()
	c.m.col = col(look.floor[1])
	var q: Array = c.room.rect
	c.m.flat(q[0], q[1], q[2], q[3], c.fy, look.floor[0])


static func _ceiling(c: RefCounted, look: Dictionary) -> void:
	var a: Array = look.get("ceil", ["ceil", [0.86, 0.85, 0.80]])
	if a[0] == "none":
		return
	c.world()
	c.m.col = col(a[1])
	var y: float = c.fy + c.ceil_y
	c.m.flat(c.x0, c.z0, c.x1, c.z1, y, a[0], true)
	if a[0] != "ceil":
		return
	for i in int(c.w * c.l * 0.035):  # tiles that came down: the dark above and sometimes the tile hanging by a corner
		var x: float = snappedf(c.rf(c.x0 + 0.3, c.x1 - 1.0), 0.61)
		var z: float = snappedf(c.rf(c.z0 + 0.3, c.z1 - 1.0), 0.61)
		c.m.col = Color(0.12, 0.11, 0.10)
		c.m.flat(x + 0.03, z + 0.03, x + 0.58, z + 0.58, y - 0.004, "dark", true)
		if c.chance(0.4):
			c.m.col = Color(0.6, 0.58, 0.52)
			c.m.frame = Transform3D(Basis.from_euler(Vector3(c.rf(0.6, 1.3), 0, 0)), Vector3(x + 0.3, y - 0.24, z + 0.1))
			c.m.box(Vector3(-0.27, -0.01, -0.27), Vector3(0.27, 0.01, 0.27), "plaster")
			c.world()
