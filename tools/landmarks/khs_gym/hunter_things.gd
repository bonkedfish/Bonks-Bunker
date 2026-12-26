# KhsGym Hunter's things (D-218). North end: his corner - a rug, a cot made like in the army, a teacher's desk with the register, a line of
# clean ironed shirts, a drum with a shower over it, the ball cage turned into three cells. South end: detention - twenty-five desks in
# ranks before a lectern, on twenty-two of them what their owner had to hand in, on three a RESERVED card. Tool only.
# Depends on: LandmarkKit, SignMaker, khs_gym.gd (k_tube), prop catalogue models through PropStream.
extends RefCounted


static func build(k: LandmarkKit, g: Dictionary, rng: RandomNumberGenerator) -> void:
	_corner(k, g)
	_cells(k, g)
	_detention(k, g, rng)
	_litter(k, g, rng)
	_props(k, g)


# A box standing at `at` (its foot), turned by yaw.
static func _box(k: LandmarkKit, at: Vector3, yaw: float, off: Vector3, size: Vector3, mat: String, tilt := Vector3.ZERO) -> void:
	k.box_xf(Transform3D(Basis(Vector3.UP, yaw), at) * Transform3D(Basis.from_euler(tilt), off), size, mat, false)


static func _solid(k: LandmarkKit, at: Vector3, yaw: float, size: Vector3) -> void:
	k.box_xf(Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * size.y * 0.5), size, "", true)


static func _corner(k: LandmarkKit, g: Dictionary) -> void:
	var y := float(g.floor_y) + 0.012
	k.box(Vector3(-84.6, y + 0.012, 44.5), Vector3(8.4, 0.024, 5.2), "gym_carpet", 0.0, false)
	k.box(Vector3(-84.6, y + 0.026, 44.5), Vector3(7.7, 0.006, 4.5), "gym_cloth", 0.0, false)
	# the cot, blanket tight enough to bounce a cap on
	var c := Vector3(-89.4, y, 43.6)
	_solid(k, c, 0.0, Vector3(1.0, 0.6, 2.1))
	for x: float in [-0.45, 0.45]:
		KhsGym.k_tube(k, c + Vector3(x, 0.36, -1.02), c + Vector3(x, 0.36, 1.02), 0.022, "gym_galv")
		for z: float in [-0.95, 0.95]:
			KhsGym.k_tube(k, c + Vector3(x, 0, z), c + Vector3(x, 0.8 if z < 0.0 else 0.55, z), 0.02, "gym_galv")
	KhsGym.k_tube(k, c + Vector3(-0.45, 0.8, -0.95), c + Vector3(0.45, 0.8, -0.95), 0.02, "gym_galv")
	_box(k, c, 0.0, Vector3(0, 0.45, 0), Vector3(0.88, 0.16, 1.96), "gym_cloth_white")
	_box(k, c, 0.0, Vector3(0, 0.49, 0.22), Vector3(0.94, 0.13, 1.5), "gym_cloth_blue")
	_box(k, c, 0.0, Vector3(0, 0.585, -0.72), Vector3(0.6, 0.1, 0.36), "gym_cloth_white", Vector3(0.12, 0, 0))
	for x: float in [-0.12, 0.12]:  # boots, side by side, polished
		_box(k, c + Vector3(x, 0, 1.3), 0.0, Vector3(0, 0.05, 0.03), Vector3(0.1, 0.1, 0.28), "gym_rubber")
		_box(k, c + Vector3(x, 0, 1.3), 0.0, Vector3(0, 0.16, -0.06), Vector3(0.1, 0.22, 0.11), "gym_rubber")
	# the teacher's desk with the register, a lamp, an apple nobody ate
	var d := Vector3(-84.3, y, 44.6)
	_solid(k, d, 0.0, Vector3(1.8, 0.8, 0.85))
	_box(k, d, 0.0, Vector3(0, 0.77, 0), Vector3(1.86, 0.05, 0.92), "gym_desk")
	for x: float in [-0.66, 0.66]:
		_box(k, d, 0.0, Vector3(x, 0.4, 0), Vector3(0.44, 0.7, 0.8), "gym_bench_dark")
		for i in 3:
			_box(k, d, 0.0, Vector3(x, 0.18 + i * 0.23, -0.41), Vector3(0.38, 0.2, 0.02), "gym_desk")
			_box(k, d, 0.0, Vector3(x, 0.18 + i * 0.23, -0.43), Vector3(0.12, 0.02, 0.02), "gym_galv")
	_box(k, d, 0.0, Vector3(0, 0.5, 0.36), Vector3(0.9, 0.5, 0.03), "gym_bench_dark")
	_box(k, d, 0.12, Vector3(-0.05, 0.81, -0.05), Vector3(0.52, 0.03, 0.36), "gym_paper")
	_box(k, d, 0.12, Vector3(-0.05, 0.80, -0.05), Vector3(0.56, 0.02, 0.4), "gym_red")
	for i in 4:
		_box(k, d, 0.3 * i, Vector3(0.6, 0.805 + i * 0.012, 0.1), Vector3(0.22, 0.01, 0.3), "gym_paper")
	KhsGym.k_tube(k, d + Vector3(-0.65, 0.8, 0.15), d + Vector3(-0.65, 1.2, 0.15), 0.014, "gym_galv")
	k.cylinder(d + Vector3(-0.65, 1.14, 0.15), 0.13, 0.12, "gym_steel_blue", 14)
	k.cylinder(d + Vector3(-0.65, 0.795, 0.15), 0.1, 0.03, "gym_galv", 14)
	k.cylinder(d + Vector3(0.3, 0.795, -0.25), 0.04, 0.07, "gym_red", 10)
	# filing cabinets, one drawer open: ATTENDANCE
	for i in 3:
		var f := Vector3(-80.9 + i * 0.52, y, 41.0)
		_solid(k, f, 0.0, Vector3(0.5, 1.35, 0.66))
		_box(k, f, 0.0, Vector3(0, 0.67, 0), Vector3(0.49, 1.34, 0.66), "gym_steel_blue" if i != 1 else "gym_galv")
		for n in 4:
			var pull := 0.36 if i == 1 and n == 2 else 0.0
			_box(k, f, 0.0, Vector3(0, 0.2 + n * 0.32, 0.335 + pull * 0.5), Vector3(0.44, 0.28, 0.02 + pull), "gym_galv")
			_box(k, f, 0.0, Vector3(0, 0.26 + n * 0.32, 0.352 + pull), Vector3(0.12, 0.02, 0.03), "gym_rubber")
			if pull > 0.0:
				_box(k, f, 0.0, Vector3(0, 0.36 + n * 0.32, 0.5), Vector3(0.38, 0.06, 0.28), "gym_paper")
	# seven clean shirts on a line. The eighth he is wearing.
	var a := Vector3(-91.0, 2.35, 48.2)
	var b := Vector3(-79.5, 2.35, 48.2)
	for p: Vector3 in [a, b]:
		KhsGym.k_tube(k, Vector3(p.x, y, p.z), p + Vector3(0, 0.05, 0), 0.03, "gym_galv")
		k.cylinder(Vector3(p.x, y, p.z), 0.26, 0.06, "gym_steel", 12)
	for i in 6:
		var t0 := i / 6.0
		var t1 := (i + 1) / 6.0
		KhsGym.k_tube(k, a.lerp(b, t0) - Vector3(0, sin(t0 * PI) * 0.12, 0), a.lerp(b, t1) - Vector3(0, sin(t1 * PI) * 0.12, 0), 0.006, "gym_cloth_white", 4)
	for i in 7:
		var t := 0.1 + i * 0.133
		_shirt(k, a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.12, 0), 0.06 * ((i * 5) % 3 - 1), "gym_cloth_white" if i != 4 else "gym_cloth")
	# hot water: a drum on blocks over a burner, a shower head on a pipe, a curtain
	var s := Vector3(-94.6, y, 48.8)
	_solid(k, s, 0.0, Vector3(1.0, 1.9, 1.0))
	for x: float in [-0.3, 0.3]:
		_box(k, s, 0.0, Vector3(x, 0.25, 0), Vector3(0.2, 0.5, 0.6), "gym_block")
	k.cylinder(s + Vector3(0, 0.5, 0), 0.3, 0.9, "gym_red", 18)
	for h: float in [0.52, 0.8, 1.1, 1.38]:
		k.cylinder(s + Vector3(0, h, 0), 0.312, 0.03, "gym_steel", 18)
	KhsGym.k_tube(k, s + Vector3(0, 1.4, 0), s + Vector3(0, 2.3, 0), 0.025, "gym_galv")
	KhsGym.k_tube(k, s + Vector3(0, 2.3, 0), s + Vector3(1.1, 2.3, 0), 0.025, "gym_galv")
	k.cylinder(s + Vector3(1.1, 2.18, 0), 0.09, 0.05, "gym_galv", 12)
	for i in 12:
		_box(k, s + Vector3(1.75, 0, -0.75 + i * 0.13), 0.35 * (i % 2 * 2 - 1), Vector3(0, 1.25, 0), Vector3(0.015, 1.9, 0.14), "gym_plastic")


static func _shirt(k: LandmarkKit, at: Vector3, yaw: float, mat: String) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), at)
	k.box_xf(f * Transform3D(Basis(), Vector3(0, -0.42, 0)), Vector3(0.5, 0.72, 0.05), mat, false)
	for s: float in [-1.0, 1.0]:
		k.box_xf(f * Transform3D(Basis(Vector3.BACK, s * 0.35), Vector3(s * 0.31, -0.34, 0)), Vector3(0.15, 0.56, 0.045), mat, false)
		k.box_xf(f * Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * 0.06, -0.07, 0.02)), Vector3(0.12, 0.045, 0.05), mat, false)
	for i in 4:
		k.box_xf(f * Transform3D(Basis(), Vector3(0, -0.18 - i * 0.15, 0.028)), Vector3(0.014, 0.014, 0.008), "gym_paper", false)


# The ball cage by the north wall: three cells, doors open, one shoe.
static func _cells(k: LandmarkKit, g: Dictionary) -> void:
	var s: Array = g.solids[3]
	var y := float(g.floor_y)
	var x0 := float(s[0])
	var x1 := float(s[2])
	var z0 := float(s[1])
	var z1 := float(s[3])
	var w := (x1 - x0) / 3.0
	k.block(Vector3(x0, y, z0), Vector3(x1, y + 2.6, z1), "", true)
	for i in 4:
		_mesh_wall(k, Vector3(x0 + i * w, y, z0), Vector3(x0 + i * w, y, z1))
	for i in 3:
		var a := x0 + i * w
		_mesh_wall(k, Vector3(a, y, z1), Vector3(a + w * 0.55, y, z1))
		var open := 0.5 + 0.35 * i  # its door
		_mesh_wall(k, Vector3(a + w, y, z1), Vector3(a + w - cos(open) * w * 0.44, y, z1 + sin(open) * w * 0.44))
		var m := Vector3(a + 0.75, y, z0 + 1.35)
		_box(k, m, 0.06 * (i - 1), Vector3(0, 0.1, 0), Vector3(0.9, 0.16, 1.95), "gym_brown")
		_box(k, m, 0.1 * (i - 1), Vector3(0.05, 0.2, 0.3), Vector3(0.86, 0.05, 1.1), "gym_cloth" if i % 2 else "gym_cloth_blue", Vector3(0.03, 0, 0.02))
		k.cylinder(Vector3(a + w - 0.6, y, z0 + 0.6), 0.16, 0.3, "gym_galv", 12)
		for n in 5 + i * 4:  # days
			k.box(Vector3(a + 1.6 + n * 0.09, y + 1.5 - (n / 7) * 0.02, z0 + 0.045), Vector3(0.014, 0.2, 0.008), "gym_paper", 0.0, false)
	for h: float in [y + 2.55]:
		k.block(Vector3(x0, h, z0), Vector3(x1, h + 0.05, z0 + 0.05), "gym_steel", false)


static func _mesh_wall(k: LandmarkKit, a: Vector3, b: Vector3) -> void:
	var n := maxi(int(a.distance_to(b) / 0.17), 2)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		KhsGym.k_tube(k, p, p + Vector3(0, 2.55, 0), 0.03 if i == 0 or i == n else 0.009, "gym_galv", 6 if i == 0 or i == n else 4)
	for h: float in [0.05, 0.85, 1.7, 2.55]:
		KhsGym.k_tube(k, a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.02, "gym_galv", 5)


static func _detention(k: LandmarkKit, g: Dictionary, rng: RandomNumberGenerator) -> void:
	var s: Array = g.solids[4]
	var y := float(g.floor_y) + 0.012
	var n := 0
	for row in 5:
		for col in 5:
			var at := Vector3(float(s[0]) + 1.3 + col * 3.9, y, float(s[1]) + 1.0 + row * 2.0)
			var yaw := rng.randf_range(-0.05, 0.05)
			_desk(k, at, yaw)
			var empty := n in [7, 13, 24]
			if empty:
				SignMaker.make(k.root, {"text": "RESERVED", "pos": [at.x, at.y + 0.86, at.z - 0.22], "yaw_deg": 180, "pitch_deg": -20, "size": 9, "color": [0.55, 0.05, 0.04],
					"style": "paper", "mount": "free", "visible_m": 30}, "GymCard_%d" % n, "paper")
			else:
				_left_behind(k, at + Vector3(0, 0.765, -0.18), yaw + rng.randf_range(-0.4, 0.4), n)
			n += 1
	# the lectern on the court side, a bell on it
	var l: Array = g.solids[5]
	var c := Vector3((float(l[0]) + float(l[2])) * 0.5, y, (float(l[1]) + float(l[3])) * 0.5)
	_solid(k, c, 0.0, Vector3(0.8, 1.2, 0.6))
	_box(k, c, 0.0, Vector3(0, 0.05, 0), Vector3(0.8, 0.1, 0.62), "gym_bench_dark")
	_box(k, c, 0.0, Vector3(0, 0.58, 0), Vector3(0.6, 1.0, 0.42), "gym_desk")
	_box(k, c, 0.0, Vector3(0, 0.6, 0.215), Vector3(0.44, 0.7, 0.015), "gym_steel_blue")
	_box(k, c, 0.0, Vector3(0, 1.14, -0.02), Vector3(0.74, 0.04, 0.56), "gym_desk", Vector3(-0.3, 0, 0))
	k.cylinder(c + Vector3(0.24, 1.16, 0.1), 0.05, 0.05, "gym_gold", 12)


# A school desk with its chair on one frame, facing the lectern (-z).
static func _desk(k: LandmarkKit, at: Vector3, yaw: float) -> void:
	_solid(k, at, yaw, Vector3(0.62, 0.76, 1.0))
	_box(k, at, yaw, Vector3(0, 0.735, -0.2), Vector3(0.62, 0.025, 0.46), "gym_desk")
	_box(k, at, yaw, Vector3(0, 0.66, -0.2), Vector3(0.52, 0.1, 0.36), "gym_steel")
	_box(k, at, yaw, Vector3(0, 0.45, 0.36), Vector3(0.4, 0.03, 0.38), "gym_plastic", Vector3(0.05, 0, 0))
	_box(k, at, yaw, Vector3(0, 0.72, 0.56), Vector3(0.38, 0.24, 0.025), "gym_plastic", Vector3(-0.12, 0, 0))
	var f := Transform3D(Basis(Vector3.UP, yaw), at)
	for x: float in [-0.24, 0.24]:
		for p: Array in [[Vector3(x, 0, -0.38), Vector3(x, 0.62, -0.3)], [Vector3(x, 0, 0.1), Vector3(x, 0.62, -0.1)], [Vector3(x * 0.7, 0.44, 0.36), Vector3(x, 0, 0.56)],
				[Vector3(x, 0.02, -0.38), Vector3(x, 0.02, 0.56)], [Vector3(x * 0.7, 0.44, 0.5), Vector3(x * 0.7, 0.8, 0.58)]]:
			KhsGym.k_tube(k, f * (p[0] as Vector3), f * (p[1] as Vector3), 0.013, "gym_galv", 5)


# What somebody had with them. Tagged and squared to the edge.
static func _left_behind(k: LandmarkKit, at: Vector3, yaw: float, n: int) -> void:
	match n % 6:
		0, 4:  # shoes
			for x: float in [-0.07, 0.07]:
				var small := 0.75 if n == 10 else 1.0
				_box(k, at, yaw, Vector3(x * small, 0.035, 0), Vector3(0.085, 0.06, 0.26) * small, "gym_brown" if n % 4 else "gym_cloth")
				_box(k, at, yaw, Vector3(x * small, 0.075, 0.07) * small, Vector3(0.08, 0.06, 0.1) * small, "gym_brown" if n % 4 else "gym_cloth")
				_box(k, at, yaw, Vector3(x * small, 0.008, 0), Vector3(0.09, 0.016, 0.275) * small, "gym_rubber")
		1:  # a pack on the chair's back side of the desk
			_box(k, at, yaw, Vector3(0, 0.17, 0), Vector3(0.32, 0.34, 0.17), ["gym_cloth_blue", "gym_red", "gym_plastic"][n % 3])
			_box(k, at, yaw, Vector3(0, 0.12, -0.1), Vector3(0.24, 0.18, 0.05), "gym_brown")
		2:  # a hat
			k.cylinder(at, 0.17, 0.015, "gym_brown", 16)
			k.cylinder(at, 0.09, 0.11, "gym_brown", 14)
		3:  # glasses on a folded letter
			_box(k, at, yaw, Vector3(0, 0.006, 0), Vector3(0.2, 0.01, 0.14), "gym_paper")
			for x: float in [-0.035, 0.035]:
				_box(k, at, yaw, Vector3(x, 0.03, 0.02), Vector3(0.05, 0.035, 0.004), "gym_rubber")
		_:  # a lunch box
			_box(k, at, yaw, Vector3(0, 0.08, 0), Vector3(0.27, 0.16, 0.11), "gym_red" if n % 2 else "gym_steel_blue")
			_box(k, at, yaw, Vector3(0, 0.175, 0), Vector3(0.1, 0.02, 0.02), "gym_rubber")
	_box(k, at, yaw + 0.3, Vector3(0.2, 0.004, 0.1), Vector3(0.08, 0.006, 0.05), "gym_paper")


static func _litter(k: LandmarkKit, g: Dictionary, rng: RandomNumberGenerator) -> void:
	var y := float(g.floor_y) + 0.02
	for i in 70:  # hall passes, mostly along the walls
		var at := Vector3(rng.randf_range(-87.0, -52.5), y + rng.randf() * 0.004, rng.randf_range(47.0, 109.0))
		if rng.randf() < 0.6:
			at.x = -52.8 + rng.randf_range(-1.2, 0.2) if rng.randf() < 0.5 else -87.3 + rng.randf_range(0.0, 1.2)
		k.box(at, Vector3(0.15, 0.002, 0.21), "gym_paper", rng.randf() * TAU, false)
	for p: Vector3 in [Vector3(-55.0, y, 50.0), Vector3(-79.0, y, 57.0), Vector3(-66.0, y, 107.0), Vector3(-90.0, y, 111.0), Vector3(-56.3, y, 99.0)]:
		KhsGym_ball(k, p + Vector3(0, 0.115, 0), 0.12, "gym_rim")
	# climbing ropes tied up by the south wall
	for x: float in [-93.5, -91.8, -90.1]:
		KhsGym.k_tube(k, Vector3(x, 0.6 if x > -92.0 else 2.6, 111.2), Vector3(x, 8.7, 111.2), 0.022, "gym_brown", 6)


static func KhsGym_ball(k: LandmarkKit, c: Vector3, r: float, mat: String) -> void:
	for i in 6:
		for j in 12:
			var p := func(a: int, b: int) -> Vector3:
				var t := PI * a / 6.0
				var u := TAU * b / 12.0
				return c + Vector3(sin(t) * cos(u), cos(t), sin(t) * sin(u)) * r
			k.quad(p.call(i, j), p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j), mat)


static func _props(k: LandmarkKit, g: Dictionary) -> void:
	var y := float(g.floor_y) + 0.02
	var ps := PropStream.new()
	ps.name = "GymProps"
	k.root.add_child(ps)
	var cat: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models
	for p: Array in [["sofa_02", Vector3(-81.2, y, 45.4), -PI * 0.5], ["Television_01", Vector3(-86.8, y + 0.42, 41.3), 0.0], ["GreenChair_01", Vector3(-84.3, y, 43.5), PI],
			["pp_punching_bag_b", Vector3(-57.0, y, 48.5), 0.4], ["boombox", Vector3(-83.7, y + 0.79, 44.75), 0.2], ["Megaphone_01", Vector3(-73.75, y + 1.18, 106.7), 0.6]]:
		var m: Dictionary = cat.get(p[0], {})
		if m.is_empty():
			push_warning("khs_gym: no prop '%s'" % p[0])
			continue
		var b := Basis(Vector3.UP, float(p[2]))
		var c: Array = m.centre
		ps.add(str(m.path), Transform3D(b.scaled(Vector3.ONE * float(m.get("base", 1.0))), (p[1] as Vector3) - b * Vector3(c[0], c[1], c[2])), true, 55.0)
	k.box(Vector3(-86.8, y + 0.2, 41.3), Vector3(0.8, 0.4, 0.5), "gym_bench_dark", 0.0, true)
