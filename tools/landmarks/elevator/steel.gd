# ElevatorSteel - D-219 the steel round the silos: two corrugated bins at the north, the outside bucket elevator (51 m) with its spouts, the grain dryer,
# spouts and aeration pipes on the west side, the low flat storage in the north-east with its conveyor bridge and receiving tower. Measured from LiDAR.
# Tool time only. Depends on: ElevatorParts, data/landmarks/bunge_elevator.json.
extends RefCounted

const P := preload("res://tools/landmarks/elevator/parts.gd")
const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var m: Dictionary = d.measured
	for b: Array in m.bins:
		P.bin(k, Vector3(b[0], 0, b[1]), b[2], b[3], b[4], "galv", "galv_roof", "rust")
		var c := Vector3(b[0], 0, b[1])
		P.bar(k, c + Vector3(-0.9, 1.0, 0) - Vector3(0, 0, float(b[2]) + 0.05), c + Vector3(0.9, 1.0, 0) - Vector3(0, 0, float(b[2]) + 0.05), 0.12, 1.7, "rust")  # access hatch
	var y := float(m.bins[0][4]) + 0.5   # roof conveyor from the headhouse shoulder over both bins
	P.bridge(k, Vector3(-1.4, y + 1.0, -50.6), Vector3(0.9, y, -60.6), 0.9, 1.1, "frame_steel", "galv", "grate_solid")
	_leg(k, m)
	_dryer(k, m.dryer)
	_spouts(k, m)
	_flat_storage(k, m.flat_storage)


# Outside bucket elevator: two square trunks in a lattice tower, head on top, distributor and spouts to the roof.
static func _leg(k: LandmarkKit, m: Dictionary) -> void:
	var l: Array = m.leg     # [x, z, tower side, height]
	var c := Vector2(l[0], l[1])
	var h := float(l[3])
	P.tower(k, c, l[2], 0.0, h - 4.0, 3.1, "frame_steel", 0.16)
	for s: float in [-0.42, 0.42]:
		P.block(k, Vector3(c.x + s - 0.28, 0.3, c.y - 0.24), Vector3(c.x + s + 0.28, h - 2.2, c.y + 0.24), "galv", false)
	var head := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x, h - 1.6, c.y - 0.55))
	Smooth.lathe(k, head, [[0.0, 0.0], [0.95, 0.0], [0.95, 1.1], [0.0, 1.1]], "galv", 20)
	k._draw_box(Transform3D(Basis(), Vector3(c.x + 1.2, h - 1.5, c.y)), Vector3(1.1, 0.8, 0.9), "machine_green", [])
	for y: float in [12.4, 24.8, 37.2, h - 4.0]:   # landings
		P.grating(k, [c.x - float(l[2]) * 0.5 - 0.9, c.y - float(l[2]) * 0.5 - 0.9, c.x + float(l[2]) * 0.5 + 0.9, c.y + float(l[2]) * 0.5 + 0.9], y, "grate", "frame_steel")
		var o := float(l[2]) * 0.5 + 0.85
		var a := [Vector3(c.x - o, y, c.y - o), Vector3(c.x + o, y, c.y - o), Vector3(c.x + o, y, c.y + o), Vector3(c.x - o, y, c.y + o), Vector3(c.x - o, y, c.y - o)]
		P.rails(k, a, "rail_paint")
	# bracing to the annex wall, spouts from the head down to the roof and across to the headhouse
	for y: float in [14.0, 28.0]:
		for s: float in [-1.0, 1.0]:
			P.bar(k, Vector3(c.x - 1.0, y, c.y + s), Vector3(15.7, y, c.y + s), 0.12, 0.12, "frame_steel")
	P.pipe(k, Vector3(c.x - 0.7, h - 2.4, c.y), Vector3(8.7, 45.4, -38.6), 0.24, "galv", 12)
	P.pipe(k, Vector3(c.x - 0.2, h - 2.6, c.y + 0.5), Vector3(16.2, 5.9, -29.6), 0.20, "galv", 12)
	P.pipe(k, Vector3(c.x + 0.3, h - 2.6, c.y + 0.6), Vector3(19.4, 5.4, -28.2), 0.20, "rust", 12)
	P.tower(k, Vector2(4.4, -39.3), 1.5, float(m.headhouse[4]), float(m.headhouse[4]) + 7.5, 2.5, "frame_steel", 0.09)   # old leg head on the headhouse, now a mast


# Tall round dryer that burned once: soot, louvre rings, a crown with a platform.
static func _dryer(k: LandmarkKit, q: Array) -> void:
	var c := Vector3(q[0], 0, q[1])
	var r := float(q[2])
	var h := float(q[3])
	var prof := []
	var y := 1.6
	while y < h - 0.2:
		prof.append([r, y]); prof.append([r + 0.09, y + 0.08]); prof.append([r + 0.09, y + 0.16]); prof.append([r, y + 0.24])
		y += 0.62
	prof.append([r, h])
	Smooth.lathe(k, Transform3D(Basis(), c), prof, "soot_steel", 24)
	Smooth.lathe(k, Transform3D(Basis(), c), [[r + 0.25, h], [r + 0.25, h + 0.1], [0.5, h + 0.9], [0.5, h + 1.5], [0.0, h + 1.7]], "rust", 24)
	Smooth.lathe(k, Transform3D(Basis(), c), [[0.35, 0.5], [r, 1.6]], "soot_steel", 24)
	for i in 6:
		var a := TAU * i / 6.0
		var v := Vector3(cos(a), 0, sin(a)) * (r - 0.1)
		P.bar(k, c + v, c + v + Vector3.UP * 1.7, 0.14, 0.14, "frame_steel", true)
	P.round_solid(k, c + Vector3.UP * 1.2, r, h - 1.2)
	k._draw_box(Transform3D(Basis(), c + Vector3(-r - 0.7, 1.1, 0)), Vector3(1.6, 1.9, 1.9), "machine_green", [])
	P.solid(k, c + Vector3(-r - 1.5, 0, -0.95), c + Vector3(-r + 0.1, 2.1, 0.95))
	P.pipe(k, c + Vector3(0.4, h + 0.6, 0.4), Vector3(-10.0, 17.2, -40.0), 0.22, "rust", 10)


# West side: load-out spouts to the siding, aeration ducts at the foot of every second silo, a drain pipe that rusts the wall under it.
static func _spouts(k: LandmarkKit, m: Dictionary) -> void:
	var s: Dictionary = m.silos
	var wall := float(s.x_west) - float(s.pitch) * 0.5
	for i: int in [2, 6, 10]:
		var z := float(s.first_z) + (i + 0.5) * float(s.pitch)
		P.pipe(k, Vector3(-3.6, 38.2, z), Vector3(-7.7, 37.2, z), 0.2, "galv", 10)
		P.pipe(k, Vector3(-7.7, 37.2, z), Vector3(-7.9, 14.0, z), 0.2, "galv", 10)
		P.pipe(k, Vector3(-7.9, 14.0, z), Vector3(-13.4, 5.6, z), 0.2, "galv", 10)
		P.pipe(k, Vector3(-13.4, 5.6, z), Vector3(-13.9, 4.6, z), 0.24, "rust", 10)
		P.bar(k, Vector3(-7.3, 26.0, z), Vector3(-7.9, 26.0, z), 0.08, 0.3, "frame_steel")
	for i in 15:
		var z := float(s.first_z) + i * float(s.pitch)
		if i % 2 == 0 and i != 4:
			for e: float in [wall - 0.55, float(s.x_east) + float(s.pitch) * 0.5 + 0.55]:
				if e > 0.0 and i in [3, 4, 5]:
					continue
				var inner := e + (0.6 if e < 0.0 else -0.6)
				Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e, 0.62, z - 0.3)), [[0.0, 0.0], [0.5, 0.0], [0.5, 0.45], [0.0, 0.45]], "machine_green", 16)
				k._draw_box(Transform3D(Basis(), Vector3((e + inner) * 0.5, 0.7, z)), Vector3(0.6, 0.45, 0.45), "galv", [])
				k._draw_box(Transform3D(Basis(), Vector3(e, 0.06, z)), Vector3(1.1, 0.12, 1.2), "slab", [])
				P.solid(k, Vector3(e - 0.5, 0, z - 0.4), Vector3(e + 0.5, 1.1, z + 0.4))
	for i in 15:  # steel doors and stencilled numbers belong to every bin, at its foot on the east side
		var z := float(s.first_z) + i * float(s.pitch)
		if i % 2 == 1:
			var x := float(s.x_east) + float(s.pitch) * 0.5
			k._draw_box(Transform3D(Basis(), Vector3(x - 0.01, 1.35, z)), Vector3(0.12, 1.1, 0.85), "rust", [])
			for sz: float in [-0.5, 0.5]:
				k._draw_box(Transform3D(Basis(), Vector3(x + 0.05, 1.35, z + sz)), Vector3(0.1, 1.25, 0.08), "frame_steel", [])


# Low-slope steel hall, 76 x 78 m, eaves 6 m, ridge 17 m along x; closed (big sliding doors, one derailed). Conveyor bridge from its own small tower.
static func _flat_storage(k: LandmarkKit, f: Dictionary) -> void:
	var r: Array = f.rect
	var ze := float(f.ridge_z)
	var hr := float(f.ridge_y)
	var he := float(f.eave_y)
	var x0 := float(r[0]); var z0 := float(r[1]); var x1 := float(r[2]); var z1 := float(r[3])
	P.block(k, Vector3(x0, 0, z0), Vector3(x1, 0.9, z1), "slab", false, ["top", "bottom"])
	for q: Array in [[z0, -1.0], [z1, 1.0]]:
		P.block(k, Vector3(x0, 0.9, float(q[0]) - 0.08), Vector3(x1, he, float(q[0]) + 0.08), "hall_wall", false, ["top", "bottom"])
	for x: float in [x0, x1]:   # gables in strips: straight eaves lines up to the slope
		var n := 24
		for i in n:
			var a := lerpf(z0, z1, float(i) / n); var b := lerpf(z0, z1, float(i + 1) / n)
			var ya := lerpf(hr, he, absf(a - ze) / (ze - z0 if a < ze else z1 - ze)); var yb := lerpf(hr, he, absf(b - ze) / (ze - z0 if b <= ze else z1 - ze))
			var s := signf(x - (x0 + x1) * 0.5)
			var nn := Vector3(s, 0, 0)
			Smooth.quad(k, [Vector3(x, 0.9, a), Vector3(x, 0.9, b), Vector3(x, yb, b), Vector3(x, ya, a)], [nn, nn, nn, nn], "hall_wall")
	for q: Array in [[z0, ze], [ze, z1]]:
		var a := Vector3(0, he if q[0] == z0 else hr, q[0]); var b := Vector3(0, hr if q[0] == z0 else he, q[1])
		var d := (b - a); var o := 0.5 / d.length()
		var a2 := a - d * o if q[0] == z0 else a; var b2 := b + d * o if q[0] != z0 else b
		var up := Vector3(0, absf(d.z), -d.y * signf(d.z)).normalized()
		for i in 12:   # sheets lap: 12 strips of roof, each its own shade
			var xa := lerpf(x0 - 0.4, x1 + 0.4, i / 12.0); var xb := lerpf(x0 - 0.4, x1 + 0.4, (i + 1) / 12.0)
			k.piece = k._seed(Vector3(xa, q[0], 1.0))
			Smooth.quad(k, [Vector3(xa, a2.y, a2.z), Vector3(xb, a2.y, a2.z), Vector3(xb, b2.y, b2.z), Vector3(xa, b2.y, b2.z)], [up, up, up, up], "hall_roof")
			k.piece = -1.0
		P.bar(k, Vector3(x0 - 0.4, (a2 if q[0] == z0 else b2).y - 0.12, (a2 if q[0] == z0 else b2).z), Vector3(x1 + 0.4, (a2 if q[0] == z0 else b2).y - 0.12, (a2 if q[0] == z0 else b2).z), 0.12, 0.24, "hall_trim")
	P.solid(k, Vector3(x0, 0, z0), Vector3(x1, he, z1))
	P.solid(k, Vector3(x0, he, ze - 26.0), Vector3(x1, he + 3.4, ze + 26.0))
	P.solid(k, Vector3(x0, he, ze - 12.0), Vector3(x1, hr - 3.4, ze + 12.0))
	P.bar(k, Vector3(x0 - 0.4, hr + 0.1, ze), Vector3(x1 + 0.4, hr + 0.1, ze), 0.9, 0.12, "hall_trim")
	for i in 5:  # ridge vents
		var x := lerpf(x0, x1, (i + 0.5) / 5.0)
		Smooth.lathe(k, Transform3D(Basis(), Vector3(x, hr, ze)), [[0.5, 0.0], [0.5, 0.8], [0.8, 0.9], [0.0, 1.3]], "galv", 14)
	for x: float in f.doors:   # south side, to the street
		k._draw_box(Transform3D(Basis(), Vector3(x, 2.55, z1 + 0.14)), Vector3(6.4, 4.9, 0.08), "hall_door", [])
		for i in 3:
			k._draw_box(Transform3D(Basis(), Vector3(x, 0.6 + i * 1.9, z1 + 0.2)), Vector3(6.4, 0.12, 0.08), "hall_trim", [])
		P.bar(k, Vector3(x - 5.0, 5.15, z1 + 0.2), Vector3(x + 5.0, 5.15, z1 + 0.2), 0.12, 0.2, "frame_steel")
	# bracing posts along the walls
	for i in 14:
		var x := lerpf(x0, x1, i / 13.0)
		for q: Array in [[z0, -1.0], [z1, 1.0]]:
			P.bar(k, Vector3(x, 0, float(q[0]) + 0.12 * float(q[1])), Vector3(x, he - 0.1, float(q[0]) + 0.12 * float(q[1])), 0.1, 0.1, "hall_trim")
	var t: Array = f.tower      # [x, z, side, height]
	P.tower(k, Vector2(t[0], t[1]), t[2], 0.0, t[3], 2.8, "frame_steel", 0.16)
	for s: float in [-0.4, 0.4]:
		P.block(k, Vector3(float(t[0]) + s - 0.26, 0.2, float(t[1]) - 0.24), Vector3(float(t[0]) + s + 0.26, float(t[3]) + 0.4, float(t[1]) + 0.24), "galv", false)
	k._draw_box(Transform3D(Basis(), Vector3(t[0], float(t[3]) + 0.9, t[1])), Vector3(2.4, 1.4, 1.2), "galv", [])
	P.grating(k, [float(t[0]) - 2.2, float(t[1]) - 2.2, float(t[0]) + 2.2, float(t[1]) + 2.2], float(t[3]) - 4.6, "grate", "frame_steel")
	var c: Array = f.conveyor
	for i in c.size() - 1:
		var a := Vector3(c[i][0], c[i][1], c[i][2]); var b := Vector3(c[i + 1][0], c[i + 1][1], c[i + 1][2])
		P.bridge(k, a, b, 1.1, 1.3, "frame_steel", "galv", "grate_solid")
	var mid := Vector3(c[0][0], 0, c[0][2]).lerp(Vector3(c[1][0], 0, c[1][2]), 0.55)
	for s: float in [-1.0, 1.0]:   # trestle
		P.bar(k, mid + Vector3(s * 1.6, 0, s * 1.1), Vector3(mid.x + s * 0.4, lerpf(float(c[0][1]), float(c[1][1]), 0.55), mid.z + s * 0.3), 0.2, 0.2, "frame_steel", true)
	var o: Array = f.pit_house    # receiving shed at the tower
	P.block(k, Vector3(o[0], 0, o[1]), Vector3(o[2], o[4], o[3]), "hall_wall", true, ["bottom"])
	P.block(k, Vector3(float(o[0]) - 0.3, o[4], float(o[1]) - 0.3), Vector3(float(o[2]) + 0.3, float(o[4]) + 0.2, float(o[3]) + 0.3), "galv_roof", false)
	k._draw_box(Transform3D(Basis(), Vector3((float(o[0]) + float(o[2])) * 0.5, 2.3, float(o[3]) + 0.04)), Vector3(4.4, 4.6, 0.1), "hall_door", [])
