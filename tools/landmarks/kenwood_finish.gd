# KenwoodFinish - D-218: gives every room of Kenwood Elementary its own walls, floor, base and ceiling (data/landmarks/kenwood.json "styles") and adds what
# makes it a school that children left in a hurry: the alphabet frieze, painted footprints, coat hooks, projects hanging from the ceiling, the solar system in the library,
# joists and lamps over the halls, pipes. Depends on: LandmarkKit, WornDress, WornTrim, WornFurniture, smooth_kit.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const BRIGHT := ["plastic_red", "plastic_blue", "plastic_green", "plastic_yellow"]


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var fy := float(d.dims.floor_y)
	var cy := float(d.dims.ceiling_y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var n := 0
	for r: Dictionary in d.rooms:
		var type := str(r.type)
		var st: Variant = d.styles.get(type, d.styles.corridor)
		if st is Array:
			st = st[n % (st as Array).size()]
			n += 1
		var look: Dictionary = (st as Dictionary).duplicate()
		look["cove"] = "cove"
		var hall := type in ["gym", "cafeteria"]
		var c := (8.45 if type == "gym" else 7.15) if hall else cy
		WornDress.finish_room(k, r.rect, fy + (0.012 if hall and type == "gym" else 0.0), c, look, _insets(d, r.rect), type == "gym")
		var x0 := float(r.rect[0]); var z0 := float(r.rect[1]); var x1 := float(r.rect[2]); var z1 := float(r.rect[3])
		match type:
			"classroom", "prek", "art": _classroom(k, x0, z0, x1, z1, fy, cy, rng)
			"corridor": _corridor(k, x0, z0, x1, z1, fy, cy, rng)
			"library": _planets(k, Vector3((x0 + x1) * 0.5, cy, (z0 + z1) * 0.5))
			"gym": _hall_top(k, [x0, z0, x1, z1], 8.5, rng)
			"cafeteria": _hall_top(k, [x0, z0, x1, z1], 7.2, rng)


# Half wall thickness on each side [n, e, s, w]: an outer wall is 0.3 thick inside the outline, inner ones 0.2 on their line.
static func _insets(d: Dictionary, r: Array) -> Array:
	var out := []
	var mx := (float(r[0]) + float(r[2])) * 0.5
	var mz := (float(r[1]) + float(r[3])) * 0.5
	for p: Array in [[Vector2(mx, r[1]), 1], [Vector2(r[2], mz), 0], [Vector2(mx, r[3]), 1], [Vector2(r[0], mz), 0]]:
		var on := false
		var f: Array = d.footprint
		for i in f.size():
			var a := Vector2(f[i][0], f[i][1])
			var b := Vector2(f[(i + 1) % f.size()][0], f[(i + 1) % f.size()][1])
			var ax: int = p[1]
			var q: Vector2 = p[0]
			if absf(a[ax] - q[ax]) < 0.05 and absf(b[ax] - q[ax]) < 0.05 and q[1 - ax] > minf(a[1 - ax], b[1 - ax]) - 0.1 and q[1 - ax] < maxf(a[1 - ax], b[1 - ax]) + 0.1:
				on = true
		out.append(0.30 if on else 0.125)
	return out


static func _classroom(k: LandmarkKit, x0: float, z0: float, x1: float, z1: float, fy: float, cy: float, rng: RandomNumberGenerator) -> void:
	# alphabet strip of cards round the room, 2.35 m up
	for q: Array in [[Vector2(x0 + 0.33, z0), Vector2(x0 + 0.33, z1), true], [Vector2(x1 - 0.33, z0), Vector2(x1 - 0.33, z1), true]]:
		var L: float = (q[1] as Vector2).distance_to(q[0])
		var n := int(L / 0.42)
		for i in n:
			if rng.randf() < 0.16:
				continue
			var z: float = z0 + 0.4 + i * (L - 0.8) / n
			var tilt := rng.randf_range(-0.05, 0.05) if rng.randf() < 0.85 else rng.randf_range(-0.6, 0.6)
			k._draw_box(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3((q[0] as Vector2).x, 2.62, z)), Vector3(0.012, 0.28, 0.34), "frieze", [])
			k._draw_box(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3((q[0] as Vector2).x, 2.62, z)), Vector3(0.018, 0.17, 0.10), BRIGHT[i % 4], [])
	# paper stars, moons and birds on strings
	for i in 11:
		var p := Vector3(rng.randf_range(x0 + 1.2, x1 - 1.2), cy, rng.randf_range(z0 + 1.2, z1 - 1.2))
		var l := rng.randf_range(0.35, 0.85)
		Smooth.tube(k, p, p - Vector3(0, l, 0), 0.0025, "cork", 3)
		var c := p - Vector3(0, l + 0.1, 0)
		var yaw := rng.randf() * PI
		for j in 5:
			var a0 := TAU * j / 5.0
			k.tri(c + Basis(Vector3.UP, yaw) * Vector3(sin(a0) * 0.16, cos(a0) * 0.16, 0), c + Basis(Vector3.UP, yaw) * Vector3(sin(a0 + 0.63) * 0.065, cos(a0 + 0.63) * 0.065, 0), c + Basis(Vector3.UP, yaw) * Vector3(sin(a0 - 0.63) * 0.065, cos(a0 - 0.63) * 0.065, 0), BRIGHT[i % 4])
			k.tri(c, c + Basis(Vector3.UP, yaw) * Vector3(sin(a0 + 0.63) * 0.065, cos(a0 + 0.63) * 0.065, 0), c + Basis(Vector3.UP, yaw) * Vector3(sin(a0 - 0.63) * 0.065, cos(a0 - 0.63) * 0.065, 0), BRIGHT[i % 4])
	# one fallen ceiling tile and what came down with it
	var f := Vector3(rng.randf_range(x0 + 2.0, x1 - 2.0), fy, rng.randf_range(z0 + 2.0, z1 - 2.0))
	WornFurniture.rubble(k, f, 0.55, 14, 0.24, ["ceiling"], rng.randi())
	k._draw_box(Transform3D(Basis(), Vector3(f.x, cy - 0.014, f.z)), Vector3(0.6, 0.008, 0.6), "cove", [])
	k._draw_box(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(f.x, cy - 0.17, f.z + 0.27)), Vector3(0.58, 0.02, 0.58), "ceiling", [])


static func _corridor(k: LandmarkKit, x0: float, z0: float, x1: float, z1: float, fy: float, cy: float, rng: RandomNumberGenerator) -> void:
	var along_x := x1 - x0 > z1 - z0
	var L := (x1 - x0) if along_x else (z1 - z0)
	var at := func(s: float, side: float, y: float, off: float) -> Transform3D:   # s along, side -1 / 1 wall, off from it
		var w := (z1 - z0) if along_x else (x1 - x0)
		var across := side * (w * 0.5 - 0.125 - off)
		if along_x:
			return Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), Vector3(x0 + s, y, (z0 + z1) * 0.5 + across))
		return Transform3D(Basis(Vector3.UP, PI * 0.5 if side < 0.0 else -PI * 0.5), Vector3((x0 + x1) * 0.5 + across, y, z0 + s))
	# coat rails with hooks, a few coats still there
	var s := 3.0
	while s < L - 3.0:
		for side: float in [-1.0, 1.0]:
			var xf: Transform3D = at.call(s, side, 0.0, 0.0)
			var free := true
			for o: Array in WornDress.openings:
				var m: Vector2 = o[0]
				free = free and Vector2(xf.origin.x, xf.origin.z).distance_to(m) > 1.2 + float(o[2])
			if not free or rng.randf() < 0.45:
				continue
			WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 1.18, 0.02)), Vector3(1.8, 0.10, 0.025), "door_leaf")
			for i in 7:
				Smooth.tube(k, xf * Vector3(-0.78 + i * 0.26, 1.18, 0.03), xf * Vector3(-0.78 + i * 0.26, 1.20, 0.09), 0.007, "steel", 5)
				if rng.randf() < 0.3:
					Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08)), Vector3(-0.78 + i * 0.26, 0.87, 0.12)), Vector3(0.27, 0.62, 0.13), 0.06, ["rug_blue", "rug_red", "bean_green", "frieze"][rng.randi() % 4])
				elif rng.randf() < 0.22:
					Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(-0.78 + i * 0.26, 0.96, 0.13)), Vector3(0.26, 0.34, 0.17), 0.06, BRIGHT[rng.randi() % 4])
		s += 2.4
	# painted footprints leading down the middle
	var n := int(L / 0.62)
	for i in n:
		if rng.randf() < 0.18:
			continue
		var c := -L * 0.5 + 0.4 + i * 0.62
		var side := 0.13 * (1.0 if i % 2 == 0 else -1.0)
		var p := Vector3((x0 + x1) * 0.5 + (c if along_x else side), fy + 0.008, (z0 + z1) * 0.5 + (side if along_x else c))
		var xf := Transform3D(Basis(Vector3.UP, PI * 0.5 if along_x else 0.0), p)
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0, -0.05)), Vector3(0.085, 0.002, 0.13), "steps_paint", [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0, 0.07)), Vector3(0.065, 0.002, 0.06), "steps_paint", [])
	WornTrim.pipe(k, PackedVector3Array([(at.call(0.3, -1.0, cy - 0.10, 0.12) as Transform3D).origin, (at.call(L - 0.3, -1.0, cy - 0.10, 0.12) as Transform3D).origin]), 0.035, "window_frame", 8)
	for i in int(L / 9.0):
		WornFurniture.rubble(k, Vector3(rng.randf_range(x0 + 0.5, x1 - 0.5), fy, rng.randf_range(z0 + 0.5, z1 - 0.5)), 0.4, 9, 0.2, ["ceiling", "w_hall"], rng.randi())


# The library's papier-mache solar system; one of the planets has come down.
static func _planets(k: LandmarkKit, p: Vector3) -> void:
	var list := [[0.0, 0.42, "plastic_yellow"], [1.1, 0.10, "cork"], [1.6, 0.15, "bean_red"], [2.1, 0.17, "plastic_blue"], [2.7, 0.13, "plastic_red"], [3.5, 0.32, "frieze"], [4.3, 0.26, "steps_paint"], [5.0, 0.2, "plastic_green"]]
	for i in list.size():
		var a := i * 2.1
		var r: float = list[i][1]
		var c := p + Vector3(cos(a) * float(list[i][0]), -0.55 - 0.12 * (i % 3), sin(a) * float(list[i][0]) * 0.8)
		if i == 5:
			c.y = 0.12 + r * 0.9
		else:
			Smooth.tube(k, Vector3(c.x, p.y, c.z), c, 0.003, "cork", 3)
		var prof := []
		for j in 9:
			prof.append([maxf(cos(-PI * 0.5 + PI * j / 8.0), 0.0) * r, sin(-PI * 0.5 + PI * j / 8.0) * r])
		Smooth.lathe(k, Transform3D(Basis(Vector3.BACK, 0.3 * i), c), prof, str(list[i][2]), 16)
		if i == 6:
			Smooth.lathe(k, Transform3D(Basis(Vector3.BACK, 0.4), c), [[r * 1.35, -0.006], [r * 1.9, 0.0], [r * 1.35, 0.006]], "cork", 22)


static func _hall_top(k: LandmarkKit, r: Array, top: float, rng: RandomNumberGenerator) -> void:
	WornTrim.joists(k, [r[0], float(r[1]) + 0.3, r[2], float(r[3]) - 0.3], top, 3.4, 0.55, "window_frame", true)
	WornTrim.duct(k, Vector3(float(r[0]) + 0.5, top - 0.95, float(r[1]) + 2.2), Vector3(float(r[2]) - 0.5, top - 0.95, float(r[1]) + 2.2), 0.75, 0.55, "steel")
	for i in 3:
		for j in 2:
			var p := Vector3(lerpf(float(r[0]) + 5.0, float(r[2]) - 5.0, i / 2.0), top, lerpf(float(r[1]) + 6.0, float(r[3]) - 6.0, j))
			WornTrim.pendant(k, Transform3D(Basis(), p), 1.0, 0.30, "steel", "tube_glow" if rng.randf() < 0.7 else "window_frame")
