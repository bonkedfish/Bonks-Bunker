# CasinoEntrance - D-216 what you meet first: the weapons check (counter, lockers, hung tags), the golf cart to win on its turntable, the house rules,
# tonight's biggest winner, posters between the pilasters, the broken corner by the restrooms with its bucket, the Wheel of Misfortune at the far end.
# Own nodes that casino_room.gd turns: Turntable, Wheel. Depends on: CasinoRoomMesh, SignMaker.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Casino := preload("res://tools/landmarks/casino.gd")


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream) -> void:
	var fy := float(d.floor_y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_weapons_check(r, k, d, props, fy, rng)
	_promo(r, k, d, fy)
	_wheel(r, k, d, fy)
	_walls(r, k, fy)
	_broken_corner(r, k, fy)
	Small.floor_bits(r, 0.0, fy, -17.5, 1.6, 5, rng)
	Small.floor_bits(r, 0.0, fy, 16.6, 2.2, 14, rng)
	Small.floor_bits(r, -5.6, fy, 9.4, 0.9, 5, rng)
	Small.floor_bits(r, 5.6, fy, 9.4, 0.9, 5, rng)
	Small.floor_bits(r, 0.0, fy, 3.7, 1.2, 6, rng)
	# Horse planters of dried grass either side of the way in.
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * 3.4, fy, -19.2)
		r.lathe(p, PackedVector2Array([Vector2(0.22, 0), Vector2(0.30, 0.10), Vector2(0.34, 0.52), Vector2(0.38, 0.56), Vector2(0.30, 0.56), Vector2(0.001, 0.50)]), 16, "brass")
		for i in 40:
			var a := rng.randf() * TAU
			var q := p + Vector3(sin(a), 0, cos(a)) * rng.randf() * 0.22 + Vector3.UP * 0.5
			var h := rng.randf_range(0.6, 1.2)
			var t := q + Vector3(sin(a) * h * 0.3, h, cos(a) * h * 0.3)
			var sd := Vector3(cos(a), 0, -sin(a)) * 0.010
			r.col = Color(1.0, 0.85, 0.6)
			r.quad(q - sd, q + sd, t + sd * 0.4, t - sd * 0.4, "grass")
		r.col = Color.WHITE
		k.cylinder(p, 0.36, 0.9, "", 8, true)


static func _weapons_check(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream, fy: float, rng: RandomNumberGenerator) -> void:
	var w: Dictionary = d.weapons_check
	var x0 := float(w.x0)
	var x1 := float(w.x1)
	var z := float(w.z)
	r.box(Vector3(x0, fy, z - 0.28), Vector3(x1, fy + 1.0, z + 0.28), "walnut")
	r.box(Vector3(x0 - 0.05, fy + 1.0, z - 0.34), Vector3(x1 + 0.05, fy + 1.06, z + 0.36), "bar_top")
	var n := 6
	for i in n:
		var a := lerpf(x0, x1, float(i) / n) + 0.09
		var b := lerpf(x0, x1, float(i + 1) / n) - 0.09
		r.quad(Vector3(a, fy + 0.16, z + 0.29), Vector3(b, fy + 0.16, z + 0.29), Vector3(b, fy + 0.88, z + 0.29), Vector3(a, fy + 0.88, z + 0.29), "tufted")
	r.box(Vector3(x0, fy + 0.94, z + 0.28), Vector3(x1, fy + 0.965, z + 0.31), "brass")
	k.block(Vector3(x0, fy, z - 0.3), Vector3(x1, fy + 1.06, z + 0.34), "")
	# A rack of what people handed in: pigeonholes with tags, long things leaning.
	var bz := -19.72
	r.box(Vector3(x0 + 0.1, fy + 0.7, bz), Vector3(x1 - 0.1, fy + 2.75, bz + 0.03), "dark")
	for i in 9:
		var x := lerpf(x0 + 0.1, x1 - 0.1, i / 8.0)
		r.box(Vector3(x - 0.025, fy + 0.7, bz), Vector3(x + 0.025, fy + 2.75, bz + 0.34), "walnut")
	for j in 5:
		var y := fy + 0.7 + j * 0.51
		r.box(Vector3(x0 + 0.1, y - 0.02, bz), Vector3(x1 - 0.1, y + 0.02, bz + 0.34), "walnut")
	for i in 8:
		for j in 4:
			var c := Vector3(lerpf(x0 + 0.1, x1 - 0.1, (i + 0.5) / 8.0), fy + 0.72 + j * 0.51, bz + 0.18)
			var u := rng.randf()
			if u < 0.30:     # a rifle across the hole
				r.col = Color(0.20, 0.11, 0.05)
				r.tbox(c + Vector3(0.18, 0.08, 0), Vector3(0.28, 0.09, 0.04), "paint", 0, 0, -0.10)
				r.col = Color(0.35, 0.35, 0.38)
				r.tube(PackedVector3Array([c + Vector3(0.05, 0.10, 0), c + Vector3(-0.36, 0.12, 0)]), 0.012, "steel", 6)
				r.tbox(c + Vector3(0.02, 0.095, 0), Vector3(0.20, 0.05, 0.035), "steel")
			elif u < 0.55:   # a pistol
				r.col = Color(0.30, 0.30, 0.33)
				r.tbox(c + Vector3(-0.03, 0.11, 0), Vector3(0.18, 0.035, 0.03), "steel", 0.2)
				r.col = Color(0.10, 0.06, 0.04)
				r.tbox(c + Vector3(0.045, 0.06, 0), Vector3(0.04, 0.10, 0.028), "paint", 0.2, 0, -0.2)
			elif u < 0.72:   # a coat rolled up, a hat
				r.col = [Color(0.16, 0.20, 0.10), Color(0.25, 0.12, 0.06), Color(0.10, 0.12, 0.20)][i % 3]
				r.tbox(c + Vector3(0, 0.09, 0), Vector3(0.36, 0.16, 0.24), "cloth", 0.1, 0.1)
			elif u < 0.80:
				r.col = Color(0.42, 0.30, 0.16)
				r.lathe(c, PackedVector2Array([Vector2(0.18, 0.0), Vector2(0.17, 0.015), Vector2(0.09, 0.02), Vector2(0.075, 0.12), Vector2(0.001, 0.11)]), 12, "cloth")
			if u < 0.80:     # the number tag
				r.col = Color(0.9, 0.86, 0.72)
				r.tbox(Vector3(c.x + 0.05, c.y - 0.015, bz + 0.352), Vector3(0.07, 0.05, 0.004), "paint", 0, 0, 0.1)
			r.col = Color.WHITE
	r.bulbs(r.line(Vector3(x0 + 0.1, fy + 2.80, bz + 0.36), Vector3(x1 - 0.1, fy + 2.80, bz + 0.36), 0.2), 0.026, 0.0)
	r.box(Vector3(x0, fy + 2.75, bz), Vector3(x1, fy + 3.45, bz + 0.34), "walnut")
	Shell.halo(r, Vector3((x0 + x1) * 0.5, fy + 3.12, bz + 0.36), Vector3(1, 0, 0), 7.5, 2.0, Color(1.0, 0.16, 0.02, 0.30))
	r.col = Color(1.0, 0.45, 0.12)
	r.letters("CHECK YOUR IRON", "rye", 0.46, 0.05, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, fy + 3.12, bz + 0.38)), "neon", "black")
	r.col = Color.WHITE
	SignMaker.make(k.root, {"text": "GUNS, KNIVES, BATS, AXES.\nKNITTING NEEDLES IF YOU'RE DOT.", "pos": [(x0 + x1) * 0.5 + 1.0, fy + 0.52, z + 0.31], "yaw_deg": 0.0, "size": 12, "style": "scrawl_plank", "mount": "free", "visible_m": 18.0}, "Sign_Check")
	Casino.prop(props, "pp_red_locker", Vector3(-14.1, fy, -19.0), 0.0)
	Casino.prop(props, "pp_locker", Vector3(-13.3, fy, -19.3), 0.0)
	Small.jar(r, Vector3(x0 + 0.5, fy + 1.06, z), rng, 0.3)
	Small.glass(r, Vector3(x1 - 0.6, fy + 1.06, z - 0.1), 1, 0.4)
	r.lathe(Vector3(x1 - 1.1, fy + 1.06, z + 0.1), PackedVector2Array([Vector2(0.055, 0), Vector2(0.055, 0.012), Vector2(0.04, 0.03), Vector2(0.015, 0.05), Vector2(0.012, 0.065), Vector2(0.001, 0.07)]), 12, "brass")  # a bell


static func _promo(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, fy: float) -> void:
	var at := Vector3(d.promo.at[0], fy, d.promo.at[1])
	var R := float(d.promo.r)
	r.lathe(at, PackedVector2Array([Vector2(R, 0), Vector2(R, 0.26), Vector2(R + 0.05, 0.28), Vector2(R + 0.05, 0.34), Vector2(R - 0.08, 0.36)]), 40, "gold_leaf")
	r.bulbs(r.circle(at + Vector3.UP * 0.15, R + 0.02, 44), 0.034, 1.0)
	k.cylinder(at, R + 0.04, 0.36, "", 20, true)
	k.cylinder(at + Vector3.UP * 0.36, 1.25, 1.8, "", 12, true)
	var n := Node3D.new()
	n.name = "Turntable"
	n.position = at + Vector3.UP * 0.35
	k.root.add_child(n)
	var f := CasinoRoomMesh.new()
	f.lathe(Vector3.ZERO, PackedVector2Array([Vector2(R - 0.07, 0.0), Vector2(R - 0.07, 0.02), Vector2(0.001, 0.02)]), 40, "path")
	# a bow the size of a dog on the roof
	f.col = Color(1.6, 0.2, 0.2)
	for s: float in [-1.0, 1.0]:
		f.ring(Vector3(s * 0.20, 1.92, 0), 0.17, 0.05, "velvet", 14, Basis.from_euler(Vector3(PI * 0.5, 0, s * 0.4)), 6)
	f.finish(n, k._mats, {})
	var m: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models["pp_golf_cart"]
	var cart := (load(str(m.path)) as PackedScene).instantiate() as Node3D
	cart.name = "Cart"
	var b := Basis().scaled(Vector3.ONE * float(m.base))
	cart.transform = Transform3D(b, Vector3(0, 0.02, 0) - Vector3(m.centre[0], m.centre[1], m.centre[2])) * cart.transform
	n.add_child(cart)
	var pts := []
	for i in 9:   # the rope ring, open toward nobody
		var a := TAU * i / 9.0 + 0.2
		pts.append(Vector2(at.x + sin(a) * (R + 0.45), at.z + cos(a) * (R + 0.45)))
	pts.append(pts[0])
	Small.ropes(r, null, pts, fy, 0.05, false)
	k.cylinder(at, R + 0.42, 1.0, "", 16, true)
	var sx := at + Vector3(2.35, 0, -1.55)
	r.tube(PackedVector3Array([sx, sx + Vector3.UP * 1.2]), 0.02, "brass", 6)
	SignMaker.make(k.root, {"text": "WIN THIS\nLUXURY VEHICLE\n0 to 12 mph. Eventually.", "pos": [sx.x, fy + 1.5, sx.z], "yaw_deg": 225.0, "size": 12, "style": "storefront_retro", "mount": "free", "visible_m": 30.0}, "Sign_Promo")


static func _wheel(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, fy: float) -> void:
	var at := Vector3(d.wheel.at[0], fy + 2.02, d.wheel.at[1])
	r.lathe(Vector3(at.x, fy, at.z), PackedVector2Array([Vector2(0.75, 0), Vector2(0.72, 0.10), Vector2(0.20, 0.28), Vector2(0.15, 0.5)]), 20, "walnut")
	r.box(Vector3(-0.14, fy + 0.3, at.z + 0.10), Vector3(0.14, at.y + 0.1, at.z + 0.24), "walnut")
	r.tube(PackedVector3Array([at + Vector3(0, 0, 0.2), at + Vector3(0, 0, -0.1)]), 0.09, "brass", 10)
	k.cylinder(Vector3(at.x, fy, at.z), 0.76, 0.26, "", 12, true)
	k.block(Vector3(-0.9, fy, at.z - 0.3), Vector3(0.9, 3.6, at.z + 0.4), "")
	var n := Node3D.new()
	n.name = "Wheel"
	n.position = at
	k.root.add_child(n)
	var f := CasinoRoomMesh.new()
	var R := 1.45
	var st := f.st("wheel")
	for i in 40:   # the face, seen from -z
		var a0 := TAU * i / 40.0
		var a1 := TAU * (i + 1) / 40.0
		for p: Vector2 in [Vector2.ZERO, Vector2(sin(a0), cos(a0)), Vector2(sin(a1), cos(a1))]:
			f.vert(st, Vector3(-p.x * R, p.y * R, 0), Vector3(0, 0, -1), Vector2(0.5 + p.x * 0.5, 0.5 - p.y * 0.5))
	var up := Basis(Vector3.RIGHT, PI * 0.5)
	f.ring(Vector3.ZERO, R + 0.02, 0.06, "gold_leaf", 40, up, 8)
	f.bulbs(f.circle(Vector3(0, 0, -0.06), R + 0.02, 40, up), 0.030, 1.0)
	for i in 20:
		var a := TAU * i / 20.0
		f.tube(PackedVector3Array([Vector3(sin(a) * (R - 0.05), cos(a) * (R - 0.05), 0), Vector3(sin(a) * (R - 0.05), cos(a) * (R - 0.05), -0.09)]), 0.014, "brass", 6)
	f.ring(Vector3(0, 0, -0.02), 0.20, 0.03, "brass", 20, up)
	f.finish(n, k._mats, {})
	r.tbox(at + Vector3(0, R + 0.12, -0.08), Vector3(0.10, 0.30, 0.03), "tufted", 0, 0.1)
	# The name on an arch over it
	r.box(Vector3(-2.6, fy + 3.10 + 0.52, at.z + 0.3), Vector3(2.6, fy + 3.78, at.z + 0.42), "gold_leaf")
	for sx: float in [-2.95, 2.75]:
		Shell.halo(r, Vector3(sx, fy + 3.0, at.z + 0.46), Vector3(-1, 0, 0), 4.0, 1.6, Color(1.0, 0.2, 0.03, 0.30))
	r.col = Color(1.0, 0.50, 0.14)
	r.letters("WHEEL OF", "rye", 0.40, 0.05, Transform3D(Basis(Vector3.UP, PI), Vector3(2.75, fy + 3.0, at.z + 0.5)), "neon", "brass")
	r.letters("MISFORTUNE", "rye", 0.40, 0.05, Transform3D(Basis(Vector3.UP, PI), Vector3(-2.95, fy + 3.0, at.z + 0.5)), "neon", "brass")
	r.col = Color.WHITE
	SignMaker.make(k.root, {"text": "CLOSED\nOUR DEALER GOT LUCKY", "pos": [1.55, fy + 0.95, at.z - 0.35], "yaw_deg": 180.0, "size": 11, "style": "scrawl_plank", "mount": "free", "visible_m": 20.0}, "Sign_Wheel")
	r.tube(PackedVector3Array([Vector3(1.55, fy, at.z - 0.33), Vector3(1.55, fy + 0.85, at.z - 0.33)]), 0.02, "walnut", 5)


static func _walls(r: CasinoRoomMesh, k: LandmarkKit, fy: float) -> void:
	# Posters: west wall and the front wall
	var y := fy + 2.35
	for p: Array in [[-14.74, -10.0, 1], [-14.74, -2.4, 0], [-14.74, 2.5, 2]]:
		Small.framed(r, Vector3(p[0], y, p[1]), Vector3.RIGHT, 0.80, 1.18, "posters", Rect2(0.25 * int(p[2]), 0, 0.25, 1))
	Small.framed(r, Vector3(4.95, y, -19.74), Vector3.BACK, 0.86, 1.28, "posters", Rect2(0.75, 0, 0.25, 1))
	Small.framed(r, Vector3(10.0, y, -19.74), Vector3.BACK, 0.80, 1.18, "posters", Rect2(0.25, 0, 0.25, 1))
	SignMaker.make(k.root, {"text": "DAYS SINCE LAST BITE\n4", "pos": [2.35, fy + 2.2, -19.72], "yaw_deg": 0.0, "size": 14, "style": "warning", "mount": "free", "visible_m": 25.0}, "Sign_Days")
	SignMaker.make(k.root, {"text": "BIGGEST WIN THIS WEEK\nDarla, 140 chips + a goat\nBIGGEST LOSS\nEarl (we have his truck)", "pos": [-3.15, fy + 2.1, -19.72], "yaw_deg": 0.0, "size": 11, "style": "chalk", "mount": "free", "visible_m": 25.0}, "Sign_Winner")
	SignMaker.make(k.root, {"text": "PLEASE REPORT\nTHE UNDEAD TO\nA SERVER", "pos": [7.3, fy + 1.9, 8.2], "yaw_deg": -90.0, "size": 1, "style": "paper", "mount": "free", "visible_m": 1.0}, "Sign_None").free()


# The corner by the restrooms: dark, a tube that won't stay on, a leak, a bucket, a wet-floor sign.
static func _broken_corner(r: CasinoRoomMesh, k: LandmarkKit, fy: float) -> void:
	for i in 2:
		var x := 4.35 + i * 1.55
		r.box(Vector3(x - 0.55, fy, 19.62), Vector3(x + 0.55, fy + 2.25, 19.80), "walnut")
		r.box(Vector3(x - 0.45, fy + 0.02, 19.58), Vector3(x + 0.45, fy + 2.12, 19.64), "walnut")
		r.box(Vector3(x - 0.36, fy + 0.95, 19.565), Vector3(x + 0.36, fy + 1.95, 19.585), "tufted")
		r.box(Vector3(x - 0.36, fy + 0.12, 19.565), Vector3(x + 0.36, fy + 0.40, 19.585), "brass")
		r.lathe(Vector3(x + 0.36, fy + 1.0, 19.54), PackedVector2Array([Vector2(0.02, 0), Vector2(0.03, 0.03), Vector2(0.001, 0.06)]), 8, "brass")
		SignMaker.make(k.root, {"text": ["LOPERS", "LOPETTES"][i], "pos": [x, fy + 1.72, 19.55], "yaw_deg": 180.0, "size": 11, "style": "western", "mount": "free", "visible_m": 18.0}, "Sign_Rest_%d" % i)
	r.col = Color(0.55, 0.85, 1.0)
	r.uv2 = Vector2(2, 0)
	r.letters("RESTROOMS", "bebas", 0.30, 0.04, Transform3D(Basis(Vector3.UP, PI), Vector3(5.1, fy + 2.62, 19.70)), "neon", "black")
	r.col = Color.WHITE
	r.uv2 = Vector2.ZERO
	var b := Vector3(3.2, fy, 18.6)
	r.col = Color(0.42, 0.44, 0.46)
	r.lathe(b, PackedVector2Array([Vector2(0.11, 0), Vector2(0.15, 0.27), Vector2(0.14, 0.27), Vector2(0.10, 0.02)]), 14, "steel")
	r.col = Color(0.10, 0.10, 0.09)
	r.lathe(b, PackedVector2Array([Vector2(0.13, 0.19), Vector2(0.001, 0.19)]), 14, "glass")
	r.col = Color(0.9, 0.72, 0.08)
	for s: float in [-1.0, 1.0]:
		r.tbox(b + Vector3(0.62, 0.31, s * 0.10), Vector3(0.30, 0.62, 0.015), "paint", 0, s * 0.18)
	r.col = Color.WHITE
	# the hole in the ceiling it comes from, wires hanging out
	r.flat(b.x - 0.5, b.z - 0.45, b.x + 0.45, b.z + 0.5, 5.4 - 0.006, "hole", true)
	for i in 4:
		var x := b.x - 0.3 + i * 0.17
		r.tube(r.swag(Vector3(x, 5.4, b.z - 0.2), Vector3(x + 0.12, 5.4 - 0.4 - 0.2 * (i % 2), b.z + 0.1), 0.2, 6), 0.008, "black", 4)
