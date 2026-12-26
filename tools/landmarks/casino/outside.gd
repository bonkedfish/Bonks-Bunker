# CasinoOutside - D-216 the front and the lot: a stepped prairie-deco tower with GOLDEN LOPER in lit letters under a neon sun with the herd running over
# it, a canopy with a bulb ceiling and chasing edges, a red carpet, poster cases, planters of prairie grass; the lot with stripes, the regulars' cars
# in a row, bicycles, oil-drum fires, a smokers' corner, and the tall road sign with its reader board. Cars: the game's own models when they are
# there (assets/models/vehicles, data/art/clutter.json "fit"), else drawn stand-ins. Depends on: CasinoRoomMesh, SignMaker, casino.gd prop().
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Casino := preload("res://tools/landmarks/casino.gd")
const WARM := Color(1.0, 0.58, 0.16)
const RED := Color(1.0, 0.14, 0.09)


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream) -> void:
	var F := -20.0 - 0.175     # the front wall's face
	_lot(r, k, d, props, F)
	_front(r, k, d, F)
	_canopy(r, k, d, F)
	_pylon(r, k, d)


static func _front(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, F: float) -> void:
	var dh := float(d.door[2])
	# Side wings: a walnut-brown base, gold bands, lit poster cases.
	for s: float in [-1.0, 1.0]:
		var a := minf(s * 5.2, s * 15.2)
		var b := maxf(s * 5.2, s * 15.2)
		r.col = Color(0.42, 0.13, 0.09)
		r.box(Vector3(a, 0, F - 0.10), Vector3(b, 0.95, F), "wall_out_out")
		r.col = Color.WHITE
		for y: float in [0.95, 5.55, 6.15]:
			r.box(Vector3(a, y, F - 0.13), Vector3(b, y + 0.07, F), "gold_leaf_out")
		r.col = WARM
		r.tube(PackedVector3Array([Vector3(a, 5.88, F - 0.12), Vector3(b, 5.88, F - 0.12)]), 0.028, "neon_out", 6)
		r.col = Color.WHITE
		for i in 3:
			var x := s * (7.2 + i * 3.1)
			r.box(Vector3(x - 0.62, 1.45, F - 0.10), Vector3(x + 0.62, 3.15, F), "gold_leaf_out")
			r.quad(Vector3(x + 0.54, 1.53, F - 0.105), Vector3(x - 0.54, 1.53, F - 0.105), Vector3(x - 0.54, 3.07, F - 0.105), Vector3(x + 0.54, 3.07, F - 0.105), "poster_lit_out", Rect2(0.25 * ((i + (0 if s > 0 else 2)) % 4), 0.0, 0.25, 1.0))
			r.bulbs(r.line(Vector3(x - 0.58, 3.22, F - 0.09), Vector3(x + 0.58, 3.22, F - 0.09), 0.145), 0.03, 1.0, Color(1.0, 0.72, 0.34), "bulbs_out")
	# The tower: three steps, fins of neon.
	var steps := [[5.2, 7.9, 0.34], [3.9, 9.3, 0.50], [2.5, 10.4, 0.66]]
	for i in 3:
		var w: float = steps[i][0]
		var top: float = steps[i][1]
		var out: float = steps[i][2]
		var y0 := 4.4 if i > 0 else 0.0
		r.col = [Color(0.85, 0.42, 0.24), Color(0.95, 0.55, 0.30), Color(1.0, 0.66, 0.36)][i]
		if i == 0:   # leaves the doorway free
			for s: float in [-1.0, 1.0]:
				r.box(Vector3(minf(s * 1.62, s * w), 0, F - out), Vector3(maxf(s * 1.62, s * w), top, F + 0.1), "wall_out_out")
			r.box(Vector3(-1.62, dh + 0.15, F - out), Vector3(1.62, top, F + 0.1), "wall_out_out")
			for s: float in [-1.0, 1.0]:
				k.block(Vector3(minf(s * 1.62, s * w), 0, F - out), Vector3(maxf(s * 1.62, s * w), 4.0, F), "")
		else:
			r.box(Vector3(-w, y0, F - out), Vector3(w, top, F + 0.1), "wall_out_out")
		r.col = Color.WHITE
		r.box(Vector3(-w - 0.06, top, F - out - 0.08), Vector3(w + 0.06, top + 0.12, F + 0.12), "gold_leaf_out")
		r.bulbs(r.line(Vector3(-w, top + 0.06, F - out - 0.11), Vector3(w, top + 0.06, F - out - 0.11), 0.2), 0.045, 1.0, Color(1.0, 0.70, 0.32), "bulbs_out")
		for s: float in [-1.0, 1.0]:
			r.col = RED if i % 2 == 0 else WARM
			for e in 2:
				var x := s * (w - 0.16 - e * 0.18)
				r.tube(PackedVector3Array([Vector3(x, maxf(y0, 4.7), F - out - 0.05), Vector3(x, top - 0.08, F - out - 0.05)]), 0.026, "neon_out", 6)
			r.col = Color.WHITE
	# The name
	var z := F - 0.80
	r.col = Color(1.0, 0.58, 0.13)
	Shell.halo(r, Vector3(0, 6.25, z + 0.06), Vector3(-1, 0, 0), 13.0, 4.4, Color(1.0, 0.22, 0.03, 0.30), "glow_out")
	r.col = Color(1.0, 0.58, 0.13)
	r.letters("GOLDEN LOPER", "rye", 1.12, 0.12, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 6.25, z)), "neon_out", "brass_out")
	r.col = Color.WHITE
	r.box(Vector3(-4.9, 5.50, z + 0.05), Vector3(4.9, 5.58, F - 0.3), "gold_leaf_out")
	r.box(Vector3(-4.9, 6.92, z + 0.05), Vector3(4.9, 7.0, F - 0.3), "gold_leaf_out")
	r.box(Vector3(-4.86, 5.58, z + 0.10), Vector3(4.86, 6.92, F - 0.3), "black_out")
	r.bulbs(r.line(Vector3(-4.85, 5.54, z), Vector3(4.85, 5.54, z), 0.2), 0.04, 1.0, Color(1.0, 0.70, 0.32), "bulbs_out")
	r.bulbs(r.line(Vector3(4.85, 6.96, z), Vector3(-4.85, 6.96, z), 0.2), 0.04, 1.0, Color(1.0, 0.70, 0.32), "bulbs_out")
	# The neon sun, five lopers over it (they light one after another like the herd inside)
	var c := Vector3(0, 7.25, F - 0.76)
	for i in 4:
		r.col = [RED, Color(1.0, 0.30, 0.08), WARM, Color(1.0, 0.72, 0.30)][i]
		var arc := PackedVector3Array()
		for j in 25:
			var a := PI * j / 24.0
			arc.append(c + Vector3(cos(a), sin(a), 0) * (0.75 + i * 0.36))
		r.tube(arc, 0.032, "neon_out", 6)
	for j in 9:
		var a := PI * (j + 0.5) / 9.0
		r.tube(PackedVector3Array([c + Vector3(cos(a), sin(a), 0) * 2.0, c + Vector3(cos(a), sin(a), 0) * (2.75 if j % 2 == 0 else 2.4)]), 0.026, "neon_out", 6)
	r.col = Color.WHITE
	Shell.halo(r, c + Vector3(0, 0.9, 0.05), Vector3(-1, 0, 0), 9.0, 6.5, Color(1.0, 0.12, 0.02, 0.26), "glow_out")
	for i in 8:   # a frame of the gallop each, along an arc
		var a := PI * (1.0 - (i + 0.5) / 8.0)
		var p := c + Vector3(-cos(a) * 3.35, 0.15 + sin(a) * 2.35, -0.05)
		var tilt := Basis(Vector3.FORWARD, (a - PI * 0.5) * 0.55)
		var ex := tilt * Vector3(-0.62, 0, 0)
		var ey := tilt * Vector3(0, 0.465, 0)
		r.uv2 = Vector2(i, 8)
		r.quad(p - ex - ey, p + ex - ey, p + ex + ey, p - ex + ey, "stampede_sign_out", Rect2(i / 8.0 + 0.002, 0, 0.121, 1))
	r.uv2 = Vector2.ZERO


static func _canopy(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, F: float) -> void:
	var w := float(d.canopy.x)
	var y := float(d.canopy.y)
	var z1 := F - 0.34
	var z0 := F - float(d.canopy.out)
	r.box(Vector3(-w, y + 0.12, z0), Vector3(w, y + 0.94, z1), "black_out")
	r.box(Vector3(-w - 0.08, y, z0 - 0.08), Vector3(w + 0.08, y + 0.14, z1), "gold_leaf_out")
	r.box(Vector3(-w - 0.08, y + 0.92, z0 - 0.08), Vector3(w + 0.08, y + 1.04, z1), "gold_leaf_out")
	r.box(Vector3(-w + 0.12, y - 0.02, z0 + 0.12), Vector3(w - 0.12, y + 0.02, z1), "mirror_out")
	k.block(Vector3(-w, y, z0), Vector3(w, y + 1.0, F), "")
	var cb := Color(1.0, 0.70, 0.32)
	for yy: float in [y + 0.07, y + 0.98]:
		var e := r.line(Vector3(-w - 0.1, yy, z1), Vector3(-w - 0.1, yy, z0 - 0.1), 0.18)
		e.append_array(r.line(Vector3(-w + 0.08, yy, z0 - 0.1), Vector3(w + 0.1, yy, z0 - 0.1), 0.18))
		e.append_array(r.line(Vector3(w + 0.1, yy, z0 + 0.08), Vector3(w + 0.1, yy, z1), 0.18))
		r.bulbs(e, 0.042, 1.0, cb, "bulbs_out")
	var rng := RandomNumberGenerator.new()
	rng.seed = 60
	for i in 15:   # the bulb ceiling; some have gone, nobody has a ladder
		for j in 5:
			var p := Vector3(lerpf(-w + 0.5, w - 0.5, i / 14.0), y - 0.05, lerpf(z0 + 0.5, z1 - 0.4, j / 4.0))
			r.bulbs(PackedVector3Array([p]), 0.055, 3.0 if rng.randf() < 0.13 else (2.0 if rng.randf() < 0.2 else 0.0), cb, "bulbs_out")
	r.col = Color(1.0, 0.92, 0.75)
	Shell.halo(r, Vector3(0, y + 0.53, z0 - 0.02), Vector3(-1, 0, 0), 5.0, 1.7, Color(1.0, 0.30, 0.05, 0.10), "glow_out")
	r.col = Color(1.0, 0.80, 0.42)
	r.letters("CASINO", "rye", 0.50, 0.06, Transform3D(Basis(Vector3.UP, PI), Vector3(0, y + 0.53, z0 - 0.07)), "neon_out", "brass_out")
	r.col = RED
	r.letters("SLOTS", "bebas", 0.40, 0.05, Transform3D(Basis(Vector3.UP, PI), Vector3(3.9, y + 0.53, z0 - 0.07)), "neon_out", "brass_out")
	r.letters("CARDS", "bebas", 0.40, 0.05, Transform3D(Basis(Vector3.UP, PI), Vector3(-3.9, y + 0.53, z0 - 0.07)), "neon_out", "brass_out")
	r.col = Color.WHITE
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * (w - 0.55), 0.0, z0 + 0.55)
		r.lathe(p, PackedVector2Array([Vector2(0.42, 0), Vector2(0.42, 0.5), Vector2(0.34, 0.56)]), 16, "walnut_out")
		r.lathe(p, PackedVector2Array([Vector2(0.26, 0.56), Vector2(0.24, y - 0.5), Vector2(0.52, y)]), 16, "gold_leaf_out")
		for t in 8:   # bulbs winding up
			for q in 5:
				var a := TAU * (t * 0.4 + q / 5.0)
				r.bulbs(PackedVector3Array([p + Vector3(sin(a) * 0.27, 0.8 + t * 0.34, cos(a) * 0.27)]), 0.034, 1.0, cb, "bulbs_out")
		k.cylinder(p, 0.36, y, "", 12, true)
		# the doors, thrown open and wedged
		var dx := s * 1.42
		r.box(Vector3(dx - 0.03, 0.14, F - 1.55), Vector3(dx + 0.03, 3.1, F - 0.36), "glass_out")
		for e: Array in [[0.14, 0.34], [3.0, 3.12], [1.05, 1.13]]:
			r.box(Vector3(dx - 0.04, e[0], F - 1.55), Vector3(dx + 0.04, e[1], F - 0.36), "brass_out")
		for zz: float in [F - 1.55, F - 0.42]:
			r.box(Vector3(dx - 0.04, 0.14, zz), Vector3(dx + 0.04, 3.12, zz + 0.07), "brass_out")
		k.box(Vector3(dx, 1.6, F - 0.95), Vector3(0.08, 3.0, 1.2), "")
		Small.ropes(r, null, [Vector2(s * 1.55, F - 1.9), Vector2(s * 1.55, F - 3.2), Vector2(s * 1.55, F - 4.4)], 0.03, s * 0.10, false)
	# frame of the way in and the carpet
	for s: float in [-1.0, 1.0]:
		r.box(Vector3(s * 1.46 - 0.16, 0, F - 0.42), Vector3(s * 1.46 + 0.16, 3.42, F + 0.36), "gold_leaf_out")
	r.box(Vector3(-1.62, 3.3, F - 0.42), Vector3(1.62, 3.62, F + 0.36), "gold_leaf_out")
	r.col = Color(1.0, 0.30, 0.10)
	r.letters("COME ON IN", "rye", 0.20, 0.03, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 3.45, F - 0.44)), "neon_out", "brass_out")
	r.col = Color.WHITE
	SignMaker.make(k.root, {"text": "THE LIVING ONLY\n(we check)", "pos": [2.35, 1.75, F - 0.36], "yaw_deg": 180.0, "size": 15, "style": "scrawl_plank", "mount": "free", "visible_m": 35.0}, "Sign_Living")
	# The step up is a ramp, so everything walks in.
	k.ramp(Vector3(0, 0.02, F - 1.9), Vector3(0, float(d.floor_y), F + 0.0), 3.2, 0.12, "")
	k.block(Vector3(-1.3, 0.0, F - 0.01), Vector3(1.3, float(d.floor_y), F + 0.4), "")
	var fy := float(d.floor_y)
	r.col = Color(0.75, 0.35, 0.35)
	r.quad(Vector3(-1.2, 0.030, F - 4.6), Vector3(-1.2, 0.030, F - 1.9), Vector3(1.2, 0.030, F - 1.9), Vector3(1.2, 0.030, F - 4.6), "velvet_out")
	r.quad(Vector3(-1.2, 0.030, F - 1.9), Vector3(-1.2, fy + 0.008, F), Vector3(1.2, fy + 0.008, F), Vector3(1.2, 0.030, F - 1.9), "velvet_out")
	r.quad(Vector3(-1.2, fy + 0.008, F), Vector3(-1.2, fy + 0.008, F + 0.5), Vector3(1.2, fy + 0.008, F + 0.5), Vector3(1.2, fy + 0.008, F), "velvet_out")
	r.col = Color.WHITE


static func _lot(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream, F: float) -> void:
	k.block(Vector3(-16.5, -0.3, -29.6), Vector3(16.5, 0.02, F + 0.2), "asphalt")
	r.col = Color(0.75, 0.70, 0.55)
	for i in 7:   # stripes along the front row, most of them worn
		for s: float in [-1.0, 1.0]:
			var x := s * (6.9 + i * 1.6)
			if i % 2 == 0 and absf(x) < 16.4:
				r.box(Vector3(x - 0.05, 0.02, -29.2), Vector3(x + 0.05, 0.026, -24.6 + 0.4 * (i % 3)), "paint_out", false)
	r.col = Color.WHITE
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for c: Array in d.lot_poles:   # lamp poles the survivors put up: telegraph pole, bell lamp, bulbs strung to the canopy
		var p := Vector3(c[0], 0.0, c[1])
		r.lathe(p, PackedVector2Array([Vector2(0.13, 0), Vector2(0.09, 5.2), Vector2(0.001, 5.25)]), 8, "walnut_out")
		r.tube(PackedVector3Array([p + Vector3(0, 4.9, 0), p + Vector3(0, 4.95, 0.35), p + Vector3(0, 4.72, 0.45)]), 0.022, "steel_out", 6)
		r.lathe(p + Vector3(0, 4.42, 0.45), PackedVector2Array([Vector2(0.26, 0), Vector2(0.20, 0.10), Vector2(0.06, 0.2), Vector2(0.03, 0.32)]), 14, "shade_out")
		r.lathe(p + Vector3(0, 4.42, 0.45), PackedVector2Array([Vector2(0.25, 0), Vector2(0.001, 0.14)]), 14, "lamp_out", 0.0, TAU, true)
		Shell.pool(r, p.x, 0.034, p.z + 0.45, 4.6, Color(1.0, 0.50, 0.20, 0.13), "glow_out")
		Shell.cone(r, p + Vector3(0, 4.42, 0.45), 0.24, 2.2, 4.2, Color(1.0, 0.55, 0.24, 0.05), "glow_out")
		k.cylinder(p, 0.13, 4.0, "", 8, true)
		var wire := r.swag(p + Vector3(0, 5.1, 0), Vector3(signf(p.x) * 6.0, 4.85, F - 4.4), 0.7, 22)
		r.tube(wire, 0.010, "black_out", 4)
		var hang := PackedVector3Array()
		for q in wire:
			hang.append(q - Vector3.UP * 0.06)
		r.bulbs(hang, 0.05, 0.0, Color(1.0, 0.66, 0.28), "bulbs_out")
	Shell.pool(r, 0.0, 0.036, F - 4.2, 6.5, Color(1.0, 0.40, 0.12, 0.07), "glow_out")
	for c: Array in d.parked:
		_car(r, k, c, rng)
	# Bicycles against the wing wall, chained to a rail
	r.tube(PackedVector3Array([Vector3(9.0, 0.0, F - 0.9), Vector3(9.0, 0.75, F - 0.9), Vector3(12.2, 0.75, F - 0.9), Vector3(12.2, 0.0, F - 0.9)]), 0.025, "steel_out", 6)
	for i in 3:
		Casino.prop(props, "pp_bicycle", Vector3(9.6 + i * 0.95, 0.02, F - 1.15), PI * 0.5 + 0.12 * (i - 1), 1.0, 60.0, true)
	k.box(Vector3(10.6, 0.5, F - 1.0), Vector3(3.2, 1.0, 1.0), "")
	# The smokers' corner: an oil drum with a fire, crates to sit on, an ashtray stand, butts.
	for b: Array in d.fire_drums:
		var p := Vector3(b[0], 0.02, b[1])
		r.col = Color(0.55, 0.24, 0.13)
		r.lathe(p, PackedVector2Array([Vector2(0.29, 0), Vector2(0.30, 0.02), Vector2(0.29, 0.28), Vector2(0.305, 0.30), Vector2(0.29, 0.32), Vector2(0.29, 0.58), Vector2(0.305, 0.60), Vector2(0.29, 0.62), Vector2(0.30, 0.88), Vector2(0.27, 0.88), Vector2(0.26, 0.70)]), 16, "rust_out")
		r.col = Color.WHITE
		r.lathe(p, PackedVector2Array([Vector2(0.27, 0.74), Vector2(0.001, 0.80)]), 12, "embers_out")
		for i in 7:
			var a := TAU * i / 7.0 + 0.3
			for y: float in [0.36, 0.66]:
				r.tbox(p + Vector3(sin(a) * 0.292, y - 0.09, cos(a) * 0.292), Vector3(0.05, 0.03, 0.02), "embers_out", a)
		k.cylinder(p, 0.3, 0.9, "", 10, true)
		Shell.pool(r, p.x, 0.035, p.z, 2.4, Color(1.0, 0.36, 0.10, 0.25), "glow_out")
		var fire := Node3D.new()
		fire.name = "Fire_%d" % d.fire_drums.find(b)
		fire.position = p + Vector3.UP * 0.8
		k.root.add_child(fire)
	r.col = Color(0.50, 0.34, 0.20)
	for q: Array in [[-5.9, -24.2, 0.3], [-3.9, -25.5, 1.2]]:
		r.tbox(Vector3(q[0], 0.25, q[1]), Vector3(0.5, 0.46, 0.36), "walnut_out", q[2])
		k.box(Vector3(q[0], 0.25, q[1]), Vector3(0.5, 0.46, 0.36), "", q[2])
	r.col = Color.WHITE
	Small.floor_bits(r, -5.0, 0.03, -24.4, 1.6, 14, rng)
	Small.floor_bits(r, 0.0, 0.03, -25.5, 3.0, 10, rng)


# [kind, x, z, yaw, colour index]
static func _car(r: CasinoRoomMesh, k: LandmarkKit, c: Array, rng: RandomNumberGenerator) -> void:
	var props: Dictionary = DataLoader.load_json("res://data/art/clutter.json")
	var def: Dictionary = props.props.get(str(c[0]), {})
	var L := float(def.get("fit", {}).get("length_m", 4.8))
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(c[3]))), Vector3(c[1], 0.02, c[2]))
	k.box(xf.origin + Vector3.UP * 0.72, Vector3(1.85, 1.45, L), "", deg_to_rad(float(c[3])))
	var path := str(props.models_dir) + "/" + str(def.get("gltf", ""))
	if ResourceLoader.exists(path):
		var n := (load(path) as PackedScene).instantiate() as Node3D
		var box := AABB()
		var first := true
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var u: Node = m
			while u != n.get_parent() and u is Node3D:
				t = (u as Node3D).transform * t
				u = u.get_parent()
			var a := t * m.get_aabb()
			box = a if first else box.merge(a)
			first = false
			m.visibility_range_end = 180.0
		var long_x := box.size.x > box.size.z
		var sc := L / maxf(box.size.x, box.size.z)
		var turn := (PI * 0.5 if long_x else 0.0) + (PI if bool(def.fit.get("flip", false)) else 0.0)
		var b := Basis(Vector3.UP, turn).scaled(Vector3.ONE * sc)
		var ct := box.get_center()
		var fit := Transform3D(b, -(b * Vector3(ct.x, box.position.y, ct.z)))
		n.name = "Parked_%d" % int(absf(float(c[1])) * 10.0 + absf(float(c[2])))
		n.transform = xf * fit * n.transform
		k.root.add_child(n)
		return
	_drawn_car(r, xf, L, int(c[4]), rng)


static func _drawn_car(r: CasinoRoomMesh, xf: Transform3D, L: float, ci: int, rng: RandomNumberGenerator) -> void:
	r.frame = xf
	var paint: Color = [Color(0.55, 0.13, 0.08), Color(0.20, 0.36, 0.40), Color(0.62, 0.52, 0.32), Color(0.24, 0.28, 0.18)][ci % 4]
	var h := L * 0.5
	var lower := PackedVector2Array([Vector2(-h, 0.42), Vector2(-h + 0.05, 0.80), Vector2(-h * 0.42, 0.93), Vector2(h * 0.55, 0.95), Vector2(h - 0.04, 0.88), Vector2(h, 0.45), Vector2(h * 0.8, 0.26), Vector2(-h * 0.8, 0.26)])
	var cabin := PackedVector2Array([Vector2(-h * 0.40, 0.92), Vector2(-h * 0.14, 1.40), Vector2(h * 0.28, 1.43), Vector2(h * 0.56, 0.94)])
	_extrude(r, lower, 0.88, 0.82, "rust_out", paint)
	_extrude(r, cabin, 0.78, 0.62, "glass_dark_out", Color.WHITE)
	r.col = paint
	r.box(Vector3(-0.62, 1.40, -h * 0.15), Vector3(0.62, 1.45, h * 0.30), "rust_out")
	for sx: float in [-1.0, 1.0]:
		for z: float in [-h * 0.62, h * 0.60]:
			var keep := r.frame
			var flat_tyre := rng.randf() < 0.3
			r.frame = keep * Transform3D(Basis(Vector3.FORWARD, PI * 0.5 * sx), Vector3(sx * 0.70, 0.27 if flat_tyre else 0.32, z))
			r.col = Color.WHITE
			r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.32, 0.0), Vector2(0.33, 0.04), Vector2(0.33, 0.17), Vector2(0.30, 0.20), Vector2(0.20, 0.20)]), 16, "rubber_out")
			r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.20, 0.19), Vector2(0.17, 0.16), Vector2(0.06, 0.18), Vector2(0.001, 0.21)]), 12, "steel_out")
			r.frame = keep
		r.col = Color(1.0, 0.92, 0.75)
		r.box(Vector3(sx * 0.62 - 0.12, 0.62, -h - 0.02), Vector3(sx * 0.62 + 0.12, 0.76, -h + 0.06), "steel_out")
		r.col = Color(0.5, 0.03, 0.02)
		r.box(Vector3(sx * 0.66 - 0.12, 0.62, h - 0.06), Vector3(sx * 0.66 + 0.12, 0.76, h + 0.01), "paint_out")
	r.col = Color.WHITE
	for z: float in [-h - 0.06, h - 0.02]:
		r.box(Vector3(-0.86, 0.38, z), Vector3(0.86, 0.50, z + 0.09), "steel_out")
	r.col = Color(0.36, 0.25, 0.15)   # what's on the roof
	r.tbox(Vector3(0.05, 1.55, h * 0.06), Vector3(0.7, 0.2, 0.9), "cloth_out", 0.15)
	r.col = Color.WHITE
	r.frame = Transform3D.IDENTITY


# A side outline (z, y) pushed out to +-w0 at its foot and +-w1 at its top.
static func _extrude(r: CasinoRoomMesh, pts: PackedVector2Array, w0: float, w1: float, mat: String, c: Color) -> void:
	r.col = c
	var y0 := 9.0
	var y1 := -9.0
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var W := func(p: Vector2) -> float: return lerpf(w0, w1, (p.y - y0) / (y1 - y0))
	var tri := Geometry2D.triangulate_polygon(pts)
	var s := r.st(mat)
	for sx: float in [-1.0, 1.0]:
		for t in tri.size() / 3:
			var q: Array[Vector3] = []
			for j in 3:
				var p := pts[tri[t * 3 + j]]
				q.append(Vector3(sx * W.call(p), p.y, p.x))
			if (q[1] - q[0]).cross(q[2] - q[0]).x * sx > 0.0:
				q = [q[0], q[2], q[1]]
			for v in q:
				r.vert(s, v, Vector3(sx, 0.25, 0), Vector2(v.z, -v.y))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var q := [Vector3(-W.call(a), a.y, a.x), Vector3(W.call(a), a.y, a.x), Vector3(W.call(b), b.y, b.x), Vector3(-W.call(b), b.y, b.x)]
		var n := (q[1] - q[0] as Vector3).cross(q[3] - q[0])
		var mid := Vector3(0, (a.y + b.y) * 0.5 - (y0 + y1) * 0.5, (a.x + b.x) * 0.5)
		if n.dot(mid) >= 0.0:
			r.quad(q[0], q[1], q[2], q[3], mat)
		else:
			r.quad(q[1], q[0], q[3], q[2], mat)
	r.col = Color.WHITE


static func _pylon(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary) -> void:
	var at := Vector3(d.pylon[0], 0, d.pylon[1])
	for s: float in [-1.0, 1.0]:
		r.box(at + Vector3(s * 1.5 - 0.14, 0, -0.14), at + Vector3(s * 1.5 + 0.14, 8.2, 0.14), "steel_out")
		k.block(at + Vector3(s * 1.5 - 0.2, 0, -0.2), at + Vector3(s * 1.5 + 0.2, 8.0, 0.2), "")
	r.col = Color(0.85, 0.42, 0.24)
	r.box(at + Vector3(-1.9, 0, -0.5), at + Vector3(1.9, 0.7, 0.5), "wall_out_out")
	r.col = Color.WHITE
	k.block(at + Vector3(-1.9, 0, -0.5), at + Vector3(1.9, 0.7, 0.5), "")
	# reader board
	r.box(at + Vector3(-2.3, 2.6, -0.26), at + Vector3(2.3, 4.2, 0.26), "gold_leaf_out")
	# name box
	r.box(at + Vector3(-2.6, 4.45, -0.28), at + Vector3(2.6, 6.55, 0.28), "black_out")
	for y: float in [4.40, 6.50]:
		r.box(at + Vector3(-2.68, y, -0.34), at + Vector3(2.68, y + 0.12, 0.34), "gold_leaf_out")
	for side in 2:
		var yaw := PI * side
		var B := Basis(Vector3.UP, yaw)
		var zf := B * Vector3(0, 0, 0.27)
		r.quad(at + zf + B * Vector3(-2.18, 2.72, 0), at + zf + B * Vector3(2.18, 2.72, 0), at + zf + B * Vector3(2.18, 4.08, 0), at + zf + B * Vector3(-2.18, 4.08, 0), "reader_out")
		SignMaker.make(k.root, {"text": ["LOOSE SLOTS\nTIGHT RATIONS", "NOW HIRING DEALERS\nBITE MARKS OK"][side], "pos": [at.x + (B * Vector3(0, 0, 0.29)).x, 3.40, at.z + (B * Vector3(0, 0, 0.29)).z], "yaw_deg": rad_to_deg(yaw), "size": 52, "style": "deck_paint", "color": [0.08, 0.03, 0.02], "mount": "painted", "visible_m": 140.0}, "Sign_Reader_%d" % side)
		r.col = Color(1.0, 0.58, 0.13)
		r.letters("GOLDEN", "rye", 0.78, 0.07, Transform3D(B, at + B * Vector3(0, 5.98, 0.31)), "neon_out", "brass_out")
		r.letters("LOPER", "rye", 0.78, 0.07, Transform3D(B, at + B * Vector3(0, 5.02, 0.31)), "neon_out", "brass_out")
		r.col = Color.WHITE
		var e := r.line(at + B * Vector3(-2.6, 4.46, 0.36), at + B * Vector3(2.6, 4.46, 0.36), 0.2)
		e.append_array(r.line(at + B * Vector3(2.6, 6.56, 0.36), at + B * Vector3(-2.6, 6.56, 0.36), 0.2))
		r.bulbs(e, 0.045, 1.0, Color(1.0, 0.70, 0.32), "bulbs_out")
		r.uv2 = Vector2(0, 1)   # the big one on top
		r.quad(at + B * Vector3(-1.5, 6.65, 0.05), at + B * Vector3(1.5, 6.65, 0.05), at + B * Vector3(1.5, 8.9, 0.05), at + B * Vector3(-1.5, 8.9, 0.05), "stampede_sign_out", Rect2(3 / 8.0 + 0.002, 0, 0.121, 1))
		r.uv2 = Vector2.ZERO
	# an arrow round the outside, chasing toward the door
	var arrow := PackedVector3Array()
	for i in 22:
		var a := lerpf(PI * 0.75, -PI * 0.42, i / 21.0)
		arrow.append(at + Vector3(2.7 + sin(a + PI * 0.5) * 1.1, 4.9 + sin(a) * 2.4 + 0.2, 0))
	r.tube(arrow, 0.09, "gold_leaf_out", 6)
	for z: float in [-0.12, 0.12]:
		var pp := PackedVector3Array()
		for p in arrow:
			pp.append(p + Vector3(0, 0, z))
		r.bulbs(pp, 0.05, 1.0, Color(1.0, 0.4, 0.2), "bulbs_out")
