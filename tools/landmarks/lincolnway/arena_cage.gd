# ArenaCage - D-227 the futsal arena itself as twenty years of games left it: old turf laid in strips, patched, bald in the goal mouths; lines somebody paints over now
# and then; kick boards of whatever was flat, tagged and shot at; a cage of wire, rope and snow fence with the dents of every missed shot; goals that have been welded.
# Only looks (arena_solids.gd has what you bump into); every inner face of a board lies in the plane the ball bounces off.
# Depends on: PlaceMesh, park_pen.gd, data/sports/futsal.json, data/landmarks/futsal_court.json ("ads", "tags", "worn").
extends RefCounted

const P := preload("res://tools/landmarks/lincolnway/park_pen.gd")
const Solids := preload("res://tools/landmarks/lincolnway/arena_solids.gd")
const LINE_W := 0.135


static func build(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	_deck(r, c, d)
	_turf(r, c, d)
	_lines(r, c, d)
	_wear(r, c, d)
	for side in 4:
		_boards(r, c, d, side)
		_net(r, c, d, side)
	_roof(r, c, d)
	_goals(r, c, d)
	_gates(r, c, d)


# A side's own frame: x along it (0 = its middle), +z out of the pitch. sides 0 w (blue gate), 1 e (red gate), 2 n, 3 s.
static func enter(r: PlaceMesh, c: Dictionary, side: int, y := 0.0) -> void:
	var hw := float(c.width) * 0.5
	var hl := float(c.length) * 0.5
	var at: Vector3 = [Vector3(-hw, y, 0), Vector3(hw, y, 0), Vector3(0, y, -hl), Vector3(0, y, hl)][side]
	r.push(at, [-90.0, 90.0, 180.0, 0.0][side])


static func half(c: Dictionary, side: int) -> float:
	return float(c.length if side < 2 else c.width) * 0.5


# The gap in a side: [middle, half width].
static func gap(c: Dictionary, side: int) -> Array:
	if side == 0:
		return [float(c.gate_z[0]), float(c.gate_w) * 0.5]
	if side == 1:
		return [-float(c.gate_z[1]), float(c.gate_w) * 0.5]
	return [0.0, float(c.goal_w) * 0.5 + 0.1]


static func _deck(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:  # concrete slabs of a bus garage floor
	var x := float(c.width) * 0.5 + float(d.apron_m)
	var z := float(c.length) * 0.5 + float(c.goal_d) + float(d.apron_m)
	var y := float(d.turf_y) - 0.03
	var ix := float(c.width) * 0.5 - 0.1
	var iz := float(c.length) * 0.5 - 0.1
	for q: Array in [[-x, -z, x, -iz], [-x, iz, x, z], [-x, -iz, -ix, iz], [ix, -iz, x, iz]]:
		var nx := maxi(1, roundi((float(q[2]) - float(q[0])) / 2.4))
		var nz := maxi(1, roundi((float(q[3]) - float(q[1])) / 2.4))
		for i in nx:
			for j in nz:
				r.vary(Color(0.50, 0.485, 0.44), 0.11)
				var a := Vector3(lerpf(q[0], q[2], float(i) / nx) + 0.012, -0.3, lerpf(q[1], q[3], float(j) / nz) + 0.012)
				var b := Vector3(lerpf(q[0], q[2], float(i + 1) / nx) - 0.012, y - r.rng.randf_range(0.0, 0.014), lerpf(q[1], q[3], float(j + 1) / nz) - 0.012)
				r.box(a, b, "concrete", false)
				if r.rng.randf() < 0.3:
					r.mark(Vector3((a.x + b.x) * 0.5, y + 0.002, (a.z + b.z) * 0.5), Vector3.UP, 1.6, 1.6, [6, 14, 6, 13][r.rng.randi_range(0, 3)], r.rng.randf() * 360)
	r.plain()


static func _turf(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	var W := float(c.width)
	var L := float(c.length)
	var ty := float(d.turf_y)
	var n1 := FastNoiseLite.new()
	n1.seed = 7
	n1.frequency = 0.16
	n1.fractal_octaves = 3
	var step := 0.5
	var nx := roundi(W / step)
	var nz := roundi(L / step)
	var pal: Dictionary = d.worn
	var c3 := func(a: Array) -> Color: return Color(a[0], a[1], a[2])
	var tint := func(x: float, z: float) -> Color:
		var strip := floori((z + L * 0.5) / 4.0)
		var g: Color = c3.call(pal.turf if strip % 2 == 0 else pal.turf_b)
		g = g.lerp(c3.call(pal.faded), clampf(0.36 + n1.get_noise_2d(x, z) * 1.25 + 0.25 * (1.0 - absf(x) / (W * 0.5)), 0.0, 0.85))
		var bald := 0.0  # goal mouths, the spot, the gates, a trodden lane down the middle
		for e: float in [-1.0, 1.0]:
			bald = maxf(bald, 1.0 - Vector2(x / 2.9, (z - e * (L * 0.5 - 0.7)) / 1.9).length())
		bald = maxf(bald, 0.8 - Vector2(x, z).length() / 1.7)
		bald = maxf(bald, 0.75 - Vector2(x + W * 0.5, z - float(c.gate_z[0])).length() / 2.0)
		bald = maxf(bald, 0.75 - Vector2(x - W * 0.5, z - float(c.gate_z[1])).length() / 2.0)
		g = g.lerp(c3.call(pal.bald), clampf(bald * 1.5 + n1.get_noise_2d(x * 3.0, z * 3.0 + 40.0) * 0.5 * float(bald > 0.02), 0.0, 0.92))
		var blot := n1.get_noise_2d(x * 1.7 + 90.0, z * 1.7)  # old damp, algae
		g = g.lerp(Color(0.12, 0.15, 0.075), clampf((blot - 0.16) * 2.2, 0.0, 0.55))
		var edge := minf(W * 0.5 - absf(x), L * 0.5 - absf(z))  # damp and dirty along the boards
		return g.lerp(Color(0.13, 0.13, 0.075), clampf(0.55 - edge * 0.7, 0.0, 0.5))
	var s := r.st("turf")
	for i in nx:
		for j in nz:
			var x0 := -W * 0.5 + i * step
			var z0 := -L * 0.5 + j * step
			for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := Vector3(x0 + e.x * step, ty, z0 + e.y * step)
				r.col = tint.call(p.x, p.z)
				r.col.a = 1.0
				r.vert(s, p, Vector3.UP, Vector2(p.x, p.z))
			r.tris += 2
	r.plain()
	for z: float in [-1.0, 1.0]:  # inside the goals
		var a := z * L * 0.5
		var b := z * (L * 0.5 + float(c.goal_d))
		r.c3(pal.faded)
		r.level([-float(c.goal_w) * 0.5, minf(a, b), float(c.goal_w) * 0.5, maxf(a, b)], ty, "turf")
	# pieces of another pitch let in where it was worst
	for q: Array in pal.patches:  # [x, z, w, l, yaw, colour]
		r.push(Vector3(q[0], ty + 0.003, q[1]), float(q[4]))
		var w := float(q[2]) * 0.5
		var l := float(q[3]) * 0.5
		_patch(r, w, l, c3.call(q[5]), c3.call(pal.faded), n1, float(q[0]) * 3.1 + float(q[1]))
		for e: Array in [[Vector3(-w, 0.002, -l + 0.2), Vector3(-w, 0.002, l * 0.5)], [Vector3(w * 0.9, 0.002, l), Vector3(-w * 0.3, 0.002, l)]]:  # where it still lies flush: a seam
			P.strip(r, e[0], e[1], 0.05, r.rng.randi_range(0, 1), "seam_")
		P.sheet(r, "bald", Vector3(w * 0.8, 0.005, -l * 0.7), Vector3.UP, minf(w, l) * 1.5, r.rng.randf() * 360)
		if r.rng.randf() < 0.5:
			P.sheet(r, "mud", Vector3(-w * 0.7, 0.005, l * 0.8), Vector3.UP, minf(w, l) * 1.2, r.rng.randf() * 360)
		if float(q[2]) < 1.6:  # taped down
			for e: float in [-1.0, 1.0]:
				r.tint(0.36, 0.35, 0.31)
				r.bx(Vector3(e * w, 0.004, r.rng.randf_range(-0.3, 0.3)), Vector3(0.24, 0.002, 0.09), "cloth", r.rng.randf_range(-20, 20))
		r.pop()
	for i in range(1, roundi(L / 4.0)):  # the seams of the rolls
		var z := -L * 0.5 + i * 4.0
		P.strip(r, Vector3(-W * 0.5, ty + 0.002, z), Vector3(W * 0.5, ty + 0.002, z), 0.045, i % 2, "seam_")


# A piece of other turf, 2w x 2l: its edge torn and frayed, bleached from the edge inwards, blotchy.
static func _patch(r: PlaceMesh, w: float, l: float, c: Color, faded: Color, nz: FastNoiseLite, sd: float) -> void:
	var nx := maxi(6, roundi(w * 2.0 / 0.16))
	var ny := maxi(6, roundi(l * 2.0 / 0.16))
	var pt := []
	var cl := []
	for i in nx + 1:
		for j in ny + 1:
			var u := float(i) / nx * 2.0 - 1.0
			var v := float(j) / ny * 2.0 - 1.0
			var p := Vector2(u * w, v * l)
			var tear := 0.5 + 0.5 * nz.get_noise_2d(p.x * 9.0 + sd, p.y * 9.0) + 0.6 * maxf(0.0, nz.get_noise_2d(p.x * 3.0, p.y * 3.0 + sd))
			var rim := maxf(smoothstep(0.80, 1.0, absf(u)), smoothstep(0.80, 1.0, absf(v)))
			p -= Vector2(signf(u) * smoothstep(0.7, 1.0, absf(u)), signf(v) * smoothstep(0.7, 1.0, absf(v))) * 0.26 * tear
			var round_off := maxf(0.0, absf(u) + absf(v) - 1.72) * 0.9  # no square corners
			p -= Vector2(signf(u) * w, signf(v) * l).normalized() * round_off * minf(w, l)
			pt.append(Vector3(p.x, 0, p.y))
			var worn := clampf(0.42 + 0.75 * nz.get_noise_2d(u * w * 2.0 + sd, v * l * 2.0) + 0.45 * rim, 0.15, 0.95)
			var k := c.lerp(faded, worn)
			k.a = 1.0
			cl.append(k)
	var s := r.st("turf")
	for i in nx:
		for j in ny:
			var a: int = i * (ny + 1) + j
			for q: int in [a, a + ny + 1, a + ny + 2, a, a + ny + 2, a + 1]:
				r.col = cl[q]
				r.vert(s, pt[q], Vector3.UP, Vector2(pt[q].z, pt[q].x))
			r.tris += 2
	r.plain()


static func _lines(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	var hw := float(c.width) * 0.5 - 0.25
	var hl := float(c.length) * 0.5 - 0.25
	var y := float(d.turf_y) + 0.007
	P.strip(r, Vector3(-hw, y, 0), Vector3(hw, y, 0), LINE_W)
	for e: float in [-1.0, 1.0]:
		P.strip(r, Vector3(-hw, y, e * hl), Vector3(hw, y, e * hl), LINE_W)
		P.strip(r, Vector3(e * hw, y, -hl), Vector3(e * hw, y, hl), LINE_W)
		P.arc(r, Vector3(0, y, e * (hl + 0.25)), 6.0, 0.0 if e < 0.0 else PI, PI if e < 0.0 else TAU, LINE_W)
	P.arc(r, Vector3(0, y, 0), 3.0, 0.0, TAU, LINE_W)
	P.sheet(r, "line_0", Vector3(0, y, 0), Vector3.UP, 0.34, 0.0, 0.30, [0.4, 0.5])


static func _wear(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	var hw := float(c.width) * 0.5
	var hl := float(c.length) * 0.5
	var y := float(d.turf_y) + 0.009
	for e: float in [-1.0, 1.0]:  # goal mouths
		for q: Array in [["bald", 0.0, 1.0, 4.6, 3.0], ["bald", -1.2, 2.2, 2.6, 2.2], ["mud", 0.6, 0.85, 3.4, 1.9], ["bald", 1.7, 2.7, 2.2, 1.8], ["bald", 0.3, 1.2, 3.0, 2.0]]:
			P.sheet(r, q[0], Vector3(float(q[1]) * e, y + r.rng.randf() * 0.003, e * (hl - float(q[2]))), Vector3.UP, q[3], 90.0 * r.rng.randi_range(0, 3), q[4])
	for q: Array in d.worn.spots:  # [what, x, z, size]
		P.sheet(r, q[0], Vector3(q[1], y + r.rng.randf() * 0.003, q[2]), Vector3.UP, float(q[3]), r.rng.randf() * 360)
	for i in 4:  # leaves and mud where the wind leaves them
		var s := Vector2(1 if i & 1 else -1, 1 if i & 2 else -1)
		var m := 1.9 + 0.5 * (i % 3)
		P.sheet(r, "mud", Vector3(s.x * (hw - m * 0.45), y, s.y * (hl - m * 0.42)), Vector3.UP, m, i * 90.0)
		P.sheet(r, "leaves", Vector3(s.x * (hw - m * 0.42), y + 0.005, s.y * (hl - m * 0.40)), Vector3.UP, m * 0.95, i * 77.0)
		P.weeds(r, Vector3(s.x * (hw - 0.22), y, s.y * (hl - 0.30)), Vector2(0.20, 0.28), 9, Vector2(0.10, 0.30))


static func _boards(r: PlaceMesh, c: Dictionary, d: Dictionary, side: int) -> void:
	enter(r, c, side)
	var H := half(c, side)
	var g := gap(c, side)
	var bh := float(c.board_h)
	var ty := float(d.turf_y)
	for run: Array in [[-H, float(g[0]) - float(g[1])], [float(g[0]) + float(g[1]), H]]:
		var a := float(run[0])
		var b := float(run[1])
		var n := maxi(1, roundi((b - a) / 1.95))
		for i in n:
			var x0 := lerpf(a, b, float(i) / n)
			var x1 := lerpf(a, b, float(i + 1) / n)
			var t := r.rng.randf()
			var lo := Vector3(x0 + 0.006, ty - 0.02, 0.0)
			var hi := Vector3(x1 - 0.006, bh - r.rng.randf_range(0.02, 0.05), 0.04)
			if t < 0.70:  # the old white boards, gone yellow
				r.vary(Color(0.66, 0.635, 0.56), 0.10)
				r.box(lo, hi, "paint")
			elif t < 0.82:
				r.vary(Color(0.66, 0.55, 0.40), 0.10)
				r.box(lo, hi, "wood")
			elif t < 0.90:  # planks
				for q in 4:
					var y0 := lerpf(lo.y, hi.y, q / 4.0)
					r.vary(Color(0.60, 0.50, 0.38), 0.16)
					r.box(Vector3(lo.x, y0 + 0.004, 0.0), Vector3(hi.x, lerpf(lo.y, hi.y, (q + 1) / 4.0) - 0.004, 0.035), "plank")
			else:  # a street sign, a garage door, whatever was flat
				r.vary([Color(0.25, 0.36, 0.40), Color(0.45, 0.18, 0.13), Color(0.60, 0.50, 0.20)][r.rng.randi_range(0, 2)], 0.08)
				r.box(lo, hi, "paint")
			var mid := (x0 + x1) * 0.5
			P.sheet(r, "mud", Vector3(mid, ty + 0.17, -0.003), Vector3(0, 0, -1), x1 - x0, 0.0, 0.42)
			if r.rng.randf() < 0.40:
				r.mark(Vector3(mid + r.rng.randf_range(-0.4, 0.4), 0.62, -0.004), Vector3(0, 0, -1), 0.8, 0.7, 6, r.rng.randf() * 360)
			if r.rng.randf() < 0.32:  # balls, boots
				r.mark(Vector3(mid + r.rng.randf_range(-0.5, 0.5), 0.55, -0.005), Vector3(0, 0, -1), 0.9, 0.55, 3, r.rng.randf_range(-20, 20))
			if r.rng.randf() < 0.16:
				r.mark(Vector3(mid, 0.62, -0.006), Vector3(0, 0, -1), 0.62, 0.62, 4, r.rng.randf() * 360)
			r.vary(P.RUST, 0.12)  # studs behind
			r.box(Vector3(x0 - 0.03, 0.0, 0.045), Vector3(x0 + 0.03, bh - 0.02, 0.105), "rust")
			if i % 2 == 0:
				P.beam(r, Vector3(x0, 0.72, 0.09), Vector3(x0, 0.16, 0.55), 0.05, 0.05, P.RUST, "rust")
			# the rail on top: pipe, now and then with a sleeve of old foam or cloth
			r.vary(Color(0.44, 0.34, 0.27) if r.rng.randf() < 0.6 else Color(0.50, 0.49, 0.46), 0.10)
			r.pipe(Vector3(x0, bh, 0.035), Vector3(x1, bh, 0.035), 0.034, "rust" if r.rng.randf() < 0.55 else "paint", 8)
			if r.rng.randf() < 0.30:
				r.vary([Color(0.52, 0.42, 0.16), Color(0.32, 0.12, 0.10), Color(0.16, 0.24, 0.28)][r.rng.randi_range(0, 2)], 0.1)
				r.pipe(Vector3(x0 + 0.2, bh, 0.035), Vector3(x1 - r.rng.randf_range(0.2, 0.7), bh, 0.035), 0.056, "cloth", 9, true)
		r.tint(0.23, 0.22, 0.20)  # kick strip of conveyor belt
		r.box(Vector3(a, ty - 0.01, -0.004), Vector3(b, ty + 0.10, 0.02), "rubber")
		P.weeds(r, Vector3((a + b) * 0.5, ty - 0.03, 0.28), Vector2((b - a) * 0.5, 0.16), int((b - a) * 1.8), Vector2(0.14, 0.50))
	r.plain()
	for q: Array in d.ads:  # [print, side, along (m from the middle, seen from the pitch: right is +)]
		if int(q[1]) == side:
			P.sheet(r, q[0], Vector3(float(q[2]), 0.60, -0.007), Vector3(0, 0, -1), 2.7, r.rng.randf_range(-0.8, 0.8))
	for q: Array in d.tags:  # [print, side, along, y, w, roll, outside]
		if int(q[1]) == side:
			var out := q.size() > 6 and bool(q[6])
			P.sheet(r, q[0], Vector3(float(q[2]), float(q[3]), 0.112 if out else -0.009), Vector3(0, 0, 1.0 if out else -1.0), q[4], q[5])
	r.pop()


static func _net(r: PlaceMesh, c: Dictionary, d: Dictionary, side: int) -> void:
	enter(r, c, side)
	var H := half(c, side)
	var g := gap(c, side)
	var g0 := float(g[0]) - float(g[1])
	var g1 := float(g[0]) + float(g[1])
	var nh := float(c.net_h)
	var bh := float(c.board_h) + 0.04
	var over := 2.31 if side < 2 else float(c.goal_h) + float(d.turf_y) + 0.05
	var n := ceili(H * 2.0 / float(d.post_every_m))
	var kinds := [[Color(0.86, 0.84, 0.80), true], [Color(0.72, 0.52, 0.38), true], [Color(0.86, 0.84, 0.80), true], [Color(0.52, 0.66, 0.60), false], [Color(0.66, 0.50, 0.40), true], [Color(0.80, 0.80, 0.78), false]]
	for i in n:
		var x0 := lerpf(-H, H, float(i) / n)
		var x1 := lerpf(-H, H, float(i + 1) / n)
		var kind: Array = kinds[(i * 5 + side * 3) % kinds.size()]
		if i == (4 + side) % n and side < 2:
			kind = [Color(1.18, 0.56, 0.20), false]  # snow fence
		var dents := []
		for q in r.rng.randi_range(1, 3):
			dents.append([r.rng.randf_range(x0 + 0.4, x1 - 0.4), r.rng.randf_range(1.6, 4.4), r.rng.randf_range(0.05, 0.16), r.rng.randf_range(0.35, 0.8)])
		var parts := [[x0, x1, bh, nh]]
		if x1 > g0 and x0 < g1:  # beside and above the gate or the goal mouth
			parts = []
			if x0 < g0:
				parts.append([x0, g0, bh, nh])
			if x1 > g1:
				parts.append([g1, x1, bh, nh])
			parts.append([maxf(x0, g0), minf(x1, g1), over, nh])
		for q: Array in parts:
			P.netting(r, q[0], q[1], q[2], q[3], 0.10, kind[0], kind[1], dents, r.rng.randf_range(0.03, 0.16))
		if r.rng.randf() < 0.45:  # a hole wired over with a piece of something else
			var w := r.rng.randf_range(0.5, 1.0)
			var px := r.rng.randf_range(x0 + 0.3, x1 - 0.3 - w)
			var py := r.rng.randf_range(1.9, 3.6)
			if px > g1 or px + w < g0:
				P.netting(r, px, px + w, py, py + w * 0.9, 0.125, [Color(1.15, 0.62, 0.30), Color(0.55, 0.60, 0.75), Color(0.75, 0.72, 0.66)][i % 3], i % 2 == 0)
	# posts: pipe, two of them replaced by timber; top rail, a middle wire, stays
	for p: Vector2 in Solids.posts(c, d):
		var on := [p.x < -float(c.width) * 0.5, p.x > float(c.width) * 0.5, p.y < -float(c.length) * 0.5, p.y > float(c.length) * 0.5]
		if not on[side]:
			continue
		var x := p.y if side == 0 else (-p.y if side == 1 else (-p.x if side == 2 else p.x))
		if side < 2 and absf(x) < 2.8:  # in front of the score board: cut off under it (its frame carries the rail), so that no post crosses the letters
			r.vary(P.RUST, 0.10)
			r.turned(Vector3(x, 0, 0.12), [[0.062, 0.0], [0.05, 0.10], [0.045, 0.12], [0.045, 2.66], [0.0, 2.68]], "rust", 8)
			continue
		if r.rng.randf() < 0.14:
			r.vary(P.TIMBER, 0.12)
			r.soft(Vector3(x, nh * 0.5 + 0.1, 0.15), Vector3(0.10, nh + 0.2, 0.10), 0.012, "plank", r.rng.randf_range(-6, 6))
		else:
			var rusty := r.rng.randf() < 0.5
			r.vary(P.RUST if rusty else Color(0.50, 0.49, 0.46), 0.10)
			r.turned(Vector3(x, 0, 0.12), [[0.062, 0.0], [0.05, 0.10], [0.045, 0.12], [0.045, nh], [0.05, nh + 0.01], [0.0, nh + 0.04]], "rust" if rusty else "paint", 8)
	var pts := PackedVector3Array()
	for i in n * 2 + 1:
		pts.append(Vector3(lerpf(-H - 0.12, H + 0.12, i / (n * 2.0)), nh - 0.03 - 0.05 * absf(sin(i * 1.7 + side)), 0.12))
	r.vary(P.RUST, 0.1)
	r.tube(pts, 0.03, "rust", 6)
	for q: Array in [[-H - 0.12, g0 if over > 2.62 else H + 0.12], [g1, H + 0.12]]:  # a rail half way up, bent here and there
		if over <= 2.62 and float(q[0]) > -H:
			continue
		var rail := PackedVector3Array()
		var m := maxi(2, roundi((float(q[1]) - float(q[0])) / 1.5))
		for i in m + 1:
			rail.append(Vector3(lerpf(q[0], q[1], float(i) / m), 2.62 - 0.045 * absf(sin(i * 2.3 + side)), 0.115))
		r.vary(P.RUST, 0.1)
		r.tube(rail, 0.021, "rust", 6)
	r.plain()
	r.pop()


static func _roof(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	var hw := float(c.width) * 0.5 + 0.1
	var hl := float(c.length) * 0.5 + 0.1
	var y := float(c.roof_h)
	var nh := float(c.net_h)
	var every := float(c.length) / ceilf(float(c.length) / float(d.post_every_m)) * 2.0
	var n := roundi(hl * 2.0 / every)
	P.roof(r, [-hw, -hl, hw, hl], y, hl * 2.0 / n, 0.16, Color(0.60, 0.62, 0.58))
	for i in n + 1:
		var z := lerpf(-hl, hl, float(i) / n)
		r.tint(0.32, 0.26, 0.21)
		r.tube(r.swag(Vector3(-hw, y, z), Vector3(hw, y, z), 0.06, 8), 0.014, "iron", 4)
		for e: float in [-1.0, 1.0]:
			r.vary(P.RUST, 0.1)
			r.pipe(Vector3(e * (hw + 0.02), nh - 0.05, z), Vector3(e * (hw + 0.02), y + 0.05, z), 0.022, "rust", 6)
	r.plain()


static func _goals(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	var gw := float(c.goal_w) * 0.5
	var gh := float(c.goal_h)
	var gd := float(c.goal_d)
	var ty := float(d.turf_y)
	for side: int in [2, 3]:
		enter(r, c, side, ty)
		var white := Color(0.80, 0.785, 0.73)
		for e: float in [-1.0, 1.0]:
			r.vary(white, 0.04)
			r.turned(Vector3(e * gw, 0, 0), [[0.055, 0.0], [0.055, gh * 0.36], [0.055, gh * 0.7], [0.055, gh + 0.05]], "paint", 12)
			r.tint(0.50, 0.30, 0.18)  # the foot has rusted, somebody welded a sleeve round it
			r.turned(Vector3(e * gw, 0, 0), [[0.064, -0.01], [0.064, 0.13], [0.056, 0.15]], "rust", 12)
			r.vary(white * 0.9, 0.05)
			r.pipe(Vector3(e * gw, 0, gd), Vector3(e * gw, gh * 0.85, gd), 0.03, "paint", 8)
			r.pipe(Vector3(e * gw, gh, 0), Vector3(e * gw, gh * 0.85, gd), 0.026, "paint", 8)
			r.pipe(Vector3(e * gw, 0.03, 0), Vector3(e * gw, 0.03, gd), 0.026, "rust", 8)
		r.vary(white, 0.03)
		r.pipe(Vector3(-gw - 0.05, gh, 0), Vector3(gw + 0.05, gh, 0), 0.055, "paint", 12, true)
		for x: float in [-0.75, 0.42, 1.18]:  # tape
			r.vary(Color(0.16, 0.17, 0.18) if x < 0.0 else Color(0.62, 0.20, 0.13), 0.1)
			r.pipe(Vector3(x, gh, 0), Vector3(x + r.rng.randf_range(0.1, 0.22), gh, 0), 0.0575, "cloth", 12)
		r.vary(white * 0.9, 0.05)
		r.pipe(Vector3(-gw, gh * 0.85, gd), Vector3(gw, gh * 0.85, gd), 0.03, "paint", 8)
		r.pop()
		enter(r, c, side)  # behind it: railway sleepers and sandbags so the kerb holds
		P.beam(r, Vector3(-gw - 0.3, 0.16, gd + 0.15), Vector3(gw + 0.3, 0.16, gd + 0.15), 0.32, 0.28, Color(0.34, 0.27, 0.20))
		P.beam(r, Vector3(-gw - 0.1, 0.42, gd + 0.16), Vector3(gw - 0.5, 0.42, gd + 0.16), 0.20, 0.24, Color(0.36, 0.29, 0.22))
		P.weeds(r, Vector3(0, 0.12, gd + 0.45), Vector2(gw, 0.16), 14, Vector2(0.2, 0.55))
		r.pop()


static func _gates(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	for side in 2:
		enter(r, c, side)
		var g := gap(c, side)
		var team := Color(0.17, 0.26, 0.40) if side == 0 else Color(0.44, 0.15, 0.11)
		var w := float(g[1])
		for e: float in [-1.0, 1.0]:
			r.vary(team, 0.08)
			r.turned(Vector3(float(g[0]) + e * (w + 0.04), 0, 0.05), [[0.055, 0.0], [0.045, 0.02], [0.045, 2.32], [0.0, 2.34]], "paint", 10)
		r.vary(team, 0.08)
		r.box(Vector3(float(g[0]) - w - 0.08, 2.24, 0.01), Vector3(float(g[0]) + w + 0.08, 2.33, 0.09), "paint")
		r.word("BLUE" if side == 0 else "RED", "bebas", 0.34, Vector3(float(g[0]), 2.53, 0.05), 0.0, Color(0.72, 0.70, 0.62), -1.0, 0.03)
		r.word("BLUE" if side == 0 else "RED", "bebas", 0.34, Vector3(float(g[0]), 2.53, 0.05), 180.0, Color(0.72, 0.70, 0.62), -1.0, 0.03)
		# the leaf stands open against the boards outside: pipe, wire and a road sign
		r.push(Vector3(float(g[0]) + w + 0.06, 0.16, 0.13), -7.0)
		for q: Array in [[0.0, 0.05, 0.0, 2.0], [1.4, 0.05, 1.4, 2.0], [0.0, 0.05, 1.4, 0.05], [0.0, 2.0, 1.4, 2.0], [0.0, 1.05, 1.4, 1.05]]:
			r.vary(team * 0.9, 0.1)
			r.pipe(Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0), 0.022, "paint", 6)
		P.netting(r, 0.0, 1.4, 1.05, 2.0, 0.0, Color(0.70, 0.55, 0.42), true)
		r.vary(Color(0.48, 0.50, 0.46), 0.08)
		r.box(Vector3(0.05, 0.1, -0.012), Vector3(1.35, 1.0, 0.012), "corrugated")
		r.pop()
		r.pop()
