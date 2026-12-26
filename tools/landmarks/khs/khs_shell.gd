# KhsShell - D-218 the building as a solid and from outside: every wall line's collision with its doorways, slabs, roofs with parapets, brick with stone bands,
# pilasters and downpipes, outside windows (dirty glass; far away a dark pane stands in for the rooms, which are not drawn then), outside doors and ramps.
# Depends on: KhsPlan, KhsSkin (face), KhsMesh, LandmarkKit.
extends RefCounted

const Plan := preload("res://tools/landmarks/khs/khs_plan.gd")
const Skn := preload("res://tools/landmarks/khs/khs_skin.gd")
const Mesh_ := preload("res://tools/landmarks/khs/khs_mesh.gd")
const T := 0.15
const LV := {"G": [-0.7, 4.32], "U": [4.32, 8.4]}
const BRICK := Color(0.80, 0.62, 0.53)
const STONE := Color(0.74, 0.70, 0.60)

var k: LandmarkKit
var plan: RefCounted
var out := {}          # wing -> mesh of the outside
var panes := {}        # room -> its glass, seen near; a dark pane far away (visibility ranges count from a mesh's middle)
var rng := RandomNumberGenerator.new()


func _init(kit: LandmarkKit, p: RefCounted) -> void:
	k = kit
	plan = p
	rng.seed = 5150


func build() -> void:
	_walls()
	_slabs()
	for id: String in plan.order:
		for s: String in ["n", "s", "w", "e"]:
			_outside(id, s)
	_roofs()


func wing(x: float, z: float) -> CasinoRoomMesh:
	var w := "a1" if x > 60.0 else ("a0" if x > 0.0 and z < -60.0 else ("hub_n" if z < -60.0 else ("hub_s" if z < -10.0 else ("c0" if z < 60.0 else "c1"))))
	if not out.has(w):
		out[w] = Mesh_.new()
	return out[w]


# --- solids -------------------------------------------------------------------------------------

func _walls() -> void:
	for lv: String in ["G", "U", "H"]:
		var lines := {}
		for id: String in plan.order:
			if (lv == "H" and plan.top_of(id) < 8.5) or (lv != "H" and not plan.has(id, lv)):
				continue
			for s: String in ["n", "s", "w", "e"]:
				var l: Array = plan.line(id, s)
				var key := "%s%.2f" % [l[0], l[1]]
				if not lines.has(key):
					lines[key] = [l[0], l[1], []]
				lines[key][2].append([l[2], l[3]])
		for key: String in lines:
			var ax: String = lines[key][0]
			var at: float = lines[key][1]
			var iv: Array = lines[key][2]
			iv.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			var merged: Array = []
			for i: Array in iv:
				if not merged.is_empty() and i[0] <= merged[-1][1] + 0.01:
					merged[-1][1] = maxf(merged[-1][1], i[1])
				else:
					merged.append([i[0], i[1]])
			for i: Array in merged:
				_wall(ax, at, i[0], i[1], lv)


func _wall(ax: String, at: float, a: float, b: float, lv: String) -> void:
	var y0: float = {"G": -2.0, "U": 4.32, "H": 8.4}[lv]
	var y1: float = {"G": 4.32, "U": 8.4, "H": 10.4}[lv]
	var fy: float = {"G": 0.12, "U": 4.32, "H": 8.4}[lv]
	var hs: Array = plan.openings.filter(func(o: Array) -> bool: return o[0] == ax and is_equal_approx(o[1], at) and o[5] == lv and o[2] > a and o[2] < b)
	hs.sort_custom(func(p: Array, q: Array) -> bool: return p[2] < q[2])
	var x := a - T
	for o: Array in hs + [[ax, at, b + T + 0.5, 1.0, 0, lv, ""]]:
		var e: float = minf(float(o[2]) - float(o[3]) * 0.5, b + T)
		if e - x > 0.01:
			_bar(ax, at, x, e, y0, y1)
		if str(o[6]) == "":
			break
		x = float(o[2]) + float(o[3]) * 0.5
		if fy + float(o[4]) < y1 - 0.02:
			_bar(ax, at, e, x, fy + float(o[4]), y1)
		match str(o[6]):
			"counter": _bar(ax, at, e, x, y0, fy + 1.05)
			"rail": _bar(ax, at, e, x, fy - 0.1, fy + 1.1)
			"booth_window": _bar(ax, at, e, x, fy, y1)


func _bar(ax: String, at: float, a: float, b: float, y0: float, y1: float) -> void:
	_core(ax, at, a, b, y0, y1)
	if ax == "x":
		k.block(Vector3(a, y0, at - T), Vector3(b, y1, at + T), "")
	else:
		k.block(Vector3(at - T, y0, a), Vector3(at + T, y1, b), "")


# Room walls cast no shadow (they belong to the rooms); a sheet inside each inner wall does, so that the sun only comes in by windows and doors.
func _core(ax: String, at: float, a: float, b: float, y0: float, y1: float) -> void:
	var lv := "G" if y1 < 4.4 else "U"
	if y0 > 8.0:
		return
	var from := INF
	var n := maxi(1, ceili((b - a) / 1.0))
	for i in n + 1:
		var c := a + (b - a) * (i + 0.5) / n
		var inner: bool = i < n and (plan.covered(c, at - 0.5, lv) != "" and plan.covered(c, at + 0.5, lv) != "" if ax == "x" else plan.covered(at - 0.5, c, lv) != "" and plan.covered(at + 0.5, c, lv) != "")
		if inner and from == INF:
			from = a + (b - a) * float(i) / n
		if not inner and from != INF:
			var e := a + (b - a) * float(i) / n
			var m := wing(from if ax == "x" else at, at if ax == "x" else from)
			m.frame = Transform3D.IDENTITY
			m.col = Color(0.4, 0.4, 0.4)
			var lo := maxf(y0, 0.0)
			var p := [Vector3(from, lo, at), Vector3(e, lo, at), Vector3(e, y1, at), Vector3(from, y1, at)] if ax == "x" else [Vector3(at, lo, from), Vector3(at, lo, e), Vector3(at, y1, e), Vector3(at, y1, from)]
			m.quad(p[0], p[1], p[2], p[3], "conc")
			m.quad(p[1], p[0], p[3], p[2], "conc")
			from = INF


func _slabs() -> void:
	for id: String in plan.order:
		var r: Dictionary = plan.rooms[id]
		var q: Array = r.rect
		if plan.has(id, "G"):
			k.block(Vector3(q[0], -2.0, q[1]), Vector3(q[2], 0.12, q[3]), "")
		var y: float = plan.top_of(id)
		for p: Array in Plan.minus(q, [r.roof_hole] if r.has("roof_hole") else []):
			k.block(Vector3(p[0], y, p[1]), Vector3(p[2], y + (0.42 if y < 4.0 else 0.4), p[3]), "")


# --- the outside ---------------------------------------------------------------------------------

func _pen(m: CasinoRoomMesh, side: String, l: Array) -> void:  # origin at the left end seen from outside, z out of the wall
	match side:
		"n": m.frame = Transform3D(Basis(Vector3.UP, PI), Vector3(l[3], 0, l[1] - T))
		"s": m.frame = Transform3D(Basis.IDENTITY, Vector3(l[2], 0, l[1] + T))
		"w": m.frame = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(l[1] - T, 0, l[2]))
		"e": m.frame = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(l[1] + T, 0, l[3]))


func _u(side: String, l: Array, c: float) -> float:
	return l[3] - c if side in ["n", "e"] else c - l[2]


func _outside(id: String, side: String) -> void:
	var l: Array = plan.line(id, side)
	var wins: Array = plan.windows(id, side)
	var high: bool = plan.top_of(id) > 8.5
	for lv: String in ["G", "U", "H"]:
		if lv != "H" and not plan.has(id, lv):
			continue
		if lv == "H" and not high:
			continue
		for p: Array in ([[l[2], l[3]]] if lv == "H" else plan.outside(id, side, lv)):
			var mid := (float(p[0]) + float(p[1])) * 0.5
			var m := wing(mid if l[0] == "x" else l[1], l[1] if l[0] == "x" else mid)
			_pen(m, side, l)
			var u0 := minf(_u(side, l, p[0]), _u(side, l, p[1])) - (T if is_equal_approx(minf(_u(side, l, p[0]), _u(side, l, p[1])), 0.0) else 0.0)
			var u1 := maxf(_u(side, l, p[0]), _u(side, l, p[1]))
			if is_equal_approx(u1, l[3] - l[2]):
				u1 += T
			var y0: float = 8.4 if lv == "H" else LV[lv][0]
			var y1: float = plan.top_of(id) + 0.4 if lv == "H" else LV[lv][1]
			var hs: Array[Rect2] = []
			for w: Array in wins:
				hs.append(Rect2(_u(side, l, w[0]) - w[1] * 0.5, w[2], w[1], w[3] - w[2]))
			if lv != "H":
				for o: Array in plan.holes(l, lv):
					hs.append(Rect2(_u(side, l, o[2]) - o[3] * 0.5, 0.0 if lv == "G" else 4.32, o[3], o[4] + 0.12))
			m.col = BRICK
			Skn.face(m, u0, u1, y0, y1, hs, "brick")
			if lv == "G":  # plinth and the stone band under the upper windows
				m.col = Color(0.55, 0.53, 0.49)
				Skn.rail(m, u1, -0.7, 1.05, 0.06, hs, "conc")
			if u0 < u1 - 1.0:
				m.col = STONE
				var band: float = 4.02 if lv == "G" else (7.62 if lv == "U" else y1 - 0.7)
				_band(m, u0, u1, band, 0.22, hs)
			if lv == "G" or (lv == "U" and not plan.has(id, "G")):
				_pilasters(m, side, l, p, wins, hs, -0.6 if lv == "G" else 4.32, 7.62 if plan.has(id, "U") or _tall_above(id, side, mid, l) else 4.02)
	for w: Array in wins:
		var m := wing(w[0] if l[0] == "x" else l[1], l[1] if l[0] == "x" else w[0])
		_pen(m, side, l)
		m.frame = m.frame * Transform3D(Basis.IDENTITY, Vector3(_u(side, l, w[0]) - w[1] * 0.5, w[2], 0))
		if not panes.has(id):
			panes[id] = Mesh_.new()
		panes[id].frame = m.frame
		_window(m, panes[id], w[1], w[3] - w[2])


func _tall_above(id: String, side: String, mid: float, l: Array) -> bool:
	var off := -0.5 if side in ["s", "e"] else 0.5
	return plan.covered(mid if l[0] == "x" else l[1] + off, l[1] + off if l[0] == "x" else mid, "U", id) != ""


func _band(m: CasinoRoomMesh, u0: float, u1: float, y: float, h: float, hs: Array[Rect2]) -> void:
	var cut: Array[Rect2] = []
	for r in hs:
		if r.position.y < y + h and r.end.y > y:
			cut.append(r)
	cut.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var x := u0
	for r in cut + ([Rect2(u1, 0, 1, 1)] as Array[Rect2]):
		if r.position.x - x > 0.05:
			m.box(Vector3(x, y, 0), Vector3(minf(r.position.x, u1), y + h, 0.07), "stone")
		x = r.end.x


func _pilasters(m: CasinoRoomMesh, side: String, l: Array, p: Array, wins: Array, hs: Array[Rect2], y0: float, y1: float) -> void:
	var at: Array = []
	var mine := wins.filter(func(w: Array) -> bool: return w[0] > p[0] and w[0] < p[1])
	for i in mine.size() - 1:
		if i % 2 == 1 and mine[i + 1][0] - mine[i][0] < 7.0:
			at.append((float(mine[i][0]) + float(mine[i + 1][0])) * 0.5)
	if mine.is_empty() and float(p[1]) - float(p[0]) > 9.0:
		var n := int((float(p[1]) - float(p[0])) / 6.0)
		for i in range(1, n):
			at.append(lerpf(p[0], p[1], float(i) / n))
	for c: float in at:
		var u := _u(side, l, c)
		if hs.any(func(r: Rect2) -> bool: return r.position.x - 0.3 < u and r.end.x + 0.3 > u):
			continue
		m.col = BRICK * 0.93
		m.box(Vector3(u - 0.28, y0, 0), Vector3(u + 0.28, y1, 0.14), "brick", false)
		m.col = STONE
		m.box(Vector3(u - 0.32, y1 - 0.02, 0), Vector3(u + 0.32, y1 + 0.24, 0.18), "stone")
		if rng.randf() < 0.3:  # downpipe
			m.col = Color(0.28, 0.27, 0.25)
			m.tube(PackedVector3Array([Vector3(u + 0.42, y1 + 0.2, 0.12), Vector3(u + 0.42, y0 + 0.5, 0.12), Vector3(u + 0.42, y0 + 0.35, 0.3)]), 0.05, "metal", 7)
			for y: float in [y0 + 1.4, y1 - 0.8]:
				m.box(Vector3(u + 0.35, y, 0.0), Vector3(u + 0.49, y + 0.05, 0.18), "metal")


func _window(m: CasinoRoomMesh, g: CasinoRoomMesh, w: float, h: float) -> void:
	m.col = STONE
	m.box(Vector3(-0.1, -0.12, 0), Vector3(w + 0.1, 0.0, 0.11), "stone")
	m.box(Vector3(-0.1, h, 0), Vector3(w + 0.1, h + 0.2, 0.04), "stone")
	m.col = Color(0.50, 0.49, 0.45)
	Skn.reveal(m, w, h, 0.0, 0.15, "metal")
	g.quad(Vector3(0, 0, -0.13), Vector3(w, 0, -0.13), Vector3(w, h, -0.13), Vector3(0, h, -0.13), "glass")
	g.quad(Vector3(0, 0, -0.2), Vector3(w, 0, -0.2), Vector3(w, h, -0.2), Vector3(0, h, -0.2), "pane_far")
	m.col = Color(0.40, 0.40, 0.38)
	var n := maxi(1, roundi(w / 1.1))
	for i in n + 1:
		var x := clampf(w * i / n, 0.03, w - 0.03)
		m.box(Vector3(x - 0.03, 0, -0.12), Vector3(x + 0.03, h, -0.07), "metal", false)
	for y: float in ([0.0, h - 0.06] if h < 1.2 else [0.0, h * 0.36, h - 0.06]):
		m.box(Vector3(0, y, -0.12), Vector3(w, y + 0.06, -0.065), "metal")
	var r := rng.randf()
	if h < 2.5 and r < 0.10:  # nailed shut
		m.col = Color(0.72, 0.62, 0.46)
		m.box(Vector3(0.02, 0.02, -0.05), Vector3(w * 0.5, h - 0.02, -0.03), "osb")
		if r < 0.06:
			m.tbox(Vector3(w * 0.75, h * 0.48, -0.03), Vector3(w * 0.5, h * 0.93, 0.02), "osb", 0.0, 0.0, 0.05)


# --- roofs -----------------------------------------------------------------------------------------

func _roofs() -> void:
	var up: Array = []
	for id: String in plan.order:
		if plan.has(id, "U"):
			up.append(plan.rooms[id].rect)
	for id: String in plan.order:
		var r: Dictionary = plan.rooms[id]
		var q: Array = r.rect
		var y: float = plan.top_of(id) + (0.42 if r.level == "G" else 0.4)
		var cut: Array = up if r.level == "G" else ([r.roof_hole] if r.has("roof_hole") else [])
		for p: Array in Plan.minus(q, cut):
			var m := wing((p[0] + p[2]) * 0.5, (p[1] + p[3]) * 0.5)
			m.frame = Transform3D.IDENTITY
			m.col = Color(0.36, 0.35, 0.33)
			m.flat(p[0] - T, p[1] - T, p[2] + T, p[3] + T, y + 0.02, "roof")
			if r.kind != "hall" and p[2] - p[0] > 8.0 and p[3] - p[1] > 8.0 and not r.has("dome"):
				_roof_things(m, p, y)
		if r.level == "U":  # the sun must not shine through its floor (rooms cast no shadows, this does)
			var u := wing((q[0] + q[2]) * 0.5, (q[1] + q[3]) * 0.5)
			u.frame = Transform3D.IDENTITY
			u.flat(q[0], q[1], q[2], q[3], 4.30, "conc")
		for s: String in ["n", "s", "w", "e"]:
			var l: Array = plan.line(id, s)
			for p: Array in ([[l[2], l[3]]] if y > 9.0 else plan.outside(id, s, "G" if r.level == "G" else "U")):
				var mid := (float(p[0]) + float(p[1])) * 0.5
				if r.level == "G" and _tall_above(id, s, mid, l):
					continue
				var m := wing(mid if l[0] == "x" else l[1], l[1] if l[0] == "x" else mid)
				_pen(m, s, l)
				var a := minf(_u(s, l, p[0]), _u(s, l, p[1]))
				var b := maxf(_u(s, l, p[0]), _u(s, l, p[1]))
				m.col = BRICK * 0.95
				m.box(Vector3(a, y, -0.3), Vector3(b, y + 0.55, 0.0), "brick", false)
				m.col = STONE
				m.box(Vector3(a - (0.2 if a < 0.01 else 0.0), y + 0.55, -0.38), Vector3(b + (0.2 if b > l[3] - l[2] - 0.01 else 0.0), y + 0.67, 0.08), "stone")


func _roof_things(m: CasinoRoomMesh, p: Array, y: float) -> void:
	var x := rng.randf_range(p[0] + 2.5, p[2] - 2.5)
	var z := rng.randf_range(p[1] + 2.5, p[3] - 2.5)
	m.frame = Transform3D(Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)), Vector3(x, y + 0.02, z))
	m.col = Color(0.55, 0.55, 0.52)
	m.box(Vector3(-1.1, 0.12, -0.8), Vector3(1.1, 1.25, 0.8), "metal")
	m.col = Color(0.20, 0.20, 0.20)
	for i in 5:
		m.box(Vector3(-0.95 + i * 0.4, 0.3, 0.8), Vector3(-0.65 + i * 0.4, 1.1, 0.82), "metal", false)
	m.box(Vector3(-1.2, 0, -0.9), Vector3(-0.9, 0.12, 0.9), "wood")
	m.box(Vector3(0.9, 0, -0.9), Vector3(1.2, 0.12, 0.9), "wood")
	m.col = Color(0.42, 0.42, 0.40)
	m.cyl(Vector3(0, 1.25, 0), 0.5, 0.18, "metal", 14)
	m.tube(PackedVector3Array([Vector3(1.1, 0.5, 0), Vector3(1.9, 0.5, 0), Vector3(1.9, 0, 0)]), 0.16, "metal", 8)
	for i in 2:
		m.cyl(Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)) if p[2] - p[0] > 14.0 else Vector3(1.8 - i * 3.6, 0, 1.4), 0.11, 0.6, "metal", 8)


# A walkable ramp to an outside door: from the ground outside up to the sill, w wide.
func door_ramp(x: float, z: float, out_dir: Vector3, w: float) -> void:
	var b := Vector3(x, 0.12, z) + out_dir * T
	var a := b + out_dir * 3.0 + Vector3.DOWN * 0.72
	k.ramp(a, b, w, 0.4, "")
	var m := wing(x, z)
	var f := (b - a).normalized()
	var side := Vector3(f.z, 0, -f.x).normalized()
	var up := f.cross(side)
	m.frame = Transform3D(Basis(side, up, f), (a + b) * 0.5)
	var L := a.distance_to(b)
	m.col = Color(0.66, 0.63, 0.57)
	m.box(Vector3(-w * 0.5, -0.4, -L * 0.5), Vector3(w * 0.5, 0.0, L * 0.5), "conc")


func finish(root: Node3D, mats: Dictionary) -> int:
	var n := 0
	var holder := Node3D.new()
	holder.name = "Outside"
	root.add_child(holder)
	for w: String in out:
		var node := Node3D.new()
		node.name = "Out_" + w
		holder.add_child(node)
		n += (out[w] as CasinoRoomMesh).tris
		(out[w] as CasinoRoomMesh).finish(node, mats, {"*": {"visible_m": 700.0, "shadows": true}, "metal": {"visible_m": 220.0}})
	for id: String in panes:
		var node := Node3D.new()
		node.name = "Panes_" + id
		holder.add_child(node)
		n += (panes[id] as CasinoRoomMesh).tris
		(panes[id] as CasinoRoomMesh).finish(node, mats, {"glass": {"visible_m": 58.0}, "pane_far": {"visible_m": 700.0, "from_m": 54.0}})
	return n
