# CraterCamp - D-224 C: the people who came to measure the hole: S.O.U.P.'s field station on the eastern rim (two tents, a laboratory box, a mast, lamps on poles,
# a generator cart, a fence with signs) and the "scenic overlook" beside it. Also the power line that the blast bent and the trees it laid flat.
# Tool time only. Depends on: crater_mesh.gd, SignMaker, PropStream (models of data/art/prop_catalog.json).
extends RefCounted

const M := "metal"
const CANVAS := Color(0.36, 0.35, 0.25)
const STEEL := Color(0.33, 0.34, 0.33)
const OLIVE := Color(0.27, 0.29, 0.2)
const WHITE := Color(0.62, 0.62, 0.58)


# A frame tent w x l x (wall, ridge) m, door at +z. torn 0..1, down: collapsed at the back.
static func tent(k: RefCounted, w: float, l: float, wall: float, ridge: float, torn: float, down: float) -> void:
	var rng: RandomNumberGenerator = k.rng
	var n := maxi(3, ceili(l / 1.1))
	var rows := []
	for i in n + 1:
		var z := lerpf(-l * 0.5, l * 0.5, float(i) / n)
		var drop := down * smoothstep(0.75, 0.0, float(i) / n)
		var sag := 0.07 if i % 2 == 1 else 0.0
		var row := []
		for q: Array in [[-0.5, 0.0], [-0.5, 0.5], [-0.5, 1.0], [-0.34, 0.33], [-0.17, 0.67], [0.0, 1.0], [0.17, 0.67], [0.34, 0.33], [0.5, 1.0], [0.5, 0.5], [0.5, 0.0]]:
			var x: float = q[0] * w
			var y: float = q[1] * wall if absf(q[0]) == 0.5 else wall + q[1] * (ridge - wall)
			y = lerpf(y, minf(y, 0.28 + 0.25 * rng.randf()), drop) - sag * float(y > wall * 0.6)
			row.append(Vector3(x * (1.0 + 0.12 * drop) + rng.randf_range(-0.04, 0.04), maxf(y, 0.02), z + rng.randf_range(-0.05, 0.05)))
		rows.append(row)
	var holes := {}
	for tries in int(14 * torn):
		var c := Vector2(rng.randf() * n, rng.randf() * 10.0)
		var r := rng.randf_range(0.5, 1.5)
		for i in n:
			for j in 10:
				if Vector2(i + 0.5 - c.x, j + 0.5 - c.y).length() < r:
					holes[Vector2i(i, j)] = true
	k.col = CANVAS
	k.sheet(rows, "cloth", func(i: int, j: int) -> bool: return holes.has(Vector2i(i, j)))
	for e: float in [-1.0, 1.0]:   # gables; the front one has its door flaps tied back
		if e < 0.0 and down > 0.3:
			continue
		var z := e * l * 0.5
		var gap := 0.75 if e > 0.0 else 0.0
		for s: float in [-1.0, 1.0]:
			k.sheet([[Vector3(s * w * 0.5, 0.02, z), Vector3(s * w * 0.5, wall, z)], [Vector3(s * (gap + 0.25), 0.02, z), Vector3(s * (w * 0.25 + gap * 0.2), wall + (ridge - wall) * 0.5, z)], [Vector3(s * gap, 0.02, z + 0.1 * gap), Vector3(s * gap * 0.1, ridge - 0.05, z)]], "cloth")
	k.col = STEEL
	for i in range(0, n + 1, 2):
		var z := lerpf(-l * 0.5, l * 0.5, float(i) / n)
		if down > 0.3 and i < n * 0.6:
			continue
		k.tube(PackedVector3Array([Vector3(-w * 0.5 + 0.04, 0, z), Vector3(-w * 0.5 + 0.04, wall - 0.05, z), Vector3(0, ridge - 0.05, z), Vector3(w * 0.5 - 0.04, wall - 0.05, z), Vector3(w * 0.5 - 0.04, 0, z)]), 0.025, M, 5)
	for s: float in [-1.0, 1.0]:   # guy ropes
		for i in range(0, n + 1, 2):
			var z := lerpf(-l * 0.5, l * 0.5, float(i) / n)
			if down < 0.3 or i > n * 0.6:
				k.tube(PackedVector3Array([Vector3(s * w * 0.5, wall, z), Vector3(s * (w * 0.5 + 1.3), 0.0, z)]), 0.008, M, 3)
	if down < 0.3:
		for s: float in [-1.0, 1.0]:
			k.solid_box(Vector3(s * w * 0.5 - 0.06, 0, -l * 0.5), Vector3(s * w * 0.5 + 0.06, wall, l * 0.5))
		k.solid_box(Vector3(-w * 0.5, 0, -l * 0.5 - 0.05), Vector3(w * 0.5, wall, -l * 0.5 + 0.05))


# The laboratory: a steel box on skids, 6.1 x 2.5 x 2.6 m, its double door open at +z, benches and dead instruments inside.
static func lab(k: RefCounted) -> void:
	var w := 1.25
	var l := 3.05
	var h := 2.7
	var f := 0.18
	k.col = WHITE
	for s: float in [-1.0, 1.0]:   # ribbed walls, outside and inside
		var out := []
		var steps := 40
		for i in steps + 1:
			var z := lerpf(-l, l, float(i) / steps)
			var d := 0.035 if i % 4 < 2 else 0.0
			out.append([Vector3(s * (w - d), f, z), Vector3(s * (w - d), h, z)])
		k.sheet(out, M)
	k.box(Vector3(-w, f, -l), Vector3(w, h, -l + 0.05), M)
	k.box(Vector3(-w, h, -l), Vector3(w, h + 0.05, l), M)
	k.col = STEEL.darkened(0.2)
	k.box(Vector3(-w, f - 0.06, -l), Vector3(w, f, l), M)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.8 - 0.1, 0, -l), Vector3(s * 0.8 + 0.1, f - 0.06, l), M)
		for z: float in [-l, l]:
			k.box(Vector3(s * w - 0.07, 0.1, z - 0.07), Vector3(s * w + 0.07, h + 0.08, z + 0.07), M)
		k.box(Vector3(s * w - 0.06, h - 0.04, -l), Vector3(s * w + 0.06, h + 0.08, l), M)
	k.box(Vector3(-w, h - 0.04, l - 0.06), Vector3(w, h + 0.08, l + 0.06), M)
	k.col = WHITE
	for s: float in [-1.0, 1.0]:   # the doors stand open
		var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.UP, s * (2.0 if s > 0.0 else 1.75)), Vector3(s * w, 0, l + 0.03)))
		k.box(Vector3(-s * w if s > 0.0 else 0.0, f, -0.03), Vector3(0.0 if s > 0.0 else w, h, 0.03), M)
		k.place(was)
	# benches, racks, a chair on its back
	k.col = Color(0.42, 0.42, 0.4)
	k.box(Vector3(-w + 0.08, 0.95, -2.8), Vector3(-w + 0.75, 1.0, 1.4), M)
	for z: float in [-2.7, -0.7, 1.3]:
		k.bar(Vector3(-w + 0.7, f, z), Vector3(-w + 0.7, 0.95, z), 0.05, 0.05, M)
	k.box(Vector3(w - 0.65, f, -2.8), Vector3(w - 0.1, 2.05, -1.3), M)
	k.col = Color(0.12, 0.125, 0.12)
	for y: float in [0.45, 0.85, 1.25, 1.65]:
		k.box(Vector3(w - 0.69, y, -2.72), Vector3(w - 0.65, y + 0.32, -2.1), M)
		k.box(Vector3(w - 0.69, y, -2.0), Vector3(w - 0.65, y + 0.32, -1.38), M)
	k.col = Color(0.5, 0.49, 0.43)
	for q: Array in [[-2.4, 0.42, 0.4], [-1.7, 0.3, 0.26], [-0.9, 0.46, 0.38], [0.2, 0.36, 0.2]]:
		k.tbox(Vector3(-w + 0.42, 1.0 + q[2] * 0.5, q[0]), Vector3(0.4, q[2], q[1]), M, 0.2 * sin(q[0] * 9.0))
	k.solid_box(Vector3(-w - 0.05, 0, -l), Vector3(-w + 0.05, h, l))
	k.solid_box(Vector3(w - 0.05, 0, -l), Vector3(w + 0.05, h, l))
	k.solid_box(Vector3(-w, 0, -l - 0.05), Vector3(w, h, -l + 0.05))
	k.solid_box(Vector3(-w, 0, -l), Vector3(w, f, l))
	k.solid_box(Vector3(-w, h, -l), Vector3(w, h + 0.1, l))
	k.solid_box(Vector3(-w, 0, -2.8), Vector3(-w + 0.75, 1.0, 1.4))
	k.solid_box(Vector3(w - 0.65, 0, -2.8), Vector3(w, 2.05, -1.3))
	k.solid(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.02, l + 0.42)), Vector3(2.3, 0.1, 1.0))   # step up
	k.col = STEEL.darkened(0.2)
	k.tbox(Vector3(0, 0.05, l + 0.42), Vector3(2.0, 0.06, 0.95), M, 0.0, 0.17)


# Lattice mast h m high with a dish and whip aerials, held by three wires.
static func mast(k: RefCounted, h: float, lean: float) -> void:
	k.col = Color(0.42, 0.2, 0.15)
	var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.BACK, lean), Vector3.ZERO))
	var c := [Vector3(0.22, 0, 0.13), Vector3(-0.22, 0, 0.13), Vector3(0, 0, -0.26)]
	for i in 3:
		k.tube(PackedVector3Array([c[i], c[i] + Vector3.UP * h]), 0.034, M, 5)
		var y := 0.2
		var side := i
		while y < h - 0.7:
			k.tube(PackedVector3Array([c[side % 3] + Vector3.UP * y, c[(side + 1) % 3] + Vector3.UP * (y + 0.6)]), 0.018, M, 4)
			side += 1
			y += 0.6
	k.col = WHITE
	var dish: Transform3D = k.frame * Transform3D(Basis(Vector3.RIGHT, 1.2).rotated(Vector3.UP, 0.8), Vector3(0.3, h - 1.2, 0.2))
	var here: Transform3D = k.place(dish)
	k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.3, 0.05), Vector2(0.55, 0.17), Vector2(0.72, 0.32)]), 18, M)
	k.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.03, 0.015), Vector2(0.3, 0.065), Vector2(0.55, 0.185), Vector2(0.72, 0.325)]), 18, M, 0.0, TAU, true)
	k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.55, 0)]), 0.014, M, 5)
	k.place(here)
	k.col = STEEL
	for s: float in [-0.2, 0.2]:
		k.tube(PackedVector3Array([Vector3(s, h - 0.3, 0), Vector3(s * 1.4, h + 1.9, 0.0)]), 0.012, M, 4)
	k.place(was)
	var top: Vector3 = Basis(Vector3.BACK, lean) * Vector3(0, h * 0.8, 0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		k.tube(PackedVector3Array([top, Vector3(cos(a) * h * 0.45, 0.0, sin(a) * h * 0.45)]), 0.014, M, 3)
	k.solid_box(Vector3(-0.3, 0, -0.3), Vector3(0.3, h, 0.3))


# Lamps on a tripod mast (dead), 3.4 m.
static func lamps(k: RefCounted) -> void:
	k.col = Color(0.55, 0.44, 0.1)
	for i in 3:
		var a := TAU * i / 3.0
		k.tube(PackedVector3Array([Vector3(0, 1.1, 0), Vector3(cos(a) * 0.75, 0.0, sin(a) * 0.75)]), 0.022, M, 5)
	k.tube(PackedVector3Array([Vector3(0, 0.3, 0), Vector3(0, 3.3, 0)]), 0.03, M, 6)
	k.bar(Vector3(-0.6, 3.3, 0), Vector3(0.6, 3.3, 0), 0.05, 0.05, M)
	for x: float in [-0.42, 0.42]:
		k.col = Color(0.16, 0.16, 0.15)
		k.tbox(Vector3(x, 3.42, 0.05), Vector3(0.44, 0.32, 0.14), M, 0.0, 0.3)
		k.col = Color(0.55, 0.57, 0.55)
		k.tbox(Vector3(x, 3.4, 0.128), Vector3(0.38, 0.26, 0.01), M, 0.0, 0.3)
	k.solid_box(Vector3(-0.15, 0, -0.15), Vector3(0.15, 3.4, 0.15))


# Generator on a two-wheeled cart.
static func generator(k: RefCounted) -> void:
	k.col = OLIVE
	k.box(Vector3(-0.75, 0.55, -1.2), Vector3(0.75, 1.55, 1.0), M)
	k.box(Vector3(-0.8, 1.55, -1.25), Vector3(0.8, 1.62, 1.05), M)
	k.col = OLIVE.darkened(0.45)
	for i in 9:
		k.box(Vector3(-0.6 + i * 0.14, 0.75, 1.0), Vector3(-0.54 + i * 0.14, 1.4, 1.02), M)
	k.box(Vector3(0.75, 0.8, -0.9), Vector3(0.77, 1.35, -0.1), M)
	k.bar(Vector3(-0.35, 0.5, 1.0), Vector3(0, 0.5, 2.1), 0.08, 0.1, M)
	k.bar(Vector3(0.35, 0.5, 1.0), Vector3(0, 0.5, 2.1), 0.08, 0.1, M)
	k.tube(PackedVector3Array([Vector3(0, 0.5, 2.0), Vector3(0, 0.0, 2.0)]), 0.035, M, 6)
	k.tube(PackedVector3Array([Vector3(-0.4, 1.6, -0.8), Vector3(-0.4, 1.95, -0.8), Vector3(-0.4, 2.02, -0.95)]), 0.04, M, 7)
	for s: float in [-1.0, 1.0]:
		k.wheel(Vector3(s * 0.88, 0.36, -0.2), 0.36, 0.2, M, Color(0.08, 0.08, 0.075), OLIVE)
	k.solid_box(Vector3(-0.8, 0, -1.25), Vector3(0.8, 1.6, 1.05))


# Railing of pipes, with what is left of a boardwalk: the overlook. w along x, d along z (the hole is towards -z).
static func overlook(k: RefCounted, w: float, d: float) -> void:
	var rng: RandomNumberGenerator = k.rng
	for i in int(d / 0.17):
		if i in [4, 11]:
			continue
		k.col = Color(0.5, 0.42, 0.32).darkened(rng.randf() * 0.25)
		k.tbox(Vector3(rng.randf_range(-0.05, 0.05), 0.16 + rng.randf() * 0.01, -d * 0.5 + 0.085 + i * 0.17), Vector3(w, 0.04, 0.15), "wood", rng.randf_range(-0.012, 0.012))
	k.col = Color(0.36, 0.3, 0.23)
	for x: float in [-w * 0.45, 0.0, w * 0.45]:
		k.box(Vector3(x - 0.05, -0.35, -d * 0.5), Vector3(x + 0.05, 0.14, d * 0.5), "wood")
	k.col = STEEL
	for x in int(w / 1.5) + 1:
		var at := Vector3(-w * 0.5 + x * 1.5, 0.16, -d * 0.5 + 0.06)
		k.tube(PackedVector3Array([at, at + Vector3.UP * 1.05]), 0.03, M, 6)
	for y: float in [0.6, 1.2]:
		k.tube(PackedVector3Array([Vector3(-w * 0.5, y, -d * 0.5 + 0.06), Vector3(w * 0.12, y, -d * 0.5 + 0.06), Vector3(w * 0.25, y - 0.1, -d * 0.5 - 0.12), Vector3(w * 0.5, y, -d * 0.5 + 0.06)]), 0.025, M, 6)
	# coin binoculars
	var was: Transform3D = k.place(k.frame * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-w * 0.2, 0.18, -d * 0.5 + 0.6)))
	k.col = Color(0.2, 0.26, 0.28)
	k.cyl(Vector3.ZERO, 0.2, 0.05, M, 12)
	k.cyl(Vector3.ZERO, 0.07, 1.15, M, 10)
	for x: float in [-0.13, 0.13]:
		k.tube(PackedVector3Array([Vector3(x, 1.38, 0.2), Vector3(x, 1.33, -0.32)]), 0.095, M, 12)
	k.tbox(Vector3(0, 1.32, 0.02), Vector3(0.36, 0.3, 0.3), M)
	k.place(was)
	k.solid_box(Vector3(-w * 0.5, -0.3, -d * 0.5), Vector3(w * 0.5, 0.18, d * 0.5))
	k.solid(Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.03, d * 0.5 + 0.4)), Vector3(w, 0.08, 1.1))
	k.solid_box(Vector3(-w * 0.5, 0.1, -d * 0.5), Vector3(w * 0.5, 1.4, -d * 0.5 + 0.12))
	k.col = Color(0.45, 0.38, 0.29)
	k.tbox(Vector3(0, 0.04, d * 0.5 + 0.42), Vector3(w * 0.6, 0.04, 1.0), "wood", 0.0, 0.17)


# A wooden power pole snapped or bent by the blast. lean = radians away along +z.
static func pole(k: RefCounted, h: float, lean: float, broken: bool) -> void:
	k.col = Color(0.27, 0.22, 0.17)
	var b := Basis(Vector3.RIGHT, lean)
	var top := h * (0.45 if broken else 1.0)
	k.stick(PackedVector3Array([Vector3(0, -0.6, 0), b * Vector3(0, top * 0.5, 0), b * Vector3(0, top, 0)]), 0.17, 0.12, "wood", 8)
	k.solid(Transform3D(b, b * Vector3(0, top * 0.5, 0)), Vector3(0.3, top, 0.3))
	var was: Transform3D = k.frame
	if broken:   # the upper half hangs from the break, its head on the ground
		var at := b * Vector3(0, top, 0)
		var end := Vector3(0.6, 0.25, at.z + sqrt(maxf(h * h * 0.3 - at.y * at.y, 1.0)))
		k.stick(PackedVector3Array([at + Vector3(0.12, -0.1, 0), end]), 0.13, 0.1, "wood", 8)
		var z := (end - at).normalized()
		var x := Vector3.UP.cross(z).normalized()
		k.place(k.frame * Transform3D(Basis(x, z, x.cross(z)), end - z * 0.6))
	else:
		k.place(k.frame * Transform3D(b, b * Vector3(0, top - 0.5, 0)))
	k.bar(Vector3(-1.2, 0, 0.14), Vector3(1.2, 0.08, 0.14), 0.1, 0.12, "wood")
	k.col = Color(0.3, 0.17, 0.12)
	for x: float in [-1.1, -0.45, 1.1]:
		k.cyl(Vector3(x, 0.08, 0.14), 0.045, 0.14, M, 7)
	k.col = STEEL
	k.cyl(Vector3(0.32, -1.35, 0.1), 0.24, 0.75, M, 12)
	k.place(was)


# A tree the blast has laid down, crown towards +z, burnt: h m long.
static func fallen_tree(k: RefCounted, h: float, seed_: int, solid_too: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	k.col = Color(0.085, 0.075, 0.066).lightened(rng.randf() * 0.09)
	var pts := PackedVector3Array()
	for i in 6:
		var f := i / 5.0
		pts.append(Vector3(rng.randf_range(-0.25, 0.25) * f * 2.0, 0.28 + 0.5 * f + 0.15 * sin(f * 5.0 + seed_), f * h))
	var r := h * 0.026 + 0.05
	k.stick(pts, r, r * 0.3, "wood", 7)
	for i in 7:   # roots torn out
		var a := TAU * i / 7.0
		k.stick(PackedVector3Array([pts[0], pts[0] + Vector3(cos(a) * 0.5, sin(a) * 0.5, -0.25), pts[0] + Vector3(cos(a + 0.4) * rng.randf_range(0.7, 1.2), sin(a + 0.4) * rng.randf_range(0.5, 1.1), -0.5)]), r * 0.45, 0.02, "wood", 4)
	for i in int(5 + h * 0.6):   # stumps of branches
		var f := rng.randf_range(0.3, 0.97)
		var at := pts[int(f * 5.0)].lerp(pts[mini(int(f * 5.0) + 1, 5)], fposmod(f * 5.0, 1.0))
		var a := rng.randf_range(-0.4, PI + 0.4)
		var out := Vector3(cos(a), sin(a), rng.randf_range(0.4, 1.1)).normalized() * h * rng.randf_range(0.07, 0.2)
		k.stick(PackedVector3Array([at, at + out * 0.5 + Vector3(0, 0.1, 0), at + out + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.3), 0)]), r * 0.35, 0.012, "wood", 4)
	if solid_too:
		k.solid(Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 0.45, h * 0.42)), Vector3(r * 2.0, r * 2.0, h * 0.84))


# A burnt stump or a bare trunk still standing, leaning away.
static func snag(k: RefCounted, h: float, lean: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	k.col = Color(0.075, 0.066, 0.06)
	var b := Basis(Vector3.RIGHT, lean)
	var pts := PackedVector3Array([Vector3(0, -0.4, 0)])
	for i in range(1, 5):
		pts.append(b * Vector3(rng.randf_range(-0.12, 0.12) * i, h * i / 4.0, 0.03 * i * i))
	k.stick(pts, 0.1 + h * 0.022, 0.05, "wood", 7)
	for i in int(h * 0.9):
		var f := rng.randf_range(0.45, 0.95)
		var at := pts[0].lerp(pts[4], f)
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0.6, sin(a)).normalized() * rng.randf_range(0.5, 1.5)
		k.stick(PackedVector3Array([at, at + out * 0.6, at + out + Vector3(0, 0.2, 0.25)]), 0.05, 0.012, "wood", 4)
	k.solid(Transform3D(b, b * Vector3(0, h * 0.5, 0)), Vector3(0.35, h, 0.35))


# A length of chain-link fence, bent over: n bays of 2.4 m along x.
static func fence(k: RefCounted, n: int, lean: float) -> void:
	k.col = STEEL
	var b := Basis(Vector3.RIGHT, lean)
	for i in n + 1:
		var x := (i - n * 0.5) * 2.4
		k.tube(PackedVector3Array([Vector3(x, -0.3, 0), b * Vector3(x, 2.1, 0)]), 0.028, M, 6)
	k.tube(PackedVector3Array([b * Vector3(-n * 1.2, 2.05, 0), b * Vector3(n * 1.2, 2.05, 0)]), 0.02, M, 5)
	var step := 0.34   # coarse links: read as a net without a texture
	for s: float in [-1.0, 1.0]:
		var x := -n * 1.2 - 2.0
		while x < n * 1.2 + 2.0:
			var p := Vector2(x, 0.08)
			var q := Vector2(x + s * 1.95, 2.03)
			var lo := -n * 1.2
			var hi := n * 1.2
			var t0 := 0.0
			var t1 := 1.0
			for lim: Array in [[lo, 1.0], [hi, -1.0]]:
				var fa: float = (p.x - lim[0]) * lim[1]
				var fb: float = (q.x - lim[0]) * lim[1]
				if fa < 0.0 and fb < 0.0:
					t0 = 2.0
				elif fa < 0.0:
					t0 = maxf(t0, fa / (fa - fb))
				elif fb < 0.0:
					t1 = minf(t1, fa / (fa - fb))
			if t0 < t1:
				var u := p.lerp(q, t0)
				var v := p.lerp(q, t1)
				k.tube(PackedVector3Array([b * Vector3(u.x, u.y, 0), b * Vector3(v.x, v.y, 0)]), 0.006, M, 3)
			x += step
	k.solid(Transform3D(b, b * Vector3(0, 1.05, 0)), Vector3(n * 2.4, 2.1, 0.08))
