# PlaceBrickWindows - D-227 what lies in the shop windows of downtown (between the glass and a back wall about 1.1 m behind it): fill(kind, a .. b, floor y, head, depth). The street is at -z.
# Kinds: books, records, music, clothes, hats, shoes, bride, furniture, toys, tv, bakery, flowers, hardware, antiques, sewing, paint, jewels, sport, barber, nest (somebody slept there), papered, empty.
# Also bpic(): a picture of assets/places/brick_prints.png (data/landmarks/brick_prints.json). Depends on: PlaceMesh, goods.gd, bars/{fittings, seating, stage_gear}.gd.
extends RefCounted

const Goods := preload("res://tools/landmarks/places/goods.gd")
const Fit := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Gear := preload("res://tools/landmarks/bars/stage_gear.gd")

static var _prints := {}


# w wide, middle at c, seen from -z of the frame; framed = material of a frame; tilt = leaning back (degrees).
static func bpic(r: PlaceMesh, name: String, c: Vector3, w: float, roll := 0.0, framed := "", wood := [0.24, 0.17, 0.11], tilt := 0.0, h := 0.0) -> void:
	if _prints.is_empty():
		_prints = DataLoader.load_json("res://data/landmarks/brick_prints.json").prints
	if not _prints.has(name):
		push_error("places: no brick print '%s'" % name)
		return
	var q: Array = _prints[name]
	if h <= 0.0:
		h = w / float(q[4])
	r.push(c, 0, tilt, roll)
	if framed != "":
		r.c3(wood)
		r.box(Vector3(-w * 0.5 - 0.045, -h * 0.5 - 0.045, -0.03), Vector3(w * 0.5 + 0.045, h * 0.5 + 0.045, 0.004), framed)
	r.col = Color.WHITE
	var z := -0.034 if framed != "" else -0.004
	r.quad(Vector3(w * 0.5, -h * 0.5, z), Vector3(-w * 0.5, -h * 0.5, z), Vector3(-w * 0.5, h * 0.5, z), Vector3(w * 0.5, h * 0.5, z), "bprints", Rect2(q[0], q[1], q[2], q[3]))
	r.pop()
	r.plain()


static func _step(r: PlaceMesh, a: float, b: float, y: float, h: float, z0: float, z1: float, c: Array, mat := "cloth") -> void:
	r.c3(c, 0.05)
	r.box(Vector3(a, y, z0), Vector3(b, y + h, z1), mat)


static func fill(r: PlaceMesh, what: String, a: float, b: float, y: float, top: float, deep: float) -> void:
	var L := b - a
	var m := (a + b) * 0.5
	var g := r.rng
	if g.randf() < 0.7 and what not in ["", "papered"]:  # dust, a dead fly or two, a card
		bpic(r, "card_%d" % (g.randi() % 6), Vector3(lerpf(a, b, g.randf_range(0.15, 0.85)), y + 0.16, 0.20), 0.30, g.randf_range(-4, 4), "", [0, 0, 0], 12.0)
	match what:
		"books":
			for i in 2:
				_step(r, a, b, y, 0.22 * (2 - i), deep - 0.62 + i * 0.30 - 0.05, deep - 0.33 + i * 0.30, [0.30, 0.12, 0.12])
			for i in int(L / 0.26):
				var x := a + 0.15 + i * 0.26
				if g.randf() < 0.75:
					bpic(r, "cover_%d" % (g.randi() % 6), Vector3(x, y + 0.13, 0.32 + g.randf_range(0, 0.06)), 0.16, g.randf_range(-6, 6), "", [0, 0, 0], 16.0)
				if g.randf() < 0.7:
					bpic(r, "cover_%d" % (g.randi() % 6), Vector3(x, y + 0.36, deep - 0.46), 0.16, 0.0, "", [0, 0, 0], 12.0)
			bpic(r, "spines_%d" % (g.randi() % 7), Vector3(m, y + 0.60, deep - 0.20), minf(L * 0.8, 1.3))
			bpic(r, "read_poster", Vector3(b - 0.35, y + 1.35, deep - 0.03), 0.5)
		"records":
			for i in int(L / 0.42):
				bpic(r, "record_%d" % (g.randi() % 6), Vector3(a + 0.24 + i * 0.42, y + 0.18, 0.40), 0.31, g.randf_range(-5, 5), "", [0, 0, 0], 14.0)
				if g.randf() < 0.7:
					bpic(r, "record_%d" % (g.randi() % 6), Vector3(a + 0.24 + i * 0.42, y + 1.0 + g.randf_range(-0.1, 0.1), deep - 0.03), 0.31, g.randf_range(-8, 8))
		"music":
			for i in maxi(1, int(L / 0.62)):
				var c: Color = [Color(0.42, 0.10, 0.07), Color(0.50, 0.30, 0.12), Color(0.08, 0.09, 0.11), Color(0.44, 0.36, 0.20)][g.randi() % 4]
				if g.randf() < 0.75:
					Gear.guitar(r, Vector3(a + 0.34 + i * 0.62, y, 0.52), g.randf_range(-12, 12), c, g.randf() < 0.45, 10.0, g.randf_range(-4, 4))
			if L > 1.6:
				Gear.drum(r, Vector3(b - 0.35, y, 0.72), 0.22, 0.30, Color(0.30, 0.08, 0.08))
			bpic(r, "show_flyer", Vector3(a + 0.35, y + 1.35, deep - 0.03), 0.45, 3.0)
		"clothes":
			for i in maxi(1, int(L / 1.0)):
				if g.randf() < 0.85:
					var dc: Color = [Color(0.26, 0.14, 0.12), Color(0.16, 0.20, 0.28), Color(0.34, 0.32, 0.26), Color(0.12, 0.12, 0.13)][g.randi() % 4]
					r.push(Vector3(a + 0.5 + i * 1.0, y, 0.62), 0.0)
					r.frame = r.frame * Transform3D(Basis.from_scale(Vector3.ONE * 0.92), Vector3.ZERO)
					Fit.dummy(r, Vector3.ZERO, g.randf_range(-25, 25), "stand", dc, g.randf() < 0.4)
					r.pop()
		"hats":
			for i in int(L / 0.42):
				var h := [0.25, 0.55, 0.85][i % 3] as float
				r.tint(0.22, 0.17, 0.13)
				r.pipe(Vector3(a + 0.25 + i * 0.42, y, 0.5), Vector3(a + 0.25 + i * 0.42, y + h, 0.5), 0.014, "wood", 6)
				Fit.put_hat(r, Vector3(a + 0.25 + i * 0.42, y + h, 0.5), g.randf() * 360, [Color(0.55, 0.38, 0.22), Color(0.16, 0.15, 0.15), Color(0.42, 0.40, 0.36), Color(0.36, 0.12, 0.10)][g.randi() % 4], g.randf_range(-8, 8))
		"shoes":
			for lv in 2:
				_step(r, a, b, y, 0.24 * (lv + 1), deep - 0.40 - lv * 0.0 - (0.32 if lv == 0 else 0.0), deep - 0.10 - (0.32 if lv == 0 else 0.0), [0.18, 0.22, 0.20])
				for i in int(L / 0.24):
					if g.randf() < 0.62:
						Fit.boot(r, Vector3(a + 0.15 + i * 0.24, y + 0.24 * (lv + 1), deep - 0.25 - (0.32 if lv == 0 else 0.0)), g.randf_range(-30, 30), [Color(0.32, 0.2, 0.12), Color(0.10, 0.09, 0.09), Color(0.42, 0.14, 0.12)][g.randi() % 3])
		"bride":
			r.push(Vector3(m, y, 0.62), 8.0)
			r.vary(Color(0.76, 0.73, 0.66), 0.05)
			r.turned(Vector3.ZERO, [[0.44, 0.0], [0.40, 0.25], [0.28, 0.70], [0.15, 1.02], [0.17, 1.22], [0.16, 1.36], [0.05, 1.46]], "cloth", 14)
			r.pop()
			for i in 5:
				r.vary(Color(0.42, 0.34, 0.24), 0.2)
				r.pipe(Vector3(a + 0.2 + i * 0.05, y, 0.4), Vector3(a + 0.1 + i * 0.09, y + 0.5 + g.randf_range(0, 0.2), 0.45), 0.006, "cloth", 4)
		"furniture":
			if L > 1.7:
				Seat.sofa(r, Vector3(m, y, 0.66), 0.0, minf(L - 0.3, 1.7), Color(0.36, 0.30, 0.16), "cloth")
			else:
				Seat.chair(r, Vector3(m, y, 0.6), 20.0)
			r.c3([0.62, 0.55, 0.40])
			r.turned(Vector3(a + 0.24, y + 1.15, 0.72), [[0.19, 0.0], [0.12, 0.24], [0.0, 0.24]], "cloth", 10)
			r.pipe(Vector3(a + 0.24, y, 0.72), Vector3(a + 0.24, y + 1.2, 0.72), 0.012, "chrome", 6)
		"toys":
			_step(r, a, b, y, 0.26, deep - 0.55, deep - 0.1, [0.20, 0.30, 0.42])
			Goods.row(r, Vector3(a + 0.1, y + 0.26, deep - 0.32), L - 0.2, 0.5, 0.35, "toys", 0.65)
			for i in int(L / 0.5):
				Fit.ball(r, Vector3(a + 0.25 + i * 0.5, y + 0.11, 0.34), 0.11, "plastic")
		"tv":
			for i in maxi(1, int(L / 0.75)):
				for lv in 2:
					if g.randf() < 0.8:
						r.push(Vector3(a + 0.40 + i * 0.75, y + lv * 0.56, 0.70), g.randf_range(-8, 8))
						r.vary(Color(0.24, 0.17, 0.12), 0.3)
						r.soft(Vector3(0, 0.26, 0), Vector3(0.64, 0.50, 0.42), 0.03, "wood")
						r.tint(0.10)
						r.soft(Vector3(-0.06, 0.27, -0.21), Vector3(0.44, 0.36, 0.03), 0.02, "plastic")
						r.plain()
						r.quad(Vector3(0.13, 0.12, -0.23), Vector3(-0.25, 0.12, -0.23), Vector3(-0.25, 0.42, -0.23), Vector3(0.13, 0.42, -0.23), "glass_dark")
						r.pop()
		"bakery":
			for lv in 3:
				r.tint(0.7)
				r.box(Vector3(a + 0.05, y + 0.30 + lv * 0.36, deep - 0.52), Vector3(b - 0.05, y + 0.32 + lv * 0.36, deep - 0.12), "glass")
				for i in int(L / 0.17):
					if g.randf() < 0.45:
						r.vary(Color(0.20, 0.17, 0.10) if g.randf() < 0.6 else Color(0.24, 0.28, 0.16), 0.25)  # what the last baker left has fur on it
						r.turned(Vector3(a + 0.15 + i * 0.17, y + 0.32 + lv * 0.36, deep - 0.33), [[0.03, 0.0], [0.065, 0.012], [0.06, 0.035], [0.025, 0.04], [0.02, 0.02]], "carpet", 9)
		"flowers":
			for i in int(L / 0.32):
				var x := a + 0.2 + i * 0.32
				r.c3([0.40, 0.42, 0.40], 0.15)
				r.turned(Vector3(x, y, 0.5 + 0.2 * (i % 2)), [[0.07, 0.0], [0.11, 0.26], [0.10, 0.26], [0.0, 0.2]], "steel", 10)
				for k in 9:
					r.vary(Color(0.30, 0.24, 0.12), 0.3)
					var e := Vector3(x + g.randf_range(-0.2, 0.2), y + 0.55 + g.randf_range(-0.12, 0.2), 0.5 + 0.2 * (i % 2) + g.randf_range(-0.16, 0.16))
					r.pipe(Vector3(x, y + 0.2, 0.5 + 0.2 * (i % 2)), e, 0.005, "cloth", 3)
					r.vary(Color(0.36, 0.18, 0.12), 0.4)
					r.turned(e, [[0.0, -0.02], [0.03, 0.0], [0.02, 0.03], [0.0, 0.03]], "cloth", 5)
		"hardware":
			_step(r, a, b, y, 0.3, deep - 0.5, deep - 0.1, [0.34, 0.26, 0.17], "plank")
			Goods.row(r, Vector3(a + 0.1, y + 0.3, deep - 0.3), L - 0.2, 0.4, 0.35, "tools", 0.6)
			Goods.row(r, Vector3(a + 0.1, y, 0.4), L - 0.2, 0.3, 0.3, "paint", 0.5)
		"antiques":
			Seat.chair(r, Vector3(a + 0.45, y, 0.62), 30.0, "bent", Color(0.42, 0.27, 0.18))
			r.c3([0.34, 0.20, 0.12])
			r.soft(Vector3(m + 0.2, y + 0.38, 0.75), Vector3(0.9, 0.76, 0.42), 0.02, "wood")
			for i in 5:
				r.vary([Color(0.18, 0.30, 0.36), Color(0.48, 0.42, 0.30), Color(0.36, 0.12, 0.10), Color(0.62, 0.60, 0.54)][g.randi() % 4], 0.2)
				var h := g.randf_range(0.14, 0.34)
				r.turned(Vector3(m - 0.16 + i * 0.18, y + 0.76, 0.72), [[0.03, 0.0], [0.06, h * 0.35], [0.03, h * 0.75], [0.045, h]], "plastic", 9)
			bpic(r, "art_%d" % (g.randi() % 6), Vector3(b - 0.45, y + 1.1, deep - 0.05), 0.62, g.randf_range(-4, 4), "wood", [0.44, 0.34, 0.16])
		"sewing":
			r.push(Vector3(m, y, 0.6))
			r.c3([0.32, 0.20, 0.12])
			r.box(Vector3(-0.45, 0.66, -0.22), Vector3(0.45, 0.70, 0.22), "wood")
			for e: float in [-0.38, 0.38]:
				r.box(Vector3(e - 0.02, 0, -0.2), Vector3(e + 0.02, 0.66, 0.2), "iron")
			r.tint(0.7)
			r.soft(Vector3(0, 0.74, 0), Vector3(0.40, 0.06, 0.17), 0.015, "iron")
			r.soft(Vector3(0.14, 0.86, 0), Vector3(0.08, 0.24, 0.09), 0.02, "iron")
			r.soft(Vector3(0, 0.97, 0), Vector3(0.38, 0.09, 0.09), 0.025, "iron")
			r.pop()
			Goods.row(r, Vector3(a + 0.1, y, deep - 0.3), L * 0.4, 0.5, 0.35, "linen", 0.8)
		"paint":
			for lv in 3:
				Goods.row(r, Vector3(a + 0.15 + lv * 0.1, y + lv * 0.19, 0.7), L - 0.3 - lv * 0.2, 0.2, 0.3, "paint", 0.9)
		"jewels":
			for i in int(L / 0.22):
				r.c3([0.20, 0.10, 0.14], 0.1)
				r.turned(Vector3(a + 0.16 + i * 0.22, y, 0.34 + 0.18 * (i % 3)), [[0.05, 0.0], [0.055, 0.10], [0.03, 0.20], [0.035, 0.22], [0.0, 0.24]], "cloth", 8)
			_step(r, a, b, y, 0.5, deep - 0.4, deep - 0.1, [0.16, 0.10, 0.14])
			_robbed(r, a, b, y)
		"sport":
			for i in int(L / 0.42):
				var x := a + 0.24 + i * 0.42
				r.vary([Color(0.40, 0.09, 0.08), Color(0.10, 0.16, 0.34), Color(0.08, 0.08, 0.09)][i % 3], 0.1)
				for e: float in [-0.09, 0.09]:
					r.soft(Vector3(x + e, y + 0.95, 0.72), Vector3(0.15, 0.24, 0.16), 0.055, "vinyl")
					r.soft(Vector3(x + e, y + 0.79, 0.72), Vector3(0.10, 0.10, 0.11), 0.03, "vinyl")
				r.tint(0.6)
				r.pipe(Vector3(x - 0.02, y + 1.1, 0.72), Vector3(x, top, 0.72), 0.004, "cloth", 3)
			bpic(r, "fight_a", Vector3(a + 0.5, y + 0.75, deep - 0.03), 0.62, -2.0)
			bpic(r, "fight_b", Vector3(b - 0.5, y + 0.75, deep - 0.03), 0.62, 2.0)
		"barber":
			r.c3([0.16, 0.24, 0.28])
			r.soft(Vector3(m, y + 0.5, 0.65), Vector3(0.55, 0.14, 0.5), 0.05, "vinyl")
			r.soft(Vector3(m, y + 0.9, 0.88), Vector3(0.5, 0.7, 0.12), 0.05, "vinyl")
			r.pipe(Vector3(m, y, 0.65), Vector3(m, y + 0.45, 0.65), 0.05, "chrome", 10)
			bpic(r, "barber_prices", Vector3(a + 0.4, y + 1.0, deep - 0.03), 0.5)
		"nest":
			Seat.bedroll(r, Vector3(m, y + 0.01, 0.6), 90.0, Color(0.34, 0.30, 0.26))
			for i in 4:
				Goods.bottle(r, Vector3(a + 0.2 + i * 0.12, y, 0.32 + 0.08 * (i % 2)), 0.24, i)
			Fit.mess(r, Vector3(m, y + 0.01, 0.5), 0.5, 9)
			bpic(r, "raider_notice", Vector3(b - 0.4, y + 1.1, deep - 0.03), 0.42, 5.0)
		"papered":  # old newspapers over the glass, from inside
			for i in int(L / 0.40) + 1:
				for lv in 5:
					if g.randf() < 0.86:
						r.vary(Color(0.46, 0.42, 0.33), 0.16)
						r.push(Vector3(a + 0.18 + i * 0.40, y + 0.22 + lv * 0.40, 0.115 + 0.002 * g.randf()), 0, 0, g.randf_range(-5, 5))
						r.quad(Vector3(0.22, -0.23, 0), Vector3(-0.22, -0.23, 0), Vector3(-0.22, 0.23, 0), Vector3(0.22, 0.23, 0), "cloth")
						r.pop()
		"boxes":
			Goods.row(r, Vector3(a + 0.1, y, 0.65), L - 0.2, 0.5, 0.45, "boxes", 0.7)
			Goods.row(r, Vector3(a + 0.3, y + 0.34, 0.65), L - 0.8, 0.5, 0.4, "boxes", 0.4)
		_:
			Fit.mess(r, Vector3(m, y + 0.01, 0.6), 0.6, 8)
	r.plain()


static func _robbed(r: PlaceMesh, a: float, b: float, y: float) -> void:  # broken glass on the floor of a window that was robbed
	for i in int((b - a) * 9.0):
		r.plain()
		var c := Vector3(r.rng.randf_range(a, b), y + 0.004, r.rng.randf_range(0.15, 0.6))
		var s := r.rng.randf_range(0.03, 0.09)
		r.push(c, r.rng.randf() * 360)
		r.quad(Vector3(s, 0, -s * 0.5), Vector3(-s, 0, -s * 0.5), Vector3(-s * 0.4, 0, s * 0.6), Vector3(s * 0.5, 0, s * 0.4), "glass")
		r.pop()
