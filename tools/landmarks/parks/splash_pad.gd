# ParkSplashPad - D-227 a town splash pad: a round of coloured concrete with drains, arches, flowers, a tipping bucket, a cannon and ground jets on painted posts, the button that starts it, and one
# post that still drips into a puddle. Dry otherwise: scale lines, leaves in the drain. Piece "splash_pad" of the place builder (zone "out", y 0 = ground).
# Depends on: PlaceMesh, park_shapes.gd.
extends RefCounted

const Shapes := preload("res://tools/landmarks/parks/park_shapes.gd")
const BLUE := Color(0.12, 0.30, 0.42)
const YELLOW := Color(0.60, 0.46, 0.12)
const RED := Color(0.50, 0.15, 0.10)
const GREEN := Color(0.18, 0.36, 0.20)
const TEAL := Color(0.12, 0.36, 0.36)
const Y := 0.06


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	if name != "splash_pad":
		return false
	_pad(r, float(o.get("r", 8.5)))
	_arch(r, Vector3(-4.2, Y, -2.6), 28.0, 2.5, 2.6, BLUE)
	_arch(r, Vector3(-2.9, Y, -3.4), 28.0, 2.1, 2.2, TEAL)
	_arch(r, Vector3(-1.7, Y, -4.1), 28.0, 1.7, 1.8, GREEN)
	_flower(r, Vector3(3.9, Y, -3.3), 2.9, YELLOW, RED)
	_flower(r, Vector3(5.1, Y, -1.4), 2.2, RED, YELLOW)
	_buckets(r, Vector3(2.6, Y, 3.6))
	_cannon(r, Vector3(-4.4, Y, 3.7), 140.0)
	_hoop(r, Vector3(-0.6, Y, 0.4))
	_drip(r, Vector3(-1.4, Y, 5.6))
	_button(r, Vector3(-7.4, Y, 0.6))
	for i in 9:   # jets in the ground
		var a := TAU * i / 9.0
		r.vary(Color(0.38, 0.35, 0.30), 0.1)
		r.turned(Vector3(cos(a) * 1.9 + 0.4, Y, sin(a) * 1.9 + 0.2), [[0.085, 0.0], [0.08, 0.008], [0.03, 0.01], [0.022, 0.004], [0.0, 0.004]], "chrome", 10)
	return true


static func _pad(r: PlaceMesh, R: float) -> void:
	r.vary(Color(0.50, 0.49, 0.45), 0.03)
	Shapes.blob(r, Vector3(0, Y - 0.012, 0), R, R, 2.0, "concrete", 72)
	Shapes.kerb(r, Vector3.ZERO, R - 0.02, R - 0.02, 2.0, 0.5, Y - 0.010, "concrete", 72)
	# colour laid into it: rings and stepping dots, bleached
	var rings := [[R * 0.93, R * 0.80, BLUE.lerp(Color(0.5, 0.49, 0.45), 0.45)], [R * 0.52, R * 0.40, TEAL.lerp(Color(0.5, 0.49, 0.45), 0.4)], [R * 0.22, 0.0, YELLOW.lerp(Color(0.5, 0.49, 0.45), 0.4)]]
	var s := r.st("concrete")
	for q: Array in rings:
		r.vary(q[2], 0.04)
		for i in 48:
			var a0 := TAU * i / 48.0
			var a1 := TAU * (i + 1) / 48.0
			var u := Vector3(cos(a0), 0, sin(a0))
			var v := Vector3(cos(a1), 0, sin(a1))
			var y := Vector3(0, Y - 0.008, 0)
			r._poly(s, [u * float(q[1]) + y, u * float(q[0]) + y, v * float(q[0]) + y, v * float(q[1]) + y], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], "concrete")
	for i in 11:
		var a := 0.5 + i * 0.36
		r.vary([RED, YELLOW, GREEN][i % 3].lerp(Color(0.5, 0.49, 0.45), 0.35), 0.05)
		Shapes.blob(r, Vector3(cos(a) * R * 0.67, Y - 0.006, sin(a) * R * 0.67), 0.34, 0.34, 2.0, "concrete")
	# drains with last autumn's leaves in them
	for x: float in [-0.9, 0.9]:
		r.vary(Color(0.30, 0.29, 0.27), 0.05)
		r.box(Vector3(x - 0.32, Y - 0.03, 2.2), Vector3(x + 0.32, Y - 0.002, 2.84), "iron")
		for k in 9:
			r.tint(0.01)
			r.level([x - 0.27 + k * 0.062, 2.25, x - 0.245 + k * 0.062, 2.79], Y, "rubber")
	for i in 16:
		r.mark(Vector3(r.rng.randf_range(-R, R) * 0.62, Y - 0.004, r.rng.randf_range(-R, R) * 0.62), Vector3.UP, r.rng.randf_range(1.4, 3.6), r.rng.randf_range(1.4, 3.6), [14, 6, 10, 0, 6, 14, 1, 13][i % 8], r.rng.randf() * 360)
	r.solid(Vector3(0, -0.176, 0), Vector3(R * 1.44, 0.448, R * 1.44))
	for q: Array in [[-R * 0.95, -R * 0.36, -R * 0.72, R * 0.36], [R * 0.72, -R * 0.36, R * 0.95, R * 0.36], [-R * 0.36, -R * 0.95, R * 0.36, -R * 0.72], [-R * 0.36, R * 0.72, R * 0.36, R * 0.95]]:
		r.solid(Vector3((float(q[0]) + float(q[2])) * 0.5, -0.176, (float(q[1]) + float(q[3])) * 0.5), Vector3(float(q[2]) - float(q[0]), 0.448, float(q[3]) - float(q[1])))


static func _foot(r: PlaceMesh, p: Vector3, c: Color, rad := 0.055) -> void:   # the bolted plate
	r.vary(c.darkened(0.15), 0.06)
	r.turned(p, [[rad * 2.6, 0.0], [rad * 2.6, 0.014], [rad * 1.4, 0.03], [rad, 0.09]], "paint", 14)
	for i in 4:
		r.vary(Color(0.30, 0.20, 0.13), 0.1)
		r.turned(p + Vector3(cos(i * PI / 2 + 0.7), 0, sin(i * PI / 2 + 0.7)) * rad * 2.1 + Vector3(0, 0.014, 0), [[0.012, 0.0], [0.012, 0.014], [0.0, 0.016]], "iron", 6)


static func _arch(r: PlaceMesh, at: Vector3, yaw: float, w: float, h: float, c: Color) -> void:
	r.push(at, yaw)
	var p := PackedVector3Array()
	for i in 25:
		var a := PI * i / 24.0
		p.append(Vector3(-cos(a) * w * 0.5, sin(a) * h, 0))
	r.vary(c, 0.05)
	r.tube(p, 0.055, "paint", 10)
	for i in range(4, 21, 4):  # nozzles look down
		r.vary(Color(0.42, 0.38, 0.32), 0.1)
		r.pipe(p[i], p[i] - Vector3(0, 0.1, 0), 0.02, "chrome", 7, true)
	for s: float in [-1.0, 1.0]:
		_foot(r, Vector3(s * w * 0.5, 0, 0), c)
		r.solid(Vector3(s * w * 0.5, 0.9, 0), Vector3(0.13, 1.8, 0.13))
	r.pop()


static func _flower(r: PlaceMesh, at: Vector3, h: float, petals: Color, heart: Color) -> void:
	r.push(at, r.rng.randf_range(0, 360), 0, r.rng.randf_range(-2.5, 2.5))
	_foot(r, Vector3.ZERO, GREEN)
	r.vary(GREEN, 0.06)
	r.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.02, h * 0.4, 0), Vector3(-0.05, h * 0.75, 0), Vector3(0, h, 0)]), 0.05, "paint", 10)
	for i in 2:
		r.vary(GREEN.lightened(0.05), 0.06)
		var y := h * (0.34 + 0.2 * i)
		var s := -1.0 if i == 0 else 1.0
		r.face([Vector3(0, y, 0), Vector3(s * 0.28, y + 0.12, 0.10), Vector3(s * 0.6, y + 0.32, 0), Vector3(s * 0.26, y + 0.22, -0.10)], "plastic", true)
	r.push(Vector3(0, h, 0), 0, 16)
	for i in 7:
		if i == 3 and h > 2.5:
			continue   # a petal is gone
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var e := Vector3(-sin(a), 0, cos(a))
		r.vary(petals, 0.08)
		r.face([d * 0.16 - e * 0.09, d * 0.16 + e * 0.09, d * 0.5 + e * 0.2 + Vector3(0, 0.05, 0), d * 0.72 + Vector3(0, -0.02, 0), d * 0.5 - e * 0.2 + Vector3(0, 0.05, 0)], "plastic", true)
	r.vary(heart, 0.06)
	r.turned(Vector3(0, -0.05, 0), [[0.05, -0.03], [0.2, 0.02], [0.21, 0.07], [0.12, 0.14], [0.0, 0.16]], "plastic", 14)
	r.pop()
	r.pop()
	r.solid(at + Vector3(0, h * 0.5, 0), Vector3(0.14, h, 0.14))


static func _buckets(r: PlaceMesh, at: Vector3) -> void:   # three buckets on a tall frame that filled and tipped; one hangs by a pin
	r.push(at, -35)
	for s: float in [-1.0, 1.0]:
		_foot(r, Vector3(s * 1.3, 0, 0), RED, 0.07)
		r.vary(RED, 0.05)
		r.pipe(Vector3(s * 1.3, 0, 0), Vector3(s * 1.3, 3.5, 0), 0.07, "paint", 12, true)
		r.solid(Vector3(s * 1.3, 1.75, 0), Vector3(0.18, 3.5, 0.18))
	r.vary(RED, 0.05)
	r.tube(PackedVector3Array([Vector3(-1.3, 3.5, 0), Vector3(0, 3.72, 0), Vector3(1.3, 3.5, 0)]), 0.06, "paint", 10)
	for i in 3:
		var x := -0.85 + i * 0.85
		r.push(Vector3(x, 3.22 - absf(i - 1) * 0.05, 0), 0, [18.0, -9.0, 118.0][i], [0.0, 3.0, 14.0][i])
		r.vary([BLUE, YELLOW, GREEN][i], 0.06)
		r.turned(Vector3(0, -0.52, 0), [[0.0, 0.0], [0.17, 0.0], [0.27, 0.48], [0.29, 0.50]], "plastic", 14)
		r.turned(Vector3(0, -0.52, 0), [[0.29, 0.50], [0.26, 0.48], [0.16, 0.02], [0.0, 0.02]], "plastic", 14, true)
		r.pop()
		r.vary(Color(0.4, 0.36, 0.3), 0.1)
		r.pipe(Vector3(x - 0.33, 3.22, 0), Vector3(x + 0.33, 3.22, 0), 0.016, "chrome", 6)
		r.pipe(Vector3(x, 3.62, 0), Vector3(x, 3.3, 0), 0.02, "paint", 6)
	r.pop()


static func _cannon(r: PlaceMesh, at: Vector3, yaw: float) -> void:
	r.push(at, yaw)
	_foot(r, Vector3.ZERO, BLUE, 0.07)
	r.vary(BLUE, 0.05)
	r.pipe(Vector3.ZERO, Vector3(0, 0.95, 0), 0.07, "paint", 12)
	r.push(Vector3(0, 1.05, 0), 0, 12)
	r.vary(YELLOW, 0.05)
	r.push(Vector3(0, 0, 0.3), 0, -90)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.11, 0.02], [0.13, 0.2], [0.09, 0.34], [0.075, 0.7], [0.1, 0.72], [0.1, 0.8], [0.06, 0.8], [0.05, 0.5]], "plastic", 16)
	r.pop()
	r.vary(RED, 0.05)
	for s: float in [-1.0, 1.0]:
		r.tube(PackedVector3Array([Vector3(s * 0.1, 0.02, 0.2), Vector3(s * 0.24, 0.04, 0.32), Vector3(s * 0.24, 0.05, 0.5)]), 0.016, "paint", 6)
	r.pop()
	r.pop()
	r.solid(at + Vector3(0, 0.65, 0), Vector3(0.3, 1.3, 0.3))


static func _hoop(r: PlaceMesh, at: Vector3) -> void:   # a standing ring to run through
	r.push(at, 62)
	r.vary(YELLOW, 0.05)
	r.ring(Vector3(0, 1.12, 0), 1.08, 0.06, "paint", 40, Basis(Vector3.RIGHT, PI / 2), 10)
	_foot(r, Vector3.ZERO, YELLOW, 0.07)
	for i in 9:
		var a := deg_to_rad(20.0 * i + 10)
		r.vary(Color(0.42, 0.38, 0.32), 0.1)
		r.pipe(Vector3(cos(a) * 1.03, 1.12 + sin(a) * 1.03, 0), Vector3(cos(a) * 0.96, 1.12 + sin(a) * 0.96, 0), 0.016, "chrome", 6, true)
	for s: float in [-1.0, 1.0]:
		r.solid(Vector3(s * 1.05, 1.1, 0), Vector3(0.13, 1.2, 0.13))
	r.pop()


static func _drip(r: PlaceMesh, at: Vector3) -> void:   # the last post with water in it: green below the nozzle, a puddle, somebody's cups
	r.push(at, 200)
	_foot(r, Vector3.ZERO, TEAL)
	r.vary(TEAL, 0.05)
	r.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 1.3, 0), Vector3(0, 1.62, -0.08), Vector3(0, 1.75, -0.3), Vector3(0, 1.66, -0.52)]), 0.05, "paint", 10)
	r.vary(Color(0.42, 0.38, 0.32), 0.1)
	r.pipe(Vector3(0, 1.68, -0.5), Vector3(0, 1.57, -0.58), 0.026, "chrome", 8, true)
	r.tint(0.05, 0.10, 0.035)
	Shapes.blob(r, Vector3(0.05, 0.002, -0.75), 0.95, 0.7, 2.3, "concrete")
	r.tint(0.10, 0.13, 0.12)
	Shapes.blob(r, Vector3(0.05, 0.007, -0.72), 0.7, 0.48, 2.3, "glass_dark")
	for q: Array in [[0.3, -0.55, RED], [0.42, -0.72, YELLOW], [-0.35, -0.5, BLUE]]:
		r.vary(q[2], 0.08)
		r.turned(Vector3(q[0], 0.012, q[1]), [[0.026, 0.0], [0.036, 0.1], [0.032, 0.1], [0.024, 0.01], [0.0, 0.01]], "plastic", 10)
	r.vary(Color(0.16, 0.24, 0.34), 0.06)
	r.turned(Vector3(-0.05, 0.012, -0.62), [[0.12, 0.0], [0.15, 0.26], [0.155, 0.27], [0.142, 0.26], [0.11, 0.02], [0.0, 0.02]], "plastic", 14)
	r.pop()
	r.solid(at + Vector3(0, 0.85, 0), Vector3(0.14, 1.7, 0.14))


static func _button(r: PlaceMesh, at: Vector3) -> void:   # the bollard that starts it
	r.push(at, -90)
	r.vary(GREEN, 0.05)
	r.turned(Vector3.ZERO, [[0.12, 0.0], [0.12, 0.86], [0.10, 0.92], [0.0, 0.93]], "paint", 16)
	r.vary(RED, 0.05)
	r.push(Vector3(0, 0.72, -0.12), 0, -90)
	r.turned(Vector3.ZERO, [[0.055, 0.0], [0.05, 0.03], [0.0, 0.035]], "plastic", 14)
	r.pop()
	r.pop()
	r.solid(at + Vector3(0, 0.46, 0), Vector3(0.25, 0.92, 0.25))
