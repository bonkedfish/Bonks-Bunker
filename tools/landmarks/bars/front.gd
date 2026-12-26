# BarFront - D-218 the street side of a raider bar: brick, shopfront windows with bulkheads, bars and transoms, a door standing open, a sign band between
# ledges, upper windows with sills and lintels, a bracketed cornice, piers, downpipes, the roof; and the closed shops of the same block (annex).
# data "front_look": brick, trim, frame, panel ([material, tint]), cornice ("brackets" | "dentils" | "steps" | "false_front"), awning (tint or none),
# lintel ("stone" | "arch" | "steel"), bars (upright bars over the shop windows). Depends on: BarMesh, bar_building.gd (sizes).
extends RefCounted

const B := preload("res://tools/landmarks/bar_building.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")


static func use(r: BarMesh, m: Array, by := 0.0) -> String:
	r.vary(Color(m[1][0], m[1][1], m[1][2]), by)
	return str(m[0])


static func build(r: BarMesh, d: Dictionary, p: Dictionary) -> void:
	r.zone = "out"
	var hw: float = p.hw
	var hd: float = p.hd
	var L: Dictionary = d.front_look
	var top := B.ROOF + 0.9
	var o := B.T * 0.5
	for w: Dictionary in p.walls:
		if str(w.level) != "":
			continue
		var dir := signf(float(w.at))
		var f := [str(w.axis), float(w.at) + dir * o, dir]
		var a := float(w.from) - (o if str(w.axis) == "x" else -o)
		var b := float(w.to) + (o if str(w.axis) == "x" else -o)
		var is_front: bool = str(w.axis) == "x" and dir < 0
		var mat := use(r, L.brick)
		r.wface(f, a, b, -0.6, top, 0.0, mat, w.holes)
		r.wface([w.axis, float(w.at) - dir * o, -dir], a, b, B.ROOF + 0.3, top, 0.0, mat)
		var tm := use(r, L.trim)
		r.wbox(f, a - 0.05, b + 0.05, top - 0.02, top + 0.09, -B.T - 0.05, 0.06, tm)
		for h: Array in w.holes:
			_opening(r, f, h, L, is_front)
		if not is_front:  # plain sides: a band, a pipe, a few vents
			r.plain()
			r.wbox(f, a, b, B.CEIL + 0.05, B.CEIL + 0.17, 0.0, 0.03, use(r, L.trim))
			r.tint(0.5, 0.42, 0.36)
			var s := lerpf(a, b, 0.86)
			r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], s, 0.1, 0.1), BarMesh.wall_pt(f[0], f[1], f[2], s, top, 0.1), 0.05, "iron", 8)
			for y: float in [1.0, 3.4, 5.8]:
				r.wbox(f, s - 0.07, s + 0.07, y, y + 0.04, 0.0, 0.16, "iron")
			var n3 := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
			r.mark(BarMesh.wall_pt(f[0], f[1], f[2], lerpf(a, b, 0.4), top - 1.0, 0.0), n3, 3.0, 2.0, 1)
			r.mark(BarMesh.wall_pt(f[0], f[1], f[2], lerpf(a, b, 0.7), 1.2, 0.0), n3, 2.2, 2.2, 6)
	_face(r, d, p, L, top)
	_roof(r, p, top)
	r.plain()


static func _opening(r: BarMesh, f: Array, h: Array, L: Dictionary, front: bool) -> void:
	var s0 := float(h[0])
	var s1 := float(h[1])
	var y0 := float(h[2])
	var y1 := float(h[3])
	var kind := str(h[4])
	var t := B.T
	var fm := use(r, L.frame)
	for q: Array in [[s0 - 0.01, s0 + 0.06], [s1 - 0.06, s1 + 0.01]]:
		r.wbox(f, q[0], q[1], y0, y1, -t * 0.5 - 0.02, 0.0, fm)
	r.wbox(f, s0, s1, y1 - 0.06, y1 + 0.01, -t * 0.5 - 0.02, 0.0, fm)
	if kind == "door":
		_door(r, f, h, L, front)
		return
	var tm := use(r, L.trim)
	var up := y0 > 3.0
	# lintel and sill
	if up and str(L.lintel) == "arch":
		var n := 11
		for i in n:
			var a := lerpf(-1.0, 1.0, (i + 0.5) / n)
			var x := (s0 + s1) * 0.5 + a * (s1 - s0) * 0.5 * 1.08
			r.vary(Color(L.trim[1][0], L.trim[1][1], L.trim[1][2]), 0.12)
			var c := BarMesh.wall_pt(f[0], f[1], f[2], x, y1 + 0.24 - 0.13 * a * a, 0.02)
			var yaw := 0.0 if str(f[0]) == "x" else 90.0
			r.bx(c, Vector3((s1 - s0) * 1.08 / n - 0.012, 0.30, 0.09), tm, yaw, 0, -a * 13.0 * float(f[2]) * -1.0)
	elif up:
		r.wbox(f, s0 - 0.14, s1 + 0.14, y1 + 0.0, y1 + 0.22, 0.0, 0.05, tm)
		if str(L.lintel) == "stone":
			r.wbox(f, (s0 + s1) * 0.5 - 0.12, (s0 + s1) * 0.5 + 0.12, y1 - 0.02, y1 + 0.30, 0.0, 0.09, tm)
	r.wbox(f, s0 - 0.12, s1 + 0.12, y0 - 0.10, y0, -t * 0.5, 0.11, tm)
	fm = use(r, L.frame)
	var glass_d := -0.13
	if not up:  # a shop window
		if front:
			var pm := use(r, L.panel)
			r.wbox(f, s0 - 0.05, s1 + 0.05, 0.02, y0 - 0.10, 0.0, 0.05, pm)
			var np := maxi(1, roundi((s1 - s0) / 1.4))
			for i in np:
				var a := lerpf(s0, s1, float(i) / np) + 0.10
				var b := lerpf(s0, s1, float(i + 1) / np) - 0.10
				r.vary(Color(L.panel[1][0], L.panel[1][1], L.panel[1][2]), 0.1)
				r.wbox(f, a, b, 0.16, 0.22, 0.05, 0.075, pm)
				r.wbox(f, a, b, 0.62, 0.68, 0.05, 0.075, pm)
				r.wbox(f, a, a + 0.06, 0.22, 0.62, 0.05, 0.075, pm)
				r.wbox(f, b - 0.06, b, 0.22, 0.62, 0.05, 0.075, pm)
		fm = use(r, L.frame)
		var n := maxi(1, roundi((s1 - s0) / 1.7))
		for i in range(1, n):
			var s := lerpf(s0, s1, float(i) / n)
			r.wbox(f, s - 0.03, s + 0.03, y0, y1, glass_d - 0.04, glass_d + 0.05, fm)
		r.wbox(f, s0, s1, 2.50, 2.57, glass_d - 0.04, glass_d + 0.05, fm)
		r.wbox(f, s0, s1, y0, y0 + 0.08, glass_d - 0.05, glass_d + 0.06, fm)
		var small := n * 3
		for i in range(1, small):
			if i % 3 != 0:
				var s := lerpf(s0, s1, float(i) / small)
				r.wbox(f, s - 0.012, s + 0.012, 2.57, y1, glass_d - 0.02, glass_d + 0.03, fm)
		if bool(L.get("bars", false)) and front:
			var m := roundi((s1 - s0) / 0.17)
			for i in range(1, m):
				var s := lerpf(s0, s1, float(i) / m)
				r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], s, y0, -0.05), BarMesh.wall_pt(f[0], f[1], f[2], s, 2.5, -0.05), 0.010, "iron", 5)
			r.wbox(f, s0, s1, 1.68, 1.72, -0.065, -0.035, "iron")
		r.plain()
		r.wquad(f, s0, s1, y0, y1, glass_d, "glass")
		r.wquad([f[0], f[1], -float(f[2])], s0, s1, y0, y1, -glass_d, "glass")
	elif kind == "dark":
		r.wbox(f, s0, s1, (y0 + y1) * 0.5 - 0.025, (y0 + y1) * 0.5 + 0.025, glass_d - 0.02, glass_d + 0.05, fm)
		for i in [1, 2]:
			var s := lerpf(s0, s1, i / 3.0)
			r.wbox(f, s - 0.015, s + 0.015, y0, y1, glass_d - 0.02, glass_d + 0.03, fm)
		r.plain()
		r.wquad(f, s0, s1, y0, y1, glass_d, "glass_dark")
		var n3 := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
		if int(absf(s0) * 10) % 3 == 0:
			F.boards(r, [f[0], f[1], f[2]], s0 - 0.1, s1 + 0.1, y0, y1, 4)
		r.mark(BarMesh.wall_pt(f[0], f[1], f[2], (s0 + s1) * 0.5, y0 - 0.75, 0.0), n3, s1 - s0 + 0.4, 1.2, 1)
	else:  # shot out: teeth of glass left in the frame
		r.plain()
		for i in 7:
			var s := lerpf(s0 + 0.1, s1 - 0.1, i / 6.0)
			var hh := r.rng.randf_range(0.06, 0.24)
			var low := i % 2 == 0
			r.wquad(f, s - 0.09, s + 0.10, y0 if low else y1 - hh - 0.05, y0 + hh if low else y1 - 0.05, glass_d, "glass")


# Two leaves standing open into the room, a frame, a step plate, a lamp over it.
static func _door(r: BarMesh, f: Array, h: Array, L: Dictionary, front: bool) -> void:
	var s0 := float(h[0])
	var s1 := float(h[1])
	var y0 := float(h[2])
	var y1 := float(h[3])
	var w := (s1 - s0) * 0.5 - 0.05
	var tm := use(r, L.trim)
	r.wbox(f, s0 - 0.20, s0 - 0.01, 0.0, y1 + 0.02, 0.0, 0.07, tm)
	r.wbox(f, s1 + 0.01, s1 + 0.20, 0.0, y1 + 0.02, 0.0, 0.07, tm)
	r.wbox(f, s0 - 0.26, s1 + 0.26, y1 + 0.02, y1 + 0.24, 0.0, 0.11, tm)
	r.wbox(f, s0 - 0.32, s1 + 0.32, y1 + 0.24, y1 + 0.30, 0.0, 0.17, tm)
	r.plain()
	r.wbox(f, s0, s1, y0 - 0.03, y0 + 0.012, -0.30, 0.03, "iron")
	for e: float in [-1.0, 1.0]:
		var hinge := BarMesh.wall_pt(f[0], f[1], f[2], s0 + 0.06 if e < 0 else s1 - 0.06, y0 + 0.02, -B.T - 0.02)
		var inward := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, -1.0)
		var yaw := rad_to_deg(atan2(inward.x, inward.z)) + (6.0 if e < 0 else -11.0) * float(f[2])
		r.push(hinge, yaw)  # z runs along the leaf
		var c: Array = L.get("door", L.frame)
		use(r, c, 0.05)
		var m := str(c[0])
		var hh := y1 - y0 - 0.08
		for q: Array in [[0.0, 0.11, 0.0, hh], [w - 0.11, w, 0.0, hh], [0.11, w - 0.11, 0.0, 0.26], [0.11, w - 0.11, 0.86, 1.0], [0.11, w - 0.11, hh - 0.12, hh]]:
			r.box(Vector3(-0.022, q[2], q[0]), Vector3(0.022, q[3], q[1]), m)
		r.box(Vector3(-0.01, 0.26, 0.11), Vector3(0.01, 0.86, w - 0.11), m)
		r.plain()
		if front:
			r.quad(Vector3(0.0, 1.0, w - 0.11), Vector3(0.0, 1.0, 0.11), Vector3(0.0, hh - 0.12, 0.11), Vector3(0.0, hh - 0.12, w - 0.11), "glass")
			r.quad(Vector3(0.0, 1.0, 0.11), Vector3(0.0, 1.0, w - 0.11), Vector3(0.0, hh - 0.12, w - 0.11), Vector3(0.0, hh - 0.12, 0.11), "glass")
		else:
			use(r, c, 0.05)
			r.box(Vector3(-0.012, 1.0, 0.11), Vector3(0.012, hh - 0.12, w - 0.11), m)
			r.plain()
		for x: float in [-0.05, 0.05]:
			r.pipe(Vector3(x, 0.95, w - 0.07), Vector3(x, 1.35, w - 0.07), 0.011, "brass", 6)
		r.pop()
	var mid := (s0 + s1) * 0.5
	var lp := BarMesh.wall_pt(f[0], f[1], f[2], mid, y1 + 0.42, 0.42)
	r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], mid, y1 + 0.62, 0.0), lp + Vector3.UP * 0.22, 0.014, "iron", 6)
	F.lamp(r, lp, lp.y + 0.24, "bell", Color(1.0, 0.6, 0.28), "iron", 0.05)


# What only the street face has.
static func _face(r: BarMesh, d: Dictionary, p: Dictionary, L: Dictionary, top: float) -> void:
	var hw: float = p.hw
	var f := ["x", -float(p.hd) - B.T * 0.5, -1.0]
	var tm := use(r, L.trim)
	var door: Array = d.front.door
	# piers at the ends and either side of the door
	var piers := [-hw - 0.15, hw + 0.15 - 0.5]
	for s: float in piers:
		tm = use(r, L.trim)
		r.wbox(f, s, s + 0.5, -0.1, 0.55, 0.0, 0.14, tm)
		r.vary(Color(L.brick[1][0], L.brick[1][1], L.brick[1][2]), 0.1)
		r.wface(f, s + 0.04, s + 0.46, 0.55, 3.3, 0.10, str(L.brick[0]))
		r.wbox(f, s + 0.04, s + 0.06, 0.55, 3.3, 0.0, 0.10, tm)
		r.wbox(f, s + 0.44, s + 0.46, 0.55, 3.3, 0.0, 0.10, tm)
	# the sign band between two ledges
	var pm := use(r, L.panel)
	r.wbox(f, -hw + 0.1, hw - 0.1, 3.44, 5.02, 0.0, 0.035, pm)
	tm = use(r, L.trim)
	r.wbox(f, -hw - 0.18, hw + 0.18, 3.30, 3.44, 0.0, 0.17, tm)
	r.wbox(f, -hw - 0.16, hw + 0.16, 3.44, 3.50, 0.0, 0.10, tm)
	r.wbox(f, -hw - 0.16, hw + 0.16, 5.00, 5.10, 0.0, 0.13, tm)
	var n := roundi(hw * 2.0 / 2.2)
	for i in n + 1:
		var s := lerpf(-hw + 0.1, hw - 0.1, float(i) / n)
		if absf(s) > 3.4:
			r.wbox(f, s - 0.06, s + 0.06, 3.50, 5.00, 0.0, 0.06, tm)
	_cornice(r, L, f, hw, top)
	if L.has("awning"):
		for w: Array in d.front.windows:
			awning(r, f, float(w[0]) - 0.1, float(w[1]) + 0.1, 3.22, 1.15, Color(L.awning[0], L.awning[1], L.awning[2]))
	r.plain()
	var n3 := Vector3(0, 0, -1)
	r.mark(Vector3(hw - 1.2, 2.2, f[1]), n3, 1.4, 1.8, 6)
	r.mark(Vector3(-hw + 2.0, 6.6, f[1]), n3, 2.4, 1.6, 1)
	r.mark(Vector3(hw - 2.6, 6.8, f[1]), n3, 2.0, 1.6, 1)
	r.mark(Vector3(float(door[0]) + float(door[1]) + 0.35, 1.6, float(f[1]) - 0.07), n3, 0.8, 0.8, 4)


static func _cornice(r: BarMesh, L: Dictionary, f: Array, hw: float, top: float) -> void:
	var tm := use(r, L.trim)
	match str(L.cornice):
		"brackets":
			r.wbox(f, -hw - 0.2, hw + 0.2, top - 0.30, top - 0.12, 0.0, 0.34, tm)
			r.wbox(f, -hw - 0.24, hw + 0.24, top - 0.12, top + 0.12, 0.0, 0.42, tm)
			r.wbox(f, -hw - 0.1, hw + 0.1, top - 0.86, top - 0.80, 0.0, 0.08, tm)
			var n := roundi(hw * 2.0 / 0.95)
			for i in n + 1:
				var s := lerpf(-hw + 0.1, hw - 0.1, float(i) / n)
				r.wbox(f, s - 0.06, s + 0.06, top - 0.56, top - 0.30, 0.0, 0.26, tm)
				r.wbox(f, s - 0.05, s + 0.05, top - 0.78, top - 0.56, 0.0, 0.13, tm)
		"dentils":
			r.wbox(f, -hw - 0.12, hw + 0.12, top - 0.16, top + 0.10, 0.0, 0.26, tm)
			r.wbox(f, -hw - 0.05, hw + 0.05, top - 0.34, top - 0.16, 0.0, 0.10, tm)
			var n := roundi(hw * 2.0 / 0.32)
			for i in n:
				var s := lerpf(-hw, hw, (i + 0.5) / n)
				r.wbox(f, s - 0.075, s + 0.075, top - 0.30, top - 0.16, 0.10, 0.20, tm)
		"steps":  # corbelled brick courses
			for i in 5:
				var mat := use(r, L.brick, 0.08)
				r.wbox(f, -hw - 0.1, hw + 0.1, top - 0.70 + i * 0.14, top - 0.56 + i * 0.14, 0.0, 0.04 + 0.045 * i, mat)
			r.wbox(f, -hw - 0.2, hw + 0.2, top - 0.0, top + 0.12, 0.0, 0.30, use(r, L.trim))
		"false_front":  # a saloon's raised middle
			var bw := use(r, L.panel)
			var m := roundi(hw * 2.0 / 0.22)
			for i in m:
				var s0 := lerpf(-hw - 0.1, hw + 0.1, float(i) / m)
				var s1 := lerpf(-hw - 0.1, hw + 0.1, float(i + 1) / m)
				var x := absf((s0 + s1) * 0.5) / hw
				var hh := top + (0.95 if x < 0.42 else (0.95 - (x - 0.42) * 4.2 if x < 0.60 else 0.18)) + r.rng.randf_range(-0.02, 0.02)
				r.vary(Color(L.panel[1][0], L.panel[1][1], L.panel[1][2]), 0.13)
				r.wbox(f, s0 + 0.004, s1 - 0.004, top - 0.75, hh, 0.02, 0.055, bw)
			tm = use(r, L.trim)
			r.wbox(f, -hw * 0.44, hw * 0.44, top + 0.90, top + 1.06, 0.0, 0.18, tm)
			r.wbox(f, -hw - 0.2, hw + 0.2, top - 0.86, top - 0.74, 0.0, 0.18, tm)
			for s: float in [-hw * 0.40, 0.0, hw * 0.40]:
				var c := BarMesh.wall_pt(f[0], f[1], f[2], s, top - 0.3, -0.45)
				r.pipe(c + Vector3(0, 1.1, 0.42), c + Vector3(0, 0.0, 1.3), 0.03, "iron", 6)
	r.plain()


# A sagging, stained awning over s0..s1: striped cloth on a pipe frame.
static func awning(r: BarMesh, f: Array, s0: float, s1: float, y: float, depth: float, c: Color) -> void:
	var n := maxi(2, roundi((s1 - s0) / 0.34))
	var drop := depth * 0.55
	var flip := (str(f[0]) == "x") == (float(f[2]) > 0.0)
	for i in n:
		var a := lerpf(s0, s1, float(i) / n)
		var b := lerpf(s0, s1, float(i + 1) / n)
		r.vary(c if i % 2 == 0 else Color(0.74, 0.68, 0.56), 0.08)
		if not flip:
			var q := a
			a = b
			b = q
		var prev := [0.02, y]
		for j in 4:
			var t := (j + 1) / 4.0
			var nx := [0.02 + depth * t, y - drop * t - 0.07 * sin(PI * t)]
			var p := [BarMesh.wall_pt(f[0], f[1], f[2], a, nx[1], nx[0]), BarMesh.wall_pt(f[0], f[1], f[2], b, nx[1], nx[0]), BarMesh.wall_pt(f[0], f[1], f[2], b, prev[1], prev[0]), BarMesh.wall_pt(f[0], f[1], f[2], a, prev[1], prev[0])]
			r.quad(p[0], p[1], p[2], p[3], "cloth")
			r.quad(p[1], p[0], p[3], p[2], "cloth")
			prev = nx
		var hang := r.rng.randf_range(0.14, 0.24)
		var p2 := [BarMesh.wall_pt(f[0], f[1], f[2], a, float(prev[1]) - hang, prev[0]), BarMesh.wall_pt(f[0], f[1], f[2], b, float(prev[1]) - hang, prev[0]), BarMesh.wall_pt(f[0], f[1], f[2], b, prev[1], prev[0]), BarMesh.wall_pt(f[0], f[1], f[2], a, prev[1], prev[0])]
		r.quad(p2[0], p2[1], p2[2], p2[3], "cloth")
		r.quad(p2[1], p2[0], p2[3], p2[2], "cloth")
	r.plain()
	r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], s0, y - drop - 0.02, depth), BarMesh.wall_pt(f[0], f[1], f[2], s1, y - drop - 0.02, depth), 0.016, "iron", 6)
	for s: float in [s0, s1]:
		r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], s, y, 0.0), BarMesh.wall_pt(f[0], f[1], f[2], s, y - drop, depth), 0.014, "iron", 6)
		r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], s, y - drop - 0.1, 0.0), BarMesh.wall_pt(f[0], f[1], f[2], s, y - drop, depth), 0.010, "iron", 5)


static func _roof(r: BarMesh, p: Dictionary, top: float) -> void:
	r.tint(0.34, 0.33, 0.33)
	var y := B.ROOF + 0.3
	r.level([-float(p.hw), -float(p.hd), p.hw, p.hd], y, "concrete")
	r.plain()
	r.soft(Vector3(float(p.hw) * 0.35, y + 0.55, float(p.hd) * 0.3), Vector3(2.0, 1.1, 1.4), 0.04, "tin")
	r.turned(Vector3(float(p.hw) * 0.35, y + 1.1, float(p.hd) * 0.3), [[0.48, 0.0], [0.48, 0.10], [0.42, 0.10], [0.40, 0.02], [0.0, 0.02]], "iron", 18)
	for q: Vector2 in [Vector2(-0.4, 0.5), Vector2(-0.6, -0.2), Vector2(0.1, 0.7)]:
		r.turned(Vector3(float(p.hw) * q.x, y, float(p.hd) * q.y), [[0.12, 0.0], [0.12, 0.6], [0.22, 0.62], [0.22, 0.70], [0.0, 0.82]], "tin", 12)


# The rest of the merged block: closed shops [x0, z0, x1, z1, height, "nz px ..."]; names from the data "annex_names".
static func annex(r: BarMesh, an: Array, L: Dictionary, names: Array) -> void:
	r.zone = "out"
	var lo := Vector3(an[0], -0.6, an[1])
	var hi := Vector3(an[2], float(an[4]), an[3])
	r.k.block(lo, hi, "")
	var tones := [L.brick[1], [0.92, 0.80, 0.64], [0.72, 0.50, 0.40], [0.62, 0.62, 0.60]]
	var pick := r.rng.randi() % 4
	var bc := Color(tones[pick][0], tones[pick][1], tones[pick][2])
	r.col = bc
	for w: Array in [["x", an[1], -1.0, an[0], an[2]], ["x", an[3], 1.0, an[0], an[2]], ["z", an[0], -1.0, an[1], an[3]], ["z", an[2], 1.0, an[1], an[3]]]:
		r.wface([w[0], float(w[1]), w[2]], w[3], w[4], -0.6, hi.y, 0.0, "brick")
	r.tint(0.34, 0.33, 0.33)
	r.level([an[0], an[1], an[2], an[3]], hi.y, "concrete")
	r.plain()
	for face: String in (str(an[5]) if an.size() > 5 else "").split(" ", false):
		var ax := face == "nz" or face == "pz"
		var f := ["x" if ax else "z", float({"nz": an[1], "pz": an[3], "nx": an[0], "px": an[2]}[face]), -1.0 if face.begins_with("n") else 1.0]
		var s0 := float(an[0] if ax else an[1])
		var s1 := float(an[2] if ax else an[3])
		var n := maxi(1, roundi((s1 - s0) / 6.2))
		r.wbox(f, s0 - 0.05, s1 + 0.05, hi.y - 0.10, hi.y + 0.14, 0.0, 0.24, use(r, L.trim))
		for i in roundi((s1 - s0) / 0.6):
			r.wbox(f, s0 + 0.25 + i * 0.6, s0 + 0.43 + i * 0.6, hi.y - 0.28, hi.y - 0.10, 0.0, 0.14, "brick")
		for i in n:
			_shop(r, f, lerpf(s0, s1, float(i) / n), lerpf(s0, s1, float(i + 1) / n), hi.y, bc, names)
	r.plain()


static func _shop(r: BarMesh, f: Array, a: float, b: float, top: float, bc: Color, names: Array) -> void:
	var wood: Color = [Color(0.18, 0.28, 0.25), Color(0.42, 0.14, 0.10), Color(0.22, 0.24, 0.34), Color(0.56, 0.44, 0.26), Color(0.16, 0.15, 0.15), Color(0.66, 0.62, 0.52)][r.rng.randi() % 6]
	var n3 := BarMesh.wall_pt(f[0], 0, f[2], 0, 0, 1.0)
	var yaw := rad_to_deg(atan2(n3.x, n3.z))
	r.col = bc * 0.95
	r.wbox(f, a, a + 0.36, -0.1, top - 0.3, 0.0, 0.10, "brick")
	a += 0.42
	b -= 0.06
	var dw := 1.1
	var left := r.rng.randf() < 0.5
	var d0 := a + 0.15 if left else b - 0.15 - dw
	var g0 := d0 + dw + 0.12 if left else a + 0.1
	var g1 := b - 0.1 if left else d0 - 0.12
	r.vary(wood, 0.1)
	r.wbox(f, a, b, 0.0, 0.66, 0.0, 0.07, "paint")
	r.wbox(f, a, b, 2.66, 2.76, 0.0, 0.15, "paint")
	r.wbox(f, a, b, 2.76, 3.36, 0.0, 0.08, "paint")
	r.wbox(f, a - 0.05, b + 0.05, 3.36, 3.46, 0.0, 0.20, "paint")
	for s: float in [a, d0 - 0.06, d0 + dw, b - 0.08]:
		r.wbox(f, s, s + 0.08, 0.0, 2.66, 0.0, 0.10, "paint")
	var n := maxi(1, roundi((g1 - g0) / 1.5))
	for i in range(1, n):
		r.wbox(f, lerpf(g0, g1, float(i) / n) - 0.025, lerpf(g0, g1, float(i) / n) + 0.025, 0.66, 2.66, 0.0, 0.07, "paint")
	for i in n:
		var pa := lerpf(g0, g1, float(i) / n) + 0.12
		var pb := lerpf(g0, g1, float(i + 1) / n) - 0.12
		r.wbox(f, pa, pb, 0.14, 0.20, 0.07, 0.09, "paint")
		r.wbox(f, pa, pb, 0.50, 0.56, 0.07, 0.09, "paint")
	r.wbox(f, d0, d0 + dw, 0.02, 0.95, 0.0, 0.05, "paint")
	r.wbox(f, d0, d0 + 0.12, 0.95, 2.5, 0.0, 0.05, "paint")
	r.wbox(f, d0 + dw - 0.12, d0 + dw, 0.95, 2.5, 0.0, 0.05, "paint")
	r.plain()
	r.wquad(f, a, b, 0.60, 2.66, 0.012, "glass_dark")
	r.pipe(BarMesh.wall_pt(f[0], f[1], f[2], d0 + dw - 0.10, 0.95, 0.10), BarMesh.wall_pt(f[0], f[1], f[2], d0 + dw - 0.10, 1.25, 0.10), 0.012, "brass", 6)
	if r.rng.randf() < 0.45:
		F.boards(r, [f[0], f[1], f[2]], g0, g1, 0.75, 2.5, 5)
	else:
		var c := lerpf(g0, g1, 0.3)
		r.art(BarMesh.wall_pt(f[0], f[1], f[2], c, 1.5, 0.012), n3, 0.42, r.rng.randi() % 24, r.rng.randf_range(-5, 5))
	if not names.is_empty():
		var nm: Array = names.pop_front()
		r.put_sign("Shop_%d" % r.k.root.get_child_count(), {"text": nm[0], "style": nm[1], "size": nm[2], "color": nm[3], "mount": "painted", "visible_m": 90.0}, BarMesh.wall_pt(f[0], f[1], f[2], (a + b) * 0.5, 3.06, 0.085), yaw)
	if r.rng.randf() < 0.5:
		awning(r, f, g0, g1, 2.72, 0.95, [Color(0.45, 0.12, 0.09), Color(0.14, 0.26, 0.19), Color(0.17, 0.2, 0.33)][r.rng.randi() % 3])
	var m := maxi(1, int((b - a) / 1.9))
	if top > 5.6:
		for i in m:
			var c := lerpf(a, b, (i + 0.5) / m)
			r.tint(0.72, 0.68, 0.60)
			r.wbox(f, c - 0.62, c + 0.62, 4.02, 4.13, 0.0, 0.11, "concrete")
			r.wbox(f, c - 0.62, c + 0.62, 5.52, 5.72, 0.0, 0.06, "concrete")
			r.col = wood
			r.wbox(f, c - 0.50, c - 0.43, 4.13, 5.52, 0.0, 0.05, "paint")
			r.wbox(f, c + 0.43, c + 0.50, 4.13, 5.52, 0.0, 0.05, "paint")
			r.wbox(f, c - 0.5, c + 0.5, 4.78, 4.84, 0.0, 0.05, "paint")
			r.wbox(f, c - 0.015, c + 0.015, 4.13, 5.52, 0.0, 0.03, "paint")
			r.plain()
			r.wquad(f, c - 0.46, c + 0.46, 4.13, 5.52, 0.010, "glass_dark")
			if r.rng.randf() < 0.25:
				F.boards(r, [f[0], f[1], f[2]], c - 0.55, c + 0.55, 4.2, 5.4, 4)
	if r.rng.randf() < 0.5:
		r.mark(BarMesh.wall_pt(f[0], f[1], f[2], lerpf(a, b, 0.5), 3.95, 0.0), n3, 2.4, 1.0, 1)
