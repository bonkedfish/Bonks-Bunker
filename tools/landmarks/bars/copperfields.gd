# Copperfields - D-218 "the copper bar over the Pit". Upstairs: two copper stills under a coffered copper ceiling feed a hammered copper bar on a floor of
# pennies; the raiders run it as the box office of their fights (odds board, weigh-in scale, bookie on the pool table, losers' boots on a line).
# Below: a sand pit fenced with railway sleepers and rope, ringed by bar stools and a grandstand of pews, Copperhead's barber chair under everybody's tab,
# the fighters' corner, casks, the strongroom. Places in the frame of the bar (see downtown_bars.json). Depends on: BarMesh, seating.gd, fittings.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Camp := preload("res://tools/landmarks/bars/camp.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Glow := preload("res://tools/landmarks/casino/shell.gd")
const OX := Color(0.34, 0.07, 0.05)
const G := 0.12
const Second := preload("res://tools/landmarks/bars/copperfields_pit.gd")


static func build(r: BarMesh, _d: Dictionary, _p: Dictionary) -> void:
	_bar(r)
	_stills(r)
	_hall(r)
	_back(r)
	r.zone = "s"
	r.fy = B.BASE
	r.push(Vector3(0, B.BASE, 0))
	Second.build(r)
	r.pop()


static func _bar(r: BarMesh) -> void:
	r.push(Vector3(0, G, 0))
	# the floor of pennies along the bar and in from the door
	r.level([-8.25, -7.0, -6.1, 4.0], 0.004, "penny")
	r.level([-6.1, -7.0, -1.0, -5.3], 0.004, "penny")
	r.level([-1.0, -10.8, 1.0, -5.3], 0.004, "penny")
	for e: Array in [[-6.1, -5.3, -6.04, 4.0], [-6.1, -5.3, 1.06, -5.24], [1.0, -10.8, 1.06, -5.24], [-1.06, -10.8, -1.0, -7.0], [-8.25, -7.06, -1.0, -7.0]]:
		r.box(Vector3(e[0], 0.0, e[1]), Vector3(e[2], 0.012, e[3]), "brass")
	F.counter(r, Vector3(-8.6, 0, -6), Vector3(-8.6, 0, 3), 1.0, "copper", Color(1.05, 1.0, 0.95), "copper", Color(1.0, 0.95, 0.9))
	Seat.stools(r, Vector3(-7.62, 0, -5.6), Vector3(-7.62, 0, 2.6), 8, "round", OX, [5])
	F.leftovers(r, Vector3(-8.45, 0, -5.6), Vector3(-8.45, 0, 1.4), 1.112, 13, 0.14)
	F.taps(r, Vector3(-8.72, 1.11, -3.9), -90, 5, "copper", ["LAGER", "OTHER", "PIT", "MOP", "NO"])
	Small.jar(r, Vector3(-8.5, 1.112, 0.9), r.rng, 0.7)
	r.put_sign("Jar", {"text": "FUNERAL\nJAR", "style": "paper", "size": 6, "visible_m": 10.0}, Vector3(-8.41, 1.20, 0.9), 90)
	# back bar: copper arches with smoked mirrors, three shelves, the loot shelf's bay left free
	var x := -11.80
	r.tint(0.66, 0.54, 0.46)
	r.box(Vector3(x, 0, -6.1), Vector3(x + 0.52, 0.94, -3.12), "walnut")
	r.box(Vector3(x, 0, -0.88), Vector3(x + 0.52, 0.94, 3.1), "walnut")
	r.plain()
	r.box(Vector3(x, 0.94, -6.15), Vector3(x + 0.57, 0.99, -3.1), "copper")
	r.box(Vector3(x, 0.94, -0.9), Vector3(x + 0.57, 0.99, 3.15), "copper")
	r.solid(Vector3(x + 0.26, 0.5, -4.6), Vector3(0.52, 1.0, 3.0))
	r.solid(Vector3(x + 0.26, 0.5, 1.1), Vector3(0.52, 1.0, 4.0))
	for i in 4:  # doors
		for z0: float in [-6.0 + i * 0.72, -0.78 + i * 0.96]:
			var w := 0.64 if z0 < -3.0 else 0.88
			r.tint(0.5, 0.4, 0.33)
			r.soft(Vector3(x + 0.53, 0.50, z0 + w * 0.5), Vector3(0.025, 0.74, w), 0.008, "walnut")
			r.plain()
			F.ball(r, Vector3(x + 0.56, 0.62, z0 + w - 0.08), 0.018, "copper")
	r.quad(Vector3(x + 0.02, 1.0, 3.1), Vector3(x + 0.02, 1.0, -6.1), Vector3(x + 0.02, 2.75, -6.1), Vector3(x + 0.02, 2.75, 3.1), "mirror")
	for i in 5:
		var z := -6.1 + i * 2.3
		r.tint(0.6, 0.5, 0.42)
		r.soft(Vector3(x + 0.18, 1.92, z), Vector3(0.36, 1.90, 0.14), 0.015, "walnut")
		r.plain()
		r.box(Vector3(x + 0.35, 1.0, z - 0.035), Vector3(x + 0.375, 2.85, z + 0.035), "copper")
	for i in 4:
		var z := -4.95 + i * 2.3
		var arc := PackedVector3Array()
		for j in 13:
			var a := PI * j / 12.0
			arc.append(Vector3(x + 0.33, 2.30 + sin(a) * 0.52, z + cos(a) * 1.08))
		r.tube(arc, 0.035, "copper", 8)
		for s: float in [1.42, 1.86, 2.30]:
			if i == 1 or i == 2:
				if s < 1.5 and i == 1:
					continue
			r.tint(0.55, 0.45, 0.38)
			r.box(Vector3(x + 0.02, s - 0.03, z - 1.07), Vector3(x + 0.31, s, z + 1.07), "walnut")
			r.plain()
			r.box(Vector3(x + 0.305, s - 0.034, z - 1.07), Vector3(x + 0.317, s + 0.004, z + 1.07), "lamp_soft")
			F.bottle_row(r, Vector3(x + 0.19, s, z - 1.0), Vector3(x + 0.19, s, z + 1.0), 0.72)
	F.bottle_row(r, Vector3(x + 0.25, 0.99, -6.0), Vector3(x + 0.25, 0.99, -4.4), 0.6)
	F.bottle_row(r, Vector3(x + 0.25, 0.99, 1.6), Vector3(x + 0.25, 0.99, 3.0), 0.6)
	r.prop("Television_01", Vector3(x + 0.30, 0.99, 0.3), 78)
	r.prop("boombox", Vector3(x + 0.28, 0.99, -3.8), 96, 0.9)
	# the hood: a hammered copper canopy with bulbs, fed by the stills
	for q: Array in [[-6.3, 3.3]]:
		r.box(Vector3(-11.8, 2.92, q[0]), Vector3(-8.75, 3.0, q[1]), "walnut")
		var s := r.st("copper")
		for j in 6:
			var t0 := PI * 0.5 * j / 6.0
			var t1 := PI * 0.5 * (j + 1) / 6.0
			var a := Vector2(-9.5 + sin(t0 + PI * 0.5) * 0.85 , 2.96 + (1.0 - cos(t0)) * 0.0 + sin(t0) * 0.62)
			var b := Vector2(-9.5 + sin(t1 + PI * 0.5) * 0.85, 2.96 + sin(t1) * 0.62)
			var na := Vector3(cos(t0), sin(t0), 0)
			var nb := Vector3(cos(t1), sin(t1), 0)
			var v := [Vector3(a.x, a.y, q[1]), Vector3(a.x, a.y, q[0]), Vector3(b.x, b.y, q[0]), Vector3(b.x, b.y, q[1])]
			var n := [na, na, nb, nb]
			var u := [Vector2(float(q[1]), a.y), Vector2(float(q[0]), a.y), Vector2(float(q[0]), b.y + 0.05), Vector2(float(q[1]), b.y + 0.05)]
			for i: int in [0, 2, 1, 0, 3, 2]:
				r.vert(s, v[i], n[i], u[i])
			r.tris += 2
		r.box(Vector3(-11.8, 3.52, q[0]), Vector3(-9.48, 3.585, q[1]), "copper")
		for e: float in q:  # the ends
			var nn := Vector3(0, 0, signf(e))
			for j in 6:
				var t0 := PI * 0.5 * j / 6.0
				var t1 := PI * 0.5 * (j + 1) / 6.0
				r._poly(s, [Vector3(-9.5, 2.96, e), Vector3(-9.5 + cos(t0) * 0.85, 2.96 + sin(t0) * 0.62, e), Vector3(-9.5 + cos(t1) * 0.85, 2.96 + sin(t1) * 0.62, e)], [nn, nn, nn], "copper")
			r._poly(s, [Vector3(-11.8, 2.96, e), Vector3(-9.5, 2.96, e), Vector3(-9.5, 3.58, e), Vector3(-11.8, 3.58, e)], [nn, nn, nn, nn], "copper")
		for i in 9:
			var z := lerpf(q[0], q[1], i / 8.0)
			var rib := PackedVector3Array()
			for j in 7:
				var t := PI * 0.5 * j / 6.0
				rib.append(Vector3(-9.5 + cos(t) * 0.865, 2.96 + sin(t) * 0.635, z))
			r.tube(rib, 0.02, "copper", 6)
		r.bulbs(r.line(Vector3(-8.62, 2.99, q[0]), Vector3(-8.62, 2.99, q[1]), 0.2), 0.026, 0.0, Color(1.0, 0.62, 0.26))
	F.neon_text(r, "Last Call", "lobster", 0.52, Vector3(-8.60, 3.28, -1.5), 90, Color(1.0, 0.34, 0.12), 1.0, 0.30, 0.09)
	for i in 5:
		F.lamp(r, Vector3(-8.75, 2.48, -5.1 + i * 1.85), 2.94, "bell", Color(1.0, 0.58, 0.26), "copper", 0.08)
	r.put_sign("Specials", {"text": "TONIGHT\nPit Juice  2 caps\nPit Juice (clear)  4 caps\nice for eyes  free\nice for drinks  LOL", "style": "chalk", "size": 10, "visible_m": 20.0}, Vector3(-11.74, 1.75, 4.05), 90)
	r.pop()


# Two copper stills on a brick hearth with a drinking ledge round it; the swan neck runs along the ceiling to the bar.
static func _stills(r: BarMesh) -> void:
	r.push(Vector3(3.6, G, -3.5))
	r.solid(Vector3(0, 0.55, 0), Vector3(3.3, 1.1, 6.3))
	for z: float in [-1.5, 1.5]:
		r.solid_round(Vector3(0, 0, z), 1.2, 3.6)
	var ring := PackedVector2Array()  # hearth outline: two half circles and straights
	for i in 25:
		var a := PI * i / 24.0
		ring.append(Vector2(cos(a) * 1.42, 1.5 + sin(a) * 1.42))
	for i in 25:
		var a := PI + PI * i / 24.0
		ring.append(Vector2(cos(a) * 1.42, -1.5 + sin(a) * 1.42))
	ring.append(ring[0])
	var run := 0.0
	for i in ring.size() - 1:
		var a := ring[i]
		var b := ring[i + 1]
		var L := a.distance_to(b)
		r.tint(0.85, 0.7, 0.62)
		r.quad(Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), Vector3(a.x, 0.98, a.y), Vector3(b.x, 0.98, b.y), "brick", Rect2(-run - L, 0, L, 0.98))
		run += L
		var na := (a - Vector2(0, clampf(a.y, -1.5, 1.5))).normalized()
		var nb := (b - Vector2(0, clampf(b.y, -1.5, 1.5))).normalized()
		r.tint(0.9, 0.78, 0.68)
		var o := [Vector3(a.x + na.x * 0.34, 1.05, a.y + na.y * 0.34), Vector3(b.x + nb.x * 0.34, 1.05, b.y + nb.y * 0.34), Vector3(b.x - nb.x * 0.16, 1.05, b.y - nb.y * 0.16), Vector3(a.x - na.x * 0.16, 1.05, a.y - na.y * 0.16)]
		r.quad(o[1], o[0], o[3], o[2], "top", Rect2(run * 0.9, 0, L, 0.5))
		r.quad(o[1] - Vector3.UP * 0.06, o[0] - Vector3.UP * 0.06, o[0], o[1], "top")
		r.quad(o[0] - Vector3.UP * 0.06, o[1] - Vector3.UP * 0.06, o[2] - Vector3.UP * 0.06, o[3] - Vector3.UP * 0.06, "top")
	r.plain()
	r.level([-1.3, -2.8, 1.3, 2.8], 1.0, "concrete")
	for z: float in [-1.5, 1.5]:
		var big := z < 0
		var sc := 1.0 if big else 0.9
		r.push(Vector3(0, 0.98, z), 30 if big else -70)
		r.turned(Vector3.ZERO, [[0.95 * sc, 0.0], [1.06 * sc, 0.05], [1.10 * sc, 0.3], [1.10 * sc, 0.95], [1.05 * sc, 1.10], [0.92 * sc, 1.32], [0.62 * sc, 1.62], [0.40 * sc, 1.80], [0.30 * sc, 1.98], [0.27 * sc, 2.20], [0.34 * sc, 2.34], [0.33 * sc, 2.44], [0.20 * sc, 2.56]], "copper", 36)
		for y: float in [0.08, 0.62, 1.02]:
			r.ring(Vector3(0, y, 0), 1.108 * sc, 0.022, "copper", 40)
			for i in 26:
				var a := TAU * i / 26.0
				F.ball(r, Vector3(sin(a) * 1.115 * sc, y + 0.06, cos(a) * 1.115 * sc), 0.013, "brass")
		r.ring(Vector3(0, 1.80, 0), 0.41 * sc, 0.025, "brass", 24)
		# manhole, dial, valve
		r.push(Vector3(0.74 * sc, 1.42, 0), 0, 0, -48)
		r.turned(Vector3.ZERO, [[0.24, 0.0], [0.24, 0.05], [0.20, 0.07], [0.0, 0.10]], "copper", 20)
		r.pipe(Vector3(-0.1, 0.12, 0), Vector3(0.1, 0.12, 0), 0.012, "brass", 6)
		r.pop()
		r.push(Vector3(0, 0.62, 1.10 * sc), 0, 90)
		r.turned(Vector3.ZERO, [[0.12, 0.0], [0.13, 0.05], [0.11, 0.06]], "brass", 18)
		r.tint(0.85, 0.82, 0.7)
		r.turned(Vector3.ZERO, [[0.11, 0.045], [0.0, 0.046]], "paint", 16)
		r.tint(0.6, 0.05, 0.03)
		r.bx(Vector3(0.03, 0.05, 0.02), Vector3(0.012, 0.004, 0.13), "paint", -40)
		r.plain()
		r.pop()
		r.pipe(Vector3(-1.0 * sc, 0.2, 0), Vector3(-1.45, 0.2, 0), 0.04, "copper", 10)
		r.ring(Vector3(-1.32, 0.32, 0), 0.08, 0.012, "brass", 14)
		r.pop()
		r.plain()
	# necks: up, over and along the ceiling to the hood of the bar
	r.tube(PackedVector3Array([Vector3(0, 3.45, -1.5), Vector3(0, 3.55, -1.35), Vector3(-0.2, 3.60, -0.6), Vector3(-0.9, 3.58, -0.1), Vector3(-1.6, 3.55, 0), Vector3(-12.3, 3.48, 0)]), 0.095, "copper", 12)
	r.tube(PackedVector3Array([Vector3(0, 3.22, 1.5), Vector3(0, 3.48, 1.42), Vector3(-0.25, 3.58, 0.8), Vector3(-0.9, 3.58, 0.2), Vector3(-1.4, 3.55, 0.02)]), 0.08, "copper", 12)
	for i in 7:
		r.ring(Vector3(-2.0 - i * 1.6, 3.54 - i * 0.008, 0), 0.105, 0.016, "brass", 16, Basis(Vector3.BACK, PI * 0.5))
	# fire doors in the hearth
	for q: Array in [[1.425, -1.5, 90.0], [-1.425, 1.5, -90.0]]:
		r.push(Vector3(q[0], 0.45, q[1]), q[2] + 180.0)
		r.soft(Vector3(0, 0, -0.02), Vector3(0.62, 0.5, 0.06), 0.012, "iron")
		r.box(Vector3(-0.22, -0.14, -0.062), Vector3(0.22, 0.12, -0.052), "embers")
		for i in 6:
			r.box(Vector3(-0.21 + i * 0.076, -0.15, -0.075), Vector3(-0.185 + i * 0.076, 0.13, -0.055), "iron")
		r.pop()
	F.leftovers(r, Vector3(-1.58, 0, -1.4), Vector3(-1.58, 0, 1.4), 1.052, 6, 0.06)
	F.leftovers(r, Vector3(1.58, 0, -1.4), Vector3(1.58, 0, 1.4), 1.052, 4, 0.06)
	for z: float in [-2.0, -0.9, 0.5, 1.7]:
		Seat.stool(r, Vector3(-2.15, 0, z), "round", OX, z == 0.5)
	for z: float in [-1.2, 1.1]:
		Seat.stool(r, Vector3(2.15, 0, z), "round", OX)
	r.put_sign("Still", {"text": "DO NOT DRINK\nFROM THE LEFT ONE", "style": "paper", "size": 9, "visible_m": 16.0}, Vector3(-1.08, 1.62, 1.52), -90, 0, 3)
	for i in 5:  # split wood for the fire
		r.vary(Color(0.7, 0.52, 0.38), 0.2)
		r.pipe(Vector3(1.75, 0.07 + 0.11 * (i / 3), 0.4 + 0.13 * (i % 3)), Vector3(2.25, 0.07 + 0.11 * (i / 3), 0.42 + 0.13 * (i % 3)), 0.06, "barnwood", 8, true)
	r.plain()
	r.pop()


static func _hall(r: BarMesh) -> void:
	r.push(Vector3(0, G, 0))
	for z: float in [-8.6, -4.6, -0.6, 3.05]:
		Seat.booth(r, Vector3(11.05, 0, z), 0, OX, Color(0.62, 0.5, 0.42), "copper")
		F.leftovers(r, Vector3(10.7, 0, z - 0.2), Vector3(11.3, 0, z + 0.2), 0.77, 3, 0.1)
		F.lamp(r, Vector3(10.95, 1.85, z), 3.8, "bell", Color(1.0, 0.58, 0.26), "copper", 0.07)
	# the bookie's desk used to be a pool table
	F.pool_table(r, Vector3(-3.6, 0, -8.9), 90, Color(0.30, 0.07, 0.06), Color(0.55, 0.42, 0.34), false)
	for i in 14:
		r.vary(Color(0.85, 0.8, 0.68), 0.12)
		r.bx(Vector3(-3.6 + r.rng.randf_range(-0.9, 0.9), 0.768 + 0.001 * i, -8.9 + r.rng.randf_range(-0.4, 0.4)), Vector3(0.09, 0.002, 0.16), "paint", r.rng.randf() * 360)
	for i in 9:
		r.col = [Color(0.8, 0.5, 0.2), Color(0.7, 0.12, 0.08), Color(0.8, 0.76, 0.66)][i % 3]
		r.turned(Vector3(-4.3 + (i % 3) * 0.09, 0.765, -8.75 + (i / 3) * 0.09), [[0.024, 0.0], [0.024, 0.02 + 0.015 * (i % 4)], [0.0, 0.021 + 0.015 * (i % 4)]], "brass", 10)
	r.plain()
	F.ammo_box(r, Vector3(-3.0, 0.77, -9.1), 24)
	r.gun("revolver_44", Vector3(-3.5, 0.79, -8.65), 70, 0, 90)
	r.prop("CashRegister_01", Vector3(-4.4, 0.77, -9.15), 172, 0.7)
	F.lamp(r, Vector3(-3.6, 1.9, -8.9), 3.8, "bell", Color(1.0, 0.58, 0.26), "copper", 0.09)
	Seat.chair(r, Vector3(-3.4, 0, -10.0), 170, "ladder")
	r.put_sign("Bookie", {"text": "BETS\nno refunds for draws,\ndeaths or geese", "style": "scrawl_plank", "size": 7}, Vector3(-3.6, 2.6, -8.6), 180)
	# tables, two of them kicked over by the door
	Seat.table(r, Vector3(-3.6, 0, -4.1), 0.44, 0.74)
	for a: Array in [[-3.6, -3.35, 0], [-4.35, -4.3, -100], [-2.9, -4.5, 120]]:
		Seat.chair(r, Vector3(a[0], 0, a[1]), a[2] + 180.0 if a[2] == 0 else a[2], "bent")
	F.leftovers(r, Vector3(-3.8, 0, -4.1), Vector3(-3.4, 0, -4.1), 0.745, 3, 0.1)
	Seat.table(r, Vector3(-3.4, 0, 1.6), 0.44, 0.74)
	Seat.chair(r, Vector3(-3.0, 0, 2.3), 20, "bent")
	Seat.chair(r, Vector3(-4.2, 0, 1.7), 60, "bent", Color(0.5, 0.36, 0.26), true)
	r.gun("knife_combat", Vector3(-3.35, 0.78, 1.55), 200, -80)
	Seat.table(r, Vector3(1.9, 0, -8.4), 0.5, 0.74, Color(0.62, 0.5, 0.42), 24)
	Seat.table(r, Vector3(7.1, 0, -7.6), 0.44, 0.74)
	Seat.chair(r, Vector3(7.0, 0, -6.8), 8, "ladder")
	Seat.chair(r, Vector3(7.8, 0, -7.9), -70, "bent")
	Seat.chair(r, Vector3(6.2, 0, -7.9), 60, "ladder", Color(0.5, 0.36, 0.26), true)
	F.leftovers(r, Vector3(6.9, 0, -7.6), Vector3(7.3, 0, -7.6), 0.745, 3, 0.1)
	Seat.table(r, Vector3(7.4, 0, -0.3), 0.5, 0.74, Color(0.62, 0.5, 0.42), 80)
	# weigh-in corner on the back wall
	r.push(Vector3(6.6, 0, 4.25))
	r.soft(Vector3(0, 0.07, -0.25), Vector3(1.0, 0.13, 0.95), 0.02, "iron")
	for i in 7:
		r.box(Vector3(-0.45 + i * 0.14, 0.13, -0.7), Vector3(-0.40 + i * 0.14, 0.14, 0.2), "steel")
	r.soft(Vector3(0, 0.95, 0.38), Vector3(0.24, 1.75, 0.20), 0.03, "iron")
	r.push(Vector3(0, 2.05, 0.30), 0, -90)
	r.turned(Vector3.ZERO, [[0.42, -0.10], [0.45, 0.0], [0.42, 0.04], [0.39, 0.03]], "copper", 32)
	r.tint(0.84, 0.80, 0.68)
	r.turned(Vector3.ZERO, [[0.39, 0.025], [0.0, 0.026]], "paint", 28)
	for i in 24:
		var a := TAU * i / 24.0
		r.tint(0.08, 0.06, 0.05)
		r.bx(Vector3(sin(a) * 0.345, 0.03, cos(a) * 0.345), Vector3(0.008, 0.004, 0.06 if i % 3 == 0 else 0.03), "paint", rad_to_deg(a))
	r.tint(0.62, 0.06, 0.03)
	r.bx(Vector3(0.09, 0.034, 0.10), Vector3(0.018, 0.005, 0.34), "paint", 42)
	r.plain()
	r.pop()
	r.put_sign("Scale", {"text": "GOOSE  DENNIS  DENTIST", "style": "stencil", "size": 5, "color": [0.1, 0.08, 0.07], "visible_m": 12.0}, Vector3(0, 1.92, 0.262), 180)
	r.solid(Vector3(0, 0.9, 0.38), Vector3(0.4, 1.8, 0.24))
	r.pop()
	r.put_sign("WeighIn", {"text": "WEIGH-IN", "style": "western", "size": 26, "visible_m": 40.0}, Vector3(6.6, 3.05, 4.86), 180)
	r.put_sign("Odds", {"text": "TONIGHT'S CARD\nDennis v. Goose ........ 1-4\nLoud Pete v. his brother ... 2-1\nThe Dentist v. anyone ..... NO\nYou v. Copperhead ...... 90-1", "style": "chalk", "size": 14, "visible_m": 40.0}, Vector3(3.35, 2.35, 4.86), 180)
	r.art(Vector3(1.75, 1.95, 4.89), Vector3.FORWARD, 0.62, 3, 0, "walnut")
	r.art(Vector3(8.35, 1.95, 4.89), Vector3.FORWARD, 0.62, 1, 2)
	r.art(Vector3(9.15, 1.85, 4.89), Vector3.FORWARD, 0.55, 0, -4)
	r.art(Vector3(-1.75, 2.0, 4.89), Vector3.FORWARD, 0.62, 1, -2, "copper")
	r.art(Vector3(-2.6, 1.9, 4.89), Vector3.FORWARD, 0.55, 2, 3)
	r.art(Vector3(-8.6, 2.1, 4.89), Vector3.FORWARD, 0.6, 5, 1)
	r.art(Vector3(11.80, 2.15, 0.0), Vector3.LEFT, 0.6, 4, 2, "walnut")
	r.art(Vector3(11.80, 2.3, -10.2), Vector3.LEFT, 0.6, 0, -2, "walnut")
	r.prop("bull_head", Vector3(-7.4, 2.25, 4.75), 180, 2.0)
	r.prop("pp_boxing_gloves", Vector3(-7.4, 1.6, 4.72), 180, 1.7)
	# the losers' boots
	var line := r.swag(Vector3(-5.8, 3.72, -10.6), Vector3(7.8, 3.72, 4.6), 0.16, 26)
	r.tube(line, 0.007, "black", 4)
	for i in range(1, 26):
		if i % 2 == 0 or i > 18:
			var q: Vector3 = line[i]
			var dl := r.rng.randf_range(0.10, 0.24)
			r.pipe(q, q - Vector3.UP * dl, 0.004, "black", 3)
			F.boot(r, q - Vector3.UP * (dl + 0.26), r.rng.randf() * 360, [Color(0.32, 0.2, 0.12), Color(0.12, 0.1, 0.09), Color(0.42, 0.27, 0.14)][i % 3], -72)
	# windows papered with fight bills, planks behind the glass
	F.boards(r, ["x", -10.82, 1.0], -10.9, -8.4, 1.0, 2.6, 5)
	F.boards(r, ["x", -10.82, 1.0], 8.6, 11.0, 1.1, 2.4, 4)
	for q: Array in [[-6.9, 0], [-6.2, 1], [-2.4, 0], [3.2, 1], [6.7, 2]]:
		r.art(Vector3(q[0], 1.72, -10.90), Vector3.BACK, 0.5, q[1], r.rng.randf_range(-6, 6))
		r.art(Vector3(q[0] + 0.1, 1.72, -11.12), Vector3.FORWARD, 0.5, q[1], r.rng.randf_range(-6, 6))
	F.sandbags(r, [Vector3(-7.6, 0, -10.2), Vector3(-5.9, 0, -10.2)], 5)
	F.sandbags(r, [Vector3(3.2, 0, -10.2), Vector3(5.2, 0, -10.2)], 5)
	F.mess(r, Vector3(-1.5, 0.0, -2.0), 3.2, 18)
	F.mess(r, Vector3(7.5, 0.0, -4.0), 2.4, 14)
	F.mess(r, Vector3(0.0, 0.0, 2.6), 1.6, 10)
	for m: Array in [[-1.2, -1.4, 1.5, 2, 20.0], [0.2, -8.6, 1.3, 13, 170.0], [0.4, 2.4, 1.3, 13, 200.0], [6.6, 1.8, 1.6, 14, 0.0], [-5.2, -1.6, 1.2, 14, 60.0]]:
		r.mark(Vector3(m[0], 0.006, m[1]), Vector3.UP, m[2], m[2], m[3], m[4])
	r.mark(Vector3(-11.82, 2.2, -8.6), Vector3.RIGHT, 1.8, 1.8, 7)
	r.mark(Vector3(-11.82, 3.2, 4.4), Vector3.RIGHT, 1.6, 1.4, 1)
	r.mark(Vector3(5.0, 3.5, 4.89), Vector3.FORWARD, 2.6, 1.0, 1)
	r.mark(Vector3(-5.0, 2.4, 4.89), Vector3.FORWARD, 0.9, 0.9, 4)
	r.pop()


# Keg store with the way down, and the washroom.
static func _back(r: BarMesh) -> void:
	r.push(Vector3(0, G, 0))
	for i in 6:
		F.keg(r, Vector3(5.2 + i * 0.94, 0, 5.62), Color(0.8, 0.8, 0.8) if i % 3 else Color(0.95, 0.6, 0.4))
		if i < 5:
			F.keg(r, Vector3(5.66 + i * 0.94, 0.62, 5.62), Color(0.8, 0.8, 0.8), false)
	r.tint(0.7, 0.55, 0.42)
	r.box(Vector3(4.8, 0.60, 5.35), Vector3(10.4, 0.625, 5.9), "barnwood")
	r.plain()
	r.put_sign("Kegs", {"text": "FULL-ISH", "style": "stencil", "size": 20, "color": [0.85, 0.8, 0.68]}, Vector3(7.6, 2.0, 5.12), 0)
	F.neon_text(r, "THE PIT", "anton", 0.55, Vector3(6.4, 2.65, 10.80), 180, Color(1.0, 0.16, 0.08), 1.0, 0.35)
	r.mark(Vector3(4.0, 1.75, 10.82), Vector3.FORWARD, 1.1, 1.1, 12, -90)
	r.put_sign("Stairs", {"text": "MIND YOUR HEAD\nit's worth 3 caps", "style": "spray", "size": 16, "color": [0.9, 0.86, 0.75]}, Vector3(9.4, 1.7, 10.81), 180)
	# the ticket desk: a door on two kegs
	r.push(Vector3(-2.9, 0, 6.35), 90)
	F.keg(r, Vector3(-0.55, 0, 0))
	F.keg(r, Vector3(0.55, 0, 0))
	r.tint(0.42, 0.55, 0.5)
	r.soft(Vector3(0, 0.63, 0), Vector3(1.7, 0.05, 0.75), 0.01, "paint")
	r.solid(Vector3(0, 0.33, 0), Vector3(1.6, 0.66, 0.7))
	r.pop()
	r.plain()
	r.turned(Vector3(-2.9, 0.66, 6.0), [[0.09, 0.0], [0.10, 0.12], [0.085, 0.13], [0.0, 0.10]], "copper", 14)
	for i in 6:
		r.vary(Color(0.8, 0.45, 0.3), 0.15)
		r.bx(Vector3(-2.9 + r.rng.randf_range(-0.2, 0.2), 0.665 + i * 0.001, 6.6 + r.rng.randf_range(-0.2, 0.2)), Vector3(0.05, 0.002, 0.1), "paint", r.rng.randf() * 360)
	r.plain()
	r.put_sign("Tickets", {"text": "TICKETS\n3 caps\nchildren: no", "style": "scrawl_plank", "size": 13}, Vector3(-3.86, 1.9, 6.35), 90)
	r.art(Vector3(-3.88, 1.75, 5.55), Vector3.RIGHT, 0.45, 4, 3)
	# mops
	r.turned(Vector3(1.9, 0, 5.55), [[0.13, 0.0], [0.17, 0.28], [0.16, 0.28], [0.13, 0.04]], "tin", 14)
	for i in 2:
		r.tint(0.8, 0.64, 0.44)
		r.pipe(Vector3(1.88 + 0.06 * i, 0.1, 5.55), Vector3(1.6 + 0.6 * i, 1.55, 5.16), 0.012, "oak", 6)
	r.plain()
	r.put_sign("Mops", {"text": "LOSERS'\nMOPS", "style": "stencil", "size": 12, "color": [0.85, 0.8, 0.68]}, Vector3(1.9, 2.0, 5.12), 0)
	Seat.crate(r, Vector3(11.2, 0, 6.3), Vector3(0.7, 0.55, 0.7), 8, Color(0.8, 0.62, 0.45), true, true)
	Seat.barrel(r, Vector3(1.55, 0, 10.35), 0.9, 0.32)
	r.prop("pp_cooler", Vector3(0.6, 0, 10.45), 176)
	F.lamp(r, Vector3(5.0, 2.7, 7.6), 3.75, "cage", Color(1, 0.6, 0.3))
	F.lamp(r, Vector3(-1.2, 2.7, 8.6), 3.75, "cage", Color(1, 0.6, 0.3))
	r.mark(Vector3(0.6, 0.006, 7.2), Vector3.UP, 2.0, 2.0, 14)
	r.mark(Vector3(1.8, 0.006, 9.2), Vector3.UP, 1.4, 1.4, 13, 90)
	F.mess(r, Vector3(0.5, 0, 8.4), 2.2, 10)
	# washroom
	F.toilet_stalls(r, Vector3(-11.55, 0, 10.05), 0, 3, Color(0.30, 0.42, 0.37), 1)
	F.sinks(r, Vector3(-9.2, 0, 5.40), 180, 3)
	r.put_sign("Wash", {"text": "EMPLOYEES MUST\nWASH THE BLOOD OFF", "style": "warning", "size": 9, "visible_m": 14.0}, Vector3(-6.4, 1.9, 5.13), 0)
	F.lamp(r, Vector3(-8.0, 3.0, 8.0), 3.98, "cage", Color(1, 0.75, 0.5))
	r.mark(Vector3(-7.4, 0.006, 8.0), Vector3.UP, 1.9, 1.9, 14, 40)
	r.mark(Vector3(-9.9, 0.006, 6.4), Vector3.UP, 1.1, 1.1, 2, 100)
	r.mark(Vector3(-11.82, 1.8, 7.4), Vector3.RIGHT, 1.0, 1.0, 15)
	r.pop()
