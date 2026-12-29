# PlaceBrickFront - D-227 The Bricks: the fronts of a main street of 1880-1925, every lot its own. "front" draws one front in the plane z 0 (looks to -z, w wide, the house behind it at +z): brick with
# real window holes (square, flat arch, round arch; stone, brick or painted caps), pilasters, belts, an iron and glass shop front with bulkhead, transom and recessed door, awning or hung canopy, a cornice
# (corbelled brick, pressed metal with brackets, stone, stepped, gable with the builder's name, clay tiles, mansard, art deco keys, sheet-metal slip cover), painted signs. "house" = such a front on a closed
# house: walls, roof, parapet, solids, shop window with something in it. "shop_door" = the recessed way into a house one can enter. "fire_escape", "ghost" (old painted advertisement on a side wall),
# "ruin" (a burnt-out lot), "roof_plank", "roof_stairs", "string_lights".
# Zone "out" is seen from afar, "d" = fine parts seen from near. Data: tools/places/bricks_plan.py. Depends on: PlaceMesh, openings.gd (boards, shards), brick_windows.gd (what lies in the windows).
extends RefCounted

const Openings := preload("res://tools/landmarks/places/openings.gd")
const Goods := preload("res://tools/landmarks/places/brick_windows.gd")
const F := ["x", 0.0, -1.0]      # the front: s = x, d = out to the street
const REC := 1.25                # how deep the door stands back
const HS := 3.35                 # height of a shop front


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"front": front(r, o)
		"house": _lot(r, o)
		"shop_door": _shop_door(r, o)
		"fire_escape": _fire_escape(r, o)
		"ghost": _ghost(r, o)
		"roof_plank": _plank(r, o)
		"string_lights": _string(r, o)
		"alley_door": _alley_door(r, o)
		"ruin": _ruin(r, o)
		_: return false
	return true


static func _c(o: Dictionary, key: String, otherwise: Array) -> Array:
	return o.get(key, otherwise)


# --- the front ------------------------------------------------------------------------------------------------------------

# o: w, h (foot of the cornice), brick [material, colour], trim (stone colour), win [[y, height, [middle, ...], width, kind, {sill, head, st}]], cornice {kind, h, colour, text}, belts [[y, h, out, material, colour]],
# piers [half width at the ends, out], shop {...} or none, awning, canopy, sign, words.
static func front(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var w := float(o.w)
	var a := -w * 0.5
	var b := w * 0.5
	var h := float(o.h)
	var brick: Array = o.get("brick", ["brick", [0.62, 0.40, 0.31]])
	var trim := _c(o, "trim", [0.66, 0.60, 0.50])
	var holes: Array = []
	var wins: Array = []
	var shops: Array = o.shops if o.has("shops") else ([o.shop] if o.has("shop") else [])
	for s: Dictionary in shops:
		holes.append([float(s.get("x0", a + 0.35)), float(s.get("x1", b - 0.35)), -1.0, float(s.get("hs", HS))])
	for row: Array in o.get("win", []):
		for m: Variant in row[2]:
			var q := [float(m) - float(row[3]) * 0.5, float(m) + float(row[3]) * 0.5, float(row[0]), float(row[0]) + float(row[1])]
			holes.append(q)
			wins.append([q, str(row[4]) if row.size() > 4 else "rect", row[5] if row.size() > 5 else {}])
	r.c3(brick[1])
	r.wface(F, a, b, -0.6, h, 0.0, str(brick[0]), holes)
	for t: Array in wins:
		_window(r, t[0], t[1], t[2], brick, trim)
	for q: Array in o.get("belts", []):
		r.c3(q[4] if q.size() > 4 else trim, 0.02)
		r.wbox(F, a, b, q[0], float(q[0]) + float(q[1]), 0.0, q[2], str(q[3]) if q.size() > 3 else "stone")
	if o.has("piers"):
		var p: Array = o.piers
		var foot := float(p[2]) if p.size() > 2 else HS + 0.35
		var ats: Array = [a + float(p[0]), b - float(p[0])] + (p[3] if p.size() > 3 else [])
		for s: float in ats:
			r.c3(brick[1], 0.03)
			r.wbox(F, s - float(p[0]), s + float(p[0]), foot, h, 0.0, p[1], str(brick[0]))
			r.c3(trim, 0.03)
			r.wbox(F, s - float(p[0]) - 0.03, s + float(p[0]) + 0.03, foot - 0.02, foot + 0.16, 0.0, float(p[1]) + 0.04, "stone")
	if o.has("panels"):  # sunk or raised fields of brick between the storeys: [y, h, middles, width]
		for q: Array in o.panels:
			for m: Variant in q[2]:
				r.c3([float(brick[1][0]) * 0.86, float(brick[1][1]) * 0.86, float(brick[1][2]) * 0.86], 0.03)
				_frame(r, float(m) - float(q[3]) * 0.5, float(m) + float(q[3]) * 0.5, q[0], float(q[0]) + float(q[1]), 0.10, 0.03, str(brick[0]))
	for s: Dictionary in shops:
		_shop(r, s, a, b, o)
	_cornice(r, o.get("cornice", {"kind": "corbel"}), a, b, h, brick, trim)
	for q: Dictionary in ([o.awning] if o.has("awning") else []) + o.get("awnings", []):
		_awning(r, q, a, b)
	for q: Dictionary in o.get("words", []):
		_words(r, q)
	if bool(o.get("runs", true)):  # dirt that ran down from the sills and the cornice
		for i in int(w / 1.6):
			r.mark(Vector3(r.rng.randf_range(a + 0.3, b - 0.3), h - r.rng.randf_range(0.6, 1.1), -0.004), Vector3(0, 0, -1), r.rng.randf_range(0.5, 1.1), r.rng.randf_range(1.0, 1.9), 1)
	r.plain()
	r.zone = "out"


static func _frame(r: PlaceMesh, s0: float, s1: float, y0: float, y1: float, t: float, out: float, mat: String) -> void:
	r.wbox(F, s0, s1, y0, y0 + t, 0.0, out, mat)
	r.wbox(F, s0, s1, y1 - t, y1, 0.0, out, mat)
	r.wbox(F, s0, s0 + t, y0 + t, y1 - t, 0.0, out, mat)
	r.wbox(F, s1 - t, s1, y0 + t, y1 - t, 0.0, out, mat)


# Points of an arch from (s0, y) to (s1, y) rising by `rise`.
static func _arc(s0: float, s1: float, y: float, rise: float, n := 9) -> Array:
	var hw := (s1 - s0) * 0.5
	var R := (hw * hw + rise * rise) / (2.0 * rise)
	var a0 := asin(clampf(hw / R, -1.0, 1.0))
	if rise > hw:
		a0 = PI - a0
	var out: Array = []
	for i in n:
		var t := lerpf(-a0, a0, float(i) / (n - 1))
		out.append(Vector2((s0 + s1) * 0.5 + sin(t) * R, y + rise - R + cos(t) * R))
	return out


static func _pt(p: Vector2, d: float) -> Vector3:
	return Vector3(p.x, p.y, -d)


# A flat piece in the plane of the front from points counter-clockwise as the street sees it.
static func _flat(r: PlaceMesh, pts: Array, d: float, mat: String) -> void:
	var p: Array = pts.map(func(q: Vector2) -> Vector3: return _pt(q, d))
	var n: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
	if n.z > 0.0:
		p.reverse()
	r.face(p, mat)


# One window: q = its hole in the wall, kind rect | seg (flat arch) | round | pair | trip. opts: head stone | brick | cap | hood | none, sill, st dark | shade | curtain | broken | boards | bricked | gone | lit | glassart.
static func _window(r: PlaceMesh, q: Array, kind: String, o: Dictionary, brick: Array, trim: Array) -> void:
	var s0: float = q[0]; var s1: float = q[1]; var y0: float = q[2]; var y1: float = q[3]
	var w := s1 - s0
	var rise := 0.0
	if kind == "seg":
		rise = w * 0.16
	elif kind == "round":
		rise = w * 0.5
	var dep := 0.32 if str(o.get("st", "")) == "clear" else 0.20  # clear = a window of a room one can enter: the shell has the same hole
	var st := str(o.get("st", ""))
	if st == "":
		st = ["dark", "shade", "curtain", "shade", "broken", "curtain", "boards", "lit", "shade", "curtain", "broken", "lamp", "shade", "curtain", "lamp", "dark"][r.rng.randi() % 16]
	if st in ["shade", "curtain", "lit", "broken", "lamp"]:
		dep = 0.44  # as deep as the black behind the cloth: in an arch one looked past it into the sky
	var spring := y1 - rise
	r.zone = "out"
	# the sides of the hole
	r.c3(brick[1], 0.03)
	for e: Array in [[s0, 1.0], [s1, -1.0]]:
		var p0 := Vector3(e[0], y0, 0); var p1 := Vector3(e[0], y0, dep); var up := Vector3.UP * (spring - y0)
		if float(e[1]) < 0.0:
			r.quad(p0, p1, p1 + up, p0 + up, str(brick[0]))
		else:
			r.quad(p1, p0, p0 + up, p1 + up, str(brick[0]))
	var arc: Array = _arc(s0, s1, spring, rise) if rise > 0.0 else [Vector2(s0, y1), Vector2(s1, y1)]
	for i in arc.size() - 1:
		var a := arc[i] as Vector2; var b := arc[i + 1] as Vector2
		r.quad(_pt(a, 0.0), _pt(b, 0.0), _pt(b, -dep), _pt(a, -dep), str(brick[0]))
	if rise > 0.0:  # the wall beside the arch
		for i in arc.size() - 1:
			var a := arc[i] as Vector2; var b := arc[i + 1] as Vector2
			_flat(r, [a, b, Vector2(b.x, y1), Vector2(a.x, y1)], 0.0, str(brick[0]))
	# sill and head
	var tone := _c(o, "tone", trim)
	r.c3(tone, 0.04)
	if bool(o.get("sill", true)):
		r.wbox(F, s0 - 0.10, s1 + 0.10, y0 - 0.14, y0 + 0.01, -dep, 0.07, "stone")
	match str(o.get("head", "stone" if rise == 0.0 else "brick")):
		"stone":
			if rise == 0.0:
				r.wbox(F, s0 - 0.12, s1 + 0.12, y1, y1 + 0.24, -0.02, 0.035, "stone")
			else:
				_ring(r, arc, 0.22, 0.05, "stone", true)
		"brick":
			r.c3([float(brick[1][0]) * 0.80, float(brick[1][1]) * 0.76, float(brick[1][2]) * 0.76], 0.05)
			if rise == 0.0:
				r.wbox(F, s0 - 0.05, s1 + 0.05, y1, y1 + 0.22, -0.02, 0.018, str(brick[0]))
			else:
				_ring(r, arc, 0.23, 0.03, str(brick[0]), false)
		"cap":  # painted iron cap with ears
			r.wbox(F, s0 - 0.16, s1 + 0.16, y1 + 0.02, y1 + 0.20, -0.02, 0.07, "paint")
			r.wbox(F, s0 - 0.20, s1 + 0.20, y1 + 0.20, y1 + 0.27, -0.02, 0.13, "paint")
			for e: float in [s0 - 0.16, s1 + 0.04]:
				r.wbox(F, e, e + 0.12, y1 - 0.16, y1 + 0.02, 0.0, 0.05, "paint")
		"hood":  # a little gable of sheet metal
			r.wbox(F, s0 - 0.14, s1 + 0.14, y1 + 0.02, y1 + 0.13, -0.02, 0.10, "paint")
			var m := (s0 + s1) * 0.5
			var tri := [Vector2(s0 - 0.18, y1 + 0.13), Vector2(s1 + 0.18, y1 + 0.13), Vector2(m, y1 + 0.13 + w * 0.26)]
			_flat(r, tri, 0.07, "paint")
			for e: Array in [[tri[0], tri[2]], [tri[1], tri[2]]]:
				var a := e[0] as Vector2; var b := e[1] as Vector2
				var c := (a + b) * 0.5
				r.push(_pt(c, 0.07), 0, 0, rad_to_deg(atan2(b.y - a.y, b.x - a.x)))
				r.box(Vector3(-a.distance_to(b) * 0.5 - 0.04, -0.02, -0.08), Vector3(a.distance_to(b) * 0.5 + 0.04, 0.05, 0.07), "paint")
				r.pop()
		"key":
			r.c3([float(brick[1][0]) * 0.82, float(brick[1][1]) * 0.8, float(brick[1][2]) * 0.8], 0.05)
			if rise > 0.0:
				_ring(r, arc, 0.24, 0.03, str(brick[0]), false)
			r.c3(tone)
			r.wbox(F, (s0 + s1) * 0.5 - 0.10, (s0 + s1) * 0.5 + 0.10, y1 - 0.02, y1 + 0.32, -0.02, 0.07, "stone")
	var frame := _c(o, "frame", [0.44, 0.40, 0.34])
	if st == "bricked":
		r.c3([float(brick[1][0]) * 0.9, float(brick[1][1]) * 0.95, float(brick[1][2])], 0.06)
		_pane(r, s0, s1, y0, arc, 0.07, str(brick[0]))
		return
	var n := 1 if kind in ["rect", "seg", "round"] else (2 if kind == "pair" else 3)
	if st == "gone":  # burnt out: the sky or black behind it
		r.tint(0.03)
		_pane(r, s0, s1, y0, arc, 1.0, "black")
		return
	# glass
	r.plain()
	if st == "clear":
		_pane(r, s0, s1, y0, arc, 0.155, "glass")
		if r.rng.randf() < 0.10:
			Openings._boards(r, F, s0 + 0.02, s1 - 0.02, y0 + 0.08, spring, 4)
	elif st in ["shade", "curtain", "lit", "broken", "lamp"]:  # (no pane before cloth: through dirty glass every window was the same dark hole)
		if st in ["lit", "lamp"]:
			_pane(r, s0, s1, y0, arc, 0.155, "glass")
		if st == "lit":
			r.tint(1.0, 0.74, 0.42)
			_pane(r, s0, s1, y0, arc, 0.34, "lamp")
		else:
			r.tint(0.03)
			_pane(r, s0, s1, y0, arc, 0.42, "black")
	else:
		_pane(r, s0, s1, y0, arc, 0.155, "glass_dark")
	if st == "lamp":  # somebody left one on: a lamp behind the cloth, seen at night
		r.tint(1.0, 0.70, 0.36)
		r.turned(Vector3(lerpf(s0, s1, 0.62), y0 + 0.24, 0.33), [[0.02, -0.2], [0.02, 0.0], [0.13, 0.02], [0.07, 0.22], [0.0, 0.23]], "bulbs", 8)
	r.zone = "d"
	if st == "shade":
		for i in n:
			var a := lerpf(s0, s1, float(i) / n) + 0.05; var b := lerpf(s0, s1, float(i + 1) / n) - 0.05
			var foot := lerpf(y0, spring, r.rng.randf_range(0.15, 0.75))
			r.vary(Color(0.76, 0.68, 0.50), 0.18)
			r.wquad(F, a, b, foot, spring, -0.20, "cloth")
			r.tint(0.3, 0.26, 0.2)
			r.wbox(F, a, b, foot - 0.02, foot + 0.02, -0.21, -0.19, "wood")
	elif st == "curtain" or st == "lamp":
		var cc: Array = [[0.70, 0.64, 0.52], [0.52, 0.20, 0.15], [0.36, 0.44, 0.40], [0.76, 0.72, 0.64], [0.62, 0.50, 0.24]][r.rng.randi() % 5]
		for e: Array in [[s0 + 0.03, lerpf(s0, s1, r.rng.randf_range(0.2, 0.42))], [lerpf(s0, s1, r.rng.randf_range(0.58, 0.85)), s1 - 0.03]]:
			var m := maxi(3, int((float(e[1]) - float(e[0])) / 0.07))
			for i in m:
				r.c3(cc, 0.14)
				r.wquad(F, lerpf(e[0], e[1], float(i) / m), lerpf(e[0], e[1], float(i + 1) / m), y0 + 0.03, spring, -0.22 - 0.02 * float(i % 2), "cloth")
	elif st == "broken":
		Openings._shards(r, ["x", 0.06, -1.0], s0 + 0.05, s1 - 0.05, y0 + 0.05, spring)
	elif st == "glassart":
		var cl := [Color(0.42, 0.10, 0.08), Color(0.10, 0.24, 0.36), Color(0.55, 0.42, 0.12), Color(0.12, 0.30, 0.16), Color(0.45, 0.42, 0.34)]
		for i in 5:
			for j in 7:
				r.vary(cl[(i * 3 + j * 2) % 5], 0.2)
				r.wquad(F, lerpf(s0, s1, i / 5.0) + 0.012, lerpf(s0, s1, (i + 1) / 5.0) - 0.012, lerpf(y0, spring, j / 7.0) + 0.012, lerpf(y0, spring, (j + 1) / 7.0) - 0.012, -0.145, "plastic")
	# the wood: frame, meeting rail, bars
	r.c3(frame, 0.06)
	for i in n:
		var a := lerpf(s0, s1, float(i) / n); var b := lerpf(s0, s1, float(i + 1) / n)
		r.wbox(F, a, a + 0.065, y0, spring, -0.17, -0.10, "wood")
		r.wbox(F, b - 0.065, b, y0, spring, -0.17, -0.10, "wood")
		r.wbox(F, a, b, y0, y0 + 0.08, -0.17, -0.10, "wood")
		if rise == 0.0:
			r.wbox(F, a, b, y1 - 0.08, y1, -0.17, -0.10, "wood")
		else:
			r.wbox(F, a, b, spring - 0.03, spring + 0.03, -0.165, -0.11, "wood")
		var mid := lerpf(y0, spring, 0.5)
		r.wbox(F, a, b, mid - 0.03, mid + 0.03, -0.165, -0.09, "wood")
		if bool(o.get("bars", false)):
			r.wbox(F, (a + b) * 0.5 - 0.014, (a + b) * 0.5 + 0.014, y0, spring, -0.16, -0.12, "wood")
	if st == "boards":
		Openings._boards(r, F, s0 + 0.02, s1 - 0.02, y0 + 0.08, spring, maxi(3, int((spring - y0) / 0.36)))
	r.zone = "out"
	r.plain()


static func _pane(r: PlaceMesh, s0: float, s1: float, y0: float, arc: Array, dep: float, mat: String) -> void:
	r.wquad(F, s0, s1, y0, (arc[0] as Vector2).y, -dep, mat)
	if arc.size() > 2:
		_flat(r, arc, -dep, mat)


# The stones of an arch, standing `out` before the wall.
static func _ring(r: PlaceMesh, arc: Array, wide: float, out: float, mat: String, joints: bool) -> void:
	var mid := ((arc[0] as Vector2) + (arc[-1] as Vector2)) * 0.5
	var o: Array = []
	for i in arc.size():
		var a := arc[maxi(i - 1, 0)] as Vector2; var b := arc[mini(i + 1, arc.size() - 1)] as Vector2
		var n := (b - a).normalized().orthogonal()
		if n.dot((arc[i] as Vector2) - mid) < 0.0:
			n = -n
		o.append((arc[i] as Vector2) + n * wide)
	for i in arc.size() - 1:
		if joints:
			r.col = r.col * r.rng.randf_range(0.94, 1.06)
		var a := arc[i] as Vector2; var b := arc[i + 1] as Vector2; var c := o[i + 1] as Vector2; var d := o[i] as Vector2
		_flat(r, [a, b, c, d], out, mat)
		r.quad(_pt(d, out), _pt(d, 0.0), _pt(c, 0.0), _pt(c, out), mat)
		r.quad(_pt(a, 0.0), _pt(a, out), _pt(b, out), _pt(b, 0.0), mat)


# --- cornices -----------------------------------------------------------------------------------------------------------------

# A moulding along the front: pts [[y, out], ...] from below, ends closed.
static func _profile(r: PlaceMesh, a: float, b: float, y: float, pts: Array, mat: String) -> void:
	for i in pts.size() - 1:
		var p: Array = pts[i]; var q: Array = pts[i + 1]
		r.quad(Vector3(b, y + float(p[0]), -float(p[1])), Vector3(a, y + float(p[0]), -float(p[1])), Vector3(a, y + float(q[0]), -float(q[1])), Vector3(b, y + float(q[0]), -float(q[1])), mat)
		var lo := minf(float(p[0]), float(q[0])); var hi := maxf(float(p[0]), float(q[0]))
		if hi - lo > 0.004:
			for e: Array in [[a, -1.0], [b, 1.0]]:
				var v0 := Vector3(e[0], y + float(p[0]), 0); var v1 := Vector3(e[0], y + float(p[0]), -float(p[1])); var v2 := Vector3(e[0], y + float(q[0]), -float(q[1])); var v3 := Vector3(e[0], y + float(q[0]), 0)
				var f := [v0, v1, v2, v3]
				if ((v1 - v0).cross(v2 - v0)).x * float(e[1]) < 0.0:
					f.reverse()
				r.face(f, mat)
	var top: Array = pts[-1]
	r.quad(Vector3(b, y + float(top[0]), -float(top[1])), Vector3(a, y + float(top[0]), -float(top[1])), Vector3(a, y + float(top[0]), 0.3), Vector3(b, y + float(top[0]), 0.3), mat)


static func _cornice(r: PlaceMesh, o: Dictionary, a: float, b: float, y: float, brick: Array, trim: Array) -> void:
	var c := _c(o, "color", trim)
	var h := float(o.get("h", 0.9))
	var bm := str(brick[0])
	var w := b - a
	match str(o.get("kind", "corbel")):
		"none":
			r.c3(c, 0.03)
			r.wbox(F, a - 0.02, b + 0.02, y, y + 0.10, -0.32, 0.05, "stone")
		"corbel":  # brick steps out course by course over a row of teeth
			r.c3(brick[1], 0.02)
			r.wbox(F, a, b, y, y + h - 0.09, -0.3, 0.0, bm)
			r.c3([float(brick[1][0]) * 0.92, float(brick[1][1]) * 0.9, float(brick[1][2]) * 0.9], 0.03)
			r.wbox(F, a, b, y + 0.0, y + 0.08, 0.0, 0.03, bm)
			for i in 3:
				r.wbox(F, a, b, y + h * 0.52 + i * 0.085, y + h * 0.52 + (i + 1) * 0.085, 0.0, 0.09 + 0.035 * (i + 1), bm)
			r.c3(c, 0.03)
			r.wbox(F, a - 0.03, b + 0.03, y + h - 0.09, y + h, -0.32, 0.24, "stone")
			r.zone = "d"
			var t := float(o.get("tooth", 0.24))
			var n := int(w / t)
			for i in n:
				r.c3(brick[1], 0.07)
				var s := a + (i + 0.5) * w / n
				r.wbox(F, s - t * 0.25, s + t * 0.25, y + h * 0.52 - 0.20, y + h * 0.52, 0.0, 0.095, bm)
			if bool(o.get("weave", false)):  # basket weave under the teeth
				var m := int(w / 0.5)
				for i in m:
					var s := a + (i + 0.5) * w / m
					r.c3(brick[1], 0.10)
					if i % 2 == 0:
						for j in 3:
							r.wbox(F, s - 0.21, s + 0.21, y + 0.11 + j * 0.08, y + 0.17 + j * 0.08, 0.0, 0.03, bm)
					else:
						for j in 3:
							r.wbox(F, s - 0.21 + j * 0.15, s - 0.10 + j * 0.15, y + 0.11, y + 0.33, 0.0, 0.03, bm)
			r.zone = "out"
		"arcade":  # little round arches in a row, Romanesque
			r.c3(brick[1], 0.02)
			r.wbox(F, a, b, y, y + h - 0.12, -0.3, 0.0, bm)
			var n := maxi(3, roundi(w / 0.62))
			for i in n:
				var s0 := a + w * i / n; var s1 := a + w * (i + 1) / n
				r.c3(brick[1], 0.05)
				var arc := _arc(s0 + 0.09, s1 - 0.09, y + h * 0.30, (s1 - s0 - 0.18) * 0.5, 7)
				for k in arc.size() - 1:
					var p := arc[k] as Vector2; var q := arc[k + 1] as Vector2
					_flat(r, [p, q, Vector2(q.x, y + h * 0.72), Vector2(p.x, y + h * 0.72)], 0.13, bm)
					r.quad(_pt(p, 0.0), _pt(p, 0.13), _pt(q, 0.13), _pt(q, 0.0), bm)
				for e: float in [s0, s1 - 0.09]:
					r.wbox(F, e, e + 0.09, y + h * 0.18, y + h * 0.72, 0.0, 0.13, bm)
			r.wbox(F, a, b, y + h * 0.72, y + h - 0.12, 0.0, 0.17, bm)
			r.c3(c, 0.03)
			r.wbox(F, a - 0.04, b + 0.04, y + h - 0.12, y + h, -0.32, 0.27, "stone")
		"metal":  # pressed sheet metal out of a catalogue
			r.c3(c, 0.02)
			r.box(Vector3(a, y, 0.0), Vector3(b, y + h - 0.05, 0.3), "paint")
			_profile(r, a - 0.03, b + 0.03, y, [[0.0, 0.0], [0.03, 0.08], [0.10, 0.09], [0.13, 0.04], [h * 0.50, 0.04], [h * 0.54, 0.13], [h * 0.62, 0.16], [h * 0.66, 0.34], [h * 0.76, 0.38], [h * 0.84, 0.50], [h * 0.95, 0.55], [h, 0.55]], "paint")
			r.zone = "d"
			var n := maxi(2, roundi(w / float(o.get("step", 0.95))))
			for i in n + 1:  # consoles
				var s := lerpf(a + 0.10, b - 0.10, float(i) / n)
				r.c3([float(c[0]) * 0.9, float(c[1]) * 0.9, float(c[2]) * 0.9], 0.05)
				for q: Array in [[0.10, 0.26, 0.10], [0.24, 0.42, 0.17], [0.40, 0.62, 0.30]]:
					r.wbox(F, s - 0.07, s + 0.07, y + h * float(q[0]), y + h * float(q[1]) + 0.02, 0.02, q[2], "paint")
			for i in n:  # fields with a boss between them
				var s0 := lerpf(a + 0.10, b - 0.10, float(i) / n) + 0.14; var s1 := lerpf(a + 0.10, b - 0.10, float(i + 1) / n) - 0.14
				r.c3([float(c[0]) * 1.1, float(c[1]) * 1.08, float(c[2]) * 1.05], 0.04)
				_frame(r, s0, s1, y + 0.17, y + h * 0.46, 0.035, 0.065, "paint")
				r.push(Vector3((s0 + s1) * 0.5, y + 0.085 + h * 0.23, -0.04), 0, -90)
				r.turned(Vector3.ZERO, [[0.075, 0.0], [0.06, 0.03], [0.0, 0.045]], "paint", 8)
				r.pop()
			r.zone = "out"
			for s: float in ([a + 0.12, b - 0.12] if bool(o.get("ends", true)) else []):  # end blocks with a ball
				r.c3(c, 0.03)
				r.wbox(F, s - 0.17, s + 0.17, y - 0.12, y + h + 0.16, -0.2, 0.60, "paint")
				r.wbox(F, s - 0.21, s + 0.21, y + h + 0.16, y + h + 0.24, -0.24, 0.64, "paint")
				r.turned(Vector3(s, y + h + 0.24, -0.20), [[0.10, 0.0], [0.05, 0.05], [0.13, 0.16], [0.15, 0.25], [0.10, 0.36], [0.02, 0.42], [0.0, 0.50]], "paint", 10)
		"stone":
			r.c3(brick[1], 0.02)
			r.wbox(F, a, b, y, y + h - 0.45, -0.3, 0.0, bm)
			r.c3(c, 0.03)
			_profile(r, a - 0.02, b + 0.02, y + h - 0.55, [[0.0, 0.0], [0.04, 0.06], [0.14, 0.07], [0.20, 0.20], [0.30, 0.24], [0.34, 0.34], [0.50, 0.36]], "stone")
			r.box(Vector3(a, y + h - 0.45, 0.0), Vector3(b, y + h - 0.06, 0.3), "stone")
			r.zone = "d"
			for i in int(w / 0.26):  # dentils
				r.c3(c, 0.05)
				r.wbox(F, a + 0.06 + i * 0.26, a + 0.19 + i * 0.26, y + h - 0.44, y + h - 0.34, 0.0, 0.15, "stone")
			r.zone = "out"
		"step", "deco":  # a parapet that climbs to the middle
			r.c3(brick[1], 0.02)
			for i in 3:
				var hw: float = w * [0.5, 0.36, 0.17][i]
				var top: float = y + h * [0.45, 0.75, 1.0][i]
				r.c3(brick[1], 0.02)
				r.wbox(F, (a + b) * 0.5 - hw, (a + b) * 0.5 + hw, y if i == 0 else y + h * [0.0, 0.45, 0.75][i], top, -0.3, 0.0, bm)
				r.c3(c, 0.03)
				r.wbox(F, (a + b) * 0.5 - hw - 0.03, (a + b) * 0.5 + hw + 0.03, top, top + 0.09, -0.33, 0.05, "stone")
			if str(o.kind) == "deco":
				for i in int(w / 0.9) + 1:
					var s := lerpf(a + 0.12, b - 0.12, float(i) / int(w / 0.9))
					r.c3([float(brick[1][0]) * 1.12, float(brick[1][1]) * 1.05, float(brick[1][2])], 0.05)
					r.wbox(F, s - 0.10, s + 0.10, y - 0.9, y + h * 0.38, 0.0, 0.07, bm)
					r.wbox(F, s - 0.05, s + 0.05, y - 0.5, y + h * 0.42, 0.07, 0.12, bm)
			if o.has("text"):
				_plaque(r, str(o.text), Vector3((a + b) * 0.5, y + h * 0.62, 0), minf(w * 0.5, 2.8), 0.42, c)
		"gable":  # the builder's name in a triangle
			r.c3(brick[1], 0.02)
			r.wbox(F, a, b, y, y + h * 0.5, -0.3, 0.0, bm)
			for i in 3:
				r.wbox(F, a, b, y + h * 0.5 - 0.26 + i * 0.085, y + h * 0.5 - 0.26 + (i + 1) * 0.085, 0.0, 0.05 + 0.04 * i, bm)
			r.c3(c, 0.03)
			r.wbox(F, a - 0.05, b + 0.05, y + h * 0.5, y + h * 0.5 + 0.10, -0.32, 0.22, "stone")
			var m := (a + b) * 0.5
			var gw := minf(w * 0.34, 2.0)
			var t := [Vector2(m - gw, y + h * 0.5 + 0.10), Vector2(m + gw, y + h * 0.5 + 0.10), Vector2(m, y + h * 0.5 + 0.10 + gw * 0.62)]
			r.c3(brick[1], 0.02)
			_flat(r, t, 0.02, bm)
			r.face([Vector3(t[0].x, t[0].y, 0.28), Vector3(t[1].x, t[1].y, 0.28), Vector3(t[2].x, t[2].y, 0.28)], bm)
			for e: Array in [[t[0], t[2]], [t[1], t[2]]]:
				var p := e[0] as Vector2; var q := e[1] as Vector2
				r.c3(c, 0.03)
				r.push(_pt((p + q) * 0.5, 0.0), 0, 0, rad_to_deg(atan2(q.y - p.y, q.x - p.x)))
				r.box(Vector3(-p.distance_to(q) * 0.5 - 0.08, -0.04, -0.14), Vector3(p.distance_to(q) * 0.5 + 0.08, 0.08, 0.30), "stone")
				r.pop()
			_plaque(r, str(o.get("text", "1892")), Vector3(m, y + h * 0.5 + 0.10 + gw * 0.21, -0.02), gw * 0.9, gw * 0.24, c)
		"tile":  # clay tiles on wooden brackets
			r.c3(brick[1], 0.02)
			r.wbox(F, a, b, y, y + h, -0.3, 0.0, bm)
			r.c3(c)
			r.quad(Vector3(b + 0.1, y + h * 0.32, -0.85), Vector3(a - 0.1, y + h * 0.32, -0.85), Vector3(a - 0.1, y + h, 0.02), Vector3(b + 0.1, y + h, 0.02), "shingle")
			r.c3([0.26, 0.19, 0.13])
			r.quad(Vector3(a - 0.1, y + h * 0.32 - 0.02, -0.85), Vector3(b + 0.1, y + h * 0.32 - 0.02, -0.85), Vector3(b + 0.1, y + h - 0.03, 0.02), Vector3(a - 0.1, y + h - 0.03, 0.02), "wood")
			r.zone = "d"
			for i in int(w / 0.24):  # the rounds of the tiles
				r.c3(c, 0.14)
				var s := a + (i + 0.5) * 0.24
				r.pipe(Vector3(s, y + h * 0.32, -0.86), Vector3(s, y + h, 0.02), 0.055, "stucco", 6)
			r.c3([0.28, 0.20, 0.14], 0.05)
			for i in int(w / 0.8) + 1:
				var s := lerpf(a + 0.1, b - 0.1, float(i) / int(w / 0.8))
				r.wbox(F, s - 0.05, s + 0.05, y + h * 0.10, y + h * 0.24, 0.0, 0.72, "wood")
				r.wbox(F, s - 0.05, s + 0.05, y - 0.25, y + h * 0.10, 0.0, 0.14, "wood")
			r.zone = "out"
		"mansard":  # a steep roof storey with dormers
			r.c3(c, 0.03)
			_profile(r, a - 0.05, b + 0.05, y, [[0.0, 0.0], [0.05, 0.10], [0.16, 0.14], [0.22, 0.34], [0.34, 0.40]], "paint")
			r.c3(_c(o, "slate", [0.30, 0.29, 0.30]))
			r.quad(Vector3(b, y + 0.34, -0.10), Vector3(a, y + 0.34, -0.10), Vector3(a, y + h, 0.80), Vector3(b, y + h, 0.80), "shingle")
			r.c3(c, 0.03)
			r.box(Vector3(a, y + h - 0.04, 0.72), Vector3(b, y + h + 0.10, 0.98), "paint")
			for m: Variant in o.get("dormers", [0.0]):
				var s := float(m)
				r.c3(c, 0.03)
				r.box(Vector3(s - 0.55, y + 0.50, -0.02), Vector3(s + 0.55, y + h * 0.80, 0.8), "paint")
				_flat(r, [Vector2(s - 0.72, y + h * 0.80), Vector2(s + 0.72, y + h * 0.80), Vector2(s, y + h * 0.80 + 0.45)], 0.10, "paint")
				r.c3(_c(o, "slate", [0.30, 0.29, 0.30]))
				for e: float in [-1.0, 1.0]:
					var p := [Vector3(s + e * 0.74, y + h * 0.80, -0.12), Vector3(s, y + h * 0.80 + 0.47, -0.12), Vector3(s, y + h * 0.80 + 0.47, 0.9), Vector3(s + e * 0.74, y + h * 0.80, 0.9)]
					if e < 0.0:
						p.reverse()
					r.face(p, "shingle", true)
				r.plain()
				r.quad(Vector3(s + 0.36, y + 0.66, -0.03), Vector3(s - 0.36, y + 0.66, -0.03), Vector3(s - 0.36, y + h * 0.80 - 0.10, -0.03), Vector3(s + 0.36, y + h * 0.80 - 0.10, -0.03), "glass_dark")
				r.c3([0.60, 0.57, 0.50])
				for q: Array in [[-0.42, -0.34], [0.34, 0.42], [-0.02, 0.02]]:
					r.box(Vector3(s + float(q[0]), y + 0.60, -0.06), Vector3(s + float(q[1]), y + h * 0.80 - 0.04, -0.02), "wood")
		"slip":  # sheet metal hung over the old front in the fifties
			r.c3(c, 0.02)
			var n := maxi(3, roundi(w / 0.52))
			var y0 := float(o.get("from", y - 3.0))
			r.box(Vector3(a, y, 0.0), Vector3(b, y + h, 0.3), bm)
			for i in n:
				r.c3(c, 0.07)
				var s0 := lerpf(a, b, float(i) / n); var s1 := lerpf(a, b, float(i + 1) / n)
				if r.rng.randf() < float(o.get("gone", 0.06)):
					continue
				r.wbox(F, s0 + 0.004, s1 - 0.012, y0 + (r.rng.randf_range(0.0, 0.5) if r.rng.randf() < 0.05 else 0.0), y + h, 0.05, 0.10 + 0.012 * float(i % 2), "seam")
			r.c3([0.62, 0.61, 0.58])
			r.wbox(F, a, b, y0 - 0.08, y0 + 0.02, 0.0, 0.15, "alum")
			r.wbox(F, a, b, y + h, y + h + 0.06, -0.30, 0.15, "alum")
	r.plain()


static func _plaque(r: PlaceMesh, text: String, at: Vector3, w: float, h: float, c: Array) -> void:
	r.c3(c, 0.02)
	r.box(at + Vector3(-w * 0.5, -h * 0.5, -0.05), at + Vector3(w * 0.5, h * 0.5, 0.0), "stone")
	r.fit = w * 0.86
	r.word(text, "oswald", h * 0.62, at + Vector3(0, 0, -0.052), 180.0, Color(0.20, 0.17, 0.14), -1.0, 0.02, 0.0)
	r.fit = 0.0


# --- shop fronts ---------------------------------------------------------------------------------------------------------------

# s: x0, x1, hs, door (middle of the recess, null = none), dw (its width), bulk [material, colour, height], frame colour, iron = cast-iron columns, transom prism | glass | boards | sign, beam colour, see (what
# lies in the window), open = a way in (the shell has the hole, no case behind the glass), style old | alum | flush, boards [0, 1] = panes boarded up, broken [..], grille.
static func _shop(r: PlaceMesh, s: Dictionary, a: float, b: float, o: Dictionary) -> void:
	var s0 := float(s.get("x0", a + 0.35)); var s1 := float(s.get("x1", b - 0.35)); var hs := float(s.get("hs", HS))
	var fc := _c(s, "frame", [0.26, 0.21, 0.16])
	var fm := "alum" if str(s.get("style", "old")) == "alum" else "wood"
	var bulk: Array = s.get("bulk", ["wood", fc, 0.5])
	var by := float(bulk[2])
	var td := float(s.get("head", 2.5))
	var opened := bool(s.get("open", false))
	r.zone = "out"
	# the beam over it
	r.c3(_c(s, "beam", [0.22, 0.20, 0.19]), 0.03)
	r.wbox(F, s0 - 0.12, s1 + 0.12, hs - 0.02, hs + 0.24, -0.25, 0.07, "paint")
	r.wbox(F, s0 - 0.12, s1 + 0.12, hs + 0.24, hs + 0.30, -0.25, 0.13, "paint")
	r.zone = "d"
	for i in int((s1 - s0) / 1.1) + 1:  # rosettes on its bolts
		r.push(Vector3(s0 + 0.3 + i * 1.1, hs + 0.11, -0.07), 0, -90)
		r.turned(Vector3.ZERO, [[0.07, 0.0], [0.075, 0.015], [0.03, 0.03], [0.0, 0.045]], "paint", 8)
		r.pop()
	r.zone = "out"
	var ends := bool(s.get("iron", true))
	for e: float in ([s0, s1] if ends else []):
		_column(r, e, hs, _c(s, "iron_color", _c(s, "beam", [0.22, 0.20, 0.19])))
	var dw := float(s.get("dw", 2.3))
	var bays: Array = [[s0 + (0.12 if ends else 0.0), s1 - (0.12 if ends else 0.0)]]
	var door: Variant = s.get("door", 0.0)
	if door != null:
		bays = [[bays[0][0], float(door) - dw * 0.5], [float(door) + dw * 0.5, bays[0][1]]]
	var flush := str(s.get("style", "old")) == "flush"
	var see: Array = s.get("see", [])
	var i := 0
	for q: Array in bays:
		if float(q[1]) - float(q[0]) < 0.5:
			i += 1
			continue
		_bay(r, float(q[0]), float(q[1]), by, td, bulk, fc, fm, i in s.get("boards", []) or float(i) in s.get("boards", []), i in s.get("broken", []) or float(i) in s.get("broken", []))
		if not opened:
			_case(r, float(q[0]), float(q[1]), by, td, str(see[i % see.size()]) if not see.is_empty() else "", s)
			r.solid(Vector3((float(q[0]) + float(q[1])) * 0.5, hs * 0.5, 0.65), Vector3(float(q[1]) - float(q[0]), hs, 1.3))
		i += 1
	# transom over the whole width
	_transom(r, s0 + (0.12 if ends else 0.0), s1 - (0.12 if ends else 0.0), td, hs, str(s.get("transom", "prism")), fc, fm, s)
	if door != null and not opened:
		_recess(r, float(door), dw, by, td, bulk, fc, fm, s, false)
	r.plain()


static func _column(r: PlaceMesh, s: float, hs: float, c: Array) -> void:  # cast iron, square, with flutes
	r.zone = "out"
	r.c3(c, 0.02)
	r.wbox(F, s - 0.11, s + 0.11, 0.0, hs, -0.12, 0.06, "paint")
	r.zone = "d"
	r.wbox(F, s - 0.15, s + 0.15, 0.0, 0.34, -0.12, 0.10, "paint")
	r.wbox(F, s - 0.14, s + 0.14, hs - 0.36, hs - 0.02, -0.12, 0.09, "paint")
	r.wbox(F, s - 0.17, s + 0.17, hs - 0.10, hs - 0.02, -0.12, 0.13, "paint")
	r.c3([float(c[0]) * 1.25, float(c[1]) * 1.2, float(c[2]) * 1.15])
	for k in 3:
		r.wbox(F, s - 0.075 + k * 0.055, s - 0.045 + k * 0.055, 0.42, hs - 0.42, 0.06, 0.075, "paint")
	r.zone = "out"


static func _bay(r: PlaceMesh, a: float, b: float, by: float, td: float, bulk: Array, fc: Array, fm: String, boards: bool, broken: bool) -> void:
	r.c3(bulk[1], 0.03)
	r.wbox(F, a, b, -0.1, by, -0.14, 0.0, str(bulk[0]))
	r.c3(fc, 0.04)
	r.wbox(F, a, b, by, by + 0.07, -0.16, 0.035, fm)
	r.wbox(F, a, b, td - 0.06, td + 0.02, -0.16, 0.02, fm)
	for e: float in [a, b - 0.06]:
		r.wbox(F, e, e + 0.06, by, td, -0.16, 0.0, fm)
	var n := maxi(1, roundi((b - a) / 1.7))
	r.plain()
	for i in n:
		var p := lerpf(a, b, float(i) / n) + 0.03; var q := lerpf(a, b, float(i + 1) / n) - 0.03
		if broken and i == n / 2:
			Openings._shards(r, F, p, q, by + 0.07, td - 0.06)
		else:
			r.wquad(F, p, q, by + 0.07, td - 0.06, -0.08, "glass")
	r.zone = "d"
	r.c3(fc, 0.04)
	for i in range(1, n):
		var p := lerpf(a, b, float(i) / n)
		r.wbox(F, p - 0.018, p + 0.018, by, td, -0.12, -0.03, fm)
	if str(bulk[0]) in ["wood", "paint"]:  # panels in the bulkhead
		var m := maxi(1, roundi((b - a) / 0.75))
		for i in m:
			r.c3([float(bulk[1][0]) * 0.8, float(bulk[1][1]) * 0.8, float(bulk[1][2]) * 0.8], 0.04)
			_frame(r, lerpf(a, b, float(i) / m) + 0.05, lerpf(a, b, float(i + 1) / m) - 0.05, 0.08, by - 0.06, 0.035, 0.018, str(bulk[0]))
	r.zone = "out"
	if boards:
		Openings._boards(r, F, a, b, by + 0.1, td - 0.05, maxi(4, int((td - by) / 0.34)))


# The shallow case behind the glass of a shop that stays shut, and what still lies in it.
static func _case(r: PlaceMesh, a: float, b: float, by: float, td: float, what: String, s: Dictionary) -> void:
	r.zone = "out"
	var back := float(s.get("deep", 1.15))
	r.c3(_c(s, "case", [0.24, 0.20, 0.17]), 0.05)
	r.wquad(F, a, b, by, td + 0.1, -back, "plaster")
	r.quad(Vector3(b, by + 0.02, -0.0 + 0.10), Vector3(a, by + 0.02, 0.10), Vector3(a, by + 0.02, back), Vector3(b, by + 0.02, back), "wood")
	r.tint(0.16, 0.14, 0.12)
	r.quad(Vector3(a, td + 0.02, 0.10), Vector3(b, td + 0.02, 0.10), Vector3(b, td + 0.02, back), Vector3(a, td + 0.02, back), "plaster")
	for e: Array in [[a, 1.0], [b, -1.0]]:
		var p0 := Vector3(e[0], by, 0.10); var p1 := Vector3(e[0], by, back); var up := Vector3.UP * (td - by)
		if float(e[1]) < 0.0:
			r.quad(p0, p1, p1 + up, p0 + up, "plaster")
		else:
			r.quad(p1, p0, p0 + up, p1 + up, "plaster")
	r.zone = "d"
	Goods.fill(r, what, a + 0.1, b - 0.1, by + 0.03, td, back)
	r.zone = "out"


static func _transom(r: PlaceMesh, a: float, b: float, y0: float, y1: float, kind: String, fc: Array, fm: String, s: Dictionary) -> void:
	r.zone = "out"
	r.c3(fc, 0.03)
	r.wbox(F, a, b, y1 - 0.05, y1, -0.16, 0.02, fm)
	match kind:
		"sign":  # a painted board over the old glass
			var c := _c(s, "board", [0.16, 0.20, 0.18])
			r.c3(c, 0.02)
			r.wbox(F, a, b, y0 + 0.02, y1 - 0.05, -0.14, 0.03, "paint")
			r.zone = "d"
			r.c3([float(c[0]) * 1.6, float(c[1]) * 1.5, float(c[2]) * 1.4])
			_frame(r, a + 0.04, b - 0.04, y0 + 0.06, y1 - 0.09, 0.03, 0.045, "paint")
			r.zone = "out"
		"boards":
			r.tint(0.04)
			r.wquad(F, a, b, y0, y1, -0.13, "black")
			var n := maxi(1, roundi((b - a) / 1.8))
			for i in n:
				Openings._boards(r, F, lerpf(a, b, float(i) / n), lerpf(a, b, float(i + 1) / n), y0 + 0.08, y1 - 0.08, 3)
		_:
			var n := maxi(1, roundi((b - a) / (0.92 if kind == "prism" else 1.7)))
			for i in n:
				var p := lerpf(a, b, float(i) / n); var q := lerpf(a, b, float(i + 1) / n)
				var gone := r.rng.randf() < 0.16
				if kind == "prism":
					r.vary(Color(0.36, 0.36, 0.42) if r.rng.randf() < 0.7 else Color(0.40, 0.32, 0.44), 0.1)
					if gone:
						r.tint(0.03)
					r.wquad(F, p, q, y0, y1, -0.11, "glass_dark" if gone else "plastic")
				else:
					r.plain()
					r.wquad(F, p, q, y0, y1, -0.11, "glass_dark")
			r.zone = "d"
			r.c3(fc, 0.05)
			for i in range(1, n):
				var p := lerpf(a, b, float(i) / n)
				r.wbox(F, p - 0.02, p + 0.02, y0, y1, -0.12, -0.04, fm)
			if kind == "prism":  # small panes in lead
				r.tint(0.14, 0.14, 0.15)
				for i in int((b - a) / 0.153):
					r.wquad(F, a + (i + 1) * 0.153 - 0.005, a + (i + 1) * 0.153 + 0.005, y0, y1, -0.105, "iron")
				for j in int((y1 - y0) / 0.153):
					r.wquad(F, a, b, y0 + (j + 1) * 0.153 - 0.005, y0 + (j + 1) * 0.153 + 0.005, -0.105, "iron")
			r.zone = "out"
	r.plain()


# The door that stands back between two slanting panes. way = one can go in (panes solid, leaf open).
static func _recess(r: PlaceMesh, m: float, dw: float, by: float, td: float, bulk: Array, fc: Array, fm: String, s: Dictionary, way: bool) -> void:
	r.zone = "out"
	var in_w := float(s.get("leaf", 1.02 if not way else 1.62)) * 0.5
	var L := m - dw * 0.5; var R := m + dw * 0.5
	# floor of the recess: small hexagon tiles, the ceiling over it
	r.c3(_c(s, "tile", [0.66, 0.63, 0.55]), 0.03)
	var lf := m - in_w - 0.06; var rf := m + in_w + 0.06  # (it narrows to the door: as a rectangle its corners lay on the shop's floor)
	r.quad(Vector3(R, 0.125, -0.02), Vector3(L, 0.125, -0.02), Vector3(lf, 0.125, REC), Vector3(rf, 0.125, REC), "terrazzo")
	r.quad(Vector3(R, -0.2, -0.02), Vector3(L, -0.2, -0.02), Vector3(L, 0.125, -0.02), Vector3(R, 0.125, -0.02), "stone")
	r.tint(0.40, 0.36, 0.30)
	r.quad(Vector3(L, td, 0.0), Vector3(R, td, 0.0), Vector3(rf, td, REC), Vector3(lf, td, REC), "wood")
	for e: float in [-1.0, 1.0]:
		var p := Vector3(m + e * dw * 0.5, 0, 0.0)
		var q := Vector3(m + e * (in_w + 0.06), 0, REC)
		var run := q - p
		var yaw := rad_to_deg(atan2(run.x, run.z))
		var l := run.length()
		r.push(p, yaw)  # z runs along the pane
		r.c3(bulk[1], 0.03)
		r.box(Vector3(-0.05, 0.1, 0), Vector3(0.05, by, l), str(bulk[0]))
		r.c3(fc, 0.04)
		r.box(Vector3(-0.06, by, 0), Vector3(0.06, by + 0.06, l), fm)
		r.box(Vector3(-0.05, td - 0.07, 0), Vector3(0.05, td, l), fm)
		for z: float in [0.0, l - 0.06]:
			r.box(Vector3(-0.045, by, z), Vector3(0.045, td, z + 0.06), fm)
		r.plain()
		r.quad(Vector3(0, by + 0.06, l - 0.06), Vector3(0, by + 0.06, 0.06), Vector3(0, td - 0.07, 0.06), Vector3(0, td - 0.07, l - 0.06), "glass")
		r.quad(Vector3(0, by + 0.06, 0.06), Vector3(0, by + 0.06, l - 0.06), Vector3(0, td - 0.07, l - 0.06), Vector3(0, td - 0.07, 0.06), "glass")
		r.solid(Vector3(0, td * 0.5, l * 0.5), Vector3(0.10, td, l))
		r.pop()
	# the door
	var dc := _c(s, "door_color", fc)
	r.c3(fc, 0.04)
	r.box(Vector3(m - in_w - 0.08, 0.12, REC - 0.05), Vector3(m - in_w, td, REC + 0.05), fm)
	r.box(Vector3(m + in_w, 0.12, REC - 0.05), Vector3(m + in_w + 0.08, td, REC + 0.05), fm)
	r.box(Vector3(m - in_w, 2.18, REC - 0.04), Vector3(m + in_w, 2.25, REC + 0.04), fm)
	r.plain()
	r.quad(Vector3(m + in_w, 2.25, REC), Vector3(m - in_w, 2.25, REC), Vector3(m - in_w, td, REC), Vector3(m + in_w, td, REC), "glass_dark")
	var leaves: Array = [[-1.0, in_w * 2.0]] if not way else [[-1.0, in_w], [1.0, in_w]]
	for e: Array in leaves:
		var side := float(e[0]); var lw := float(e[1]) - 0.01
		var open := (r.rng.randf_range(96.0, 118.0) if way else 0.0)
		r.push(Vector3(m + side * in_w, 0.13, REC), 90.0 * -side + open * side)  # z along the leaf from its hinge
		_door_leaf(r, lw, 2.04, dc, fm)
		r.pop()
	if not way:
		r.tint(0.03)
		r.quad(Vector3(m + in_w, 0.12, REC + 0.30), Vector3(m - in_w, 0.12, REC + 0.30), Vector3(m - in_w, 2.2, REC + 0.30), Vector3(m + in_w, 2.2, REC + 0.30), "black")
		r.solid(Vector3(m, td * 0.5, REC + 0.02), Vector3(in_w * 2.0 + 0.2, td, 0.10))
		if r.rng.randf() < 0.45:
			r.pic(["sign_closed", "sign_other_door", "sign_quiet"][r.rng.randi() % 3] if r.rect_of("sign_closed")[2] != 0.1 else "sign_other_door", Vector3(m, 1.5, REC - 0.03), Vector3(0, 0, -1), 0.3, r.rng.randf_range(-8, 8))
	r.plain()


static func _door_leaf(r: PlaceMesh, w: float, h: float, c: Array, fm: String) -> void:  # z along it, hinge at 0
	r.c3(c, 0.04)
	for q: Array in [[0.0, 0.12, 0.0, h], [w - 0.12, w, 0.0, h], [0.12, w - 0.12, 0.0, 0.62], [0.12, w - 0.12, h - 0.13, h]]:
		r.box(Vector3(-0.022, q[2], q[0]), Vector3(0.022, q[3], q[1]), fm)
	r.zone = "d" if r.zone == "out" else r.zone
	r.c3([float(c[0]) * 0.75, float(c[1]) * 0.75, float(c[2]) * 0.75])
	for x: float in [-0.028, 0.022]:
		r.box(Vector3(x, 0.10, 0.17), Vector3(x + 0.006, 0.52, w - 0.17), fm)
	r.plain()
	for x: float in [-0.06, 0.06]:
		r.pipe(Vector3(x, 0.86, w - 0.06), Vector3(x, 1.22, w - 0.06), 0.011, "chrome", 6)
	r.zone = "out" if r.zone == "d" else r.zone
	for e: Array in [[w - 0.12, 0.12], [0.12, w - 0.12]]:
		r.quad(Vector3(0, 0.62, e[0]), Vector3(0, 0.62, e[1]), Vector3(0, h - 0.13, e[1]), Vector3(0, h - 0.13, e[0]), "glass")


# The way into a house one can enter: placed in the front wall's hole (kind front_way), z 0 = the street face.
static func _shop_door(r: PlaceMesh, o: Dictionary) -> void:
	var fc := _c(o, "frame", [0.26, 0.21, 0.16])
	_recess(r, 0.0, float(o.get("dw", 2.6)), float(o.get("by", 0.5)), float(o.get("head", 2.5)), o.get("bulk", ["wood", fc, 0.5]), fc, "alum" if str(o.get("style", "old")) == "alum" else "wood", o, true)


# --- awnings, words -----------------------------------------------------------------------------------------------------------

# kind canvas (sloped, striped, with a scalloped hem), flat (sheet metal hung on rods), round (barrel). colors [[..], [..]] stripes. text on the hem.
static func _awning(r: PlaceMesh, o: Dictionary, a: float, b: float) -> void:
	var s0 := float(o.get("x0", a + 0.15)); var s1 := float(o.get("x1", b - 0.15))
	var y := float(o.get("y", HS + 0.18)); var out := float(o.get("out", 1.5))
	var cols: Array = o.get("colors", [[0.34, 0.10, 0.09]])
	r.zone = "out"
	match str(o.get("kind", "canvas")):
		"flat":
			var t := float(o.get("t", 0.26))
			r.c3(cols[0], 0.02)
			r.wbox(F, s0, s1, y, y + t, 0.0, out, "paint")
			r.tint(0.52, 0.50, 0.46)
			r.wbox(F, s0 + 0.05, s1 - 0.05, y - 0.015, y, 0.02, out - 0.05, "corrugated")
			r.c3([0.60, 0.59, 0.56], 0.03)
			r.wbox(F, s0 - 0.015, s1 + 0.015, y + t - 0.05, y + t + 0.02, 0.0, out + 0.02, "alum")
			r.wbox(F, s0 - 0.015, s1 + 0.015, y - 0.02, y + 0.03, out - 0.03, out + 0.02, "alum")
			r.zone = "d"
			var n := maxi(2, roundi((s1 - s0) / 2.6))
			for i in n + 1:
				var s := lerpf(s0 + 0.25, s1 - 0.25, float(i) / n)
				r.pipe(Vector3(s, y + t, -out + 0.2), Vector3(s, y + t + out * 0.72, 0.0), 0.014, "iron", 5)
			r.solid(Vector3((s0 + s1) * 0.5, y + t * 0.5, -out * 0.5), Vector3(s1 - s0, t, out))
		"round", "canvas":
			var drop := float(o.get("drop", 0.95))
			var hem := float(o.get("hem", 0.26))
			var round_ := str(o.kind) == "round" if o.has("kind") else false
			var steps := 6 if round_ else 3
			var stripe := float(o.get("stripe", 0.34 if cols.size() > 1 else 0.8))
			var n := maxi(2, roundi((s1 - s0) / stripe))
			var torn: float = float(o.get("torn", 0.10))
			for i in n:
				var p := lerpf(s0, s1, float(i) / n); var q := lerpf(s0, s1, float(i + 1) / n)
				var c: Array = cols[i % cols.size()]
				var rip := r.rng.randf() < torn
				var line: Array = []
				for k in steps + 1:
					var t := float(k) / steps
					var sag := 0.05 * sin(PI * t)
					line.append(Vector2(out * (sin(t * PI * 0.5) if round_ else t), y - (drop * (1.0 - cos(t * PI * 0.5)) if round_ else drop * t + sag)))
				for k in steps:
					if rip and k >= steps - 1 - r.rng.randi() % 2:
						break
					r.c3(c, 0.05)
					var u: Vector2 = line[k]; var v: Vector2 = line[k + 1]
					var P := [Vector3(q, v.y, -v.x), Vector3(p, v.y, -v.x), Vector3(p, u.y, -u.x), Vector3(q, u.y, -u.x)]
					r.quad(P[0], P[1], P[2], P[3], "cloth")
					r.quad(P[1], P[0], P[3], P[2], "cloth")
				if not rip:  # the hem, scalloped
					var e: Vector2 = line[-1]
					var m := (p + q) * 0.5
					r.c3(c, 0.05)
					for z: float in [0.0, 0.004]:
						var f := [Vector3(q, e.y, -e.x + z), Vector3(p, e.y, -e.x + z), Vector3(p, e.y - hem * 0.72, -e.x + z), Vector3(m, e.y - hem, -e.x + z), Vector3(q, e.y - hem * 0.72, -e.x + z)]
						if z > 0.0:
							f.reverse()
						r.face(f, "cloth")
			r.zone = "d"
			r.tint(0.5)
			for s: float in [s0 + 0.03, (s0 + s1) * 0.5, s1 - 0.03]:  # the frame
				r.pipe(Vector3(s, y, 0), Vector3(s, y - drop, -out), 0.013, "iron", 5)
				r.pipe(Vector3(s, y - drop, 0), Vector3(s, y - drop, -out), 0.013, "iron", 5)
			r.pipe(Vector3(s0, y - drop, -out), Vector3(s1, y - drop, -out), 0.013, "iron", 5)
			if o.has("text"):
				r.fit = (s1 - s0) * 0.8
				var ink: Array = o.get("ink", [0.80, 0.76, 0.64])
				r.word(str(o.text), "oswald", hem * 0.62, Vector3((s0 + s1) * 0.5, y - drop - hem * 0.38, -out - 0.008), 180.0, Color(ink[0], ink[1], ink[2]), -1.0, 0.012, 0.0)
				r.fit = 0.0
	r.zone = "out"
	r.plain()


# {t text, x, y, h letter height, ink, font oswald | bebas, kind paint | cut | board | blade | lit, w = widest, board = colour}
static func _words(r: PlaceMesh, o: Dictionary) -> void:
	var at := Vector3(float(o.get("x", 0.0)), float(o.y), 0.0)
	var h := float(o.get("h", 0.42))
	var ink: Array = o.get("ink", [0.78, 0.72, 0.58])
	var c := Color(ink[0], ink[1], ink[2])
	var text := str(o.t)
	var font := str(o.get("font", "oswald"))
	var wide := float(o.get("w", 6.0))
	r.zone = "out"
	r.fit = wide * 0.92
	match str(o.get("kind", "paint")):
		"paint":  # painted on glass or brick long ago
			r.zone = "d" if h < 0.2 else "out"
			r.word(text, font, h, at + Vector3(0, 0, -0.004 - float(o.get("out", 0.0))), 180.0, c, -1.0, 0.008, 0.0)
		"cut":  # letters of their own
			r.word(text, font, h, at + Vector3(0, 0, -0.03 - float(o.get("out", 0.0))), 180.0, c, float(o.get("lit", -1.0)), 0.07, 0.0)
		"board":
			var bc: Array = o.get("board", [0.14, 0.17, 0.15])
			r.c3(bc, 0.02)
			var bh := float(o.get("bh", h * 1.7))
			var d := float(o.get("out", 0.0))
			r.wbox(F, at.x - wide * 0.5, at.x + wide * 0.5, at.y - bh * 0.5, at.y + bh * 0.5, d, d + 0.06, "paint")
			r.zone = "d"
			r.c3([float(ink[0]) * 0.8, float(ink[1]) * 0.8, float(ink[2]) * 0.8])
			r.push(Vector3(0, 0, -d - 0.05))
			_frame(r, at.x - wide * 0.5 + 0.05, at.x + wide * 0.5 - 0.05, at.y - bh * 0.5 + 0.05, at.y + bh * 0.5 - 0.05, 0.03, 0.02, "paint")
			r.pop()
			r.zone = "out"
			r.word(text, font, h, at + Vector3(0, float(o.get("dy", 0.0)), -d - 0.062), 180.0, c, float(o.get("lit", -1.0)), 0.025, 0.0)
			if o.has("sub"):
				r.word(str(o.sub), "oswald", h * 0.34, at + Vector3(0, -bh * 0.5 + h * 0.30, -d - 0.062), 180.0, c, -1.0, 0.015, 0.0)
		"blade":  # a sign that stands out over the sidewalk, read from both sides
			var bc: Array = o.get("board", [0.15, 0.17, 0.22])
			var bw := float(o.get("bw", 1.2)); var bh := float(o.get("bh", 0.9))
			r.c3(bc, 0.02)
			r.soft(at + Vector3(0, 0, -0.35 - bw * 0.5), Vector3(0.10, bh, bw), 0.02, "paint")
			r.pipe(at + Vector3(0, bh * 0.5 + 0.10, 0), at + Vector3(0, bh * 0.5 + 0.10, -0.45 - bw), 0.02, "iron", 6)
			for z: float in [-0.45, -0.25 - bw]:
				r.pipe(at + Vector3(0, bh * 0.5 + 0.10, z), at + Vector3(0, bh * 0.5 - 0.02, z), 0.008, "iron", 4)
			r.fit = bw * 0.86
			var rows := text.split("|")
			for i in rows.size():
				for e: float in [-1.0, 1.0]:
					r.word(rows[i], font, h, at + Vector3(e * 0.052, (rows.size() * 0.5 - 0.5 - i) * h * 1.28, -0.35 - bw * 0.5), 90.0 * e, c, float(o.get("lit", -1.0)), 0.012, 0.0)
	r.fit = 0.0
	r.plain()
	r.zone = "out"


# An old advertisement painted on a side wall: lines, one under the other, thin and patchy.
static func _ghost(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var w := float(o.w); var y := float(o.y)
	var ink: Array = o.get("ink", [0.62, 0.56, 0.46])
	if o.has("field"):  # the painted ground, worn off at its edges
		r.c3(o.field, 0.0)
		var h := float(o.get("fh", 3.0))
		for i in int(w / 0.45):
			for j in int(h / 0.30):
				var edge := minf(minf(i, int(w / 0.45) - 1 - i), minf(j, int(h / 0.30) - 1 - j))
				if r.rng.randf() < 0.12 + (0.25 if edge < 1 else 0.0):
					continue
				r.c3(o.field, 0.05)
				r.wquad(F, -w * 0.5 + i * 0.45, -w * 0.5 + (i + 1) * 0.45, y - h + j * 0.30, y - h + (j + 1) * 0.30, 0.004, "brick")
	r.fit = w * 0.92
	for q: Array in o.lines:  # [text, height, colour or null]
		var c: Array = q[2] if q.size() > 2 and q[2] != null else ink
		y -= float(q[1]) * 0.72
		r.word(str(q[0]), str(q[3]) if q.size() > 3 else "bebas", float(q[1]), Vector3(0, y, -0.006), 180.0, Color(c[0], c[1], c[2]), -1.0, 0.006, 0.0)
		y -= float(q[1]) * 0.62
	r.fit = 0.0
	r.plain()


# --- a whole house that stays shut ----------------------------------------------------------------------------------------------

# o as for "front" + d (depth), side (colour of the plain walls), back [windows], corner "l" | "r" = the street goes round here: "around" = a second front (its w = d), chimney, no_solid, hvac, roof_y.
static func _lot(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var h := float(o.h)
	front(r, o)
	var top := h + float((o.get("cornice", {}) as Dictionary).get("h", 0.9)) * (0.45 if str((o.get("cornice", {}) as Dictionary).get("kind", "")) in ["step", "deco", "gable"] else 1.0) - 0.1
	if str((o.get("cornice", {}) as Dictionary).get("kind", "")) == "mansard":
		top = h + float(o.cornice.h)
	var ry := float(o.get("roof_y", h - 0.15))
	var sc: Array = o.get("side", [float(o.brick[1][0]) * 0.86, float(o.brick[1][1]) * 0.84, float(o.brick[1][2]) * 0.84] if o.has("brick") else [0.5, 0.36, 0.28])
	var bm := str(o.get("side_mat", "brick"))
	var around := str(o.get("corner", ""))
	r.zone = "out"
	for e: Array in [["l", -w * 0.5, -1.0], ["r", w * 0.5, 1.0]]:
		var f := ["z", e[1], e[2]]
		if around == str(e[0]):
			continue
		# party walls step down to the back
		r.c3(sc, 0.02)
		var m := 3
		for i in m:
			var z0 := d * i / m; var z1 := d * (i + 1) / m
			var t := lerpf(top, ry + 0.35, float(i) / m)
			r.c3(sc, 0.0)
			r.wface(f, z0, z1, -0.6, t, 0.0, bm)
			r.wface(["z", float(e[1]) - float(e[2]) * 0.3, -float(e[2])], z0, z1, ry, t, 0.0, bm)
			r.tint(0.40, 0.38, 0.35)
			r.wbox(f, z0, z1, t, t + 0.07, -0.32, 0.02, "stone")
	var bf := ["x", d, 1.0]
	var bh: Array = []
	for q: Array in o.get("back", []):
		bh.append([q[0], q[1], q[2], q[3]])
	r.c3(sc, 0.0)
	r.wface(bf, -w * 0.5, w * 0.5, -0.6, ry + 0.35, 0.0, bm, bh)
	r.c3(sc, 0.0)
	r.wface(["x", d - 0.3, -1.0], -w * 0.5, w * 0.5, ry, ry + 0.35, 0.0, bm)
	r.tint(0.40, 0.38, 0.35)
	r.wbox(bf, -w * 0.5, w * 0.5, ry + 0.35, ry + 0.42, -0.32, 0.02, "stone")
	for q: Array in o.get("back", []):
		r.push(Vector3(0, 0, d), 180.0)
		_window(r, [-float(q[1]), -float(q[0]), q[2], q[3]], "seg" if r.rng.randf() < 0.5 else "rect", {"st": ["bricked", "boards", "dark", "broken"][r.rng.randi() % 4], "head": "brick"}, [bm, sc], [0.5, 0.47, 0.42])
		r.pop()
	r.c3(o.get("roof", [0.24, 0.23, 0.22]))
	r.level([-w * 0.5, 0.0, w * 0.5, d], ry, "asphalt")
	# behind the front's parapet
	r.c3(sc, 0.0)
	r.wface(["x", 0.3, 1.0], -w * 0.5, w * 0.5, ry, top, 0.0, bm)
	r.plain()
	if around != "":
		var q: Dictionary = o.around.duplicate()
		q["w"] = d
		if not q.has("brick"):
			q["brick"] = o.brick
		if not q.has("h"):
			q["h"] = h
		if not q.has("cornice"):
			q["cornice"] = o.get("cornice", {"kind": "corbel"})
		if not q.has("trim") and o.has("trim"):
			q["trim"] = o.trim
		r.push(Vector3(-w * 0.5 if around == "l" else w * 0.5, 0, d * 0.5), 90.0 if around == "l" else -90.0)
		front(r, q)
		r.pop()
	if not bool(o.get("no_solid", false)):
		var shops: Array = o.shops if o.has("shops") else ([o.shop] if o.has("shop") else [])
		var hs := HS
		if shops.is_empty():
			r.solid(Vector3(0, ry * 0.5 - 0.3, d * 0.5), Vector3(w, ry + 0.6, d))
		else:
			for q: Dictionary in shops:
				hs = minf(hs, float(q.get("hs", HS)))
			r.solid(Vector3(0, ry * 0.5 - 0.3, (d + 1.3) * 0.5), Vector3(w, ry + 0.6, d - 1.3))
			r.solid(Vector3(0, (hs + ry) * 0.5, 0.65), Vector3(w, ry - hs, 1.3))
			for e: float in [-1.0, 1.0]:  # the ends of the front
				r.solid(Vector3(e * (w * 0.5 - 0.2), hs * 0.5, 0.65), Vector3(0.4, hs, 1.3))
			for i in range(1, shops.size()):
				var x := float(shops[i].x0)
				r.solid(Vector3(x - 0.2, hs * 0.5, 0.65), Vector3(0.4, hs, 1.3))
		for q: Array in [[Vector3(0, (ry + top) * 0.5, 0.15), Vector3(w, top - ry, 0.3)], [Vector3(-w * 0.5 + 0.15, ry + 0.2, d * 0.5), Vector3(0.3, 0.5, d)], [Vector3(w * 0.5 - 0.15, ry + 0.2, d * 0.5), Vector3(0.3, 0.5, d)], [Vector3(0, ry + 0.2, d - 0.15), Vector3(w, 0.5, 0.3)]]:
			if not bool(o.get("open_roof", false)):
				r.solid(q[0], q[1])
			elif (q[1] as Vector3).x > 1.0:
				r.solid(q[0], q[1])
	if o.has("chimney"):
		for q: Array in o.chimney:
			r.c3(sc, 0.05)
			r.box(Vector3(float(q[0]) - 0.35, ry, float(q[1]) - 0.25), Vector3(float(q[0]) + 0.35, ry + float(q[2]), float(q[1]) + 0.25), bm)
			r.tint(0.45, 0.42, 0.38)
			r.box(Vector3(float(q[0]) - 0.42, ry + float(q[2]) - 0.12, float(q[1]) - 0.32), Vector3(float(q[0]) + 0.42, ry + float(q[2]), float(q[1]) + 0.32), "stone")
			r.solid(Vector3(q[0], ry + float(q[2]) * 0.5, q[1]), Vector3(0.7, q[2], 0.5))
	r.plain()


# What a fire or a bad winter left of a house between two others: stumps of the front, broken side walls, beams, heaps of brick one can climb round. w x d, burnt = black.
static func _ruin(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var w := float(o.w); var d := float(o.d)
	var burnt := bool(o.get("burnt", false))
	var c := [0.30, 0.20, 0.17] if burnt else [0.50, 0.33, 0.26]
	r.c3([0.42, 0.40, 0.37])
	r.level([-w * 0.5, 0.0, w * 0.5, d], 0.115, "concrete")
	r.solid(Vector3(0, -0.24, d * 0.5), Vector3(w, 0.7, d))
	# the front: two piers and a stump of wall between them
	for q: Array in [[-w * 0.5, -w * 0.5 + 1.1, 3.6], [w * 0.5 - 0.9, w * 0.5, 2.3], [-w * 0.5 + 1.1, -w * 0.5 + 2.7, 0.8]]:
		var s := float(q[0])
		while s < float(q[1]) - 0.05:
			var e := minf(s + 0.42, q[1])
			var h := float(q[2]) * r.rng.randf_range(0.72, 1.0)
			r.c3(c, 0.10)
			r.wbox(F, s, e, 0.0, h, -0.38, 0.0, "brick")
			s = e
		r.solid(Vector3((float(q[0]) + float(q[1])) * 0.5, float(q[2]) * 0.42, 0.19), Vector3(float(q[1]) - float(q[0]), float(q[2]) * 0.84, 0.38))
	for s: float in [-1.0, 1.0]:  # what still clings to the neighbours
		var z := 0.4
		var h := 4.6
		while z < d - 0.4:
			var e := minf(z + r.rng.randf_range(0.5, 0.9), d)
			h = clampf(h + r.rng.randf_range(-1.1, 0.8) - z * 0.012, 0.5, 5.6)
			r.c3(c, 0.10)
			r.box(Vector3(minf(s * w * 0.5, s * (w * 0.5 - 0.26)), 0.0, z), Vector3(maxf(s * w * 0.5, s * (w * 0.5 - 0.26)), h, e), "brick")
			r.solid(Vector3(s * (w * 0.5 - 0.13), h * 0.5, (z + e) * 0.5), Vector3(0.26, h, e - z))
			z = e
	for i in int(d * 0.55):  # beams
		var a := Vector3(r.rng.randf_range(-w * 0.42, w * 0.42), r.rng.randf_range(0.15, 0.4), r.rng.randf_range(1.5, d - 1.5))
		r.c3([0.055, 0.05, 0.048] if burnt else [0.34, 0.26, 0.19], 0.2)
		r.bx(a, Vector3(r.rng.randf_range(1.6, 4.2), 0.20, 0.10), "wood" if burnt else "plank", r.rng.randf() * 180, 0, r.rng.randf_range(-16, 16))
	for q: Array in [[-w * 0.22, d * 0.30, 1.5, 0.9], [w * 0.26, d * 0.55, 1.7, 1.3], [-w * 0.24, d * 0.80, 1.4, 1.0]]:  # heaps
		var rad := float(q[2]); var hh := float(q[3])
		r.push(Vector3(q[0], 0.1, q[1]))
		r.c3([float(c[0]) * 0.72, float(c[1]) * 0.8, float(c[2]) * 0.85], 0.05)
		r.turned(Vector3.ZERO, [[rad, 0.0], [rad * 0.86, hh * 0.30], [rad * 0.55, hh * 0.62], [rad * 0.24, hh * 0.80], [0.0, hh * 0.84]], "concrete", 11)
		for i in 60:
			var t := r.rng.randf() * TAU
			var k := sqrt(r.rng.randf())
			r.c3(c, 0.22)
			r.bx(Vector3(cos(t) * rad * k * 1.15, hh * 0.86 * (1.0 - k) + 0.03, sin(t) * rad * k * 1.15), Vector3(0.21, 0.07, 0.10), "brick", r.rng.randf() * 360, r.rng.randf_range(-35, 35), r.rng.randf_range(-35, 35))
		r.pop()
		r.solid(Vector3(q[0], hh * 0.3, q[1]), Vector3(rad * 1.3, hh * 0.8, rad * 1.3))
	if burnt:
		for i in 7:
			r.mark(Vector3(r.rng.randf_range(-w * 0.4, w * 0.4), 0.122, r.rng.randf_range(1.0, d - 1.0)), Vector3.UP, 2.2, 2.2, 5, r.rng.randf() * 360)
	r.plain()


# --- alleys and roofs -------------------------------------------------------------------------------------------------------------

# Iron balconies one over the other with steps between them, on the wall z 0 (front -z). levels [y, ...] = its floors, w wide; the ladder hangs down to 2.4 m. The Ladder node comes from the plan.
static func _fire_escape(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	var w := float(o.get("w", 3.6)); var dp := 1.15
	var levels: Array = o.levels
	r.tint(1.0)
	for i in levels.size():
		var y := float(levels[i])
		r.box(Vector3(-w * 0.5, y - 0.07, -dp), Vector3(w * 0.5, y - 0.02, -dp + 0.05), "iron")
		r.box(Vector3(-w * 0.5, y - 0.07, -0.05), Vector3(w * 0.5, y - 0.02, 0.0), "iron")
		var n := int(dp / 0.075)
		r.zone = "d"
		for k in n:  # slats
			r.box(Vector3(-w * 0.5, y - 0.02, -dp + k * dp / n), Vector3(w * 0.5, y, -dp + (k + 0.55) * dp / n), "iron")
		for k in int(w / 0.13) + 1:
			r.pipe(Vector3(-w * 0.5 + k * 0.13, y, -dp + 0.02), Vector3(-w * 0.5 + k * 0.13, y + 0.98, -dp + 0.02), 0.007, "iron", 4)
		r.zone = "out"
		for q: Array in [[Vector3(-w * 0.5, y + 1.0, -dp + 0.02), Vector3(w * 0.5, y + 1.0, -dp + 0.02)], [Vector3(-w * 0.5, y + 1.0, 0), Vector3(-w * 0.5, y + 1.0, -dp)], [Vector3(w * 0.5, y + 1.0, 0), Vector3(w * 0.5, y + 1.0, -dp)],
				[Vector3(-w * 0.5, y - 0.05, -dp), Vector3(-w * 0.5, y - 0.9, 0)], [Vector3(w * 0.5, y - 0.05, -dp), Vector3(w * 0.5, y - 0.9, 0)]]:
			r.pipe(q[0], q[1], 0.018, "iron", 5)
		r.solid(Vector3(0, y - 0.05, -dp * 0.5), Vector3(w, 0.10, dp))
		r.solid(Vector3(0, y + 0.5, -dp + 0.02), Vector3(w, 1.0, 0.05))
		for e: float in [-1.0, 1.0]:
			r.solid(Vector3(e * w * 0.5, y + 0.5, -dp * 0.5), Vector3(0.05, 1.0, dp))
	r.plain()


static func _plank(r: PlaceMesh, o: Dictionary) -> void:  # boards from roof to roof: along x, w long, climbing by "rise"; level 0 = their foot at -w/2
	r.zone = "out"
	var w := float(o.w); var rise := float(o.get("rise", 0.0)); var wide := float(o.get("wide", 0.9))
	var roll := rad_to_deg(atan2(rise, w))
	var L := Vector2(w, rise).length()
	for i in int(wide / 0.24):
		r.vary(Color(0.50, 0.40, 0.29), 0.2)
		r.bx(Vector3(0, rise * 0.5 + r.rng.randf_range(0.0, 0.012), -wide * 0.5 + (i + 0.5) * 0.24), Vector3(L + r.rng.randf_range(0.0, 0.3), 0.045, 0.225), "plank", 0, 0, roll)
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.BACK, deg_to_rad(roll)), Vector3(0, rise * 0.5 - 0.02, 0)), Vector3(L, 0.08, wide), "", true)
	r.plain()


# A line of bulbs from a to b, sagging: ends = [[x, y, z], [x, y, z]], some burnt out.
static func _string(r: PlaceMesh, o: Dictionary) -> void:
	r.zone = "out"
	for q: Array in o.lines:
		var a := Vector3(q[0][0], q[0][1], q[0][2]); var b := Vector3(q[1][0], q[1][1], q[1][2])
		var l := a.distance_to(b)
		var n := maxi(6, int(l / 1.4))
		var pts := PackedVector3Array()
		for i in n + 1:
			var t := float(i) / n
			pts.append(a.lerp(b, t) + Vector3.DOWN * l * 0.07 * 4.0 * t * (1.0 - t))
		r.tint(0.3)
		r.tube(pts, 0.009, "rubber", 4)
		for i in range(1, n):
			var on := r.rng.randf() < float(o.get("on", 0.7))
			r.tint(1.0, 0.72, 0.40) if on else r.tint(0.35, 0.33, 0.30)
			r.turned(pts[i] + Vector3.DOWN * 0.13, [[0.0, 0.0], [0.034, 0.02], [0.036, 0.05], [0.015, 0.09], [0.012, 0.13]], "bulbs" if on else "plastic", 6)
	r.plain()


static func _alley_door(r: PlaceMesh, o: Dictionary) -> void:  # a shut steel door in the back wall with a lamp and a step
	r.zone = "out"
	var c: Array = o.get("color", [0.30, 0.34, 0.32])
	r.c3([float(c[0]) * 0.7, float(c[1]) * 0.7, float(c[2]) * 0.7])
	r.box(Vector3(-0.60, 0.0, -0.05), Vector3(0.60, 2.28, 0.0), "paint")
	r.c3(c, 0.05)
	r.box(Vector3(-0.50, 0.08, -0.075), Vector3(0.50, 2.16, -0.03), "paint")
	r.tint(0.5, 0.48, 0.44)
	r.box(Vector3(-0.8, -0.1, -0.6), Vector3(0.8, 0.07, 0.0), "concrete")
	r.zone = "d"
	r.tint(0.7)
	r.box(Vector3(0.34, 0.95, -0.12), Vector3(0.44, 1.12, -0.07), "chrome")
	r.soft(Vector3(0, 2.55, -0.16), Vector3(0.24, 0.16, 0.26), 0.03, "paint")
	r.zone = "out"
	r.plain()
