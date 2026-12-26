# FutsalCourt — builds the downtown 3v3 futsal cage (D-198) into a LandmarkKit from data/landmarks/futsal_court.json
# and the court size in data/sports/futsal.json: turf in mown stripes with white lines (halfway line, centre circle,
# goal arcs), white kick boards with a steel top rail all round (gaps for the two gates and the goal mouths), steel
# posts carrying netting up to net_h and an overhead roof net, two small white goals set into the end boards (frame,
# nets, collision so nobody walks into them), gate frames, a paver apron, four floodlights, team benches and the
# court sign; then the FutsalMatch node (scenes/futsal_match.tscn) at the centre spot on the turf, which runs the game.
# Local frame: x across, z along, origin = centre spot on the ground. Depends on: LandmarkKit, FutsalRules (tuning),
# SignMaker.
extends RefCounted

const MATCH := preload("res://scenes/futsal_match.tscn")


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var c: Dictionary = FutsalRules.tuning().court
	var hw := float(c.width) * 0.5
	var hl := float(c.length) * 0.5
	var ty := float(d.turf_y)
	var bh := float(c.board_h)
	var nh := float(c.net_h)
	var gw := float(c.goal_w) * 0.5
	var gh := float(c.goal_h)
	var gd := float(c.goal_d)
	var gate_w := float(c.gate_w) * 0.5
	var gz: Array = c.gate_z
	var ap := float(d.apron_m)

	# Ground: paver apron + base slab, turf stripes across the length, lines.
	k.block(Vector3(-hw - ap, -0.3, -hl - gd - ap), Vector3(hw + ap, ty - 0.03, hl + gd + ap), "pavers")  # D-206 a low deck over the lot's paving
	var stripes := 10
	for i in stripes:
		var z0 := -hl + float(c.length) * i / stripes
		var z1 := -hl + float(c.length) * (i + 1) / stripes
		k.block(Vector3(-hw, 0.0, z0), Vector3(hw, ty, z1), "turf_a" if i % 2 == 0 else "turf_b")
	var ly := ty + 0.004
	var lw := 0.05
	k.block(Vector3(-hw + 0.25, ly - 0.003, -lw), Vector3(hw - 0.25, ly, lw), "line", false)  # halfway line
	for zs: float in [-1.0, 1.0]:
		k.block(Vector3(-hw + 0.25, ly - 0.003, zs * (hl - 0.25) - lw), Vector3(hw - 0.25, ly, zs * (hl - 0.25) + lw), "line", false)
	for xs: float in [-1.0, 1.0]:
		k.block(Vector3(xs * (hw - 0.25) - lw, ly - 0.003, -hl + 0.25), Vector3(xs * (hw - 0.25) + lw, ly, hl - 0.25), "line", false)
	_arc(k, Vector3(0, ly, 0), 2.5, 0.0, TAU, 40, lw)                     # centre circle
	k.cylinder(Vector3(0, ly - 0.003, 0), 0.12, 0.003, "line", 12)        # centre spot
	for zs: float in [-1.0, 1.0]:
		_arc(k, Vector3(0, ly, zs * hl), 4.0, (0.0 if zs < 0.0 else PI), (PI if zs < 0.0 else TAU), 24, lw)  # goal arcs

	# Boards: white panels with a steel cap, gaps for the gates (sides) and goal mouths (ends).
	var bt := 0.06
	for xs: float in [-1.0, 1.0]:
		var gate: float = float(gz[0 if xs < 0.0 else 1])
		_board_run(k, Vector3(xs * (hw + bt * 0.5), 0, -hl), Vector3(xs * (hw + bt * 0.5), 0, gate - gate_w), bh, bt, true)
		_board_run(k, Vector3(xs * (hw + bt * 0.5), 0, gate + gate_w), Vector3(xs * (hw + bt * 0.5), 0, hl), bh, bt, true)
	for zs: float in [-1.0, 1.0]:
		_board_run(k, Vector3(-hw, 0, zs * (hl + bt * 0.5)), Vector3(-gw - 0.1, 0, zs * (hl + bt * 0.5)), bh, bt, false)
		_board_run(k, Vector3(gw + 0.1, 0, zs * (hl + bt * 0.5)), Vector3(hw, 0, zs * (hl + bt * 0.5)), bh, bt, false)

	# Steel posts all round, top rails, netting from the boards to net_h (collision so nobody climbs out), roof net.
	var every := float(d.post_every_m)
	var nz := int(ceil(float(c.length) / every))
	var nx := int(ceil(float(c.width) / every))
	for i in nz + 1:
		var z := -hl + float(c.length) * i / nz
		for xs: float in [-1.0, 1.0]:
			k.cylinder(Vector3(xs * (hw + 0.12), 0.0, z), 0.045, nh, "steel", 8, true)
	for i in range(1, nx):
		var x := -hw + float(c.width) * i / nx
		if absf(x) < gw + 0.25:
			continue  # not in front of the goals
		for zs: float in [-1.0, 1.0]:
			k.cylinder(Vector3(x, 0.0, zs * (hl + 0.12)), 0.045, nh, "steel", 8, true)
	for xs: float in [-1.0, 1.0]:  # side nets, with the gate doorway left open below 2.3 m
		var gate3: float = float(gz[0 if xs < 0.0 else 1])
		var nx0 := xs * (hw + 0.1) - 0.005
		var nx1 := xs * (hw + 0.1) + 0.005
		k.block(Vector3(xs * (hw + 0.12) - 0.03, nh - 0.06, -hl - 0.12), Vector3(xs * (hw + 0.12) + 0.03, nh, hl + 0.12), "steel", false)
		k.block(Vector3(nx0, bh, -hl), Vector3(nx1, nh, gate3 - gate_w), "net")
		k.block(Vector3(nx0, bh, gate3 + gate_w), Vector3(nx1, nh, hl), "net")
		k.block(Vector3(nx0, 2.31, gate3 - gate_w), Vector3(nx1, nh, gate3 + gate_w), "net")
	for zs: float in [-1.0, 1.0]:  # end nets, open over the goal mouth up to the crossbar
		var nz0 := zs * (hl + 0.1) - 0.005
		var nz1 := zs * (hl + 0.1) + 0.005
		k.block(Vector3(-hw - 0.12, nh - 0.06, zs * (hl + 0.12) - 0.03), Vector3(hw + 0.12, nh, zs * (hl + 0.12) + 0.03), "steel", false)
		k.block(Vector3(-hw, bh, nz0), Vector3(-gw - 0.1, nh, nz1), "net")
		k.block(Vector3(gw + 0.1, bh, nz0), Vector3(hw, nh, nz1), "net")
		k.block(Vector3(-gw - 0.1, gh + ty + 0.05, nz0), Vector3(gw + 0.1, nh, nz1), "net")
	k.block(Vector3(-hw - 0.1, float(c.roof_h) - 0.005, -hl - 0.1), Vector3(hw + 0.1, float(c.roof_h), hl + 0.1), "net", false)
	for i in range(0, nz + 1, 2):  # roof cables
		var z2 := -hl + float(c.length) * i / nz
		k.block(Vector3(-hw - 0.12, float(c.roof_h) - 0.02, z2 - 0.01), Vector3(hw + 0.12, float(c.roof_h), z2 + 0.01), "steel", false)
	for xs: float in [-1.0, 1.0]:  # roof-net hoops from the posts
		for i in range(0, nz + 1, 2):
			var z3 := -hl + float(c.length) * i / nz
			k.box(Vector3(xs * (hw + 0.12), (nh + float(c.roof_h)) * 0.5, z3), Vector3(0.04, float(c.roof_h) - nh, 0.04), "steel", 0.0, false)

	# Gates: steel frames in the side boards (a gap in the boards, open to 2.2 m, net above).
	for xs: float in [-1.0, 1.0]:
		var gate2: float = float(gz[0 if xs < 0.0 else 1])
		for e: float in [-1.0, 1.0]:
			k.cylinder(Vector3(xs * (hw + 0.05), 0.0, gate2 + e * (gate_w + 0.04)), 0.04, 2.3, "steel", 8, true)
		k.block(Vector3(xs * (hw + 0.05) - 0.03, 2.25, gate2 - gate_w - 0.06), Vector3(xs * (hw + 0.05) + 0.03, 2.31, gate2 + gate_w + 0.06), "steel", false)

	# Goals: white frame (posts, crossbar, back frame), nets on the back / sides / top, collision boxes.
	for zs: float in [-1.0, 1.0]:
		var z0 := zs * hl
		var z1 := zs * (hl + gd)
		for xs: float in [-1.0, 1.0]:
			k.cylinder(Vector3(xs * gw, ty, z0), float(c.post_r), gh, "goal", 10, false)
			k.cylinder(Vector3(xs * gw, ty, z1), 0.035, gh * 0.85, "goal", 8, false)
			k.block(Vector3(xs * gw - 0.02, ty, minf(z0, z1)), Vector3(xs * gw + 0.02, ty + 0.04, maxf(z0, z1)), "goal", false)
			k.block(Vector3(xs * gw - 0.005, ty, minf(z0, z1)), Vector3(xs * gw + 0.005, ty + gh, maxf(z0, z1)), "net", true)
		k.box(Vector3(0, ty + gh, z0), Vector3(gw * 2.0 + 0.1, 0.1, 0.1), "goal", 0.0, false)
		k.box(Vector3(0, ty + gh * 0.85, z1), Vector3(gw * 2.0, 0.07, 0.07), "goal", 0.0, false)
		k.block(Vector3(-gw, ty, z1 - 0.005), Vector3(gw, ty + gh * 0.85, z1 + 0.005), "net", true)
		k.block(Vector3(-gw, ty + gh * 0.85, minf(z0, z1)), Vector3(gw, ty + gh, maxf(z0, z1)), "net", false)
		k.block(Vector3(-gw, 0.0, minf(z0, z1)), Vector3(gw, ty, maxf(z0, z1)), "turf_a")  # turf inside the goal
		k.block(Vector3(-gw - 0.3, 0.0, minf(z1, z1 + zs * 0.3)), Vector3(gw + 0.3, maxf(bh, gh) + ty, maxf(z1, z1 + zs * 0.3)), "board")  # board behind

	# Floodlights and benches.
	var lh := float(d.light_h)
	for l: Array in d.lights:
		var x := float(l[0])
		var z := float(l[1])
		var out := signf(x)
		k.cylinder(Vector3(x + out * 1.2, 0.0, z), 0.09, lh, "steel", 10, true)
		k.box(Vector3(x + out * 0.8, lh, z), Vector3(0.9, 0.12, 0.12), "steel", 0.0, false)
		k.box(Vector3(x + out * 0.4, lh - 0.12, z), Vector3(0.5, 0.18, 0.45), "lamp", 0.0, false)
		var light := OmniLight3D.new()
		light.position = Vector3(x * 0.7, lh - 0.5, z * 0.8)
		light.omni_range = 22.0
		light.light_energy = 0.9
		light.light_color = Color(1.0, 0.97, 0.9)
		light.shadow_enabled = false
		light.visible = true
		k.root.add_child(light)
	for b: Array in d.benches:
		var bx := float(b[0])
		var bz := float(b[1])
		var yaw := deg_to_rad(float(b[2]))
		k.box(Vector3(bx, 0.45, bz), Vector3(2.2, 0.08, 0.45), "bench", yaw, true)
		for e: float in [-0.9, 0.9]:
			var off := Vector3(e, 0, 0).rotated(Vector3.UP, yaw)
			k.box(Vector3(bx, 0.22, bz) + off, Vector3(0.06, 0.44, 0.4), "bench", yaw, false)

	# The court sign on the outside of the blue side's boards.
	var sg: Dictionary = d.sign
	SignMaker.make(k.root, {"text": str(sg.text), "sub": str(sg.get("sub", "")), "pos": [-hw - 0.1, bh * 0.55, float(sg.board_z)],
		"yaw_deg": -90.0, "size": 60, "style": str(sg.style), "mount": "painted", "visible_m": 60.0}, "Sign_Court", "institution")

	# The game.
	k.place(MATCH, Transform3D(Basis.IDENTITY, Vector3(0, ty, 0)), {}, "FutsalMatch")


static func _board_run(k: LandmarkKit, a: Vector3, b: Vector3, h: float, t: float, along_z: bool) -> void:
	var lo := Vector3(minf(a.x, b.x), 0.0, minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), h, maxf(a.z, b.z))
	if along_z:
		lo.x -= t * 0.5
		hi.x += t * 0.5
	else:
		lo.z -= t * 0.5
		hi.z += t * 0.5
	if hi.x - lo.x < 0.01 or hi.z - lo.z < 0.01:
		return
	k.block(lo, hi, "board")
	k.block(lo + Vector3(-0.01, h - 0.05, -0.01), hi + Vector3(0.01, 0.03, 0.01), "board_trim", false)
	k.block(Vector3(lo.x, 0.0, lo.z) + Vector3(-0.005, 0, -0.005), Vector3(hi.x, 0.12, hi.z) + Vector3(0.005, 0, 0.005), "base", false)


# A painted line arc (thin flat boxes) of radius r from a0 to a1 (radians, 0 = +x, PI/2 = +z) at height c.y.
static func _arc(k: LandmarkKit, c: Vector3, r: float, a0: float, a1: float, segs: int, w: float) -> void:
	for i in segs:
		var t0 := lerpf(a0, a1, float(i) / segs)
		var t1 := lerpf(a0, a1, float(i + 1) / segs)
		var p0 := c + Vector3(cos(t0), 0, sin(t0)) * r
		var p1 := c + Vector3(cos(t1), 0, sin(t1)) * r
		var mid := (p0 + p1) * 0.5
		k.box(Vector3(mid.x, c.y - 0.0015, mid.z), Vector3(w * 2.0, 0.003, p0.distance_to(p1) + 0.01), "line",
			atan2(p1.x - p0.x, p1.z - p0.z), false)
