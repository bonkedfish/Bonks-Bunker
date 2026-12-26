# Brix - D-218 "the wine bar with the dead vine". Downstairs an old grapevine grows out of a huge cask, climbs a pillar and spreads over the brick vaults;
# its grapes are green bottles with a bulb in each. A bar of barrel staves with a wall of wine bins, a brick oven the raiders feed with furniture, a kitchen.
# Upstairs the sniper loft: nests at four shot-out windows, the coat check that hangs rifles on numbered hangers, a map table with corks for people,
# decoys in hats. Places in the frame of the bar (see downtown_bars.json). Depends on: BarMesh, seating.gd, fittings.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const G := 0.12
const WINE := Color(0.30, 0.06, 0.10)
const MOSS := Color(0.24, 0.30, 0.18)
const OAK := Color(0.62, 0.47, 0.35)
const Second := preload("res://tools/landmarks/bars/brix_loft.gd")


static func build(r: BarMesh, _d: Dictionary, _p: Dictionary) -> void:
	r.push(Vector3(0, G, 0))
	_bar(r)
	_vine(r)
	_hall(r)
	_kitchen(r)
	r.pop()
	r.zone = "s"
	r.fy = B.UP
	r.push(Vector3(0, B.UP, 0))
	Second.build(r)
	r.pop()


static func _bar(r: BarMesh) -> void:
	F.counter(r, Vector3(-6.6, 0, -6), Vector3(-6.6, 0, 3), 1.0, "stave", Color(0.78, 0.56, 0.42), "steel", Color(0.62, 0.60, 0.58))
	Seat.stools(r, Vector3(-5.6, 0, -5.6), Vector3(-5.6, 0, 2.4), 7, "iron", MOSS, [2])
	F.leftovers(r, Vector3(-6.45, 0, -5.6), Vector3(-6.45, 0, 0.9), 1.112, 10, 0.13)
	F.taps(r, Vector3(-6.75, 1.11, -1.6), -90, 3, "brass", ["RED", "WHITE", "ER"])
	r.prop("wine_bottles_01", Vector3(-6.6, 1.11, -4.4), 80)
	r.prop("brass_goblets", Vector3(-6.55, 1.11, 0.4), 20)
	# wall of bins: diamond lattice full of bottles lying with their necks out, in three brick arches; the loot rack stands in the middle one
	var x := -9.80
	for i in 3:
		var z0 := -6.2 + i * 3.15
		var zc := z0 + 1.5
		if i == 1:
			zc = -2.0
		r.tint(0.98, 0.74, 0.62)
		for e: float in [zc - 1.46, zc + 1.46]:
			r.wface(["z", x + 0.45, 1.0], e - 0.14, e + 0.14, 0.0, 2.35, 0.0, "brick")
			r.wface(["x", e - 0.14, -1.0], x, x + 0.45, 0.0, 2.35, 0.0, "brick")
			r.wface(["x", e + 0.14, 1.0], x, x + 0.45, 0.0, 2.35, 0.0, "brick")
		for j in 17:  # the arch, brick by brick
			var a := PI * (j + 0.5) / 17.0
			r.vary(Color(0.95, 0.70, 0.58), 0.14)
			r.bx(Vector3(x + 0.23, 2.30 + sin(a) * 0.72, zc + cos(a) * 1.46), Vector3(0.50, 0.12 + 0.10 * absf(cos(a)), 0.25), "brick", 0, rad_to_deg(-a) + 90.0)
		r.plain()
		if i != 1:
			_bins(r, x, zc - 1.30, zc + 1.30, 0.95, 2.95)
			r.tint(0.5, 0.38, 0.30)
			r.box(Vector3(x, 0.0, zc - 1.32), Vector3(x + 0.55, 0.88, zc + 1.32), "walnut")
			r.plain()
			r.soft(Vector3(x + 0.29, 0.91, zc), Vector3(0.62, 0.05, 2.62), 0.012, "steel")
			r.solid(Vector3(x + 0.28, 0.5, zc), Vector3(0.6, 1.0, 2.7))
			F.bottle_row(r, Vector3(x + 0.45, 0.935, zc - 1.2), Vector3(x + 0.45, 0.935, zc + 1.2), 0.35)
		else:
			_bins(r, x, zc - 1.30, zc + 1.30, 1.95, 2.95)
	r.put_sign("Sommelier", {"text": "THE SOMMELIER IS DEAD\npour your own", "style": "chalk", "size": 9, "visible_m": 20.0}, Vector3(-9.78, 1.9, 4.2), 90)
	r.art(Vector3(-9.80, 1.95, -7.4), Vector3.RIGHT, 0.62, 10, 0, "walnut")
	r.art(Vector3(-9.80, 1.95, -9.4), Vector3.RIGHT, 0.62, 6, 2, "brass")
	for z: float in [-4.7, -2.0, 0.8]:
		F.lamp(r, Vector3(-6.6, 2.15, z), 3.6, "bell", Color(1.0, 0.62, 0.3), "brass", 0.07)


static func _bins(r: BarMesh, x: float, z0: float, z1: float, y0: float, y1: float) -> void:
	r.tint(0.10, 0.07, 0.06)
	r.box(Vector3(x, y0, z0), Vector3(x + 0.04, y1, z1), "paint")
	var s := 0.30
	var n := roundi((z1 - z0) / s)
	var m := roundi((y1 - y0) / s)
	s = (z1 - z0) / n
	var sy := (y1 - y0) / m
	for i in n:
		for j in m:
			var c := Vector3(x + 0.16, y0 + sy * (j + 0.5), z0 + s * (i + 0.5))
			r.vary(OAK, 0.15)
			var L := Vector2(s, sy).length()
			var an := rad_to_deg(atan2(sy, s))
			r.bx(c, Vector3(0.30, 0.018, L), "oak", 0, an)
			r.bx(c + Vector3(0.002, 0, 0), Vector3(0.30, 0.018, L), "oak", 0, -an)
			for q: Vector2 in [Vector2(0, -0.30), Vector2(0, 0.30), Vector2(-0.30, 0), Vector2(0.30, 0)]:
				if r.rng.randf() < 0.62:
					var p := Vector3(x + 0.05, c.y + q.y * sy - 0.012, c.z + q.x * s)
					r.push(p, 0, 0, -90)
					r.col = [Color(0.10, 0.24, 0.08), Color(0.20, 0.10, 0.04), Color(0.06, 0.12, 0.06)][r.rng.randi() % 3]
					r.turned(Vector3.ZERO, [[0.036, 0.0], [0.036, 0.19], [0.014, 0.24], [0.014, 0.31]], "bottles", 7)
					r.col = [WINE * 1.6, Color(0.6, 0.48, 0.2), Color(0.12, 0.1, 0.1)][r.rng.randi() % 3]
					r.turned(Vector3(0, 0.27, 0), [[0.0155, 0.0], [0.0155, 0.045], [0.0, 0.046]], "paint", 7)
					r.pop()
	r.plain()


# The vine: trunk twisted round an iron pillar out of a cask, limbs along the vaults, twigs, bottles for grapes.
static func _vine(r: BarMesh) -> void:
	var c := Vector3(1.6, 0, -1.4)
	r.push(c)
	Seat.barrel(r, Vector3.ZERO, 0.86, 0.72, Color(0.70, 0.50, 0.36))
	r.tint(0.16, 0.11, 0.08)
	r.turned(Vector3(0, 0.80, 0), [[0.58, 0.0], [0.3, 0.05], [0.0, 0.07]], "sand", 18)
	r.plain()
	r.pipe(Vector3(0, 0.8, 0), Vector3(0, 3.95, 0), 0.07, "iron", 12)
	r.solid_round(Vector3(0, 0.8, 0), 0.24, 3.0)
	var bark := Color(0.50, 0.38, 0.29)
	for s in 4:  # strands of the trunk
		var pts := PackedVector3Array()
		var a0 := TAU * s / 4.0
		for i in 15:
			var t := i / 14.0
			var a := a0 + t * (3.4 + s * 0.35)
			var rad := lerpf(0.30, 0.12, sqrt(t)) + 0.03 * sin(i * 1.7 + s)
			pts.append(Vector3(cos(a) * rad, 0.78 + t * 2.62, sin(a) * rad))
		r.vary(bark, 0.15)
		r.tube(pts, 0.115 - 0.018 * s, "barnwood", 8)
	# drinking ledge round the cask
	r.plain()
	r.tint(0.62, 0.60, 0.58)
	r.turned(Vector3(0, 1.02, 0), [[0.62, 0.0], [1.12, 0.0], [1.14, 0.02], [1.12, 0.04], [0.62, 0.04]], "steel", 30)
	r.plain()
	for i in 5:
		var a := TAU * i / 5.0
		r.pipe(Vector3(cos(a) * 0.70, 0.62, sin(a) * 0.70), Vector3(cos(a) * 1.05, 1.02, sin(a) * 1.05), 0.018, "iron", 6)
	r.solid_round(Vector3(0, 0.0, 0), 1.0, 1.06)
	for i in 5:
		var a := TAU * (i + 0.3) / 5.0
		if i != 1:
			F.leftovers(r, Vector3(cos(a) * 0.9, 0, sin(a) * 0.9), Vector3(cos(a + 0.3) * 0.9, 0, sin(a + 0.3) * 0.9), 1.062, 1, 0.03)
	for a: float in [0.6, 2.2, 3.7, 5.2]:
		Seat.stool(r, Vector3(cos(a) * 1.62, 0, sin(a) * 1.62), "iron", MOSS)
	# limbs: [heading deg, length, wander]
	var hung := 0
	for li in 9:
		var hd := deg_to_rad(li * 40.0 + r.rng.randf_range(-10, 10))
		var L: float = [5.8, 6.4, 4.8, 5.4, 6.6, 5.2, 6.2, 5.0, 5.8][li]
		var p := Vector3(0, 3.12 + 0.08 * (li % 3), 0)
		var pts := PackedVector3Array([p])
		var dir := hd
		var n := 11
		for i in n:
			dir += r.rng.randf_range(-0.28, 0.28)
			p += Vector3(cos(dir), 0, sin(dir)) * L / n
			p.y = minf(3.42 - 0.10 * absf(sin(i * 1.3 + li)), 3.12 + i * 0.09)
			var w := p + c
			if w.x > 7.3 or w.x < -9.3 or w.z < -10.4 or w.z > 4.6:
				break
			pts.append(p)
		if pts.size() < 3:
			continue
		for part in 3:  # thinner towards the tip
			var a := int(pts.size() * part / 3.0)
			var b := mini(pts.size(), int(pts.size() * (part + 1) / 3.0) + 1)
			if b - a >= 2:
				r.vary(bark, 0.12)
				r.tube(pts.slice(a, b), [0.075, 0.050, 0.030][part], "barnwood", 6)
		for i in range(1, pts.size()):
			for tw in 2:
				var ta := r.rng.randf() * TAU
				var tl := r.rng.randf_range(0.35, 0.85)
				var e := pts[i] + Vector3(cos(ta) * tl, r.rng.randf_range(-0.12, 0.06), sin(ta) * tl)
				r.vary(bark, 0.15)
				r.tube(PackedVector3Array([pts[i], pts[i].lerp(e, 0.5) + Vector3(0, 0.05, 0), e]), 0.013, "barnwood", 5)
				if tw == 0 or r.rng.randf() < 0.45:
					var drop := r.rng.randf_range(0.10, 0.62)
					_grape(r, e, drop, hung % 4 != 3)
					hung += 1
				if r.rng.randf() < 0.6:  # a dry leaf or two
					r.vary(Color(0.52, 0.34, 0.14), 0.25)
					r.bx(e + Vector3(0, -0.03, 0.02), Vector3(0.11, 0.004, 0.10), "cloth", r.rng.randf() * 360, r.rng.randf_range(20, 70))
	r.plain()
	Glow.halo(r, Vector3(0, 3.35, 0.0), Vector3.RIGHT, 5.0, 2.2, Color(0.5, 1.0, 0.35, 0.05))
	r.put_sign("Vine", {"text": "PLANTED 1931\nDIED 2021\nSTILL SERVING", "style": "plaque_small", "size": 6, "visible_m": 12.0}, Vector3(0, 0.55, -0.735), 180)
	r.pop()


# A bottle hanging neck up, a small bulb inside when lit.
static func _grape(r: BarMesh, at: Vector3, drop: float, lit: bool) -> void:
	r.pipe(at, at - Vector3.UP * drop, 0.003, "black", 3)
	var p := at - Vector3.UP * (drop + 0.27)
	r.col = [Color(0.20, 0.55, 0.12), Color(0.14, 0.42, 0.14), Color(0.36, 0.55, 0.12)][r.rng.randi() % 3]
	r.turned(p, [[0.0, 0.0], [0.034, 0.004], [0.037, 0.02], [0.037, 0.16], [0.014, 0.21], [0.014, 0.28]], "bottles", 8)
	r.plain()
	if lit:
		r.bulbs(PackedVector3Array([p + Vector3(0, 0.10, 0)]), 0.044, 0.0, Color(0.55, 1.0, 0.35))


static func _hall(r: BarMesh) -> void:
	# cask tables with stools, one laid on its side by the door as cover
	for q: Array in [[-1.2, -8.2], [4.9, -6.3], [-1.6, 2.7], [5.2, 1.6]]:
		var p := Vector3(q[0], 0, q[1])
		Seat.barrel(r, p, 0.95, 0.34, Color(0.72, 0.52, 0.38))
		r.vary(Color(0.7, 0.56, 0.46), 0.08)
		r.turned(p, [[0.0, 0.95], [0.46, 0.95], [0.48, 0.97], [0.46, 1.0], [0.0, 1.0]], "top", 26)
		r.plain()
		F.leftovers(r, p + Vector3(-0.2, 0, 0), p + Vector3(0.25, 0, 0.1), 1.003, 3, 0.16)
		for i in 3:
			var a := r.rng.randf_range(0, 1) + i * TAU / 3.0
			Seat.stool(r, p + Vector3(cos(a) * 0.82, 0, sin(a) * 0.82), "iron", WINE if i % 2 else MOSS, i == 2 and q[0] < 0)
	Seat.barrel(r, Vector3(-4.6, 0, -8.7), 1.0, 0.42, Color(0.72, 0.52, 0.38), 20)
	Seat.table(r, Vector3(0.8, 0, -6.4), 0.52, 0.74, Color(0.62, 0.5, 0.42), -20)
	# banquette under the front window
	r.push(Vector3(5.0, 0, -10.35), 180)
	r.tint(0.5, 0.38, 0.3)
	r.soft(Vector3(0, 0.20, 0.06), Vector3(4.6, 0.40, 0.56), 0.02, "walnut")
	for i in 9:
		r.vary(MOSS * 1.15, 0.08)
		r.soft(Vector3(-2.04 + i * 0.51, 0.45, 0.02), Vector3(0.50, 0.13, 0.58), 0.05, "leather")
		r.soft(Vector3(-2.04 + i * 0.51, 0.74, 0.32), Vector3(0.50, 0.46, 0.12), 0.05, "leather", 0, 6)
	r.plain()
	r.solid(Vector3(0, 0.35, 0.08), Vector3(4.6, 0.7, 0.6))
	r.pop()
	for x: float in [3.9, 6.1]:
		Seat.table(r, Vector3(x, 0, -9.2), 0.38, 0.72, Color(0.7, 0.56, 0.46))
		F.leftovers(r, Vector3(x - 0.15, 0, -9.2), Vector3(x + 0.15, 0, -9.2), 0.725, 2, 0.1)
	Seat.chair(r, Vector3(3.9, 0, -8.35), 5, "ladder", Color(0.4, 0.3, 0.24))
	Seat.chair(r, Vector3(6.3, 0, -8.3), -14, "ladder", Color(0.4, 0.3, 0.24))
	Seat.chair(r, Vector3(2.5, 0, -8.9), 50, "ladder", Color(0.4, 0.3, 0.24), true)
	# the oven in the corner by the kitchen, fed with chairs
	r.push(Vector3(8.35, 0, 3.55), 0)
	r.tint(0.98, 0.74, 0.62)
	for w: Array in [["z", -1.25, -1.0, -1.35, 1.35], ["x", -1.35, -1.0, -1.25, 1.45]]:
		var holes := [[-0.55, 0.55, 0.95, 1.55]] if str(w[0]) == "z" else []
		r.wface([w[0], w[1], w[2]], w[3], w[4], 0.0, 1.95, 0.0, "brick", holes)
	r.tint(0.3, 0.2, 0.17)
	r.wface(["z", -0.45, -1.0], -0.62, 0.62, 0.9, 1.6, 0.0, "brick")
	for q: Array in [["x", -0.55, 1.0], ["x", 0.55, -1.0]]:
		r.wface(q, -1.25, -0.45, 0.95, 1.55, 0.0, "brick")
	r.level([-1.25, -0.55, -0.45, 0.55], 0.955, "sand")
	r.box(Vector3(-0.95, 0.96, -0.4), Vector3(-0.5, 1.02, 0.4), "embers")
	for i in 5:  # a chair leg or three
		r.vary(Color(0.3, 0.2, 0.15), 0.3)
		r.pipe(Vector3(-1.0 + i * 0.09, 1.02, -0.35 + i * 0.12), Vector3(-0.62, 1.16, 0.3 - i * 0.12), 0.022, "walnut", 6, true)
	for j in 9:
		var a := PI * (j + 0.5) / 9.0
		r.vary(Color(0.9, 0.66, 0.54), 0.12)
		r.bx(Vector3(-1.27, 1.50 + sin(a) * 0.20, cos(a) * 0.64), Vector3(0.10, 0.22, 0.12), "brick", 0, rad_to_deg(-a) + 90)
	r.tint(0.7, 0.68, 0.64)
	r.soft(Vector3(-1.33, 0.92, 0), Vector3(0.36, 0.06, 1.5), 0.015, "concrete")
	r.plain()
	r.turned(Vector3(0.1, 1.95, 0), [[1.30, 0.0], [1.22, 0.35], [0.95, 0.72], [0.55, 0.98], [0.26, 1.08], [0.24, 2.0]], "copper", 28)
	r.mark(Vector3(-1.255, 1.85, 0), Vector3.LEFT, 1.4, 1.1, 5)
	r.solid(Vector3(0.1, 1.2, 0), Vector3(2.7, 2.4, 2.7))
	r.pop()
	for i in 7:
		r.vary(Color(0.55, 0.42, 0.32), 0.25)
		r.pipe(Vector3(6.55, 0.05 + 0.09 * (i / 3), 2.3 + 0.12 * (i % 3)), Vector3(7.0, 0.05 + 0.09 * (i / 3), 2.36 + 0.12 * (i % 3)), 0.04, "walnut", 6, true)
	r.plain()
	r.put_sign("Oven", {"text": "TODAY'S BAKE: chairs", "style": "chalk", "size": 8, "visible_m": 16.0}, Vector3(7.07, 2.25, 2.35), -90)
	# under the stairs
	for i in 2:
		Seat.barrel(r, Vector3(8.6, 0, -2.6 + i * 1.25), 0.95, 0.36, Color(0.68, 0.5, 0.38))
	Seat.crate(r, Vector3(8.6, 0, -0.15), Vector3(0.7, 0.45, 0.6), 6, Color(0.8, 0.62, 0.45), true, true)
	r.art(Vector3(-2.6, 2.1, 4.89), Vector3.FORWARD, 0.8, 11, 0, "brass")
	r.art(Vector3(0.6, 2.1, 4.89), Vector3.FORWARD, 0.6, 6, 0, "walnut")
	r.art(Vector3(1.7, 1.9, 4.89), Vector3.FORWARD, 0.5, 10, 3)
	r.prop("ornate_mirror_01", Vector3(-4.7, 1.55, 4.86), 180, 1.6)
	F.neon_text(r, "wine not", "pacifico", 0.42, Vector3(-7.4, 2.5, 4.87), 180, Color(0.95, 0.12, 0.36), 1.0, 0.35)
	F.boards(r, ["x", -10.82, 1.0], -9.7, -7.3, 1.0, 2.8, 6)
	F.boards(r, ["x", -10.82, 1.0], 0.2, 2.2, 1.1, 2.6, 4)
	F.sandbags(r, [Vector3(-9.0, 0, -10.15), Vector3(-6.2, 0, -10.15)], 5)
	for m: Array in [[-3.0, -5.2, 1.4, 13, 175.0], [-3.6, -1.0, 1.5, 2, 40.0], [3.6, 3.6, 1.3, 13, 20.0], [1.4, -4.4, 1.5, 14, 0.0], [-1.0, 0.6, 1.6, 14, 90.0]]:
		r.mark(Vector3(m[0], 0.005, m[1]), Vector3.UP, m[2], m[2], m[3], m[4])
	r.mark(Vector3(9.82, 2.0, -9.2), Vector3.LEFT, 1.2, 1.2, 4)
	r.mark(Vector3(9.82, 2.6, 0.0), Vector3.LEFT, 2.4, 1.6, 1)
	r.mark(Vector3(-9.82, 2.8, -8.4), Vector3.RIGHT, 2.2, 1.6, 1)
	F.mess(r, Vector3(-2.6, 0, -4.0), 2.6, 14)
	F.mess(r, Vector3(4.0, 0, -4.0), 2.2, 12)


static func _kitchen(r: BarMesh) -> void:
	# range and hood on the wall behind the oven, prep table, shelves; loot fridge and pantry stand at the back wall
	r.push(Vector3(8.7, 0, 5.62), 180)
	for x: float in [-0.75, 0.75]:
		r.tint(0.8, 0.8, 0.8)
		r.soft(Vector3(x, 0.44, 0), Vector3(1.44, 0.86, 0.85), 0.015, "steel")
		r.soft(Vector3(x, 0.40, -0.43), Vector3(1.2, 0.52, 0.03), 0.01, "iron")
		r.pipe(Vector3(x - 0.5, 0.70, -0.49), Vector3(x + 0.5, 0.70, -0.49), 0.013, "steel", 6)
		for i in 4:
			r.turned(Vector3(x - 0.35 + (i % 2) * 0.7, 0.87, -0.2 + (i / 2) * 0.4), [[0.14, 0.0], [0.14, 0.02], [0.11, 0.02], [0.11, 0.005]], "iron", 14)
	r.plain()
	r.solid(Vector3(0, 0.45, 0), Vector3(3.0, 0.9, 0.85))
	r.turned(Vector3(-1.0, 0.89, -0.2), [[0.20, 0.0], [0.21, 0.04], [0.21, 0.28], [0.225, 0.29], [0.20, 0.29], [0.19, 0.05], [0.0, 0.05]], "steel", 18)
	r.tint(0.42, 0.20, 0.08)
	r.turned(Vector3(-1.0, 1.10, -0.2), [[0.19, 0.0], [0.0, 0.005]], "sand", 16)
	r.plain()
	r.push(Vector3(0, 2.0, 0.02))
	r.quad(Vector3(1.55, 0, -0.55), Vector3(-1.55, 0, -0.55), Vector3(-0.9, 0.75, 0.15), Vector3(0.9, 0.75, 0.15), "steel")
	r.quad(Vector3(-1.55, 0, -0.55), Vector3(-1.55, 0, 0.42), Vector3(-0.9, 0.75, 0.42), Vector3(-0.9, 0.75, 0.15), "steel")
	r.quad(Vector3(1.55, 0, 0.42), Vector3(1.55, 0, -0.55), Vector3(0.9, 0.75, 0.15), Vector3(0.9, 0.75, 0.42), "steel")
	r.box(Vector3(-1.57, -0.10, -0.57), Vector3(1.57, 0.0, 0.42), "steel")
	r.box(Vector3(-0.45, 0.70, 0.0), Vector3(0.45, 1.9, 0.42), "steel")
	r.pop()
	r.pop()
	r.put_sign("Chili", {"text": "CHILI\ndon't ask\ndon't tell\ndon't stir", "style": "paper", "size": 9, "visible_m": 14.0}, Vector3(6.7, 1.7, 5.12), 0, 0, -3)
	# prep table with a rail of pans over it
	r.push(Vector3(5.6, 0, 8.4), 90)
	r.tint(0.85, 0.85, 0.85)
	r.soft(Vector3(0, 0.88, 0), Vector3(2.2, 0.05, 0.85), 0.012, "steel")
	r.soft(Vector3(0, 0.24, 0), Vector3(2.1, 0.03, 0.75), 0.01, "steel")
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		r.pipe(Vector3(e.x * 1.02, 0, e.y * 0.36), Vector3(e.x * 1.02, 0.87, e.y * 0.36), 0.022, "steel", 8)
		r.pipe(Vector3(e.x * 0.8, 2.25, e.y * 0.25), Vector3(e.x * 0.8, 3.9, e.y * 0.25), 0.008, "iron", 4)
	r.solid(Vector3(0, 0.45, 0), Vector3(2.2, 0.9, 0.85))
	for z: float in [-0.25, 0.25]:
		r.pipe(Vector3(-1.0, 2.25, z), Vector3(1.0, 2.25, z), 0.014, "iron", 6)
	for i in 6:
		var x := -0.85 + i * 0.34
		var z := -0.25 if i % 2 else 0.25
		r.push(Vector3(x, 1.72, z), r.rng.randf_range(-30, 30), 90)
		var rad := 0.11 + 0.02 * (i % 3)
		r.turned(Vector3.ZERO, [[rad * 0.8, -0.03], [rad, 0.03], [rad * 0.96, 0.03], [rad * 0.76, -0.02], [0.0, -0.022]], "copper" if i % 3 else "iron", 16)
		r.pop()
		r.pipe(Vector3(x, 1.72 + rad, z), Vector3(x, 2.24, z), 0.010, "iron", 5)
	r.plain()
	r.gun("knife_combat", Vector3(0.4, 0.935, 0.1), 40, 0, 90)
	Seat.crate(r, Vector3(-0.55, 0.905, 0.1), Vector3(0.45, 0.24, 0.34), 8, Color(0.8, 0.62, 0.45))
	for i in 7:  # potatoes, probably
		r.vary(Color(0.45, 0.32, 0.18), 0.2)
		F.ball(r, Vector3(-0.68 + (i % 4) * 0.09, 1.14, 0.04 + (i / 4) * 0.1), 0.045, "sand")
	r.plain()
	r.pop()
	r.push(Vector3(-1.62, 0, 6.6), -90)  # dish sinks
	F.sinks(r, Vector3(-0.5, 0, 0), 0, 2, Color(0.7, 0.7, 0.7))
	r.pop()
	for i in 3:  # wall shelf of tins
		r.vary(OAK, 0.1)
		r.box(Vector3(1.4, 1.35 + i * 0.42, 5.10), Vector3(2.6, 1.38 + i * 0.42, 5.36), "oak")
		for j in 6:
			if r.rng.randf() < 0.7:
				r.vary([Color(0.55, 0.12, 0.08), Color(0.75, 0.68, 0.5), Color(0.2, 0.34, 0.24)][j % 3], 0.1)
				r.turned(Vector3(1.52 + j * 0.19, 1.38 + i * 0.42, 5.24), [[0.05, 0.0], [0.05, 0.14], [0.0, 0.14]], "paint", 10)
	r.plain()
	F.lamp(r, Vector3(5.6, 2.9, 8.4), 3.98, "bell", Color(1.0, 0.8, 0.55), "tin", 0.05)
	F.lamp(r, Vector3(0.6, 2.9, 7.6), 3.98, "cage")
	r.mark(Vector3(4.0, 0.006, 6.8), Vector3.UP, 1.5, 1.5, 14, 30)
	r.mark(Vector3(6.9, 0.006, 6.7), Vector3.UP, 1.1, 1.1, 2, 200)
	r.mark(Vector3(2.0, 0.006, 9.0), Vector3.UP, 1.4, 1.4, 13, 185)
	# washroom
	F.toilet_stalls(r, Vector3(-9.55, 0, 10.05), 0, 3, Color(0.34, 0.12, 0.16), 2)
	F.sinks(r, Vector3(-6.6, 0, 5.42), 180, 3)
	Seat.barrel(r, Vector3(-2.7, 0, 10.3), 0.9, 0.33, Color(0.68, 0.5, 0.38))
	r.put_sign("Wash", {"text": "WINE GOES IN\nTHE GLASS\n(new rule)", "style": "paper", "size": 9, "visible_m": 14.0}, Vector3(-3.0, 1.9, 5.12), 0, 0, 2)
	F.lamp(r, Vector3(-6.0, 3.0, 8.0), 3.98, "bell", Color(1.0, 0.62, 0.35), "brass", 0.05)
	r.mark(Vector3(-5.6, 0.006, 8.0), Vector3.UP, 1.8, 1.8, 14, 40)
	r.mark(Vector3(-9.82, 2.4, 7.6), Vector3.RIGHT, 1.0, 1.0, 15)
