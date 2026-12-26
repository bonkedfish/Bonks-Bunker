# DecayMesh — D-138 generated decay meshes (built by the map import, and litter() also at runtime by InteriorMesh -
# so it lives under scripts/, which the game build includes; it was in tools/map_import/ until 2026-12-02), all vertex-coloured:
#   ivy()    a patch of climbing plant on a wall: vines wandering up from the foot with leaves along them, built in
#            the x/y plane facing +Z (yaw it to face out of the wall), base at y = 0.
#   weeds()  D-141 a line of weed tufts growing out of a pavement crack / edge along +X round the origin: tapered
#            blades leaning out of the crack plus a few flat rosette leaves, base at y = 0.
#   litter() a scatter of street litter lying on the ground round the origin: paper, cardboard, cans, bottles, bags.
#   rusted() a copy of a prop mesh with rust patches baked into the vertex colour (more low down), materials switched
#            to multiply by it - no textures, no extra passes.
# Numbers come from data/art/decay.json (props / rust). Depends on: nothing (FastNoiseLite for rust).
class_name DecayMesh
extends RefCounted


static func ivy(rng: RandomNumberGenerator, p: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := rng.randf_range(float(p.width_m[0]), float(p.width_m[1]))
	var h := rng.randf_range(float(p.height_m[0]), float(p.height_m[1]))
	var leaf := float(p.leaf_m)
	var cols: Array = p.colors
	var stem := _col(p.stem_color)
	for v in rng.randi_range(int(p.vines[0]), int(p.vines[1])):
		var x := rng.randf_range(-w * 0.5, w * 0.5)
		var top := h * rng.randf_range(0.55, 1.0)
		var prev := Vector3(x, 0.0, 0.03)
		while prev.y < top:
			var spread := float(p.spread) * (0.4 + prev.y / h)
			var nxt := Vector3(clampf(prev.x + rng.randf_range(-0.14, 0.14) * spread * 2.0, -w * 0.6, w * 0.6), prev.y + 0.22, 0.03)
			_strip(st, prev, nxt, 0.014, stem)
			for i in int(float(p.leaves_per_m) * 0.22 + rng.randf()):
				var c := prev.lerp(nxt, rng.randf()) + Vector3(rng.randf_range(-0.2, 0.2) * spread, 0.0, rng.randf_range(0.0, 0.09))
				var col := _col(cols[rng.randi_range(0, cols.size() - 1)]) * rng.randf_range(0.8, 1.15)
				var ls := leaf * rng.randf_range(0.6, 1.3)
				c.y = maxf(c.y, ls)  # no leaf below the foot of the wall
				_leaf(st, c, ls, rng.randf() * TAU, col)
			prev = nxt
	return st.commit()


static func weeds(rng: RandomNumberGenerator, p: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: Array = p.colors
	var length := rng.randf_range(float(p.length_m[0]), float(p.length_m[1]))
	for t in rng.randi_range(int(p.tufts[0]), int(p.tufts[1])):
		var base := Vector3(rng.randf_range(-length, length) * 0.5, 0.0, rng.randf_range(-0.02, 0.02))
		var h := rng.randf_range(float(p.height_m[0]), float(p.height_m[1]))
		var col := _col(cols[rng.randi_range(0, cols.size() - 1)]) * rng.randf_range(0.8, 1.15)
		for b in rng.randi_range(int(p.blades[0]), int(p.blades[1])):
			var a := rng.randf() * TAU
			var lean := Vector3(cos(a), 0.0, sin(a)) * h * rng.randf_range(0.15, 0.6)
			var bh := h * rng.randf_range(0.5, 1.0)
			var side := Vector3(-sin(a), 0.0, cos(a)) * float(p.blade_w_m) * 0.5
			var tip := base + lean + Vector3.UP * bh
			var n := (lean.normalized() + Vector3.UP).normalized()
			_tri(st, base - side, base + side, tip, col * 0.75, n)
		for l in rng.randi_range(0, 3):  # flat rosette leaves round the tuft
			var a := rng.randf() * TAU
			var s := float(p.leaf_m) * rng.randf_range(0.7, 1.2)
			var d := Vector3(cos(a), 0.0, sin(a))
			var r := Vector3(-d.z, 0.0, d.x)
			var c := base + Vector3.UP * 0.01
			_tri(st, c, c + d * s * 0.5 + r * s * 0.25 + Vector3.UP * s * 0.15, c + d * s, col, Vector3.UP)
			_tri(st, c, c + d * s, c + d * s * 0.5 - r * s * 0.25 + Vector3.UP * s * 0.15, col * 0.9, Vector3.UP)
	return st.commit()


static func litter(rng: RandomNumberGenerator, p: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mix: Dictionary = p.mix
	var total := 0.0
	for k: String in mix:
		total += float(mix[k])
	var r := float(p.radius_m)
	for i in rng.randi_range(int(p.pieces[0]), int(p.pieces[1])):
		var pick := rng.randf() * total
		var kind := "paper"
		for k: String in mix:
			pick -= float(mix[k])
			if pick <= 0.0:
				kind = k
				break
		var list: Array = p.colors[kind]
		var col := _col(list[rng.randi_range(0, list.size() - 1)]) * rng.randf_range(0.75, 1.1)
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var at := Vector3(cos(a) * d, 0.0, sin(a) * d)
		var yaw := rng.randf() * TAU
		match kind:
			"paper":
				_sheet(st, at + Vector3.UP * (0.01 + i * 0.001), rng.randf_range(0.1, 0.16), rng.randf_range(0.07, 0.11), yaw, rng.randf_range(0.0, 0.025), col)
			"cardboard":
				_sheet(st, at + Vector3.UP * (0.012 + i * 0.001), rng.randf_range(0.18, 0.32), rng.randf_range(0.14, 0.24), yaw, rng.randf_range(0.0, 0.04), col)
			"can":
				var upright := rng.randf() < 0.3
				_box(st, at + Vector3.UP * (0.06 if upright else 0.033), Vector3(0.033, 0.06, 0.033) if upright else Vector3(0.033, 0.033, 0.06), yaw, col)
			"bottle":
				_box(st, at + Vector3.UP * 0.035, Vector3(0.035, 0.035, 0.13), yaw, col)
			"bag":
				_box(st, at + Vector3.UP * 0.09, Vector3(rng.randf_range(0.14, 0.2), 0.09, rng.randf_range(0.12, 0.18)), yaw, col, 0.04, rng)
	st.generate_normals()
	return st.commit()


# Glob match of a prop id against rust.match; -1 = no rust for it.
static func rust_amount(rust: Dictionary, id: String) -> float:
	for pattern: String in rust.get("match", []):
		if id.match(pattern):
			return float(rust.amount.get(id, rust.amount.get("default", 0.35)))
	return -1.0


# A copy of `mesh` with rust baked into COLOR; `mats` caches the vertex-colour copies of each material.
static func rusted(mesh: ArrayMesh, amount: float, rust: Dictionary, salt: int, mats: Dictionary) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = salt
	noise.frequency = 1.0 / float(rust.scale_m)
	noise.fractal_octaves = 3
	var box := mesh.get_aabb()
	var rc := _col(rust.color)
	var dc := _col(rust.dark_color)
	var bias := float(rust.low_bias)
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var cols := PackedColorArray()
		cols.resize(verts.size())
		var old: Variant = arrays[Mesh.ARRAY_COLOR]
		for i in verts.size():
			var v := verts[i]
			var low := 1.0 - clampf((v.y - box.position.y) / maxf(box.size.y, 0.01), 0.0, 1.0)
			var n := noise.get_noise_3dv(v) * 0.5 + 0.5 + (low - 0.5) * bias
			var m := smoothstep(1.0 - amount, 1.0 - amount + 0.12, n)
			var c := Color.WHITE.lerp(rc.lerp(dc, clampf(noise.get_noise_3dv(v * 3.1) + 0.5, 0.0, 1.0)), m)
			cols[i] = c * (old[i] as Color) if old != null else c
		arrays[Mesh.ARRAY_COLOR] = cols
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := mesh.surface_get_material(s)
		if mat is BaseMaterial3D:
			if not mats.has(mat):
				var m2 := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				m2.vertex_color_use_as_albedo = true
				mats[mat] = m2
			out.surface_set_material(s, mats[mat])
		else:
			out.surface_set_material(s, mat)
	return out


# --- pieces ---------------------------------------------------------------------------

static func _col(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, n: Vector3) -> void:
	for v: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


static func _strip(st: SurfaceTool, a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var side := (b - a).cross(Vector3.BACK).normalized() * half_w
	_tri(st, a - side, b - side, b + side, col, Vector3.BACK)
	_tri(st, a - side, b + side, a + side, col, Vector3.BACK)


# A pointed leaf (4 corners) at c in the wall plane, tipped out a little.
static func _leaf(st: SurfaceTool, c: Vector3, s: float, angle: float, col: Color) -> void:
	var u := Vector3(sin(angle), cos(angle), 0.0)
	var r := Vector3(u.y, -u.x, 0.0)
	var tip := c + u * s + Vector3.BACK * s * 0.3
	var n := Vector3(0.0, 0.25, 1.0).normalized()
	_tri(st, tip, c + r * s * 0.5, c - u * s * 0.4, col, n)
	_tri(st, tip, c - u * s * 0.4, c - r * s * 0.5, col * 0.9, n)


# A flat sheet lying on the ground, one corner curled up.
static func _sheet(st: SurfaceTool, c: Vector3, hx: float, hz: float, yaw: float, curl: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var p := [c + b * Vector3(-hx, 0, -hz), c + b * Vector3(hx, 0, -hz), c + b * Vector3(hx, curl, hz), c + b * Vector3(-hx, 0, hz)]
	_tri(st, p[0], p[1], p[2], col, Vector3.UP)
	_tri(st, p[0], p[2], p[3], col, Vector3.UP)


# A small box (half size, yawed), corners jittered by `lumpy` (bags).
static func _box(st: SurfaceTool, c: Vector3, half: Vector3, yaw: float, col: Color, lumpy := 0.0, rng: RandomNumberGenerator = null) -> void:
	var b := Basis(Vector3.UP, yaw)
	var k: Array[Vector3] = []
	for i in 8:
		var v := Vector3(half.x * (1 if i & 1 else -1), half.y * (1 if i & 2 else -1), half.z * (1 if i & 4 else -1))
		if lumpy > 0.0 and rng:
			v += Vector3(rng.randf_range(-lumpy, lumpy), rng.randf_range(-lumpy, lumpy) * (1.0 if i & 2 else 0.0), rng.randf_range(-lumpy, lumpy))
		k.append(c + b * v)
	for f: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		_tri(st, k[f[0]], k[f[1]], k[f[2]], col, Vector3.UP)
		_tri(st, k[f[0]], k[f[2]], k[f[3]], col, Vector3.UP)
