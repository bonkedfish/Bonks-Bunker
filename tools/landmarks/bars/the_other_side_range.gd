# TheOtherSideRange - D-218 under The Other Side: the gunsmith's workshop with its racks, and a shooting range you walk into from the wrong end.
# Drawn in a frame whose y 0 is the basement floor (ceiling 3.0). Depends on: BarMesh, seating.gd, fittings.gd, camp.gd.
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


static func build(r: BarMesh) -> void:
	_workshop(r)
	_range(r)


static func _tube_light(r: BarMesh, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	r.tint(0.7, 0.72, 0.66)
	r.box(a.min(b) - Vector3(0.09, -0.03, 0.09), a.max(b) + Vector3(0.09, 0.08, 0.09), "paint")
	r.plain()
	for s: float in [-0.045, 0.045]:
		var o := Vector3(d.z, 0, -d.x) * s
		r.pipe(a + o, b + o, 0.018, "tube", 8)
	for e: Vector3 in [a.lerp(b, 0.12), a.lerp(b, 0.88)]:
		r.pipe(e + Vector3.UP * 0.08, Vector3(e.x, 3.0, e.z), 0.006, "iron", 4)


# A paper price tag on a string.
static func _tag(r: BarMesh, at: Vector3, yaw: float) -> void:
	r.push(at, yaw)
	r.tint(0.86, 0.80, 0.62)
	r.bx(Vector3(0, -0.05, 0), Vector3(0.045, 0.07, 0.003), "paint", 0, 0, r.rng.randf_range(-14, 14))
	r.plain()
	r.pipe(Vector3(0, 0.03, 0), Vector3(0, -0.02, 0), 0.0015, "black", 3)
	r.pop()


# Rifles standing in a rack along x.
static func _rack(r: BarMesh, x0: float, x1: float, z: float, n: int) -> void:
	var c := (x0 + x1) * 0.5
	r.tint(0.46, 0.38, 0.31)
	r.soft(Vector3(c, 0.10, z + 0.20), Vector3(x1 - x0, 0.20, 0.46), 0.015, "barnwood")
	r.soft(Vector3(c, 1.02, z + 0.12), Vector3(x1 - x0, 0.12, 0.10), 0.015, "barnwood")
	r.soft(Vector3(c, 1.40, z + 0.03), Vector3(x1 - x0, 0.7, 0.03), 0.01, "barnwood")
	for x: float in [x0, x1]:
		r.soft(Vector3(x, 0.9, z + 0.18), Vector3(0.09, 1.8, 0.42), 0.015, "barnwood")
	r.plain()
	r.solid(Vector3(c, 0.9, z + 0.2), Vector3(x1 - x0, 1.8, 0.45))
	for i in n:
		var x := lerpf(x0 + 0.22, x1 - 0.22, float(i) / (n - 1))
		if r.rng.randf() < 0.86:
			r.gun(LONG[r.rng.randi() % 4], Vector3(x, 0.58, z + 0.28), 0, 84, 0, 22.0)
		_tag(r, Vector3(x + 0.05, 1.0, z + 0.19), 0)


static func _workshop(r: BarMesh) -> void:
	_rack(r, -7.6, -3.2, -11.78, 10)
	_rack(r, 2.2, 6.6, -11.78, 10)
	F.neon_text(r, "THE OTHER OTHER SIDE", "bebas", 0.36, Vector3(-0.4, 2.35, -11.80), 0, ACID, 1.0, 0.3)
	r.art(Vector3(-0.9, 1.6, -11.81), Vector3.BACK, 0.6, 13, -2)
	r.art(Vector3(0.2, 1.55, -11.81), Vector3.BACK, 0.55, 12, 3)
	# the bench: vice, press, lamp, jars of parts
	Seat.plank_table(r, Vector3(0.3, 0, -0.62), 0, 4.0, 0.75, 0.88, Color(0.66, 0.54, 0.42))
	r.push(Vector3(0.3, 0.88, -0.62))
	r.tint(0.24, 0.34, 0.42)
	r.soft(Vector3(-1.4, 0.10, -0.18), Vector3(0.16, 0.20, 0.30), 0.02, "paint")
	r.soft(Vector3(-1.4, 0.22, -0.30), Vector3(0.20, 0.09, 0.05), 0.012, "paint")
	r.soft(Vector3(-1.4, 0.22, -0.16), Vector3(0.20, 0.09, 0.05), 0.012, "paint")
	r.plain()
	r.pipe(Vector3(-1.4, 0.14, -0.30), Vector3(-1.4, 0.14, -0.50), 0.018, "steel", 8)
	r.pipe(Vector3(-1.52, 0.14, -0.49), Vector3(-1.28, 0.14, -0.49), 0.010, "steel", 6)
	r.gun("rifle_hunting", Vector3(-1.4, 0.30, -0.22), 90, 0, 0)
	r.tint(0.10, 0.30, 0.16)  # reloading press
	r.soft(Vector3(0.2, 0.02, -0.05), Vector3(0.18, 0.04, 0.26), 0.01, "paint")
	r.soft(Vector3(0.2, 0.24, 0.05), Vector3(0.07, 0.44, 0.08), 0.015, "paint")
	r.soft(Vector3(0.2, 0.46, -0.03), Vector3(0.10, 0.08, 0.22), 0.015, "paint")
	r.plain()
	r.pipe(Vector3(0.26, 0.16, -0.06), Vector3(0.46, 0.44, -0.16), 0.012, "steel", 6)
	F.ball(r, Vector3(0.46, 0.45, -0.16), 0.028, "black")
	for i in 6:
		F.ammo_pint(r, Vector3(0.75 + (i % 3) * 0.12, 0, 0.0 + (i / 3) * 0.12), Color(0.86, 0.6, 0.26) if i % 2 else Color(0.66, 0.10, 0.07))
	F.ammo_box(r, Vector3(1.5, 0, 0.05), 6)
	F.ammo_box(r, Vector3(1.52, 0.22, 0.05), -5)
	r.pop()
	for i in 9:  # tools on the wall over it
		var x := -1.4 + i * 0.42
		r.pipe(Vector3(x, 1.75, -0.14), Vector3(x, 1.42 + 0.05 * (i % 3), -0.14), 0.012, "walnut" if i % 2 else "steel", 6)
		if i % 2:
			r.soft(Vector3(x, 1.77, -0.15), Vector3(0.13, 0.045, 0.045), 0.01, "iron")
		else:
			r.ring(Vector3(x, 1.78, -0.14), 0.035, 0.010, "steel", 12, Basis(Vector3.RIGHT, PI * 0.5))
	_tube_light(r, Vector3(-1.2, 2.45, -1.0), Vector3(1.8, 2.45, -1.0))
	_tube_light(r, Vector3(-4.8, 2.72, -6.6), Vector3(-2.2, 2.72, -6.6))
	_tube_light(r, Vector3(3.6, 2.72, -6.6), Vector3(6.2, 2.72, -6.6))
	Seat.stool(r, Vector3(0.5, 0, -1.6), "iron", RED)
	Seat.stool(r, Vector3(-1.0, 0, -1.7), "crate", Color(0.6, 0.5, 0.4))
	# two display islands, a man-high model, bins
	Seat.plank_table(r, Vector3(-3.6, 0, -6.4), 90, 2.4, 0.95, 0.8, Color(0.58, 0.48, 0.38))
	r.vary(Color(0.34, 0.08, 0.06), 0.04)
	r.soft(Vector3(-3.6, 0.808, -6.4), Vector3(0.85, 0.012, 2.2), 0.005, "cloth", 1)
	r.plain()
	for i in 5:
		r.gun(LONG[i] if i != 3 else "revolver_44", Vector3(-3.62, 0.85, -7.2 + i * 0.42), 82, 0, 90)
		_tag(r, Vector3(-3.25, 0.87, -7.15 + i * 0.42), 90)
	Seat.crate(r, Vector3(5.2, 0, -5.4), Vector3(1.1, 0.85, 0.9), 12, Color(0.60, 0.52, 0.44), true)
	Seat.crate(r, Vector3(5.15, 0.87, -5.4), Vector3(0.7, 0.42, 0.6), -14, Color(0.52, 0.46, 0.40))
	Seat.crate(r, Vector3(5.1, 0, -6.5), Vector3(0.8, 0.65, 0.8), -10, Color(0.56, 0.50, 0.42), true)
	F.ammo_box(r, Vector3(5.1, 0.67, -6.5), 40)
	Seat.barrel(r, Vector3(6.1, 0, -5.9), 0.9, 0.32, Color(0.5, 0.42, 0.36))
	for i in 3:
		r.gun(LONG[i + 1], Vector3(6.1 + cos(i * 2.1) * 0.13, 0.92, -5.9 + sin(i * 2.1) * 0.13), i * 110, 70, 0)
	F.dummy(r, Vector3(-7.9, 0, -3.4), 120, "stand", Color(0.24, 0.27, 0.20), true)
	r.tint(0.16, 0.17, 0.14)
	r.push(Vector3(-7.9, 0, -3.4), 120)
	r.soft(Vector3(0, 1.22, -0.15), Vector3(0.34, 0.42, 0.06), 0.02, "cloth")
	r.soft(Vector3(0, 1.22, 0.15), Vector3(0.34, 0.42, 0.06), 0.02, "cloth")
	r.plain()
	r.pop()
	r.put_sign("Model", {"text": "GARY JR.\nvest sold separately\nso was Gary Jr.", "style": "paper", "size": 7, "visible_m": 14.0}, Vector3(-7.75, 1.05, -3.22), 60)
	Seat.barrel(r, Vector3(-8.2, 0, -10.6), 0.9, 0.32, Color(0.5, 0.42, 0.36))
	r.put_sign("Pay", {"text": "NO CREDIT  -  NO RETURNS  -  NO WITNESSES", "style": "stencil", "size": 15, "color": [0.12, 0.12, 0.11]}, Vector3(8.80, 2.3, -8.8), -90)
	r.art(Vector3(8.80, 1.55, -9.4), Vector3.LEFT, 0.55, 17, 2)
	for m: Array in [[0.4, -4.4, 1.8, 14, 30.0], [-5.8, -9.4, 1.4, 13, 100.0], [2.0, -8.6, 1.4, 14, 90.0]]:
		r.mark(Vector3(m[0], 0.006, m[1]), Vector3.UP, m[2], m[2], m[3], m[4])
	F.mess(r, Vector3(0.6, 0, -5.0), 2.2, 10)


static func _range(r: BarMesh) -> void:
	# firing line at x 4: two benches with a way through between them
	for q: Array in [[1.0, 3.9], [5.3, 7.3]]:
		var zc := (float(q[0]) + float(q[1])) * 0.5
		var L := float(q[1]) - float(q[0])
		r.tint(0.40, 0.46, 0.24)
		r.soft(Vector3(3.9, 0.48, zc), Vector3(0.40, 0.96, L), 0.015, "paint")
		r.tint(0.30, 0.27, 0.25)
		r.soft(Vector3(3.95, 0.99, zc), Vector3(0.62, 0.06, L + 0.08), 0.015, "top")
		r.plain()
		r.solid(Vector3(3.92, 0.5, zc), Vector3(0.55, 1.0, L))
	for z: float in [1.0, 2.45, 3.9, 5.3, 7.3]:  # dividers
		r.tint(0.50, 0.42, 0.33)
		r.soft(Vector3(3.95, 1.52, z), Vector3(0.80, 1.0, 0.05), 0.01, "barnwood")
		r.soft(Vector3(4.33, 1.0, z), Vector3(0.07, 2.0, 0.07), 0.01, "barnwood")
	r.plain()
	r.gun("rifle_hunting", Vector3(3.95, 1.05, 1.8), 90, 0, 90)
	r.gun("smg_9mm", Vector3(3.95, 1.05, 3.2), 90, 0, 90)
	F.ammo_pint(r, Vector3(4.1, 1.02, 2.1))
	F.ammo_box(r, Vector3(3.95, 1.02, 6.7), 12)
	r.prop("pp_first_aid", Vector3(3.95, 1.02, 5.8), 90)
	for i in 3:
		r.put_sign("Lane%d" % i, {"text": str(i + 1), "style": "stencil", "size": 40, "color": [0.88, 0.84, 0.70]}, Vector3(4.0, 2.55, [1.72, 3.18, 6.3][i]), 90)
		_tube_light(r, Vector3(-6.6, 2.72, [1.72, 3.18, 6.3][i]), Vector3(-4.6, 2.72, [1.72, 3.18, 6.3][i]))
	r.pipe(Vector3(4.0, 2.85, 0.9), Vector3(4.0, 2.85, 7.4), 0.03, "iron", 8)
	for i in 3:  # target lines
		var z: float = [1.72, 3.18, 6.3][i]
		r.pipe(Vector3(3.9, 2.62, z), Vector3(-7.4, 2.62, z), 0.004, "iron", 4)
		var x: float = [-6.8, -3.9, -6.2][i]
		for s: float in [-0.2, 0.2]:
			r.pipe(Vector3(x, 2.62, z + s), Vector3(x, 2.05, z + s), 0.004, "iron", 3)
		r.art(Vector3(x, 1.52, z), Vector3.RIGHT, 0.72, 15 if i != 1 else 8, [2, -3, 1][i])
		r.tint(0.6, 0.54, 0.42)
		r.quad(Vector3(x, 0.98, z - 0.36), Vector3(x, 0.98, z + 0.36), Vector3(x, 2.06, z + 0.36), Vector3(x, 2.06, z - 0.36), "paint")
		r.quad(Vector3(x, 0.98, z + 0.36), Vector3(x, 0.98, z - 0.36), Vector3(x, 2.06, z - 0.36), Vector3(x, 2.06, z + 0.36), "paint")
		r.plain()
	# backstop: sleepers, tyres, a shot-up fridge, dummies that had worse days
	for i in 7:
		r.vary(Color(0.42, 0.34, 0.28), 0.14)
		r.soft(Vector3(-8.55, 0.14 + i * 0.27, 4.15), Vector3(0.26, 0.26, 7.6), 0.03, "barnwood")
	r.plain()
	r.solid(Vector3(-8.55, 1.0, 4.15), Vector3(0.3, 2.0, 7.6))
	for q: Array in [[-7.9, 1.2, 3], [-7.95, 5.0, 2], [-7.9, 7.3, 4]]:
		for j in int(q[2]):
			r.turned(Vector3(float(q[0]) + r.rng.randf_range(-0.04, 0.04), j * 0.21, q[1]), [[0.20, 0.02], [0.30, 0.0], [0.335, 0.05], [0.335, 0.15], [0.30, 0.20], [0.20, 0.18], [0.20, 0.02]], "rubber", 18)
		r.solid_round(Vector3(q[0], 0, q[1]), 0.33, 0.21 * float(q[2]))
	F.dummy(r, Vector3(-7.6, 0, 2.4), -80, "stand", Color(0.40, 0.15, 0.11), false)
	F.dummy(r, Vector3(-5.0, 0, 5.2), -100, "stand", Color(0.22, 0.27, 0.33), true)
	r.put_sign("Ex", {"text": "LANDLORD", "style": "paper", "size": 8, "visible_m": 16.0}, Vector3(-4.79, 1.32, 5.2), 80, 0, 5)
	for z: float in [1.4, 3.0, 4.4, 5.8, 6.9]:
		r.mark(Vector3(-8.41, r.rng.randf_range(0.9, 1.6), z), Vector3.RIGHT, 1.1, 1.1, 4, z * 80)
	for i in 5:  # bottles on a plank
		if i != 3:
			Small.bottle(r, Vector3(-2.2, 0.97, 6.0 + i * 0.16), F.GLASS[i % 4])
	r.tint(0.5, 0.42, 0.34)
	r.soft(Vector3(-2.2, 0.95, 6.35), Vector3(0.22, 0.035, 1.1), 0.008, "barnwood")
	for z: float in [5.95, 6.75]:
		r.pipe(Vector3(-2.2, 0, z), Vector3(-2.2, 0.94, z), 0.03, "barnwood", 6)
	r.plain()
	for i in 26:  # spent brass behind the line
		var q := Vector3(r.rng.randf_range(4.4, 6.6), 0.008, r.rng.randf_range(0.8, 7.4))
		var an := r.rng.randf() * TAU
		r.pipe(q, q + Vector3(cos(an), 0, sin(an)) * 0.05, 0.008, "brass", 6, true)
	F.neon_text(r, "RANGE HOT", "bebas", 0.42, Vector3(8.78, 2.25, 4.6), -90, Color(1.0, 0.12, 0.06), 1.0, 0.4)
	r.put_sign("Hot", {"text": "it is always hot", "style": "spray", "size": 13, "color": [0.12, 0.11, 0.10]}, Vector3(8.80, 1.72, 4.6), -90, 0, 3)
	Seat.sofa(r, Vector3(7.95, 0, 6.4), 90, 1.8, JET * 1.6)
	Seat.crate(r, Vector3(8.2, 0, 1.2), Vector3(0.8, 0.7, 0.8), 8, Color(0.60, 0.52, 0.44), true)
	F.ammo_box(r, Vector3(8.2, 0.72, 1.2), 70)
	# the bunks, out of the line of fire on most days
	for q: Array in [[-8.1, 10.2, Color(0.34, 0.12, 0.10)], [-6.4, 10.2, Color(0.26, 0.32, 0.20)]]:
		Seat.bunk(r, Vector3(q[0], 0, q[1]), 0, q[2], 2 if float(q[0]) < -8 else 1)
	Camp.drum(r, Vector3(-1.6, 0, 9.6))
	r.tube(PackedVector3Array([Vector3(-1.6, 1.9, 9.6), Vector3(-1.6, 3.0, 9.6)]), 0.11, "tin", 12)
	r.turned(Vector3(-1.6, 1.55, 9.6), [[0.5, 0.0], [0.12, 0.36]], "tin", 18)
	r.turned(Vector3(-1.6, 1.55, 9.6), [[0.49, 0.0], [0.11, 0.36]], "iron", 18, true)
	Seat.chair(r, Vector3(-2.7, 0, 9.9), 100, "metal", Color(0.75, 0.22, 0.16))
	Seat.chair(r, Vector3(-1.4, 0, 10.9), 10, "metal", Color(0.75, 0.22, 0.16))
	Seat.crate(r, Vector3(-3.6, 0, 11.2), Vector3(0.8, 0.6, 0.6), 4, Color(0.6, 0.5, 0.4), true, true)
	r.put_sign("Bunks", {"text": "DUCK ON THE WAY TO BED", "style": "spray", "size": 16}, Vector3(-6.6, 2.1, 11.80), 180)
	for m: Array in [[-3.4, 3.6, 2.2, 14, 30.0], [6.0, 8.4, 1.4, 13, 270.0], [-4.4, 8.6, 1.6, 14, 10.0], [-5.6, 3.4, 1.2, 2, 80.0]]:
		r.mark(Vector3(m[0], 0.006, m[1]), Vector3.UP, m[2], m[2], m[3], m[4])
	F.mess(r, Vector3(-0.5, 0, 4.0), 2.6, 12)
