# PlaceOpenings - D-224 what fills the holes in the walls of a place. An opening is [from, to, y0, y1, kind, {options}]:
#   glass (aluminium shop front: bays, transom; options bay, transom, broken = bays without glass, boards = bays boarded up, dirt print "note"), window (sash with curtains
#   behind it), dark (a painted-over or closed-up one), door (pair of glass leaves standing open), steel (one steel leaf, open), drive (drive-through hatch with a ledge),
#   dock (roll-up door, half up), open / arch / swing / slide (inside). Every glazed one also gets a dark pane in zone "far" that stands in for the inside from afar.
# Depends on: PlaceMesh, bars/shell.gd (casings).
extends RefCounted

const BarShell := preload("res://tools/landmarks/bars/shell.gd")
const T := 0.3
static var Motel: GDScript = load("res://tools/landmarks/places/motel.gd")
static var Front: GDScript = load("res://tools/landmarks/places/hotel_front.gd")


static func opt(h: Array, key: String, otherwise: Variant) -> Variant:
	return (h[5] as Dictionary).get(key, otherwise) if h.size() > 5 else otherwise


static func _far(r: PlaceMesh, f: Array, h: Array) -> String:  # the dark panes of a big house's part come when that part's inside goes
	var m := (float(h[0]) + float(h[1])) * 0.5
	return r.zone_at("far", m if str(f[0]) == "x" else float(f[1]) - float(f[2]), float(f[1]) - float(f[2]) if str(f[0]) == "x" else m)


static func outside(r: PlaceMesh, f: Array, h: Array, d: Dictionary) -> void:
	r.zone = "out"
	var s0 := float(h[0])
	var s1 := float(h[1])
	var y0 := float(h[2])
	var y1 := float(h[3])
	var fc: Array = opt(h, "frame", d.get("frame", [0.42, 0.42, 0.42]))
	match str(h[4]):
		"glass": _shop(r, f, h, fc, d)
		"hw", "hw_shut": Front.window(r, f, h, d)  # D-226 hotel windows
		"window": _sash(r, f, h, fc, d)
		"curtain":  # a room you cannot enter: drawn curtains, dark behind
			_sash(r, f, h, fc, d, 0.06)
			r.tint(0.03)
			r.wquad(f, s0, s1, y0, y1, -0.40, "paint")
		"shut":
			var n3 := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
			r.push(BarMesh.wall_pt(f[0], f[1], f[2], (s0 + s1) * 0.5, y0, -0.05), rad_to_deg(atan2(-n3.x, -n3.z)))
			Motel._shut_door(r, {"w": s1 - s0 - 0.02, "h": y1 - y0, "n": opt(h, "n", "1"), "color": opt(h, "color", d.get("room_door", [0.2, 0.3, 0.4]))})
			r.pop()
		"dark": _dark(r, f, h, fc)
		"door", "slide": _doors(r, f, h, fc, d)
		"steel": _steel(r, f, h, d)
		"drive": _drive(r, f, h, fc)
		"dock": _dock(r, f, h, d)
		"front", "front_way": pass  # D-227 brick_front.gd draws the shop front there; front_way = the way in
		_:
			_lining(r, f, h, fc)
	if not str(h[4]) in ["dark", "steel", "dock", "curtain", "shut", "hw_shut"]:
		r.zone = _far(r, f, h)
		r.plain()
		r.wquad(f, s0, s1, y0, y1, -0.09, "glass_dark")
	r.zone = "out"
	r.plain()


static func _lining(r: PlaceMesh, f: Array, h: Array, c: Array, wide := 0.06) -> void:
	r.c3(c, 0.03)
	r.wbox(f, h[0], float(h[0]) + wide, h[2], h[3], -T, 0.012, "alum")
	r.wbox(f, float(h[1]) - wide, h[1], h[2], h[3], -T, 0.012, "alum")
	r.wbox(f, h[0], h[1], float(h[3]) - wide, h[3], -T, 0.012, "alum")


static func _pane(r: PlaceMesh, f: Array, a: float, b: float, y0: float, y1: float, dep := -0.10) -> void:
	r.plain()
	r.wquad(f, a, b, y0, y1, dep, "glass")
	r.wquad([f[0], f[1], -float(f[2])], a, b, y0, y1, -dep, "glass")


# Planks across one bay a..b, flat on its bars (their front is 4 cm inside the wall), the ends let into the frame, two nails an end; every other one lies over its neighbour.
static func _boards(r: PlaceMesh, f: Array, a: float, b: float, y0: float, y1: float, n: int) -> void:
	var out := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
	var yaw := rad_to_deg(atan2(out.x, out.z))
	var W := b - a + 0.05
	for i in n:
		var y := lerpf(y0, y1, (i + 0.5) / n) + r.rng.randf_range(-0.05, 0.05)
		var h := r.rng.randf_range(0.13, 0.2)
		r.push(BarMesh.wall_pt(f[0], f[1], f[2], (a + b) * 0.5, y, -0.027 + 0.024 * (i % 2)), yaw, 0, rad_to_deg(atan2(r.rng.randf_range(-0.09, 0.09), W)))
		r.vary(Color(0.52, 0.40, 0.28), 0.18)
		r.soft(Vector3.ZERO, Vector3(W, h, 0.026), 0.005, "plank")
		r.tint(0.10, 0.09, 0.08)
		for x: float in [-W * 0.5 + 0.045, W * 0.5 - 0.045]:
			for v: float in [-h * 0.25, h * 0.25]:
				r.box(Vector3(x - 0.006, v - 0.006, 0.012), Vector3(x + 0.006, v + 0.006, 0.016), "iron", false)
		r.pop()
	r.plain()


static func _shards(r: PlaceMesh, f: Array, a: float, b: float, y0: float, y1: float) -> void:
	r.plain()
	var n := maxi(3, roundi((b - a) / 0.16))
	for i in n:
		var s := lerpf(a, b, float(i) / n)
		var e := lerpf(a, b, float(i + 1) / n)
		var low := r.rng.randf() < 0.6
		var hh := r.rng.randf_range(0.03, 0.30) * (1.5 if i == 0 or i == n - 1 else 1.0)
		for side: float in [1.0, -1.0]:
			var g := [f[0], f[1], float(f[2]) * side]
			var yy := y0 if low else y1
			var p := [BarMesh.wall_pt(g[0], g[1], g[2], s, yy, -0.10 * side), BarMesh.wall_pt(g[0], g[1], g[2], e, yy, -0.10 * side), BarMesh.wall_pt(g[0], g[1], g[2], lerpf(s, e, 0.3 + 0.4 * float(i % 2)), yy + hh * (1.0 if low else -1.0), -0.10 * side)]
			var nrm := BarMesh.wall_pt(g[0], 0, g[2], 0, 0, 1.0)
			if ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(nrm) < 0.0:
				p = [p[1], p[0], p[2]]
			var st := r.st("glass")
			for j: int in [0, 2, 1]:
				r.vert(st, p[j], nrm, Vector2.ZERO)


static func _shop(r: PlaceMesh, f: Array, h: Array, c: Array, _d: Dictionary) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	_lining(r, f, h, c)
	r.c3(c, 0.03)
	r.wbox(f, s0 - 0.03, s1 + 0.03, y0 - 0.06, y0 + 0.05, -T, 0.05, "alum")
	var n := maxi(1, roundi((s1 - s0) / float(opt(h, "bay", 1.5))))
	var tr := float(opt(h, "transom", y1 - 0.55 if y1 - y0 > 1.9 else 0.0))
	for i in range(1, n):
		var s := lerpf(s0, s1, float(i) / n)
		r.wbox(f, s - 0.03, s + 0.03, y0, y1, -0.16, -0.04, "alum")
	if tr > 0.0:
		r.wbox(f, s0, s1, tr - 0.03, tr + 0.03, -0.16, -0.04, "alum")
	var broken: Array = opt(h, "broken", [])
	var boards: Array = opt(h, "boards", [])
	for i in n:
		var a := lerpf(s0, s1, float(i) / n) + 0.03
		var b := lerpf(s0, s1, float(i + 1) / n) - 0.03
		if float(i) in broken or i in broken:
			_shards(r, f, a, b, y0 + 0.05, tr if tr > 0.0 else y1)
			if tr > 0.0:
				_pane(r, f, a, b, tr, y1)
		else:
			_pane(r, f, a, b, y0, y1)
		if float(i) in boards or i in boards:
			_boards(r, f, a, b, y0 + 0.1, y1 - 0.15, maxi(3, int((y1 - y0) / 0.42)))
	var note := str(opt(h, "note", ""))
	if note != "":
		var nn := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
		r.pic(note, BarMesh.wall_pt(f[0], f[1], f[2], lerpf(s0, s1, 0.5 / n), minf(1.55, (y0 + y1) * 0.5), -0.10), nn, 0.5, r.rng.randf_range(-4, 4))


static func _sash(r: PlaceMesh, f: Array, h: Array, c: Array, d: Dictionary, open := 0.7) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	_lining(r, f, h, c, 0.05)
	r.c3(c, 0.03)
	r.wbox(f, s0 - 0.08, s1 + 0.08, y0 - 0.09, y0, -T, 0.07, "alum")
	r.wbox(f, s0 - 0.07, s0, y0, y1 + 0.07, 0.0, 0.03, "alum")
	r.wbox(f, s1, s1 + 0.07, y0, y1 + 0.07, 0.0, 0.03, "alum")
	r.wbox(f, s0 - 0.07, s1 + 0.07, y1, y1 + 0.09, 0.0, 0.035, "alum")
	var mid := (s0 + s1) * 0.5
	r.wbox(f, mid - 0.025, mid + 0.025, y0, y1, -0.15, -0.05, "alum")
	if bool(opt(h, "broken", false)):
		_pane(r, f, s0, mid, y0, y1)
		_shards(r, f, mid, s1, y0, y1)
	else:
		_pane(r, f, s0, s1, y0, y1)
	var cc: Array = opt(h, "curtain", d.get("curtain", []))
	if not cc.is_empty():  # heavy motel curtains, never quite shut
		var gap := r.rng.randf_range(0.05, maxf(open, 0.06)) * (s1 - s0) * 0.5
		for e: Array in [[s0 - 0.05, mid - gap * r.rng.randf_range(0.3, 1.2)], [mid + gap * r.rng.randf_range(0.3, 1.2), s1 + 0.05]]:
			var n := maxi(2, int((float(e[1]) - float(e[0])) / 0.09))
			for i in n:
				r.c3(cc, 0.12)
				var a := lerpf(e[0], e[1], float(i) / n)
				var b := lerpf(e[0], e[1], float(i + 1) / n)
				var q := 0.05 * float(i % 2)
				var w := 0.05 - q
				var p := [BarMesh.wall_pt(f[0], f[1], f[2], a, y0 - 0.12, -0.24 - q), BarMesh.wall_pt(f[0], f[1], f[2], b, y0 - 0.12, -0.24 - w), BarMesh.wall_pt(f[0], f[1], f[2], b, y1 + 0.05, -0.24 - w), BarMesh.wall_pt(f[0], f[1], f[2], a, y1 + 0.05, -0.24 - q)]
				r.quad(p[0], p[1], p[2], p[3], "cloth")
				r.quad(p[1], p[0], p[3], p[2], "cloth")


static func _dark(r: PlaceMesh, f: Array, h: Array, c: Array) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	_lining(r, f, h, c)
	r.c3(c, 0.03)
	r.wbox(f, s0 - 0.03, s1 + 0.03, y0 - 0.06, y0 + 0.04, -0.16, 0.05, "alum")
	var n := maxi(1, roundi((s1 - s0) / float(opt(h, "bay", 1.3))))
	for i in range(1, n):
		var s := lerpf(s0, s1, float(i) / n)
		r.wbox(f, s - 0.03, s + 0.03, y0, y1, -0.14, -0.04, "alum")
	if y1 - y0 > 1.3:
		r.wbox(f, s0, s1, (y0 + y1) * 0.5 - 0.02, (y0 + y1) * 0.5 + 0.02, -0.14, -0.05, "alum")
	r.plain()
	r.wquad(f, s0, s1, y0, y1, -0.10, "glass_dark")
	if bool(opt(h, "boards", false)):
		for i in n:  # one bay at a time: nailed to the bars
			_boards(r, f, lerpf(s0, s1, float(i) / n), lerpf(s0, s1, float(i + 1) / n), y0 + 0.1, y1 - 0.1, maxi(3, int((y1 - y0) / 0.4)))


# Two aluminium and glass leaves; they stand open into the room (one has lost its glass).
static func _doors(r: PlaceMesh, f: Array, h: Array, c: Array, _d: Dictionary) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	var dh := minf(y1, y0 + 2.25)
	_lining(r, f, h, c)
	r.c3(c, 0.03)
	if y1 > dh + 0.15:
		r.wbox(f, s0, s1, dh, dh + 0.08, -0.2, 0.0, "alum")
		_pane(r, f, s0 + 0.05, s1 - 0.05, dh + 0.08, y1 - 0.05)
	r.tint(0.2)
	r.wbox(f, s0, s1, y0 - 0.02, y0 + 0.012, -T, 0.05, "alum")
	var one := s1 - s0 < 1.5
	for e: float in ([-1.0] if one else [-1.0, 1.0]):
		var w := (s1 - s0) * (1.0 if one else 0.5) - 0.07
		var inward := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, -1.0)
		var turn := r.rng.randf_range(3.0, 14.0)
		r.push(BarMesh.wall_pt(f[0], f[1], f[2], s0 + 0.06 if e < 0 else s1 - 0.06, y0 + 0.015, -T + 0.02), rad_to_deg(atan2(inward.x, inward.z)) + turn * e * -float(f[2]) * (1.0 if str(f[0]) == "x" else -1.0))
		r.c3(c, 0.04)
		var H := dh - y0 - 0.03
		for q: Array in [[0.0, 0.08, 0.0, H], [w - 0.08, w, 0.0, H], [0.08, w - 0.08, 0.0, 0.22], [0.08, w - 0.08, H - 0.10, H]]:
			r.box(Vector3(-0.022, q[2], q[0]), Vector3(0.022, q[3], q[1]), "alum")
		r.plain()
		for x: float in [-0.055, 0.055]:
			r.pipe(Vector3(x, 0.98, 0.12), Vector3(x, 0.98, w - 0.12), 0.014, "chrome", 6)
		if e < 0 or r.rng.randf() < 0.6:
			r.quad(Vector3(0, 0.22, w - 0.08), Vector3(0, 0.22, 0.08), Vector3(0, H - 0.1, 0.08), Vector3(0, H - 0.1, w - 0.08), "glass")
			r.quad(Vector3(0, 0.22, 0.08), Vector3(0, 0.22, w - 0.08), Vector3(0, H - 0.1, w - 0.08), Vector3(0, H - 0.1, 0.08), "glass")
			if r.rng.randf() < 0.5:
				r.pic("sign_other_door", Vector3(0.004, 1.45, w * 0.5), Vector3.RIGHT, 0.34)
		r.pop()


static func leaf(r: PlaceMesh, w: float, H: float, c: Array, window := false, mat := "paint") -> void:  # z runs along it, hinge at 0
	r.c3(c, 0.06)
	r.box(Vector3(-0.022, 0.01, 0), Vector3(0.022, H, w), mat)
	r.c3([c[0] * 0.85, c[1] * 0.85, c[2] * 0.85])
	for s: float in [-0.024, 0.024]:
		r.box(Vector3(s - 0.004, 0.03, 0.06), Vector3(s + 0.004, 0.28, w - 0.06), "alum")
	r.plain()
	if window:
		r.box(Vector3(-0.026, 1.35, w * 0.5 - 0.1), Vector3(0.026, 1.85, w * 0.5 + 0.1), "glass_dark")
	for s: float in [-1.0, 1.0]:
		r.pipe(Vector3(s * 0.055, 1.0, w - 0.16), Vector3(s * 0.055, 1.0, w - 0.05), 0.011, "chrome", 6)
		r.push(Vector3(s * 0.024, 1.0, w - 0.06), 0, 0, -90.0 * s)
		r.turned(Vector3.ZERO, [[0.028, 0.0], [0.028, 0.008], [0.012, 0.012], [0.012, 0.03]], "chrome", 10)
		r.pop()


static func _steel(r: PlaceMesh, f: Array, h: Array, d: Dictionary) -> void:
	var c: Array = opt(h, "color", d.get("steel_door", [0.42, 0.40, 0.36]))
	_lining(r, f, h, [c[0] * 0.8, c[1] * 0.8, c[2] * 0.8], 0.05)
	if bool(opt(h, "shut", false)):
		r.c3(c, 0.05)
		r.wbox(f, float(h[0]) + 0.05, float(h[1]) - 0.05, h[2], float(h[3]) - 0.05, -0.14, -0.09, "paint")
		return
	var outw := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
	r.push(BarMesh.wall_pt(f[0], f[1], f[2], float(h[0]) + 0.05, float(h[2]) + 0.01, 0.02), rad_to_deg(atan2(outw.x, outw.z)) + r.rng.randf_range(-20, 20))
	leaf(r, float(h[1]) - float(h[0]) - 0.1, float(h[3]) - float(h[2]) - 0.07, c)
	r.pop()
	r.zone = _far(r, f, h)  # an open steel door shows a dark hole from afar
	r.wquad(f, h[0], h[1], h[2], h[3], -0.12, "black")
	r.zone = "out"


# Drive-through hatch: a bay with sliding panes, a steel ledge, a little roof over it.
static func _drive(r: PlaceMesh, f: Array, h: Array, c: Array) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	r.c3(c, 0.03)
	r.wbox(f, s0 - 0.1, s1 + 0.1, y0 - 0.16, y0 - 0.02, -T, 0.30, "alum")
	r.wbox(f, s0 - 0.1, s1 + 0.1, y1, y1 + 0.12, -T, 0.30, "alum")
	for s: float in [s0 - 0.1, s1 + 0.04, (s0 + s1) * 0.5 - 0.03]:
		r.wbox(f, s, s + 0.06, y0 - 0.02, y1, 0.20, 0.28, "alum")
	r.tint(0.75, 0.75, 0.74)
	r.wbox(f, s0 - 0.05, s1 + 0.05, y0 - 0.02, y0 + 0.01, -0.35, 0.42, "steel")
	r.plain()
	r.wquad(f, s0 - 0.04, (s0 + s1) * 0.5 - 0.03, y0, y1, 0.24, "glass")
	r.wquad([f[0], f[1], -float(f[2])], s0 - 0.04, (s0 + s1) * 0.5 - 0.03, y0, y1, -0.24, "glass")
	for e: Array in [[s0 - 0.07, 0], [s1 + 0.07, 1]]:
		var p0 := BarMesh.wall_pt(f[0], f[1], f[2], e[0], y0, 0.0)
		var p1 := BarMesh.wall_pt(f[0], f[1], f[2], e[0], y0, 0.24)
		var up := Vector3.UP * (y1 - y0)
		r.quad(p0, p1, p1 + up, p0 + up, "glass")
		r.quad(p1, p0, p0 + up, p1 + up, "glass")


# Loading dock: a roll-up door stopped two thirds up, rubber bumpers, yellow edges.
static func _dock(r: PlaceMesh, f: Array, h: Array, _d: Dictionary) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	r.tint(0.78, 0.62, 0.12)
	for e: Array in [[s0 - 0.12, s0], [s1, s1 + 0.12]]:
		r.wbox(f, e[0], e[1], y0, y1 + 0.12, 0.0, 0.05, "paint")
	r.wbox(f, s0 - 0.12, s1 + 0.12, y1, y1 + 0.12, 0.0, 0.05, "paint")
	var low := float(opt(h, "low", y1 - 0.5))
	r.tint(0.66, 0.65, 0.60)
	var n := maxi(1, int((y1 - low) / 0.09))
	for i in n:
		var a := lerpf(low, y1, float(i) / n)
		r.wbox(f, s0, s1, a, lerpf(low, y1, float(i + 1) / n) - 0.012, -0.16, -0.12, "steel")
	r.tint(0.5)
	r.wbox(f, s0, s1, y1 - 0.02, y1 + 0.42, -T - 0.42, -T, "steel")
	r.zone = _far(r, f, h)
	r.wquad(f, s0, s1, y0, low, -0.2, "black")
	r.zone = "out"
	r.plain()


# --- inside -----------------------------------------------------------------------------------------------------------

# Lining and trim round an opening as a room sees it (f = that room's face, t = wall thickness).
static func casing(r: PlaceMesh, f: Array, h: Array, t: float, wall: Dictionary) -> void:
	var kind := str(h[4])
	var c: Array = wall.get("trim_color", [0.7, 0.68, 0.62])
	var mat := str(wall.get("trim", "paint"))
	if kind in ["none", "curtain", "shut", "front", "front_way"]:
		return
	if kind in ["glass", "door", "drive", "dock", "dark", "slide", "hw"]:  # the aluminium goes right through; a sill inside
		if float(h[2]) > 0.4:
			r.c3(c, 0.04)
			r.wbox(f, float(h[0]) - 0.04, float(h[1]) + 0.04, float(h[2]) - 0.04, float(h[2]) + 0.012, -0.05, 0.12, mat)
		if kind == "dark":
			r.tint(0.5, 0.48, 0.44)
			r.wquad(f, h[0], h[1], h[2], h[3], -0.05, "plaster")
		r.plain()
		return
	BarShell._casing(r, f, [h[0], h[1], h[2], h[3], "door" if kind != "window" and kind != "hatch" else "window"], t, mat, c, 0.0)


# The thing in a partition's opening: "swing" (a door leaf standing open), "slide", "open" (nothing), "hatch" (a pass-through with a steel shelf), "saloon", "glass", "cage".
static func inside(r: PlaceMesh, f: Array, h: Array, t: float) -> void:
	var s0 := float(h[0]); var s1 := float(h[1]); var y0 := float(h[2]); var y1 := float(h[3])
	var c: Array = opt(h, "color", [0.46, 0.38, 0.30])
	match str(h[4]):
		"swing", "steel":
			var way := float(opt(h, "way", 1.0))      # which side it opens to
			var left := bool(opt(h, "left", true))
			var out := BarMesh.wall_pt(f[0], 0, way, 0, 0, 1.0)
			if s1 - s0 > 1.3:  # a pair of leaves, both standing open
				for e: float in [0.0, 1.0]:
					r.push(BarMesh.wall_pt(f[0], f[1], way, s0 + 0.03 if e == 0.0 else s1 - 0.03, y0, t * 0.5 + 0.01), rad_to_deg(atan2(out.x, out.z)) + r.rng.randf_range(-16, 16))
					leaf(r, (s1 - s0) * 0.5 - 0.04, y1 - y0 - 0.03, c, bool(opt(h, "window", true)))
					r.pop()
				r.plain()
				return
			r.push(BarMesh.wall_pt(f[0], f[1], way, s0 + 0.03 if left else s1 - 0.03, y0, t * 0.5 + 0.01), rad_to_deg(atan2(out.x, out.z)) + float(opt(h, "turn", r.rng.randf_range(-12, 12))))
			leaf(r, s1 - s0 - 0.06, y1 - y0 - 0.03, c, bool(opt(h, "window", false)))
			r.pop()
		"hatch":
			r.tint(0.72, 0.72, 0.71)
			r.wbox(f, s0 - 0.03, s1 + 0.03, y0 - 0.03, y0 + 0.01, -t * 0.5 - 0.22, t * 0.5 + 0.22, "steel")
		"glass":
			r.c3(opt(h, "frame", [0.4, 0.4, 0.4]))
			for s: float in [s0, s1 - 0.05]:
				r.wbox(f, s, s + 0.05, y0, y1, -0.04, 0.04, "alum")
			r.wbox(f, s0, s1, y0, y0 + 0.05, -0.04, 0.04, "alum")
			r.wbox(f, s0, s1, y1 - 0.05, y1, -0.04, 0.04, "alum")
			r.plain()
			for e: float in [1.0, -1.0]:
				r.wquad([f[0], f[1], e], s0, s1, y0, y1, 0.0, "glass")
		"cage", "bars":
			r.tint(1.2, 1.2, 1.2)
			var step := 0.13 if str(h[4]) == "bars" else 0.09
			var n := int((s1 - s0) / step)
			for i in n + 1:
				var s := lerpf(s0, s1, float(i) / n)
				r.pipe(BarMesh.wall_pt(f[0], f[1], 1.0, s, y0, 0.0), BarMesh.wall_pt(f[0], f[1], 1.0, s, y1, 0.0), 0.014 if str(h[4]) == "bars" else 0.005, "iron", 6 if str(h[4]) == "bars" else 4)
			if str(h[4]) == "cage":
				for i in int((y1 - y0) / 0.09):
					r.pipe(BarMesh.wall_pt(f[0], f[1], 1.0, s0, y0 + i * 0.09, 0.0), BarMesh.wall_pt(f[0], f[1], 1.0, s1, y0 + i * 0.09, 0.0), 0.005, "iron", 4)
			for y: float in [y0 + 0.05, (y0 + y1) * 0.5, y1 - 0.05]:
				r.wbox(f, s0, s1, y - 0.03, y + 0.03, -0.012, 0.012, "iron")
	r.plain()
