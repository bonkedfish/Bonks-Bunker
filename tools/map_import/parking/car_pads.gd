# CarPads - D-227: no car stands on bare grass because the map forgot its drive: a car parked at a house without a drive under it gets a worn gravel track from the street, one that no street is near a
# gravel patch (node "Street_carpad", the gravel streets' material, 3 cm over the ground, no body of its own, like Driveways). Cars that are meant to lie where they lie (crashed, on the lawn, story
# scenes, traffic) get none. Used by build_cells.gd, reskin_cars.gd and tests/lots_test.gd. Offline only. Depends on: ground_tris.gd, cell_tidy.gd, the car spots a cell remembers (car_reskin.gd).
extends RefCounted

const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const CarReskin := preload("res://tools/map_import/car_reskin.gd")
const Tidy := preload("res://tools/map_import/houses/cell_tidy.gd")
const NODE := "Street_carpad"
const HALF := 1.55
const STEP := 0.9
const MOST := 26.0
const PLACED := ["driveway", "parking"]   # the kinds of spot that need something under the wheels


# The parked cars of a finished cell: [{xf, place}] (place = what the spot nearest to it was for).
static func cars(root: Node3D) -> Array:
	var out: Array = []
	var holder := root.get_node_or_null("Clutter")
	var spots: Array = root.get_meta(CarReskin.SPOTS, [])
	for n in holder.get_children() if holder else []:
		if not str(n.name).begins_with("car_near_"):
			continue
		var at := (n as Node3D).transform.origin
		var best := 6.0
		var place := "?"
		for s: Dictionary in spots:
			var d := Vector2(s.at.x - at.x, s.at.z - at.z).length()
			if d < best:
				best = d
				place = str(s.place)
		out.append({"xf": (n as Node3D).transform, "place": place})
	return out


static func ground(root: Node3D) -> GroundTris:
	var look := GroundTris.new()
	look.add(GroundTris.terrain(root), "terrain")
	var paved := GroundTris.paving(root)
	for kind: String in paved:
		look.add(paved[kind], kind)
	return look


# How many of its four wheels stand on bare ground.
static func wheels_on_grass(look: GroundTris, xf: Transform3D) -> int:
	var n := 0
	for o: Vector3 in [Vector3(0.75, 0, 1.3), Vector3(-0.75, 0, 1.3), Vector3(0.75, 0, -1.3), Vector3(-0.75, 0, -1.3)]:
		var p := xf * o
		var hit := look.top(p.x, p.z)
		n += int(hit[1] >= 0 and look.kinds[hit[1]] == "terrain")
	return n


static func lay(root: Node3D, gravel: Material, plans: Array = []) -> int:
	var old := root.get_node_or_null(NODE)
	if old:
		root.remove_child(old)
		old.free()
	var look := ground(root)
	var tidy := Tidy.new(root, plans)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var own := place_lots()
	for c: Dictionary in cars(root):
		var at := Vector2(c.xf.origin.x, c.xf.origin.z)
		if not c.place in PLACED or wheels_on_grass(look, c.xf) == 0 or own.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, q)):
			continue
		var f := Vector2(c.xf.basis.z.x, c.xf.basis.z.z).normalized()
		var a := _to_street(look, tidy, at, f)
		var b := _to_street(look, tidy, at, -f)
		var dir := f if a <= b else -f
		_track(st, look, at, dir, minf(a, b) if minf(a, b) < MOST else 3.1, hash(Vector2i(at)))
		n += 1
	if n == 0:
		return 0
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = NODE
	mi.mesh = st.commit()
	mi.material_override = gravel
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.owner = root
	return n


# Metres from the car to the paving that way; INF when a house is in between or none comes.
static func _to_street(look: GroundTris, tidy: Tidy, at: Vector2, dir: Vector2) -> float:
	var t := 1.0
	while t < MOST:
		var p := at + dir * t
		var hit := look.top(p.x, p.y)
		if hit[1] < 0 or tidy.where(p)[0] != "":
			return INF
		if look.kinds[hit[1]] != "terrain":
			return t
		t += 0.3
	return INF


static func _track(st: SurfaceTool, look: GroundTris, at: Vector2, dir: Vector2, length: float, seed_: int) -> void:
	var side := dir.orthogonal()
	var rows: Array = []
	var n := maxi(3, ceili((length + 3.2) / STEP))
	for i in n + 1:
		var t := lerpf(-3.2, length + 0.1, float(i) / n)
		var row: Array = []
		for k in 5:
			var q := at + dir * t + side * (k - 2) * 0.5 * (HALF + 0.12 * sin(seed_ + t * 0.9))
			row.append(Vector3(q.x, look.top(q.x, q.y)[0] + 0.03, q.y))
		rows.append([row, t])
	st.set_color(Color(0.0, 0.0, HALF / 16.0, 1.0))
	st.set_normal(Vector3.UP)
	for i in n:
		for k in 4:
			var v := [rows[i][0][k], rows[i][0][k + 1], rows[i + 1][0][k + 1], rows[i + 1][0][k]]
			if v.any(func(p: Vector3) -> bool: return p.y < -1000.0):
				continue
			var up: bool = ((v[1] as Vector3) - v[0]).cross((v[2] as Vector3) - v[0]).y < 0.0
			for j: int in ([0, 1, 2, 0, 2, 3] if up else [0, 2, 1, 0, 3, 2]):
				st.set_uv(Vector2(v[j].x, v[j].z))
				st.set_uv2(Vector2(((k + int(j == 1 or j == 2)) - 2) * 0.5 * HALF, rows[i + int(j > 1)][1] + 100.0 + absi(seed_) % 50))
				st.add_vertex(v[j])


# The asphalt the places (tools/places) bring along, on the map.
static func place_lots() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://data/landmarks/places"):
		if not f.ends_with(".json"):
			continue
		for p: Dictionary in DataLoader.load_json("res://data/landmarks/places/" + f).get("places", {}).values():
			var a := deg_to_rad(float(p.rot))
			var o := Vector2(p.at[0], p.at[1])
			for t: Array in p.get("out", []):
				if str(t[0]) != "lot" or t.size() < 5:
					continue
				for q: Array in t[4].rects:
					var poly := PackedVector2Array()
					for v: Vector2 in [Vector2(q[0], q[1]), Vector2(q[2], q[1]), Vector2(q[2], q[3]), Vector2(q[0], q[3])]:
						poly.append(o + v.rotated(-a))
					out.append(poly)
	return out
