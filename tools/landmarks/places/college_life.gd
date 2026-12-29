# PlaceCollegeLife - D-227 what ten people pile up when they live in a school for years. Eating: camp_counter {w} (a serving counter of lockers and door leaves, pots, chalk board), can_wall {w, rows}
# (a pyramid of eaten and uneaten cans), water_barrels {n}, milk_crates {n}. Sleeping: nook {color} (mattress on pallets, blanket, crate with a candle), sheet_wall {w, color} (bed sheets on a rope),
# rag_rug {w, d}, boots_row {n}, coat_hooks {n}, flue_stove (a small stove whose pipe leaves through the window: d = metres to the pane). Making: tool_board {w}. Children: kids_drawings {w, n}, card_fort, toys {rad}.
# For all: bunting {w, y} (school flags on a string), pallet_stage {w, d}.
# Green: pot_plant {kind: 0 rubber plant, 1 grass lily; in: pot | bucket | can; dead}. Front = -z, wall at +z, y 0 = floor. Depends on: PlaceMesh, college_rooms.gd (pot).
extends RefCounted

const Rooms := preload("res://tools/landmarks/places/college_rooms.gd")
const CRAYON := [[0.62, 0.12, 0.10], [0.14, 0.28, 0.58], [0.16, 0.42, 0.16], [0.80, 0.58, 0.10], [0.40, 0.20, 0.44], [0.10, 0.10, 0.10]]


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"camp_counter": _counter(r, o)
		"can_wall": _cans(r, o)
		"water_barrels": _barrels(r, o)
		"milk_crates": _crates(r, o)
		"nook": _nook(r, o)
		"sheet_wall": _sheets(r, o)
		"rag_rug": _rag_rug(r, o)
		"boots_row": _boots(r, o)
		"coat_hooks": _coats(r, o)
		"flue_stove": _flue(r, o)
		"tool_board": _tools(r, o)
		"kids_drawings": _drawings(r, o)
		"pot_plant": _pot_plant(r, o)
		"card_fort": _fort(r)
		"toys": _toys(r, o)
		"bunting": _bunting(r, o)
		"pallet_stage": _stage(r, o)
		_: return false
	r.plain()
	return true


# A piece of cloth out of a grid: at.call(i, j) = its point, i 0..n across, j 0..m down; round normals, seen from both sides.
static func cloth(r: PlaceMesh, n: int, m: int, at: Callable) -> void:
	var p: Array = []
	for i in n + 1:
		var row := PackedVector3Array()
		for j in m + 1:
			row.append(at.call(i, j))
		p.append(row)
	var nm := func(i: int, j: int) -> Vector3:
		return ((p[i][maxi(j - 1, 0)] - p[i][mini(j + 1, m)]) as Vector3).cross(p[mini(i + 1, n)][j] - p[maxi(i - 1, 0)][j]).normalized()
	var s := r.st("cloth")
	r.uv2 = Vector2.ZERO
	for side: float in [1.0, -1.0]:
		for i in n:
			for j in m:
				var q := [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]
				if side > 0.0:
					q = [q[0], q[2], q[1], q[3], q[5], q[4]]
				for e: Array in q:
					r.vert(s, p[e[0]][e[1]], nm.call(e[0], e[1]) * -side, Vector2(e[0] * 0.08, e[1] * 0.3))
				r.tris += 2


# --- eating ----------------------------------------------------------------------------------------------------------

static func _counter(r: PlaceMesh, o: Dictionary) -> void:  # w long, people queue at -z, the cook stands at +z
	var w := float(o.get("w", 5.0)); var h := 0.90
	var n := int(w / 0.92)
	for i in n:  # lockers laid on their backs' long side, doors to the queue
		var x := (i - (n - 1) * 0.5) * (w / n)
		r.vary([Color(0.16, 0.26, 0.38), Color(0.44, 0.13, 0.10), Color(0.16, 0.30, 0.22)][i % 3], 0.14)
		for y: float in [0.03, 0.445]:
			r.soft(Vector3(x, y + 0.2, 0), Vector3(w / n - 0.02, 0.40, 0.56), 0.008, "steel")
			for k in 4:
				r.tint(0.08)
				r.bx(Vector3(x - w / n * 0.32 + 0.02 * k, y + 0.2, -0.283), Vector3(0.006, 0.16, 0.003), "iron")
			r.tint(0.55)
			r.bx(Vector3(x + w / n * 0.30, y + 0.2, -0.292), Vector3(0.022, 0.09, 0.02), "chrome")
	for i in 2:  # two classroom doors make the top
		r.vary(Color(0.52, 0.38, 0.24), 0.10)
		r.soft(Vector3((i - 0.5) * w * 0.5, h - 0.02, -0.03 * i), Vector3(w * 0.5 - 0.01, 0.045, 0.78), 0.008, "wood")
		r.tint(0.5)
		r.turned(Vector3((i - 0.5) * w * 0.5 + w * 0.2, h, 0.24), [[0.0, 0.02], [0.028, 0.02], [0.034, 0.0]], "chrome", 10)
	for q: Array in [[-0.42, 0.21, 0.30], [-0.30, 0.17, 0.22], [0.02, 0.24, 0.36]]:
		r.push(Vector3(w * q[0], h + 0.003, 0.08))
		Rooms.pot(r, q[1], q[2])
		r.pop()
	for i in 5:  # stacks of bowls, no two alike
		var p := Vector3(w * 0.16 + 0.19 * i, h + 0.003, r.rng.randf_range(-0.08, 0.10))
		for j in r.rng.randi_range(3, 8):
			r.vary([Color(0.72, 0.69, 0.60), Color(0.30, 0.42, 0.50), Color(0.62, 0.42, 0.22)][(i + j / 3) % 3], 0.1)
			r.turned(p + Vector3(r.rng.randf_range(-0.004, 0.004), 0.021 * j, 0), [[0.04, 0.0], [0.08, 0.05], [0.074, 0.05], [0.035, 0.01]], "plastic", 11)
	r.tint(0.6)  # the spoons stand in a can
	r.can(Vector3(w * 0.42, h + 0.003, -0.16), 0.052, 0.13, 7, 30.0, false)
	for i in 9:
		var a := r.rng.randf() * TAU
		r.tint(0.6)
		r.pipe(Vector3(w * 0.42, h + 0.03, -0.16), Vector3(w * 0.42 + cos(a) * 0.06, h + 0.21, -0.16 + sin(a) * 0.06), 0.004, "chrome", 4)
	# two posts carry a rail with ladles and lids over the counter, and the board
	for x: float in [-w * 0.48, w * 0.48]:
		r.tint(0.24, 0.21, 0.19)
		r.pipe(Vector3(x, 0, 0.33), Vector3(x, 2.34, 0.33), 0.024, "rust", 8)
	r.pipe(Vector3(-w * 0.48, 2.02, 0.33), Vector3(w * 0.48, 2.02, 0.33), 0.017, "rust", 8)
	for i in 9:
		var x := -w * 0.40 + w * 0.10 * i + r.rng.randf_range(-0.05, 0.05); var l := r.rng.randf_range(0.24, 0.38)
		r.tint(0.55)
		r.pipe(Vector3(x, 2.01, 0.31), Vector3(x + 0.01, 2.01 - l, 0.31), 0.006, "chrome", 5)
		if i % 3 == 0:
			r.push(Vector3(x, 2.0 - l - 0.13, 0.31), 0, 90)
			r.turned(Vector3.ZERO, [[0.0, 0.03], [0.09, 0.018], [0.14, 0.0]], "steel", 14)
			r.pop()
		else:
			r.push(Vector3(x, 2.0 - l - 0.05, 0.29))
			r.turned(Vector3.ZERO, [[0.0, 0.0], [0.035, 0.012], [0.048, 0.05], [0.042, 0.05], [0.0, 0.01]], "chrome", 10)
			r.pop()
	r.push(Vector3(0, 2.36, 0.33))
	r.c3([0.42, 0.30, 0.19])
	r.box(Vector3(-0.98, -0.24, -0.02), Vector3(0.98, 0.24, 0.02), "wood")
	r.c3([0.075, 0.085, 0.08])
	r.box(Vector3(-0.94, -0.20, -0.026), Vector3(0.94, 0.20, -0.018), "paint")
	r.word("TODAY: CORN. TOMORROW: GUESS.", "rock_salt", 0.095, Vector3(0, 0.04, -0.028), 180.0, Color(0.80, 0.79, 0.72), -1.0, 0.002)
	r.word("one bowl. then the kids. then ask.", "rock_salt", 0.062, Vector3(0, -0.12, -0.028), 180.0, Color(0.74, 0.62, 0.30), -1.0, 0.002)
	r.pop()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.78))


static func _cans(r: PlaceMesh, o: Dictionary) -> void:  # a wall of cans, the top rows already eaten away
	var w := float(o.get("w", 2.0)); var rows := int(o.get("rows", 9))
	var c := 0.044; var n := int(w / (c * 2.0))
	for j in rows:
		var gone := maxi(0, int(n * (j - rows * 0.45) / (rows * 0.75)))
		for i in n - (j % 2) - gone:
			r.can(Vector3(-w * 0.5 + c + i * c * 2.0 + (c if j % 2 else 0.0), j * 0.116, -0.07 + r.rng.randf_range(-0.004, 0.004)), c * 0.96, 0.114, (i / 3 + j * 5) % 30, r.rng.randf() * 360.0, j >= rows * 0.45 or i > n - gone - 4)
	r.solid(Vector3(0, rows * 0.045, -0.07), Vector3(w, rows * 0.09, 0.12))


static func _barrels(r: PlaceMesh, o: Dictionary) -> void:  # blue barrels on a pallet, a hose, a bucket under the tap
	var n := int(o.get("n", 3))
	r.c3([0.44, 0.34, 0.23], 0.08)
	for i in 6:
		r.bx(Vector3(0, 0.125, -0.30 + 0.12 * i), Vector3(n * 0.62, 0.02, 0.095), "plank")
	for x in n + 1:
		r.bx(Vector3((x - n * 0.5) * 0.58, 0.06, 0), Vector3(0.09, 0.115, 0.70), "plank")
	for i in n:
		var p := Vector3((i - (n - 1) * 0.5) * 0.62, 0.137, r.rng.randf_range(-0.03, 0.03))
		r.vary(Color(0.10, 0.22, 0.42), 0.12)
		r.turned(p, [[0.0, 0.0], [0.26, 0.0], [0.285, 0.03], [0.285, 0.26], [0.297, 0.28], [0.285, 0.30], [0.285, 0.58], [0.297, 0.60], [0.285, 0.62], [0.285, 0.84], [0.26, 0.88], [0.0, 0.875]], "plastic", 18)
		r.tint(0.72)
		r.bx(p + Vector3(0, 0.45, -0.287), Vector3(0.24, 0.13, 0.004), "paint")
		r.word(["DRINK", "WASH", "ASK DEKE"][i % 3], "rock_salt", 0.05, p + Vector3(0, 0.45, -0.291), 180.0, Color(0.12, 0.12, 0.13), -1.0, 0.002)
		r.tint(0.6)
		r.pipe(p + Vector3(0, 0.12, -0.27), p + Vector3(0, 0.12, -0.36), 0.013, "chrome", 7)
		r.bx(p + Vector3(0, 0.15, -0.33), Vector3(0.05, 0.012, 0.012), "chrome")
	r.tint(0.5)
	r.turned(Vector3(-(n - 1) * 0.31, 0, -0.52), [[0.0, 0.01], [0.11, 0.01], [0.145, 0.27], [0.152, 0.27], [0.115, 0.0]], "steel", 14)
	r.col = Color(0.20, 0.27, 0.29)
	r.turned(Vector3(-(n - 1) * 0.31, 0.19, -0.52), [[0.0, 0.0], [0.13, 0.0]], "glass", 12)
	r.solid(Vector3(0, 0.5, 0), Vector3(n * 0.62, 1.0, 0.66))


static func _crates(r: PlaceMesh, o: Dictionary) -> void:  # stacked milk crates as shelves: books, cans, jars, a jumper
	var n := int(o.get("n", 6)); var cols := int(o.get("cols", 3)); var s := 0.34
	for i in n:
		var at := Vector3((i % cols - (cols - 1) * 0.5) * (s + 0.012) + r.rng.randf_range(-0.01, 0.01), (i / cols) * (s + 0.004), -0.18)
		r.push(at, r.rng.randf_range(-3, 3))
		var c: Color = [Color(0.12, 0.22, 0.42), Color(0.46, 0.12, 0.09), Color(0.14, 0.30, 0.18), Color(0.58, 0.40, 0.10)][r.rng.randi() % 4]
		r.vary(c, 0.12)
		var b := s * 0.5
		for y: float in [0.0, 0.10, 0.20, 0.30]:  # the lattice: open to the front
			for x: float in [-b, b - 0.012]:
				r.box(Vector3(x, y, -b), Vector3(x + 0.012, y + 0.04, b), "plastic")
			r.box(Vector3(-b, y, b - 0.012), Vector3(b, y + 0.04, b), "plastic")
		r.box(Vector3(-b, 0, -b), Vector3(b, 0.012, b), "plastic"); r.box(Vector3(-b, s - 0.012, -b), Vector3(b, s, b), "plastic")
		for x: float in [-b, b - 0.022]:
			for z: float in [-b, b - 0.022]:
				r.box(Vector3(x, 0, z), Vector3(x + 0.022, s, z + 0.022), "plastic")
		match i % 4:
			0: Rooms.books(r, s * 0.86, 0.012, 0.0, 0.8)
			1:
				for k in 3:
					r.can(Vector3(-0.10 + 0.10 * k, 0.012, r.rng.randf_range(-0.05, 0.05)), 0.042, 0.11, r.rng.randi() % 30, r.rng.randf() * 360.0)
			2:
				for k in 3:
					r.vary([Color(0.40, 0.18, 0.14), Color(0.24, 0.30, 0.40), Color(0.52, 0.48, 0.36)][k], 0.12)
					r.soft(Vector3(0, 0.045 + 0.06 * k, 0), Vector3(0.28, 0.06, 0.26), 0.025, "cloth", r.rng.randf_range(-5, 5))
			_:
				for k in 2:
					r.col = Color(0.42, 0.46, 0.36)
					r.turned(Vector3(-0.07 + 0.14 * k, 0.012, 0), [[0.0, 0.0], [0.045, 0.0], [0.048, 0.10], [0.035, 0.125], [0.036, 0.14], [0.0, 0.14]], "glass", 10)
					r.vary(Color(0.50, 0.30, 0.10), 0.2)
					r.turned(Vector3(-0.07 + 0.14 * k, 0.018, 0), [[0.0, 0.0], [0.040, 0.0], [0.042, 0.07], [0.0, 0.07]], "cloth", 9)
		r.pop()
	r.solid(Vector3(0, s * ceilf(float(n) / cols) * 0.5, -0.18), Vector3(cols * s, s * ceilf(float(n) / cols), s))


# --- sleeping --------------------------------------------------------------------------------------------------------

static func _nook(r: PlaceMesh, o: Dictionary) -> void:  # somebody's own two metres: head at +z, the crate beside it at +x
	var c: Array = o.get("color", [0.36, 0.40, 0.26])
	for x: float in [-0.44, 0.0, 0.44]:
		r.c3([0.46, 0.36, 0.25], 0.1)
		r.bx(Vector3(x, 0.05, 0), Vector3(0.09, 0.10, 1.96), "plank")
	for i in 9:
		r.c3([0.48, 0.37, 0.25], 0.12)
		r.bx(Vector3(0, 0.112, -0.92 + 0.23 * i), Vector3(1.0, 0.022, 0.13), "plank", r.rng.randf_range(-1, 1))
	r.vary(Color(0.60, 0.57, 0.49), 0.06)
	r.soft(Vector3(0, 0.21, 0), Vector3(0.94, 0.17, 1.90), 0.05, "cloth")
	r.c3(c, 0.08)
	r.drape([-0.48, -0.96, 0.48, 0.34], 0.325, [r.rng.randf_range(0.14, 0.24), r.rng.randf_range(0.08, 0.26), 0.16, 0.0], "cloth", 0.030)
	r.vary(Color(c[0] * 1.5, c[1] * 1.4, c[2] * 1.4), 0.1)  # its end turned back
	r.soft(Vector3(0, 0.335, 0.38), Vector3(0.97, 0.045, 0.24), 0.02, "cloth", r.rng.randf_range(-4, 4))
	r.vary(Color(0.68, 0.65, 0.56), 0.08)
	r.soft(Vector3(r.rng.randf_range(-0.06, 0.06), 0.35, 0.72), Vector3(0.58, 0.13, 0.36), 0.055, "cloth", r.rng.randf_range(-12, 12))
	r.push(Vector3(0.76, 0, 0.72), r.rng.randf_range(-6, 6))
	r.c3([0.50, 0.37, 0.22], 0.1)
	for y: float in [0.03, 0.17, 0.31]:
		for z: float in [-0.19, 0.19]:
			r.bx(Vector3(0, y + 0.05, z), Vector3(0.42, 0.10, 0.014), "plank")
		for x: float in [-0.205, 0.205]:
			r.bx(Vector3(x, y + 0.05, 0), Vector3(0.014, 0.10, 0.38), "plank")
	r.bx(Vector3(0, 0.418, 0), Vector3(0.44, 0.016, 0.42), "plank")
	r.tint(0.6)  # a candle in a lid, a book, a mug
	r.turned(Vector3(-0.1, 0.427, 0.08), [[0.0, 0.004], [0.055, 0.004], [0.058, 0.018], [0.061, 0.0]], "steel", 12)
	r.vary(Color(0.80, 0.74, 0.58), 0.05)
	r.turned(Vector3(-0.1, 0.43, 0.08), [[0.0, 0.0], [0.032, 0.0], [0.024, 0.02], [0.022, 0.09], [0.012, 0.085], [0.0, 0.088]], "plastic", 10)
	r.col = Color(1.0, 0.66, 0.26)
	r.turned(Vector3(-0.1, 0.522, 0.08), [[0.0, 0.0], [0.007, 0.008], [0.005, 0.02], [0.0, 0.034]], "lamp", 7)
	for k in 2:
		r.vary([Color(0.40, 0.12, 0.10), Color(0.16, 0.26, 0.32)][k], 0.15)
		r.bx(Vector3(0.09, 0.44 + 0.028 * k, -0.04), Vector3(0.14, 0.026, 0.20), "cloth", r.rng.randf_range(-20, 20))
	r.pop()
	r.solid(Vector3(0, 0.16, 0), Vector3(1.0, 0.32, 1.96)); r.solid(Vector3(0.76, 0.21, 0.72), Vector3(0.44, 0.42, 0.42))


static func _sheets(r: PlaceMesh, o: Dictionary) -> void:  # bed sheets on a rope, w long: walls of a room without walls
	var w := float(o.get("w", 2.4)); var top := float(o.get("h", 2.1)); var base: Array = o.get("color", [0.58, 0.55, 0.47])
	r.tint(0.45)
	r.tube(PackedVector3Array([Vector3(-w * 0.5, top + 0.06, 0), Vector3(0, top, 0), Vector3(w * 0.5, top + 0.06, 0)]), 0.006, "rubber", 5)
	for x: float in [-w * 0.5, w * 0.5]:
		r.tint(0.26, 0.23, 0.20)
		r.pipe(Vector3(x, 0, 0), Vector3(x, top + 0.10, 0), 0.02, "rust", 7)
		r.turned(Vector3(x, 0, 0), [[0.0, 0.05], [0.13, 0.05], [0.14, 0.0]], "block", 10)
	var n := maxi(1, int(w / 1.3)); var pc := w / n
	for s in n:
		var c: Color = Color(base[0], base[1], base[2]) if s % 2 == 0 else Color(base[2] * 0.9, base[0] * 0.75, base[0] * 0.85)
		r.vary(c, 0.10)
		var a := -w * 0.5 + pc * s + 0.03; var ph := r.rng.randf() * 9.0; var hem := r.rng.randf_range(0.10, 0.34); var k := 30
		var p := func(i: int, j: int) -> Vector3:
			var u := float(i) / k; var v := float(j) / 4.0
			return Vector3(a + (pc - 0.06) * u, lerpf(top + 0.05 * absf(2.0 * (a + pc * u) / w), hem + 0.03 * sin(u * 7.0 + ph), v), 0.05 * sin(u * 26.0 + ph + v * 0.6) * (0.35 + 0.65 * v) + 0.02 * sin(u * 9.0))
		cloth(r, k, 4, p)
		for i in 4:
			r.c3([0.56, 0.42, 0.26])
			r.bx((p.call(int((i + 0.5) * k / 4.0), 0) as Vector3) + Vector3(0, 0.0, 0), Vector3(0.012, 0.07, 0.03), "wood")


static func _rag_rug(r: PlaceMesh, o: Dictionary) -> void:  # plaited from old shirts, an oval of rings
	var w := float(o.get("w", 2.2)) * 0.5; var d := float(o.get("d", 1.5)) * 0.5; var n := 11
	var pal := [Color(0.42, 0.14, 0.11), Color(0.56, 0.51, 0.40), Color(0.17, 0.24, 0.34), Color(0.46, 0.33, 0.13), Color(0.24, 0.30, 0.20)]
	for i in n:
		var u0 := float(i) / n; var u1 := float(i + 1) / n
		r.vary(pal[(i * 2 + r.rng.randi() % 2) % 5], 0.12)
		for a in 28:
			var t0 := TAU * a / 28.0; var t1 := TAU * (a + 1) / 28.0
			var y0 := 0.014 + 0.004 * sin(i * 3.0 + a * 0.6); var e := 0.0 if i < n - 1 else -0.012
			var q := [Vector3(cos(t0) * w * u0, y0, sin(t0) * d * u0), Vector3(cos(t1) * w * u0, y0, sin(t1) * d * u0), Vector3(cos(t1) * w * u1, y0 + e, sin(t1) * d * u1), Vector3(cos(t0) * w * u1, y0 + e, sin(t0) * d * u1)]
			r.face([q[1], q[0], q[3], q[2]] if i > 0 else [q[0], q[3], q[2]], "cloth")


static func _boots(r: PlaceMesh, o: Dictionary) -> void:  # pairs of boots along a wall, on a strip of carpet
	var n := int(o.get("n", 6))
	r.vary(Color(0.24, 0.21, 0.18), 0.1)
	r.box(Vector3(-n * 0.16 - 0.1, 0, -0.42), Vector3(n * 0.16 + 0.1, 0.012, -0.02), "cloth")
	for i in n:
		var c: Color = [Color(0.20, 0.13, 0.08), Color(0.10, 0.10, 0.10), Color(0.34, 0.24, 0.13), Color(0.36, 0.10, 0.08), Color(0.16, 0.20, 0.14)][r.rng.randi() % 5]
		var s := r.rng.randf_range(0.72, 1.06); var tall := r.rng.randf_range(0.12, 0.28)
		for f: float in [-0.055, 0.055]:
			r.push(Vector3((i - (n - 1) * 0.5) * 0.32 + f * s, 0.012, -0.22 + r.rng.randf_range(-0.03, 0.03)), r.rng.randf_range(-9, 9), 0, 0)
			r.tint(0.07)
			r.soft(Vector3(0, 0.014 * s, -0.02), Vector3(0.095, 0.028, 0.29) * s, 0.012, "rubber")
			r.vary(c, 0.12)
			r.soft(Vector3(0, 0.055 * s, -0.09 * s), Vector3(0.088, 0.075, 0.15) * s, 0.034, "vinyl")
			r.turned(Vector3(0, 0.03, 0.055 * s), [[0.046 * s, 0.0], [0.045 * s, tall * 0.5], [0.052 * s, tall + 0.03], [0.044 * s, tall + 0.03], [0.036 * s, 0.05]], "vinyl", 10)
			r.pop()


static func _coats(r: PlaceMesh, o: Dictionary) -> void:  # a rail of hooks: coats, a satchel, a hat, one gas mask
	var n := int(o.get("n", 6)); var gap := 0.30
	r.c3([0.44, 0.32, 0.20])
	r.box(Vector3(-n * gap * 0.5, 1.62, -0.025), Vector3(n * gap * 0.5, 1.74, 0), "wood")
	for i in n:
		var x := (i - (n - 1) * 0.5) * gap
		r.tint(0.45)
		r.tube(PackedVector3Array([Vector3(x, 1.69, -0.02), Vector3(x, 1.665, -0.07), Vector3(x, 1.71, -0.09)]), 0.006, "iron", 5)
		var kind := (i + int(o.get("from", 0))) % 5
		if kind == 4:
			r.vary(Color(0.30, 0.25, 0.16), 0.1)  # the hat
			r.push(Vector3(x, 1.66, -0.10), 0, -68)
			r.turned(Vector3.ZERO, [[0.17, 0.0], [0.09, 0.012], [0.085, 0.09], [0.05, 0.115], [0.0, 0.11]], "cloth", 14)
			r.pop()
			continue
		if kind == 2:
			r.vary(Color(0.34, 0.31, 0.20), 0.1)  # the satchel
			r.tube(PackedVector3Array([Vector3(x - 0.10, 1.12, -0.09), Vector3(x, 1.69, -0.08), Vector3(x + 0.10, 1.12, -0.09)]), 0.009, "cloth", 5)
			r.soft(Vector3(x, 1.02, -0.10), Vector3(0.32, 0.26, 0.12), 0.03, "cloth", r.rng.randf_range(-4, 4))
			r.soft(Vector3(x, 1.08, -0.166), Vector3(0.33, 0.16, 0.012), 0.006, "cloth")
			continue
		r.vary([Color(0.26, 0.28, 0.18), Color(0.18, 0.21, 0.27), Color.WHITE, Color(0.40, 0.22, 0.12)][kind], 0.12)
		var l := r.rng.randf_range(0.72, 1.05); var ph := r.rng.randf() * 6.0
		var ring := func(v: float, k: int) -> Vector3:  # narrow at the hook, wide folds below
			var a := PI * k / 12.0; var half := lerpf(0.05, 0.22, minf(1.0, v * 3.2)) * (1.0 + 0.12 * v)
			return Vector3(x - cos(a) * half, 1.68 - l * v, -0.02 - sin(a) * (0.05 + 0.10 * minf(1.0, v * 3.0)) * (1.0 + 0.16 * sin(k * 2.4 + ph)))
		cloth(r, 12, 7, func(i: int, j: int) -> Vector3: return ring.call(j / 7.0, i))
		for f: float in [-1.0, 1.0]:  # its sleeves
			r.tube(PackedVector3Array([Vector3(x + f * 0.13, 1.56, -0.09), Vector3(x + f * 0.215, 1.30, -0.12), Vector3(x + f * 0.21, 1.02, -0.11)]), 0.048, "cloth", 8)


static func _flue(r: PlaceMesh, o: Dictionary) -> void:  # a stove of a paint drum, its pipe through a tin sheet where a pane was
	var d := float(o.get("d", 0.8)); var y := float(o.get("y", 2.25))
	for i in 3:
		r.tint(0.40, 0.24, 0.17)
		r.bx(Vector3(-0.24 + 0.24 * i, 0.035, 0), Vector3(0.225, 0.07, 0.62), "brick")
	r.tint(0.22, 0.17, 0.14)
	for q: Array in [[-0.16, -0.16], [0.16, -0.16], [-0.16, 0.16], [0.16, 0.16]]:
		r.pipe(Vector3(q[0], 0.07, q[1]), Vector3(q[0] * 0.8, 0.24, q[1] * 0.8), 0.016, "iron", 6)
	r.turned(Vector3(0, 0.22, 0), [[0.0, 0.0], [0.21, 0.0], [0.225, 0.03], [0.225, 0.26], [0.235, 0.275], [0.225, 0.29], [0.225, 0.52], [0.20, 0.55], [0.0, 0.55]], "rust", 18)
	r.tint(0.14)
	r.box(Vector3(-0.10, 0.32, -0.245), Vector3(0.10, 0.50, -0.215), "iron")
	r.col = Color(1.0, 0.40, 0.09)
	for k in 3:
		r.box(Vector3(-0.075, 0.345 + 0.045 * k, -0.249), Vector3(0.075, 0.363 + 0.045 * k, -0.244), "lamp")
	r.tint(0.30, 0.26, 0.23)
	r.pipe(Vector3(0, 0.76, 0.08), Vector3(0, y, 0.08), 0.062, "rust", 12)
	r.pipe(Vector3(0, y, 0.02), Vector3(0, y + 0.05, d + 0.55), 0.062, "rust", 12)
	r.pipe(Vector3(0, y, d + 0.52), Vector3(0, y + 0.85, d + 0.52), 0.062, "rust", 12)
	r.turned(Vector3(0, y + 0.90, d + 0.52), [[0.13, 0.0], [0.03, 0.09], [0.0, 0.09]], "rust", 12)
	for p: Vector3 in [Vector3(0, 1.3, 0.08), Vector3(0, y, d * 0.5)]:
		r.tint(0.45)
		if p.z < 0.1:
			r.turned(p, [[0.066, 0.0], [0.069, 0.01], [0.069, 0.03], [0.066, 0.04]], "chrome", 12)
	r.tint(0.5)
	r.box(Vector3(-0.64, y - 0.42, d - 0.06), Vector3(0.64, y + 0.42, d - 0.04), "corrugated")
	r.push(Vector3(0.05, 0.77, -0.05))
	Rooms.pot(r, 0.11, 0.13)
	r.pop()
	for i in 7:
		r.vary(Color(0.42, 0.29, 0.18), 0.2)
		r.push(Vector3(0.52 + 0.12 * (i % 4) + 0.06 * (i / 4), 0.06 + 0.10 * (i / 4), 0.05), 0, 90)
		r.turned(Vector3(0, -0.2, 0), [[0.0, 0.0], [0.055, 0.0], [0.055, 0.40], [0.0, 0.40]], "wood", 7)
		r.pop()
	r.solid(Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.6)); r.solid(Vector3(0.7, 0.12, 0.05), Vector3(0.48, 0.24, 0.42))


# --- making and growing ----------------------------------------------------------------------------------------------

static func _tools(r: PlaceMesh, o: Dictionary) -> void:  # a board of hooks, every tool with its painted outline; the missing ones have a name on them
	var w := float(o.get("w", 2.4)); var y0 := 1.05; var y1 := 2.05
	r.c3([0.50, 0.40, 0.28])
	r.box(Vector3(-w * 0.5, y0, -0.03), Vector3(w * 0.5, y1, 0), "plank")
	var n := int(w / 0.21)
	for i in n:
		for row in 2:
			var p := Vector3(-w * 0.5 + 0.12 + i * 0.21, y1 - 0.12 - 0.46 * row, -0.034); var l := r.rng.randf_range(0.22, 0.36)
			r.tint(0.70)
			r.bx(p + Vector3(0, -l * 0.5, 0.002), Vector3(0.075, l + 0.03, 0.002), "paint")
			if r.rng.randf() < 0.16:
				continue
			var m := (i * 2 + row + r.rng.randi() % 2) % 5
			if m == 0:  # a spanner
				r.tint(0.52)
				r.bx(p + Vector3(0, -l * 0.5, -0.008), Vector3(0.022, l * 0.8, 0.008), "chrome")
				for s: float in [0.06, 0.94]:
					r.bx(p + Vector3(0, -l * s, -0.008), Vector3(0.05, 0.045, 0.010), "chrome", 0, 0, 20)
			elif m == 1:  # a hammer
				r.vary(Color(0.50, 0.34, 0.18), 0.15)
				r.pipe(p + Vector3(0, -0.02, -0.016), p + Vector3(0, -l, -0.016), 0.012, "wood", 7)
				r.tint(0.34)
				r.soft(p + Vector3(0, -0.02, -0.018), Vector3(0.11, 0.032, 0.032), 0.006, "iron")
			elif m == 2:  # a screwdriver
				r.vary([Color(0.60, 0.12, 0.08), Color(0.70, 0.50, 0.08)][i % 2], 0.1)
				r.turned(p + Vector3(0, -0.10, -0.016), [[0.0, 0.0], [0.012, 0.0], [0.016, 0.05], [0.014, 0.095], [0.0, 0.10]], "plastic", 8)
				r.tint(0.6)
				r.pipe(p + Vector3(0, -0.10, -0.016), p + Vector3(0, -l, -0.016), 0.0045, "chrome", 5)
			elif m == 3:  # pliers
				r.vary(Color(0.16, 0.26, 0.44), 0.1)
				for s: float in [-1.0, 1.0]:
					r.tube(PackedVector3Array([p + Vector3(0, -0.07, -0.012), p + Vector3(s * 0.026, -0.14, -0.012), p + Vector3(s * 0.018, -l, -0.012)]), 0.008, "plastic", 6)
				r.tint(0.45)
				r.bx(p + Vector3(0, -0.04, -0.012), Vector3(0.034, 0.075, 0.014), "iron")
			else:  # a file
				r.vary(Color(0.46, 0.31, 0.17), 0.12)
				r.turned(p + Vector3(0, -0.10, -0.014), [[0.0, 0.0], [0.011, 0.0], [0.014, 0.05], [0.0, 0.10]], "wood", 7)
				r.tint(0.28)
				r.bx(p + Vector3(0, -0.10 - (l - 0.1) * 0.5, -0.014), Vector3(0.024, l - 0.1, 0.006), "iron")


static func _drawings(r: PlaceMesh, o: Dictionary) -> void:  # crayon on the backs of exam papers, taped to a wall at a child's height
	var w := float(o.get("w", 2.0)); var y := float(o.get("y", 1.25)); var n := int(o.get("n", 9))
	for i in n:
		var land := r.rng.randf() < 0.6; var big := 1.41 if r.rng.randf() < 0.45 else 1.0; var sx := (0.297 if land else 0.21) * big; var sy := (0.21 if land else 0.297) * big
		r.push(Vector3(-w * 0.5 + w * (i + 0.5) / n + r.rng.randf_range(-0.03, 0.03), y + (0.17 if i % 2 else -0.17) + r.rng.randf_range(-0.05, 0.05), -0.002 - 0.0004 * i), 0, 0, r.rng.randf_range(-7, 7))
		r.vary([Color(0.90, 0.88, 0.80), Color(0.88, 0.86, 0.80), Color(0.84, 0.70, 0.30), Color(0.52, 0.68, 0.78), Color(0.80, 0.52, 0.44)][r.rng.randi() % 5], 0.04)
		r.box(Vector3(-sx * 0.5, -sy * 0.5, -0.0015), Vector3(sx * 0.5, sy * 0.5, 0), "plastic")
		r.vary(Color(0.66, 0.60, 0.44), 0.08)
		for s: float in [-1.0, 1.0]:
			r.bx(Vector3(s * sx * 0.44, sy * 0.47, -0.002), Vector3(0.045, 0.018, 0.001), "plastic", 0, 0, s * 40)
		var ink := func(k: int) -> void: r.c3(CRAYON[k % 6], 0.12)
		var line := func(a: Vector2, b: Vector2, t: float) -> void:
			var m := (a + b) * 0.5
			r.bx(Vector3(m.x, m.y, -0.0022), Vector3(a.distance_to(b) + t, t * 1.7, 0.0008), "paint", 0, 0, rad_to_deg((b - a).angle()))
		ink.call(2)  # the ground
		for k in 7:
			line.call(Vector2(-sx * 0.42 + sx * 0.14 * k, -sy * 0.40), Vector2(-sx * 0.36 + sx * 0.14 * k, -sy * 0.33), 0.004)
		var kind := i % 4
		if kind == 0:  # a house
			var h := sy * 0.28; var x0 := -sx * 0.30; var x1 := sx * 0.02; var b := -sy * 0.36
			ink.call(i)
			for q: Array in [[Vector2(x0, b), Vector2(x0, b + h)], [Vector2(x1, b), Vector2(x1, b + h)], [Vector2(x0, b + h), Vector2(x1, b + h)], [Vector2(x0 - 0.01, b + h), Vector2((x0 + x1) * 0.5, b + h * 1.7)], [Vector2(x1 + 0.01, b + h), Vector2((x0 + x1) * 0.5, b + h * 1.7)], [Vector2(x0 + 0.03, b), Vector2(x0 + 0.03, b + h * 0.55)], [Vector2(x0 + 0.05, b), Vector2(x0 + 0.05, b + h * 0.55)]]:
				line.call(q[0], q[1], 0.005)
		elif kind == 2:  # corn, very tall
			for k in 4:
				ink.call(2)
				line.call(Vector2(-sx * 0.32 + 0.045 * k, -sy * 0.36), Vector2(-sx * 0.32 + 0.045 * k, sy * 0.12), 0.005)
				ink.call(3)
				line.call(Vector2(-sx * 0.32 + 0.045 * k, sy * 0.02), Vector2(-sx * 0.32 + 0.045 * k, sy * 0.16), 0.013)
		var people := r.rng.randi_range(1, 3) if kind != 1 else 4
		for k in people:  # everybody who eats here, hands up
			var x := sx * 0.36 - 0.045 * k; var s := sy * (0.34 - 0.05 * (k % 3)); var b := -sy * 0.36
			ink.call(i + k + 1)
			for q: Array in [[Vector2(x, b + s * 0.35), Vector2(x, b + s * 0.8)], [Vector2(x, b + s * 0.35), Vector2(x - 0.012, b)], [Vector2(x, b + s * 0.35), Vector2(x + 0.012, b)], [Vector2(x, b + s * 0.65), Vector2(x - 0.017, b + s * 0.85)], [Vector2(x, b + s * 0.65), Vector2(x + 0.017, b + s * 0.85)]]:
				line.call(q[0], q[1], 0.004)
			for a in 6:
				line.call(Vector2(x, b + s * 0.95) + Vector2.from_angle(TAU * a / 6.0) * 0.011, Vector2(x, b + s * 0.95) + Vector2.from_angle(TAU * (a + 1) / 6.0) * 0.011, 0.0035)
		ink.call(3)  # the sun is always in a corner
		for a in 8:
			var c := Vector2(-sx * 0.40, sy * 0.36)
			line.call(c, c + Vector2.from_angle(TAU * a / 8.0) * 0.028, 0.006)
		r.pop()


static func _pot_plant(r: PlaceMesh, o: Dictionary) -> void:  # alive because somebody waters it: bent leaves with a fold, not three triangles
	var kind := int(o.get("kind", 0)); var y := 0.30; var held := str(o.get("in", "pot"))
	if held == "bucket":
		r.tint(0.52)
		r.turned(Vector3.ZERO, [[0.0, 0.0], [0.13, 0.0], [0.165, 0.30], [0.172, 0.30], [0.16, 0.27], [0.0, 0.27]], "steel", 16)
		r.tube(PackedVector3Array([Vector3(-0.165, 0.29, 0), Vector3(-0.12, 0.23, -0.14), Vector3(0.12, 0.23, -0.14), Vector3(0.165, 0.29, 0)]), 0.004, "iron", 4)
		y = 0.27
	elif held == "can":
		r.can(Vector3.ZERO, 0.075, 0.17, r.rng.randi() % 30, r.rng.randf() * 360.0, false)
		y = 0.15
	else:
		r.c3(o.get("pot", [0.46, 0.25, 0.16]), 0.08)
		r.turned(Vector3.ZERO, [[0.0, 0.0], [0.13, 0.0], [0.17, 0.26], [0.185, 0.265], [0.185, 0.32], [0.16, 0.32], [0.155, 0.28], [0.0, 0.28]], "stone", 20)
		y = 0.28
	r.tint(0.13, 0.09, 0.06)
	r.turned(Vector3(0, y - 0.002, 0), [[0.0, 0.012], [0.07 if held == "can" else 0.155, 0.0]], "cloth", 14)
	var leaf := func(p0: Vector3, d: Vector3, L: float, half: float, bend: float, fold: float) -> void:  # base, direction out, length, half width, how far its tip falls, V of its middle
		var side := Vector3(-d.z, 0, d.x).normalized(); var n := 6; var last: Array = []
		for i in n + 1:
			var u := float(i) / n
			var m := p0 + d * L * u - Vector3.UP * bend * u * u
			var h := half * sin(PI * pow(clampf(u * 0.97 + 0.03, 0, 1), 0.8)) if kind == 0 else half * (1.0 - u * u * 0.95)
			var row: Array = [m - side * h + Vector3.UP * h * fold, m, m + side * h + Vector3.UP * h * fold]
			if i > 0:
				for s in 2:
					r.face([last[s], row[s], row[s + 1], last[s + 1]], "vinyl" if kind == 0 else "cloth", true)
			last = row
	if kind == 0:  # a rubber plant: two or three stems, broad dark leaves up them
		for st in 3:
			var a0 := TAU * st / 3.0 + r.rng.randf(); var top := r.rng.randf_range(0.75, 1.25) * float(o.get("h", 1.0)); var lean := Vector3(cos(a0), 0, sin(a0)) * 0.14
			r.vary(Color(0.30, 0.24, 0.15), 0.1)
			r.tube(PackedVector3Array([Vector3(cos(a0) * 0.04, y, sin(a0) * 0.04), lean * 0.6 + Vector3.UP * (y + top * 0.5), lean + Vector3.UP * (y + top)]), 0.010, "wood", 6)
			var n := int(top * 11.0)
			for i in n:
				var u := 0.22 + 0.78 * i / n; var a := a0 + i * 2.4; var out := Vector3(cos(a), lerpf(0.25, 1.1, u), sin(a)).normalized()
				r.vary(Color(0.085, 0.17, 0.065).lerp(Color(0.24, 0.33, 0.10), pow(u, 4.0)) if r.rng.randf() > (1.1 if o.has("dead") else 0.08) else Color(0.36, 0.25, 0.10), 0.16)
				leaf.call(lean * u + Vector3.UP * (y + top * u), out, r.rng.randf_range(0.17, 0.27), r.rng.randf_range(0.042, 0.062), r.rng.randf_range(0.03, 0.12), 0.35)
	else:  # a grass lily: long thin arcs over the rim, two runners with young ones
		for i in 46 if held != "can" else 26:
			var a := i * 2.4; var out := Vector3(cos(a), r.rng.randf_range(0.7, 2.2), sin(a)).normalized(); var L := r.rng.randf_range(0.24, 0.46) * (0.6 if held == "can" else 1.0)
			r.vary(Color(0.30, 0.42, 0.14) if i % 3 else Color(0.52, 0.56, 0.32), 0.14)
			leaf.call(Vector3(cos(a), 0, sin(a)) * 0.03 + Vector3.UP * y, out, L, 0.009, L * r.rng.randf_range(0.5, 1.15), 0.5)
	if held != "can":
		r.solid(Vector3(0, 0.3, 0), Vector3(0.36, 0.6, 0.36))


# --- children and feasts ---------------------------------------------------------------------------------------------

static func _fort(r: PlaceMesh) -> void:  # a castle of cartons, 2.4 x 1.9: a gate, a tower, a flag, no adults
	var wall := func(a: Vector3, b: Vector3, h: float) -> void:
		var d := (b - a).normalized(); var n := int(a.distance_to(b) / 0.42); var yaw := rad_to_deg(atan2(-d.z, d.x))
		for i in n:
			for j in int(h / 0.36):
				r.c3([0.50, 0.37, 0.23], 0.13)
				var p := a + d * (0.42 * (i + 0.5) + (0.08 if j % 2 else 0.0)) + Vector3.UP * (0.18 + 0.36 * j)
				r.soft(p, Vector3(0.41, 0.355, 0.30), 0.008, "cloth", yaw + r.rng.randf_range(-4, 4))
				r.c3([0.62, 0.52, 0.34], 0.05)
				r.bx(p + Vector3.UP * 0.1785, Vector3(0.41, 0.002, 0.05), "plastic", yaw)
			if i % 2 == 0:  # battlements
				r.c3([0.50, 0.37, 0.23], 0.13)
				r.soft(a + d * (0.42 * (i + 0.5)) + Vector3.UP * (0.36 * int(h / 0.36) + 0.08), Vector3(0.24, 0.16, 0.26), 0.008, "cloth", yaw)
	wall.call(Vector3(-1.2, 0, -0.8), Vector3(-0.36, 0, -0.8), 0.75)
	wall.call(Vector3(0.36, 0, -0.8), Vector3(1.2, 0, -0.8), 0.75)
	wall.call(Vector3(-1.05, 0, 0.8), Vector3(-1.05, 0, -0.6), 0.75)
	wall.call(Vector3(1.05, 0, 0.8), Vector3(1.05, 0, -0.6), 1.1)
	r.c3([0.47, 0.34, 0.21])
	r.soft(Vector3(0, 0.90, -0.8), Vector3(0.86, 0.26, 0.28), 0.01, "cloth", 0, 0, 1.5)
	r.word("NO GROWN UPS", "rock_salt", 0.085, Vector3(0, 0.90, -0.945), 180.0, Color(0.50, 0.10, 0.08), -1.0, 0.002)
	r.c3([0.46, 0.35, 0.22])
	r.pipe(Vector3(1.05, 1.0, -0.45), Vector3(1.05, 1.95, -0.45), 0.012, "wood", 6)
	r.c3([0.17, 0.27, 0.42])
	cloth(r, 6, 2, func(i: int, j: int) -> Vector3: return Vector3(1.05 + 0.07 * i, 1.92 - 0.14 * j - 0.01 * i, -0.45 + 0.03 * sin(i * 1.3)))
	r.c3([0.44, 0.30, 0.24], 0.1)
	r.soft(Vector3(0, 0.05, 0.15), Vector3(1.5, 0.09, 1.1), 0.04, "cloth", 4)
	r.solid(Vector3(-0.78, 0.4, -0.8), Vector3(0.86, 0.8, 0.32)); r.solid(Vector3(0.78, 0.5, -0.8), Vector3(0.86, 1.0, 0.32))
	r.solid(Vector3(-1.05, 0.4, 0.1), Vector3(0.32, 0.8, 1.5)); r.solid(Vector3(1.05, 0.55, 0.1), Vector3(0.32, 1.1, 1.5))


static func _toys(r: PlaceMesh, o: Dictionary) -> void:  # blocks, a train on its rails, a ball, small chairs round it all
	var rad := float(o.get("rad", 1.1))
	for i in 24:
		var a := r.rng.randf() * TAU; var q := sqrt(r.rng.randf()) * rad; var s := r.rng.randf_range(0.035, 0.06)
		r.c3(CRAYON[r.rng.randi() % 5], 0.2)
		r.soft(Vector3(cos(a) * q, s * 0.5, sin(a) * q), Vector3(s * (1.0 + r.rng.randi() % 2), s, s), 0.004, "wood", r.rng.randf() * 360)
	for i in 5:  # a tower that still stands
		r.c3(CRAYON[(i * 2) % 5], 0.15)
		r.soft(Vector3(0.3 + r.rng.randf_range(-0.006, 0.006), 0.03 + 0.06 * i, -0.2), Vector3(0.062, 0.058, 0.062), 0.004, "wood", r.rng.randf_range(-16, 16))
	for i in 24:
		var a0 := TAU * i / 24.0; var a1 := TAU * (i + 1) / 24.0
		for q: float in [rad * 0.62, rad * 0.62 + 0.05]:
			r.c3([0.56, 0.42, 0.26])
			r.pipe(Vector3(cos(a0) * q, 0.022, sin(a0) * q), Vector3(cos(a1) * q, 0.022, sin(a1) * q), 0.006, "wood", 4)
		r.bx(Vector3(cos(a0) * (rad * 0.62 + 0.025), 0.017, sin(a0) * (rad * 0.62 + 0.025)), Vector3(0.09, 0.006, 0.02), "wood", rad_to_deg(-a0))
	for i in 4:
		var a := 0.6 + 0.19 * i / rad
		r.push(Vector3(cos(a), 0, sin(a)) * (rad * 0.62 + 0.025), rad_to_deg(-a))
		r.c3(CRAYON[[0, 1, 3, 2][i]], 0.1)
		r.soft(Vector3(0, 0.065, 0), Vector3(0.055, 0.05, 0.13), 0.008, "wood")
		if i == 0:
			r.turned(Vector3(0, 0.085, 0.035), [[0.0, 0.0], [0.013, 0.0], [0.02, 0.045], [0.0, 0.045]], "wood", 9)
		for z: float in [-0.04, 0.04]:
			for x: float in [-0.03, 0.03]:
				r.tint(0.10)
				r.push(Vector3(x, 0.04, z), 0, 0, 90)
				r.turned(Vector3.ZERO, [[0.0, -0.005], [0.018, -0.005], [0.018, 0.005], [0.0, 0.005]], "wood", 9)
				r.pop()
		r.pop()
	for i in 3:
		var a := 2.2 + 1.7 * i
		r.push(Vector3(cos(a), 0, sin(a)) * (rad + 0.35), 0, 0, 0)
		r.frame = r.frame * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3.ZERO)  # the same chairs, for people half as tall
		Rooms.seat(r, Vector3.ZERO, r.rng.randf() * 360.0, [[0.50, 0.14, 0.10], [0.60, 0.42, 0.10], [0.16, 0.34, 0.22]][i])
		r.pop()


static func _bunting(r: PlaceMesh, o: Dictionary) -> void:  # flags cut from gym mats and gowns, blue and red, w long at y
	var w := float(o.w); var y := float(o.get("y", 3.6)); var n := int(w / 0.42); var sag := float(o.get("sag", 0.6))
	var at := func(u: float) -> Vector3: return Vector3((u - 0.5) * w, y - sag * sin(PI * fmod(u * 2.0, 1.0)), 0)
	var pts := PackedVector3Array()
	for i in 25:
		pts.append(at.call(i / 24.0 * 0.9999))
	r.tint(0.45)
	r.tube(pts, 0.005, "rubber", 4)
	for i in n:
		if r.rng.randf() < 0.07:
			continue
		var a: Vector3 = at.call((i + 0.14) / n); var b: Vector3 = at.call((i + 0.86) / n); var tip := (a + b) * 0.5 + Vector3(0, -0.30, r.rng.randf_range(-0.05, 0.05))
		r.vary([Color(0.14, 0.24, 0.40), Color(0.66, 0.62, 0.52), Color(0.46, 0.12, 0.10)][i % 3], 0.12)
		r.face([tip, b, a], "cloth", true)


static func _stage(r: PlaceMesh, o: Dictionary) -> void:  # two layers of pallets, boards over them, an old carpet, a step in front (-z)
	var w := float(o.get("w", 6.0)); var d := float(o.get("d", 3.0)); var h := 0.32
	for side: float in [-1.0, 1.0]:
		for y: float in [0.02, 0.155, 0.17, 0.295]:
			r.c3([0.46, 0.35, 0.23], 0.1)
			r.bx(Vector3(0, y, side * (d * 0.5 - 0.05)), Vector3(w - 0.04, 0.02, 0.10), "plank")
			r.bx(Vector3(side * (w * 0.5 - 0.05), y, 0), Vector3(0.10, 0.02, d - 0.04), "plank")
		for i in int(w / 0.5) + 1:
			r.c3([0.42, 0.32, 0.21], 0.15)
			for y: float in [0.087, 0.232]:
				r.bx(Vector3(-w * 0.5 + 0.07 + (w - 0.14) * i / int(w / 0.5), y, side * (d * 0.5 - 0.06)), Vector3(0.10, 0.115, 0.09), "plank")
		for i in int(d / 0.5) + 1:
			for y: float in [0.087, 0.232]:
				r.bx(Vector3(side * (w * 0.5 - 0.06), y, -d * 0.5 + 0.07 + (d - 0.14) * i / int(d / 0.5)), Vector3(0.09, 0.115, 0.10), "plank")
	r.tint(0.03)
	r.box(Vector3(-w * 0.5 + 0.12, 0.0, -d * 0.5 + 0.12), Vector3(w * 0.5 - 0.12, 0.29, d * 0.5 - 0.12), "rubber")
	var n := int(w / 1.22)
	for i in n:
		r.c3([0.50, 0.38, 0.25], 0.12)
		r.bx(Vector3((i - (n - 1) * 0.5) * w / n, h - 0.006, 0), Vector3(w / n - 0.012, 0.02, d), "wood", r.rng.randf_range(-0.3, 0.3))
	r.push(Vector3(0, h + 0.002, 0.1))
	_rag_rug(r, {"w": w * 0.55, "d": d * 0.62})
	r.pop()
	r.c3([0.44, 0.33, 0.22], 0.1)
	r.soft(Vector3(w * 0.3, 0.08, -d * 0.5 - 0.2), Vector3(1.1, 0.16, 0.36), 0.01, "plank")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d)); r.solid(Vector3(w * 0.3, 0.08, -d * 0.5 - 0.2), Vector3(1.1, 0.16, 0.36))
