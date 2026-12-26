# ElevatorConcrete - D-219 the slip-formed concrete of the Bunge elevator, as LiDAR 2021 tile 9405 measured it: two rows of 15 silos (pitch 5.85 m, roof at
# 36.7 m), one more at the south end, the annex and headhouse at the north (46.7 and 57.3 m), roof slab, the conveyor gallery along the roof and the
# little hoist house. Walk surfaces and railings of the roof too. Numbers: data/landmarks/bunge_elevator.json "measured".
# Tool time only. Depends on: ElevatorParts, ladder_run.gd, landmark_parts.gd (walls with openings).
extends RefCounted

const P := preload("res://tools/landmarks/elevator/parts.gd")
const Run := preload("res://tools/landmarks/elevator/ladder_run.gd")
const Parts := preload("res://tools/landmarks/landmark_parts.gd")
const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var s: Dictionary = d.measured.silos
	var r := float(s.pitch) * 0.5
	var top := float(s.roof_y)
	for i in int(s.count):
		var z := float(s.first_z) + i * float(s.pitch)
		_bulge(k, Vector2(s.x_west, z), r, top, 90.0, 270.0)
		_bulge(k, Vector2(s.x_east, z), r, top, -90.0, 90.0)
	var e: Array = s.end
	_bulge(k, Vector2(e[0], e[1]), e[2], top, -20.0, 200.0, 26)
	var z0 := float(s.first_z) - r
	var z1 := float(s.first_z) + (int(s.count) - 1) * float(s.pitch) + r
	P.block(k, Vector3(s.x_west, 0, z0), Vector3(s.x_east, top - 0.3, z1), "silo", true, ["top", "bottom"])
	P.block(k, Vector3(-7.35, top - 0.32, z0), Vector3(4.55, top, z1), "slab")  # roof slab, a little over the bulges
	P.block(k, Vector3(-5.05, top - 0.32, z1), Vector3(1.05, top, 63.5), "slab")
	_north(k, d, top)
	_gallery(k, d, top)
	_hoist_house(k, top)
	_roof_rails(k, d, top, z1)


# Upright part of a cylinder: angles in degrees, 0 = +x, 90 = +z.
static func _bulge(k: LandmarkKit, c: Vector2, r: float, h: float, a0: float, a1: float, n := 18) -> void:
	var p := Vector3(c.x, 0, c.y)
	for i in n:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		var b := deg_to_rad(lerpf(a0, a1, float(i + 1) / n))
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(b), 0, sin(b))
		Smooth.quad(k, [p + u * r, p + v * r, p + v * r + Vector3.UP * h, p + u * r + Vector3.UP * h], [u, v, v, u], "silo")
	P.round_solid(k, p, r, h - 0.32)


static func _north(k: LandmarkKit, d: Dictionary, top: float) -> void:
	var m: Dictionary = d.measured
	var a: Array = m.annex          # [x0, z0, x1, z1]
	var room: Array = m.control_room
	var ends := ["top", "bottom"]
	# the control room is hollowed out of the annex's east side
	P.block(k, Vector3(a[0], 0, a[1]), Vector3(room[0], top - 0.32, a[3]), "silo", true, ends)
	P.block(k, Vector3(room[0], float(m.room_top), a[1]), Vector3(a[2], top - 0.32, a[3]), "silo", true, ["top"])
	P.block(k, Vector3(room[0], 0, room[3]), Vector3(a[2], m.room_top, a[3]), "silo", true, ends)
	P.block(k, Vector3(room[0], 0, a[1]), Vector3(a[2], m.room_top, room[1]), "silo", true, ends)
	Parts.wall(k, Vector2(float(a[2]) - 0.15, room[1]), Vector2(float(a[2]) - 0.15, room[3]), 0.3, 0.0, m.room_top, "silo", m.room_gaps, 2.3)
	for z: float in [-47.5, -30.7]:  # pilasters
		P.block(k, Vector3(float(a[2]) - 0.1, 0, z - 0.3), Vector3(float(a[2]) + 0.22, top - 0.32, z + 0.3), "silo", true, ends)
	for z: float in [-42.0, -36.2]:
		P.block(k, Vector3(float(a[2]) - 0.1, m.room_top, z - 0.3), Vector3(float(a[2]) + 0.22, top - 0.32, z + 0.3), "silo", true, ["top"])
	for x: float in [-6.4, -1.0, 4.4, 9.8, 15.4]:
		P.block(k, Vector3(x - 0.3, 0, float(a[1]) - 0.22), Vector3(x + 0.3, top - 0.32, float(a[1]) + 0.1), "silo", true, ends)
	P.block(k, Vector3(float(a[0]) - 0.1, top - 0.32, float(a[1]) - 0.3), Vector3(float(a[2]) + 0.3, top, a[3]), "slab")
	for b: Array in m.shoulders:
		P.block(k, Vector3(b[0], top, b[1]), Vector3(b[2], b[4], b[3]), "silo", true, ends)
		P.block(k, Vector3(float(b[0]) - 0.15, b[4], float(b[1]) - 0.15), Vector3(float(b[2]) + 0.15, float(b[4]) + 0.3, float(b[3]) + 0.15), "slab")
	var h: Array = m.headhouse
	P.block(k, Vector3(h[0], top, h[1]), Vector3(h[2], float(h[4]) - 0.3, h[3]), "silo", true, ends)
	P.block(k, Vector3(float(h[0]) - 0.15, float(h[4]) - 0.3, float(h[1]) - 0.15), Vector3(float(h[2]) + 0.1, h[4], float(h[3]) + 0.15), "slab")
	for w: Array in m.windows:   # [x, y, z, yaw, width, height]: steel sash, most panes gone, dark behind
		_sash(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(w[3]))), Vector3(w[0], w[1], w[2])), float(w[4]), float(w[5]))


static func _sash(k: LandmarkKit, xf: Transform3D, w: float, h: float) -> void:
	k._draw_box(xf, Vector3(w, h, 0.06), "void_dark", [])
	for i in 5:
		k._draw_box(xf * Transform3D(Basis(), Vector3((i / 4.0 - 0.5) * w, 0, 0.05)), Vector3(0.05, h + 0.05, 0.07), "sash", [])
		k._draw_box(xf * Transform3D(Basis(), Vector3(0, (i / 4.0 - 0.5) * h, 0.05)), Vector3(w + 0.05, 0.05, 0.07), "sash", [])
	for q in 16:
		if k._seed(xf * Vector3(q, q * 0.37, 0)) < 0.4:
			k._draw_box(xf * Transform3D(Basis(), Vector3((q % 4 - 1.5) * w / 4.0, (floori(q / 4.0) - 1.5) * h / 4.0, 0.045)), Vector3(w / 4.0, h / 4.0, 0.01), "pane", [])
	k._draw_box(xf * Transform3D(Basis(), Vector3(0, -h * 0.5 - 0.08, 0.1)), Vector3(w + 0.3, 0.12, 0.3), "slab", [])


# The belt gallery along the roof: a steel shed, a belt, light through missing sheets. Doors on both sides let you cross.
static func _gallery(k: LandmarkKit, d: Dictionary, top: float) -> void:
	var g: Dictionary = d.gallery
	var r: Array = g.rect
	var y1 := top + float(g.height)
	Parts.mass(k, {"rect": r, "y0": top, "top": y1, "t": 0.08, "mat": "gallery", "roof": "", "door_h": top + 2.15,
		"sides": {"w": _abs(g.gaps_w, top), "e": _abs(g.gaps_e, top), "n": _abs(g.gaps_ends, top), "s": _abs(g.gaps_ends, top)}})
	var n := int(g.bays)
	var bay := (float(r[3]) - float(r[1])) / n
	var mid := (float(r[0]) + float(r[2])) * 0.5
	for i in n:  # roof in bays, some sheets gone
		var z := float(r[1]) + i * bay
		for s: float in [-1.0, 1.0]:
			P.bar(k, Vector3(mid, y1 + 0.30, z), Vector3(mid + s * 2.05, y1, z), 0.07, 0.10, "frame_steel")
			P.bar(k, Vector3(mid + s * 1.9, top, z), Vector3(mid + s * 1.9, y1, z), 0.07, 0.07, "frame_steel")
			if [i, s] in [[3, 1.0], [7, -1.0], [8, -1.0], [12, 1.0], [17, 1.0], [18, 1.0]]:
				continue
			var mz := z + bay * 0.5
			var slope := Vector3(2.15, -0.33, 0)
			var bs := Basis(Vector3(s * slope.x, slope.y, 0).normalized(), Vector3(s * 0.33, 2.15, 0).normalized(), Vector3(0, 0, 1))
			if s < 0.0:
				bs.x = -bs.x
			k._draw_box(Transform3D(bs, Vector3(mid + s * 1.075, y1 + 0.215, mz)), Vector3(slope.length(), 0.03, bay + 0.04), "gallery_roof", [])
	P.solid(k, Vector3(r[0], y1, r[1]), Vector3(r[2], y1 + 0.3, r[3]))
	var bx := float(r[0]) + 0.85  # the belt on the west side of the room
	var z0 := float(r[1]) + 1.6
	var z1 := float(r[3]) - 2.4
	for s: float in [-0.5, 0.5]:
		P.bar(k, Vector3(bx + s, top + 0.72, z0), Vector3(bx + s, top + 0.72, z1), 0.06, 0.16, "frame_steel")
	k._draw_box(Transform3D(Basis(), Vector3(bx, top + 0.80, (z0 + z1) * 0.5)), Vector3(0.86, 0.03, z1 - z0), "belt", [])
	k._draw_box(Transform3D(Basis(), Vector3(bx, top + 0.42, (z0 + z1) * 0.5)), Vector3(0.80, 0.03, z1 - z0), "belt", [])
	var z := z0 + 0.4
	while z < z1:
		for s: float in [-0.5, 0.5]:
			P.bar(k, Vector3(bx + s, top, z), Vector3(bx + s, top + 0.7, z), 0.05, 0.05, "frame_steel")
		P.pipe(k, Vector3(bx - 0.48, top + 0.74, z), Vector3(bx + 0.48, top + 0.74, z), 0.05, "frame_steel", 6)
		z += 2.9
	var from := z0  # at the crossings only the belt's body is open to walk through
	for door: float in g.belt_gaps:
		P.solid(k, Vector3(bx - 0.55, top, from), Vector3(bx + 0.55, top + 0.85, door - 0.75))
		from = door + 0.75
	P.solid(k, Vector3(bx - 0.55, top, from), Vector3(bx + 0.55, top + 0.85, z1))
	k._draw_box(Transform3D(Basis(), Vector3(bx + 0.15, top + 0.5, z1 + 0.65)), Vector3(0.7, 0.75, 0.6), "machine_green", [])
	P.solid(k, Vector3(bx - 0.4, top, z1 + 0.3), Vector3(bx + 0.6, top + 0.9, z1 + 1.0))
	for i in 7:  # manhole lids into the bins, spilled corn that dried up here
		var c := Vector3(-0.3, top, float(r[1]) + 6.0 + i * 11.7)
		Smooth.lathe(k, Transform3D(Basis(), c), [[0.36, 0.0], [0.36, 0.05], [0.32, 0.07], [0.0, 0.07]], "frame_steel", 16)
		Smooth.lathe(k, Transform3D(Basis(), Vector3(bx + 0.9 + 0.3 * sin(i * 2.1), top, c.z + 3.0)), [[0.55, 0.0], [0.3, 0.10], [0.0, 0.16]], "corn", 12)


# Gap heights given over the roof -> absolute heights.
static func _abs(gaps: Array, top: float) -> Array:
	var out := []
	for g: Array in gaps:
		var q := g.duplicate()
		if q.size() > 2 and float(q[2]) > 0.0:
			q[2] = top + float(q[2])
		if q.size() > 3:
			q[3] = top + float(q[3])
		out.append(q)
	return out


# Hoist house on the east walk (LiDAR: x 1..4.5, z -31..-24, 41.7 m): you walk through it to the camp.
static func _hoist_house(k: LandmarkKit, top: float) -> void:
	Parts.mass(k, {"rect": [1.0, -30.6, 4.55, -24.0], "y0": top, "top": top + 4.7, "t": 0.2, "mat": "silo", "roof": "slab", "door_h": top + 2.4,
		"sides": {"n": [[2.35, 0.7]], "s": [[2.35, 0.7]], "e": [[3.3, 0.8, top + 1.1, top + 2.3]], "w": []}})
	k._draw_box(Transform3D(Basis(), Vector3(1.75, top + 0.55, -26.6)), Vector3(0.8, 1.1, 1.3), "machine_green", [])
	P.solid(k, Vector3(1.2, top, -27.3), Vector3(2.15, top + 1.1, -25.9))
	Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.75, top + 1.35, -26.9)), [[0.0, 0.0], [0.42, 0.0], [0.42, 0.06], [0.3, 0.08], [0.3, 0.5], [0.42, 0.52], [0.42, 0.58], [0.0, 0.58]], "frame_steel", 18)


static func _roof_rails(k: LandmarkKit, d: Dictionary, top: float, z1: float) -> void:
	var y := Vector3.UP * top
	var gap := 0.46
	var a_mid := float(d.ladders.a.at) - Run.top_side(d.ladders.a.levels)   # along an east face the ladder's x runs north
	var b_mid := float(d.ladders.b.at) + Run.top_side(d.ladders.b.levels)
	P.rails(k, [y + Vector3(-6.6, 0, -36.1), y + Vector3(-6.6, 0, -30.0), y + Vector3(-7.25, 0, -30.0), y + Vector3(-7.25, 0, z1), y + Vector3(-4.95, 0, z1), y + Vector3(-4.95, 0, 63.4), y + Vector3(b_mid - gap, 0, 63.4)], "rail_paint")
	P.rails(k, [y + Vector3(b_mid + gap, 0, 63.4), y + Vector3(0.95, 0, 63.4), y + Vector3(0.95, 0, z1), y + Vector3(4.45, 0, z1), y + Vector3(4.45, 0, a_mid + gap)], "rail_paint")
	P.rail(k, y + Vector3(4.45, 0, a_mid - gap), y + Vector3(4.45, 0, -24.0), "rail_paint", 4)
	P.rails(k, [y + Vector3(4.55, 0, -30.5), y + Vector3(15.5, 0, -30.5), y + Vector3(15.5, 0, -47.9), y + Vector3(9.0, 0, -47.9), y + Vector3(9.0, 0, -44.4)], "rail_paint")
	var h: Array = d.measured.headhouse
	var hy := Vector3.UP * float(h[4])
	var c_mid := float(d.ladders.c.at) - Run.top_side(d.ladders.c.levels)
	P.rails(k, [hy + Vector3(h[2], 0, c_mid + gap), hy + Vector3(h[2], 0, h[3]), hy + Vector3(h[0], 0, h[3]), hy + Vector3(h[0], 0, h[1]), hy + Vector3(h[2], 0, h[1]), hy + Vector3(h[2], 0, c_mid - gap)], "rail_paint")
