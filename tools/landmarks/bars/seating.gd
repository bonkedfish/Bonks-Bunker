# BarSeating - D-218 what you sit on, eat off or hide behind in the raider bars: stools (round, saddle, crate), bentwood and ladder chairs, tables (pedestal,
# cask, plank) standing or kicked over as cover, booths, sofas, bunks, bedrolls. Every piece is drawn in the frame it is pushed to (front = -z, y 0 = floor)
# and brings its own collision when it is big enough to matter. Depends on: BarMesh.
extends RefCounted

const Small := preload("res://tools/landmarks/casino/small.gd")


static func stool(r: BarMesh, p: Vector3, kind := "round", c := Color(0.32, 0.05, 0.04), fallen := false) -> void:
	if fallen:
		r.push(p + Vector3(0, 0.19, 0), r.rng.randf() * 360.0, 90)
	else:
		r.push(p, r.rng.randf() * 360.0)
	match kind:
		"saddle":  # a cut-down saddle on a post
			r.turned(Vector3.ZERO, [[0.21, 0.0], [0.21, 0.02], [0.06, 0.05], [0.035, 0.08], [0.035, 0.62]], "iron", 12)
			r.col = c
			r.soft(Vector3(0, 0.70, 0.02), Vector3(0.25, 0.11, 0.40), 0.05, "leather")
			r.soft(Vector3(0, 0.79, 0.20), Vector3(0.28, 0.15, 0.06), 0.028, "leather", 0, 18)
			for s: float in [-1.0, 1.0]:
				r.soft(Vector3(s * 0.15, 0.56, 0.02), Vector3(0.03, 0.30, 0.26), 0.013, "leather", 0, 0, -s * 9)
				r.tube(PackedVector3Array([Vector3(s * 0.17, 0.42, 0.02), Vector3(s * 0.18, 0.30, 0.02), Vector3(s * 0.13, 0.27, 0.02), Vector3(s * 0.22, 0.27, 0.02), Vector3(s * 0.18, 0.30, 0.02)]), 0.008, "iron", 5)
			r.plain()
			r.turned(Vector3(0, 0.77, -0.16), [[0.026, 0.0], [0.022, 0.08], [0.04, 0.10], [0.036, 0.125], [0.0, 0.135]], "leather", 9)
		"crate":
			r.col = c
			crate(r, Vector3.ZERO, Vector3(0.38, 0.44, 0.38), 0.0, c)
			r.col = Color(0.5, 0.45, 0.35)
			r.soft(Vector3(0, 0.48, 0), Vector3(0.38, 0.08, 0.38), 0.03, "cloth")
		_:
			r.turned(Vector3.ZERO, [[0.20, 0.0], [0.20, 0.015], [0.06, 0.045], [0.026, 0.08], [0.026, 0.66]], "brass" if kind == "round" else "iron", 14)
			r.ring(Vector3(0, 0.29, 0), 0.155, 0.011, "brass" if kind == "round" else "iron", 18)
			for i in 3:
				var a := TAU * i / 3.0
				r.pipe(Vector3(0, 0.29, 0), Vector3(sin(a) * 0.155, 0.29, cos(a) * 0.155), 0.007, "iron", 4)
			r.col = c
			r.turned(Vector3.ZERO, [[0.14, 0.655], [0.18, 0.67], [0.19, 0.70], [0.175, 0.74], [0.12, 0.755], [0.0, 0.758]], "leather", 16)
			r.plain()
			r.turned(Vector3.ZERO, [[0.186, 0.672], [0.194, 0.68], [0.186, 0.69]], "brass" if kind == "round" else "iron", 16)
			if r.rng.randf() < 0.3:  # tape on the split seat
				r.tint(0.42, 0.42, 0.44)
				r.bx(Vector3(0.02, 0.757, 0.03), Vector3(0.05, 0.004, 0.2), "paint", r.rng.randf() * 90)
	r.plain()
	r.pop()


static func stools(r: BarMesh, a: Vector3, b: Vector3, n: int, kind: String, c: Color, down := []) -> void:
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		if i in down:
			stool(r, p + Vector3(r.rng.randf_range(-0.1, 0.4), 0, 0.1), kind, c, true)
		else:
			stool(r, p + Vector3(r.rng.randf_range(-0.05, 0.07), 0, r.rng.randf_range(-0.05, 0.05)), kind, c)


# kind: bent (bentwood, round seat), ladder (slat back, square seat), metal. fallen: on its back.
static func chair(r: BarMesh, p: Vector3, yaw: float, kind := "bent", c := Color(0.5, 0.36, 0.26), fallen := false) -> void:
	if fallen:
		r.push(p + Vector3(0, 0.24, 0), yaw, 90)
		r.push(Vector3(0, -0.2, 0))
	else:
		r.push(p, yaw)
	r.vary(c, 0.12)
	if kind == "metal":
		r.soft(Vector3(0, 0.45, 0), Vector3(0.38, 0.02, 0.38), 0.008, "tin")
		for s: float in [-1.0, 1.0]:
			r.tube(PackedVector3Array([Vector3(s * 0.19, 0, -0.20), Vector3(s * 0.17, 0.45, -0.16), Vector3(s * 0.17, 0.45, 0.17), Vector3(s * 0.16, 0.86, 0.22)]), 0.012, "tin", 6)
			r.pipe(Vector3(s * 0.17, 0.45, 0.15), Vector3(s * 0.20, 0, 0.21), 0.012, "tin", 6)
		r.soft(Vector3(0, 0.80, 0.215), Vector3(0.34, 0.13, 0.015), 0.006, "tin", 0, -7)
		r.soft(Vector3(0, 0.62, 0.195), Vector3(0.10, 0.26, 0.012), 0.005, "tin", 0, -7)
	else:
		for s: float in [-1.0, 1.0]:
			r.tube(PackedVector3Array([Vector3(s * 0.19, 0, -0.18), Vector3(s * 0.17, 0.44, -0.15)]), 0.016, "walnut", 7)
			r.tube(PackedVector3Array([Vector3(s * 0.19, 0, 0.22), Vector3(s * 0.17, 0.44, 0.16), Vector3(s * 0.165, 0.90, 0.23)]), 0.016, "walnut", 7)
			r.pipe(Vector3(s * 0.182, 0.2, -0.165), Vector3(s * 0.182, 0.2, 0.19), 0.009, "walnut", 5)
		if kind == "bent":
			r.turned(Vector3(0, 0.44, 0), [[0.19, -0.012], [0.205, 0.0], [0.205, 0.018], [0.18, 0.028], [0.0, 0.018]], "walnut", 16)
			var top := PackedVector3Array()
			for i in 9:
				var t := PI * i / 8.0
				top.append(Vector3(cos(t) * 0.165, 0.84 + sin(t) * 0.10, 0.235))
			r.tube(top, 0.015, "walnut", 7)
			var inner := PackedVector3Array()
			for i in 9:
				var t := PI * i / 8.0
				inner.append(Vector3(cos(t) * 0.09, 0.50 + sin(t) * 0.32, 0.18 + 0.05 * sin(t)))
			r.tube(inner, 0.010, "walnut", 6)
		else:
			r.soft(Vector3(0, 0.45, 0), Vector3(0.40, 0.035, 0.40), 0.012, "walnut")
			for y: float in [0.58, 0.71, 0.85]:
				r.soft(Vector3(0, y, 0.175 + (y - 0.44) * 0.12), Vector3(0.32, 0.07, 0.016), 0.006, "walnut", 0, -7)
	r.plain()
	r.pop()
	if fallen:
		r.pop()


# Round table on a turned post; over: tipped on its edge towards `yaw` as cover (solid).
static func table(r: BarMesh, p: Vector3, rad := 0.42, h := 0.74, c := Color(0.62, 0.5, 0.42), over := -999.0, top := "top") -> void:
	var tipped := over > -900.0
	if tipped:
		r.push(p + Vector3(0, rad, 0), over, -84)
		r.push(Vector3(0, -h, 0))
	else:
		r.push(p, r.rng.randf() * 360.0)
	r.turned(Vector3.ZERO, [[0.26, 0.0], [0.26, 0.02], [0.10, 0.055], [0.035, 0.10], [0.03, h - 0.12], [0.13, h - 0.045]], "iron", 14)
	r.col = c
	r.turned(Vector3.ZERO, [[0.0, h - 0.045], [rad - 0.02, h - 0.045], [rad, h - 0.03], [rad, h - 0.008], [rad - 0.012, h], [0.0, h]], top, 26)
	r.plain()
	r.pop()
	if tipped:
		r.pop()
		r.solid(p + Vector3(0, rad, 0), Vector3(rad * 1.9, rad * 2.0, 0.14), over)
	else:
		r.solid(p + Vector3(0, h * 0.5, 0), Vector3(rad * 1.3, h, rad * 1.3))


# A barrel standing (or lying with its ends along yaw), staves with hoops. r0 = middle radius.
static func barrel(r: BarMesh, p: Vector3, h := 0.92, rad := 0.33, c := Color(0.75, 0.56, 0.4), lying := -999.0, solid := true, segs := 18) -> void:
	var lay := lying > -900.0
	if lay:
		r.push(p + Vector3(0, rad, 0), lying, 90)
		r.push(Vector3(0, -h * 0.5, 0))
	else:
		r.push(p, r.rng.randf() * 360.0)
	var e := rad * 0.84
	r.vary(c, 0.1)
	r.turned(Vector3.ZERO, [[0.0, 0.03], [e - 0.03, 0.03], [e, 0.0], [rad * 0.94, h * 0.2], [rad, h * 0.5], [rad * 0.94, h * 0.8], [e, h], [e - 0.03, h], [e - 0.03, h - 0.03], [0.0, h - 0.03]], "barnwood", segs)
	r.plain()
	for q: Array in [[0.03, e + 0.006], [0.2, rad * 0.945], [0.36, rad * 0.985], [0.64, rad * 0.985], [0.8, rad * 0.945], [0.97, e + 0.006]]:
		r.turned(Vector3(0, h * float(q[0]) - 0.018, 0), [[q[1], 0.0], [float(q[1]) + 0.005, 0.0], [float(q[1]) + 0.005, 0.036], [q[1], 0.036]], "iron", segs)
	r.pop()
	if lay:
		r.pop()
	if solid:
		if lay:
			r.solid(p + Vector3(0, rad, 0), Vector3(rad * 1.7, rad * 1.8, h), lying)
		else:
			r.solid_round(p, rad, h)


# A plank table (w x d), solid.
static func plank_table(r: BarMesh, p: Vector3, yaw: float, w := 1.6, d := 0.8, h := 0.76, c := Color(0.8, 0.62, 0.46)) -> void:
	r.push(p, yaw)
	var n := maxi(3, roundi(d / 0.17))
	for i in n:
		r.vary(c, 0.14)
		var z := -d * 0.5 + d * (i + 0.5) / n
		r.soft(Vector3(r.rng.randf_range(-0.01, 0.01), h - 0.02, z), Vector3(w, 0.04, d / n - 0.008), 0.006, "barnwood")
	for s: float in [-1.0, 1.0]:
		r.col = c * 0.8
		r.soft(Vector3(s * (w * 0.5 - 0.16), h - 0.09, 0), Vector3(0.07, 0.09, d - 0.1), 0.008, "barnwood")
		for z: float in [-1.0, 1.0]:
			r.soft(Vector3(s * (w * 0.5 - 0.16), (h - 0.08) * 0.5, z * (d * 0.5 - 0.12)), Vector3(0.075, h - 0.08, 0.075), 0.008, "barnwood", 0, z * 4)
	r.soft(Vector3(0, 0.24, 0), Vector3(w - 0.32, 0.06, 0.05), 0.008, "barnwood")
	r.plain()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	r.pop()


# Two high-backed benches and a table between them (long axis z), against a wall at +x.
static func booth(r: BarMesh, p: Vector3, yaw: float, c: Color, wood: Color, top := "top", w := 1.45) -> void:
	r.push(p, yaw)
	for s: float in [-1.0, 1.0]:
		r.push(Vector3(0, 0, s * 0.62), 0.0 if s > 0 else 180.0)
		r.col = wood
		r.soft(Vector3(0, 0.20, 0.28), Vector3(w, 0.40, 0.50), 0.02, "walnut")
		r.soft(Vector3(0, 0.66, 0.60), Vector3(w, 1.32, 0.09), 0.02, "walnut")
		r.soft(Vector3(0, 1.35, 0.60), Vector3(w + 0.04, 0.05, 0.13), 0.015, "walnut")
		for e: float in [-1.0, 1.0]:
			r.soft(Vector3(e * (w * 0.5 - 0.03), 0.45, 0.33), Vector3(0.07, 0.90, 0.60), 0.02, "walnut")
		r.vary(c, 0.08)
		r.soft(Vector3(0, 0.45, 0.25), Vector3(w - 0.14, 0.13, 0.52), 0.05, "leather")
		var n := 6
		for i in n:  # channelled back
			r.soft(Vector3(-w * 0.5 + 0.07 + (w - 0.14) * (i + 0.5) / n, 0.86, 0.52), Vector3((w - 0.14) / n - 0.006, 0.72, 0.10), 0.04, "leather", 0, 5)
		if r.rng.randf() < 0.5:
			r.tint(0.40, 0.40, 0.42)
			r.bx(Vector3(r.rng.randf_range(-0.4, 0.4), 0.519, 0.2), Vector3(0.06, 0.004, 0.28), "paint", r.rng.randf_range(-50, 50))
		r.pop()
		r.solid(Vector3(0, 0.34, s * 0.90), Vector3(w, 0.68, 0.56))
		r.solid(Vector3(0, 0.68, s * 1.22), Vector3(w, 1.36, 0.12))
	r.plain()
	r.turned(Vector3(0.1, 0, 0), [[0.24, 0.0], [0.24, 0.02], [0.05, 0.06], [0.04, 0.70]], "iron", 12)
	r.col = wood
	r.soft(Vector3(0.02, 0.74, 0), Vector3(w - 0.12, 0.05, 0.68), 0.015, top)
	r.plain()
	r.solid(Vector3(0.02, 0.38, 0), Vector3(w - 0.2, 0.76, 0.6))
	r.pop()


static func sofa(r: BarMesh, p: Vector3, yaw: float, w: float, c: Color, mat := "leather") -> void:
	r.push(p, yaw)
	r.vary(c, 0.06)
	r.soft(Vector3(0, 0.20, 0.02), Vector3(w, 0.26, 0.80), 0.04, mat)
	var n := 2 if w < 1.8 else 3
	for i in n:
		var x := -w * 0.5 + 0.16 + (w - 0.32) * (i + 0.5) / n
		r.vary(c, 0.09)
		r.soft(Vector3(x, 0.40, -0.05), Vector3((w - 0.32) / n - 0.01, 0.17, 0.62), 0.06, mat, r.rng.randf_range(-2, 2), r.rng.randf_range(-2, 2))
		r.soft(Vector3(x, 0.66, 0.27), Vector3((w - 0.32) / n - 0.01, 0.46, 0.19), 0.075, mat, 0, r.rng.randf_range(9, 14), r.rng.randf_range(-2, 2))
	r.col = c * 0.9
	r.soft(Vector3(0, 0.45, 0.40), Vector3(w, 0.76, 0.14), 0.06, mat)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * (w * 0.5 - 0.09), 0.36, 0.02), Vector3(0.18, 0.52, 0.84), 0.07, mat)
	r.tint(0.3, 0.2, 0.14)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		r.turned(Vector3(s.x * (w * 0.5 - 0.1), 0, s.y * 0.32), [[0.02, 0.0], [0.03, 0.08]], "walnut", 8)
	r.plain()
	r.solid(Vector3(0, 0.3, 0.02), Vector3(w, 0.6, 0.84))
	r.pop()


# Slatted crate; bottles: necks standing in it.
static func crate(r: BarMesh, p: Vector3, size: Vector3, yaw: float, c := Color(0.8, 0.62, 0.45), solid := false, bottles := false) -> void:
	r.push(p, yaw)
	var h := size * 0.5
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		r.col = c * 0.85
		r.box(Vector3(e.x * h.x - (0.045 if e.x > 0 else 0.0), 0, e.y * h.z - (0.045 if e.y > 0 else 0.0)), Vector3(e.x * h.x + (0.0 if e.x > 0 else 0.045), size.y, e.y * h.z + (0.0 if e.y > 0 else 0.045)), "barnwood")
	var n := maxi(2, roundi(size.y / 0.14))
	for i in n:
		var y0 := size.y * i / n + 0.008
		var y1 := size.y * (i + 1) / n - 0.008
		r.vary(c, 0.14)
		for s: float in [-1.0, 1.0]:
			r.box(Vector3(-h.x, y0, s * h.z - 0.009), Vector3(h.x, y1, s * h.z + 0.009), "barnwood")
			r.box(Vector3(s * h.x - 0.009, y0, -h.z), Vector3(s * h.x + 0.009, y1, h.z), "barnwood")
	r.col = c * 0.8
	r.box(Vector3(-h.x, 0.01, -h.z), Vector3(h.x, 0.03, h.z), "barnwood")
	if bottles:
		r.col = Color(0.08, 0.06, 0.05)
		r.box(Vector3(-h.x + 0.01, 0.02, -h.z + 0.01), Vector3(h.x - 0.01, size.y - 0.09, h.z - 0.01), "paint")
		var nx := int(size.x / 0.095)
		var nz := int(size.z / 0.095)
		for i in nx:
			for j in nz:
				if r.rng.randf() < 0.75:
					r.col = [Color(0.35, 0.16, 0.05), Color(0.12, 0.30, 0.10)][int(r.rng.randf() * 2)]
					r.turned(Vector3(-h.x + size.x * (i + 0.5) / nx, size.y - 0.12, -h.z + size.z * (j + 0.5) / nz), [[0.034, 0.0], [0.030, 0.05], [0.013, 0.09], [0.013, 0.14], [0.0, 0.14]], "bottles", 7)
	elif size.y > 0.5:  # a lid of planks
		for i in 4:
			r.vary(c, 0.16)
			r.box(Vector3(-h.x + size.x * i / 4.0 + 0.004, size.y - 0.004, -h.z), Vector3(-h.x + size.x * (i + 1) / 4.0 - 0.004, size.y + 0.018, h.z), "barnwood")
	r.plain()
	if solid:
		r.solid(Vector3(0, h.y, 0), size)
	r.pop()


# A bunk: frame of `mat`, mattress, blanket thrown back, pillow. levels 1 or 2.
static func bunk(r: BarMesh, p: Vector3, yaw: float, c: Color, levels := 1, mat := "barnwood") -> void:
	r.push(p, yaw)
	var hgt := 0.36
	for lv in levels:
		var y := hgt + lv * 0.95
		r.tint(0.72, 0.56, 0.42)
		for s: float in [-1.0, 1.0]:
			r.soft(Vector3(s * 0.46, y - 0.06, 0), Vector3(0.05, 0.14, 1.96), 0.01, mat)
			r.soft(Vector3(0, y - 0.06, s * 0.97), Vector3(0.94, 0.14, 0.05), 0.01, mat)
		r.tint(0.66, 0.62, 0.52)
		r.soft(Vector3(0, y + 0.05, 0), Vector3(0.86, 0.15, 1.88), 0.055, "cloth", 0, 0, r.rng.randf_range(-1, 1))
		r.vary(Color(0.78, 0.74, 0.64), 0.1)
		r.soft(Vector3(r.rng.randf_range(-0.1, 0.1), y + 0.17, 0.70), Vector3(0.52, 0.12, 0.34), 0.055, "cloth", r.rng.randf_range(-14, 14))
		r.vary(c, 0.1)
		r.soft(Vector3(0.02, y + 0.12, -0.30), Vector3(0.92, 0.07, 1.20), 0.03, "cloth", r.rng.randf_range(-4, 4))
		r.soft(Vector3(0.06, y + 0.18, 0.30), Vector3(0.80, 0.10, 0.26), 0.045, "cloth", r.rng.randf_range(-12, 12))
		r.soft(Vector3(0.49, y - 0.02, -0.25), Vector3(0.03, 0.26, 1.0), 0.012, "cloth", 0, 0, 4)
	r.tint(0.6, 0.46, 0.34)
	var top := hgt + (levels - 1) * 0.95 + (0.42 if levels > 1 else 0.24)
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		r.soft(Vector3(e.x * 0.47, top * 0.5, e.y * 0.98), Vector3(top, 0.075, 0.075), 0.01, mat, 0, 0, 90)  # laid on its side and turned up: the grain runs along the post
	if levels > 1:
		for i in 4:
			r.pipe(Vector3(-0.2, 0.35 + i * 0.28, -1.03), Vector3(0.2, 0.35 + i * 0.28, -1.03), 0.016, mat, 6)
	r.plain()
	r.solid(Vector3(0, 0.25 if levels == 1 else 0.8, 0), Vector3(1.0, 0.5 if levels == 1 else 1.6, 2.0))
	r.pop()


static func bedroll(r: BarMesh, p: Vector3, yaw: float, c: Color) -> void:
	r.push(p, yaw)
	r.vary(c, 0.12)
	r.soft(Vector3(0, 0.05, 0), Vector3(0.66, 0.09, 1.75), 0.04, "cloth")
	r.vary(Color(c.b, c.r, c.g), 0.1)
	r.soft(Vector3(0.05, 0.11, -0.25), Vector3(0.70, 0.06, 1.05), 0.028, "cloth", 6)
	r.tint(0.7, 0.66, 0.56)
	r.soft(Vector3(0, 0.14, 0.66), Vector3(0.44, 0.12, 0.28), 0.055, "cloth", -10)
	r.plain()
	r.pop()
