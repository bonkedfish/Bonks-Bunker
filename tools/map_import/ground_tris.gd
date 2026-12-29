# GroundTris - D-214: finds what a map cell SHOWS as walkable ground and looks heights up in it. Kinds: "asphalt",
# "concrete", "gravel" (roads by surface), "sidewalk" (slabs and paths), "curb" (the 15 cm strips), "paint" (golf,
# parking, worn paths ...), "curb_ramp" (the concrete wedges at corners), "terrain" ("doorstep": PorchSteps.boxes).
# Used by solid_ground.gd (which makes all of it solid) and tests/ground_gap_test.gd (which checks it).
# Pure geometry on meshes, no rendering. Depends on: the node names build_cells gives a cell.
extends RefCounted

const GRID := 4.0          # m, buckets of the height lookup
const CURB_WIDTH := 0.3    # m, a Street_sidewalk strip narrower than this is a curb
const MIN_UP := 0.5        # normal.y of a face you can stand on (faces steeper than 60 deg are walls)

var tris := PackedVector3Array()   # 3 corners per triangle
var kinds := PackedStringArray()   # one per triangle
var _hash := {}                    # Vector2i -> PackedInt32Array of triangle numbers


# {kind: PackedVector3Array of up-facing triangles, wound like the terrain's} of a cell's streets, paint and curb ramps.
static func paving(cell: Node) -> Dictionary:
	var out := {}
	for n in cell.get_children():
		if not n is MeshInstance3D or (n as MeshInstance3D).mesh == null:
			continue
		var nm := str(n.name)
		if nm.begins_with("Street_"):
			_split(out, _corners((n as MeshInstance3D).mesh), nm.trim_prefix("Street_"))
		elif nm.begins_with("Paint_"):
			_split(out, _corners((n as MeshInstance3D).mesh), "paint")
	var clutter := cell.get_node_or_null("Clutter")
	if clutter:
		for n in clutter.get_children():
			if n is MultiMeshInstance3D and str(n.name).begins_with("curb_ramp_") and n.multimesh and n.multimesh.mesh:
				var flat := _corners(n.multimesh.mesh)
				for i in n.multimesh.instance_count:
					var xf: Transform3D = n.transform * instance_xf(n.multimesh, i)
					var moved := PackedVector3Array()
					for k in 6:  # the slope itself: the first quad of StreetMesh "curb_ramp"
						moved.append(xf * flat[k])
					_split(out, moved, "curb_ramp")
	return out


# As MultiMesh.get_instance_transform(), which answers "identity" for all of them when Godot runs --headless.
static func instance_xf(mm: MultiMesh, i: int) -> Transform3D:
	var b := mm.buffer
	var k := b.size() / mm.instance_count * i
	return Transform3D(Basis(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10])),
		Vector3(b[k + 3], b[k + 7], b[k + 11]))


static func terrain(cell: Node) -> PackedVector3Array:
	var out := {}
	var mi := cell.get_node_or_null("Terrain/Mesh") as MeshInstance3D
	if mi and mi.mesh:
		for s in mi.mesh.get_surface_count():
			_split(out, _corners(mi.mesh, s), "terrain")
	return out.get("terrain", PackedVector3Array())


static func _corners(mesh: Mesh, surface := 0) -> PackedVector3Array:
	if surface >= mesh.get_surface_count():
		return PackedVector3Array()
	var a := mesh.surface_get_arrays(surface)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if a[Mesh.ARRAY_INDEX] == null:
		return v
	var out := PackedVector3Array()
	for i: int in a[Mesh.ARRAY_INDEX]:
		out.append(v[i])
	return out


static func _split(out: Dictionary, v: PackedVector3Array, kind: String) -> void:
	for i in range(0, v.size() - 2, 3):
		var a := v[i]
		var b := v[i + 1]
		var c := v[i + 2]
		var n := (b - a).cross(c - a)
		if absf(n.y) < 0.0002 or absf(n.y) < n.length() * MIN_UP:
			continue
		var k := kind
		if kind == "sidewalk" and minf(minf(Vector2(b.x - a.x, b.z - a.z).length(), Vector2(c.x - b.x, c.z - b.z).length()),
				Vector2(a.x - c.x, a.z - c.z).length()) < CURB_WIDTH:
			k = "curb"
		if not out.has(k):
			out[k] = PackedVector3Array()
		out[k].append_array([a, c, b] if n.y > 0.0 else [a, b, c])  # wound like the terrain


# --- height lookup -------------------------------------------------------------------------------------------------

func add(v: PackedVector3Array, kind: String) -> void:
	for i in range(0, v.size() - 2, 3):
		var t := tris.size() / 3
		tris.append(v[i])
		tris.append(v[i + 1])
		tris.append(v[i + 2])
		kinds.append(kind)
		var lo := Vector2(minf(minf(v[i].x, v[i + 1].x), v[i + 2].x), minf(minf(v[i].z, v[i + 1].z), v[i + 2].z)) / GRID
		var hi := Vector2(maxf(maxf(v[i].x, v[i + 1].x), v[i + 2].x), maxf(maxf(v[i].z, v[i + 1].z), v[i + 2].z)) / GRID
		for gz in range(floori(lo.y), floori(hi.y) + 1):
			for gx in range(floori(lo.x), floori(hi.x) + 1):
				var k := Vector2i(gx, gz)
				if not _hash.has(k):
					_hash[k] = PackedInt32Array()
				_hash[k].append(t)


# Triangle numbers whose bucket covers (x, z).
func near(x: float, z: float) -> PackedInt32Array:
	return _hash.get(Vector2i(floori(x / GRID), floori(z / GRID)), PackedInt32Array())


# Height of triangle t at (x, z), NAN outside it.
func height_in(t: int, x: float, z: float) -> float:
	var a := tris[t * 3]
	var b := tris[t * 3 + 1]
	var c := tris[t * 3 + 2]
	var d := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
	if d == 0.0:
		return NAN
	var u := ((x - a.x) * (c.z - a.z) - (c.x - a.x) * (z - a.z)) / d
	var w := ((b.x - a.x) * (z - a.z) - (x - a.x) * (b.z - a.z)) / d
	if u < -0.0001 or w < -0.0001 or u + w > 1.0001:
		return NAN
	return a.y + u * (b.y - a.y) + w * (c.y - a.y)


# The highest surface at (x, z) that is not above `below`: [y, triangle number], or [-INF, -1].
func top(x: float, z: float, below := INF) -> Array:
	var y := -INF
	var hit := -1
	for t in near(x, z):
		var h := height_in(t, x, z)
		if h > y and h <= below:  # NAN compares false
			y = h
			hit = t
	return [y, hit]
