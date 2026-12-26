# WornFill - D-218: fills an empty floor with groups of things people used: tables with chairs (some tipped), bedding, crates, planters, screens, rugs with cushions, benches,
# stacked chairs, bins, drums; and drifts of paper and rubble along the walls. It looks at the kit's own collision, loot and people, keeps 1.2 m between solids and leaves
# the walkways you name free, so everything stays walkable. Same seed = same room. Tool time only. Depends on: LandmarkKit, WornTrim, WornFurniture, smooth_kit.gd.
class_name WornFill
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const RADIUS := {"tables": 1.25, "round": 1.25, "bed": 1.05, "crates": 0.85, "planter": 0.75, "screen": 0.95, "rug": 1.3, "bench": 1.05, "chairs": 0.6, "bin": 0.4, "drums": 0.75, "sofa": 1.25, "boxes": 0.7, "cart": 0.7}
const GAP := 1.2


# rect [x0, z0, x1, z1] (inside of the walls), y = floor. o: {kinds: [names, repeat = more often], mats: {top, leg, wood, seats: [], cloths: [], metal, paper, rubble: [], plant, soil, rug: [], box: []},
# step (m between group middles, 3.6), seed, lanes: [[x0, z0, x1, z1, width]], keep: [[x, z, radius]], drift: true}
static func fill(k: LandmarkKit, rect: Array, y: float, o: Dictionary) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = int(o.get("seed", 1))
	var step := float(o.get("step", 3.6))
	var m: Dictionary = o.mats
	var kinds: Array = o.kinds
	var solids := _solids(k, y, 0)
	var seen := k.body.get_child_count()
	var keep: Array = (o.get("keep", []) as Array).duplicate()
	for c in k.root.get_children():   # loot, people, spawn markers
		if c is Node3D and not c is Light3D and not c is MeshInstance3D and not c is ReflectionProbe and c != k.body and not str(c.name).begins_with("Sign"):
			var p := (c as Node3D).position
			if absf(p.y - y) < 2.0:
				keep.append([p.x, p.z, 1.3])
	var x0 := float(rect[0]); var z0 := float(rect[1]); var x1 := float(rect[2]); var z1 := float(rect[3])
	var nx := maxi(1, roundi((x1 - x0) / step))
	var nz := maxi(1, roundi((z1 - z0) / step))
	var n := 0
	for i in nx:
		for j in nz:
			for attempt in 5:
				var kind := str(kinds[r.randi() % kinds.size()])
				var rad: float = RADIUS[kind]
				var c := Vector2(x0 + (x1 - x0) * (i + 0.5) / nx, z0 + (z1 - z0) * (j + 0.5) / nz) + Vector2(r.randf_range(-0.75, 0.75), r.randf_range(-0.75, 0.75))
				if c.x < x0 + rad or c.x > x1 - rad or c.y < z0 + rad or c.y > z1 - rad or not _free(c, rad, solids, keep, o.get("lanes", [])):
					continue
				var before := k.root.get_child_count()
				_group(k, kind, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(c.x, y, c.y)), m, r)
				solids.append_array(_solids(k, y, seen))
				seen = k.body.get_child_count()
				solids.append(Rect2(c - Vector2.ONE * rad * 0.8, Vector2.ONE * rad * 1.6))
				n += 1
				break
	if bool(o.get("drift", true)):
		drift(k, rect, y, m, r)
	return n


# Paper, plaster and dust blown against the walls, thicker in the corners.
static func drift(k: LandmarkKit, rect: Array, y: float, m: Dictionary, r: RandomNumberGenerator) -> void:
	var x0 := float(rect[0]); var z0 := float(rect[1]); var x1 := float(rect[2]); var z1 := float(rect[3])
	var L := 2.0 * (x1 - x0 + z1 - z0)
	for i in int(L / 1.7):
		var s := r.randf() * L
		var p := Vector2(x0 + s, z0) if s < x1 - x0 else (Vector2(x1, z0 + s - (x1 - x0)) if s < x1 - x0 + z1 - z0 else (Vector2(x1 - (s - (x1 - x0) - (z1 - z0)), z1) if s < 2.0 * (x1 - x0) + z1 - z0 else Vector2(x0, z1 - (s - 2.0 * (x1 - x0) - (z1 - z0)))))
		p = p.move_toward(Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5), r.randf_range(0.15, 0.55))
		var c := Vector3(p.x, y, p.y)
		if r.randf() < 0.6:
			WornFurniture.papers(k, c, r.randf_range(0.3, 0.8), r.randi_range(4, 11), str(m.paper), r.randi())
		elif not (m.get("rubble", []) as Array).is_empty():
			WornFurniture.rubble(k, c, r.randf_range(0.25, 0.55), r.randi_range(6, 14), r.randf_range(0.08, 0.2), m.rubble, r.randi())


static func _solids(k: LandmarkKit, y: float, from: int) -> Array:
	var out := []
	for i in range(from, k.body.get_child_count()):
		var s := k.body.get_child(i) as CollisionShape3D
		if s == null or not s.shape is BoxShape3D:
			continue
		var a := k._world_box(s.transform, (s.shape as BoxShape3D).size)
		if a.end.y > y + 0.12 and a.position.y < y + 1.7:
			out.append(Rect2(a.position.x, a.position.z, a.size.x, a.size.z))
	return out


static func _free(c: Vector2, rad: float, solids: Array, keep: Array, lanes: Array) -> bool:
	for s: Rect2 in solids:
		var near := c.clamp(s.position, s.end)
		if near.distance_to(c) < rad + GAP * 0.72:
			return false
	for q: Array in keep:
		if c.distance_to(Vector2(q[0], q[1])) < float(q[2]) + rad:
			return false
	for l: Array in lanes:
		if Geometry2D.get_closest_point_to_segment(c, Vector2(l[0], l[1]), Vector2(l[2], l[3])).distance_to(c) < float(l[4]) * 0.5 + rad:
			return false
	return true


static func _any(a: Array, r: RandomNumberGenerator) -> String:
	return str(a[r.randi() % a.size()])


static func _group(k: LandmarkKit, kind: String, xf: Transform3D, m: Dictionary, r: RandomNumberGenerator) -> void:
	var seats: Array = m.get("seats", [m.top])
	var cloths: Array = m.get("cloths", seats)
	var style := str(m.get("chair", "slat"))
	match kind:
		"tables", "round":
			var rnd := kind == "round"
			var size := Vector3(0.95, 0.75, 0.95) if rnd else Vector3(r.randf_range(1.2, 1.5), 0.75, 0.8)
			var tipped := r.randf() < 0.16
			if tipped:
				WornFurniture.table(k, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, size.z * 0.5, -0.35)), size, str(m.top), str(m.leg), "pedestal" if rnd else str(m.get("legs", "square")), rnd, false)
				k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.42, 0.0)), Vector3(size.x, 0.84, 0.75), "", true)
			else:
				WornFurniture.table(k, xf, size, str(m.top), str(m.leg), "pedestal" if rnd else str(m.get("legs", "square")), rnd)
				for i in r.randi_range(2, 5):
					var p := xf * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(r.randf_range(-0.35, 0.35), size.y, r.randf_range(-0.25, 0.25)))
					match r.randi() % 4:
						0: WornFurniture.bottle(k, p, r.randf_range(0.2, 0.28), _any(m.get("glass", [m.top]), r))
						1: Smooth.lathe(k, p, [[0.0, 0.0], [0.05, 0.0], [0.10, 0.025], [0.104, 0.03]], str(m.get("plate", m.paper)), 12)
						2: k._draw_box(p * Transform3D(Basis(), Vector3(0, 0.003, 0)), Vector3(0.2, 0.004, 0.28), str(m.paper), [])
						3: Smooth.lathe(k, p, [[0.0, 0.0], [0.036, 0.0], [0.036, 0.10], [0.031, 0.10], [0.03, 0.02], [0.0, 0.02]], _any(cloths, r) if r.randf() < 0.5 else str(m.metal), 9)
			for i in 4:
				if r.randf() < 0.22:
					continue
				var a := PI * 0.5 * i + r.randf_range(-0.25, 0.25)
				var d := (0.72 if i % 2 == 0 or rnd else size.x * 0.5 + 0.25) + r.randf_range(0.0, 0.18)
				var c := xf * Transform3D(Basis(Vector3.UP, a + PI), Vector3(sin(a) * d, 0, cos(a) * d))
				if r.randf() < 0.2 or tipped:
					WornFurniture.fallen_chair(k, c * Transform3D(Basis(Vector3.UP, r.randf() * 1.5), Vector3(0, 0, -0.1)), _any(seats, r), str(m.leg), style)
				else:
					WornFurniture.chair(k, c, _any(seats, r), str(m.leg), style, false)
		"sofa":
			WornFurniture.sofa(k, xf * Transform3D(Basis(), Vector3(0, 0, -0.55)), 2.0, _any(cloths, r), str(m.wood), r.randf())
			WornFurniture.crate(k, xf * Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.1, 0, 0.75)), Vector3(0.75, 0.38, 0.5), str(m.wood))
			WornFurniture.bottle(k, xf * Transform3D(Basis(), Vector3(0.0, 0.40, 0.75)), 0.25, _any(m.get("glass", [m.top]), r))
		"bed":
			var c := _any(cloths, r)
			Smooth.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.10, 0)), Vector3(0.95, 0.18, 1.95), 0.07, str(m.get("mattress", cloths[0])))
			Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, r.randf_range(-0.15, 0.15)), Vector3(0.04, 0.17, 0.25)), Vector3(0.98, 0.13, 1.35), 0.05, c)
			Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, 0.2), Vector3(0, 0.23, -0.72)), Vector3(0.5, 0.13, 0.32), 0.055, str(m.get("mattress", cloths[0])))
			Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.75, 0.19, -0.5)), Vector3(0.34, 0.38, 0.24), 0.08, _any(cloths, r))
			k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.12, 0)), Vector3(0.95, 0.24, 1.95), "", true)
		"crates":
			for i in r.randi_range(2, 4):
				var s := r.randf_range(0.5, 0.72)
				var p := [Vector3(-0.35, 0, 0), Vector3(0.4, 0, 0.12), Vector3(-0.3, 0.56, 0.02), Vector3(0.1, 0, -0.62)][i] as Vector3
				WornFurniture.crate(k, xf * Transform3D(Basis(Vector3.UP, r.randf_range(-0.3, 0.3)), p), Vector3(s, 0.55, s * 0.9), str(m.wood))
			WornFurniture.carton(k, xf * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.42, 0.56, 0.12)), Vector3(0.36, 0.25, 0.28), _any(m.get("box", [m.paper]), r), true)
		"boxes":
			for i in r.randi_range(4, 7):
				var p := Vector3(r.randf_range(-0.45, 0.45), 0.0 if i < 4 else 0.34, r.randf_range(-0.4, 0.4))
				WornFurniture.carton(k, xf * Transform3D(Basis(Vector3.UP, r.randf() * TAU), p), Vector3(r.randf_range(0.3, 0.5), r.randf_range(0.24, 0.36), r.randf_range(0.28, 0.4)), _any(m.get("box", [m.paper]), r), r.randf() < 0.5)
			k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.2, 0)), Vector3(1.0, 0.4, 0.9), "", true)
		"planter":
			WornFurniture.crate(k, xf, Vector3(1.2, 0.55, 0.62), str(m.wood))
			k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.575, 0)), Vector3(1.08, 0.03, 0.5), str(m.get("soil", m.wood)), [])
			if m.has("plant"):
				k.flowers(xf.origin + Vector3(0, 0.55, 0), 0.4, 12, [Color(0.35, 0.40, 0.18), Color(0.48, 0.42, 0.22), Color(0.28, 0.38, 0.17)], r, str(m.plant), Vector2(0.4, 0.9))
		"screen":   # folding screen of three leaves with cloth panels
			for i in 3:
				var a := 0.5 * (1.0 if i % 2 == 0 else -1.0)
				var p := xf * Transform3D(Basis(Vector3.UP, a), Vector3((i - 1) * 0.62, 0, 0))
				for e: float in [-0.33, 0.33]:
					WornTrim.bx(k, p * Transform3D(Basis(), Vector3(e, 0.88, 0)), Vector3(0.045, 1.76, 0.035), str(m.wood))
				for h: float in [0.14, 0.95, 1.72]:
					WornTrim.bx(k, p * Transform3D(Basis(), Vector3(0, h, 0)), Vector3(0.62, 0.05, 0.03), str(m.wood))
				WornTrim.bx(k, p * Transform3D(Basis(), Vector3(0, 0.93, 0)), Vector3(0.62, 1.55, 0.012), _any(cloths, r))
			k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.88, 0)), Vector3(1.9, 1.76, 0.3), "", true)
		"rug":
			k._draw_box(xf * Transform3D(Basis(), Vector3(0, 0.007, 0)), Vector3(2.6, 0.012, 1.9), _any(m.get("rug", cloths), r), [])
			for i in 3:
				var p := xf * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3([-0.8, 0.75, 0.05][i], 0.0, [0.3, 0.35, -0.55][i]))
				if r.randf() < 0.5:
					Smooth.lathe(k, p, [[0.32, 0.0], [0.45, 0.06], [0.50, 0.17], [0.47, 0.32], [0.36, 0.46], [0.18, 0.56], [0.05, 0.62], [0.0, 0.63]], _any(cloths, r), 14)
				else:
					Smooth.soft_box(k, p * Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, 0.09, 0)), Vector3(0.62, 0.17, 0.6), 0.075, _any(cloths, r))
			WornFurniture.bottle(k, xf * Transform3D(Basis(), Vector3(0.1, 0.012, 0.15)), 0.26, _any(m.get("glass", [m.top]), r))
		"bench":
			for q in 3:
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, 0.44, -0.14 + q * 0.14)), Vector3(1.8, 0.04, 0.125), str(m.wood))
				WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.62 + q * 0.14, -0.25 - q * 0.025)), Vector3(1.8, 0.115, 0.03), str(m.wood))
			for s: float in [-0.75, 0.75]:
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(s, 0.21, 0)), Vector3(0.06, 0.42, 0.40), str(m.metal))
				WornTrim.bx(k, xf * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(s, 0.66, -0.29)), Vector3(0.05, 0.55, 0.04), str(m.metal))
			k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.3, 0)), Vector3(1.8, 0.6, 0.5), "", true)
		"chairs":   # a stack of four and one that slid off
			for i in 4:
				WornFurniture.chair(k, xf * Transform3D(Basis(Vector3.UP, 0.03 * i), Vector3(0, i * 0.11, i * 0.02)), _any(seats, r), str(m.leg), "shell" if style != "slat" else "slat", i == 0)
			WornFurniture.fallen_chair(k, xf * Transform3D(Basis(Vector3.UP, 1.2), Vector3(0.75, 0, 0.3)), _any(seats, r), str(m.leg), style)
		"bin":
			Smooth.lathe(k, xf, [[0.0, 0.01], [0.21, 0.01], [0.26, 0.72], [0.28, 0.73], [0.28, 0.76], [0.25, 0.76], [0.23, 0.55], [0.0, 0.5]], str(m.metal), 14)
			WornFurniture.papers(k, xf.origin + Vector3(0.2, 0, 0.1), 0.6, 9, str(m.paper), r.randi())
			k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.38, 0)), Vector3(0.48, 0.76, 0.48), "", true)
		"drums":
			for i in r.randi_range(1, 3):
				WornFurniture.barrel(k, xf * Transform3D(Basis(Vector3.UP, r.randf() * TAU), [Vector3(-0.34, 0, 0), Vector3(0.33, 0, 0.1), Vector3(0.0, 0, -0.55)][i] as Vector3), _any(m.get("drum", [m.metal]), r))
		"cart":   # library / kitchen trolley
			for h: float in [0.25, 0.55, 0.86]:
				WornTrim.bx(k, xf * Transform3D(Basis(), Vector3(0, h, 0)), Vector3(0.85, 0.025, 0.5), str(m.metal))
			for sx: float in [-0.41, 0.41]:
				for sz: float in [-0.23, 0.23]:
					Smooth.tube(k, xf * Vector3(sx, 0.05, sz), xf * Vector3(sx, 0.98, sz), 0.013, str(m.metal), 6)
			WornFurniture.carton(k, xf * Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.15, 0.565, 0)), Vector3(0.38, 0.2, 0.3), _any(m.get("box", [m.paper]), r))
			WornFurniture.carton(k, xf * Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.15, 0.875, 0)), Vector3(0.32, 0.16, 0.3), _any(m.get("box", [m.paper]), r), true)
			k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.85, 0.9, 0.5), "", true)
