# ElevatorYard - D-219 the ground round the Bunge elevator: concrete drive and gravel lot, sheds on the west side, the drive-through dump shed with its
# grate, truck scale and office, the siding with two hopper cars, grain trailers, spilled corn, blocks and drums (cover for the fight at the foot).
# Tool time only. Depends on: ElevatorParts, WornFurniture, WornTrim, landmark_parts.gd.
extends RefCounted

const P := preload("res://tools/landmarks/elevator/parts.gd")
const Parts := preload("res://tools/landmarks/landmark_parts.gd")
const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func build(k: LandmarkKit, d: Dictionary) -> void:
	for g: Array in d.yard.ground:   # [x0, z0, x1, z1, y, mat]: drawn only, landmark_floors makes them solid
		k.quad(Vector3(g[0], g[4], g[1]), Vector3(g[0], g[4], g[3]), Vector3(g[2], g[4], g[3]), Vector3(g[2], g[4], g[1]), g[5])
	for s: Array in d.measured.sheds:   # [x0, z0, x1, z1, height, door side, door at]
		_shed(k, s)
	_canopy(k, d.measured.canopy)
	_dump_shed(k, d.measured.dump_shed)
	_scale(k, d.measured.scale_office)
	_control_room(k, d)
	_siding(k, d.yard.siding)
	for t: Array in d.yard.trailers:
		_trailer(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(t[2]))), Vector3(t[0], 0, t[1])), t[3])
	for b: Array in d.yard.barriers:
		_barrier(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[2]))), Vector3(b[0], 0, b[1])))
	for c: Array in d.yard.corn:     # [x, z, r, h, y]
		var y := float(c[4])
		Smooth.lathe(k, Transform3D(Basis(Vector3.UP, float(c[0])), Vector3(c[0], y, c[1])), [[c[2], 0.0], [float(c[2]) * 0.72, float(c[3]) * 0.30], [float(c[2]) * 0.38, float(c[3]) * 0.68], [float(c[2]) * 0.12, float(c[3]) * 0.94], [0.0, c[3]]], "corn", 20)
		if float(c[3]) > 0.7:
			P.solid(k, Vector3(float(c[0]) - float(c[2]) * 0.45, 0, float(c[1]) - float(c[2]) * 0.45), Vector3(float(c[0]) + float(c[2]) * 0.45, float(c[3]) * 0.6, float(c[1]) + float(c[2]) * 0.45))
	for b: Array in d.yard.barrels:
		WornFurniture.barrel(k, Transform3D(Basis(Vector3.UP, float(b[0]) * 1.7), Vector3(b[0], 0.03, b[1])), b[2])
	for c: Array in d.yard.crates:
		WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(c[3]))), Vector3(c[0], float(c[4]), c[1])), Vector3(c[2], c[2], c[2]), "crate_board")


static func _shed(k: LandmarkKit, s: Array) -> void:
	var h := float(s[4])
	P.block(k, Vector3(s[0], 0, s[1]), Vector3(s[2], h, s[3]), "shed_wall", true, ["bottom", "top"])
	P.block(k, Vector3(float(s[0]) - 0.25, h, float(s[1]) - 0.25), Vector3(float(s[2]) + 0.25, h + 0.18, float(s[3]) + 0.25), "galv_roof")
	P.block(k, Vector3(float(s[0]) - 0.12, 0, float(s[1]) - 0.12), Vector3(float(s[2]) + 0.12, 0.6, float(s[3]) + 0.12), "slab", false, ["bottom"])
	var zm := (float(s[1]) + float(s[3])) * 0.5
	k._draw_box(Transform3D(Basis(), Vector3(float(s[0]) - 0.03, 1.9, zm)), Vector3(0.1, 3.4, 3.2), "rust", [])
	for i in 4:
		k._draw_box(Transform3D(Basis(), Vector3(float(s[0]) - 0.09, 0.4 + i * 1.0, zm)), Vector3(0.05, 0.08, 3.2), "frame_steel", [])
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.0), Vector3((float(s[0]) + float(s[2])) * 0.5, h - 1.6, float(s[3]) + 0.02)), Vector3(1.6, 0.9, 0.06), "void_dark", [])


# Long low roof over the load-out along the west side: posts, a sagging sheet.
static func _canopy(k: LandmarkKit, c: Array) -> void:
	var h := float(c[4])
	var n := 10
	for i in n + 1:
		var z := lerpf(c[1], c[3], float(i) / n)
		P.bar(k, Vector3(float(c[0]) + 0.2, 0, z), Vector3(float(c[0]) + 0.2, h, z), 0.16, 0.16, "frame_steel", true)
		P.bar(k, Vector3(c[0], h, z), Vector3(c[2], h + 0.5, z), 0.10, 0.18, "frame_steel")
		if i < n and not i in [3, 7]:
			var z2 := lerpf(c[1], c[3], float(i + 1) / n)
			var a := Vector3(c[0], h + 0.12, (z + z2) * 0.5)
			var b := Vector3(c[2], h + 0.62, (z + z2) * 0.5)
			P.bar(k, a, b, z2 - z + 0.05, 0.03, "galv_roof", true)


static func _dump_shed(k: LandmarkKit, s: Array) -> void:
	var h := float(s[4])
	var x0 := float(s[0]); var z0 := float(s[1]); var x1 := float(s[2]); var z1 := float(s[3])
	for x: float in [x0, x1]:   # two long walls, open at both ends; trucks drove through
		var gaps := [[(z1 - z0) * 0.5, 0.8, 0.0, 2.3]] if x == x1 else []
		Parts.wall(k, Vector2(x, z0), Vector2(x, z1), 0.12, 0.0, h, "shed_wall", gaps, 2.3)
	for i in 7:
		var z := lerpf(z0, z1, i / 6.0)
		for x: float in [x0, x1]:
			P.bar(k, Vector3(x, 0, z), Vector3(x, h, z), 0.2, 0.2, "frame_steel", true)
		P.bar(k, Vector3(x0, h, z), Vector3((x0 + x1) * 0.5, h + 0.7, z), 0.12, 0.24, "frame_steel")
		P.bar(k, Vector3((x0 + x1) * 0.5, h + 0.7, z), Vector3(x1, h, z), 0.12, 0.24, "frame_steel")
		if i < 6:
			var z2 := lerpf(z0, z1, (i + 1) / 6.0)
			for q: Array in [[x0 - 0.3, h + 0.02, (x0 + x1) * 0.5, h + 0.86], [(x0 + x1) * 0.5, h + 0.86, x1 + 0.3, h + 0.02]]:
				if i == 4 and q[0] < x0:
					continue
				P.bar(k, Vector3(q[0], q[1], (z + z2) * 0.5), Vector3(q[2], q[3], (z + z2) * 0.5), z2 - z + 0.04, 0.03, "galv_roof", true)
	var mid := (x0 + x1) * 0.5
	var zp := (z0 + z1) * 0.5
	k.quad(Vector3(mid - 1.6, 0.03, zp - 4.0), Vector3(mid - 1.6, 0.03, zp + 4.0), Vector3(mid + 1.6, 0.03, zp + 4.0), Vector3(mid + 1.6, 0.03, zp - 4.0), "void_dark")
	var x := mid - 1.6
	while x <= mid + 1.61:
		P.bar(k, Vector3(x, 0.07, zp - 4.0), Vector3(x, 0.07, zp + 4.0), 0.03, 0.08, "frame_steel")
		x += 0.16
	P.solid(k, Vector3(mid - 1.7, -0.1, zp - 4.1), Vector3(mid + 1.7, 0.10, zp + 4.1))
	for s2: float in [-1.0, 1.0]:   # tyre curbs
		P.block(k, Vector3(mid + s2 * 2.0 - 0.1, 0, z0 + 1.0), Vector3(mid + s2 * 2.0 + 0.1, 0.16, z1 - 1.0), "rail_paint", false)


static func _scale(k: LandmarkKit, s: Array) -> void:
	var x0 := float(s[0]); var z0 := float(s[1]); var x1 := float(s[2]); var z1 := float(s[3]); var h := float(s[4])
	Parts.mass(k, {"rect": [x0, z0, x1, z1], "y0": 0.0, "top": h, "t": 0.18, "mat": "office_wall", "roof": "roof_tar", "door_h": 2.2,
		"sides": {"e": [[1.6, 0.62, 0.0, 2.2], [4.9, 1.1, 1.0, 2.2]], "s": [[1.7, 0.8, 1.0, 2.2]], "w": [[3.7, 0.7, 1.0, 2.1]]}})
	P.block(k, Vector3(x0, 0, z0), Vector3(x1, 0.06, z1), "office_floor", false, ["bottom"])
	WornFurniture.desk(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x1 - 0.75, 0.06, z1 - 2.7)), 1.5, "office_wood", "frame_steel")
	WornFurniture.chair(k, Transform3D(Basis(Vector3.UP, 0.6), Vector3(x1 - 1.7, 0.06, z1 - 2.5)), "office_vinyl", "frame_steel", "shell")
	WornFurniture.cabinet(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0 + 0.42, 0.06, z0 + 1.3)), Vector3(0.95, 1.35, 0.5), 2, 4, "machine_green", "frame_steel")
	WornFurniture.papers(k, Vector3(x0 + 2.0, 0.07, z1 - 1.6), 1.2, 14, "paper_old", 5)
	k.block(Vector3(x1 + 0.0, 2.55, z0 + 0.8), Vector3(x1 + 1.2, 2.62, z0 + 2.4), "galv_roof", false)
	# the scale deck beside it
	P.block(k, Vector3(x1 + 1.6, 0, z0 - 3.0), Vector3(x1 + 4.8, 0.09, z1 + 9.0), "scale_deck", false, ["bottom"])
	P.solid(k, Vector3(x1 + 1.6, -0.2, z0 - 3.0), Vector3(x1 + 4.8, 0.08, z1 + 9.0))
	for q: float in [x1 + 1.55, x1 + 4.85]:
		P.block(k, Vector3(q - 0.06, 0, z0 - 3.0), Vector3(q + 0.06, 0.2, z1 + 9.0), "rail_paint", false)


# Ground floor of the annex: motor control centre, a manlift that nobody trusts, a desk. The way in when it rains.
static func _control_room(k: LandmarkKit, d: Dictionary) -> void:
	var r: Array = d.measured.control_room
	var x0 := float(r[0]); var z0 := float(r[1]); var x1 := float(r[2]); var z1 := float(r[3])
	P.block(k, Vector3(x0, 0, z0), Vector3(x1, 0.05, z1), "office_floor", false, ["bottom"])
	P.block(k, Vector3(x0, float(d.measured.room_top) - 0.06, z0), Vector3(x1, float(d.measured.room_top) + 0.02, z1), "slab", false)
	for i in 6:   # motor starters
		var c := Vector3(x0 + 0.32, 0.05, z0 + 1.0 + i * 0.82)
		k._draw_box(Transform3D(Basis(), c + Vector3(0, 1.08, 0)), Vector3(0.55, 2.15, 0.8), "machine_green", [])
		for q in 3:
			k._draw_box(Transform3D(Basis(), c + Vector3(0.29, 0.45 + q * 0.66, 0)), Vector3(0.03, 0.6, 0.72), "machine_green", [])
			k._draw_box(Transform3D(Basis(), c + Vector3(0.33, 0.55 + q * 0.66, 0.22)), Vector3(0.05, 0.16, 0.06), "frame_steel", [])
	P.solid(k, Vector3(x0, 0, z0 + 0.5), Vector3(x0 + 0.65, 2.2, z0 + 5.6))
	# manlift: belt with steps through the ceiling, fenced off
	var m := Vector3(x0 + 1.0, 0, z1 - 1.0)
	k._draw_box(Transform3D(Basis(), m + Vector3(0, 2.1, 0)), Vector3(0.05, 4.2, 0.42), "belt", [])
	for q in 4:
		k._draw_box(Transform3D(Basis(), m + Vector3(0.18, 0.5 + q * 1.1, 0)), Vector3(0.35, 0.05, 0.4), "frame_steel", [])
	k._draw_box(Transform3D(Basis(), m + Vector3(0.1, 4.18, 0)), Vector3(1.2, 0.05, 1.2), "void_dark", [])
	P.rail(k, m + Vector3(0.9, 0.05, -0.85), m + Vector3(0.9, 0.05, 0.85), "rail_paint")
	P.rail(k, m + Vector3(-0.9, 0.05, -0.85), m + Vector3(0.9, 0.05, -0.85), "rail_paint")
	WornFurniture.table(k, Transform3D(Basis(), Vector3(x1 - 1.6, 0.05, z0 + 1.1)), Vector3(1.7, 0.76, 0.8), "office_wood", "frame_steel")
	WornFurniture.stool(k, Transform3D(Basis(), Vector3(x1 - 1.5, 0.05, z0 + 2.0)), "office_vinyl", "frame_steel", 0.5)
	for i in 5:
		P.pipe(k, Vector3(x0 + 0.3, 2.2, z0 + 1.0 + i * 0.82), Vector3(x0 + 0.3, 4.2, z0 + 1.0 + i * 0.82), 0.03, "frame_steel", 6)


static func _siding(k: LandmarkKit, s: Dictionary) -> void:
	var x := float(s.x)
	var z := float(s.z0)
	var i := 0
	while z < float(s.z1):
		k._draw_box(Transform3D(Basis(Vector3.UP, 0.03 * sin(i * 2.7)), Vector3(x + 0.05 * sin(i * 1.3), 0.03, z)), Vector3(2.5, 0.12, 0.22), "tie_wood", [])
		z += 0.62
		i += 1
	for q: float in [-0.75, 0.75]:
		P.bar(k, Vector3(x + q, 0.12, s.z0), Vector3(x + q, 0.12, s.z1), 0.07, 0.10, "rust")
		P.bar(k, Vector3(x + q, 0.185, s.z0), Vector3(x + q, 0.185, s.z1), 0.05, 0.035, "frame_steel")
	for e: float in [s.z0, s.z1]:   # bumping posts
		for q: float in [-0.75, 0.75]:
			P.bar(k, Vector3(x + q, 0, e), Vector3(x + q, 1.1, e), 0.14, 0.14, "rust")
		P.bar(k, Vector3(x - 0.95, 1.0, e), Vector3(x + 0.95, 1.0, e), 0.3, 0.3, "tie_wood", true)
	for c: Array in s.cars:
		_hopper(k, Transform3D(Basis(), Vector3(x, 0.2, c[0])), str(c[1]))


# Covered hopper car, 16 m: ribbed sides that slope in under the sill, bays below, trucks, roof hatches, ladder.
static func _hopper(k: LandmarkKit, xf: Transform3D, mat: String) -> void:
	var L := 15.4
	var sec := [[1.25, 1.35], [1.5, 1.9], [1.5, 3.75], [1.05, 4.25], [0.0, 4.4]]
	for s: float in [-1.0, 1.0]:
		for i in sec.size() - 1:
			var a := Vector3(s * float(sec[i][0]), sec[i][1], 0); var b := Vector3(s * float(sec[i + 1][0]), sec[i + 1][1], 0)
			var t := (b - a).normalized(); var n := Vector3(t.y, -t.x, 0) * s
			if n.x * s < 0.0 and i < 3:
				n = -n
			if i == 3:
				n = Vector3(absf(n.x) * s * 0.3, 1, 0).normalized()
			var h := Vector3(0, 0, L * 0.5)
			Smooth.quad(k, [xf * (a - h), xf * (a + h), xf * (b + h), xf * (b - h)], [n, n, n, n], mat)
		for i in 15:
			var z := lerpf(-L * 0.5 + 0.1, L * 0.5 - 0.1, i / 14.0)
			k._draw_box(xf * Transform3D(Basis(), Vector3(s * 1.54, 2.8, z)), Vector3(0.09, 1.95, 0.09), mat, [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(s * 1.45, 1.35, 0)), Vector3(0.12, 0.28, L + 0.6), mat, [])
	for z: float in [-L * 0.5, L * 0.5]:
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 2.85, z)), Vector3(2.9, 2.7, 0.08), mat, [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 1.15, z * 1.05)), Vector3(2.7, 0.25, 1.0), "rust", [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.85, z * 1.12)), Vector3(0.3, 0.25, 0.7), "frame_steel", [])
		for r in 9:
			P.pipe(k, xf * Vector3(0.9, 1.4 + r * 0.33, z * 1.02), xf * Vector3(1.35, 1.4 + r * 0.33, z * 1.02), 0.012, "frame_steel", 5)
	for z: float in [-4.6, -1.55, 1.55, 4.6]:   # bays
		for s: float in [-1.0, 1.0]:
			var q := Basis(Vector3.RIGHT, s * 0.75)
			k._draw_box(xf * Transform3D(q, Vector3(0, 1.0, z + s * 0.75)), Vector3(2.4, 1.15, 0.06), mat, [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.55, z)), Vector3(1.9, 0.2, 0.7), "rust", [])
	for i in 5:
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 4.45, lerpf(-6.0, 6.0, i / 4.0))), Vector3(0.75, 0.14, 2.3), "galv_roof", [])
	for z: float in [-L * 0.5 + 1.7, L * 0.5 - 1.7]:   # trucks
		for w: float in [-0.88, 0.88]:
			for s: float in [-0.75, 0.75]:
				Smooth.lathe(k, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(s - 0.07, 0.44, z + w)), [[0.0, 0.0], [0.44, 0.0], [0.42, 0.13], [0.2, 0.14], [0.0, 0.14]], "rust", 18)
		for s: float in [-1.0, 1.0]:
			k._draw_box(xf * Transform3D(Basis(), Vector3(s * 1.0, 0.5, z)), Vector3(0.14, 0.35, 2.3), "frame_steel", [])
	k._add_box(xf * Transform3D(Basis(), Vector3(0, 2.3, 0)), Vector3(3.0, 4.2, L + 1.0))


# Farm semi hopper trailer, unhitched on its legs.
static func _trailer(k: LandmarkKit, xf: Transform3D, mat: String) -> void:
	var L := 9.6
	for s: float in [-1.0, 1.0]:
		k._draw_box(xf * Transform3D(Basis(), Vector3(s * 1.22, 2.05, 0)), Vector3(0.06, 1.5, L), mat, [])
		for i in 13:
			k._draw_box(xf * Transform3D(Basis(), Vector3(s * 1.27, 2.05, lerpf(-L * 0.5, L * 0.5, i / 12.0))), Vector3(0.05, 1.5, 0.07), mat, [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(s * 1.24, 2.82, 0)), Vector3(0.12, 0.1, L + 0.1), "frame_steel", [])
	for z: float in [-L * 0.5, L * 0.5]:
		k._draw_box(xf * Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, 2.05, z)), Vector3(2.45, 1.5, 0.06), mat, [])
	for z: float in [-L * 0.25, L * 0.25]:
		for s: float in [-1.0, 1.0]:
			k._draw_box(xf * Transform3D(Basis(Vector3.RIGHT, s * 0.62), Vector3(0, 1.0, z + s * 1.15)), Vector3(2.35, 0.05, 1.6), mat, [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.55, z)), Vector3(1.2, 0.18, 0.8), "rust", [])
	k._draw_box(xf * Transform3D(Basis(Vector3.FORWARD, 0.03), Vector3(0.1, 2.93, -0.9)), Vector3(2.5, 0.04, L * 0.8), "tarp", [])
	for z: float in [L * 0.5 - 1.0, L * 0.5 + 0.2]:
		for s: float in [-1.0, 1.0]:
			Smooth.lathe(k, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(s * 1.0 - 0.25, 0.5, z)), [[0.0, 0.05], [0.27, 0.05], [0.30, 0.0], [0.48, 0.02], [0.51, 0.08], [0.51, 0.42], [0.48, 0.48], [0.30, 0.5], [0.27, 0.45], [0.0, 0.45]], "tyre_rubber", 18)
		P.pipe(k, xf * Vector3(-1.0, 0.5, z), xf * Vector3(1.0, 0.5, z), 0.07, "rust", 8)
	for s: float in [-0.8, 0.8]:
		P.bar(k, xf * Vector3(s, 0, -L * 0.5 + 0.9), xf * Vector3(s, 1.3, -L * 0.5 + 0.9), 0.12, 0.12, "rust")
	k._add_box(xf * Transform3D(Basis(), Vector3(0, 1.5, 0.2)), Vector3(2.6, 2.9, L + 1.0))


static func _barrier(k: LandmarkKit, xf: Transform3D) -> void:
	var prof := [[0.30, 0.0], [0.30, 0.08], [0.16, 0.33], [0.09, 0.82], [0.0, 0.82]]
	var h := Vector3(0, 0, 1.5)
	for s: float in [-1.0, 1.0]:
		for i in prof.size() - 1:
			var a := Vector3(s * float(prof[i][0]), prof[i][1], 0); var b := Vector3(s * float(prof[i + 1][0]), prof[i + 1][1], 0)
			var n := (Vector3(s, 0.35, 0) if i < 3 else Vector3.UP).normalized()
			Smooth.quad(k, [xf * (a - h), xf * (a + h), xf * (b + h), xf * (b - h)], [xf.basis * n, xf.basis * n, xf.basis * n, xf.basis * n], "slab")
	for z: float in [-1.5, 1.5]:
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.41, z * 0.995)), Vector3(0.2, 0.8, 0.03), "slab", [])
	k._add_box(xf * Transform3D(Basis(), Vector3(0, 0.42, 0)), Vector3(0.45, 0.84, 3.0))
