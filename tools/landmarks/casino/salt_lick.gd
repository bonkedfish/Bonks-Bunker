# CasinoSaltLick - D-216 the high-roller room "The Salt Lick": a low tufted wall with a brass-and-glass screen, a curtained doorway under neon, a real
# block of salt lit from inside on a plinth, trophies and gilt pictures, sofas, a chandelier. Quieter than the hall. Depends on: CasinoRoomMesh.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Casino := preload("res://tools/landmarks/casino.gd")


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream) -> void:
	var fy := float(d.floor_y)
	var x := float(d.salt_lick.x)
	var z := float(d.salt_lick.z)
	var da := float(d.salt_lick.door[0])
	var db := float(d.salt_lick.door[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	_screen(r, k, Vector3(14.8, fy, z), Vector3(x, fy, z))
	_screen(r, k, Vector3(x, fy, z), Vector3(x, fy, da))
	_screen(r, k, Vector3(x, fy, db), Vector3(x, fy, 19.8))
	# Door posts, header, curtains tied back, the name.
	for zz: float in [da, db, z]:
		r.lathe(Vector3(x, fy, zz), PackedVector2Array([Vector2(0.21, 0), Vector2(0.21, 0.14), Vector2(0.15, 0.2), Vector2(0.14, 2.55), Vector2(0.21, 2.68), Vector2(0.21, 2.76)]), 14, "gold_leaf")
		k.cylinder(Vector3(x, fy, zz), 0.18, 2.7, "", 10, true)
	r.box(Vector3(x - 0.16, fy + 2.72, z), Vector3(x + 0.16, fy + 2.96, 19.8), "walnut")
	r.box(Vector3(x, fy + 2.72, z - 0.16), Vector3(14.8, fy + 2.96, z + 0.16), "walnut")
	r.box(Vector3(x - 0.19, fy + 2.94, z - 0.19), Vector3(x + 0.19, fy + 3.0, 19.8), "brass")
	r.box(Vector3(x, fy + 2.94, z - 0.19), Vector3(14.8, fy + 3.0, z + 0.19), "brass")
	r.bulbs(r.line(Vector3(x - 0.18, fy + 2.80, z + 0.3), Vector3(x - 0.18, fy + 2.80, 19.6), 0.22), 0.026, 0.0)
	for side: float in [-1.0, 1.0]:
		_curtain(r, Vector3(x, fy + 2.72, (da if side < 0 else db) - side * 0.12), -side)
	Shell.halo(r, Vector3(x - 0.17, fy + 3.46, (da + db) * 0.5), Vector3(0, 0, 1), 5.4, 2.4, Color(1.0, 0.08, 0.14, 0.32))
	r.col = Color(1.0, 0.36, 0.46)
	r.letters("The Salt Lick", "lobster", 0.60, 0.05, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x - 0.22, fy + 3.50, (da + db) * 0.5)), "neon", "black")
	r.col = Color(1.0, 0.75, 0.30)
	r.letters("HIGH LIMIT", "bebas", 0.24, 0.03, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x - 0.20, fy + 2.86, (da + db) * 0.5)), "neon", "black")
	r.col = Color.WHITE
	Small.ropes(r, k, [Vector2(x - 0.3, da - 0.1), Vector2(x - 1.5, da - 0.3)], fy, 0.1)
	# Another carpet: deep green with a gold line, over the hall's.
	r.col = Color(0.3, 0.55, 0.42)
	r.flat(x + 0.12, z + 0.12, 14.74, 19.74, fy + 0.006, "rug")
	r.col = Color.WHITE
	for e: Array in [[x + 0.5, z + 0.5, 14.35, z + 0.56], [x + 0.5, 19.3, 14.35, 19.36], [x + 0.5, z + 0.5, x + 0.56, 19.36], [14.3, z + 0.5, 14.36, 19.36]]:
		r.flat(e[0], e[1], e[2], e[3], fy + 0.010, "brass")
	# The lick
	var s := Vector3(8.6, fy, 10.9)
	r.lathe(s, PackedVector2Array([Vector2(0.42, 0), Vector2(0.42, 0.08), Vector2(0.33, 0.14), Vector2(0.30, 0.72), Vector2(0.40, 0.80), Vector2(0.40, 0.86), Vector2(0.001, 0.86)]), 20, "walnut")
	r.lathe(s, PackedVector2Array([Vector2(0.405, 0.80), Vector2(0.405, 0.85)]), 20, "brass")
	var keep := r.frame
	for i in 5:   # an uneven block, licked hollow
		r.frame = Transform3D(Basis(Vector3.UP, 0.25 + i * 0.13), s + Vector3(0.01 * i, 0.86 + i * 0.075, 0.012 * (i % 2)))
		var w := 0.20 - 0.012 * absf(i - 1.0)
		r.box(Vector3(-w, 0, -w * 0.85), Vector3(w, 0.078, w * 0.85), "salt")
	r.frame = keep
	k.cylinder(s, 0.42, 1.3, "", 10, true)
	SignMaker.make(k.root, {"text": "THE ORIGINAL LICK, 1961\nPLEASE DO NOT", "pos": [8.6 - 0.02, fy + 0.45, 10.55], "yaw_deg": 180.0, "size": 8, "style": "plaque_small", "mount": "free", "visible_m": 12.0}, "Sign_Lick")
	Shell.glow_quad(r, s + Vector3(0, 1.1, 0.0), 1.6, 1.5, Color(1.0, 0.35, 0.2, 0.16))
	# Trophies and pictures on the walls (outer walls: x = 14.8 facing -x, z = 19.8 facing -z)
	for t: Array in [["lion_head", 12.0], ["bull_head", 14.6], ["lion_head", 17.2]]:
		Casino.prop(props, t[0], Vector3(14.62, fy + 2.55, t[1]), -PI * 0.5, 1.5)
		r.lathe(Vector3(14.70, fy + 2.88, t[1]), PackedVector2Array([Vector2(0.001, -0.42), Vector2(0.32, 0.0), Vector2(0.24, 0.42)]), 4, "walnut", -PI * 0.5 - 0.6, -PI * 0.5 + 0.6)
	for i in 3:
		Small.framed(r, Vector3([8.9, 11.0, 13.1][i], fy + 2.35, 19.70), Vector3(0, 0, -1), 0.72, 1.06, "posters", Rect2(0.25 * i, 0, 0.25, 1))
	Casino.prop(props, "sofa_03", Vector3(11.0, fy, 19.05), PI, 1.0, 26.0)
	Casino.prop(props, "ArmChair_01", Vector3(13.7, fy, 18.2), deg_to_rad(215.0), 1.0, 26.0)
	Casino.prop(props, "ArmChair_01", Vector3(8.3, fy, 18.2), deg_to_rad(145.0), 1.0, 26.0)
	Casino.prop(props, "CoffeeTable_01", Vector3(11.0, fy, 17.95), 0.0, 0.8, 26.0)
	k.block(Vector3(9.7, fy, 18.6), Vector3(12.3, fy + 0.7, 19.6), "")
	k.block(Vector3(10.35, fy, 17.6), Vector3(11.65, fy + 0.42, 18.3), "")
	Casino.prop(props, "Chandelier_03", Vector3(8.7, 5.4 - 1.35, 17.4), 0.0, 1.3, 26.0)
	Casino.prop(props, "marble_bust_01", Vector3(14.25, fy + 0.95, 10.4), -PI * 0.5 - 0.3)
	r.lathe(Vector3(14.25, fy, 10.4), PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.08), Vector2(0.16, 0.14), Vector2(0.16, 0.86), Vector2(0.22, 0.92), Vector2(0.22, 0.95), Vector2(0.001, 0.95)]), 12, "walnut")
	var ty := fy + 0.42
	Small.ashtray(r, Vector3(10.8, ty, 17.9), rng)
	Small.glass(r, Vector3(11.25, ty, 18.0), 0, 0.6)
	Small.glass(r, Vector3(10.55, ty, 18.05), 0, 0.2)
	Small.bottle(r, Vector3(11.05, ty, 18.12), Color(0.62, 0.26, 0.05), 0.30, 0.042)
	Small.coat(r, Vector3(9.95, fy + 0.86, 18.95), PI, Color(0.32, 0.20, 0.10))


# A half wall with a screen of brass diamonds and smoked glass from a to b.
static func _screen(r: CasinoRoomMesh, k: LandmarkKit, a: Vector3, b: Vector3) -> void:
	var dv := b - a
	var L := dv.length()
	var u := dv / L
	r.frame = Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), a)
	r.box(Vector3(0, 0, -0.10), Vector3(L, 1.02, 0.10), "walnut")
	r.box(Vector3(0, 1.02, -0.14), Vector3(L, 1.08, 0.14), "brass")
	var n := maxi(1, roundi(L / 1.1))
	for i in n:
		var p := L * i / n + 0.1
		var q := L * (i + 1) / n - 0.1
		r.quad(Vector3(p, 0.16, 0.105), Vector3(q, 0.16, 0.105), Vector3(q, 0.90, 0.105), Vector3(p, 0.90, 0.105), "tufted")
		r.quad(Vector3(q, 0.16, -0.105), Vector3(p, 0.16, -0.105), Vector3(p, 0.90, -0.105), Vector3(q, 0.90, -0.105), "tufted")
	r.quad(Vector3(0, 1.08, 0), Vector3(L, 1.08, 0), Vector3(L, 2.72, 0), Vector3(0, 2.72, 0), "glass")
	var step := 0.41
	var m := int(ceil(L / step))
	for i in range(-4, m):   # diamonds
		for s: float in [1.0, -1.0]:
			var x0 := i * step if s > 0 else i * step + 1.64
			var p0 := Vector3(x0, 1.08, 0)
			var p1 := Vector3(x0 + s * 1.64, 2.72, 0)
			var t0 := 0.0
			var t1 := 1.0
			if s > 0:
				t0 = clampf(-x0 / 1.64, 0, 1)
				t1 = clampf((L - x0) / 1.64, 0, 1)
			else:
				t0 = clampf((x0 - L) / 1.64, 0, 1)
				t1 = clampf(x0 / 1.64, 0, 1)
			if t1 - t0 > 0.03:
				r.tube(PackedVector3Array([p0.lerp(p1, t0), p0.lerp(p1, t1)]), 0.009, "brass", 4)
	r.frame = Transform3D.IDENTITY
	k.box((a + b) * 0.5 + Vector3.UP * 1.4, Vector3(0.16, 2.8, L), "", atan2(dv.x, dv.z))


# A velvet curtain gathered to one side of the door; dir = +1 / -1 along z away from the opening.
static func _curtain(r: CasinoRoomMesh, top: Vector3, dir: float) -> void:
	var n := 14
	var rows := 9
	var pts := []
	for j in rows + 1:
		var v := float(j) / rows
		var pinch := 0.30 + 0.70 * pow(absf(v - 0.58) / 0.58, 1.3) if v < 0.58 else 0.30 + 0.35 * (v - 0.58) / 0.42
		var row := []
		for i in n + 1:
			var u := float(i) / n
			row.append(top + Vector3(sin(u * TAU * 3.5) * 0.055, -v * 2.66, dir * (u * 0.72 * pinch) - dir * 0.02))
		pts.append(row)
	for j in rows:
		for i in n:
			var q := [pts[j + 1][i], pts[j + 1][i + 1], pts[j][i + 1], pts[j][i]]
			r.quad(q[0], q[1], q[2], q[3], "velvet")
			r.quad(q[1], q[0], q[3], q[2], "velvet")
	r.ring(top + Vector3(0, -2.66 * 0.58, dir * 0.10), 0.10, 0.016, "gold_leaf", 12)
