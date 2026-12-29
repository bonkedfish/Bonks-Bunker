# ArmyTruck - D-224 C: a six-wheeled army lorry as the convoy in the bomb crater left it: bonnet, cab, bed with bows and torn canvas, or a tank, or a flat
# bed with a crate; burnt, dented, wheels gone. Middle of the wheels on the ground at the frame's origin, front = +z, 6.9 x 2.45 x 2.9 m. The solid boxes let you climb
# nothing and search the bed from behind. An invented vehicle, no maker. Tool time only. Depends on: crater_mesh.gd.
extends RefCounted

const M := "metal"
const TYRE := Color(0.075, 0.073, 0.07)
const DARK := Color(0.09, 0.088, 0.08)


# o: {load: "canvas" / "tank" / "bare", burnt 0..1, gone: [wheel numbers], hood_up: bool, seed}
static func build(k: RefCounted, xf: Transform3D, o: Dictionary) -> void:
	var was: Transform3D = k.place(xf)
	var rng: RandomNumberGenerator = k.rng
	rng.seed = int(o.get("seed", 1))
	var burnt := float(o.get("burnt", 0.0))
	var paint := Color(0.265, 0.285, 0.19).lerp(Color(0.155, 0.105, 0.075), burnt)
	var pale := paint.lightened(0.07)
	var gone: Array = o.get("gone", [])
	_chassis(k, paint, gone, burnt)
	k.col = paint
	_bonnet(k, paint, bool(o.get("hood_up", false)), burnt)
	_cab(k, paint, pale, burnt)
	match str(o.get("load", "canvas")):
		"tank":
			_tank(k, pale)
		"bare":
			_bed(k, paint)
		_:
			_bed(k, paint)
			_canvas(k, burnt, float(o.get("torn", 0.35)))
	k.solid_box(Vector3(-1.2, 0.35, 0.62), Vector3(1.2, 1.55, 3.3))
	k.solid_box(Vector3(-1.2, 0.5, -0.35), Vector3(1.2, 2.55, 0.62))
	k.solid_box(Vector3(-1.2, 0.5, -3.55), Vector3(1.2, 1.12, -0.35))
	k.solid_box(Vector3(-1.22, 1.12, -3.55), Vector3(-1.1, 1.75, -0.4))
	k.solid_box(Vector3(1.1, 1.12, -3.55), Vector3(1.22, 1.75, -0.4))
	k.place(was)


static func _chassis(k: RefCounted, paint: Color, gone: Array, burnt: float) -> void:
	k.col = DARK
	for x: float in [-0.42, 0.42]:
		k.box(Vector3(x - 0.05, 0.62, -3.5), Vector3(x + 0.05, 0.84, 3.2), M)
	for z: float in [-3.4, -1.4, 0.3, 2.9]:
		k.box(Vector3(-0.42, 0.66, z - 0.05), Vector3(0.42, 0.8, z + 0.05), M)
	var i := 0
	for z: float in [2.25, -1.45, -2.75]:
		k.tube(PackedVector3Array([Vector3(-0.95, 0.5, z), Vector3(0.95, 0.5, z)]), 0.075, M, 8)
		k.lathe(Vector3(0.05, 0.28, z), PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.17, 0.06), Vector2(0.21, 0.22), Vector2(0.17, 0.38), Vector2(0.02, 0.44)]), 10, M)
		for s: float in [-1.0, 1.0]:
			for q: float in [-0.14, 0.14]:   # leaf springs
				k.bar(Vector3(s * 0.52, 0.56, z), Vector3(s * 0.52, 0.72, z + q * 4.0), 0.07, 0.05, M)
			if not i in gone:
				k.wheel(Vector3(s * 1.0, 0.5 - 0.03 * burnt, z), 0.5, 0.25, M, TYRE, paint, 1.0 if burnt > 0.75 and i % 2 == 0 else 0.0)
				if z < 0.0:
					k.wheel(Vector3(s * 0.72, 0.5 - 0.03 * burnt, z), 0.5, 0.24, M, TYRE, paint)
			i += 1
	k.col = paint
	k.box(Vector3(-1.18, 0.62, 3.3), Vector3(1.18, 0.86, 3.4), M)      # bumper
	for s: float in [-1.0, 1.0]:
		k.bar(Vector3(s * 0.42, 0.74, 3.1), Vector3(s * 0.42, 0.74, 3.32), 0.09, 0.14, M)
		k.box(Vector3(s * 0.98 - 0.16, 0.5, -0.02), Vector3(s * 0.98 + 0.16, 0.95, 0.62), M)   # tank and tool box under the doors
		k.tube(PackedVector3Array([Vector3(s * 0.75, 0.74, 3.42), Vector3(s * 0.75, 0.62, 3.47), Vector3(s * 0.75, 0.62, 3.4)]), 0.02, M, 5)


static func _bonnet(k: RefCounted, paint: Color, up: bool, burnt: float) -> void:
	# mudguards: flat plates bent over the wheels
	for s: float in [-1.0, 1.0]:
		var rows := []
		for x: float in [0.62, 1.2]:
			var row := []
			for p: Vector2 in [Vector2(1.45, 0.82), Vector2(1.62, 1.02), Vector2(1.9, 1.1), Vector2(2.6, 1.1), Vector2(2.92, 1.04), Vector2(3.12, 0.86)]:
				row.append(Vector3(s * x, p.y - 0.03 * float(x > 1.0), p.x))
			rows.append(row)
		k.sheet(rows, M)
		k.sheet([rows[1], (rows[1] as Array).map(func(v: Vector3) -> Vector3: return v - Vector3(s * 0.01, 0.07, 0))], M)
	var base := 1.02
	var sides := []
	for z: float in [0.62, 1.4, 2.4, 3.0, 3.1]:
		var w := lerpf(0.62, 0.5, (z - 0.62) / 2.4)
		var h := lerpf(1.62, 1.5, (z - 0.62) / 2.4)
		sides.append(PackedVector3Array([Vector3(-w, base - 0.28, z), Vector3(-w, h - 0.12, z), Vector3(-w * 0.86, h - 0.02, z), Vector3(-w * 0.4, h + 0.03, z), Vector3(w * 0.4, h + 0.03, z), Vector3(w * 0.86, h - 0.02, z), Vector3(w, h - 0.12, z), Vector3(w, base - 0.28, z)]))
	k.loft(sides, M, false, true, (func(_i: int, j: int) -> bool: return j in [1, 2, 3, 4, 5]) if up else Callable())
	if up:   # the lid leans back against the windscreen; the engine shows
		var lid := []
		for x: float in [-0.58, -0.3, 0.0, 0.3, 0.58]:
			lid.append([Vector3(x, 1.6 + 0.04 * cos(x * 2.0), 0.72), Vector3(x * 0.95, 2.2, 0.98), Vector3(x * 0.85, 2.85, 1.3)])
		k.sheet(lid, M)
		k.col = DARK
		k.box(Vector3(-0.2, 0.8, 1.0), Vector3(0.2, 1.36, 2.5), M)
		for q in 6:
			k.cyl(Vector3(0.0, 1.36, 1.15 + q * 0.22), 0.07, 0.07, M, 8)
		k.tube(PackedVector3Array([Vector3(0.25, 1.2, 1.0), Vector3(0.3, 1.25, 1.6), Vector3(0.28, 1.15, 2.4)]), 0.05, M, 6)
		k.cyl(Vector3(-0.32, 1.2, 1.3), 0.13, 0.22, M, 10)
	# radiator with upright bars and a lamp on each side
	k.col = DARK
	k.box(Vector3(-0.46, 0.78, 2.98), Vector3(0.46, 1.46, 3.02), M)
	k.col = paint
	for q in 9:
		var x := -0.44 + q * 0.11
		if burnt > 0.5 and q in [3, 6]:
			continue
		k.box(Vector3(x - 0.014, 0.76, 3.06), Vector3(x + 0.014, 1.48, 3.12), M)
	for y: float in [0.76, 1.48]:
		k.box(Vector3(-0.5, y - 0.03, 3.05), Vector3(0.5, y + 0.03, 3.13), M)
	for s: float in [-1.0, 1.0]:
		var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 0.84, 1.24, 2.98)))
		k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.02, -0.12), Vector2(0.09, -0.08), Vector2(0.115, 0.04), Vector2(0.115, 0.07)]), 12, M)
		k.col = Color(0.05, 0.055, 0.055)
		k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.105, 0.06), Vector2(0.001, 0.045)]), 12, M)
		k.col = paint
		k.place(was)
		k.tube(PackedVector3Array([Vector3(s * 0.68, 1.06, 3.08), Vector3(s * 0.68, 1.42, 3.12), Vector3(s * 1.0, 1.42, 3.12), Vector3(s * 1.0, 1.06, 3.08)]), 0.016, M, 5)


static func _cab(k: RefCounted, paint: Color, pale: Color, burnt: float) -> void:
	k.col = paint
	k.box(Vector3(-1.12, 0.95, 0.5), Vector3(1.12, 1.62, 0.62), M)        # firewall
	k.box(Vector3(-1.12, 0.9, -0.42), Vector3(1.12, 0.98, 0.5), M)        # floor
	k.box(Vector3(-1.12, 0.95, -0.42), Vector3(1.12, 1.95, -0.35), M)     # back
	k.box(Vector3(-1.12, 1.95, -0.42), Vector3(-0.45, 2.42, -0.35), M)
	k.box(Vector3(0.45, 1.95, -0.42), Vector3(1.12, 2.42, -0.35), M)
	for s: float in [-1.0, 1.0]:
		var hang := 0.0 if s < 0.0 else (0.85 if burnt > 0.4 else 0.0)      # one door hangs open
		var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.UP, -s * hang), Vector3(s * 1.12, 0, 0.5)))
		k.box(Vector3(-0.03, 0.98, -0.9), Vector3(0.03, 1.66, -0.02), M)
		k.box(Vector3(-0.035, 1.05, -0.82), Vector3(0.035, 1.1, -0.1), M)
		k.bar(Vector3(0, 1.66, -0.04), Vector3(0, 2.36, -0.2), 0.04, 0.04, M)
		k.bar(Vector3(0, 1.66, -0.88), Vector3(0, 2.36, -0.86), 0.04, 0.04, M)
		k.bar(Vector3(0, 2.36, -0.2), Vector3(0, 2.36, -0.86), 0.04, 0.04, M)
		k.tube(PackedVector3Array([Vector3(s * 0.05, 1.52, -0.78), Vector3(s * 0.07, 1.52, -0.66)]), 0.014, M, 5)
		k.place(was)
		k.tube(PackedVector3Array([Vector3(s * 1.12, 1.75, 0.55), Vector3(s * 1.36, 1.9, 0.66), Vector3(s * 1.36, 2.2, 0.66)]), 0.013, M, 5)
		k.tbox(Vector3(s * 1.36, 2.12, 0.67), Vector3(0.17, 0.26, 0.03), M, s * 0.3)
	# windscreen frame, two panes, and the roof
	for x: float in [-1.08, 0.0, 1.08]:
		k.bar(Vector3(x, 1.62, 0.56), Vector3(x, 2.4, 0.34), 0.06, 0.05, M)
	k.bar(Vector3(-1.1, 2.4, 0.34), Vector3(1.1, 2.4, 0.34), 0.07, 0.07, M)
	k.col = pale
	var roof := []
	for z: float in [0.42, 0.2, -0.1, -0.44]:
		var sag := 0.16 * burnt * (1.0 - absf(z) * 1.6)
		roof.append([Vector3(-1.15, 2.4, z), Vector3(-0.95, 2.5, z), Vector3(-0.3, 2.54 - sag, z), Vector3(0.3, 2.54 - sag * 1.3, z), Vector3(0.95, 2.5, z), Vector3(1.15, 2.4, z)])
	k.sheet(roof, M)
	# seat, wheel, dash
	k.col = Color(0.1, 0.095, 0.08)
	k.box(Vector3(-1.0, 0.98, -0.32), Vector3(1.0, 1.32, 0.05), M)
	k.box(Vector3(-1.0, 1.32, -0.34), Vector3(1.0, 1.85, -0.2), M)
	k.box(Vector3(-1.08, 1.4, 0.36), Vector3(1.08, 1.62, 0.52), M)
	k.ring(Vector3(-0.55, 1.62, 0.16), 0.22, 0.016, M, 16, Basis(Vector3.RIGHT, -0.9))
	k.tube(PackedVector3Array([Vector3(-0.55, 1.62, 0.16), Vector3(-0.55, 1.4, 0.42)]), 0.02, M, 5)


static func _bed(k: RefCounted, paint: Color) -> void:
	k.col = paint.darkened(0.15)
	k.box(Vector3(-1.2, 1.0, -3.55), Vector3(1.2, 1.1, -0.5), M)
	for z: float in [-3.3, -2.5, -1.7, -0.9]:
		k.box(Vector3(-1.15, 0.86, z - 0.05), Vector3(1.15, 1.0, z + 0.05), M)
	k.col = paint
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.18 - 0.03, 1.1, -3.55), Vector3(s * 1.18 + 0.03, 1.72, -0.5), M)
		for i in 7:
			var z := -3.45 + i * 0.48
			k.box(Vector3(s * 1.225 - 0.025, 1.02, z - 0.04), Vector3(s * 1.225 + 0.025, 1.74, z + 0.04), M)
		k.box(Vector3(s * 1.2 - 0.05, 1.7, -3.56), Vector3(s * 1.2 + 0.05, 1.77, -0.49), M)
		k.sheet([[Vector3(s * 0.62, 1.0, -2.05), Vector3(s * 1.2, 1.0, -2.05)], [Vector3(s * 0.62, 0.45, -3.6), Vector3(s * 1.2, 0.45, -3.6)]], M)
	k.box(Vector3(-1.2, 1.1, -0.56), Vector3(1.2, 1.72, -0.5), M)
	var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.RIGHT, -2.75), Vector3(0, 1.06, -3.56)))   # tailgate hangs down
	k.box(Vector3(-1.18, 0.0, -0.03), Vector3(1.18, 0.6, 0.03), M)
	for x: float in [-0.8, 0.0, 0.8]:
		k.box(Vector3(x - 0.04, 0.0, -0.06), Vector3(x + 0.04, 0.6, -0.03), M)
	k.place(was)


static func _canvas(k: RefCounted, burnt: float, torn: float) -> void:
	var rng: RandomNumberGenerator = k.rng
	k.col = DARK
	var bows := [-3.45, -2.72, -1.98, -1.25, -0.55]
	var skew := []
	for z: float in bows:
		var lean := rng.randf_range(-0.12, 0.12) * (1.0 + burnt)
		skew.append(lean)
		var p := PackedVector3Array([Vector3(-1.18, 1.72, z)])
		for a in 7:
			var t := PI * a / 6.0
			p.append(Vector3(-cos(t) * 1.16, 2.45 + sin(t) * 0.36, z + lean))
		p.append(Vector3(1.18, 1.72, z))
		k.tube(p, 0.02, M, 5)
	if burnt > 0.75:
		return
	k.col = Color(0.3, 0.29, 0.2).lerp(Color(0.16, 0.14, 0.11), burnt)
	var rows := []
	for i in (bows.size() - 1) * 3 + 1:
		var f := i / 3.0
		var a := mini(int(f), bows.size() - 2)
		var u := f - a
		var z := lerpf(bows[a], bows[a + 1], u)
		var lean := lerpf(skew[a], skew[a + 1], u)
		var sag := 0.13 * sin(u * PI)
		var row := []
		for j in 13:
			var t := j / 12.0
			var q := Vector3(-1.2, lerpf(1.6, 2.4, j / 2.0), z) if j < 2 else (Vector3(1.2, lerpf(2.4, 1.6, (j - 11) / 1.0), z) if j > 11 else Vector3(-cos(PI * (j - 2) / 8.0) * 1.18, 2.47 + sin(PI * (j - 2) / 8.0) * 0.37, z)) if j <= 10 or j > 11 else Vector3(1.2, 2.0, z)
			q.z += lean * clampf((q.y - 1.7) / 0.8, 0.0, 1.0)
			q.y -= sag * clampf((q.y - 2.2) / 0.5, 0.0, 1.0) * 1.5
			q.x *= 1.0 - sag * 0.25 * (1.0 - absf(t - 0.5) * 2.0)
			row.append(q)
		rows.append(row)
	var holes := {}
	for tries in int(26 * torn):
		var c := Vector2(rng.randf() * rows.size(), rng.randf() * 12.0)
		var r := rng.randf_range(0.6, 2.4)
		for i in rows.size() - 1:
			for j in 12:
				if Vector2(i + 0.5 - c.x, (j + 0.5 - c.y) * 0.8).length() < r:
					holes[Vector2i(i, j)] = true
	k.sheet(rows, "cloth", func(i: int, j: int) -> bool: return holes.has(Vector2i(i, j)))


static func _tank(k: RefCounted, paint: Color) -> void:
	k.col = DARK
	k.box(Vector3(-1.1, 0.95, -3.5), Vector3(1.1, 1.06, -0.55), M)
	k.col = paint
	var rings := []
	for p: Vector2 in [Vector2(-3.52, 0.3), Vector2(-3.5, 0.78), Vector2(-3.4, 0.95), Vector2(-2.9, 0.98), Vector2(-1.2, 0.98), Vector2(-0.72, 0.95), Vector2(-0.62, 0.78), Vector2(-0.6, 0.3)]:
		rings.append(k.oval(Vector3(0, 1.72, p.x), 1.1 * p.y, 0.7 * p.y, 20, 1.25))
	k.loft(rings, M)
	k.cap(rings[0], M, true)
	k.cap(rings[-1], M)
	for z: float in [-3.0, -1.1]:
		k.box(Vector3(-1.12, 1.02, z - 0.06), Vector3(1.12, 1.35, z + 0.06), M)
	for z: float in [-2.6, -1.5]:
		k.cyl(Vector3(0, 2.38, z), 0.26, 0.12, M, 14)
		k.ring(Vector3(0, 2.52, z), 0.2, 0.014, M, 14)
	k.box(Vector3(-0.28, 2.42, -3.3), Vector3(0.28, 2.45, -0.8), M)
	k.solid_box(Vector3(-1.05, 1.1, -3.5), Vector3(1.05, 2.35, -0.6))
