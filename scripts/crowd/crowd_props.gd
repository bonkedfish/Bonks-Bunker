# CrowdProps - D-216 what background people hold (a tumbler, a bottle, a drink with a straw, a serving tray): small meshes built
# once from data/crowd/activities.json "props" and shared. Origin where the palm meets the thing, +Y up through it.
# Depends on: nothing.
class_name CrowdProps
extends RefCounted

static var _meshes := {}


static func mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		var d: Dictionary = CrowdClips.data().props.get(id, {})
		_meshes[id] = _build(d) if not d.is_empty() else null
	return _meshes[id]


static func node(id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(id)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2048
	mi.visibility_range_end = 18.0
	return mi


static func _build(d: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	var r := float(d.r)
	match str(d.kind):
		"glass":
			var h := float(d.h)
			var c: Array = d.fill
			var top := lerpf(float(d.r1), r, float(d.full))
			_ring(out, [[float(d.r1) * 0.92, 0.006], [top * 0.92, h * float(d.full)], [0.0, h * float(d.full)]], -h * 0.5, _mat(Color(c[0], c[1], c[2]), 0.1, 0.0, 0.25))
			_ring(out, [[0.0, 0.0], [float(d.r1), 0.0], [r, h], [r * 0.94, h]], -h * 0.5, _mat(Color(0.8, 0.88, 0.9, 0.28), 0.05))
			if bool(d.get("straw", false)):
				_ring(out, [[0.003, h * 0.3], [0.003, h * 1.35]], -h * 0.5, _mat(Color(0.95, 0.9, 0.8), 0.5), 6, Vector3(0.28, 0, 0.1))
		"bottle":
			var bh := float(d.h)
			var bc: Array = d.color
			_ring(out, [[0.0, 0.0], [r, 0.0], [r, bh * 0.58], [r * 0.42, bh * 0.78], [r * 0.4, bh], [0.0, bh]], -bh * 0.35, _mat(Color(bc[0], bc[1], bc[2]), 0.12))
			_ring(out, [[r * 1.02, bh * 0.16], [r * 1.02, bh * 0.5]], -bh * 0.35, _mat(Color(0.75, 0.66, 0.45), 0.8))
		"tray":
			_ring(out, [[0.0, 0.0], [r * 0.95, 0.0], [r, 0.018], [r * 0.95, 0.006], [0.0, 0.006]], 0.0, _mat(Color(0.42, 0.34, 0.2), 0.3, 0.8), 20)
			for k in 3:
				var at := Vector3(cos(k * 2.3) * r * 0.55, 0.006, sin(k * 2.3) * r * 0.55)
				_ring(out, [[0.026, 0.004], [0.03, 0.045], [0.0, 0.045]], 0.0, _mat(Color(0.8, 0.45, 0.1), 0.1, 0.0, 0.25), 10, Vector3.ZERO, at)
				_ring(out, [[0.0, 0.0], [0.03, 0.0], [0.034, 0.085]], 0.0, _mat(Color(0.8, 0.88, 0.9, 0.28), 0.05), 10, Vector3.ZERO, at)
	return out


# A surface turned about Y from [radius, height] points; tilt leans it (m per m), at moves it.
static func _ring(mesh_out: ArrayMesh, pts: Array, y0: float, m: Material, segs := 14, tilt := Vector3.ZERO, at := Vector3.ZERO) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in pts.size() - 1:
		for s in segs:
			var q: Array[Vector3] = []
			for e: Array in [[i, s], [i + 1, s], [i + 1, s + 1], [i, s + 1]]:
				var a := TAU * float(e[1]) / segs
				var y := float(pts[e[0]][1])
				q.append(at + tilt * y + Vector3(cos(a) * float(pts[e[0]][0]), y0 + y, sin(a) * float(pts[e[0]][0])))
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])
	st.generate_normals()
	st.set_material(m)
	st.commit(mesh_out)


static func _mat(c: Color, rough: float, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m
