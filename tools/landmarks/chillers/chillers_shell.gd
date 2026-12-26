# ChillersShell - D-218: the student union itself: brick walls with framed window strips on two storeys, concrete bands and parapet, entrance canopies, partitions,
# columns, beams and the three different ceilings and floors. Sizes from data/landmarks/chillers_hq.json "building". Depends on: LandmarkKit, WornTrim, WornFurniture.
extends RefCounted

const COLUMNS := [Vector2(-20, -11.5), Vector2(-20, 0), Vector2(-20, 12.5), Vector2(-9, -11.5), Vector2(-9, 0), Vector2(-9, 12.5), Vector2(4, -11.5), Vector2(4, 0), Vector2(4, 12.5)]


static func build(k: LandmarkKit, b: Dictionary) -> void:
	var hx := float(b.half_x)
	var hz := float(b.half_z)
	var t := float(b.wall_m)
	var top := float(b.top_y)
	var cy := float(b.ceiling_y)
	var tx := float(b.throne_x)
	var gx := float(b.grow_x)
	k.block(Vector3(-hx, -2.0, -hz), Vector3(hx, 0.04, hz), "concrete")
	k.block(Vector3(tx, -0.2, -hz + t), Vector3(gx, 0.05, hz - t), "terrazzo")       # lounge
	k.block(Vector3(gx, -0.2, -hz + t), Vector3(hx - t, 0.05, hz - t), "parquet")     # old ballroom
	k.block(Vector3(-hx + t, -0.2, -hz + t), Vector3(tx, 0.05, hz - t), "lino_red")   # throne room
	for zs: float in [-1.0, 1.0]:
		var z0 := hz - t if zs > 0.0 else -hz
		_facade(k, b, z0, z0 + t, hx, t, zs)
	for xs: float in [-1.0, 1.0]:
		var x0 := hx - t if xs > 0.0 else -hx
		k.block(Vector3(x0, -2.0, -hz + t), Vector3(x0 + t, top, hz - t), "brick")
		var side := Basis(Vector3.UP, PI * 0.5)
		for i in 9:
			var c := Vector3(x0 + t * 0.5 + xs * (t * 0.5 + 0.02), 5.6, -hz + 5.0 + i * 4.0)
			WornTrim.bx(k, Transform3D(side, c + Vector3(0, 1.0, 0)), Vector3(2.9, 2.0, 0.03), "glass_dark_pane")
			WornTrim.window(k, Transform3D(side, c), 3.0, 2.0, 0.08, "frame_steel", 3, 1, "glass", [0, 1, 2])
	# ceilings: acoustic tiles over the lounge, pressed plaster over the ballroom, bare slab over the throne; roof
	k.block(Vector3(tx, cy, -hz + t), Vector3(gx, cy + 0.3, hz - t), "ceiling_lounge")
	k.block(Vector3(gx, cy, -hz + t), Vector3(hx - t, cy + 0.3, hz - t), "ceiling_ball")
	k.block(Vector3(-hx + t, cy, -hz + t), Vector3(tx, cy + 0.3, hz - t), "ceiling_throne")
	k.block(Vector3(-hx, top - 0.3, -hz), Vector3(hx, top, hz), "roof")
	for s: float in [-1.0, 1.0]:
		k.block(Vector3(-hx, top, s * hz - 0.2), Vector3(hx, top + 0.8, s * hz + 0.2), "concrete", false)
		k.block(Vector3(s * hx - 0.2, top, -hz), Vector3(s * hx + 0.2, top + 0.8, hz), "concrete", false)
		for y: float in [4.95, 8.0]:   # bands between the storeys
			k.block(Vector3(-hx - 0.06, y, s * hz - 0.06), Vector3(hx + 0.06, y + 0.30, s * hz + 0.06), "concrete", false)
			k.block(Vector3(s * hx - 0.06, y, -hz), Vector3(s * hx + 0.06, y + 0.30, hz), "concrete", false)
	for u: Array in [[-25, -8, 4, 3], [10, 6, 5, 3], [32, -9, 3, 3]]:   # rooftop units
		WornTrim.bx(k, Transform3D(Basis(), Vector3(u[0], top + 0.95, u[1])), Vector3(u[2], 1.5, u[3]), "steel")
		WornTrim.bx(k, Transform3D(Basis(), Vector3(u[0], top + 0.12, u[1])), Vector3(float(u[2]) + 0.3, 0.24, float(u[3]) + 0.3), "concrete")
	# partitions with a doorway each; a wall skin of its own on either side
	var dh := float(b.inner_door_half_m)
	var h := float(b.door_h)
	for x: float in [tx, gx]:
		var out := "wall_throne" if x == tx else "wall_ball"
		for p: Array in [[-hz + t, -dh, 0.0], [dh, hz - t, 0.0], [-dh, dh, h]]:
			k.block(Vector3(x - 0.15, p[2], p[0]), Vector3(x + 0.15, cy, p[1]), "wall_lounge")
			var o := -0.16 if x == tx else 0.16
			k.block(Vector3(x + o - 0.01, p[2], p[0]), Vector3(x + o + 0.01, cy, p[1]), out, false)
		WornTrim.door_frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.05, 0)), dh * 2.0, h - 0.05, 0.36, "trim_wood", 0.14)
	# trim
	var gap_x := [[-2.1, 2.1]]
	WornTrim.room_trim(k, [tx + 0.15, -hz + t, gx - 0.15, hz - t], 0.05, cy, {"cove": "trim_dark", "cornice": "trim_dark", "gaps": {"n": gap_x, "s": gap_x, "w": [[-2.2, 2.2]], "e": [[-2.2, 2.2]]}})
	WornTrim.room_trim(k, [gx + 0.17, -hz + t, hx - t, hz - t], 0.05, cy, {"skirt": "trim_wood", "cornice": "trim_wood", "size": 2.4, "gaps": {"w": [[-2.2, 2.2]]}})
	WornTrim.room_trim(k, [-hx + t, -hz + t, tx - 0.17, hz - t], 0.05, cy, {"skirt": "trim_dark", "cornice": "trim_dark", "size": 1.4, "gaps": {"e": [[-2.2, 2.2]]}})
	WornTrim.wainscot(k, Vector2(gx + 0.17, -hz + t), Vector2(gx + 0.17, -dh - 0.2), 0.05, 1.25, "trim_wood", "panel_wood", 1.1)
	WornTrim.wainscot(k, Vector2(gx + 0.17, dh + 0.2), Vector2(gx + 0.17, hz - t), 0.05, 1.25, "trim_wood", "panel_wood", 1.1)
	WornTrim.wainscot(k, Vector2(hx - t, hz - t), Vector2(hx - t, -hz + t), 0.05, 1.25, "trim_wood", "panel_wood", 1.1)
	k.block(Vector3(hx - t - 0.02, 1.3, -hz + t), Vector3(hx - t, cy, hz - t), "wall_ball", false)
	k.block(Vector3(-hx + t, 0.0, -hz + t), Vector3(-hx + t + 0.02, cy, hz - t), "wall_throne", false)
	# structure: columns with tiled feet and a beam grid over the lounge, plaster coffers over the ballroom, joists over the throne
	for c: Vector2 in COLUMNS:
		var p := Vector3(c.x, 0.05, c.y)
		k.block(p + Vector3(-0.32, 0, -0.32), p + Vector3(0.32, cy, 0.32), "column")
		k.block(p + Vector3(-0.35, 0, -0.35), p + Vector3(0.35, 1.15, 0.35), "tile_teal", false)
		k.block(p + Vector3(-0.37, 1.15, -0.37), p + Vector3(0.37, 1.20, 0.37), "trim_dark", false)
	for x: float in [-20.0, -9.0, 4.0]:
		k.block(Vector3(x - 0.28, cy - 0.38, -hz + t), Vector3(x + 0.28, cy, hz - t), "column", false)
	WornTrim.beams(k, [gx + 0.17, -hz + t, hx - t, hz - t], cy, 5.0, Vector2(0.34, 0.24), "trim_wood")
	WornTrim.beams(k, [gx + 0.17, -hz + t, hx - t, hz - t], cy, 6.3, Vector2(0.30, 0.20), "trim_wood", false)
	WornTrim.joists(k, [-hx + t, -hz + t, tx - 0.15, hz - t], cy, 2.6, 0.34, "steel")
	WornTrim.duct(k, Vector3(-24.6, cy - 0.32, -hz + t + 0.1), Vector3(-24.6, cy - 0.32, hz - t - 0.1), 0.7, 0.42, "duct")
	WornTrim.duct(k, Vector3(-24.0, cy - 0.45, -15.2), Vector3(13.4, cy - 0.45, -15.2), 0.5, 0.34, "duct")
	WornTrim.pipe(k, PackedVector3Array([Vector3(13.5, cy - 0.15, -20.0), Vector3(13.5, cy - 0.15, 20.0)]), 0.05, "rust")
	WornTrim.pipe(k, PackedVector3Array([Vector3(13.3, cy - 0.12, -20.0), Vector3(13.3, cy - 0.12, 20.0)]), 0.03, "steel")


# One long facade (z0..z1 thick, outside towards zs) with ground and upper window strips, a centre door and a canopy.
static func _facade(k: LandmarkKit, b: Dictionary, z0: float, z1: float, hx: float, t: float, zs: float) -> void:
	var top := float(b.top_y)
	var wlo := float(b.window_lo)
	var whi := float(b.window_hi)
	var dw := float(b.door_half_m)
	var dh := float(b.door_h)
	var zm := (z0 + z1) * 0.5
	for side: float in [-1.0, 1.0]:
		var xa := minf(side * dw, side * hx)
		var xb := maxf(side * dw, side * hx)
		k.block(Vector3(xa, -2.0, z0), Vector3(xb, wlo, z1), "brick")
		k.block(Vector3(xa, whi, z0), Vector3(xb, 5.6, z1), "brick")
		k.block(Vector3(xa, 7.6, z0), Vector3(xb, top, z1), "brick")
		k.box_xf(Transform3D(Basis(), Vector3((xa + xb) * 0.5, 6.6, zm)), Vector3(xb - xa, 2.0, 0.1), "", true)
		var m := int((xb - xa) / 3.6)
		for i in m:
			var w := (xb - xa) / m
			var c := xa + w * (i + 0.5)
			WornTrim.window(k, Transform3D(Basis(), Vector3(c, 5.6, zm)), w - 0.3, 2.0, t, "frame_steel", 4, 1, "glass", [(i * 3) % 7])
			k.block(Vector3(c - w * 0.5, 5.6, z0), Vector3(c - w * 0.5 + 0.15, 7.6, z1), "brick")
			k.block(Vector3(c + w * 0.5 - 0.15, 5.6, z0), Vector3(c + w * 0.5, 7.6, z1), "brick")
		var n := int((xb - xa) / 3.0)
		for i in n:
			var p0 := xa + i * (xb - xa) / n
			var p1 := xa + (i + 1) * (xb - xa) / n
			k.block(Vector3(p0, wlo, z0), Vector3(p0 + 0.25, whi, z1), "brick")
			var c := Vector3((p0 + 0.25 + p1) * 0.5, wlo, zm)
			var w := p1 - p0 - 0.25
			k.box_xf(Transform3D(Basis(), c + Vector3(0, (whi - wlo) * 0.5, 0)), Vector3(w, whi - wlo, 0.1), "", true)
			var gone := [(i * 5) % 6, (i * 7 + 2) % 6] if i % 3 == 1 else ([(i * 5) % 11])
			WornTrim.window(k, Transform3D(Basis(), c), w, whi - wlo, t, "frame_steel", 3, 2, "glass", gone)
			if i % 3 == 1:
				WornTrim.boards(k, Transform3D(Basis(Vector3.UP, 0.0 if zs > 0.0 else PI), Vector3(c.x, wlo + 0.1, zm + zs * (t * 0.5 + 0.02))), w, whi - wlo - 0.2, 4, "wood", i + 3)
			elif i % 4 == 0 and absf(c.x) < 44.0:   # radiators under the windows, inside
				WornFurniture.radiator(k, Transform3D(Basis(), Vector3(c.x, 0.05, zm - zs * (t * 0.5 + 0.13))), 18, "radiator")
	k.block(Vector3(-dw, dh, z0), Vector3(dw, 5.6, z1), "brick")
	k.block(Vector3(-dw, 5.6, z0), Vector3(dw, top, z1), "brick")
	WornTrim.door_frame(k, Transform3D(Basis(), Vector3(0, 0.05, zm)), dw * 2.0, dh - 0.05, t, "frame_steel", 0.12)
	for s: float in [-1.0, 1.0]:   # the double doors stand open against the wall outside
		WornTrim.door_leaf(k, Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(s * (dw + 0.03), 0.05, zm + zs * (t * 0.5 + 0.06))), 1.75, dh - 0.12, zs * s * 176.0, "door_teal", "steel", "half_glass")
	# canopy on two posts, with a fascia
	var zc := zm + zs * 2.0
	k.box(Vector3(0, 3.35, zc), Vector3(7.0, 0.16, 3.6), "concrete", 0.0, false)
	k.box(Vector3(0, 3.36, zc + zs * 1.8), Vector3(7.1, 0.34, 0.08), "door_teal", 0.0, false)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 3.53, 3.36, zc), Vector3(0.08, 0.34, 3.6), "door_teal", 0.0, false)
		k.cylinder(Vector3(s * 3.1, 0.0, zc + zs * 1.4), 0.09, 3.3, "steel", 12, true)
