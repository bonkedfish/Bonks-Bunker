# WornDress - D-218: turns the plain boxes and bare walls of a data-driven landmark into real shapes while it is built (LandmarkKit.dress = true):
#   shape()      a box whose material has a rule in data/art/worn_materials.json "shapes" (counters, back bars, shelves, booths, curtains, boards with frames, cushions,
#                bleachers, steel worktops ...) is drawn as that thing, inside the same box; the box keeps its collision.
#   dress_wall() skirting on both faces of an inner wall, casings and open door leaves in its doorways, frames and glazing bars in its windows.
#   ceiling()    beams or joists, strip lights at the lamps, pipes.
# Tool time only. Depends on: LandmarkKit, WornTrim, WornFurniture, smooth_kit.gd, WornMaterials.
class_name WornDress
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")

static var openings: Array = []    # [Vector2 middle, Vector2 direction, half width, top, sill] of every door and window of the place being built (dress_wall fills it; clear it first)
static var _table := Vector3.INF   # the last table drawn: a booth or bench next to it faces it


# Draws the box as a real thing; false = no rule, draw a box.
static func shape(k: LandmarkKit, xf: Transform3D, size: Vector3, mat: String) -> bool:
	var w := maxf(size.x, size.z)
	var d := minf(size.x, size.z)
	if size.y > 0.5 and size.y < 0.9 and d > 0.5 and w < 2.6 and (mat.begins_with("wood") or mat.begins_with("table")):
		_table = xf.origin
	var rules: Dictionary = WornMaterials.data().shapes
	var id := mat
	if not rules.has(id):
		for q: String in rules:
			if q.ends_with("*") and mat.begins_with(q.trim_suffix("*")):
				id = q
		if not rules.has(id):
			return false
	for r: Dictionary in (rules[id] if rules[id] is Array else [rules[id]]):
		if size.y < float(r.get("min_h", 0.0)) or size.y > float(r.get("max_h", 99.0)) or d < float(r.get("min_d", 0.0)) or d > float(r.get("max_d", 99.0)) \
				or w < float(r.get("min_w", 0.0)) or w > float(r.get("max_w", 99.0)):
			continue
		if absf(xf.basis.y.normalized().y) < 0.98 and str(r.as) != "soft":
			return false
		# long side along x, origin on the floor of the box
		var f := xf.orthonormalized() * Transform3D(Basis(), Vector3(0, -size.y * 0.5, 0))
		if size.z > size.x:
			f = f * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
		_draw(k, f, Vector3(w, size.y, d), mat, r, xf, size)
		return true
	return false


static func _draw(k: LandmarkKit, f: Transform3D, s: Vector3, mat: String, r: Dictionary, xf: Transform3D, size: Vector3) -> void:
	var seed := int(k._seed(f.origin) * 100000.0)
	var frame := str(r.get("frame", mat))
	match str(r.as):
		"counter":
			WornFurniture.counter(k, f, s.x, s.y, s.z, mat, _mat(k, r, "frame", mat), _mat(k, r, "top", mat), float(r.get("panel", 0.8)), false)
		"steel":
			WornFurniture.cabinet(k, f, s, maxi(1, roundi(s.x / 0.65)), 1, mat, mat, false)
		"shelves":
			var n := maxi(1, roundi(s.x / 1.4))
			var things := {}
			var list: Dictionary = r.things
			for t: String in list:
				var ms := (list[t] as Array).filter(func(m: String) -> bool: return k._defs.has(m))
				things[t] = ms if not ms.is_empty() else [mat]
			for i in n:
				var c := f * Transform3D(Basis(), Vector3(-s.x * 0.5 + s.x * (i + 0.5) / n, 0, 0))
				if s.z > 0.62:  # deep ones stand back to back
					for e: float in [0.0, PI]:
						WornFurniture.shelves(k, c * Transform3D(Basis(Vector3.UP, e), Basis(Vector3.UP, e) * Vector3(0, 0, s.z * 0.25)), Vector3(s.x / n - 0.02, s.y - 0.03, s.z * 0.5), int(r.get("boards", maxi(2, roundi(s.y / 0.42)))), mat, str(r.get("kind", "wood" if not k.room_middles.is_empty() else "steel")), things, float(r.get("full", 0.6)), seed + i * 7 + int(e), false)
				else:
					var turn := PI if _behind(k, c) else 0.0
					WornFurniture.shelves(k, c * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), Vector3(s.x / n - 0.02, s.y - 0.03, s.z), maxi(2, roundi(s.y / 0.42)), mat, str(r.get("kind", "wood" if not k.room_middles.is_empty() else "steel")), things, float(r.get("full", 0.6)), seed + i * 7, false)
		"booth":
			var turn := 0.0
			if f.origin.distance_to(_table) < 2.6 and (f.affine_inverse() * _table).z < 0.0:
				turn = PI
			WornFurniture.booth(k, f * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), s.x, mat, _mat(k, r, "frame", mat), maxf(s.y, 1.0))
		"soft":
			Smooth.soft_box(k, xf, size, minf(float(r.get("r", 0.06)), minf(size.x, minf(size.y, size.z)) * 0.45), mat)
		"curtain":
			var pts := PackedVector2Array([Vector2(-s.x * 0.5, 0), Vector2(s.x * 0.5, 0)])
			for side: float in [-1.0, 1.0]:
				var c := f * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3.ZERO)
				Smooth.sweep(k, c, pts, [[0.01, 0.0], [0.0, s.y * 0.5], [0.0, s.y]], mat, 0.045 if s.x < 6.0 else 0.08, 0.17 if s.x < 6.0 else 0.30, minf(s.z * 0.8, 0.10))
		"framed":
			k._draw_box(xf, size, mat, [])
			var t := float(r.get("trim", 0.05))
			var fr := _mat(k, r, "frame", mat)
			for e: float in [-1.0, 1.0]:
				k._draw_box(f * Transform3D(Basis(), Vector3(e * (s.x * 0.5), s.y * 0.5, 0)), Vector3(t, s.y + t, s.z + 0.03), fr, [])
				k._draw_box(f * Transform3D(Basis(), Vector3(0, s.y * (0.5 + e * 0.5), 0)), Vector3(s.x + t, t, s.z + 0.035), fr, [])
			if bool(r.get("tray", false)):
				k._draw_box(f * Transform3D(Basis(), Vector3(0, -0.03, 0)), Vector3(s.x * 0.9, 0.02, s.z + 0.14), fr, [])
		"bleacher":
			var n := maxi(3, roundi(s.y / 0.26))
			for i in n:
				k._draw_box(f * Transform3D(Basis(), Vector3(0, s.y * (i + 0.5) / n, (i % 2) * 0.02)), Vector3(s.x, s.y / n - 0.035, s.z - 0.04), mat, [])
			for e: float in [-0.5, -0.17, 0.17, 0.5]:
				k._draw_box(f * Transform3D(Basis(), Vector3(e * (s.x - 0.3), s.y * 0.5, 0)), Vector3(0.08, s.y, s.z + 0.05), _mat(k, r, "frame", mat), [])
		"boards":
			var n := maxi(2, roundi(s.z / 0.14))
			for i in n:
				k._draw_box(f * Transform3D(Basis(), Vector3(0, s.y - 0.02, -s.z * 0.5 + s.z * (i + 0.5) / n)), Vector3(s.x, 0.04, s.z / n - 0.012), mat, [])
			for e: float in [-1.0, 1.0]:
				k._draw_box(f * Transform3D(Basis(), Vector3(e * (s.x * 0.5 - 0.2), (s.y - 0.04) * 0.5, 0)), Vector3(0.07, s.y - 0.04, s.z - 0.06), mat, [])
			k._draw_box(f * Transform3D(Basis(), Vector3(0, s.y * 0.45, 0)), Vector3(s.x - 0.4, 0.07, 0.04), mat, [])
		"school_desk":   # the lid slopes to the pupil; small ones for small people
			var e := s.y / 0.72
			WornFurniture.school_desk(k, f.scaled_local(Vector3.ONE * e), mat, _mat(k, r, "frame", mat), mat, false, false)
			_table = f.origin
		"desk":
			WornFurniture.desk(k, f * Transform3D(Basis(Vector3.UP, PI if _behind(k, f) else 0.0), Vector3.ZERO), s.x, mat, _mat(k, r, "frame", mat), false)
		"table":
			var rnd := bool(r.get("round_square", false)) and absf(s.x - s.z) < 0.1
			WornFurniture.table(k, f, s, mat, _mat(k, r, "frame", mat), str(r.get("legs", "steel")) if not rnd else "pedestal", rnd, false)
			_table = f.origin
		"kidchair":   # looks at the last table
			var to := _table - f.origin
			var yaw := atan2(to.x, to.z) + (k._seed(f.origin) - 0.5) * 0.7 if to.length() < 2.0 else k._seed(f.origin) * TAU
			WornFurniture.chair(k, Transform3D(Basis(Vector3.UP, yaw), f.origin).scaled_local(Vector3.ONE * clampf(s.y / 0.46, 0.7, 1.0)), mat, _mat(k, r, "frame", mat), "shell", false)
		"none":
			pass
		"books":
			var br := RandomNumberGenerator.new()
			br.seed = seed
			WornFurniture.books(k, f * Transform3D(Basis(), Vector3(-s.x * 0.5, 0, 0)), 30, s.y, (r.mats as Array).filter(func(q: String) -> bool: return k._defs.has(q)), br, s.x)
		"lane_seats":   # moulded shells on a beam, as every bowling alley has them
			var n := maxi(1, roundi(s.x / 0.62))
			k._draw_box(f * Transform3D(Basis(), Vector3(0, 0.27, 0)), Vector3(s.x, 0.07, 0.10), _mat(k, r, "frame", mat), [])
			for e: float in [-0.38, 0.38]:
				k._draw_box(f * Transform3D(Basis(), Vector3(e * s.x, 0.13, 0)), Vector3(0.08, 0.26, 0.5), _mat(k, r, "frame", mat), [])
			for i in n:
				var c := f * Transform3D(Basis(Vector3.UP, (PI if bool(r.get("turn", false)) else 0.0) + 0.5 * (k._seed(f.origin + Vector3(i, 0, 0)) - 0.5)), Vector3(-s.x * 0.5 + s.x * (i + 0.5) / n, 0, 0))
				Smooth.soft_box(k, c * Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(0, 0.42, 0.04)), Vector3(0.50, 0.07, 0.46), 0.034, mat)
				Smooth.soft_box(k, c * Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0.66, -0.19)), Vector3(0.48, 0.46, 0.06), 0.029, mat)
		"console":
			var fr := _mat(k, r, "frame", mat)
			k._draw_box(f * Transform3D(Basis(), Vector3(0, s.y * 0.36, 0)), Vector3(s.x * 0.5, s.y * 0.72, s.z * 0.5), fr, [])
			k._draw_box(f * Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, s.y * 0.76, 0.02)), Vector3(s.x, 0.06, s.z * 0.8), mat, [])
			Smooth.soft_box(k, f * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, s.y * 1.0, -0.12)), Vector3(s.x * 0.86, 0.36, 0.28), 0.04, mat)
			k._draw_box(f * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, s.y * 1.0, 0.025)), Vector3(s.x * 0.70, 0.27, 0.012), _mat(k, r, "screen", fr), [])
		"ball_rack":
			for i in 3:
				var y := 0.18 + i * 0.36
				for e: float in [-1.0, 1.0]:
					k._draw_box(f * Transform3D(Basis(), Vector3(0, y, e * 0.09)), Vector3(s.x, 0.03, 0.03), mat, [])
				var n := int(s.x / 0.25)
				for j in n:
					if k._seed(f.origin + Vector3(j, i, 0)) < 0.62:
						ball(k, f * Transform3D(Basis(), Vector3(-s.x * 0.5 + 0.13 + j * 0.25, y + 0.10, 0)), 0.108, _mat(k, {"b": [["bowling_ball", "ball_red", "ball_green", "ball_black"][(i * 5 + j * 3) % 4]]}, "b", mat))
			for e: float in [-1.0, 0.0, 1.0]:
				k._draw_box(f * Transform3D(Basis(), Vector3(e * (s.x * 0.5 - 0.03), s.y * 0.5, 0)), Vector3(0.05, s.y, s.z * 0.7), mat, [])
		"crate":
			WornFurniture.crate(k, f, s, mat, false)
		"locker":
			k._draw_box(xf, size, mat, [])
			k._draw_box(f * Transform3D(Basis(), Vector3(0, s.y + 0.02, 0)), Vector3(s.x + 0.02, 0.04, s.z + 0.02), mat, [])


# True if the wall (or whatever is solid) seems to be on the +z side of a shelf: the landmark may say so with k.shelf_backs = [Vector3 room centres].
static func _behind(k: LandmarkKit, c: Transform3D) -> bool:
	var best := INF
	var at := Vector3.ZERO
	for p: Vector3 in k.room_middles:
		if p.distance_to(c.origin) < best:
			best = p.distance_to(c.origin)
			at = p
	return best < INF and (c.affine_inverse() * at).z < 0.0


static func ball(k: LandmarkKit, xf: Transform3D, r: float, mat: String, n := 7) -> void:
	var p := []
	for i in n + 1:
		var a := -PI * 0.5 + PI * i / n
		p.append([maxf(cos(a), 0.0) * r, sin(a) * r])
	Smooth.lathe(k, xf, p, mat, n + 5)


static func _mat(k: LandmarkKit, r: Dictionary, key: String, fallback: String) -> String:
	for m: String in (r.get(key, []) if r.get(key, []) is Array else [r[key]]):
		if k._defs.has(m):
			return m
	return fallback


# Dresses the wall a -> b (centre line, thickness t). gaps as LandmarkParts: [at, half, sill?, top?, glazed?]. t0 = trim settings of the landmark:
# {floor, ceil, skirt, cornice?, frame, leaf?, metal?, glass?, leaves (share of doors with a leaf), kind}. faces: which sides get skirting (-1 left of a -> b seen from above, 1 right).
static func dress_wall(k: LandmarkKit, a: Vector2, b: Vector2, t: float, gaps: Array, door_h: float, tr: Dictionary, faces: Array = [-1.0, 1.0], top := 99.0) -> void:
	var fy := float(tr.floor)
	var d := (b - a).normalized()
	var L := a.distance_to(b)
	var n := Vector2(d.y, -d.x)   # WornTrim's "out" for a run a -> b
	var open: Array = []
	for g: Array in gaps:
		openings.append([a + d * float(g[0]), d, float(g[1]), float(g[3]) if g.size() > 3 else door_h, float(g[2]) if g.size() > 2 else 0.0])
		if g.size() < 3 or float(g[2]) <= fy + 0.05:
			open.append([float(g[0]) - float(g[1]) - 0.07, float(g[0]) + float(g[1]) + 0.07])
	open.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var runs: Array = []
	var s := 0.0
	for o: Array in open + [[L, L]]:
		if float(o[0]) - s > 0.05:
			runs.append([maxf(s, 0.0), minf(float(o[0]), L)])
		s = maxf(s, float(o[1]))
	for f: float in faces:
		for q: Array in (runs if tr.has("skirt") or tr.has("cove") else []):
			var p0 := a + d * float(q[0])
			var p1 := a + d * float(q[1])
			if f < 0.0:   # out = n
				WornTrim.profile(k, p0 + n * t * 0.5, p1 + n * t * 0.5, fy, WornTrim.SKIRT if not tr.has("cove") else WornTrim.COVE, str(tr.get("cove", tr.get("skirt", ""))))
			else:
				WornTrim.profile(k, p1 - n * t * 0.5, p0 - n * t * 0.5, fy, WornTrim.SKIRT if not tr.has("cove") else WornTrim.COVE, str(tr.get("cove", tr.get("skirt", ""))))
		if tr.has("cornice") and top >= float(tr.ceil) - 0.05:
			var c0 := a + n * t * 0.5 * -f
			var c1 := b + n * t * 0.5 * -f
			WornTrim.profile(k, c0 if f < 0.0 else c1, c1 if f < 0.0 else c0, float(tr.ceil), WornTrim.CORNICE, str(tr.cornice))
	for g: Array in gaps:
		var m := a + d * float(g[0])
		var w := float(g[1]) * 2.0
		var gx := Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(m.x, fy, m.y))
		if g.size() > 2 and float(g[2]) > fy + 0.05:
			if g.size() < 5 or bool(g[4]):
				gx.origin.y = float(g[2])
				var h := float(g[3]) - float(g[2])
				var nx := maxi(1, roundi(w / float(tr.get("pane", 0.9))))
				var ny := maxi(1, roundi(h / 1.0))
				var gone: Array = []
				for i in nx * ny:
					if k._seed(Vector3(m.x + i, h, m.y)) < float(tr.get("smashed", 0.2)):
						gone.append(i)
				WornTrim.window(k, gx, w, h, t, str(tr.frame), nx, ny, str(tr.get("glass", "glass")), gone)
			continue
		var h := (float(g[3]) if g.size() > 3 else door_h) - fy
		if w > 4.0:
			continue
		WornTrim.door_frame(k, gx, w, h, t, str(tr.frame))
		if tr.has("leaf") and w <= 2.6 and k._seed(Vector3(m.x, 1.0, m.y)) < float(tr.get("leaves", 0.6)):
			var two := w > 1.3
			var lw := w * 0.5 - 0.03 if two else w - 0.05
			var side := -1.0 if k._seed(Vector3(m.y, 2.0, m.x)) < 0.5 else 1.0
			var lx := gx * Transform3D(Basis(), Vector3(-w * 0.5 + 0.02, 0, side * (t * 0.5 + 0.05)))
			WornTrim.door_leaf(k, lx, lw, h - 0.03, side * -172.0, str(tr.leaf), str(tr.get("metal", tr.frame)), str(tr.get("kind", "panel")), str(tr.get("glass", "glass")))
			if two and k._seed(Vector3(m.y, 3.0, m.x)) < 0.7:
				var rx := gx * Transform3D(Basis(Vector3.UP, PI), Vector3(w * 0.5 - 0.02, 0, side * (t * 0.5 + 0.05)))
				WornTrim.door_leaf(k, rx, lw, h - 0.03, side * 172.0, str(tr.leaf), str(tr.get("metal", tr.frame)), str(tr.get("kind", "panel")), str(tr.get("glass", "glass")))


# Strip lights at a height above the lamps of the landmark ([{pos: [x, y, z]}]) and pipes / joists along a rect.
static func fixtures(k: LandmarkKit, lights: Array, ceil: float, housing: String, glow: String, kind := "tube") -> void:
	for l: Dictionary in lights:
		var p: Array = l.pos
		if p.size() < 3 or float(p[1]) > ceil + 0.4 or bool(l.get("bare", false)):
			continue
		var y := float(l.get("ceil", ceil))
		if kind == "tube":
			for i in 2:
				WornTrim.tube_light(k, Transform3D(Basis(), Vector3(float(p[0]) - 0.65 + i * 1.3, y - 0.09, p[2])), 1.24, housing, glow if k._seed(Vector3(p[0], i, p[2])) < 0.75 else housing, 0.05)
		else:
			WornTrim.pendant(k, Transform3D(Basis(), Vector3(p[0], y, p[2])), maxf(0.3, y - float(p[1]) - 0.15), 0.24, housing, glow)


# Gives one room its own look: r = [x0, z0, x1, z1] (the walls' centre lines), y = floor, c = ceiling. st = {wall, floor, ceil, skirt, cove, rail, rail_y, cornice} material ids, open = sides without a wall ["n", ...].
# Wall skins of 1 cm stand 5 mm off the walls and leave the openings (see `openings`) free. inset(side) = half wall thickness: insets [n, e, s, w].
static func finish_room(k: LandmarkKit, r: Array, y: float, c: float, st: Dictionary, insets: Array = [0.1, 0.1, 0.1, 0.1], no_floor := false) -> void:
	var x0 := float(r[0]) + float(insets[3]); var z0 := float(r[1]) + float(insets[0]); var x1 := float(r[2]) - float(insets[1]); var z1 := float(r[3]) - float(insets[2])
	if st.has("floor") and not no_floor:
		k.block(Vector3(x0, y - 0.004, z0), Vector3(x1, y + 0.006, z1), str(st.floor), false)
	if st.has("ceil"):
		k.block(Vector3(x0, c - 0.012, z0), Vector3(x1, c - 0.004, z1), str(st.ceil), false)
	var gaps := {}
	var sides := {"n": [Vector2(x0, z0), Vector2(x1, z0), 0], "s": [Vector2(x0, z1), Vector2(x1, z1), 0], "w": [Vector2(x0, z0), Vector2(x0, z1), 1], "e": [Vector2(x1, z0), Vector2(x1, z1), 1]}
	for side: String in sides:
		var a: Vector2 = sides[side][0]
		var b: Vector2 = sides[side][1]
		var ax: int = sides[side][2]
		if side in st.get("open", []):   # no wall there: the room goes on
			gaps[side] = [[a[ax] - 1.0, b[ax] + 1.0]]
			continue
		var list: Array = []
		for o: Array in openings:
			var m: Vector2 = o[0]
			if absf(m[1 - ax] - a[1 - ax]) < 0.45 and m[ax] > a[ax] - 0.5 and m[ax] < b[ax] + 0.5 and absf((o[1] as Vector2)[ax]) > 0.9:
				list.append([m[ax] - float(o[2]) - 0.02, m[ax] + float(o[2]) + 0.02, float(o[3]), float(o[4])])
		list.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		gaps[side] = list.filter(func(g: Array) -> bool: return g[3] <= y + 0.3).map(func(g: Array) -> Array: return [float(g[0]) - 0.06, float(g[1]) + 0.06])
		if not st.has("wall"):
			continue
		var at := a[ax]
		for g: Array in list + [[b[ax], b[ax], 0.0, 0.0]]:
			_skin(k, side, a[1 - ax], at, float(g[0]), y, c, str(st.wall))
			if float(g[1]) > float(g[0]):
				_skin(k, side, a[1 - ax], float(g[0]), float(g[1]), float(g[2]), c, str(st.wall))
				if float(g[3]) > y + 0.1:
					_skin(k, side, a[1 - ax], float(g[0]), float(g[1]), y, float(g[3]), str(st.wall))
			at = maxf(at, float(g[1]))
	var t := {"gaps": gaps}
	for key: String in ["skirt", "cove", "rail", "rail_y", "cornice"]:
		if st.has(key):
			t[key] = st[key]
	WornTrim.room_trim(k, [x0, z0, x1, z1], y, c, t)


static func _skin(k: LandmarkKit, side: String, line: float, s0: float, s1: float, y0: float, y1: float, mat: String) -> void:
	if s1 - s0 < 0.02 or y1 - y0 < 0.02:
		return
	var o := 0.006 if side in ["n", "w"] else -0.006
	if side in ["n", "s"]:
		k.quad(Vector3(s0, y0, line + o), Vector3(s1, y0, line + o), Vector3(s1, y1, line + o), Vector3(s0, y1, line + o), mat) if side == "n" else k.quad(Vector3(s1, y0, line + o), Vector3(s0, y0, line + o), Vector3(s0, y1, line + o), Vector3(s1, y1, line + o), mat)
	elif side == "w":
		k.quad(Vector3(line + o, y0, s1), Vector3(line + o, y0, s0), Vector3(line + o, y1, s0), Vector3(line + o, y1, s1), mat)
	else:
		k.quad(Vector3(line + o, y0, s0), Vector3(line + o, y0, s1), Vector3(line + o, y1, s1), Vector3(line + o, y1, s0), mat)
