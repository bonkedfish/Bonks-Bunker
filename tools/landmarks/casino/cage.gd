# CasinoCage - D-216 the cashier: a walnut counter, arched brass windows with real bars, the name in gold, a bank vault door behind it, shelves of cap
# jars, the exchange board, the queue between ropes people lean on, lost and found, and the wall of polaroids (winners / banned). Depends on: CasinoRoomMesh.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Casino := preload("res://tools/landmarks/casino.gd")


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream) -> void:
	var fy := float(d.floor_y)
	var x0 := -14.8
	var x1 := float(d.cage.x1)
	var z := float(d.cage.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	r.box(Vector3(x0, fy, z - 0.25), Vector3(x1, fy + 1.06, z + 0.30), "walnut")
	r.box(Vector3(x0, fy + 1.06, z - 0.36), Vector3(x1 + 0.05, fy + 1.12, z + 0.34), "bar_top")
	r.box(Vector3(x0, fy + 1.035, z - 0.34), Vector3(x1 + 0.03, fy + 1.06, z - 0.2), "brass")
	var n := 8
	for i in n:
		var a := lerpf(x0, x1, float(i) / n) + 0.1
		var b := lerpf(x0, x1, float(i + 1) / n) - 0.1
		r.quad(Vector3(b, fy + 0.18, z - 0.262), Vector3(a, fy + 0.18, z - 0.262), Vector3(a, fy + 0.92, z - 0.262), Vector3(b, fy + 0.92, z - 0.262), "tufted")
		r.box(Vector3(a - 0.16, fy, z - 0.30), Vector3(a - 0.04, fy + 1.05, z - 0.25), "walnut")
	k.block(Vector3(x0, fy, z - 0.36), Vector3(x1, fy + 1.12, z + 0.34), "")
	k.block(Vector3(x0, fy + 1.1, z - 0.05), Vector3(x1, 3.4, z + 0.05), "")
	k.block(Vector3(x1 - 0.1, fy, z - 0.2), Vector3(x1 + 0.1, 3.4, 19.8), "")
	# Header with the name
	r.box(Vector3(x0, fy + 2.42, z - 0.14), Vector3(x1, fy + 3.25, z + 0.14), "walnut")
	r.box(Vector3(x0, fy + 2.38, z - 0.20), Vector3(x1 + 0.04, fy + 2.46, z + 0.18), "gold_leaf")
	r.box(Vector3(x0, fy + 3.22, z - 0.24), Vector3(x1 + 0.06, fy + 3.32, z + 0.2), "gold_leaf")
	r.bulbs(r.line(Vector3(x0 + 0.1, fy + 3.27, z - 0.27), Vector3(x1, fy + 3.27, z - 0.27), 0.17), 0.028, 1.0)
	r.bulbs(r.line(Vector3(x0 + 0.1, fy + 2.42, z - 0.22), Vector3(x1, fy + 2.42, z - 0.22), 0.34), 0.026, 0.0)
	r.letters("CASHIER", "rye", 0.62, 0.06, Transform3D(Basis(Vector3.UP, PI), Vector3((x0 + x1) * 0.5, fy + 2.84, z - 0.17)), "gold_leaf", "brass")
	# Bars: a window with an arch at each clerk, closed bars between.
	var wins := [-9.8, -8.2]
	var xb := x0 + 0.08
	while xb < x1:
		var at_win := false
		for w: float in wins:
			at_win = at_win or absf(xb - w) < 0.34
		if not at_win:
			r.tube(PackedVector3Array([Vector3(xb, fy + 1.12, z), Vector3(xb, fy + 2.40, z)]), 0.011, "brass", 6)
		xb += 0.115
	for y: float in [1.42, 2.12]:
		for seg: Array in [[x0, wins[0] - 0.36], [wins[0] + 0.36, wins[1] - 0.36], [wins[1] + 0.36, x1]]:
			r.box(Vector3(seg[0], fy + y - 0.018, z - 0.016), Vector3(seg[1], fy + y + 0.018, z + 0.016), "brass")
	for w: float in wins:
		var arch := PackedVector3Array([Vector3(w - 0.36, fy + 1.12, z)])
		for i in 13:
			var a := PI * i / 12.0
			arch.append(Vector3(w - cos(a) * 0.36, fy + 1.84 + sin(a) * 0.36, z))
		arch.append(Vector3(w + 0.36, fy + 1.12, z))
		r.tube(arch, 0.024, "gold_leaf", 7)
		for i in 5:   # rays between the arch and the header
			var a := PI * (i + 0.5) / 5.0
			r.tube(PackedVector3Array([Vector3(w - cos(a) * 0.36, fy + 1.84 + sin(a) * 0.36, z), Vector3(w - cos(a) * 0.62, minf(fy + 2.40, fy + 1.84 + sin(a) * 0.62), z)]), 0.010, "brass", 5)
		r.box(Vector3(w - 0.26, fy + 1.121, z - 0.22), Vector3(w + 0.26, fy + 1.128, z + 0.12), "steel")
		Shell.cone(r, Vector3(w, fy + 2.38, z + 0.3), 0.06, 0.5, 1.2, Color(1.0, 0.8, 0.5, 0.10))
	r.col = Color(0.20, 1.0, 0.45)
	SignMaker.make(k.root, {"text": "WINDOW 3 - CLOSED\nSINCE THE BEAR", "pos": [-12.2, fy + 1.75, z - 0.05], "yaw_deg": 180.0, "size": 9, "style": "paper", "mount": "free", "visible_m": 14.0}, "Sign_Window3")
	SignMaker.make(k.root, {"text": "1 CAP = 1 CHIP\n1 CHIP = 1 CAP\nTEETH: ASK", "pos": [-6.6, fy + 1.78, z - 0.05], "yaw_deg": 180.0, "size": 12, "style": "chalk", "mount": "free", "visible_m": 18.0}, "Sign_Rate")
	r.col = Color.WHITE
	# Things on the counter: trays of chips, a bell, the lost-and-found box.
	for w: float in wins:
		for i in 6:
			r.col = [Color(0.72, 0.08, 0.10), Color(0.9, 0.88, 0.82), Color(0.08, 0.45, 0.22), Color(0.1, 0.1, 0.11)][i % 4]
			r.lathe(Vector3(w + 0.42 + (i % 3) * 0.05, fy + 1.12, z + 0.02 + (i / 3) * 0.05), PackedVector2Array([Vector2(0.021, 0), Vector2(0.021, 0.03 + 0.012 * ((i * 5) % 4)), Vector2(0.001, 0.03 + 0.012 * ((i * 5) % 4))]), 10, "paint")
	r.col = Color(0.52, 0.36, 0.20)
	for e: Array in [[-0.22, 0.0, -0.15, 0.22, 0.22, -0.14], [-0.22, 0.0, 0.14, 0.22, 0.22, 0.15], [-0.22, 0.0, -0.15, -0.21, 0.22, 0.15], [0.21, 0.0, -0.15, 0.22, 0.22, 0.15]]:
		r.box(Vector3(-5.9 + e[0], fy + 1.12 + e[1], z + e[2]), Vector3(-5.9 + e[3], fy + 1.12 + e[4], z + e[5]), "paint")
	r.col = Color(0.25, 0.10, 0.10)
	r.tbox(Vector3(-5.95, fy + 1.32, z), Vector3(0.24, 0.10, 0.2), "cloth", 0.3, 0.3)
	r.col = Color(0.75, 0.6, 0.2)
	r.tube(PackedVector3Array([Vector3(-5.8, fy + 1.2, z), Vector3(-5.74, fy + 1.5, z - 0.05), Vector3(-5.66, fy + 1.52, z - 0.05), Vector3(-5.62, fy + 1.46, z - 0.05)]), 0.012, "paint", 6)   # somebody's walking stick
	r.col = Color.WHITE
	SignMaker.make(k.root, {"text": "LOST & FOUND\n(finders weepers)", "pos": [-5.9, fy + 1.23, z - 0.158], "yaw_deg": 180.0, "size": 6, "style": "paper", "mount": "free", "visible_m": 10.0}, "Sign_Lost")
	# Behind: the vault
	var v := Vector3(-12.3, fy + 1.42, 19.72)
	var f := Basis(Vector3.RIGHT, -PI * 0.5)   # lathe axis toward -z
	var keep := r.frame
	r.frame = Transform3D(f, v)
	r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.32, 0.0), Vector2(1.32, 0.10), Vector2(1.16, 0.14)]), 32, "steel")
	r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.10, 0.10), Vector2(1.10, 0.26), Vector2(1.02, 0.30), Vector2(0.55, 0.30), Vector2(0.52, 0.34), Vector2(0.001, 0.36)]), 32, "steel")
	r.ring(Vector3(0, 0.50, 0), 0.34, 0.026, "brass", 24)
	for i in 5:
		var a := TAU * i / 5.0
		r.tube(PackedVector3Array([Vector3(0, 0.50, 0), Vector3(sin(a) * 0.44, 0.50, cos(a) * 0.44)]), 0.018, "brass", 6)
	r.tube(PackedVector3Array([Vector3(0, 0.3, 0), Vector3(0, 0.54, 0)]), 0.05, "brass", 8)
	for i in 12:
		var a := TAU * i / 12.0
		r.cyl(Vector3(sin(a) * 1.23, 0.10, cos(a) * 1.23), 0.05, 0.06, "brass", 8)
		r.cyl(Vector3(sin(a) * 0.80, 0.30, cos(a) * 0.80), 0.045, 0.03, "brass", 8)
	r.frame = keep
	for s in 3:   # shelves of jars
		r.box(Vector3(-9.9, fy + 0.95 + s * 0.42, 19.42), Vector3(-6.1, fy + 0.98 + s * 0.42, 19.78), "walnut")
		for i in 13:
			if rng.randf() < 0.8:
				Small.jar(r, Vector3(-9.75 + i * 0.29, fy + 0.98 + s * 0.42, 19.6), rng, rng.randf_range(0.2, 0.85))
	Casino.prop(props, "pp_safe", Vector3(-10.6, fy, 19.2), PI, 1.0)
	Casino.prop(props, "pp_drawer", Vector3(-7.4, fy, 19.4), PI, 0.8)
	r.box(Vector3(x1 - 0.08, fy, z), Vector3(x1 + 0.08, 3.4, 19.8), "walnut")
	# The queue, ropes pushed out where everybody leans.
	Small.ropes(r, k, [Vector2(-11.0, 15.2), Vector2(-11.1, 13.6), Vector2(-10.9, 12.2)], fy, 0.22)
	Small.ropes(r, k, [Vector2(-7.0, 15.2), Vector2(-7.1, 13.9)], fy, -0.12)
	Small.floor_bits(r, -9.0, fy, 14.4, 1.7, 9, rng)
	# Polaroids on the side wall of the cage, facing the hall.
	var px := x1 + 0.09
	r.quad(Vector3(px, fy + 1.15, 17.95), Vector3(px, fy + 1.15, 16.55), Vector3(px, fy + 2.25, 16.55), Vector3(px, fy + 2.25, 17.95), "polaroids", Rect2(0, 0.0, 1, 0.5))
	r.quad(Vector3(px, fy + 1.15, 19.55), Vector3(px, fy + 1.15, 18.10), Vector3(px, fy + 2.25, 18.10), Vector3(px, fy + 2.25, 19.55), "polaroids", Rect2(0, 0.5, 1, 0.5))
	SignMaker.make(k.root, {"text": "BIG WINNERS", "pos": [px + 0.03, fy + 2.45, 17.25], "yaw_deg": 90.0, "size": 16, "style": "western", "mount": "free", "visible_m": 20.0}, "Sign_Winners")
	SignMaker.make(k.root, {"text": "BANNED", "pos": [px + 0.03, fy + 2.45, 18.82], "yaw_deg": 90.0, "size": 16, "style": "western", "mount": "free", "visible_m": 20.0}, "Sign_Banned")
