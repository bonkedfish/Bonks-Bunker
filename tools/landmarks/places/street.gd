# PlaceStreet - D-224 what stands round a place: the asphalt lot with its stalls and kerbs, sign poles that can be read from the road (cabinets with our own letters, some still lit),
# letters on the wall, drive-through boards and clearance bar, lamp poles, rubbish corner, roof machines, petrol canopy, pumps, price board, propane cage, ice box,
# trolley shelter, flag pole, ladders of stacked pallets, barricades. Zone "out", y 0 = ground. Depends on: PlaceMesh, bars/{fittings, camp, seating}.gd.
extends RefCounted

const F := preload("res://tools/landmarks/bars/fittings.gd")
const Camp := preload("res://tools/landmarks/bars/camp.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const LOT_Y := 0.035


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"lot": _lot(r, o)
		"walk": _walk(r, o)
		"pole_sign": _pole_sign(r, o)
		"monument": _monument(r, o)
		"wall_word": _wall_word(r, o)
		"wall_box": _wall_box(r, o)
		"order_board": _order_board(r, o)
		"clearance": _clearance(r, o)
		"lamp_pole": _lamp_pole(r, o)
		"dumpster": _dumpster(r, o)
		"hvac": _hvac(r, o)
		"canopy": _canopy(r, o)
		"pump": _pump(r, o)
		"price_board": _price_board(r, o)
		"propane": _propane(r, o)
		"ice_box": _ice_box(r, o)
		"flag_pole": _flag_pole(r, o)
		"cart_shelter": _cart_shelter(r, o)
		"cart": cart(r, float(o.get("tilt", 0.0)))
		"pallets": pallets(r, int(o.get("n", 6)))
		"planter": _planter(r, o)
		"bench": _bench(r, o)
		"bin": _bin(r, o)
		"sandbags": F.sandbags(r, [Vector3.ZERO, Vector3(0, 0, float(o.get("w", 3.0)))], int(o.get("rows", 5)))
		"drum": Camp.drum(r, Vector3.ZERO, bool(o.get("lit", true)))
		"tent": Camp._tent(r, Vector3.ZERO, 0.0, Color(0.36, 0.40, 0.26))
		"scrap_wall": Camp._scrap(r, Vector3.ZERO, Vector3(0, 0, float(o.get("w", 4.0))))
		"air_machine": _air(r, o)
		"newspapers": _news(r, o)
		"mark": r.mark(Vector3(0, float(o.get("y", 0.0)), 0), Vector3(0, 0, -1) if not bool(o.get("floor", false)) else Vector3.UP, float(o.w), float(o.get("h", o.w)), int(o.cell))
		"mess": F.mess(r, Vector3(0, LOT_Y, 0), float(o.get("rad", 1.5)), int(o.get("n", 16)))
		"rubble": rubble(r, o)
		"gas_meter": _meter(r, o)
		"downpipe":
			r.c3(o.get("color", [0.6, 0.58, 0.52]))
			r.pipe(Vector3(0, 0.1, -0.08), Vector3(0, float(o.h), -0.08), 0.045, "paint", 7)
		_: return false
	r.plain()
	return true


# The asphalt: rect [x0, z0, x1, z1]; stalls = rows [[x, z, yaw, n]] of painted lines; kerb round the parts named in "kerb" (sides n s w e).
static func _lot(r: PlaceMesh, o: Dictionary) -> void:
	for q: Array in o.rects:
		r.c3(o.get("color", [0.25, 0.245, 0.24]))
		r.level(q, LOT_Y, "asphalt")
		r.k.block(Vector3(q[0], -0.4, q[1]), Vector3(q[2], LOT_Y, q[3]), "")
		r.tint(0.36, 0.35, 0.32)
		for e: Array in [[q[0], q[1], q[2], float(q[1]) + 0.02, 0, -1], [q[0], float(q[3]) - 0.02, q[2], q[3], 0, 1]]:
			r.box(Vector3(e[0], -0.05, e[1]), Vector3(e[2], LOT_Y - 0.002, e[3]), "concrete")
		var a := (float(q[2]) - float(q[0])) * (float(q[3]) - float(q[1]))
		for i in int(a / 60.0) + 2:  # cracks, oil, tyre marks
			var p := Vector3(r.rng.randf_range(q[0], q[2]), LOT_Y, r.rng.randf_range(q[1], q[3]))
			var s := r.rng.randf_range(1.2, 2.8)
			r.mark(Vector3(clampf(p.x, float(q[0]) + s, float(q[2]) - s), LOT_Y, clampf(p.z, float(q[1]) + s, float(q[3]) - s)), Vector3.UP, s, s, [6, 14, 6, 5, 2, 6][i % 6], r.rng.randf() * 360)
	for s: Array in o.get("stalls", []):
		r.push(Vector3(s[0], LOT_Y, s[1]), float(s[2]))
		for i in int(s[3]) + 1:
			if r.rng.randf() < 0.14:
				continue
			r.vary(Color(0.66, 0.64, 0.56), 0.12)
			var x := i * 2.7
			var z0 := r.rng.randf_range(0.0, 0.5)
			var a: Vector3 = Vector3(s[0], 0, s[1]) + Basis(Vector3.UP, deg_to_rad(float(s[2]))) * Vector3(x, 0, 0.3)
			var b: Vector3 = Vector3(s[0], 0, s[1]) + Basis(Vector3.UP, deg_to_rad(float(s[2]))) * Vector3(x, 0, 4.4)
			if not o.rects.any(func(q: Array) -> bool: return _on(q, a)) or not o.rects.any(func(q: Array) -> bool: return _on(q, b)):
				continue  # no paint beside the asphalt
			r.box(Vector3(x - 0.05, 0, z0), Vector3(x + 0.05, 0.003, r.rng.randf_range(3.9, 5.0)), "paint", false)
			if i < int(s[3]) and r.rng.randf() < 0.7:  # wheel stop
				r.vary(Color(0.55, 0.53, 0.48), 0.1)
				r.soft(Vector3(x + 1.35 + r.rng.randf_range(-0.1, 0.1), 0.065, 0.45), Vector3(1.75, 0.13, 0.16), 0.03, "concrete", r.rng.randf_range(-4, 4))
		r.pop()
	for s: Array in o.get("arrows", []):  # drive-through arrows [x, z, yaw]
		r.push(Vector3(s[0], LOT_Y + 0.003, s[1]), float(s[2]))
		r.tint(0.72, 0.62, 0.22)
		r.box(Vector3(-0.09, 0, -0.2), Vector3(0.09, 0.002, 1.2), "paint", false)
		r.face([Vector3(-0.38, 0.002, -0.2), Vector3(0.38, 0.002, -0.2), Vector3(0, 0.002, -1.0)], "paint")
		r.pop()


static func _on(q: Array, p: Vector3) -> bool:
	return p.x > float(q[0]) and p.x < float(q[2]) and p.z > float(q[1]) and p.z < float(q[3])


# A concrete walk / kerb with joints: rects at height y (0.12).
static func _walk(r: PlaceMesh, o: Dictionary) -> void:
	for q: Array in o.rects:
		var y := float(o.get("y", 0.10))
		var W := float(q[2]) - float(q[0])
		var D := float(q[3]) - float(q[1])
		var n := maxi(1, roundi(maxf(W, D) / 1.6))
		for i in n:
			var a := Vector3(q[0], -0.1, q[1])
			var b := Vector3(q[2], y, q[3])
			if W >= D:
				a.x = lerpf(q[0], q[2], float(i) / n) + 0.006; b.x = lerpf(q[0], q[2], float(i + 1) / n) - 0.006
			else:
				a.z = lerpf(q[1], q[3], float(i) / n) + 0.006; b.z = lerpf(q[1], q[3], float(i + 1) / n) - 0.006
			r.vary(Color(0.60, 0.58, 0.53), 0.07)
			r.box(a, b, "concrete", false)
		r.k.block(Vector3(q[0], -0.4, q[1]), Vector3(q[2], y, q[3]), "")


static func _cab(r: PlaceMesh, w: float, h: float, t: float, body: Array, face_c: Array, lit: float) -> void:  # a sign cabinet round the origin (its middle)
	r.c3(body, 0.04)
	r.box(Vector3(-w * 0.5 - 0.09, -h * 0.5 - 0.09, -t * 0.5), Vector3(w * 0.5 + 0.09, h * 0.5 + 0.09, t * 0.5), "alum")
	for s: float in [1.0, -1.0]:
		var n := maxi(1, roundi(w / 1.5))
		for i in n:
			var a := lerpf(-w * 0.5, w * 0.5, float(i) / n) + 0.004
			var b := lerpf(-w * 0.5, w * 0.5, float(i + 1) / n) - 0.004
			var z := s * (t * 0.5 + 0.012)
			var p := [Vector3(a, -h * 0.5, z), Vector3(b, -h * 0.5, z), Vector3(b, h * 0.5, z), Vector3(a, h * 0.5, z)]
			if s < 0.0:
				p = [p[1], p[0], p[3], p[2]]
			if lit >= 0.0 and r.rng.randf() < 0.82:
				var k := 1.45 * r.rng.randf_range(0.9, 1.05)  # the neon shader squares its colour: this looks like the face's own colour with a lamp behind it
				r.col = Color(minf(1.0, pow(face_c[0], 1.1) * k), minf(1.0, pow(face_c[1], 1.1) * k), minf(1.0, pow(face_c[2], 1.1) * k))
				r.uv2 = Vector2(lit if i == n - 1 else 0.0, r.rng.randf() * 6.0)
				r.quad(p[0], p[1], p[2], p[3], "neon", Rect2(0, 0, 1, 1))
				r.uv2 = Vector2.ZERO
			else:
				r.c3(face_c, 0.06)
				r.quad(p[0], p[1], p[2], p[3], "plastic")
	r.plain()


# A sign on a pole. at = its foot (the frame); boards = [{y (middle), w, h, text, font, size (letter height), face, ink, lit, two (second line), size2}], posts 1 | 2.
static func _pole_sign(r: PlaceMesh, o: Dictionary) -> void:
	var H := float(o.h)
	var pc: Array = o.get("pole", [0.40, 0.39, 0.37])
	var gap := float(o.get("gap", 0.0))
	var t := float(o.get("t", 0.42))
	for x: float in ([0.0] if gap <= 0.0 else [-gap * 0.5, gap * 0.5]):
		r.c3(pc, 0.04)
		if gap <= 0.0:
			r.turned(Vector3(x, 0, 0), [[0.24, 0.0], [0.24, 0.05], [0.17, 0.06], [0.16, H * 0.55], [0.13, H * 0.56], [0.12, H]], "paint", 14)
		else:
			r.box(Vector3(x - 0.13, 0, -0.13), Vector3(x + 0.13, H, 0.13), "paint")
		r.solid(Vector3(x, H * 0.5, 0), Vector3(0.36, H, 0.36))
	for b: Dictionary in o.boards:
		r.push(Vector3(float(b.get("x", 0.0)), float(b.y), 0), 0, 0, float(b.get("tilt", 0.0)))
		var lit := float(b.get("lit", -1.0))
		var fc: Array = b.get("face", [0.85, 0.82, 0.72])
		_cab(r, b.w, b.h, t, b.get("body", [0.30, 0.29, 0.28]), fc, lit)
		var ink := Color(b.ink[0], b.ink[1], b.ink[2])
		var two := str(b.get("two", ""))
		r.fit = float(b.w) * 0.92
		for s: float in [0.0, 180.0]:
			var out := Vector3(0, 0, t * 0.5 + 0.016) * (1.0 if s == 0.0 else -1.0)
			var y := (float(b.h) * 0.16 if two != "" else 0.0)
			r.word(str(b.text), str(b.get("font", "oswald")), float(b.size), out + Vector3.UP * (y + float(b.get("dy", 0.0))), s, ink, lit, 0.05, 0.0)
			if two != "":
				r.word(two, str(b.get("font2", "oswald")), float(b.get("size2", float(b.size) * 0.5)), out - Vector3.UP * float(b.h) * 0.30, s, ink, lit, 0.04, 0.0)
		r.fit = 0.0
		r.pop()
	if bool(o.get("weeds", true)):
		r.tint(0.55, 0.53, 0.48)
		r.soft(Vector3(0, 0.08, 0), Vector3(gap + 1.6, 0.22, 1.2), 0.05, "concrete")


# A low brick sign by the drive.
static func _monument(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w)
	var h := float(o.get("h", 1.6))
	r.c3(o.get("base", [0.52, 0.30, 0.22]))
	r.box(Vector3(-w * 0.5 - 0.3, -0.1, -0.35), Vector3(w * 0.5 + 0.3, 0.55, 0.35), "brick")
	r.tint(0.66, 0.62, 0.55)
	r.box(Vector3(-w * 0.5 - 0.36, 0.55, -0.41), Vector3(w * 0.5 + 0.36, 0.64, 0.41), "stone")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w + 0.6, h, 0.7))
	r.push(Vector3(0, 0.64 + (h - 0.64) * 0.5, 0))
	_cab(r, w, h - 0.72, 0.34, [0.3, 0.29, 0.28], o.get("face", [0.85, 0.82, 0.72]), float(o.get("lit", -1.0)))
	r.fit = w * 0.92
	for s: float in [0.0, 180.0]:
		r.word(str(o.text), str(o.get("font", "oswald")), float(o.size), Vector3(0, 0, 0.185 * (1.0 if s == 0.0 else -1.0)), s, Color(o.ink[0], o.ink[1], o.ink[2]), float(o.get("lit", -1.0)), 0.04, 0.0)
	r.fit = 0.0
	r.pop()


# Letters on a wall: the frame stands on the wall, front to -z. missing = letters that fell off (indices): they lie below.
static func _wall_word(r: PlaceMesh, o: Dictionary) -> void:
	var ink := Color(o.ink[0], o.ink[1], o.ink[2])
	r.word(str(o.text), str(o.get("font", "oswald")), float(o.size), Vector3(0, float(o.y), 0), 180, ink, float(o.get("lit", -1.0)), float(o.get("depth", 0.14)))


# A lit box on a wall with letters.
static func _wall_box(r: PlaceMesh, o: Dictionary) -> void:
	r.push(Vector3(0, float(o.y), -0.14), 0, 0, float(o.get("tilt", 0.0)))
	_cab(r, o.w, o.h, 0.26, o.get("body", [0.28, 0.27, 0.26]), o.face, float(o.get("lit", -1.0)))
	r.fit = float(o.w) * 0.94
	r.word(str(o.text), str(o.get("font", "oswald")), float(o.size), Vector3(0, 0, -0.146), 180, Color(o.ink[0], o.ink[1], o.ink[2]), float(o.get("lit", -1.0)), 0.04, 0.0)
	r.fit = 0.0
	r.pop()


# Drive-through: a three-part board on posts and the box you shout into.
static func _order_board(r: PlaceMesh, o: Dictionary) -> void:
	r.tint(0.22)
	for x: float in [-1.35, 1.35]:
		r.box(Vector3(x - 0.05, 0, -0.05), Vector3(x + 0.05, 2.35, 0.05), "paint")
	r.c3(o.get("color", [0.3, 0.12, 0.1]))
	r.soft(Vector3(0, 1.45, 0), Vector3(3.0, 1.75, 0.24), 0.03, "paint")
	r.pic(str(o.get("left", "menu_drive")), Vector3(-0.72, 1.62, -0.125), Vector3(0, 0, -1), 1.38, 0, "", true)
	r.pic(str(o.get("right", "menu_a")), Vector3(0.72, 1.62, -0.125), Vector3(0, 0, -1), 1.38, 0, "", true)
	r.pic("sign_speaker", Vector3(0, 0.87, -0.125), Vector3(0, 0, -1), 0.5)
	r.solid(Vector3(0, 1.2, 0), Vector3(3.0, 2.4, 0.3))
	r.push(Vector3(-2.2, 0, -0.3), r.rng.randf_range(-10, 10), 0, r.rng.randf_range(-7, 7))
	r.c3(o.get("color", [0.3, 0.12, 0.1]))
	r.soft(Vector3(0, 0.62, 0), Vector3(0.42, 1.24, 0.32), 0.03, "paint")
	r.tint(0.05)
	for i in 6:
		r.box(Vector3(-0.13, 0.80 + i * 0.04, -0.168), Vector3(0.13, 0.815 + i * 0.04, -0.158), "paint")
	r.solid(Vector3(0, 0.6, 0), Vector3(0.42, 1.2, 0.32))
	r.pop()


static func _clearance(r: PlaceMesh, o: Dictionary) -> void:  # posts with a hanging bar: somebody did not duck
	var w := float(o.get("w", 3.4))
	for x: float in [-w * 0.5, w * 0.5]:
		r.tint(0.75, 0.6, 0.12)
		r.turned(Vector3(x, 0, 0), [[0.10, 0.0], [0.10, 1.1], [0.06, 1.12], [0.06, 3.0]], "paint", 10)
		r.solid(Vector3(x, 1.5, 0), Vector3(0.2, 3.0, 0.2))
	r.pipe(Vector3(-w * 0.5, 2.98, 0), Vector3(w * 0.5, 2.98, 0), 0.05, "paint", 8)
	r.push(Vector3(0.15, 2.62, 0.05), 6, 0, 9)
	r.tint(0.82, 0.70, 0.16)
	r.soft(Vector3.ZERO, Vector3(w - 0.7, 0.2, 0.07), 0.02, "plastic")
	r.word("CLEARANCE 9 FT", "oswald", 0.13, Vector3(0, 0, -0.037), 180, Color(0.08, 0.07, 0.07), -1.0, 0.01)
	r.word("CLEARANCE 9 FT", "oswald", 0.13, Vector3(0, 0, 0.037), 0, Color(0.08, 0.07, 0.07), -1.0, 0.01)
	r.pop()
	for x: float in [-1.0, 1.0]:
		r.pipe(Vector3(x, 2.96, 0), Vector3(x + 0.12, 2.68 + x * 0.15, 0.05), 0.006, "iron", 3)


static func _lamp_pole(r: PlaceMesh, o: Dictionary) -> void:
	var h := float(o.get("h", 7.5))
	r.tint(0.58, 0.56, 0.52)
	r.turned(Vector3.ZERO, [[0.32, -0.1], [0.32, 0.7], [0.26, 0.76], [0.0, 0.76]], "concrete", 14)
	r.tint(0.34, 0.33, 0.32)
	r.push(Vector3.ZERO, 0, float(o.get("lean", 0.0)))
	r.turned(Vector3(0, 0.7, 0), [[0.11, 0.0], [0.075, h - 0.8], [0.0, h - 0.8]], "paint", 10)
	for s: float in ([-1.0, 1.0] if bool(o.get("two", true)) else [1.0]):
		r.pipe(Vector3(0, h - 0.15, 0), Vector3(s * 0.9, h - 0.05, 0), 0.035, "paint", 6)
		r.tint(0.34, 0.33, 0.32)
		r.soft(Vector3(s * 1.15, h - 0.05, 0), Vector3(0.7, 0.18, 0.42), 0.04, "paint")
		if bool(o.get("lit", false)) and s > 0.0:
			r.bx(Vector3(s * 1.15, h - 0.145, 0), Vector3(0.55, 0.01, 0.32), "lamp")
	r.pop()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(0.5, h, 0.5))


static func _dumpster(r: PlaceMesh, o: Dictionary) -> void:  # block enclosure with a bin and swinging gates, open to -z
	r.c3(o.get("wall", [0.56, 0.44, 0.34]))
	for b: Array in [[-1.75, -1.3, -1.6, 1.3], [1.6, -1.3, 1.75, 1.3], [-1.75, 1.15, 1.75, 1.3]]:
		r.box(Vector3(b[0], 0, b[1]), Vector3(b[2], 1.8, b[3]), "block")
		r.solid(Vector3((float(b[0]) + float(b[2])) * 0.5, 0.9, (float(b[1]) + float(b[3])) * 0.5), Vector3(float(b[2]) - float(b[0]), 1.8, float(b[3]) - float(b[1])))
	r.c3(o.get("color", [0.16, 0.32, 0.22]), 0.1)
	r.box(Vector3(-0.95, 0.12, -0.7), Vector3(0.95, 1.15, 0.7), "paint")
	for i in 5:
		r.box(Vector3(-0.95 + 0.42 * i, 0.12, -0.75), Vector3(-0.87 + 0.42 * i, 1.12, 0.75), "paint")
	r.tint(0.1)
	r.bx(Vector3(-0.47, 1.2, 0.02), Vector3(0.92, 0.04, 1.45), "plastic")
	r.bx(Vector3(0.47, 1.55, 0.6), Vector3(0.92, 0.04, 1.3), "plastic", 0, 72)
	r.solid(Vector3(0, 0.6, 0), Vector3(1.95, 1.2, 1.45))
	for i in 3:
		bag(r, Vector3(r.rng.randf_range(-1.3, 1.3), LOT_Y, r.rng.randf_range(-1.5, -1.0)), r.rng.randf_range(0.28, 0.4))
	r.push(Vector3(-1.7, 0, -1.32), 28)
	r.tint(0.42, 0.34, 0.26)
	r.box(Vector3(-0.02, 0.15, -1.65), Vector3(0.02, 1.75, 0.0), "corrugated")
	r.pop()


static func bag(r: PlaceMesh, p: Vector3, s: float) -> void:
	r.vary(Color(0.07, 0.07, 0.075), 0.2)
	r.push(p, r.rng.randf() * 360)
	r.turned(Vector3.ZERO, [[s * 0.5, 0.0], [s * 0.85, s * 0.25], [s * 0.8, s * 0.8], [s * 0.35, s * 1.25], [s * 0.10, s * 1.35], [s * 0.22, s * 1.55], [0.0, s * 1.5]], "plastic", 9)
	r.pop()


static func _hvac(r: PlaceMesh, o: Dictionary) -> void:  # y = the roof (frame)
	var s: Array = o.get("size", [2.0, 1.1, 1.4])
	r.tint(0.62, 0.61, 0.57)
	r.soft(Vector3(0, float(s[1]) * 0.5 + 0.1, 0), Vector3(s[0], s[1], s[2]), 0.03, "paint")
	r.tint(0.24)
	for i in 7:
		r.box(Vector3(-float(s[0]) * 0.42, 0.28 + i * (float(s[1]) - 0.3) / 7.0, -float(s[2]) * 0.5 - 0.012), Vector3(float(s[0]) * 0.42, 0.33 + i * (float(s[1]) - 0.3) / 7.0, -float(s[2]) * 0.5), "paint")
	r.turned(Vector3(float(s[0]) * 0.2, float(s[1]) + 0.1, 0), [[0.42, 0.0], [0.42, 0.12], [0.37, 0.12], [0.35, 0.03], [0.0, 0.03]], "paint", 16)
	r.plain()


# Petrol canopy: rect in the frame, posts [[x, z]], deck y0..y1, fascia colour + stripe, words on two sides.
static func _canopy(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var y0 := float(o.get("y0", 4.6)); var y1 := y0 + float(o.get("h", 1.0))
	var c: Array = o.color
	r.tint(0.74, 0.72, 0.66)
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], y0, "seam", [], true)
	r.tint(0.4, 0.39, 0.37)
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], y1 - 0.25, "asphalt")
	for s: Array in [["x", -d * 0.5, -1.0, -w * 0.5, w * 0.5], ["x", d * 0.5, 1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -d * 0.5, d * 0.5], ["z", w * 0.5, 1.0, -d * 0.5, d * 0.5]]:
		var n := maxi(1, roundi((float(s[4]) - float(s[3])) / 2.6))
		for i in n:
			var a := lerpf(s[3], s[4], float(i) / n)
			var b := lerpf(s[3], s[4], float(i + 1) / n)
			if r.rng.randf() < 0.06:  # a panel fell off: ribs and dark
				r.tint(0.12)
				r.wbox([s[0], s[1], s[2]], a, b, y0 + 0.1, y1 - 0.1, -0.1, -0.05, "paint")
				continue
			r.c3(c, 0.05)
			r.wbox([s[0], s[1], s[2]], a + 0.005, b - 0.005, y0, y1, -0.06, 0.05, "alum")
			r.c3(o.get("stripe", [0.8, 0.78, 0.7]), 0.05)
			r.wbox([s[0], s[1], s[2]], a + 0.005, b - 0.005, y0 + 0.14, y0 + 0.30, 0.045, 0.062, "alum")
	for p: Array in o.posts:
		r.tint(0.70, 0.68, 0.62)
		r.box(Vector3(float(p[0]) - 0.16, 0, float(p[1]) - 0.16), Vector3(float(p[0]) + 0.16, y0, float(p[1]) + 0.16), "paint")
		r.c3(c)
		r.box(Vector3(float(p[0]) - 0.18, 1.0, float(p[1]) - 0.18), Vector3(float(p[0]) + 0.18, 1.35, float(p[1]) + 0.18), "paint")
		r.solid(Vector3(p[0], y0 * 0.5, p[1]), Vector3(0.36, y0, 0.36))
	r.k.box_xf(r.frame * Transform3D(Basis(), Vector3(0, (y0 + y1) * 0.5, 0)), Vector3(w, y1 - y0, d), "", true)
	var nx := maxi(1, roundi(w / 4.0))
	var nz := maxi(1, roundi(d / 3.5))
	for i in nx:
		for j in nz:
			var q := Vector3(lerpf(-w * 0.5, w * 0.5, (i + 0.5) / nx), y0 - 0.02, lerpf(-d * 0.5, d * 0.5, (j + 0.5) / nz))
			r.tint(0.5, 0.5, 0.48)
			r.box(q - Vector3(0.38, 0.05, 0.38), q + Vector3(0.38, 0.0, 0.38), "paint")
			if r.rng.randf() < float(o.get("lit", 0.35)):
				r.plain()
				r.bx(q - Vector3(0, 0.055, 0), Vector3(0.6, 0.012, 0.6), "tube")
	if o.has("text"):
		for e: Array in o.get("text_on", [[0, -1]]):
			var yaw := 180.0 if int(e[1]) < 0 else 0.0
			r.word(str(o.text), str(o.get("font", "oswald")), (y1 - y0) * 0.52, Vector3(float(e[0]), (y0 + y1) * 0.5 + 0.12, float(e[1]) * (d * 0.5 + 0.06)), yaw, Color(o.ink[0], o.ink[1], o.ink[2]), float(o.get("word_lit", -1.0)), 0.05)


# Two-sided pump on its island (the island runs along z).
static func _pump(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.6, 0.1, 0.08])
	if bool(o.get("island", true)):
		r.tint(0.62, 0.60, 0.55)
		r.soft(Vector3(0, 0.09, 0), Vector3(1.15, 0.2, float(o.get("len", 3.4))), 0.05, "concrete")
		r.solid(Vector3(0, 0.09, 0), Vector3(1.15, 0.2, float(o.get("len", 3.4))))
		for z: float in [-1.0, 1.0]:
			r.tint(0.80, 0.64, 0.13)
			r.turned(Vector3(0, 0.15, z * (float(o.get("len", 3.4)) * 0.5 - 0.3)), [[0.085, 0.0], [0.085, 0.8], [0.06, 0.87], [0.0, 0.89]], "paint", 12)
			r.solid(Vector3(0, 0.6, z * (float(o.get("len", 3.4)) * 0.5 - 0.3)), Vector3(0.17, 0.9, 0.17))
	r.push(Vector3(0, 0.18, 0), 0, 0, float(o.get("tilt", 0.0)))
	r.tint(0.80, 0.78, 0.72)
	r.soft(Vector3(0, 0.75, 0), Vector3(0.52, 1.5, 0.86), 0.03, "paint")
	r.c3(c, 0.05)
	r.soft(Vector3(0, 1.62, 0), Vector3(0.60, 0.34, 0.94), 0.03, "paint")
	r.soft(Vector3(0, 0.14, 0), Vector3(0.56, 0.28, 0.90), 0.02, "paint")
	for s: float in [-1.0, 1.0]:
		r.tint(0.10)
		r.soft(Vector3(s * 0.268, 1.18, 0.0), Vector3(0.012, 0.34, 0.60), 0.004, "plastic")
		r.tint(0.48, 0.56, 0.44)
		r.soft(Vector3(s * 0.276, 1.25, 0.10), Vector3(0.008, 0.10, 0.30), 0.002, "plastic")
		r.tint(0.6)
		for i in 9:
			r.box(Vector3(s * 0.277 - 0.004, 1.03 + (i / 3) * 0.045, -0.25 + (i % 3) * 0.045), Vector3(s * 0.277 + 0.004, 1.06 + (i / 3) * 0.045, -0.22 + (i % 3) * 0.045), "plastic")
		r.tint(0.7)
		r.box(Vector3(s * 0.27 - 0.006, 0.78, -0.28), Vector3(s * 0.27 + 0.006, 0.95, 0.30), "plastic")
		for i in 3:
			r.tint([0.12, 0.5, 0.75][i], [0.4, 0.42, 0.1][i], [0.18, 0.44, 0.08][i])
			r.soft(Vector3(s * 0.28, 0.865, -0.18 + 0.19 * i), Vector3(0.012, 0.09, 0.12), 0.003, "plastic")
		# nozzle in its boot and the hose
		var off := s * 0.30
		r.tint(0.07)
		if r.rng.randf() < 0.7:
			r.tube(PackedVector3Array([Vector3(off, 1.45, 0.44), Vector3(off + s * 0.10, 1.1, 0.50), Vector3(off + s * 0.14, 0.5, 0.48), Vector3(off + s * 0.08, 0.30, 0.42), Vector3(off + s * 0.03, 0.6, 0.38), Vector3(off, 0.98, 0.36)]), 0.017, "rubber", 6)
			r.c3(c)
			r.soft(Vector3(off, 1.02, 0.36), Vector3(0.05, 0.20, 0.09), 0.015, "plastic")
		else:
			r.tube(PackedVector3Array([Vector3(off, 1.45, 0.44), Vector3(off + s * 0.12, 0.7, 0.52), Vector3(off + s * 0.2, 0.06, 0.55), Vector3(off + s * 0.6, 0.03, 0.75), Vector3(off + s * 0.9, 0.04, 0.5)]), 0.017, "rubber", 6)
	r.plain()
	r.solid(Vector3(0, 0.9, 0), Vector3(0.56, 1.8, 0.9))
	r.pop()


static func _price_board(r: PlaceMesh, o: Dictionary) -> void:  # on a pole sign's lower board: rows [[grade, price]]
	var w := float(o.get("w", 2.6))
	for s: float in [0.0, 180.0]:
		r.push(Vector3(0, float(o.y), 0), s)
		var i := 0
		for q: Array in o.rows:
			var y := -float(i) * 0.72
			r.tint(0.08)
			r.soft(Vector3(w * 0.18, y, 0.24), Vector3(w * 0.52, 0.56, 0.05), 0.01, "plastic")
			r.word(str(q[1]), "bebas", 0.50, Vector3(w * 0.18, y, 0.265), 0, Color(1.0, 0.28, 0.10) if i == 0 else Color(0.25, 0.9, 0.35), float(o.get("lit", 0.0)), 0.02)
			r.word(str(q[0]), "oswald", 0.24, Vector3(-w * 0.30, y, 0.225), 0, Color(0.12, 0.11, 0.1), -1.0, 0.02)
			i += 1
		r.pop()


static func _propane(r: PlaceMesh, _o: Dictionary) -> void:
	r.tint(0.62)
	for x: float in [-0.75, 0.0, 0.75]:
		for z: float in [-0.3, 0.3]:
			r.pipe(Vector3(x, 0, z), Vector3(x, 1.75, z), 0.02, "steel", 5)
	for y: float in [0.06, 0.88, 1.72]:
		r.box(Vector3(-0.77, y - 0.015, -0.32), Vector3(0.77, y + 0.015, 0.32), "steel")
	for i in 14:
		r.pipe(Vector3(-0.73 + i * 0.112, 0.06, -0.31), Vector3(-0.73 + i * 0.112, 1.72, -0.31), 0.004, "steel", 3)
	for lv in 2:
		for i in 4:
			if r.rng.randf() < 0.3:
				continue
			r.vary(Color(0.82, 0.80, 0.74), 0.08)
			r.turned(Vector3(-0.56 + 0.37 * i, 0.08 + lv * 0.82, 0), [[0.11, 0.0], [0.11, 0.04], [0.155, 0.07], [0.155, 0.30], [0.10, 0.39], [0.04, 0.41], [0.09, 0.45], [0.09, 0.50], [0.0, 0.5]], "paint", 12)
	r.pic("sign_danger", Vector3(0, 1.4, -0.33), Vector3(0, 0, -1), 0.5)
	r.solid(Vector3(0, 0.87, 0), Vector3(1.55, 1.75, 0.66))


static func _ice_box(r: PlaceMesh, _o: Dictionary) -> void:
	r.tint(0.82, 0.83, 0.82)
	r.soft(Vector3(0, 0.95, 0), Vector3(1.7, 1.8, 0.75), 0.03, "paint")
	for s: float in [-0.42, 0.42]:
		r.tint(0.78, 0.80, 0.80)
		r.soft(Vector3(s, 0.86, -0.385), Vector3(0.80, 1.3, 0.03), 0.01, "paint")
		r.pipe(Vector3(s * 0.12, 0.7, -0.43), Vector3(s * 0.12, 1.1, -0.43), 0.012, "chrome", 6)
	r.tint(0.14, 0.30, 0.55)
	r.box(Vector3(-0.85, 1.55, -0.385), Vector3(0.85, 1.84, -0.37), "plastic")
	r.word("ICE", "oswald", 0.24, Vector3(0, 1.69, -0.386), 180, Color(0.9, 0.94, 0.96), -1.0, 0.012)
	r.solid(Vector3(0, 0.95, 0), Vector3(1.7, 1.9, 0.75))


static func _flag_pole(r: PlaceMesh, o: Dictionary) -> void:  # what is left of a very big flag
	var h := float(o.get("h", 18.0))
	r.tint(0.70, 0.70, 0.68)
	r.turned(Vector3.ZERO, [[0.30, 0.0], [0.30, 0.1], [0.16, 0.12], [0.07, h], [0.13, h + 0.05], [0.0, h + 0.26]], "steel", 12)
	r.solid(Vector3(0, 2, 0), Vector3(0.34, 4, 0.34))
	var L := float(o.get("len", 5.5))
	var n := 12
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var tear := r.rng.randf_range(0.0, 0.9) * a
		for s in 7:
			if float(s) / 7.0 < tear * 0.7 and a > 0.35:
				continue
			r.c3([0.62, 0.12, 0.12] if s % 2 == 0 else [0.78, 0.74, 0.66], 0.08)
			if a < 0.4 and s > 2:
				r.c3([0.12, 0.16, 0.30], 0.08)
			var f := func(t: float, q: float) -> Vector3: return Vector3(0.08 + t * L * 0.72, h - 0.3 - (1.0 - q) * L * 0.52 - t * t * L * 0.42, sin(t * 7.0 + q) * 0.22 * t)
			r.face([f.call(a, s / 7.0), f.call(b, s / 7.0), f.call(b, (s + 1) / 7.0), f.call(a, (s + 1) / 7.0)], "cloth", true)


static func _cart_shelter(r: PlaceMesh, o: Dictionary) -> void:
	r.tint(0.6)
	for x: float in [-1.0, 1.0]:
		for y: float in [0.35, 0.95]:
			r.pipe(Vector3(x, y, -2.4), Vector3(x, y, 2.4), 0.03, "steel", 7)
		for z: float in [-2.4, 0.0, 2.4]:
			r.pipe(Vector3(x, 0, z), Vector3(x, 0.95, z), 0.03, "steel", 7)
		r.solid(Vector3(x, 0.5, 0), Vector3(0.1, 1.0, 4.8))
	for i in int(o.get("n", 5)):
		r.push(Vector3(r.rng.randf_range(-0.1, 0.1), 0, 1.7 - i * 0.42), r.rng.randf_range(-3, 3))
		cart(r)
		r.pop()
	r.solid(Vector3(0, 0.5, 0.8), Vector3(0.7, 1.0, 2.6))


# A shopping trolley, handle to +z.
static func cart(r: PlaceMesh, tilt := 0.0) -> void:
	r.push(Vector3(0, 0.0 if tilt == 0.0 else 0.28, 0), 0, 0, tilt)
	r.tint(0.72)
	var top := [Vector3(-0.28, 0.98, 0.42), Vector3(0.28, 0.98, 0.42), Vector3(0.22, 0.88, -0.46), Vector3(-0.22, 0.88, -0.46)]
	var bot := [Vector3(-0.22, 0.52, 0.36), Vector3(0.22, 0.52, 0.36), Vector3(0.17, 0.56, -0.40), Vector3(-0.17, 0.56, -0.40)]
	for q: Array in [top, bot]:
		r.tube(PackedVector3Array(q), 0.010, "chrome", 5, true)
	for i in 4:
		var j := (i + 1) % 4
		for e in 7:
			var t := float(e) / 6.0
			r.pipe((bot[i] as Vector3).lerp(bot[j], t), (top[i] as Vector3).lerp(top[j], t), 0.0035, "chrome", 3)
		r.pipe((bot[i] as Vector3).lerp(top[i], 0.5), (bot[j] as Vector3).lerp(top[j], 0.5), 0.0035, "chrome", 3)
	for e in 6:
		var t := float(e) / 5.0
		r.pipe((bot[0] as Vector3).lerp(bot[1], t), (bot[3] as Vector3).lerp(bot[2], t), 0.0035, "chrome", 3)
	for s: float in [-0.2, 0.2]:
		r.tube(PackedVector3Array([Vector3(s, 0.52, 0.34), Vector3(s, 0.14, 0.40), Vector3(s * 0.85, 0.14, -0.42)]), 0.012, "chrome", 5)
		for z: float in [0.38, -0.40]:
			r.tint(0.06)
			r.push(Vector3(s, 0.06, z), 0, 0, 90)
			r.turned(Vector3(0, -0.014, 0), [[0.0, 0.0], [0.06, 0.0], [0.06, 0.028], [0.0, 0.028]], "rubber", 10)
			r.pop()
			r.tint(0.72)
	r.tint(0.6, 0.12, 0.1)
	r.pipe(Vector3(-0.28, 1.02, 0.46), Vector3(0.28, 1.02, 0.46), 0.018, "plastic", 7)
	r.plain()
	r.pop()


static func pallets(r: PlaceMesh, n: int) -> void:
	for i in n:
		var y := i * 0.145
		r.push(Vector3(r.rng.randf_range(-0.03, 0.03), y, r.rng.randf_range(-0.03, 0.03)), r.rng.randf_range(-3, 3))
		for z: float in [-0.44, 0.0, 0.44]:
			r.vary(Color(0.52, 0.40, 0.27), 0.15)
			r.box(Vector3(-0.6, 0.018, z - 0.045), Vector3(0.6, 0.12, z + 0.045), "plank")
		for j in 7:
			r.vary(Color(0.56, 0.43, 0.29), 0.18)
			var x := -0.55 + j * 0.183
			r.box(Vector3(x - 0.05, 0.12, -0.5), Vector3(x + 0.05, 0.14, 0.5), "plank")
		r.pop()
	r.solid(Vector3(0, n * 0.0725, 0), Vector3(1.2, n * 0.145, 1.0))


static func _planter(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.6))
	r.c3(o.get("color", [0.50, 0.30, 0.22]))
	r.box(Vector3(-w * 0.5, 0, -0.35), Vector3(w * 0.5, 0.5, 0.35), "brick")
	r.tint(0.20, 0.15, 0.10)
	r.box(Vector3(-w * 0.5 + 0.08, 0.5, -0.27), Vector3(w * 0.5 - 0.08, 0.52, 0.27), "carpet")
	for i in int(w * 7):
		r.vary(Color(0.42, 0.36, 0.17), 0.3)
		var x := r.rng.randf_range(-w * 0.45, w * 0.45)
		var z := r.rng.randf_range(-0.22, 0.22)
		var h := r.rng.randf_range(0.2, 0.55)
		r.face([Vector3(x - 0.02, 0.5, z), Vector3(x + 0.02, 0.5, z), Vector3(x + r.rng.randf_range(-0.2, 0.2), 0.5 + h, z + r.rng.randf_range(-0.15, 0.15))], "cloth", true)
	r.solid(Vector3(0, 0.25, 0), Vector3(w, 0.5, 0.7))


static func _bench(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.42, 0.30, 0.20]), 0.08)
	for i in 4:
		r.box(Vector3(-0.8, 0.43, -0.22 + i * 0.12), Vector3(0.8, 0.46, -0.12 + i * 0.12), "plank")
	for i in 3:
		r.box(Vector3(-0.8, 0.58 + i * 0.13, 0.24), Vector3(0.8, 0.68 + i * 0.13, 0.27), "plank")
	r.plain()
	for x: float in [-0.65, 0.65]:
		r.tube(PackedVector3Array([Vector3(x, 0, -0.2), Vector3(x, 0.42, -0.2), Vector3(x, 0.42, 0.22), Vector3(x, 0.95, 0.29)]), 0.02, "iron", 6)
		r.pipe(Vector3(x, 0.42, 0.2), Vector3(x, 0, 0.26), 0.02, "iron", 6)
	r.solid(Vector3(0, 0.3, 0.05), Vector3(1.6, 0.6, 0.5))


static func _bin(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.45, 0.40, 0.33]), 0.08)
	r.turned(Vector3.ZERO, [[0.24, 0.0], [0.27, 0.05], [0.27, 0.72], [0.29, 0.74], [0.27, 0.82], [0.17, 0.94], [0.0, 0.96]], "plastic", 14)
	r.solid_round(Vector3.ZERO, 0.27, 0.95)
	F.mess(r, Vector3(0.2, 0.03, -0.3), 0.6, 7)


static func _air(r: PlaceMesh, _o: Dictionary) -> void:
	r.tint(0.16, 0.30, 0.55)
	r.soft(Vector3(0, 0.62, 0), Vector3(0.5, 1.24, 0.4), 0.03, "paint")
	r.word("AIR", "oswald", 0.16, Vector3(0, 1.02, -0.205), 180, Color(0.9, 0.9, 0.86), -1.0, 0.01)
	r.pic("sign_cash", Vector3(0, 0.72, -0.2), Vector3(0, 0, -1), 0.34)
	r.tint(0.7, 0.2, 0.05)
	r.tube(PackedVector3Array([Vector3(0.25, 0.8, 0), Vector3(0.42, 0.4, -0.05), Vector3(0.45, 0.05, -0.2), Vector3(0.2, 0.03, -0.6), Vector3(-0.4, 0.03, -0.7), Vector3(-0.6, 0.03, -0.3)]), 0.012, "rubber", 5)
	r.solid(Vector3(0, 0.6, 0), Vector3(0.5, 1.2, 0.4))


static func _news(r: PlaceMesh, _o: Dictionary) -> void:
	for i in 3:
		r.push(Vector3(i * 0.55 - 0.55, 0, 0), r.rng.randf_range(-6, 6))
		r.c3([[0.62, 0.12, 0.10], [0.14, 0.28, 0.50], [0.72, 0.58, 0.14]][i], 0.08)
		r.soft(Vector3(0, 0.78, 0), Vector3(0.46, 0.62, 0.42), 0.03, "paint")
		r.pipe(Vector3(0, 0, 0), Vector3(0, 0.5, 0), 0.035, "iron", 7)
		r.box(Vector3(-0.2, 0, -0.18), Vector3(0.2, 0.03, 0.18), "iron")
		r.plain()
		r.box(Vector3(-0.17, 0.66, -0.216), Vector3(0.17, 0.98, -0.208), "glass_dark")
		r.solid(Vector3(0, 0.55, 0), Vector3(0.46, 1.1, 0.42))
		r.pop()


static func rubble(r: PlaceMesh, o: Dictionary) -> void:
	var rad := float(o.get("rad", 1.2))
	for i in int(o.get("n", 26)):
		var a := r.rng.randf() * TAU
		var q := sqrt(r.rng.randf())
		var s := float(o.get("big", 0.4)) * r.rng.randf_range(0.25, 1.0) * (1.1 - 0.6 * q)
		r.c3(o.get("color", [0.55, 0.42, 0.34]) if i % 3 else [0.60, 0.58, 0.52], 0.15)
		r.bx(Vector3(sin(a) * q * rad, s * 0.2 + (1.0 - q) * 0.12, cos(a) * q * rad), Vector3(s, s * r.rng.randf_range(0.25, 0.6), s * r.rng.randf_range(0.5, 0.9)), str(o.get("mat", "block")), r.rng.randf() * 360, r.rng.randf_range(-25, 25), r.rng.randf_range(-25, 25))


static func _meter(r: PlaceMesh, _o: Dictionary) -> void:
	r.tint(0.55, 0.55, 0.5)
	r.tube(PackedVector3Array([Vector3(-0.3, 0, -0.15), Vector3(-0.3, 0.7, -0.15), Vector3(0.3, 0.7, -0.15), Vector3(0.3, 1.3, -0.15), Vector3(0.3, 1.3, 0.0)]), 0.025, "paint", 7)
	r.soft(Vector3(0, 0.72, -0.17), Vector3(0.28, 0.34, 0.2), 0.05, "paint")
	r.push(Vector3(0.75, 1.5, -0.07))
	r.soft(Vector3.ZERO, Vector3(0.36, 0.5, 0.14), 0.02, "paint")
	r.push(Vector3(0, 0.05, -0.07), 0, -90)
	r.turned(Vector3.ZERO, [[0.12, 0.0], [0.12, 0.07], [0.10, 0.10], [0.0, 0.11]], "bottles", 14)
	r.pop()
	r.pop()
	r.pipe(Vector3(0.75, 1.7, -0.05), Vector3(0.75, 3.2, -0.05), 0.02, "paint", 6)
