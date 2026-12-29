# PlaceMotel - D-224 the motels: beds that were slept in (or never made), night stands, dressers with old televisions, window air conditioners, bathrooms, front desk with pigeon-holes,
# brochure rack, walkways with rails, outside stairs, shut room doors with numbers, ice machine corner, a drained pool, suitcases. Front = -z, y 0 = floor.
# Depends on: PlaceMesh, kitchen.gd (counter, monitor), openings.gd (door leaf), bars/fittings.gd (toilets, sinks).
extends RefCounted

const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const Openings := preload("res://tools/landmarks/places/openings.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"bed": _bed(r, o)
		"nightstand": _nightstand(r, o)
		"dresser": _dresser(r, o)
		"ac": _ac(r)
		"bathroom": _bathroom(r, o)
		"front_desk": _front_desk(r, o)
		"brochures": _brochures(r)
		"walkway": _walkway(r, o)
		"stairs_out": _stairs_out(r, o)
		"shut_door": _shut_door(r, o)
		"suitcase": _suitcase(r, o)
		"pool": _pool(r, o)
		"arm_chair": _arm_chair(r, o)
		"wardrobe": _wardrobe(r, o)
		"fireplace": _fireplace(r, o)
		_: return false
	r.plain()
	return true


# Head at +z. w 1.4 | 1.9; state: "made", "slept", "bare" (springs), "flipped" (mattress against the wall).
static func _bed(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.45)); var L := 2.0
	var c: Array = o.get("color", [0.42, 0.24, 0.18])
	var state := str(o.get("state", ["made", "slept", "slept", "bare"][r.rng.randi() % 4]))
	r.c3(o.get("wood", [0.42, 0.29, 0.19]), 0.05)
	r.soft(Vector3(0, 0.62, L * 0.5 + 0.03), Vector3(w + 0.12, 0.92, 0.06), 0.02, "wood")
	r.box(Vector3(-w * 0.5, 0.03, -L * 0.5), Vector3(w * 0.5, 0.18, L * 0.5), "wood")
	r.vary(Color(0.66, 0.62, 0.54), 0.05)
	if state == "bare":
		r.soft(Vector3(0, 0.28, 0), Vector3(w, 0.22, L), 0.04, "cloth")
		r.soft(Vector3(0.25, 0.50, 0.1), Vector3(w, 0.22, L), 0.07, "cloth", 14, 0, -6)
		r.mark(Vector3(0.2, 0.625, 0.1), Vector3.UP, 0.9, 0.9, 2)
	else:
		r.soft(Vector3(0, 0.28, 0), Vector3(w, 0.22, L), 0.04, "cloth")
		r.soft(Vector3(0, 0.49, 0), Vector3(w, 0.22, L), 0.07, "cloth")
		for s: float in ([-0.36, 0.36] if w > 1.3 else [0.0]):
			r.vary(Color(0.74, 0.71, 0.62), 0.06)
			r.soft(Vector3(s * w * 0.65 + r.rng.randf_range(-0.05, 0.05), 0.66, L * 0.5 - 0.26), Vector3(0.6, 0.15, 0.38), 0.065, "cloth", r.rng.randf_range(-12, 12), -10)
		r.c3(c, 0.08)
		if state == "made":
			r.drape([-w * 0.5 - 0.01, -L * 0.5 - 0.01, w * 0.5 + 0.01, L * 0.24], 0.635, [0.40, 0.40, 0.40, 0.0])
		else:  # thrown back: one side nearly on the floor, a thick fold where somebody got up
			var turn := r.rng.randf_range(-7, 7)
			r.push(Vector3.ZERO, turn)
			r.drape([-w * 0.5 + 0.02, -L * 0.5 - 0.02, w * 0.5 + 0.03, 0.02], 0.655, [0.22, 0.50, 0.36, 0.0], "cloth", 0.03)
			r.pop()
			var pts := PackedVector3Array()
			for k in 9:
				var x := lerpf(-w * 0.5 - 0.06, w * 0.5 + 0.08, k / 8.0)
				pts.append(Vector3(x, 0.66 - (0.10 if k in [0, 8] else 0.0) + 0.018 * sin(k * 2.1), 0.04 + 0.05 * sin(k * 1.3) - x * tan(deg_to_rad(turn))))
			r.tube(pts, 0.062, "cloth", 9)
	r.solid(Vector3(0, 0.3, 0), Vector3(w, 0.6, L))


static func _nightstand(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("wood", [0.42, 0.29, 0.19]), 0.05)
	r.soft(Vector3(0, 0.28, 0), Vector3(0.48, 0.56, 0.42), 0.012, "wood")
	r.soft(Vector3(0, 0.38, -0.215), Vector3(0.42, 0.18, 0.02), 0.005, "wood")
	r.plain()
	r.turned(Vector3(0, 0.38, -0.235), [[0.0, -0.01], [0.014, 0.0], [0.0, 0.01]], "chrome", 7)
	r.tint(0.40, 0.30, 0.22)  # lamp
	r.turned(Vector3(0.08, 0.56, 0.05), [[0.07, 0.0], [0.08, 0.02], [0.03, 0.05], [0.055, 0.14], [0.02, 0.24], [0.01, 0.30]], "stone", 12)
	r.tint(0.68, 0.60, 0.44)
	r.turned(Vector3(0.08, 0.82, 0.05), [[0.15, 0.0], [0.09, 0.20], [0.085, 0.20], [0.14, 0.0]], "cloth", 14)
	if bool(o.get("lit", false)):
		r.turned(Vector3(0.08, 0.84, 0.05), [[0.0, 0.0], [0.03, 0.03], [0.02, 0.08], [0.0, 0.09]], "lamp", 8)
	r.tint(0.08)  # the book in the drawer, and a phone
	r.soft(Vector3(-0.12, 0.58, 0.02), Vector3(0.17, 0.05, 0.2), 0.012, "plastic", 12)
	r.solid(Vector3(0, 0.28, 0), Vector3(0.48, 0.56, 0.42))


static func _dresser(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.4))
	r.c3(o.get("wood", [0.42, 0.29, 0.19]), 0.05)
	r.soft(Vector3(0, 0.38, 0), Vector3(w, 0.76, 0.46), 0.012, "wood")
	for i in 3:
		for s: float in [-0.25, 0.25]:
			var out := 0.14 if r.rng.randf() < 0.2 else 0.0
			r.c3(o.get("wood", [0.42, 0.29, 0.19]), 0.08)
			r.soft(Vector3(s * w, 0.14 + i * 0.235, -0.235 - out), Vector3(w * 0.47, 0.21, 0.022 + out), 0.005, "wood")
			r.plain()
			r.pipe(Vector3(s * w - 0.05, 0.15 + i * 0.235, -0.262 - out), Vector3(s * w + 0.05, 0.15 + i * 0.235, -0.262 - out), 0.006, "chrome", 5)
	if bool(o.get("tv", true)):
		r.push(Vector3(-w * 0.12, 0.76, 0.02), r.rng.randf_range(-15, 15))
		r.tint(0.12, 0.115, 0.11)
		r.soft(Vector3(0, 0.25, 0), Vector3(0.62, 0.48, 0.42), 0.04, "plastic")
		r.box(Vector3(-0.25, 0.08, -0.216), Vector3(0.19, 0.42, -0.208), "glass_dark")
		if r.rng.randf() < 0.4:
			r.mark(Vector3(-0.03, 0.25, -0.217), Vector3(0, 0, -1), 0.36, 0.32, 6)
		r.pop()
	r.solid(Vector3(0, 0.38, 0), Vector3(w, 0.76, 0.46))


static func _ac(r: PlaceMesh) -> void:  # the wheezing box under the window (wall at +z)
	r.tint(0.66, 0.62, 0.52)
	r.soft(Vector3(0, 0.36, -0.12), Vector3(1.06, 0.40, 0.26), 0.02, "plastic")
	r.tint(0.30, 0.28, 0.24)
	for i in 9:
		r.box(Vector3(-0.48, 0.22 + i * 0.026, -0.258), Vector3(0.48, 0.234 + i * 0.026, -0.25), "plastic")
	r.solid(Vector3(0, 0.3, -0.12), Vector3(1.06, 0.6, 0.26))


# Bathroom fittings along the back wall (+z): tub at -x with a curtain, toilet, vanity. w = width of the room (about 2.4 - 4).
static func _bathroom(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.6))
	r.push(Vector3(-w * 0.5 + 0.42, 0, 0))
	r.tint(0.74, 0.72, 0.64)
	for e: Array in [[-0.38, -1.5, -0.30, 0.0], [0.30, -1.5, 0.38, 0.0], [-0.30, -1.5, 0.30, -1.42], [-0.30, -0.08, 0.30, 0.0]]:
		r.box(Vector3(e[0], 0, e[1]), Vector3(e[2], 0.5, e[3]), "stone")
	r.tint(0.36, 0.28, 0.18)
	r.box(Vector3(-0.30, 0.06, -1.42), Vector3(0.30, 0.12, -0.08), "plastic")
	r.plain()
	r.pipe(Vector3(0.36, 1.95, -1.5), Vector3(0.36, 1.95, 0.0), 0.012, "chrome", 6)
	r.tube(PackedVector3Array([Vector3(-0.36, 1.9, -1.3), Vector3(-0.25, 1.98, -1.3), Vector3(-0.15, 1.92, -1.3)]), 0.012, "chrome", 6)
	var cc: Array = o.get("curtain", [0.60, 0.56, 0.44])
	var from := -1.45
	for i in 12:  # shower curtain pushed to one end
		var a := from + i * 0.055
		r.c3(cc, 0.08)
		r.face([Vector3(0.36 + 0.03 * float(i % 2), 0.28, a), Vector3(0.36 + 0.03 * float((i + 1) % 2), 0.28, a + 0.055), Vector3(0.36 + 0.012 * float((i + 1) % 2), 1.94, a + 0.055), Vector3(0.36 + 0.012 * float(i % 2), 1.94, a)], "cloth", true)
	r.solid(Vector3(0, 0.25, -0.75), Vector3(0.76, 0.5, 1.5))
	r.pop()
	F.toilet(r, Vector3(-w * 0.5 + 1.28, 0, -0.34))
	r.push(Vector3(w * 0.5 - 0.5, 0, -0.30))
	F.sinks(r, Vector3.ZERO, 0.0, 1)
	r.pop()
	r.pic("motel_rules", Vector3(w * 0.5 - 1.05, 1.6, 0.0), Vector3(0, 0, -1), 0.26, 3) if r.rng.randf() < 0.3 else null


static func _front_desk(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.2))
	Kitchen._counter(r, {"w": w, "h": 1.12, "front": ["wood", o.get("color", [0.40, 0.27, 0.18])], "top": [0.30, 0.20, 0.14], "top_mat": "wood", "tips": false})
	r.push(Vector3(w * 0.25, 1.12, 0.1))
	Kitchen.monitor(r, Vector3.ZERO, true)
	r.pop()
	r.tint(0.7)  # bell
	r.turned(Vector3(-w * 0.2, 1.12, -0.15), [[0.05, 0.0], [0.05, 0.01], [0.044, 0.02], [0.02, 0.042], [0.0, 0.05]], "chrome", 12)
	r.push(Vector3(0, 0, float(o.get("back", 1.7))))  # pigeon-holes with keys on the wall behind
	r.c3(o.get("color", [0.40, 0.27, 0.18]))
	r.box(Vector3(-0.9, 1.0, -0.18), Vector3(0.9, 2.0, 0.0), "wood")
	for i in 9:
		for j in 5:
			r.tint(0.09, 0.06, 0.045)
			r.box(Vector3(-0.86 + i * 0.192, 1.04 + j * 0.19, -0.19), Vector3(-0.70 + i * 0.192, 1.19 + j * 0.19, -0.178), "wood")
			if r.rng.randf() < 0.45:
				r.tint(0.72, 0.56, 0.24)
				r.pipe(Vector3(-0.78 + i * 0.192, 1.17 + j * 0.19, -0.2), Vector3(-0.78 + i * 0.192, 1.09 + j * 0.19, -0.2), 0.008, "chrome", 4)
				r.c3([0.56, 0.12, 0.10])
				r.box(Vector3(-0.80 + i * 0.192, 1.06 + j * 0.19, -0.204), Vector3(-0.76 + i * 0.192, 1.10 + j * 0.19, -0.196), "plastic")
	r.pop()


static func _brochures(r: PlaceMesh) -> void:
	r.tint(0.36, 0.25, 0.16)
	r.push(Vector3.ZERO, 0, 8)
	r.box(Vector3(-0.5, 0.0, -0.05), Vector3(0.5, 1.6, 0.0), "wood")
	for i in 7:
		for j in 4:
			if r.rng.randf() < 0.75:
				r.pack(Vector3(-0.42 + i * 0.14, 0.32 + j * 0.31, -0.075), Vector3(0.10, 0.21, 0.02), r.rng.randi() % 64)
			r.tint(0.36, 0.25, 0.16)
			r.box(Vector3(-0.48 + i * 0.14, 0.30 + j * 0.31, -0.10), Vector3(-0.36 + i * 0.14, 0.38 + j * 0.31, -0.09), "wood")
	r.pop()
	r.solid(Vector3(0, 0.8, 0), Vector3(1.0, 1.6, 0.25))


# Upper walkway along a wall (at +z): w long, d deep, floor at y; posts to the ground, steel rail. gaps = [[x0, x1]] where stairs arrive.
static func _walkway(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.get("d", 1.5)); var y := float(o.get("y", 3.6))
	r.tint(0.55, 0.53, 0.48)
	r.box(Vector3(-w * 0.5, y - 0.24, -d), Vector3(w * 0.5, y - 0.002, 0), "concrete")
	r.c3(o.get("edge", [0.30, 0.34, 0.44]), 0.03)
	r.box(Vector3(-w * 0.5 - 0.02, y - 0.30, -d - 0.04), Vector3(w * 0.5 + 0.02, y + 0.03, -d), "paint")
	r.solid(Vector3(0, y - 0.12, -d * 0.5), Vector3(w, 0.24, d))
	var n := maxi(1, roundi(w / 4.2))
	for i in n + 1:
		var x := -w * 0.5 + 0.1 + (w - 0.2) * i / n
		r.c3(o.get("post", [0.62, 0.60, 0.54]), 0.05)
		r.box(Vector3(x - 0.06, 0, -d + 0.02), Vector3(x + 0.06, float(o.get("top", 6.4)), -d + 0.14), "paint")
		r.solid(Vector3(x, 3.2, -d + 0.08), Vector3(0.14, 6.4, 0.14))
	var x0 := -w * 0.5
	for g: Array in o.get("gaps", []) + [[w * 0.5, w * 0.5]]:
		if float(g[0]) > x0 + 0.1:
			_rail(r, Vector3(x0, y, -d + 0.06), Vector3(float(g[0]), y, -d + 0.06), o.get("rail", [0.30, 0.34, 0.44]))
		x0 = float(g[1])
	for x: float in [-w * 0.5 + 0.04, w * 0.5 - 0.04]:
		if not bool(o.get("open_ends", false)) and signf(x) in o.get("ends", [-1.0, 1.0]):
			_rail(r, Vector3(x, y, -d + 0.06), Vector3(x, y, 0), o.get("rail", [0.30, 0.34, 0.44]))


static func _rail(r: PlaceMesh, a: Vector3, b: Vector3, c: Array) -> void:
	r.c3(c)
	for h: float in [1.05, 0.12]:
		r.pipe(a + Vector3.UP * h, b + Vector3.UP * h, 0.024, "paint", 6)
	var n := maxi(2, roundi(a.distance_to(b) / 0.13))
	for i in n + 1:
		if r.rng.randf() < 0.97:
			r.pipe(a.lerp(b, float(i) / n) + Vector3.UP * 0.12, a.lerp(b, float(i) / n) + Vector3.UP * 1.05, 0.009, "paint", 4)
	var d := b - a
	r.solid((a + b) * 0.5 + Vector3.UP * 0.55, Vector3(0.07, 1.1, d.length()), rad_to_deg(atan2(d.x, d.z)))


# Concrete treads on steel strings: climbs along +x from the frame to y.
static func _stairs_out(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 3.6)); var w := float(o.get("w", 1.2)); var run := float(o.get("run", 5.4))
	var n := roundi(y / 0.18)
	for i in n:
		r.vary(Color(0.55, 0.53, 0.48), 0.06)
		r.box(Vector3(run * i / n, y * (i + 1) / n - 0.06, -w * 0.5 + 0.04), Vector3(run * (i + 1) / n + 0.03, y * (i + 1) / n, w * 0.5 - 0.04), "concrete")
	var ang := rad_to_deg(atan2(y, run))
	for s: float in [-1.0, 1.0]:
		r.c3(o.get("rail", [0.30, 0.34, 0.44]))
		r.bx(Vector3(run * 0.5, y * 0.5 - 0.10, s * w * 0.5), Vector3(Vector2(run, y).length(), 0.26, 0.05), "paint", 0, 0, ang)
		r.pipe(Vector3(0, 0.95, s * w * 0.5), Vector3(run, y + 0.95, s * w * 0.5), 0.022, "paint", 6)
		for i in 12:
			var t := (i + 0.5) / 12.0
			r.pipe(Vector3(run * t, y * t, s * w * 0.5), Vector3(run * t, y * t + 0.95, s * w * 0.5), 0.009, "paint", 4)
	r.k.ramp(r.frame * Vector3(0, 0.0, 0), r.frame * Vector3(run, y, 0), w, 0.2, "") if r.frame.basis.is_equal_approx(Basis()) else _ramp(r, run, y, w)


static func _ramp(r: PlaceMesh, run: float, y: float, w: float) -> void:
	var L := Vector2(run, y).length()
	var b := Basis(Vector3.BACK, atan2(y, run))
	r.k.box_xf(r.frame * Transform3D(b, Vector3(run * 0.5, y * 0.5, 0) - b * Vector3(0, 0.1, 0)), Vector3(L, 0.2, w), "", true)


# A room door that stays shut, with its number, on a wall at +z.
static func _shut_door(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 0.95)); var H := float(o.get("h", 2.1))
	var c: Array = o.get("color", [0.20, 0.30, 0.40])
	r.tint(0.66, 0.62, 0.54)
	for e: Array in [[-w * 0.5 - 0.09, 0, -w * 0.5, H + 0.09], [w * 0.5, 0, w * 0.5 + 0.09, H + 0.09], [-w * 0.5, H, w * 0.5, H + 0.09]]:
		r.box(Vector3(e[0], e[1], -0.05), Vector3(e[2], e[3], 0.0), "paint")
	r.c3(c, 0.06)
	r.box(Vector3(-w * 0.5, 0.01, -0.025), Vector3(w * 0.5, H, 0.0), "paint")
	r.c3([c[0] * 0.85, c[1] * 0.85, c[2] * 0.85], 0.04)
	for q: Array in [[0.18, 0.75], [1.0, 0.95]]:
		for x: float in [-0.22, 0.22]:
			r.soft(Vector3(x * w, float(q[0]) + float(q[1]) * 0.5, -0.028), Vector3(w * 0.36, q[1], 0.016), 0.006, "paint")
	r.plain()
	r.turned(Vector3(w * 0.5 - 0.09, 1.0, -0.055), [[0.0, -0.03], [0.03, -0.01], [0.03, 0.01], [0.0, 0.03]], "chrome", 9)
	r.word(str(o.get("n", "101")), "oswald", 0.13, Vector3(0, 1.72, -0.045), 180, Color(0.82, 0.76, 0.58), -1.0, 0.008)
	if r.rng.randf() < 0.18:
		r.pic("motel_dnd", Vector3(w * 0.5 - 0.09, 0.84, -0.06), Vector3(0, 0, -1), 0.09)
	if r.rng.randf() < 0.12:
		r.mark(Vector3(0, 1.2, -0.03), Vector3(0, 0, -1), 0.7, 0.7, [8, 7, 4][r.rng.randi() % 3])


static func _suitcase(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.34, 0.22, 0.14]), 0.15)
	if bool(o.get("open", true)):
		r.soft(Vector3(0, 0.08, 0), Vector3(0.62, 0.15, 0.42), 0.03, "vinyl")
		r.push(Vector3(0, 0.15, 0.21), 0, -68)
		r.soft(Vector3(0, 0.05, 0.21), Vector3(0.62, 0.08, 0.42), 0.03, "vinyl")
		r.pop()
		for i in 5:
			r.col = Color.from_hsv(r.rng.randf(), 0.3, 0.5)
			r.soft(Vector3(r.rng.randf_range(-0.3, 0.3), 0.17, r.rng.randf_range(-0.25, 0.1)), Vector3(0.26, 0.07, 0.2), 0.03, "cloth", r.rng.randf() * 90)
	else:
		r.soft(Vector3(0, 0.24, 0), Vector3(0.66, 0.46, 0.2), 0.04, "vinyl")
		r.tint(0.1)
		r.tube(PackedVector3Array([Vector3(-0.08, 0.47, 0), Vector3(-0.06, 0.52, 0), Vector3(0.06, 0.52, 0), Vector3(0.08, 0.47, 0)]), 0.01, "plastic", 5)


# The pool behind its fence, half full of leaves: rim, basin 1.4 deep drawn, solid floor low. (Needs a ground hole from the map; here it is a raised tub 0.5 high.)
static func _pool(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 9.0)); var d := float(o.get("d", 4.6))
	r.tint(0.62, 0.60, 0.54)
	for e: Array in [[-w * 0.5 - 0.5, -d * 0.5 - 0.5, w * 0.5 + 0.5, -d * 0.5], [-w * 0.5 - 0.5, d * 0.5, w * 0.5 + 0.5, d * 0.5 + 0.5], [-w * 0.5 - 0.5, -d * 0.5, -w * 0.5, d * 0.5], [w * 0.5, -d * 0.5, w * 0.5 + 0.5, d * 0.5]]:
		r.box(Vector3(e[0], 0, e[1]), Vector3(e[2], 0.45, e[3]), "stone")
		r.solid(Vector3((float(e[0]) + float(e[2])) * 0.5, 0.22, (float(e[1]) + float(e[3])) * 0.5), Vector3(float(e[2]) - float(e[0]), 0.45, float(e[3]) - float(e[1])))
	r.tint(0.10, 0.15, 0.09)
	r.box(Vector3(-w * 0.5, 0.02, -d * 0.5), Vector3(w * 0.5, 0.24, d * 0.5), "bottles")
	for i in 60:
		r.vary(Color(0.30, 0.22, 0.09), 0.4)
		r.bx(Vector3(r.rng.randf_range(-w * 0.48, w * 0.48), 0.245, r.rng.randf_range(-d * 0.47, d * 0.47)), Vector3(0.10, 0.004, 0.07), "cloth", r.rng.randf() * 360)
	for x: float in [-0.22, 0.22]:
		r.tube(PackedVector3Array([Vector3(w * 0.3 + x, 0.1, -d * 0.5 + 0.1), Vector3(w * 0.3 + x, 1.1, -d * 0.5 + 0.05), Vector3(w * 0.3 + x, 1.15, -d * 0.5 - 0.25), Vector3(w * 0.3 + x, 0.45, -d * 0.5 - 0.35)]), 0.02, "chrome", 7)
	r.push(Vector3(-w * 0.2, 0.26, 0.4), 30)
	r.tint(0.72, 0.52, 0.12)
	r.ring(Vector3.ZERO, 0.34, 0.10, "plastic", 18, Basis(), 8)
	r.pop()


static func _arm_chair(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.36, 0.30, 0.22])
	r.c3(c, 0.06)
	r.soft(Vector3(0, 0.26, 0), Vector3(0.72, 0.26, 0.66), 0.05, "cloth")
	r.soft(Vector3(0, 0.44, -0.04), Vector3(0.52, 0.14, 0.56), 0.05, "cloth")
	r.soft(Vector3(0, 0.66, 0.28), Vector3(0.70, 0.66, 0.16), 0.07, "cloth", 0, 10)
	for s: float in [-0.32, 0.32]:
		r.soft(Vector3(s, 0.44, 0), Vector3(0.13, 0.34, 0.64), 0.05, "cloth")
	r.solid(Vector3(0, 0.3, 0), Vector3(0.74, 0.6, 0.7))


static func _wardrobe(r: PlaceMesh, o: Dictionary) -> void:  # an open closet corner: rail, hangers, an ironing board
	r.plain()
	r.pipe(Vector3(-0.5, 1.7, -0.25), Vector3(0.5, 1.7, -0.25), 0.014, "chrome", 6)
	r.c3(o.get("wood", [0.42, 0.29, 0.19]))
	r.box(Vector3(-0.5, 1.8, -0.5), Vector3(0.5, 1.83, 0.0), "wood")
	for i in 6:
		var x := -0.42 + i * 0.15
		r.plain()
		r.tube(PackedVector3Array([Vector3(x, 1.72, -0.25), Vector3(x, 1.62, -0.25), Vector3(x, 1.52, -0.44), Vector3(x, 1.52, -0.06), Vector3(x, 1.62, -0.25)]), 0.004, "chrome", 4)


static func _fireplace(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.70, 0.66, 0.56]))
	for x: float in [-0.75, 0.75]:
		r.box(Vector3(x - 0.14, 0, -0.32), Vector3(x + 0.14, 1.15, 0), "wood")
	r.box(Vector3(-0.89, 0.92, -0.32), Vector3(0.89, 1.15, 0), "wood")
	r.soft(Vector3(0, 1.19, -0.18), Vector3(2.0, 0.07, 0.44), 0.02, "wood")
	r.tint(0.48, 0.24, 0.17)
	r.box(Vector3(-0.61, 0, -0.24), Vector3(0.61, 0.92, -0.02), "brick")
	r.tint(0.03)
	r.box(Vector3(-0.42, 0.05, -0.26), Vector3(0.42, 0.72, -0.235), "paint")
	r.tint(0.10, 0.07, 0.05)
	for i in 3:
		r.pipe(Vector3(-0.28 + i * 0.05, 0.10 + i * 0.07, -0.32), Vector3(0.28 - i * 0.04, 0.10 + i * 0.07, -0.28), 0.045, "plank", 7, true)
	r.solid(Vector3(0, 0.6, -0.16), Vector3(1.8, 1.2, 0.36))
