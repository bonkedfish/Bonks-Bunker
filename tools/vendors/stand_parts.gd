# StandParts - D-222 the pieces the vendors' stands share: pop-up canopy, tables with cloths, crates, coolers, sandbags, shelves, tyres,
# buckets, jars, chalkboards, signs, a lantern, a generator. Every piece is drawn at a place of its own in stand metres. Tool time only.
# Depends on: StandMesh.
extends RefCounted

const M := preload("res://tools/vendors/stand_mesh.gd")

const WOOD := Color(0.62, 0.48, 0.33)
const OLD_WOOD := Color(0.52, 0.46, 0.39)
const GREY := Color(0.5, 0.51, 0.52)
const DARK := Color(0.13, 0.13, 0.14)
const CREAM := Color(0.86, 0.81, 0.7)
const OLIVE := Color(0.33, 0.35, 0.24)


# Dirt on cloth: darker in patches and toward the edge, bleached on top. seed = another cloth.
static func soiled(c: Color, u: float, v: float, sd: float, low := 0.25) -> Color:
	var a := sin(u * 11.3 + sd) * sin(v * 7.9 + sd * 1.7) + 0.6 * sin(u * 27.1 + v * 19.0 + sd * 3.1)
	var f := 0.94 + 0.05 * a - low * smoothstep(0.78, 1.0, v)
	return Color(clampf(c.r * f, 0, 1), clampf(c.g * f * 0.985, 0, 1), clampf(c.b * f * 0.95, 0, 1))


# A pop-up canopy (half width h, depth d): four telescope legs, scissor lattice under the eaves, cloth sagging between the ribs, a wavy valance.
# paint(side, u, v) -> colour; side 0 front, 1 right, 2 back, 3 left; u along the eave, v from peak to eave. torn = one corner hangs down.
static func canopy(m: M, h: float, d: float, eave: float, peak: float, paint: Callable, valance: Callable, torn := true) -> void:
	var c := [Vector3(-h, eave, -d), Vector3(h, eave, -d), Vector3(h, eave, d), Vector3(-h, eave, d)]
	for p: Vector3 in c:
		var out := Vector3(signf(p.x), 0, signf(p.z))
		m.tint(Color(0.72, 0.73, 0.74))
		m.box(Vector3(p.x - 0.021, 0.9, p.z - 0.021), Vector3(p.x + 0.021, eave - 0.02, p.z + 0.021), "metal")
		m.tint(Color(0.6, 0.61, 0.62))
		m.box(Vector3(p.x - 0.028, -0.3, p.z - 0.028), Vector3(p.x + 0.028, 1.0, p.z + 0.028), "metal")
		m.tint(DARK)
		m.box(Vector3(p.x - 0.034, 0.96, p.z - 0.034), Vector3(p.x + 0.034, 1.04, p.z + 0.034), "plastic")
		m.box(Vector3(p.x - 0.036, eave - 0.1, p.z - 0.036), Vector3(p.x + 0.036, eave - 0.02, p.z + 0.036), "plastic")
		m.tint(GREY)
		m.box(p * Vector3(1, 0, 1) - Vector3(0.07, 0, 0.07), p * Vector3(1, 0, 1) + Vector3(0.07, 0.012, 0.07), "steel")
		# weight on the foot: sandbag over it
		sandbag(m, Vector3(p.x, 0.02, p.z) + out * 0.09, 45.0 * signf(p.x * p.z), 0.42, Color(0.55, 0.5, 0.37))
		m.solid(Vector3(p.x, eave * 0.5, p.z), Vector3(0.09, eave, 0.09))
	for i in 4:  # lattice under each eave
		var a: Vector3 = c[i] - Vector3(0, 0.05, 0)
		var b: Vector3 = c[(i + 1) % 4] - Vector3(0, 0.05, 0)
		m.tint(Color(0.66, 0.67, 0.68))
		for k in 4:
			var p := a.lerp(b, k / 4.0)
			var q := a.lerp(b, (k + 1) / 4.0)
			m.bar(p, q - Vector3(0, 0.26, 0), 0.02, "metal", 0.012)
			m.bar(p - Vector3(0, 0.26, 0), q, 0.02, "metal", 0.012)
	var top := Vector3(0, peak, 0)
	m.tint(Color(0.7, 0.7, 0.7))
	m.pipe(Vector3(0, eave - 0.2, 0), top - Vector3(0, 0.05, 0), 0.02, "metal")
	for p: Vector3 in c:
		m.pipe(Vector3(0, eave - 0.2, 0), p - Vector3(0, 0.1, 0), 0.012, "metal", 5)
		m.pipe(top - Vector3(0, 0.05, 0), p - Vector3(0, 0.015, 0), 0.014, "metal", 5)
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var nrm := ((b - a).cross(Vector3.UP)).normalized()
		var side := i
		# roof panel: tight at the ribs, sagging between them, small folds running down from the peak
		var roof := func(u: float, v: float) -> Vector3:
			var e := a.lerp(b, u)
			var p := top.lerp(e, v)
			var free := sin(PI * u) * v
			p.y -= 0.075 * free * (1.15 - v * 0.55)
			p.y += 0.009 * sin(u * 31.0 + side) * (1.0 - v) * v * 4.0 + 0.006 * sin(u * 17.0 + v * 9.0 + side * 2.0) * free
			return p + Vector3(0, 0.018, 0)
		m.cloth(roof, 18, 8, "cloth", func(u: float, v: float) -> Color: return paint.call(side, u, v))
		var hang := func(u: float, v: float) -> Vector3:
			var e := a.lerp(b, u) + Vector3(0, 0.018, 0)
			var wave := sin(u * 34.0 + side * 1.3) * 0.016 + sin(u * 13.0 + side) * 0.02
			var drop := 0.26 - 0.035 * absf(sin(u * PI * 9.0))
			var p := e + Vector3(0, -drop * v, 0) - nrm * (0.012 + wave * v) * -1.0
			if torn and side == 0 and u > 0.9:  # the corner has come off its hook
				p += Vector3(0, -0.22 * (u - 0.9) * 10.0 * v, 0) + nrm * 0.05 * v * (u - 0.9) * 10.0
			return p
		m.cloth(hang, 36, 3, "cloth", func(u: float, v: float) -> Color: return valance.call(side, u, v))


# A folding table under a cloth that hangs to the ground in front and halfway at the sides. s = [width, height, depth].
static func table_cloth(m: M, at: Vector3, s: Vector3, paint: Callable, front_to := 0.06, back_open := true) -> void:
	m.push(at)
	m.tint(OLD_WOOD)
	m.box(Vector3(-s.x * 0.5, s.y - 0.035, -s.z * 0.5), Vector3(s.x * 0.5, s.y - 0.004, s.z * 0.5), "wood")
	m.tint(GREY)
	for x: float in [-s.x * 0.42, s.x * 0.42]:
		for z: float in [-s.z * 0.38, s.z * 0.38]:
			m.pipe(Vector3(x, -0.12, z), Vector3(x, s.y - 0.03, z * 0.9), 0.013, "metal", 6)
		m.pipe(Vector3(x, 0.22, -s.z * 0.37), Vector3(x, 0.22, s.z * 0.37), 0.01, "metal", 5)
	var top := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * (s.x + 0.012), s.y + 0.002 * sin(u * 40.0) * sin(v * 9.0), (v - 0.5) * (s.z + 0.012))
	m.cloth(top, 20, 6, "cloth", func(u: float, v: float) -> Color: return paint.call(u, v * 0.4))
	var front := func(u: float, v: float) -> Vector3:
		var f := sin(u * s.x * 21.0) * 0.022 + sin(u * s.x * 8.3 + 1.0) * 0.018
		return Vector3((u - 0.5) * (s.x + 0.012) * (1.0 + 0.012 * v), lerpf(s.y, front_to + 0.02 * sin(u * 23.0), v), -s.z * 0.5 - 0.008 - (0.035 + f) * smoothstep(0.0, 0.5, v))
	m.cloth(front, 64, 7, "cloth", func(u: float, v: float) -> Color: return paint.call(u, 0.4 + v * 0.6))
	for sx: float in [-1.0, 1.0]:
		var side := func(u: float, v: float) -> Vector3:
			var f := sin(u * s.z * 24.0 + sx) * 0.02
			return Vector3(sx * (s.x * 0.5 + 0.008 + (0.03 + f) * smoothstep(0.0, 0.5, v)), lerpf(s.y, front_to + 0.22 * u + 0.02 * sin(u * 9.0), v), (u - 0.5) * (s.z + 0.012))
		m.cloth(side, 16, 6, "cloth", func(u: float, v: float) -> Color: return paint.call(u * 0.25, 0.4 + v * 0.6))
	if not back_open:
		m.tint(OLD_WOOD)
	m.solid(Vector3(0, s.y * 0.5, 0), Vector3(s.x + 0.04, s.y, s.z + 0.04))
	m.pop()


static func sandbag(m: M, at: Vector3, yaw := 0.0, w := 0.5, c := Color(0.55, 0.5, 0.37)) -> void:
	m.tint(c, 0.12)
	m.soft(at + Vector3(0, 0.07, 0), Vector3(w, 0.15, w * 0.56), 0.07, "cloth", yaw + m.rng.randf_range(-6, 6), 0, m.rng.randf_range(-2, 2), 2)


# A slatted crate, open on top. s = size.
static func crate(m: M, at: Vector3, s: Vector3, yaw := 0.0, c := WOOD, name_text := "") -> void:
	m.push(at, yaw)
	var t := 0.014
	var h := s * 0.5
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.tint(c * 0.9)
			m.box(Vector3(x * h.x - 0.018, 0, z * h.z - 0.018), Vector3(x * h.x + 0.018, s.y, z * h.z + 0.018), "wood")
	var n := maxi(2, roundi(s.y / 0.11))
	for k in n:
		var y0 := s.y * k / n + 0.008
		var y1 := s.y * (k + 1) / n - 0.008
		for z: float in [-1.0, 1.0]:
			m.tint(c, 0.16)
			m.box(Vector3(-h.x - t, y0, z * (h.z + 0.02) - t * 0.5), Vector3(h.x + t, y1, z * (h.z + 0.02) + t * 0.5), "wood")
		for x: float in [-1.0, 1.0]:
			m.tint(c, 0.16)
			m.box(Vector3(x * (h.x + 0.02) - t * 0.5, y0, -h.z), Vector3(x * (h.x + 0.02) + t * 0.5, y1, h.z), "wood")
	m.tint(c * 0.55)
	m.box(Vector3(-h.x, 0.01, -h.z), Vector3(h.x, 0.03, h.z), "wood")
	if name_text != "":
		m.col = Color(0.14, 0.12, 0.1)
		m.words(name_text, "stencil", s.y * 0.26, Vector3(0, s.y * 0.5, -h.z - 0.03), 180.0, 0, 0, s.x * 0.84)
	m.pop()


# A picnic cooler, 0.72 x 0.46 x 0.45; lid open (degrees) shows what is in it.
static func cooler(m: M, at: Vector3, yaw: float, c: Color, open_deg := 0.0) -> void:
	m.push(at, yaw)
	m.tint(c, 0.03)
	m.soft(Vector3(0, 0.2, 0), Vector3(0.72, 0.4, 0.44), 0.035, "plastic")
	m.tint(c * 0.8)
	for x: float in [-0.365, 0.365]:  # handles
		m.box(Vector3(x - 0.015, 0.24, -0.1), Vector3(x + 0.015, 0.3, 0.1), "plastic")
	m.tint(CREAM)
	m.turned(Vector3(0.3, 0.05, -0.225), [[0.0, 0.0], [0.018, 0.002], [0.018, 0.02]], "plastic", 8)
	m.box(Vector3(-0.05, 0.33, -0.236), Vector3(0.05, 0.42, -0.219), "plastic")
	m.push(Vector3(0, 0.4, 0.22), 0.0, open_deg)
	m.tint(Color(0.88, 0.86, 0.8), 0.03)
	m.soft(Vector3(0, 0.035, -0.225), Vector3(0.735, 0.075, 0.46), 0.03, "plastic")
	m.pop()
	if open_deg != 0.0:
		m.tint(Color(0.82, 0.86, 0.88))
		m.box(Vector3(-0.32, 0.395, -0.18), Vector3(0.32, 0.403, 0.18), "plastic")
	m.solid(Vector3(0, 0.24, 0), Vector3(0.75, 0.48, 0.48))
	m.pop()


# An A-frame chalkboard with a wooden frame; the lines are real letters in chalk.
static func chalkboard(m: M, at: Vector3, yaw: float, title: String, lines: Array, w := 0.68, h := 1.08) -> void:
	m.push(at, yaw)
	for sg: float in [-1.0, 1.0]:
		m.push(Vector3(0, 0, sg * 0.2), 0.0, sg * 10.5)
		m.tint(Color(0.17, 0.2, 0.18), 0.04)
		m.box(Vector3(-w * 0.5, 0.12, -0.008), Vector3(w * 0.5, h, 0.008), "board")
		m.tint(WOOD * 0.85)
		for x: float in [-w * 0.5, w * 0.5]:
			m.box(Vector3(x - 0.025, -0.03, -0.016), Vector3(x + 0.025, h + 0.03, 0.016), "wood")
		for y: float in [0.12, h]:
			m.tint(WOOD * 0.85)
			m.box(Vector3(-w * 0.5, y - 0.025, -0.014), Vector3(w * 0.5, y + 0.025, 0.014), "wood")
		if sg < 0.0:
			m.col = Color(0.95, 0.86, 0.5)
			m.words(title, "marker", 0.062, Vector3(0, h - 0.11, -0.011))
			var y := h - 0.23
			for l: String in lines:
				m.col = Color(0.9, 0.9, 0.86) if not l.begins_with("*") else Color(0.95, 0.62, 0.55)
				if l != "":
					m.words(l.trim_prefix("*"), "marker", 0.04, Vector3(m.rng.randf_range(-0.012, 0.012), y, -0.011), 180.0, 0.0, m.rng.randf_range(-1.2, 1.2), w * 0.84)
				y -= 0.083
		m.pop()
	m.tint(GREY)
	m.pipe(Vector3(-w * 0.5, 0.4, -0.14), Vector3(-w * 0.5, 0.4, 0.14), 0.004, "steel", 4)
	m.tint(Color(0.95, 0.95, 0.92))
	m.box(Vector3(0.1, 0.145, -0.19), Vector3(0.17, 0.157, -0.178), "paper")
	m.solid(Vector3(0, h * 0.5, 0), Vector3(w + 0.06, h, 0.44))
	m.pop()


# A plank sign: weathered boards, words painted on. w x h, thickness 2 cm, front to -z at `at`.
static func plank_sign(m: M, at: Vector3, w: float, h: float, back: Color, text: String, font: String, cap: float, ink: Color, sub := "", yaw := 0.0, pitch := 0.0, roll := 0.0, mat := "painted") -> void:
	m.push(at, yaw, pitch, roll)
	var n := maxi(1, roundi(h / 0.16))
	for k in n:
		var y0 := -h * 0.5 + h * k / n
		m.tint(back, 0.09)
		var j := m.rng.randf_range(-0.02, 0.02)
		m.box(Vector3(-w * 0.5 + j, y0 + 0.003, -0.011), Vector3(w * 0.5 + m.rng.randf_range(-0.02, 0.02), y0 + h / n - 0.003, 0.011), mat)
	for x: float in [-w * 0.36, w * 0.36]:
		m.tint(OLD_WOOD)
		m.box(Vector3(x - 0.03, -h * 0.5 - 0.01, 0.011), Vector3(x + 0.03, h * 0.5 + 0.01, 0.033), "wood")
	m.col = ink
	m.words(text, font, cap, Vector3(0, cap * 0.42 if sub != "" else 0.0, -0.02), 180, 0, 0, w * 0.92)
	if sub != "":
		m.words(sub, "oswald", cap * 0.36, Vector3(0, -h * 0.5 + cap * 0.44, -0.02), 180, 0, 0, w * 0.86)
	m.pop()


# A bucket (r 0.15, h 0.3) with a wire handle.
static func bucket(m: M, at: Vector3, c: Color, r := 0.14, h := 0.28) -> void:
	m.push(at, m.rng.randf_range(0, 360))
	m.tint(c)
	m.turned(Vector3.ZERO, [[r * 0.78, 0.0], [r, h], [r + 0.008, h], [r + 0.008, h - 0.02]], "plastic", 14)
	m.tint(c * 0.5)
	m.turned(Vector3.ZERO, [[r * 0.98, h * 0.8], [0.0, h * 0.81]], "plastic", 14)
	m.tint(GREY)
	var p := PackedVector3Array()
	for i in 9:
		var t := PI * i / 8.0
		p.append(Vector3(cos(t) * r, h - 0.02 - sin(t) * r * 0.75, -r * 0.6 * sin(t) - 0.01))
	m.tube(p, 0.003, "steel", 4)
	m.pop()


# A glass jar with a lid and something in it.
static func jar(m: M, at: Vector3, r: float, h: float, fill: Color, lid: Color, level := 0.7, glow := false) -> void:
	m.col = fill
	m.turned(at + Vector3(0, 0.004, 0), [[0.0, 0.0], [r * 0.9, 0.0], [r * 0.9, h * level], [0.0, h * level]], "glow" if glow else "shiny", 12)
	m.col = Color.WHITE
	m.turned(at, [[r * 0.8, 0.0], [r, 0.01], [r, h * 0.82], [r * 0.72, h * 0.93], [r * 0.72, h]], "clear", 12)
	m.tint(lid)
	m.turned(at + Vector3(0, h - 0.012, 0), [[r * 0.78, 0.0], [r * 0.78, 0.022], [0.0, 0.024]], "metal", 12)


# Bottles standing together: count along x.
static func bottles(m: M, at: Vector3, n: int, step := 0.075, h := 0.23) -> void:
	for i in n:
		m.col = [Color(0.24, 0.14, 0.06), Color(0.12, 0.26, 0.14), Color(0.3, 0.17, 0.07), Color(0.55, 0.6, 0.56)][m.rng.randi() % 4]
		var p := at + Vector3(i * step, 0, m.rng.randf_range(-0.012, 0.012))
		m.turned(p, [[0.0, 0.0], [0.03, 0.0], [0.031, h * 0.55], [0.013, h * 0.76], [0.012, h * 0.95], [0.014, h * 0.96], [0.014, h], [0.0, h]], "shiny", 9)
		m.col = [CREAM, Color(0.8, 0.3, 0.2), Color(0.85, 0.7, 0.3)][m.rng.randi() % 3]
		m.turned(p, [[0.0317, h * 0.14], [0.0317, h * 0.44]], "paper", 9)


# A tyre lying flat (or standing with roll 90).
static func tyre(m: M, at: Vector3, r := 0.31, w := 0.19, yaw := 0.0, roll := 0.0, rim := true) -> void:
	m.push(at, yaw, 0.0, roll)
	m.tint(Color(0.1, 0.1, 0.1), 0.15)
	m.turned(Vector3.ZERO, [[r * 0.62, 0.015], [r * 0.8, 0.0], [r * 0.95, 0.012], [r, w * 0.2], [r * 0.985, w * 0.22], [r * 0.985, w * 0.46], [r, w * 0.48], [r, w * 0.78],
		[r * 0.95, w - 0.012], [r * 0.8, w], [r * 0.62, w - 0.015], [r * 0.6, w * 0.5], [r * 0.62, 0.015]], "rubber", 24)
	if rim:
		m.tint(Color(0.55, 0.55, 0.56))
		m.turned(Vector3.ZERO, [[r * 0.61, w - 0.03], [r * 0.5, w - 0.05], [r * 0.45, w * 0.55], [r * 0.16, w * 0.6], [r * 0.14, w * 0.78], [0.0, w * 0.78]], "steel", 20)
	m.pop()


# An ammunition tin.
static func ammo_tin(m: M, at: Vector3, yaw := 0.0, text := "", c := OLIVE) -> void:
	m.push(at, yaw)
	m.tint(c)
	m.box(Vector3(-0.14, 0, -0.075), Vector3(0.14, 0.16, 0.075), "metal")
	m.tint(c * 0.9)
	m.box(Vector3(-0.146, 0.16, -0.08), Vector3(0.146, 0.185, 0.08), "metal")
	m.box(Vector3(0.14, 0.07, -0.02), Vector3(0.15, 0.17, 0.02), "metal")
	m.tint(GREY * 0.7)
	m.tube(PackedVector3Array([Vector3(-0.05, 0.186, 0), Vector3(-0.045, 0.21, 0), Vector3(0.045, 0.21, 0), Vector3(0.05, 0.186, 0)]), 0.005, "steel", 4)
	if text != "":
		m.col = Color(0.9, 0.78, 0.3)
		m.words(text, "stencil", 0.034, Vector3(0, 0.085, -0.0765), 180, 0, 0, 0.22)
	m.pop()


# Steel shelves: uprights and boards, s = [width, height, depth], levels = heights of the boards.
static func rack(m: M, at: Vector3, s: Vector3, levels: Array, yaw := 0.0, c := GREY, board := "metal") -> void:
	m.push(at, yaw)
	for x: float in [-s.x * 0.5, s.x * 0.5]:
		for z: float in [-s.z * 0.5, s.z * 0.5]:
			m.tint(c)
			m.box(Vector3(x - 0.018, -0.06, z - 0.018), Vector3(x + 0.018, s.y, z + 0.018), "metal" if board == "metal" else "wood")
	for y: float in levels:
		m.tint(c * (1.0 if board == "metal" else 1.05))
		m.box(Vector3(-s.x * 0.5 - 0.01, y - 0.025, -s.z * 0.5 - 0.01), Vector3(s.x * 0.5 + 0.01, y, s.z * 0.5 + 0.01), board)
	m.solid(Vector3(0, s.y * 0.5, 0), Vector3(s.x + 0.04, s.y, s.z + 0.04))
	m.pop()


# A hurricane lantern (its glass is a bulb: it burns at night).
static func lantern(m: M, at: Vector3, c := Color(0.45, 0.12, 0.08)) -> void:
	m.tint(c)
	m.turned(at, [[0.0, 0.0], [0.075, 0.0], [0.08, 0.02], [0.07, 0.045], [0.04, 0.06], [0.042, 0.075]], "metal", 12)
	m.turned(at + Vector3(0, 0.19, 0), [[0.045, 0.0], [0.05, 0.015], [0.03, 0.045], [0.032, 0.06], [0.0, 0.065]], "metal", 12)
	m.col = Color(0.9, 0.85, 0.7)
	m.turned(at + Vector3(0, 0.075, 0), [[0.036, 0.0], [0.048, 0.04], [0.045, 0.08], [0.034, 0.115]], "Bulbs", 10)
	m.tint(GREY * 0.7)
	for x: float in [-1.0, 1.0]:
		m.tube(PackedVector3Array([at + Vector3(x * 0.075, 0.02, 0), at + Vector3(x * 0.082, 0.12, 0), at + Vector3(x * 0.05, 0.21, 0)]), 0.005, "steel", 4)
	m.tube(PackedVector3Array([at + Vector3(-0.05, 0.22, 0), at + Vector3(-0.045, 0.3, 0), at + Vector3(0, 0.33, 0), at + Vector3(0.045, 0.3, 0), at + Vector3(0.05, 0.22, 0)]), 0.003, "steel", 4)


# A cash box with caps in it, and a jar for tips.
static func till(m: M, at: Vector3, yaw := 0.0) -> void:
	m.push(at, yaw)
	m.tint(Color(0.22, 0.3, 0.26))
	m.box(Vector3(-0.14, 0, -0.1), Vector3(0.14, 0.05, 0.1), "metal")
	m.push(Vector3(0, 0.05, 0.1), 0, 105)
	m.box(Vector3(-0.14, 0, -0.2), Vector3(0.14, 0.03, 0.0), "metal")
	m.pop()
	for i in 34:
		m.col = [Color(0.75, 0.6, 0.25), Color(0.7, 0.2, 0.15), Color(0.7, 0.7, 0.7), Color(0.2, 0.35, 0.55)][m.rng.randi() % 4]
		m.push(Vector3(m.rng.randf_range(-0.12, 0.12), 0.05 + m.rng.randf_range(0, 0.012), m.rng.randf_range(-0.08, 0.08)), m.rng.randf_range(0, 360), m.rng.randf_range(-25, 25))
		m.turned(Vector3.ZERO, [[0.0165, 0.0], [0.0145, 0.006], [0.0, 0.0065]], "shiny", 8)
		m.pop()
	m.pop()


# A small petrol generator: frame, tank, engine, pull cord; its cable runs to `to`.
static func generator(m: M, at: Vector3, yaw: float, to: Vector3) -> void:
	m.push(at, yaw)
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.2, 0.2]:
			m.tint(Color(0.55, 0.13, 0.08))
			m.pipe(Vector3(x, 0, z), Vector3(x, 0.46, z), 0.013, "metal")
	for y: float in [0.03, 0.46]:
		for z: float in [-0.2, 0.2]:
			m.pipe(Vector3(-0.3, y, z), Vector3(0.3, y, z), 0.013, "metal")
		for x: float in [-0.3, 0.3]:
			m.pipe(Vector3(x, y, -0.2), Vector3(x, y, 0.2), 0.013, "metal")
	m.tint(Color(0.62, 0.16, 0.1))
	m.soft(Vector3(0, 0.38, 0), Vector3(0.54, 0.15, 0.36), 0.05, "metal")
	m.tint(DARK)
	m.turned(Vector3(0.1, 0.453, 0), [[0.035, 0.0], [0.035, 0.02], [0.0, 0.022]], "plastic", 10)
	m.tint(Color(0.32, 0.32, 0.33))
	m.box(Vector3(-0.2, 0.05, -0.13), Vector3(0.05, 0.29, 0.13), "steel")
	for k in 6:
		m.box(Vector3(-0.215, 0.08 + k * 0.033, -0.145), Vector3(0.065, 0.09 + k * 0.033, 0.145), "steel")
	m.tint(DARK)
	m.box(Vector3(0.08, 0.08, -0.15), Vector3(0.27, 0.28, 0.14), "plastic")
	m.solid(Vector3(0, 0.24, 0), Vector3(0.64, 0.48, 0.44))
	m.pop()
	var a := at + Vector3(0, 0.12, 0)
	m.tint(Color(0.75, 0.35, 0.08))
	m.tube(PackedVector3Array([a, Vector3(lerpf(at.x, to.x, 0.3), 0.012, lerpf(at.z, to.z, 0.3) + 0.08), Vector3(lerpf(at.x, to.x, 0.7), 0.012, lerpf(at.z, to.z, 0.7) - 0.06), Vector3(to.x, 0.02, to.z), to]), 0.007, "rubber", 5)
