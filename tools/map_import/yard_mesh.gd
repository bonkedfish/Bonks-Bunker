# YardMesh — D-149 generated yard meshes for the map import (offline only), vertex-coloured, base at y = 0:
#   fence panels along +X centred on the origin (wood privacy, picket, chain-link), with an optional lean and a
#   missing board; and yard things: coiled hose, bike lying on its side, toys (ball, trike), kettle grill, folding
#   lawn chair, laundry line (two T-posts along +X with a line and a few clothes).
# Numbers come from data/art/yards.json "props". Depends on: InteriorMesh (_box).
class_name YardMesh
extends RefCounted


static func build(gen: String, rng: RandomNumberGenerator, p: Dictionary, lean_deg: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(lean_deg)), Vector3.ZERO)  # fences lean out of line
	var wear := rng.randf_range(float(p.wear[0]), float(p.wear[1]))
	var col := _worn(_pick(rng, p.colors), wear)
	var w := float(p.get("width_m", 2.4))
	match gen:
		"wood_fence":
			var gap := rng.randi_range(0, 9) if rng.randf() < float(p.get("gap_chance", 0.0)) else -1
			for k in 10:  # 10 boards of 0.24 m
				if k == gap:
					continue
				var bc := col * rng.randf_range(0.85, 1.08)
				var bh := 1.8 - (rng.randf_range(0.0, 0.25) if rng.randf() < 0.15 else 0.0)  # a few broken short
				InteriorMesh._box(st, t, Vector3(-w * 0.5 + 0.12 + k * 0.24, bh * 0.5, 0), Vector3(0.11, bh * 0.5, 0.012), bc)
			for y: float in [0.35, 1.45]:  # rails behind
				InteriorMesh._box(st, t, Vector3(0, y, -0.04), Vector3(w * 0.5, 0.04, 0.02), col * 0.8)
			InteriorMesh._box(st, t, Vector3(-w * 0.5, 0.95, -0.04), Vector3(0.045, 0.95, 0.045), col * 0.75)
		"picket":
			var gap := rng.randi_range(0, 11) if rng.randf() < float(p.get("gap_chance", 0.0)) else -1
			for k in 12:
				if k == gap:
					continue
				var x := -w * 0.5 + 0.1 + k * 0.2
				InteriorMesh._box(st, t, Vector3(x, 0.45, 0), Vector3(0.035, 0.45, 0.01), col)
				InteriorMesh._box(st, t, Vector3(x, 0.93, 0), Vector3(0.022, 0.03, 0.01), col)  # point
			for y: float in [0.25, 0.7]:
				InteriorMesh._box(st, t, Vector3(0, y, -0.025), Vector3(w * 0.5, 0.025, 0.012), col * 0.88)
			InteriorMesh._box(st, t, Vector3(-w * 0.5, 0.5, -0.03), Vector3(0.04, 0.5, 0.04), col * 0.85)
		"chain_link":
			var metal := _worn(Color(0.52, 0.53, 0.52), wear)
			InteriorMesh._box(st, t, Vector3(-w * 0.5, 0.65, 0), Vector3(0.025, 0.65, 0.025), metal)
			InteriorMesh._box(st, t, Vector3(0, 1.28, 0), Vector3(w * 0.5, 0.017, 0.017), metal)
			var sag := rng.randf_range(0.0, 0.25) if rng.randf() < float(p.get("gap_chance", 0.0)) else 0.0
			for k in 13:  # the mesh as a lattice of thin diagonal-ish strands (cheap stand-in for the weave)
				var x := -w * 0.5 + k * w / 12.0
				InteriorMesh._box(st, t, Vector3(x, 0.62 - sag * 0.5, 0.01), Vector3(0.004, 0.6 - sag * 0.5, 0.004), metal * 0.9)
			for y in 7:
				InteriorMesh._box(st, t, Vector3(0, 0.05 + y * 0.19, 0.01), Vector3(w * 0.5, 0.004, 0.004), metal * 0.9)
		"hose":
			for k in 4:  # coiled
				_ring(st, Vector3(0, 0.03 + k * 0.025, 0), 0.22 + k * 0.012, 0.014, col, 14)
		"bike":
			var lay := Transform3D(Basis(Vector3.BACK, PI * 0.5 - 0.12), Vector3(0, 0.05, 0))  # on its side
			for z: float in [-0.5, 0.5]:
				_ring_t(st, lay, Vector3(0, 0.35, z), 0.33, 0.02, Color(0.06, 0.06, 0.06), 16)
			InteriorMesh._box(st, lay, Vector3(0, 0.55, 0), Vector3(0.02, 0.025, 0.45), col)
			InteriorMesh._box(st, lay, Vector3(0, 0.45, -0.2), Vector3(0.02, 0.2, 0.02), col)
			InteriorMesh._box(st, lay, Vector3(0, 0.78, 0.4), Vector3(0.22, 0.015, 0.015), Color(0.15, 0.15, 0.15))
		"toy":
			if rng.randf() < 0.5:  # ball
				_ball(st, Vector3(0, 0.12, 0), 0.12, col)
			else:  # trike tipped over
				var tip := Transform3D(Basis(Vector3.BACK, 1.2), Vector3(0, 0.12, 0))
				for z: float in [-0.2, 0.2]:
					_ring_t(st, tip, Vector3(0.12, 0.1, z), 0.09, 0.015, Color(0.08, 0.08, 0.08), 10)
				_ring_t(st, tip, Vector3(-0.15, 0.16, 0), 0.15, 0.018, Color(0.08, 0.08, 0.08), 12)
				InteriorMesh._box(st, tip, Vector3(0, 0.25, 0), Vector3(0.18, 0.025, 0.04), col)
		"grill":
			_ball(st, Vector3(0, 0.75, 0), 0.28, col * 0.5)
			for a in 3:
				var d := Vector3(cos(a * TAU / 3.0), 0, sin(a * TAU / 3.0)) * 0.2
				InteriorMesh._box(st, Transform3D(), d + Vector3(0, 0.32, 0), Vector3(0.015, 0.32, 0.015), Color(0.2, 0.2, 0.2))
		"lawn_chair":
			var tilt := Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1)), Vector3.ZERO)
			for x: float in [-0.27, 0.27]:
				InteriorMesh._box(st, tilt, Vector3(x, 0.38, 0.0), Vector3(0.012, 0.38, 0.3), Color(0.7, 0.7, 0.68))
			for k in 5:
				InteriorMesh._box(st, tilt, Vector3(0, 0.38, -0.25 + k * 0.1), Vector3(0.27, 0.01, 0.035), col)
			for k in 4:
				InteriorMesh._box(st, tilt, Vector3(0, 0.5 + k * 0.11, -0.3), Vector3(0.27, 0.035, 0.01), col)
		"laundry_line":
			for x: float in [-2.0, 2.0]:
				InteriorMesh._box(st, Transform3D(), Vector3(x, 0.95, 0), Vector3(0.03, 0.95, 0.03), Color(0.5, 0.5, 0.48))
				InteriorMesh._box(st, Transform3D(), Vector3(x, 1.85, 0), Vector3(0.02, 0.02, 0.35), Color(0.5, 0.5, 0.48))
			for z: float in [-0.3, 0.3]:
				InteriorMesh._box(st, Transform3D(), Vector3(0, 1.84, z), Vector3(2.0, 0.004, 0.004), Color(0.75, 0.75, 0.72))
			var cloth: Array = p.cloth_colors
			for k in rng.randi_range(2, 5):
				var cc := _worn(_pick(rng, cloth), wear)
				var x := rng.randf_range(-1.6, 1.6)
				var hgt := rng.randf_range(0.35, 0.7)
				InteriorMesh._box(st, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), Vector3.ZERO),
					Vector3(x, 1.84 - hgt * 0.5, 0.3 if k % 2 == 0 else -0.3), Vector3(rng.randf_range(0.2, 0.4), hgt * 0.5, 0.006), cc)
		"tarp":  # D-151 a tarp tied along the top of a chain-link panel (top edge at y = top_m), in strips so it can billow
			var top := float(p.get("top_m", 1.25))
			var tw := float(p.get("width_m", 2.0))
			var th := rng.randf_range(0.7, 1.05)
			for i in 8:
				for j in 4:
					var x0 := -tw * 0.5 + tw * i / 8.0
					var x1 := -tw * 0.5 + tw * (i + 1) / 8.0
					var y0 := top - th * j / 4.0
					var y1 := top - th * (j + 1) / 4.0
					var c := col * (0.92 + 0.08 * sin(i * 1.7 + j))
					for v: Vector3 in [Vector3(x0, y0, 0.05), Vector3(x1, y0, 0.05), Vector3(x1, y1, 0.05), Vector3(x0, y0, 0.05), Vector3(x1, y1, 0.05), Vector3(x0, y1, 0.05)]:
						st.set_color(c)
						st.set_normal(Vector3.BACK)
						st.add_vertex(v)
	return st.commit()


static func _ring(st: SurfaceTool, c: Vector3, r: float, thick: float, col: Color, n: int) -> void:
	_ring_t(st, Transform3D(), c, r, thick, col, n, true)


# A ring of n short boxes: in the x/y plane (a wheel, normal +Z) or, with flat, in the x/z plane.
static func _ring_t(st: SurfaceTool, t: Transform3D, c: Vector3, r: float, thick: float, col: Color, n: int, flat := false) -> void:
	for i in n:
		var a := TAU * (i + 0.5) / n
		var seg := r * TAU / n * 0.55
		var at := c + (Vector3(cos(a), 0, sin(a)) if flat else Vector3(0, sin(a), cos(a))) * r
		var b := Basis(Vector3.UP, -a) if flat else Basis(Vector3.RIGHT, -a)
		InteriorMesh._box(st, t * Transform3D(b, at), Vector3.ZERO, Vector3(thick, thick, seg) if flat else Vector3(thick, thick, seg), col)


static func _ball(st: SurfaceTool, c: Vector3, r: float, col: Color) -> void:
	var rings := 5
	var segs := 8
	for i in rings:
		var a0 := PI * i / rings - PI * 0.5
		var a1 := PI * (i + 1) / rings - PI * 0.5
		for j in segs:
			var b0 := TAU * j / segs
			var b1 := TAU * (j + 1) / segs
			var q := [_sp(a0, b0), _sp(a0, b1), _sp(a1, b1), _sp(a1, b0)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.set_normal(q[k])
				st.add_vertex(c + (q[k] as Vector3) * r)


static func _sp(a: float, b: float) -> Vector3:
	return Vector3(cos(a) * cos(b), sin(a), cos(a) * sin(b))


static func _pick(rng: RandomNumberGenerator, list: Array) -> Color:
	var a: Array = list[rng.randi_range(0, list.size() - 1)]
	return Color(float(a[0]), float(a[1]), float(a[2]))


static func _worn(c: Color, wear: float) -> Color:
	return c.darkened(wear * 0.35).lerp(Color(0.4, 0.36, 0.3), wear * 0.25)
