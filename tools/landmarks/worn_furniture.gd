# WornFurniture - D-218: furniture and clutter with real shapes for every landmark (tables, chairs, sofas, booths, shelves with things on them, counters,
# theatre seats, bunks, crates, barrels, radiators, bottles, books, paper ...). xf = the piece's middle on the floor, front = +z. Materials are ids of the
# landmark. "solid" pieces add box collision about as big as they look. All in the kit's meshes: no draw calls of their own.
# Tool time only. Depends on: LandmarkKit, smooth_kit.gd, worn_trim.gd.
class_name WornFurniture
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func _b(k: LandmarkKit, xf: Transform3D, x: float, y: float, z: float, sx: float, sy: float, sz: float, mat: String, yaw := 0.0, tilt := 0.0) -> void:
	k._draw_box(xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), Vector3(x, y, z)), Vector3(sx, sy, sz), mat, [])


static func _solid(k: LandmarkKit, xf: Transform3D, y: float, size: Vector3) -> void:
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, y, 0)), size, "", true)


# Table size = (width, height, depth). legs "square" | "turned" | "steel" (tube) | "trestle" | "pedestal"; round tops with pedestal when round.
static func table(k: LandmarkKit, xf: Transform3D, size: Vector3, top: String, leg: String, legs := "square", round := false, solid := true) -> void:
	var w := size.x; var h := size.y; var d := size.z
	if round:
		Smooth.lathe(k, xf, [[0.0, h - 0.035], [w * 0.5 - 0.01, h - 0.035], [w * 0.5, h - 0.025], [w * 0.5, h - 0.008], [w * 0.5 - 0.008, h], [0.0, h]], top, 24)
	else:
		_b(k, xf, 0, h - 0.018, 0, w, 0.036, d, top)
		if legs != "pedestal":
			for s: float in [-1.0, 1.0]:
				_b(k, xf, 0, h - 0.08, s * (d * 0.5 - 0.06), w - 0.14, 0.085, 0.022, leg)
				_b(k, xf, s * (w * 0.5 - 0.06), h - 0.08, 0, 0.022, 0.085, d - 0.14, leg)
	if legs == "pedestal":
		Smooth.lathe(k, xf, [[0.27, 0.0], [0.27, 0.018], [0.22, 0.035], [0.06, 0.07], [0.038, 0.12], [0.038, h - 0.10], [0.10, h - 0.05], [0.16, h - 0.036]], leg, 16)
	elif legs == "trestle":
		for s: float in [-1.0, 1.0]:
			_b(k, xf, s * (w * 0.5 - 0.22), h * 0.5 - 0.03, 0, 0.05, h - 0.10, 0.12, leg)
			_b(k, xf, s * (w * 0.5 - 0.22), 0.035, 0, 0.07, 0.07, d - 0.08, leg)
		_b(k, xf, 0, h * 0.36, 0, w - 0.44, 0.09, 0.03, leg)
	else:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var p := Vector3(sx * (w * 0.5 - 0.06), 0, sz * (d * 0.5 - 0.06))
				if legs == "square":
					_b(k, xf, p.x, h * 0.5 - 0.02, p.z, 0.058, h - 0.036, 0.058, leg)
				elif legs == "steel":
					Smooth.tube(k, xf * (p + Vector3(sx * 0.03, 0, sz * 0.03)), xf * (p + Vector3(0, h - 0.04, 0)), 0.014, leg, 8)
				else:
					Smooth.lathe(k, xf * Transform3D(Basis(), p), [[0.020, 0.0], [0.028, 0.05], [0.020, 0.10], [0.032, h * 0.45], [0.024, h * 0.62], [0.036, h * 0.68], [0.036, h - 0.036]], leg, 10)
	if solid:
		_solid(k, xf, h * 0.5, Vector3(w * (0.8 if round else 1.0), h, d * (0.8 if round else 1.0)))


# Wooden chair ("slat" | "ladder"), steel tube school / canteen chair ("shell"), padded chrome diner chair ("diner"). seat = seat material, frame = the rest.
static func chair(k: LandmarkKit, xf: Transform3D, seat: String, frame: String, style := "slat", solid := true) -> void:
	var h := 0.45
	if style == "shell" or style == "diner":
		for s: float in [-1.0, 1.0]:
			Smooth.tube(k, xf * Vector3(s * 0.21, 0, 0.21), xf * Vector3(s * 0.18, h - 0.02, 0.17), 0.011, frame, 5)
			Smooth.tube(k, xf * Vector3(s * 0.21, 0, -0.23), xf * Vector3(s * 0.18, h - 0.02, -0.15), 0.011, frame, 5)
			Smooth.tube(k, xf * Vector3(s * 0.18, h - 0.03, 0.17), xf * Vector3(s * 0.18, h - 0.03, -0.17), 0.011, frame, 5)
			Smooth.tube(k, xf * Vector3(s * 0.17, h - 0.03, -0.17), xf * Vector3(s * 0.17, 0.82, -0.25), 0.011, frame, 5)
		if style == "shell":
			_b(k, xf, 0, h, 0, 0.42, 0.022, 0.40, seat, 0.0, -0.05)
			_b(k, xf, 0, 0.70, -0.225, 0.40, 0.24, 0.022, seat, 0.0, -0.16)
		else:
			Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, h + 0.02, 0)), Vector3(0.44, 0.075, 0.42), 0.03, seat)
			Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.72, -0.235)), Vector3(0.42, 0.30, 0.055), 0.025, seat)
	else:
		_b(k, xf, 0, h, 0, 0.44, 0.032, 0.42, seat)
		for s: float in [-1.0, 1.0]:
			_b(k, xf, s * 0.19, h * 0.5, 0.18, 0.036, h, 0.036, frame)
			_b(k, xf, s * 0.19, 0.46, -0.20, 0.036, 0.92, 0.036, frame, 0.0, -0.06)
			_b(k, xf, s * 0.19, 0.20, 0, 0.022, 0.03, 0.36, frame)
			_b(k, xf, 0, h - 0.05, s * 0.18, 0.36, 0.055, 0.02, frame)
		_b(k, xf, 0, 0.88, -0.225, 0.40, 0.075, 0.024, frame, 0.0, -0.08)
		if style == "ladder":
			for y: float in [0.60, 0.73]:
				_b(k, xf, 0, y, -0.215, 0.36, 0.05, 0.018, frame)
		else:
			for i in 5:
				_b(k, xf, -0.13 + i * 0.065, 0.67, -0.212, 0.024, 0.38, 0.014, frame, 0.0, -0.06)
	if solid:
		_solid(k, xf, 0.25, Vector3(0.44, 0.5, 0.44))


# A chair lying on its back.
static func fallen_chair(k: LandmarkKit, xf: Transform3D, seat: String, frame: String, style := "slat") -> void:
	chair(k, xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.235, 0)), seat, frame, style, false)


# Bar stool with a padded top and foot ring.
static func stool(k: LandmarkKit, xf: Transform3D, seat: String, frame: String, h := 0.75, solid := true) -> void:
	Smooth.lathe(k, xf, [[0.21, 0.0], [0.21, 0.012], [0.16, 0.03], [0.034, 0.06], [0.026, 0.10], [0.026, h - 0.08], [0.12, h - 0.06]], frame, 14)
	Smooth.lathe(k, xf, [[0.15, h - 0.07], [0.175, h - 0.06], [0.185, h - 0.03], [0.17, h - 0.005], [0.10, h + 0.012], [0.0, h + 0.015]], seat, 16)
	Smooth.lathe(k, xf, [[0.17, 0.24], [0.182, 0.25], [0.17, 0.26], [0.158, 0.25], [0.17, 0.24]], frame, 16)
	for i in 4:
		var a := TAU * i / 4.0
		Smooth.tube(k, xf * Vector3(cos(a) * 0.02, 0.25, sin(a) * 0.02), xf * Vector3(cos(a) * 0.17, 0.25, sin(a) * 0.17), 0.006, frame, 5)
	if solid:
		_solid(k, xf, h * 0.5, Vector3(0.36, h, 0.36))


# Sofa / armchair (w ~0.95 = armchair) with separate cushions, one of them out of place when messy.
static func sofa(k: LandmarkKit, xf: Transform3D, w: float, cloth: String, feet: String, messy := 0.0) -> void:
	var n := maxi(1, roundi((w - 0.34) / 0.66))
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.22, 0.02)), Vector3(w - 0.10, 0.24, 0.80), 0.04, cloth)
	Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.50, -0.36)), Vector3(w - 0.06, 0.66, 0.20), 0.07, cloth)
	for s: float in [-1.0, 1.0]:
		Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(s * (w * 0.5 - 0.09), 0.37, 0.02)), Vector3(0.19, 0.50, 0.86), 0.08, cloth)
		for z: float in [-0.34, 0.36]:
			_b(k, xf, s * (w * 0.5 - 0.12), 0.05, z, 0.06, 0.10, 0.06, feet)
	var cw := (w - 0.38) / n
	for i in n:
		var x := -w * 0.5 + 0.19 + cw * (i + 0.5)
		var off := messy if i == n - 1 else 0.0
		Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, off * 0.25) * Basis(Vector3.RIGHT, 0.03 + off * 0.08), Vector3(x, 0.405 + off * 0.02, 0.07 + off * 0.10)), Vector3(cw - 0.012, 0.15, 0.62), 0.05, cloth)
		Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(x, 0.66, -0.20)), Vector3(cw - 0.015, 0.42, 0.16), 0.06, cloth)
	_solid(k, xf, 0.24, Vector3(w, 0.48, 0.9))
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.6, -0.36)), Vector3(w, 0.5, 0.2), "", true)


# Booth bench of length w: panelled base, tufted-looking back in 0.5 m channels.
static func booth(k: LandmarkKit, xf: Transform3D, w: float, leather: String, wood: String, back_h := 1.15) -> void:
	_b(k, xf, 0, 0.17, 0, w - 0.04, 0.34, 0.48, wood)
	_b(k, xf, 0, back_h * 0.5, -0.27, w, back_h, 0.05, wood)
	_b(k, xf, 0, back_h + 0.015, -0.26, w + 0.03, 0.03, 0.10, wood)
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.40, 0.02)), Vector3(w - 0.02, 0.13, 0.56), 0.05, leather)
	var n := maxi(2, roundi(w / 0.24))
	for i in n:
		Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(-w * 0.5 + w * (i + 0.5) / n, 0.44 + (back_h - 0.46) * 0.5, -0.20)), Vector3(w / n - 0.004, back_h - 0.48, 0.11), 0.045, leather)
	_solid(k, xf, 0.23, Vector3(w, 0.46, 0.6))
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, back_h * 0.5, -0.27)), Vector3(w, back_h, 0.12), "", true)


# Theatre / auditorium seat: cast standards, padded back, tipped-up seat (up) or down.
static func theatre_seat(k: LandmarkKit, xf: Transform3D, cloth: String, frame: String, up := true, wood := "") -> void:
	for s: float in [-1.0, 1.0]:
		_b(k, xf, s * 0.265, 0.30, 0.0, 0.03, 0.60, 0.07, frame)
		_b(k, xf, s * 0.265, 0.015, 0.02, 0.05, 0.03, 0.30, frame)
		_b(k, xf, s * 0.265, 0.62, 0.05, 0.05, 0.035, 0.36, wood if wood != "" else frame)
	Smooth.pad(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, 0.70, -0.16)), Vector3(0.49, 0.60, 0.095), 0.045, cloth)
	_b(k, xf, 0, 0.69, -0.215, 0.47, 0.56, 0.014, frame, 0.0, -0.20)
	if up:   # tipped up: the padded side looks at the back rest, its board at you
		_b(k, xf, 0, 0.60, 0.045, 0.45, 0.40, 0.02, wood if wood != "" else frame, 0.0, -0.32)
		Smooth.pad(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.UP, PI), Vector3(0, 0.60, 0.0)), Vector3(0.47, 0.42, 0.08), 0.03, cloth)
	else:
		Smooth.pad(k, xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 - 0.06), Vector3(0, 0.44, 0.10)), Vector3(0.47, 0.44, 0.10), 0.045, cloth)


# Shelf unit size = (w, h, d) with n boards; kind "wood" (sides, back) or "steel" (posts). things = {books: [mats], boxes: [mats], bottles: [mats], cans: [mats]} fills
# about `full` of it; the seed changes everything.
static func shelves(k: LandmarkKit, xf: Transform3D, size: Vector3, n: int, mat: String, kind: String, things: Dictionary, full: float, seed: int, solid := true) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var w := size.x; var h := size.y; var d := size.z
	if kind == "steel":
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_b(k, xf, sx * (w * 0.5 - 0.015), h * 0.5, sz * (d * 0.5 - 0.015), 0.03, h, 0.03, mat)
	else:
		for sx: float in [-1.0, 1.0]:
			_b(k, xf, sx * (w * 0.5 - 0.014), h * 0.5, 0, 0.028, h, d, mat)
		_b(k, xf, 0, h * 0.5, -d * 0.5 + 0.007, w - 0.05, h - 0.02, 0.012, mat)
		_b(k, xf, 0, h + 0.012, 0.01, w + 0.04, 0.03, d + 0.03, mat)
	for i in n:
		var y := 0.07 + (h - 0.12) * i / n
		_b(k, xf, 0, y, 0, w - 0.05, 0.024, d - 0.01, mat)
		var room := (h - 0.12) / n - 0.05
		var x := -w * 0.5 + 0.06
		while x < w * 0.5 - 0.10:
			if r.randf() > full:
				x += r.randf_range(0.08, 0.35)
				continue
			var kinds := things.keys()
			var what: String = kinds[r.randi() % kinds.size()]
			var ms: Array = things[what]
			var m := str(ms[r.randi() % ms.size()])
			match what:
				"books":
					x += books(k, xf * Transform3D(Basis(), Vector3(x, y + 0.012, 0)), r.randi_range(4, 11), minf(room, 0.27), ms, r, w * 0.5 - 0.05 - x)
				"bottles":
					bottle(k, xf * Transform3D(Basis(), Vector3(x + 0.04, y + 0.012, r.randf_range(-0.05, d * 0.25))), minf(room, r.randf_range(0.20, 0.30)), m)
					x += 0.10
				"cans":
					var c := xf * Transform3D(Basis(), Vector3(x + 0.05, y + 0.012, r.randf_range(-0.04, d * 0.2)))
					Smooth.lathe(k, c, [[0.036, 0.0], [0.038, 0.004], [0.038, 0.106], [0.034, 0.11], [0.0, 0.106]], m, 10)
					x += 0.10
				_:
					var bw := minf(r.randf_range(0.16, 0.38), w * 0.5 - 0.04 - x)
					var bh := minf(room, r.randf_range(0.12, 0.30))
					carton(k, xf * Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), Vector3(x + bw * 0.5, y + 0.012, 0)), Vector3(bw, bh, minf(d - 0.10, r.randf_range(0.18, 0.34))), m)
					x += bw + 0.03
	if solid:
		_solid(k, xf, h * 0.5, size)


# A row of standing books from xf along +x, the last ones leaning. Returns the length used.
static func books(k: LandmarkKit, xf: Transform3D, n: int, h: float, mats: Array, r: RandomNumberGenerator, room := 9.0) -> float:
	var x := 0.0
	for i in n:
		var t := r.randf_range(0.018, 0.048)
		if x + t > room:
			break
		var bh := h * r.randf_range(0.72, 1.0)
		var lean := r.randf_range(0.10, 0.28) if i == n - 1 else 0.0
		k._draw_box(xf * Transform3D(Basis(Vector3.BACK, lean), Vector3(x + t * 0.5 + bh * 0.5 * sin(lean) * 0.0, bh * 0.5, r.randf_range(-0.01, 0.02))), Vector3(t - 0.002, bh, h * 0.68), str(mats[r.randi() % mats.size()]), [])
		x += t + (bh * sin(lean) if lean > 0.0 else 0.0)
	return x + 0.02


static func bottle(k: LandmarkKit, xf: Transform3D, h: float, mat: String) -> void:
	var r := h * 0.135
	Smooth.lathe(k, xf, [[r, 0.0], [r, h * 0.55], [r * 0.8, h * 0.65], [r * 0.34, h * 0.74], [r * 0.32, h * 0.97], [r * 0.40, h * 0.98], [r * 0.38, h], [0.0, h]], mat, 8)


# Cardboard box with flaps standing open.
static func carton(k: LandmarkKit, xf: Transform3D, size: Vector3, mat: String, open := false) -> void:
	_b(k, xf, 0, size.y * 0.5, 0, size.x, size.y, size.z, mat)
	if open:
		for s: float in [-1.0, 1.0]:
			k._draw_box(xf * Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * (size.x * 0.5 + 0.05), size.y + 0.04, 0)), Vector3(0.006, size.x * 0.38, size.z), mat, [])


# Wooden crate: frame, slats, corner posts. size = whole crate.
static func crate(k: LandmarkKit, xf: Transform3D, size: Vector3, mat: String, solid := true) -> void:
	var h := size * 0.5
	_b(k, xf, 0, h.y, 0, size.x - 0.05, size.y - 0.04, size.z - 0.05, mat)
	var n := maxi(2, roundi(size.y / 0.16))
	for i in n:
		var y := size.y * (i + 0.5) / n
		for s: float in [-1.0, 1.0]:
			_b(k, xf, 0, y, s * (h.z - 0.012), size.x - 0.02, size.y / n - 0.014, 0.022, mat)
			_b(k, xf, s * (h.x - 0.012), y, 0, 0.022, size.y / n - 0.014, size.z - 0.05, mat)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_b(k, xf, sx * (h.x - 0.035), h.y, sz * (h.z + 0.008), 0.07, size.y, 0.02, mat)
	var m := maxi(2, roundi(size.z / 0.17))
	for i in m:
		_b(k, xf, 0, size.y + 0.008, -h.z + size.z * (i + 0.5) / m, size.x, 0.02, size.z / m - 0.012, mat)
	if solid:
		_solid(k, xf, h.y, size)


# Oil drum with ribs; lid false = open (fire barrel).
static func barrel(k: LandmarkKit, xf: Transform3D, mat: String, r := 0.29, h := 0.88, lid := true, solid := true) -> void:
	var p := [[r - 0.01, 0.0], [r + 0.006, 0.0], [r + 0.006, 0.022], [r, 0.03], [r, h * 0.32], [r + 0.012, h * 0.335], [r + 0.012, h * 0.35], [r, h * 0.365], [r, h * 0.64], [r + 0.012, h * 0.655], [r + 0.012, h * 0.67], [r, h * 0.685],
		[r, h - 0.03], [r + 0.006, h - 0.022], [r + 0.006, h], [r - 0.012, h], [r - 0.012, h - 0.03]]
	if lid:
		p.append([0.0, h - 0.03])
	Smooth.lathe(k, xf, p, mat, 20)
	if solid:
		_solid(k, xf, h * 0.5, Vector3(r * 1.8, h, r * 1.8))


# Counter of length w: panelled front, kick recess, thick rounded top. depth d, height h.
static func counter(k: LandmarkKit, xf: Transform3D, w: float, h: float, d: float, front: String, frame: String, top: String, panel_m := 0.8, solid := true) -> void:
	_b(k, xf, 0, h * 0.5 + 0.03, -0.02, w - 0.04, h - 0.14, d - 0.10, front)
	_b(k, xf, 0, 0.06, -0.05, w - 0.08, 0.12, d - 0.16, frame)
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, h - 0.022, 0.01)), Vector3(w + 0.03, 0.044, d + 0.05), 0.016, top)
	var n := maxi(1, roundi(w / panel_m))
	for f: float in [-1.0, 1.0]:
		var z := (d * 0.5 - 0.07) * f + (-0.02 if f < 0.0 else -0.0) + 0.0
		_b(k, xf, 0, h - 0.09, z + 0.012 * f, w - 0.02, 0.09, 0.024, frame)
		_b(k, xf, 0, 0.17, z + 0.012 * f, w - 0.02, 0.10, 0.024, frame)
		for i in n + 1:
			_b(k, xf, clampf(-w * 0.5 + w * i / n, -w * 0.5 + 0.05, w * 0.5 - 0.05), h * 0.5 + 0.03, z + 0.013 * f, 0.09, h - 0.20, 0.024, frame)
		for i in n:
			_b(k, xf, -w * 0.5 + w * (i + 0.5) / n, h * 0.5 + 0.03, z + 0.008 * f, w / n - 0.20, h - 0.42, 0.018, front)
	if solid:
		_solid(k, xf, h * 0.5, Vector3(w, h, d))


# Base cabinet / dresser with drawers (cols x rows) or doors (rows = 1) and knobs.
static func cabinet(k: LandmarkKit, xf: Transform3D, size: Vector3, cols: int, rows: int, mat: String, metal: String, solid := true) -> void:
	_b(k, xf, 0, size.y * 0.5 + 0.03, 0, size.x - 0.03, size.y - 0.09, size.z - 0.03, mat)
	_b(k, xf, 0, 0.04, -0.02, size.x - 0.06, 0.08, size.z - 0.08, mat)
	_b(k, xf, 0, size.y - 0.014, 0.008, size.x, 0.028, size.z + 0.02, mat)
	for c in cols:
		for r in rows:
			var w := (size.x - 0.05) / cols
			var h := (size.y - 0.15) / rows
			var x := -size.x * 0.5 + 0.025 + w * (c + 0.5)
			var y := 0.10 + h * (r + 0.5)
			_b(k, xf, x, y, size.z * 0.5 - 0.006, w - 0.016, h - 0.016, 0.022, mat)
			if rows == 1:
				_b(k, xf, x, y, size.z * 0.5 + 0.002, w - 0.13, h - 0.13, 0.016, mat)
			var kn := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + ((w * 0.5 - 0.05) * (1.0 if c % 2 == 0 else -1.0) if rows == 1 else 0.0), y, size.z * 0.5 + 0.004))
			Smooth.lathe(k, kn, [[0.006, 0.0], [0.006, 0.014], [0.016, 0.022], [0.013, 0.032], [0.0, 0.034]], metal, 8)
	if solid:
		_solid(k, xf, size.y * 0.5, size)


# Teacher's / office desk with a drawer pedestal on each side and a modesty panel.
static func desk(k: LandmarkKit, xf: Transform3D, w: float, mat: String, metal: String, solid := true) -> void:
	_b(k, xf, 0, 0.745, 0, w, 0.036, 0.76, mat)
	_b(k, xf, 0, 0.45, -0.32, w - 0.10, 0.52, 0.02, mat)
	for s: float in [-1.0, 1.0]:
		cabinet(k, xf * Transform3D(Basis(), Vector3(s * (w * 0.5 - 0.25), 0, 0.0)), Vector3(0.44, 0.727, 0.70), 1, 3, mat, metal, false)
	if solid:
		_solid(k, xf, 0.38, Vector3(w, 0.76, 0.76))


# Pupil's desk with a book box, steel legs, and a chair behind it (front of the class = -z... the pupil looks to -z).
static func school_desk(k: LandmarkKit, xf: Transform3D, top: String, steel: String, seat: String, with_chair := true, solid := true) -> void:
	_b(k, xf, 0, 0.72, 0, 0.62, 0.026, 0.46, top, 0.0, 0.03)
	_b(k, xf, 0, 0.655, -0.01, 0.52, 0.09, 0.36, steel)
	for s: float in [-1.0, 1.0]:
		Smooth.tube(k, xf * Vector3(s * 0.26, 0.012, -0.21), xf * Vector3(s * 0.26, 0.012, 0.21), 0.014, steel, 5)
		Smooth.tube(k, xf * Vector3(s * 0.26, 0.012, 0.0), xf * Vector3(s * 0.25, 0.62, 0.0), 0.014, steel, 5)
	if solid:
		_solid(k, xf, 0.36, Vector3(0.6, 0.72, 0.44))
	if with_chair:
		chair(k, xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.48)), seat, steel, "shell")


# Iron radiator of n columns.
static func radiator(k: LandmarkKit, xf: Transform3D, n: int, mat: String) -> void:
	for i in n:
		Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3((i - (n - 1) * 0.5) * 0.065, 0.40, 0)), Vector3(0.052, 0.62, 0.14), 0.024, mat)
	for z: float in [0.12, 0.66]:
		Smooth.tube(k, xf * Vector3(-n * 0.0325 - 0.06, z, 0), xf * Vector3(n * 0.0325 + 0.06, z, 0), 0.017, mat, 7)
	Smooth.tube(k, xf * Vector3(-n * 0.0325 - 0.05, 0, 0), xf * Vector3(-n * 0.0325 - 0.05, 0.12, 0), 0.014, mat, 7)


# Bed / cot size (w, l) with a mattress, blanket and pillow; frame "iron" or "wood".
static func bed(k: LandmarkKit, xf: Transform3D, w: float, l: float, frame: String, sheet: String, blanket: String, style := "iron", seed := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for e: float in [-1.0, 1.0]:
		var eh := 1.0 if e < 0.0 else 0.72
		for s: float in [-1.0, 1.0]:
			if style == "iron":
				Smooth.lathe(k, xf * Transform3D(Basis(), Vector3(s * w * 0.5, 0, e * l * 0.5)), [[0.02, 0.0], [0.02, eh], [0.032, eh + 0.02], [0.022, eh + 0.05], [0.0, eh + 0.055]], frame, 8)
			else:
				_b(k, xf, s * w * 0.5, eh * 0.5, e * l * 0.5, 0.07, eh, 0.07, frame)
		if style == "iron":
			for y: float in [0.38, eh - 0.05]:
				Smooth.tube(k, xf * Vector3(-w * 0.5, y, e * l * 0.5), xf * Vector3(w * 0.5, y, e * l * 0.5), 0.013, frame, 6)
			for i in 5:
				Smooth.tube(k, xf * Vector3(-w * 0.5 + w * (i + 1) / 6.0, 0.38, e * l * 0.5), xf * Vector3(-w * 0.5 + w * (i + 1) / 6.0, eh - 0.05, e * l * 0.5), 0.007, frame, 5)
		else:
			_b(k, xf, 0, eh * 0.62, e * l * 0.5, w - 0.06, eh * 0.55, 0.03, frame)
	for s: float in [-1.0, 1.0]:
		_b(k, xf, s * (w * 0.5 - 0.01), 0.30, 0, 0.035, 0.12, l, frame)
	Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.43, 0)), Vector3(w - 0.06, 0.20, l - 0.08), 0.07, sheet)
	Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, r.randf_range(-0.15, 0.15)), Vector3(r.randf_range(-0.05, 0.05), 0.57, -l * 0.5 + 0.26)), Vector3(minf(w - 0.2, 0.62), 0.12, 0.36), 0.055, sheet)
	Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, r.randf_range(-0.06, 0.06)), Vector3(r.randf_range(-0.03, 0.03), 0.50, l * 0.16)), Vector3(w + 0.03, 0.16, l * 0.60), 0.05, blanket)
	_solid(k, xf, 0.28, Vector3(w, 0.56, l))


# Loose paper lying about: n sheets inside a radius.
static func papers(k: LandmarkKit, c: Vector3, radius: float, n: int, mat: String, seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for i in n:
		var a := r.randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * sqrt(r.randf()) * radius + Vector3.UP * (0.004 + 0.0015 * (i % 6))
		k._draw_box(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.03, 0.03)), p), Vector3(0.21, 0.002, 0.297), mat, [])


# Broken plaster / brick / tile on the floor: a low heap of n odd pieces up to `big` metres.
static func rubble(k: LandmarkKit, c: Vector3, radius: float, n: int, big: float, mats: Array, seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for i in n:
		var a := r.randf() * TAU
		var q := sqrt(r.randf())
		var s := big * r.randf_range(0.25, 1.0) * (1.1 - 0.6 * q)
		var p := c + Vector3(cos(a), 0, sin(a)) * q * radius + Vector3.UP * (s * 0.2 + (1.0 - q) * big * 0.35 * r.randf())
		k._draw_box(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.5, 0.5))), p), Vector3(s, s * r.randf_range(0.25, 0.6), s * r.randf_range(0.5, 0.9)), str(mats[r.randi() % mats.size()]), [])


# Framed picture / notice: xf = middle of the frame on the wall, z = out of it.
static func frame(k: LandmarkKit, xf: Transform3D, w: float, h: float, wood: String, face: String) -> void:
	_b(k, xf, 0, 0, 0.008, w - 0.04, h - 0.04, 0.012, face)
	for s: float in [-1.0, 1.0]:
		_b(k, xf, s * (w * 0.5 - 0.02), 0, 0.014, 0.04, h, 0.028, wood)
		_b(k, xf, 0, s * (h * 0.5 - 0.02), 0.014, w - 0.08, 0.04, 0.028, wood)
