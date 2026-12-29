# PlaceHotelFront - D-226 what makes the outside of a hotel: its windows (deep reveal, sill, mullion, the air conditioner's grille under the glass, drapes in every state a room can be left in,
# boards, a bed sheet with a word on it), porte-cochere, flat canopies, louvred screen and stair head on the roof, fins, belt courses, stains under sills, sheets hanging from windows,
# tents and hoses of the camp in front. Windows are openings "hw" (a room you can enter) and "hw_shut" (dark behind the drapes, wall whole inside).
# Options of a window: st drawn | half | sheer | bare | boards | broken | sheet | lit, cur colour, ac false = no grille, mull [shares], trim [out, wide, colour] = a surround, note text on the sheet.
# Depends on: PlaceMesh, openings.gd, street.gd.
extends RefCounted

const Street := preload("res://tools/landmarks/places/street.gd")
const T := 0.3


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"h_porte": _porte(r, o)
		"flat_canopy": _flat(r, o)
		"roof_screen": _screen(r, o)
		"stair_head": _head(r, o)
		"fin": _fin(r, o)
		"belt": _belt(r, o)
		"runs": _runs(r, o)
		"rope_sheets": _rope(r, o)
		"hose": _hose(r, o)
		"queue_rail": _queue(r, o)
		"flood_light": _flood(r, o)
		"army_tent": _tent(r, o)
		"patio_rail": _patio(r, o)
		"wall_pack": _pack(r)
		"green_bed": _planting(r, o)
		"painted": r.word(str(o.text), str(o.get("font", "marker")), float(o.size), Vector3(0, float(o.y), 0), 180.0, Color(o.ink[0], o.ink[1], o.ink[2]), -1.0, 0.012)
		_: return false
	r.plain()
	return true


static func _p(f: Array, s: float, y: float, d: float) -> Vector3:
	return BarMesh.wall_pt(f[0], f[1], f[2], s, y, d)


# --- windows ----------------------------------------------------------------------------------------------------------
static func window(r: PlaceMesh, f: Array, h: Array, d: Dictionary) -> void:
	var o: Dictionary = h[5] if h.size() > 5 else {}
	var W: Dictionary = d.get("window", {})
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	var shut := str(h[4]) == "hw_shut"
	var fc: Array = o.get("frame", W.get("frame", d.get("frame", [0.16, 0.155, 0.15])))
	var st := str(o.get("st", "drawn"))
	var ac := bool(o.get("ac", W.get("ac", true)))
	var deep := 0.13
	# linings and sill
	r.c3(o.get("reveal", W.get("reveal", [0.55, 0.53, 0.48])), 0.03)
	for q: Array in [[s0, s0 + 0.012, y0, y1], [s1 - 0.012, s1, y0, y1], [s0, s1, y1 - 0.012, y1]]:
		r.wbox(f, q[0], q[1], q[2], q[3], -T, 0.0, "stucco")
	if W.has("trim") or o.has("trim"):
		var t: Array = o.get("trim", W.get("trim", []))
		r.c3(t[2], 0.03)
		for q: Array in [[s0 - float(t[1]), s0, y0, y1 + float(t[1])], [s1, s1 + float(t[1]), y0, y1 + float(t[1])], [s0, s1, y1, y1 + float(t[1])]]:
			r.wbox(f, q[0], q[1], q[2], q[3], 0.0, float(t[0]), "stucco")
	r.c3(W.get("sill", [0.50, 0.48, 0.44]), 0.04)
	r.wbox(f, s0 - 0.06, s1 + 0.06, y0 - 0.07, y0 + 0.015, -T, 0.06, "stone")
	var g0 := y0 + 0.015
	if ac:  # the grille of the air conditioner, a transom over it
		var a1 := g0 + 0.44
		r.c3(W.get("grille", [0.42, 0.41, 0.38]), 0.06)
		r.wbox(f, s0 + 0.012, s1 - 0.012, g0, a1, -0.20, -0.13, "paint")
		var u0 := lerpf(s0, s1, 0.5) - minf(0.54, (s1 - s0) * 0.5 - 0.05)
		var u1 := lerpf(s0, s1, 0.5) + minf(0.54, (s1 - s0) * 0.5 - 0.05)
		if r.rng.randf() < 0.06:  # somebody took it out, or it fell out
			r.wquad(f, u0, u1, g0 + 0.04, a1 - 0.03, -0.125, "black")
		else:
			for i in 7:
				r.wbox(f, u0, u1, g0 + 0.05 + i * 0.053, g0 + 0.078 + i * 0.053, -0.13, -0.095, "alum")
		r.c3(fc, 0.02)
		r.wbox(f, s0, s1, a1, a1 + 0.06, -0.20, -deep + 0.05, "alum")
		g0 = a1 + 0.05
	# frame and mullions
	r.c3(fc, 0.02)
	for q: Array in [[s0 + 0.01, s0 + 0.065, g0, y1], [s1 - 0.065, s1 - 0.01, g0, y1], [s0, s1, y1 - 0.065, y1 - 0.01], [s0, s1, g0, g0 + 0.05]]:
		r.wbox(f, q[0], q[1], q[2], q[3], -0.20, -deep + 0.04, "alum")
	var cuts: Array = [0.0] + o.get("mull", W.get("mull", [0.5])) + [1.0]
	for i in range(1, cuts.size() - 1):
		var s := lerpf(s0, s1, cuts[i])
		r.wbox(f, s - 0.025, s + 0.025, g0, y1, -0.19, -deep + 0.035, "alum")
	# glass, pane by pane
	var hurt := r.rng.randi_range(0, cuts.size() - 2) if st == "broken" else -1
	for i in cuts.size() - 1:
		var a := lerpf(s0, s1, cuts[i]) + 0.03
		var b := lerpf(s0, s1, cuts[i + 1]) - 0.03
		if i == hurt:
			_shards(r, f, a, b, g0 + 0.05, y1 - 0.06)
		else:
			r.plain()
			r.wquad(f, a, b, g0 + 0.04, y1 - 0.06, -deep, "glass")
			if not shut:
				r.wquad([f[0], f[1], -float(f[2])], a, b, g0 + 0.04, y1 - 0.06, deep, "glass")
	if shut or st in ["boards", "sheet"]:
		_behind(r, f, s0, s1, g0, y1, st, o.get("cur", W.get("cur", [0.40, 0.36, 0.30])), shut)
	if st == "boards":
		load("res://tools/landmarks/places/openings.gd")._boards(r, [f[0], float(f[1]) - float(f[2]) * 0.06, f[2]], s0 + 0.04, s1 - 0.04, g0 + 0.08, y1 - 0.08, 4)
	if st == "sheet":
		_sheet(r, f, (s0 + s1) * 0.5, y0 + 0.5, minf(1.7, s1 - s0), str(o.get("note", "HELP")))


static func _shards(r: PlaceMesh, f: Array, a: float, b: float, y0: float, y1: float) -> void:
	load("res://tools/landmarks/places/openings.gd")._shards(r, f, a, b, y0, y1)


# What you see through the glass of a room nobody can enter: drapes (heavy ones in folds, or grey nets), then dark.
static func _behind(r: PlaceMesh, f: Array, s0: float, s1: float, y0: float, y1: float, st: String, cur: Array, shut: bool) -> void:
	if shut:
		if st == "lit":  # somebody still has a candle
			r.tint(1.0, 0.72, 0.38)
			r.wquad(f, s0, s1, y0, y1, -0.46, "lamp")
		else:
			r.tint(0.028, 0.028, 0.032)
			r.wquad(f, s0, s1, y0, y1, -0.46, "paint")
	var w := s1 - s0
	var parts: Array = []
	match st:
		"drawn":
			var g := r.rng.randf_range(0.02, 0.18) * w
			var m := lerpf(s0, s1, r.rng.randf_range(0.35, 0.65))
			parts = [[s0, m - g * 0.5, cur], [m + g * 0.5, s1, cur]]
		"half", "broken", "lit":
			parts = [[s0, s0 + w * r.rng.randf_range(0.12, 0.42), cur], [s1 - w * r.rng.randf_range(0.10, 0.36), s1, cur]]
		"sheer":
			parts = [[s0, s1, [0.62, 0.60, 0.54]]]
		"bare":
			if r.rng.randf() < 0.5:
				parts = [[s0, s0 + w * 0.16, cur]]
	for q: Array in parts:
		var a := float(q[0]); var b := float(q[1])
		var n := maxi(2, int((b - a) / 0.13))
		var torn := r.rng.randf() < 0.18
		for i in n:
			var u := lerpf(a, b, float(i) / n)
			var v := lerpf(a, b, float(i + 1) / n)
			var z0 := -0.26 - 0.05 * float(i % 2)
			var z1 := -0.26 - 0.05 * float((i + 1) % 2)
			var low := y0 - 0.02 + (r.rng.randf_range(0.0, 0.6) if torn else 0.0)
			r.c3(q[2], 0.10)
			var right: bool = (str(f[0]) == "x") == (float(f[2]) > 0.0)
			var pts := [_p(f, u, low, z0), _p(f, v, low, z1), _p(f, v, y1, z1), _p(f, u, y1, z0)] if right else [_p(f, v, low, z1), _p(f, u, low, z0), _p(f, u, y1, z0), _p(f, v, y1, z1)]
			r.quad(pts[0], pts[1], pts[2], pts[3], "cloth")


# A bed sheet hung out over the sill, with a word on it.
static func _sheet(r: PlaceMesh, f: Array, s: float, y: float, w: float, text: String) -> void:
	var out := _p([f[0], 0.0, f[2]], 0.0, 0.0, 1.0)
	r.push(_p(f, s, y, 0.075), rad_to_deg(atan2(out.x, out.z)), 0, r.rng.randf_range(-3, 3))
	var H := 1.9
	var n := 7
	for i in n:
		var u := lerpf(-w * 0.5, w * 0.5, float(i) / n)
		var v := lerpf(-w * 0.5, w * 0.5, float(i + 1) / n)
		var z0 := 0.035 * float(i % 2)
		var z1 := 0.035 * float((i + 1) % 2)
		r.vary(Color(0.66, 0.64, 0.56), 0.05)
		r.quad(Vector3(u, -H + 0.06 * sin(u * 5.0), z0), Vector3(v, -H + 0.06 * sin(v * 5.0), z1), Vector3(v, 0, z1 * 0.4), Vector3(u, 0, z0 * 0.4), "cloth")
	r.fit = w * 0.86
	r.word(text, "marker", 0.42, Vector3(0, -H * 0.55, 0.045), 0, Color(0.42, 0.08, 0.06), -1.0, 0.012)
	r.fit = 0.0
	r.pop()


# --- in front of the door ----------------------------------------------------------------------------------------------

# Porte-cochere: a roof w x d on clad columns posts [[x, z]]; deck from y0 up by h; soffit of boards with lamps, a word on the front (-z). beam true = the deck stands out over the posts.
static func _porte(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var y0 := float(o.get("y0", 4.4)); var h := float(o.get("h", 0.9)); var y1 := y0 + h
	var c: Array = o.get("color", [0.22, 0.21, 0.20])
	r.c3(o.get("soffit", [0.42, 0.29, 0.18]))
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], y0, "plank", [], true)
	r.tint(0.34, 0.33, 0.31)
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], y1 - 0.18, "asphalt")
	for s: Array in [["x", -d * 0.5, -1.0, -w * 0.5, w * 0.5], ["x", d * 0.5, 1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -d * 0.5, d * 0.5], ["z", w * 0.5, 1.0, -d * 0.5, d * 0.5]]:
		var f := [s[0], s[1], s[2]]
		var L := float(s[4]) - float(s[3])
		var n := maxi(1, roundi(L / 1.9))
		for i in n:  # metal panels with joints
			r.c3(c, 0.05)
			r.wbox(f, float(s[3]) + L * i / n + 0.006, float(s[3]) + L * (i + 1) / n - 0.006, y0 - 0.04, y1, -0.08, 0.0, "alum")
		r.c3(o.get("edge", [0.48, 0.34, 0.20]), 0.03)
		r.wbox(f, float(s[3]) - 0.05, float(s[4]) + 0.05, y0 - 0.12, y0 + 0.04, -0.14, 0.05, str(o.get("edge_mat", "alum")))
		r.c3([c[0] * 0.8, c[1] * 0.8, c[2] * 0.8])
		r.wbox(f, float(s[3]) - 0.05, float(s[4]) + 0.05, y1 - 0.02, y1 + 0.07, -0.2, 0.05, "alum")
	r.k.box_xf(r.frame * Transform3D(Basis(), Vector3(0, (y0 + y1) * 0.5, 0)), Vector3(w, h, d), "", true)
	var pw := float(o.get("post", 0.7))
	for p: Array in o.posts:
		r.push(Vector3(p[0], 0, p[1]))
		r.c3(o.get("stone", [0.50, 0.46, 0.40]), 0.04)
		_pillar(r, pw + 0.16, -0.05, 1.25, str(o.get("stone_mat", "ledgestone")))
		r.c3([0.56, 0.53, 0.47])
		r.soft(Vector3(0, 1.30, 0), Vector3(pw + 0.28, 0.10, pw + 0.28), 0.015, "stone")
		r.c3(o.get("post_color", c), 0.03)
		_pillar(r, pw, 1.35, y0, str(o.get("post_mat", "stucco")))
		r.solid(Vector3(0, y0 * 0.5, 0), Vector3(pw + 0.16, y0, pw + 0.16))
		r.pop()
	var nx := maxi(1, roundi(w / 3.2)); var nz := maxi(1, roundi(d / 3.2))
	for i in nx:
		for j in nz:
			var q := Vector3(lerpf(-w * 0.5, w * 0.5, (i + 0.5) / nx), y0 - 0.006, lerpf(-d * 0.5, d * 0.5, (j + 0.5) / nz))
			r.tint(0.30)
			r.turned(q + Vector3.DOWN * 0.012, [[0.0, 0.0], [0.13, 0.0], [0.13, 0.02], [0.0, 0.02]], "chrome", 14)
			if r.rng.randf() < float(o.get("lit", 0.3)):
				r.plain()
				r.bx(q + Vector3.DOWN * 0.016, Vector3(0.16, 0.006, 0.16), "lamp", 45)
	if o.has("text"):
		r.fit = w * 0.86
		r.word(str(o.text), "oswald", float(o.get("size", h * 0.55)), Vector3(0, (y0 + y1) * 0.5, -d * 0.5 - 0.02), 180.0, Color(o.ink[0], o.ink[1], o.ink[2]), float(o.get("word_lit", -1.0)), 0.07, 0.1)
		r.fit = 0.0


static func _pillar(r: PlaceMesh, w: float, y0: float, y1: float, mat: String) -> void:
	for f: Array in [["x", -w * 0.5, -1.0], ["x", w * 0.5, 1.0], ["z", -w * 0.5, -1.0], ["z", w * 0.5, 1.0]]:
		r.wface(f, -w * 0.5, w * 0.5, y0, y1, 0.0, mat)


static func _flat(r: PlaceMesh, o: Dictionary) -> void:  # over a side door, wall at +z: a thin slab on two rods
	var w := float(o.get("w", 2.6)); var d := float(o.get("d", 1.3)); var y := float(o.get("y", 2.75))
	r.c3(o.get("color", [0.22, 0.21, 0.20]), 0.03)
	r.box(Vector3(-w * 0.5, y, -d), Vector3(w * 0.5, y + 0.16, 0), "alum")
	for x: float in [-w * 0.38, w * 0.38]:
		r.pipe(Vector3(x, y + 0.14, -d * 0.85), Vector3(x, y + 0.95, 0), 0.016, "iron", 5)
	r.solid(Vector3(0, y + 0.08, -d * 0.5), Vector3(w, 0.16, d))


# --- the roof ---------------------------------------------------------------------------------------------------------
static func _screen(r: PlaceMesh, o: Dictionary) -> void:  # louvres round the machines; y 0 = the roof
	var w := float(o.w); var d := float(o.d); var h := float(o.get("h", 1.9))
	for f: Array in [["x", -d * 0.5, -1.0, w], ["x", d * 0.5, 1.0, w], ["z", -w * 0.5, -1.0, d], ["z", w * 0.5, 1.0, d]]:
		var L := float(f[3]) * 0.5
		var n := maxi(1, roundi(L * 2.0 / 2.4))
		for i in n:
			if r.rng.randf() < 0.09:
				continue
			r.c3(o.get("color", [0.44, 0.43, 0.40]), 0.05)
			for j in int(h / 0.16):
				r.wbox([f[0], f[1], f[2]], -L + 2.0 * L * i / n + 0.03, -L + 2.0 * L * (i + 1) / n - 0.03, 0.25 + j * 0.16, 0.36 + j * 0.16, -0.05, 0.02, "alum")
		for i in n + 1:
			r.tint(0.3)
			var p := _p([f[0], f[1], f[2]], -L + 2.0 * L * i / n, 0, -0.06)
			r.pipe(p, p + Vector3.UP * (h + 0.25), 0.03, "paint", 5)
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))


static func _head(r: PlaceMesh, o: Dictionary) -> void:  # the stairs' little house on the roof; door hole on -z (options side)
	var w := float(o.get("w", 4.2)); var d := float(o.get("d", 9.0)); var h := float(o.get("h", 2.9))
	r.c3(o.get("color", [0.42, 0.40, 0.36]), 0.03)
	var hole := [[-0.75, 0.75, 0.0, 2.15]]
	for f: Array in [["x", -d * 0.5, -1.0, w, hole], ["x", d * 0.5, 1.0, w, []], ["z", -w * 0.5, -1.0, d, []], ["z", w * 0.5, 1.0, d, []]]:
		r.wface([f[0], f[1], f[2]], -float(f[3]) * 0.5, float(f[3]) * 0.5, 0.0, h, 0.0, "stucco", f[4])
		r.wface([f[0], float(f[1]) - float(f[2]) * 0.16, -float(f[2])], -float(f[3]) * 0.5, float(f[3]) * 0.5, 0.0, h, 0.0, "block", f[4])
	r.box(Vector3(-w * 0.5 - 0.1, h, -d * 0.5 - 0.1), Vector3(w * 0.5 + 0.1, h + 0.14, d * 0.5 + 0.1), "alum")
	r.tint(0.5, 0.48, 0.42)
	for q: Array in [[-0.80, -0.75, 0.0, 2.2], [0.75, 0.80, 0.0, 2.2], [-0.8, 0.8, 2.15, 2.2]]:
		r.wbox(["x", -d * 0.5, -1.0], q[0], q[1], q[2], q[3], -0.17, 0.02, "paint")
	for b: Array in [[Vector3(-(w * 0.5 + 0.75) * 0.5, h * 0.5, -d * 0.5 + 0.08), Vector3(w * 0.5 - 0.75, h, 0.16)], [Vector3((w * 0.5 + 0.75) * 0.5, h * 0.5, -d * 0.5 + 0.08), Vector3(w * 0.5 - 0.75, h, 0.16)],
			[Vector3(0, (h + 2.15) * 0.5, -d * 0.5 + 0.08), Vector3(1.5, h - 2.15, 0.16)], [Vector3(0, h * 0.5, d * 0.5 - 0.08), Vector3(w, h, 0.16)],
			[Vector3(-w * 0.5 + 0.08, h * 0.5, 0), Vector3(0.16, h, d)], [Vector3(w * 0.5 - 0.08, h * 0.5, 0), Vector3(0.16, h, d)], [Vector3(0, h + 0.07, 0), Vector3(w, 0.14, d)]]:
		r.solid(b[0], b[1])


# --- trim -------------------------------------------------------------------------------------------------------------
static func _fin(r: PlaceMesh, o: Dictionary) -> void:  # an upright blade on a wall at +z
	r.c3(o.get("color", [0.42, 0.28, 0.17]), 0.03)
	r.box(Vector3(-float(o.get("w", 0.16)) * 0.5, float(o.get("y0", 0.0)), -float(o.get("d", 0.55))), Vector3(float(o.get("w", 0.16)) * 0.5, float(o.y1), 0.0), str(o.get("mat", "alum")))


static func _belt(r: PlaceMesh, o: Dictionary) -> void:  # a moulding along a wall at +z, w long
	r.c3(o.get("color", [0.62, 0.59, 0.52]), 0.03)
	var w := float(o.w); var y := float(o.y); var h := float(o.get("h", 0.24)); var out := float(o.get("out", 0.10))
	r.box(Vector3(-w * 0.5, y, -out), Vector3(w * 0.5, y + h, 0.0), str(o.get("mat", "stucco")))
	r.box(Vector3(-w * 0.5, y + h * 0.7, -out - 0.04), Vector3(w * 0.5, y + h, 0.0), str(o.get("mat", "stucco")))


static func _runs(r: PlaceMesh, o: Dictionary) -> void:  # dark water stains down a wall: list [[x, y, w, h, cell]]
	for q: Array in o.list:
		r.mark(Vector3(q[0], q[1], -0.012), Vector3(0, 0, -1), float(q[2]), float(q[3]), int(q[4]))


static func _pack(r: PlaceMesh) -> void:
	r.tint(0.20, 0.19, 0.18)
	r.soft(Vector3(0, 0, -0.10), Vector3(0.34, 0.24, 0.20), 0.03, "paint")
	r.tint(0.5, 0.46, 0.36)
	r.soft(Vector3(0, -0.05, -0.19), Vector3(0.28, 0.12, 0.05), 0.02, "plastic")


# Sheets knotted together, hanging down a wall at +z from y by `len`.
static func _rope(r: PlaceMesh, o: Dictionary) -> void:
	var y := float(o.y); var L := float(o.len)
	var pts := PackedVector3Array()
	var n := int(L / 0.45)
	for i in n + 1:
		pts.append(Vector3(0.05 * sin(i * 1.7), y - L * i / n, -0.10 - 0.02 * cos(i * 2.3)))
	for i in n:
		r.vary([Color(0.66, 0.64, 0.58), Color(0.44, 0.50, 0.56), Color(0.60, 0.52, 0.44)][(i / 3) % 3], 0.08)
		r.tube(PackedVector3Array([pts[i], (pts[i] + pts[i + 1]) * 0.5 + Vector3(0.012, 0, 0), pts[i + 1]]), 0.045 if i % 3 != 2 else 0.075, "cloth", 7)


# --- the camp ---------------------------------------------------------------------------------------------------------
static func _hose(r: PlaceMesh, o: Dictionary) -> void:
	r.c3(o.get("color", [0.42, 0.10, 0.07]))
	var pts := PackedVector3Array()
	for q: Array in o.pts:
		pts.append(Vector3(q[0], 0.075, q[1]))
	r.tube(pts, 0.035, "rubber" if bool(o.get("black", false)) else "cloth", 6)


static func _queue(r: PlaceMesh, o: Dictionary) -> void:  # steel crowd barriers in a row along x, n of them, some lying down
	for i in int(o.get("n", 4)):
		var down := r.rng.randf() < 0.18
		r.push(Vector3(i * 2.25, 0.05, r.rng.randf_range(-0.1, 0.1)), r.rng.randf_range(-6, 6), -86.0 if down else 0.0)
		r.tint(0.58, 0.57, 0.54)
		r.tube(PackedVector3Array([Vector3(-1.05, 0.15, 0), Vector3(-1.05, 1.0, 0), Vector3(-0.95, 1.1, 0), Vector3(0.95, 1.1, 0), Vector3(1.05, 1.0, 0), Vector3(1.05, 0.15, 0)]), 0.02, "steel", 6)
		r.pipe(Vector3(-1.05, 0.22, 0), Vector3(1.05, 0.22, 0), 0.016, "steel", 5)
		for j in 13:
			r.pipe(Vector3(-0.9 + j * 0.15, 0.22, 0), Vector3(-0.9 + j * 0.15, 1.1, 0), 0.007, "steel", 4)
		for x: float in [-0.8, 0.8]:
			r.pipe(Vector3(x, 0.16, -0.3), Vector3(x, 0.16, 0.3), 0.014, "steel", 5)
		if not down:
			r.solid(Vector3(0, 0.55, 0), Vector3(2.1, 1.1, 0.1))
		r.pop()


static func _flood(r: PlaceMesh, o: Dictionary) -> void:  # a light mast on a trailer, dead
	r.tint(0.50, 0.42, 0.14)
	r.soft(Vector3(0, 0.62, 0), Vector3(1.0, 0.7, 1.7), 0.04, "paint")
	r.tint(0.07)
	for s: float in [-0.6, 0.6]:
		r.push(Vector3(s, 0.32, 0.1), 0, 0, 90)
		r.turned(Vector3(0, -0.09, 0), [[0.0, 0.0], [0.30, 0.0], [0.32, 0.05], [0.32, 0.13], [0.30, 0.18], [0.0, 0.18]], "rubber", 14)
		r.pop()
	r.tint(0.6)
	var lean := float(o.get("lean", 0.0))
	r.push(Vector3(0, 0.95, -0.5), 0, 0, lean)
	r.pipe(Vector3.ZERO, Vector3(0, 5.6, 0), 0.05, "steel", 8)
	r.pipe(Vector3(-0.8, 5.5, 0), Vector3(0.8, 5.5, 0), 0.03, "steel", 6)
	for i in 4:
		r.push(Vector3(-0.6 + (i % 2) * 1.2, 5.75 - (i / 2) * 0.5, -0.06), 0, -20)
		r.tint(0.25)
		r.soft(Vector3.ZERO, Vector3(0.5, 0.38, 0.14), 0.03, "paint")
		r.tint(0.7, 0.68, 0.6)
		r.bx(Vector3(0, 0, -0.075), Vector3(0.42, 0.3, 0.01), "glass_dark")
		r.pop()
	r.pop()
	r.solid(Vector3(0, 0.6, 0), Vector3(1.4, 1.2, 1.8))


# A long frame tent of the camp (open to -z): w x d, olive cloth with a sagging ridge, side walls rolled up here and there.
static func _tent(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 5.0)); var d := float(o.get("d", 7.0)); var h := 1.75; var top := 2.75
	var c: Array = o.get("color", [0.27, 0.28, 0.19])
	var n := maxi(2, roundi(d / 1.6))
	var at := func(i: int, j: int) -> Vector3:  # i along z, j 0 left eave .. 2 ridge .. 4 right eave
		var z := -d * 0.5 + d * i / n
		var sag := 0.10 * sin(PI * float(i % 2)) + 0.07 * float(i % 2)
		return [Vector3(-w * 0.5, h - sag * 0.4, z), Vector3(-w * 0.25, (h + top) * 0.5 - sag * 1.2, z), Vector3(0, top - sag, z), Vector3(w * 0.25, (h + top) * 0.5 - sag * 1.2, z), Vector3(w * 0.5, h - sag * 0.4, z)][j]
	for i in n:
		for j in 4:
			r.c3(c, 0.07)
			r.face([at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)], "cloth", true)
		for s: float in [-1.0, 1.0]:
			if r.rng.randf() < 0.25:
				continue
			var a: Vector3 = at.call(i, 0 if s < 0 else 4)
			var b: Vector3 = at.call(i + 1, 0 if s < 0 else 4)
			r.c3(c, 0.09)
			r.face([Vector3(a.x + s * 0.12, 0.02, a.z), Vector3(b.x + s * 0.12, 0.02, b.z), b, a], "cloth", true)
	r.c3(c, 0.05)
	r.face([Vector3(-w * 0.5, 0.02, d * 0.5), Vector3(w * 0.5, 0.02, d * 0.5), at.call(n, 4), at.call(n, 2), at.call(n, 0)], "cloth", true)
	r.tint(0.42, 0.40, 0.36)
	for i in n + 1:
		for j: int in [0, 2, 4]:
			var p: Vector3 = at.call(i, j)
			if j != 2 or i in [0, n]:
				r.pipe(Vector3(p.x, 0, p.z), p, 0.022, "steel", 5)
	for s: float in [-1.0, 1.0]:
		r.solid(Vector3(s * w * 0.5, 0.9, 0), Vector3(0.08, 1.8, d))


static func _patio(r: PlaceMesh, o: Dictionary) -> void:  # black steel fence along x, w long
	var w := float(o.w)
	r.tint(0.10)
	for y: float in [0.15, 1.15]:
		r.pipe(Vector3(-w * 0.5, y, 0), Vector3(w * 0.5, y, 0), 0.018, "iron", 5)
	for i in int(w / 0.13) + 1:
		if r.rng.randf() < 0.96:
			r.pipe(Vector3(-w * 0.5 + i * 0.13, 0.05, 0), Vector3(-w * 0.5 + i * 0.13, 1.25, 0), 0.008, "iron", 4)
	for i in int(w / 2.4) + 1:
		r.box(Vector3(-w * 0.5 + i * 2.4 - 0.03, 0, -0.03), Vector3(-w * 0.5 + i * 2.4 + 0.03, 1.35, 0.03), "iron")
	r.solid(Vector3(0, 0.62, 0), Vector3(w, 1.25, 0.08))


# A strip of planting w x d with a kerb: mulch, shrubs gone wild or dead, tall grasses, a boulder. Nothing to bump into but the kerb.
static func _planting(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.get("d", 1.6))
	r.tint(0.17, 0.12, 0.08)
	r.box(Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0.11, d * 0.5), "carpet", false)
	for e: Array in [[-w * 0.5 - 0.15, -d * 0.5 - 0.15, w * 0.5 + 0.15, -d * 0.5], [-w * 0.5 - 0.15, d * 0.5, w * 0.5 + 0.15, d * 0.5 + 0.15], [-w * 0.5 - 0.15, -d * 0.5, -w * 0.5, d * 0.5], [w * 0.5, -d * 0.5, w * 0.5 + 0.15, d * 0.5]]:
		r.vary(Color(0.58, 0.56, 0.51), 0.05)
		r.box(Vector3(e[0], -0.1, e[1]), Vector3(e[2], 0.15, e[3]), "concrete", false)
	r.solid(Vector3(0, 0.05, 0), Vector3(w + 0.3, 0.2, d + 0.3))
	for i in int(w * d / 0.75):
		var p := Vector3(r.rng.randf_range(-w, w) * 0.46, 0.1, r.rng.randf_range(-d, d) * 0.4)
		var dead := r.rng.randf() < 0.35
		if r.rng.randf() < 0.5:  # a shrub: leaves round a few sticks
			var s := r.rng.randf_range(0.35, 0.7)
			for k in 5:
				r.vary(Color(0.24, 0.17, 0.11), 0.2)
				r.pipe(p, p + Vector3(r.rng.randf_range(-1, 1) * s * 0.7, s * r.rng.randf_range(0.7, 1.2), r.rng.randf_range(-1, 1) * s * 0.7), 0.012, "plank", 4)
			for k in (14 if dead else 60):
				var v := Vector3(r.rng.randf_range(-1, 1), r.rng.randf_range(-0.6, 1), r.rng.randf_range(-1, 1))
				v = v.normalized() * s * r.rng.randf_range(0.65, 1.0)
				var c := p + Vector3(0, s * 0.75, 0) + v * Vector3(1, 0.75, 1)
				var a := Vector3(r.rng.randf_range(-1, 1), r.rng.randf_range(-0.5, 0.5), r.rng.randf_range(-1, 1)).normalized() * 0.09
				var b := a.cross(v).normalized() * 0.06
				r.vary(Color(0.34, 0.24, 0.12) if dead else Color(0.19, 0.27, 0.10), 0.3)
				r.face([c - a, c + b, c + a, c - b], "cloth", true)
		else:  # a tuft of grass
			var h := r.rng.randf_range(0.5, 1.1)
			for k in 22:
				var a := r.rng.randf() * TAU
				var q := Vector3(sin(a), 0, cos(a))
				var t := Vector3(cos(a), 0, -sin(a)) * 0.012
				var tip := p + q * h * r.rng.randf_range(0.2, 0.55) + Vector3.UP * h * r.rng.randf_range(0.7, 1.0)
				r.vary(Color(0.50, 0.42, 0.24), 0.2)
				r.face([p - t, p + t, p + q * h * 0.14 + Vector3.UP * h * 0.55 + t], "cloth", true)
				r.face([p + q * h * 0.14 + Vector3.UP * h * 0.55 + t, tip, p + q * h * 0.14 + Vector3.UP * h * 0.55 - t], "cloth", true)
