# CarFleetTest - D-225: the cars' data fits their models, the planter puts them where they may stand, and finished cells hold no trace of the old ones.
# Runs with --headless in about half a minute. Args: --cells=<n> how many saved cells to look through (default 40). Log: tests/_look/car_fleet_test.txt, "N failure(s)".
# Depends on: CarFleet, tools/map_import/{car_planter,car_reskin,road_lines}.gd, the saved cells (skipped if there are none).
extends Node

const CarPlanter := preload("res://tools/map_import/car_planter.gd")
const CarReskin := preload("res://tools/map_import/car_reskin.gd")
const RoadLines := preload("res://tools/map_import/road_lines.gd")
const BuildCells := preload("res://tools/map_import/build_cells.gd")

var _lines := PackedStringArray()
var _fails := 0


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	_data()
	_picks()
	var roads := RoadLines.new()
	_planter(roads)
	_cells()
	_lines.append("%d failure(s)" % _fails)
	print("\n".join(_lines))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/car_fleet_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	get_tree().quit(_fails)


func _check(ok: bool, what: String) -> void:
	_fails += int(not ok)
	_lines.append(("PASS " if ok else "FAIL ") + what)


func _data() -> void:
	var d := CarFleet.data()
	var bad := PackedStringArray()
	var paints := {}
	for id: String in d.bodies:
		if not CarFleet.has(id + ".closed"):
			bad.append(id + " has no closed model")
		for p: float in d.bodies[id].paints + d.bodies[id].second:
			if p < 0 or p > 27:
				bad.append("%s: paint %d" % [id, p])
			paints[int(p)] = true
	_check(bad.is_empty() and (d.bodies as Dictionary).size() >= 14 and paints.size() >= 14, "%d bodies, %d colours %s" % [d.bodies.size(), paints.size(), ", ".join(bad)])
	var worst := [0, 0, 0]
	var n := 0
	for key: String in CarFleet.shapes():
		if key == "note":
			continue
		n += 1
		for f in CarFleet.files(key):
			if not ResourceLoader.exists(f):
				bad.append("no " + f)
		if not key.get_slice(".", 0) in d.bodies:
			bad.append(key + " is no body of car_fleet.json")
		var s: Dictionary = CarFleet.shapes()[key]
		for i in 3:
			worst[i] = maxi(worst[i], int(s.tris[i]))
		if absf(float(s.min[1])) > 0.03:
			bad.append("%s stands %.3f m off the ground" % [key, float(s.min[1])])
		if (s.boxes as Array).size() < 2:
			bad.append(key + ": one box only")
	_check(bad.is_empty(), "%d car meshes: files there, on the ground, 2-3 boxes %s" % [n, ", ".join(bad)])
	_check(worst[0] < 24000 and worst[1] < 4500 and worst[2] < 1200, "heaviest car: near %d, middle %d, far %d triangles" % worst)
	var m := load(CarFleet.file("sedan_80.closed", "near")) as ArrayMesh
	var m2 := load(CarFleet.file("semi_88.closed", "mid")) as ArrayMesh
	_check(m.get_surface_count() == 2 and m2.get_surface_count() == 1 and m.surface_get_material(0) == m2.surface_get_material(0), "all cars share one paint material")


func _picks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var looks := {}
	var ok := true
	for place: String in CarFleet.data().places:
		for i in 120:
			var l := CarFleet.pick(place, rng)
			ok = ok and CarFleet.has(l.key) and l.wear >= 0.0 and l.wear <= 1.0
			looks["%s %d %d" % [l.key, l.paint, l.mode]] = true
			if place == "story":
				ok = ok and l.state == "doors"
	_check(ok, "every place gets cars that exist; a story car has open doors")
	_check(looks.size() > 350, "%d different looks in %d picks" % [looks.size(), 120 * CarFleet.data().places.size()])
	var a := RandomNumberGenerator.new()
	a.seed = 9
	var b := RandomNumberGenerator.new()
	b.seed = 9
	_check(CarFleet.pick("parking", a) == CarFleet.pick("parking", b), "the same seed gives the same car")


# A made-up cell: flat ground with a slope, one wall, a parking row of twelve and a jam of eight.
func _planter(roads: RefCounted) -> void:
	var root := Node3D.new()
	var ground := StaticBody3D.new()
	ground.name = "Terrain"
	var shape := CollisionShape3D.new()
	var tri := ConcavePolygonShape3D.new()
	var h := func(x: float) -> float: return maxf(0.0, x - 60.0) * 0.08
	var f := PackedVector3Array()
	for x in range(0, 200, 10):
		f.append_array([Vector3(x, h.call(x), 0), Vector3(x + 10, h.call(x + 10), 0), Vector3(x + 10, h.call(x + 10), 100), Vector3(x, h.call(x), 0), Vector3(x + 10, h.call(x + 10), 100), Vector3(x, h.call(x), 100)])
	tri.set_faces(f)
	shape.shape = tri
	ground.add_child(shape)
	root.add_child(ground)
	var walls := StaticBody3D.new()
	walls.name = "Buildings"
	var wall := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 6, 1)
	wall.shape = box
	wall.position = Vector3(20, 3, 52)
	walls.add_child(wall)
	root.add_child(walls)
	var spots: Array = []
	for i in 12:
		spots.append({"at": Vector3(12 + i * 2.8, 0, 20), "yaw": 0.0, "place": "parking", "flat": false})
	for i in 6:
		spots.append({"at": Vector3(80 + i * 15.5, h.call(80 + i * 15.5), 70), "yaw": 0.4, "place": "driveway", "flat": true})
	spots.append({"at": Vector3(20, 0, 52), "yaw": 0.0, "place": "story", "flat": false})  # in the wall
	spots.append({"at": Vector3(50, 0, 85), "yaw": 1.0, "place": "story", "flat": false})
	var p: RefCounted = CarPlanter.new(NoRoads.new())
	var n: int = p.plant(root, spots)
	var near := root.get_node("Clutter").get_children().filter(func(c: Node) -> bool: return str(c.name).begins_with("car_near"))
	_check(n == near.size() and n >= 7 and n <= 13, "%d of %d spots got a car" % [n, spots.size()])
	var again := Node3D.new()
	for c in [ground, walls]:
		again.add_child(c.duplicate())
	_check((CarPlanter.new(NoRoads.new())).plant(again, spots) == n and _names(again) == _names(root), "the same spots give the same cars")
	var ok := true
	var row := 0
	var in_row := 0
	var bodies := {}
	for c: MultiMeshInstance3D in near:
		var xf := c.transform
		ok = ok and absf(xf.origin.y - h.call(xf.origin.x)) < 0.12
		if xf.origin.x > 75.0:
			ok = ok and xf.basis.y.angle_to(Vector3.UP) > 0.04
		ok = ok and not (absf(xf.origin.z - 52.0) < 2.5 and absf(xf.origin.x - 20.0) < 12.0)
		bodies[c.multimesh.mesh.resource_path] = true
	_check(ok, "they stand on the ground, lean with the slope and not in the wall")
	var twins := 0
	for a: MultiMeshInstance3D in near:
		for b: MultiMeshInstance3D in near:
			var same := a.multimesh.mesh.resource_path.get_file().get_slice("_", 0) == b.multimesh.mesh.resource_path.get_file().get_slice("_", 0) \
				and a.multimesh.mesh.resource_path.get_file().get_slice("_", 1) == b.multimesh.mesh.resource_path.get_file().get_slice("_", 1)
			twins += int(a != b and same and a.position.distance_to(b.position) < 45.0)
	_check(twins == 0, "no two of a kind within 45 m (%d different meshes for %d cars)" % [bodies.size(), near.size()])
	var doors := near.filter(func(c: MultiMeshInstance3D) -> bool: return c.position.distance_to(Vector3(50, 0, 85)) < 1.0)
	_check(doors.size() == 1 and (doors[0] as MultiMeshInstance3D).multimesh.mesh.resource_path.contains("_doors_"), "the story car's doors are really open")
	# a road tractor and its trailer (rare in the map, so tried here)
	var rig := Node3D.new()
	var flat := StaticBody3D.new()
	flat.name = "Terrain"
	var plate := CollisionShape3D.new()
	plate.shape = BoxShape3D.new()
	(plate.shape as BoxShape3D).size = Vector3(200, 1, 200)
	plate.position = Vector3(0, -0.5, 0)
	flat.add_child(plate)
	rig.add_child(flat)
	var hauler: RefCounted = CarPlanter.new(NoRoads.new())
	hauler.plant(rig, [])
	hauler._open_space()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var pose: Transform3D = hauler._stand(Vector3.ZERO, 0.0, "semi_88.closed")
	hauler._put(rig.get_node("Clutter"), CarFleet.dress("semi_88", "closed", rng), pose, {})
	hauler._trailer(rig.get_node("Clutter"), pose, 0.1, rng, {}, 2.3)
	hauler._close_space()
	var parts := rig.get_node("Clutter").get_children().filter(func(c: Node) -> bool: return str(c.name).begins_with("car_near"))
	_check(parts.size() == 2 and absf((parts[1] as Node3D).position.length() - 7.45) < 0.3, "a trailer hangs on its road tractor")
	rig.free()
	# lanes: two cars side by side would close a 7 m road
	var way := {"id": 1, "half": 3.5, "pts": PackedVector2Array([Vector2(0, 0), Vector2(100, 0)])}
	var q: RefCounted = CarPlanter.new(NoRoads.new())
	var size := Vector3(1.9, 1.5, 4.9)
	var along := Basis(Vector3.UP, PI * 0.5)
	_check(q._lane_left(way, Transform3D(along, Vector3(30, 0, 1.6)), size, 2.3), "one car in a lane leaves room for a motorcycle")
	q._lane_left(way, Transform3D(along, Vector3(30, 0, 1.6)), size, 0.0)
	_check(not q._lane_left(way, Transform3D(along, Vector3(31, 0, -1.6)), size, 2.3), "a second one beside it would not")
	_check(q._lane_left(way, Transform3D(along, Vector3(45, 0, -1.6)), size, 2.3), "farther on it may stand")
	root.free()
	again.free()


func _names(root: Node) -> Array:
	return root.get_node("Clutter").get_children().filter(func(c: Node) -> bool: return c is MultiMeshInstance3D).map(func(c: MultiMeshInstance3D) -> String: return "%s %s %s" % [c.name, c.multimesh.mesh.resource_path, c.multimesh.buffer.slice(12)])


func _cells() -> void:
	var dir := str(DataLoader.load_json("res://data/map/import_config.json").cells_dir)
	var most := 40
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells="):
			most = int(a.trim_prefix("--cells="))
	var done := 0
	var cars := 0
	var bad := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if done >= most or not f.begins_with("cell_") or f.ends_with("_far.scn"):
			continue
		var ps := ResourceLoader.load(dir + "/" + f) as PackedScene
		if ps == null:
			continue
		var root := ps.instantiate()
		if root == null:
			continue
		if int(root.get_meta(CarReskin.META, 0)) != CarReskin.VERSION:
			root.free()
			continue
		done += 1
		var holder := root.get_node_or_null("Clutter")
		var at := {}
		for c in (holder.get_children() if holder else []):
			var name := str(c.name)
			if name.begins_with("car_near_"):
				cars += 1
				at[name.trim_prefix("car_near_")] = (c as Node3D).position
			elif name.begins_with("story_car_door") or (name.begins_with("car_") and not CarReskin.NEW.any(func(s: String) -> bool: return name.begins_with(s))):
				bad.append("%s still has %s" % [f, name])
		var boxed := {}
		var body := holder.get_node_or_null("Colliders") if holder else null
		for c in (body.get_children() if body else []):
			if str(c.name).begins_with("car_box_"):
				boxed[str(c.name).get_slice("_", 2)] = true
		if boxed.size() != at.size():
			bad.append("%s: %d cars, %d with boxes" % [f, at.size(), boxed.size()])
		var loot := root.get_node_or_null("LootSpots")
		for l: Node3D in (loot.get_children() if loot else []):
			if str(l.get("loot_table")) in ["car_trunk", "story_car"]:
				var near := INF
				for k: String in at:
					near = minf(near, l.position.distance_to(at[k]))
				for t in (holder.get_children() if holder else []):
					if str(t.name).begins_with("covered_car"):
						for xf: Transform3D in CarReskin.instances(t):
							near = minf(near, l.position.distance_to(xf.origin))
				if near > 1.5:
					bad.append("%s: trunk %s without a car (%.1f m)" % [f, l.get("container_id"), near])
		root.free()
	_check(bad.is_empty(), "%d finished cells, %d cars: nothing left of the old ones, boxes and trunks at their cars %s" % [done, cars, "; ".join(bad.slice(0, 8))])


class NoRoads:
	extends RefCounted
	func at(_p: Vector2, _room := 0.0) -> Dictionary:
		return {}
