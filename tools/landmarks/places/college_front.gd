# PlaceCollegeFront - D-227 the outside of Central Community College: slate = charcoal concrete with a split-slate face over a stretch of wall, brick_box = a brick box standing out of a
# wall round a window band, attic = a higher room over the roof with a strip of glass, elbow = the three-cornered glass-roofed yard between its two wings, lock_wall = what divides them (lockers, desks, welded plate), bike_rack, gas_cage, scrap_heap,
# container, prairie (grown-out bunch grass), greenhouse, garden_row, coop. Front = -z, y 0 = ground (elbow: the frame of the place). Depends on: PlaceMesh, openings.gd, police.gd (lockers).
extends RefCounted

const Openings := preload("res://tools/landmarks/places/openings.gd")
const G := 0.12
static var Police: GDScript = load("res://tools/landmarks/places/police.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"slate": _slate(r, o)
		"brick_box": _brick_box(r, o)
		"attic": _attic(r, o)
		"elbow": _elbow(r, o)
		"lock_wall": _lock_wall(r, o)
		"bike_rack": _bikes(r, o)
		"gas_cage": _gas_cage(r, o)
		"scrap_heap": _scrap(r, o)
		"container": _container(r, o)
		"prairie": _prairie(r, o)
		"greenhouse": _greenhouse(r, o)
		"garden_row": _garden_row(r, o)
		"coop": _coop(r, o)
		"vent_stack": _vent(r, o)
		_: return false
	r.plain()
	return true


# w wide, y0..y1: panels 2.4 m wide of rough slate courses, every stone its own depth and grey; rust runs from the bolts.
static func _slate(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var y0 := float(o.get("y0", -0.2)); var y1 := float(o.y1)
	var c: Array = o.get("color", [0.205, 0.21, 0.225])
	var n := maxi(1, roundi(w / 2.4))
	r.tint(0.10)
	r.box(Vector3(-w * 0.5, y0, -0.05), Vector3(w * 0.5, y1, 0.0), "stone")
	for i in n:
		var a := lerpf(-w * 0.5, w * 0.5, float(i) / n) + 0.012; var b := lerpf(-w * 0.5, w * 0.5, float(i + 1) / n) - 0.012
		var y := y0
		while y < y1 - 0.02:
			var h := minf(r.rng.randf_range(0.16, 0.42), y1 - y)
			if y1 - y - h < 0.12:
				h = y1 - y
			var s := a
			while s < b - 0.01:
				var L := minf(r.rng.randf_range(0.55, 1.5), b - s)
				if b - s - L < 0.3:
					L = b - s
				r.c3(c, 0.17)
				r.box(Vector3(s + 0.002, y + 0.002, -0.05 - r.rng.randf_range(0.012, 0.055)), Vector3(s + L - 0.002, y + h - 0.002, -0.04), "stone", false)
				s += L
			y += h
	for i in maxi(1, int(w / 5.0)):
		r.mark(Vector3(r.rng.randf_range(-w * 0.45, w * 0.45), y1 - 0.8, -0.115), Vector3(0, 0, -1), 1.3, 1.5, 1)


# A brick box w wide, y0..y1, d deep, with a deep window band [s0, s1, foot, head] cut into its face; its underside is boarded with timber.
static func _brick_box(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var y0 := float(o.y0); var y1 := float(o.y1); var d := float(o.get("d", 0.7))
	var c: Array = o.color
	var holes: Array = o.get("holes", [])
	r.c3(c, 0.03)
	var f := ["x", -d, -1.0]
	r.wface(f, -w * 0.5, w * 0.5, y0, y1, 0.0, "brick", holes)
	r.wface(["z", -w * 0.5, -1.0], -d, 0.0, y0, y1, 0.0, "brick")
	r.wface(["z", w * 0.5, 1.0], -d, 0.0, y0, y1, 0.0, "brick")
	r.c3([0.46, 0.31, 0.20])
	r.level([-w * 0.5, -d, w * 0.5, 0.0], y0, "plank", [], true)
	r.c3([0.19, 0.18, 0.18])
	r.box(Vector3(-w * 0.5 - 0.05, y1, -d - 0.05), Vector3(w * 0.5 + 0.05, y1 + 0.09, 0.0), "alum")
	for h: Array in holes:
		r.c3([0.17, 0.17, 0.18])
		r.wbox(f, float(h[0]), float(h[0]) + 0.05, h[2], h[3], -d + 0.02, 0.06, "alum")
		r.wbox(f, float(h[1]) - 0.05, h[1], h[2], h[3], -d + 0.02, 0.06, "alum")
		r.wbox(f, h[0], h[1], float(h[3]) - 0.05, h[3], -d + 0.02, 0.06, "alum")
		r.wbox(f, h[0], h[1], float(h[2]), float(h[2]) + 0.05, -d + 0.02, 0.06, "alum")
	r.solid(Vector3(0, (y0 + y1) * 0.5, -d * 0.5), Vector3(w, y1 - y0, d)) if holes.is_empty() else r.solid(Vector3(0, (y0 + float(holes[0][2])) * 0.5, -d * 0.5), Vector3(w, float(holes[0][2]) - y0, d))


# A higher room showing over the roof: rect in the frame of the place, from y0 to y1, brick or slate with a strip of glass under its thin roof ("glass": sides).
static func _attic(r: PlaceMesh, o: Dictionary) -> void:
	var q: Array = o.rect; var y0 := float(o.y0); var y1 := float(o.y1); var g0 := y1 - 1.0
	for f: Array in [["n", "x", q[1], -1.0, q[0], q[2]], ["s", "x", q[3], 1.0, q[0], q[2]], ["w", "z", q[0], -1.0, q[1], q[3]], ["e", "z", q[2], 1.0, q[1], q[3]]]:
		var face := [f[1], f[2], f[3]]
		var glazed: bool = str(f[0]) in o.get("glass", [])
		r.c3(o.color, 0.03)
		r.wface(face, f[4], f[5], y0, g0 if glazed else y1 - 0.12, 0.0, str(o.get("mat", "stone")))
		if not glazed:
			continue
		var n := maxi(1, roundi((float(f[5]) - float(f[4])) / 1.55))
		r.tint(0.06)
		r.wquad(face, f[4], f[5], g0, y1 - 0.1, -0.35, "paint")
		for i in n:
			var a := lerpf(f[4], f[5], float(i) / n) + 0.03; var b := lerpf(f[4], f[5], float(i + 1) / n) - 0.03
			if r.rng.randf() < 0.14:
				Openings._shards(r, face, a, b, g0 + 0.04, y1 - 0.12)
			else:
				r.plain()
				r.wquad(face, a, b, g0, y1 - 0.1, -0.04, "glass")
				r.wquad(face, a, b, g0, y1 - 0.1, -0.05, "glass_dark")
			r.c3([0.17, 0.17, 0.18])
			r.wbox(face, a - 0.06, a, g0, y1 - 0.1, -0.12, 0.02, "alum")
		r.wbox(face, f[4], f[5], g0 - 0.05, g0 + 0.03, -0.15, 0.05, "alum")
	var e := float(o.get("eaves", 0.7))
	r.c3([0.46, 0.31, 0.20])
	r.level([float(q[0]) - e, float(q[1]) - e, float(q[2]) + e, float(q[3]) + e], y1 - 0.1, "plank", [], true)
	r.tint(0.40, 0.39, 0.37)
	r.level([float(q[0]) - e, float(q[1]) - e, float(q[2]) + e, float(q[3]) + e], y1 + 0.16, "asphalt")
	r.c3([0.17, 0.17, 0.18])
	for f: Array in [["x", float(q[1]) - e, -1.0, float(q[0]) - e, float(q[2]) + e], ["x", float(q[3]) + e, 1.0, float(q[0]) - e, float(q[2]) + e], ["z", float(q[0]) - e, -1.0, float(q[1]) - e, float(q[3]) + e], ["z", float(q[2]) + e, 1.0, float(q[1]) - e, float(q[3]) + e]]:
		r.wbox(f, f[3], f[4], y1 - 0.12, y1 + 0.18, -0.06, 0.02, "alum")
	r.solid(Vector3((float(q[0]) + float(q[2])) * 0.5, (y0 + y1) * 0.5, (float(q[1]) + float(q[3])) * 0.5), Vector3(float(q[2]) - float(q[0]), y1 - y0, float(q[3]) - float(q[1])))


# The three-cornered yard: a = [x0, z0] corner, b = [x1, z0], c = [x1, z1] (a right angle at b). Wall z0 and the long side belong to the wings; b-c is a glass front, over all of it a glass roof
# on steel. y = its height.
static func _elbow(r: PlaceMesh, o: Dictionary) -> void:
	var x0 := float(o.x0); var x1 := float(o.x1); var z0 := float(o.z0); var z1 := float(o.z1); var H := float(o.get("y", 4.5))
	var at := func(x: float) -> float: return lerpf(z0, z1, (x - x0) / (x1 - x0))   # the long side at x
	r.zone = r.zone_at("g", x1 - 1.0, z0 + 1.0)
	r.c3([0.56, 0.54, 0.49])
	r.face([Vector3(x0, G, z0), Vector3(x1, G, z1), Vector3(x1, G, z0)], "concrete")
	for i in 14:  # joints of the paving
		var x := lerpf(x0, x1, (i + 0.5) / 14)
		r.tint(0.25, 0.24, 0.22)
		r.box(Vector3(x - 0.008, G, z0), Vector3(x + 0.008, G + 0.003, at.call(x)), "paint", false)
	_prism(r, [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1)], -0.8, G)
	r.zone = "out"
	# steel: a beam along each side, rafters every 1.75 m, purlins every 1.6 m
	var steel := [0.20, 0.21, 0.22]
	var n := 12
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		r.c3(steel, 0.05)
		if float(at.call(x)) - z0 > 0.3:
			r.box(Vector3(x - 0.05, H - 0.24, z0), Vector3(x + 0.05, H, at.call(x)), "alum")
	var m := int((z1 - z0) / 1.6)
	for j in m:
		var za := z0 + (z1 - z0) * j / m; var zb := z0 + (z1 - z0) * (j + 1) / m
		r.c3(steel, 0.05)
		r.box(Vector3(lerpf(x0, x1, float(j) / m), H - 0.06, za - 0.03), Vector3(x1, H + 0.02, za + 0.03), "alum")
		for i in n:
			var xa := lerpf(x0, x1, float(i) / n) + 0.03; var xb := lerpf(x0, x1, float(i + 1) / n) - 0.03
			var a1 := minf(zb - 0.03, float(at.call(xa))); var b1 := minf(zb - 0.03, float(at.call(xb)))
			if b1 - za < 0.15 or r.rng.randf() < 0.13:
				continue  # beyond the long side, or the pane is gone
			var p := [Vector3(xa, H + 0.012, za + 0.03), Vector3(xa, H + 0.012, maxf(a1, za + 0.03)), Vector3(xb, H + 0.012, b1), Vector3(xb, H + 0.012, za + 0.03)]
			if r.rng.randf() < 0.16:   # one that was mended with tin
				r.c3([0.42, 0.40, 0.37], 0.12)
				r.quad(p[0], p[1], p[2], p[3], "corrugated")
				r.quad(p[3], p[2], p[1], p[0], "corrugated")
			else:
				r.plain()
				r.quad(p[0], p[1], p[2], p[3], "glass")
				r.quad(p[3], p[2], p[1], p[0], "glass")
	_prism(r, [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1)], H - 0.1, H + 0.02)
	# the glass front on x1
	var f := ["z", x1, 1.0]
	r.c3(o.get("base", [0.205, 0.21, 0.225]), 0.03)
	r.wbox(f, z0, z1, -0.3, 0.55, -0.15, 0.15, "stone")
	r.solid(Vector3(x1, (0.55 + H) * 0.5, (z0 + z1) * 0.5), Vector3(0.12, H - 0.5, z1 - z0))
	r.solid(Vector3(x1, 0.1, (z0 + z1) * 0.5), Vector3(0.3, 0.9, z1 - z0))
	var bays := roundi((z1 - z0) / 1.5)
	for i in bays + 1:
		var s := lerpf(z0, z1, float(i) / bays)
		r.c3(steel, 0.05)
		r.wbox(f, s - 0.04, s + 0.04, 0.55, H, -0.12, 0.05, "alum")
	for y: float in [0.57, 2.5, H - 0.02]:
		r.c3(steel, 0.05)
		r.wbox(f, z0, z1, y - 0.03, y + 0.03, -0.10, 0.03, "alum")
	r.wbox(f, z0 - 0.15, z1, H, H + 0.26, -0.2, 0.12, "alum")
	for i in bays:
		var a := lerpf(z0, z1, float(i) / bays) + 0.04; var b := lerpf(z0, z1, float(i + 1) / bays) - 0.04
		for q: Array in [[0.60, 2.47], [2.53, H - 0.05]]:
			var roll := r.rng.randf()
			if roll < 0.16:
				Openings._shards(r, f, a, b, q[0], q[1])
			else:
				r.plain()
				r.wquad(f, a, b, q[0], q[1], -0.03, "glass")
				r.wquad(["z", x1, -1.0], a, b, q[0], q[1], 0.03, "glass")
			if roll < 0.10 or roll > 0.90:
				Openings._boards(r, ["z", x1 + 0.03, 1.0], a, b, float(q[0]) + 0.05, float(q[1]) - 0.05, 5)
	r.zone = r.zone_at("far", x1 - 1.0, z0 + 1.0)
	r.plain()
	r.wquad(f, z0, z1, 0.55, H, -0.06, "glass_dark")
	r.zone = "out"


static func _prism(r: PlaceMesh, pts: Array, y0: float, y1: float) -> void:  # a solid with a drawn outline, for floors that are no rectangles
	var cs := CollisionShape3D.new()
	var c := ConvexPolygonShape3D.new()
	var p := PackedVector3Array()
	for q: Vector2 in pts:
		p.append_array([r.frame * Vector3(q.x, y0, q.y), r.frame * Vector3(q.x, y1, q.y)])
	c.points = p
	cs.shape = c
	r.k.body.add_child(cs)


# The wall between the living and the lost, w along x from 0, a gap [from, to] for the gate: school lockers on their backs of plate, tables on edge, bars welded across, paint and names.
static func _lock_wall(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.get("h", 3.0)); var gap: Array = o.get("gap", [0, 0])
	var x := 0.0
	var i := 0
	while x < w - 0.25:
		var s := minf([0.92, 1.24, 0.92, 1.55][i % 4], w - x)
		if x + s > float(gap[0]) and x < float(gap[1]):
			if float(gap[0]) - x > 0.35:
				s = float(gap[0]) - x
			else:
				x = float(gap[1])
				i += 1
				continue
		r.push(Vector3(x + s * 0.5, 0, 0), 0, r.rng.randf_range(-2.5, 1.5))
		match i % 4:
			0, 2:  # lockers: a row standing, a row lying over it
				var c: Array = [[0.18, 0.30, 0.42], [0.42, 0.20, 0.14], [0.16, 0.34, 0.30]][(i / 2) % 3]
				var k := maxi(1, roundi(s / 0.31))
				for e in k:
					var a := -s * 0.5 + s * e / k
					r.c3(c, 0.16)
					r.box(Vector3(a + 0.004, 0, -0.24), Vector3(a + s / k - 0.004, 1.83, 0.24), "paint", false)
					r.c3([c[0] * 0.6, c[1] * 0.6, c[2] * 0.6])
					for v in 3:
						for z: float in [-0.243, 0.243]:
							r.box(Vector3(a + 0.07, 1.62 + v * 0.05, minf(z, z * 0.98)), Vector3(a + s / k - 0.07, 1.632 + v * 0.05, maxf(z, z * 0.98)), "paint", false)
					r.plain()
					r.bx(Vector3(a + s / k - 0.06, 1.0, -0.255), Vector3(0.03, 0.12, 0.02), "chrome")
				r.c3(c, 0.2)
				r.box(Vector3(-s * 0.5, 1.84, -0.2), Vector3(s * 0.5, minf(h, 2.32), 0.26), "paint")
				r.c3([0.33, 0.21, 0.14], 0.2)
				if h > 2.4:
					r.box(Vector3(-s * 0.5 + 0.02, 2.33, -0.1), Vector3(s * 0.5 - 0.02, h, -0.07), "corrugated")
			1:  # plate steel with weld seams, bars over it
				r.c3([0.36, 0.33, 0.30], 0.1)
				for y in 3:
					var y0 := h * y / 3.0
					r.c3([0.38, 0.33, 0.29] if y % 2 == 0 else [0.30, 0.31, 0.32], 0.14)
					r.box(Vector3(-s * 0.5, y0, -0.03 - 0.012 * (y % 2)), Vector3(s * 0.5, y0 + h / 3.0 - 0.01, 0.03), "rust" if y == 1 else "steel")
				for y: float in [0.4, 1.35, 2.3]:
					r.c3([0.22, 0.20, 0.19], 0.1)
					r.pipe(Vector3(-s * 0.5 - 0.25, y, -0.09), Vector3(s * 0.5 + 0.25, y + r.rng.randf_range(-0.12, 0.12), -0.09), 0.026, "iron", 6)
			3:  # desks on edge, two high, their legs through each other
				for y in 2:
					var y0 := 0.02 + y * 0.78
					r.c3([0.60, 0.48, 0.34], 0.12)
					r.bx(Vector3(0, y0 + 0.38, -0.06 + 0.1 * y), Vector3(s - 0.02, 0.74, 0.035), "wood", r.rng.randf_range(-3, 3), 0, r.rng.randf_range(-2, 2))
					for e: float in [-1.0, 1.0]:
						r.c3([0.42, 0.42, 0.43], 0.08)
						r.pipe(Vector3(e * s * 0.42, y0 + 0.1, 0.0), Vector3(e * s * 0.4, y0 + 0.12, 0.66), 0.016, "chrome", 6)
						r.pipe(Vector3(e * s * 0.42, y0 + 0.66, 0.0), Vector3(e * s * 0.4, y0 + 0.64, 0.66), 0.016, "chrome", 6)
				r.c3([0.45, 0.30, 0.18], 0.2)
				for y: float in [1.72, 2.02, 2.32, 2.62]:
					if y < h:
						r.bx(Vector3(0, y, 0.02), Vector3(s + 0.3, 0.2, 0.03), "plank", 0, 0, r.rng.randf_range(-4, 4))
		r.pop()
		r.solid(Vector3(x + s * 0.5, h * 0.5, 0), Vector3(s, h, 0.46))
		x += s
		i += 1
	if float(gap[1]) > float(gap[0]):  # the gate's frame of girders
		for s: float in [float(gap[0]) - 0.02, float(gap[1]) + 0.02]:
			r.c3([0.46, 0.34, 0.10], 0.08)
			r.box(Vector3(s - 0.09, 0, -0.16), Vector3(s + 0.09, h + 0.12, 0.16), "paint")
			r.solid(Vector3(s, h * 0.5, 0), Vector3(0.2, h, 0.34))
		r.c3([0.46, 0.34, 0.10], 0.08)
		r.box(Vector3(float(gap[0]) - 0.1, h - 0.08, -0.12), Vector3(float(gap[1]) + 0.1, h + 0.12, 0.12), "paint")
		r.solid(Vector3((float(gap[0]) + float(gap[1])) * 0.5, h + 0.02, 0), Vector3(float(gap[1]) - float(gap[0]), 0.2, 0.24))


# Inverted-U stands with a few bicycles locked to them for good.
static func _bikes(r: PlaceMesh, o: Dictionary) -> void:
	for i in int(o.get("n", 5)):
		r.push(Vector3(i * 0.9, 0, 0), 0, r.rng.randf_range(-3, 3))
		r.c3([0.24, 0.36, 0.44], 0.1)
		r.tube(PackedVector3Array([Vector3(0, 0, -0.4), Vector3(0, 0.78, -0.4), Vector3(0, 0.86, -0.32), Vector3(0, 0.86, 0.32), Vector3(0, 0.78, 0.4), Vector3(0, 0, 0.4)]), 0.026, "paint", 8)
		r.solid(Vector3(0, 0.43, 0), Vector3(0.1, 0.86, 0.84))
		if r.rng.randf() < float(o.get("bikes", 0.6)):
			var down := r.rng.randf() < 0.3
			r.push(Vector3(0.16, 0.02 if down else 0.0, r.rng.randf_range(-0.1, 0.1)), 0, 0, -80.0 if down else -7.0)
			var c: Array = [[0.46, 0.10, 0.08], [0.12, 0.20, 0.34], [0.30, 0.32, 0.30], [0.52, 0.40, 0.10]][r.rng.randi() % 4]
			for z: float in [-0.52, 0.52]:
				if r.rng.randf() < 0.8:
					r.push(Vector3(0, 0.33, z), 0, 0, 90)
					r.tint(0.06)
					r.turned(Vector3(0, -0.02, 0), [[0.30, 0.0], [0.335, 0.005], [0.335, 0.035], [0.30, 0.04]], "rubber", 18)
					for e in 8:
						var a := TAU * e / 8
						r.tint(0.5)
						r.pipe(Vector3(0, 0, 0), Vector3(cos(a) * 0.31, 0, sin(a) * 0.31), 0.003, "chrome", 3)
					r.pop()
			r.c3(c, 0.1)
			for e: Array in [[[0, 0.33, 0.52], [0, 0.76, 0.18]], [[0, 0.33, 0.52], [0, 0.30, 0.04]], [[0, 0.30, 0.04], [0, 0.80, 0.22]], [[0, 0.30, 0.04], [0, 0.72, -0.34]], [[0, 0.74, 0.2], [0, 0.78, -0.33]], [[0, 0.33, -0.52], [0, 0.92, -0.32]]]:
				r.pipe(Vector3(e[0][0], e[0][1], e[0][2]), Vector3(e[1][0], e[1][1], e[1][2]), 0.017, "paint", 6)
			r.tint(0.1)
			r.pipe(Vector3(-0.27, 0.95, -0.34), Vector3(0.27, 0.95, -0.34), 0.013, "rubber", 6)
			r.soft(Vector3(0, 0.86, 0.24), Vector3(0.14, 0.05, 0.26), 0.02, "vinyl")
			r.pop()
		r.pop()


# Mesh cage w x d with gas bottles in rows behind chains, a placard, a padlocked gate that is not locked any more.
static func _gas_cage(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 4.8)); var d := float(o.get("d", 2.2)); var h := 2.5
	r.tint(0.55, 0.53, 0.48)
	r.box(Vector3(-w * 0.5 - 0.2, -0.1, -d - 0.2), Vector3(w * 0.5 + 0.2, 0.12, 0.1), "concrete")
	r.solid(Vector3(0, 0.0, -d * 0.5), Vector3(w + 0.4, 0.24, d + 0.3))
	for x: float in [-w * 0.5, 0.0, w * 0.5]:
		for z: float in [-d, 0.0]:
			r.c3([0.50, 0.42, 0.12], 0.1)
			r.box(Vector3(x - 0.035, 0.1, z - 0.035), Vector3(x + 0.035, h, z + 0.035), "paint")
	for f: Array in [["x", -d, -1.0, -w * 0.5, 0.0], ["x", 0.0, 1.0, -w * 0.5, w * 0.5], ["z", -w * 0.5, -1.0, -d, 0.0], ["z", w * 0.5, 1.0, -d, 0.0]]:
		var L := float(f[4]) - float(f[3])
		for y: float in [0.16, 1.3, h - 0.03]:
			r.c3([0.50, 0.42, 0.12], 0.1)
			r.wbox(f, f[3], f[4], y - 0.02, y + 0.02, -0.02, 0.02, "paint")
		r.tint(0.42)
		for i in int(L / 0.14):
			var s := float(f[3]) + 0.07 + i * 0.14
			r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], s, 0.16, 0.0), BarMesh.wall_pt(f[0], f[1], f[2], s, h, 0.0), 0.004, "steel", 3)
		for i in int((h - 0.2) / 0.14):
			r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], f[3], 0.2 + i * 0.14, 0.0), BarMesh.wall_pt(f[0], f[1], f[2], f[4], 0.2 + i * 0.14, 0.0), 0.004, "steel", 3)
		var c := BarMesh.wall_pt(f[0], f[1], f[2], (float(f[3]) + float(f[4])) * 0.5, h * 0.5, 0.0)
		r.solid(c, Vector3(L, h, 0.08) if str(f[0]) == "x" else Vector3(0.08, h, L))
	r.c3([0.36, 0.36, 0.35])
	r.box(Vector3(-w * 0.5 - 0.15, h, -d - 0.15), Vector3(w * 0.5 + 0.15, h + 0.05, 0.12), "corrugated")
	var cols := [[0.14, 0.34, 0.18], [0.46, 0.13, 0.09], [0.36, 0.37, 0.38], [0.16, 0.24, 0.42]]
	for j in 2:
		for i in int(w / 0.34):
			if r.rng.randf() < 0.24:
				continue
			bottle(r, Vector3(-w * 0.5 + 0.28 + i * 0.34, 0.12, -0.3 - j * 0.34), cols[(i / 3 + j) % 4], r.rng.randf_range(1.2, 1.5), r.rng.randf_range(-2, 2))
	for y: float in [0.62, 1.05]:
		r.tint(0.4)
		r.pipe(Vector3(-w * 0.5, y, -0.85), Vector3(w * 0.5, y - 0.05, -0.85), 0.008, "iron", 4)
	r.pic("sign_danger", Vector3(-w * 0.25, 1.6, -d - 0.03), Vector3(0, 0, -1), 0.7, 0, "alum")


static func bottle(r: PlaceMesh, p: Vector3, c: Array, h := 1.35, lean := 0.0) -> void:
	r.push(p, 0, lean)
	r.c3(c, 0.14)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.108, 0.0], [0.114, 0.03], [0.114, h * 0.82], [0.09, h * 0.91], [0.036, h * 0.96], [0.036, h]], "paint", 12)
	r.tint(1)
	r.turned(Vector3(0, h, 0), [[0.0, 0.0], [0.045, 0.0], [0.045, 0.11], [0.0, 0.12]], "chrome", 8)
	r.pop()


# Offcuts, plate, pipe and a gearbox or two; rad across.
static func _scrap(r: PlaceMesh, o: Dictionary) -> void:
	var R := float(o.get("rad", 2.0)); var top := R * 0.55
	r.tint(0.24, 0.17, 0.12)
	r.turned(Vector3.ZERO, [[R, 0.0], [R * 0.72, top * 0.45], [R * 0.36, top * 0.8], [0.0, top * 0.92]], "rust", 16)
	for i in int(o.get("n", 46)):
		var a := r.rng.randf() * TAU; var q := sqrt(r.rng.randf()) * R
		var y := top * (1.0 - pow(q / R, 1.4)) * 0.95 + 0.05
		var p := Vector3(cos(a) * q, y, sin(a) * q)
		r.c3([[0.36, 0.23, 0.15], [0.30, 0.30, 0.31], [0.42, 0.40, 0.36], [0.16, 0.25, 0.34], [0.40, 0.14, 0.10]][r.rng.randi() % 5], 0.2)
		match i % 5:
			0: r.pipe(p, p + Basis(Vector3.UP, r.rng.randf() * TAU) * Vector3(r.rng.randf_range(0.8, 2.2), r.rng.randf_range(-0.1, 0.5), 0), r.rng.randf_range(0.02, 0.06), "rust", 7)
			1: r.bx(p, Vector3(r.rng.randf_range(0.5, 1.3), 0.012, r.rng.randf_range(0.3, 0.9)), "rust", r.rng.randf() * 360, r.rng.randf_range(-40, 40), r.rng.randf_range(-30, 30))
			2: r.bx(p, Vector3(r.rng.randf_range(0.8, 1.8), 0.10, 0.06), "rust", r.rng.randf() * 360, r.rng.randf_range(-20, 20), r.rng.randf_range(-20, 20))
			3: r.bx(p, Vector3(0.9, 0.05, 0.7), "paint", r.rng.randf() * 360, r.rng.randf_range(-60, 60), r.rng.randf_range(-30, 30))
			4: r.turned(p, [[0.0, -0.06], [0.22, -0.06], [0.24, 0.0], [0.22, 0.06], [0.08, 0.06], [0.0, 0.03]], "rust", 12)
	r.solid(Vector3(0, top * 0.35, 0), Vector3(R * 1.5, top * 0.7, R * 1.5))


# A 20 ft box (6.1 x 2.6 x 2.44), its doors (-x end) shut or open.
static func _container(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.20, 0.32, 0.38]); var L := 6.06; var W := 1.22; var H := 2.59
	r.c3(c, 0.05)
	for s: float in [-1.0, 1.0]:
		var n := 22
		for i in n:
			var a := -L * 0.5 + 0.12 + (L - 0.24) * i / n; var b := -L * 0.5 + 0.12 + (L - 0.24) * (i + 1) / n
			var d := 0.035 * (i % 2)
			r.box(Vector3(a, 0.16, minf(s * (W - d), s * (W - 0.06))), Vector3(b, H - 0.12, maxf(s * (W - d), s * (W - 0.06))), "paint", false)
	r.box(Vector3(-L * 0.5, H - 0.12, -W), Vector3(L * 0.5, H, W), "paint")
	r.box(Vector3(-L * 0.5, 0.0, -W), Vector3(L * 0.5, 0.16, W), "paint")
	r.box(Vector3(L * 0.5 - 0.05, 0.1, -W), Vector3(L * 0.5, H - 0.1, W), "paint")
	for x: float in [-L * 0.5 + 0.06, L * 0.5 - 0.06]:
		for z: float in [-W + 0.05, W - 0.05]:
			r.box(Vector3(x - 0.07, 0, z - 0.06), Vector3(x + 0.07, H, z + 0.06), "paint")
	for s: float in [-1.0, 1.0]:
		r.c3(c, 0.08)
		r.box(Vector3(-L * 0.5 - 0.03, 0.15, minf(0.01 * s, s * (W - 0.08))), Vector3(-L * 0.5 + 0.02, H - 0.12, maxf(0.01 * s, s * (W - 0.08))), "paint")
		for z: float in [0.3, 0.85]:
			r.tint(0.6)
			r.pipe(Vector3(-L * 0.5 - 0.07, 0.1, s * z), Vector3(-L * 0.5 - 0.07, H - 0.05, s * z), 0.017, "chrome", 6)
	for i in 5:
		r.mark(Vector3(r.rng.randf_range(-2.2, 2.2), r.rng.randf_range(0.7, 1.9), -W - 0.006), Vector3(0, 0, -1), 1.2, 1.2, [1, 10, 14][i % 3])
	r.solid(Vector3(0, H * 0.5, 0), Vector3(L, H, W * 2.0))


# Bunch grass that nobody mowed: n tufts over w x d, seed heads, some green left at the foot. Nothing to bump into.
static func _prairie(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w) * 0.5; var d := float(o.d) * 0.5
	for i in int(o.get("n", 40)):
		var p := Vector3(r.rng.randf_range(-w, w), 0, r.rng.randf_range(-d, d))
		var h := r.rng.randf_range(0.55, 1.35) * float(o.get("h", 1.0))
		for b in r.rng.randi_range(7, 11):
			var a := r.rng.randf() * TAU
			var out := Vector3(cos(a), 0, sin(a)); var side := Vector3(-sin(a), 0, cos(a)) * r.rng.randf_range(0.008, 0.016)
			var hh := h * r.rng.randf_range(0.6, 1.0); var bend := r.rng.randf_range(0.12, 0.45) * hh
			var q0 := p + out * r.rng.randf() * 0.10
			var q1 := q0 + Vector3.UP * hh * 0.6 + out * bend * 0.3; var q2 := q0 + Vector3.UP * hh + out * bend
			r.vary(Color(0.50, 0.40, 0.20) if r.rng.randf() < 0.7 else Color(0.36, 0.38, 0.16), 0.2)
			r.face([q0 - side, q0 + side, q1 + side * 0.8, q1 - side * 0.8], "cloth", true)
			r.face([q1 - side * 0.8, q1 + side * 0.8, q2], "cloth", true)
			if b < 2:
				r.vary(Color(0.42, 0.26, 0.15), 0.2)
				r.face([q2 - side * 1.6 - Vector3.UP * 0.12, q2 + side * 1.6 - Vector3.UP * 0.12, q2 + Vector3.UP * 0.05], "cloth", true)


# A small ridge house of old window panes and pipe, l along x, w across, two beds inside and a way in at -x.
static func _greenhouse(r: PlaceMesh, o: Dictionary) -> void:
	var L := float(o.get("l", 8.0)) * 0.5; var W := float(o.get("w", 4.2)) * 0.5; var H := 1.95; var T := 2.95
	var frame := [0.70, 0.68, 0.61]
	var n := roundi(L * 2.0 / 1.0)
	for i in n + 1:
		var x := lerpf(-L, L, float(i) / n)
		for s: float in [-1.0, 1.0]:
			r.c3(frame, 0.1)
			r.box(Vector3(x - 0.025, 0, s * W - 0.025), Vector3(x + 0.025, H, s * W + 0.025), "wood")
			r.pipe(Vector3(x, H, s * W), Vector3(x, T, 0), 0.025, "wood", 4)
	for s: float in [-1.0, 1.0]:
		r.c3(frame, 0.1)
		for y: float in [0.62, H]:
			r.box(Vector3(-L, y - 0.03, s * W - 0.03), Vector3(L, y + 0.03, s * W + 0.03), "wood")
		r.c3([0.44, 0.33, 0.22], 0.12)
		r.box(Vector3(-L, 0, s * W - 0.02), Vector3(L, 0.6, s * W + 0.02), "plank")
		r.solid(Vector3(0, H * 0.5, s * W), Vector3(L * 2.0, H, 0.08))
		for i in n:
			var a := lerpf(-L, L, float(i) / n) + 0.03; var b := lerpf(-L, L, float(i + 1) / n) - 0.03
			for q: Array in [[Vector3(a, 0.65, s * W), Vector3(b, 0.65, s * W), Vector3(b, H - 0.03, s * W), Vector3(a, H - 0.03, s * W)], [Vector3(a, H + 0.03, s * (W - 0.02)), Vector3(b, H + 0.03, s * (W - 0.02)), Vector3(b, T, s * 0.03), Vector3(a, T, s * 0.03)]]:
				if r.rng.randf() < 0.12:  # plastic sheet where glass is missing
					r.tint(0.72, 0.74, 0.70)
					r.quad(q[0], q[1], q[2], q[3], "cloth")
					r.quad(q[1], q[0], q[3], q[2], "cloth")
				else:
					r.plain()
					r.quad(q[0], q[1], q[2], q[3], "glass")
					r.quad(q[1], q[0], q[3], q[2], "glass")
	r.c3(frame)
	r.box(Vector3(-L, T - 0.03, -0.04), Vector3(L, T + 0.04, 0.04), "wood")
	r.plain()
	for q: Array in [[Vector3(L, 0.0, -W), Vector3(L, 0.0, W), Vector3(L, H, W), Vector3(L, H, -W)]]:
		r.quad(q[1], q[0], q[3], q[2], "glass")
		r.quad(q[0], q[1], q[2], q[3], "glass")
	r.face([Vector3(L, H, W), Vector3(L, H, -W), Vector3(L, T, 0)], "glass", true)
	r.solid(Vector3(L, H * 0.5, 0), Vector3(0.08, H, W * 2.0))
	for s: float in [-1.0, 1.0]:  # the end with the way in
		r.face([Vector3(-L, 0, s * W), Vector3(-L, 0, s * 0.62), Vector3(-L, H, s * 0.62), Vector3(-L, H, s * W)], "glass", true)
		r.solid(Vector3(-L, H * 0.5, s * (W + 0.62) * 0.5), Vector3(0.08, H, W - 0.62))
		r.push(Vector3(0.3, 0, s * (W - 0.62)))
		_garden_row(r, {"w": L * 2.0 - 1.2, "d": 0.95, "h": 0.55, "kind": 0 if s < 0 else 1})
		r.pop()


# A raised bed w x d full of what they grow: 0 tomatoes on strings, 1 greens, 2 corn.
static func _garden_row(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var d := float(o.get("d", 1.1)); var h := float(o.get("h", 0.35)); var kind := int(o.get("kind", 1))
	r.c3([0.42, 0.31, 0.21], 0.12)
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(-w * 0.5, 0, s * d * 0.5 - 0.02), Vector3(w * 0.5, h, s * d * 0.5 + 0.02), "plank")
		r.box(Vector3(s * w * 0.5 - 0.02, 0, -d * 0.5), Vector3(s * w * 0.5 + 0.02, h, d * 0.5), "plank")
	r.tint(0.17, 0.12, 0.08)
	r.level([-w * 0.5, -d * 0.5, w * 0.5, d * 0.5], h - 0.05, "cloth")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	var step: float = [0.55, 0.32, 0.36][kind]
	for i in int(w / step):
		var x := -w * 0.5 + (i + 0.5) * step
		for z: float in [-d * 0.24, d * 0.24]:
			var p := Vector3(x + r.rng.randf_range(-0.05, 0.05), h - 0.05, z)
			var top: float = [1.05, 0.22, 1.5][kind] * r.rng.randf_range(0.75, 1.1)
			if kind != 1:
				r.c3([0.30, 0.36, 0.14], 0.15)
				r.pipe(p, p + Vector3(0, top, 0), 0.010, "cloth", 4)
			for l: int in [16, 9, 9][kind]:
				var a := r.rng.randf() * TAU; var s: float = [0.10, 0.13, 0.34][kind] * r.rng.randf_range(0.7, 1.2)
				var c := p + Vector3.UP * (top * r.rng.randf_range(0.2, 1.0) if kind != 1 else 0.03)
				var out := Vector3(cos(a), 0.35 if kind != 2 else 0.7, sin(a)).normalized(); var side := Vector3(-sin(a), 0, cos(a)) * s * (0.4 if kind != 2 else 0.1)
				r.vary(Color(0.24, 0.40, 0.12) if kind != 1 else Color(0.30, 0.46, 0.16), 0.25)
				r.face([c, c + out * s * 0.5 + side, c + out * s, c + out * s * 0.5 - side], "cloth", true)
			if kind == 0:
				for t in 3:
					r.c3([0.62, 0.10, 0.05] if r.rng.randf() < 0.7 else [0.45, 0.50, 0.14], 0.1)
					r.turned(p + Vector3(r.rng.randf_range(-0.1, 0.1), top * r.rng.randf_range(0.3, 0.8), r.rng.randf_range(-0.1, 0.1)), [[0.0, -0.035], [0.034, -0.012], [0.034, 0.012], [0.0, 0.03]], "plastic", 8)


# A hen house of lockers and mesh.
static func _coop(r: PlaceMesh, _o: Dictionary) -> void:
	Police.add(r, "lockers", {"n": 4, "color": [0.18, 0.30, 0.42]})
	r.c3([0.44, 0.33, 0.22], 0.12)
	r.bx(Vector3(0, 1.95, -0.7), Vector3(1.9, 0.03, 2.0), "corrugated", 0, 8)
	for x: float in [-0.85, 0.85]:
		r.box(Vector3(x - 0.04, 0, -1.62), Vector3(x + 0.04, 1.75, -1.54), "wood")
	r.tint(0.5)
	for i in 14:
		r.pipe(Vector3(-0.85 + i * 0.13, 0, -1.58), Vector3(-0.85 + i * 0.13, 1.7, -1.58), 0.004, "steel", 3)
	for i in 12:
		r.pipe(Vector3(-0.85, 0.1 + i * 0.13, -1.58), Vector3(0.85, 0.1 + i * 0.13, -1.58), 0.004, "steel", 3)
	r.solid(Vector3(0, 0.9, -0.8), Vector3(1.8, 1.8, 1.7))
	for i in 16:
		r.tint(0.62, 0.52, 0.28)
		r.bx(Vector3(r.rng.randf_range(-0.8, 0.8), 0.02, r.rng.randf_range(-1.5, 0.0)), Vector3(0.22, 0.006, 0.012), "cloth", r.rng.randf() * 360)


static func _vent(r: PlaceMesh, o: Dictionary) -> void:  # the exhaust of a welding booth on the roof, soot under its hat
	var h := float(o.get("h", 2.4))
	r.tint(0.52, 0.51, 0.48)
	r.turned(Vector3.ZERO, [[0.34, 0.0], [0.34, 0.12], [0.21, 0.16], [0.21, h], [0.0, h]], "steel", 14)
	r.tint(0.30, 0.28, 0.26)
	r.turned(Vector3(0, h + 0.16, 0), [[0.0, 0.0], [0.36, 0.0], [0.05, 0.24], [0.0, 0.24]], "steel", 14)
	for a in 3:
		r.pipe(Vector3(cos(a * 2.1) * 0.2, h - 0.05, sin(a * 2.1) * 0.2), Vector3(cos(a * 2.1) * 0.3, h + 0.18, sin(a * 2.1) * 0.3), 0.01, "iron", 4)
