# Driveways - D-224: a concrete drive from every garage door to the street and a path from the front steps to the sidewalk, laid on the ground
# as it is drawn (node "Street_driveway", material of the concrete streets; 3 cm over the lawn, no collider of its own). They stop at walls and end
# at the road. Offline only. Used by build_cells.gd and house_swap.gd. Depends on: ground_tris.gd, cell_tidy.gd (what stands where).
extends RefCounted

const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const Tidy := preload("res://tools/map_import/houses/cell_tidy.gd")
const NODE := "Street_driveway"
const LIFT := 0.03
const STEP := 0.9
const MOST := 24.0


static func lay(root: Node3D, plans: Array, material: Material) -> int:
	var old := root.get_node_or_null(NODE)
	if old:
		root.remove_child(old)
		old.free()
	if plans.is_empty() or material == null:
		return 0
	var look := GroundTris.new()
	look.add(GroundTris.terrain(root), "terrain")
	var paved := GroundTris.paving(root)
	for kind: String in paved:
		look.add(paved[kind], kind)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tidy := Tidy.new(root, plans)
	var n := 0
	for p: Dictionary in plans:
		for d: Array in _starts(p):
			if _strip(st, look, tidy, p, d[0], d[1], d[2], d[3]):
				n += 1
	if n == 0:
		return 0
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = NODE
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.owner = root
	return n


# [start on the wall line (house frame), direction, half width, metres before it may be seen] of a house's drives and paths.
static func _starts(p: Dictionary) -> Array:
	var out: Array = []
	for w: Dictionary in p.get("walls", []):
		var doors: Array = w.holes.filter(func(h: Dictionary) -> bool: return h.kind == "garage")
		if not doors.is_empty():
			var lo := INF
			var hi := -INF
			for h: Dictionary in doors:
				lo = minf(lo, float(h.t) - float(h.w) * 0.5)
				hi = maxf(hi, float(h.t) + float(h.w) * 0.5)
			out.append([(w.a as Vector2) + (w.right as Vector2) * (lo + hi) * 0.5, w.out, (hi - lo) * 0.5 + 0.25, -0.15])
	if p.has("garage_door"):   # a detached one
		out.append([p.garage_door[0], Vector2(0, 1), float(p.garage_door[1]) + 0.2, -0.05])
	if p.has("path_from"):
		out.append([p.path_from[0], p.path_from[1], 0.55, float(p.path_from[2])])
	return out


static func _strip(st: SurfaceTool, look: GroundTris, tidy: Tidy, p: Dictionary, from: Vector2, dir: Vector2, half: float, begin: float) -> bool:
	var across := Vector2(dir.y, -dir.x)
	var world := func(t: float, z: float) -> Vector2:
		var q := from + across * t + dir * z
		return p.origin + p.right * q.x + p.out * q.y
	var rows: Array = []   # [points across, is it lawn]
	var z := begin
	var reached := false
	while z < MOST:
		var mid: Vector2 = world.call(0.0, z)
		var hit := look.top(mid.x, mid.y)
		if int(hit[1]) < 0:
			break
		var kind: String = look.kinds[hit[1]]
		if kind in ["asphalt", "concrete", "gravel", "lot", "lot_concrete", "curb", "curb_ramp"]:
			reached = true
			break
		if z > 1.0 and [-half, 0.0, half].any(func(t: float) -> bool: return tidy.where(world.call(t, z))[0] != ""):
			break
		var row: Array = []
		for t: float in [-half, 0.0, half]:
			var q: Vector2 = world.call(t, z)
			var y: float = look.top(q.x, q.y)[0]
			row.append(Vector3(q.x, (y if y > -1000.0 else float(hit[0])) + LIFT, q.y))
		rows.append([row, kind == "terrain", z])
		z += STEP
	if rows.size() < 3 or (not reached and z < MOST):
		return false
	st.set_color(Color(0.0, 0.0, clampf(half / 16.0, 0.0, 1.0), 0.0))
	for i in rows.size() - 1:
		if not rows[i][1]:
			continue
		for k in 2:
			var c := [rows[i][0][k], rows[i][0][k + 1], rows[i + 1][0][k + 1], rows[i + 1][0][k]]
			var n: Vector3 = (c[1] - c[0]).cross(c[3] - c[0]).normalized()
			var up := n if n.y > 0.0 else -n
			var ix := [0, 1, 2, 0, 2, 3] if (c[1] - c[0]).cross(c[2] - c[0]).dot(up) < 0.0 else [0, 2, 1, 0, 3, 2]
			for j: int in ix:
				var v: Vector3 = c[j]
				st.set_normal(up)
				st.set_uv(Vector2(v.x, v.z))
				st.set_uv2(Vector2(half * (float(k) - 1.0 + (1.0 if j == 1 or j == 2 else 0.0)), float(rows[i][2]) + (0.0 if j < 2 else STEP)))
				st.add_vertex(v)
	return true
