# PlaceCollegeArena - D-227 heavy things of the welding shop that give cover in Old Flux's fight, and the walls of the lecture hall: plate_stack {w} (steel plates leaning on an A-frame, 1.6 high),
# trailer_frame {w} (a trailer the class never finished, on stands), bottle_rack {n} (gas bottles behind a chain), big_pipe {w, rad} (a length of culvert on blocks), acoustic_panels {w, n} (cloth panels on a
# wall, some torn, one hanging, one gone). Front = -z, wall at +z, y 0 = floor. Depends on: PlaceMesh, college_front.gd (bottle).
extends RefCounted

const Front := preload("res://tools/landmarks/places/college_front.gd")


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"plate_stack": _plates(r, o)
		"trailer_frame": _trailer(r, o)
		"bottle_rack": _bottles(r, o)
		"big_pipe": _pipe(r, o)
		"acoustic_panels": _panels(r, o)
		_: return false
	r.plain()
	return true


static func _plates(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 2.4))
	for x: float in [-w * 0.42, 0.0, w * 0.42]:
		r.tint(0.52, 0.38, 0.08)
		for s: float in [-1.0, 1.0]:
			r.pipe(Vector3(x, 0.05, s * 0.52), Vector3(x, 1.62, s * 0.05), 0.035, "iron", 6)
		r.box(Vector3(x - 0.04, 0.0, -0.62), Vector3(x + 0.04, 0.07, 0.62), "iron")
	for s: float in [-1.0, 1.0]:
		for i in r.rng.randi_range(4, 6):
			var pw := w * r.rng.randf_range(0.62, 1.0); var h := r.rng.randf_range(0.95, 1.55)
			r.vary([Color(0.34, 0.25, 0.20), Color(0.30, 0.30, 0.31), Color(0.40, 0.29, 0.21)][i % 3], 0.12)
			r.bx(Vector3(r.rng.randf_range(-0.2, 0.2), 0.08 + h * 0.475, s * (0.40 - 0.02 + 0.026 * i)), Vector3(pw, h, 0.014), "rust" if i % 3 != 1 else "steel", 0, -s * 16.5, 0)
	r.solid(Vector3(0, 0.8, 0), Vector3(w, 1.6, 1.0))


static func _trailer(r: PlaceMesh, o: Dictionary) -> void:  # along x, the drawbar at +x; one wheel on, the axle stub bare on the other side
	var w := float(o.get("w", 4.4)); var y := 0.62
	for z: float in [-0.85, 0.85]:
		r.tint(0.36, 0.25, 0.20)
		r.box(Vector3(-w * 0.5, y, z - 0.03), Vector3(w * 0.5, y + 0.12, z + 0.03), "rust")
	for i in 7:
		r.box(Vector3(-w * 0.5 + w * i / 6.0 - 0.03, y + 0.02, -0.85), Vector3(-w * 0.5 + w * i / 6.0 + 0.03, y + 0.10, 0.85), "rust")
	for z: float in [-0.85, 0.85]:
		r.pipe(Vector3(w * 0.5, y + 0.06, z), Vector3(w * 0.5 + 1.2, y + 0.06, 0), 0.045, "rust", 7)
	for i in 5:  # the sides stand on one end only: that is where the bell rang
		r.pipe(Vector3(-w * 0.5 + 0.5 * i, y + 0.1, 0.85), Vector3(-w * 0.5 + 0.5 * i, y + 0.95, 0.85), 0.025, "iron", 6)
	r.pipe(Vector3(-w * 0.5, y + 0.95, 0.85), Vector3(-w * 0.5 + 2.0, y + 0.95, 0.85), 0.025, "iron", 6)
	r.tint(0.40, 0.36, 0.30)
	r.bx(Vector3(-w * 0.5 + 1.0, y + 0.52, 0.80), Vector3(2.0, 0.80, 0.015), "corrugated")
	for x: float in [-w * 0.42, w * 0.40]:
		for z: float in [-0.7, 0.7]:
			r.tint(0.46, 0.12, 0.08)
			for a in 3:
				r.pipe(Vector3(x, y, z), Vector3(x + cos(TAU * a / 3.0) * 0.2, 0, z + sin(TAU * a / 3.0) * 0.2), 0.018, "iron", 6)
	r.tint(0.25)
	r.pipe(Vector3(-0.3, 0.40, -1.05), Vector3(-0.3, 0.40, 1.05), 0.04, "iron", 8)
	r.push(Vector3(-0.3, 0.40, 1.08), 0, 90)
	r.tint(0.07)
	r.turned(Vector3(0, -0.10, 0), [[0.20, 0.0], [0.36, 0.01], [0.39, 0.05], [0.39, 0.15], [0.36, 0.19], [0.20, 0.20]], "rubber", 20)
	r.tint(0.5)
	r.turned(Vector3(0, -0.04, 0), [[0.0, 0.02], [0.12, 0.02], [0.20, 0.0], [0.21, 0.10], [0.0, 0.09]], "steel", 16)
	r.pop()
	for i in 6:
		r.vary(Color(0.45, 0.35, 0.24), 0.14)
		r.bx(Vector3(-w * 0.5 + 0.35, y + 0.135, -0.70 + 0.27 * i), Vector3(r.rng.randf_range(1.2, 2.6), 0.035, 0.24), "plank", r.rng.randf_range(-2, 2))
	r.solid(Vector3(0, 0.45, 0), Vector3(w, 0.9, 1.8)); r.solid(Vector3(-w * 0.5 + 1.0, 1.1, 0.82), Vector3(2.0, 1.0, 0.1))


static func _bottles(r: PlaceMesh, o: Dictionary) -> void:
	var n := int(o.get("n", 6)); var w := n * 0.27
	r.tint(0.50, 0.37, 0.08)
	r.box(Vector3(-w * 0.5 - 0.1, 0, -0.22), Vector3(w * 0.5 + 0.1, 0.05, 0.25), "iron")
	for x: float in [-w * 0.5 - 0.08, w * 0.5 + 0.08]:
		r.box(Vector3(x - 0.03, 0.05, 0.16), Vector3(x + 0.03, 1.5, 0.22), "iron")
	for y: float in [0.55, 1.15]:
		r.box(Vector3(-w * 0.5 - 0.08, y, 0.17), Vector3(w * 0.5 + 0.08, y + 0.06, 0.21), "iron")
	r.tint(0.45)
	var pts := PackedVector3Array()
	for i in 13:
		pts.append(Vector3(-w * 0.5 - 0.08 + (w + 0.16) * i / 12.0, 1.10 - 0.05 * sin(PI * i / 12.0), -0.15 - 0.02 * sin(i * 1.7)))
	r.tube(pts, 0.009, "chrome", 5)
	for i in n:
		if r.rng.randf() < 0.12:
			continue
		Front.bottle(r, Vector3((i - (n - 1) * 0.5) * 0.27, 0.05, 0.02), [[0.40, 0.11, 0.08], [0.13, 0.28, 0.20], [0.30, 0.31, 0.33], [0.14, 0.20, 0.34]][(i / 2) % 4], r.rng.randf_range(1.25, 1.42))
	r.solid(Vector3(0, 0.75, 0), Vector3(w + 0.2, 1.5, 0.45))


static func _pipe(r: PlaceMesh, o: Dictionary) -> void:  # lies along x; practice beads run round it
	var w := float(o.get("w", 2.4)); var q := float(o.get("rad", 0.6))
	r.push(Vector3(-w * 0.5, q + 0.06, 0), 0, 0, -90)
	r.tint(0.33, 0.24, 0.19)
	r.turned(Vector3.ZERO, [[q - 0.03, 0.0], [q, 0.0], [q, w], [q - 0.03, w]], "rust", 26)
	r.tint(0.13, 0.11, 0.10)
	r.turned(Vector3(0, w, 0), [[q - 0.03, 0.0], [q - 0.03, -w]], "rust", 26)
	for i in 4:
		r.tint(0.52 if i % 2 else 0.20)
		r.turned(Vector3(0, w * (0.2 + 0.19 * i), 0), [[q, 0.0], [q + 0.008, 0.008], [q, 0.018]], "steel", 26)
	r.pop()
	for x: float in [-w * 0.32, w * 0.32]:
		for s: float in [-1.0, 1.0]:
			r.vary(Color(0.44, 0.34, 0.23), 0.12)
			r.soft(Vector3(x, 0.08, s * q * 0.52), Vector3(0.14, 0.17, 0.26), 0.01, "plank")
	r.solid(Vector3(0, q * 0.95, 0), Vector3(w, q * 1.9, q * 1.5))


static func _panels(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var n := int(o.n); var y0 := float(o.get("y0", 1.15)); var h := float(o.get("h", 2.5)); var gap := w / n; var lost := r.rng.randi_range(1, n - 2); var hang := (lost + 1) % n
	r.c3([0.34, 0.24, 0.16])
	r.box(Vector3(-w * 0.5, y0 - 0.20, -0.035), Vector3(w * 0.5, y0 - 0.10, 0), "wood")
	for i in n:
		var x := (i - (n - 1) * 0.5) * gap; var c: Color = [Color(0.30, 0.31, 0.33), Color(0.21, 0.26, 0.33), Color(0.40, 0.36, 0.30)][(i * 2) % 3]
		if i == lost:  # glue and a pale place where it was
			r.tint(0.46, 0.20, 0.16)
			r.bx(Vector3(x, y0 + h * 0.5, -0.004), Vector3(gap - 0.14, h, 0.004), "paint")
			for k in 9:
				r.vary(Color(0.52, 0.44, 0.28), 0.15)
				r.bx(Vector3(x + ((k % 3) - 1) * gap * 0.28, y0 + h * (0.2 + 0.3 * (k / 3)), -0.012), Vector3(0.16, 0.16, 0.012), "plastic", 0, 0, r.rng.randf() * 90)
			r.c3([0.36, 0.32, 0.27])
			r.soft(Vector3(x + 0.25, 0.55, -0.34), Vector3(gap - 0.12, h * 0.62, 0.06), 0.012, "cloth", 3, 22, 6)
			continue
		var tilt := 7.0 if i == hang else 0.0
		r.vary(c, 0.07)
		r.soft(Vector3(x, y0 + h * 0.5 - (0.10 if tilt else 0.0), -0.045), Vector3(gap - 0.12, h, 0.07), 0.014, "cloth", 0, 0, tilt)
		r.vary(Color(c.r * 0.55, c.g * 0.5, c.b * 0.45), 0.1)  # the seam across, and where water ran down
		r.bx(Vector3(x, y0 + h * 0.62, -0.081), Vector3(gap - 0.14, 0.012, 0.003), "cloth", 0, 0, tilt)
		if r.rng.randf() < 0.55:
			var L := r.rng.randf_range(0.5, 1.4)
			r.bx(Vector3(x + r.rng.randf_range(-0.4, 0.4), y0 + h - L * 0.5 - 0.02, -0.0815), Vector3(r.rng.randf_range(0.12, 0.4), L, 0.002), "cloth")
		if r.rng.randf() < 0.4:  # claws
			for k in 4:
				r.tint(0.08)
				r.bx(Vector3(x - 0.18 + 0.075 * k, y0 + h * 0.42 + 0.03 * k, -0.082), Vector3(0.012, r.rng.randf_range(0.4, 0.75), 0.003), "cloth", 0, 0, 13)
