# StoryMesh — D-150 generated props for the abandoned-story scenes (offline only), vertex-coloured, base at y = 0,
# front = +Z: a car door (swung open: the panel runs from its hinge at the origin back along -Z), suitcase, duffel
# bag, pile of clothes, sandbag wall, picnic blanket, picnic basket, plates + bottles, small tent (sagging), fire
# ring of stones with charred logs, sleeping bag, a sheet of paper (the note). Numbers: data/art/stories.json "props".
# Depends on: InteriorMesh (_box), YardMesh (_ball).
class_name StoryMesh
extends RefCounted


static func build(gen: String, rng: RandomNumberGenerator, p: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := _pick(rng, p.colors) * rng.randf_range(0.8, 1.05)
	var I := Transform3D()
	match gen:
		"car_door":
			InteriorMesh._box(st, I, Vector3(0, 0.75, -0.55), Vector3(0.04, 0.32, 0.55), col)
			InteriorMesh._box(st, I, Vector3(0, 1.2, -0.55), Vector3(0.015, 0.14, 0.5), Color(0.08, 0.1, 0.12))  # window frame
			InteriorMesh._box(st, I, Vector3(0.05, 0.78, -0.55), Vector3(0.01, 0.25, 0.48), Color(0.18, 0.16, 0.14))  # inner panel
		"suitcase":
			InteriorMesh._box(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.11, 0)), Vector3.ZERO, Vector3(0.3, 0.1, 0.22), col)
			InteriorMesh._box(st, I, Vector3(0, 0.22, 0), Vector3(0.08, 0.02, 0.015), Color(0.1, 0.1, 0.1))
		"duffel":
			for k in 3:
				YardMesh._ball(st, Vector3(-0.22 + k * 0.22, 0.14, 0), 0.15, col)
		"clothes":
			for k in rng.randi_range(4, 7):
				var c := _pick(rng, p.cloth_colors)
				InteriorMesh._box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(-0.4, 0.4), 0.01 + k * 0.012, rng.randf_range(-0.4, 0.4))),
					Vector3.ZERO, Vector3(rng.randf_range(0.18, 0.32), 0.008, rng.randf_range(0.14, 0.25)), c)
		"sandbags":
			for row in 3:
				for k in 4 - row:
					YardMesh._ball(st, Vector3(-0.75 + row * 0.25 + k * 0.5, 0.12 + row * 0.2, 0), 0.24, col * rng.randf_range(0.85, 1.05))
		"blanket":
			var check := _pick(rng, p.cloth_colors)
			for i in 4:
				for j in 4:
					var cc := col if (i + j) % 2 == 0 else check
					InteriorMesh._box(st, I, Vector3(-0.6 + i * 0.4, 0.008, -0.6 + j * 0.4), Vector3(0.2, 0.006, 0.2), cc)
		"basket":
			InteriorMesh._box(st, I, Vector3(0, 0.12, 0), Vector3(0.22, 0.12, 0.15), col)
			InteriorMesh._box(st, I, Vector3(0, 0.3, 0), Vector3(0.02, 0.06, 0.13), col * 0.8)
		"plates":
			for k in 3:
				var at := Vector3(rng.randf_range(-0.4, 0.4), 0.01, rng.randf_range(-0.4, 0.4))
				YardMesh._ring(st, at, 0.1, 0.012, Color(0.9, 0.9, 0.86), 10)
				InteriorMesh._box(st, I, at + Vector3(0, 0.005, 0), Vector3(0.07, 0.004, 0.07), Color(0.88, 0.88, 0.84))
			for k in 2:
				InteriorMesh._box(st, Transform3D(Basis(Vector3.BACK, PI * 0.5 if k == 0 else 0.0), Vector3(rng.randf_range(-0.5, 0.5), 0.04, rng.randf_range(-0.5, 0.5))),
					Vector3.ZERO, Vector3(0.035, 0.12, 0.035), Color(0.25, 0.4, 0.2) if k == 0 else Color(0.45, 0.28, 0.1))
		"tent":
			var sag := rng.randf_range(0.1, 0.5)
			for sx: float in [-1.0, 1.0]:
				var pts := [Vector3(sx * 0.9, 0.0, -1.0), Vector3(sx * 0.9, 0.0, 1.0), Vector3(0, 1.05 - sag, 1.0), Vector3(0, 1.05, -1.0)]
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(col * (0.9 if sx > 0 else 1.0))
					st.set_normal(Vector3(sx, 0.8, 0).normalized())
					st.add_vertex(pts[k])
		"fire_ring":
			for k in 9:
				var a := TAU * k / 9.0
				YardMesh._ball(st, Vector3(cos(a) * 0.45, 0.06, sin(a) * 0.45), 0.09, Color(0.42, 0.4, 0.37) * rng.randf_range(0.7, 1.0))
			for k in 3:
				InteriorMesh._box(st, Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(0, 0.05, 0)), Vector3.ZERO, Vector3(0.05, 0.05, 0.3), Color(0.06, 0.05, 0.045))
			InteriorMesh._box(st, I, Vector3(0, 0.01, 0), Vector3(0.32, 0.008, 0.32), Color(0.1, 0.09, 0.08))  # ash
		"sleeping_bag":
			InteriorMesh._box(st, I, Vector3(0, 0.06, 0), Vector3(0.38, 0.06, 0.95), col)
			YardMesh._ball(st, Vector3(0, 0.08, 0.9), 0.17, col * 0.85)
		"note":
			InteriorMesh._box(st, I, Vector3(0, 0, 0.003), Vector3(0.11, 0.14, 0.002), Color(0.9, 0.88, 0.8))
	return st.commit()


static func _pick(rng: RandomNumberGenerator, list: Array) -> Color:
	var a: Array = list[rng.randi_range(0, list.size() - 1)]
	return Color(float(a[0]), float(a[1]), float(a[2]))
