# The Other Side - D-218 "the bar that is also on the ceiling". A second, upside-down dive hangs over the first: same black and cream tiles, pool table, stools,
# jukebox, and a regular called Gary who never comes down. The raiders run it as a gun shop: guns on pegboard where the bottles were, pistols in the
# counter, cartridges sold by the pint, the pool table for a cleaning bench. Below: workshop and racks, and a shooting range you can walk into from the
# wrong end. Places in the frame of the bar (see downtown_bars.json). Depends on: BarMesh, seating.gd, fittings.gd, camp.gd.
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Camp := preload("res://tools/landmarks/bars/camp.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const G := 0.12
const JET := Color(0.13, 0.12, 0.125)
const RED := Color(0.42, 0.05, 0.04)
const ACID := Color(0.42, 1.0, 0.25)
const LONG := ["rifle_hunting", "shotgun_pump", "rifle_ar", "rifle_sniper", "smg_9mm"]
const Second := preload("res://tools/landmarks/bars/the_other_side_range.gd")


static func build(r: BarMesh, _d: Dictionary, _p: Dictionary) -> void:
	r.push(Vector3(0, G, 0))
	_shop(r)
	_floor_side(r)
	r.pop()
	_ceiling_side(r)
	r.push(Vector3(0, G, 0))
	_back(r)
	r.pop()
	r.zone = "s"
	r.fy = B.BASE
	r.push(Vector3(0, B.BASE, 0))
	Second.build(r)
	r.pop()


# A paper price tag on a string.
static func _tag(r: BarMesh, at: Vector3, yaw: float) -> void:
	r.push(at, yaw)
	r.tint(0.86, 0.80, 0.62)
	r.bx(Vector3(0, -0.05, 0), Vector3(0.045, 0.07, 0.003), "paint", 0, 0, r.rng.randf_range(-14, 14))
	r.plain()
	r.pipe(Vector3(0, 0.03, 0), Vector3(0, -0.02, 0), 0.0015, "black", 3)
	r.pop()


static func _shop(r: BarMesh) -> void:
	F.counter(r, Vector3(-6.2, 0, -7), Vector3(-6.2, 0, 3), 1.0, "case", Color(0.16, 0.16, 0.17), "top", Color(0.34, 0.30, 0.28))
	for i in 10:  # pistols on red velvet behind the glass
		r.gun(["pistol_9mm", "revolver_44", "smg_9mm"][i % 3], Vector3(-5.905, 0.70 - (0.0 if i % 3 else 0.0), -6.5 + i * 0.98), 0, 0, 0, 14.0)
		_tag(r, Vector3(-5.885, 0.60, -6.3 + i * 0.98), 90)
	Seat.stools(r, Vector3(-5.2, 0, -6.6), Vector3(-5.2, 0, 2.6), 8, "iron", RED, [1])
	F.taps(r, Vector3(-6.32, 1.11, -4.6), -90, 5, "steel", ["9 MM", ".44", "12 GA", "5.56", "BEER?"])
	for i in 11:  # ammunition by the pint
		var p := Vector3(-6.05 + r.rng.randf_range(-0.05, 0.05), 1.11, -3.7 + i * 0.17 + (0.9 if i > 6 else 0.0))
		F.ammo_pint(r, p, Color(0.86, 0.6, 0.26) if i % 4 else Color(0.66, 0.10, 0.07))
	r.gun("shotgun_pump", Vector3(-6.2, 1.15, 0.9), 8, 0, 90)
	r.turned(Vector3(-6.3, 1.11, -6.4), [[0.10, 0.0], [0.11, 0.01], [0.05, 0.03]], "brass", 12)
	r.ring(Vector3(-6.3, 1.30, -6.4), 0.09, 0.012, "brass", 14, Basis(Vector3.RIGHT, PI * 0.5))
	r.put_sign("NoTest", {"text": "ASK TO SEE THE\nGUN. NOT AT US.", "style": "paper", "size": 7, "visible_m": 12.0}, Vector3(-5.99, 1.23, -5.6), 90, -10)
	# pegboard where the bottles stood: guns on hooks with price tags; the loot shelf's bay stays free
	var x := -8.80
	for q: Array in [[-7.1, -3.1], [-0.9, 3.1]]:
		var zc := (float(q[0]) + float(q[1])) * 0.5
		var L := float(q[1]) - float(q[0])
		r.tint(0.30, 0.28, 0.27)
		r.box(Vector3(x, 0, q[0]), Vector3(x + 0.50, 0.94, q[1]), "walnut")
		r.soft(Vector3(x + 0.28, 0.97, zc), Vector3(0.62, 0.055, L + 0.06), 0.015, "top")
		r.plain()
		for i in 4:
			r.tint(0.22, 0.21, 0.21)
			r.soft(Vector3(x + 0.51, 0.50, float(q[0]) + L * (i + 0.5) / 4.0), Vector3(0.025, 0.72, L / 4.0 - 0.08), 0.008, "walnut")
			r.plain()
			r.pipe(Vector3(x + 0.53, 0.70, float(q[0]) + L * (i + 0.42) / 4.0), Vector3(x + 0.53, 0.70, float(q[0]) + L * (i + 0.58) / 4.0), 0.009, "steel", 6)
		r.solid(Vector3(x + 0.28, 0.5, zc), Vector3(0.56, 1.0, L))
		F.bottle_row(r, Vector3(x + 0.30, 1.0, float(q[0]) + 0.1), Vector3(x + 0.30, 1.0, float(q[1]) - 0.1), 0.3)
	r.tint(0.50, 0.38, 0.24)
	r.box(Vector3(x, 1.10, -7.1), Vector3(x + 0.03, 2.86, 3.1), "paint")
	r.tint(0.06, 0.05, 0.05)
	for i in 50:  # the holes of the pegboard, coarse
		for j in 9:
			r.box(Vector3(x + 0.03, 1.18 + j * 0.2, -7.0 + i * 0.2), Vector3(x + 0.0315, 1.192 + j * 0.2, -6.988 + i * 0.2), "paint", false)
	r.plain()
	for e: Array in [[1.06, 1.10], [2.86, 2.93]]:
		r.box(Vector3(x, e[0], -7.15), Vector3(x + 0.07, e[1], 3.15), "iron")
	for row in 4:
		for i in 6:
			var z := -6.0 + i * 1.72 + (0.5 if row % 2 else 0.0)
			if z > 2.7 or (row == 0 and z > -3.4 and z < -0.6):
				continue
			var id: String = LONG[(i * 2 + row) % 5]
			r.gun(id, Vector3(x + 0.09, 1.34 + row * 0.42, z + 0.25), 180 if row % 2 else 0, 0, 0, 24.0)
			_tag(r, Vector3(x + 0.10, 1.24 + row * 0.42, z + 0.1), 90)
	r.box(Vector3(x + 0.34, 2.93, -7.1), Vector3(x + 0.40, 2.97, 3.1), "iron")
	r.box(Vector3(x + 0.33, 2.895, -7.0), Vector3(x + 0.39, 2.93, 3.0), "tube")
	F.neon_text(r, "GUNS & BEER", "bebas", 0.46, Vector3(-8.78, 2.30, 4.62), 90, ACID, 1.0, 0.35)
	r.put_sign("NoBeer", {"text": "(no beer)", "style": "spray", "size": 16, "color": [0.9, 0.86, 0.75]}, Vector3(-8.80, 1.85, 4.62), 90, 0, 5)
	r.art(Vector3(-8.80, 1.9, -8.2), Vector3.RIGHT, 0.66, 17, 0, "iron")
	r.art(Vector3(-8.80, 1.9, -9.3), Vector3.RIGHT, 0.62, 12, -3)
	r.art(Vector3(-8.80, 1.75, -10.6), Vector3.RIGHT, 0.55, 13, 4)


# The arch of a jukebox: tubes of light round a dark window, coin slot, records.
static func _jukebox(r: BarMesh, p: Vector3, yaw: float) -> void:
	r.push(p, yaw)
	r.tint(0.34, 0.16, 0.10)
	r.soft(Vector3(0, 0.52, 0.05), Vector3(0.96, 1.04, 0.56), 0.04, "walnut")
	var pts := PackedVector3Array()
	for i in 17:
		var a := PI * i / 16.0
		pts.append(Vector3(cos(a) * 0.42, 1.04 + sin(a) * 0.46, -0.20))
	for j in 5:  # the dome in slices
		var z := -0.18 + j * 0.11
		r.tube(PackedVector3Array(Array(pts).map(func(v: Vector3) -> Vector3: return Vector3(v.x * 0.98, v.y, z))), 0.07, "walnut", 7)
	r.plain()
	r.tint(0.02, 0.02, 0.025)
	r.soft(Vector3(0, 1.16, 0.02), Vector3(0.70, 0.56, 0.36), 0.05, "paint")
	r.plain()
	for q: Array in [[0.44, Color(1.0, 0.25, 0.08)], [0.375, Color(0.95, 0.75, 0.1)]]:
		var t := PackedVector3Array([Vector3(float(q[0]), 0.30, -0.27)])
		for i in 17:
			var a := PI * i / 16.0
			t.append(Vector3(cos(a) * float(q[0]), 1.04 + sin(a) * (float(q[0]) + 0.04), -0.27))
		t.append(Vector3(-float(q[0]), 0.30, -0.27))
		r.col = q[1]
		r.uv2 = Vector2(1, 0.3)
		r.tube(t, 0.024, "neon", 8)
		r.plain()
	for i in 3:
		r.tint(0.03, 0.03, 0.03)
		r.push(Vector3(-0.2 + i * 0.2, 1.16, -0.17), 0, -80)
		r.turned(Vector3.ZERO, [[0.12, 0.0], [0.12, 0.006], [0.0, 0.007]], "bottles", 18)
		r.tint(0.7, 0.1, 0.06)
		r.turned(Vector3(0, 0.007, 0), [[0.04, 0.0], [0.0, 0.001]], "paint", 12)
		r.pop()
	r.plain()
	for i in 9:
		r.box(Vector3(-0.30, 0.34 + i * 0.055, -0.245), Vector3(0.30, 0.36 + i * 0.055, -0.235), "brass")
	r.box(Vector3(-0.33, 0.86, -0.30), Vector3(0.33, 0.93, -0.22), "steel")
	r.solid(Vector3(0, 0.75, 0.05), Vector3(0.96, 1.5, 0.56))
	r.pop()


static func _floor_side(r: BarMesh) -> void:
	for z: float in [-9.4, -5.45, -1.5, 2.5]:
		Seat.booth(r, Vector3(8.10, 0, z), 0, JET, Color(0.40, 0.36, 0.34), "top", 1.4)
		F.leftovers(r, Vector3(7.8, 0, z), Vector3(8.4, 0, z + 0.1), 0.77, 2, 0.1)
		F.lamp(r, Vector3(8.0, 1.8, z), 3.85, "bell", Color(1.0, 0.40, 0.18), "iron", 0.07)
	# the cleaning bench
	F.pool_table(r, Vector3(1.4, 0, -3.8), 0, Color(0.42, 0.06, 0.05), Color(0.26, 0.23, 0.22), false)
	r.push(Vector3(1.4, 0.768, -3.8))
	r.vary(Color(0.52, 0.50, 0.44), 0.05)
	r.soft(Vector3(0, 0.006, -0.15), Vector3(0.95, 0.010, 1.5), 0.004, "cloth", 4)
	r.plain()
	r.gun("rifle_ar", Vector3(-0.15, 0.05, -0.1), 14, 0, 90)
	r.gun("pistol_9mm", Vector3(0.28, 0.04, 0.35), 120, 0, 90)
	for i in 9:  # springs, pins and a barrel that belongs to neither
		var q := Vector3(r.rng.randf_range(-0.4, 0.4), 0.022, r.rng.randf_range(-0.8, 0.6))
		var an := r.rng.randf() * TAU
		r.pipe(q, q + Vector3(cos(an), 0, sin(an)) * r.rng.randf_range(0.03, 0.10), 0.006, "steel", 6, true)
	r.pipe(Vector3(-0.35, 0.03, 0.75), Vector3(0.15, 0.03, 0.85), 0.013, "iron", 8, true)
	F.ammo_box(r, Vector3(0.36, 0.0, -0.95), 12)
	for i in 3:
		r.vary([Color(0.7, 0.1, 0.06), Color(0.8, 0.7, 0.2), Color(0.2, 0.3, 0.25)][i], 0.05)
		r.turned(Vector3(-0.42 + i * 0.1, 0, -1.0), [[0.032, 0.0], [0.032, 0.13], [0.012, 0.16], [0.012, 0.19], [0.0, 0.19]], "paint", 10)
	r.plain()
	r.pop()
	for s: float in [-0.35, 0.35]:
		F.lamp(r, Vector3(1.4, 1.75, -3.8 + s * 1.7), 3.1, "bell", Color(0.85, 1.0, 0.7), "paint", 0.08)
	r.put_sign("Bench", {"text": "GUNSMITH\nfingers counted\nat closing", "style": "scrawl_plank", "size": 6}, Vector3(1.4, 2.42, -5.0), 180)
	F.cue(r, Vector3(2.35, 0.02, -2.2), Vector3(2.75, 1.4, -1.9))
	Seat.table(r, Vector3(1.6, 0, 1.6), 0.42, 0.74, Color(0.36, 0.32, 0.30))
	for a: Array in [[1.5, 2.4, 178], [2.4, 1.4, -80], [0.75, 1.3, 95]]:
		Seat.chair(r, Vector3(a[0], 0, a[1]), float(a[2]) + 180.0, "metal", Color(0.75, 0.22, 0.16))
	F.ammo_pint(r, Vector3(1.5, 0.745, 1.55))
	F.leftovers(r, Vector3(1.6, 0, 1.6), Vector3(1.9, 0, 1.7), 0.745, 2, 0.08)
	Seat.table(r, Vector3(0.6, 0, -9.0), 0.52, 0.74, Color(0.36, 0.32, 0.30), 24)
	Seat.table(r, Vector3(5.5, 0, -7.4), 0.52, 0.74, Color(0.36, 0.32, 0.30), -50)
	Seat.chair(r, Vector3(-2.2, 0, -9.6), 130, "metal", Color(0.75, 0.22, 0.16), true)
	Seat.chair(r, Vector3(5.1, 0, 4.3), -40, "metal", Color(0.75, 0.22, 0.16))
	F.sandbags(r, [Vector3(-7.4, 0, -11.1), Vector3(-3.4, 0, -11.1)], 5)
	_jukebox(r, Vector3(-1.9, 0, 5.52), 0)
	# bargain bin: a barrel of long guns
	Seat.barrel(r, Vector3(4.4, 0, 5.3), 0.9, 0.34, Color(0.5, 0.42, 0.36))
	for i in 4:
		r.gun(LONG[i], Vector3(4.4 + cos(i * 1.6) * 0.13, 0.95, 5.3 + sin(i * 1.6) * 0.13), i * 80, 72, 0)
	r.put_sign("Bin", {"text": "BARGAIN BIN\nsome work", "style": "paper", "size": 8, "visible_m": 16.0}, Vector3(4.4, 0.55, 4.945), 180, 0, 3)
	r.art(Vector3(2.0, 1.95, 5.89), Vector3.FORWARD, 0.72, 16, 0, "iron")
	r.art(Vector3(2.95, 1.85, 5.89), Vector3.FORWARD, 0.5, 14, 0)
	r.art(Vector3(6.4, 1.9, 5.89), Vector3.FORWARD, 0.6, 15, 3)
	r.mark(Vector3(6.4, 1.9, 5.88), Vector3.FORWARD, 1.3, 1.5, 4, 40)
	r.art(Vector3(-4.6, 1.95, 5.89), Vector3.FORWARD, 0.62, 12, -2)
	r.art(Vector3(-5.6, 1.85, 5.89), Vector3.FORWARD, 0.55, 13, 2)
	for q: Array in [[-6.4, 16], [-1.6, 12], [5.6, 17]]:  # taped in the windows, both ways
		r.art(Vector3(q[0], 1.75, -11.9), Vector3.BACK, 0.5, q[1], r.rng.randf_range(-5, 5))
		r.art(Vector3(float(q[0]) + 0.05, 1.75, -12.12), Vector3.FORWARD, 0.5, q[1], r.rng.randf_range(-5, 5))
	F.neon_text(r, "OPEN  (CARRY)", "bebas", 0.34, Vector3(6.5, 2.2, -11.98), 180, Color(1.0, 0.14, 0.08), 1.0, 0.25)
	F.boards(r, ["x", -11.82, 1.0], -4.4, -2.2, 1.0, 2.6, 5)
	for m: Array in [[3.0, -8.6, 1.4, 13, 170.0], [2.9, -6.4, 1.4, 13, 185.0], [-3.4, -2.2, 1.6, 14, 0.0], [0.2, -1.0, 1.2, 2, 80.0], [3.8, 3.4, 1.6, 14, 60.0], [0.0, 4.4, 1.3, 13, 200.0]]:
		r.mark(Vector3(m[0], 0.005, m[1]), Vector3.UP, m[2], m[2], m[3], m[4])
	r.mark(Vector3(8.80, 2.3, 4.6), Vector3.LEFT, 1.0, 1.0, 4)
	r.mark(Vector3(8.80, 2.2, -11.0), Vector3.LEFT, 1.0, 1.0, 9)
	F.mess(r, Vector3(-2.0, 0, -5.0), 2.6, 14)
	F.mess(r, Vector3(4.0, 0, 1.0), 2.4, 12)


# The other side: everything again, hanging from the ceiling. The frame is turned over, so "up" is down.
static func _ceiling_side(r: BarMesh) -> void:
	r.push(Vector3(0, B.CEIL, 0), 0, 0, 180)  # x runs the other way now
	F.pool_table(r, Vector3(-1.4, 0, -3.8), 90, Color(0.08, 0.30, 0.15), Color(0.26, 0.23, 0.22), true, false)
	F.cue(r, Vector3(-1.9, 0.83, -3.4), Vector3(-0.8, 0.84, -4.1))
	for q: Array in [[-2.0, 2.0], [3.0, -8.6], [-5.6, -8.4], [-5.2, 0.2]]:
		_hung_table(r, Vector3(q[0], 0, q[1]))
	# the regulars' end of the bar, with Gary
	r.tint(0.24, 0.22, 0.22)
	r.soft(Vector3(3.6, 0.36, 0.6), Vector3(0.6, 0.72, 4.2), 0.03, "walnut")
	r.tint(0.34, 0.30, 0.28)
	r.soft(Vector3(3.6, 0.75, 0.6), Vector3(0.8, 0.06, 4.4), 0.02, "top")
	r.plain()
	for z: float in [-1.0, 0.6, 1.7]:
		r.push(Vector3(2.85, 0, z))
		r.turned(Vector3.ZERO, [[0.18, 0.0], [0.18, 0.015], [0.03, 0.05], [0.026, 0.44]], "iron", 12)
		r.col = RED
		r.turned(Vector3.ZERO, [[0.16, 0.44], [0.18, 0.47], [0.16, 0.52], [0.0, 0.53]], "leather", 14)
		r.plain()
		r.pop()
	r.push(Vector3(2.85, -0.27, 0.6), -90)
	F.dummy(r, Vector3.ZERO, 0, "sit", Color(0.52, 0.16, 0.12), true)
	r.pop()
	Small.glass(r, Vector3(3.42, 0.78, 0.45), 1, 0.7)
	Small.bottle(r, Vector3(3.7, 0.78, 1.0), Color(0.12, 0.30, 0.10))
	Small.bottle(r, Vector3(3.6, 0.78, -0.6), Color(0.62, 0.26, 0.05))
	Small.ashtray(r, Vector3(3.5, 0.78, 0.9), r.rng)
	_jukebox(r, Vector3(1.9, 0, 5.52), 0)
	Seat.barrel(r, Vector3(-7.9, 0, 5.2), 0.8, 0.32, Color(0.5, 0.42, 0.36), -999.0, false)
	F.mess(r, Vector3(0.0, 0, -7.0), 2.4, 10)
	F.mess(r, Vector3(-3.6, 0, 2.6), 2.0, 8)
	for m: Array in [[0.6, -9.8, 0.0], [0.4, -7.9, 10.0], [0.9, -6.0, -8.0], [1.4, -4.2, 5.0], [1.8, -2.4, 10.0]]:  # somebody walked in
		r.mark(Vector3(m[0], 0.006, m[1]), Vector3.UP, 1.3, 1.9, 13, float(m[2]) + 170.0)
	r.mark(Vector3(-3.5, 0.006, -5.6), Vector3.UP, 1.6, 1.6, 14)
	r.pop()
	r.put_sign("Gary", {"text": "GARY (regular)", "style": "paper", "size": 8, "visible_m": 14.0}, Vector3(-3.17, 3.55, 0.6), 90, 0, 180)


static func _hung_table(r: BarMesh, p: Vector3) -> void:
	r.push(p, r.rng.randf() * 360)
	r.turned(Vector3.ZERO, [[0.26, 0.0], [0.26, 0.02], [0.10, 0.055], [0.035, 0.10], [0.03, 0.62], [0.13, 0.70]], "iron", 14)
	r.tint(0.36, 0.32, 0.30)
	r.turned(Vector3.ZERO, [[0.0, 0.70], [0.40, 0.70], [0.42, 0.72], [0.40, 0.745], [0.0, 0.745]], "top", 24)
	r.plain()
	F.leftovers(r, Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), 0.746, 3, 0.1)
	r.pop()
	for i in 2:
		var a := r.rng.randf() * TAU + i * PI
		Seat.chair(r, p + Vector3(sin(a), 0, cos(a)) * 0.72, rad_to_deg(a), "metal", Color(0.75, 0.22, 0.16))


static func _back(r: BarMesh) -> void:
	# stockroom with the way down
	for i in 4:
		Seat.crate(r, Vector3(4.6 + i * 1.05, 0, 6.65), Vector3(0.95, 0.72, 0.8), r.rng.randf_range(-6, 6), Color(0.60, 0.52, 0.44), true)
		if i % 2 == 0:
			Seat.crate(r, Vector3(4.7 + i * 1.05, 0.74, 6.62), Vector3(0.8, 0.5, 0.62), r.rng.randf_range(-14, 14), Color(0.52, 0.46, 0.40))
		else:
			F.ammo_box(r, Vector3(4.6 + i * 1.05, 0.74, 6.6), 20)
	r.put_sign("Stock", {"text": "THIS SIDE UP\n(probably)", "style": "stencil", "size": 14, "color": [0.86, 0.80, 0.66]}, Vector3(6.4, 2.1, 6.12), 0)
	r.put_sign("StockB", {"text": "THIS SIDE UP", "style": "stencil", "size": 14, "color": [0.86, 0.80, 0.66]}, Vector3(3.4, 2.1, 6.12), 0, 0, 180)
	F.neon_text(r, "RANGE", "bebas", 0.44, Vector3(5.6, 2.5, 11.80), 180, ACID, 1.0, 0.35)
	r.mark(Vector3(3.6, 1.9, 11.81), Vector3.FORWARD, 1.0, 1.0, 12, -90)
	r.put_sign("Rules", {"text": "ears ........ optional\neyes ....... recommended\nGary ....... not a target", "style": "chalk", "size": 8, "visible_m": 16.0}, Vector3(8.80, 1.8, 8.0), -90)
	for i in 3:
		F.keg(r, Vector3(-2.1 + 0.0 * i, 0, 10.1 + i * 0.55), Color(0.5, 0.5, 0.52))
	F.lamp(r, Vector3(1.2, 2.8, 8.0), 3.98, "cage")
	F.lamp(r, Vector3(6.2, 2.8, 8.2), 3.98, "cage")
	r.mark(Vector3(0.6, 0.006, 7.8), Vector3.UP, 1.6, 1.6, 14, 30)
	r.mark(Vector3(0.0, 0.006, 10.6), Vector3.UP, 1.3, 1.3, 13, 5)
	F.mess(r, Vector3(1.6, 0, 7.6), 1.6, 8)
	# washroom: one of the two toilets is where it should be
	F.toilet_stalls(r, Vector3(-8.55, 0, 11.05), 0, 2, Color(0.34, 0.36, 0.30))
	F.sinks(r, Vector3(-7.6, 0, 6.42), 180, 3)
	r.pop()
	r.push(Vector3(0, B.CEIL, 0), 0, 0, 180)
	F.toilet(r, Vector3(5.2, 0, 9.0))
	r.pop()
	r.push(Vector3(0, G, 0))
	r.put_sign("Wash", {"text": "OUT OF REACH", "style": "warning", "size": 10, "visible_m": 14.0}, Vector3(-5.2, 2.3, 11.80), 180)
	F.lamp(r, Vector3(-4.4, 2.9, 8.8), 3.98, "cage")
	r.mark(Vector3(-5.0, 0.006, 8.8), Vector3.UP, 1.8, 1.8, 14, 30)
	r.mark(Vector3(-8.80, 2.0, 8.0), Vector3.RIGHT, 1.1, 1.1, 15)
