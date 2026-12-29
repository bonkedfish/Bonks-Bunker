# ParkPlayground - D-227 play equipment for town parks, twenty years after the last whistle: a big climbing house with towers, roofs, bridge and three kinds of slide, a small one for little
# children, swings, a rope dome, a merry-go-round, spring riders, a see-saw, and the poured rubber ground under it. Decks, ramps and chutes are solid: a player can go up and slide down.
# Pieces of the place builder (zone "out", y 0 = ground, front = -z). Depends on: PlaceMesh, park_shapes.gd.
extends RefCounted

const Shapes := preload("res://tools/landmarks/parks/park_shapes.gd")
const POST := Color(0.13, 0.25, 0.36)
const DECK := Color(0.17, 0.16, 0.15)
const YELLOW := Color(0.62, 0.46, 0.13)
const RED := Color(0.50, 0.15, 0.10)
const GREEN := Color(0.20, 0.34, 0.17)
const TAN := Color(0.52, 0.45, 0.33)
const RAIL := Color(0.15, 0.27, 0.38)


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"play_house": _big(r)
		"play_small": _small(r)
		"swings": _swings(r, o)
		"play_dome": _dome(r)
		"play_spinner": _spinner(r)
		"play_rider": _rider(r, o)
		"play_seesaw": _seesaw(r)
		"play_ground": _ground(r, o)
		_: return false
	return true


# ---- shared parts
static func _post(r: PlaceMesh, x: float, z: float, h: float) -> void:
	r.vary(POST, 0.08)
	r.pipe(Vector3(x, -0.3, z), Vector3(x, h, z), 0.057, "paint", 10)
	r.vary(TAN, 0.1)
	r.turned(Vector3(x, h, z), [[0.064, -0.02], [0.062, 0.03], [0.035, 0.06], [0.0, 0.065]], "plastic", 10)
	r.solid(Vector3(x, h * 0.5, z), Vector3(0.12, h, 0.12))


static func _deck(r: PlaceMesh, x: float, z: float, y: float, w := 1.2, d := 1.2) -> void:   # punched steel in a rim, dipped in rubber
	r.vary(DECK, 0.1)
	r.box(Vector3(x - w * 0.5 + 0.03, y - 0.05, z - d * 0.5 + 0.03), Vector3(x + w * 0.5 - 0.03, y, z + d * 0.5 - 0.03), "rubber")
	for i in 5:  # the slots
		for k in 5:
			r.tint(0.012)
			r.level([x - w * 0.36 + i * w * 0.18 - 0.05, z - d * 0.36 + k * d * 0.18 - 0.018, x - w * 0.36 + i * w * 0.18 + 0.05, z - d * 0.36 + k * d * 0.18 + 0.018], y + 0.002, "rubber")
	r.solid(Vector3(x, y - 0.08, z), Vector3(w, 0.16, d))


# A barrier between two posts: kind "bars", "panel" (roto-moulded with round holes), "bubble" (a dome window), "shop" (counter).
static func _guard(r: PlaceMesh, a: Vector3, b: Vector3, kind: String) -> void:
	var m := (a + b) * 0.5
	var w := a.distance_to(b) - 0.14
	var yaw := rad_to_deg(atan2(-(b - a).z, (b - a).x))
	r.push(m, yaw)
	match kind:
		"bars":
			r.vary(RAIL, 0.1)
			for y: float in [0.14, 0.96]:
				r.pipe(Vector3(-w * 0.5, y, 0), Vector3(w * 0.5, y, 0), 0.02, "paint", 6)
			for i in 8:
				if r.rng.randf() < 0.07:
					continue
				var x := -w * 0.5 + w * (i + 0.5) / 8.0
				r.pipe(Vector3(x, 0.14, 0), Vector3(x + (r.rng.randf_range(-0.05, 0.05) if r.rng.randf() < 0.15 else 0.0), 0.96, 0), 0.013, "paint", 5)
		"bubble":
			r.vary(TAN, 0.06)
			r.soft(Vector3(0, 0.54, 0), Vector3(w, 0.86, 0.035), 0.012, "plastic")
			r.tint(0.10, 0.12, 0.12)
			r.push(Vector3(0, 0.56, 0.02), 0, 90)
			r.turned(Vector3.ZERO, [[0.27, 0.0], [0.25, 0.08], [0.18, 0.15], [0.09, 0.185], [0.0, 0.19]], "glass_dark", 14)
			r.pop()
		"shop":
			r.vary(GREEN, 0.06)
			r.soft(Vector3(0, 0.36, 0), Vector3(w, 0.56, 0.035), 0.012, "plastic")
			r.vary(TAN, 0.06)
			r.soft(Vector3(0, 0.66, -0.08), Vector3(w, 0.04, 0.3), 0.015, "plastic")
		_:
			var c: Color = [GREEN, RED, YELLOW][r.rng.randi() % 3]
			r.vary(c, 0.08)
			r.soft(Vector3(0, 0.54, 0), Vector3(w, 0.86, 0.035), 0.012, "plastic")
			r.vary(TAN, 0.06)
			for i in 3:
				r.push(Vector3((i - 1) * w * 0.3, 0.6 - absf(i - 1) * 0.18, 0), 0, 90)
				r.turned(Vector3(0, -0.03, 0), [[0.09, 0.0], [0.1, 0.008], [0.1, 0.052], [0.09, 0.06], [0.0, 0.06]], "plastic", 12)
				r.pop()
	r.solid(Vector3(0, 0.52, 0), Vector3(w, 0.95, 0.06))
	r.pop()


static func _roof(r: PlaceMesh, x: float, z: float, y: float, c: Color, w := 1.75, hole := false) -> void:   # a pyramid of moulded plastic with a rolled edge
	var h := w * 0.5
	var top := Vector3(x, y + 0.75, z)
	var q := [Vector3(x - h, y, z - h), Vector3(x + h, y, z - h), Vector3(x + h, y, z + h), Vector3(x - h, y, z + h)]
	for i in 4:
		if hole and i == 1:
			continue
		var a: Vector3 = q[i]
		var b: Vector3 = q[(i + 1) % 4]
		r.vary(c, 0.07)
		var m1 := a.lerp(top, 0.55) + Vector3(0, 0.05, 0)
		var m2 := b.lerp(top, 0.55) + Vector3(0, 0.05, 0)
		r.face([b, a, m1, m2], "plastic", true)
		r.face([m2, m1, top], "plastic", true)
		r.vary(c.darkened(0.12), 0.05)
		r.pipe(a, b, 0.035, "plastic", 7)
		r.pipe(a, top, 0.022, "plastic", 5)


# A sweep of slide: centre line pts, half width, rim height.
static func _slide(r: PlaceMesh, pts: PackedVector3Array, half: float, rim: float, c: Color) -> void:
	r.vary(c, 0.05)
	var prof := PackedVector2Array([Vector2(-half - 0.05, rim - 0.03), Vector2(-half - 0.02, rim), Vector2(-half, rim - 0.02), Vector2(-half + 0.03, 0.05), Vector2(-half + 0.1, 0.0),
		Vector2(0, -0.012), Vector2(half - 0.1, 0.0), Vector2(half - 0.03, 0.05), Vector2(half, rim - 0.02), Vector2(half + 0.02, rim), Vector2(half + 0.05, rim - 0.03)])
	Shapes.sweep(r, pts, prof, "plastic", true)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := b - a
		var flat := Vector2(d.x, d.z).length()
		var xf := Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -atan2(d.y, flat)), (a + b) * 0.5 - Vector3(0, 0.05, 0))
		r.k.box_xf(r.frame * xf, Vector3(half * 2.0, 0.08, d.length() + 0.04), "", true)


static func _stairs(r: PlaceMesh, from: Vector3, dir: Vector3, h: float, w := 0.95) -> void:   # from = foot; rubber treads between two stringers with rails; a ramp to walk on
	var n := maxi(2, roundi(h / 0.2))
	var run := n * 0.26
	var yaw := rad_to_deg(atan2(-dir.x, -dir.z))
	r.push(from, yaw)
	for i in n:
		r.vary(DECK, 0.1)
		r.box(Vector3(-w * 0.5, h * (i + 1) / n - 0.05, -0.26 * i - 0.28), Vector3(w * 0.5, h * (i + 1) / n, -0.26 * i), "rubber")
	for s: float in [-1.0, 1.0]:
		r.vary(RAIL, 0.08)
		r.face([Vector3(s * w * 0.5, -0.02, 0.02), Vector3(s * w * 0.5, h - 0.02, -run), Vector3(s * w * 0.5, h - 0.24, -run), Vector3(s * w * 0.5, -0.24, 0.02)], "paint", true)
		r.pipe(Vector3(s * w * 0.5, 0.0, 0.05), Vector3(s * w * 0.5, 0.85, 0.05), 0.02, "paint", 6)
		r.pipe(Vector3(s * w * 0.5, 0.85, 0.05), Vector3(s * w * 0.5, h + 0.85, -run), 0.02, "paint", 6)
		r.pipe(Vector3(s * w * 0.5, 0.45, 0.05), Vector3(s * w * 0.5, h + 0.45, -run), 0.014, "paint", 5)
		r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, atan2(h, run)), Vector3(s * w * 0.5, h * 0.5 + 0.45, -run * 0.5)), Vector3(0.05, 0.8, Vector2(h, run).length()), "", true)
	var L := Vector2(h, run).length()
	r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, atan2(h, run)), Vector3(0, h * 0.5 - 0.045, -run * 0.5 - 0.02)), Vector3(w, 0.09, L + 0.1), "", true)
	r.pop()


# ---- the big house: three towers in a row along x, a bridge, 9 x 7 m
static func _big(r: PlaceMesh) -> void:
	var hs := {Vector2(-3.6, 0): 1.4, Vector2(-2.4, 0): 1.4, Vector2(1.2, 0): 1.4, Vector2(2.4, 0): 1.8, Vector2(2.4, -1.2): 2.2, Vector2(-3.6, 1.2): 1.0}
	for q: Vector2 in hs:
		_deck(r, q.x, q.y, hs[q])
	var posts := {}
	for q: Vector2 in hs:
		for c: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(0.6, 0.6), Vector2(-0.6, 0.6)]:
			posts[(q + c).snapped(Vector2(0.01, 0.01))] = maxf(posts.get((q + c).snapped(Vector2(0.01, 0.01)), 0.0), float(hs[q]) + 1.15)
	for q: Vector2 in [Vector2(-3.6, 0), Vector2(2.4, -1.2), Vector2(1.2, 0)]:
		for c: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(0.6, 0.6), Vector2(-0.6, 0.6)]:
			posts[(q + c).snapped(Vector2(0.01, 0.01))] = float(hs[q]) + 2.05
	for p: Vector2 in posts:
		_post(r, p.x, p.y, posts[p])
	_roof(r, -3.6, 0.0, 3.45, GREEN)
	_roof(r, 2.4, -1.2, 4.25, RED)
	_roof(r, 1.2, 0.0, 3.45, GREEN, 1.7, true)
	# bridge of planks on chains between the towers, a little askew: from x -1.8 to 0.6 at 1.4
	for i in 9:
		var t := (i + 0.5) / 9.0
		var y := 1.4 - sin(t * PI) * 0.16
		if i != 5:
			r.vary(DECK, 0.12)
			r.bx(Vector3(lerpf(-1.8, 0.6, t), y - 0.03, 0), Vector3(0.23, 0.05, 1.0), "rubber", 0, 0, r.rng.randf_range(-3, 3) + cos(t * PI) * -10.0)
	for s: float in [-0.52, 0.52]:
		r.vary(Color(0.34, 0.32, 0.29), 0.1)
		r.tube(r.swag(Vector3(-1.8, 1.4, s), Vector3(0.6, 1.4, s), 0.17, 8), 0.02, "chrome", 5)
		r.tube(r.swag(Vector3(-1.8, 2.3, s), Vector3(0.6, 2.3, s), 0.15, 8), 0.024, "paint", 6)
		for i in 8:
			var x := lerpf(-1.65, 0.45, i / 7.0)
			r.pipe(Vector3(x, 1.27, s), Vector3(x, 2.17, s), 0.009, "chrome", 4)
		r.solid(Vector3(-0.6, 1.8, s), Vector3(2.4, 0.95, 0.05))
	r.solid(Vector3(-0.6, 1.24, 0), Vector3(2.4, 0.12, 1.04))
	# guards
	for g: Array in [[-4.2, -0.6, -3.0, -0.6, 1.4, "bubble"], [-4.2, 0.6, -4.2, -0.6, 1.4, "bars"], [-3.0, -0.6, -1.8, -0.6, 1.4, "panel"], [-3.0, 0.6, -1.8, 0.6, 1.4, "bars"], [-4.2, 1.8, -4.2, 0.6, 1.0, "shop"], [-3.0, 0.6, -3.0, 1.8, 1.0, "bars"],
			[0.6, 0.6, 1.8, 0.6, 1.4, "panel"], [1.8, -0.6, 1.8, -1.8, 2.2, "bars"], [3.0, -1.8, 3.0, -0.6, 2.2, "bubble"], [3.0, 0.6, 3.0, -0.6, 1.8, "bars"]]:
		_guard(r, Vector3(g[0], g[4], g[1]), Vector3(g[2], g[4], g[3]), g[5])
	_stairs(r, Vector3(-3.6, 0, 1.8 + 5 * 0.26), Vector3(0, 0, -1), 1.0)
	# a wave slide from the low deck's neighbour, a double one from 1.8, the closed spiral from 2.2
	var wave := PackedVector3Array()
	for i in 15:
		var t := i / 14.0
		wave.append(Vector3(1.2, lerpf(1.42, 0.32, t) + sin(t * TAU * 1.5) * 0.09 * (1.0 - t * 0.6), -0.62 - 2.9 * t))
	wave.append(Vector3(1.2, 0.29, -3.85))
	_slide(r, wave, 0.27, 0.2, YELLOW)
	for s: float in [-0.3, 0.3]:
		var p := PackedVector3Array()
		for i in 12:
			var t := i / 11.0
			p.append(Vector3(2.4 + s, lerpf(1.82, 0.34, smoothstep(-0.06, 1.0, t)), 0.62 + 3.2 * t))
		p.append(Vector3(2.4 + s, 0.31, 4.25))
		_slide(r, p, 0.25, 0.17, RED)
	var spiral := PackedVector3Array()
	for i in 30:
		var t := i / 29.0
		var a := t * TAU * 1.15
		spiral.append(Vector3(4.1 + 1.1 * -sin(a + PI / 2) + 0.0, lerpf(2.62, 0.78, t), -1.2 - 1.1 * cos(a + PI / 2)))
	spiral.insert(0, Vector3(3.0, 2.66, -1.2))
	r.vary(YELLOW, 0.05)
	var ring := PackedVector2Array()
	for i in 15:
		ring.append(Vector2(sin(TAU * i / 14.0), -cos(TAU * i / 14.0)) * 0.4)
	Shapes.sweep(r, spiral, ring, "plastic", true)
	for i in range(3, spiral.size(), 4):  # the flanges it is bolted together with
		var d := (spiral[mini(i + 1, spiral.size() - 1)] - spiral[i - 1]).normalized()
		r.vary(YELLOW.darkened(0.2), 0.05)
		r.ring(spiral[i], 0.415, 0.022, "plastic", 16, Basis(Quaternion(Vector3.UP, d)))
	for i in range(0, spiral.size() - 1):
		var d := spiral[i + 1] - spiral[i]
		r.k.box_xf(r.frame * Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -atan2(d.y, Vector2(d.x, d.z).length())), (spiral[i] + spiral[i + 1]) * 0.5 - Vector3(0, 0.42, 0)), Vector3(0.7, 0.08, d.length() + 0.05), "", true)
	r.vary(POST, 0.08)
	r.pipe(Vector3(4.1, -0.2, -1.2), Vector3(4.1, 2.9, -1.2), 0.08, "paint", 10)
	r.solid(Vector3(4.1, 1.4, -1.2), Vector3(0.18, 2.8, 0.18))
	# a climbing wall up to the low towers' back, a net, a fireman's pole
	r.push(Vector3(-2.4, 0, -0.66), 0, 14)
	r.vary(TAN, 0.05)
	r.soft(Vector3(0, 0.68, -0.18), Vector3(1.1, 1.5, 0.05), 0.02, "plastic")
	for i in 13:
		r.vary([RED, YELLOW, GREEN, POST][i % 4], 0.1)
		r.soft(Vector3(r.rng.randf_range(-0.42, 0.42), 0.14 + i * 0.1, -0.225), Vector3(r.rng.randf_range(0.07, 0.13), r.rng.randf_range(0.05, 0.09), 0.06), 0.02, "plastic", 0, 0, r.rng.randf_range(0, 90))
	r.pop()
	r.solid(Vector3(-2.4, 0.7, -0.88), Vector3(1.1, 1.4, 0.2))
	var rope := Color(0.30, 0.27, 0.21)
	for i in 5:
		r.vary(rope, 0.1)
		r.tube(PackedVector3Array([Vector3(3.05, 1.8 - 0.02, -0.5 + i * 0.25), Vector3(3.5, 0.9, -0.5 + i * 0.25 + (0.06 if i == 2 else 0.0)), Vector3(3.95, 0.02, -0.5 + i * 0.25)]), 0.011, "cloth", 5)
	for i in 6:
		var t := (i + 0.5) / 6.0
		r.vary(rope, 0.1)
		r.tube(r.swag(Vector3(lerpf(3.05, 3.95, t), lerpf(1.8, 0.02, t), -0.5), Vector3(lerpf(3.05, 3.95, t), lerpf(1.8, 0.02, t), 0.5), 0.03, 5), 0.011, "cloth", 5)
	r.vary(Color(0.55, 0.54, 0.50), 0.05)
	r.tube(PackedVector3Array([Vector3(-4.2, 2.75, 0.0), Vector3(-4.7, 2.75, 0.0), Vector3(-4.85, 2.6, 0.0), Vector3(-4.85, -0.2, 0.0)]), 0.021, "chrome", 8)


# ---- for the small ones: two low decks, a tunnel, a short slide, 4.6 x 3 m
static func _small(r: PlaceMesh) -> void:
	for x: float in [-1.5, 1.5]:
		_deck(r, x, 0, 0.62)
		for c: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(0.6, 0.6), Vector2(-0.6, 0.6)]:
			_post(r, x + c.x, c.y, 2.5 if x < 0.0 else 1.7)
	_roof(r, -1.5, 0, 2.4, RED, 1.65)
	r.vary(YELLOW, 0.05)
	var tunnel := PackedVector2Array()
	for i in 17:
		tunnel.append(Vector2(sin(TAU * i / 16.0), -cos(TAU * i / 16.0)) * 0.44)
	Shapes.sweep(r, PackedVector3Array([Vector3(-0.92, 1.06, 0), Vector3(-0.3, 1.06, 0), Vector3(0.3, 1.06, 0), Vector3(0.92, 1.06, 0)]), tunnel, "plastic", true)
	for x: float in [-0.9, 0.0, 0.9]:
		r.ring(Vector3(x, 1.06, 0), 0.455, 0.03, "plastic", 18, Basis(Vector3.BACK, PI / 2))
	r.solid(Vector3(0, 0.58, 0), Vector3(1.8, 0.08, 0.7))
	for g: Array in [[-2.1, 0.6, -2.1, -0.6, "panel"], [-2.1, -0.6, -0.9, -0.6, "shop"], [0.9, 0.6, 2.1, 0.6, "bubble"]]:
		_guard(r, Vector3(g[0], 0.62, g[1]), Vector3(g[2], 0.62, g[3]), g[4])
	_stairs(r, Vector3(-1.5, 0, 0.6 + 3 * 0.26), Vector3(0, 0, -1), 0.62, 1.0)
	var p := PackedVector3Array()
	for i in 8:
		p.append(Vector3(2.12 + 1.35 * i / 7.0, lerpf(0.64, 0.2, smoothstep(0.0, 1.0, i / 7.0)), 0))
	p.append(Vector3(3.8, 0.18, 0))
	_slide(r, p, 0.25, 0.15, GREEN.lightened(0.08))
	_stairs(r, Vector3(1.5, 0, -0.6 - 3 * 0.26), Vector3(0, 0, 1), 0.62, 1.0)


# ---- swings: o.seats = ["belt", "bucket", "belt", "torn", "chair"]; along x
static func _swings(r: PlaceMesh, o: Dictionary) -> void:
	var seats: Array = o.get("seats", ["belt", "belt"])
	var bays := ceili(seats.size() / 2.0)
	var w := bays * 3.4
	var h := 2.5
	r.vary(POST, 0.06)
	r.pipe(Vector3(-w * 0.5 - 0.1, h, 0), Vector3(w * 0.5 + 0.1, h, 0), 0.045, "paint", 10, true)
	for i in bays + 1:
		var x := -w * 0.5 + i * 3.4
		for s: float in [-1.0, 1.0]:
			r.vary(POST, 0.08)
			r.pipe(Vector3(x, h, 0), Vector3(x, -0.2, s * 0.95), 0.036, "paint", 8)
			r.k.box_xf(r.frame * Transform3D(Basis(Vector3.RIGHT, -s * atan2(0.95, h)), Vector3(x, h * 0.5, s * 0.47)), Vector3(0.08, h * 1.05, 0.08), "", true)
	for i in seats.size():
		var x := -w * 0.5 + (i / 2) * 3.4 + (1.05 if i % 2 == 0 else 2.35)
		var kind := str(seats[i])
		var drift := r.rng.randf_range(-0.12, 0.12)
		var steel := Color(0.40, 0.37, 0.33)
		var y := 0.52 if kind != "bucket" else 0.62
		for s: float in [-1.0, 1.0]:
			if kind == "torn" and s > 0.0:  # one chain has let go and lies on the ground
				r.vary(steel, 0.1)
				r.tube(PackedVector3Array([Vector3(x + 0.24, h - 0.05, 0), Vector3(x + 0.24, h - 0.35, 0.01)]), 0.009, "chrome", 4)
				r.tube(PackedVector3Array([Vector3(x - 0.1, 0.09, 0.1), Vector3(x + 0.2, 0.02, 0.3), Vector3(x + 0.5, 0.02, 0.1), Vector3(x + 0.7, 0.02, 0.35)]), 0.009, "chrome", 4)
				continue
			r.vary(steel, 0.1)
			var a := Vector3(x + s * 0.24, h - 0.05, 0)
			var b := Vector3(x + s * 0.23, y, drift) if kind != "torn" else Vector3(x - 0.24, 0.42, 0.05)
			for k in 26:  # links, every other one turned
				var p := a.lerp(b, k / 26.0)
				var q := a.lerp(b, (k + 1.3) / 26.0)
				r.pipe(p, q, 0.011 if k % 2 == 0 else 0.006, "chrome", 4)
		r.tint(0.045, 0.045, 0.045)
		match kind:
			"bucket":
				r.vary(Color(0.13, 0.22, 0.32), 0.1)
				r.push(Vector3(x, y - 0.12, drift))
				r.turned(Vector3.ZERO, [[0.12, -0.12], [0.17, -0.05], [0.18, 0.1], [0.165, 0.12]], "rubber", 12)
				r.turned(Vector3.ZERO, [[0.165, 0.12], [0.15, 0.1], [0.14, -0.04], [0.0, -0.08]], "rubber", 12, true)
				r.pop()
			"chair":
				r.vary(YELLOW, 0.06)
				r.soft(Vector3(x, y, drift), Vector3(0.46, 0.05, 0.42), 0.02, "plastic")
				r.soft(Vector3(x, y + 0.36, drift + 0.2), Vector3(0.46, 0.72, 0.05), 0.02, "plastic", 0, 12)
			"torn":
				r.tube(PackedVector3Array([Vector3(x - 0.24, 0.42, 0.05), Vector3(x - 0.2, 0.2, 0.06), Vector3(x - 0.1, 0.06, 0.1)]), 0.03, "rubber", 6)
			_:
				Shapes.sweep(r, r.swag(Vector3(x - 0.23, y, drift), Vector3(x + 0.23, y, drift), 0.09, 8), PackedVector2Array([Vector2(-0.07, 0), Vector2(0.07, 0)]), "rubber", true)


# ---- a dome of steel tube, 3.6 m across
static func _dome(r: PlaceMesh) -> void:
	var R := 1.8
	var rows := [[0, 10], [32, 10], [58, 5], [90, 1]]
	var pts: Array = []
	for i in rows.size():
		var e := deg_to_rad(float(rows[i][0]))
		var n := int(rows[i][1])
		var row: Array = []
		for k in n:
			var a := TAU * (k + (0.5 if i == 1 else 0.0)) / n
			row.append(Vector3(cos(a) * cos(e) * R, sin(e) * R, sin(a) * cos(e) * R))
		pts.append(row)
	var bars: Array = []
	for k in 10:
		bars.append([pts[0][k], pts[1][k]])
		bars.append([pts[0][k], pts[1][(k + 9) % 10]])
		bars.append([pts[1][k], pts[1][(k + 1) % 10]])
		bars.append([pts[1][k], pts[2][int(round(k / 2.0)) % 5]])
	for k in 5:
		bars.append([pts[2][k], pts[2][(k + 1) % 5]])
		bars.append([pts[2][k], pts[3][0]])
	for b: Array in bars:
		if r.rng.randf() < 0.04:
			continue
		r.vary(RED if (b[0] as Vector3).y < 0.1 else YELLOW, 0.12)
		r.pipe(b[0], b[1], 0.02, "paint", 6)
	for row: Array in pts:
		for p: Vector3 in row:
			r.vary(Color(0.36, 0.33, 0.29), 0.1)
			r.soft(p, Vector3(0.09, 0.05, 0.09), 0.02, "paint")
	for k in 10:
		var p: Vector3 = pts[0][k]
		var q: Vector3 = pts[1][k]
		r.k.box_xf(r.frame * Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), (p + q) * 0.5), Vector3(0.05, p.distance_to(q), 0.05), "", true)


static func _spinner(r: PlaceMesh) -> void:   # the merry-go-round: plate, four bows; it leans, the bearing is gone
	r.push(Vector3(0, 0.18, 0), 25, 3.5, 2.0)
	r.vary(Color(0.36, 0.20, 0.13), 0.06)
	r.turned(Vector3.ZERO, [[0.2, -0.12], [1.18, -0.05], [1.22, -0.03], [1.22, 0.01], [1.18, 0.03], [0.0, 0.035]], "paint", 26)
	for i in 8:
		r.vary(Color(0.22, 0.21, 0.19), 0.1)
		r.push(Vector3.ZERO, i * 45)
		r.box(Vector3(-0.012, 0.03, 0.2), Vector3(0.012, 0.045, 1.14), "paint")
		r.pop()
	for i in 4:
		r.push(Vector3.ZERO, i * 90.0)
		r.vary(YELLOW, 0.08)
		r.tube(PackedVector3Array([Vector3(0, 0.02, 1.08), Vector3(0, 0.6, 1.1), Vector3(0, 0.78, 0.98), Vector3(0, 0.8, 0.6), Vector3(0, 0.76, 0.12), Vector3(0, 0.6, 0.05), Vector3(0, 0.02, 0.04)]), 0.021, "paint", 7)
		r.pop()
	r.pop()
	r.solid_round(Vector3(0, 0, 0), 1.15, 0.2)


static func _rider(r: PlaceMesh, o: Dictionary) -> void:   # an animal of two plastic boards on a coil spring: "horse" | "duck" | "truck"
	var kind := str(o.get("kind", "horse"))
	r.vary(Color(0.30, 0.27, 0.24), 0.05)
	var coil := PackedVector3Array()
	for i in 44:
		coil.append(Vector3(cos(i * 0.72) * 0.085, 0.02 + i * 0.0088, sin(i * 0.72) * 0.085))
	r.tube(coil, 0.014, "paint", 5)
	r.push(Vector3(0, 0.4, 0), 0, float(o.get("tilt", 6.0)))
	var c: Color = {"horse": RED, "duck": YELLOW, "truck": POST}.get(kind, RED)
	var side: Array = {"horse": [[-0.38, 0.0], [0.34, 0.0], [0.40, 0.22], [0.30, 0.34], [-0.08, 0.32], [-0.22, 0.44], [-0.24, 0.70], [-0.40, 0.72], [-0.56, 0.52], [-0.50, 0.44], [-0.36, 0.46], [-0.42, 0.2]],
		"duck": [[-0.3, 0.0], [0.3, 0.0], [0.46, 0.18], [0.5, 0.40], [0.2, 0.34], [-0.06, 0.32], [-0.14, 0.56], [-0.3, 0.68], [-0.44, 0.58], [-0.60, 0.50], [-0.44, 0.44], [-0.42, 0.2]],
		"truck": [[-0.5, 0.04], [0.5, 0.04], [0.5, 0.42], [0.1, 0.42], [0.1, 0.30], [-0.1, 0.30], [-0.16, 0.6], [-0.36, 0.6], [-0.42, 0.34], [-0.5, 0.32]]}.get(kind, [])
	for s: float in [-0.14, 0.14]:
		r.vary(c, 0.06)
		Shapes.board(r, side, s, 0.02, "plastic")
	r.tint(0.09, 0.09, 0.09)
	r.soft(Vector3(0, 0.33, 0.08), Vector3(0.3, 0.05, 0.3), 0.02, "plastic")
	r.vary(YELLOW if kind != "duck" else RED, 0.06)
	r.pipe(Vector3(-0.26, 0.5, -0.24), Vector3(0.26, 0.5, -0.24), 0.017, "plastic", 7, true)
	r.pipe(Vector3(-0.25, 0.1, -0.12), Vector3(0.25, 0.1, -0.12), 0.017, "plastic", 7, true)
	r.pop()
	r.solid(Vector3(0, 0.45, 0), Vector3(0.34, 0.9, 0.9))


static func _seesaw(r: PlaceMesh) -> void:
	r.vary(POST, 0.08)
	r.pipe(Vector3(0, -0.2, 0), Vector3(0, 0.52, 0), 0.06, "paint", 10)
	r.push(Vector3(0, 0.56, 0), 0, 0, 13)
	r.vary(GREEN, 0.06)
	r.pipe(Vector3(-1.75, 0, 0), Vector3(1.75, 0, 0), 0.05, "paint", 10, true)
	for s: float in [-1.0, 1.0]:
		r.vary(RED, 0.06)
		r.soft(Vector3(s * 1.6, 0.07, 0), Vector3(0.42, 0.05, 0.26), 0.02, "plastic")
		r.vary(YELLOW, 0.06)
		r.tube(PackedVector3Array([Vector3(s * 1.28, 0.04, -0.17), Vector3(s * 1.27, 0.32, -0.15), Vector3(s * 1.27, 0.36, 0.0), Vector3(s * 1.27, 0.32, 0.15), Vector3(s * 1.28, 0.04, 0.17)]), 0.016, "paint", 6)
	r.pop()
	r.solid(Vector3(0, 0.4, 0), Vector3(3.0, 0.5, 0.2))


# The poured ground: rounded patches of faded rubber granules [cx, cz, rx, rz, colour index], worn through under the swings, in a concrete rim.
static func _ground(r: PlaceMesh, o: Dictionary) -> void:
	var cols := [Color(0.20, 0.28, 0.33), Color(0.25, 0.34, 0.22), Color(0.44, 0.35, 0.22), Color(0.20, 0.19, 0.18)]
	var n := 0
	for q: Array in o.patches:
		var y := 0.045 + n * 0.004
		r.vary(cols[int(q[4])], 0.05)
		Shapes.blob(r, Vector3(q[0], y, q[1]), float(q[2]), float(q[3]), float(q[5]) if q.size() > 5 else 2.0, "stucco")
		n += 1
	var g: Array = o.patches[0]   # solid as drawn, as good as boxes can
	for f: Array in [[0.80, 0.965], [0.94, 0.80]]:
		r.solid(Vector3(g[0], -0.1775, g[1]), Vector3(float(g[2]) * f[0] * 2.0, 0.445, float(g[3]) * f[1] * 2.0))
	for q: Array in o.get("rim", []):   # [cx, cz, rx, rz, power]
		r.vary(Color(0.52, 0.50, 0.45), 0.06)
		Shapes.kerb(r, Vector3(q[0], 0.0, q[1]), float(q[2]), float(q[3]), float(q[4]), 0.16, 0.10)
	for i in int(o.get("scars", 10)):
		var q: Array = o.patches[0]
		var a := r.rng.randf() * TAU
		var d := r.rng.randf_range(0.1, 0.8)
		r.mark(Vector3(float(q[0]) + cos(a) * d * float(q[2]), 0.045 + n * 0.004, float(q[1]) + sin(a) * d * float(q[3])), Vector3.UP, r.rng.randf_range(0.8, 2.6), r.rng.randf_range(0.8, 2.6), [6, 14, 10, 6, 13][i % 5], r.rng.randf() * 360)
