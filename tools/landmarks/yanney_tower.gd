# YanneyTower - builds the John & Carmen Gottschalk Tower (80 ft observation tower, Yanney Park) into a LandmarkKit. D-219 rebuilt from photos on the
# measured outline of D-197 (LiDAR + OSM: body 5.0 x 6.7 m turned -13.7 deg, deck 10.6 x 10.4 m at 18.3 m reaching 3 m past the body on the north side,
# eaves 21.7 m, peak 25.0 m): a thin tall brick slab on the east and a thick brick pier on the west with an open slot between them, in it a steel stair of
# eight flights round two white columns; stepped concrete at the foot; a wide steel deck on brackets; on the pier the brick cabin (its north side open, the
# stair comes out there) under a grey standing seam roof with a gable. Round ringed plaza with four curved red stone seat walls.
# Markers: RelaySpot (deck corner, quest sq_dorn), DeckMiddle, TowerFoot. Local frame: x east-ish, z south-ish, origin = body centre on the ground.
# Depends on: LandmarkKit, WornTrim, yanney/{park_shapes,bed_planter}.gd, SignMaker, scenes/loot_container.tscn.
extends RefCounted

const S := preload("res://tools/landmarks/yanney/park_shapes.gd")
const Planter := preload("res://tools/landmarks/yanney/bed_planter.gd")
const LOOT := preload("res://scenes/loot_container.tscn")


static func build(k: LandmarkKit, d: Dictionary, _palettes: Dictionary, rng: RandomNumberGenerator) -> void:
	var yaw := deg_to_rad(float(d.yaw_deg))
	k.frame = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	_plaza(k, d, rng)
	_piers(k, d)
	_stair(k, d)
	_deck(k, d)
	_cabin(k, d)
	_things(k, d, rng)
	_green(k, d, rng)
	for m: Array in d.markers:
		var mk := Marker3D.new()
		mk.name = str(m[0])
		mk.transform = k.frame * Transform3D(Basis(Vector3.UP, deg_to_rad(float(m[4]))), Vector3(m[1], m[2], m[3]))
		k.root.add_child(mk)
	k.frame = Transform3D.IDENTITY
	var sp: Array = d.sign_local
	var at := Basis(Vector3.UP, yaw) * Vector3(sp[0], sp[1], sp[2])
	SignMaker.make(k.root, {"text": "John & Carmen\nGottschalk Tower", "pos": [at.x, at.y, at.z],
		"yaw_deg": rad_to_deg(yaw) + 180.0, "size": 34, "style": "park_plaque", "visible_m": 60.0}, "Sign_Tower", "park_plaque")


# Ringed round plaza (rings of stones, brick bands) and curved seat walls between the paths that come in.
static func _plaza(k: LandmarkKit, d: Dictionary, _rng: RandomNumberGenerator) -> void:
	var r := float(d.plaza_r)
	var solid := PackedVector3Array()
	var c := Vector3(0, 0.07, 0)
	var rings: Array = d.plaza_rings  # [inner, outer, stones, material]
	for q: Array in rings:
		S.ring(k, c, float(q[0]), float(q[1]), int(q[2]), str(q[3]), solid)
	var n := 48
	for i in n:  # its edge slopes into the ground
		var d0 := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		var d1 := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		solid.append_array([d1 * (r + 0.5) - Vector3.UP * 0.06, d0 * (r + 0.5) - Vector3.UP * 0.06, d0 * r + c, d1 * (r + 0.5) - Vector3.UP * 0.06, d0 * r + c, d1 * r + c])
		k.quad(d1 * (r + 0.12) - Vector3.UP * 0.1, d0 * (r + 0.12) - Vector3.UP * 0.1, d0 * r + c, d1 * r + c, "path")
	k.trimesh(solid)
	for w: Array in d.seat_walls:  # [from deg, to deg, height]
		S.seat_wall(k, Vector3.ZERO, r - 0.55, deg_to_rad(float(w[0])), deg_to_rad(float(w[1])), float(w[2]), 0.42, "red_stone", "stone")
		for a: float in [float(w[0]), float(w[1])]:  # end posts
			var p := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * (r - 0.55)
			S.bx(k, p + Vector3.UP * 0.42, Vector3(0.62, 1.0, 0.62), "red_stone", -deg_to_rad(a), true)
			S.bx(k, p + Vector3.UP * 0.96, Vector3(0.76, 0.1, 0.76), "stone", -deg_to_rad(a))


static func _pier(k: LandmarkKit, lo: Vector3, hi: Vector3, cap := "stone") -> void:
	k.block(lo, hi, "brick")
	if cap != "":
		k.block(Vector3(lo.x - 0.06, hi.y, lo.z - 0.06), Vector3(hi.x + 0.06, hi.y + 0.09, hi.z + 0.06), cap, false)


static func _piers(k: LandmarkKit, d: Dictionary) -> void:
	var y := float(d.deck_y)
	var hz := float(d.shaft[1]) * 0.5
	var p := float(d.platform_y)
	var slab: Array = d.slab_x
	var pier: Array = d.pier_x
	_pier(k, Vector3(slab[0], -0.3, -hz), Vector3(slab[1], y + 1.0, hz))
	_pier(k, Vector3(float(slab[0]) - 0.0, -0.3, -hz - 0.18), Vector3(float(slab[0]) + 0.42, y - 0.4, -hz), "")  # the slab's end is stepped
	k.block(Vector3(pier[0], -0.3, -hz + 0.9), Vector3(pier[1], y - 0.2, hz), "brick")
	k.block(Vector3(float(pier[0]) + 0.45, -0.3, -hz), Vector3(pier[1], y - 0.2, -hz + 0.9), "brick")
	for lvl in range(1, 4):  # movement joints, a shadow line each
		var jy := p + 4.35 * lvl
		k.block(Vector3(pier[0] - 0.004, jy, -hz + 0.896), Vector3(pier[1], jy + 0.025, hz + 0.004), "paint_dark", false)
		k.block(Vector3(slab[0], jy, -hz - 0.004), Vector3(slab[1] + 0.004, jy + 0.025, hz + 0.004), "paint_dark", false)
	for w: Array in d.pier_windows:  # small square lights [face, along, y]: s | w
		var c := Vector3(w[1], w[2], hz) if str(w[0]) == "s" else Vector3(pier[0], w[2], w[1])
		var b := Basis() if str(w[0]) == "s" else Basis(Vector3.UP, PI * 0.5)
		WornTrim.bx(k, Transform3D(b, c), Vector3(0.62, 0.62, 0.03), "paint_dark")
		for s: float in [-1.0, 1.0]:
			WornTrim.bx(k, Transform3D(b, c) * Transform3D(Basis(), Vector3(s * 0.34, 0, 0)), Vector3(0.07, 0.75, 0.1), "stone")
			WornTrim.bx(k, Transform3D(b, c) * Transform3D(Basis(), Vector3(0, s * 0.34, 0)), Vector3(0.75, 0.07, 0.1), "stone")
	# platform in brick with a stone edge, concrete steps wrapped round its north side
	k.block(Vector3(pier[0], -0.3, -hz - 1.0), Vector3(slab[1], p - 0.1, hz + 0.0), "brick")
	k.block(Vector3(pier[0] - 0.05, p - 0.1, -hz - 1.05), Vector3(slab[1] + 0.05, p, hz + 0.02), "concrete")
	S.steps_round(k, Vector2(pier[0], -hz - 1.0), Vector2(slab[1], -hz + 1.2), p, 6, 0.36, [true, true, false, true], "concrete")
	# steel door of the store under the pier, west side
	WornTrim.door_frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(pier[0], 0.0, 1.9)), 1.0, 2.1, 0.08, "steel")
	S.bx(k, Vector3(float(pier[0]) - 0.02, 1.05, 1.9), Vector3(0.04, 2.1, 1.0), "door_steel")
	# iron plaque and handrails down the steps
	for x: float in [float(pier[0]) + 0.6, float(slab[1]) - 0.6]:
		var a := Vector3(x, p, -hz - 0.95)
		var b := Vector3(x, 0.05, -hz - 1.0 - 0.36 * 6.0)
		S.bar(k, a + Vector3.UP * 0.92, b + Vector3.UP * 0.92, 0.045, "iron")
		for t: float in [0.0, 0.5, 1.0]:
			S.bar(k, a.lerp(b, t), a.lerp(b, t) + Vector3.UP * 0.92, 0.045, "iron")
	for sx: Array in [[pier[0], float(pier[0]) - 0.0], [slab[1], slab[1]]]:  # platform edge beside the piers
		S.pickets(k, [Vector3(sx[0], p, -hz - 0.02 if sx[0] > 0.0 else -hz + 0.0), Vector3(sx[0], p, -hz - 0.95)], 1.0, "iron", 0.13)


static func _stair(k: LandmarkKit, d: Dictionary) -> void:
	var st: Dictionary = d.stairs
	var n := int(st.flights)
	var p := float(d.platform_y)
	var y := float(d.deck_y)
	var rise := (y - p) / n
	var w := float(st.width)
	var xa := float(st.lane_x[0])  # going south
	var xb := float(st.lane_x[1])  # going north
	var z0 := float(st.run_z[0])
	var z1 := float(st.run_z[1])
	var l := float(st.landing)
	var x0 := xb - w * 0.5
	var x1 := xa + w * 0.5
	for i in n:
		var south := i % 2 == 0
		var x := xa if south else xb
		var a := Vector3(x, p + rise * i, z0 if south else z1)
		var b := Vector3(x, p + rise * (i + 1), z1 if south else z0)
		S.flight(k, a, b, w, 0.182, "tread", "iron")
		var ix := (xa + xb) * 0.5 + (0.03 if south else -0.03)
		S.pickets(k, [Vector3(ix, a.y, a.z), Vector3(ix, b.y, b.z)], 1.0, "iron", 0.16, true, "iron_thin")
		if i < n - 1:
			var lz0 := z1 if south else z0 - l
			k.block(Vector3(x0, b.y - 0.05, lz0), Vector3(x1, b.y, lz0 + l), "tread")
			for z: float in [lz0 + 0.04, lz0 + l - 0.04]:
				S.bar(k, Vector3(x0, b.y - 0.13, z), Vector3(x1, b.y - 0.13, z), 0.07, "iron", 0.2)
			var ez := lz0 + l - 0.05 if south else lz0 + 0.05
			S.pickets(k, [Vector3(x0, b.y, ez), Vector3(x1, b.y, ez)], 1.05, "iron", 0.13, true, "iron_thin")
			k.block(Vector3(x0, b.y, ez - 0.03), Vector3(x1, b.y + 1.05, ez + 0.03), "")
	for z: float in [z0 - l - 0.14, z1 + l + 0.14]:  # the white columns that carry the landings
		S.bx(k, Vector3((x0 + x1) * 0.5, (p + y - 0.2) * 0.5, z), Vector3(0.24, y - 0.2 - p, 0.24), "white_steel", 0.0, true)
		S.bx(k, Vector3((x0 + x1) * 0.5, p + 0.02, z), Vector3(0.42, 0.04, 0.42), "iron")
	# hand rails on the brick
	for i in n:
		var south := i % 2 == 0
		var hx := x1 - 0.06 if south else x0 + 0.06
		S.bar(k, Vector3(hx, p + rise * i + 0.95, z0 if south else z1), Vector3(hx, p + rise * (i + 1) + 0.95, z1 if south else z0), 0.045, "iron")


# The deck: steel plates on beams and brackets, leaving the last flight open; picket railing round it.
static func _deck(k: LandmarkKit, d: Dictionary) -> void:
	var y := float(d.deck_y)
	var dk: Array = d.deck
	var h: Array = d.stair_hole
	var x0 := float(dk[0])
	var z0 := float(dk[1])
	var x1 := float(dk[2])
	var z1 := float(dk[3])
	var t := 0.12
	for r: Array in [[x0, z0, x1, h[1]], [x0, h[1], h[0], z1], [h[2], h[1], x1, z1], [h[0], h[3], h[2], z1]]:
		k.block(Vector3(r[0], y - t, r[1]), Vector3(r[2], y - 0.02, r[3]), "deck_steel")
		k.block(Vector3(r[0], y - 0.03, r[1]), Vector3(r[2], y, r[3]), "")
		var nx := maxi(1, roundi((float(r[2]) - float(r[0])) / 1.2))  # plates with seams
		var nz := maxi(1, roundi((float(r[3]) - float(r[1])) / 2.4))
		for ix in nx:
			for iz in nz:
				var px0 := lerpf(r[0], r[2], float(ix) / nx) + 0.006
				var px1 := lerpf(r[0], r[2], float(ix + 1) / nx) - 0.006
				var pz0 := lerpf(r[1], r[3], float(iz) / nz) + 0.006
				var pz1 := lerpf(r[1], r[3], float(iz + 1) / nz) - 0.006
				k.block(Vector3(px0, y - 0.03, pz0), Vector3(px1, y, pz1), "deck_plate", false)
	for i in 8:  # joists under it
		var z := lerpf(z0 + 0.1, z1 - 0.1, i / 7.0)
		for seg: Array in ([[x0, x1]] if z < float(h[1]) or z > float(h[3]) else [[x0, h[0]], [h[2], x1]]):
			S.bar(k, Vector3(seg[0], y - t - 0.09, z), Vector3(seg[1], y - t - 0.09, z), 0.08, "deck_steel", 0.18)
	for e: Array in [[x0, z0, x1, z0], [x1, z0, x1, z1], [x1, z1, x0, z1], [x0, z1, x0, z0]]:
		S.bar(k, Vector3(e[0], y - 0.17, e[1]), Vector3(e[2], y - 0.17, e[3]), 0.1, "deck_steel", 0.36)
	var hz := float(d.shaft[1]) * 0.5
	for x: float in [-1.6, 2.1]:  # raking brackets to the brick
		S.bar(k, Vector3(x, y - 2.6, -hz - 0.02), Vector3(x, y - 0.3, z0 + 0.3), 0.14, "deck_steel", 0.2)
	for z: float in [-2.0, 0.6, 3.1]:
		S.bar(k, Vector3(float(d.pier_x[0]), y - 2.4, z), Vector3(x0 + 0.3, y - 0.3, z), 0.14, "deck_steel", 0.2)
		S.bar(k, Vector3(float(d.slab_x[1]), y - 2.4, z), Vector3(x1 - 0.3, y - 0.3, z), 0.14, "deck_steel", 0.2)
	var i := 0.08
	S.pickets(k, [Vector3(x0 + i, y, z0 + i), Vector3(x1 - i, y, z0 + i), Vector3(x1 - i, y, z1 - i), Vector3(x0 + i, y, z1 - i), Vector3(x0 + i, y, z0 + i)],
		1.12, "deck_rail", 0.14, true, "rail_thin")


# Brick cabin over the pier and the stair head: open to the north, windows, seam roof with a gable.
static func _cabin(k: LandmarkKit, d: Dictionary) -> void:
	var y := float(d.deck_y)
	var e := float(d.lantern_eave_y)
	var c: Array = d.cabin  # x0 z0 x1 z1
	var x0 := float(c[0])
	var z0 := float(c[1])
	var x1 := float(c[2])
	var z1 := float(c[3])
	var t := 0.26
	var h: Array = d.stair_hole
	var op := [y + 1.05, y + 2.35]  # windows
	# west and south walls with a window each, east wall whole beside the stair; north: two short returns and a lintel
	var zm := (z0 + z1) * 0.5
	for a: Array in [[z0, zm - 0.7], [zm + 0.7, z1]]:
		k.block(Vector3(x0, y, a[0]), Vector3(x0 + t, e, a[1]), "brick")
	k.block(Vector3(x0, y, zm - 0.7), Vector3(x0 + t, op[0], zm + 0.7), "brick")
	k.block(Vector3(x0, op[1], zm - 0.7), Vector3(x0 + t, e, zm + 0.7), "brick")
	WornTrim.window(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x0 + t * 0.5, op[0], zm)), 1.4, 1.3, t, "iron", 3, 2, "glass", [1, 4])
	var xm := (x0 + float(h[0])) * 0.5 + 0.12
	for a: Array in [[x0 + t, xm - 0.5], [xm + 0.5, x1]]:
		k.block(Vector3(a[0], y, z1 - t), Vector3(a[1], e, z1), "brick")
	k.block(Vector3(xm - 0.5, y, z1 - t), Vector3(xm + 0.5, op[0], z1), "brick")
	k.block(Vector3(xm - 0.5, op[1], z1 - t), Vector3(xm + 0.5, e, z1), "brick")
	WornTrim.window(k, Transform3D(Basis(), Vector3(xm, op[0], z1 - t * 0.5)), 1.0, 1.3, t, "iron", 2, 2, "glass", [3])
	k.block(Vector3(x1 - t, y, z0), Vector3(x1, e, z1 - t), "brick")
	k.block(Vector3(x0, y + 2.45, z0), Vector3(x1 - t, e, z0 + t), "brick")
	k.block(Vector3(x0 + t, y, z0), Vector3(x0 + t + 0.22, y + 2.45, z0 + t), "brick")
	S.bx(k, Vector3(float(h[0]) - 0.06, y + 1.22, z0 + 0.13), Vector3(0.12, 2.45, 0.12), "white_steel", 0.0, true)
	k.block(Vector3(x0 - 0.02, y + 2.42, z0 - 0.02), Vector3(x1 - t + 0.02, y + 2.52, z0 + t + 0.02), "iron", false)
	k.block(Vector3(x0 + t, e - 0.12, z0 + t), Vector3(x1 - t, e - 0.08, z1 - t), "soffit", false)
	S.pickets(k, [Vector3(float(h[0]) - 0.04, y, z0 + 0.3), Vector3(float(h[0]) - 0.04, y, float(h[3]))], 1.0, "iron", 0.13, true, "iron_thin")
	S.pickets(k, [Vector3(float(h[0]) - 0.04, y, float(h[3]) + 0.02), Vector3(x1 - t, y, float(h[3]) + 0.02)], 1.0, "iron", 0.13, true, "iron_thin")
	k.block(Vector3(x0 - 0.07, e - 0.22, z0 - 0.07), Vector3(x1 + 0.07, e, z1 + 0.07), "stone", false)
	# roof
	var o := float(d.eave_out)
	var lo := Vector2(x0 - o, z0 - o)
	var hi := Vector2(x1 + o, z1 + o)
	S.seam_roof(k, lo, hi, e, float(d.roof_peak_y) - e, "roof_metal", "soffit", float(d.ridge_m))
	# the gable on the north side, white boarded
	var gx := (lo.x + hi.x) * 0.5
	var gw := 1.45
	var gy := e + 0.05
	var gt := e + 2.1
	var gz := lo.y - 0.05
	var back := gz + 2.4
	S.seam_slope(k, Vector3(gx - gw, gy, back), Vector3(gx - gw, gy, gz), Vector3(gx, gt, gz), Vector3(gx, gt, back), "roof_metal", "soffit")
	S.seam_slope(k, Vector3(gx + gw, gy, gz), Vector3(gx + gw, gy, back), Vector3(gx, gt, back), Vector3(gx, gt, gz), "roof_metal", "soffit")
	for f: Array in [[1.0, -1.0], [-1.0, 1.0]]:
		k.tri(Vector3(gx + f[0] * (gw - 0.2), gy, gz + 0.2), Vector3(gx + f[1] * (gw - 0.2), gy, gz + 0.2), Vector3(gx, gt - 0.2, gz + 0.2), "white_board")
	for s: float in [-1.0, 1.0]:
		S.bar(k, Vector3(gx + s * gw, gy, gz + 0.03), Vector3(gx, gt, gz + 0.03), 0.07, "white_steel", 0.2)
	S.bar(k, Vector3(gx - gw, gy, gz + 0.03), Vector3(gx + gw, gy, gz + 0.03), 0.07, "white_steel", 0.16)
	S.bar(k, Vector3(gx, gy, gz + 0.08), Vector3(gx, gt - 0.2, gz + 0.08), 0.06, "white_steel")
	k.cylinder(Vector3(gx, float(d.roof_peak_y) - 0.05, (lo.y + hi.y) * 0.5), 0.025, 1.3, "iron", 6)


# What people left: coin viewers on the deck, a bench, the ranger's logbook, bins, lamps on the plaza.
static func _things(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var y := float(d.deck_y)
	for v: Array in d.viewers:  # coin-operated binoculars [x, z, yaw]
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(v[2]))), Vector3(v[0], y, v[1]))
		S.Smooth.lathe(k, xf, [[0.17, 0.0], [0.17, 0.03], [0.06, 0.06], [0.05, 1.12], [0.09, 1.16]], "viewer", 10)
		S.Smooth.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.32, 0)), Vector3(0.3, 0.27, 0.36), 0.08, "viewer")
		for s: float in [-0.075, 0.075]:
			S.Smooth.tube(k, xf * Vector3(s, 1.34, -0.17), xf * Vector3(s, 1.37, -0.3), 0.05, "paint_dark", 8)
			S.Smooth.tube(k, xf * Vector3(s, 1.3, 0.17), xf * Vector3(s, 1.29, 0.23), 0.025, "paint_dark", 8)
		S.Smooth.solid(k, xf.translated_local(Vector3(0, 0.75, 0)), Vector3(0.3, 1.5, 0.3))
	for b: Array in d.benches:  # [x, y, z, yaw]
		S.bench(k, Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[3]))), Vector3(b[0], b[1], b[2])), "bench_wood", "iron", rng.randi_range(-1, 7))
	for b: Array in d.lamps:  # [x, z, lean, broken]
		S.lamp(k, Vector3(b[0], 0.07, b[1]), rng.randf() * TAU, float(b[2]), bool(b[3]))
	for b: Array in d.bins:
		S.bin(k, Vector3(b[0], 0.07, b[1]), bool(b[2]))
	for l: Dictionary in d.loot:
		var p: Array = l.at
		k.place(LOOT, Transform3D(Basis(Vector3.UP, deg_to_rad(float(l.yaw))), Vector3(p[0], p[1], p[2])),
			{"container_id": "yanney_" + str(l.id), "display_name": str(l.name), "loot_table": str(l.table), "size": Vector3(l.size[0], l.size[1], l.size[2])}, "Loot_" + str(l.id))


# Creeper up the shaded brick, weeds in the plaza's joints and round its edge.
static func _green(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var bed := Planter.new(k, func(_x: float, _z: float) -> float: return 0.03, rng)
	var hz := float(d.shaft[1]) * 0.5
	bed.creeper(Vector3(d.pier_x[0], 0.0, 0.4), Vector3(0, 0, 1), Vector3(-1, 0, 0), 5.4, 8.5)
	bed.creeper(Vector3(d.slab_x[1], 0.0, 1.6), Vector3(0, 0, -1), Vector3(1, 0, 0), 3.4, 6.0)
	bed.creeper(Vector3(-1.5, 0.0, hz), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.9, 5.0)
	var r := float(d.plaza_r)
	for i in 150:
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * (r + rng.randf_range(0.2, 1.5))
		bed.plant(bed.pick("wild", p.x * 2.0, p.y * 2.0), p.x, p.y, rng.randf_range(0.45, 0.95))
	for q: Array in d.plaza_rings:
		for i in 9:
			var a := rng.randf() * TAU
			var p := Vector2(cos(a), sin(a)) * float(q[1])
			if p.y < -4.0 and absf(p.x) < 4.0 or absf(p.x) < 3.4 and absf(p.y) < 4.6:
				continue
			bed.plant("switchgrass" if i % 3 > 0 else "seedheads", p.x, p.y, rng.randf_range(0.25, 0.5), 0.05)
