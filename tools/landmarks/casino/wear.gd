# CasinoWear - D-217 the marks of five years' use, as a few merged quads (one mesh inside, one at the front): heel marks, hairline cracks, old water stains,
# tape on torn leather, wallpaper coming off under the cornice. What and where: data/landmarks/casino.json "wear". Picture: assets/casino/wear_marks.png
# (tools/casino/build_casino_wear.py). The rest of the wear is in the materials (shaders/casino_worn, _carpet, _path, _slot). Depends on: CasinoRoomMesh, shell.gd.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const CELLS := {"crack_a": 0, "crack_b": 1, "stain": 2, "drips": 3, "tape": 4, "tape_x": 5, "heels": 6, "bare": 7, "paper": 8, "dust": 9, "burn": 10, "residue": 11, "spill": 12, "rub": 13, "chips": 14, "tape_many": 15}
const SOLID := ["tape", "tape_x", "tape_many", "bare", "paper"]   # there or not there, never half there
const LIFT := 0.004


static func build(r: CasinoRoomMesh, d: Dictionary, wear: float) -> void:
	var chairs: Array = d.seats.filter(func(s: Dictionary) -> bool: return s.kind == "lounge_chair")
	for m: Array in d.wear.marks:
		if not CELLS.has(m[0]):
			push_error("casino.json wear.marks: no mark called '%s'" % m[0])
			continue
		if m[0] in SOLID and wear < 0.3:
			continue
		r.col = Color(1, 1, 1, 1.0 if m[0] in SOLID else clampf(wear, 0.0, 1.0))
		if m[0] == "chips":
			r.col = Color(0.78, 0.70, 0.64, r.col.a)   # old plaster, not white
		_mark(r, d, m, chairs)
	r.col = Color.WHITE
	if wear >= 0.3:
		for p: Array in d.wear.peels:
			_peel(r, d, p)
	r.frame = Transform3D.IDENTITY
	r.col = Color.WHITE


static func _cell(kind: String) -> Rect2:
	var i: int = CELLS[kind]
	return Rect2((i % 4) * 0.25 + 0.003, (i / 4) * 0.25 + 0.003, 0.244, 0.244)


# A quad facing +z of the frame at c, turned in its plane.
static func _put(r: CasinoRoomMesh, f: Transform3D, w: float, h: float, turn: float, kind: String, mat: String) -> void:
	r.frame = f * Transform3D(Basis(Vector3.BACK, deg_to_rad(turn)), Vector3.ZERO)
	r.quad(Vector3(-w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, -h * 0.5, 0), Vector3(w * 0.5, h * 0.5, 0), Vector3(-w * 0.5, h * 0.5, 0), mat, _cell(kind))


static func _wall(d: Dictionary, id: String) -> Transform3D:
	for w: Array in Shell.wall_frames(float(d.floor_y)):
		if w[0] == id:
			return w[1]
	push_error("casino.json wear: no wall '%s'" % id)
	return Transform3D.IDENTITY


static func _mark(r: CasinoRoomMesh, d: Dictionary, m: Array, chairs: Array) -> void:
	var a := float(m[2])
	var b := float(m[3])
	var fy := float(d.floor_y)
	var turn := float(m[6])
	match str(m[1]):
		"floor":
			_put(r, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(a, fy + 0.004 + LIFT, b)), m[4], m[5], turn, m[0], "wear")
		"ceiling":
			_put(r, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(a, float(d.ceiling) - LIFT, b)), m[4], m[5], turn, m[0], "wear")
		"n", "e", "s", "w":
			var z := 0.0 if b > Shell.RAIL else (0.045 if b > 0.35 else 0.055)
			_put(r, _wall(d, m[1]) * Transform3D(Basis.IDENTITY, Vector3(a, b, z + LIFT)), m[4], m[5], turn, m[0], "wear")
		"front":
			var out := 0.34 if absf(a) < 5.2 else (0.10 if b < 0.95 else 0.0)
			_put(r, Transform3D(Basis(Vector3.UP, PI), Vector3(a, b, -20.175 - out - 0.006)), m[4], m[5], turn, m[0], "wear_out")
		"bar":
			var on_post := 0.012 if b > 0.32 else 0.05
			_put(r, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(float(d.bar.x) - 0.36 - on_post - LIFT, fy + b, a)), m[4], m[5], turn, m[0], "wear")
		"counter":
			_put(r, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(a, fy + 1.105 + 0.002, b)), m[4], m[5], turn, m[0], "wear")
		"podium":
			r.frame = Transform3D(Basis.IDENTITY, Vector3(d.centre.at[0], fy + b, d.centre.at[1]))
			var rad := float(d.centre.podium_r) + LIFT
			_bent(r, rad, rad, -float(m[5]) * 0.5, float(m[5]) * 0.5, deg_to_rad(a), float(m[4]) / rad, m[0])
		"chair", "chair_back":
			var s: Dictionary = chairs[int(a) % chairs.size()]
			r.frame = Transform3D(Basis(Vector3.UP, deg_to_rad(float(s.yaw)) + b), Vector3(s.x, fy, s.z))
			if m[1] == "chair":   # the seat is a very flat cone (bar.gd _chair)
				r.frame = r.frame * Transform3D(Basis(Vector3.RIGHT, 0.074), Vector3(0, 0.467 - 0.074 * 0.09 + LIFT, 0.09)) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
				_put(r, r.frame, 0.24, 0.24, 0.0, m[0], "wear")
			else:
				_bent(r, 0.332 + LIFT, 0.352 + LIFT, 0.52, 0.76, PI, 0.72, m[0])
		_:
			push_error("casino.json wear.marks: nothing called '%s' to put a mark on" % m[1])


# A mark on something round: radius r0 at y0, r1 at y1, centred at angle mid, `arc` radians wide.
static func _bent(r: CasinoRoomMesh, r0: float, r1: float, y0: float, y1: float, mid: float, arc: float, kind: String) -> void:
	var u := _cell(kind)
	for i in 6:
		var v := []
		for t: float in [i / 6.0, (i + 1) / 6.0]:
			var a := mid + (t - 0.5) * arc
			v.append(Vector3(sin(a), 0, cos(a)))
		r.quad(v[0] * r0 + Vector3.UP * y0, v[1] * r0 + Vector3.UP * y0, v[1] * r1 + Vector3.UP * y1, v[0] * r1 + Vector3.UP * y1, "wear", Rect2(u.position.x + u.size.x * i / 6.0, u.position.y, u.size.x / 6.0, u.size.y))


# A corner of wallpaper let go under the cornice: bare plaster, and the paper rolling forward and down with its back showing.
static func _peel(r: CasinoRoomMesh, d: Dictionary, p: Array) -> void:
	var w := float(p[2])
	var drop := float(p[3])
	var top := Shell.FRIEZE - 0.22
	var f := _wall(d, p[0]) * Transform3D(Basis.IDENTITY, Vector3(float(p[1]), top, 0))
	_put(r, f * Transform3D(Basis.IDENTITY, Vector3(0, -drop * 0.60, LIFT)), w * 1.45, drop * 1.20, 0.0, "bare", "wear")
	r.frame = f
	var u := _cell("paper")
	var s := r.st("wear")
	var rows := 9
	var pts := []
	for j in rows + 1:   # from the fold upward and out, then over
		var t := float(j) / rows
		var a := t * 3.6
		var row := []
		for i in 5:
			var x := float(i) / 4.0
			var rad := 0.040 + 0.035 * x   # rolls tighter at one side
			row.append(Vector3((x - 0.5) * w * (1.0 - 0.10 * t) + 0.05 * t, -drop * (0.80 + 0.12 * x) + rad * sin(a) * 1.1 - 0.02 * a * x, 0.006 + rad * (1.0 - cos(a))))
		pts.append(row)
	for j in rows:
		for i in 4:
			var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
			var n := ((q[1] - q[0]) as Vector3).cross(q[3] - q[0]).normalized()
			for c: int in [0, 2, 1, 0, 3, 2]:
				var uv := Vector2((i + (1 if c in [1, 2] else 0)) / 4.0, (j + (1 if c >= 2 else 0)) / float(rows))
				r.vert(s, q[c], n, u.position + uv * u.size)
			r.tris += 2
