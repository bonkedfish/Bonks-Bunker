# PlaceClubRooms - D-227 what stands inside the Kearney Country Club: club_trophies (glass case), club_portrait (a member in oil), club_hearth (stone chimney breast with a fire), club_cards (card table),
# club_wing (wing chair), club_lockers (wood, brass numbers), club_bench, club_sauna, club_showers, club_clubs (wall of golf clubs), club_putters, club_visors (shelf of caps and folded shirts),
# club_bags (golf bags in a row), club_barrels, club_wine, club_desk, club_council (the committee's long table), club_ballot (black and white balls), club_throne (made of irons), club_poster (four-poster bed),
# club_mezz (musicians' balcony), club_garland, club_ledger, club_mirror, club_packs (what the caddies carry), club_dance (scuffed parquet star). Front = -z, wall at +z, y 0 = floor.
# Depends on: PlaceMesh, club_yard.gd (clubs, bags, balls), club_front.gd (rail), dining.gd (chair), motel.gd (bed), bars/{fittings, seating}.gd.
extends RefCounted

const Yard := preload("res://tools/landmarks/places/club_yard.gd")
const Front := preload("res://tools/landmarks/places/club_front.gd")
const Dining := preload("res://tools/landmarks/places/dining.gd")
const Motel := preload("res://tools/landmarks/places/motel.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const MAH := [0.33, 0.20, 0.125]
const WHITE := [0.78, 0.76, 0.69]
const GOLD := [0.66, 0.50, 0.20]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"club_trophies": _trophies(r, o)
		"club_portrait": _portrait(r, o)
		"club_hearth": _hearth(r, o)
		"club_cards": _cards(r, o)
		"club_wing": _wing_chair(r, o)
		"club_lockers": _lockers(r, o)
		"club_bench": _bench(r, o)
		"club_sauna": _sauna(r, o)
		"club_showers": _showers(r, o)
		"club_clubs": _clubs(r, o)
		"club_putters": _putters(r)
		"club_visors": _visors(r, o)
		"club_bags": _bags(r, o)
		"club_barrels": _barrels(r, o)
		"club_wine": _wine(r, o)
		"club_desk": _desk(r, o)
		"club_council": _council(r, o)
		"club_ballot": _ballot(r, Vector3.ZERO)
		"club_throne": _throne(r)
		"club_poster": _poster(r, o)
		"club_mezz": _mezz(r, o)
		"club_rail_in": Front.rail(r, float(o.w), {"h": 0.96, "color": [0.80, 0.78, 0.70]})
		"club_garland": _garland(r, o)
		"club_ledger": _ledger(r, Vector3(0, float(o.get("y", 0.0)), 0))
		"club_mirror": _mirror(r, o)
		"club_packs": _packs(r, o)
		"club_dance": _dance(r, o)
		"club_tray": _tray_of_glasses(r, Vector3(0, float(o.get("y", 0.0)), 0))
		"club_coats": _coats(r, o)
		"club_shelf": _shelf(r, o)
		"club_word": _word(r, o)
		"club_round": _round(r, o)
		"club_bust": _bust(r)
		"club_tub": _tub(r)
		"club_pillar": _pillar(r, o)
		"club_tipped": _tipped(r, o)
		"club_piano": _piano(r)
		_: return false
	r.plain()
	return true


# --- silver and vanity -----------------------------------------------------------------------------------------------------
static func _cup(r: PlaceMesh, p: Vector3, h: float, c: Array) -> void:
	r.c3([0.10, 0.08, 0.07])
	r.soft(p + Vector3(0, h * 0.09, 0), Vector3(h * 0.42, h * 0.18, h * 0.42), 0.008, "wood")
	r.vary(Color(c[0], c[1], c[2]), 0.12)
	r.turned(p + Vector3(0, h * 0.18, 0), [[h * 0.15, 0.0], [h * 0.05, h * 0.06], [h * 0.04, h * 0.18], [h * 0.12, h * 0.26], [h * 0.20, h * 0.42], [h * 0.21, h * 0.66], [h * 0.23, h * 0.70], [h * 0.19, h * 0.69], [0.0, h * 0.5]], "chrome", 14)
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([p + Vector3(s * h * 0.20, h * 0.80, 0), p + Vector3(s * h * 0.34, h * 0.76, 0), p + Vector3(s * h * 0.32, h * 0.56, 0), p + Vector3(s * h * 0.15, h * 0.48, 0)]), h * 0.018, "chrome", 5)


static func _statuette(r: PlaceMesh, p: Vector3, h: float) -> void:  # a little man swinging
	r.c3([0.12, 0.09, 0.08])
	r.soft(p + Vector3(0, h * 0.12, 0), Vector3(h * 0.4, h * 0.24, h * 0.3), 0.006, "stone")
	r.c3(GOLD, 0.1)
	var q := p + Vector3(0, h * 0.24, 0); var k := h * 0.76
	for s: Array in [[Vector3(-0.10, 0, 0), Vector3(-0.03, 0.46, 0), 0.05], [Vector3(0.12, 0, 0), Vector3(0.02, 0.46, 0), 0.05], [Vector3(0, 0.44, 0), Vector3(0, 0.80, 0), 0.085], [Vector3(0.02, 0.76, 0), Vector3(0.20, 0.92, 0.02), 0.035], [Vector3(0.20, 0.92, 0.02), Vector3(-0.28, 1.05, 0.0), 0.012]]:
		r.pipe(q + (s[0] as Vector3) * k, q + (s[1] as Vector3) * k, float(s[2]) * k, "chrome", 6, true)
	r.turned(q + Vector3(0, 0.82, 0) * k, [[0.0, 0.0], [0.06 * k, 0.05 * k], [0.05 * k, 0.12 * k], [0.0, 0.15 * k]], "chrome", 8)


# Glass case w long, 2.05 high: three shelves of cups, one pane gone, a spot at the top (put a lamp there).
static func _trophies(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4)); var d := 0.46; var h := 2.1
	r.c3(MAH, 0.03)
	r.box(Vector3(-w * 0.5, 0, -d), Vector3(w * 0.5, 0.42, 0), "wood")
	r.box(Vector3(-w * 0.5, h - 0.14, -d), Vector3(w * 0.5, h, 0), "wood")
	r.soft(Vector3(0, h + 0.03, -d * 0.5), Vector3(w + 0.10, 0.07, d + 0.10), 0.02, "wood")
	r.box(Vector3(-w * 0.5, 0.42, -0.03), Vector3(w * 0.5, h - 0.14, 0), "wood")
	var n := maxi(1, roundi(w / 1.2))
	for i in n + 1:
		var x := -w * 0.5 + 0.03 + (w - 0.06) * i / n
		r.box(Vector3(x - 0.03, 0.42, -d), Vector3(x + 0.03, h - 0.14, -d + 0.05), "wood")
	r.c3([0.20, 0.27, 0.20])
	for y: float in [0.43, 0.96, 1.48]:
		if y > 0.5:
			r.plain()
			r.box(Vector3(-w * 0.5 + 0.03, y - 0.012, -d + 0.05), Vector3(w * 0.5 - 0.03, y, -0.03), "glass")
		var x := -w * 0.5 + 0.2
		while x < w * 0.5 - 0.12:
			var u := r.rng.randf()
			if u < 0.60:
				_cup(r, Vector3(x, y, -d * 0.5 + r.rng.randf_range(-0.06, 0.06)), r.rng.randf_range(0.22, 0.42), [[0.66, 0.65, 0.62], GOLD][r.rng.randi() % 2])
			elif u < 0.80:
				_statuette(r, Vector3(x, y, -d * 0.5), r.rng.randf_range(0.26, 0.40))
			elif u < 0.88:
				r.tint(0.6)
				r.soft(Vector3(x, y + 0.10, -d * 0.5), Vector3(0.2, 0.2, 0.2), 0.02, "plastic")
				Yard.ball(r, Vector3(x, y + 0.20, -d * 0.5))
			x += r.rng.randf_range(0.22, 0.36)
	r.plain()
	for i in n:
		var a := -w * 0.5 + 0.06 + (w - 0.06) * i / n; var b := -w * 0.5 + (w - 0.06) * (i + 1) / n
		if i == int(o.get("broken", -1)):
			continue
		r.quad(Vector3(b, 0.42, -d + 0.02), Vector3(a, 0.42, -d + 0.02), Vector3(a, h - 0.14, -d + 0.02), Vector3(b, h - 0.14, -d + 0.02), "glass")
	r.box(Vector3(-w * 0.45, h - 0.155, -d * 0.7), Vector3(w * 0.45, h - 0.145, -d * 0.6), "lamp")
	if o.has("text"):
		r.fit = w - 0.3
		r.word(str(o.text), "oswald", 0.085, Vector3(0, h - 0.07, -d - 0.004), 180.0, Color(0.70, 0.56, 0.28), -1.0, 0.006)
		r.fit = 0.0
	r.solid(Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, d))


# A member in oil, w wide, in a gilt frame, a brass plate below. cell = which of data/landmarks/club_prints.json, cut = somebody took a knife to it.
static func _portrait(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 0.8)); var h := w * 1.25; var y := float(o.get("y", 1.75)); var roll := float(o.get("roll", r.rng.randf_range(-1.5, 1.5)))
	r.push(Vector3(0, y, 0), 0, 0, roll)
	r.c3(GOLD, 0.06)
	var t := 0.07 + w * 0.05
	for q: Array in [[-w * 0.5 - t, h * 0.5, w * 0.5 + t, h * 0.5 + t], [-w * 0.5 - t, -h * 0.5 - t, w * 0.5 + t, -h * 0.5], [-w * 0.5 - t, -h * 0.5, -w * 0.5, h * 0.5], [w * 0.5, -h * 0.5, w * 0.5 + t, h * 0.5]]:
		r.soft(Vector3((q[0] + q[2]) * 0.5, (q[1] + q[3]) * 0.5, -0.04), Vector3(q[2] - q[0], q[3] - q[1], 0.075), 0.022, "chrome")
	r.tint(0.10)
	r.box(Vector3(-w * 0.5, -h * 0.5, -0.02), Vector3(w * 0.5, h * 0.5, -0.004), "wood")
	club_pic(r, str(o.get("print", "member_0")), Vector3(0, 0, -0.022), w, h)
	if o.has("text"):
		r.c3(GOLD)
		r.soft(Vector3(0, -h * 0.5 - t * 0.5, -0.082), Vector3(w * 0.62, 0.055, 0.008), 0.003, "chrome")
		r.fit = w * 0.56
		r.word(str(o.text), "oswald", 0.034, Vector3(0, -h * 0.5 - t * 0.5, -0.088), 180.0, Color(0.06, 0.05, 0.04), -1.0, 0.002)
		r.fit = 0.0
	r.pop()


static var _cells := {}


static func club_pic(r: PlaceMesh, name: String, c: Vector3, w: float, h: float) -> void:  # a picture of the club's own sheet, looking to -z
	if _cells.is_empty():
		_cells = DataLoader.load_json("res://data/landmarks/club_prints.json").prints
	var q: Array = _cells.get(name, [0, 0, 0.1, 0.1, 1.0])
	r.plain()
	r.quad(c + Vector3(w * 0.5, -h * 0.5, 0), c + Vector3(-w * 0.5, -h * 0.5, 0), c + Vector3(-w * 0.5, h * 0.5, 0), c + Vector3(w * 0.5, h * 0.5, 0), "club_prints", Rect2(q[0], q[1], q[2], q[3]))


# Chimney breast w wide to the ceiling, firebox with embers, a beam for a mantel, crossed clubs over it.
static func _hearth(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.8)); var top := float(o.get("top", 3.18)); var d := float(o.get("d", 0.55)); var fw := float(o.get("fire", 1.3)); var fh := 0.95
	var c: Array = o.get("color", [0.60, 0.55, 0.46])
	r.c3(c, 0.03)
	r.wface(["x", -d, -1.0], -w * 0.5, w * 0.5, 0.0, top, 0.0, "ledgestone", [[-fw * 0.5, fw * 0.5, 0.12, 0.12 + fh, "open"]])
	r.wface(["z", -w * 0.5, -1.0], -d, 0.0, 0.0, top, 0.0, "ledgestone")
	r.wface(["z", w * 0.5, 1.0], -d, 0.0, 0.0, top, 0.0, "ledgestone")
	r.tint(0.16, 0.12, 0.10)
	for f: Array in [[["x", -0.06, -1.0], -fw * 0.5, fw * 0.5], [["z", -fw * 0.5, 1.0], -d, -0.06], [["z", fw * 0.5, -1.0], -d, -0.06]]:
		r.wface(f[0], f[1], f[2], 0.12, 0.12 + fh, 0.0, "brick")
	r.level([-fw * 0.5, -d, fw * 0.5, -0.06], 0.12, "brick")
	r.level([-fw * 0.5, -d, fw * 0.5, -0.06], 0.12 + fh, "brick", [], true)
	r.c3([0.50, 0.47, 0.41])
	r.soft(Vector3(0, 0.06, -d - 0.22), Vector3(w + 0.2, 0.12, 0.62), 0.02, "stone")
	r.soft(Vector3(0, 0.12 + fh + 0.10, -d - 0.02), Vector3(fw + 0.44, 0.22, 0.14), 0.02, "stone")
	r.c3([0.34, 0.23, 0.15], 0.05)
	r.soft(Vector3(0, 1.48, -d - 0.12), Vector3(w * 0.94, 0.17, 0.36), 0.03, "plank")
	r.tint(0.10)
	for x: float in [-fw * 0.3, fw * 0.3]:
		r.pipe(Vector3(x, 0.14, -d + 0.02), Vector3(x, 0.42, -d - 0.02), 0.016, "iron", 6)
		r.pipe(Vector3(x, 0.20, -d + 0.02), Vector3(x, 0.20, -0.14), 0.014, "iron", 6)
	for i in 5:
		r.vary(Color(0.12, 0.08, 0.06), 0.3)
		var y := 0.24 + 0.10 * int(i / 3.0)
		r.pipe(Vector3(-fw * 0.36, y, -d * 0.35 - 0.11 * (i % 3)), Vector3(fw * 0.36, y + r.rng.randf_range(-0.03, 0.05), -d * 0.35 - 0.11 * (i % 3) + 0.04), 0.05, "plank", 7, true)
	if bool(o.get("lit", true)):
		r.plain()
		for i in 26:
			r.bx(Vector3(r.rng.randf_range(-fw * 0.34, fw * 0.34), 0.145 + r.rng.randf() * 0.05, r.rng.randf_range(-d + 0.08, -0.14)), Vector3(0.07, 0.03, 0.05), "lamp", r.rng.randf() * 90)
	if bool(o.get("clubs", true)):
		for s: float in [-1.0, 1.0]:
			Yard.club(r, Vector3(-s * 0.55, 1.75, -d - 0.03 - 0.015 * s), Vector3(s * 0.55, 2.62, -d - 0.03 - 0.015 * s), true)
	for i in 5:
		var x := -w * 0.38 + w * 0.76 * i / 4.0
		if i == 2:
			continue
		if i % 2 == 0:
			_cup(r, Vector3(x, 1.565, -d - 0.12), 0.28, [0.64, 0.62, 0.58])
		else:
			r.c3([0.66, 0.62, 0.50])
			r.turned(Vector3(x, 1.565, -d - 0.12), [[0.05, 0.0], [0.03, 0.02], [0.028, r.rng.randf_range(0.10, 0.22)], [0.0, 0.2]], "cloth", 8)
	r.solid(Vector3(0, top * 0.5, -d * 0.5), Vector3(w, top, d))
	r.solid(Vector3(0, 0.06, -d - 0.22), Vector3(w + 0.2, 0.12, 0.62))


# --- seats and tables ------------------------------------------------------------------------------------------------------
static func _wing_chair(r: PlaceMesh, o: Dictionary) -> void:  # sits facing -z
	var c: Array = o.get("color", [0.30, 0.12, 0.08])
	r.push(Vector3.ZERO, 0, 0, 0)
	r.c3(c, 0.05)
	r.soft(Vector3(0, 0.30, 0), Vector3(0.74, 0.24, 0.72), 0.05, "vinyl")
	r.soft(Vector3(0, 0.46, -0.03), Vector3(0.54, 0.15, 0.62), 0.05, "vinyl")
	r.push(Vector3(0, 0.80, 0.33), 0, 10)
	r.soft(Vector3.ZERO, Vector3(0.66, 0.92, 0.16), 0.07, "vinyl")
	r.tint(0.14, 0.05, 0.03)
	for i in 3:
		for j in 3:
			r.bx(Vector3(-0.17 + 0.17 * i + (0.085 if j == 1 else 0.0) - (0.085 if j == 1 and i == 2 else 0.0), 0.02 + 0.16 * j, -0.083), Vector3(0.022, 0.022, 0.012), "vinyl", 0, 0, 45)
	r.pop()
	r.c3(c, 0.05)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.35, 0.52, -0.02), Vector3(0.14, 0.30, 0.68), 0.06, "vinyl")
		r.soft(Vector3(s * 0.35, 0.92, 0.22), Vector3(0.10, 0.52, 0.28), 0.045, "vinyl", s * -8.0)
		r.c3([0.22, 0.13, 0.08])
		for z: float in [-0.30, 0.30]:
			r.turned(Vector3(s * 0.29, 0.0, z), [[0.018, 0.0], [0.034, 0.18]], "wood", 7)
		r.c3(c, 0.05)
	r.pop()
	r.solid(Vector3(0, 0.45, 0.05), Vector3(0.74, 0.9, 0.7))


static func _captain(r: PlaceMesh, c: Array) -> void:  # a low wooden armchair with a round back
	r.c3(MAH, 0.05)
	for q: Vector2 in [Vector2(-0.22, -0.2), Vector2(0.22, -0.2), Vector2(-0.2, 0.2), Vector2(0.2, 0.2)]:
		r.pipe(Vector3(q.x * 1.1, 0, q.y * 1.1), Vector3(q.x * 0.9, 0.43, q.y * 0.9), 0.02, "wood", 7)
	r.c3(c, 0.05)
	r.soft(Vector3(0, 0.46, 0), Vector3(0.50, 0.08, 0.48), 0.03, "vinyl")
	r.c3(MAH, 0.05)
	var pts := PackedVector3Array()
	for i in 9:
		var a := PI * i / 8.0
		pts.append(Vector3(-cos(a) * 0.29, 0.74 + 0.04 * sin(a), -0.10 + sin(a) * 0.36))
		if i % 2 == 0 or i == 3 or i == 5:
			r.pipe(Vector3(-cos(a) * 0.23, 0.46, -0.08 + sin(a) * 0.28), pts[i], 0.011, "wood", 5)
	r.tube(pts, 0.026, "wood", 7)


static func _cards(r: PlaceMesh, o: Dictionary) -> void:  # eight-sided table, green cloth, a hand nobody finished; n chairs
	var rad := float(o.get("rad", 0.66))
	r.c3(MAH, 0.03)
	r.turned(Vector3.ZERO, [[0.36, 0.0], [0.34, 0.05], [0.10, 0.10], [0.07, 0.40], [0.12, 0.66], [rad - 0.08, 0.70], [rad, 0.71], [rad + 0.02, 0.735], [rad, 0.77], [rad - 0.09, 0.77], [rad - 0.10, 0.76]], "wood", 8)
	r.c3([0.10, 0.27, 0.17], 0.03)
	r.turned(Vector3(0, 0.758, 0), [[rad - 0.09, 0.0], [0.0, 0.003]], "cloth", 8)
	r.solid(Vector3(0, 0.38, 0), Vector3(rad * 1.5, 0.76, rad * 1.5))
	for i in 4:
		var a := TAU * i / 4.0
		var p := Vector3(sin(a), 0, cos(a)) * (rad - 0.24) + Vector3.UP * 0.764
		for k in r.rng.randi_range(2, 5):
			r.tint(0.72, 0.70, 0.64)
			r.bx(p + Vector3(r.rng.randf_range(-0.07, 0.07), 0.0015 * k, r.rng.randf_range(-0.05, 0.05)), Vector3(0.063, 0.001, 0.088), "plastic", r.rng.randf() * 360)
		for k in 3:
			r.vary([Color(0.56, 0.10, 0.08), Color(0.12, 0.22, 0.42), Color(0.72, 0.68, 0.58), Color(0.08, 0.08, 0.08)][r.rng.randi() % 4], 0.1)
			var h := 0.004 * r.rng.randi_range(2, 12)
			r.turned(p.rotated(Vector3.UP, 0.35) + Vector3(0.05 * k, 0, 0.02 * (k % 2)), [[0.02, 0.0], [0.02, h], [0.0, h]], "plastic", 10)
	F.leftovers(r, Vector3(-0.35, 0, 0.2), Vector3(0.35, 0, 0.2), 0.765, 2)
	var n := int(o.get("n", 4))
	for i in n:
		var a := TAU * (i + 0.5) / n + r.rng.randf_range(-0.15, 0.15); var out := rad + r.rng.randf_range(0.18, 0.42)
		var fell := r.rng.randf() < 0.14
		r.push(Vector3(sin(a) * out, 0.24 if fell else 0.0, cos(a) * out), rad_to_deg(a) + r.rng.randf_range(-14, 14), 86.0 if fell else 0.0)
		_captain(r, o.get("color", [0.28, 0.11, 0.08]))
		r.pop()


static func _bench(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.8))
	r.c3(MAH, 0.03)
	for x: float in [-w * 0.42, w * 0.42]:
		r.soft(Vector3(x, 0.19, 0), Vector3(0.08, 0.38, 0.36), 0.015, "wood")
	r.box(Vector3(-w * 0.42, 0.12, -0.02), Vector3(w * 0.42, 0.18, 0.02), "wood")
	r.c3(o.get("color", [0.12, 0.24, 0.17]), 0.05)
	r.soft(Vector3(0, 0.42, 0), Vector3(w, 0.11, 0.42), 0.04, "vinyl")
	r.solid(Vector3(0, 0.24, 0), Vector3(w, 0.48, 0.4))


# --- lockers, sauna, showers -----------------------------------------------------------------------------------------------
static func _lockers(r: PlaceMesh, o: Dictionary) -> void:  # n doors 0.46 wide, 2.0 high, louvred wood; names = plates
	var n := int(o.get("n", 6)); var s := 0.46; var w := n * s; var d := 0.52; var c: Array = o.get("color", [0.42, 0.28, 0.17]); var names: Array = o.get("names", [])
	r.c3([c[0] * 0.72, c[1] * 0.72, c[2] * 0.72], 0.03)
	r.box(Vector3(-w * 0.5 - 0.03, 0, -d), Vector3(w * 0.5 + 0.03, 0.10, 0), "wood")
	r.box(Vector3(-w * 0.5 - 0.03, 2.0, -d - 0.02), Vector3(w * 0.5 + 0.03, 2.10, 0), "wood")
	r.box(Vector3(-w * 0.5, 0.1, -0.02), Vector3(w * 0.5, 2.0, 0), "wood")
	for i in n + 1:
		r.box(Vector3(-w * 0.5 + i * s - 0.012, 0.1, -d), Vector3(-w * 0.5 + i * s + 0.012, 2.0, 0), "wood")
	for i in n:
		var x := -w * 0.5 + i * s
		var open := r.rng.randf() < float(o.get("open", 0.25))
		r.push(Vector3(x + 0.014, 0, -d - 0.004), -r.rng.randf_range(50, 118) if open else 0.0)
		r.c3(c, 0.10)
		for q: Array in [[0.0, 0.06, 0.12, 1.98], [s - 0.088, s - 0.028, 0.12, 1.98], [0.0, s - 0.028, 0.12, 0.22], [0.0, s - 0.028, 1.86, 1.98], [0.0, s - 0.028, 1.30, 1.40]]:
			r.box(Vector3(q[0], q[2], -0.022), Vector3(q[1], q[3], 0.0), "wood")
		r.box(Vector3(0.05, 0.2, -0.010), Vector3(s - 0.07, 1.88, -0.004), "wood")
		for k in 11:
			r.push(Vector3((s - 0.03) * 0.5, 0.30 + k * 0.093, -0.012), 0, 30)
			r.box(Vector3(-s * 0.5 + 0.075, -0.005, -0.02), Vector3(s * 0.5 - 0.075, 0.005, 0.02), "wood", true)
			r.pop()
		r.c3(GOLD, 0.08)
		r.soft(Vector3((s - 0.03) * 0.5, 1.63, -0.014), Vector3(0.17, 0.09, 0.008), 0.003, "chrome")
		r.fit = 0.15
		r.word(str(names[i % names.size()]) if not names.is_empty() and i < names.size() else str(int(o.get("from", 1)) + i), "oswald", 0.052, Vector3((s - 0.03) * 0.5, 1.63, -0.020), 180.0, Color(0.06, 0.05, 0.04), -1.0, 0.002)
		r.fit = 0.0
		r.plain()
		r.turned(Vector3(s - 0.058, 1.12, -0.03), [[0.0, -0.012], [0.014, 0.0], [0.0, 0.014]], "chrome", 7)
		r.pop()
		if open:
			r.c3([0.10, 0.08, 0.06])
			r.box(Vector3(x + 0.014, 1.68, -d + 0.03), Vector3(x + s - 0.014, 1.70, -0.02), "wood")
			if r.rng.randf() < 0.7:
				r.vary([Color(0.60, 0.22, 0.18), Color(0.18, 0.30, 0.42), Color(0.66, 0.62, 0.50), Color(0.44, 0.50, 0.20)][r.rng.randi() % 4], 0.12)
				r.soft(Vector3(x + s * 0.5, 1.20, -0.24), Vector3(0.09, 0.72, 0.34), 0.04, "cloth", 0, 0, r.rng.randf_range(-4, 4))
			F.boot(r, Vector3(x + s * 0.4, 0.1, -0.26), 180)
			if r.rng.randf() < 0.35:
				Yard.club(r, Vector3(x + 0.1, 0.95, -0.1), Vector3(x + 0.12, 0.12, -0.16), true)
	r.solid(Vector3(0, 1.05, -d * 0.5), Vector3(w + 0.06, 2.1, d))


static func _sauna(r: PlaceMesh, o: Dictionary) -> void:  # two tiers of slats along the wall at +z, w long; the stove at the -x end with its stones and rail
	var w := float(o.get("w", 2.4))
	for t: Array in [[0.45, 1.1], [0.90, 0.55]]:
		var n := 5
		for i in n:
			r.vary(Color(0.62, 0.46, 0.30), 0.07)
			r.soft(Vector3(0, float(t[0]), -float(t[1]) + 0.05 + i * 0.105), Vector3(w, 0.03, 0.09), 0.008, "plank")
		r.c3([0.50, 0.36, 0.24], 0.05)
		for x: float in [-w * 0.46, 0.0, w * 0.46]:
			r.box(Vector3(x - 0.03, 0, -float(t[1])), Vector3(x + 0.03, float(t[0]) - 0.015, -float(t[1]) + 0.06), "plank")
		r.box(Vector3(-w * 0.5, float(t[0]) - 0.10, -float(t[1])), Vector3(w * 0.5, float(t[0]) - 0.016, -float(t[1]) + 0.03), "plank")
	r.solid(Vector3(0, 0.23, -0.82), Vector3(w, 0.46, 0.56))
	r.solid(Vector3(0, 0.46, -0.28), Vector3(w, 0.92, 0.56))
	r.push(Vector3(float(o.get("stove_x", -w * 0.5 + 0.3)), 0, float(o.get("stove_z", -2.6))))
	r.tint(0.10)
	r.soft(Vector3(0, 0.42, 0), Vector3(0.52, 0.72, 0.46), 0.02, "iron")
	r.pipe(Vector3(0, 0.75, 0.12), Vector3(0, 2.95, 0.12), 0.07, "iron", 9)
	r.plain()
	r.box(Vector3(-0.15, 0.30, -0.24), Vector3(0.15, 0.42, -0.232), "lamp")
	for i in 34:
		r.vary(Color(0.34, 0.32, 0.30), 0.2)
		F.blob(r, Vector3(r.rng.randf_range(-0.21, 0.21), 0.82 + r.rng.randf_range(0, 0.10), r.rng.randf_range(-0.18, 0.18)), Vector3(0.06, 0.05, 0.055), "stone")
	r.c3([0.55, 0.40, 0.26])
	for s: float in [-0.36, 0.36]:
		r.box(Vector3(s - 0.025, 0, -0.36), Vector3(s + 0.025, 0.85, -0.31), "plank")
	r.box(Vector3(-0.40, 0.80, -0.36), Vector3(0.40, 0.86, -0.31), "plank")
	r.solid(Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.7))
	r.c3([0.54, 0.38, 0.24], 0.05)
	r.turned(Vector3(0.62, 0, 0.1), [[0.0, 0.0], [0.13, 0.0], [0.16, 0.24], [0.14, 0.24], [0.12, 0.03], [0.0, 0.03]], "plank", 12)
	r.pop()


static func _showers(r: PlaceMesh, o: Dictionary) -> void:  # n stalls along the wall at +z
	var n := int(o.get("n", 3)); var s := 0.95
	for i in n + 1:
		r.c3([0.60, 0.62, 0.58], 0.03)
		r.box(Vector3(-n * s * 0.5 + i * s - 0.03, 0.12, -0.95), Vector3(-n * s * 0.5 + i * s + 0.03, 1.95, 0), "stone")
		r.solid(Vector3(-n * s * 0.5 + i * s, 1.0, -0.48), Vector3(0.07, 1.95, 0.95))
	for i in n:
		var x := -n * s * 0.5 + (i + 0.5) * s
		r.plain()
		r.tube(PackedVector3Array([Vector3(x, 1.1, -0.03), Vector3(x, 2.15, -0.03), Vector3(x, 2.2, -0.18)]), 0.012, "chrome", 6)
		r.push(Vector3(x, 2.18, -0.22), 0, -25)
		r.turned(Vector3.ZERO, [[0.07, -0.02], [0.07, 0.0], [0.02, 0.04], [0.0, 0.04]], "chrome", 12)
		r.pop()
		for q: float in [-0.08, 0.08]:
			r.turned(Vector3(x + q, 1.1, -0.05), [[0.0, -0.02], [0.03, 0.0], [0.0, 0.02]], "chrome", 6)
		if r.rng.randf() < 0.6:
			r.vary(Color(0.62, 0.60, 0.50), 0.1)
			for k in 7:
				var xx := x - s * 0.42 + k * 0.07 + r.rng.randf_range(0, 0.02)
				r.quad(Vector3(xx + 0.07, 0.25, -0.93 + 0.03 * (k % 2)), Vector3(xx, 0.25, -0.93 + 0.03 * ((k + 1) % 2)), Vector3(xx, 1.92, -0.93 + 0.03 * ((k + 1) % 2)), Vector3(xx + 0.07, 1.92, -0.93 + 0.03 * (k % 2)), "cloth")
				r.quad(Vector3(xx, 0.25, -0.93 + 0.03 * ((k + 1) % 2)), Vector3(xx + 0.07, 0.25, -0.93 + 0.03 * (k % 2)), Vector3(xx + 0.07, 1.92, -0.93 + 0.03 * (k % 2)), Vector3(xx, 1.92, -0.93 + 0.03 * ((k + 1) % 2)), "cloth")
		r.mark(Vector3(x, 0.004, -0.5), Vector3.UP, 0.7, 0.7, 2, r.rng.randf() * 360)
	r.tint(0.6)
	r.pipe(Vector3(-n * s * 0.5, 1.95, -0.93), Vector3(n * s * 0.5, 1.95, -0.93), 0.014, "chrome", 6)


# --- the pro shop ------------------------------------------------------------------------------------------------------------
static func _clubs(r: PlaceMesh, o: Dictionary) -> void:  # grooved wall w wide with clubs hanging in a row, some places empty
	var w := float(o.get("w", 3.0))
	r.c3([0.66, 0.60, 0.47], 0.03)
	for i in 14:
		r.box(Vector3(-w * 0.5, 0.5 + i * 0.13, -0.022), Vector3(w * 0.5, 0.5 + i * 0.13 + 0.115, -0.002), "wood")
	for row: float in [2.22, 1.24]:
		var n := int(w / 0.14)
		for i in n:
			if r.rng.randf() > float(o.get("full", 0.7)):
				continue
			var x := -w * 0.5 + (i + 0.5) * w / n
			Yard.club(r, Vector3(x, row - 0.98, -0.07), Vector3(x + r.rng.randf_range(-0.01, 0.01), row, -0.07), i % 5 == 0)
		r.tint(0.5)
		r.box(Vector3(-w * 0.5, row - 0.06, -0.10), Vector3(w * 0.5, row - 0.045, -0.02), "chrome")


static func _putters(r: PlaceMesh) -> void:  # a round stand of putters
	r.c3(MAH)
	r.turned(Vector3.ZERO, [[0.42, 0.0], [0.42, 0.05], [0.38, 0.09], [0.05, 0.10], [0.04, 0.62], [0.30, 0.64], [0.30, 0.68], [0.0, 0.68]], "wood", 18)
	for i in 14:
		if r.rng.randf() < 0.3:
			continue
		var a := TAU * i / 14.0
		Yard.club(r, Vector3(sin(a) * 0.27, 0.92, cos(a) * 0.27), Vector3(sin(a) * 0.36, 0.11, cos(a) * 0.36))
	r.solid(Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.7))


static func _visors(r: PlaceMesh, o: Dictionary) -> void:  # shelves w wide against the wall: visors on pegs above, folded shirts with argyle below
	var w := float(o.get("w", 2.2))
	r.c3([0.44, 0.30, 0.19], 0.03)
	for x: float in [-w * 0.5, w * 0.5]:
		r.box(Vector3(x - 0.02, 0, -0.42), Vector3(x + 0.02, 2.15, 0), "wood")
	for y: float in [0.12, 0.55, 0.98, 1.41]:
		r.c3([0.44, 0.30, 0.19], 0.03)
		r.box(Vector3(-w * 0.5, y - 0.03, -0.42), Vector3(w * 0.5, y, 0), "wood")
		var n := int(w / 0.36)
		for i in n:
			var x := -w * 0.5 + (i + 0.5) * w / n
			var c: Color = [Color(0.62, 0.20, 0.17), Color(0.17, 0.29, 0.42), Color(0.68, 0.64, 0.50), Color(0.20, 0.36, 0.22), Color(0.66, 0.50, 0.24), Color(0.62, 0.42, 0.46)][r.rng.randi() % 6]
			for k in r.rng.randi_range(0, 5):
				r.vary(c, 0.08)
				r.soft(Vector3(x + r.rng.randf_range(-0.01, 0.01), y + 0.03 + k * 0.055, -0.22), Vector3(0.28, 0.05, 0.34), 0.018, "cloth", r.rng.randf_range(-3, 3))
				if k % 2 == 0:
					for q in 3:
						r.vary(Color(c.b, c.r, c.g), 0.1)
						r.push(Vector3(x - 0.08 + q * 0.08, y + 0.03 + k * 0.055, -0.392), 0, 0, 45)
						r.box(Vector3(-0.016, -0.016, -0.002), Vector3(0.016, 0.016, 0.002), "cloth", false)
						r.pop()
	for i in int(w / 0.3):
		var x := -w * 0.5 + 0.2 + i * 0.3
		if r.rng.randf() < 0.75:
			visor(r, Vector3(x, 1.86, -0.12), 0, -20)
	r.solid(Vector3(0, 1.05, -0.21), Vector3(w, 2.1, 0.42))


static func visor(r: PlaceMesh, p: Vector3, yaw := 0.0, pitch := 0.0) -> void:
	r.push(p, yaw, pitch)
	r.vary([Color(0.72, 0.70, 0.62), Color(0.16, 0.30, 0.20), Color(0.52, 0.12, 0.10)][r.rng.randi() % 3], 0.08)
	r.turned(Vector3.ZERO, [[0.088, 0.0], [0.092, 0.05], [0.086, 0.05], [0.082, 0.0]], "cloth", 14)
	var pts: Array = []
	for i in 7:
		var a := PI + PI * i / 6.0
		pts.append(Vector3(cos(a) * 0.095, -0.012 if i in [0, 6] else -0.03, sin(a) * 0.17))
	r.face(pts, "cloth", true)
	r.pop()


static func _bags(r: PlaceMesh, o: Dictionary) -> void:  # n golf bags leaning in a rail
	var n := int(o.get("n", 5))
	r.c3(MAH)
	r.box(Vector3(-n * 0.19 - 0.05, 0.60, -0.12), Vector3(n * 0.19 + 0.05, 0.66, -0.06), "wood")
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(s * (n * 0.19 + 0.02) - 0.03, 0, -0.14), Vector3(s * (n * 0.19 + 0.02) + 0.03, 0.66, 0), "wood")
	for i in n:
		if r.rng.randf() < 0.12:
			continue
		r.push(Vector3((i - (n - 1) * 0.5) * 0.38, 0, -0.30), r.rng.randf_range(-20, 20), 0, 0)
		r.push(Vector3.ZERO, 0, 9)
		Yard.bag(r, {})
		r.pop()
		r.pop()
	r.solid(Vector3(0, 0.5, -0.22), Vector3(n * 0.38 + 0.1, 1.0, 0.42))


static func _packs(r: PlaceMesh, o: Dictionary) -> void:  # what a caddie carries: a frame of four bags, pans, a lamp, a flag stick
	for i in 4:
		r.push(Vector3(-0.3 + 0.2 * i, 0.12 + 0.1 * (i % 2), 0.05 * (i % 2)), i * 24.0, 0, r.rng.randf_range(-8, 8))
		Yard.bag(r, {"clubs": 3})
		r.pop()
	r.vary(Color(0.36, 0.33, 0.20), 0.1)
	r.pipe(Vector3(-0.42, 0.98, -0.05), Vector3(0.42, 1.0, -0.05), 0.12, "cloth", 9, true)
	r.tint(0.62, 0.58, 0.48)
	for x: float in [-0.25, 0.25]:
		r.tube(PackedVector3Array([Vector3(x, 0.15, -0.2), Vector3(x, 0.6, -0.22), Vector3(x, 1.08, -0.16)]), 0.012, "cloth", 5)
	r.solid(Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.45))


# --- cellar --------------------------------------------------------------------------------------------------------------------
static func _barrels(r: PlaceMesh, o: Dictionary) -> void:  # n barrels lying side by side along x, heads to -z, two high if "two"
	var n := int(o.get("n", 4)); var rad := 0.36
	for row in (2 if bool(o.get("two", true)) else 1):
		for i in n - row:
			var c := Vector3((i - (n - 1 - row) * 0.5) * 0.80, 0.14 + rad + row * 0.68, -0.46)
			r.push(c, 0, 90, 0)
			r.vary(Color(0.42, 0.29, 0.18), 0.12)
			r.turned(Vector3(0, -0.45, 0), [[0.0, 0.03], [rad * 0.80, 0.03], [rad * 0.80, 0.0], [rad * 0.84, 0.0], [rad * 0.96, 0.22], [rad, 0.45], [rad * 0.96, 0.68], [rad * 0.84, 0.90], [0.0, 0.90]], "plank", 18)
			r.tint(0.20, 0.17, 0.15)
			for y: float in [-0.40, -0.20, 0.20, 0.38]:
				var q := rad * (0.875 if absf(y) > 0.3 else 0.965) + 0.004
				r.turned(Vector3(0, y - 0.02, 0), [[q, 0.0], [q + 0.004, 0.02], [q, 0.04]], "iron", 18)
			r.pop()
			if r.rng.randf() < 0.5 and row == 0:
				r.c3(GOLD)
				r.pipe(c + Vector3(0, -0.2, -0.44), c + Vector3(0, -0.2, -0.56), 0.014, "chrome", 6)
			r.word(["1961", "1974", "1988", "DUES", "9 HOLE", "BOGEY", "PAR"][r.rng.randi() % 7], "oswald", 0.13, c + Vector3(0, 0.05, -0.425), 180.0, Color(0.10, 0.07, 0.05), -1.0, 0.004)
	r.c3([0.32, 0.23, 0.15], 0.05)
	for z: float in [-0.68, -0.24]:
		r.box(Vector3(-n * 0.4, 0, z - 0.06), Vector3(n * 0.4, 0.14, z + 0.06), "plank")
	r.solid(Vector3(0, 0.6, -0.46), Vector3(n * 0.80, 1.2 if bool(o.get("two", true)) else 0.95, 0.92))


static func _wine(r: PlaceMesh, o: Dictionary) -> void:  # a rack of crosses w wide, h high, bottles lying in the diamonds
	var w := float(o.get("w", 2.0)); var h := float(o.get("h", 2.1)); var s := 0.42; var d := 0.34
	r.c3([0.34, 0.24, 0.15], 0.04)
	for q: Array in [[-w * 0.5, 0, -w * 0.5 + 0.04, h], [w * 0.5 - 0.04, 0, w * 0.5, h], [-w * 0.5, 0, w * 0.5, 0.05], [-w * 0.5, h - 0.04, w * 0.5, h]]:
		r.box(Vector3(q[0], q[1], -d), Vector3(q[2], q[3], 0), "plank")
	var nx := maxi(1, roundi(w / s)); var ny := maxi(1, roundi((h - 0.08) / s)); var sx := w / nx; var sy := (h - 0.08) / ny
	for i in nx:
		for j in ny:
			var c := Vector3(-w * 0.5 + (i + 0.5) * sx, 0.05 + (j + 0.5) * sy, -d * 0.5)
			for a: float in [-1.0, 1.0]:
				r.push(c, 0, 0, a * rad_to_deg(atan2(sy, sx)))
				r.box(Vector3(-Vector2(sx, sy).length() * 0.5, -0.011, -d * 0.5), Vector3(Vector2(sx, sy).length() * 0.5, 0.011, d * 0.5), "plank")
				r.pop()
			for q: Vector2 in [Vector2(0, -0.28), Vector2(-0.07, -0.20), Vector2(0.07, -0.20), Vector2(0, 0.12), Vector2(-0.24, 0.0), Vector2(0.24, 0.0)]:
				if r.rng.randf() < float(o.get("full", 0.5)):
					var p := c + Vector3(q.x * sx * 1.1, q.y * sy * 1.1, 0)
					r.vary([Color(0.05, 0.10, 0.05), Color(0.09, 0.05, 0.04), Color(0.20, 0.18, 0.08)][r.rng.randi() % 3], 0.2)
					r.push(p, 0, -90)
					r.turned(Vector3(0, -0.13, 0), [[0.037, 0.12], [0.037, 0.19], [0.014, 0.25], [0.014, 0.30], [0.0, 0.30]], "bottles", 6)
					r.pop()
	r.solid(Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, d))


# --- the committee ---------------------------------------------------------------------------------------------------------------
static func _ledger(r: PlaceMesh, p: Vector3) -> void:
	r.push(p, r.rng.randf_range(-14, 14))
	r.c3([0.22, 0.08, 0.06])
	r.soft(Vector3(0, 0.012, 0), Vector3(0.52, 0.02, 0.36), 0.004, "vinyl")
	r.tint(0.68, 0.64, 0.52)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * 0.122, 0.032, 0), Vector3(0.235, 0.022, 0.33), 0.006, "cloth", 0, 0, s * -2.5)
	r.tint(0.16, 0.13, 0.20)
	for s: float in [-1.0, 1.0]:
		for i in 11:
			r.box(Vector3(s * 0.122 - 0.095, 0.0455, -0.13 + i * 0.025), Vector3(s * 0.122 - 0.095 + r.rng.randf_range(0.08, 0.19), 0.0465, -0.127 + i * 0.025), "cloth", false)
	r.pop()


static func _ballot(r: PlaceMesh, p: Vector3) -> void:  # white balls let you in, one black ball keeps you out
	r.push(p)
	r.c3(MAH)
	r.box(Vector3(-0.20, 0, -0.15), Vector3(0.20, 0.03, 0.15), "wood")
	for q: Array in [[-0.20, 0.03, -0.15, -0.18, 0.15, 0.15], [0.18, 0.03, -0.15, 0.20, 0.15, 0.15], [-0.20, 0.03, -0.15, 0.20, 0.15, -0.13], [-0.20, 0.03, 0.13, 0.20, 0.15, 0.15], [-0.01, 0.03, -0.15, 0.01, 0.15, 0.15]]:
		r.box(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), "wood")
	for i in 22:
		var black := i < 17
		r.tint(0.03 if black else 0.72)
		r.turned(Vector3((0.095 if black else -0.095) + r.rng.randf_range(-0.06, 0.06), 0.03 + 0.03 * int(i / 6.0), r.rng.randf_range(-0.10, 0.10)), [[0.0, 0.0], [0.014, 0.004], [0.02, 0.02], [0.014, 0.036], [0.0, 0.04]], "plastic", 7)
	r.pop()


static func _council(r: PlaceMesh, o: Dictionary) -> void:  # the long table, w along x, seats on both sides and one at the head (-x end is the applicant's stool)
	var w := float(o.get("w", 6.0)); var d := 1.35
	r.c3(MAH, 0.02)
	r.soft(Vector3(0, 0.75, 0), Vector3(w, 0.06, d), 0.025, "wood")
	r.box(Vector3(-w * 0.5 + 0.12, 0.62, -d * 0.5 + 0.12), Vector3(w * 0.5 - 0.12, 0.72, d * 0.5 - 0.12), "wood")
	for x: float in [-w * 0.36, w * 0.36]:
		r.turned(Vector3(x, 0, 0), [[0.36, 0.0], [0.34, 0.06], [0.12, 0.12], [0.10, 0.40], [0.18, 0.62]], "wood", 8)
	r.c3([0.10, 0.26, 0.17])
	r.box(Vector3(-w * 0.5 + 0.35, 0.781, -d * 0.5 + 0.22), Vector3(w * 0.5 - 0.35, 0.784, d * 0.5 - 0.22), "cloth", false)
	r.solid(Vector3(0, 0.38, 0), Vector3(w, 0.78, d))
	var n := int(w / 0.95)
	for i in n:
		for s: float in [-1.0, 1.0]:
			if r.rng.randf() < 0.1:
				continue
			r.push(Vector3(-w * 0.5 + (i + 0.5) * w / n, 0, s * (d * 0.5 + r.rng.randf_range(0.18, 0.5))), (0.0 if s > 0 else 180.0) + r.rng.randf_range(-16, 16))
			_captain(r, [0.13, 0.24, 0.17])
			r.pop()
	_ballot(r, Vector3(w * 0.28, 0.785, 0.05))
	_ledger(r, Vector3(w * 0.40, 0.785, -0.25))
	r.push(Vector3(w * 0.42, 0.785, 0.32), 30)  # the gavel is a putter's head
	r.c3(MAH)
	r.soft(Vector3(0, 0.02, 0), Vector3(0.14, 0.04, 0.14), 0.01, "wood")
	Yard.club(r, Vector3(0.0, 0.05, 0.34), Vector3(0, 0.05, 0), false)
	r.pop()
	for i in 14:
		r.vary(Color(0.66, 0.62, 0.52), 0.08)
		r.bx(Vector3(r.rng.randf_range(-w * 0.45, w * 0.2), 0.786 + 0.0006 * i, r.rng.randf_range(-0.4, 0.4)), Vector3(0.21, 0.001, 0.29), "cloth", r.rng.randf() * 360)
	F.leftovers(r, Vector3(-w * 0.4, 0, -0.3), Vector3(w * 0.2, 0, -0.3), 0.785, 7)
	F.leftovers(r, Vector3(-w * 0.4, 0, 0.35), Vector3(w * 0.2, 0, 0.35), 0.785, 6)


# A chair of irons: a couple of hundred clubs driven into a cart's seat, fanned out behind the head.
static func _throne(r: PlaceMesh) -> void:
	r.c3([0.33, 0.23, 0.15], 0.05)
	r.soft(Vector3(0, 0.12, 0.05), Vector3(1.9, 0.24, 1.7), 0.03, "plank")
	r.solid(Vector3(0, 0.12, 0.05), Vector3(1.9, 0.24, 1.7))
	r.c3([0.42, 0.09, 0.07], 0.04)
	r.soft(Vector3(0, 0.247, -0.35), Vector3(0.95, 0.015, 1.0), 0.005, "carpet")
	r.c3([0.56, 0.50, 0.38], 0.04)
	r.soft(Vector3(0, 0.74, 0.02), Vector3(0.78, 0.14, 0.62), 0.05, "vinyl")
	for i in 26:  # legs and skirt of shafts
		var a := TAU * i / 26.0
		var p := Vector3(sin(a) * 0.42, 0.24, cos(a) * 0.36 + 0.04)
		Yard.club(r, p + Vector3(r.rng.randf_range(-0.03, 0.03), 0.52, 0), p * Vector3(1.12, 1.0, 1.12) + Vector3(0, 0.03, 0), i % 6 == 0)
	for s: float in [-1.0, 1.0]:  # arms
		for i in 7:
			var y := 0.96 + 0.012 * (i % 3)
			Yard.club(r, Vector3(s * (0.44 + 0.03 * (i % 4)), y, 0.42), Vector3(s * (0.46 + 0.04 * (i % 4)), y + 0.02, -0.42 - 0.05 * (i % 3)), i % 3 == 0)
		for i in 5:
			Yard.club(r, Vector3(s * 0.46, 0.96, -0.3 + i * 0.16), Vector3(s * (0.50 + 0.02 * i), 0.26, -0.3 + i * 0.16))
	for ring in 3:  # the fan
		var n := 17 + ring * 4
		for i in n:
			var a := lerpf(-1.25, 1.25, float(i) / (n - 1)) + r.rng.randf_range(-0.03, 0.03)
			var d := Vector3(sin(a), cos(a), 0)
			var z := 0.34 + ring * 0.055
			var b := Vector3(sin(a) * 0.22, 0.86, z)
			Yard.club(r, b, b + d * (0.80 + ring * 0.24 + r.rng.randf_range(-0.05, 0.05)) + Vector3(0, 0, 0.10 * ring), (i + ring) % 4 == 0)
	r.c3([0.40, 0.08, 0.06], 0.04)
	r.push(Vector3(0, 1.12, 0.29), 0, 8)
	r.soft(Vector3.ZERO, Vector3(0.62, 0.62, 0.10), 0.04, "vinyl")
	r.pop()
	for s: float in [-1.0, 1.0]:
		r.push(Vector3(s * 0.78, 0.24, 0.5), s * 20.0)
		Yard.bag(r, {"clubs": 9})
		r.pop()
	r.solid(Vector3(0, 0.55, 0.05), Vector3(1.0, 0.7, 0.8))
	r.solid(Vector3(0, 1.3, 0.42), Vector3(1.5, 1.6, 0.25))


static func _desk(r: PlaceMesh, o: Dictionary) -> void:  # who sits there looks to -z
	var w := float(o.get("w", 1.8)); var d := 0.85
	r.c3(MAH, 0.03)
	for s: float in [-1.0, 1.0]:
		r.soft(Vector3(s * (w * 0.5 - 0.24), 0.36, 0), Vector3(0.46, 0.72, d - 0.08), 0.012, "wood")
		for i in 3:
			r.soft(Vector3(s * (w * 0.5 - 0.24), 0.18 + i * 0.22, d * 0.5 - 0.035), Vector3(0.40, 0.19, 0.02), 0.006, "wood")
			r.plain()
			r.pipe(Vector3(s * (w * 0.5 - 0.24) - 0.05, 0.18 + i * 0.22, d * 0.5 - 0.01), Vector3(s * (w * 0.5 - 0.24) + 0.05, 0.18 + i * 0.22, d * 0.5 - 0.01), 0.007, "chrome", 5)
			r.c3(MAH, 0.03)
	r.box(Vector3(-w * 0.5 + 0.4, 0.2, -d * 0.5 + 0.06), Vector3(w * 0.5 - 0.4, 0.72, -d * 0.5 + 0.09), "wood")
	r.soft(Vector3(0, 0.75, 0), Vector3(w, 0.06, d), 0.02, "wood")
	r.c3([0.11, 0.22, 0.15])
	r.box(Vector3(-w * 0.5 + 0.14, 0.781, -d * 0.5 + 0.12), Vector3(w * 0.5 - 0.14, 0.784, d * 0.5 - 0.12), "vinyl", false)
	r.solid(Vector3(0, 0.39, 0), Vector3(w, 0.78, d))
	_ledger(r, Vector3(0.05, 0.784, 0.1))
	r.push(Vector3(-w * 0.34, 0.784, -0.1))  # banker's lamp
	r.c3(GOLD)
	r.turned(Vector3.ZERO, [[0.09, 0.0], [0.08, 0.02], [0.012, 0.03], [0.012, 0.32]], "chrome", 12)
	r.c3([0.05, 0.26, 0.13])
	r.push(Vector3(0, 0.35, 0), 0, 0, 90)
	r.turned(Vector3(0, -0.15, 0), [[0.05, 0.0], [0.075, 0.03], [0.075, 0.27], [0.05, 0.30]], "bottles", 12)
	r.pop()
	r.plain()
	r.box(Vector3(-0.10, 0.31, -0.03), Vector3(0.10, 0.325, 0.03), "lamp")
	r.pop()
	r.tint(0.06)
	r.soft(Vector3(w * 0.34, 0.82, -0.12), Vector3(0.22, 0.09, 0.2), 0.03, "plastic", 20)
	r.pipe(Vector3(w * 0.34 - 0.11, 0.89, -0.14), Vector3(w * 0.34 + 0.11, 0.89, -0.08), 0.022, "plastic", 7)
	for i in 6:
		r.vary(Color(0.66, 0.62, 0.52), 0.08)
		r.bx(Vector3(r.rng.randf_range(-0.2, 0.5), 0.786 + 0.0008 * i, r.rng.randf_range(-0.28, 0.0)), Vector3(0.21, 0.001, 0.29), "cloth", r.rng.randf() * 60 - 30)


static func _poster(r: PlaceMesh, o: Dictionary) -> void:  # the chairman's bed, head at +z
	Motel._bed(r, {"w": 1.9, "state": str(o.get("state", "slept")), "color": o.get("color", [0.40, 0.12, 0.10]), "wood": MAH})
	for x: float in [-1.02, 1.02]:
		for z: float in [-1.02, 1.05]:
			r.c3(MAH, 0.03)
			r.turned(Vector3(x, 0, z), [[0.06, 0.0], [0.06, 0.5], [0.04, 0.56], [0.055, 0.72], [0.035, 0.95], [0.05, 1.5], [0.032, 1.9], [0.032, 2.25], [0.055, 2.30], [0.0, 2.36]], "wood", 10)
			r.solid(Vector3(x, 1.1, z), Vector3(0.12, 2.2, 0.12))
	r.box(Vector3(-1.05, 2.18, -1.05), Vector3(1.05, 2.24, -0.99), "wood")
	r.box(Vector3(-1.05, 2.18, 1.02), Vector3(1.05, 2.24, 1.08), "wood")
	for x: float in [-1.05, 0.99]:
		r.box(Vector3(x, 2.18, -1.05), Vector3(x + 0.06, 2.24, 1.08), "wood")
	r.c3(o.get("color", [0.40, 0.12, 0.10]), 0.05)
	r.drape([-1.03, -1.03, 1.03, 1.06], 2.245, [0.26, 0.26, 0.28, 0.0], "cloth", 0.03)


# Balcony of the musicians on the ballroom's inner wall (x 0 of the frame is that wall, it stands out to +x): w along z, d deep, floor at y; brackets, a white rail, two music stands.
static func _mezz(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d); var t := 0.24
	r.c3([0.42, 0.29, 0.18], 0.03)
	r.level([0, -w * 0.5, d, w * 0.5], 0.0, "plank")
	r.c3(WHITE, 0.02)
	r.level([0, -w * 0.5, d, w * 0.5], -t, "ceil_pale", [], true)
	r.box(Vector3(d - 0.04, -t - 0.10, -w * 0.5 - 0.04), Vector3(d + 0.04, 0.03, w * 0.5 + 0.04), "paint")
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(0, -t - 0.10, s * w * 0.5 - 0.04), Vector3(d, 0.03, s * w * 0.5 + 0.04), "paint")
	r.solid(Vector3(d * 0.5, -t * 0.5, 0), Vector3(d, t, w))
	for i in 5:  # scrolled brackets
		var z := -w * 0.5 + 0.3 + (w - 0.6) * i / 4.0
		var pts := PackedVector3Array([Vector3(0.04, -t - 1.0, z), Vector3(0.12, -t - 0.55, z), Vector3(0.45, -t - 0.22, z), Vector3(d * 0.55, -t - 0.08, z)])
		r.tube(pts, 0.05, "paint", 7)
	r.push(Vector3(d - 0.06, 0, 0), 90)
	Front.rail(r, w, {"h": 0.98})
	r.pop()
	for s: float in [-1.0, 1.0]:
		r.push(Vector3(d * 0.5, 0, s * (w * 0.5 - 0.05)))
		Front.rail(r, d - 0.1, {"h": 0.98})
		r.pop()
	r.c3([0.45, 0.10, 0.08], 0.05)  # swags of cloth on the rail
	for i in 4:
		var z0 := -w * 0.5 + w * i / 4.0
		for k in 8:
			var a := k / 8.0; var b := (k + 1) / 8.0
			var ya := 0.80 - 0.40 * sin(PI * a); var yb := 0.80 - 0.40 * sin(PI * b)
			r.quad(Vector3(d + 0.07, ya - 0.10, z0 + a * w / 4.0), Vector3(d + 0.07, yb - 0.10, z0 + b * w / 4.0), Vector3(d + 0.06, 0.92, z0 + b * w / 4.0), Vector3(d + 0.06, 0.92, z0 + a * w / 4.0), "cloth")
			r.quad(Vector3(d + 0.07, yb - 0.10, z0 + b * w / 4.0), Vector3(d + 0.07, ya - 0.10, z0 + a * w / 4.0), Vector3(d + 0.06, 0.92, z0 + a * w / 4.0), Vector3(d + 0.06, 0.92, z0 + b * w / 4.0), "cloth")


static func _garland(r: PlaceMesh, o: Dictionary) -> void:  # paper pennants on a string from the frame to o.to
	var b := Vector3(o.to[0], o.to[1], o.to[2]); var a := Vector3(0, float(o.y), 0); var n := int(a.distance_to(b) / 0.32); var pts := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(b, t) - Vector3.UP * float(o.get("sag", 0.7)) * 4.0 * t * (1.0 - t))
	r.tint(0.5, 0.46, 0.36)
	r.tube(pts, 0.004, "cloth", 3)
	for i in n:
		if r.rng.randf() < 0.15:
			continue
		r.vary([Color(0.14, 0.32, 0.20), Color(0.66, 0.60, 0.44), Color(0.50, 0.12, 0.09)][i % 3], 0.12)
		var m := (pts[i] + pts[i + 1]) * 0.5
		r.face([pts[i].lerp(pts[i + 1], 0.1), pts[i].lerp(pts[i + 1], 0.9), m - Vector3.UP * 0.26 + Vector3(r.rng.randf_range(-0.05, 0.05), 0, r.rng.randf_range(-0.05, 0.05))], "cloth", true)


static func _mirror(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.2)); var h := float(o.get("h", 1.0)); var y := float(o.get("y", 1.5))
	r.c3(o.get("frame", GOLD), 0.04)
	r.soft(Vector3(0, y, -0.02), Vector3(w + 0.14, h + 0.14, 0.05), 0.02, "chrome")
	r.plain()
	r.box(Vector3(-w * 0.5, y - h * 0.5, -0.052), Vector3(w * 0.5, y + h * 0.5, -0.046), "mirror")


static func _dance(r: PlaceMesh, o: Dictionary) -> void:  # an inlaid star in the ballroom's floor
	var rad := float(o.get("rad", 2.4))
	for i in 16:
		var a := TAU * i / 16.0; var l := rad if i % 2 == 0 else rad * 0.55
		for s: float in [-1.0, 1.0]:
			r.c3([0.24, 0.14, 0.08] if s > 0 else [0.62, 0.46, 0.28], 0.06)
			var tip := Vector3(sin(a), 0, cos(a)) * l; var side := Vector3(sin(a + s * PI / 16.0), 0, cos(a + s * PI / 16.0)) * rad * 0.26
			var f := [Vector3.ZERO, side, tip]
			if (f[1] as Vector3).cross(f[2]).y < 0.0:
				f = [f[0], f[2], f[1]]
			r.face(f.map(func(v: Vector3) -> Vector3: return v + Vector3.UP * 0.003), "wood")
	for i in 40:
		r.c3([0.24, 0.14, 0.08], 0.05)
		var a0 := TAU * i / 40.0; var a1 := TAU * (i + 1) / 40.0
		r.face([Vector3(sin(a0), 0.0, cos(a0)) * rad * 1.05 + Vector3.UP * 0.003, Vector3(sin(a0), 0, cos(a0)) * rad * 1.12 + Vector3.UP * 0.003, Vector3(sin(a1), 0, cos(a1)) * rad * 1.12 + Vector3.UP * 0.003, Vector3(sin(a1), 0, cos(a1)) * rad * 1.05 + Vector3.UP * 0.003], "wood")


static func _tray_of_glasses(r: PlaceMesh, p: Vector3) -> void:
	r.push(p, r.rng.randf() * 90)
	r.tint(0.62)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.19, 0.0], [0.21, 0.02], [0.19, 0.012], [0.0, 0.012]], "chrome", 18)
	for i in 6:
		var a := TAU * i / 6.0; var q := Vector3(sin(a) * 0.12, 0.012, cos(a) * 0.12)
		r.plain()
		r.turned(q, [[0.03, 0.0], [0.004, 0.006], [0.004, 0.08], [0.034, 0.12], [0.03, 0.18], [0.0, 0.12]], "glass", 8)
	r.pop()


static func _coats(r: PlaceMesh, o: Dictionary) -> void:  # rail w long at 1.7 with blazers, a hat shelf above
	var w := float(o.get("w", 2.6))
	r.c3(MAH)
	r.box(Vector3(-w * 0.5, 1.92, -0.40), Vector3(w * 0.5, 1.96, 0), "wood")
	for x: float in [-w * 0.5, w * 0.5 - 0.04]:
		r.box(Vector3(x, 0, -0.40), Vector3(x + 0.04, 1.96, 0), "wood")
	r.plain()
	r.pipe(Vector3(-w * 0.5, 1.74, -0.22), Vector3(w * 0.5, 1.74, -0.22), 0.014, "chrome", 7)
	var n := int(w / 0.16)
	for i in n:
		if r.rng.randf() > float(o.get("full", 0.6)):
			continue
		var x := -w * 0.5 + 0.1 + i * 0.16
		var c: Color = [Color(0.12, 0.24, 0.16), Color(0.12, 0.16, 0.28), Color(0.40, 0.10, 0.09), Color(0.52, 0.46, 0.34), Color(0.14, 0.13, 0.13)][r.rng.randi() % 5]
		r.vary(c, 0.06)
		r.soft(Vector3(x, 1.24, -0.22), Vector3(0.10, 0.84, 0.44), 0.05, "cloth", r.rng.randf_range(-7, 7))
		r.vary(c, 0.06)
		r.soft(Vector3(x, 1.18, -0.44), Vector3(0.09, 0.62, 0.10), 0.04, "cloth", 0, 6)
		r.c3(GOLD)
		r.bx(Vector3(x - 0.052, 1.32, -0.34), Vector3(0.006, 0.06, 0.05), "chrome")
	for i in int(w / 0.34):
		if r.rng.randf() < 0.6:
			visor(r, Vector3(-w * 0.5 + 0.2 + i * 0.34, 1.97, -0.2), r.rng.randf() * 40 - 20)
	r.solid(Vector3(0, 1.0, -0.22), Vector3(w, 2.0, 0.44))


static func _shelf(r: PlaceMesh, o: Dictionary) -> void:  # tall bookcase w wide full of ledgers
	var w := float(o.get("w", 1.6)); var h := float(o.get("h", 2.4)); var d := 0.34
	r.c3(MAH, 0.03)
	for x: float in [-w * 0.5, w * 0.5 - 0.04]:
		r.box(Vector3(x, 0, -d), Vector3(x + 0.04, h, 0), "wood")
	r.box(Vector3(-w * 0.5, 0, -0.02), Vector3(w * 0.5, h, 0), "wood")
	r.soft(Vector3(0, h + 0.03, -d * 0.5), Vector3(w + 0.1, 0.08, d + 0.06), 0.02, "wood")
	var n := int(h / 0.38)
	for j in n:
		var y := 0.08 + j * (h - 0.1) / n
		r.c3(MAH, 0.03)
		r.box(Vector3(-w * 0.5, y - 0.03, -d), Vector3(w * 0.5, y, 0), "wood")
		var x := -w * 0.5 + 0.06
		while x < w * 0.5 - 0.10:
			var t := r.rng.randf_range(0.028, 0.065); var hh := r.rng.randf_range(0.20, 0.30)
			if r.rng.randf() < float(o.get("full", 0.8)):
				r.vary([Color(0.24, 0.09, 0.07), Color(0.12, 0.20, 0.15), Color(0.14, 0.15, 0.22), Color(0.42, 0.34, 0.20)][r.rng.randi() % 4], 0.15)
				r.box(Vector3(x, y, -d * 0.9), Vector3(x + t - 0.003, y + hh, -d * 0.2), "vinyl", false)
			x += t
	r.solid(Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, d))


static func _word(r: PlaceMesh, o: Dictionary) -> void:
	r.fit = float(o.get("w", 0.0))
	r.word(str(o.text), str(o.get("font", "oswald")), float(o.size), Vector3(0, float(o.y), -0.006), 180.0, Color(o.ink[0], o.ink[1], o.ink[2]), -1.0, float(o.get("depth", 0.012)))
	r.fit = 0.0


static func _round(r: PlaceMesh, o: Dictionary) -> void:  # round pedestal table
	var rad := float(o.get("rad", 0.6))
	r.c3(MAH, 0.03)
	r.turned(Vector3.ZERO, [[0.34, 0.0], [0.32, 0.05], [0.09, 0.10], [0.07, 0.40], [0.12, 0.62], [rad - 0.1, 0.70], [rad, 0.72], [rad + 0.01, 0.75], [rad, 0.775], [0.0, 0.776]], "wood", 26)
	r.solid(Vector3(0, 0.39, 0), Vector3(rad * 1.5, 0.78, rad * 1.5))
	r.push(Vector3(-0.32, 0.776, 0.22))  # flowers that somebody changes
	r.vary(Color(0.36, 0.42, 0.44), 0.05)
	r.turned(Vector3.ZERO, [[0.05, 0.0], [0.08, 0.06], [0.05, 0.16], [0.07, 0.20], [0.06, 0.20], [0.0, 0.15]], "stone", 14)
	for i in 16:
		var a := i * 2.4; var h := r.rng.randf_range(0.18, 0.40); var q := Vector3(sin(a) * h * 0.55, 0.18 + h, cos(a) * h * 0.55)
		r.vary(Color(0.19, 0.27, 0.10), 0.2)
		r.pipe(Vector3(0, 0.16, 0), q, 0.004, "cloth", 3)
		r.vary([Color(0.66, 0.58, 0.32), Color(0.58, 0.26, 0.24), Color(0.68, 0.64, 0.54)][i % 3], 0.15)
		F.blob(r, q, Vector3(0.034, 0.026, 0.034), "cloth")
	r.pop()


static func _bust(r: PlaceMesh) -> void:  # a founder in stone on a column, somebody's visor on his head
	r.c3([0.62, 0.60, 0.53], 0.03)
	r.turned(Vector3.ZERO, [[0.24, 0.0], [0.24, 0.10], [0.17, 0.14], [0.15, 0.20], [0.14, 0.95], [0.17, 1.0], [0.21, 1.04], [0.21, 1.10], [0.0, 1.10]], "stone", 18)
	r.solid(Vector3(0, 0.75, 0), Vector3(0.42, 1.5, 0.42))
	r.c3([0.70, 0.68, 0.60], 0.02)
	r.turned(Vector3(0, 1.10, 0), [[0.10, 0.0], [0.09, 0.05], [0.06, 0.09], [0.0, 0.09]], "stone", 14)
	F.blob(r, Vector3(0, 1.27, 0.01), Vector3(0.21, 0.11, 0.11), "stone")
	r.pipe(Vector3(0, 1.32, 0), Vector3(0, 1.44, -0.01), 0.055, "stone", 12)
	F.blob(r, Vector3(0, 1.53, -0.01), Vector3(0.082, 0.115, 0.10), "stone")
	F.blob(r, Vector3(0, 1.515, -0.108), Vector3(0.014, 0.022, 0.018), "stone")
	F.blob(r, Vector3(0, 1.468, -0.10), Vector3(0.035, 0.014, 0.012), "stone")
	F.blob(r, Vector3(0, 1.555, -0.092), Vector3(0.05, 0.010, 0.018), "stone")
	for q: float in [-0.083, 0.083]:
		F.blob(r, Vector3(q, 1.52, 0.0), Vector3(0.012, 0.028, 0.018), "stone")
	visor(r, Vector3(0, 1.575, -0.01), r.rng.randf_range(-20, 20), 6)


static func _tub(r: PlaceMesh) -> void:  # claw-foot bath along x
	r.c3([0.76, 0.75, 0.70], 0.02)
	var ring := func(y: float, k: float) -> Array:
		var pts: Array = []
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(Vector3(cos(a) * (0.78 * k + 0.04), y, sin(a) * 0.38 * k))
		return pts
	var prof := [[0.16, 0.55], [0.20, 0.78], [0.40, 0.93], [0.60, 1.0], [0.62, 1.06], [0.64, 1.06], [0.63, 0.97], [0.42, 0.86], [0.24, 0.70]]
	for j in prof.size() - 1:
		var p0: Array = ring.call(prof[j][0], prof[j][1]); var p1: Array = ring.call(prof[j + 1][0], prof[j + 1][1])
		for i in 24:
			var k := (i + 1) % 24
			r.face([p0[k], p0[i], p1[i], p1[k]], "plastic")
	var f: Array = ring.call(0.24, 0.70)
	f.reverse()
	r.face(f, "plastic")
	r.c3(GOLD)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.2, 0.2]:
			r.turned(Vector3(x, 0, z), [[0.03, 0.0], [0.045, 0.03], [0.02, 0.07], [0.04, 0.18]], "chrome", 8)
	r.tube(PackedVector3Array([Vector3(0.88, 0.0, 0), Vector3(0.88, 0.75, 0), Vector3(0.74, 0.82, 0), Vector3(0.70, 0.76, 0)]), 0.014, "chrome", 6)
	r.tint(0.24, 0.16, 0.09)
	r.level([-0.5, -0.24, 0.5, 0.24], 0.30, "glass_wet")
	r.solid(Vector3(0, 0.32, 0), Vector3(1.66, 0.64, 0.8))


static func _pillar(r: PlaceMesh, o: Dictionary) -> void:  # square panelled post up to the hall's ceiling
	var h := float(o.get("h", 6.38)); var s := 0.27
	r.c3(WHITE, 0.02)
	r.box(Vector3(-s, 0, -s), Vector3(s, h, s), "paint")
	for q: Array in [[0.0, 0.34, 0.07], [1.0, 1.10, 0.05], [h - 0.42, h - 0.30, 0.05], [h - 0.22, h, 0.12]]:
		r.box(Vector3(-s - q[2], q[0], -s - q[2]), Vector3(s + q[2], q[1], s + q[2]), "paint")
	r.c3([0.62, 0.44, 0.34])
	for a in 4:
		r.push(Vector3.ZERO, a * 90.0)
		r.box(Vector3(-s + 0.07, 1.25, -s - 0.006), Vector3(s - 0.07, h - 0.6, -s + 0.004), "weave", false)
		r.pop()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(s * 2.0 + 0.1, h, s * 2.0 + 0.1))


static func _tipped(r: PlaceMesh, _o: Dictionary) -> void:  # a dinner table on its edge: chest-high cover, its cloth and plates on the floor
	r.push(Vector3(0, 0.80, 0), 0, 84)
	r.c3([0.44, 0.32, 0.21], 0.04)
	r.turned(Vector3(0, -0.02, 0), [[0.0, 0.0], [0.84, 0.0], [0.85, 0.02], [0.84, 0.045], [0.0, 0.045]], "wood", 28)
	r.c3(MAH)
	r.turned(Vector3(0, -0.60, 0), [[0.30, 0.0], [0.28, 0.04], [0.06, 0.08], [0.06, 0.56], [0.20, 0.58]], "wood", 10)
	r.pop()
	r.solid(Vector3(0, 0.72, 0.02), Vector3(1.56, 1.44, 0.16))
	r.vary(Color(0.66, 0.63, 0.55), 0.05)
	r.drape([-0.5, -1.2, 0.9, -0.35], 0.03, [0.0, 0.0, 0.0, 0.0], "cloth", 0.03)
	for i in 9:
		r.tint(0.72, 0.70, 0.64)
		r.turned(Vector3(r.rng.randf_range(-0.9, 0.9), 0.006 + 0.03 * (i % 2), r.rng.randf_range(-1.3, -0.3)), [[0.0, 0.0], [0.07, 0.0], [0.125, 0.014], [0.07, 0.006], [0.0, 0.006]], "plastic", 12)


static func _piano(r: PlaceMesh) -> void:  # a baby grand; the player sits at -z
	var pts: Array = []
	for q: Array in [[-0.74, -0.35], [0.74, -0.35], [0.74, 0.35], [0.70, 0.75], [0.52, 0.98], [0.22, 1.10], [0.02, 1.28], [-0.18, 1.46], [-0.45, 1.52], [-0.68, 1.40], [-0.74, 1.15]]:
		pts.append(Vector2(q[0], q[1]))
	r.tint(0.045, 0.040, 0.038)
	for y: Array in [[0.62, 0.94]]:
		for i in pts.size():
			var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % pts.size()]
			r.face([Vector3(b.x, y[0], b.y), Vector3(a.x, y[0], a.y), Vector3(a.x, y[1], a.y), Vector3(b.x, y[1], b.y)], "wood", true)
	var flat := func(y: float, up: bool, mat: String) -> void:
		var f: Array = pts.map(func(v: Vector2) -> Vector3: return Vector3(v.x, y, v.y))
		if up:
			f.reverse()
		r.face(f, mat)
	flat.call(0.62, false, "wood")
	r.tint(0.46, 0.34, 0.16)
	flat.call(0.84, true, "wood")
	r.push(Vector3(-0.74, 0.94, 0.4), 0, 0, 52)  # the lid, propped open on its long straight side
	r.tint(0.045, 0.040, 0.038)
	r.face([Vector3(0, 0, -0.7), Vector3(0, 0, 1.0), Vector3(0.5, 0, 1.08), Vector3(0.9, 0, 0.75), Vector3(1.36, 0, 0.3), Vector3(1.46, 0, -0.7)], "wood", true)
	r.pop()
	r.pipe(Vector3(0.60, 0.9, 0.35), Vector3(0.13, 2.0, 0.35), 0.012, "wood", 5)
	for q: Array in [[-0.6, -0.2], [0.6, -0.2], [-0.35, 1.25]]:
		r.turned(Vector3(q[0], 0, q[1]), [[0.03, 0.0], [0.035, 0.06], [0.05, 0.10], [0.075, 0.62]], "wood", 10)
	r.box(Vector3(-0.74, 0.64, -0.62), Vector3(0.74, 0.70, -0.35), "wood")
	r.tint(0.74, 0.72, 0.66)
	r.box(Vector3(-0.62, 0.70, -0.60), Vector3(0.62, 0.725, -0.40), "plastic")
	r.tint(0.03)
	for i in 36:
		if i % 7 in [2, 6]:
			continue
		r.box(Vector3(-0.60 + i * 0.0345, 0.725, -0.53), Vector3(-0.585 + i * 0.0345, 0.74, -0.40), "plastic")
	for s: float in [-0.70, 0.66]:
		r.box(Vector3(s, 0.62, -0.62), Vector3(s + 0.05, 0.80, -0.35), "wood")
	r.solid(Vector3(0, 0.48, 0.25), Vector3(1.48, 0.96, 1.6))
	r.push(Vector3(0.1, 0, -1.05), 8)
	r.soft(Vector3(0, 0.47, 0), Vector3(0.72, 0.09, 0.36), 0.03, "vinyl")
	for q: Array in [[-0.3, -0.13], [0.3, -0.13], [-0.3, 0.13], [0.3, 0.13]]:
		r.pipe(Vector3(q[0], 0, q[1]), Vector3(q[0], 0.43, q[1]), 0.022, "wood", 6)
	r.solid(Vector3(0, 0.25, 0), Vector3(0.72, 0.5, 0.36))
	r.pop()
