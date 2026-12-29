# PlaceGoods - D-224 things on shelves: rows of packages, cans, bottles, sacks and cartons as left after the first week (gaps, fallen ones, one kind next to another
# in runs like a real shelf). kinds: mix, boxes (cardboard cartons), food, cans, bags, drinks, drugs, tools, toys, linen, paint. Depends on: PlaceMesh.
extends RefCounted


# Fills L metres from p along +x, at most h high and d deep; front to -z.
static func row(r: PlaceMesh, p: Vector3, L: float, h: float, d: float, kind: String, full: float) -> void:
	var x := 0.02
	while x < L - 0.06:
		if r.rng.randf() > full:
			x += r.rng.randf_range(0.10, 0.45)
			continue
		var what := kind
		if kind == "mix":
			what = ["food", "cans", "boxes", "bags", "drinks"][r.rng.randi() % 5]
		var run := r.rng.randi_range(2, 6)
		var cell := r.rng.randi()
		match what:
			"food", "drugs", "toys":
				var w := r.rng.randf_range(0.11, 0.20) if what != "drugs" else r.rng.randf_range(0.05, 0.10)
				var hh := minf(h, w * r.rng.randf_range(1.3, 1.6))
				for i in run:
					if x + w > L: break
					var fallen := r.rng.randf() < 0.06
					if fallen:
						r.push(p + Vector3(x + w * 0.5, 0.03, -d * 0.2), r.rng.randf_range(-30, 30), 90)
						r.pack(Vector3.ZERO, Vector3(w, hh, 0.055), cell % 64)
						r.pop()
					elif r.rng.randf() < 0.86:
						r.pack(p + Vector3(x + w * 0.5, 0, -d * 0.5 + 0.06 + r.rng.randf_range(0.0, d * 0.35)), Vector3(w * 0.96, hh, minf(d * 0.6, 0.10)), cell % 64, r.rng.randf_range(-5, 5))
					x += w
			"cans", "paint":
				var rad := 0.038 if what == "cans" else 0.085
				var ch := 0.11 if what == "cans" else 0.19
				for i in run + 2:
					if x + rad * 2.0 > L: break
					var rows := maxi(1, int(d / (rad * 2.4)))
					for z in mini(rows, 2):
						for lv in (2 if h > ch * 2.1 and r.rng.randf() < 0.4 else 1):
							if r.rng.randf() < 0.75:
								r.can(p + Vector3(x + rad, lv * ch, -d * 0.5 + rad + 0.02 + z * rad * 2.1), rad, ch, cell % 16, r.rng.randf_range(-60, 60))
					x += rad * 2.1
			"drinks":
				var bh := minf(h, 0.27)
				for i in run + 1:
					if x + 0.09 > L: break
					for z in (2 if d > 0.3 else 1):
						if r.rng.randf() < 0.72:
							bottle(r, p + Vector3(x + 0.04, 0, -d * 0.5 + 0.06 + z * 0.11), bh, 16 + cell % 16)
					x += 0.088
			"bags":
				for i in run:
					if x + 0.2 > L: break
					if r.rng.randf() < 0.85:
						r.push(p + Vector3(x + 0.1, 0, -d * 0.25), r.rng.randf_range(-10, 10), r.rng.randf_range(-12, 4))
						r.pack(Vector3.ZERO, Vector3(0.19, minf(h, 0.29), 0.09), 64 + cell % 32)
						r.pop()
					x += 0.2
			"linen":
				for i in run:
					if x + 0.34 > L: break
					var c := Color.from_hsv(r.rng.randf(), 0.25, 0.62)
					for lv in int(minf(h, 0.4) / 0.06):
						if r.rng.randf() < 0.85:
							r.vary(c, 0.12)
							r.soft(p + Vector3(x + 0.17, 0.03 + lv * 0.058, 0), Vector3(0.32, 0.055, minf(d, 0.4)), 0.022, "cloth", r.rng.randf_range(-4, 4))
					x += 0.36
			"tools":
				r.c3([[0.62, 0.14, 0.08], [0.14, 0.26, 0.44], [0.78, 0.60, 0.12], [0.18, 0.18, 0.18]][cell % 4], 0.08)
				var w := r.rng.randf_range(0.2, 0.4)
				if x + w < L:
					r.soft(p + Vector3(x + w * 0.5, minf(h, 0.2) * 0.5, 0), Vector3(w, minf(h, 0.2), minf(d, 0.28)), 0.02, "plastic", r.rng.randf_range(-6, 6))
					r.tint(0.1)
					r.pipe(p + Vector3(x + w * 0.3, minf(h, 0.2) + 0.03, 0), p + Vector3(x + w * 0.7, minf(h, 0.2) + 0.03, 0), 0.012, "plastic", 5)
				x += w + 0.04
			_:
				var w := r.rng.randf_range(0.24, 0.44)
				if x + w > L: w = L - x
				var hh := minf(h, r.rng.randf_range(0.18, 0.34))
				carton(r, p + Vector3(x + w * 0.5, 0, r.rng.randf_range(-0.03, 0.03)), Vector3(w - 0.02, hh, minf(d, 0.40)), r.rng.randf_range(-6, 6), r.rng.randf() < 0.25)
				x += w + 0.02
	r.plain()


static func bottle(r: PlaceMesh, p: Vector3, h: float, cell: int) -> void:
	r.col = [Color(0.20, 0.08, 0.04), Color(0.50, 0.56, 0.58), Color(0.12, 0.30, 0.12), Color(0.62, 0.36, 0.06)][cell % 4]
	r.turned(p, [[0.034, 0.0], [0.036, h * 0.55], [0.030, h * 0.68], [0.013, h * 0.84], [0.013, h * 0.93]], "bottles", 6)
	r.can(p + Vector3.UP * h * 0.18, 0.0365, h * 0.36, cell, r.rng.randf_range(-60, 60), false)
	r.vary(Color(0.7, 0.68, 0.62), 0.2)
	r.turned(p + Vector3.UP * h * 0.92, [[0.016, 0.0], [0.016, h * 0.07], [0.0, h * 0.07]], "plastic", 5)


# A potato, or what is left of it: an egg by its half sizes with few sides (there are hundreds).
static func lump(r: PlaceMesh, c: Vector3, half: Vector3, yaw: float) -> void:
	r.push(c, yaw)
	r.frame = r.frame * Transform3D(Basis.from_scale(Vector3(1, 1, half.z / half.x)), Vector3.ZERO)
	r.turned(Vector3.ZERO, [[0.0, -half.y], [half.x * 0.75, -half.y * 0.6], [half.x, 0.0], [half.x * 0.7, half.y * 0.7], [0.0, half.y]], "carpet", 6)
	r.pop()


static func carton(r: PlaceMesh, p: Vector3, s: Vector3, yaw := 0.0, open := false) -> void:
	r.push(p, yaw)
	r.vary(Color(0.55, 0.42, 0.28), 0.14)
	r.box(Vector3(-s.x * 0.5, 0, -s.z * 0.5), Vector3(s.x * 0.5, s.y, s.z * 0.5), "cloth")
	if open:
		for e: float in [-1.0, 1.0]:
			r.bx(Vector3(e * (s.x * 0.5 + 0.03), s.y + 0.05, 0), Vector3(0.006, s.x * 0.34, s.z), "cloth", 0, 0, -e * 32)
		r.tint(0.10, 0.08, 0.06)
		r.box(Vector3(-s.x * 0.46, s.y, -s.z * 0.46), Vector3(s.x * 0.46, s.y + 0.002, s.z * 0.46), "paint")
	else:
		r.tint(0.64, 0.54, 0.36)
		r.box(Vector3(-0.025, s.y, -s.z * 0.5 - 0.002), Vector3(0.025, s.y + 0.002, s.z * 0.5 + 0.002), "plastic")
	r.pop()
