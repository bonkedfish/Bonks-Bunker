# PlacePark - D-227 the pieces of West Lincolnway Park: soccer goals, corner flags, ball diamonds (backstop, dugout, bases, score board, lamp towers), chain-link fences that
# follow the ground, stands, the picnic shelter, playground, park signs, a team that never went home, a crop duster in the middle of a pitch.
# A piece stands on y 0 of its frame, front to -z; "pts" of fences are [x, y, z] in the frame. Zones "out" (silhouettes) and "d" (small things) come from the plan
# (data/landmarks/lincolnway/sites.json, written by tools/places/lincolnway_plan.py). Depends on: PlaceMesh, lincolnway/park_pen.gd, bars/{fittings, camp, seating}.gd.
# Names that Collins Park (tools/landmarks/parks) also has carry "wl_" here.
extends RefCounted

const P := preload("res://tools/landmarks/lincolnway/park_pen.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Camp := preload("res://tools/landmarks/bars/camp.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Street := preload("res://tools/landmarks/places/street.gd")
const GALV := Color(0.52, 0.52, 0.50)
const GREEN := Color(0.17, 0.29, 0.21)
const WIRE := Color(0.84, 0.83, 0.80)


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"pitch_goal": _goal(r, o)
		"corner_flag": _flag(r, o)
		"wl_wire_fence": wire_fence(r, o)
		"wl_backstop": _backstop(r, o)
		"wl_dugout": _dugout(r, o)
		"bases": _bases(r, o)
		"ball_board": _ball_board(r, o)
		"lamp_tower": _lamp_tower(r, o)
		"stand": P.bleacher(_mid(r, float(o.w)), float(o.w), int(o.get("rows", 5)), float(o.get("lost", 0.10)), bool(o.get("wood", false)), P.TIMBER if bool(o.get("wood", false)) else Color(0.55, 0.55, 0.53)); r.pop()
		"picnic": P.picnic(r, Vector3.ZERO, 0.0, P.TIMBER, bool(o.get("tipped", false)))
		"wl_shelter": _shelter(r, o)
		"grill": _grill(r)
		"barrel": _barrel(r, o)
		"wl_park_sign": _park_sign(r, o)
		"print_board": _print_board(r, o)
		"trail_post": _trail_post(r, o)
		"wl_swings": _swings(r, o)
		"play_tower": _play_tower(r)
		"wl_play_dome": _play_dome(r)
		"roundabout": _roundabout(r)
		"spring_horse": _spring_horse(r, o)
		"play_edge": _play_edge(r, o)
		"tyre_heap": P.tyres(r, Vector3.ZERO, int(o.get("n", 3)), float(o.get("rad", 0.34)))
		"team_camp": _team_camp(r, o)
		"ball": _ball(r, o)
		"liner": _liner(r)
		"cones": _cones(r, o)
		"dirt_bank": _dirt_bank(r, o)
		"weed_line": _weed_line(r, o)
		"sheet": P.sheet(r, str(o.name), Vector3(0, float(o.get("y", 1.0)), 0), Vector3.UP if bool(o.get("floor", false)) else Vector3(0, 0, -1), float(o.w), float(o.get("roll", 0.0)))
		"wl_dummy": F.dummy(r, Vector3(0, float(o.get("y", 0.0)), 0), 0.0, str(o.get("pose", "stand")), Color(o.color[0], o.color[1], o.color[2]), bool(o.get("hat", false)))
		"kerb": _kerb(r, o)
		"old_lot": _old_lot(r, o)
		"lot_sign": _lot_sign(r)
		_: return false
	r.plain()
	return true


static func _mid(r: PlaceMesh, w: float) -> PlaceMesh:
	r.push(Vector3(-w * 0.5, 0, 0))
	return r


# --- soccer ------------------------------------------------------------------------------------------------------

# A goal w x h with its mouth to -z; torn 0..1 = how much of the net is gone; fallen = it lies on its back.
static func _goal(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 7.32)) * 0.5
	var h := float(o.get("h", 2.44))
	var d := float(o.get("d", 1.9))
	var fallen := bool(o.get("fallen", false))
	r.push(Vector3(0, 0.05 if fallen else 0.0, 0), 0, 90 if fallen else 0)
	var white := Color(0.74, 0.725, 0.67)
	for e: float in [-1.0, 1.0]:
		r.vary(white, 0.05)
		r.turned(Vector3(e * w, 0, 0), [[0.06, -0.15], [0.06, h * 0.5], [0.06, h + 0.06]], "paint", 10)
		r.vary(P.RUST, 0.1)
		r.pipe(Vector3(e * w, 0.04, 0), Vector3(e * w, 0.04, d), 0.032, "rust", 7)
		r.pipe(Vector3(e * w, h, 0), Vector3(e * w, h - 0.08, 0.7), 0.026, "rust", 7)
		r.pipe(Vector3(e * w, h - 0.08, 0.7), Vector3(e * w, 0.04, d), 0.026, "rust", 7)
		if not fallen:
			r.solid(Vector3(e * w, h * 0.5, 0), Vector3(0.14, h, 0.14))
			r.solid(Vector3(e * w, 0.4, d * 0.5), Vector3(0.10, 0.8, d))
	r.vary(white, 0.04)
	r.pipe(Vector3(-w - 0.06, h, 0), Vector3(w + 0.06, h, 0), 0.06, "paint", 10, true)
	r.vary(P.RUST, 0.1)
	r.pipe(Vector3(-w, 0.04, d), Vector3(w, 0.04, d), 0.03, "rust", 7)
	if fallen:
		r.solid(Vector3(0, h * 0.5, 0.05), Vector3(w * 2.0, h, 0.2))
	else:
		r.solid(Vector3(0, h, 0), Vector3(w * 2.0, 0.12, 0.12))
		r.solid(Vector3(0, 0.4, d - 0.05), Vector3(w * 2.0, 0.8, 0.1))
	# the net: top, back, sides; what is torn out is not drawn, the rest sags
	var s := r.st("net")
	var torn := float(o.get("torn", 0.35))
	var nz := FastNoiseLite.new()
	nz.seed = int(o.get("seed", 3))
	nz.frequency = 0.55
	var back := func(u: float, v: float) -> Vector3:  # v 0 at the ground, 1 at the bar
		var sag := 0.22 * sin(PI * v) * (0.7 + 0.5 * sin(u * 19.0 + float(o.get("seed", 3))))
		var a := Vector3(0, h - 0.02, 0.02) if v > 0.85 else Vector3(0, lerpf(0.05, h - 0.08, v / 0.85), lerpf(d, 0.7, v / 0.85))
		if v > 0.85:
			a = Vector3(0, h - 0.08, 0.7).lerp(a, (v - 0.85) / 0.15)
		return a + Vector3(lerpf(-w, w, u), -sag * 0.6, sag)
	r.col = Color(0.95, 0.94, 0.88)
	var n := roundi(w * 2.0 / 0.4)
	for i in n:
		for j in 8:
			if nz.get_noise_2d(i * 0.7, j * 0.9) * 0.5 + 0.5 < torn:
				continue
			for e: Array in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]:
				r.vert(s, back.call(float(e[0]) / n, float(e[1]) / 8.0), Vector3.BACK, Vector2.ZERO)
			r.tris += 2
	r.plain()
	r.pop()
	if bool(o.get("weeds", true)):
		P.weeds(r, Vector3(0, 0, d), Vector2(w, 0.25), int(w * 7.0), Vector2(0.25, 0.7))


static func _flag(r: PlaceMesh, o: Dictionary) -> void:
	r.push(Vector3.ZERO, r.rng.randf() * 360, 0, float(o.get("lean", r.rng.randf_range(-9, 9))))
	r.vary(Color(0.74, 0.70, 0.60), 0.08)
	r.pipe(Vector3(0, -0.1, 0), Vector3(0, 1.5, 0), 0.016, "plastic", 6)
	if not bool(o.get("bare", false)):
		r.vary(Color(0.66, 0.24, 0.12), 0.12)
		var a := Vector3(0.016, 1.46, 0)
		var b := Vector3(0.016, 1.16, 0)
		var c := Vector3(0.36, 1.20, 0.10)
		var d := Vector3(0.33, 1.38, 0.07)
		r.quad(b, c, d, a, "cloth")
		r.quad(c, b, a, d, "cloth")
	r.pop()


static func _ball(r: PlaceMesh, o: Dictionary) -> void:  # out of air for twenty years
	r.push(Vector3(0, 0.075, 0), r.rng.randf() * 360, 0, r.rng.randf_range(-12, 12))
	r.vary(Color(0.58, 0.55, 0.47), 0.12)
	r.turned(Vector3.ZERO, [[0.0, -0.07], [0.07, -0.065], [0.112, -0.02], [0.115, 0.02], [0.085, 0.07], [0.045, 0.078], [0.0, 0.055]], "vinyl", 14)
	r.tint(0.10)
	for i in 5:
		var a := TAU * i / 5.0
		r.bx(Vector3(cos(a) * 0.105, 0.03, sin(a) * 0.105), Vector3(0.05, 0.05, 0.02), "vinyl", 90.0 - rad_to_deg(a))
	r.pop()


static func _cones(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 5)):
		r.push(Vector3(i * float(o.get("gap", 1.5)), 0.0, r.rng.randf_range(-0.2, 0.2)), 0, 0, 86.0 if i % 3 == 2 else r.rng.randf_range(-3, 3))
		r.vary(Color(0.72, 0.30, 0.12), 0.1)
		r.turned(Vector3.ZERO, [[0.15, 0.0], [0.15, 0.02], [0.10, 0.025], [0.025, 0.30], [0.0, 0.30]], "plastic", 10)
		r.pop()


static func _liner(r: PlaceMesh) -> void:  # the cart that painted the lines, still half full
	r.vary(Color(0.30, 0.34, 0.36), 0.06)
	r.soft(Vector3(0, 0.38, 0), Vector3(0.42, 0.34, 0.60), 0.03, "paint")
	r.vary(Color(0.78, 0.77, 0.72), 0.03)
	r.box(Vector3(-0.17, 0.552, -0.26), Vector3(0.17, 0.56, 0.26), "paint")
	for q: Array in [[-0.26, -0.24], [0.26, -0.24], [0.0, 0.42]]:
		P.tyre(r, Vector3(q[0], 0.13, q[1]), 0.13, 90, true)
	r.vary(P.RUST, 0.1)
	for e: float in [-0.18, 0.18]:
		r.pipe(Vector3(e, 0.42, 0.28), Vector3(e, 0.98, 0.72), 0.016, "rust", 6)
	r.pipe(Vector3(-0.18, 0.98, 0.72), Vector3(0.18, 0.98, 0.72), 0.018, "rubber", 6)
	r.solid(Vector3(0, 0.4, 0.1), Vector3(0.5, 0.8, 0.9))


# --- fences and ball diamonds --------------------------------------------------------------------------------------

# Chain link along pts [[x, y, z], ...]: posts every 3 m, rails, dents, panels that are down ("gone" = indices of 3 m bays), green slats.
static func wire_fence(r: PlaceMesh, o: Dictionary) -> void:
	var pts: Array = o.pts
	var h := float(o.get("h", 1.8))
	var gone: Array = o.get("gone", [])
	var tint: Color = WIRE
	var bay := 0
	for i in pts.size() - 1:
		var a := Vector3(pts[i][0], pts[i][1], pts[i][2])
		var b := Vector3(pts[i + 1][0], pts[i + 1][1], pts[i + 1][2])
		var L := Vector2(b.x - a.x, b.z - a.z).length()
		var n := maxi(1, roundi(L / 3.0))
		for q in n:
			var p := a.lerp(b, float(q) / n)
			var e := a.lerp(b, float(q + 1) / n)
			var l := Vector2(e.x - p.x, e.z - p.z).length()
			r.push(p, rad_to_deg(atan2(-(e.z - p.z), e.x - p.x)))
			r.vary(GALV if r.rng.randf() < 0.6 else P.RUST, 0.1)
			r.turned(Vector3.ZERO, [[0.036, -0.3], [0.036, h], [0.045, h + 0.01], [0.0, h + 0.05]], "paint", 6)
			var dy := e.y - p.y
			if gone.has(bay):
				r.vary(P.RUST, 0.1)
				r.pipe(Vector3(0, h, 0), Vector3(l * 0.7, 0.15, 0.25), 0.02, "rust", 5)
				P.netting(r, 0.0, l * 0.8, 0.02, 0.75, 0.25, tint * 0.8, true, [[l * 0.4, 0.4, 0.5, 0.6]], 0.3)
			else:
				var s := r.st("net")
				r.col = tint * r.rng.randf_range(0.80, 1.0)
				r.col.a = 1.0
				if r.rng.randf() < 0.3:
					r.col = Color(0.72, 0.52, 0.38)
				r.uv2 = Vector2(1.0, 0.0)
				var dent := r.rng.randf_range(-0.14, 0.14)
				var top := r.rng.randf_range(0.0, 0.10)
				for j in 4:
					var v: Array = []
					for u: float in [j / 4.0, (j + 1) / 4.0]:
						for k in 3:
							var f := k / 2.0
							v.append(Vector3(l * u, dy * u + 0.03 + (h - 0.05) * f - top * sin(PI * u) * f, dent * sin(PI * u) * sin(PI * clampf(f, 0.1, 0.9))))
					for k in 2:
						for m: int in [k, k + 4, k + 3, k, k + 1, k + 4]:
							r.vert(s, v[m], Vector3.BACK, Vector2.ZERO)
						r.tris += 2
				r.uv2 = Vector2.ZERO
				r.vary(GALV, 0.1)
				r.pipe(Vector3(0, h, 0), Vector3(l, h + dy, 0), 0.022, "paint", 5)
				r.solid(Vector3(l * 0.5, h * 0.5 + dy * 0.5, 0), Vector3(l + 0.02, h + absf(dy), 0.08))
			if r.rng.randf() < float(o.get("weeds", 0.5)):
				P.weeds(r, Vector3(l * 0.5, dy * 0.5, 0), Vector2(l * 0.5, 0.18), 7, Vector2(0.2, 0.6))
			r.pop()
			bay += 1
	r.vary(GALV, 0.1)


# Behind home plate: three (or five) panes of wire, the top bent over the batter. Home plate lies at the frame's origin, the field at -z.
static func _backstop(r: PlaceMesh, o: Dictionary) -> void:
	var h := float(o.get("h", 5.4))
	var wood := bool(o.get("boards", true))
	for i in 5:
		r.push(Vector3.ZERO, [-88.0, -44.0, 0.0, 44.0, 88.0][i])
		r.push(Vector3(0, 0, 6.6))
		var low: float = h if absi(i - 2) < 2 else h * 0.62
		for e: float in [-1.0, 1.0]:
			r.vary(P.RUST if r.rng.randf() < 0.4 else GREEN, 0.12)
			r.turned(Vector3(e * 2.66, 0, 0), [[0.06, -0.3], [0.055, low], [0.0, low + 0.02]], "paint", 8)
			r.solid(Vector3(e * 2.66, low * 0.5, 0), Vector3(0.12, low, 0.12))
			if absi(i - 2) < 2:
				r.pipe(Vector3(e * 2.66, h, 0), Vector3(e * 2.45, h + 0.9, -1.7), 0.045, "paint", 7)
		for y: float in [0.1, low * 0.5, low]:
			r.pipe(Vector3(-2.66, y, 0), Vector3(2.66, y, 0), 0.03, "paint", 6)
		P.netting(r, -2.66, 2.66, 0.06, low, 0.0, WIRE * r.rng.randf_range(0.8, 1.0), true, [[r.rng.randf_range(-1.6, 1.6), r.rng.randf_range(1.0, 3.0), 0.22, 0.9], [r.rng.randf_range(-1.6, 1.6), 1.0, 0.16, 0.6]])
		if absi(i - 2) < 2 and i != int(o.get("open", 1)):
			r.push(Vector3(0, h, 0), 0, 62)
			P.netting(r, -2.6, 2.6, 0.0, 1.9, 0.0, WIRE * 0.9, true, [], 0.0)
			r.pop()
		if wood and absi(i - 2) < 2:
			for k in 4:
				P.beam(r, Vector3(-2.62, 0.16 + k * 0.24, -0.06), Vector3(2.62, 0.16 + k * 0.24, -0.06), 0.225, 0.04, GREEN * 1.3)
		r.solid(Vector3(0, low * 0.5, 0), Vector3(5.3, low, 0.1))
		if r.rng.randf() < 0.6:
			P.weeds(r, Vector3(0, 0, 0.2), Vector2(2.4, 0.2), 16, Vector2(0.2, 0.6))
		r.pop()
		r.pop()


# A block shelter with a bench, open to -z behind low wire, w wide.
static func _dugout(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 7.0)) * 0.5
	for q: Array in [[-w, 1.6, w, 1.8], [-w, -0.9, -w + 0.2, 1.8], [w - 0.2, -0.9, w, 1.8]]:
		r.vary(Color(0.52, 0.50, 0.45), 0.05)
		r.box(Vector3(q[0], -0.1, q[1]), Vector3(q[2], 2.15, q[3]), "block")
		r.solid(Vector3((float(q[0]) + float(q[2])) * 0.5, 1.05, (float(q[1]) + float(q[3])) * 0.5), Vector3(float(q[2]) - float(q[0]), 2.1, float(q[3]) - float(q[1])))
	r.vary(Color(0.42, 0.41, 0.38), 0.05)
	r.box(Vector3(-w, -0.1, -0.9), Vector3(w, 0.05, 1.6), "concrete")
	r.solid(Vector3(0, -0.05, 0.35), Vector3(w * 2.0, 0.2, 2.5))
	r.push(Vector3(0, 2.28, 0.4), 0, -4)
	r.vary(GREEN, 0.06)
	r.box(Vector3(-w - 0.2, -0.05, -1.6), Vector3(w + 0.2, 0.05, 1.6), "corrugated")
	r.pop()
	r.k.box_xf(r.frame * Transform3D(Basis(), Vector3(0, 2.28, 0.4)), Vector3(w * 2.0 + 0.4, 0.1, 3.2), "", true)
	P.beam(r, Vector3(-w + 0.3, 0.50, 1.25), Vector3(w - 0.3, 0.50, 1.25), 0.05, 0.34)
	for i in 4:
		var x := lerpf(-w + 0.5, w - 0.5, i / 3.0)
		r.vary(Color(0.5, 0.49, 0.45), 0.05)
		r.box(Vector3(x - 0.08, 0.05, 1.1), Vector3(x + 0.08, 0.48, 1.42), "concrete")
	r.solid(Vector3(0, 0.3, 1.25), Vector3(w * 2.0 - 0.6, 0.5, 0.36))
	for e: Array in [[-w + 0.2, -0.9], [1.0, w - 0.2]]:  # wire in front, a way through
		P.netting(r, e[0], e[1], 0.1, 1.15, -0.85, WIRE * 0.85, true, [[(float(e[0]) + float(e[1])) * 0.5, 0.6, 0.15, 0.7]])
		r.vary(P.RUST, 0.1)
		r.pipe(Vector3(e[0], 1.16, -0.85), Vector3(e[1], 1.16, -0.85), 0.024, "rust", 6)
		r.solid(Vector3((float(e[0]) + float(e[1])) * 0.5, 0.6, -0.85), Vector3(float(e[1]) - float(e[0]), 1.2, 0.06))
	for i in 3:
		r.vary(Color(0.24, 0.24, 0.25), 0.1)
		r.box(Vector3(-w + 0.6 + i * 0.5, 1.35, 1.52), Vector3(-w + 0.64 + i * 0.5, 1.42, 1.6), "iron")
	if o.has("word"):
		r.word(str(o.word), "bebas", 0.42, Vector3(0, 1.45, 1.812), 0.0, Color(0.70, 0.68, 0.60), -1.0, 0.015)
	F.mess(r, Vector3(0, 0.05, 0.3), 1.6, int(o.get("mess", 12)))


static func _bases(r: PlaceMesh, o: Dictionary) -> void:  # home at the origin, first base to +x and third to -z (or as the plan turns it); m = base path
	var m := float(o.get("m", 27.4))
	var ys: Array = o.get("ys", [0, 0, 0, 0])
	for q: Array in [[Vector3(m, float(ys[1]), 0), 45], [Vector3(m, float(ys[2]), -m), 0], [Vector3(0, float(ys[3]), -m), 45]]:
		r.push(q[0], 0)
		r.vary(Color(0.64, 0.61, 0.53), 0.08)
		r.soft(Vector3(0, 0.045, 0), Vector3(0.38, 0.09, 0.38), 0.025, "cloth", r.rng.randf_range(-8, 8))
		r.pop()
	r.vary(Color(0.66, 0.64, 0.57), 0.05)
	r.soft(Vector3(0, 0.05, 0), Vector3(0.43, 0.03, 0.43), 0.01, "rubber", 0)


static func _ball_board(r: PlaceMesh, o: Dictionary) -> void:  # HOME / GUEST, faces -z
	for x: float in [-2.2, 2.2]:
		r.vary(P.RUST, 0.1)
		r.box(Vector3(x - 0.09, -0.3, -0.09), Vector3(x + 0.09, 4.9, 0.09), "paint")
		r.solid(Vector3(x, 2.4, 0), Vector3(0.2, 4.8, 0.2))
	r.vary(GREEN, 0.05)
	r.box(Vector3(-3.1, 2.2, -0.16), Vector3(3.1, 4.8, 0.12), "alum")
	r.fit = 5.6
	r.word(str(o.get("text", "WEST LINCOLNWAY PARK")), "oswald", 0.34, Vector3(0, 4.42, -0.165), 180, Color(0.72, 0.70, 0.62), -1.0, 0.015)
	r.fit = 0.0
	for q: Array in [["HOME", 1.8, 3.85, 0.26], ["GUEST", -1.8, 3.85, 0.26], ["INNING", 0.0, 3.85, 0.2]]:
		r.word(q[0], "oswald", q[3], Vector3(q[1], q[2], -0.165), 180, Color(0.72, 0.70, 0.62), -1.0, 0.012)
	for q: Array in [[1.8, 3.2, 1.0, 0.72], [-1.8, 3.2, 1.0, 0.72], [0.0, 3.25, 0.7, 0.55], [0.0, 2.55, 3.6, 0.36]]:
		r.tint(0.045)
		r.box(Vector3(float(q[0]) - float(q[2]) * 0.5, float(q[1]) - float(q[3]) * 0.5, -0.17), Vector3(float(q[0]) + float(q[2]) * 0.5, float(q[1]) + float(q[3]) * 0.5, -0.158), "paint")
	for q: Array in [["7", 1.8, 3.2], ["7", -1.8, 3.2], ["12", 0.0, 3.25]]:
		r.word(q[0], "bebas", 0.5, Vector3(q[1], q[2], -0.175), 180, Color(0.55, 0.20, 0.08), -1.0, 0.01)
	r.mark(Vector3(1.9, 2.75, -0.18), Vector3(0, 0, -1), 0.9, 0.9, 4)


static func _lamp_tower(r: PlaceMesh, o: Dictionary) -> void:
	var h := float(o.get("h", 17.0))
	r.push(Vector3.ZERO, 0, 0, float(o.get("lean", 0.0)))
	r.vary(Color(0.44, 0.44, 0.42), 0.06)
	r.turned(Vector3.ZERO, [[0.34, -0.3], [0.34, 0.35], [0.20, 0.36], [0.17, h * 0.5], [0.11, h], [0.0, h + 0.02]], "alum", 12)
	r.solid(Vector3(0, 2.0, 0), Vector3(0.5, 4.0, 0.5))
	for row in 2:
		r.vary(P.RUST, 0.1)
		r.box(Vector3(-1.8, h - 0.35 - row * 0.9, -0.12), Vector3(1.8, h - 0.25 - row * 0.9, -0.02), "rust")
		for i in 4:
			if r.rng.randf() < 0.18:
				continue
			P.flood(r, Vector3(-1.5 + i * 1.0, h - 0.3 - row * 0.9, -0.35), -1.0, r.rng.randf_range(20, 34) if r.rng.randf() < 0.85 else 80.0, 0.0, r.rng.randf_range(-3, 3))
	r.pop()


# --- people's things ------------------------------------------------------------------------------------------------

# The covered picnic area: steel posts, gable roof of sheets over trusses, slab.  w (x) by d (z).
static func _shelter(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w) * 0.5
	var d := float(o.d) * 0.5
	var y := 2.75
	var rise := 1.55
	Street._walk(r, {"rects": [[-w, -d, w, d]], "y": 0.10})
	var n := 4
	for i in n + 1:
		var z := lerpf(-d + 0.5, d - 0.5, float(i) / n)
		for e: float in [-1.0, 1.0]:
			r.vary(Color(0.42, 0.20, 0.13), 0.08)
			r.box(Vector3(e * (w - 0.5) - 0.08, 0.1, z - 0.08), Vector3(e * (w - 0.5) + 0.08, y, z + 0.08), "paint")
			r.vary(Color(0.54, 0.46, 0.38), 0.06)
			r.box(Vector3(e * (w - 0.5) - 0.24, 0.1, z - 0.24), Vector3(e * (w - 0.5) + 0.24, 0.95, z + 0.24), "ledgestone")
			r.solid(Vector3(e * (w - 0.5), y * 0.5, z), Vector3(0.48, y, 0.48))
			P.beam(r, Vector3(e * (w + 0.4), y - 0.1, z), Vector3(0, y + rise, z), 0.18, 0.08, P.TIMBER)
		P.beam(r, Vector3(-w + 0.2, y, z), Vector3(w - 0.2, y, z), 0.20, 0.09, P.TIMBER)
		P.beam(r, Vector3(0, y, z), Vector3(0, y + rise, z), 0.12, 0.08, P.TIMBER)
	for e: float in [-1.0, 1.0]:
		P.beam(r, Vector3(e * (w - 0.5), y + 0.08, -d), Vector3(e * (w - 0.5), y + 0.08, d), 0.18, 0.12, P.TIMBER)
		var m := roundi(d * 2.0 / 0.95)
		for i in m:
			if e > 0.0 and i in o.get("gone", [6, 7, 13]):
				continue
			var z0 := lerpf(-d - 0.4, d + 0.4, float(i) / m)
			var z1 := lerpf(-d - 0.4, d + 0.4, float(i + 1) / m) + 0.03
			var a := Vector3(e * (w + 0.6), y - 0.12, 0)
			var b := Vector3(0, y + rise + 0.10, 0)
			r.vary(Color(0.36, 0.42, 0.36) if i % 7 != 3 else Color(0.50, 0.33, 0.23), 0.08)
			var q := [a + Vector3(0, 0, z0), a + Vector3(0, 0, z1), b + Vector3(0, 0, z1), b + Vector3(0, 0, z0)]
			if e < 0.0:
				q = [q[1], q[0], q[3], q[2]]
			r.face(q, "seam", true)
		r.k.box_xf(r.frame * Transform3D(Basis(Vector3.BACK, -e * atan2(rise + 0.22, w + 0.6)), Vector3(e * (w + 0.6) * 0.5, y + rise * 0.5, 0)), Vector3(Vector2(w + 0.6, rise + 0.22).length(), 0.08, d * 2.0 + 0.8), "", true)
	r.vary(Color(0.36, 0.42, 0.36), 0.05)
	P.beam(r, Vector3(0, y + rise + 0.13, -d - 0.4), Vector3(0, y + rise + 0.13, d + 0.4), 0.05, 0.36, Color(0.36, 0.42, 0.36), "seam")
	for z: float in [-d + 0.46, d - 0.46]:
		r.word("PICNIC SHELTER", "oswald", 0.30, Vector3(0, y - 0.02 + 0.32, z - 0.10 if z < 0.0 else z + 0.10), 180 if z < 0.0 else 0, Color(0.62, 0.56, 0.42), -1.0, 0.02)


static func _grill(r: PlaceMesh) -> void:
	r.vary(P.RUST, 0.1)
	r.pipe(Vector3(0, -0.1, 0), Vector3(0, 0.78, 0), 0.04, "rust", 8)
	for q: Array in [[-0.28, 0.78, -0.2, 0.28, 0.80, 0.2], [-0.28, 0.80, 0.18, 0.28, 1.02, 0.2], [-0.28, 0.80, -0.2, -0.26, 1.02, 0.2], [0.26, 0.80, -0.2, 0.28, 1.02, 0.2]]:
		r.box(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), "iron")
	for i in 7:
		r.pipe(Vector3(-0.27 + i * 0.09, 0.96, -0.24), Vector3(-0.27 + i * 0.09, 0.96, 0.18), 0.006, "iron", 4)
	r.solid(Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.4))


static func _barrel(r: PlaceMesh, o: Dictionary) -> void:  # park rubbish barrel
	if bool(o.get("tipped", false)):
		r.push(Vector3(0, 0.3, 0), 0, 88)
	else:
		r.push(Vector3.ZERO)
	r.vary(GREEN * 1.2, 0.1)
	r.turned(Vector3.ZERO, [[0.27, 0.0], [0.28, 0.02], [0.28, 0.28], [0.292, 0.30], [0.28, 0.32], [0.28, 0.58], [0.292, 0.60], [0.28, 0.62], [0.285, 0.86], [0.26, 0.86], [0.25, 0.30], [0.0, 0.3]], "paint", 16)
	r.pop()
	r.solid_round(Vector3.ZERO, 0.3, 0.86)
	if not bool(o.get("tipped", false)):
		Street.bag(r, Vector3(0, 0.62, 0), 0.30)


# The sign at the drive: stone foot, timber frame, the park's name, and what somebody painted under it.
static func _park_sign(r: PlaceMesh, o: Dictionary) -> void:
	r.vary(Color(0.56, 0.48, 0.38), 0.05)
	r.box(Vector3(-2.5, -0.4, -0.38), Vector3(2.5, 0.62, 0.38), "ledgestone")
	r.vary(Color(0.60, 0.58, 0.52), 0.05)
	r.box(Vector3(-2.58, 0.62, -0.45), Vector3(2.58, 0.72, 0.45), "stone")
	for x: float in [-2.2, 2.2]:
		P.beam(r, Vector3(x, 0.7, 0), Vector3(x, 2.55, 0), 0.24, 0.24, Color(0.42, 0.32, 0.23))
		r.vary(Color(0.42, 0.32, 0.23), 0.05)
		r.soft(Vector3(x, 1.55, 0), Vector3(0.24, 1.9, 0.24), 0.02, "plank")
	r.vary(Color(0.16, 0.25, 0.19), 0.04)
	r.box(Vector3(-2.08, 0.92, -0.07), Vector3(2.08, 2.32, 0.07), "wood")
	for y: float in [0.86, 2.36]:
		P.beam(r, Vector3(-2.1, y, 0), Vector3(2.1, y, 0), 0.10, 0.18, Color(0.42, 0.32, 0.23))
	r.fit = 3.8
	for s: float in [0.0, 180.0]:
		var z := 0.074 if s == 0.0 else -0.074
		r.word("WEST LINCOLNWAY PARK", "oswald", 0.40, Vector3(0, 1.82, z), s, Color(0.80, 0.74, 0.58), -1.0, 0.03)
		r.word("City of Kearney  Park & Recreation", "roboto_condensed", 0.16, Vector3(0, 1.32, z), s, Color(0.74, 0.70, 0.58), -1.0, 0.02)
		P.sheet(r, "arrow", Vector3(0.1 if s == 0.0 else -0.1, 1.10, z * 1.35), Vector3(0, 0, signf(z)), 2.0, 0.0)
	r.fit = 0.0
	r.solid(Vector3(0, 1.2, 0), Vector3(5.0, 2.6, 0.7))
	P.weeds(r, Vector3(0, 0, 0), Vector2(3.0, 0.9), 60, Vector2(0.2, 0.7))


# Two posts and a board with a picture (name) on it, w wide; roof = a little gable.
static func _print_board(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w)
	var q := P.rect_of(str(o.name))
	var h := w / float(q[4])
	var y0 := float(o.get("y", 0.75))
	for x: float in [-w * 0.5 - 0.09, w * 0.5 + 0.09]:
		P.beam(r, Vector3(x, -0.3, 0), Vector3(x, y0 + h + 0.18, 0), 0.11, 0.11)
		r.vary(P.TIMBER, 0.1)
		r.soft(Vector3(x, (y0 + h) * 0.5, 0), Vector3(0.11, y0 + h + 0.4, 0.11), 0.01, "plank")
	r.vary(Color(0.34, 0.30, 0.24), 0.05)
	r.box(Vector3(-w * 0.5 - 0.05, y0 - 0.05, -0.02), Vector3(w * 0.5 + 0.05, y0 + h + 0.05, 0.03), "wood")
	P.sheet(r, str(o.name), Vector3(0, y0 + h * 0.5, -0.026), Vector3(0, 0, -1), w)
	r.solid(Vector3(0, (y0 + h) * 0.5, 0), Vector3(w + 0.3, y0 + h, 0.14))
	if bool(o.get("roof", false)):
		for e: float in [-1.0, 1.0]:
			r.push(Vector3(0, y0 + h + 0.34, e * 0.20), 0, e * 32)
			r.vary(Color(0.40, 0.34, 0.27), 0.05)
			r.box(Vector3(-w * 0.5 - 0.3, -0.02, -0.26), Vector3(w * 0.5 + 0.3, 0.02, 0.26), "shingle")
			r.pop()


static func _trail_post(r: PlaceMesh, o: Dictionary) -> void:
	r.vary(Color(0.42, 0.33, 0.24), 0.08)
	r.soft(Vector3(0, 0.75, 0), Vector3(0.16, 1.9, 0.16), 0.02, "plank", 0, 0, float(o.get("lean", 3.0)))
	r.vary(Color(0.16, 0.27, 0.22), 0.05)
	r.box(Vector3(-0.42, 1.02, -0.10), Vector3(0.42, 1.42, -0.085), "alum")
	r.fit = 0.78
	r.word(str(o.get("text", "EAGLE LOOP TRAIL")), "oswald", 0.12, Vector3(0, 1.29, -0.102), 180, Color(0.75, 0.72, 0.62), -1.0, 0.006)
	r.word(str(o.get("two", "LINCOLNWAY  0.0 MI")), "oswald", 0.085, Vector3(0, 1.12, -0.102), 180, Color(0.75, 0.72, 0.62), -1.0, 0.006)
	r.fit = 0.0
	r.solid(Vector3(0, 0.8, 0), Vector3(0.18, 1.6, 0.18))


# --- playground --------------------------------------------------------------------------------------------------------

static func _swings(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 4))
	var w := n * 1.3 + 0.8
	var blue := Color(0.16, 0.30, 0.42)
	for x: float in [-w * 0.5, 0.0, w * 0.5]:
		for e: float in [-1.0, 1.0]:
			r.vary(blue, 0.08)
			r.pipe(Vector3(x, -0.1, e * 1.25), Vector3(x, 2.6, 0), 0.045, "paint", 8)
			r.solid(Vector3(x, 0.5, e * 1.0), Vector3(0.12, 1.0, 0.12))
	r.vary(blue, 0.08)
	r.pipe(Vector3(-w * 0.5 - 0.15, 2.6, 0), Vector3(w * 0.5 + 0.15, 2.6, 0), 0.05, "paint", 8, true)
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		var kind := i % 4  # hangs, thrown over the bar, one chain broken, hangs
		var y := 0.52
		r.tint(0.36, 0.30, 0.26)
		if kind == 1:
			for e: float in [-0.24, 0.24]:
				r.ring(Vector3(x + e, 2.6, 0), 0.075, 0.012, "iron", 12, Basis(Vector3.BACK, PI * 0.5))
				r.pipe(Vector3(x + e, 2.55, 0.06), Vector3(x + e, 1.5, 0.06), 0.008, "iron", 4)
			y = 1.5
		else:
			for e: float in [-0.24, 0.24]:
				if kind == 2 and e > 0.0:
					r.pipe(Vector3(x + e, 2.6, 0), Vector3(x + e, 1.7, 0.02), 0.008, "iron", 4)
					continue
				r.pipe(Vector3(x + e, 2.6, 0), Vector3(x + (e if kind != 2 else -0.24), y, 0), 0.008, "iron", 4)
		r.push(Vector3(x if kind != 2 else x - 0.24, y if kind != 2 else 0.30, 0.0), 0, 0, 0.0 if kind != 2 else 82.0)
		r.vary(Color(0.22, 0.21, 0.20), 0.1)
		r.soft(Vector3.ZERO, Vector3(0.50, 0.035, 0.16), 0.012, "rubber")
		r.pop()


# Two decks with roofs, a slide, a bridge of planks, a climbing wall, a fireman's pole. About 7 x 5 m.
static func _play_tower(r: PlaceMesh) -> void:
	var post := Color(0.42, 0.20, 0.12)
	var pan := Color(0.50, 0.41, 0.17)
	for q: Array in [[-2.3, 0.0, 1.35, 3.1], [2.1, 0.3, 1.75, 3.5]]:
		r.push(Vector3(q[0], 0, q[1]))
		var y := float(q[2])
		var h := float(q[3])
		for e: Vector2 in [Vector2(-0.75, -0.75), Vector2(0.75, -0.75), Vector2(0.75, 0.75), Vector2(-0.75, 0.75)]:
			r.vary(post, 0.07)
			r.box(Vector3(e.x - 0.055, -0.2, e.y - 0.055), Vector3(e.x + 0.055, h, e.y + 0.055), "paint")
			r.solid(Vector3(e.x, h * 0.5, e.y), Vector3(0.12, h, 0.12))
		for i in 6:
			P.beam(r, Vector3(-0.8, y, -0.62 + i * 0.25), Vector3(0.8, y, -0.62 + i * 0.25), 0.05, 0.23)
		r.solid(Vector3(0, y, 0), Vector3(1.6, 0.08, 1.6))
		r.vary(pan, 0.06)
		r.box(Vector3(-0.72, y + 0.12, 0.70), Vector3(0.72, y + 0.86, 0.73), "plastic")
		for e: float in [-1.0, 1.0]:  # roof
			r.vary(Color(0.17, 0.29, 0.25), 0.06)
			r.push(Vector3(0, h + 0.42, 0), 0, 0)
			r.face([Vector3(-1.0, -0.5, e * 1.05), Vector3(1.0, -0.5, e * 1.05), Vector3(0.9, 0.12, 0), Vector3(-0.9, 0.12, 0)] if e > 0.0 else [Vector3(1.0, -0.5, e * 1.05), Vector3(-1.0, -0.5, e * 1.05), Vector3(-0.9, 0.12, 0), Vector3(0.9, 0.12, 0)], "plastic", true)
			r.pop()
		r.pop()
	# bridge
	for i in 9:
		var t := (i + 0.5) / 9.0
		if i == 5:
			continue
		r.vary(P.TIMBER, 0.14)
		r.soft(Vector3(lerpf(-1.5, 1.3, t), lerpf(1.35, 1.75, t) - 0.28 * sin(PI * t), 0.15), Vector3(0.26, 0.04, 0.9), 0.008, "plank")
	for z: float in [-0.32, 0.62]:
		r.tint(0.34, 0.28, 0.24)
		r.tube(r.swag(Vector3(-1.5, 2.1, z), Vector3(1.3, 2.5, z), 0.22, 8), 0.012, "iron", 4)
		r.tube(r.swag(Vector3(-1.5, 1.35, z), Vector3(1.3, 1.75, z), 0.28, 8), 0.014, "iron", 4)
	# slide to -z from the high deck
	r.push(Vector3(2.1, 1.75, -0.50), 0)
	var line := [Vector2(0.0, 0.0), Vector2(0.4, -0.1), Vector2(2.4, -1.35), Vector2(2.9, -1.48), Vector2(3.3, -1.50)]
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		for q: Array in [[-0.28, 0.0, 0.28, 0.0], [-0.33, 0.22, -0.28, 0.0], [0.28, 0.0, 0.33, 0.22]]:
			r.vary(Color(0.55, 0.23, 0.13), 0.04)
			r.face([Vector3(q[0], a.y + float(q[1]), -a.x), Vector3(q[2], a.y + float(q[3]), -a.x), Vector3(q[2], b.y + float(q[3]), -b.x), Vector3(q[0], b.y + float(q[1]), -b.x)], "plastic", true)
	r.pop()
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, 0.56), Vector3(2.1, 0.92, -2.0)), Vector3(0.6, 0.08, 3.1), "", true)
	# climbing wall and steps
	r.vary(pan, 0.05)
	r.bx(Vector3(-3.30, 0.72, 0), Vector3(0.05, 1.62, 1.3), "plastic", 0, 0, -10)
	for i in 9:
		r.vary([Color(0.5, 0.2, 0.12), Color(0.2, 0.3, 0.36), Color(0.2, 0.34, 0.2)][i % 3], 0.1)
		r.soft(Vector3(-3.44 + 0.028 * (i / 3) * 3.2, 0.32 + (i / 3) * 0.45, -0.4 + (i % 3) * 0.4), Vector3(0.10, 0.09, 0.14), 0.02, "plastic")
	for i in 4:
		P.beam(r, Vector3(-2.75, 0.30 + i * 0.34, -1.75 + i * 0.26), Vector3(-1.85, 0.30 + i * 0.34, -1.75 + i * 0.26), 0.05, 0.24)
		r.solid(Vector3(-2.3, (0.30 + i * 0.34) * 0.5, -1.75 + i * 0.26), Vector3(0.9, 0.30 + i * 0.34, 0.27))


static func _play_dome(r: PlaceMesh) -> void:  # climbing dome, 3 m across
	var ringp := []
	for lv in 4:
		var a := lv * 0.44
		var pts := []
		for i in 8:
			var t := TAU * (i + 0.5 * (lv % 2)) / 8.0
			pts.append(Vector3(cos(t) * cos(a) * 1.6, sin(a) * 1.6, sin(t) * cos(a) * 1.6))
		ringp.append(pts)
	for lv in 4:
		for i in 8:
			r.vary([Color(0.48, 0.18, 0.12), Color(0.48, 0.40, 0.16), Color(0.17, 0.29, 0.38), Color(0.48, 0.18, 0.12)][lv], 0.08)
			if not (lv == 0):
				r.pipe(ringp[lv][i], ringp[lv][(i + 1) % 8], 0.022, "paint", 6)
			if lv < 3:
				r.pipe(ringp[lv][i], ringp[lv + 1][i], 0.022, "paint", 6)
				r.pipe(ringp[lv][i], ringp[lv + 1][(i + (7 if lv % 2 == 0 else 1)) % 8], 0.022, "paint", 6)
	r.solid(Vector3(0, 0.55, 0), Vector3(2.6, 1.1, 2.6))
	r.solid(Vector3(0, 1.2, 0), Vector3(1.6, 0.5, 1.6))


static func _roundabout(r: PlaceMesh) -> void:
	r.push(Vector3.ZERO, 20, 0, 5)
	r.vary(Color(0.47, 0.44, 0.38), 0.05)
	r.turned(Vector3(0, 0.26, 0), [[0.0, 0.0], [1.15, 0.0], [1.2, 0.02], [1.2, 0.05], [1.15, 0.06], [0.0, 0.06]], "alum", 24)
	for i in 6:
		var t := TAU * i / 6.0
		var d := Vector3(cos(t), 0, sin(t))
		r.vary([Color(0.48, 0.18, 0.12), Color(0.48, 0.40, 0.16), Color(0.17, 0.29, 0.38)][i % 3], 0.08)
		r.tube(PackedVector3Array([d * 1.08 + Vector3.UP * 0.3, d * 1.08 + Vector3.UP * 1.0, d * 0.8 + Vector3.UP * 1.12, Vector3.UP * 1.0]), 0.02, "paint", 6)
	r.pop()
	r.solid(Vector3(0, 0.3, 0), Vector3(2.1, 0.5, 2.1))


static func _spring_horse(r: PlaceMesh, o: Dictionary) -> void:
	r.push(Vector3.ZERO, 0, float(o.get("tilt", 0.0)))
	r.tint(0.28, 0.24, 0.21)
	var pts := PackedVector3Array()
	for i in 41:
		var t := i * 0.7
		pts.append(Vector3(cos(t) * 0.09, i * 0.011, sin(t) * 0.09))
	r.tube(pts, 0.014, "iron", 5)
	r.vary(Color(o.color[0], o.color[1], o.color[2]), 0.05)
	r.soft(Vector3(0, 0.62, 0.05), Vector3(0.06, 0.34, 0.72), 0.02, "plastic")
	r.soft(Vector3(0, 0.86, -0.30), Vector3(0.06, 0.34, 0.26), 0.02, "plastic", 0, 18)
	r.soft(Vector3(0, 0.80, 0.10), Vector3(0.24, 0.05, 0.30), 0.015, "plastic")
	r.pipe(Vector3(-0.2, 0.92, -0.22), Vector3(0.2, 0.92, -0.22), 0.014, "iron", 6)
	r.pop()
	r.solid(Vector3(0, 0.4, 0), Vector3(0.3, 0.8, 0.7))


# Timbers round a bed of wood chips, rect [x0, z0, x1, z1].
static func _play_edge(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	for e: Array in [[q[0], q[1], q[2], q[1]], [q[0], q[3], q[2], q[3]], [q[0], q[1], q[0], q[3]], [q[2], q[1], q[2], q[3]]]:
		var a := Vector3(e[0], 0.05, e[1])
		var b := Vector3(e[2], 0.05, e[3])
		var n := maxi(1, roundi(a.distance_to(b) / 2.4))
		for i in n:
			P.beam(r, a.lerp(b, (i + 0.02) / n), a.lerp(b, (i + 0.98) / n), 0.20, 0.18, Color(0.42, 0.34, 0.25))


# --- the team that is still waiting for the second half -------------------------------------------------------------------

static func _team_camp(r: PlaceMesh, o: Dictionary) -> void:
	var c := Color(o.color[0], o.color[1], o.color[2])
	for q: Array in [[-3.2, 0.4, 24.0], [0.6, 2.4, -8.0], [3.9, 0.2, -38.0]]:
		Camp._tent(r, Vector3(q[0], 0, q[1]), q[2], c * r.rng.randf_range(0.8, 1.1))
	for i in 7:  # stones round the fire
		var t := TAU * i / 7.0
		r.vary(Color(0.40, 0.38, 0.35), 0.15)
		r.soft(Vector3(cos(t) * 0.52, 0.07, -2.0 + sin(t) * 0.52), Vector3(0.24, 0.18, 0.2), 0.05, "stone", r.rng.randf() * 360)
	for i in 3:
		P.beam(r, Vector3(-0.4 + i * 0.1, 0.10 + i * 0.05, -2.2 + i * 0.15), Vector3(0.4 - i * 0.12, 0.16, -1.8), 0.09, 0.09, Color(0.10, 0.08, 0.07))
	Seat.crate(r, Vector3(-1.4, 0, -2.4), Vector3(0.5, 0.36, 0.4), 30, Color(0.8, 0.62, 0.45), true, true)
	Seat.chair(r, Vector3(1.3, 0, -2.6), 40, "bent", Color(0.42, 0.36, 0.30))
	Seat.chair(r, Vector3(0.2, 0, -3.2), 175, "bent", Color(0.42, 0.36, 0.30), true)
	# shirts on a line
	for x: float in [-4.6, 4.8]:
		P.beam(r, Vector3(x, 0, -4.2), Vector3(x + 0.02, 1.9, -4.2), 0.08, 0.08)
	r.tint(0.5, 0.47, 0.4)
	r.tube(r.swag(Vector3(-4.6, 1.85, -4.2), Vector3(4.8, 1.85, -4.2), 0.22, 10), 0.006, "cloth", 3)
	for i in 6:
		var x := -3.6 + i * 1.4
		var y := 1.85 - 0.22 * 4.0 * ((x + 4.6) / 9.4) * (1.0 - (x + 4.6) / 9.4)
		r.vary(c, 0.08)
		for s: float in [1.0, -1.0]:
			var z := -4.2 + s * 0.006
			var q := [Vector3(x - 0.26, y - 0.72, z + 0.03), Vector3(x + 0.26, y - 0.70, z + 0.05), Vector3(x + 0.27, y, z), Vector3(x - 0.27, y, z)]
			r.quad(q[0] if s > 0.0 else q[1], q[1] if s > 0.0 else q[0], q[2] if s > 0.0 else q[3], q[3] if s > 0.0 else q[2], "cloth")
			for e: float in [-1.0, 1.0]:
				var a := [Vector3(x + e * 0.24, y - 0.24, z), Vector3(x + e * 0.44, y - 0.30, z + 0.02), Vector3(x + e * 0.42, y - 0.06, z), Vector3(x + e * 0.24, y, z)]
				if e * s < 0.0:
					a = [a[1], a[0], a[3], a[2]]
				r.quad(a[0], a[1], a[2], a[3], "cloth")
		r.word(str([4, 7, 9, 11, 1, 23][i]), "bebas", 0.30, Vector3(x, y - 0.36, -4.155), 0, Color(0.74, 0.70, 0.60), -1.0, 0.004)
	r.solid(Vector3(0, 0.1, -2.0), Vector3(1.1, 0.25, 1.1))
	F.mess(r, Vector3(0.4, 0, -1.0), 2.4, 22)


static func _dirt_bank(r: PlaceMesh, o: Dictionary) -> void:  # a furrow's thrown-up edge along +x, l long
	var l := float(o.l)
	var h := float(o.get("h", 0.5))
	var n := roundi(l / 0.55)
	var s := r.st("soil")
	var nz := FastNoiseLite.new()
	nz.seed = int(o.get("seed", 1))
	nz.frequency = 0.9
	var pt := []
	for i in n + 1:
		var u := float(i) / n
		var k := pow(sin(PI * clampf(u, 0.02, 0.98)), 0.5) * (0.75 + 0.6 * nz.get_noise_1d(i * 1.3))
		var row := []
		for v: Vector2 in [Vector2(-0.9, -0.12), Vector2(-0.45, 0.45), Vector2(-0.05, 1.0), Vector2(0.28, 0.8), Vector2(0.75, 0.25), Vector2(1.15, -0.12)]:
			row.append(Vector3(l * u + nz.get_noise_2d(i * 3.0, v.x * 5.0) * 0.12, h * k * v.y + nz.get_noise_2d(i * 2.0, v.x * 9.0) * (0.10 if v.y > 0.0 else 0.0), v.x * h * 1.5 * (0.6 + 0.5 * k)))
		pt.append(row)
	for i in n:
		for j in 5:
			var a: Vector3 = pt[i][j]
			var b: Vector3 = pt[i + 1][j]
			var c: Vector3 = pt[i + 1][j + 1]
			var d: Vector3 = pt[i][j + 1]
			var m := (c - a).cross(b - a) + (d - a).cross(c - a)
			m = m.normalized() if m.y > 0.0 else -m.normalized()
			r.vary(Color(0.29, 0.225, 0.155), 0.10)
			for q: Vector3 in [a, b, c, a, c, d]:
				r.vert(s, q, m, Vector2(q.x, q.z + q.y))
			r.tris += 2
	r.plain()


static func _weed_line(r: PlaceMesh, o: Dictionary) -> void:
	P.weeds(r, Vector3.ZERO, Vector2(float(o.w) * 0.5, float(o.get("d", 0.4)) * 0.5), int(o.n), Vector2(0.2, float(o.get("h", 0.7))))


static func _kerb(r: PlaceMesh, o: Dictionary) -> void:  # rects of kerb stones
	for q: Array in o.rects:
		var along := float(q[2]) - float(q[0]) > float(q[3]) - float(q[1])
		var n := maxi(1, roundi(maxf(float(q[2]) - float(q[0]), float(q[3]) - float(q[1])) / 1.8))
		for i in n:
			var a := Vector3(lerpf(q[0], q[2], float(i) / n) if along else float(q[0]), -0.2, float(q[1]) if along else lerpf(q[1], q[3], float(i) / n))
			var b := Vector3(lerpf(q[0], q[2], float(i + 1) / n) - 0.012 if along else float(q[2]), 0.14 + r.rng.randf_range(-0.015, 0.012), float(q[3]) if along else lerpf(q[1], q[3], float(i + 1) / n) - 0.012)
			r.vary(Color(0.56, 0.54, 0.49), 0.08)
			r.box(a, b, "concrete", false)
		r.solid(Vector3((float(q[0]) + float(q[2])) * 0.5, 0.0, (float(q[1]) + float(q[3])) * 0.5), Vector3(float(q[2]) - float(q[0]), 0.28, float(q[3]) - float(q[1])))


# --- the lot downtown ---------------------------------------------------------------------------------------------------------

# Asphalt that nobody has looked after for twenty years: slabs that sank and broke, seams full of weeds, tar snakes, pot holes with rain water, half the paint gone, and
# the ghost of the futsal cage: a paler rectangle with rust stains where its posts stood. rect [x0, z0, x1, z1], stalls as in street.gd.
static func _old_lot(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect
	var y := Street.LOT_Y
	var nx := roundi((float(q[2]) - float(q[0])) / 6.0)
	var nz := roundi((float(q[3]) - float(q[1])) / 5.4)
	var nz1 := FastNoiseLite.new()
	nz1.seed = 21
	nz1.frequency = 0.06
	var s := r.st("asphalt")
	var step := 0.9
	var mx := roundi((float(q[2]) - float(q[0])) / step)
	var mz := roundi((float(q[3]) - float(q[1])) / step)
	var shade := func(p: Vector3) -> Color:
		var v := 0.27 + 0.10 * nz1.get_noise_2d(p.x, p.z) + 0.05 * nz1.get_noise_2d(p.x * 6.0, p.z * 6.0)
		if absf(p.x) < 21.8 and absf(p.z) < 13.8:  # the deck of the cage kept the sun off: darker, with a pale edge
			v -= 0.045
			if absf(p.x) > 20.6 or absf(p.z) > 12.6:
				v += 0.11
		return Color(v, v * 0.98, v * 0.93)
	for i in mx:
		for j in mz:
			var a := Vector3(lerpf(q[0], q[2], float(i) / mx), y, lerpf(q[1], q[3], float(j) / mz))
			var b := Vector3(lerpf(q[0], q[2], float(i + 1) / mx), y, lerpf(q[1], q[3], float(j + 1) / mz))
			for e: Vector3 in [a, Vector3(b.x, y, a.z), b, a, b, Vector3(a.x, y, b.z)]:
				r.col = shade.call(e)
				r.vert(s, e, Vector3.UP, Vector2(e.x, e.z))
			r.tris += 2
	r.plain()
	r.k.block(Vector3(q[0], -0.4, q[1]), Vector3(q[2], y, q[3]), "")
	r.tint(0.30, 0.29, 0.27)
	for e: Array in [[q[0], q[1], q[2], float(q[1]) + 0.05], [q[0], float(q[3]) - 0.05, q[2], q[3]], [q[0], q[1], float(q[0]) + 0.05, q[3]], [float(q[2]) - 0.05, q[1], q[2], q[3]]]:
		r.box(Vector3(e[0], -0.3, e[1]), Vector3(e[2], y - 0.001, e[3]), "asphalt", false)
	# broken seams with weeds, slabs' edges
	for i in range(1, nx):
		_crack(r, Vector3(lerpf(q[0], q[2], float(i) / nx), y, q[1]), Vector3(lerpf(q[0], q[2], float(i) / nx) + r.rng.randf_range(-1.5, 1.5), y, q[3]))
	for j in range(1, nz):
		_crack(r, Vector3(q[0], y, lerpf(q[1], q[3], float(j) / nz)), Vector3(q[2], y, lerpf(q[1], q[3], float(j) / nz) + r.rng.randf_range(-1.5, 1.5)))
	for i in 26:
		var w := r.rng.randf_range(1.8, 3.6)
		r.mark(Vector3(r.rng.randf_range(float(q[0]) + 2.0, float(q[2]) - 2.0), y + 0.003, r.rng.randf_range(float(q[1]) + 2.0, float(q[3]) - 2.0)), Vector3.UP, w, w, [6, 14, 6, 5, 6][i % 5], r.rng.randf() * 360)
	for h: Array in [[-10.6, 0.9, 2.2], [7.2, 2.8, 1.7], [17.0, -3.4, 2.6], [-17.8, 4.6, 1.5]]:  # pot holes: gravel, water in two
		r.tint(0.17, 0.155, 0.135)
		_puddle(r, Vector3(h[0], y + 0.004, h[1]), float(h[2]) * 0.62, "gravelly")
		if int(float(h[2]) * 10.0) % 2 == 0:
			r.plain()
			_puddle(r, Vector3(h[0], y + 0.007, h[1]), float(h[2]) * 0.44, "glass_wet")
		for i in 7:
			var t := TAU * i / 7.0 + r.rng.randf()
			r.vary(Color(0.24, 0.235, 0.22), 0.15)
			r.bx(Vector3(float(h[0]) + cos(t) * float(h[2]) * 0.6, y + 0.02, float(h[1]) + sin(t) * float(h[2]) * 0.6), Vector3(0.34, 0.05, 0.24), "asphalt", r.rng.randf() * 360, r.rng.randf_range(-12, 12), r.rng.randf_range(-12, 12))
	# stalls: what is left of the paint
	for l: Array in o.get("stalls", []):
		r.push(Vector3(l[0], y + 0.003, l[1]), float(l[2]))
		for i in int(l[3]) + 1:
			if r.rng.randf() < 0.2:
				continue
			P.strip(r, Vector3(i * 2.7, 0, 0.1 + r.rng.randf() * 0.8), Vector3(i * 2.7, 0, r.rng.randf_range(3.6, 5.0)), 0.15)
			if i < int(l[3]) and r.rng.randf() < 0.5:
				r.vary(Color(0.52, 0.50, 0.45), 0.1)
				r.soft(Vector3(i * 2.7 + 1.35, 0.06, 0.42), Vector3(1.75, 0.13, 0.16), 0.03, "concrete", r.rng.randf_range(-16, 16))
		r.pop()
	# rust where the posts stood, four sawn-off stumps, a strip of green nobody could get off the ground
	for e: float in [-1.0, 1.0]:
		for i in 15:
			r.mark(Vector3(-20.0 + i * 2.86, y + 0.004, e * 12.1), Vector3.UP, 0.5, 0.5, 0, r.rng.randf() * 360)
	for e: Vector2 in [Vector2(-20.1, -12.1), Vector2(20.1, -12.1), Vector2(20.1, 12.1), Vector2(-20.1, 12.1)]:
		r.vary(P.RUST, 0.1)
		r.turned(Vector3(e.x, y, e.y), [[0.05, -0.02], [0.05, 0.05], [0.042, 0.052], [0.040, 0.0]], "rust", 10)
	for t: Array in [[-6.5, 8.3, 5.2, 0.34, 4.0], [11.0, -7.2, 2.6, 0.5, -7.0]]:
		r.push(Vector3(t[0], y + 0.004, t[1]), t[4])
		r.vary(Color(0.23, 0.28, 0.15), 0.06)
		r.quad(Vector3(-float(t[2]) * 0.5, 0, float(t[3]) * 0.5), Vector3(float(t[2]) * 0.5, 0, float(t[3]) * 0.5 + 0.1), Vector3(float(t[2]) * 0.5, 0, -float(t[3]) * 0.5), Vector3(-float(t[2]) * 0.5, 0, -float(t[3]) * 0.5 - 0.06), "turf")
		r.pop()
	var edge := FastNoiseLite.new()  # a strip along the kerb, broken here and there; round the dumpster
	edge.seed = 11
	edge.frequency = 0.16
	for e: Array in [[Vector3(q[0], y, q[1]), Vector3(q[2], y, q[1])], [Vector3(q[0], y, q[3]), Vector3(q[2], y, q[3])], [Vector3(q[0], y, q[1]), Vector3(q[0], y, q[3])], [Vector3(q[2], y, q[1]), Vector3(q[2], y, q[3])]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var along := (b - a).normalized().abs()
		var n := roundi(a.distance_to(b) / 0.8)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			var g := edge.get_noise_2d(p.x, p.z)
			if g > -0.12:
				P.weeds(r, p, Vector2(0.45 * along.x + 0.10, 0.45 * along.z + 0.10), 5 + int(g * 14.0), Vector2(0.05, 0.22 + 0.5 * maxf(g, 0.0)))
	P.weeds(r, Vector3(21.8, y, -12.6), Vector2(2.2, 2.4), 26, Vector2(0.10, 0.45))
	for i in 4:
		P.sheet(r, "leaves", Vector3([-22.4, 23.6, 23.4, -20.0][i], y + 0.005, [-14.6, 13.2, -9.0, 13.8][i]), Vector3.UP, 2.4, i * 80.0)


static func _puddle(r: PlaceMesh, c: Vector3, rad: float, kind: String) -> void:
	var mat := "asphalt" if kind == "gravelly" else kind
	var s := r.st(mat)
	var n := 16
	var pts := []
	for i in n:
		var t := TAU * i / n
		pts.append(c + Vector3(cos(t), 0, sin(t)) * rad * (0.8 + 0.22 * sin(t * 3.0 + c.x) + 0.10 * sin(t * 7.0 + c.z)))
	for i in n:
		for p: Vector3 in [c, pts[i], pts[(i + 1) % n]]:
			r.vert(s, p, Vector3.UP, Vector2(p.x, p.z) * 1.7)
		r.tris += 1


# A seam that opened: a dark, wandering strip with weeds in it.
static func _crack(r: PlaceMesh, a: Vector3, b: Vector3) -> void:
	var n := roundi(a.distance_to(b) / 1.1)
	var s := r.st("soil")
	var side := (b - a).normalized().cross(Vector3.UP)
	var last := []
	var grown := FastNoiseLite.new()
	grown.seed = 5
	grown.frequency = 0.07
	for i in n + 1:
		var p := a.lerp(b, float(i) / n) + side * r.rng.randf_range(-0.16, 0.16) + Vector3.UP * 0.0025
		var w := r.rng.randf_range(0.008, 0.034) * (2.2 if r.rng.randf() < 0.10 else 1.0)
		var now := [p - side * w, p + side * w]
		if i > 0:
			r.tint(0.075, 0.068, 0.055)
			var v := [last[0], last[1], now[1], now[0]]
			for j: int in ([0, 1, 2, 0, 2, 3] if (last[1] - last[0]).cross(now[1] - last[0]).y < 0.0 else [0, 2, 1, 0, 3, 2]):
				r.vert(s, v[j], Vector3.UP, Vector2(v[j].x, v[j].z))
			r.tris += 2
			if grown.get_noise_2d(p.x, p.z) > r.rng.randf_range(-0.12, 0.30):  # thick in some corners, none elsewhere
				P.weeds(r, p, Vector2(0.05 + 0.55 * absf(side.z), 0.05 + 0.55 * absf(side.x)), r.rng.randi_range(5, 10), Vector2(0.04, 0.17) if r.rng.randf() < 0.72 else Vector2(0.10, 0.38))
		last = now
	r.plain()


static func _lot_sign(r: PlaceMesh) -> void:
	r.push(Vector3.ZERO, 0, 0, 4)
	for x: float in [-0.75, 0.75]:
		r.vary(GALV, 0.08)
		r.box(Vector3(x - 0.04, -0.2, -0.04), Vector3(x + 0.04, 2.7, 0.04), "alum")
	r.vary(Color(0.17, 0.26, 0.36), 0.05)
	r.box(Vector3(-0.95, 1.45, -0.06), Vector3(0.95, 2.65, -0.04), "alum")
	r.fit = 1.7
	r.word("PUBLIC PARKING", "oswald", 0.24, Vector3(0, 2.36, -0.062), 180, Color(0.74, 0.72, 0.65), -1.0, 0.008)
	r.word("2 HOURS", "oswald", 0.17, Vector3(0, 2.06, -0.062), 180, Color(0.74, 0.72, 0.65), -1.0, 0.008)
	r.fit = 0.0
	P.sheet(r, "full", Vector3(0, 1.72, -0.068), Vector3(0, 0, -1), 1.5, -3)
	r.mark(Vector3(0.5, 1.9, -0.07), Vector3(0, 0, -1), 0.6, 0.6, 4)
	r.pop()
	r.solid(Vector3(0, 1.3, 0), Vector3(1.8, 2.6, 0.15))
