# PlaceClubFront - D-227 the outside of the Kearney Country Club, an old prairie club of brick, clapboard and white trim (zone "out", y 0 = ground, front = -z unless said):
# club_window (white casing, glazing bars, shutters, keystone, flower box over a "glass" opening), club_dormer, club_chimney, club_gable (half timber, round louvre), club_cupola with its
# golfer vane, club_veranda (deck, columns, a roof you can walk on), club_porte (gabled carriage porch with the name), club_rail (white balustrade), club_urn, club_roof_solid.
# Depends on: PlaceMesh.
extends RefCounted

const WHITE := [0.78, 0.76, 0.69]
const GREEN := [0.10, 0.20, 0.14]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"club_window": _window(r, o)
		"club_dormer": _dormer(r, o)
		"club_chimney": _chimney(r, o)
		"club_gable": _gable(r, o)
		"club_cupola": _cupola(r, o)
		"club_veranda": _veranda(r, o)
		"club_porte": _porte(r, o)
		"club_rail": rail(r, float(o.w), o)
		"club_urn": urn(r, o)
		"club_roof_solid": _roof_solid(r, o)
		"club_cornice": _cornice(r, o)
		"club_belt":  # a white band round the house between the storeys
			var bw := float(o.w)
			r.c3(WHITE, 0.02)
			r.box(Vector3(-bw * 0.5, float(o.y) - 0.13, -0.05), Vector3(bw * 0.5, float(o.y) + 0.10, 0.01), "paint")
			r.box(Vector3(-bw * 0.5, float(o.y) + 0.10, -0.10), Vector3(bw * 0.5, float(o.y) + 0.15, 0.01), "paint")
		_: return false
	r.plain()
	return true


# Over an opening w wide from y0 to y1 in the wall behind the frame (+z). cols x rows panes, shutters, box = flowers that dried up.
static func _window(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var y0 := float(o.y0); var y1 := float(o.y1); var h := y1 - y0
	var a := -w * 0.5; var b := w * 0.5
	var cols := int(o.get("cols", maxi(2, roundi(w / 0.42)))); var rows := int(o.get("rows", maxi(2, roundi(h / 0.45))))
	r.c3(WHITE, 0.03)
	for q: Array in [[a - 0.13, y0, a, y1], [b, y0, b + 0.13, y1], [a - 0.17, y1, b + 0.17, y1 + 0.20]]:
		r.soft(Vector3((q[0] + q[2]) * 0.5, (q[1] + q[3]) * 0.5, -0.03), Vector3(q[2] - q[0], q[3] - q[1], 0.07), 0.012, "paint")
	r.soft(Vector3(0, y1 + 0.22, -0.06), Vector3(w + 0.44, 0.06, 0.15), 0.015, "paint")
	r.soft(Vector3(0, y1 + 0.10, -0.08), Vector3(0.18, 0.24, 0.06), 0.02, "paint")
	if y0 > 0.4:
		r.soft(Vector3(0, y0 - 0.05, -0.07), Vector3(w + 0.36, 0.09, 0.19), 0.02, "paint")
	for i in range(1, cols):
		var x := lerpf(a, b, float(i) / cols)
		var wide := 0.035 if cols % 2 == 0 and i == cols / 2 and w > 1.4 else 0.014
		r.box(Vector3(x - wide, y0, 0.065), Vector3(x + wide, y1, 0.105), "paint")
	for i in range(1, rows):
		var y := lerpf(y0, y1, float(i) / rows)
		var tall := 0.03 if i == rows / 2 else 0.013
		r.box(Vector3(a, y - tall, 0.068), Vector3(b, y + tall, 0.108), "paint")
	if bool(o.get("shutters", true)):
		var sw := minf(0.52, w * 0.36)
		for s: float in [-1.0, 1.0]:
			var hang := r.rng.randf()
			if hang < 0.07:
				continue  # this one is gone
			r.push(Vector3(s * (w * 0.5 + 0.17 + sw * 0.5), (y0 + y1) * 0.5 - (0.07 if hang < 0.16 else 0.0), -0.045), 0, 0, (5.0 * s if hang < 0.16 else 0.0))
			r.c3(o.get("shutter", GREEN), 0.10)
			for q: Array in [[-sw * 0.5, -sw * 0.5 + 0.06, -h * 0.5, h * 0.5], [sw * 0.5 - 0.06, sw * 0.5, -h * 0.5, h * 0.5], [-sw * 0.5, sw * 0.5, -h * 0.5, -h * 0.5 + 0.09], [-sw * 0.5, sw * 0.5, h * 0.5 - 0.09, h * 0.5], [-sw * 0.5, sw * 0.5, -0.045, 0.045]]:
				r.box(Vector3(q[0], q[2], -0.028), Vector3(q[1], q[3], 0.02), "paint")
			var n := int(h / 0.075)
			for i in n:
				var y := -h * 0.5 + 0.09 + (h - 0.18) * (i + 0.5) / n
				if absf(y) > 0.05 and r.rng.randf() > 0.05:
					r.push(Vector3(0, y, 0), 0, 32)
					r.box(Vector3(-sw * 0.5 + 0.055, -0.004, -0.03), Vector3(sw * 0.5 - 0.055, 0.004, 0.03), "paint", true)
					r.pop()
			r.pop()
	if bool(o.get("box", false)):
		r.c3(GREEN, 0.05)
		r.soft(Vector3(0, y0 - 0.20, -0.20), Vector3(w + 0.1, 0.22, 0.24), 0.02, "paint")
		for i in int(w * 26):
			var p := Vector3(r.rng.randf_range(a, b), y0 - 0.09, -0.20 + r.rng.randf_range(-0.09, 0.09))
			var dead := r.rng.randf() < 0.5
			r.vary(Color(0.36, 0.27, 0.13) if dead else Color(0.20, 0.27, 0.10), 0.3)
			var q := Vector3(r.rng.randf_range(-0.12, 0.12), r.rng.randf_range(0.05, 0.26) if r.rng.randf() < 0.7 else -0.2, r.rng.randf_range(-0.16, 0.04))
			r.face([p, p + q * 0.5 + Vector3(0.018, 0, 0), p + q, p + q * 0.5 - Vector3(0.018, 0, 0)], "cloth", true)


# A gabled dormer whose front stands at the frame, y = where its sill meets the slope; pitch = rise / run of the main roof.
static func _dormer(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.9)); var h := float(o.get("h", 1.5)); var pitch := float(o.get("pitch", 0.7)); var rise := w * 0.5 * 0.9
	var deep := h / pitch; var back := (h + rise) / pitch + 0.3
	var x := w * 0.5
	for s: float in [-1.0, 1.0]:  # cheeks: triangles that run into the slope
		r.c3(o.get("wall", [0.70, 0.67, 0.58]), 0.03)
		r.face([Vector3(s * x, 0, 0), Vector3(s * x, h, 0), Vector3(s * x, h, deep)], "siding", true)
	r.c3(o.get("wall", [0.70, 0.67, 0.58]), 0.03)
	r.face([Vector3(x, -0.25, 0), Vector3(-x, -0.25, 0), Vector3(-x, h, 0), Vector3(x, h, 0)], "siding")
	r.face([Vector3(x, h, 0), Vector3(-x, h, 0), Vector3(0, h + rise, 0)], "siding")
	r.c3(o.get("color", [0.34, 0.33, 0.31]), 0.05)
	var ov := 0.22
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * (x + ov), h - ov * 0.9, -ov); var k := Vector3(0, h + rise, -ov)
		var e2 := Vector3(e.x, e.y, deep); var k2 := Vector3(0, k.y, back)
		var f := [e, k, k2, e2]
		if s > 0.0:
			f.reverse()
		r.face(f, "shingle", true)
		r.c3(WHITE, 0.03)
		r.push((e + k) * 0.5, 0, 0, s * -rad_to_deg(atan2(k.y - e.y, absf(e.x))))
		r.box(Vector3(-e.distance_to(k) * 0.5, -0.15, -0.03), Vector3(e.distance_to(k) * 0.5, 0.02, 0.03), "paint")
		r.pop()
		r.c3(o.get("color", [0.34, 0.33, 0.31]), 0.05)
	r.plain()
	var gw := w - 0.7
	r.box(Vector3(-gw * 0.5, 0.18, -0.03), Vector3(gw * 0.5, h - 0.12, -0.015), "glass_dark")
	r.push(Vector3(0, 0, -0.10))
	_window(r, {"w": gw, "y0": 0.18, "y1": h - 0.12, "cols": 2 if gw < 1.0 else 4, "rows": 3, "shutters": false})
	r.pop()


# Brick stack w x d from y0 to y1 with a corbelled head, two pots and lead flashing where it leaves the roof (o.roof).
static func _chimney(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.3)); var d := float(o.get("d", 0.9)); var y0 := float(o.y0); var y1 := float(o.y1)
	var c: Array = o.get("color", [0.40, 0.25, 0.19]); var mat := str(o.get("mat", "brick"))
	r.c3(c, 0.03)
	if o.has("foot"):  # stands on the ground outside the wall: wide stone base, sloped shoulders
		var fw := float(o.foot); var ys := float(o.get("shoulder", 3.4))
		r.c3([0.62, 0.57, 0.47])
		for f: Array in [["x", -d * 0.5, -1.0, -fw * 0.5, fw * 0.5], ["z", -fw * 0.5, -1.0, -d * 0.5, d * 0.5], ["z", fw * 0.5, 1.0, -d * 0.5, d * 0.5]]:
			r.wface([f[0], f[1], f[2]], f[3], f[4], y0, ys, 0.0, "ledgestone")
		r.c3(WHITE)
		for s: float in [-1.0, 1.0]:
			r.face([Vector3(s * w * 0.5, ys + 0.9, -d * 0.5), Vector3(s * w * 0.5, ys + 0.9, d * 0.5), Vector3(s * fw * 0.5, ys, d * 0.5), Vector3(s * fw * 0.5, ys, -d * 0.5)], "stone", true)
			r.c3(c)
			r.face([Vector3(s * fw * 0.5, ys, -d * 0.5), Vector3(s * w * 0.5, ys + 0.9, -d * 0.5), Vector3(s * w * 0.5, ys, -d * 0.5)], mat, true)
		r.solid(Vector3(0, (y0 + ys) * 0.5, 0), Vector3(fw, ys - y0, d))
		y0 = ys
		r.c3(c, 0.03)
	for f: Array in [["x", -d * 0.5, -1.0, -w * 0.5, w * 0.5], ["x", d * 0.5, 1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -d * 0.5, d * 0.5], ["z", w * 0.5, 1.0, -d * 0.5, d * 0.5]]:
		r.wface([f[0], f[1], f[2]], f[3], f[4], y0, y1, 0.0, mat)
	for i in 3:
		r.c3(c, 0.05)
		var g := 0.05 * (i + 1)
		r.box(Vector3(-w * 0.5 - g, y1 - 0.42 + i * 0.12, -d * 0.5 - g), Vector3(w * 0.5 + g, y1 - 0.30 + i * 0.12, d * 0.5 + g), mat)
	r.c3([0.56, 0.54, 0.48])
	r.soft(Vector3(0, y1 + 0.0, 0), Vector3(w + 0.42, 0.13, d + 0.42), 0.03, "stone")
	for x: float in ([-w * 0.24, w * 0.24] if w > 1.0 else [0.0]):
		r.c3([0.52, 0.28, 0.19], 0.08)
		r.turned(Vector3(x, y1 + 0.05, 0), [[0.17, 0.0], [0.15, 0.08], [0.125, 0.42], [0.16, 0.46], [0.16, 0.52], [0.10, 0.52], [0.0, 0.40]], "stone", 12)
	if o.has("roof"):
		r.tint(0.30, 0.31, 0.32)
		r.box(Vector3(-w * 0.5 - 0.03, float(o.roof) - 0.5, -d * 0.5 - 0.03), Vector3(w * 0.5 + 0.03, float(o.roof) + 0.12, d * 0.5 + 0.03), "alum")
	if bool(o.get("solid", false)):
		r.solid(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w, y1 - y0, d))


# What fills a gable of base 2 * half at y0, peak y1: half timber over the wall behind (+z), a round louvre, brackets under the eaves.
static func _gable(r: PlaceMesh, o: Dictionary) -> void:
	var half := float(o.half); var y0 := float(o.y0); var y1 := float(o.y1); var k := (y1 - y0) / half
	r.c3(WHITE, 0.03)
	r.box(Vector3(-half, y0 - 0.02, -0.09), Vector3(half, y0 + 0.24, 0), "paint")
	var n := maxi(1, int(half / 1.35))
	for i in range(-n, n + 1):
		var x := i * 1.35
		var top := y0 + (half - absf(x)) * k - 0.25
		if top - y0 < 0.6 or absf(x) < 1.0:
			continue
		r.box(Vector3(x - 0.07, y0 + 0.2, -0.05), Vector3(x + 0.07, top, 0), "paint")
	var ym := y0 + (y1 - y0) * 0.42
	r.box(Vector3(-(half - (ym - y0) / k), ym - 0.07, -0.055), Vector3(half - (ym - y0) / k, ym + 0.07, 0), "paint")
	for s: float in [-1.0, 1.0]:  # braces
		var p0 := Vector3(s * 1.0, y0 + 0.24, 0); var p1 := Vector3(s * minf(half * 0.45, 2.7), ym - 0.05, 0)
		r.push((p0 + p1) * 0.5, 0, 0, rad_to_deg(atan2(p1.y - p0.y, p1.x - p0.x)))
		r.box(Vector3(-p0.distance_to(p1) * 0.5, -0.06, -0.045), Vector3(p0.distance_to(p1) * 0.5, 0.06, 0), "paint")
		r.pop()
	var rad := float(o.get("round", 0.62)); var yc := y0 + (y1 - y0) * float(o.get("at", 0.44))
	r.push(Vector3(0, yc, -0.06), 0, -90)
	r.c3(WHITE, 0.03)
	r.turned(Vector3.ZERO, [[rad - 0.04, -0.06], [rad - 0.02, 0.05], [rad + 0.10, 0.06], [rad + 0.14, 0.0], [rad + 0.14, -0.06]], "paint", 28)
	r.tint(0.05)
	r.turned(Vector3(0, -0.02, 0), [[rad, 0.0], [0.0, 0.002]], "black", 28)
	r.pop()
	var m := int(rad * 2 / 0.13)
	for i in m:
		var y := -rad + 0.13 * (i + 0.5)
		var hw := sqrt(maxf(0.0, rad * rad - y * y)) - 0.02
		if hw > 0.05:
			r.c3([0.62, 0.60, 0.53], 0.05)
			r.push(Vector3(0, yc + y, -0.05), 0, 35)
			r.box(Vector3(-hw, -0.005, -0.045), Vector3(hw, 0.005, 0.045), "paint", true)
			r.pop()
	if o.has("text"):
		r.word(str(o.text), "oswald", float(o.get("size", 0.42)), Vector3(0, ym + 0.42 if float(o.get("at", 0.44)) < 0.3 else y0 + 0.62, -0.02), 180.0, Color(0.72, 0.60, 0.32), -1.0, 0.04)


# White cornice with dentils along a wall, w long at y.
static func _cornice(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var y := float(o.y)
	r.c3(WHITE, 0.02)
	r.box(Vector3(-w * 0.5, y - 0.34, -0.05), Vector3(w * 0.5, y, 0), "paint")
	r.box(Vector3(-w * 0.5, y - 0.10, -0.16), Vector3(w * 0.5, y, 0), "paint")
	if bool(o.get("dentils", true)):
		var n := int(w / 0.34)
		for i in n:
			if r.rng.randf() < 0.97:
				r.box(Vector3(-w * 0.5 + (i + 0.28) * w / n, y - 0.21, -0.11), Vector3(-w * 0.5 + (i + 0.72) * w / n, y - 0.10, -0.04), "paint", true)


# Louvred lantern on the ridge with a copper cap; on it a golfer turns with the wind (he sticks now, half through his swing).
static func _cupola(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.y)
	r.c3(WHITE, 0.03)
	r.box(Vector3(-0.95, y - 0.9, -0.95), Vector3(0.95, y + 0.55, 0.95), "siding")
	r.soft(Vector3(0, y + 0.58, 0), Vector3(2.1, 0.12, 2.1), 0.03, "paint")
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.75, 0.75]:
			r.box(Vector3(x - 0.09, y + 0.6, z - 0.09), Vector3(x + 0.09, y + 2.0, z + 0.09), "paint")
	r.tint(0.04)
	r.box(Vector3(-0.66, y + 0.62, -0.66), Vector3(0.66, y + 2.0, 0.66), "black")
	for a in 4:
		r.push(Vector3(0, 0, 0), a * 90.0)
		for i in 9:
			r.c3([0.66, 0.64, 0.57], 0.05)
			r.push(Vector3(0, y + 0.72 + i * 0.145, -0.74), 0, 35)
			r.box(Vector3(-0.66, -0.006, -0.06), Vector3(0.66, 0.006, 0.06), "paint", true)
			r.pop()
		r.pop()
	r.c3(WHITE)
	r.soft(Vector3(0, y + 2.06, 0), Vector3(2.0, 0.16, 2.0), 0.04, "paint")
	r.c3([0.25, 0.40, 0.33], 0.04)
	r.turned(Vector3(0, y + 2.14, 0), [[1.12, 0.0], [0.92, 0.18], [0.52, 0.62], [0.20, 1.02], [0.08, 1.16], [0.05, 1.3], [0.0, 1.3]], "seam", 8)
	r.tint(0.09)
	r.pipe(Vector3(0, y + 3.4, 0), Vector3(0, y + 4.9, 0), 0.022, "iron", 6)
	for a in 4:
		var d := Vector3(sin(a * PI * 0.5), 0, cos(a * PI * 0.5))
		r.pipe(Vector3(0, y + 3.75, 0), Vector3(0, y + 3.75, 0) + d * 0.42, 0.012, "iron", 5)
	r.push(Vector3(0, y + 4.55, 0), float(o.get("wind", 35)))
	r.pipe(Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0), 0.016, "iron", 5)
	r.face([Vector3(0.8, 0.13, 0), Vector3(1.05, 0, 0), Vector3(0.8, -0.13, 0)], "iron", true)
	for t: Array in [[Vector3(-0.10, 0.02, 0), Vector3(-0.02, 0.42, 0), 0.045], [Vector3(0.12, 0.02, 0), Vector3(0.0, 0.42, 0), 0.045], [Vector3(0, 0.40, 0), Vector3(-0.05, 0.82, 0), 0.075], [Vector3(-0.05, 0.78, 0), Vector3(0.18, 1.02, 0), 0.032], [Vector3(-0.02, 0.74, 0), Vector3(0.20, 0.98, 0), 0.032], [Vector3(0.18, 0.96, 0), Vector3(-0.52, 1.20, 0), 0.014]]:
		r.pipe(t[0], t[1], t[2], "iron", 6, true)
	r.turned(Vector3(-0.07, 0.84, 0), [[0.0, 0.0], [0.07, 0.05], [0.07, 0.12], [0.12, 0.13], [0.0, 0.17]], "iron", 9)
	r.pop()


# White balustrade along x, w long, standing at y (o.y): posts every 2.4 m, turned balusters, some lost. ends = posts at both ends.
static func rail(r: PlaceMesh, w: float, o := {}) -> void:
	var y := float(o.get("y", 0.0)); var h := float(o.get("h", 0.95)); var c: Array = o.get("color", WHITE)
	var n := maxi(1, roundi(w / 2.4))
	r.c3(c, 0.03)
	for i in n + 1:
		var x := -w * 0.5 + w * i / n
		r.soft(Vector3(x, y + h * 0.5 + 0.03, 0), Vector3(0.24, h + 0.06, 0.24), 0.015, "paint")
		r.soft(Vector3(x, y + h + 0.10, 0), Vector3(0.32, 0.08, 0.32), 0.02, "paint")
		if bool(o.get("balls", false)):
			r.turned(Vector3(x, y + h + 0.13, 0), [[0.04, 0.0], [0.05, 0.03], [0.12, 0.10], [0.13, 0.16], [0.09, 0.25], [0.0, 0.29]], "paint", 12)
	r.soft(Vector3(0, y + h - 0.03, 0), Vector3(w, 0.09, 0.17), 0.02, "paint")
	r.soft(Vector3(0, y + 0.12, 0), Vector3(w, 0.07, 0.13), 0.015, "paint")
	var m := int(w / 0.17)
	for i in m:
		if r.rng.randf() < 0.06:
			continue
		var x := -w * 0.5 + (i + 0.5) * w / m
		r.turned(Vector3(x, y + 0.15, 0), [[0.035, 0.0], [0.035, 0.05], [0.018, 0.09], [0.042, 0.22], [0.022, 0.40], [0.018, h - 0.34], [0.035, h - 0.28], [0.035, h - 0.22]], "paint", 6)
	if bool(o.get("solid", true)):
		r.solid(Vector3(0, y + h * 0.5 + 0.05, 0), Vector3(w + 0.2, h + 0.15, 0.2))


static func urn(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.get("y", 0.0)); var s := float(o.get("size", 1.0))
	r.c3([0.60, 0.57, 0.50], 0.04)
	r.soft(Vector3(0, y + 0.22 * s, 0), Vector3(0.5, 0.44, 0.5) * s, 0.03, "stone")
	r.turned(Vector3(0, y + 0.44 * s, 0), [[0.17 * s, 0.0], [0.10 * s, 0.06 * s], [0.09 * s, 0.14 * s], [0.26 * s, 0.30 * s], [0.30 * s, 0.48 * s], [0.34 * s, 0.54 * s], [0.34 * s, 0.58 * s], [0.24 * s, 0.56 * s], [0.0, 0.50 * s]], "stone", 16)
	var green := bool(o.get("green", r.rng.randf() < 0.5))
	for i in 40:
		var a := r.rng.randf() * TAU; var h := r.rng.randf_range(0.2, 0.65) * s
		r.vary(Color(0.20, 0.27, 0.11) if green else Color(0.38, 0.29, 0.15), 0.3)
		var p := Vector3(sin(a) * 0.12, y + 0.95 * s, cos(a) * 0.12); var q := Vector3(sin(a) * r.rng.randf_range(0.1, 0.45) * s, h, cos(a) * r.rng.randf_range(0.1, 0.45) * s)
		var side := Vector3(cos(a), 0, -sin(a)) * 0.022
		r.face([p, p + q * 0.55 + side, p + q, p + q * 0.55 - side], "cloth", true)
	r.solid(Vector3(0, y + 0.5 * s, 0), Vector3(0.6, 1.0, 0.6) * s)


# Deck w x d (front edge at -z, house at +z) at y 0.12, columns in front, its roof is the balcony above at `up`. gaps = [[x0, x1]] without rail in front (steps are flush: no rail means way through).
static func _veranda(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var up := float(o.get("high", 3.6)); var g := 0.12
	var x0 := -w * 0.5
	r.c3([0.46, 0.44, 0.38], 0.04)
	r.level([x0, -d, -x0, 0], g + 0.004, "plank")
	r.c3([0.42, 0.27, 0.20])
	for f: Array in [["x", -d, -1.0, x0, -x0], ["z", x0, -1.0, -d, 0.0], ["z", -x0, 1.0, -d, 0.0]]:
		r.wface([f[0], f[1], f[2]], f[3], f[4], -0.6, g, 0.0, "brick")
	r.solid(Vector3(0, g * 0.5 - 0.3, -d * 0.5), Vector3(-x0 * 2.0, g + 0.6, d))
	for a: Array in o.get("ways", []):  # a ramp for the feet at each way down
		r.k.ramp(r.frame * Vector3(a[0], -0.03, -d - 1.15), r.frame * Vector3(a[0], g, -d), float(a[1]), 0.3, "")
		r.c3([0.60, 0.57, 0.50])
		r.soft(Vector3(a[0], 0.03, -d - 0.22), Vector3(float(a[1]) + 0.2, 0.08, 0.46), 0.015, "stone")
	var n := int(o.get("bays", maxi(2, roundi(w / 3.4))))
	var yb := up - 0.48
	for i in n + 1:
		var x := x0 + 0.28 + (w - 0.56) * i / n
		if o.has("skip") and i in o.skip:
			continue
		r.c3([0.42, 0.27, 0.20], 0.03)
		r.box(Vector3(x - 0.27, 0, -d + 0.03), Vector3(x + 0.27, 0.92, -d + 0.57), "brick")
		r.c3(WHITE, 0.03)
		r.soft(Vector3(x, 0.96, -d + 0.30), Vector3(0.66, 0.09, 0.66), 0.02, "stone")
		r.turned(Vector3(x, 1.0, -d + 0.30), [[0.23, 0.0], [0.23, 0.05], [0.19, 0.08], [0.175, 0.14], [0.17, 0.9], [0.145, yb - 1.16], [0.17, yb - 1.12], [0.145, yb - 1.08], [0.21, yb - 1.02], [0.21, yb - 1.0]], "paint", 16)
		r.solid(Vector3(x, 1.6, -d + 0.30), Vector3(0.5, 3.0, 0.5))
	r.c3(WHITE, 0.02)
	for z: Array in [[-d + 0.06, -d + 0.54]]:
		r.box(Vector3(x0, yb, z[0]), Vector3(-x0, up - 0.06, z[1]), "paint")
	for x: float in [x0, -x0 - 0.42]:
		r.box(Vector3(x, yb, -d + 0.1), Vector3(x + 0.42, up - 0.06, 0), "paint")
	r.c3([0.52, 0.60, 0.58], 0.03)  # the ceiling: haint blue boards
	r.level([x0 + 0.05, -d + 0.1, -x0 - 0.05, 0], up - 0.22, "siding", [], true)
	r.c3(o.get("deck", [0.36, 0.35, 0.33]), 0.03)
	r.level([x0 - 0.2, -d - 0.2, -x0 + 0.2, 0], up, "seam")
	r.c3(WHITE, 0.02)
	for q: Array in [[Vector3(x0 - 0.24, up - 0.16, -d - 0.24), Vector3(-x0 + 0.24, up + 0.02, -d - 0.16)], [Vector3(x0 - 0.24, up - 0.16, -d - 0.2), Vector3(x0 - 0.16, up + 0.02, 0)], [Vector3(-x0 + 0.16, up - 0.16, -d - 0.2), Vector3(-x0 + 0.24, up + 0.02, 0)]]:
		r.box(q[0], q[1], "paint")
	r.solid(Vector3(0, up - 0.15, -d * 0.5 - 0.1), Vector3(-x0 * 2.0 + 0.4, 0.3, d + 0.2))
	if bool(o.get("balcony", true)):
		r.push(Vector3(0, up, -d + 0.02))
		rail(r, w, {"y": 0.0, "h": 0.98})
		r.pop()
		for s: float in [-1.0, 1.0]:
			r.push(Vector3(s * (-x0), up, -d * 0.5 + 0.05), 90)
			rail(r, d - 0.1, {"y": 0.0, "h": 0.98})
			r.pop()


# Carriage porch in front of the door: the house at +z; four stone piers, a gable with the name.
static func _porte(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 8.4)); var d := float(o.get("d", 6.6)); var y := float(o.get("y", 3.5)); var peak := float(o.get("peak", 6.0))
	for s: float in [-1.0, 1.0]:
		for z: float in [-d + 0.55, -0.62]:
			var x := s * (w * 0.5 - 0.55)
			r.c3([0.62, 0.57, 0.47], 0.03)
			for f: Array in [["x", z - 0.42, -1.0, x - 0.42, x + 0.42], ["x", z + 0.42, 1.0, x - 0.42, x + 0.42], ["z", x - 0.42, -1.0, z - 0.42, z + 0.42], ["z", x + 0.42, 1.0, z - 0.42, z + 0.42]]:
				r.wface([f[0], f[1], f[2]], f[3], f[4], -0.3, 1.5, 0.0, "ledgestone")
			r.c3([0.60, 0.57, 0.50])
			r.soft(Vector3(x, 1.55, z), Vector3(1.0, 0.12, 1.0), 0.03, "stone")
			r.c3(WHITE, 0.03)
			for q: Array in [[-0.19, -0.19], [0.19, -0.19], [-0.19, 0.19], [0.19, 0.19]]:  # paired posts on the pier
				r.box(Vector3(x + q[0] - 0.11, 1.6, z + q[1] - 0.11), Vector3(x + q[0] + 0.11, y - 0.05, z + q[1] + 0.11), "paint")
			r.solid(Vector3(x, 1.7, z), Vector3(0.88, 3.5, 0.88))
	r.c3(WHITE, 0.03)
	for x: float in [-w * 0.5 + 0.55, w * 0.5 - 0.55]:
		r.box(Vector3(x - 0.2, y - 0.1, -d + 0.1), Vector3(x + 0.2, y + 0.34, 0), "paint")
	for z: float in [-d + 0.55, -0.62]:
		r.box(Vector3(-w * 0.5, y - 0.1, z - 0.2), Vector3(w * 0.5, y + 0.34, z + 0.2), "paint")
	r.c3([0.52, 0.60, 0.58], 0.03)
	r.level([-w * 0.5, -d + 0.1, w * 0.5, 0], y + 0.30, "siding", [], true)
	var k := (peak - y - 0.3) / (w * 0.5)
	r.c3(o.get("color", [0.34, 0.33, 0.31]), 0.04)
	var ov := 0.45
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * (w * 0.5 + ov), y + 0.3 - k * ov, -d - ov); var t := Vector3(0, peak, -d - ov)
		var f := [e, t, Vector3(0, peak, 0.05), Vector3(e.x, e.y, 0.05)]
		if s > 0.0:
			f.reverse()
		r.c3(o.get("color", [0.34, 0.33, 0.31]), 0.04)
		r.face(f, "shingle")
		var g := f.duplicate()
		g.reverse()
		r.c3([0.60, 0.57, 0.49])
		r.face(g.map(func(v: Vector3) -> Vector3: return v - Vector3.UP * 0.13), "plaster")
		r.c3(WHITE, 0.03)
		r.push((e + t) * 0.5, 0, 0, s * -rad_to_deg(atan2(t.y - e.y, absf(e.x))))
		r.box(Vector3(-e.distance_to(t) * 0.5 - 0.05, -0.24, -0.06), Vector3(e.distance_to(t) * 0.5, 0.03, 0.04), "paint")
		r.pop()
		r.box(Vector3(minf(e.x, e.x - s * 0.06), e.y - 0.20, -d - ov), Vector3(maxf(e.x, e.x - s * 0.06), e.y + 0.02, 0.05), "paint")
	r.c3([0.72, 0.69, 0.60])
	r.face([Vector3(w * 0.5, y + 0.3, -d + 0.35), Vector3(-w * 0.5, y + 0.3, -d + 0.35), Vector3(0, peak - 0.03, -d + 0.35)], "siding", true)
	r.c3(GREEN)
	r.soft(Vector3(0, y + 0.92, -d + 0.28), Vector3(w * 0.60, 0.78, 0.07), 0.02, "paint")
	r.c3([0.62, 0.50, 0.26])
	for q: Array in [[-w * 0.30 + 0.05, y + 0.57, w * 0.30 - 0.05, y + 0.59], [-w * 0.30 + 0.05, y + 1.25, w * 0.30 - 0.05, y + 1.27]]:
		r.box(Vector3(q[0], q[1], -d + 0.235), Vector3(q[2], q[3], -d + 0.25), "chrome")
	r.fit = w * 0.54
	r.word("KEARNEY COUNTRY CLUB", "oswald", 0.38, Vector3(0, y + 0.98, -d + 0.24), 180.0, Color(0.80, 0.68, 0.38), -1.0, 0.03)
	r.word("SINCE 1915   MEMBERS ONLY", "oswald", 0.17, Vector3(0, y + 0.68, -d + 0.24), 180.0, Color(0.80, 0.68, 0.38), -1.0, 0.02)
	r.fit = 0.0
	r.solid(Vector3(0, y + 0.3, -d * 0.5), Vector3(w, 0.3, d))
	r.push(Vector3(0, y + 0.28, -d * 0.5))  # the lantern in the middle
	r.tint(0.08)
	r.pipe(Vector3.ZERO, Vector3(0, -0.45, 0), 0.012, "iron", 5)
	for a in 6:
		var q := Vector3(sin(a * PI / 3.0), 0, cos(a * PI / 3.0)) * 0.19
		r.pipe(q - Vector3.UP * 0.5, q * 0.7 - Vector3.UP * 1.0, 0.011, "iron", 4)
	r.turned(Vector3(0, -0.52, 0), [[0.22, 0.0], [0.20, 0.05], [0.06, 0.13], [0.0, 0.14]], "iron", 6)
	r.plain()
	r.turned(Vector3(0, -0.98, 0), [[0.0, 0.0], [0.11, 0.0], [0.15, 0.42], [0.0, 0.42]], "lamp", 6)
	r.pop()


# Slopes nothing falls through: for the gable roofs [rect, axis, y0, y1].
static func _roof_solid(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect; var y0 := float(o.y0); var y1 := float(o.y1); var along_x := str(o.axis) == "x"
	var half := (float(q[3]) - float(q[1])) * 0.5 if along_x else (float(q[2]) - float(q[0])) * 0.5
	var L := Vector2(half, y1 - y0).length(); var a := atan2(y1 - y0, half)
	var c := Vector3((float(q[0]) + float(q[2])) * 0.5, (y0 + y1) * 0.5, (float(q[1]) + float(q[3])) * 0.5)
	for s: float in [-1.0, 1.0]:
		if along_x:
			r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, s * a), c + Vector3(0, -0.06, s * half * 0.5)), Vector3(float(q[2]) - float(q[0]), 0.12, L), "", true)
		else:
			r.k.box_xf(r.frame * Transform3D(Basis(Vector3.BACK, -s * a), c + Vector3(s * half * 0.5, -0.06, 0)), Vector3(L, 0.12, float(q[3]) - float(q[1])), "", true)
