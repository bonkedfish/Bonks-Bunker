# InteriorMesh — D-144 one merged, vertex-coloured mesh of interior mess for a building: litter scatters
# (DecayMesh.litter), cardboard boxes, fallen chairs / tables / shelves and fallen ceiling slabs, each from a few
# boxes at any orientation. One draw call per building. Built once at load, presentation only.
# Depends on: DecayMesh (litter).
class_name InteriorMesh
extends RefCounted


# items: Array of [kind, Transform3D]; cfg = interiors.json (clutter / litter). Returns null if nothing to draw.
static func build(items: Array, rng: RandomNumberGenerator, cfg: Dictionary) -> ArrayMesh:
	if items.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c: Dictionary = cfg.clutter
	for it: Array in items:
		var t: Transform3D = it[1]
		var wood := _pick(rng, c.wood)
		match str(it[0]):
			"litter":
				st.append_from(DecayMesh.litter(rng, cfg.litter), 0, t)
			"box":
				var s := Vector3(rng.randf_range(0.2, 0.35), rng.randf_range(0.15, 0.3), rng.randf_range(0.2, 0.4))
				_box(st, t, Vector3(0, s.y, 0), s, _pick(rng, c.cardboard))
			"chair":  # lying on its back
				var tt := t * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.22, 0))
				_box(st, tt, Vector3(0, 0.45, 0), Vector3(0.22, 0.025, 0.22), wood)
				_box(st, tt, Vector3(0, 0.75, -0.2), Vector3(0.22, 0.3, 0.02), wood)
				for lx: float in [-0.19, 0.19]:
					for lz: float in [-0.19, 0.19]:
						_box(st, tt, Vector3(lx, 0.22, lz), Vector3(0.02, 0.22, 0.02), wood * 0.85)
			"table":  # on its side
				var tt := t * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.38, 0.0, 0))
				_box(st, tt, Vector3(0, 0.74, 0), Vector3(0.45, 0.025, 0.7), wood)
				for lx: float in [-0.4, 0.4]:
					for lz: float in [-0.62, 0.62]:
						_box(st, tt, Vector3(lx, 0.36, lz), Vector3(0.03, 0.36, 0.03), wood * 0.85)
			"shelf":  # toppled forward, face down
				var tt := t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.16, 0))
				_box(st, tt, Vector3(0, 0.9, 0), Vector3(0.45, 0.9, 0.015), wood * 0.9)
				for sx: float in [-0.44, 0.44]:
					_box(st, tt, Vector3(sx, 0.9, 0.15), Vector3(0.015, 0.9, 0.15), wood)
			"slab":  # a fallen piece of ceiling
				var s := Vector3(rng.randf_range(0.3, 0.7), 0.012, rng.randf_range(0.3, 0.6))
				_box(st, t * Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), Vector3.ZERO), Vector3(0, 0.03, 0), s, _pick(rng, c.plaster))
	return st.commit()


static func _pick(rng: RandomNumberGenerator, list: Array) -> Color:
	var a: Array = list[rng.randi_range(0, list.size() - 1)]
	return Color(float(a[0]), float(a[1]), float(a[2])) * rng.randf_range(0.85, 1.1)


# A box centred at `centre` (local to t) with half extents `half`.
static func _box(st: SurfaceTool, t: Transform3D, centre: Vector3, half: Vector3, col: Color) -> void:
	for axis in 3:
		for sgn: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := n.cross(u)
			var c := centre + n * half[axis]
			var hu := u * half[(axis + 1) % 3]
			var hv := v * half[(axis + 2) % 3]
			var p := [c - hu - hv, c + hu - hv, c + hu + hv, c - hu + hv]
			var wn := (t.basis * n).normalized()
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col * (0.85 + 0.15 * absf(wn.y)))
				st.set_normal(wn)
				st.add_vertex(t * (p[i] as Vector3))
