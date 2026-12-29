# ArenaSolids - D-227 what a player bumps into at the futsal arena, nothing to see: deck, boards with gaps for the gates and goal mouths, posts, nets, goals and lamp
# poles, exactly where the cage of D-198 / D-226 had them - the match (FutsalMatch) must feel the same whatever the arena looks like.
# Depends on: LandmarkKit, data/sports/futsal.json (court), data/landmarks/futsal_court.json.
extends RefCounted


static func build(k: LandmarkKit, c: Dictionary, d: Dictionary) -> void:
	var hw := float(c.width) * 0.5
	var hl := float(c.length) * 0.5
	var ty := float(d.turf_y)
	var bh := float(c.board_h)
	var nh := float(c.net_h)
	var gw := float(c.goal_w) * 0.5
	var gh := float(c.goal_h)
	var gd := float(c.goal_d)
	var gate_w := float(c.gate_w) * 0.5
	var ap := float(d.apron_m)
	var bt := 0.06
	k.block(Vector3(-hw - ap, -0.3, -hl - gd - ap), Vector3(hw + ap, ty - 0.03, hl + gd + ap), "")
	k.block(Vector3(-hw, 0.0, -hl), Vector3(hw, ty, hl), "")
	for xs: float in [-1.0, 1.0]:
		var gate := float(c.gate_z[0 if xs < 0.0 else 1])
		var x0 := minf(xs * hw, xs * (hw + bt))
		var x1 := maxf(xs * hw, xs * (hw + bt))
		k.block(Vector3(x0, 0, -hl), Vector3(x1, bh, gate - gate_w), "")
		k.block(Vector3(x0, 0, gate + gate_w), Vector3(x1, bh, hl), "")
		var n0 := xs * (hw + 0.1) - 0.005
		k.block(Vector3(n0, bh, -hl), Vector3(n0 + 0.01, nh, gate - gate_w), "")
		k.block(Vector3(n0, bh, gate + gate_w), Vector3(n0 + 0.01, nh, hl), "")
		k.block(Vector3(n0, 2.31, gate - gate_w), Vector3(n0 + 0.01, nh, gate + gate_w), "")
		for e: float in [-1.0, 1.0]:
			_post(k, Vector3(xs * (hw + 0.05), 0.0, gate + e * (gate_w + 0.04)), 0.04, 2.3)
	for zs: float in [-1.0, 1.0]:
		var z0 := minf(zs * hl, zs * (hl + bt))
		var z1 := maxf(zs * hl, zs * (hl + bt))
		var n0 := zs * (hl + 0.1) - 0.005
		for xs: float in [-1.0, 1.0]:
			var a := minf(xs * hw, xs * (gw + 0.1))
			var b := maxf(xs * hw, xs * (gw + 0.1))
			k.block(Vector3(a, 0, z0), Vector3(b, bh, z1), "")
			k.block(Vector3(a, bh, n0), Vector3(b, nh, n0 + 0.01), "")
			var g0 := minf(zs * hl, zs * (hl + gd))
			var g1 := maxf(zs * hl, zs * (hl + gd))
			k.block(Vector3(xs * gw - 0.02, ty, g0), Vector3(xs * gw + 0.02, ty + gh, g1), "")
		k.block(Vector3(-gw - 0.1, gh + ty + 0.05, n0), Vector3(gw + 0.1, nh, n0 + 0.01), "")
		k.block(Vector3(-gw, ty, zs * (hl + gd) - 0.02), Vector3(gw, ty + gh * 0.85, zs * (hl + gd) + 0.02), "")
		k.block(Vector3(-gw, 0.0, minf(zs * hl, zs * (hl + gd))), Vector3(gw, ty, maxf(zs * hl, zs * (hl + gd))), "")
		var kerb := [zs * (hl + gd), zs * (hl + gd + 0.3)]
		k.block(Vector3(-gw - 0.3, 0.0, kerb.min()), Vector3(gw + 0.3, ty + 0.32, kerb.max()), "")
	for p: Vector2 in posts(c, d):
		_post(k, Vector3(p.x, 0.0, p.y), 0.045, nh)
	for l: Array in d.lights:
		_post(k, Vector3(float(l[0]) + signf(float(l[0])) * 1.2, 0.0, l[1]), 0.12, float(d.light_h))


# Where the cage's posts stand (x, z).
static func posts(c: Dictionary, d: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var hw := float(c.width) * 0.5
	var hl := float(c.length) * 0.5
	var nz := ceili(float(c.length) / float(d.post_every_m))
	var nx := ceili(float(c.width) / float(d.post_every_m))
	for i in nz + 1:
		for xs: float in [-1.0, 1.0]:
			out.append(Vector2(xs * (hw + 0.12), -hl + float(c.length) * i / nz))
	for i in range(1, nx):
		var x := -hw + float(c.width) * i / nx
		if absf(x) >= float(c.goal_w) * 0.5 + 0.25:  # not in front of the goals
			for zs: float in [-1.0, 1.0]:
				out.append(Vector2(x, zs * (hl + 0.12)))
	return out


static func _post(k: LandmarkKit, at: Vector3, r: float, h: float) -> void:
	var s := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	s.shape = cyl
	s.position = at + Vector3.UP * h * 0.5
	k.body.add_child(s)
