# CarReskin - D-225: takes everything that belonged to the old cars out of one finished cell: the car models of D-116 with their worn copies, the loose doors of D-150,
# the raised trunk lids of D-163 (two triangles each in a roof mesh), the vines and spilled boxes at them, and their colliders. What it finds is noted on the cell
# (meta "old_cars"), so the new cars can be planted again from the same spots at any time. Offline only. Depends on: road_lines.gd, BuildingLooks.rand01 (which car had a lid).
extends RefCounted

const META := "car_look"
const SPOTS := "old_cars"
const VERSION := 1
const LID := Color(0.3, 0.29, 0.27)   # clutter.json vehicle_wear.lid_color of D-163
const LID_SHARE := 0.12               # its trunk_chance
const CRASHED := ["car_crashed_car", "car_crashed_truck"]
const NEW := ["car_near_", "car_mid_", "car_far_", "car_shade_"]
const SPILLS := ["cardboard_box_", "litter_heap_", "litter_paper_"]

var roads: RefCounted
var n := {"cars": 0, "doors": 0, "lids": 0, "vines": 0, "spills": 0, "colliders": 0, "tarps_before": 0, "tarps": 0}


func _init(road_lines: RefCounted) -> void:
	roads = road_lines


# The spots of a cell for CarPlanter; the old things are gone afterwards. Works on a cell that was done before too (its new cars go, the noted spots come back).
func gather(root: Node3D) -> Array:
	var holder := root.get_node_or_null("Clutter")
	if holder == null:
		return []
	_new_away(holder)
	if root.has_meta(SPOTS):
		return root.get_meta(SPOTS)
	var spots: Array = []
	var cars: Array = []   # [Transform3D, size]
	var doors: Array = []
	for c in holder.get_children():
		var m := c as MultiMeshInstance3D
		if m == null or m.multimesh == null:
			continue
		var name := str(m.name)
		if name.begins_with("car_") or name.begins_with("car|"):
			var kind := "_".join(name.split("_").slice(0, -3))
			var box := m.multimesh.mesh.get_aabb() if m.multimesh.mesh else AABB(Vector3(-0.95, 0, -2.4), Vector3(1.9, 1.5, 4.8))
			for xf in instances(m):
				cars.append([xf, box])
				spots.append(_spot(xf, kind))
				n.cars += 1
		elif name.begins_with("story_car_door"):
			for xf in instances(m):
				doors.append(xf.origin)
				n.doors += 1
		else:
			continue
		holder.remove_child(m)
		m.free()
	var tarps := _tarps(root, holder)
	for d: Vector3 in doors:  # the car between two loose doors is a story: it gets doors that are really open
		var best: Dictionary = {}
		for s: Dictionary in spots:
			if (s.at as Vector3).distance_to(d) < 2.5 and (best.is_empty() or (s.at as Vector3).distance_to(d) < (best.at as Vector3).distance_to(d)):
				best = s
		if not best.is_empty():
			best.place = "story"
	_colliders(holder.get_node_or_null("Colliders"), cars + tarps)
	if not cars.is_empty():
		_beside(root, holder, cars)
		_lids(root, cars)
	root.set_meta(SPOTS, spots)
	return spots


static func instances(m: MultiMeshInstance3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var buf := m.multimesh.buffer
	var step: int = buf.size() / maxi(m.multimesh.instance_count, 1)
	for i in (m.multimesh.instance_count if step >= 12 else 0):
		var k := i * step
		if absf(buf[k]) + absf(buf[k + 1]) + absf(buf[k + 2]) < 0.05:
			continue  # shrunk to nothing earlier
		out.append(m.transform * Transform3D(Basis(Vector3(buf[k], buf[k + 4], buf[k + 8]), Vector3(buf[k + 1], buf[k + 5], buf[k + 9]), Vector3(buf[k + 2], buf[k + 6], buf[k + 10])),
			Vector3(buf[k + 3], buf[k + 7], buf[k + 11])))
	return out


# What kind of place an old car stood in, told by the roads.
func _spot(xf: Transform3D, kind: String) -> Dictionary:
	var p := Vector2(xf.origin.x, xf.origin.z)
	var f := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
	var place := "driveway"
	var way: Dictionary = roads.at(p, 0.3)
	if not way.is_empty() and str(way.kind) != "service":
		place = "crashed" if kind in CRASHED else "traffic"
	else:
		for r: float in [2.0, 4.0, 6.0]:  # stalls lie beside a parking aisle
			for a in 8:
				var near: Dictionary = roads.at(p + Vector2.from_angle(a * TAU / 8.0) * r, 0.0)
				if not near.is_empty() and str(near.kind) == "service":
					place = "parking"
		if place == "driveway" and not way.is_empty():
			place = "parking"
	return {"at": xf.origin, "yaw": atan2(f.x, f.y), "place": place, "flat": false}


func _new_away(holder: Node) -> void:
	for c in holder.get_children():
		if NEW.any(func(s: String) -> bool: return str(c.name).begins_with(s)):
			holder.remove_child(c)
			c.free()
	var body := holder.get_node_or_null("Colliders")
	if body:
		for c in body.get_children():
			if str(c.name).begins_with("car_box_"):
				body.remove_child(c)
				c.free()


# One tall box round each old car.
func _colliders(body: Node, cars: Array) -> void:
	if body == null:
		return
	for c in body.get_children():
		var s := c as CollisionShape3D
		if s == null or not s.shape is BoxShape3D:
			continue
		var size: Vector3 = (s.shape as BoxShape3D).size
		if size.x * size.y * size.z < 3.0:
			continue
		for car: Array in cars:
			var xf: Transform3D = car[0]
			var mid := xf * (car[1] as AABB).get_center()
			if Vector2(mid.x - s.position.x, mid.z - s.position.z).length() < 0.6:
				body.remove_child(s)
				s.free()
				n.colliders += 1
				break


# Cars under a tarp stay as they are, but only half of them. Returns those that went.
func _tarps(root: Node3D, holder: Node) -> Array:
	var gone: Array = []
	for c in holder.get_children():
		var m := c as MultiMeshInstance3D
		if m == null or m.multimesh == null or not str(m.name).begins_with("covered_car"):
			continue
		var all := instances(m)
		var stay: Array[Transform3D] = []
		for xf in all:
			if absi(hash(Vector2i(roundi(xf.origin.x), roundi(xf.origin.z)))) % 100 < 50:
				stay.append(xf)
			else:
				gone.append([xf, m.multimesh.mesh.get_aabb() if m.multimesh.mesh else AABB(Vector3(-0.95, 0, -2.4), Vector3(1.9, 1.5, 4.8))])
		n.tarps_before += all.size()
		n.tarps += stay.size()
		if stay.size() < all.size():
			_only(m, stay)
	var loot := root.get_node_or_null("LootSpots")
	for g: Array in gone:
		for l: Node3D in (loot.get_children() if loot else []):
			if str(l.get("loot_table")) == "car_trunk" and Vector2(l.position.x - g[0].origin.x, l.position.z - g[0].origin.z).length() < 1.2:
				loot.remove_child(l)
				l.free()
	return gone


# Leaves only these instances in a node; the node goes when there are none.
static func _only(m: MultiMeshInstance3D, stay: Array[Transform3D]) -> void:
	if stay.is_empty():
		m.get_parent().remove_child(m)
		m.free()
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m.multimesh.mesh
	mm.instance_count = stay.size()
	var buf := PackedFloat32Array()
	for xf in stay:
		var t := m.transform.affine_inverse() * xf
		buf.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
	mm.buffer = buf
	m.multimesh = mm


# Vines that climbed a car, boxes and litter spilled behind an open trunk.
func _beside(root: Node3D, holder: Node, cars: Array) -> void:
	var taken: Array[Vector3] = []
	var loot: Array = root.get_node("LootSpots").get_children() if root.has_node("LootSpots") else []
	for c in holder.get_children():
		var m := c as MultiMeshInstance3D
		if m == null or m.multimesh == null:
			continue
		var name := str(m.name)
		var vine := name.begins_with("vine_stub_")
		if not vine and not SPILLS.any(func(s: String) -> bool: return name.begins_with(s)):
			continue
		var all := instances(m)
		var stay: Array[Transform3D] = []
		for xf in all:
			var gone := false
			for car: Array in cars:
				var q: Vector3 = (car[0] as Transform3D).affine_inverse() * xf.origin
				var half: Vector3 = (car[1] as AABB).size * 0.5
				if vine:
					gone = absf(q.x) < half.x + 0.25 and absf(q.z) < half.z + 0.2
				else:
					var at := Vector2((car[0] as Transform3D).origin.x, (car[0] as Transform3D).origin.z)
					gone = q.z < -half.z - 0.3 and q.z > -half.z - 2.0 and absf(q.x) < 1.15 and BuildingLooks.rand01(at, 171) < LID_SHARE \
						and not loot.any(func(l: Node3D) -> bool: return l.position.distance_to(xf.origin) < 0.6)
				if gone:
					break
			if gone:
				n["vines" if vine else "spills"] += 1
				taken.append(xf.origin)
			else:
				stay.append(xf)
		if stay.size() < all.size():
			_only(m, stay)
	var body := holder.get_node_or_null("Colliders")
	if body == null or taken.is_empty():
		return
	for c in body.get_children():
		for t in taken:
			if c is CollisionShape3D and Vector2(c.position.x - t.x, c.position.z - t.z).length() < 0.05 and absf(c.position.y - t.y) < 1.2:
				body.remove_child(c)
				c.free()
				n.colliders += 1
				break


# The raised lids: triangles of the lid's own colour above a car's tail, in the mesh of the flat roofs.
func _lids(root: Node3D, cars: Array) -> void:
	for node in root.find_children("Roofs*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.mesh is ArrayMesh:
			continue
		var out := ArrayMesh.new()
		var changed := false
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var kept := _without_lids(a, cars)
			changed = changed or not kept.is_empty()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kept if not kept.is_empty() else a)
			out.surface_set_material(s, mi.mesh.surface_get_material(s))
		if changed:
			mi.mesh = out


func _without_lids(a: Array, cars: Array) -> Array:
	if a[Mesh.ARRAY_COLOR] == null or a[Mesh.ARRAY_VERTEX] == null:
		return []
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(v.size())
		for i in v.size():
			idx[i] = i
	var keep := PackedInt32Array()
	var gone := 0
	for t in range(0, idx.size() - 2, 3):
		var c := col[idx[t]]
		var lid := false
		if absf(c.r - LID.r) < 0.012 and absf(c.g - LID.g) < 0.012 and absf(c.b - LID.b) < 0.012:
			var mid := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
			for car: Array in cars:
				var o: Vector3 = (car[0] as Transform3D).origin
				if Vector2(mid.x - o.x, mid.z - o.z).length() < 3.6 and absf(mid.y - o.y) < 3.0:
					lid = true
					break
		if lid:
			gone += 1
		else:
			keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	if gone == 0:
		return []
	n.lids += gone / 2
	a[Mesh.ARRAY_INDEX] = keep
	return a
