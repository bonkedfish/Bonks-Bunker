# CarPlanter - D-225: puts the abandoned cars into one map cell: out of all the spots the import finds (jams, stalls, driveways, lawns, pile-ups) about half stay, no two alike
# side by side, each on its wheels on the ground, in nobody's way: not in a house, fence, tree or another car, and with a lane left for a motorcycle.
# Same work for a fresh build (build_cells.gd) and for finished cells (reskin_cars.tscn); the same spots always give the same cars. Offline only.
# A spot = {at: Vector3 on the ground, yaw, place ("traffic" / "parking" / "driveway" / "lawn" / "crashed" / "story"), flat: bool}.
# Depends on: CarFleet, road_lines.gd (which road is here), a private physics space made from the cell's own colliders.
extends RefCounted

const GROUND := ["Terrain", "Paving", "Bridges"]
const TRIES := 9

var roads: RefCounted   # RoadLines
var paving: RefCounted  # GroundTris of the paving that has no body yet (a fresh cell), or null (D-227 N)
var n := {"spots": 0, "cars": 0, "no_room": 0, "lane": 0, "slope": 0, "trailers": 0, "loot_before": 0, "loot": 0}
var bodies := {}        # how many of each body and state, for the log
var _space: RID
var _rids: Array[RID] = []
var _keep: Array[Resource] = []
var _state: PhysicsDirectSpaceState3D
var _placed: Array = []  # [Vector2, body, paint]
var _lanes := {}         # way id -> [[along from, to, across from, to]]
var _root: Node3D
var _cars: StaticBody3D
var _count := 0


func _init(road_lines: RefCounted) -> void:
	roads = road_lines


# Fills the cell. spots as above. Returns how many cars stand there now.
func plant(root: Node3D, spots: Array) -> int:
	_root = root
	_placed.clear()
	_lanes.clear()
	_count = 0
	var holder := root.get_node_or_null("Clutter") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Clutter"
		root.add_child(holder)
		holder.owner = root
	_cars = holder.get_node_or_null("Colliders") as StaticBody3D
	if _cars == null:
		_cars = StaticBody3D.new()
		_cars.name = "Colliders"
		holder.add_child(_cars)
		_cars.owner = root
	_open_space()
	var loot := _trunks()
	n.loot_before += loot.size()
	n.spots += spots.size()
	for s: Dictionary in choose(spots, loot):
		var trunk: Node3D = _trunk_at(loot, s.at)
		if _car(holder, s, trunk):
			loot.erase(trunk)
			n.loot += int(trunk != null)
	for t: Node3D in loot:  # its car is gone
		t.get_parent().remove_child(t)
		t.free()
	_close_space()
	n.cars += _count
	return _count


# ---- which spots stay
static func _hash(at: Vector3, salt: int) -> float:
	return float(absi(hash(Vector3i(roundi(at.x * 4.0), roundi(at.z * 4.0), salt))) % 10007) / 10007.0


func choose(spots: Array, loot: Array) -> Array:
	var t: Dictionary = CarFleet.data().thin
	var out: Array = []
	var left: Array = []
	for s: Dictionary in spots:
		if s.place == "story":
			out.append(s)
		else:
			left.append(s)
	while not left.is_empty():
		var group: Array = [left.pop_back()]
		var i := 0
		while i < group.size():
			for k in range(left.size() - 1, -1, -1):
				if left[k].place == group[i].place and (left[k].at as Vector3).distance_to(group[i].at) < float(t.group_m):
					group.append(left[k])
					left.remove_at(k)
			i += 1
		var rank := func(s: Dictionary) -> float: return _hash(s.at, 225) - (0.2 if _trunk_at(loot, s.at) else 0.0) - (0.5 if s.place == "crashed" else 0.0)
		group.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank.call(a) < rank.call(b))
		var want := group.size() * float(t.get(str(group[0].place), 0.5))
		var keep := int(want) + int(_hash(group[0].at, 7) < fmod(want, 1.0))
		if group[0].place == "traffic":
			keep = mini(keep, int(t.group_max))
		var got: Array = []
		for s: Dictionary in group:
			if got.size() >= keep:
				break
			var beside := got.filter(func(o: Dictionary) -> bool: return (o.at as Vector3).distance_to(s.at) < 3.4).size()
			if s.place != "parking" or beside < 2:  # no long rows
				got.append(s)
		out.append_array(got)
	return out


# ---- one car
func _car(holder: Node3D, s: Dictionary, trunk: Node3D) -> bool:
	var at: Vector3 = s.at
	var t: Dictionary = CarFleet.data().thin
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(at.x * 10.0), roundi(at.z * 10.0), 225])
	var p := Vector2(at.x, at.z)
	var road: Dictionary = roads.at(p)
	var place := str(s.place)
	if p.length() > float(t.rural_m) and place in ["driveway", "parking", "lawn"]:
		place = "farm"
	var why := "no_room"
	for i in TRIES:
		var near_b: Array = []
		var near_p: Array = []
		for o: Array in _placed:
			var d := p.distance_to(o[0])
			if d < float(t.apart_same_body_m):
				near_b.append(o[1])
			if d < float(t.apart_same_paint_m):
				near_p.append(o[2])
		var longest := 5.75 if place in ["driveway", "lawn"] or i > 3 else (99.0 if not road.is_empty() or place == "farm" else 7.5)
		var look := CarFleet.pick(place, rng, near_b, near_p, 4.9 if i > 6 else longest, "flat" if s.get("flat", false) and i < 3 else "")
		if look.is_empty():
			continue
		if look.body == "semi_88" and not str(road.get("kind", "")) in ["motorway", "trunk", "primary", "secondary"]:
			continue
		var yaw := float(s.yaw)
		var q := at
		if not road.is_empty() and i % 3 == 2:  # over to the kerb
			q = _to_kerb(at, yaw, road, CarFleet.size(look.key))
		var xf := _stand(q, yaw, look.key)
		if xf == Transform3D():
			why = "slope"
			continue
		var clear := 0.9 if look.state == "doors" else 0.12
		if _hits(look.key, xf, clear if road.is_empty() else 0.1):
			why = "no_room"
			continue
		if not road.is_empty() and not _lane_left(road, xf, CarFleet.size(look.key), float(t.lane_m)):
			why = "lane"
			continue
		_put(holder, look, xf, road)
		if trunk:
			var b := CarFleet.size(look.key)
			trunk.transform = Transform3D(Basis(Vector3.UP, yaw), xf.origin - Vector3.UP * 0.05)
			trunk.set("size", Vector3(b.x + 0.35, minf(b.y, 2.0) + 0.15, b.z + 0.1))
		if look.body == "semi_88" and rng.randf() < float(t.trailer_chance):
			_trailer(holder, xf, yaw + rng.randf_range(-0.12, 0.12), rng, road, float(t.lane_m))
		return true
	n[why] += 1
	return false


func _put(holder: Node3D, look: Dictionary, xf: Transform3D, road: Dictionary) -> void:
	var label := str(_count)
	for m in CarFleet.nodes(look, xf, label):
		holder.add_child(m)
		m.owner = _root
	var rid := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(rid, PhysicsServer3D.BODY_MODE_STATIC)
	for c in CarFleet.colliders(look.key, xf, label):
		_cars.add_child(c)
		c.owner = _root
		PhysicsServer3D.body_add_shape(rid, c.shape.get_rid(), c.transform)
	PhysicsServer3D.body_set_collision_layer(rid, 2)
	PhysicsServer3D.body_set_space(rid, _space)
	_rids.append(rid)
	_placed.append([Vector2(xf.origin.x, xf.origin.z), look.body, look.paint])
	bodies[look.key] = int(bodies.get(look.key, 0)) + 1
	if not road.is_empty():
		_lane_left(road, xf, CarFleet.size(look.key), 0.0)
	_count += 1


# The trailer behind a road tractor, its pin on the fifth wheel, a little out of line.
func _trailer(holder: Node3D, semi: Transform3D, yaw: float, rng: RandomNumberGenerator, road: Dictionary, lane: float) -> void:
	var pin := semi * Vector3(0.0, 0.0, -2.25)
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var look := CarFleet.dress("trailer_90", "doors" if rng.randf() < 0.4 else "closed", rng, [0.4, 0.9])
	var xf := _stand(pin - fwd * (CarFleet.length(look.key) * 0.5 - 0.9), yaw, look.key)
	if xf == Transform3D():
		return
	var last: RID = _rids.pop_back()  # it stands over its own tractor
	PhysicsServer3D.body_set_collision_layer(last, 0)
	if not _hits(look.key, xf, 0.1) and (road.is_empty() or _lane_left(road, xf, CarFleet.size(look.key), lane)):
		_put(holder, look, xf, road)
		n.trailers += 1
	PhysicsServer3D.body_set_collision_layer(last, 2)
	_rids.append(last)


# ---- ground and room
# The car on the ground under its four wheels; the empty transform if that is too steep or too uneven.
func _stand(at: Vector3, yaw: float, key: String) -> Transform3D:
	var z := CarFleet.length(key) * 0.30
	var b := Basis(Vector3.UP, yaw)
	var h: Array[float] = []
	for o: Vector3 in [Vector3(0.75, 0, z), Vector3(-0.75, 0, z), Vector3(0.75, 0, -z), Vector3(-0.75, 0, -z)]:
		var p := at + b * o
		h.append(_ground(p, at.y))
	var mean := (h[0] + h[1] + h[2] + h[3]) * 0.25
	var pitch := (h[0] + h[1] - h[2] - h[3]) * 0.5 / (2.0 * z)
	var roll := (h[0] + h[2] - h[1] - h[3]) * 0.5 / 1.5
	var steep := tan(deg_to_rad(float(CarFleet.data().thin.max_slope_deg)))
	if absf(h[0] - h[1] - h[2] + h[3]) > 0.36 or absf(pitch) > steep or absf(roll) > steep:
		return Transform3D()
	var fwd := (b * Vector3(0, pitch, 1)).normalized()
	var side := b * Vector3(1, roll, 0)
	var up := fwd.cross(side).normalized()
	return Transform3D(Basis(up.cross(fwd).normalized(), up, fwd), Vector3(at.x, mean, at.z))


func _ground(p: Vector3, was: float) -> float:
	var hit := _state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, was + 1.6, p.z), Vector3(p.x, was - 2.5, p.z), 1))
	var y: float = (hit.position as Vector3).y if not hit.is_empty() else was
	return maxf(y, paving.top(p.x, p.z, y + 0.3)[0]) if paving else y


func _hits(key: String, xf: Transform3D, wider: float) -> bool:
	var s := CarFleet.size(key)
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(s.x + wider * 2.0, maxf(s.y - 0.45, 0.5), s.z + 0.3)
	q.shape = box
	q.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.45 + box.size.y * 0.5, 0))
	q.collision_mask = 2
	return not _state.intersect_shape(q, 1).is_empty()


# ---- roads
# Where p lies on a way: [metres along it, metres across (right of its direction), direction].
static func _on_way(way: Dictionary, p: Vector2) -> Array:
	var best := INF
	var out: Array = [0.0, 0.0, Vector2.RIGHT]
	var run := 0.0
	for i: int in way.pts.size() - 1:
		var a: Vector2 = way.pts[i]
		var b: Vector2 = way.pts[i + 1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			var dir := (b - a).normalized()
			out = [run + a.distance_to(q), dir.orthogonal().dot(p - q), dir]
		run += a.distance_to(b)
	return out


# True if so much of the carriageway stays free beside this car and those already there; then the car is noted down.
func _lane_left(way: Dictionary, xf: Transform3D, size: Vector3, lane: float) -> bool:
	var w := _on_way(way, Vector2(xf.origin.x, xf.origin.z))
	var f := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
	var c := absf(f.dot(w[2]))
	var s := sqrt(maxf(0.0, 1.0 - c * c))
	var along := (c * size.z + s * size.x) * 0.5
	var across := (s * size.z + c * size.x) * 0.5
	var me := [float(w[0]) - along - 1.2, float(w[0]) + along + 1.2, float(w[1]) - across, float(w[1]) + across]
	var list: Array = _lanes.get_or_add(way.id, [])
	if lane <= 0.0:
		list.append(me)
		return true
	var used: Array = [me]
	for o: Array in list:
		if o[0] < me[1] and o[1] > me[0]:
			used.append(o)
	used.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var edge := -float(way.half) + 0.15
	for o: Array in used:
		if o[2] - edge >= lane:
			return true
		edge = maxf(edge, o[3])
	return float(way.half) - 0.15 - edge >= lane


# The same place along the road, but at its nearer edge.
func _to_kerb(at: Vector3, yaw: float, way: Dictionary, size: Vector3) -> Vector3:
	var w := _on_way(way, Vector2(at.x, at.z))
	var f := Vector2(sin(yaw), cos(yaw))
	var c := absf(f.dot(w[2]))
	var across := (sqrt(maxf(0.0, 1.0 - c * c)) * size.z + c * size.x) * 0.5
	var want := signf(w[1] if absf(w[1]) > 0.05 else 1.0) * (float(way.half) - across - 0.25)
	var d: Vector2 = (w[2] as Vector2).orthogonal() * (want - float(w[1]))
	return at + Vector3(d.x, 0.0, d.y)


# ---- loot
func _trunks() -> Array:
	var spots := _root.get_node_or_null("LootSpots")
	return [] if spots == null else spots.get_children().filter(func(c: Node) -> bool: return str(c.get("loot_table")) in ["car_trunk", "story_car"])


static func _trunk_at(loot: Array, at: Vector3) -> Node3D:
	for t: Node3D in loot:
		if Vector2(t.position.x - at.x, t.position.z - at.z).length() < 1.2:
			return t
	return null


# ---- a physics space of its own, so that rays and boxes work without the scene in the tree
func _open_space() -> void:
	_space = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(_space, true)
	for b: Node in _root.find_children("*", "StaticBody3D", true, false):
		if b.get_parent().name == &"LootSpots" or (b as StaticBody3D).collision_layer & 1 == 0 and not str(b.name) in GROUND:
			continue
		var xf := Transform3D.IDENTITY
		var up: Node = b
		while up != _root and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var rid := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(rid, PhysicsServer3D.BODY_MODE_STATIC)
		for c in b.get_children():
			if c is CollisionShape3D and not c.disabled and c.shape:
				PhysicsServer3D.body_add_shape(rid, c.shape.get_rid(), xf * c.transform)
				_keep.append(c.shape)
		PhysicsServer3D.body_set_collision_layer(rid, 1 if str(b.name) in GROUND else 2)
		PhysicsServer3D.body_set_space(rid, _space)
		_rids.append(rid)
	_state = PhysicsServer3D.space_get_direct_state(_space)


func _close_space() -> void:
	for r in _rids:
		PhysicsServer3D.free_rid(r)
	_rids.clear()
	_keep.clear()
	_state = null
	PhysicsServer3D.free_rid(_space)
