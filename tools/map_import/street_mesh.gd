# StreetMesh — D-147 generated street furniture meshes for the map import (offline only), vertex-coloured, base at
# y = 0, front facing +Z: mailbox, stop sign, bus bench, parking meter, newspaper box. Each call builds one variant:
# a colour from the data, grime / rust darkening and an optional lean (lean_deg) so placed copies don't match.
# D-148 road pieces (flush with the road, front = +Z toward the curb / road): manhole cover, storm drain (grate +
# curb inlet), curb ramp (concrete wedge with a yellow warning pad).
# D-151 wind props (drawn with shaders/wind_motion.gdshader, so pivots sit at the origin): hanging blade sign, flag
# pole + flag cloth, ajar door panel.
# Numbers come from data/art/street_furniture.json "props". Depends on: InteriorMesh (_box).
class_name StreetMesh
extends RefCounted


static func build(gen: String, rng: RandomNumberGenerator, p: Dictionary, lean_deg: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized()
	var t := Transform3D(Basis(axis if axis.length() > 0.5 else Vector3.RIGHT, deg_to_rad(lean_deg)), Vector3.ZERO)
	var wear := rng.randf_range(float(p.wear[0]), float(p.wear[1]))
	var col := _worn(_pick(rng, p.colors), wear, rng)
	var metal := _worn(Color(0.42, 0.43, 0.44), wear, rng)
	var I := Transform3D()  # D-151 moving parts are never leaned (the wind shader pivots them)
	match gen:
		"mailbox":
			InteriorMesh._box(st, t, Vector3(0, 0.55, 0), Vector3(0.04, 0.55, 0.04), _worn(Color(0.36, 0.28, 0.2), wear, rng))
			InteriorMesh._box(st, t, Vector3(0, 1.18, 0), Vector3(0.1, 0.1, 0.24), col)
			InteriorMesh._box(st, t, Vector3(0, 1.3, 0), Vector3(0.075, 0.035, 0.24), col * 0.95)  # rounded-ish top
			if rng.randf() < 0.6:  # the red flag, up or down
				InteriorMesh._box(st, t, Vector3(0.11, 1.24 if rng.randf() < 0.5 else 1.14, 0.08), Vector3(0.008, 0.06, 0.02), Color(0.6, 0.1, 0.08))
		"stop_sign":
			InteriorMesh._box(st, t, Vector3(0, 1.1, 0), Vector3(0.03, 1.1, 0.03), metal)
			_octagon(st, t, Vector3(0, 2.1, 0.04), 0.38, Color(0.92, 0.92, 0.9) * (1.0 - wear * 0.3))
			_octagon(st, t, Vector3(0, 2.1, 0.045), 0.34, col)
		"bus_bench":
			for x: float in [-0.75, 0.75]:
				InteriorMesh._box(st, t, Vector3(x, 0.22, 0), Vector3(0.05, 0.22, 0.2), _worn(Color(0.55, 0.54, 0.5), wear, rng))
			for i in 3:  # seat slats
				InteriorMesh._box(st, t, Vector3(0, 0.46, -0.13 + i * 0.13), Vector3(0.9, 0.025, 0.05), col)
			for i in 3:  # back slats
				InteriorMesh._box(st, t, Vector3(0, 0.62 + i * 0.13, -0.24), Vector3(0.9, 0.05, 0.02), col * 0.92)
		"parking_meter":
			InteriorMesh._box(st, t, Vector3(0, 0.55, 0), Vector3(0.035, 0.55, 0.035), metal)
			InteriorMesh._box(st, t, Vector3(0, 1.25, 0), Vector3(0.09, 0.16, 0.07), col)
			InteriorMesh._box(st, t, Vector3(0, 1.3, 0.071), Vector3(0.05, 0.04, 0.002), Color(0.08, 0.09, 0.1))  # dial window
		"news_box":
			InteriorMesh._box(st, t, Vector3(0, 0.15, 0), Vector3(0.25, 0.15, 0.22), metal * 0.8)  # legs block
			InteriorMesh._box(st, t, Vector3(0, 0.68, 0), Vector3(0.26, 0.38, 0.23), col)
			InteriorMesh._box(st, t, Vector3(0, 0.78, 0.231), Vector3(0.18, 0.14, 0.003), Color(0.12, 0.13, 0.14))  # window
			InteriorMesh._box(st, t, Vector3(0, 1.07, 0), Vector3(0.27, 0.02, 0.24), col * 0.8)
		"manhole":
			_disc(st, Vector3(0, 0.012, 0), 0.34, 16, col)
			_disc(st, Vector3(0, 0.014, 0), 0.26, 16, col.lightened(0.12))
			_disc(st, Vector3(0, 0.016, 0), 0.1, 10, col)
		"storm_drain":
			InteriorMesh._box(st, Transform3D(), Vector3(0, 0.01, 0), Vector3(0.45, 0.01, 0.25), col * 0.6)
			for k in 7:  # grate bars
				InteriorMesh._box(st, Transform3D(), Vector3(-0.39 + k * 0.13, 0.022, 0), Vector3(0.025, 0.006, 0.24), col)
			InteriorMesh._box(st, Transform3D(), Vector3(0, 0.1, 0.27), Vector3(0.5, 0.06, 0.02), Color(0.03, 0.03, 0.03))  # curb inlet
		"curb_ramp":
			var c := col
			var y_hi := 0.17
			var quads := [[Vector3(-0.7, y_hi, -0.9), Vector3(0.7, y_hi, -0.9), Vector3(0.7, 0.005, 0.0), Vector3(-0.7, 0.005, 0.0)]]
			for q: Array in quads:
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(c)
					st.set_normal(Vector3(0, 0.98, 0.19))
					st.add_vertex(q[k])
			for sx: float in [-0.7, 0.7]:  # flared sides
				for v: Vector3 in [Vector3(sx, y_hi, -0.9), Vector3(sx, 0.0, -0.9), Vector3(sx, 0.0, 0.0)]:
					st.set_color(c * 0.85)
					st.set_normal(Vector3(signf(sx), 0, 0))
					st.add_vertex(v)
			var pad := Color(0.78, 0.62, 0.12).lerp(Color(0.4, 0.35, 0.2), wear)
			var pq := [Vector3(-0.5, 0.06, -0.6), Vector3(0.5, 0.06, -0.6), Vector3(0.5, 0.012, -0.05), Vector3(-0.5, 0.012, -0.05)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(pad)
				st.set_normal(Vector3(0, 0.98, 0.19))
				st.add_vertex(pq[k] + Vector3(0, 0.006, 0))
		"hanging_sign":  # D-151 a blade sign: wall plate + arm out along +Z at y = 0 (stays put), board hangs below (swings)
			InteriorMesh._box(st, I, Vector3(0, 0.0, 0.03), Vector3(0.05, 0.12, 0.03), metal)
			InteriorMesh._box(st, I, Vector3(0, 0.02, 0.45), Vector3(0.015, 0.015, 0.45), metal)
			for z: float in [0.18, 0.72]:  # chains / hooks
				InteriorMesh._box(st, I, Vector3(0, -0.07, z), Vector3(0.006, 0.07, 0.006), metal)
			InteriorMesh._box(st, I, Vector3(0, -0.42, 0.45), Vector3(0.025, 0.28, 0.4), col)
			InteriorMesh._box(st, I, Vector3(0, -0.42, 0.45), Vector3(0.028, 0.18, 0.28), _worn(_pick(rng, p.panel_colors), wear, rng))
		"flag_pole":  # D-151 pole only - the cloth is the separate "flag" prop at the top (it moves, the pole doesn't)
			InteriorMesh._box(st, t, Vector3(0, 3.0, 0), Vector3(0.04, 3.0, 0.04), metal)
			InteriorMesh._box(st, t, Vector3(0, 6.05, 0), Vector3(0.06, 0.05, 0.06), Color(0.6, 0.55, 0.3))
		"flag":  # D-151 cloth from the hoist at x = 0 out along +X, top edge at y = 0, in 10 strips so it can wave
			var fl := float(p.get("length_m", 1.5))
			var fh := float(p.get("height_m", 0.9))
			var stripes := int(p.get("stripes", 7))
			var canton := _worn(_pick(rng, p.panel_colors), wear, rng)
			var light := _worn(Color(0.85, 0.84, 0.8), wear, rng)
			for i in 10:
				var x0 := fl * i / 10.0
				var x1 := fl * (i + 1) / 10.0
				for j in stripes:
					var y0 := -fh * j / stripes
					var y1 := -fh * (j + 1) / stripes
					var c := col if j % 2 == 0 else light
					if x1 <= fl * 0.4 and j < stripes / 2 + 1:
						c = canton
					for v: Vector3 in [Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y1, 0)]:
						st.set_color(c)
						st.set_normal(Vector3.BACK)
						st.add_vertex(v)
		"door_panel":  # D-151 an ajar door: the panel runs from its hinge at x = 0 out along +X, base at y = 0
			var dw := float(p.get("width_m", 0.9))
			var dh := float(p.get("height_m", 2.05))
			InteriorMesh._box(st, I, Vector3(dw * 0.5, dh * 0.5, 0), Vector3(dw * 0.5, dh * 0.5, 0.022), col)
			InteriorMesh._box(st, I, Vector3(dw * 0.5, dh * 0.3, 0.024), Vector3(dw * 0.34, dh * 0.18, 0.004), col * 0.85)
			InteriorMesh._box(st, I, Vector3(dw * 0.5, dh * 0.72, 0.024), Vector3(dw * 0.34, dh * 0.18, 0.004), col * 0.85)
			InteriorMesh._box(st, I, Vector3(dw - 0.08, dh * 0.47, 0.04), Vector3(0.02, 0.02, 0.02), Color(0.6, 0.55, 0.35))
	return st.commit()


static func _disc(st: SurfaceTool, c: Vector3, r: float, n: int, col: Color) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for v: Vector3 in [c, c + Vector3(cos(a1), 0, sin(a1)) * r, c + Vector3(cos(a0), 0, sin(a0)) * r]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)


static func _octagon(st: SurfaceTool, t: Transform3D, c: Vector3, r: float, col: Color) -> void:
	var n := (t.basis * Vector3.BACK).normalized()
	for i in 8:
		var a0 := TAU * (i + 0.5) / 8.0
		var a1 := TAU * (i + 1.5) / 8.0
		for v: Vector3 in [c, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(t * v)
	for i in 8:  # back face so it isn't see-through from behind
		var a0 := TAU * (i + 0.5) / 8.0
		var a1 := TAU * (i + 1.5) / 8.0
		for v: Vector3 in [c - Vector3(0, 0, 0.004), c + Vector3(cos(a1) * r, sin(a1) * r, -0.004), c + Vector3(cos(a0) * r, sin(a0) * r, -0.004)]:
			st.set_color(Color(0.4, 0.41, 0.42))
			st.set_normal(-n)
			st.add_vertex(t * v)


static func _pick(rng: RandomNumberGenerator, list: Array) -> Color:
	var a: Array = list[rng.randi_range(0, list.size() - 1)]
	return Color(float(a[0]), float(a[1]), float(a[2]))


# Grime darkens, then a rust tint creeps in with wear.
static func _worn(c: Color, wear: float, rng: RandomNumberGenerator) -> Color:
	var g := c.darkened(wear * 0.35 * rng.randf_range(0.7, 1.1))
	return g.lerp(Color(0.36, 0.2, 0.1), wear * 0.25)
