# CasinoBar - D-216 "The Watering Hole": tufted leather front, walnut top with a brass rail, taps, a back bar with mirrors and four lit shelves of real
# bottle shapes, a stained-glass canopy with neon script, stools, lounge tables with drinks, ashtrays, coats; a tip jar and tonight's specials.
# Depends on: CasinoRoomMesh, SignMaker, casino.gd prop().
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Casino := preload("res://tools/landmarks/casino.gd")
const GLASS := [Color(0.62, 0.26, 0.05), Color(0.10, 0.30, 0.10), Color(0.72, 0.68, 0.58), Color(0.75, 0.42, 0.08), Color(0.35, 0.05, 0.05), Color(0.12, 0.28, 0.48), Color(0.80, 0.60, 0.20), Color(0.20, 0.10, 0.05)]


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream) -> void:
	var fy := float(d.floor_y)
	var bx := float(d.bar.x)
	var z0 := float(d.bar.z0)
	var z1 := float(d.bar.z1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var fx := bx - 0.36   # the front
	# Counter
	r.box(Vector3(fx, fy, z0), Vector3(bx + 0.30, fy + 1.04, z1), "walnut")
	r.box(Vector3(fx - 0.22, fy + 1.04, z0 - 0.12), Vector3(bx + 0.34, fy + 1.105, z1 + 0.12), "bar_top")
	r.tube(PackedVector3Array([Vector3(fx - 0.23, fy + 1.072, z0 - 0.12), Vector3(fx - 0.23, fy + 1.072, z1 + 0.12)]), 0.036, "bar_top", 8)
	r.box(Vector3(fx - 0.19, fy + 1.015, z0 - 0.1), Vector3(fx, fy + 1.04, z1 + 0.1), "brass")
	var n := 11
	var st := (z1 - z0) / n
	for i in n:
		var a := z0 + st * i
		r.quad(Vector3(fx - 0.012, fy + 0.18, a + 0.09), Vector3(fx - 0.012, fy + 0.18, a + st - 0.09), Vector3(fx - 0.012, fy + 0.93, a + st - 0.09), Vector3(fx - 0.012, fy + 0.93, a + 0.09), "tufted")
		r.box(Vector3(fx - 0.05, fy, a - 0.06), Vector3(fx, fy + 1.02, a + 0.06), "walnut")
	r.box(Vector3(fx - 0.03, fy + 0.945, z0), Vector3(fx, fy + 0.965, z1), "lamp_soft")   # strip under the top
	r.box(Vector3(fx - 0.05, fy, z1 - 0.06), Vector3(fx, fy + 1.02, z1), "walnut")
	r.tube(PackedVector3Array([Vector3(fx - 0.24, fy + 0.20, z0), Vector3(fx - 0.24, fy + 0.20, z1)]), 0.028, "brass", 8)
	for i in 8:
		var z := lerpf(z0 + 0.2, z1 - 0.2, i / 7.0)
		r.tube(PackedVector3Array([Vector3(fx - 0.24, fy + 0.20, z), Vector3(fx, fy + 0.26, z)]), 0.014, "brass", 5)
	k.block(Vector3(fx - 0.2, fy, z0 - 0.1), Vector3(bx + 0.34, fy + 1.1, z1 + 0.1), "")
	# Back bar: cabinets, mirror, lit shelves, pilasters.
	var bw := 14.80
	r.box(Vector3(bw - 0.62, fy, z0), Vector3(bw, fy + 0.98, z1), "walnut")
	r.box(Vector3(bw - 0.66, fy + 0.98, z0), Vector3(bw, fy + 1.02, z1), "bar_top")
	r.quad(Vector3(bw - 0.04, fy + 1.02, z0), Vector3(bw - 0.04, fy + 1.02, z1), Vector3(bw - 0.04, fy + 3.0, z1), Vector3(bw - 0.04, fy + 3.0, z0), "mirror")
	k.block(Vector3(bw - 0.66, fy, z0), Vector3(bw, fy + 2.9, z1), "")
	var bays := 7
	var bs := (z1 - z0) / bays
	for i in bays + 1:
		var z := z0 + bs * i
		r.box(Vector3(bw - 0.42, fy + 1.02, z - 0.07), Vector3(bw, fy + 2.95, z + 0.07), "walnut")
		r.box(Vector3(bw - 0.44, fy + 1.02, z - 0.02), Vector3(bw - 0.42, fy + 2.9, z + 0.02), "brass")
	for i in bays:
		var a := z0 + bs * i + 0.09
		var b := a + bs - 0.18
		if i == bays / 2:   # the middle bay: the house trophy and the till
			r.bulbs(r.circle(Vector3(bw - 0.12, fy + 2.1, (a + b) * 0.5), 0.72, 26, Basis(Vector3.FORWARD, PI * 0.5)), 0.026, 1.0)
			Casino.prop(props, "bull_head", Vector3(bw - 0.20, fy + 1.72, (a + b) * 0.5), -PI * 0.5, 1.9)
			Casino.prop(props, "CashRegister_01", Vector3(bw - 0.36, fy + 1.02, (a + b) * 0.5), -PI * 0.5, 0.85)
			continue
		for s in 4:
			var y := fy + 1.02 + (0.03 if s == 0 else 0.44 * s + 0.06)
			if s > 0:
				r.box(Vector3(bw - 0.30, y - 0.018, a), Vector3(bw - 0.05, y, b), "shelf_glass")
				r.box(Vector3(bw - 0.31, y - 0.022, a), Vector3(bw - 0.298, y + 0.002, b), "lamp")
			var z := a + 0.07
			while z < b - 0.05:
				if rng.randf() < 0.86:
					Small.bottle(r, Vector3(bw - 0.17 + rng.randf_range(-0.03, 0.03), y, z), GLASS[rng.randi() % GLASS.size()], rng.randf_range(0.25, 0.345), rng.randf_range(0.033, 0.043))
				z += rng.randf_range(0.092, 0.135)
	# Canopy: glass front, bulbs, the name in neon; the frieze runs on above it.
	var cx := bx - 0.95
	var cy := fy + 2.95
	r.box(Vector3(cx, cy, z0 - 0.35), Vector3(bw, cy + 0.10, z1 + 0.35), "walnut")
	r.box(Vector3(cx - 0.05, cy - 0.04, z0 - 0.4), Vector3(cx + 0.05, cy + 0.08, z1 + 0.4), "gold_leaf")
	r.box(Vector3(cx - 0.05, cy + 0.66, z0 - 0.4), Vector3(cx + 0.05, cy + 0.76, z1 + 0.4), "gold_leaf")
	r.box(Vector3(cx + 0.02, cy + 0.6, z0 - 0.35), Vector3(bw, cy + 0.72, z1 + 0.35), "walnut")
	var L := z1 - z0 + 0.7
	for j in 6:
		var a := z0 - 0.35 + L * j / 6.0
		var b := z0 - 0.35 + L * (j + 1) / 6.0
		r.quad(Vector3(cx, cy + 0.08, a), Vector3(cx, cy + 0.08, b), Vector3(cx, cy + 0.66, b), Vector3(cx, cy + 0.66, a), "stained", Rect2(0, 0.02, 1, 0.96))
	for e: float in [z0 - 0.36, z1 + 0.36]:
		var s := signf(e)
		r.quad(Vector3(cx if s > 0 else bw, cy + 0.08, e), Vector3(bw if s > 0 else cx, cy + 0.08, e), Vector3(bw if s > 0 else cx, cy + 0.66, e), Vector3(cx if s > 0 else bw, cy + 0.66, e), "stained", Rect2(0, 0.02, 1, 0.96))
	r.bulbs(r.line(Vector3(cx - 0.07, cy + 0.02, z0 - 0.35), Vector3(cx - 0.07, cy + 0.02, z1 + 0.35), 0.18), 0.030, 1.0)
	Shell.halo(r, Vector3(cx - 0.09, cy + 0.36, (z0 + z1) * 0.5), Vector3(0, 0, 1), 7.4, 2.2, Color(1.0, 0.06, 0.08, 0.34))
	r.col = Color(1.0, 0.24, 0.30)
	r.uv2 = Vector2(1, 0.7)
	r.letters("The Watering Hole", "lobster", 0.62, 0.05, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(cx - 0.12, cy + 0.36, (z0 + z1) * 0.5)), "neon", "black")
	r.col = Color.WHITE
	r.uv2 = Vector2.ZERO
	for i in 9:   # lamps under the canopy, light on the counter
		var z := lerpf(z0 + 0.6, z1 - 0.6, i / 8.0)
		r.lathe(Vector3(bx, cy - 0.22, z), PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.08, 0.08), Vector2(0.02, 0.13), Vector2(0.012, 0.24)]), 10, "brass")
		r.lathe(Vector3(bx, cy - 0.22, z), PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.001, 0.05)]), 10, "lamp", 0.0, TAU, true)
		Shell.cone(r, Vector3(bx, cy - 0.21, z), 0.10, 0.55, 1.6, Color(1.0, 0.6, 0.28, 0.07))
	# Taps
	for tz: float in [z0 + 3.6, z1 - 3.2]:
		var p := Vector3(bx + 0.12, fy + 1.10, tz)
		r.lathe(p, PackedVector2Array([Vector2(0.06, 0), Vector2(0.05, 0.05), Vector2(0.045, 0.32), Vector2(0.06, 0.36)]), 12, "brass")
		r.tube(PackedVector3Array([p + Vector3(0, 0.36, -0.36), p + Vector3(0, 0.36, 0.36)]), 0.045, "brass", 10)
		for i in 5:
			var q := p + Vector3(0.03, 0.36, -0.30 + i * 0.15)
			r.tube(PackedVector3Array([q, q + Vector3(0.08, -0.01, 0), q + Vector3(0.09, -0.09, 0)]), 0.011, "brass", 6)
			r.col = [Color(0.6, 0.08, 0.06), Color(0.9, 0.7, 0.2), Color(0.1, 0.35, 0.2), Color(0.85, 0.82, 0.75), Color(0.1, 0.15, 0.35)][i]
			r.lathe(q + Vector3(0, 0.03, 0), PackedVector2Array([Vector2(0.010, 0), Vector2(0.020, 0.10), Vector2(0.024, 0.20), Vector2(0.001, 0.215)]), 8, "paint")
			r.col = Color.WHITE
	# On the counter
	var y := fy + 1.106
	for i in 15:
		var z := z0 + 0.5 + i * 0.98 + rng.randf_range(-0.15, 0.15)
		var u := rng.randf()
		var cxx := bx - 0.36 + rng.randf_range(-0.06, 0.05)
		if u < 0.62:
			Small.coaster(r, Vector3(cxx, y, z), Color(0.10, 0.32, 0.34) if u < 0.3 else Color(0.55, 0.10, 0.08))
			Small.glass(r, Vector3(cxx, y + 0.003, z), rng.randi() % 3, rng.randf_range(0.08, 0.85))
		elif u < 0.80:
			Small.ashtray(r, Vector3(cxx, y, z), rng)
		else:
			Small.nuts(r, Vector3(cxx, y, z), rng)
		if rng.randf() < 0.3:
			Small.bottle(r, Vector3(cxx + 0.12, y, z + 0.16), GLASS[rng.randi() % 4], 0.24, 0.031)
	Small.jar(r, Vector3(bx + 0.05, y, -2.55), rng, 0.8)
	SignMaker.make(k.root, {"text": "TIPS\n(caps, teeth, gossip)", "pos": [bx - 0.03, y + 0.09, -2.55], "yaw_deg": -90.0, "size": 5, "style": "paper", "mount": "free", "visible_m": 12.0}, "Sign_Tips")
	SignMaker.make(k.root, {"text": "TONIGHT\nSoup (probably)  3 caps\nWarm beer  2 caps\nCold beer  lol\nHappy hour: whenever", "pos": [bw - 0.45, fy + 1.86, z0 + bs * 2.0], "yaw_deg": -90.0, "size": 11, "style": "chalk", "mount": "free", "visible_m": 22.0}, "Sign_Specials")
	Casino.prop(props, "brass_goblets", Vector3(bx + 0.02, y, z0 + 0.9), 0.4)
	Casino.prop(props, "wine_bottles_01", Vector3(bw - 0.45, fy + 1.02, z0 + 0.95), PI * 0.5)
	Casino.prop(props, "boombox", Vector3(bw - 0.40, fy + 1.02, z1 - 0.8), -PI * 0.5 + 0.2)
	Casino.prop(props, "Television_01", Vector3(bw - 0.45, fy + 1.02, z1 - 1.9), -PI * 0.5)
	Casino.prop(props, "pp_keg", Vector3(bw - 0.6, fy, z1 + 0.75), 0.3)
	Casino.prop(props, "pp_keg", Vector3(bw - 1.3, fy, z1 + 0.65), 1.2)
	for s: Dictionary in d.seats:
		if s.kind == "bar_stool":
			Casino.prop(props, "bar_chair_round_01", Vector3(s.x, fy, s.z), rng.randf() * 0.5, 1.0, 26.0)
	# The lounge in front of it
	for i in d.cocktail_tables.size():
		_table(r, k, Vector3(d.cocktail_tables[i][0], fy, d.cocktail_tables[i][1]), rng)
	var coats := {2: Color(0.10, 0.16, 0.20), 5: Color(0.24, 0.13, 0.05), 9: Color(0.30, 0.05, 0.06), 13: Color(0.10, 0.12, 0.07)}
	var ci := 0
	for s: Dictionary in d.seats:
		if s.kind == "lounge_chair":
			var yaw := deg_to_rad(float(s.yaw))
			_chair(r, Vector3(s.x, fy, s.z), yaw, ci)
			if coats.has(ci):
				Small.coat(r, Vector3(s.x, fy + 0.86, s.z) + Basis(Vector3.UP, yaw) * Vector3(0, 0, -0.27), yaw, coats[ci])
			ci += 1


# A pedestal table with a red lamp; what is on it is what the last people left.
static func _table(r: CasinoRoomMesh, k: LandmarkKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	r.lathe(p, PackedVector2Array([Vector2(0.27, 0), Vector2(0.27, 0.02), Vector2(0.06, 0.07), Vector2(0.035, 0.12), Vector2(0.035, 0.66), Vector2(0.10, 0.70)]), 14, "brass")
	r.lathe(p, PackedVector2Array([Vector2(0.40, 0.70), Vector2(0.42, 0.715), Vector2(0.42, 0.735), Vector2(0.40, 0.745), Vector2(0.001, 0.745)]), 24, "bar_top")
	r.lathe(p, PackedVector2Array([Vector2(0.424, 0.712), Vector2(0.424, 0.738)]), 24, "brass")
	var y := p.y + 0.746
	r.lathe(Vector3(p.x, y, p.z), PackedVector2Array([Vector2(0.05, 0), Vector2(0.05, 0.015), Vector2(0.012, 0.03), Vector2(0.012, 0.12)]), 10, "brass")
	r.lathe(Vector3(p.x, y + 0.10, p.z), PackedVector2Array([Vector2(0.085, 0), Vector2(0.05, 0.12), Vector2(0.03, 0.125)]), 12, "lamp_red")
	for i in 3:
		var a := TAU * i / 3.0 + rng.randf()
		var q := Vector3(p.x + sin(a) * 0.27, y, p.z + cos(a) * 0.27)
		var u := rng.randf()
		if u < 0.7:
			Small.coaster(r, q)
			Small.glass(r, q + Vector3.UP * 0.003, rng.randi() % 3, rng.randf_range(0.1, 0.8))
		else:
			Small.ashtray(r, q, rng)
	Shell.pool(r, p.x, p.y + 0.014, p.z, 1.5, Color(1.0, 0.28, 0.16, 0.10))
	k.cylinder(p, 0.40, 0.74, "", 10, true)


# A tub chair: tufted shell on brass legs. yaw = the way it faces.
static func _chair(r: CasinoRoomMesh, p: Vector3, yaw: float, i: int) -> void:
	var keep := r.frame
	r.frame = Transform3D(Basis(Vector3.UP, yaw), p)
	r.col = [Color(1.0, 1.0, 1.0), Color(0.12, 3.2, 2.4), Color(1.0, 1.0, 1.0)][i % 3]
	r.lathe(Vector3(0, 0, 0.0), PackedVector2Array([Vector2(0.30, 0.18), Vector2(0.315, 0.40), Vector2(0.27, 0.45), Vector2(0.001, 0.47)]), 18, "tufted")
	r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.315, 0.38), Vector2(0.345, 0.62), Vector2(0.36, 0.80), Vector2(0.335, 0.86)]), 14, "tufted", PI - 1.75, PI + 1.75)
	r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.255, 0.44), Vector2(0.275, 0.62), Vector2(0.285, 0.80), Vector2(0.335, 0.86)]), 14, "tufted", PI - 1.75, PI + 1.75, true)
	for e: float in [PI - 1.75, PI + 1.75]:   # arm ends
		var dr := Vector3(sin(e), 0, cos(e))
		r.tube(PackedVector3Array([dr * 0.29 + Vector3.UP * 0.40, dr * 0.31 + Vector3.UP * 0.62, dr * 0.32 + Vector3.UP * 0.80]), 0.045, "tufted", 7)
	r.col = Color.WHITE
	for q: Vector2 in [Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(0.2, 0.2), Vector2(-0.2, 0.2)]:
		r.tube(PackedVector3Array([Vector3(q.x * 1.15, 0, q.y * 1.15), Vector3(q.x, 0.2, q.y)]), 0.014, "brass", 5)
	r.frame = keep
