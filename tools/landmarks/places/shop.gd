# PlaceShop - D-224 the stores: gondola shelves with end caps and price strips, wall shelves, freezer doors and chests, checkout lanes, vegetable tables, deli case, pallet racking,
# timber racks, sacks on pallets, clothes rails, dummies, television wall, paint desk, chemist's counter, aisle signs, a stuck fork-lift, trolley rows, barricades of trolleys.
# Every piece: front = -z, y 0 = floor. Depends on: PlaceMesh, goods.gd, kitchen.gd (register), street.gd (trolleys, pallets), bars/fittings.gd (dummies).
extends RefCounted

const Goods := preload("res://tools/landmarks/places/goods.gd")
const Kitchen := preload("res://tools/landmarks/places/kitchen.gd")
const Street := preload("res://tools/landmarks/places/street.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"gondola": _gondola(r, o)
		"wall_shelf": _wall_shelf(r, o)
		"freezer_row": _freezer_row(r, o)
		"chest_freezer": _chest_freezer(r, o)
		"checkout": _checkout(r, o)
		"produce": _produce(r, o)
		"deli": _deli(r, o)
		"racking": _racking(r, o)
		"lumber": _lumber(r, o)
		"sacks": _sacks(r, o)
		"clothes": _clothes(r, o)
		"dummy": F.dummy(r, Vector3.ZERO, 0.0, str(o.get("pose", "stand")), Color(o.color[0], o.color[1], o.color[2]) if o.has("color") else Color(0.3, 0.3, 0.35), bool(o.get("hat", false)))
		"tv_wall": _tv_wall(r, o)
		"paint_desk": _paint_desk(r, o)
		"rx": _rx(r, o)
		"aisle": _aisle(r, o)
		"forklift": _forklift(r)
		"cart_row": _cart_row(r, o)
		"cart_barricade": _barricade(r, o)
		"banner": _banner(r, o)
		"pillar": _column(r, o)
		"magazines": _magazines(r)
		"fallen_shelf": _fallen(r, o)
		"doors_display": _doors_display(r, o)
		"carton": Goods.carton(r, Vector3.ZERO, Vector3(o.get("w", 0.5), o.get("h", 0.4), o.get("d", 0.4)), 0.0, bool(o.get("open", false)))
		"cartons": _cartons(r, o)
		"spill": _spill(r, o)
		"litter": _litter(r, o)
		"wall_band": _wall_band(r, o)
		"promo": _promo(r, o)
		_: return false
	r.plain()
	return true


# One side of a shelf unit, L long: back at z 0, boards to -d. Boards that sag, price strips with some tags left.
static func _side(r: PlaceMesh, L: float, h: float, d: float, n: int, kind: String, full: float) -> void:
	var sections := maxi(1, roundi(L / 1.22))
	for i in n:
		var y := 0.16 + (h - 0.40) * i / maxi(1, n - 1)
		var dd := d if i == 0 else d * 0.86
		for s in sections:
			var a := -L * 0.5 + L * s / sections
			var b := -L * 0.5 + L * (s + 1) / sections
			var sag := r.rng.randf() < 0.05 and i > 0
			r.push(Vector3((a + b) * 0.5, y, 0), 0, 0, r.rng.randf_range(4, 9) * (1.0 if r.rng.randf() < 0.5 else -1.0) if sag else 0.0)
			r.vary(Color(0.66, 0.64, 0.58), 0.05)
			r.box(Vector3((a - b) * 0.5 + 0.004, -0.03, -dd), Vector3((b - a) * 0.5 - 0.004, 0.0, -0.02), "paint")
			r.vary(Color(0.50, 0.48, 0.44), 0.05)
			r.box(Vector3((a - b) * 0.5 + 0.004, -0.036, -dd - 0.012), Vector3((b - a) * 0.5 - 0.004, 0.012, -dd), "plastic")
			for t in 5:
				if r.rng.randf() < 0.5:
					r.vary([Color(0.80, 0.78, 0.70), Color(0.80, 0.64, 0.16), Color(0.66, 0.14, 0.10)][r.rng.randi() % 3], 0.08)
					r.box(Vector3((a - b) * 0.5 + 0.08 + t * 0.23, -0.030, -dd - 0.016), Vector3((a - b) * 0.5 + 0.15 + t * 0.23, 0.006, -dd - 0.012), "plastic")
			var room := (h - 0.40) / maxi(1, n - 1) - 0.05 if i < n - 1 else 0.34
			if not sag:
				Goods.row(r, Vector3((a - b) * 0.5 + 0.03, 0, -dd * 0.5 - 0.02), b - a - 0.06, room, dd - 0.06, kind, full)
			r.pop()


static func _gondola(r: PlaceMesh, o: Dictionary) -> void:
	var L := float(o.w); var h := float(o.get("h", 1.7)); var d := float(o.get("d", 0.45)); var n := int(o.get("n", 4))
	var kinds: Array = o.get("kinds", ["food", "cans"])
	var full := float(o.get("full", 0.42))
	r.tint(0.60, 0.58, 0.52)
	r.box(Vector3(-L * 0.5, 0.0, -0.025), Vector3(L * 0.5, h, 0.025), "paint")
	r.box(Vector3(-L * 0.5, 0.0, -d), Vector3(L * 0.5, 0.13, d), "paint")
	for e in roundi(L / 1.22) + 1:
		var x := -L * 0.5 + L * e / roundi(L / 1.22)
		r.tint(0.44, 0.43, 0.40)
		r.box(Vector3(x - 0.02, 0, -0.04), Vector3(x + 0.02, h + 0.03, 0.04), "paint")
	_side(r, L, h, d, n, str(kinds[0]), full)
	r.push(Vector3.ZERO, 180)
	_side(r, L, h, d, n, str(kinds[kinds.size() - 1]), full)
	r.pop()
	if bool(o.get("caps", true)):  # end caps
		for s: float in [-1.0, 1.0]:
			r.push(Vector3(s * (L * 0.5 + 0.03), 0, 0), -90.0 * s)
			r.tint(0.60, 0.58, 0.52)
			r.box(Vector3(-d, 0, -0.02), Vector3(d, h, 0.02), "paint")
			_side(r, d * 1.96, h, 0.36, 3, str(kinds[r.rng.randi() % kinds.size()]), full * 0.9)
			r.pic("price_%d" % (r.rng.randi() % 6), Vector3(0, h + 0.12, -0.03), Vector3(0, 0, -1), 0.42, r.rng.randf_range(-6, 6), "plastic")
			r.pop()
	r.plain()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(L + (0.75 if bool(o.get("caps", true)) else 0.0), h, d * 1.7))


static func _wall_shelf(r: PlaceMesh, o: Dictionary) -> void:
	var L := float(o.w); var h := float(o.get("h", 2.1)); var d := float(o.get("d", 0.5))
	r.tint(0.60, 0.58, 0.52)
	r.box(Vector3(-L * 0.5, 0, -0.03), Vector3(L * 0.5, h, 0.0), "paint")
	r.box(Vector3(-L * 0.5, 0, -d), Vector3(L * 0.5, 0.13, 0), "paint")
	_side(r, L, h, d, int(o.get("n", 5)), str(o.get("fill", "food")), float(o.get("full", 0.45)))
	r.solid(Vector3(0, h * 0.5, -d * 0.45), Vector3(L, h, d * 0.9))


# Upright freezers with glass doors, n doors of 0.78 m; back against a wall (+z).
static func _freezer_row(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.n); var w := 0.78; var W := w * n
	r.c3(o.get("color", [0.62, 0.63, 0.62]))
	r.box(Vector3(-W * 0.5 - 0.05, 0, -0.80), Vector3(W * 0.5 + 0.05, 0.16, 0), "paint")
	r.box(Vector3(-W * 0.5 - 0.05, 1.96, -0.80), Vector3(W * 0.5 + 0.05, 2.25, 0), "paint")
	r.box(Vector3(-W * 0.5 - 0.05, 0.16, -0.05), Vector3(W * 0.5 + 0.05, 1.96, 0), "paint")
	if o.has("text"):
		r.word(str(o.text), "oswald", 0.17, Vector3(0, 2.10, -0.81), 180, Color(0.12, 0.24, 0.42), -1.0, 0.01)
	for s: float in [-W * 0.5 - 0.05, W * 0.5 + 0.02]:
		r.c3(o.get("color", [0.62, 0.63, 0.62]))
		r.box(Vector3(s, 0.16, -0.80), Vector3(s + 0.03, 1.96, 0), "paint")
	for i in n:
		var x := -W * 0.5 + w * (i + 0.5)
		r.push(Vector3(x, 0, 0))
		for lv in 5:
			var y := 0.22 + lv * 0.35
			r.tint(0.5)
			r.box(Vector3(-w * 0.48, y - 0.012, -0.66), Vector3(w * 0.48, y, -0.06), "steel")
			Goods.row(r, Vector3(-w * 0.46, y, -0.38), w * 0.92, 0.28, 0.5, str(o.get("fill", "mix")), float(o.get("full", 0.35)))
		var ajar := r.rng.randf() < 0.22
		r.push(Vector3(-w * 0.49, 0, -0.80), r.rng.randf_range(25, 85) if ajar else 0.0)
		r.tint(0.20)
		for e: Array in [[0.0, 0.18, 0.05, 1.94], [w * 0.98 - 0.05, 0.18, w * 0.98, 1.94], [0.05, 0.18, w * 0.98 - 0.05, 0.24], [0.05, 1.88, w * 0.98 - 0.05, 1.94]]:
			r.box(Vector3(e[0], e[1], -0.03), Vector3(e[2], e[3], 0.0), "alum")
		r.plain()
		r.pipe(Vector3(w * 0.98 - 0.08, 0.85, -0.06), Vector3(w * 0.98 - 0.08, 1.35, -0.06), 0.012, "chrome", 6)
		if r.rng.randf() < 0.85:
			r.quad(Vector3(w * 0.93, 0.24, -0.015), Vector3(0.05, 0.24, -0.015), Vector3(0.05, 1.88, -0.015), Vector3(w * 0.93, 1.88, -0.015), "glass")
		r.pop()
		if r.rng.randf() < 0.35:
			r.box(Vector3(-w * 0.49, 0.3, -0.72), Vector3(-w * 0.49 + 0.03, 1.8, -0.70), "tube")
		r.pop()
	r.plain()
	r.solid(Vector3(0, 1.12, -0.4), Vector3(W + 0.1, 2.25, 0.8))


static func _chest_freezer(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4))
	r.tint(0.74, 0.75, 0.74)
	r.box(Vector3(-w * 0.5, 0.0, -0.45), Vector3(w * 0.5, 0.80, 0.45), "paint")
	r.tint(0.18, 0.30, 0.50)
	r.box(Vector3(-w * 0.5 - 0.01, 0.62, -0.46), Vector3(w * 0.5 + 0.01, 0.74, 0.46), "plastic")
	r.tint(0.05)
	r.box(Vector3(-w * 0.5 + 0.06, 0.78, -0.39), Vector3(w * 0.5 - 0.06, 0.803, 0.39), "paint")
	for i in int(w * 5):
		r.push(Vector3(r.rng.randf_range(-w * 0.42, w * 0.42), 0.80, r.rng.randf_range(-0.28, 0.28)), r.rng.randf() * 360, 90)
		r.pack(Vector3.ZERO, Vector3(0.20, 0.28, 0.04), 24 + r.rng.randi() % 8)
		r.pop()
	r.plain()
	r.quad(Vector3(w * 0.5 - 0.05, 0.87, 0.4), Vector3(0.0, 0.87, 0.4), Vector3(0.0, 0.87, -0.4), Vector3(w * 0.5 - 0.05, 0.87, -0.4), "glass")
	r.solid(Vector3(0, 0.42, 0), Vector3(w, 0.85, 0.9))


# A lane: belt along z (you walk at -x of it towards +z ... out), register, number light, bagging end.
static func _checkout(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 1))
	for i in n:
		r.push(Vector3(i * float(o.get("step", 2.3)), 0, 0))
		var c: Array = o.get("color", [0.42, 0.40, 0.37])
		r.c3(c, 0.04)
		r.box(Vector3(-0.32, 0, -1.7), Vector3(0.32, 0.82, 1.7), "plastic")
		r.tint(0.66, 0.64, 0.58)
		r.box(Vector3(-0.36, 0.80, -1.75), Vector3(-0.27, 0.90, 1.75), "steel")
		r.box(Vector3(0.27, 0.80, -1.75), Vector3(0.36, 0.90, 1.75), "steel")
		r.box(Vector3(-0.27, 0.80, 0.55), Vector3(0.27, 0.86, 1.72), "steel")
		r.tint(0.07)
		r.box(Vector3(-0.27, 0.82, -1.7), Vector3(0.27, 0.85, 0.25), "rubber")
		r.push(Vector3(0.62, 0.0, 0.2))
		r.c3(c, 0.05)
		r.box(Vector3(-0.24, 0, -0.35), Vector3(0.24, 0.92, 0.35), "plastic")
		r.push(Vector3(0, 0.92, 0), 90)
		Kitchen.register(r)
		r.pop()
		r.pop()
		r.tint(0.5)
		r.pipe(Vector3(0.62, 0.9, 0.5), Vector3(0.62, 2.25, 0.5), 0.025, "steel", 7)
		var lit := r.rng.randf() < 0.2
		r.tint(0.80, 0.78, 0.70)
		r.soft(Vector3(0.62, 2.38, 0.5), Vector3(0.34, 0.34, 0.20), 0.03, "plastic")
		for s: float in [0.0, 180.0]:
			r.word(str(int(o.get("first", 1)) + i), "oswald", 0.24, Vector3(0.62, 2.38, 0.5 + (0.102 if s == 0.0 else -0.102)), s, Color(0.12, 0.5, 0.2) if lit else Color(0.14, 0.13, 0.12), 0.0 if lit else -1.0, 0.012, 0.0)
		for k in 5:
			if r.rng.randf() < 0.55:
				r.pack(Vector3(r.rng.randf_range(-0.16, 0.16), 0.85, r.rng.randf_range(-1.5, 0.1)), Vector3(0.15, 0.21, 0.06), r.rng.randi() % 96, r.rng.randf() * 360)
		r.vary(Color(0.72, 0.70, 0.62), 0.1)
		r.soft(Vector3(0.0, 0.90, 1.2), Vector3(0.3, 0.09, 0.22), 0.03, "cloth", r.rng.randf() * 40)
		r.push(Vector3(-0.05, 0, -2.0))
		_magazines(r)
		r.pop()
		r.solid(Vector3(0, 0.45, 0), Vector3(0.72, 0.9, 3.5))
		r.solid(Vector3(0.62, 0.46, 0.2), Vector3(0.48, 0.92, 0.7))
		r.pop()


static func _magazines(r: PlaceMesh) -> void:
	r.tint(0.3)
	r.box(Vector3(-0.30, 0, -0.14), Vector3(0.30, 1.35, 0.14), "paint")
	for lv in 4:
		for i in 3:
			if r.rng.randf() < 0.6:
				r.push(Vector3(-0.2 + i * 0.2, 0.22 + lv * 0.29, -0.16), 0, 12)
				r.pack(Vector3.ZERO, Vector3(0.18, 0.24, 0.012), r.rng.randi() % 64)
				r.pop()
	r.solid(Vector3(0, 0.67, 0), Vector3(0.6, 1.35, 0.3))


static func _produce(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4))
	r.tint(0.36, 0.25, 0.16)
	r.box(Vector3(-w * 0.5, 0, -0.55), Vector3(w * 0.5, 0.62, 0.55), "plank")
	for s: float in [-1.0, 1.0]:
		r.push(Vector3(0, 0.72, s * 0.28), 0, 14.0 * s)
		r.tint(0.16, 0.28, 0.18)
		r.box(Vector3(-w * 0.5, -0.03, -0.30), Vector3(w * 0.5, 0.0, 0.30), "cloth")
		var n := maxi(2, roundi(w / 0.6))
		for i in n:
			var x := -w * 0.5 + w * (i + 0.5) / n
			r.tint(0.42, 0.30, 0.19)
			r.box(Vector3(x - w / n * 0.5, 0, -0.30), Vector3(x - w / n * 0.5 + 0.02, 0.09, 0.30), "plank")
			var kind := r.rng.randi() % 4
			var col: Color = [Color(0.20, 0.12, 0.06), Color(0.26, 0.20, 0.07), Color(0.14, 0.16, 0.06), Color(0.24, 0.09, 0.05)][kind]
			for k in 16:
				if r.rng.randf() < 0.6:
					r.vary(col, 0.3)
					Goods.lump(r, Vector3(x + r.rng.randf_range(-0.22, 0.22), 0.028, r.rng.randf_range(-0.25, 0.25)), Vector3(0.042, 0.030, 0.036), r.rng.randf() * 90)
		r.pop()
	r.pic("price_%d" % (r.rng.randi() % 6), Vector3(0, 1.15, -0.02), Vector3(0, 0, -1), 0.36, 0, "plastic")
	r.pipe(Vector3(0, 0.7, 0), Vector3(0, 1.1, 0), 0.012, "steel", 5)
	r.solid(Vector3(0, 0.42, 0), Vector3(w, 0.84, 1.1))


static func _deli(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.6))
	r.tint(0.70)
	r.box(Vector3(-w * 0.5, 0.0, -0.45), Vector3(w * 0.5, 0.55, 0.45), "steel")
	r.box(Vector3(-w * 0.5, 1.24, -0.1), Vector3(w * 0.5, 1.30, 0.45), "steel")
	r.tint(0.78, 0.76, 0.70)
	r.box(Vector3(-w * 0.5 + 0.03, 0.55, -0.40), Vector3(w * 0.5 - 0.03, 0.62, 0.42), "plastic")
	for i in int(w / 0.45):
		var x := -w * 0.5 + 0.25 + i * 0.45
		r.tint(0.62)
		r.box(Vector3(x - 0.19, 0.62, -0.33), Vector3(x + 0.19, 0.66, 0.28), "chrome")
		r.vary([Color(0.20, 0.08, 0.06), Color(0.26, 0.18, 0.08), Color(0.12, 0.14, 0.07)][r.rng.randi() % 3], 0.25)
		for k in 5:
			Goods.lump(r, Vector3(x + r.rng.randf_range(-0.12, 0.12), 0.68, r.rng.randf_range(-0.24, 0.2)), Vector3(0.07, 0.035, 0.05), r.rng.randf() * 90)
	r.plain()
	for i in maxi(1, roundi(w / 1.2)):
		var a := lerpf(-w * 0.5, w * 0.5, float(i) / maxi(1, roundi(w / 1.2)))
		var b := lerpf(-w * 0.5, w * 0.5, float(i + 1) / maxi(1, roundi(w / 1.2)))
		if r.rng.randf() < 0.75:
			r.face([Vector3(b, 0.6, -0.46), Vector3(a, 0.6, -0.46), Vector3(a, 1.28, -0.10), Vector3(b, 1.28, -0.10)], "glass", true)
	r.push(Vector3(w * 0.3, 1.30, 0.2), 180)
	r.tint(0.7)
	r.soft(Vector3(0, 0.06, 0), Vector3(0.34, 0.1, 0.34), 0.02, "steel")
	r.soft(Vector3(0, 0.14, 0), Vector3(0.30, 0.02, 0.26), 0.008, "chrome")
	r.pop()
	r.solid(Vector3(0, 0.65, 0), Vector3(w, 1.3, 0.9))


# Warehouse racking in orange and blue: w long, levels lv, pallets on them with cartons, sacks or tins.
static func _racking(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.get("d", 1.05)); var lv := int(o.get("lv", 3)); var step := float(o.get("step", 1.55))
	var bays := maxi(1, roundi(w / 2.6))
	var H := lv * step + 0.5
	for i in bays + 1:
		var x := -w * 0.5 + w * i / bays
		for z: float in [-d * 0.5, d * 0.5]:
			r.vary(Color(0.12, 0.24, 0.44), 0.08)
			r.box(Vector3(x - 0.045, 0, z - 0.04), Vector3(x + 0.045, H, z + 0.04), "paint")
		for k in int(H / 0.8):
			r.pipe(Vector3(x, 0.3 + k * 0.8, -d * 0.5 if k % 2 == 0 else d * 0.5), Vector3(x, 1.0 + k * 0.8, d * 0.5 if k % 2 == 0 else -d * 0.5), 0.015, "paint", 4)
	var kinds: Array = o.get("kinds", ["cartons", "tins", "sacks"])
	for l in lv:
		var y := 0.10 + l * step if l > 0 else 0.0
		if l > 0:
			for z: float in [-d * 0.5, d * 0.5]:
				r.vary(Color(0.74, 0.32, 0.08), 0.08)
				r.box(Vector3(-w * 0.5, y - 0.13, z - 0.03), Vector3(w * 0.5, y, z + 0.03), "paint")
		for i in bays * 2:
			if r.rng.randf() > float(o.get("full", 0.62)):
				continue
			var x := -w * 0.5 + w * (i + 0.5) / (bays * 2)
			r.push(Vector3(x, y, 0), r.rng.randf_range(-3, 3))
			_pallet_load(r, str(kinds[r.rng.randi() % kinds.size()]), minf(1.05, w / (bays * 2) - 0.1), step - 0.45)
			r.pop()
	r.solid(Vector3(0, H * 0.5, 0), Vector3(w, H, d))


static func _pallet_load(r: PlaceMesh, kind: String, s: float, h: float) -> void:
	for z: float in [-0.40, 0.0, 0.40]:
		r.vary(Color(0.50, 0.38, 0.25), 0.15)
		r.box(Vector3(-s * 0.5, 0.0, z - 0.045), Vector3(s * 0.5, 0.09, z + 0.045), "plank")
	r.vary(Color(0.54, 0.41, 0.27), 0.15)
	r.box(Vector3(-s * 0.5, 0.09, -0.46), Vector3(s * 0.5, 0.115, 0.46), "plank")
	match kind:
		"tins":
			for l in mini(3, int(h / 0.2)):
				for x in int(s / 0.19):
					for z in 2:
						if r.rng.randf() < 0.85 - l * 0.2:
							r.can(Vector3(-s * 0.5 + 0.1 + x * 0.19, 0.115 + l * 0.195, -0.34 + z * 0.2), 0.088, 0.19, r.rng.randi() % 16, r.rng.randf_range(-40, 40))
			r.tint(0.5)
			r.box(Vector3(-s * 0.48, 0.115, 0.0), Vector3(s * 0.48, 0.115 + minf(h, 0.5), 0.42), "cloth")
		"sacks":
			var c := Color(0.62, 0.58, 0.48) if r.rng.randf() < 0.5 else Color(0.48, 0.50, 0.42)
			for l in mini(5, int(h / 0.13)):
				for x in 2:
					r.vary(c, 0.08)
					r.soft(Vector3((x - 0.5) * s * 0.5, 0.175 + l * 0.12, r.rng.randf_range(-0.03, 0.03)), Vector3(s * 0.49, 0.125, 0.86), 0.05, "cloth", r.rng.randf_range(-3, 3))
		_:
			var nx := maxi(1, int(s / 0.42))
			for l in maxi(1, int(h / 0.36)):
				for x in nx:
					for z in 2:
						if r.rng.randf() < 0.92 - l * 0.22:
							Goods.carton(r, Vector3(-s * 0.5 + (x + 0.5) * s / nx, 0.115 + l * 0.34, -0.23 + z * 0.46), Vector3(s / nx - 0.02, 0.335, 0.43), r.rng.randf_range(-3, 3))


# Timber on arms: boards sticking out, some slid to the floor.
static func _lumber(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 5.0)); var lv := int(o.get("lv", 4))
	for i in 4:
		var x := -w * 0.5 + 0.4 + (w - 0.8) * i / 3.0
		r.vary(Color(0.12, 0.24, 0.44), 0.08)
		r.box(Vector3(x - 0.06, 0, 0.3), Vector3(x + 0.06, 0.6 + lv * 0.62, 0.44), "paint")
		for l in lv:
			r.vary(Color(0.74, 0.32, 0.08), 0.08)
			r.box(Vector3(x - 0.04, 0.35 + l * 0.62, -0.5), Vector3(x + 0.04, 0.43 + l * 0.62, 0.34), "paint")
	for l in lv:
		var bw: float = [0.09, 0.14, 0.19, 0.24][l % 4]
		for q in int(0.76 / bw):
			for h in 1 + r.rng.randi() % 4:
				if r.rng.randf() < 0.75:
					r.vary(Color(0.62, 0.48, 0.31), 0.13)
					var off := r.rng.randf_range(-0.3, 0.3)
					r.box(Vector3(-w * 0.5 + 0.1 + off, 0.435 + l * 0.62 + h * 0.042, -0.46 + q * bw), Vector3(w * 0.5 - 0.1 + off, 0.473 + l * 0.62 + h * 0.042, -0.46 + (q + 1) * bw - 0.008), "wood")
	for i in 3:
		r.vary(Color(0.62, 0.48, 0.31), 0.13)
		r.bx(Vector3(r.rng.randf_range(-0.5, 0.5), 0.03 + 0.03 * i, -0.95 - 0.12 * i), Vector3(w * 0.8, 0.04, 0.14), "wood", r.rng.randf_range(-9, 9))
	r.solid(Vector3(0, (0.6 + lv * 0.62) * 0.5, 0), Vector3(w, 0.6 + lv * 0.62, 0.95))


static func _sacks(r: PlaceMesh, o: Dictionary) -> void:
	_pallet_load(r, str(o.get("kind", "sacks")), 1.15, float(o.get("h", 0.7)))
	r.solid(Vector3(0, float(o.get("h", 0.7)) * 0.5 + 0.05, 0), Vector3(1.15, float(o.get("h", 0.7)) + 0.1, 0.95))


static func _clothes(r: PlaceMesh, o: Dictionary) -> void:
	var round := str(o.get("kind", "round")) == "round"
	r.tint(0.6)
	if round:
		r.turned(Vector3.ZERO, [[0.34, 0.0], [0.34, 0.03], [0.04, 0.05], [0.03, 1.25]], "chrome", 14)
		r.ring(Vector3(0, 1.28, 0), 0.48, 0.016, "chrome", 24)
		for i in 4:
			var a := TAU * i / 4.0
			r.pipe(Vector3(0, 1.25, 0), Vector3(sin(a) * 0.48, 1.28, cos(a) * 0.48), 0.01, "chrome", 5)
		for i in 24:
			if r.rng.randf() < 0.55:
				var a := TAU * i / 24.0
				_garment(r, Vector3(sin(a) * 0.48, 1.26, cos(a) * 0.48), rad_to_deg(a) + 90.0)
		r.solid(Vector3(0, 0.6, 0), Vector3(1.0, 1.2, 1.0))
	else:
		var w := float(o.get("w", 1.8))
		for x: float in [-w * 0.5, w * 0.5]:
			r.tube(PackedVector3Array([Vector3(x, 0, -0.3), Vector3(x, 0.04, 0), Vector3(x, 1.5, 0)]), 0.018, "chrome", 6)
			r.pipe(Vector3(x, 0.03, -0.32), Vector3(x, 0.03, 0.32), 0.018, "chrome", 6)
		r.pipe(Vector3(-w * 0.5, 1.5, 0), Vector3(w * 0.5, 1.5, 0), 0.018, "chrome", 7)
		for i in int(w / 0.07):
			if r.rng.randf() < 0.5:
				_garment(r, Vector3(-w * 0.5 + 0.05 + i * 0.07, 1.48, 0), 90 + r.rng.randf_range(-12, 12))
		r.solid(Vector3(0, 0.75, 0), Vector3(w, 1.5, 0.5))
	for i in 2:
		r.vary(Color.from_hsv(r.rng.randf(), 0.35, 0.42), 0.1)
		r.soft(Vector3(r.rng.randf_range(-0.7, 0.7), 0.03, r.rng.randf_range(-0.8, 0.8)), Vector3(0.45, 0.05, 0.36), 0.02, "cloth", r.rng.randf() * 90)


static func _garment(r: PlaceMesh, p: Vector3, yaw: float) -> void:
	r.push(p, yaw)
	r.vary(Color.from_hsv(r.rng.randf(), r.rng.randf_range(0.15, 0.5), r.rng.randf_range(0.22, 0.58)), 0.1)
	var L := r.rng.randf_range(0.6, 0.95)
	r.face([Vector3(-0.18, -L, 0.012), Vector3(0.18, -L, 0.012), Vector3(0.21, -0.10, 0.01), Vector3(0.05, -0.02, 0.006), Vector3(-0.05, -0.02, 0.006), Vector3(-0.21, -0.10, 0.01)], "cloth", true)
	r.pop()


static func _tv_wall(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 4))
	r.tint(0.12)
	r.box(Vector3(-n * 0.62, 0.0, -0.4), Vector3(n * 0.62, 0.75, 0.0), "plastic")
	r.box(Vector3(-n * 0.62, 0.75, -0.06), Vector3(n * 0.62, 2.5, 0.0), "plastic")
	for i in n:
		for lv in 2:
			if r.rng.randf() < 0.3:
				r.tint(0.4)
				r.box(Vector3(-n * 0.62 + 0.62 + i * 1.24 - 0.14, 1.1 + lv * 0.76, -0.09), Vector3(-n * 0.62 + 0.62 + i * 1.24 + 0.14, 1.3 + lv * 0.76, -0.06), "iron")
				continue
			r.push(Vector3(-n * 0.62 + 0.62 + i * 1.24, 1.2 + lv * 0.76, -0.12), 0, -4, r.rng.randf_range(-3, 3))
			r.tint(0.05)
			r.soft(Vector3.ZERO, Vector3(1.12, 0.66, 0.05), 0.01, "plastic")
			r.box(Vector3(-0.53, -0.30, -0.029), Vector3(0.53, 0.30, -0.026), "glass_dark")
			if r.rng.randf() < 0.5:
				r.mark(Vector3(r.rng.randf_range(-0.2, 0.2), 0, -0.03), Vector3(0, 0, -1), 0.5, 0.5, 6)
			r.pop()
	r.solid(Vector3(0, 0.38, -0.2), Vector3(n * 1.24, 0.76, 0.42))


static func _paint_desk(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.2))
	Kitchen._counter(r, {"w": w, "front": ["plastic", [0.16, 0.36, 0.22]], "top": [0.62, 0.60, 0.54], "regs": [w * 0.3], "tips": false})
	for i in 8:
		r.can(Vector3(-w * 0.45 + r.rng.randf() * w * 0.6, 1.05, r.rng.randf_range(-0.2, 0.15)), 0.085, 0.19, r.rng.randi() % 16)
	r.push(Vector3(-w * 0.2, 0, 1.6))
	r.tint(0.24)  # chip wall
	r.box(Vector3(-1.4, 0.7, -0.03), Vector3(1.4, 2.2, 0.03), "plastic")
	for i in 16:
		for j in 9:
			if r.rng.randf() < 0.8:
				r.col = Color.from_hsv(i / 16.0, 0.15 + 0.07 * j, 0.75 - 0.05 * j)
				r.box(Vector3(-1.34 + i * 0.168, 0.78 + j * 0.155, -0.036), Vector3(-1.21 + i * 0.168, 0.90 + j * 0.155, -0.031), "plastic")
	r.pop()
	for i in 4:  # a puddle that dried
		r.col = Color.from_hsv(0.1 + i * 0.22, 0.6, 0.5)
		r.turned(Vector3(r.rng.randf_range(-1.2, 1.2), 0.0, -0.8 + r.rng.randf_range(-0.5, 0.2)), [[r.rng.randf_range(0.15, 0.4), 0.0], [0.1, 0.004], [0.0, 0.004]], "plastic", 14)


# The chemist's shelves behind his counter: narrow bays full of small boxes, pull-out drawers below.
static func _rx(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w)
	r.tint(0.74, 0.73, 0.68)
	r.box(Vector3(-w * 0.5, 0, -0.42), Vector3(w * 0.5, 0.78, 0), "plastic")
	for i in roundi(w / 0.45):
		for j in 3:
			r.vary(Color(0.76, 0.75, 0.70), 0.05)
			r.soft(Vector3(-w * 0.5 + 0.225 + i * 0.45, 0.15 + j * 0.24, -0.43 - (0.12 if r.rng.randf() < 0.15 else 0.0)), Vector3(0.42, 0.21, 0.03), 0.006, "plastic")
	r.box(Vector3(-w * 0.5, 0.78, -0.04), Vector3(w * 0.5, 2.2, 0), "plastic")
	for l in 5:
		var y := 0.80 + l * 0.29
		r.tint(0.74, 0.73, 0.68)
		r.box(Vector3(-w * 0.5, y - 0.015, -0.32), Vector3(w * 0.5, y, 0), "plastic")
		Goods.row(r, Vector3(-w * 0.5 + 0.02, y, -0.18), w - 0.04, 0.2, 0.26, "drugs", float(o.get("full", 0.6)))
	r.solid(Vector3(0, 1.1, -0.21), Vector3(w, 2.2, 0.42))


static func _aisle(r: PlaceMesh, o: Dictionary) -> void:  # hung from the ceiling, both sides
	var y := float(o.get("y", 2.9))
	var t := float(o.get("tilt", 0.0))
	r.push(Vector3(0, y, 0), 0, 0, t)
	r.tint(0.5)
	r.box(Vector3(-0.64, -0.45, -0.02), Vector3(0.64, 0.45, 0.02), "alum")
	for s: float in [1.0, -1.0]:
		r.pic(str(o.print), Vector3(0, 0, 0.012 * s), Vector3(0, 0, s), 1.24)
	r.pop()
	for x: float in [-0.5, 0.5]:
		if t == 0.0 or x > 0.0:
			r.pipe(Vector3(x, y + 0.45, 0), Vector3(x, float(o.get("ceil", 5.4)), 0), 0.004, "iron", 3)


static func _forklift(r: PlaceMesh) -> void:
	r.tint(0.72, 0.50, 0.08)
	r.soft(Vector3(0, 0.62, 0.35), Vector3(1.05, 0.70, 1.5), 0.05, "paint")
	r.soft(Vector3(0, 1.02, 0.85), Vector3(1.05, 0.5, 0.55), 0.06, "paint")
	r.tint(0.10)
	r.soft(Vector3(0, 1.05, 0.30), Vector3(0.5, 0.12, 0.5), 0.04, "vinyl")
	r.soft(Vector3(0, 1.32, 0.55), Vector3(0.5, 0.5, 0.1), 0.04, "vinyl")
	for x: float in [-0.48, 0.48]:
		for z: float in [-0.35, 0.95]:
			r.pipe(Vector3(x, 0.9, z), Vector3(x, 2.15, z), 0.03, "iron", 6)
			r.push(Vector3(x * 1.02, 0.26, z), 0, 0, 90)
			r.tint(0.06)
			r.turned(Vector3(0, -0.11, 0), [[0.10, 0.0], [0.25, 0.0], [0.26, 0.03], [0.26, 0.19], [0.25, 0.22], [0.10, 0.22]], "rubber", 16)
			r.pop()
		r.tint(0.18)
		r.box(Vector3(x * 0.62 - 0.05, 0.1, -0.72), Vector3(x * 0.62 + 0.05, 2.5, -0.62), "iron")
		r.tint(0.5)
		r.box(Vector3(x * 0.6 - 0.06, 0.62, -1.85), Vector3(x * 0.6 + 0.06, 0.66, -0.72), "steel")
	r.box(Vector3(-0.5, 2.13, -0.4), Vector3(0.5, 2.17, 1.0), "iron")
	r.push(Vector3(0, 0.67, -1.25), 4)
	_pallet_load(r, "cartons", 1.05, 0.9)
	r.pop()
	r.solid(Vector3(0, 1.1, 0.3), Vector3(1.1, 2.2, 1.9))
	r.solid(Vector3(0, 0.8, -1.25), Vector3(1.1, 1.4, 1.1))


static func _cart_row(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 6)):
		r.push(Vector3(r.rng.randf_range(-0.04, 0.04), 0, -i * 0.30), r.rng.randf_range(-2, 2))
		Street.cart(r)
		r.pop()
	r.solid(Vector3(0, 0.5, -int(o.get("n", 6)) * 0.15), Vector3(0.6, 1.0, 0.95 + int(o.get("n", 6)) * 0.30))


static func _barricade(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 4)):
		r.push(Vector3((i - 1.5) * 0.85, 0.0 if i % 2 == 0 else 0.15, r.rng.randf_range(-0.2, 0.2)), r.rng.randf() * 360)
		Street.cart(r, [0.0, 86.0, -84.0, 82.0][i % 4])
		r.pop()
	for i in 3:
		r.vary(Color(0.50, 0.38, 0.26), 0.2)
		r.bx(Vector3(r.rng.randf_range(-0.6, 0.6), 0.7 + 0.25 * i, 0.1), Vector3(2.6, 0.16, 0.03), "plank", r.rng.randf_range(-6, 6), 0, r.rng.randf_range(-10, 10))
	r.solid(Vector3(0, 0.6, 0), Vector3(int(o.get("n", 4)) * 0.8, 1.2, 0.9))


static func _banner(r: PlaceMesh, o: Dictionary) -> void:  # a painted cloth across an aisle
	var w := float(o.get("w", 3.0)); var y := float(o.get("y", 3.0)); var h := float(o.get("h", 0.8))
	r.push(Vector3(0, y, 0), 0, 0, float(o.get("tilt", 0.0)))
	r.c3(o.get("color", [0.60, 0.12, 0.10]))
	var n := 8
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var f := func(t: float, up: float) -> Vector3: return Vector3((t - 0.5) * w, (up - 0.5) * h - sin(PI * t) * 0.09, sin(t * 9.0) * 0.05 * (1.0 - up))
		r.face([f.call(b, 0.0), f.call(a, 0.0), f.call(a, 1.0), f.call(b, 1.0)], "cloth", true)
	r.word(str(o.text), str(o.get("font", "oswald")), float(o.get("size", 0.42)), Vector3(0, -0.06, -0.07), 180, Color(0.86, 0.82, 0.70), -1.0, 0.01)
	r.pop()


static func _column(r: PlaceMesh, o: Dictionary) -> void:
	var h := float(o.get("h", 5.5))
	r.c3(o.get("color", [0.62, 0.60, 0.54]))
	r.box(Vector3(-0.13, 0, -0.13), Vector3(0.13, h, 0.13), "paint")
	r.tint(0.75, 0.6, 0.12)
	r.box(Vector3(-0.15, 0, -0.15), Vector3(0.15, 1.1, 0.15), "plastic")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(0.3, h, 0.3))


# A shelf unit that went over, its things all round it (low: you can step over).
static func _fallen(r: PlaceMesh, o: Dictionary) -> void:
	var L := float(o.get("w", 3.6))
	r.push(Vector3(0, 0.28, 0), 0, 76)
	r.tint(0.60, 0.58, 0.52)
	r.box(Vector3(-L * 0.5, -0.1, -0.02), Vector3(L * 0.5, 1.6, 0.02), "paint")
	for i in 4:
		r.box(Vector3(-L * 0.5, 0.1 + i * 0.42, -0.4), Vector3(L * 0.5, 0.13 + i * 0.42, 0.4), "paint")
	r.pop()
	_spill(r, {"n": 40, "rad": L * 0.55})
	r.solid(Vector3(0, 0.3, -0.75), Vector3(L, 0.62, 1.7))


static func _spill(r: PlaceMesh, o: Dictionary) -> void:
	var rad := float(o.get("rad", 1.4))
	for i in int(o.get("n", 24)):
		var a := r.rng.randf() * TAU
		var q := sqrt(r.rng.randf()) * rad
		var p := Vector3(sin(a) * q, 0.0, cos(a) * q)
		var u := r.rng.randf()
		if u < 0.45:
			r.push(p + Vector3.UP * 0.03, r.rng.randf() * 360, 90)
			r.pack(Vector3(0, -0.12, 0), Vector3(0.17, 0.24, 0.055), r.rng.randi() % 64)
			r.pop()
		elif u < 0.75:
			r.push(p + Vector3.UP * 0.038, r.rng.randf() * 360, 0, 90)
			r.can(Vector3(0, -0.05, 0), 0.038, 0.11, r.rng.randi() % 16, r.rng.randf() * 360)
			r.pop()
		elif u < 0.88:
			r.push(p + Vector3.UP * 0.04, r.rng.randf() * 360, 84)
			r.pack(Vector3(0, -0.14, 0), Vector3(0.19, 0.28, 0.08), 64 + r.rng.randi() % 32)
			r.pop()
		else:
			Goods.carton(r, p, Vector3(0.38, 0.03 if r.rng.randf() < 0.5 else 0.26, 0.3), r.rng.randf() * 360, r.rng.randf() < 0.5)


static func _doors_display(r: PlaceMesh, o: Dictionary) -> void:  # doors for sale, standing in a row
	for i in int(o.get("n", 6)):
		r.push(Vector3(i * 0.32, 0, 0), 62)
		r.tint(0.24)
		r.box(Vector3(-0.5, 0, -0.05), Vector3(0.5, 0.06, 0.05), "iron")
		r.vary([Color(0.52, 0.36, 0.22), Color(0.72, 0.70, 0.62), Color(0.42, 0.14, 0.10), Color(0.24, 0.32, 0.26)][i % 4], 0.08)
		r.box(Vector3(-0.44, 0.06, -0.022), Vector3(0.44, 2.1, 0.022), "wood")
		for y: float in [0.45, 1.35]:
			for x: float in [-0.2, 0.2]:
				r.soft(Vector3(x, y + 0.2, -0.026), Vector3(0.3, 0.66, 0.012), 0.004, "wood")
		r.pop()
	r.solid(Vector3(int(o.get("n", 6)) * 0.16 - 0.16, 1.05, 0), Vector3(int(o.get("n", 6)) * 0.32 + 0.3, 2.1, 0.9))


static func _cartons(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 5))
	for i in n:
		var s := Vector3(r.rng.randf_range(0.36, 0.6), r.rng.randf_range(0.28, 0.45), r.rng.randf_range(0.34, 0.5))
		Goods.carton(r, Vector3(r.rng.randf_range(-0.7, 0.7), 0.0 if i < 3 else 0.42, r.rng.randf_range(-0.4, 0.4)), s, r.rng.randf_range(-40, 40), i == n - 1)
	r.solid(Vector3(0, 0.25, 0), Vector3(1.5, 0.5, 1.0))


# What ten years of looting leave on a floor of w x d: flattened and whole cartons, papers, tins, packages, bags, glass, bits of ceiling, a trail of leaves by the doors.
static func _litter(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.d)
	var kind := str(o.get("kind", "shop"))  # shop | office (papers and folders) | yard (offcuts, sacks)
	for i in int(o.get("n", w * d * 0.9)):
		# in drifts, not evenly: pull towards a few heaps
		var h := Vector2(sin(i % 7 * 2.4), cos(i % 7 * 3.7)) * 0.33
		var p := Vector3((h.x + r.rng.randfn(0.0, 0.17)) * w, 0.004, (h.y + r.rng.randfn(0.0, 0.17)) * d)
		if absf(p.x) > w * 0.5 or absf(p.z) > d * 0.5:
			continue
		var yaw := r.rng.randf() * 360.0
		var roll := r.rng.randf()
		if kind == "yard" and roll < 0.45:
			r.vary(Color(0.52, 0.38, 0.24), 0.2)
			r.bx(p + Vector3.UP * 0.02, Vector3(r.rng.randf_range(0.2, 1.1), 0.03, r.rng.randf_range(0.05, 0.12)), "wood", yaw, 0, r.rng.randf_range(-3, 3))
		elif roll < (0.75 if kind == "office" else 0.26):
			r.vary([Color(0.74, 0.72, 0.64), Color(0.62, 0.58, 0.48), Color(0.66, 0.60, 0.36)][r.rng.randi() % 3], 0.12)
			r.bx(p + Vector3.UP * r.rng.randf() * 0.004, Vector3(0.21, 0.002, 0.29), "paint", yaw, r.rng.randf_range(-3, 3))
		elif roll < 0.40:  # a flattened carton
			r.vary(Color(0.52, 0.40, 0.27), 0.16)
			r.bx(p + Vector3.UP * 0.008, Vector3(r.rng.randf_range(0.5, 1.1), 0.008, r.rng.randf_range(0.35, 0.7)), "cloth", yaw, r.rng.randf_range(-2, 2))
		elif roll < 0.48:
			Goods.carton(r, p, Vector3(r.rng.randf_range(0.28, 0.5), r.rng.randf_range(0.2, 0.36), r.rng.randf_range(0.26, 0.4)), yaw, r.rng.randf() < 0.7)
		elif roll < 0.66:
			r.push(p + Vector3.UP * 0.03, yaw, 90)
			r.pack(Vector3.ZERO, Vector3(0.14, 0.2, 0.055), r.rng.randi() % 96)
			r.pop()
		elif roll < 0.80:
			r.push(p + Vector3.UP * 0.038, yaw, 90)
			r.can(Vector3.ZERO, 0.038, 0.11, r.rng.randi() % 16)
			r.pop()
		elif roll < 0.88:
			r.vary(Color(0.66, 0.66, 0.60), 0.2)
			r.soft(p + Vector3.UP * 0.04, Vector3(0.28, 0.09, 0.2), 0.04, "plastic", yaw, r.rng.randf_range(-20, 20))
		else:  # broken tile, plaster
			for k in 4:
				r.vary(Color(0.62, 0.59, 0.51), 0.14)
				r.bx(p + Vector3(r.rng.randf_range(-0.3, 0.3), 0.01, r.rng.randf_range(-0.3, 0.3)), Vector3(r.rng.randf_range(0.06, 0.24), 0.02, r.rng.randf_range(0.05, 0.2)), "plaster", r.rng.randf() * 90, r.rng.randf_range(-6, 6))


# A coloured stripe along a wall at +z with the department's name in big letters.
static func _wall_band(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var y := float(o.get("y", 3.0)); var h := float(o.get("h", 1.0))
	r.c3(o.get("color", [0.50, 0.12, 0.10]))
	r.box(Vector3(-w * 0.5, y, -0.03), Vector3(w * 0.5, y + h, -0.004), "paint")
	r.c3(o.get("trim", [0.80, 0.74, 0.60]))
	for yy: float in [y - 0.05, y + h]:
		r.box(Vector3(-w * 0.5, yy, -0.05), Vector3(w * 0.5, yy + 0.05, -0.004), "wood")
	if str(o.get("text", "")) != "":
		var ink: Array = o.get("ink", [0.88, 0.82, 0.68])
		r.fit = w * 0.94
		r.word(str(o.text), str(o.get("font", "oswald")), h * 0.62, Vector3(float(o.get("x", 0.0)), y + h * 0.5, -0.03), 180, Color(ink[0], ink[1], ink[2]), -1.0, 0.05, 0.0)
		r.fit = 0.0


# A stack for the special offer: pallet, cartons or tins piled up and half taken, price on a stick.
static func _promo(r: PlaceMesh, o: Dictionary) -> void:
	Street.add(r, "pallets", {"n": 1})
	var kind := str(o.get("kind", "cans"))
	for l in 5:
		for i in 3:
			for j in 3:
				if r.rng.randf() < 0.86 - l * 0.2:
					var p := Vector3((i - 1) * 0.34 + r.rng.randf_range(-0.02, 0.02), 0.15 + l * 0.22, (j - 1) * 0.34)
					if kind == "cans" and l > 1:
						for c in 4:
							r.can(p + Vector3((c % 2 - 0.5) * 0.1, 0, (c / 2 - 0.5) * 0.1), 0.045, 0.12, int(o.get("cell", 3)))
					else:
						Goods.carton(r, p, Vector3(0.33, 0.215, 0.33), r.rng.randf_range(-4, 4), r.rng.randf() < 0.1)
	r.tint(1)
	r.pipe(Vector3(0.55, 0, 0), Vector3(0.55, 1.55, 0), 0.014, "chrome", 6)
	r.pic("price_%d" % (r.rng.randi() % 6), Vector3(0.55, 1.7, -0.02), Vector3(0, 0, -1), 0.42, 0, "plastic")
	r.solid(Vector3(0, 0.45, 0), Vector3(1.15, 0.9, 1.05))
